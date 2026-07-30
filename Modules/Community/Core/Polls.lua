--- Quick guild polls (yes/no or multi-option).

local GB = GuildBeacon
local Polls = {}
GB.Modules.Community.Polls = Polls

local function GetPollsTable()
    local store = GB.Modules.Community and GB.Modules.Community.Store
    if not store then
        return nil
    end
    local c = store.GetCommunityRaw and store:GetCommunityRaw() or nil
    if not c then
        return nil
    end
    c.polls = c.polls or {}
    return c.polls
end

local function PlayerKey()
    local name = UnitName("player")
    local realm = GetRealmName()
    if name and realm and realm ~= "" then
        return name .. "-" .. realm
    end
    return name
end

function Polls:ListActive()
    local polls = GetPollsTable()
    if not polls then
        return {}
    end
    local out = {}
    local now = time()
    for _, poll in ipairs(polls) do
        if poll and poll.active ~= false and (not poll.expiresAt or poll.expiresAt > now) then
            out[#out + 1] = poll
        end
    end
    return out
end

function Polls:Create(question, options)
    if not question or question == "" then
        return nil
    end
    local polls = GetPollsTable()
    if not polls then
        return nil
    end
    options = options or { GB.L("POLL_YES"), GB.L("POLL_NO") }
    local id = "p" .. time()
    local poll = {
        id = id,
        question = question,
        options = options,
        votes = {},
        active = true,
        createdAt = time(),
        expiresAt = time() + 7 * 86400,
        createdBy = PlayerKey(),
    }
    polls[#polls + 1] = poll
    GB.API:DispatchInternal("GUILDBEACON_COMMUNITY_EVENT", "poll")
    return id
end

function Polls:Vote(pollId, optionIndex)
    local polls = GetPollsTable()
    if not polls then
        return false
    end
    local key = PlayerKey()
    for _, poll in ipairs(polls) do
        if poll.id == pollId then
            poll.votes = poll.votes or {}
            poll.votes[key] = optionIndex
            GB.API:DispatchInternal("GUILDBEACON_COMMUNITY_EVENT", "poll_vote")
            return true
        end
    end
    return false
end

function Polls:GetResults(pollId)
    for _, poll in ipairs(GetPollsTable() or {}) do
        if poll.id == pollId then
            local counts = {}
            for i = 1, #(poll.options or {}) do
                counts[i] = 0
            end
            for _, idx in pairs(poll.votes or {}) do
                if counts[idx] then
                    counts[idx] = counts[idx] + 1
                end
            end
            return poll, counts
        end
    end
    return nil, nil
end

function Polls:Close(pollId)
    local polls = GetPollsTable()
    if not polls then
        return false
    end
    for _, poll in ipairs(polls) do
        if poll.id == pollId then
            poll.active = false
            return true
        end
    end
    return false
end
