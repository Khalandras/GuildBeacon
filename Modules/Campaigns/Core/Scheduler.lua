--- Multi-campaign message scheduler.

local GB = GuildBeacon
local Internal = GB.Internal
local Scheduler = {}
GB.Modules.Campaigns.Scheduler = Scheduler

local Store = GB.Modules.Campaigns.Store
local Templates = GB.Modules.Campaigns.Templates
local AntiSpam = GB.Modules.Campaigns.AntiSpam
local LineupTonight = GB.Modules.Campaigns.LineupTonight
local Windows = GB.Modules.Campaigns.Windows
local Channels = GB.Modules.Campaigns.Channels
local CampaignAccess = GB.Modules.Campaigns.CampaignAccess

local campaignTimers = {}

local function FormatChannelLabel(channel)
    if Channels and Channels.FormatLabel then
        return Channels:FormatLabel(channel)
    end
    return channel or "?"
end

local function SendToChannel(channel, message)
    if Channels and Channels.Send then
        return Channels:Send(channel, message)
    end
    if channel == "guild" then
        return pcall(SendChatMessage, message, "GUILD")
    end
    if channel == "say" then
        return pcall(SendChatMessage, message, "SAY")
    end
    if channel == "yell" then
        return pcall(SendChatMessage, message, "YELL")
    end
    return false
end

local function IsOfficer(globalConfig)
    if CampaignAccess and CampaignAccess.IsGuildOfficer then
        return CampaignAccess:IsGuildOfficer(globalConfig)
    end
    if not IsInGuild() then
        return false
    end
    local rankIndex = select(3, GetGuildInfo("player"))
    if rankIndex == nil then
        return false
    end
    local maxRank = globalConfig.minOfficerRank or 1
    return rankIndex <= maxRank
end

local function CanOperate(globalConfig, campaign, opts)
    if CampaignAccess and CampaignAccess.CanOperateCampaign then
        return CampaignAccess:CanOperateCampaign(globalConfig, campaign, opts)
    end
    if not globalConfig.onlyWhenOfficer then
        return true
    end
    return IsOfficer(globalConfig)
end

local function ShouldPause(globalConfig)
    if globalConfig.pauseInInstance and IsInInstance() then
        return true
    end
    if globalConfig.pauseInCombat and UnitAffectingCombat("player") then
        return true
    end
    return false
end

function Scheduler:CancelCampaignTimer(campaignId)
    local handle = campaignTimers[campaignId]
    if handle then
        handle:Cancel()
        campaignTimers[campaignId] = nil
    end
end

function Scheduler:Stop()
    for campaignId in pairs(campaignTimers) do
        self:CancelCampaignTimer(campaignId)
    end
    for _, campaign in ipairs(Store:GetCampaignList()) do
        if campaign.state then
            campaign.state.nextPostAt = nil
        end
    end
end

function Scheduler:ScheduleCampaign(campaign)
    self:CancelCampaignTimer(campaign.id)
    local globalConfig = Store:GetGlobal()
    if not globalConfig.enabled or not campaign.enabled then
        if campaign.state then
            campaign.state.nextPostAt = nil
        end
        return
    end
    local base = math.max(1, (campaign.intervalMinutes or 15) * 60)
    local jitter = (campaign.jitterMinutes or 0) * 60
    local offset = 0
    if jitter > 0 then
        offset = math.random(-jitter, jitter)
    end
    local delay = math.max(30, base + offset)
    Store:EnsureCampaignState(campaign)
    campaign.state.nextPostAt = time() + delay
    campaignTimers[campaign.id] = C_Timer.NewTimer(delay, function()
        Scheduler:TickCampaign(campaign.id)
        Scheduler:ScheduleCampaign(campaign)
    end)
end

function Scheduler:Start()
    self:Stop()
    local globalConfig = Store:GetGlobal()
    if not globalConfig.enabled then
        return false, "global_off"
    end
    if globalConfig.onlyWhenOfficer then
        if CampaignAccess and CampaignAccess.CanStartScheduler then
            if not CampaignAccess:CanStartScheduler(globalConfig) then
                GB.API:Print(GB.L("BEACON_NOT_AUTHORIZED"))
                return false, "not_authorized"
            end
        elseif not IsOfficer(globalConfig) then
            GB.API:Print(GB.L("BEACON_NOT_AUTHORIZED"))
            return false, "not_authorized"
        end
    end
    local scheduled = 0
    for _, campaign in ipairs(Store:GetActiveCampaigns()) do
        if CanOperate(globalConfig, campaign) then
            self:ScheduleCampaign(campaign)
            scheduled = scheduled + 1
        end
    end
    if scheduled == 0 then
        return false, "no_campaign"
    end
    local BeaconLeader = GB.Modules.Campaigns.BeaconLeader
    if BeaconLeader and BeaconLeader.ClaimIfUnset then
        BeaconLeader:ClaimIfUnset()
    end
    return true
