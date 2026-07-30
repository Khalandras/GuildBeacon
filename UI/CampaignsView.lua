--- Campaigns tab — sidebar + toolbar + sectioned detail panel.

local GB = GuildBeacon
local View = {}
GB.UI.CampaignsView = View

local OVERVIEW_ID = "overview"
local SIDEBAR_RATIO = 0.32
local TOOLBAR_H = 44
local MODE_BANNER_H = 32
local GAP = 10
local SECTION_CHROME = 32
local MESSAGE_PREVIEW_H = 56
local MESSAGE_BODY_H = 52

local function MarkCampaignsDirty()
    local TemplatesMod = GB.Modules.Campaigns and GB.Modules.Campaigns.Templates
    if TemplatesMod and TemplatesMod.TouchShared then
        TemplatesMod:TouchShared()
    end
end

local CAMPAIGN_HINT_KEYS = {
    guild = "CAMPAIGN_HINT_GUILD",
    raid_night = "CAMPAIGN_HINT_RAID",
    spotlight = "CAMPAIGN_HINT_SPOTLIGHT",
}

local function W()
    return GB.UI and GB.UI.Widgets
end

local function GetUI()
    return GB.API:GetModuleConfig().ui
end

local function GetCampaignStore()
    return GB.Modules.Campaigns and GB.Modules.Campaigns.Store
end

local function GetScheduler()
    return GB.Modules.Campaigns and GB.Modules.Campaigns.Scheduler
end

local function GetCampaignConfig()
    local store = GetCampaignStore()
    return store and store:GetGlobal()
end

local function GetSelectedCampaignId()
    local id = GetUI().selectedCampaignId
    if id == nil then
        return OVERVIEW_ID
    end
    return id
end

local function SetSelectedCampaignId(id)
    GetUI().selectedCampaignId = id
end

local function GetSelectedCampaign()
    local id = GetSelectedCampaignId()
    if id == OVERVIEW_ID then
        return nil
    end
    local store = GetCampaignStore()
    if not store then
        return nil
    end
    return store:GetCampaign(id) or store:GetCampaignList()[1]
end

local function EnsureLivePopup()
    if StaticPopupDialogs.GUILDBEACON_CONFIRM_LIVE then
        return
    end
    StaticPopupDialogs.GUILDBEACON_CONFIRM_LIVE = {
        text = GB.L("POPUP_LIVE_TEXT"),
        button1 = GB.L("POPUP_CONFIRM"),
        button2 = GB.L("POPUP_CANCEL"),
        OnAccept = function()
            local scheduler = GetScheduler()
            local campaignId = GetUI().selectedCampaignId
            if campaignId == OVERVIEW_ID or not campaignId then
                campaignId = "guild"
            end
            if scheduler then
                local ok, reason, meta = scheduler:PostNow(campaignId, { allowLive = true, manual = true })
                local ChannelsMod = GB.Modules.Campaigns and GB.Modules.Campaigns.Channels
                ReportPostResult(scheduler, ok, reason, GetCampaignConfig(), meta, ChannelsMod)
            end
            local lite = GB.UI.DashboardLite
            local dash = GB.UI.Dashboard
            if lite and lite.frame and lite.frame:IsShown() then
                lite:Refresh()
            elseif dash and dash.frame and dash.frame:IsShown() then
                dash:Refresh()
            end
        end,
        timeout = 0,
        whileDead = true,
        hideOnEscape = true,
        preferredIndex = 3,
    }
end

local function EnsureGoLivePopup()
    if StaticPopupDialogs.GUILDBEACON_GO_LIVE then
        return
    end
    StaticPopupDialogs.GUILDBEACON_GO_LIVE = {
        text = GB.L("POPUP_GO_LIVE_TEXT"),
        button1 = GB.L("POPUP_GO_LIVE_CONFIRM"),
        button2 = GB.L("POPUP_CANCEL"),
        OnAccept = function()
            local config = GetCampaignConfig()
            if config then
                config.dryRun = false
                GB.API:Print(GB.L("CAMPAIGN_MODE_LIVE_ON"))
            end
            local lite = GB.UI.DashboardLite
            local dash = GB.UI.Dashboard
            if lite and lite.frame and lite.frame:IsShown() then
                lite:Refresh()
            elseif dash and dash.frame and dash.frame:IsShown() then
                dash:Refresh()
            end
        end,
        timeout = 0,
        whileDead = true,
        hideOnEscape = true,
        preferredIndex = 3,
    }
end

local function IsSimulationMode(config)
    return not config or config.dryRun ~= false
end

local function ShowLivePostPopup(postId, previewText)
    EnsureLivePopup()
    GetUI().selectedCampaignId = postId
    local body = GB.L("POPUP_LIVE_TEXT")
    if previewText and previewText ~= "" then
        body = body .. "\n\n" .. previewText
    end
    StaticPopupDialogs.GUILDBEACON_CONFIRM_LIVE.text = body
    StaticPopup_Show("GUILDBEACON_CONFIRM_LIVE")
end

local function ClearChildren(parent)
    if not parent then
        return
    end
    local children = { parent:GetChildren() }
    for _, child in ipairs(children) do
        child:Hide()
        child:SetParent(nil)
    end
end

local function CampaignTypeHint(campaign)
    if not campaign then
        return ""
    end
    local key = CAMPAIGN_HINT_KEYS[campaign.type or campaign.id]
    return key and GB.L(key) or ""
end

local function CampaignSidebarSubtitle(campaign, config, scheduler)
    if not campaign.enabled then
        return GB.L("CAMPAIGN_SIDEBAR_OFF")
    end
    if not config.enabled then
        return GB.L("CAMPAIGNS_OFF_SHORT")
    end
    local posts = (campaign.state and campaign.state.postsToday) or 0
    local maxPosts = (campaign.antiSpam and campaign.antiSpam.maxPostsPerDay) or 8
    local timePart = GB.L("CAMPAIGNS_ACTIVE_SHORT")
    if scheduler then
        local cdSec = scheduler:GetSecondsUntilNextPost(campaign.id) or 0
        if cdSec > 0 then
            timePart = string.format("~%dm", math.ceil(cdSec / 60))
        end
    end
    return string.format("%s · %d/%d", timePart, posts, maxPosts)
end

local function CampaignIsLive(campaign, config)
    return config.enabled and campaign and campaign.enabled
end

local function LayoutSection(section, y, width, innerH)
    innerH = math.max(8, innerH or 8)
    if section.inner then
        section.inner:ClearAllPoints()
        section.inner:SetPoint("TOPLEFT", 8, -24)
        section.inner:SetSize(width - 16, innerH)
    end
    local totalH = innerH + SECTION_CHROME
    section:SetSize(width, totalH)
    section:ClearAllPoints()
    section:SetPoint("TOPLEFT", 8, y)
    return y - totalH - GAP
end

