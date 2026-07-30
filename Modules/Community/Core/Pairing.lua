--- Duo surprise — propose deux membres avec peu d'historique de co-play.

local GB = GuildBeacon
local Pairing = {}
GB.Modules.Community.Pairing = Pairing

local function PlayerKey()
    local name = UnitName("player")
    local realm = GetRealmName()
    if name and realm and realm ~= "" then
        return name .. "-" .. realm
    end
    return name
end

function Pairing:SuggestDuo()
    local coPlay = GB.Modules.Sessions and GB.Modules.Sessions.CoPlay
    local roster = GB.Modules.Roster and GB.Modules.Roster.Store
    if not roster then
        return nil
    end
    local members = roster:ListByStatus(nil)
    if #members < 2 then
        return nil
    end

    local keys = {}
    for _, m in ipairs(members) do
        if m.key then
            keys[#keys + 1] = m.key
        end
    end

    local bestA, bestB, bestScore = nil, nil, -1
    for i = 1, #keys do
        for j = i + 1, #keys do
            local a, b = keys[i], keys[j]
            local score = 0
            if coPlay and coPlay.GetPairCount then
                score = coPlay:GetPairCount(a, b)
            else
                score = math.random(0, 5)
            end
            if bestA == nil or score < bestScore then
                bestA, bestB, bestScore = a, b, score
            end
        end
    end

    if not bestA then
        return nil
    end

    local suggestion = {
        a = bestA,
        b = bestB,
        at = time(),
        by = PlayerKey(),
        reason = GB.L("DUO_REASON_LOW_COPLAY"),
    }

    local store = GB.Modules.Community and GB.Modules.Community.Store
    if store and store.SaveDuoSuggestion then
        store:SaveDuoSuggestion(suggestion)
    end
    GB.API:DispatchInternal("GUILDBEACON_COMMUNITY_EVENT", "duo")
    return suggestion
end

function Pairing:GetLatest()
    local store = GB.Modules.Community and GB.Modules.Community.Store
    return store and store.GetLatestDuoSuggestion and store:GetLatestDuoSuggestion()
end
