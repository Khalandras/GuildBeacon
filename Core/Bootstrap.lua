--- Startup sequence.

local GB = GuildBeacon
local Internal = GB.Internal
local API = GB.API

local Bootstrap = {}
Internal.Bootstrap = Bootstrap

local bootFrame
local initialized = false
local playerLoggedIn = false

function Bootstrap:Start(addonName)
    if bootFrame then
        return
    end
    bootFrame = CreateFrame("Frame")
    bootFrame:RegisterEvent("ADDON_LOADED")
    bootFrame:RegisterEvent("PLAYER_LOGIN")
    bootFrame:SetScript("OnEvent", function(_, event, ...)
        if event == "ADDON_LOADED" then
            local loaded = ...
            if loaded ~= addonName and loaded ~= (GB.ADDON_NAME or "GuildBeacon") then
                return
            end
            Bootstrap:OnAddonLoaded()
        elseif event == "PLAYER_LOGIN" then
            Bootstrap:OnPlayerLogin()
        end
    end)
end

local function SafeInitDashboard()
    if not GB.UI or not GB.UI.Dashboard then
        return
    end
    local ok, err = pcall(GB.UI.Dashboard.Initialize, GB.UI.Dashboard)
    if not ok and Internal.Logger then
        Internal.Logger:Log(Internal.Logger.LEVEL.ERROR, "Dashboard", "Initialize failed: %s", GB.SafeToString(err))
    end
end

function Bootstrap:OnAddonLoaded()
    if initialized then
        return
    end
    if GB.UI and GB.UI.Widgets and GB.UI.Widgets.HideAllDashboardFrames then
        GB.UI.Widgets:HideAllDashboardFrames()
    end
    Internal.ProfileManager:Initialize()
    Internal.Logger:Initialize()
    Internal.EventBus:Initialize()
    Internal.ModuleManager:Initialize()
    if GB.UI and GB.UI.SlashCommands then
        GB.UI.SlashCommands:Initialize()
    end
    SafeInitDashboard()
    initialized = true
end

function Bootstrap:OnPlayerLogin()
    if playerLoggedIn then
        return
    end
    playerLoggedIn = true
    Internal.ProfileManager:EnsureProfileForPlayer()
    if Internal.GuildStore and Internal.GuildStore.MigrateProfile then
        Internal.GuildStore:MigrateProfile(GB.API:GetProfile())
    end
    if GB.Modules.Campaigns and GB.Modules.Campaigns.SoloSetup then
        GB.Modules.Campaigns.SoloSetup:EnsureCurrent()
    end
    if GB.UI and GB.UI.Widgets and GB.UI.Widgets.ApplyTheme then
        GB.UI.Widgets:ApplyTheme()
    end
    if GB.UI and GB.UI.SlashCommands and not SlashCmdList.GUILDBEACON then
        GB.UI.SlashCommands:Initialize()
    end
    if not initialized then
        Bootstrap:OnAddonLoaded()
    end
    API:Print(GB.L("ADDON_LOADED"), GB.ADDON_NAME or "GuildBeacon", GB.Version or "?")
    if GB.WIDGETS_BUILD then
        API:Print("|cff6b6178Widgets build:|r %s", GB.WIDGETS_BUILD)
    end
    if GB.UI and GB.UI.Widgets and GB.UI.Widgets.PurgeLegacyDashboardFrames then
        GB.UI.Widgets:PurgeLegacyDashboardFrames()
    end
    if GB.UI and GB.UI.Widgets and GB.UI.Widgets.HideAllDashboardFrames then
        GB.UI.Widgets:HideAllDashboardFrames()
    end
    local ui = API:GetModuleConfig().ui
    if ui and ui.dashboardMode then
        API:Print("|cff6b6178UI mode:|r %s", ui.dashboardMode)
    end
    if GB.UI.Onboarding and GB.UI.Onboarding.MaybeShow then
        C_Timer.After(2, function()
            GB.UI.Onboarding:MaybeShow()
        end)
    end
    if GB.UI.MinimapButton and GB.UI.MinimapButton.Initialize then
        GB.UI.MinimapButton:Initialize()
    end
    if GB.UI.MemberOnboarding and GB.UI.MemberOnboarding.MaybeShow then
        C_Timer.After(3, function()
            GB.UI.MemberOnboarding:MaybeShow()
        end)
    end
    if GB.Modules.Campaigns and GB.Modules.Campaigns.CampaignAccess then
        C_Timer.After(4, function()
            GB.Modules.Campaigns.CampaignAccess:NotifyHelperOnLogin()
        end)
    end
    if ui and not ui.showLegacyModules then
        for _, modName in ipairs({ "Community", "Sessions", "Brief", "MemberPortal" }) do
            API:DisableModule(modName)
        end
    end
    if GB.Modules.Candidates and GB.Modules.Candidates.Ownership then
        C_Timer.After(5, function()
            GB.Modules.Candidates.Ownership:MaybeRemindFollowUps()
        end)
    end
    API:Print(GB.L("TYPE_HELP"))
end
