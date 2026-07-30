--- Structured CRM fields on candidates.

local GB = GuildBeacon
GB.Modules.Candidates = GB.Modules.Candidates or {}
local Fields = {}
GB.Modules.Candidates.Fields = Fields

Fields.FIELD_IDS = { "specRole", "schedule", "logsUrl", "prevGuild", "motivation", "discord" }

function Fields:DefaultFields()
    return {
        specRole = "",
        schedule = "",
        logsUrl = "",
        prevGuild = "",
        motivation = "",
        discord = "",
    }
end

function Fields:EnsurePerson(person)
    if not person then
        return nil
    end
    if type(person.fields) ~= "table" then
        person.fields = self:DefaultFields()
    else
        for _, id in ipairs(self.FIELD_IDS) do
            if person.fields[id] == nil then
                person.fields[id] = ""
            end
        end
    end
    return person.fields
end

function Fields:Get(person, fieldId)
    local fields = self:EnsurePerson(person)
    if not fields then
        return ""
    end
    return fields[fieldId] or ""
end

function Fields:Set(person, fieldId, value)
    if not person or not fieldId then
        return false
    end
    local fields = self:EnsurePerson(person)
    value = strtrim(value or "")
    if fields[fieldId] == value then
        return false
    end
    fields[fieldId] = value
    return true
end

function Fields:CanStartTrial(person)
    local spec = self:Get(person, "specRole")
    return spec ~= nil and spec ~= ""
end

function Fields:MergeFields(existing, incoming)
    if not existing or not incoming or type(incoming) ~= "table" then
        return
    end
    self:EnsurePerson(existing)
    for _, id in ipairs(self.FIELD_IDS) do
        local inc = incoming[id]
        if inc and inc ~= "" then
            local cur = existing.fields[id] or ""
            if #inc > #cur then
                existing.fields[id] = inc
            end
        end
    end
end

function Fields:InferSpecFromHints(person)
    if not person then
        return
    end
    local fields = self:EnsurePerson(person)
    if fields.specRole ~= "" then
        return
    end
    if person.hints and person.hints.role then
        fields.specRole = person.hints.role
    end
end
