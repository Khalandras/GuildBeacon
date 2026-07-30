--- Community data: focus, directory, thanks, events (MVP).

local GB = GuildBeacon
GB.Modules.Community = GB.Modules.Community or {}
local Store = {}
GB.Modules.Community.Store = Store

local function GetCommunityTable()
    local gs = GB.Internal.GuildStore
    if gs and gs:IsEnabled() then
        local record = gs:GetRecord()
        if record then
            record.community = record.community or {}
            local c = record.community
            c.focus = c.focus or { "", "", "" }
            c.directory = c.directory or {}
            c.thanks = c.thanks or {}
            c.events = c.events or {}
            return c
        end
    end
    local profile = GB.API:GetProfile()
    profile.community = profile.community or {}
    local c = profile.community
    c.focus = c.focus or { "", "", "" }
    c.directory = c.directory or {}
    c.thanks = c.thanks or {}
    c.events = c.events or {}
    return c
end

function Store:GetCommunityRaw()
    return GetCommunityTable()
end

function Store:SaveDuoSuggestion(suggestion)
    if not suggestion then
        return false
    end
    local c = GetCommunityTable()
    c.duoSuggestions = c.duoSuggestions or {}
    c.duoSuggestions[#c.duoSuggestions + 1] = suggestion
    while #c.duoSuggestions > 20 do
        table.remove(c.duoSuggestions, 1)
    end
    return true
end

function Store:GetLatestDuoSuggestion()
    local c = GetCommunityTable()
    local list = c.duoSuggestions or {}
    return list[#list]
end

function Store:GetFocus()
    return GetCommunityTable().focus
end

function Store:SetFocusItem(index, text)
    local focus = GetCommunityTable().focus
    if index >= 1 and index <= 3 then
        focus[index] = text or ""
        GB.API:DispatchInternal("GUILDBEACON_COMMUNITY_EVENT", "focus")
        return true
    end
    return false
end

function Store:GetDirectory()
    return GetCommunityTable().directory
end

function Store:SetDirectory(entries)
    if type(entries) ~= "table" then
        return false
    end
    GetCommunityTable().directory = entries
    GB.API:DispatchInternal("GUILDBEACON_COMMUNITY_EVENT", "directory")
    return true
end

function Store:AddDirectoryEntry(role, contact, note)
    local dir = GetCommunityTable().directory
    dir[#dir + 1] = { role = role or "", contact = contact or "", note = note or "" }
    GB.API:DispatchInternal("GUILDBEACON_COMMUNITY_EVENT", "directory")
    return true
end

function Store:AddThank(toName, message)
    if not toName or toName == "" then
        return false
    end
    local player = UnitName("player")
    local realm = GetRealmName()
    if player and realm and realm ~= "" then
        player = player .. "-" .. realm
    end
    local thanks = GetCommunityTable().thanks
    thanks[#thanks + 1] = {
        from = player,
        to = toName,
        message = message or "",
        at = time(),
    }
    while #thanks > 50 do
        table.remove(thanks, 1)
    end
    GB.API:DispatchInternal("GUILDBEACON_COMMUNITY_EVENT", "thanks")
    return true
end

function Store:GetRecentThanks(limit)
    limit = limit or 10
    local thanks = GetCommunityTable().thanks
    local out = {}
    for i = #thanks, math.max(1, #thanks - limit + 1), -1 do
        out[#out + 1] = thanks[i]
    end
    return out
end

function Store:GetEvents()
    return GetCommunityTable().events
end

function Store:AddEvent(title, whenText)
    local events = GetCommunityTable().events
    local id = "e" .. time()
    events[#events + 1] = {
        id = id,
        title = title or GB.L("COMMUNITY_EVENT_DEFAULT"),
        when = whenText or "",
        rsvp = {},
        createdAt = time(),
    }
    GB.API:DispatchInternal("GUILDBEACON_COMMUNITY_EVENT", "event")
    return id
end

function Store:SetEventRsvp(eventId, playerKey, status)
    for _, ev in ipairs(GetCommunityTable().events) do
        if ev.id == eventId then
            ev.rsvp = ev.rsvp or {}
            ev.rsvp[playerKey] = status
            GB.API:DispatchInternal("GUILDBEACON_COMMUNITY_EVENT", "rsvp")
            return true
        end
    end
    return false
end

function Store:EnsureDefaults()
    local dir = GetCommunityTable().directory
    if #dir == 0 then
        dir[1] = { role = GB.L("DIR_ROLE_GM"), contact = "", note = GB.L("DIR_NOTE_GM") }
        dir[2] = { role = GB.L("DIR_ROLE_RECRUIT"), contact = "", note = GB.L("DIR_NOTE_RECRUIT") }
    end
end
