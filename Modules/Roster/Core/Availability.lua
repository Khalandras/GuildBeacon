--- Raid tonight availability (per member, per day).

local GB = GuildBeacon
local Availability = {}
GB.Modules.Roster.Availability = Availability

local STATUSES = { yes = true, maybe = true, no = true }

local function PlayerKey()
    local name = UnitName("player")
    local realm = GetRealmName()
    if name and realm and realm ~= "" then
        return name .. "-" .. realm
    end
    return name
end

local function TodayKey()
    return date("%Y-%m-%d")
end

local function GetAvailabilityRoot()
    local gs = GB.Internal.GuildStore
    if gs and gs:IsEnabled() then
        local record = gs:GetRecord()
        if record then
            record.roster = record.roster or {}
            record.roster.availability = record.roster.availability or {}
            return record.roster.availability
        end
    end
    local profile = GB.API:GetProfile()
    profile.roster = profile.roster or {}
    profile.roster.availability = profile.roster.availability or {}
    return profile.roster.availability
end

function Availability:GetMyStatus()
    local root = GetAvailabilityRoot()
    local day = root[TodayKey()] or {}
    return day[PlayerKey()]
end

function Availability:SetMyStatus(status)
    if status and not STATUSES[status] then
        return false
    end
    local root = GetAvailabilityRoot()
    local dayKey = TodayKey()
    root[dayKey] = root[dayKey] or {}
    root[dayKey][PlayerKey()] = status
    GB.API:DispatchInternal("GUILDBEACON_ROSTER_NEEDS_CHANGED", "availability")
    return true
end

function Availability:ListTonight()
    local root = GetAvailabilityRoot()
    local day = root[TodayKey()] or {}
    local list = {}
    for key, status in pairs(day) do
        list[#list + 1] = { key = key, status = status }
    end
    table.sort(list, function(a, b)
        return (a.key or "") < (b.key or "")
    end)
    return list
end

function Availability:CountByStatus()
    local counts = { yes = 0, maybe = 0, no = 0 }
    for _, entry in ipairs(self:ListTonight()) do
        if counts[entry.status] then
            counts[entry.status] = counts[entry.status] + 1
        end
    end
    return counts
end

function Availability:GetAbsentMembers()
    local roster = GB.Modules.Roster and GB.Modules.Roster.Store
    if not roster then
        return {}
    end
    local out = {}
    for key, member in pairs(roster:GetMembers()) do
        if member.longAbsence then
            out[#out + 1] = { key = key, note = member.absenceNote or "" }
        end
    end
    return out
end
