--- Template rendering, rotation and conditions.

local GB = GuildBeacon
local Templates = {}
GB.Modules.Campaigns.Templates = Templates

local LineupTonight = GB.Modules.Campaigns.LineupTonight

local MAX_GUILD_TAG_LEN = 48

local function LooksLikeTemplateText(s)
    if type(s) ~= "string" or s == "" then
        return false
    end
    if #s > MAX_GUILD_TAG_LEN then
        return true
    end
    if s:find("{", 1, true) or s:find("}", 1, true) then
        return true
    end
    if s:find("|", 1, true) or s:find("\n", 1, true) then
        return true
    end
    return false
end

local function ReplaceToken(body, token, value)
    value = tostring(value or "")
    value = value:gsub("%%", "%%%%")
    local pattern = token:gsub("([%(%)%.%+%-%*%?%[%]%^%$%%])", "%%%1")
    return body:gsub(pattern, value)
end

local function ResolveGuildName(globalConfig)
    globalConfig = globalConfig or {}
    if IsInGuild and IsInGuild() then
        local guild = GetGuildInfo("player")
        if guild and guild ~= "" then
            return guild
        end
    end
    local display = globalConfig.guildDisplayName
    if display and display ~= "" and not LooksLikeTemplateText(display) then
        return display
    end
    if GB.L then
        return GB.L("GUILD_FALLBACK")
    end
    return "Recruitment"
end

function Templates:SanitizeGuildTag(value)
    if type(value) ~= "string" then
        return ""
    end
    value = strtrim(value)
    if value == "" or LooksLikeTemplateText(value) then
        return ""
    end
    if #value > MAX_GUILD_TAG_LEN then
        return value:sub(1, MAX_GUILD_TAG_LEN)
    end
    return value
end

Templates.ResolveGuildName = ResolveGuildName

local WEEKDAY_NAMES = {
    frFR = { "Dimanche", "Lundi", "Mardi", "Mercredi", "Jeudi", "Vendredi", "Samedi" },
    enUS = { "Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday" },
}

local function GetLocaleKey()
    local locale = GetLocale and GetLocale() or "enUS"
    if locale == "frFR" then
        return "frFR"
    end
    return "enUS"
end

function Templates:ConditionsPass(template, campaign, globalConfig)
    local cond = template.conditions
    if not cond then
        return true
    end
    if cond.rosterFull and not LineupTonight:IsRosterFull(globalConfig) then
        return false
    end
    if cond.rosterNotFull and LineupTonight:IsRosterFull(globalConfig) then
        return false
    end
    if cond.needsRole then
        local needs = LineupTonight:Ensure(globalConfig).needs
        if not needs[cond.needsRole] then
            return false
        end
    end
    if cond.campaignType and campaign.type ~= cond.campaignType then
        return false
    end
    return true
end

function Templates:Render(body, globalConfig, campaign)
    if not body then
        return ""
    end
    globalConfig = globalConfig or GB.Modules.Campaigns.Store:GetGlobal()
    campaign = campaign or {}
    local lineup = LineupTonight:Ensure(globalConfig)
    local guild = ResolveGuildName(globalConfig)
    local player = UnitName("player") or ""
    local realm = GetRealmName() or ""
    local _, classFile = UnitClass("player")
    local class = classFile or ""
    local contact
    local Guardian = GB.Modules.Campaigns.Guardian
    if Guardian and Guardian.ResolveContact then
        contact = Guardian:ResolveContact(globalConfig)
    else
        contact = globalConfig.contact
        if contact == nil or contact == "" then
            contact = player
        end
    end
    if globalConfig.shadowOfficer then
        player = contact
    end
    local raidTime = lineup.raidTime or "20:30"
    local wday = tonumber(date("%w")) + 1
    local weekdayTable = WEEKDAY_NAMES[GetLocaleKey()] or WEEKDAY_NAMES.enUS
    local raidDay = weekdayTable[wday] or ""

    body = ReplaceToken(body, "{guild}", guild)
    body = ReplaceToken(body, "{player}", player)
    body = ReplaceToken(body, "{realm}", realm)
    body = ReplaceToken(body, "{class}", class)
    body = ReplaceToken(body, "{contact}", contact)
    body = ReplaceToken(body, "{raid_time}", raidTime)
    body = ReplaceToken(body, "{raid_day}", raidDay)
    body = ReplaceToken(body, "{raid_name}", globalConfig.raidName or "")
    body = ReplaceToken(body, "{needs}", LineupTonight:GetNeedsList(globalConfig))
    body = ReplaceToken(body, "{needs_short}", LineupTonight:GetNeedsShort(globalConfig))
    body = ReplaceToken(body, "{addon_name}", GB.ADDON_NAME or "GuildBeacon")
    body = ReplaceToken(body, "{addon_url}", globalConfig.addonUrl or "")
    return body
end

function Templates:GetById(campaign, id)
    for _, template in ipairs(campaign.templates or {}) do
        if template.id == id then
            return template
        end
    end
end

