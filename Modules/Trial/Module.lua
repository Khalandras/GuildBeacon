local GB = GuildBeacon
local M = GB.Modules.Trial or {}
GB.Modules.Trial = M

local Module = {}
M.Module = Module

function Module:OnInitialize()
end

function Module:OnEnable()
end

function Module:OnDisable()
end

function Module:GetMeta()
    return {
        name = "Trial",
        defaultEnabled = true,
        OnInitialize = function() Module:OnInitialize() end,
        OnEnable = function() Module:OnEnable() end,
        OnDisable = function() Module:OnDisable() end,
    }
end
