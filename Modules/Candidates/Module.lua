--- Candidates module lifecycle.

local GB = GuildBeacon
local M = GB.Modules.Candidates or {}
GB.Modules.Candidates = M

local Module = {}
M.Module = Module

function Module:OnInitialize()
    self.api = GB.API
end

function Module:OnEnable()
    local inspect = M.Inspect
    if inspect and inspect.Init then
        inspect:Init()
    end
    local bus = GB.Internal.EventBus
    if bus then
        bus:Subscribe(Module, "GUILDBEACON_INBOX_MESSAGE", function()
            if GB.UI.Dashboard and GB.UI.Dashboard.frame and GB.UI.Dashboard.frame:IsShown() then
                GB.UI.Dashboard:Refresh()
            end
            if GB.UI.DashboardLite and GB.UI.DashboardLite:IsShown() then
                GB.UI.DashboardLite:Refresh()
            end
        end)
        bus:Subscribe(Module, "GUILDBEACON_CANDIDATE_UPDATED", function()
            if GB.UI.Dashboard and GB.UI.Dashboard.frame and GB.UI.Dashboard.frame:IsShown() then
                GB.UI.Dashboard:Refresh()
            end
            if GB.UI.DashboardLite and GB.UI.DashboardLite:IsShown() then
                GB.UI.DashboardLite:Refresh()
            end
        end)
    end
    if Module.staleTicker then
        Module.staleTicker:Cancel()
    end
    Module.staleTicker = C_Timer.NewTicker(3600, function()
        local recruitment = M.Recruitment
        if recruitment and recruitment.MaybeRemindStale then
            recruitment:MaybeRemindStale()
        end
    end)
    C_Timer.After(45, function()
        local recruitment = M.Recruitment
        if recruitment and recruitment.MaybeRemindStale then
            recruitment:MaybeRemindStale()
        end
    end)
end

function Module:OnDisable()
    local bus = GB.Internal.EventBus
    if bus then
        bus:UnsubscribeAll(Module)
    end
    if Module.staleTicker then
        Module.staleTicker:Cancel()
        Module.staleTicker = nil
    end
    local inspect = M.Inspect
    if inspect and inspect.Shutdown then
        inspect:Shutdown()
    end
end

function Module:GetMeta()
    return {
        name = "Candidates",
        defaultEnabled = true,
        OnInitialize = function(meta) Module:OnInitialize(meta) end,
        OnEnable = function(meta) Module:OnEnable(meta) end,
        OnDisable = function(meta) Module:OnDisable(meta) end,
    }
end
