--- Co-playmate frequency from session interests.

local GB = GuildBeacon
local CoPlay = {}
GB.Modules.Sessions.CoPlay = CoPlay

function CoPlay:BuildPairCounts()
    local sessions = GB.Modules.Sessions and GB.Modules.Sessions.Store
    if not sessions then
        return {}
    end
    local pairs = {}
    for _, session in ipairs(sessions:ListActive()) do
        local keys = {}
        if session.leader then
            keys[#keys + 1] = session.leader
        end
        for key in pairs(session.interests or {}) do
            keys[#keys + 1] = key
        end
        for i = 1, #keys do
            for j = i + 1, #keys do
                local a, b = keys[i], keys[j]
                if a > b then
                    a, b = b, a
                end
                local id = a .. "|" .. b
                pairs[id] = (pairs[id] or 0) + 1
            end
        end
    end
    return pairs
end

function CoPlay:GetPairCount(a, b)
    if a > b then
        a, b = b, a
    end
    local pairs = self:BuildPairCounts()
    return pairs[a .. "|" .. b] or 0
end

function CoPlay:GetTopPairs(limit)
    limit = limit or 5
    local pairs = self:BuildPairCounts()
    local list = {}
    for id, count in pairs(pairs) do
        list[#list + 1] = { id = id, count = count }
    end
    table.sort(list, function(x, y)
        return x.count > y.count
    end)
    local out = {}
    for i = 1, math.min(limit, #list) do
        local a, b = list[i].id:match("^(.-)|(.+)$")
        out[#out + 1] = { a = a, b = b, count = list[i].count }
    end
    return out
end

function CoPlay:GetHabitualMates(playerKey, limit)
    limit = limit or 3
    local pairs = self:BuildPairCounts()
    local list = {}
    for id, count in pairs(pairs) do
        local a, b = id:match("^(.-)|(.+)$")
        if a == playerKey or b == playerKey then
            list[#list + 1] = { mate = (a == playerKey) and b or a, count = count }
        end
    end
    table.sort(list, function(x, y)
        return x.count > y.count
    end)
    local out = {}
    for i = 1, math.min(limit, #list) do
        out[#out + 1] = list[i]
    end
    return out
end
