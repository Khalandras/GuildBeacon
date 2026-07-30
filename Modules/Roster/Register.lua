local GB = GuildBeacon
local M = GB.Modules.Roster
if M and M.Module and GB.Internal.ModuleManager then
    GB.Internal.ModuleManager:Register(M.Module:GetMeta())
end