local function PlaceMutedRow(parent, y, width, text)
    local widgets = W()
    local fs = widgets:CreateMutedFontString(parent)
    fs:SetWidth(width)
    fs:SetJustifyH("LEFT")
    fs:SetPoint("TOPLEFT", 0, y)
    fs:SetText(text or "")
    local h = math.max(14, fs:GetStringHeight() or 14)
    return y - h - 4, fs
end

local function PlaceGoldRow(parent, y, width, text)
    local widgets = W()
    local fs = widgets:CreateGoldFontString(parent, 11)
    fs:SetWidth(width)
    fs:SetJustifyH("LEFT")
    fs:SetPoint("TOPLEFT", 0, y)
    fs:SetText(text or "")
    local h = math.max(14, fs:GetStringHeight() or 14)
    return y - h - 4, fs
end

local function EnsureCampaignReadyForStart(config, selected)
    local store = GetCampaignStore()
    if not store or not config then
        return
    end
    config.enabled = true
    local active = store:GetActiveCampaigns()
    if #active > 0 then
        return
    end
    local campaign = selected or store:GetCampaign("guild") or store:GetCampaignList()[1]
    if campaign then
        campaign.enabled = true
    end
end

local function FormatPostedChannels(meta, ChannelsMod)
    if not meta or not meta.channels or #meta.channels == 0 then
        return nil
    end
    local labels = {}
    for _, ch in ipairs(meta.channels) do
        if ChannelsMod and ChannelsMod.FormatLabel then
            labels[#labels + 1] = ChannelsMod:FormatLabel(ch)
        else
            labels[#labels + 1] = tostring(ch)
        end
    end
    return table.concat(labels, ", ")
end

local function ReportPostResult(scheduler, ok, reason, config, meta, ChannelsMod)
    if not scheduler then
        GB.API:Print(GB.L("POST_ERR_UNKNOWN"))
        return
    end
    if ok then
        local chText = FormatPostedChannels(meta, ChannelsMod)
        local inSim = config and config.dryRun ~= false
        if inSim or (meta and meta.dryRun) then
            if chText then
                GB.API:Print(string.format(GB.L("POST_OK_SIM_CHANNEL"), chText))
            else
                GB.API:Print(GB.L("TEST_DRY_TICK_DONE"))
            end
            GB.API:Print(GB.L("TEST_DRY_TICK_HINT"))
        else
            if chText then
                GB.API:Print(string.format(GB.L("POST_OK_LIVE_CHANNEL"), chText))
            else
                GB.API:Print(GB.L("BEACON_POSTED"))
            end
        end
        local onboarding = GB.UI.Onboarding
        if onboarding and onboarding.MarkCheck then
            onboarding:MarkCheck("sim")
        end
        return
    end
    GB.API:Print(scheduler:ExplainFailure(reason))
end

local function BuildPreviewText(selected, config, scheduler, TemplatesMod, ChannelsMod)
    if not selected then
        return ""
    end
    if TemplatesMod and TemplatesMod.EnsureTemplates then
        TemplatesMod:EnsureTemplates(selected)
    end
    local tpl = TemplatesMod and TemplatesMod.GetActive and TemplatesMod:GetActive(selected)
        or (selected.templates and selected.templates[1])
    local body = (tpl and tpl.body) or ""
    if scheduler and scheduler.Preview then
        return scheduler:Preview(selected.id, body)
    end
    local rendered = TemplatesMod and TemplatesMod:Render(body, config, selected) or body
    local prefix = ChannelsMod and ChannelsMod:PreviewPrefix(selected) or ""
    return prefix .. rendered
end

local function RenderModeBanner(parent, width, config, onRefresh)
    local widgets = W()
    local inSim = IsSimulationMode(config)
    local bar = CreateFrame("Frame", nil, parent)
    bar:SetSize(width, MODE_BANNER_H)
    bar:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, -TOOLBAR_H)
    widgets:ApplyModernSurface(bar, inSim and "bgSecondary" or "bgSurface", false)

    local stripe = bar:CreateTexture(nil, "BACKGROUND")
    stripe:SetPoint("TOPLEFT", 0, 0)
    stripe:SetPoint("BOTTOMLEFT", 0, 0)
    stripe:SetWidth(4)
    if inSim then
        stripe:SetColorTexture(0.83, 0.68, 0.22, 0.95)
    else
        stripe:SetColorTexture(0.77, 0.36, 0.36, 0.95)
    end

    local labelFs = widgets:CreateBodyFontString(bar)
    labelFs:SetPoint("LEFT", 12, 0)
    labelFs:SetWidth(width - 150)
    labelFs:SetJustifyH("LEFT")
    local modeColor = inSim and "|cffd4af37" or "|cffc45c5c"
    local modeName = inSim and GB.L("CAMPAIGN_MODE_SIM_BADGE") or GB.L("CAMPAIGN_MODE_LIVE_BADGE")
    local hint = inSim and GB.L("CAMPAIGN_BANNER_SIM") or GB.L("CAMPAIGN_BANNER_LIVE")
    labelFs:SetText(string.format("%s%s|r · %s", modeColor, modeName, hint))

    local flipBtn = widgets:CreateButton(bar, 120, 24,
        inSim and GB.L("CAMPAIGN_MODE_LIVE_BTN") or GB.L("CAMPAIGN_MODE_SIM_BTN"),
        function()
            if inSim then
                EnsureGoLivePopup()
                StaticPopup_Show("GUILDBEACON_GO_LIVE")
            else
                config.dryRun = true
                GB.API:Print(GB.L("CAMPAIGN_MODE_SIM_ON"))
                if onRefresh then
                    onRefresh()
                end
            end
        end,
        inSim and "primary" or "ghost")
    flipBtn:SetPoint("RIGHT", -8, 0)

    return bar
end

local function RenderToolbar(parent, width, config, selected, opts)
    local widgets = W()
    local scheduler = GetScheduler()
    local onRefresh = opts.onRefresh
    local TemplatesMod = GB.Modules.Campaigns.Templates
    local ChannelsMod = GB.Modules.Campaigns and GB.Modules.Campaigns.Channels
    local inSim = IsSimulationMode(config)

    local bar = CreateFrame("Frame", nil, parent)
    bar:SetSize(width, TOOLBAR_H)
    bar:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
    widgets:ApplyModernSurface(bar, "bgSecondary", false)

    local statusFs = widgets:CreateBodyFontString(bar)
    statusFs:SetPoint("LEFT", 12, 0)
    statusFs:SetWidth(math.max(80, width - 400))
    statusFs:SetJustifyH("LEFT")
    local modeLabel = inSim and GB.L("CAMPAIGN_MODE_SIM_BADGE") or GB.L("CAMPAIGN_MODE_LIVE_BADGE")
    local modeColor = inSim and "|cffd4af37" or "|cffc45c5c"
    local globalOn = config.enabled and GB.L("ON") or GB.L("OFF")
    statusFs:SetText(string.format("%s · %s%s|r",
        string.format(GB.L("CAMPAIGNS_STATUS"), globalOn),
        modeColor, modeLabel))

    local postId = selected and selected.id or "guild"
    local postBtn = widgets:CreateButton(bar, 92, 26, GB.L("BEACON_POST_NOW"), function()
        if inSim then
            if scheduler then
                local ok, reason, meta = scheduler:PostNow(postId, { manual = true })
                ReportPostResult(scheduler, ok, reason, config, meta, ChannelsMod)
                onRefresh()
            else
                GB.API:Print(GB.L("POST_ERR_UNKNOWN"))
            end
            return
        end
        local preview = ""
        if selected and scheduler then
            preview = BuildPreviewText(selected, config, scheduler, TemplatesMod, ChannelsMod)
            local Wd = W()
            if Wd and Wd.Truncate then
                preview = Wd:Truncate(preview, 140)
            elseif #preview > 140 then
                preview = preview:sub(1, 139) .. "…"
            end
        end
        ShowLivePostPopup(postId, preview)
    end, "primary")
    postBtn:SetPoint("RIGHT", -10, 0)
    widgets:SetTooltip(postBtn, GB.L("BEACON_POST_NOW"),
        inSim and GB.L("TIP_POST_NOW_SIM") or GB.L("TIP_POST_NOW_LIVE"))

    local toggleBtn
    if config.enabled then
        toggleBtn = widgets:CreateButton(bar, 100, 26, GB.L("BEACON_STOP"), function()
            config.enabled = false
            if scheduler then
                scheduler:Stop()
            end
            GB.API:DisableModule("Campaigns")
            GB.API:Print(GB.L("BEACON_STOPPED"))
            onRefresh()
        end, "ghost")
    else
        toggleBtn = widgets:CreateButton(bar, 100, 26, GB.L("BEACON_START"), function()
            EnsureCampaignReadyForStart(config, selected)
            GB.API:EnableModule("Campaigns")
            if scheduler then
                local ok, reason = scheduler:Start()
                if ok then
                    GB.API:Print(GB.L("BEACON_STARTED"))
                elseif reason == "not_officer" or reason == "not_authorized" then
                    -- Scheduler:Start already printed BEACON_NOT_AUTHORIZED
                elseif reason == "no_campaign" then
                    GB.API:Print(GB.L("POST_ERR_NO_CAMPAIGN_ACTIVE"))
                else
                    GB.API:Print(GB.L("POST_ERR_GLOBAL_OFF"))
                end
            else
                GB.API:Print(GB.L("BEACON_STARTED"))
            end
            onRefresh()
        end, "primary")
    end
    toggleBtn:SetPoint("RIGHT", postBtn, "LEFT", -8, 0)

    local modeBtn = widgets:CreateButton(bar, 108, 26,
        inSim and GB.L("CAMPAIGN_MODE_SIM_BTN") or GB.L("CAMPAIGN_MODE_LIVE_BTN"),
        function()
            if inSim then
                EnsureGoLivePopup()
                StaticPopup_Show("GUILDBEACON_GO_LIVE")
            else
                config.dryRun = true
                GB.API:Print(GB.L("CAMPAIGN_MODE_SIM_ON"))
                onRefresh()
            end
        end,
        inSim and "ghost" or "primary")
    modeBtn:SetPoint("RIGHT", toggleBtn, "LEFT", -8, 0)
    widgets:SetTooltip(modeBtn,
        inSim and GB.L("CAMPAIGN_MODE_SIM_BTN") or GB.L("CAMPAIGN_MODE_LIVE_BTN"),
        inSim and GB.L("TIP_MODE_GO_LIVE") or GB.L("TIP_MODE_GO_SIM"))

    if selected and config.enabled and selected.enabled and scheduler then
        local cdSec = scheduler:GetSecondsUntilNextPost(selected.id) or 0
        if cdSec > 0 then
            local cdFs = widgets:CreateMutedFontString(bar)
            cdFs:SetPoint("RIGHT", modeBtn, "LEFT", -10, 0)
            cdFs:SetText(string.format("~%dm", math.ceil(cdSec / 60)))
        end
    end

    return bar
end

local function RenderSafetySection(content, y, textW, config, onRefresh)
    local widgets = W()
    local inSim = IsSimulationMode(config)
    local safetySection = widgets:CreateInsetSection(content, GB.L("CAMPAIGN_SECTION_SAFETY"))
    local sInner = safetySection.inner
    local sy = -4
    local sW = textW - 16

    local badgeFs = widgets:CreateGoldFontString(sInner, 11)
    badgeFs:SetPoint("TOPLEFT", 0, sy)
    badgeFs:SetWidth(sW)
    badgeFs:SetJustifyH("LEFT")
    if inSim then
        badgeFs:SetText(GB.L("CAMPAIGN_MODE_SIM_DESC"))
    else
        badgeFs:SetTextColor(0.9, 0.45, 0.4)
        badgeFs:SetText(GB.L("CAMPAIGN_MODE_LIVE_DESC"))
    end
    sy = sy - 20

    sy = PlaceMutedRow(sInner, sy, sW, inSim and GB.L("CAMPAIGN_MODE_SIM_HINT") or GB.L("CAMPAIGN_MODE_LIVE_HINT"))
    sy = sy - 4
    sy = PlaceMutedRow(sInner, sy, sW, GB.L("CAMPAIGN_MODE_TOOLBAR_HINT"))

    return LayoutSection(safetySection, y, textW, math.abs(sy) + 8)
end

local function RenderSidebar(parent, sidebarW, bodyH, config, scheduler, onRefresh)
    local widgets = W()
    local selectedId = GetSelectedCampaignId()

    local header = widgets:CreateGoldFontString(parent, 11)
    header:SetPoint("TOPLEFT", 10, -10)
    header:SetText(GB.L("TAB_CAMPAIGNS"))

    local intro = widgets:CreateMutedFontString(parent)
    intro:SetPoint("TOPLEFT", 10, -26)
    intro:SetWidth(sidebarW - 20)
    intro:SetJustifyH("LEFT")
    intro:SetText(GB.L("CAMPAIGN_INTRO_SHORT"))

    local sy = -52
    local rowH = 48

    local function addRow(id, title, subtitle, isLive)
        local isSelected = selectedId == id
        local row = CreateFrame("Button", nil, parent)
        row:SetSize(sidebarW - 12, rowH)
        row:SetPoint("TOPLEFT", 6, sy)

        if isSelected then
            widgets:ApplyPanelBackdrop(row)
        else
            widgets:ApplyInsetBackdrop(row)
        end

        local dot = row:CreateTexture(nil, "OVERLAY")
        dot:SetSize(6, 6)
        dot:SetPoint("LEFT", 10, 0)
        widgets:ApplyDiamondTexture(dot, 6, isLive and "success" or "textMuted", isLive and 1 or 0.5)

        local titleFs = widgets:CreateSectionFontString(row)
        titleFs:SetPoint("TOPLEFT", 22, -8)
        titleFs:SetWidth(sidebarW - 34)
        titleFs:SetJustifyH("LEFT")
        if isSelected then
            titleFs:SetTextColor(widgets:RGB("gold"))
        end
        titleFs:SetText(title)

        local subFs = widgets:CreateMutedFontString(row)
        subFs:SetPoint("TOPLEFT", 22, -26)
        subFs:SetWidth(sidebarW - 34)
        subFs:SetJustifyH("LEFT")
        subFs:SetText(subtitle)

        row:SetScript("OnClick", function()
            SetSelectedCampaignId(id)
            onRefresh()
        end)
        row:SetScript("OnEnter", function()
            if not isSelected then
                widgets:ApplyPanelBackdrop(row)
            end
        end)
        row:SetScript("OnLeave", function()
            if not isSelected then
                widgets:ApplyInsetBackdrop(row)
            end
        end)

        sy = sy - rowH - 4
    end

    addRow(OVERVIEW_ID, GB.L("CAMPAIGN_OVERVIEW"), GB.L("CAMPAIGN_OVERVIEW_SUB"),
        config.enabled)

    for _, campaign in ipairs(config.list or {}) do
        addRow(
            campaign.id,
            campaign.label or campaign.id,
            CampaignSidebarSubtitle(campaign, config, scheduler),
            CampaignIsLive(campaign, config)
        )
    end
end

local function RenderHistoryBlock(content, y, textW, scheduler, ChannelsMod)
    local widgets = W()
    local section = widgets:CreateInsetSection(content, GB.L("BEACON_HISTORY"))
    local inner = section.inner
    local innerW = textW - 16
    local iy = -4

    local history = scheduler and scheduler:GetPostHistory() or {}
    if #history == 0 then
        iy = PlaceMutedRow(inner, iy, innerW, GB.L("BEACON_HISTORY_EMPTY"))
    else
        for i = 1, math.min(5, #history) do
            local entry = history[i]
            local camp = entry.campaignLabel or entry.campaignId or "?"
            local channelLabel = entry.channel or "?"
            if ChannelsMod and ChannelsMod.FormatLabel then
                channelLabel = ChannelsMod.FormatLabel(entry.channel)
            end
            local line = string.format("%s — %s %s — %s",
                widgets:FormatRelativeTime(entry.at), camp, channelLabel,
                widgets:Truncate(entry.body, 56))
            iy = PlaceMutedRow(inner, iy, innerW, line)
        end
    end

    return LayoutSection(section, y, textW, math.abs(iy) + 8)
end

local function RenderOverview(content, y, textW, config, scheduler, opts)
    local widgets = W()
    local ChannelsMod = GB.Modules.Campaigns and GB.Modules.Campaigns.Channels
    local TemplatesMod = GB.Modules.Campaigns.Templates
    local onRefresh = opts.onRefresh

    y = PlaceMutedRow(content, y, textW, GB.L("CAMPAIGN_INTRO"))

    local section = widgets:CreateInsetSection(content, GB.L("CAMPAIGN_NEXT_POSTS"))
    local inner = section.inner
    local innerW = textW - 16
    local iy = -4

    for _, campaign in ipairs(config.list or {}) do
        local line
        if not campaign.enabled then
            line = string.format("|cff7a7088%s|r — %s", campaign.label or campaign.id, GB.L("OFF"))
        elseif not config.enabled then
            line = string.format("%s — %s", campaign.label or campaign.id, GB.L("CAMPAIGNS_OFF_SHORT"))
        elseif scheduler then
            local cdSec = scheduler:GetSecondsUntilNextPost(campaign.id) or 0
            local ch = (campaign.channels and campaign.channels[1]) or "?"
            if ChannelsMod and ChannelsMod.FormatLabel then
                ch = ChannelsMod:FormatLabel(ch)
            end
            if cdSec > 0 then
                line = string.format("%s  ~%dm  [%s]",
                    campaign.label or campaign.id, math.ceil(cdSec / 60), ch)
            else
                line = string.format("%s  %s  [%s]",
                    campaign.label or campaign.id, GB.L("CAMPAIGNS_ACTIVE_SHORT"), ch)
            end
        else
            line = campaign.label or campaign.id
        end
        iy = PlaceMutedRow(inner, iy, innerW, line)
    end
    y = LayoutSection(section, y, textW, math.abs(iy) + 8)

    local previewCampaign = nil
    for _, campaign in ipairs(config.list or {}) do
        if campaign.enabled then
            previewCampaign = campaign
            break
        end
    end
    previewCampaign = previewCampaign or (config.list and config.list[1])

    local previewSection = widgets:CreateInsetSection(content, GB.L("BEACON_PREVIEW_LABEL"))
    local pInner = previewSection.inner
    local pW = textW - 16
    local previewBox = CreateFrame("Frame", nil, pInner)
    previewBox:SetSize(pW, 80)
    previewBox:SetPoint("TOPLEFT", 0, -4)
    widgets:ApplyModernSurface(previewBox, "bgPrimary", false)
    local previewFs = widgets:CreateBodyFontString(previewBox)
    previewFs:SetPoint("TOPLEFT", 10, -8)
    previewFs:SetWidth(pW - 20)
    previewFs:SetJustifyH("LEFT")
    previewFs:SetJustifyV("TOP")
    if previewCampaign then
        previewFs:SetText(BuildPreviewText(previewCampaign, config, scheduler, TemplatesMod, ChannelsMod))
    end
    y = LayoutSection(previewSection, y, textW, 92)

    y = RenderSafetySection(content, y, textW, config, onRefresh)

    return RenderHistoryBlock(content, y, textW, scheduler, ChannelsMod)
end

local function RenderCampaignEditor(content, y, textW, config, selected, scheduler, opts)
    local widgets = W()
    local ChannelsMod = GB.Modules.Campaigns and GB.Modules.Campaigns.Channels
    local TemplatesMod = GB.Modules.Campaigns.Templates
    local WindowsMod = GB.Modules.Campaigns.Windows
    local onRefresh = opts.onRefresh
    local livePreviewRefresh

    local hintFs = widgets:CreateMutedFontString(content)
    hintFs:SetWidth(textW)
    hintFs:SetJustifyH("LEFT")
    hintFs:SetPoint("TOPLEFT", 8, y)
    hintFs:SetText(CampaignTypeHint(selected))
    y = y - (hintFs:GetStringHeight() or 14) - GAP

    local msgSection = widgets:CreateInsetSection(content, GB.L("CAMPAIGN_SECTION_MESSAGE"))
    local mInner = msgSection.inner
    local my = -4
    local mW = textW - 16

    local previewLabelFs = widgets:CreateMutedFontString(mInner)
    previewLabelFs:SetPoint("TOPLEFT", 0, my)
    previewLabelFs:SetText(GB.L("CAMPAIGN_SECTION_PREVIEW"))
    my = my - 16

    local previewBox = CreateFrame("Frame", nil, mInner)
    previewBox:SetSize(mW, MESSAGE_PREVIEW_H)
    previewBox:SetPoint("TOPLEFT", 0, my)
    widgets:ApplyModernSurface(previewBox, "bgPrimary", false)
    local previewFs = widgets:CreateBodyFontString(previewBox)
    previewFs:SetPoint("TOPLEFT", 10, -8)
    previewFs:SetWidth(mW - 20)
    previewFs:SetJustifyH("LEFT")
    previewFs:SetJustifyV("TOP")

    local function refreshPreview()
        if previewFs and selected then
            previewFs:SetText(BuildPreviewText(selected, config, scheduler, TemplatesMod, ChannelsMod))
        end
    end
    livePreviewRefresh = refreshPreview
    refreshPreview()
    my = my - (MESSAGE_PREVIEW_H + 8)

    TemplatesMod:EnsureTemplates(selected)
    local templates = selected.templates or {}
    local activeTpl = TemplatesMod:GetActive(selected)
    local activeTplBox = nil

    my = PlaceGoldRow(mInner, my, mW, GB.L("CAMPAIGN_PRESETS_TITLE"))

    local presetRows = 1
    local px, rowY = 0, 0
    local presetHost = CreateFrame("Frame", nil, mInner)
    presetHost:SetSize(mW, 26)
    presetHost:SetPoint("TOPLEFT", 0, my)

    for _, tpl in ipairs(templates) do
        local name = tpl.label or tpl.id or "?"
        local btnW = math.min(mW, math.max(52, (#name * 6) + 14))
        if px > 0 and (px + btnW) > mW then
            px = 0
            rowY = rowY - 26
            presetRows = presetRows + 1
        end
        local isActive = tpl.id == selected.activeTemplateId
        local pill = widgets:CreateButton(presetHost, btnW, 22, name, function()
            TemplatesMod:SetActive(selected, tpl.id)
            MarkCampaignsDirty()
            onRefresh()
        end, isActive and "primary" or "ghost")
        pill:SetPoint("TOPLEFT", px, rowY)
        px = px + btnW + 4
    end
    presetHost:SetHeight(math.max(24, presetRows * 26))
    my = my - (presetRows * 26) - 4

    if selected.rotateTemplates then
        my = PlaceMutedRow(mInner, my, mW, GB.L("CAMPAIGN_PRESETS_ROTATE_HINT"))
    end
    my = PlaceMutedRow(mInner, my, mW, GB.L("CAMPAIGN_PRESETS_SHARE_HINT"))

    if activeTpl then
        local presetNameLabel = widgets:CreateMutedFontString(mInner)
        presetNameLabel:SetPoint("TOPLEFT", 0, my)
        presetNameLabel:SetText(GB.L("CAMPAIGN_PRESET_NAME"))
        my = my - 16

        local nameBox = widgets:CreateEditBox(mInner, mW, 22)
        nameBox:SetPoint("TOPLEFT", 0, my)
        nameBox:SetText(activeTpl.label or activeTpl.id or "")
        nameBox:SetScript("OnTextChanged", function(self)
            activeTpl.label = self:GetText() or activeTpl.id
            MarkCampaignsDirty()
        end)
        nameBox:SetScript("OnEnterPressed", function(self)
            activeTpl.label = self:GetText() or activeTpl.id
            self:ClearFocus()
            MarkCampaignsDirty()
            onRefresh()
        end)
        my = my - 28

        my = PlaceGoldRow(mInner, my, mW, GB.L("CAMPAIGN_TEMPLATE_EDIT"))

        local bodyBox = widgets:CreateMultilineEditBox(mInner, mW, MESSAGE_BODY_H)
        bodyBox:SetPoint("TOPLEFT", 0, my)
        bodyBox:SetText(activeTpl.body or "")
        bodyBox:SetScript("OnEditFocusGained", function()
            activeTplBox = bodyBox
        end)
        bodyBox:SetScript("OnTextChanged", function(self)
            activeTpl.body = self:GetText() or ""
            MarkCampaignsDirty()
            refreshPreview()
        end)
        activeTplBox = bodyBox
        my = my - (MESSAGE_BODY_H + 6)

        local phRow = CreateFrame("Frame", nil, mInner)
        phRow:SetSize(mW, 22)
        phRow:SetPoint("TOPLEFT", 0, my)
        local PLACEHOLDER_TOKENS = {
            "{guild}", "{contact}", "{player}", "{realm}",
            "{raid_time}", "{needs_short}", "{addon_name}",
        }
        local phx = 0
        for _, token in ipairs(PLACEHOLDER_TOKENS) do
            local phBtn = widgets:CreateButton(phRow, math.max(48, #token * 5 + 10), 20, token, function()
                if not activeTplBox then
                    return
                end
                activeTplBox:SetText((activeTplBox:GetText() or "") .. token)
                activeTplBox:SetFocus()
            end, "ghost")
            phBtn:SetPoint("LEFT", phx, 0)
            phx = phx + phBtn:GetWidth() + 2
        end
        my = my - 26

        local actRow = CreateFrame("Frame", nil, mInner)
        actRow:SetSize(mW, 24)
        actRow:SetPoint("TOPLEFT", 0, my)
        local ax = 0
        local function placeAct(btn)
            btn:SetPoint("LEFT", ax, 0)
            ax = ax + btn:GetWidth() + 6
        end

        placeAct(widgets:CreateButton(actRow, 88, 22, GB.L("CAMPAIGN_PRESET_NEW"), function()
            local tpl = TemplatesMod:AddPreset(selected, { body = activeTpl.body or "" })
            if tpl then
                TemplatesMod:SetActive(selected, tpl.id)
                MarkCampaignsDirty()
                onRefresh()
            end
        end, "ghost"))

        placeAct(widgets:CreateButton(actRow, 88, 22, GB.L("CAMPAIGN_PRESET_DUPLICATE"), function()
            local tpl = TemplatesMod:DuplicatePreset(selected, activeTpl.id)
            if tpl then
                TemplatesMod:SetActive(selected, tpl.id)
                MarkCampaignsDirty()
                onRefresh()
            end
        end, "ghost"))

        local canDelete = TemplatesMod:CanRemovePreset(selected, activeTpl.id)
        local delBtn = widgets:CreateButton(actRow, 88, 22, GB.L("CAMPAIGN_PRESET_DELETE"), function()
            local ok, reason = TemplatesMod:RemovePreset(selected, activeTpl.id)
            if ok then
                MarkCampaignsDirty()
                onRefresh()
            elseif reason == "default" then
                GB.API:Print(GB.L("CAMPAIGN_PRESET_DEFAULT_PROTECTED"))
            else
                GB.API:Print(GB.L("CAMPAIGN_PRESET_DELETE_BLOCKED"))
            end
        end, "ghost")
        if not canDelete then
            delBtn:SetAlpha(0.45)
            delBtn:EnableMouse(false)
        end
        placeAct(delBtn)
        my = my - 30
    end

    y = LayoutSection(msgSection, y, textW, math.abs(my) + 8)

    local schedSection = widgets:CreateInsetSection(content, GB.L("CAMPAIGN_SECTION_SCHEDULE"))
    local sInner = schedSection.inner
    local innerW = textW - 16
    local sy = -4

    local campEnable = widgets:CreateCheckbox(sInner, GB.L("CAMPAIGN_ENABLE"), selected.enabled == true, function(checked)
        selected.enabled = checked
        if scheduler then
            if checked and config.enabled then
                scheduler:RestartCampaign(selected.id)
            else
                scheduler:CancelCampaignTimer(selected.id)
            end
        end
        if livePreviewRefresh then
            livePreviewRefresh()
        end
        onRefresh()
    end)
    campEnable:SetPoint("TOPLEFT", 0, sy)
    sy = sy - 24

    local schedRow = CreateFrame("Frame", nil, sInner)
    schedRow:SetSize(innerW, 24)
    schedRow:SetPoint("TOPLEFT", 0, sy)
    local intLabel = widgets:CreateMutedFontString(schedRow)
    intLabel:SetPoint("LEFT", 0, 0)
    intLabel:SetText(GB.L("CAMPAIGN_INTERVAL"))
    local intervalBox = widgets:CreateEditBox(schedRow, 44, 22)
    intervalBox:SetPoint("LEFT", intLabel, "RIGHT", 6, 0)
    intervalBox:SetNumeric(true)
    intervalBox:SetText(tostring(selected.intervalMinutes or 15))
    intervalBox:SetScript("OnEnterPressed", function(self)
        selected.intervalMinutes = math.max(1, tonumber(self:GetText()) or 15)
        if scheduler and config.enabled and selected.enabled then
            scheduler:RestartCampaign(selected.id)
        end
        self:ClearFocus()
    end)
    local maxLabel = widgets:CreateMutedFontString(schedRow)
    maxLabel:SetPoint("LEFT", intervalBox, "RIGHT", 16, 0)
    maxLabel:SetText(GB.L("CAMPAIGN_MAX_POSTS"))
    local maxBox = widgets:CreateEditBox(schedRow, 44, 22)
    maxBox:SetPoint("LEFT", maxLabel, "RIGHT", 6, 0)
    maxBox:SetNumeric(true)
    maxBox:SetText(tostring((selected.antiSpam or {}).maxPostsPerDay or 8))
    maxBox:SetScript("OnEnterPressed", function(self)
        selected.antiSpam = selected.antiSpam or {}
        selected.antiSpam.maxPostsPerDay = math.max(1, tonumber(self:GetText()) or 8)
        self:ClearFocus()
    end)
    sy = sy - 28

    selected.window = selected.window or { mode = "always" }
    local winLabel = widgets:CreateMutedFontString(sInner)
    winLabel:SetPoint("TOPLEFT", 0, sy)
    winLabel:SetText(GB.L("CAMPAIGN_WINDOW"))
    sy = sy - 18

    local winRow = CreateFrame("Frame", nil, sInner)
    winRow:SetSize(innerW, 24)
    winRow:SetPoint("TOPLEFT", 0, sy)
    local function setMode(mode)
        selected.window.mode = mode
        onRefresh()
    end
    local btnAlways = widgets:CreateButton(winRow, 68, 22, GB.L("WINDOW_ALWAYS_SHORT"), function()
        setMode("always")
    end, selected.window.mode == "always" and "primary" or "ghost")
    btnAlways:SetPoint("LEFT", 0, 0)
    local btnDaily = widgets:CreateButton(winRow, 68, 22, GB.L("WINDOW_DAILY_SHORT"), function()
        setMode("daily")
    end, selected.window.mode == "daily" and "primary" or "ghost")
    btnDaily:SetPoint("LEFT", btnAlways, "RIGHT", 4, 0)
    local btnRaid = widgets:CreateButton(winRow, 76, 22, GB.L("WINDOW_RAID_SHORT"), function()
        setMode("raid_calendar")
    end, selected.window.mode == "raid_calendar" and "primary" or "ghost")
    btnRaid:SetPoint("LEFT", btnDaily, "RIGHT", 4, 0)
    sy = sy - 28

    if selected.window.mode == "daily" then
        local dailyRow = CreateFrame("Frame", nil, sInner)
        dailyRow:SetSize(innerW, 22)
        dailyRow:SetPoint("TOPLEFT", 0, sy)
        local wStartLabel = widgets:CreateMutedFontString(dailyRow)
        wStartLabel:SetPoint("LEFT", 0, 0)
        wStartLabel:SetText(GB.L("WINDOW_START"))
        local wStartBox = widgets:CreateEditBox(dailyRow, 52, 22)
        wStartBox:SetPoint("LEFT", wStartLabel, "RIGHT", 6, 0)
        wStartBox:SetText(selected.window.start or "09:00")
        wStartBox:SetScript("OnEnterPressed", function(self)
            selected.window.start = self:GetText()
            self:ClearFocus()
        end)
        local wEndLabel = widgets:CreateMutedFontString(dailyRow)
        wEndLabel:SetPoint("LEFT", wStartBox, "RIGHT", 12, 0)
        wEndLabel:SetText(GB.L("WINDOW_END"))
        local wEndBox = widgets:CreateEditBox(dailyRow, 52, 22)
        wEndBox:SetPoint("LEFT", wEndLabel, "RIGHT", 6, 0)
        wEndBox:SetText(selected.window["end"] or selected.window.stop or "23:00")
        wEndBox:SetScript("OnEnterPressed", function(self)
            selected.window["end"] = self:GetText()
            self:ClearFocus()
        end)
        sy = sy - 26
    end

    if selected.window.mode == "raid_calendar" then
        config.raidCalendar = config.raidCalendar or { raidDay = 3, windowStart = "18:30", windowEnd = "20:30" }
        local cal = config.raidCalendar
        local calRow = CreateFrame("Frame", nil, sInner)
        calRow:SetSize(innerW, 22)
        calRow:SetPoint("TOPLEFT", 0, sy)
        local calDayLabel = widgets:CreateMutedFontString(calRow)
        calDayLabel:SetPoint("LEFT", 0, 0)
        calDayLabel:SetText(GB.L("RAID_CALENDAR_DAY"))
        local calDayBox = widgets:CreateEditBox(calRow, 32, 22)
        calDayBox:SetPoint("LEFT", calDayLabel, "RIGHT", 6, 0)
        calDayBox:SetNumeric(true)
        calDayBox:SetText(tostring(cal.raidDay or 3))
        calDayBox:SetScript("OnEnterPressed", function(self)
            cal.raidDay = math.max(0, math.min(6, tonumber(self:GetText()) or 3))
            self:ClearFocus()
        end)
        local calStartLabel = widgets:CreateMutedFontString(calRow)
        calStartLabel:SetPoint("LEFT", calDayBox, "RIGHT", 10, 0)
        calStartLabel:SetText(GB.L("RAID_CALENDAR_FROM"))
        local calStartBox = widgets:CreateEditBox(calRow, 52, 22)
        calStartBox:SetPoint("LEFT", calStartLabel, "RIGHT", 4, 0)
        calStartBox:SetText(cal.windowStart or "18:30")
        calStartBox:SetScript("OnEnterPressed", function(self)
            cal.windowStart = self:GetText()
            self:ClearFocus()
        end)
        local calEndLabel = widgets:CreateMutedFontString(calRow)
        calEndLabel:SetPoint("LEFT", calStartBox, "RIGHT", 8, 0)
        calEndLabel:SetText(GB.L("RAID_CALENDAR_TO"))
        local calEndBox = widgets:CreateEditBox(calRow, 52, 22)
        calEndBox:SetPoint("LEFT", calEndLabel, "RIGHT", 4, 0)
        calEndBox:SetText(cal.windowEnd or "20:30")
        calEndBox:SetScript("OnEnterPressed", function(self)
            cal.windowEnd = self:GetText()
            self:ClearFocus()
        end)
        sy = sy - 26
    end

    if WindowsMod then
        sy = PlaceMutedRow(sInner, sy, innerW, WindowsMod:DescribeWindow(selected, config))
    end

    y = LayoutSection(schedSection, y, textW, math.abs(sy) + 8)

    selected.channels = selected.channels or {}
    local chSection = widgets:CreateInsetSection(content, GB.L("CAMPAIGN_SECTION_CHANNELS"))
    local cInner = chSection.inner
    cInner:SetClipsChildren(false)
    local cy = -4
    local cW = textW - 16
    cy = PlaceMutedRow(cInner, cy, cW, GB.L("CAMPAIGN_CHANNELS_HINT"))

    if ChannelsMod then
        ChannelsMod:Init()

        local refreshBtn = widgets:CreateButton(cInner, 150, 22, GB.L("CHANNELS_REFRESH"), function()
            ChannelsMod:RefreshDiscovery(true)
            onRefresh()
        end, "ghost")
        refreshBtn:SetPoint("TOPLEFT", 0, cy)
        cy = cy - 28

        local builtins = ChannelsMod:GetBuiltinOptions()
        if #builtins > 0 then
            cy = PlaceGoldRow(cInner, cy, cW, GB.L("CHANNELS_BUILTIN_TITLE"))
            for _, opt in ipairs(builtins) do
                local token = opt.token
                local chCb = widgets:CreateCheckbox(cInner, opt.label, ChannelsMod:HasToken(selected, token), function(checked)
                    ChannelsMod:ToggleToken(selected, token, checked)
                    refreshPreview()
                end, cW)
                chCb:SetPoint("TOPLEFT", 0, cy)
                cy = cy - 22
            end
        end

        local joined = ChannelsMod:GetJoinedOptions()
        cy = PlaceGoldRow(cInner, cy, cW, GB.L("CHANNELS_JOINED_TITLE"))
        if #joined == 0 then
            cy = PlaceMutedRow(cInner, cy, cW, GB.L("CHANNELS_NONE_HINT"))
        else
            for _, opt in ipairs(joined) do
                local token = opt.token
                local chCb = widgets:CreateCheckbox(cInner, opt.label, ChannelsMod:HasToken(selected, token), function(checked)
                    ChannelsMod:ToggleToken(selected, token, checked)
                    refreshPreview()
                end, cW)
                chCb:SetPoint("TOPLEFT", 0, cy)
                cy = cy - 22
            end
        end
    end

    local rotateCh = widgets:CreateCheckbox(cInner, GB.L("CFG_ROTATE_CHANNELS"), selected.rotateChannels == true, function(checked)
        selected.rotateChannels = checked
        refreshPreview()
    end, cW)
    rotateCh:SetPoint("TOPLEFT", 0, cy)
    cy = cy - 22

    if ChannelsMod and ChannelsMod:HasToken(selected, "guild") and (not IsInGuild or not IsInGuild()) then
        cy = PlaceMutedRow(cInner, cy, cW, GB.L("WARN_GUILD_CHANNEL"))
    end
    y = LayoutSection(chSection, y, textW, math.abs(cy) + 12)

    y = RenderSafetySection(content, y, textW, config, onRefresh)

    if selected.type == "raid_night" or selected.id == "raid_night" then
        local rosterSection = widgets:CreateInsetSection(content, GB.L("CAMPAIGN_SECTION_ROSTER"))
        local rInner = rosterSection.inner
        local ry = -4
        local rW = textW - 16
        local lineup = config.lineupTonight or {}

        local lineupEnable = widgets:CreateCheckbox(rInner, GB.L("LINEUP_ENABLE"), lineup.enabled == true, function(checked)
            lineup.enabled = checked
            if scheduler and config.enabled then
                scheduler:RestartCampaign("raid_night")
            end
            if livePreviewRefresh then
                livePreviewRefresh()
            end
            onRefresh()
        end)
        lineupEnable:SetPoint("TOPLEFT", 0, ry)
        ry = ry - 24

        local timeRow = CreateFrame("Frame", nil, rInner)
        timeRow:SetSize(rW, 22)
        timeRow:SetPoint("TOPLEFT", 0, ry)
        local timeLabel = widgets:CreateMutedFontString(timeRow)
        timeLabel:SetPoint("LEFT", 0, 0)
        timeLabel:SetText(GB.L("LINEUP_RAID_TIME"))
        local timeBox = widgets:CreateEditBox(timeRow, 52, 22)
        timeBox:SetPoint("LEFT", timeLabel, "RIGHT", 8, 0)
        timeBox:SetText(lineup.raidTime or "20:30")
        timeBox:SetScript("OnTextChanged", function(self)
            lineup.raidTime = self:GetText()
            if livePreviewRefresh then
                livePreviewRefresh()
            end
        end)
        timeBox:SetScript("OnEnterPressed", function(self)
            lineup.raidTime = self:GetText()
            self:ClearFocus()
            if livePreviewRefresh then
                livePreviewRefresh()
            end
        end)
        ry = ry - 26

        lineup.needs = lineup.needs or {}
        local needKeys = { "tank", "heal", "melee", "range" }
        local needLabels = {
            tank = GB.L("LINEUP_NEED_TANK"),
            heal = GB.L("LINEUP_NEED_HEAL"),
            melee = GB.L("LINEUP_NEED_MELEE"),
            range = GB.L("LINEUP_NEED_RANGE"),
        }
        local ncol = 0
        for _, key in ipairs(needKeys) do
            local cb = widgets:CreateCheckbox(rInner, needLabels[key], lineup.needs[key] == true, function(checked)
                lineup.needs[key] = checked
                if livePreviewRefresh then
                    livePreviewRefresh()
                end
            end)
            cb:SetPoint("TOPLEFT", ncol * 120, ry)
            ncol = ncol + 1
            if ncol >= 2 then
                ncol = 0
                ry = ry - 22
            end
        end
        if ncol > 0 then
            ry = ry - 22
        end

        local Lineup = GB.Modules.Campaigns.LineupTonight
        ry = PlaceMutedRow(rInner, ry, rW, string.format(GB.L("LINEUP_NEEDS_PREVIEW"),
            Lineup and Lineup:GetNeedsShort(config) or ""))
        y = LayoutSection(rosterSection, y, textW, math.abs(ry) + 8)
    end

    config.guardian = config.guardian or { enabled = false, officers = {}, index = 1 }
    local guardian = config.guardian
    local GuardianMod = GB.Modules.Campaigns.Guardian

    local advSection = widgets:CreateInsetSection(content, GB.L("GUARDIAN_TITLE"))
    local aInner = advSection.inner
    local ay = -2
    local aW = textW - 16

    ay = PlaceMutedRow(aInner, ay, aW, GB.L("GUARDIAN_HINT"))

    local guardEnable = widgets:CreateCheckbox(aInner, GB.L("GUARDIAN_ENABLE"), guardian.enabled == true, function(checked)
        guardian.enabled = checked
        if livePreviewRefresh then
            livePreviewRefresh()
        end
    end)
    guardEnable:SetPoint("TOPLEFT", 0, ay)
    ay = ay - 20

    local officersLabelFs = widgets:CreateMutedFontString(aInner)
    officersLabelFs:SetPoint("TOPLEFT", 0, ay)
    officersLabelFs:SetWidth(aW)
    officersLabelFs:SetJustifyH("LEFT")
    officersLabelFs:SetText(GB.L("GUARDIAN_OFFICERS"))
    ay = ay - 14
    local officersBox = widgets:CreateEditBox(aInner, aW, 22)
    officersBox:SetPoint("TOPLEFT", 0, ay)
    officersBox:SetText(GuardianMod and GuardianMod:FormatOfficersList(guardian.officers) or "")
    officersBox:SetScript("OnTextChanged", function(self)
        if GuardianMod then
            guardian.officers = GuardianMod:ParseOfficersList(self:GetText())
        end
        if livePreviewRefresh then
            livePreviewRefresh()
        end
    end)
    officersBox:SetScript("OnEnterPressed", function(self)
        if GuardianMod then
            guardian.officers = GuardianMod:ParseOfficersList(self:GetText())
        end
        self:ClearFocus()
        if livePreviewRefresh then
            livePreviewRefresh()
        end
    end)
    ay = ay - 26

    local contactNow = GuardianMod and GuardianMod:ResolveContact(config) or "?"
    ay = PlaceMutedRow(aInner, ay, aW, string.format(GB.L("GUARDIAN_CONTACT_NOW"), contactNow))
    y = LayoutSection(advSection, y, textW, math.abs(ay) + 8)

    return RenderHistoryBlock(content, y, textW, scheduler, ChannelsMod)
end

function View:Render(parent, opts)
    opts = opts or {}
    local SoloSetup = GB.Modules.Campaigns and GB.Modules.Campaigns.SoloSetup
    if SoloSetup then
        SoloSetup:EnsureCurrent()
    end
    local widgets = W()
    if not parent or not widgets then
        return
    end

    local ui = GetUI()
    if parent._gbCampaignScroll and parent._gbCampaignScroll.GetVerticalScroll then
        ui.campaignDetailScroll = parent._gbCampaignScroll:GetVerticalScroll() or 0
    end

    ClearChildren(parent)

    local config = GetCampaignConfig()
    if not config then
        return
    end

    local ChannelsMod = GB.Modules.Campaigns and GB.Modules.Campaigns.Channels
    if ChannelsMod and ChannelsMod.RefreshDiscovery then
        ChannelsMod:RefreshDiscovery()
    end

    local scheduler = GetScheduler()
    local selected = GetSelectedCampaign()
    local selectedId = GetSelectedCampaignId()
    local innerW = opts.innerW or 660
    local bodyH = opts.bodyH or 360
    local onRefresh = opts.onRefresh or function() end

    local sidebarW = math.floor(innerW * SIDEBAR_RATIO)
    local detailW = innerW - sidebarW - 9

    local sidebar = CreateFrame("Frame", nil, parent)
    sidebar:SetSize(sidebarW, bodyH)
    sidebar:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
    widgets:ApplyModernSurface(sidebar, "bgSecondary", false)

    local divider = widgets:CreateDivider(parent, bodyH, true)
    divider:SetPoint("TOPLEFT", sidebar, "TOPRIGHT", 4, 0)

    local detail = CreateFrame("Frame", nil, parent)
    detail:SetSize(detailW, bodyH)
    detail:SetPoint("TOPLEFT", sidebar, "TOPRIGHT", 9, 0)
    widgets:ApplyModernSurface(detail, "bgElevated", true)

    RenderSidebar(sidebar, sidebarW, bodyH, config, scheduler, onRefresh)
    RenderToolbar(detail, detailW, config, selected, opts)
    RenderModeBanner(detail, detailW, config, onRefresh)

    local scrollTop = TOOLBAR_H + MODE_BANNER_H + 4
    local scrollH = bodyH - scrollTop - 2
    local detailScroll = widgets:CreateScrollArea(detail, detailW - 4, scrollH)
    detailScroll:SetPoint("TOPLEFT", detail, "TOPLEFT", 2, -scrollTop)
    local content = detailScroll.content
    local textW = detailW - 36

    local y = -8
    if selectedId == OVERVIEW_ID or not selected then
        y = RenderOverview(content, y, textW, config, scheduler, opts)
    else
        y = RenderCampaignEditor(content, y, textW, config, selected, scheduler, opts)
    end

    local contentH = math.max(40, math.abs(y) + 24)
    content:SetHeight(contentH)
    if detailScroll.UpdateContentHeight then
        detailScroll:UpdateContentHeight(contentH)
    end

    parent._gbCampaignScroll = detailScroll
    local savedScroll = ui.campaignDetailScroll
    if savedScroll and savedScroll > 0 and detailScroll.SetVerticalScroll then
        C_Timer.After(0, function()
            if detailScroll and detailScroll.SetVerticalScroll then
                local maxV = detailScroll:GetVerticalScrollRange() or 0
                detailScroll:SetVerticalScroll(math.min(savedScroll, maxV))
            end
        end)
    end

    local wizard = GB.UI.CampaignWizard
    if wizard and wizard.MaybeShow then
        C_Timer.After(0.05, function()
            if wizard and wizard.MaybeShow then
                wizard:MaybeShow()
            end
        end)
    end
end
