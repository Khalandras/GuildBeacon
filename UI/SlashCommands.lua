--- Slash commands.

local GB = GuildBeacon
GB.UI = GB.UI or {}

local SlashCommands = {}
GB.UI.SlashCommands = SlashCommands

local function PrintHelp()
    GB.API:Print(GB.L("CMD_HELP"))
end

local function CmdStatus()
    local api = GB.API
    local stats = GB.Modules.Candidates.Store and GB.Modules.Candidates.Store:GetStats()
    GB.API:Print(GB.L("STATUS_HEADER"),
        api:GetModuleState("Campaigns") or "n/a",
        api:GetModuleState("Inbox") or "n/a",
        api:GetModuleState("Candidates") or "n/a")
    if stats then
        GB.API:Print(GB.L("CANDIDATES_STATS"), stats.total, stats.new, stats.trial)
    end
end

local function CmdBeacon(sub)
    sub = (sub or ""):lower()
    local store = GB.Modules.Campaigns and GB.Modules.Campaigns.Store
    local config = store and store:GetGlobal()
    local scheduler = GB.Modules.Campaigns and GB.Modules.Campaigns.Scheduler
    if not config then
        return
    end
    if sub == "start" then
        config.enabled = true
        local guild = store:GetCampaign("guild")
        if guild then
            guild.enabled = true
        end
        GB.API:EnableModule("Campaigns")
        if scheduler then
            scheduler:Start()
        end
        GB.API:Print(GB.L("BEACON_STARTED"))
    elseif sub == "stop" then
        config.enabled = false
        if scheduler then
            scheduler:Stop()
        end
        GB.API:DisableModule("Campaigns")
        GB.API:Print(GB.L("BEACON_STOPPED"))
    elseif sub == "preview" then
        if scheduler then
            GB.API:Print(GB.L("BEACON_PREVIEW"), scheduler:Preview())
        end
    elseif sub == "now" then
        if scheduler then
            local dash = GB.UI.Dashboard
            if dash and not dash:CanPostLive() then
                GB.API:Print(GB.L("TEST_LIVE_BLOCKED"))
                return
            end
            local ok, reason = scheduler:PostNow()
            if ok then
                GB.API:Print(config.dryRun and GB.L("TEST_DRY_TICK_DONE") or GB.L("BEACON_POSTED"))
            elseif reason and scheduler.ExplainFailure then
                GB.API:Print(scheduler:ExplainFailure(reason))
            end
        end
    else
        PrintHelp()
    end
end

local function CmdRefresh()
    local lite = GB.UI.DashboardLite
    local dash = GB.UI.Dashboard
    if lite and lite.frame and lite.frame:IsShown() then
        lite:Refresh()
        GB.API:Print(GB.L("REFRESH_DONE"))
        return
    end
    if dash and dash.frame and dash.frame:IsShown() then
        dash:Refresh()
        GB.API:Print(GB.L("REFRESH_DONE"))
        return
    end
    GB.API:Print(GB.L("REFRESH_NO_UI"))
end

local function CmdRio(rest)
    local enrich = GB.Modules.Candidates and GB.Modules.Candidates.Enrichment
    if not enrich or not enrich:IsAvailable() then
        GB.API:Print(GB.L("TEST_RIO_MISSING"))
        return
    end
    local name, realm = rest:match("^(%S+)%s+(%S+)$")
    if not name then
        name = rest ~= "" and rest or nil
    end
    local fullKey
    if name and name:find("-", 1, true) and (not realm or realm == "") then
        fullKey = name
        local W = GB.UI and GB.UI.Widgets
        if W and W.ParseNameRealm then
            name, realm = W:ParseNameRealm(name)
        else
            name, realm = name:match("^([^%-]+)%-(.+)$")
        end
    end
    if not fullKey and name and realm then
        fullKey = name .. "-" .. realm
    end
    local data = enrich:Fetch(name, realm, fullKey)
    if not data then
        local ok, profile = pcall(RaiderIO.GetProfile, fullKey or name, realm)
        if ok and profile then
            GB.API:Print("RIO %s-%s : success=%s score=%s", name or "?", realm or "?", tostring(profile.success), tostring(enrich:ExtractScore(profile)))
        else
            GB.API:Print(GB.L("TEST_RIO_NONE"), name or "?", realm or "")
        end
        return
    end
    GB.API:Print(GB.L("TEST_RIO_OK"), name, data.score or 0, data.raidShort or data.raid or GB.L("NO_RAID_DATA"))
end

local function CmdReload()
    GB.API:Print(GB.L("RELOAD_UI_HINT"))
    ReloadUI()
end

