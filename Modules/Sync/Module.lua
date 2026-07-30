local GB = GuildBeacon
local M = GB.Modules.Sync or {}
GB.Modules.Sync = M

local Module = {}
M.Module = Module

local ticker

function Module:GetMeta()
    return {
        name = "Sync",
        defaultEnabled = true,
        OnInitialize = function()
            local meta = M.KhalandrasMeta
            if meta and meta.GetConfig then
                meta:GetConfig()
            end
        end,
        OnEnable = function()
            if ticker then
                ticker:Cancel()
            end
            ticker = C_Timer.NewTicker(3600, function()
                local reminder = M.Reminder
                if reminder and reminder.Tick then
                    reminder:Tick()
                end
            end)
            C_Timer.After(30, function()
                local reminder = M.Reminder
                if reminder and reminder.Tick then
                    reminder:Tick()
                end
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
