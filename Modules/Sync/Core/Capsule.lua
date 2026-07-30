--- Tier capsule souvenir export (MVP).

local GB = GuildBeacon
local Capsule = {}
GB.Modules.Sync.Capsule = Capsule

function Capsule:Build()
    local cand = GB.Modules.Candidates and GB.Modules.Candidates.Store
    local roster = GB.Modules.Roster and GB.Modules.Roster.Store
    local sessions = GB.Modules.Sessions and GB.Modules.Sessions.Store
    local stats = cand and cand:GetStats() or {}
    local rosterCount = roster and #roster:ListByStatus() or 0
    local gs = GB.Internal.GuildStore
    local guildKey = gs and gs:GetGuildKey() or nil
    local guildName = IsInGuild() and GetGuildInfo("player") or nil

    return {
        kind = "tier_capsule",
        createdAt = time(),
        guildKey = guildKey,
        guildName = guildName,
        addonVersion = GB.Version,
        snapshot = {
            candidatesTotal = stats.total or 0,
            trial = stats.trial or 0,
            accepted = stats.accepted or 0,
            rosterMembers = rosterCount,
            sessionsActive = sessions and sessions:CountActive() or 0,
        },
        note = GB.L("CAPSULE_NOTE"),
    }
end
