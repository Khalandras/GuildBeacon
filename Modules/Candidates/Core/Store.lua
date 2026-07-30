--- Local candidate store.

local GB = GuildBeacon
GB.Modules.Candidates = GB.Modules.Candidates or {}
local Store = {}
GB.Modules.Candidates.Store = Store

GB.UI = GB.UI or {}
local Widgets = GB.UI.Widgets
local messageSeq = 0

local function GetRecruitment()
    return GB.Modules.Candidates and GB.Modules.Candidates.Recruitment
end

local function GetOfficerKey()
    local r = GetRecruitment()
    if r and r.GetOfficerKey then
        return r:GetOfficerKey()
    end
    return UnitName("player")
end

local function GetEnrichment()
    return GB.Modules.Candidates and GB.Modules.Candidates.Enrichment
end

local function GetFields()
    return GB.Modules.Candidates and GB.Modules.Candidates.Fields
end

local function GetOwnership()
    return GB.Modules.Candidates and GB.Modules.Candidates.Ownership
end

local function MergePersonFields(existing, incoming)
    if not existing or not incoming then
        return
    end
    if (incoming.lastSeen or 0) > (existing.lastSeen or 0) then
        existing.lastSeen = incoming.lastSeen
        existing.lastMessage = incoming.lastMessage or existing.lastMessage
    end
    if incoming.notes and incoming.notes ~= "" and #(incoming.notes) > #(existing.notes or "") then
        existing.notes = incoming.notes
    end
    if incoming.referredBy and incoming.referredBy ~= "" then
        existing.referredBy = incoming.referredBy
    end
    if incoming.rio and next(incoming.rio) then
        existing.rio = incoming.rio
    end
    if incoming.gear and next(incoming.gear) then
        existing.gear = incoming.gear
    end
    if incoming.hints and next(incoming.hints) then
        existing.hints = existing.hints or {}
        for k, v in pairs(incoming.hints) do
            existing.hints[k] = v
        end
    end
    local recruitment = GetRecruitment()
    for _, field in ipairs({
        "contactedAt", "trialStartedAt", "acceptedAt", "rejectedAt",
        "handledBy", "rosterKey", "closeReason", "rejectionReason", "closedAt",
    }) do
        if incoming[field] and (not existing[field] or (type(incoming[field]) == "number" and incoming[field] > (existing[field] or 0))) then
            existing[field] = incoming[field]
        elseif incoming[field] and not existing[field] then
            existing[field] = incoming[field]
        end
    end
    if incoming.status and incoming.status ~= "" then
        if recruitment and recruitment.PickStatus then
            existing.status = recruitment:PickStatus(existing.status, incoming.status)
        else
            existing.status = incoming.status
        end
    end
    if incoming.trial and type(incoming.trial) == "table" then
        existing.trial = incoming.trial
    end
    if incoming.source and incoming.source ~= "" and not existing.source then
        existing.source = incoming.source
    end
    local fieldsMod = GetFields()
    if fieldsMod and incoming.fields then
        fieldsMod:MergeFields(existing, incoming.fields)
    end
    local ownershipMod = GetOwnership()
    if ownershipMod then
        ownershipMod:MergeOwner(existing, incoming)
    end
end

local function GetStoreData()
    local profile = GB.API:GetProfile()
    local gs = GB.Internal and GB.Internal.GuildStore
    if gs and gs.IsEnabled and gs:IsEnabled(profile) then
        local guildStore = gs:GetCandidateStore()
        if guildStore then
            guildStore.messages = guildStore.messages or {}
            guildStore.people = guildStore.people or {}
            if gs.TouchMeta then
                gs:TouchMeta()
            end
            return guildStore
        end
    end
    if not profile.candidateStore then
        profile.candidateStore = { messages = {}, people = {} }
        local legacy = profile.candidates
        if type(legacy) == "table" then
            if legacy.messages then
                profile.candidateStore.messages = legacy.messages
                legacy.messages = nil
            end
            if legacy.people then
                profile.candidateStore.people = legacy.people
                legacy.people = nil
            end
        end
    end
    profile.candidateStore.messages = profile.candidateStore.messages or {}
    profile.candidateStore.people = profile.candidateStore.people or {}
    return profile.candidateStore
end

local function NextMessageId()
    messageSeq = messageSeq + 1
    return string.format("%d-%d", time(), messageSeq)
end

function Store:AddTimelineEvent(person, eventType, detail)
    if not person then
        return
    end
    person.timeline = person.timeline or {}
    table.insert(person.timeline, 1, {
        at = time(),
        type = eventType,
        detail = detail or "",
    })
    while #person.timeline > 25 do
        table.remove(person.timeline)
    end