end

function Scheduler:RestartCampaign(campaignId)
    local campaign = Store:GetCampaign(campaignId)
    if campaign and campaign.enabled then
        self:ScheduleCampaign(campaign)
    else
        self:CancelCampaignTimer(campaignId)
    end
end

function Scheduler:ShouldSkipCampaign(campaign, globalConfig)
    if Windows and not Windows:IsCampaignActive(campaign, globalConfig) then
        return true, "window"
    end
    if campaign.type == "raid_night" then
        if not LineupTonight:ShouldRunRaidCampaign(globalConfig, campaign) then
            return true, "lineup_off"
        end
        if LineupTonight:IsRosterFull(globalConfig) then
            Store:EnsureCampaignState(campaign)
            if campaign.state.completePostedToday then
                return true, "roster_full"
            end
        end
    end
    if campaign.type == "spotlight" then
        for _, other in ipairs(Store:GetCampaignList()) do
            if other.id == "raid_night" and other.enabled and LineupTonight:ShouldRunRaidCampaign(globalConfig, other) then
                local lineup = LineupTonight:Ensure(globalConfig)
                if lineup.enabled then
                    return true, "spotlight_suspended"
                end
            end
        end
    end
    return false
end

function Scheduler:TickCampaign(campaignId, opts)
    if type(opts) == "boolean" then
        opts = { manual = opts, force = opts }
    end
    opts = opts or {}
    local manual = opts.manual == true
    local force = opts.force == true or manual

    local globalConfig = Store:GetGlobal()
    if not globalConfig.enabled and not manual then
        return false, "global_off"
    end
    if globalConfig.quietMode and not force then
        return false, "quiet"
    end
    local campaign = Store:GetCampaign(campaignId)
    if not campaign then
        return false, "no_campaign"
    end
    if not campaign.enabled and not manual then
        return false, "campaign_off"
    end
    if globalConfig.onlyWhenOfficer and not CanOperate(globalConfig, campaign, opts) then
        return false, "not_authorized"
    end
    if not force then
        if ShouldPause(globalConfig) then
            return false, "paused"
        end
        local BeaconLeader = GB.Modules.Campaigns.BeaconLeader
        if BeaconLeader and not BeaconLeader:CanRunAutoPosts() then
            return false, "not_leader"
        end
        local skip = self:ShouldSkipCampaign(campaign, globalConfig)
        if skip then
            return false, "skipped"
        end
    elseif campaign.type == "raid_night" and not LineupTonight:ShouldRunRaidCampaign(globalConfig, campaign) then
        if not manual then
            return false, "skipped"
        end
    end
    if InCombatLockdown() then
        return false, "combat"
    end
    local template = Templates:Pick(campaign, globalConfig)
    if not template or not template.body then
        return false, "no_template"
    end
    local message = Templates:Render(template.body, globalConfig, campaign)
    local ok, spamReason = AntiSpam:CanPost(campaign, message)
    if not ok and not manual then
        return false, spamReason or "antispam"
    end
    if not globalConfig.dryRun and opts.manual and not opts.allowLive then
        return false, "live_blocked"
    end
    local channels = {}
    if campaign.rotateChannels then
        local ch = Templates:PickChannel(campaign)
        if ch then
            channels[#channels + 1] = ch
        end
    else
        channels = campaign.channels or {}
    end
    if #channels == 0 then
        return false, "no_channels"
    end
    local sentChannels = {}
    for _, channel in ipairs(channels) do
        if globalConfig.dryRun then
            local channelLabel = FormatChannelLabel(channel)
            GB.API:Print(GB.L("TEST_DRY_POST"), channelLabel, message)
            if Internal.TestHarness then
                Internal.TestHarness:LogCampaignDry(campaign.id, channel, message)
            end
            sentChannels[#sentChannels + 1] = channel
        else
            local success = SendToChannel(channel, message)
            if success then
                sentChannels[#sentChannels + 1] = channel
            end
        end
    end

    local meta = { channels = sentChannels, dryRun = globalConfig.dryRun == true }

    if globalConfig.dryRun then
        return #sentChannels > 0, nil, meta
    end

    if #sentChannels == 0 then
        return false, "send_failed"
    end

    local rosterComplete = template.conditions and template.conditions.rosterFull
    AntiSpam:RecordPost(campaign, message, { rosterComplete = rosterComplete })
    local history = Store:EnsureGlobalState(globalConfig).postHistory
    for _, channel in ipairs(sentChannels) do
        table.insert(history, 1, {
            at = time(),
            campaignId = campaign.id,
            campaignLabel = campaign.label,
            channel = channel,
            body = message,
            dryRun = false,
        })
    end
    while #history > 16 do
        table.remove(history)
    end
    GB.API:DispatchInternal("GUILDBEACON_CAMPAIGN_POSTED", campaign.id, message)
    GB.API:DispatchInternal("GUILDBEACON_BEACON_POSTED", message)
    local Guardian = GB.Modules.Campaigns.Guardian
    if Guardian and Guardian.Advance then
        Guardian:Advance(globalConfig)
    end
    return true, nil, meta
end

function Scheduler:ExplainFailure(reason)
    local code = string.upper(tostring(reason or "unknown"))
    local key = "POST_ERR_" .. code
    local text = GB.L and GB.L(key)
    if text and text ~= key then
        return text
    end
    return GB.L("POST_ERR_UNKNOWN")
end

function Scheduler:GetSecondsUntilNextPost(campaignId)
    if campaignId then
        local campaign = Store:GetCampaign(campaignId)
        if campaign and campaign.state and campaign.state.nextPostAt then
            return math.max(0, campaign.state.nextPostAt - time())
        end
        return 0
    end
    local soonest
    for _, campaign in ipairs(Store:GetActiveCampaigns()) do
        if campaign.state and campaign.state.nextPostAt then
            local sec = math.max(0, campaign.state.nextPostAt - time())
            if not soonest or sec < soonest then
                soonest = sec
            end
        end
    end
    return soonest or 0
end

function Scheduler:GetPostHistory(campaignId)
    local history = Store:EnsureGlobalState().postHistory
    local filtered = {}
    for _, entry in ipairs(history) do
        if entry and not entry.dryRun then
            filtered[#filtered + 1] = entry
        end
    end
    if not campaignId then
        return filtered
    end
    local byCampaign = {}
    for _, entry in ipairs(filtered) do
        if entry.campaignId == campaignId then
            byCampaign[#byCampaign + 1] = entry
        end
    end
    return byCampaign
end

function Scheduler:Preview(campaignId, overrideBody)
    local globalConfig = Store:GetGlobal()
    if campaignId then
        local campaign = Store:GetCampaign(campaignId)
        if not campaign then
            return ""
        end
        local msg, channel
        if overrideBody and overrideBody ~= "" then
            msg = Templates:Render(overrideBody, globalConfig, campaign)
            if campaign.rotateChannels and #(campaign.channels or {}) > 1 then
                channel = "rotate"
            else
                channel = (campaign.channels or {})[1]
            end
        else
            msg, channel = Templates:PreviewNext(campaign, globalConfig)
        end
        if channel == "rotate" then
            return string.format("[%s] %s", GB.L("CHANNEL_ROTATE"), msg)
        end
        if channel then
            return string.format("[%s] %s", FormatChannelLabel(channel), msg)
        end
        return msg
    end
    local parts = {}
    for _, campaign in ipairs(Store:GetActiveCampaigns()) do
        local msg, channel = Templates:PreviewNext(campaign, globalConfig)
        if msg ~= "" then
            local label = campaign.label or campaign.id
            if channel then
                parts[#parts + 1] = string.format("%s [%s] %s", label, FormatChannelLabel(channel), msg)
            else
                parts[#parts + 1] = string.format("%s: %s", label, msg)
            end
        end
    end
    return table.concat(parts, "\n")
end

function Scheduler:GetCooldownSeconds(campaignId)
    if campaignId then
        local campaign = Store:GetCampaign(campaignId)
        if campaign then
            return AntiSpam:SecondsUntilNext(campaign)
        end
        return 0
    end
    local maxCd = 0
    for _, campaign in ipairs(Store:GetActiveCampaigns()) do
        maxCd = math.max(maxCd, AntiSpam:SecondsUntilNext(campaign))
    end
    return maxCd
end

function Scheduler:PostNow(campaignId, opts)
    opts = opts or {}
    opts.manual = true
    opts.force = true
    if campaignId then
        return self:TickCampaign(campaignId, opts)
    end
    local posted = false
    local lastReason
    local lastMeta
    for _, campaign in ipairs(Store:GetActiveCampaigns()) do
        local ok, reason, meta = self:TickCampaign(campaign.id, opts)
        if ok then
            posted = true
            lastMeta = meta
        else
            lastReason = reason
        end
    end
    return posted, lastReason, lastMeta
end
