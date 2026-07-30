--- Ambassador referrals — friend referred by a guild member.

local GB = GuildBeacon
GB.Modules.Candidates = GB.Modules.Candidates or {}
local Ambassador = {}
GB.Modules.Candidates.Ambassador = Ambassador

local function GetStore()
    return GB.Modules.Candidates.Store
end

local function GetWidgets()
    return GB.UI and GB.UI.Widgets
end

local function NormalizeKey(name)
    name = strtrim(name or "")
    if name == "" then
        return nil
    end
    local widgets = GetWidgets()
    if widgets and widgets.ParseNameRealm then
        local n, realm = widgets:ParseNameRealm(name)
        if n and realm and not name:find("-") then
            return n .. "-" .. realm
        end
    end
    if not name:find("-") then
        local realm = GetRealmName()
        if realm and realm ~= "" then
            return name .. "-" .. realm
        end
    end
    return name
end

function Ambassador:CreateReferral(ambassadorKey, friendName, note)
    ambassadorKey = strtrim(ambassadorKey or "")
    friendName = NormalizeKey(friendName)
    if not friendName or ambassadorKey == "" then
        return false, "invalid"
    end
    local store = GetStore()
    if not store then
        return false, "no_store"
    end
    local person = store:GetPerson(friendName)
    if not person then
        store:TouchPerson(friendName, {
            from = friendName,
            body = note or "",
            at = time(),
            channel = "referral",
        })
        person = store:GetPerson(friendName)
    end
    if not person then
        return false, "create_failed"
    end
    person.referredBy = ambassadorKey
    store:AddTag(friendName, GB.L("TAG_REFERRED"))
    if note and note ~= "" then
        local existing = person.notes or ""
        if existing == "" then
            store:SetNotes(friendName, note)
        else
            store:SetNotes(friendName, existing .. "\n" .. note)
        end
    end
    store:AddTimelineEvent(person, "referral", ambassadorKey)
    GB.API:DispatchInternal("GUILDBEACON_CANDIDATE_UPDATED", friendName, person)
    return true, friendName
end

function Ambassador:FormatBadge(person)
    if not person or not person.referredBy or person.referredBy == "" then
        return ""
    end
    return string.format(GB.L("BADGE_AMBASSADOR"), person.referredBy)
end
