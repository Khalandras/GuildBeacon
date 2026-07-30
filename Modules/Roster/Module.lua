local GB = GuildBeacon
local M = GB.Modules.Roster or {}
GB.Modules.Roster = M

local Module = {}
M.Module = Module

function Module:GetMeta()
    return {
        name = "Roster",
        defaultEnabled = true,
        OnInitialize = function() end,
        OnEnable = function() end,
        OnDisable = function() end,
    }
end
