local GB = GuildBeacon
local M = GB.Modules.Community or {}
GB.Modules.Community = M

local Module = {}
M.Module = Module

function Module:GetMeta()
    return {
        name = "Community",
        defaultEnabled = false,
        OnInitialize = function()
            if M.Store and M.Store.EnsureDefaults then
                M.Store:EnsureDefaults()
            end
        end,
        OnEnable = function() end,
        OnDisable = function() end,
    }
end
