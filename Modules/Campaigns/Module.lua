--- Campaigns module lifecycle.

local GB = GuildBeacon
local M = GB.Modules.Campaigns or {}
GB.Modules.Campaigns = M

local Module = {}
M.Module = Module

function Module:OnInitialize()
    self.api = GB.API
    if M.Store then
        M.Store:Ensure()
    end
    if M.SoloSetup then
        M.SoloSetup:EnsureCurrent()
    end
end

function Module:OnEnable()
    if M.Channels and M.Channels.Init then
        M.Channels:Init()
    end
    if M.Scheduler then
        M.Scheduler:Start()
    end
end

function Module:OnDisable()
    if M.Scheduler then
        M.Scheduler:Stop()
    end
    if M.Channels and M.Channels.Shutdown then
        M.Channels:Shutdown()
    end
end

function Module:OnProfileChanged()
    if M.Scheduler then
        M.Scheduler:Start()
    end
end

function Module:GetMeta()
    return {
        name = "Campaigns",
        defaultEnabled = false,
        OnInitialize = function(meta) Module:OnInitialize(meta) end,
        OnEnable = function(meta) Module:OnEnable(meta) end,
        OnDisable = function(meta) Module:OnDisable(meta) end,
        OnProfileChanged = function(meta) Module:OnProfileChanged(meta) end,
    }
end

GB.Modules.Beacon = M
