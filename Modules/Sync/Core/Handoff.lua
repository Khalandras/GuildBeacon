--- Officer handoff pack — full snapshot + succession checklist.

local GB = GuildBeacon
GB.Modules.Sync = GB.Modules.Sync or {}
local Handoff = {}
GB.Modules.Sync.Handoff = Handoff

function Handoff:Build()
    local serializer = GB.Modules.Sync and GB.Modules.Sync.Serializer
    local cand = GB.Modules.Candidates and GB.Modules.Candidates.Store
    local ownership = GB.Modules.Candidates and GB.Modules.Candidates.Ownership
    local stats = cand and cand.GetStats and cand:GetStats() or {}
    local snapshot = serializer and serializer:BuildSnapshot() or {}
    local player = UnitName("player")
    local realm = GetRealmName()

    return {
        kind = "guildbeacon_handoff",
        handoffVersion = 2,
        createdAt = time(),
        exportedBy = player,
        realm = realm,
        addonVersion = GB.Version,
        summary = {
            new = stats.new or 0,
            trial = stats.trial or 0,
            accepted = stats.accepted or 0,
            unread = cand and cand.GetUnreadCount and cand:GetUnreadCount() or 0,
            unassigned = ownership and ownership.CountUnassigned and ownership:CountUnassigned(cand) or 0,
            followUpsDue = ownership and ownership.CountFollowUpsDue and ownership:CountFollowUpsDue(cand) or 0,
        },
        checklist = {
            GB.L("HANDOFF_CHECK_1"),
            GB.L("HANDOFF_CHECK_2"),
            GB.L("HANDOFF_CHECK_5"),
            GB.L("HANDOFF_CHECK_3"),
            GB.L("HANDOFF_CHECK_4"),
        },
        snapshot = snapshot,
    }
end

function Handoff:GetPreExportChecks()
    local cand = GB.Modules.Candidates and GB.Modules.Candidates.Store
    local ownership = GB.Modules.Candidates and GB.Modules.Candidates.Ownership
    local checks = {}
    if ownership and cand then
        local unassigned = ownership:CountUnassigned(cand)
        if unassigned > 0 then
            checks[#checks + 1] = string.format(GB.L("HANDOFF_WARN_UNASSIGNED"), unassigned)
        end
        local due = ownership:CountFollowUpsDue(cand)
        if due > 0 then
            checks[#checks + 1] = string.format(GB.L("HANDOFF_WARN_FOLLOWUP"), due)
        end
    end
    if cand then
        local stats = cand:GetStats()
        if (stats.trial or 0) > 0 then
            checks[#checks + 1] = string.format(GB.L("HANDOFF_WARN_TRIAL"), stats.trial)
        end
    end
    return checks
end

function Handoff:ToJSON()
    local pack = self:Build()
    if C_EncodingUtil and C_EncodingUtil.SerializeJSON then
        return C_EncodingUtil.SerializeJSON(pack)
    end
    return nil
end