end

function Store:AddMessage(entry)
    local data = GetStoreData()
    entry.id = entry.id or NextMessageId()
    entry.at = entry.at or time()
    entry.read = entry.read == true
    table.insert(data.messages, 1, entry)
    local maxEntries = GB.API:GetModuleConfig().inbox.maxEntries or 200
    while #data.messages > maxEntries do
        table.remove(data.messages)
    end
    self:TouchPerson(entry.from, entry)
    GB.API:DispatchInternal("GUILDBEACON_INBOX_MESSAGE", entry.from, entry.body)
end

function Store:TouchPerson(fullName, entry)
    if not fullName or fullName == "" then
        return
    end
    local name, realm = fullName, GetRealmName()
    if Widgets then
        name, realm = Widgets:ParseNameRealm(fullName)
    end
    local data = GetStoreData()
    local people = data.people
    local person = people[fullName]
    local isNew = not person
    if not person then
        local config = GB.API:GetModuleConfig().candidates
        person = {
            key = fullName,
            name = name,
            realm = realm,
            status = config.defaultStatus or "new",
            firstSeen = entry and entry.at or time(),
            lastSeen = entry and entry.at or time(),
            notes = "",
            tags = {},
            messageCount = 0,
            rio = {},
            timeline = {},
            referredBy = nil,
            source = "whisper",
            owner = nil,
            ownerSince = nil,
            nextActionAt = nil,
            nextActionNote = "",
            fields = nil,
        }
        local fieldsMod = GetFields()
        if fieldsMod then
            fieldsMod:EnsurePerson(person)
        end
        people[fullName] = person
        self:AddTimelineEvent(person, "created", config.defaultStatus or "new")
    else
        person.lastSeen = entry and entry.at or time()
        person.messageCount = (person.messageCount or 0) + 1
    end
    if entry and entry.body and entry.body ~= "" then
        person.lastMessage = entry.body
        if not isNew then
            self:AddTimelineEvent(person, "message", Widgets and Widgets:Truncate(entry.body, 80) or entry.body)
        end
        self:ParseMessageHints(person, entry.body)
    end
    local config = GB.API:GetModuleConfig().candidates
    if config.autoEnrichOnMessage then
        local enrich = GetEnrichment()
        if enrich then
            enrich:EnrichPerson(person)
        end
    end
    GB.API:DispatchInternal("GUILDBEACON_CANDIDATE_UPDATED", fullName, person)
    if entry and entry.body then
        self:SuggestTagsFromMessage(fullName, entry.body)
    end
end

local TAG_HINTS = {
    { "heal", { "heal", "soign", "resto", "holy", "disc" } },
    { "tank", { "tank" } },
    { "dps", { "dps", "damage", "degat" } },
    { "soir", { "soir", "evening", "night" } },
    { "m+", { "m+", "mythic", "mythe" } },
}

function Store:ParseMessageHints(person, body)
    if not person or not body or body == "" then
        return
    end
    person.hints = person.hints or {}
    local lower = strlower(body)
    local ilvl = lower:match("ilvl[%s:]*(%d%d%d)") or lower:match("(%d%d%d)%s*ilvl")
    if ilvl then
        person.hints.ilvl = tonumber(ilvl)
    end
    local keyLevel = body:match("%+(%d%d)")
    if keyLevel then
        person.hints.maxKey = tonumber(keyLevel)
    end
    for _, hint in ipairs(TAG_HINTS) do
        if hint[1] == "heal" or hint[1] == "tank" or hint[1] == "dps" then
            for _, word in ipairs(hint[2]) do
                if lower:find(word, 1, true) then
                    person.hints.role = hint[1]
                    break
                end
            end
        end
    end
end

function Store:SuggestTagsFromMessage(key, body)
    if not body or body == "" then
        return
    end
    local lower = strlower(body)
    for _, hint in ipairs(TAG_HINTS) do
        local tag, words = hint[1], hint[2]
        for _, word in ipairs(words) do
            if lower:find(word, 1, true) then
                self:AddTag(key, tag)
                break
            end
        end
    end
end

function Store:GetPeople()
    return GetStoreData().people
end

function Store:GetMessages()
    return GetStoreData().messages
end

function Store:GetPerson(key)
    return GetStoreData().people[key]
end