function Templates:EnsureTemplates(campaign)
    if not campaign then
        return
    end
    campaign.templates = campaign.templates or {}
    if #campaign.templates == 0 then
        campaign.templates[1] = {
            id = "default",
            label = GB.L and GB.L("CAMPAIGN_PRESET_DEFAULT") or "Default",
            body = "",
        }
    end
    for i, tpl in ipairs(campaign.templates) do
        if not tpl.id or tpl.id == "" then
            tpl.id = "preset" .. i
        end
        if not tpl.label or tpl.label == "" then
            tpl.label = tpl.id
        end
        tpl.body = tpl.body or ""
    end
    if not campaign.activeTemplateId or not self:GetById(campaign, campaign.activeTemplateId) then
        campaign.activeTemplateId = campaign.templates[1].id
    end
end

function Templates:GetActive(campaign)
    self:EnsureTemplates(campaign)
    return self:GetById(campaign, campaign.activeTemplateId) or campaign.templates[1]
end

function Templates:SetActive(campaign, id)
    self:EnsureTemplates(campaign)
    if self:GetById(campaign, id) then
        campaign.activeTemplateId = id
        return true
    end
    return false
end

function Templates:NewPresetId(campaign)
    self:EnsureTemplates(campaign)
    local n = 1
    while self:GetById(campaign, "preset" .. n) do
        n = n + 1
    end
    return "preset" .. n
end

function Templates:AddPreset(campaign, opts)
    self:EnsureTemplates(campaign)
    opts = opts or {}
    local id = opts.id or self:NewPresetId(campaign)
    if self:GetById(campaign, id) then
        return nil
    end
    local tpl = {
        id = id,
        label = opts.label or string.format(GB.L("CAMPAIGN_PRESET_UNTITLED"), #campaign.templates + 1),
        body = opts.body or "",
        conditions = opts.conditions,
    }
    campaign.templates[#campaign.templates + 1] = tpl
    return tpl
end

function Templates:DuplicatePreset(campaign, id)
    local src = self:GetById(campaign, id)
    if not src then
        return nil
    end
    local copyLabel = string.format(GB.L("CAMPAIGN_PRESET_COPY_FMT"), src.label or src.id or "")
    return self:AddPreset(campaign, {
        label = copyLabel,
        body = src.body or "",
        conditions = src.conditions,
    })
end

function Templates:CanRemovePreset(campaign, id)
    self:EnsureTemplates(campaign)
    if #campaign.templates <= 1 then
        return false, "last"
    end
    if id == "default" then
        return false, "default"
    end
    if not self:GetById(campaign, id) then
        return false, "missing"
    end
    return true
end

function Templates:RemovePreset(campaign, id)
    local ok, reason = self:CanRemovePreset(campaign, id)
    if not ok then
        return false, reason
    end
    for i, tpl in ipairs(campaign.templates) do
        if tpl.id == id then
            table.remove(campaign.templates, i)
            if campaign.activeTemplateId == id then
                campaign.activeTemplateId = campaign.templates[1].id
            end
            local idx = campaign.state and campaign.state.templateIndex
            if idx and idx > #campaign.templates then
                campaign.state.templateIndex = 1
            end
            return true
        end
    end
    return false, "missing"
end

function Templates:TouchShared()
    local gs = GB.Internal and GB.Internal.GuildStore
    if gs and gs.TouchMeta then
        gs:TouchMeta()
    end
end

function Templates:Pick(campaign, globalConfig)
    local list = campaign.templates or {}
    if #list == 0 then
        return nil
    end
    globalConfig = globalConfig or GB.Modules.Campaigns.Store:GetGlobal()
    campaign.state = campaign.state or {}

    if campaign.rotateTemplates then
        local startIdx = campaign.state.templateIndex or 1
        if startIdx > #list or startIdx < 1 then
            startIdx = 1
        end
        for attempt = 1, #list do
            local idx = ((startIdx + attempt - 2) % #list) + 1
            local template = list[idx]
            if self:ConditionsPass(template, campaign, globalConfig) then
                campaign.state.templateIndex = (idx % #list) + 1
                return template
            end
        end
        return nil
    end

    local fixed = self:GetById(campaign, campaign.activeTemplateId)
    if fixed and self:ConditionsPass(fixed, campaign, globalConfig) then
        return fixed
    end

    for _, template in ipairs(list) do
        if self:ConditionsPass(template, campaign, globalConfig) then
            return template
        end
    end
    return nil
end

function Templates:PickChannel(campaign)
    local list = campaign.channels or {}
    if #list == 0 then
        return nil
    end
    campaign.state = campaign.state or {}
    if campaign.rotateChannels then
        local idx = campaign.state.channelIndex or 1
        if idx > #list then
            idx = 1
        end
        local channel = list[idx]
        campaign.state.channelIndex = (idx % #list) + 1
        return channel
    end
    return list[1]
end

function Templates:PreviewNext(campaign, globalConfig)
    globalConfig = globalConfig or GB.Modules.Campaigns.Store:GetGlobal()
    local saved = {
        templateIndex = campaign.state and campaign.state.templateIndex,
        channelIndex = campaign.state and campaign.state.channelIndex,
    }
    local template = self:Pick(campaign, globalConfig)
    local channel = self:PickChannel(campaign)
    if campaign.state then
        campaign.state.templateIndex = saved.templateIndex
        campaign.state.channelIndex = saved.channelIndex
    end
    if not template then
        return "", channel, campaign.id
    end
    return self:Render(template.body, globalConfig, campaign), channel, campaign.id
end
