--- Play-together sessions (M+, raid fill, need help).

local GB = GuildBeacon
GB.Modules.Sessions = GB.Modules.Sessions or {}
local Store = {}
GB.Modules.Sessions.Store = Store

local function PlayerKey()
    local name = UnitName("player")
    local realm = GetRealmName()
    if name and realm and realm ~= "" then
        return name .. "-" .. realm
    end
    return name
end

local function GetSessionsRoot()
    local gs = GB.Internal.GuildStore
    if gs and gs:IsEnabled() then
        local record = gs:GetRecord()
        if record then
            record.sessions = record.sessions or { active = {} }
            record.sessions.active = record.sessions.active or {}
            return record.sessions
        end
    end
    local profile = GB.API:GetProfile()
    profile.sessions = profile.sessions or { active = {} }
    profile.sessions.active = profile.sessions.active or {}
    return profile.sessions
end

function Store:ListActive()
    local list = {}
    for id, session in pairs(GetSessionsRoot().active) do
        session.id = id
        list[#list + 1] = session
    end
    table.sort(list, function(a, b)
        return (a.createdAt or 0) > (b.createdAt or 0)
    end)
    return list
end

function Store:GetSession(id)
    return GetSessionsRoot().active[id]
end

function Store:CreateSession(opts)
    opts = opts or {}
    local id = "s" .. tostring(time()) .. tostring(math.random(100, 999))
    local session = {
        type = opts.type or "mplus",
        bracket = opts.bracket or "+10",
        title = opts.title or GB.L("SESSION_DEFAULT_TITLE"),
        leader = PlayerKey(),
        note = opts.note or "",
        interests = {},
        createdAt = time(),
    }
    GetSessionsRoot().active[id] = session
    GB.API:DispatchInternal("GUILDBEACON_SESSION_POSTED", id, session)
    return id
end

function Store:RegisterInterest(sessionId)
    local session = self:GetSession(sessionId)
    if not session then
        return false
    end
    local key = PlayerKey()
    session.interests = session.interests or {}
    session.interests[key] = true
    GB.API:DispatchInternal("GUILDBEACON_SESSION_INTEREST", sessionId, key)
    return true
end

function Store:CloseSession(sessionId)
    if GetSessionsRoot().active[sessionId] then
        GetSessionsRoot().active[sessionId] = nil
        return true
    end
    return false
end

function Store:CountActive()
    local n = 0
    for _ in pairs(GetSessionsRoot().active) do
        n = n + 1
    end
    return n
end
