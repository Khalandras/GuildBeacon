--- Export schema versions and payload normalization.

local GB = GuildBeacon
GB.Modules.Sync = GB.Modules.Sync or {}
local Schema = {}
GB.Modules.Sync.Schema = Schema

Schema.CURRENT = 4
Schema.MIN_IMPORT = 1

function Schema:GetLabel(version)
    version = version or Schema.CURRENT
    return string.format("v%d", version)
end

function Schema:NormalizePayload(payload)
    if type(payload) ~= "table" then
        return nil, 0
    end
    local version = tonumber(payload.schemaVersion) or 1
    if version >= 3 and type(payload.data) == "table" then
        return payload.data, version, payload
    end
    return payload, version, payload
end

function Schema:Validate(payload)
    local data, version = self:NormalizePayload(payload)
    if not data then
        return false, "invalid"
    end
    if version < Schema.MIN_IMPORT or version > Schema.CURRENT then
        return false, "version"
    end
    local store = data.candidateStore or data
    if type(store) ~= "table" then
        return false, "no_data"
    end
    if not store.people and not store.messages then
        return false, "no_candidates"
    end
    return true, version
end
