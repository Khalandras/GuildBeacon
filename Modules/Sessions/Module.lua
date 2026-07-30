local GB = GuildBeacon
local M = GB.Modules.Sessions or {}
GB.Modules.Sessions = M

local Module = {}
M.Module = Module

function Module:GetMeta()
    return {
        name = "Sessions",
        defaultEnabled = false,
        OnInitialize = function() end,
        OnEnable = function() end,
        OnDisable = function() end,
    }
end