function Store:GetMessagesForPerson(key)
    local list = {}
    for _, msg in ipairs(self:GetMessages()) do
        if msg.from == key then
            list[#list + 1] = msg
        end
    end
    return list
end

function Store:GetUnreadCount()
    local count = 0
    for _, msg in ipairs(self:GetMessages()) do
        if not msg.read then
            count = count + 1
        end
    end
    return count
end

function Store:MarkMessageRead(msgId)
    for _, msg in ipairs(self:GetMessages()) do
        if msg.id == msgId then
            msg.read = true
            GB.API:DispatchInternal("GUILDBEACON_INBOX_READ", msgId)
            return true
        end
    end
    return false
end

function Store:MarkAllRead()
    for _, msg in ipairs(self:GetMessages()) do
        msg.read = true
    end
    GB.API:DispatchInternal("GUILDBEACON_INBOX_READ_ALL")
end

function Store:ArchiveMessage(msgId)
    local data = GetStoreData()
    for i, msg in ipairs(data.messages) do
        if msg.id == msgId then
            msg.archived = true
            msg.read = true
            table.remove(data.messages, i)
            table.insert(data.messages, msg)
            GB.API:DispatchInternal("GUILDBEACON_INBOX_ARCHIVED", msgId)
            return true
        end
    end
    return false
end

function Store:GetTriageItems()
    local items = {}
    local seen = {}
    for _, msg in ipairs(self:GetMessages()) do
        if not msg.archived then
            items[#items + 1] = {
                type = "message",
                key = msg.from,
                msg = msg,
                at = msg.at or 0,
                unread = not msg.read,
            }
            seen[msg.from] = true
        end
    end
    for key, person in pairs(self:GetPeople()) do
        if person.status == "new" and not seen[key] then
            items[#items + 1] = {
                type = "candidate",
                key = key,
                person = person,
                at = person.lastSeen or 0,
                unread = true,
            }
        end
    end
    table.sort(items, function(a, b)
        if a.unread ~= b.unread then
            return a.unread
        end
        return a.at > b.at
    end)
    return items
end

function Store:GetSortedPeople(filterStatus, searchQuery, sortBy)
    local recruitment = GetRecruitment()
    if recruitment and recruitment.RunMaintenance then
        recruitment:RunMaintenance(self)
    end
    local query = strlower(strtrim(searchQuery or ""))
    local list = {}
    for key, person in pairs(self:GetPeople()) do
        person.key = person.key or key
        local matchFilter = true
        if recruitment and recruitment.MatchesFilter then
            matchFilter = recruitment:MatchesFilter(person, filterStatus)
        elseif filterStatus and filterStatus ~= "" then
            matchFilter = person.status == filterStatus
        elseif person.status == "archived" then
            matchFilter = false
        end
        if matchFilter then
            local match = query == ""
            if not match then
                local hay = strlower(string.format("%s %s %s", key, person.name or "", person.lastMessage or ""))
                match = hay:find(query, 1, true) ~= nil
            end
            if match then
                list[#list + 1] = person
            end
        end
    end
    sortBy = sortBy or "recent"
    table.sort(list, function(a, b)
        if sortBy == "rio" then
            local as = a.rio and a.rio.score or 0
            local bs = b.rio and b.rio.score or 0
            if as ~= bs then
                return as > bs
            end
        elseif sortBy == "status" then
            local order = { new = 1, contacted = 2, trial = 3, accepted = 4, rejected = 5, archived = 6 }
            local ao = order[a.status] or 9
            local bo = order[b.status] or 9
            if ao ~= bo then
                return ao < bo
            end
        end
        return (a.lastSeen or 0) > (b.lastSeen or 0)
    end)
    return list
end

function Store:SetStatus(key, status, opts)
    opts = opts or {}
    local person = GetStoreData().people[key]
    if person and person.status ~= status then
        if status == "trial" and not opts.skipSpecCheck then
            local fieldsMod = GetFields()
            if fieldsMod and not fieldsMod:CanStartTrial(person) and not opts.force then
                return false, "need_spec"
            end
        end
        local now = time()
        local officer = GetOfficerKey()
        local old = person.status
        person.status = status
        person.handledBy = officer
        if status == "contacted" and not person.contactedAt then
            person.contactedAt = now
        elseif status == "trial" then
            person.trialStartedAt = person.trialStartedAt or now
            local trialStore = GB.Modules.Trial and GB.Modules.Trial.Store
            if trialStore then
                trialStore:EnsureTrial(person)
            end
        elseif status == "accepted" then
            person.acceptedAt = now
            local roster = GB.Modules.Roster and GB.Modules.Roster.Store
            if roster then
                roster:PromoteFromCandidate(person)
            end
            person.rosterKey = key
        elseif status == "rejected" then
            person.rejectedAt = now
        end
        local detail = string.format("%s -> %s", old, status)
        if opts.auto then
            detail = detail .. " (auto)"
        end
        self:AddTimelineEvent(person, "status", detail)
        GB.API:DispatchInternal("GUILDBEACON_CANDIDATE_UPDATED", key, person)
        return true
    end
    return false
end

function Store:CreateManual(key, opts)
    opts = opts or {}
    key = strtrim(key or "")
    if key == "" then
        return false, "empty"
    end
    local name, realm = key, GetRealmName()
    if Widgets and Widgets.ParseNameRealm then
        name, realm = Widgets:ParseNameRealm(key)
    end
    local data = GetStoreData()
    if data.people[key] then
        return false, "exists"
    end
    local config = GB.API:GetModuleConfig().candidates
    local now = time()
    local person = {
        key = key,
        name = name,
        realm = realm,
        status = opts.status or config.defaultStatus or "new",
        firstSeen = now,
        lastSeen = now,
        notes = opts.notes or "",
        tags = {},
        messageCount = 0,
        rio = {},
        timeline = {},
        referredBy = opts.referredBy,
        source = opts.source or "manual",
        owner = opts.owner,
        ownerSince = opts.owner and now or nil,
        nextActionAt = nil,
        nextActionNote = "",
        fields = nil,
    }
    local fieldsMod = GetFields()
    if fieldsMod then
        fieldsMod:EnsurePerson(person)
        if opts.specRole then
            fieldsMod:Set(person, "specRole", opts.specRole)
        end
    end
    data.people[key] = person
    self:AddTimelineEvent(person, "created", opts.source or "manual")
    if opts.owner then
        self:AddTimelineEvent(person, "owner", opts.owner)
    end
    GB.API:DispatchInternal("GUILDBEACON_CANDIDATE_UPDATED", key, person)
    return true, person
end

function Store:SetField(key, fieldId, value)
    local person = GetStoreData().people[key]
    if not person then
        return false
    end
    local fieldsMod = GetFields()
    if not fieldsMod or not fieldsMod:Set(person, fieldId, value) then
        return false
    end
    self:AddTimelineEvent(person, "field", fieldId)
    GB.API:DispatchInternal("GUILDBEACON_CANDIDATE_UPDATED", key, person)
    return true
end

function Store:CloseCandidate(key, outcome, reason)
    local person = GetStoreData().people[key]
    if not person then
        return false
    end
    reason = reason or "other"
    person.closeReason = outcome
    person.rejectionReason = reason
    person.closedAt = time()
    person.handledBy = GetOfficerKey()
    if outcome == "archive_accepted" then
        if person.status ~= "accepted" then
            self:SetStatus(key, "accepted")
        end
        self:SetStatus(key, "archived")
        self:AddTimelineEvent(person, "closed", GB.L("CLOSE_ARCHIVE"))
    elseif outcome == "reject" then
        self:SetStatus(key, "rejected")
        self:AddTimelineEvent(person, "closed", string.format("%s: %s", GB.L("CLOSE_REJECT"), GB.L("REJECT_" .. string.upper(reason))))
    elseif outcome == "ghost" then
        self:SetStatus(key, "rejected")
        person.rejectionReason = "ghost"
        self:AddTimelineEvent(person, "closed", GB.L("CLOSE_GHOST"))
    end
    return true
end

function Store:GetRecruitmentStats()
    local recruitment = GetRecruitment()
    if recruitment and recruitment.GetStats then
        return recruitment:GetStats(self)
    end
    return {}
end

function Store:SetNotes(key, notes)
    local person = GetStoreData().people[key]
    if person then
        notes = notes or ""
        if (person.notes or "") ~= notes then
            person.notes = notes
            self:AddTimelineEvent(person, "note", GB.L("TIMELINE_NOTE"))
            GB.API:DispatchInternal("GUILDBEACON_CANDIDATE_UPDATED", key, person)
        end
    end
end

function Store:GetTags(key)
    local person = GetStoreData().people[key]
    if not person or not person.tags then
        return {}
    end
    return person.tags
end

function Store:SetTags(key, tags)
    local person = GetStoreData().people[key]
    if not person then
        return
    end
    person.tags = tags or {}
    GB.API:DispatchInternal("GUILDBEACON_CANDIDATE_UPDATED", key, person)
end

function Store:AddTag(key, tag)
    tag = strtrim(tag or "")
    if tag == "" then
        return false
    end
    local person = GetStoreData().people[key]
    if not person then
        return false
    end
    person.tags = person.tags or {}
    local lower = strlower(tag)
    for _, existing in ipairs(person.tags) do
        if strlower(existing) == lower then
            return false
        end
    end
    person.tags[#person.tags + 1] = tag
    self:AddTimelineEvent(person, "tag", tag)
    GB.API:DispatchInternal("GUILDBEACON_CANDIDATE_UPDATED", key, person)
    return true
end

function Store:RemoveTag(key, tag)
    local person = GetStoreData().people[key]
    if not person or not person.tags then
        return false
    end
    local lower = strlower(tag or "")
    for i, existing in ipairs(person.tags) do
        if strlower(existing) == lower then
            table.remove(person.tags, i)
            GB.API:DispatchInternal("GUILDBEACON_CANDIDATE_UPDATED", key, person)
            return true
        end
    end
    return false
end

function Store:FormatTagsLine(key)
    local tags = self:GetTags(key)
    if #tags == 0 then
        return ""
    end
    return table.concat(tags, " · ")
end

function Store:RemovePerson(key)
    GetStoreData().people[key] = nil
    GB.API:DispatchInternal("GUILDBEACON_CANDIDATE_REMOVED", key)
end

function Store:Enrich(key)
    local person = GetStoreData().people[key]
    if person then
        local enrich = GetEnrichment()
        if enrich then
            enrich:EnrichPerson(person, true)
            self:AddTimelineEvent(person, "rio", GB.L("TIMELINE_RIO"))
            GB.API:DispatchInternal("GUILDBEACON_CANDIDATE_UPDATED", key, person)
        end
    end
end

function Store:ExportJSON()
    local serializer = GB.Modules.Sync and GB.Modules.Sync.Serializer
    if serializer and serializer.ToJSON then
        return serializer:ToJSON()
    end
    local data = GetStoreData()
    if C_EncodingUtil and C_EncodingUtil.SerializeJSON then
        return C_EncodingUtil.SerializeJSON(data)
    end
    return nil
end

function Store:ImportMerge(payload)
    if type(payload) ~= "table" then
        return false, "invalid"
    end
    local data = GetStoreData()
    local result = { people = 0, messages = 0 }
    for key, person in pairs(payload.people or {}) do
        if type(person) == "table" and key and key ~= "" then
            local existing = data.people[key]
            if not existing then
                person.key = person.key or key
                person.tags = person.tags or {}
                data.people[key] = person
                result.people = result.people + 1
            else
                MergePersonFields(existing, person)
                for _, tag in ipairs(person.tags or {}) do
                    self:AddTag(key, tag)
                end
                result.people = result.people + 1
            end
        end
    end
    local seenIds = {}
    for _, msg in ipairs(data.messages) do
        if msg.id then
            seenIds[msg.id] = true
        end
    end
    for _, msg in ipairs(payload.messages or {}) do
        if type(msg) == "table" and msg.id and not seenIds[msg.id] then
            table.insert(data.messages, 1, msg)
            seenIds[msg.id] = true
            result.messages = result.messages + 1
            if msg.from then
                self:TouchPerson(msg.from, msg)
            end
        end
    end
    return true, result
end

function Store:ImportJSON(jsonStr)
    jsonStr = strtrim(jsonStr or "")
    if jsonStr == "" then
        return false, "empty"
    end
    if not C_EncodingUtil or not C_EncodingUtil.DeserializeJSON then
        return false, "no_api"
    end
    local ok, payload = pcall(C_EncodingUtil.DeserializeJSON, jsonStr)
    if not ok or type(payload) ~= "table" then
        return false, "parse"
    end
    if payload.candidateStore then
        return self:ImportMerge(payload.candidateStore)
    end
    return self:ImportMerge(payload)
end

function Store:GetStats()
    local people = self:GetPeople()
    local stats = { total = 0, new = 0, contacted = 0, trial = 0, accepted = 0, rejected = 0, archived = 0 }
    for _, person in pairs(people) do
        stats.total = stats.total + 1
        if person.status == "new" then
            stats.new = stats.new + 1
        elseif person.status == "contacted" then
            stats.contacted = stats.contacted + 1
        elseif person.status == "trial" then
            stats.trial = stats.trial + 1
        elseif person.status == "accepted" then
            stats.accepted = stats.accepted + 1
        elseif person.status == "rejected" then
            stats.rejected = stats.rejected + 1
        elseif person.status == "archived" then
            stats.archived = stats.archived + 1
        end
    end
    local recruitment = GetRecruitment()
    if recruitment and recruitment.GetStats then
        local extra = recruitment:GetStats(self)
        for k, v in pairs(extra) do
            stats[k] = v
        end
    end
    return stats
end