local function CmdHelp()
    GB.API:Print(GB.L("HELP_TITLE"))
    GB.API:Print(GB.L("HELP_GB"))
    GB.API:Print(GB.L("HELP_EXPORT"))
    GB.API:Print(GB.L("HELP_IMPORT"))
    GB.API:Print(GB.L("HELP_REFER"))
    GB.API:Print(GB.L("HELP_BEACON"))
    GB.API:Print(GB.L("HELP_MEMBRE"))
    GB.API:Print(GB.L("HELP_BRIEF"))
    GB.API:Print(GB.L("HELP_MERCI"))
    GB.API:Print(GB.L("HELP_SYNC"))
    GB.API:Print(GB.L("HELP_REFRESH"))
    GB.API:Print(GB.L("HELP_RELOAD"))
    GB.API:Print(GB.L("HELP_ISSUES"))
end

local function CmdMembre(rest)
    local tab = rest ~= "" and rest or nil
    if GB.UI.MemberPortal and GB.UI.MemberPortal.Open then
        GB.UI.MemberPortal:Open(tab)
    else
        GB.API:Print(GB.L("PORTAL_MISSING"))
    end
end

local function CmdBrief()
    if GB.UI.BriefPopup and GB.UI.BriefPopup.Show then
        GB.UI.BriefPopup:Show()
    else
        GB.API:Print(GB.L("BRIEF_MISSING"))
    end
end

local function CmdMerci(rest)
    rest = TrimInput(rest)
    local toName, message = rest:match("^(%S+)%s*(.*)$")
    if not toName then
        GB.API:Print(GB.L("MERCI_USAGE"))
        return
    end
    local community = GB.Modules.Community and GB.Modules.Community.Store
    if community and community.AddThank(toName, TrimInput(message)) then
        GB.API:Print(GB.L("MERCI_DONE"), toName)
    else
        GB.API:Print(GB.L("MERCI_FAIL"))
    end
end

local function CmdExport()
    if GB.UI.SyncSettingsView and GB.UI.SyncSettingsView.DoExport then
        GB.UI.SyncSettingsView.DoExport()
        return
    end
    local serializer = GB.Modules.Sync and GB.Modules.Sync.Serializer
    local json
    if serializer and serializer.ToJSON then
        json = serializer:ToJSON()
        local meta = GB.Modules.Sync and GB.Modules.Sync.KhalandrasMeta
        if meta then
            meta:RecordExport()
        end
    else
        local store = GB.Modules.Candidates.Store
        json = store and store:ExportJSON()
    end
    if json and C_ChatInfo and C_ChatInfo.CopyChatLine then
        C_ChatInfo.CopyChatLine(json)
        local label = serializer and serializer.GetSchemaLabel and serializer:GetSchemaLabel() or "v3"
        GB.API:Print(GB.L("EXPORT_DONE_SCHEMA"), label)
    else
        GB.API:Print(GB.L("EXPORT_FAIL"))
    end
end

local function CmdImport()
    if GB.UI.ImportDialog and GB.UI.ImportDialog.Open then
        GB.UI.ImportDialog:Open()
    else
        GB.API:Print(GB.L("IMPORT_FAIL"), "no_ui")
    end
end

