--- Import merge for sync payloads (v1–v3).

local GB = GuildBeacon
local Merger = {}
GB.Modules.Sync.Merger = Merger

local function GetSchema()
    return GB.Modules.Sync and GB.Modules.Sync.Schema
end

function Merger:Merge(payload)
    if type(payload) ~= "table" then
        return false, "invalid"
    end
    local schema = GetSchema()
    if schema then
        local ok, err = schema:Validate(payload)
        if not ok then
            return false, err
        end
    end

    local data, version = schema and schema:NormalizePayload(payload) or payload, tonumber(payload.schemaVersion) or 1
    if not data then
        return false, "invalid"
    end

    local store = GB.Modules.Candidates and GB.Modules.Candidates.Store
    if not store then
        return false, "no_store"
    end

    local inner = data.candidateStore or data
    local okMerge, err = store:ImportMerge(inner)
    if not okMerge then
        return false, err
    end

    if version >= 2 or data.roster then
        local rosterPayload = data.roster or payload.roster
        if rosterPayload and rosterPayload.members then
            self:MergeRoster(rosterPayload)
        end
    end

    if version >= 2 or data.community then
        local communityPayload = data.community or payload.community
        if communityPayload then
            self:MergeCommunity(communityPayload)
        end
    end

    if version >= 2 or data.sessions then
        local sessionsPayload = data.sessions or payload.sessions
        if sessionsPayload and sessionsPayload.active then
            self:MergeSessions(sessionsPayload)
        end
    end

    if data.trial and store.GetPeople then
        self:MergeTrials(data.trial)
    end

    local campaignsPayload = data.campaigns
    if not campaignsPayload and payload.data then
        campaignsPayload = payload.data.campaigns
    end
    if campaignsPayload then
        self:MergeCampaigns(campaignsPayload)
    end

    return true, version
end

function Merger:MergeCampaignState(localState, incomingState)
    local merged = {}
    if type(incomingState) == "table" then
        for k, v in pairs(incomingState) do
            merged[k] = v
        end
    end
    if type(localState) == "table" then
        for k, v in pairs(localState) do
            merged[k] = v
        end
    end
    return merged
end

function Merger:MergeCampaignList(localList, incomingList)
    local localById = {}
    for _, camp in ipairs(localList or {}) do
        if camp.id then
            localById[camp.id] = camp
        end
    end

    local out = {}
    local seen = {}
    for _, incoming in ipairs(incomingList or {}) do
        if incoming.id then
            seen[incoming.id] = true
        end
        local localCamp = incoming.id and localById[incoming.id]
        local merged = {}
        for k, v in pairs(incoming) do
            if k ~= "state" then
                merged[k] = v
            end
        end
        merged.state = self:MergeCampaignState(localCamp and localCamp.state, incoming.state)
        out[#out + 1] = merged
    end

    for _, localCamp in ipairs(localList or {}) do
        if localCamp.id and not seen[localCamp.id] then
            out[#out + 1] = localCamp
        end
    end

    return out
end

function Merger:MergeCampaigns(campaignsPayload)
    if type(campaignsPayload) ~= "table" then
        return
    end
    local gs = GB.Internal.GuildStore
    local localCampaigns
    local setter
    if gs and gs:IsEnabled() and gs:GetRecord() then
        localCampaigns = gs:GetCampaigns()
        setter = function(c) gs:SetCampaigns(c) end
    else
        local profile = GB.API:GetProfile()
        localCampaigns = profile.campaigns
        setter = function(c) profile.campaigns = c end
    end

    if not localCampaigns then
        setter(campaignsPayload)
        return
    end

    local merged = {}
    for k, v in pairs(campaignsPayload) do
        if k ~= "list" and k ~= "state" then
            merged[k] = v
        end
    end
    merged.list = self:MergeCampaignList(localCampaigns.list, campaignsPayload.list)
    merged.state = self:MergeCampaignState(localCampaigns.state, campaignsPayload.state)
    setter(merged)
end

function Merger:MergeTrials(trials)
    local store = GB.Modules.Candidates and GB.Modules.Candidates.Store
    if not store or type(trials) ~= "table" then
        return
    end
    for key, trial in pairs(trials) do
        local person = store:GetPerson(key)
        if person and type(trial) == "table" then
            person.trial = trial
            GB.API:DispatchInternal("GUILDBEACON_CANDIDATE_UPDATED", key, person)
        end
    end
end

function Merger:MergeCommunity(communityPayload)
    local store = GB.Modules.Community and GB.Modules.Community.Store
    if not store or type(communityPayload) ~= "table" then
        return
    end
    if communityPayload.focus then
        for i = 1, 3 do
            if communityPayload.focus[i] and communityPayload.focus[i] ~= "" then
                store:SetFocusItem(i, communityPayload.focus[i])
            end
        end
    end
    if communityPayload.directory and #communityPayload.directory > 0 then
        store:SetDirectory(communityPayload.directory)
    end
    if communityPayload.polls and type(communityPayload.polls) == "table" then
        local raw = store.GetCommunityRaw and store:GetCommunityRaw()
        if raw then
            raw.polls = communityPayload.polls
        end
    end
    if communityPayload.duoSuggestions and type(communityPayload.duoSuggestions) == "table" then
        local raw = store.GetCommunityRaw and store:GetCommunityRaw()
        if raw then
            raw.duoSuggestions = communityPayload.duoSuggestions
        end
    end
end

function Merger:MergeSessions(sessionsPayload)
    if type(sessionsPayload) ~= "table" then
        return
    end
    for id, session in pairs(sessionsPayload.active or {}) do
        if type(session) == "table" then
            local gs = GB.Internal.GuildStore
            local sessionsRoot
            if gs and gs:IsEnabled() and gs:GetRecord() then
                gs:GetRecord().sessions = gs:GetRecord().sessions or { active = {} }
                sessionsRoot = gs:GetRecord().sessions.active
            else
                local profile = GB.API:GetProfile()
                profile.sessions = profile.sessions or { active = {} }
                sessionsRoot = profile.sessions.active
            end
            local existing = sessionsRoot[id]
            if not existing or (session.createdAt or 0) >= (existing.createdAt or 0) then
                sessionsRoot[id] = session
            end
        end
    end
end

function Merger:MergeRoster(rosterPayload)
    local rosterStore = GB.Modules.Roster and GB.Modules.Roster.Store
    if not rosterStore or type(rosterPayload) ~= "table" then
        return
    end
    local members = rosterPayload.members or {}
    for key, incoming in pairs(members) do
        if type(incoming) == "table" then
            local existing = rosterStore:GetMember(key)
            if not existing or (incoming.updatedAt or 0) >= (existing.updatedAt or 0) then
                rosterStore:SetMember(key, incoming)
            end
        end
    end
    if rosterPayload.availability then
        local gs = GB.Internal.GuildStore
        if gs and gs:IsEnabled() and gs:GetRecord() then
            gs:GetRecord().roster = gs:GetRecord().roster or {}
            gs:GetRecord().roster.availability = rosterPayload.availability
        else
            local profile = GB.API:GetProfile()
            profile.roster = profile.roster or {}
            profile.roster.availability = rosterPayload.availability
        end
    end
end
