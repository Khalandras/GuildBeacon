--- Shared guild-scoped data (multi-officer).

local GB = GuildBeacon
local GuildStore = {}
GB.Internal.GuildStore = GuildStore

local SCHEMA_VERSION = 2

local function GetGlobalDB()
    return GB.Internal.ProfileManager and GB.Internal.ProfileManager:GetGlobal()
end

local function DeepCopy(value)
    if GB.DEFAULTS and type(value) == "table" then
        if GB.DeepCopy then
            return GB.DeepCopy(value)
        end
    end
    if type(value) ~= "table" then
        return value
    end
    local copy = {}
    for k, v in pairs(value) do
        copy[k] = DeepCopy(v)
    end
    return copy
end

function GuildStore:GetGuildKey()
    if not IsInGuild() then
        return nil
    end
    local name = GetGuildInfo("player")
    if not name or name == "" then
        return nil
    end
    local realm = GetRealmName() or ""
    if realm ~= "" then
        return name .. "-" .. realm
    end
    return name
end

function GuildStore:IsEnabled(profile)
    profile = profile or GB.API:GetProfile()
    return profile.useGuildStore ~= false
end

function GuildStore:IsOfficer(profile)
    profile = profile or GB.API:GetModuleConfig()
    if not IsInGuild() then
        return false
    end
    local rankIndex = select(3, GetGuildInfo("player"))
    if rankIndex == nil then
        return false
    end
    local campaigns = profile.campaigns or {}
    local maxRank = campaigns.minOfficerRank or 1
    return rankIndex <= maxRank
end

function GuildStore:CanWrite()
    return self:IsEnabled() and self:GetGuildKey() ~= nil
end

function GuildStore:EnsureGuildRecord(key)
    local db = GetGlobalDB()
    if not db or not key then
        return nil
    end
    db.guildStores = db.guildStores or {}
    if not db.guildStores[key] then
        db.guildStores[key] = {
            candidateStore = { messages = {}, people = {} },
            roster = { members = {}, availability = {} },
            community = {
                focus = { "", "", "" },
                directory = {},
                thanks = {},
                events = {},
                polls = {},
                duoSuggestions = {},
            },
            sessions = { active = {} },
            campaigns = nil,
            meta = {
                schemaVersion = SCHEMA_VERSION,
                updatedAt = time(),
            },
        }
    end
    local record = db.guildStores[key]
    record.candidateStore = record.candidateStore or { messages = {}, people = {} }
    record.candidateStore.messages = record.candidateStore.messages or {}
    record.candidateStore.people = record.candidateStore.people or {}
    record.roster = record.roster or { members = {}, availability = {} }
    record.community = record.community or {
        focus = { "", "", "" },
        directory = {},
        thanks = {},
        events = {},
        polls = {},
        duoSuggestions = {},
    }
    record.community.polls = record.community.polls or {}
    record.community.duoSuggestions = record.community.duoSuggestions or {}
    record.sessions = record.sessions or { active = {} }
    record.meta = record.meta or { schemaVersion = SCHEMA_VERSION }
    return record
end

function GuildStore:GetRecord()
    if not self:IsEnabled() then
        return nil
    end
    local key = self:GetGuildKey()
    if not key then
        return nil
    end
    return self:EnsureGuildRecord(key)
end

function GuildStore:GetCandidateStore()
    local record = self:GetRecord()
    return record and record.candidateStore
end

function GuildStore:GetCampaigns()
    local record = self:GetRecord()
    if record and record.campaigns then
        return record.campaigns
    end
    return nil
end

function GuildStore:SetCampaigns(campaigns)
    local record = self:GetRecord()
    if record then
        record.campaigns = campaigns
        self:TouchMeta()
    end
end

function GuildStore:GetStatus()
    local key = self:GetGuildKey()
    if not key then
        return { enabled = self:IsEnabled(), inGuild = false }
    end
    local record = self:GetRecord()
    local meta = record and record.meta or {}
    return {
        enabled = self:IsEnabled(),
        inGuild = true,
        guildKey = key,
        updatedAt = meta.updatedAt,
        updatedBy = meta.updatedBy,
        schemaVersion = meta.schemaVersion,
    }
end

function GuildStore:TouchMeta()
    local record = self:GetRecord()
    if record and record.meta then
        record.meta.updatedAt = time()
        local player = UnitName("player")
        if player then
            record.meta.updatedBy = player
        end
    end
end

local function MergeTable(dest, src, preferSrcIfNewer)
    if type(src) ~= "table" then
        return dest
    end
    if type(dest) ~= "table" or not next(dest) then
        return src
    end
    if not preferSrcIfNewer then
        return dest
    end
    return src
end

function GuildStore:MigrateProfile(profile)
    if not profile or profile._guildStoreMigratedV2 then
        return
    end
    local key = self:GetGuildKey()
    if not key then
        return
    end
    local record = self:EnsureGuildRecord(key)

    local src = profile.candidateStore
    if src and record then
        local dest = record.candidateStore
        if #dest.messages == 0 and src.messages and #src.messages > 0 then
            dest.messages = src.messages
        end
        if not next(dest.people) and src.people and next(src.people) then
            dest.people = src.people
        end
    end

    if profile.roster and record then
        local destR = record.roster
        if not next(destR.members or {}) and profile.roster.members and next(profile.roster.members) then
            destR.members = profile.roster.members
        end
        if profile.roster.availability and not next(destR.availability or {}) then
            destR.availability = profile.roster.availability
        end
    end

    if profile.community and record then
        local dc = record.community
        local sc = profile.community
        if sc.focus and (not dc.focus or dc.focus[1] == "") then
            dc.focus = sc.focus
        end
        if sc.directory and #sc.directory > 0 and #(dc.directory or {}) == 0 then
            dc.directory = sc.directory
        end
        if sc.events and #sc.events > 0 and #(dc.events or {}) == 0 then
            dc.events = sc.events
        end
        if sc.thanks and #sc.thanks > 0 and #(dc.thanks or {}) == 0 then
            dc.thanks = sc.thanks
        end
        if sc.polls and #sc.polls > 0 then
            dc.polls = sc.polls
        end
    end

    if profile.sessions and record then
        local da = record.sessions.active or {}
        local sa = profile.sessions.active or {}
        for id, session in pairs(sa) do
            if not da[id] then
                da[id] = session
            end
        end
        record.sessions.active = da
    end

    if profile.campaigns and record and not record.campaigns then
        record.campaigns = profile.campaigns
    end

    profile.useGuildStore = true
    profile._guildStoreMigrated = true
    profile._guildStoreMigratedV2 = true
    self:TouchMeta()
    GB.API:DispatchInternal("GUILDBEACON_GUILDSTORE_MIGRATED", key)
end
