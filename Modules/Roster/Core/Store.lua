--- Guild roster members (core / bench / trial).

local GB = GuildBeacon
GB.Modules.Roster = GB.Modules.Roster or {}
local Store = {}
GB.Modules.Roster.Store = Store

local function GetMembersTable()
    local gs = GB.Internal.GuildStore
    if gs and gs:IsEnabled() then
        local record = gs:GetRecord()
        if record then
            record.roster = record.roster or { members = {} }
            record.roster.members = record.roster.members or {}
            return record.roster.members
        end
    end
    local profile = GB.API:GetProfile()
    profile.roster = profile.roster or { members = {} }
    profile.roster.members = profile.roster.members or {}
    return profile.roster.members
end

function Store:GetMembers()
    return GetMembersTable()
end

function Store:GetMember(key)
    return GetMembersTable()[key]
end

function Store:SetMember(key, data)
    if not key or key == "" then
        return false
    end
    data = data or {}
    data.key = key
    data.updatedAt = time()
    data.attendance = data.attendance or (self:GetMember(key) and self:GetMember(key).attendance) or {}
    GetMembersTable()[key] = data
    GB.API:DispatchInternal("GUILDBEACON_ROSTER_NEEDS_CHANGED", key)
    return true
end

function Store:SetMemberStatus(key, status)
    local member = self:GetMember(key)
    if not member then
        return false
    end
    member.status = status
    member.updatedAt = time()
    GB.API:DispatchInternal("GUILDBEACON_ROSTER_NEEDS_CHANGED", key)
    return true
end

function Store:SetLootIntent(key, intent)
    local member = self:GetMember(key)
    if not member then
        return false
    end
    member.lootIntent = intent or "none"
    member.updatedAt = time()
    GB.API:DispatchInternal("GUILDBEACON_ROSTER_NEEDS_CHANGED", key)
    return true
end

function Store:SetLongAbsence(key, enabled, note)
    local member = self:GetMember(key)
    if not member then
        return false
    end
    member.longAbsence = enabled and true or false
    member.absenceNote = note or ""
    member.updatedAt = time()
    GB.API:DispatchInternal("GUILDBEACON_ROSTER_NEEDS_CHANGED", key)
    return true
end

function Store:GetAttendanceColor(member, day)
    local att = member and member.attendance
    local v = att and att[day]
    if v == true then
        return 0.27, 0.77, 0.55
    elseif v == false then
        return 0.77, 0.35, 0.35
    end
    return 0.35, 0.33, 0.40
end

function Store:ToggleAttendance(key, day)
    local member = self:GetMember(key)
    if not member then
        return false
    end
    member.attendance = member.attendance or {}
    local v = member.attendance[day]
    if v == true then
        member.attendance[day] = false
    elseif v == false then
        member.attendance[day] = nil
    else
        member.attendance[day] = true
    end
    member.updatedAt = time()
    GB.API:DispatchInternal("GUILDBEACON_ROSTER_NEEDS_CHANGED", key)
    return true
end

function Store:ImportFromGuild()
    if not IsInGuild() then
        return 0
    end
    local added = 0
    local total = GetNumGuildMembers()
    for i = 1, total do
        local name, _, rankIndex, _, _, _, _, _, _, _, classFile = GetGuildRosterInfo(i)
        if name and name ~= "" then
            local key = Ambiguate(name, "none")
            if not self:GetMember(key) then
                self:SetMember(key, {
                    key = key,
                    role = classFile or "unknown",
                    status = "core",
                    guildRank = rankIndex,
                })
                added = added + 1
            end
        end
    end
    return added
end

function Store:RemoveMember(key)
    if GetMembersTable()[key] then
        GetMembersTable()[key] = nil
        GB.API:DispatchInternal("GUILDBEACON_ROSTER_NEEDS_CHANGED", key)
        return true
    end
    return false
end

function Store:PromoteFromCandidate(person)
    if not person or not person.key then
        return false
    end
    local now = time()
    return self:SetMember(person.key, {
        key = person.key,
        role = person.mainSpec or "unknown",
        status = person.status == "trial" and "trial" or "core",
        fromCandidate = true,
        candidateKey = person.key,
        acceptedAt = person.acceptedAt or now,
    })
end

function Store:ListByStatus(status)
    local list = {}
    for key, member in pairs(self:GetMembers()) do
        if not status or status == "" or member.status == status then
            list[#list + 1] = member
        end
    end
    table.sort(list, function(a, b)
        return (a.key or "") < (b.key or "")
    end)
    return list
end
