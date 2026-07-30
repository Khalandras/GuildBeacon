local GB = GuildBeacon
local M = GB.Modules.MemberPortal or {}
GB.Modules.MemberPortal = M

local Module = {}
M.Module = Module

function Module:IsOfficer()
    if not IsInGuild() then
        return false
    end
    local rank = select(3, GetGuildInfo("player"))
    return rank ~= nil and rank <= 2
end

function Module:Open()
    if GB.UI.MemberPortal and GB.UI.MemberPortal.Open then
        GB.UI.MemberPortal:Open()
        return true
    end
    return false
end

function Module:GetMeta()
    return {
        name = "MemberPortal",
        defaultEnabled = false,
        OnInitialize = function() end,
        OnEnable = function() end,
        OnDisable = function() end,
    }
end
