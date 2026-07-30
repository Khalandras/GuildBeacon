--- Candidate ownership and follow-up scheduling.

local GB = GuildBeacon
GB.Modules.Candidates = GB.Modules.Candidates or {}
local Ownership = {}
GB.Modules.Candidates.Ownership = Ownership

local function GetStore()
    return GB.Modules.Candidates and GB.Modules.Candidates.Store
end

local function GetRecruitment()
    return GB.Modules.Candidates and GB.Modules.Candidates.Recruitment
end

function Ownership:GetOfficerKey()
    local r = GetRecruitment()
    if r and r.GetOfficerKey then
        return r:GetOfficerKey()
    end
    return UnitName("player")
end

function Ownership:GetOwner(person)
    if not person then
        return nil
    end
    return person.owner
end

function Ownership:GetOwnerShort(person)
    local owner = self:GetOwner(person)
    if not owner or owner == "" then
        return nil
    end
    return owner:match("^([^%-]+)") or owner
end

function Ownership:Assign(key, ownerKey, opts)
    opts = opts or {}
    local store = GetStore()
    if not store then
        return false
    end
    local person = store:GetPerson(key)
    if not person then
        return false
    end
    ownerKey = strtrim(ownerKey or "")
    if ownerKey == "" then
        ownerKey = self:GetOfficerKey()
    end
    if person.owner == ownerKey and not opts.force then
        return false
    end
    person.owner = ownerKey
    person.ownerSince = time()
    local detail = ownerKey
    if opts.by and opts.by ~= ownerKey then
        detail = string.format("%s (%s)", ownerKey, opts.by)
    end
    store:AddTimelineEvent(person, "owner", detail)
    GB.API:DispatchInternal("GUILDBEACON_CANDIDATE_ASSIGNED", key, person)
    GB.API:DispatchInternal("GUILDBEACON_CANDIDATE_UPDATED", key, person)
    return true
end

function Ownership:AssignToMe(key)
    return self:Assign(key, self:GetOfficerKey())
end

function Ownership:ClearOwner(key)
    local store = GetStore()
    if not store then
        return false
    end
    local person = store:GetPerson(key)
    if not person or not person.owner then
        return false
    end
    person.owner = nil
    person.ownerSince = nil
    store:AddTimelineEvent(person, "owner", GB.L("OWNER_CLEARED"))
    GB.API:DispatchInternal("GUILDBEACON_CANDIDATE_UPDATED", key, person)
    return true
end

function Ownership:SetFollowUp(key, at, note)
    local store = GetStore()
    if not store then
        return false
    end
    local person = store:GetPerson(key)
    if not person then
        return false
    end
    person.nextActionAt = at
    person.nextActionNote = strtrim(note or "")
    local detail = at and date("%Y-%m-%d", at) or ""
    if person.nextActionNote ~= "" then
        detail = detail .. " — " .. person.nextActionNote
    end
    store:AddTimelineEvent(person, "followup", detail)
    GB.API:DispatchInternal("GUILDBEACON_FOLLOWUP_SET", key, person)
    GB.API:DispatchInternal("GUILDBEACON_CANDIDATE_UPDATED", key, person)
    return true
end

function Ownership:ClearFollowUp(key)
    return self:SetFollowUp(key, nil, "")
end

function Ownership:IsFollowUpDue(person)
    if not person or not person.nextActionAt then
        return false
    end
    return person.nextActionAt <= time()
end

function Ownership:ListGuildOfficers()
    local list = {}
    local seen = {}
    if IsInGuild() then
        local num = GetNumGuildMembers()
        for i = 1, num do
            local name, _, rankIndex = GetGuildRosterInfo(i)
            if name and rankIndex and rankIndex <= 2 then
                local realm = GetRealmName()
                local key = name
                if realm and realm ~= "" and not name:find("-", 1, true) then
                    key = name .. "-" .. realm
                end
                if not seen[key] then
                    seen[key] = true
                    list[#list + 1] = key
                end
            end
        end
    end
    table.sort(list)
    return list
end

function Ownership:ListRecentOwners(store)
    store = store or GetStore()
    local seen = {}
    local list = {}
    if not store then
        return list
    end
    for _, person in pairs(store:GetPeople()) do
        local owner = person.owner
        if owner and owner ~= "" and not seen[owner] then
            seen[owner] = true
            list[#list + 1] = owner
        end
    end
    table.sort(list)
    return list
end

function Ownership:MergeOwner(existing, incoming)
    if not existing or not incoming then
        return
    end
    local incSince = incoming.ownerSince or 0
    local exSince = existing.ownerSince or 0
    if incoming.owner and incoming.owner ~= "" then
        if not existing.owner or incSince >= exSince then
            existing.owner = incoming.owner
            existing.ownerSince = incSince > 0 and incSince or time()
        end
    end
    if incoming.nextActionAt then
        local exAt = existing.nextActionAt or 0
        local incAt = incoming.nextActionAt
        local now = time()
        local exFuture = exAt > now
        local incFuture = incAt > now
        if incFuture and (not exFuture or incAt < exAt) then
            existing.nextActionAt = incAt
            existing.nextActionNote = incoming.nextActionNote or existing.nextActionNote
        elseif not incFuture and not exFuture and incAt > exAt then
            existing.nextActionAt = incAt
            existing.nextActionNote = incoming.nextActionNote or existing.nextActionNote
        elseif not existing.nextActionAt then
            existing.nextActionAt = incAt
            existing.nextActionNote = incoming.nextActionNote or ""
        end
    end
end

function Ownership:CountUnassigned(store)
    store = store or GetStore()
    local n = 0
    if not store then
        return n
    end
    for _, person in pairs(store:GetPeople()) do
        if person.status ~= "archived" and person.status ~= "rejected" and person.status ~= "accepted" then
            if not person.owner or person.owner == "" then
                n = n + 1
            end
        end
    end
    return n
end

function Ownership:CountFollowUpsDue(store)
    store = store or GetStore()
    local n = 0
    if not store then
        return n
    end
    for _, person in pairs(store:GetPeople()) do
        if self:IsFollowUpDue(person) then
            n = n + 1
        end
    end
    return n
end

function Ownership:CountMine(store)
    store = store or GetStore()
    local me = self:GetOfficerKey()
    local n = 0
    if not store then
        return n
    end
    for _, person in pairs(store:GetPeople()) do
        if person.owner == me and person.status ~= "archived" then
            n = n + 1
        end
    end
    return n
end

function Ownership:MaybeRemindFollowUps()
    local store = GetStore()
    if not store then
        return
    end
    local me = self:GetOfficerKey()
    local due = 0
    for _, person in pairs(store:GetPeople()) do
        if person.owner == me and self:IsFollowUpDue(person) then
            due = due + 1
        end
    end
    if due == 0 then
        return
    end
    local ui = GB.API:GetModuleConfig().ui
    local today = date("%Y-%m-%d")
    if ui.followupReminderShown == today then
        return
    end
    ui.followupReminderShown = today
    GB.API:Print(GB.L("FOLLOWUP_REMIND"), due)
end

function Ownership:GetLoadByOwner(store)
    store = store or GetStore()
    local loads = {}
    if not store then
        return loads
    end
    for _, person in pairs(store:GetPeople()) do
        local st = person.status
        if st ~= "archived" and st ~= "rejected" and st ~= "accepted" then
            local owner = person.owner or GB.L("OWNER_NONE")
            loads[owner] = (loads[owner] or 0) + 1
        end
    end
    return loads
end
