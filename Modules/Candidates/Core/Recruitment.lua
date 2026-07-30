--- Recruitment memory, filters, and analytics.

local GB = GuildBeacon
GB.Modules.Candidates = GB.Modules.Candidates or {}
local Recruitment = {}
GB.Modules.Candidates.Recruitment = Recruitment

Recruitment.STATUS_ORDER = {
    new = 1,
    contacted = 2,
    trial = 3,
    accepted = 4,
    rejected = 5,
    archived = 6,
}

Recruitment.PRESET_FILTERS = { "@accepted_recent", "@stale", "@trial_active" }

Recruitment.REJECT_REASONS = { "bad_fit", "ghost", "full", "other" }

function Recruitment:GetOfficerKey()
    local name = UnitName("player")
    local realm = GetRealmName()
    if name and realm and realm ~= "" then
        return name .. "-" .. realm
    end
    return name
end

function Recruitment:DaysSince(ts)
    if not ts or ts == 0 then
        return nil
    end
    return math.floor((time() - ts) / 86400)
end

function Recruitment:GetConfig()
    return GB.API:GetModuleConfig().candidates or {}
end

function Recruitment:StatusRank(status)
    return self.STATUS_ORDER[status] or 99
end

function Recruitment:PickStatus(a, b)
    if self:StatusRank(a) >= self:StatusRank(b) then
        return a
    end
    return b
end

function Recruitment:MatchesFilter(person, filterStatus)
    if not person then
        return false
    end
    filterStatus = filterStatus or ""
    if filterStatus == "" then
        return person.status ~= "archived"
    end
    if filterStatus == "@accepted_recent" then
        if person.status ~= "accepted" or not person.acceptedAt then
            return false
        end
        local days = self:DaysSince(person.acceptedAt)
        return days ~= nil and days <= 30
    end
    if filterStatus == "@stale" then
        return self:IsStale(person)
    end
    if filterStatus == "@trial_active" then
        return person.status == "trial"
    end
    if filterStatus == "@archived" then
        return person.status == "archived"
    end
    return person.status == filterStatus
end

function Recruitment:IsStale(person)
    if not person then
        return false
    end
    local status = person.status
    if status == "accepted" or status == "rejected" or status == "archived" then
        return false
    end
    local staleDays = self:GetConfig().staleDays or 5
    local since = person.lastSeen or person.firstSeen or 0
    local days = self:DaysSince(since)
    return days ~= nil and days >= staleDays
end

function Recruitment:FormatJourney(person)
    if not person then
        return ""
    end
    local parts = {}
    if person.contactedAt then
        parts[#parts + 1] = GB.L("JOURNEY_CONTACTED")
    end
    if person.trialStartedAt then
        parts[#parts + 1] = GB.L("JOURNEY_TRIAL")
    end
    if person.acceptedAt then
        parts[#parts + 1] = string.format(GB.L("JOURNEY_ACCEPTED"), date("%Y-%m-%d", person.acceptedAt))
    elseif person.rejectedAt then
        parts[#parts + 1] = GB.L("JOURNEY_REJECTED")
    end
    if person.handledBy and person.handledBy ~= "" then
        parts[#parts + 1] = string.format(GB.L("JOURNEY_HANDLER"), person.handledBy)
    end
    if person.owner and person.owner ~= "" then
        parts[#parts + 1] = string.format(GB.L("JOURNEY_OWNER"), person.owner)
    end
    if person.rosterKey then
        parts[#parts + 1] = GB.L("JOURNEY_ON_ROSTER")
    end
    return table.concat(parts, " · ")
end

function Recruitment:GetStats(store)
    store = store or (GB.Modules.Candidates and GB.Modules.Candidates.Store)
    if not store then
        return {}
    end
    local now = time()
    local monthAgo = now - 30 * 86400
    local stats = {
        acceptedMonth = 0,
        staleCount = 0,
        trialActive = 0,
        medianDaysToAccept = nil,
        conversionPct = nil,
        acceptDurations = {},
    }
    local accepted = 0
    local rejected = 0
    for _, person in pairs(store:GetPeople()) do
        if person.status == "trial" then
            stats.trialActive = stats.trialActive + 1
        end
        if self:IsStale(person) then
            stats.staleCount = stats.staleCount + 1
        end
        if person.acceptedAt and person.acceptedAt >= monthAgo then
            stats.acceptedMonth = stats.acceptedMonth + 1
        end
        if person.acceptedAt then
            accepted = accepted + 1
            local start = person.contactedAt or person.firstSeen
            if start and person.acceptedAt > start then
                stats.acceptDurations[#stats.acceptDurations + 1] = (person.acceptedAt - start) / 86400
            end
        elseif person.rejectedAt and person.rejectedAt >= monthAgo - 60 * 86400 then
            rejected = rejected + 1
        end
    end
    if #stats.acceptDurations > 0 then
        table.sort(stats.acceptDurations)
        local mid = math.ceil(#stats.acceptDurations / 2)
        stats.medianDaysToAccept = math.floor(stats.acceptDurations[mid] + 0.5)
    end
    local decided = accepted + rejected
    if decided > 0 then
        stats.conversionPct = math.floor((accepted / decided) * 100 + 0.5)
    end
    return stats
end

function Recruitment:GetStaleList(store)
    store = store or (GB.Modules.Candidates and GB.Modules.Candidates.Store)
    local list = {}
    if not store then
        return list
    end
    for key, person in pairs(store:GetPeople()) do
        if self:IsStale(person) then
            list[#list + 1] = key
        end
    end
    return list
end

function Recruitment:MaybeRemindStale()
    if IsInGuild() then
        local rank = select(3, GetGuildInfo("player"))
        if rank == nil or rank > 2 then
            return
        end
    end
    local ui = GB.API:GetModuleConfig().ui
    local today = date("%Y-%m-%d")
    if ui.staleReminderShown == today then
        return
    end
    local store = GB.Modules.Candidates and GB.Modules.Candidates.Store
    if not store then
        return
    end
    local stale = self:GetStaleList(store)
    if #stale == 0 then
        return
    end
    ui.staleReminderShown = today
    GB.API:Print(GB.L("STALE_REMIND"), #stale)
end

function Recruitment:RunMaintenance(store)
    store = store or (GB.Modules.Candidates and GB.Modules.Candidates.Store)
    if not store or not store.GetPeople then
        return
    end
    local days = self:GetConfig().autoArchiveAcceptedDays or 0
    if days <= 0 then
        return
    end
    for key, person in pairs(store:GetPeople()) do
        if person.status == "accepted" and person.acceptedAt then
            local elapsed = self:DaysSince(person.acceptedAt)
            if elapsed and elapsed >= days then
                store:SetStatus(key, "archived", { auto = true })
            end
        end
    end
end
