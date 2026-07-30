--- Essential settings for Lite dashboard (scroll section).

local GB = GuildBeacon
local View = {}
GB.UI.LiteSettingsView = View

local function W()
    return GB.UI and GB.UI.Widgets
end

local function GetCampaignConfig()
    local store = GB.Modules.Campaigns and GB.Modules.Campaigns.Store
    return store and store:GetGlobal()
end

local function GetScheduler()
    return GB.Modules.Campaigns and GB.Modules.Campaigns.Scheduler
end

function View:HasChannel(guildCampaign, token)
    local ChannelsMod = GB.Modules.Campaigns and GB.Modules.Campaigns.Channels
    if ChannelsMod then
        return ChannelsMod:HasToken(guildCampaign, token)
    end
    for _, ch in ipairs(guildCampaign.channels or {}) do
        if ch == token then
            return true
        end
    end
    return false
end

function View:ToggleChannel(guildCampaign, token, enabled)
    local ChannelsMod = GB.Modules.Campaigns and GB.Modules.Campaigns.Channels
    if ChannelsMod then
        ChannelsMod:ToggleToken(guildCampaign, token, enabled)
        return
    end
    local channels = guildCampaign.channels or {}
    local idx
    for i, ch in ipairs(channels) do
        if ch == token then
            idx = i
            break
        end
    end
    if enabled and not idx then
        channels[#channels + 1] = token
    elseif not enabled and idx then
        table.remove(channels, idx)
    end
    guildCampaign.channels = channels
end

function View:Render(parent, opts)
    opts = opts or {}
    local widgets = W()
    if not parent or not widgets then
        return 0
    end

    local config = GB.API:GetModuleConfig()
    local campaigns = GetCampaignConfig()
    local guildCampaign = campaigns and campaigns.list and campaigns.list[1]
    local innerW = opts.innerW or 600
    local ChannelsMod = GB.Modules.Campaigns and GB.Modules.Campaigns.Channels

    local y = 0

    local function advance(h)
        y = y - h - 6
    end

    local function place(widget, h)
        widget:ClearAllPoints()
        widget:SetPoint("TOPLEFT", 0, y)
        advance(h or 22)
    end

    local title = widgets:CreateGoldFontString(parent, 13)
    title:SetText(GB.L("LITE_SETTINGS_TITLE"))
    place(title, 18)

    local inboxTitle = widgets:CreateGoldFontString(parent, 11)
    inboxTitle:SetText(GB.L("SETTINGS_INBOX"))
    place(inboxTitle, 16)

    local cbWhisper = widgets:CreateCheckbox(parent, GB.L("CFG_CAPTURE_WHISPERS"), config.inbox.captureWhispers, function(c)
        config.inbox.captureWhispers = c
    end)
    place(cbWhisper, 22)

    local cbGuildChat = widgets:CreateCheckbox(parent, GB.L("CFG_CAPTURE_GUILD"), config.inbox.captureGuildChat, function(c)
        config.inbox.captureGuildChat = c
    end)
    place(cbGuildChat, 22)

    local cbRio = widgets:CreateCheckbox(parent, GB.L("CFG_RIO_ENRICH"), config.candidates.enrichRaiderIO, function(c)
        config.candidates.enrichRaiderIO = c
    end)
    place(cbRio, 22)

    config.recruitment = config.recruitment or {}
    local rec = config.recruitment
    local discordLabel = widgets:CreateMutedFontString(parent)
    discordLabel:SetWidth(innerW - 16)
    discordLabel:SetJustifyH("LEFT")
    discordLabel:SetText(GB.L("CFG_DISCORD_INVITE"))
    place(discordLabel, 14)
    local discordBox = widgets:CreateEditBox(parent, innerW - 16, 22)
    discordBox:SetText(rec.discordInviteUrl or "")
    discordBox:SetScript("OnEnterPressed", function(self)
        rec.discordInviteUrl = self:GetText() or ""
        self:ClearFocus()
    end)
    discordBox:SetScript("OnEditFocusLost", function(self)
        rec.discordInviteUrl = self:GetText() or ""
    end)
    place(discordBox, 22)
    local discordHint = widgets:CreateMutedFontString(parent)
    discordHint:SetWidth(innerW - 16)
    discordHint:SetJustifyH("LEFT")
    discordHint:SetText(GB.L("CFG_DISCORD_INVITE_HINT"))
    place(discordHint, 28)

    if campaigns then
        local campTitle = widgets:CreateGoldFontString(parent, 11)
        campTitle:SetText(GB.L("SETTINGS_CAMPAIGNS"))
        place(campTitle, 16)

        campaigns.guildDisplayName = campaigns.guildDisplayName or ""
        local TemplatesMod = GB.Modules.Campaigns and GB.Modules.Campaigns.Templates

        local guildLabel = widgets:CreateMutedFontString(parent)
        guildLabel:SetWidth(innerW - 16)
        guildLabel:SetJustifyH("LEFT")
        guildLabel:SetText(GB.L("CFG_GUILD_DISPLAY_NAME"))
        place(guildLabel, 14)

        local guildBox = widgets:CreateEditBox(parent, innerW - 16, 22)
        guildBox:SetText(campaigns.guildDisplayName or "")
        guildBox:SetScript("OnTextChanged", function(self)
            local cleaned = TemplatesMod and TemplatesMod.SanitizeGuildTag and TemplatesMod:SanitizeGuildTag(self:GetText())
                or (self:GetText() or "")
            if cleaned ~= (self:GetText() or "") then
                self:SetText(cleaned)
                return
            end
            campaigns.guildDisplayName = cleaned
        end)
        guildBox:SetScript("OnEnterPressed", function(self)
            campaigns.guildDisplayName = TemplatesMod and TemplatesMod.SanitizeGuildTag
                and TemplatesMod:SanitizeGuildTag(self:GetText()) or (self:GetText() or "")
            self:SetText(campaigns.guildDisplayName)
            self:ClearFocus()
        end)
        guildBox:SetScript("OnEditFocusLost", function(self)
            campaigns.guildDisplayName = TemplatesMod and TemplatesMod.SanitizeGuildTag
                and TemplatesMod:SanitizeGuildTag(self:GetText()) or (self:GetText() or "")
            self:SetText(campaigns.guildDisplayName)
        end)
        place(guildBox, 22)

        local guildHint = widgets:CreateMutedFontString(parent)
        guildHint:SetWidth(innerW - 16)
        guildHint:SetJustifyH("LEFT")
        guildHint:SetText(GB.L("CFG_GUILD_DISPLAY_HINT"))
        place(guildHint, 28)

        local dryHint = widgets:CreateMutedFontString(parent)
        dryHint:SetWidth(innerW - 16)
        dryHint:SetJustifyH("LEFT")
        dryHint:SetText(GB.L("CAMPAIGN_MODE_SETTINGS_HINT"))
        place(dryHint, 36)

        local cbOfficer = widgets:CreateCheckbox(parent, GB.L("CFG_OFFICER_ONLY"), campaigns.onlyWhenOfficer, function(c)
            campaigns.onlyWhenOfficer = c
        end)
        place(cbOfficer, 22)

        local cbPause = widgets:CreateCheckbox(parent, GB.L("CFG_PAUSE_INSTANCE"), campaigns.pauseInInstance, function(c)
            campaigns.pauseInInstance = c
        end)
        place(cbPause, 22)

        local cbShadow = widgets:CreateCheckbox(parent, GB.L("CFG_SHADOW_OFFICER"), campaigns.shadowOfficer == true, function(c)
            campaigns.shadowOfficer = c
        end)
        place(cbShadow, 22)

        local leaderLabel = widgets:CreateMutedFontString(parent)
        leaderLabel:SetWidth(innerW - 16)
        leaderLabel:SetJustifyH("LEFT")
        leaderLabel:SetText(GB.L("CFG_BEACON_LEADER"))
        place(leaderLabel, 14)

        local BeaconLeader = GB.Modules.Campaigns and GB.Modules.Campaigns.BeaconLeader
        local leaderBox = widgets:CreateEditBox(parent, innerW - 16, 22)
        leaderBox:SetText((BeaconLeader and BeaconLeader:GetLeader()) or campaigns.beaconLeader or "")
        leaderBox:SetScript("OnEnterPressed", function(self)
            local val = self:GetText() or ""
            campaigns.beaconLeader = val
            if BeaconLeader and BeaconLeader.SetLeader then
                BeaconLeader:SetLeader(val)
            end
            self:ClearFocus()
        end)
        leaderBox:SetScript("OnEditFocusLost", function(self)
            local val = self:GetText() or ""
            campaigns.beaconLeader = val
            if BeaconLeader and BeaconLeader.SetLeader then
                BeaconLeader:SetLeader(val)
            end
        end)
        place(leaderBox, 22)

        local leaderHint = widgets:CreateMutedFontString(parent)
        leaderHint:SetWidth(innerW - 16)
        leaderHint:SetJustifyH("LEFT")
        leaderHint:SetText(GB.L("CFG_BEACON_LEADER_HINT"))
        place(leaderHint, 28)

        local meBtn = widgets:CreateButton(parent, 140, 22, GB.L("CFG_BEACON_LEADER_ME"), function()
            if BeaconLeader and BeaconLeader.GetPlayerKey then
                local key = BeaconLeader:GetPlayerKey()
                if key then
                    leaderBox:SetText(key)
                    campaigns.beaconLeader = key
                    BeaconLeader:SetLeader(key)
                    GB.API:Print(GB.L("CFG_BEACON_LEADER_SET"), key)
                end
            end
        end, "ghost")
        place(meBtn, 24)

        if guildCampaign then
            local cbRotate = widgets:CreateCheckbox(parent, GB.L("CFG_ROTATE_TEMPLATES"), guildCampaign.rotateTemplates, function(c)
                guildCampaign.rotateTemplates = c
            end)
            place(cbRotate, 22)

            if ChannelsMod then
                ChannelsMod:Init()
                local refreshBtn = widgets:CreateButton(parent, 150, 22, GB.L("CHANNELS_REFRESH"), function()
                    local ch = GB.Modules.Campaigns and GB.Modules.Campaigns.Channels
                    if ch and ch.RefreshDiscovery then
                        ch:RefreshDiscovery(true)
                    end
                    if opts.onRefreshChannels then
                        opts.onRefreshChannels()
                    end
                end, "ghost")
                place(refreshBtn, 24)

                local builtins = ChannelsMod:GetBuiltinOptions()
                if #builtins > 0 then
                    local builtTitle = widgets:CreateGoldFontString(parent, 11)
                    builtTitle:SetText(GB.L("CHANNELS_BUILTIN_TITLE"))
                    place(builtTitle, 16)
                    for _, opt in ipairs(builtins) do
                        local cb = widgets:CreateCheckbox(parent, opt.label, self:HasChannel(guildCampaign, opt.token), function(c)
                            self:ToggleChannel(guildCampaign, opt.token, c)
                        end, innerW - 16)
                        place(cb, 22)
                    end
                end

                local joinedTitle = widgets:CreateGoldFontString(parent, 11)
                joinedTitle:SetText(GB.L("CHANNELS_JOINED_TITLE"))
                place(joinedTitle, 16)
                local joined = ChannelsMod:GetJoinedOptions()
                if #joined == 0 then
                    local hint = widgets:CreateMutedFontString(parent)
                    hint:SetWidth(innerW - 16)
                    hint:SetJustifyH("LEFT")
                    hint:SetText(GB.L("CHANNELS_NONE_HINT"))
                    place(hint, 28)
                else
                    for _, opt in ipairs(joined) do
                        local cb = widgets:CreateCheckbox(parent, opt.label, self:HasChannel(guildCampaign, opt.token), function(c)
                            self:ToggleChannel(guildCampaign, opt.token, c)
                        end, innerW - 16)
                        place(cb, 22)
                    end
                end
            end
        end

        local gs = GB.Internal.GuildStore
        if gs and gs:IsOfficer() then
            local helpersHost = CreateFrame("Frame", nil, parent)
            helpersHost:SetWidth(innerW - 16)
            local helpersView = GB.UI.CampaignHelpersView
            local helpersH = 100
            if helpersView and helpersView.Render then
                helpersH = helpersView:Render(helpersHost, {
                    innerW = innerW - 16,
                    campaigns = campaigns,
                    onRefresh = opts.onRefresh,
                }) or 100
            end
            helpersHost:SetHeight(helpersH)
            place(helpersHost, helpersH)
        end
    end

    local appearTitle = widgets:CreateGoldFontString(parent, 11)
    appearTitle:SetText(GB.L("SETTINGS_APPEARANCE"))
    place(appearTitle, 16)

    local ui = config.ui
    local themeRow = CreateFrame("Frame", nil, parent)
    themeRow:SetSize(innerW - 16, 24)
    place(themeRow, 24)
    local themeLabel = widgets:CreateMutedFontString(themeRow)
    themeLabel:SetPoint("LEFT", 0, 0)
    themeLabel:SetText(GB.L("SETTINGS_THEME"))
    local btnDefault = widgets:CreateButton(themeRow, 72, 22, GB.L("THEME_DEFAULT"), function()
        if GB.Internal.Branding and GB.Internal.Branding.SetTheme then
            GB.Internal.Branding:SetTheme("default")
        end
        if opts.onRefresh then
            opts.onRefresh()
        end
    end, (ui.theme or "default") == "default" and "primary" or "ghost")
    btnDefault:SetPoint("LEFT", themeLabel, "RIGHT", 8, 0)
    local btnNox = widgets:CreateButton(themeRow, 56, 22, GB.L("THEME_NOX"), function()
        if GB.Internal.Branding and GB.Internal.Branding.SetTheme then
            GB.Internal.Branding:SetTheme("nox")
        end
        if opts.onRefresh then
            opts.onRefresh()
        end
    end, ui.theme == "nox" and "primary" or "ghost")
    btnNox:SetPoint("LEFT", btnDefault, "RIGHT", 4, 0)

    local footerLabel = widgets:CreateMutedFontString(parent)
    footerLabel:SetText(GB.L("SETTINGS_FOOTER_URL"))
    place(footerLabel, 14)
    local footerBox = widgets:CreateEditBox(parent, innerW - 16, 22)
    footerBox:SetText(ui.footerUrl or "")
    footerBox:SetScript("OnEnterPressed", function(self)
        ui.footerUrl = self:GetText() or ""
        self:ClearFocus()
    end)
    footerBox:SetScript("OnEditFocusLost", function(self)
        ui.footerUrl = self:GetText() or ""
    end)
    place(footerBox, 22)

    local cbMinimap = widgets:CreateCheckbox(parent, GB.L("SETTINGS_MINIMAP_HIDE"), ui.minimapHide, function(c)
        ui.minimapHide = c
        if GB.UI.MinimapButton and GB.UI.MinimapButton.Refresh then
            GB.UI.MinimapButton:Refresh()
        end
    end)
    place(cbMinimap, 22)

    local comfortTitle = widgets:CreateGoldFontString(parent, 11)
    comfortTitle:SetText(GB.L("SETTINGS_COMFORT"))
    place(comfortTitle, 16)

    local cbSound = widgets:CreateCheckbox(parent, GB.L("CFG_SOUND_WHISPER"), config.inbox.soundOnWhisper, function(c)
        config.inbox.soundOnWhisper = c
    end)
    place(cbSound, 22)

    if campaigns then
        local cbQuiet = widgets:CreateCheckbox(parent, GB.L("CFG_QUIET_MODE"), campaigns.quietMode, function(c)
            campaigns.quietMode = c
        end)
        place(cbQuiet, 22)
    end

    local diagTitle = widgets:CreateGoldFontString(parent, 11)
    diagTitle:SetText(GB.L("SETTINGS_DIAG_TITLE"))
    place(diagTitle, 16)

    local diagHint = widgets:CreateMutedFontString(parent)
    diagHint:SetWidth(innerW - 16)
    diagHint:SetJustifyH("LEFT")
    diagHint:SetText(GB.L("SETTINGS_DIAG_HINT"))
    place(diagHint, 28)

    local runBtn = widgets:CreateButton(parent, 160, 24, GB.L("SETTINGS_RUN_TESTS"), function()
        local harness = GB.Internal and GB.Internal.TestHarness
        if harness and harness.RunSelf then
            harness:RunSelf()
        elseif GB.API then
            GB.API:Print(GB.L("SETTINGS_DIAG_UNAVAILABLE"))
        end
    end, "ghost")
    place(runBtn, 26)

    local guidedHost = CreateFrame("Frame", nil, parent)
    guidedHost:SetWidth(innerW - 16)
    local guided = GB.UI.GuidedTestsPanel
    local guidedH = 120
    if guided and guided.Render then
        guidedH = guided:Render(guidedHost, { innerW = innerW - 16 }) or 120
    end
    guidedHost:SetHeight(guidedH)
    place(guidedHost, guidedH)

    return math.abs(y) + 8
end
