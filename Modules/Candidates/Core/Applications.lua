--- Unified application list for CRM UI.

local GB = GuildBeacon
GB.Modules.Candidates = GB.Modules.Candidates or {}
local Applications = {}
GB.Modules.Candidates.Applications = Applications

Applications.FILTERS = { "to_handle", "active", "closed", "mine", "all" }

local function GetStore()
    return GB.Modules.Candidates and GB.Modules.Candidates.Store
end

local function GetRecruitment()
    return GB.Modules.Candidates and GB.Modules.Candidates.Recruitment
end

local function GetOwnership()
    return GB.Modules.Candidates and GB.Modules.Candidates.Ownership
end

local function GetFields()
    return GB.Modules.Candidates and GB.Modules.Candidates.Fields
end

function Applications:HasUnreadMessages(store, key)
    store = store or GetStore()
    if not store then
        return false
    end
    for _, msg in ipairs(store:GetMessages()) do
        if msg.from == key and not msg.archived and not msg.read then
            return true
        end
    end
    return false
end

function Applications:MatchesApplicationFilter(person, filterId, store)
    if not person then
        return false
    end
    filterId = filterId or "to_handle"
    local recruitment = GetRecruitment()
    local ownership = GetOwnership()
    local status = person.status

    if filterId == "to_handle" then
        if status == "archived" or status == "rejected" or status == "accepted" then
            return false
        end
        local key = person.key
        if self:HasUnreadMessages(store, key) then
            return true
        end
        if status == "new" then
            return true
        end
        if recruitment and recruitment.IsStale and recruitment:IsStale(person) then
            return true
        end
        if ownership and ownership.IsFollowUpDue and ownership:IsFollowUpDue(person) then
            return true
        end
        return false
    end

    if filterId == "active" then
        return status == "contacted" or status == "trial"
    end

    if filterId == "closed" then
        return status == "accepted" or status == "rejected" or status == "archived"
    end

    if filterId == "mine" then
        if status == "archived" then
            return false
        end
        local ownershipMod = GetOwnership()
        if ownershipMod then
            return person.owner == ownershipMod:GetOfficerKey()
        end
        return false
    end

    if filterId == "all" then
        return status ~= "archived"
    end

    if recruitment and recruitment.MatchesFilter then
        return recruitment:MatchesFilter(person, filterId)
    end
    return status == filterId
end

function Applications:PriorityScore(person, store)
    store = store or GetStore()
    local score = 0
    local key = person.key
    if GetOwnership() and GetOwnership():IsFollowUpDue(person) then
        score = score + 1000
    end
    if self:HasUnreadMessages(store, key) then
        score = score + 500
    end
    if person.status == "new" then
        score = score + 200
    end
    local recruitment = GetRecruitment()
    if recruitment and recruitment.IsStale and recruitment:IsStale(person) then
        score = score + 100
    end
    return score
end

function Applications:GetItems(opts)
    opts = opts or {}
    local store = GetStore()
    if not store then
        return {}
    end
    local recruitment = GetRecruitment()
    if recruitment and recruitment.RunMaintenance then
        recruitment:RunMaintenance(store)
    end

    local filterId = opts.filter or "to_handle"
    local searchQuery = strlower(strtrim(opts.search or ""))
    local sortBy = opts.sort or "priority"
    local list = {}

    for key, person in pairs(store:GetPeople()) do
        person.key = person.key or key
        if GetFields() then
            GetFields():EnsurePerson(person)
        end
        if self:MatchesApplicationFilter(person, filterId, store) then
            local match = searchQuery == ""
            if not match then
                local fields = person.fields or {}
                local hay = strlower(string.format(
                    "%s %s %s %s %s %s",
                    key,
                    person.name or "",
                    person.lastMessage or "",
                    fields.specRole or "",
                    person.owner or "",
                    person.source or ""
                ))
                match = hay:find(searchQuery, 1, true) ~= nil
            end
            if match then
                local unread = self:HasUnreadMessages(store, key)
                list[#list + 1] = {
                    type = "candidate",
                    key = key,
                    person = person,
                    at = person.lastSeen or person.firstSeen or 0,
                    unread = unread,
                    priority = self:PriorityScore(person, store),
                }
            end
        end
    end

    table.sort(list, function(a, b)
        if sortBy == "priority" then
            if a.priority ~= b.priority then
                return a.priority > b.priority
            end
            return a.at < b.at
        elseif sortBy == "rio" then
            local as = a.person.rio and a.person.rio.score or 0
            local bs = b.person.rio and b.person.rio.score or 0
            if as ~= bs then
                return as > bs
            end
        elseif sortBy == "status" then
            local order = { new = 1, contacted = 2, trial = 3, accepted = 4, rejected = 5, archived = 6 }
            local ao = order[a.person.status] or 9
            local bo = order[b.person.status] or 9
            if ao ~= bo then
                return ao < bo
            end
        elseif sortBy == "owner" then
            local ao = a.person.owner or ""
            local bo = b.person.owner or ""
            if ao ~= bo then
                return ao < bo
            end
        end
        return a.at > b.at
    end)

    return list
end

function Applications:GetKPIs()
    local store = GetStore()
    if not store then
        return {}
    end
    local ownership = GetOwnership()
    local stats = store:GetStats()
    return {
        toHandle = #(self:GetItems({ filter = "to_handle", sort = "priority" })),
        mine = ownership and ownership:CountMine(store) or 0,
        trial = stats.trial or 0,
        unread = store:GetUnreadCount() or 0,
        stale = stats.staleCount or 0,
        unassigned = ownership and ownership:CountUnassigned(store) or 0,
        followUpsDue = ownership and ownership:CountFollowUpsDue(store) or 0,
    }
end