local function CmdRefer(rest)
    rest = TrimInput(rest)
    local friend = rest:match("^(%S+)")
    if not friend then
        GB.API:Print(GB.L("REFER_USAGE"))
        return
    end
    local note = rest:sub(#friend + 2)
    note = TrimInput(note)
    local ambassador = UnitName("player")
    local realm = GetRealmName()
    if ambassador and realm and realm ~= "" then
        ambassador = ambassador .. "-" .. realm
    end
    local amb = GB.Modules.Candidates.Ambassador
    if not amb then
        GB.API:Print(GB.L("IMPORT_FAIL"), "ambassador")
        return
    end
    local ok, result = amb:CreateReferral(ambassador, friend, note)
    if ok then
        GB.API:Print(GB.L("REFER_DONE"), result)
    else
        GB.API:Print(GB.L("REFER_FAIL"), tostring(result))
    end
end

local function SlashError(message)
    local text = tostring(message or "unknown error")
    if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
        DEFAULT_CHAT_FRAME:AddMessage("|cffff4444GuildBeacon /gb:|r " .. text)
    end
end

local function TrimInput(text)
    text = text or ""
    if strtrim then
        return strtrim(text)
    end
    return text:match("^%s*(.-)%s*$") or ""
end

local function GetUIMode()
    if not GB.API or not GB.API.GetModuleConfig then
        return "lite"
    end
    local cfg = GB.API:GetModuleConfig()
    if not cfg or not cfg.ui then
        return "lite"
    end
    return cfg.ui.dashboardMode or "lite"
end

local function OpenLite(tab)
    if not GB.UI.DashboardLite then
        SlashError(GB.L("DASHBOARD_MISSING"))
        return false
    end
    if GB.UI.Dashboard and GB.UI.Dashboard.frame and GB.UI.Dashboard.frame:IsShown() then
        GB.UI.Dashboard.frame:Hide()
    end
    if not GB.UI.DashboardLite:Open(tab) then
        SlashError(GB.L("DASHBOARD_OPEN_FAIL"))
        return false
    end
    return true
end

local function OpenNox(tab)
    if not GB.UI.Dashboard then
        SlashError(GB.L("DASHBOARD_MISSING"))
        return false
    end
    if GB.UI.DashboardLite and GB.UI.DashboardLite:IsShown() then
        GB.UI.DashboardLite:Hide()
    end
    local ok, err = pcall(function()
        if not GB.UI.Dashboard:TryOpen(tab) then
            error(GB.L("DASHBOARD_OPEN_FAIL"))
        end
    end)
    if not ok then
        SlashError(err)
        return false
    end
    if not GB.UI.Dashboard:IsContentVisible() then
        GB.UI.Dashboard.frame:Hide()
        GB.API:Print(GB.L("UI_FALLBACK_LITE"))
        return OpenLite(tab)
    end
    return true
end

local function OpenDashboard(tab)
    local mode = GetUIMode()
    if mode == "lite" then
        OpenLite(tab)
        return
    end
    if mode == "nox" then
        OpenNox(tab)
        return
    end
    -- auto: try Nox, fallback Lite
    if OpenNox(tab) then
        return
    end
    OpenLite(tab)
end

SlashCommands.OpenDashboard = OpenDashboard

function SlashCommands:Handle(input)
    local cmd, rest = input:match("^(%S*)%s*(.*)$")
    cmd = (cmd or ""):lower()
    rest = rest or ""

    if cmd == "" then
        local ok, err = pcall(function()
            OpenDashboard("applications")
        end)
        if not ok then
            SlashError(err)
        end
    elseif cmd == "help" or cmd == "?" then
        CmdHelp()
    elseif cmd == "config" then
        OpenDashboard("settings")
    elseif cmd == "dashboard" or cmd == "dash" then
        OpenDashboard("applications")
    elseif cmd == "status" then
        CmdStatus()
    elseif cmd == "beacon" or cmd == "campaigns" or cmd == "campagnes" then
        local sub = rest:match("^(%S*)")
        CmdBeacon(sub)
    elseif cmd == "inbox" then
        local store = GB.Modules.Candidates.Store
        if store then
            GB.API:Print("Inbox: %d messages", #store:GetMessages())
        end
        local ui = GB.API:GetModuleConfig().ui
        ui.applicationFilter = "to_handle"
        OpenDashboard("applications")
    elseif cmd == "candidates" or cmd == "candidats" or cmd == "applications" or cmd == "candidatures" then
        local ui = GB.API:GetModuleConfig().ui
        ui.applicationFilter = "active"
        OpenDashboard("applications")
    elseif cmd == "tests" or cmd == "test" then
        local ui = GB.API:GetModuleConfig().ui
        ui.diagnosticsOpen = true
        OpenDashboard("settings")
    elseif cmd == "resetui" then
        if GB.UI.Dashboard then
            GB.UI.Dashboard:ResetUI()
            GB.API:Print(GB.L("RESETUI_DONE"))
        end
    elseif cmd == "lite" then
        local ui = GB.API:GetModuleConfig().ui
        ui.dashboardMode = "lite"
        OpenLite(rest ~= "" and rest or "triage")
        GB.API:Print(GB.L("UI_MODE_LITE"))
    elseif cmd == "nox" then
        local ui = GB.API:GetModuleConfig().ui
        ui.dashboardMode = "nox"
        OpenNox(rest ~= "" and rest or "triage")
        GB.API:Print(GB.L("UI_MODE_NOX"))
    elseif cmd == "debugui" then
        if GB.UI.Dashboard and GB.UI.Dashboard.DebugUI then
            GB.UI.Dashboard:DebugUI()
        end
        GB.API:Print(GB.L("UI_MODE_LABEL") .. ": " .. GetUIMode())
    elseif cmd == "export" then
        CmdExport()
    elseif cmd == "import" then
        CmdImport()
    elseif cmd == "refer" or cmd == "parrain" then
        CmdRefer(rest)
    elseif cmd == "membre" or cmd == "member" then
        CmdMembre(rest)
    elseif cmd == "brief" then
        CmdBrief()
    elseif cmd == "merci" or cmd == "thanks" then
        CmdMerci(rest)
    elseif cmd == "overview" or cmd == "synthese" or cmd == "synthèse" then
        OpenDashboard("applications")
    elseif cmd == "sync" then
        local ui = GB.API:GetModuleConfig().ui
        ui.syncPanelOpen = true
        OpenDashboard("settings")
    elseif cmd == "refresh" or cmd == "rafraichir" then
        CmdRefresh()
    elseif cmd == "reload" or cmd == "recharger" then
        CmdReload()
    elseif cmd == "rio" then
        CmdRio(rest)
    else
        GB.API:Print(GB.L("CMD_UNKNOWN"), GB.L("CMD_HELP"))
    end
end

function SlashCommands:Initialize()
    SLASH_GUILDBEACON1 = "/guildbeacon"
    SLASH_GUILDBEACON2 = "/gb"
    SLASH_GUILDBEACON3 = "/gm"
    SlashCmdList.GUILDBEACON = function(msg)
        local ok, err = pcall(function()
            SlashCommands:Handle(TrimInput(msg))
        end)
        if not ok then
            SlashError(err)
        end
    end
end

SlashCommands:Initialize()
