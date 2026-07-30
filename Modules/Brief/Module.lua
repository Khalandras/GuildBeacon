local GB = GuildBeacon
local M = GB.Modules.Brief or {}
GB.Modules.Brief = M

local Module = {}
M.Module = Module

local ticker

local function IsOfficer()
    if not IsInGuild() then
        return false
    end
    local rank = select(3, GetGuildInfo("player"))
    return rank ~= nil and rank <= 2
end

function Module:ShouldShowBrief()
    if not IsOfficer() then
        return false
    end
    local cfg = GB.API:GetModuleConfig()
    if cfg.brief and cfg.brief.enabled == false then
        return false
    end
    local ui = cfg.ui or {}
    local today = date("%Y-%m-%d")
    if ui.briefLastShown == today then
        return false
    end
    local campStore = GB.Modules.Campaigns and GB.Modules.Campaigns.Store
    local windows = GB.Modules.Campaigns and GB.Modules.Campaigns.Windows
    if not campStore or not windows then
        return false
    end
    local global = campStore:GetGlobal()
    if not global or not windows:IsRaidDay(global) then
        return false
    end
    local cal = global.raidCalendar or {}
    local startMin = windows:ParseMinutes(cal.windowStart or "18:30")
    local now = windows:MinutesNow()
    return now >= startMin and now <= (startMin + 120)
end

function Module:MaybeShow()
    if not self:ShouldShowBrief() then
        return
    end
    if GB.UI.BriefPopup and GB.UI.BriefPopup.Show then
        GB.UI.BriefPopup:Show()
        GB.API:GetModuleConfig().ui.briefLastShown = date("%Y-%m-%d")
    end
end

function Module:GetMeta()
    return {
        name = "Brief",
        defaultEnabled = false,
        OnInitialize = function() end,
        OnEnable = function()
            if ticker then
                ticker:Cancel()
            end
            ticker = C_Timer.NewTicker(300, function()
                Module:MaybeShow()
            end)
            C_Timer.After(10, function()
                Module:MaybeShow()
            end)
        end,
        OnDisable = function()
            if ticker then
                ticker:Cancel()
                ticker = nil
            end
        end,
    }
end
