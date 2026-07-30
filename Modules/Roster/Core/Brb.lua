--- BRB raid — member signals absence for tonight's raid.

local GB = GuildBeacon
local Brb = {}
GB.Modules.Roster.Brb = Brb

local function PlayerKey()
    local name = UnitName("player")
    local realm = GetRealmName()
    if name and realm and realm ~= "" then
        return name .. "-" .. realm
    end
    return name
end

function Brb:SetMyBrb(active, note)
    local store = GB.Modules.Roster and GB.Modules.Roster.Store
    if not store then
        return false
    end
    local key = PlayerKey()
    local member = store:GetMember(key)
    if not member then
        member = { key = key, role = "unknown", status = "core" }
    end
    if active then
        member.brb = { active = true, note = note or "", at = time() }
    else
        member.brb = nil
    end
    store:SetMember(key, member)
    GB.API:DispatchInternal("GUILDBEACON_ROSTER_NEEDS_CHANGED", key)
    return true
end

function Brb:IsBrb(key)
    local store = GB.Modules.Roster and GB.Modules.Roster.Store
    local member = store and store:GetMember(key)
    return member and member.brb and member.brb.active == true
end

function Brb:ListBrbTonight()
    local store = GB.Modules.Roster and GB.Modules.Roster.Store
    if not store then
        return {}
    end
    local out = {}
    for key, member in pairs(store:GetMembers()) do
        if member.brb and member.brb.active then
            out[#out + 1] = { key = key, note = member.brb.note or "" }
        end
    end
    return out
end

function Brb:GetMyBrb()
    return self:IsBrb(PlayerKey())
end
