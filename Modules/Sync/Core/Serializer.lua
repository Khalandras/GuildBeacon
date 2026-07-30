--- Export schema v3 snapshot.

local GB = GuildBeacon
GB.Modules.Sync = GB.Modules.Sync or {}
local Serializer = {}
GB.Modules.Sync.Serializer = Serializer

local function GetSchema()
    return GB.Modules.Sync and GB.Modules.Sync.Schema
end

local function GetMeta()
    return GB.Modules.Sync and GB.Modules.Sync.KhalandrasMeta
end

local function GetCapsule()
    return GB.Modules.Sync and GB.Modules.Sync.Capsule
end

Serializer.SCHEMA_VERSION = 3

local function CollectTrials(candidateStore)
    local trials = {}
    if not candidateStore or not candidateStore.people then
        return trials
    end
    for key, person in pairs(candidateStore.people) do
        if person.trial then
            trials[key] = person.trial
        end
    end
    return trials
end

local function CollectStats(candidateStore, roster, sessions)
    local cand = GB.Modules.Candidates and GB.Modules.Candidates.Store
    local stats = cand and cand:GetStats() or {}
    return {
        candidates = stats,
        rosterCount = roster and roster.members and (function()
            local n = 0
            for _ in pairs(roster.members) do
                n = n + 1
            end
            return n
        end)() or 0,
        sessionsActive = sessions and sessions.active and (function()
            local n = 0
            for _ in pairs(sessions.active) do
                n = n + 1
            end
            return n
        end)() or 0,
        exportedAt = time(),
    }
end

function Serializer:BuildSnapshot()
    local profile = GB.API:GetProfile()
    local gs = GB.Internal.GuildStore
    local guildKey = gs and gs:GetGuildKey() or nil
    local candidateStore
    if gs and gs:IsEnabled() and gs:GetCandidateStore() then
        candidateStore = gs:GetCandidateStore()
    else
        candidateStore = profile.candidateStore
    end
    local roster
    local community
    local sessions
    if gs and gs:IsEnabled() and gs:GetRecord() then
        local record = gs:GetRecord()
        roster = record.roster
        community = record.community
        sessions = record.sessions
    else
        roster = profile.roster
        community = profile.community
        sessions = profile.sessions
    end

    local schema = GetSchema()
    local metaModule = GetMeta()
    local capsuleMod = GetCapsule()
    local version = schema and schema.CURRENT or Serializer.SCHEMA_VERSION

    local data = {
        candidateStore = candidateStore,
        campaigns = (gs and gs:IsEnabled() and gs:GetCampaigns()) or profile.campaigns,
        roster = roster,
        community = community,
        sessions = sessions,
        trial = CollectTrials(candidateStore),
        stats = CollectStats(candidateStore, roster, sessions),
    }
    if capsuleMod then
        data.capsule = capsuleMod:Build()
    end

    return {
        schemaVersion = version,
        exportedAt = time(),
        guildKey = guildKey,
        addonVersion = GB.Version,
        generator = "GuildBeacon",
        meta = metaModule and metaModule:BuildMetaBlock() or {
            generator = "GuildBeacon",
            exportedBy = UnitName("player"),
            realm = GetRealmName(),
        },
        data = data,
    }
end

function Serializer:ToJSON()
    local snap = self:BuildSnapshot()
    if C_EncodingUtil and C_EncodingUtil.SerializeJSON then
        return C_EncodingUtil.SerializeJSON(snap)
    end
    return nil
end

function Serializer:GetSchemaLabel()
    local schema = GetSchema()
    return schema and schema:GetLabel(Serializer.SCHEMA_VERSION) or "v3"
end
