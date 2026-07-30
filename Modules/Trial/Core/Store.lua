--- Trial period tracking on candidates.

local GB = GuildBeacon
GB.Modules.Trial = GB.Modules.Trial or {}
local Store = {}
GB.Modules.Trial.Store = Store

local function GetCandidates()
    return GB.Modules.Candidates and GB.Modules.Candidates.Store
end

function Store:EnsureTrial(person)
    if not person then
        return nil
    end
    person.trial = person.trial or {
        startAt = time(),
        goalRaids = (GB.API:GetModuleConfig().candidates or {}).trialGoalRaids or 3,
        raids = { false, false, false },
        notes = "",
    }
    person.trial.raids = person.trial.raids or { false, false, false }
    if person.trial.goalRaids == nil then
        person.trial.goalRaids = 3
    end
    return person.trial
end

function Store:GetTrial(key)
    local candidates = GetCandidates()
    if not candidates then
        return nil
    end
    local person = candidates:GetPerson(key)
    return person and self:EnsureTrial(person)
end

function Store:SetRaidDone(key, index, done)
    local candidates = GetCandidates()
    if not candidates then
        return
    end
    local person = candidates:GetPerson(key)
    if not person then
        return
    end
    local trial = self:EnsureTrial(person)
    trial.raids[index] = done and true or false
    candidates:AddTimelineEvent(person, "trial", string.format("raid%d=%s", index, done and "1" or "0"))
    GB.API:DispatchInternal("GUILDBEACON_TRIAL_UPDATED", key, person)
end

function Store:CountCompleted(trial)
    local n = 0
    for _, done in ipairs(trial.raids or {}) do
        if done then
            n = n + 1
        end
    end
    return n
end

function Store:SetSponsor(key, sponsor)
    local person = GetCandidates() and GetCandidates():GetPerson(key)
    if not person then
        return false
    end
    local trial = self:EnsureTrial(person)
    trial.sponsor = sponsor or ""
    GB.API:DispatchInternal("GUILDBEACON_TRIAL_UPDATED", key, person)
    return true
end

function Store:DecideTrial(key, decision)
    local candidates = GetCandidates()
    if not candidates then
        return false
    end
    local person = candidates:GetPerson(key)
    if not person or person.status ~= "trial" then
        return false
    end
    if decision == "accept" then
        candidates:SetStatus(key, "accepted")
    elseif decision == "extend" then
        local trial = self:EnsureTrial(person)
        trial.extended = (trial.extended or 0) + 1
        trial.goalRaids = (trial.goalRaids or 3) + 1
        candidates:AddTimelineEvent(person, "trial", GB.L("TRIAL_EXTENDED"))
    elseif decision == "reject" then
        candidates:CloseCandidate(key, "reject", "bad_fit")
    end
    return true
end

function Store:IsComplete(trial)
    if not trial then
        return false
    end
    return self:CountCompleted(trial) >= (trial.goalRaids or 3)
end
