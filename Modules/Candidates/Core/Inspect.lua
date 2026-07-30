--- Live inspect — ilvl and enchant/gem optimization when unit is visible.

local GB = GuildBeacon
GB.Modules.Candidates = GB.Modules.Candidates or {}
local Inspect = {}
GB.Modules.Candidates.Inspect = Inspect

local ENCHANT_SLOTS = {
    INVSLOT_BACK,
    INVSLOT_CHEST,
    INVSLOT_WRIST,
    INVSLOT_LEGS,
    INVSLOT_FEET,
    INVSLOT_FINGER1,
    INVSLOT_FINGER2,
    INVSLOT_MAINHAND,
    INVSLOT_OFFHAND,
}

local GEM_SLOTS = {
    INVSLOT_HEAD,
    INVSLOT_NECK,
    INVSLOT_WRIST,
    INVSLOT_WAIST,
    INVSLOT_FINGER1,
    INVSLOT_FINGER2,
}

local pendingKey
local pendingPerson
local pendingSilent
local frame

local function ParseEnchantId(link)
    if not link then
        return 0
    end
    local item = link:match("item:([%d:]+)")
    if not item then
        return 0
    end
    local parts = { strsplit(":", item) }
    return tonumber(parts[3]) or 0
end

local function CountSockets(link)
    if not link or not C_Item or not C_Item.GetItemNumSockets then
        return 0, 0
    end
    local n = C_Item.GetItemNumSockets(link) or 0
    if n <= 0 then
        return 0, 0
    end
    local filled = 0
    local item = link:match("item:([%d:]+)")
    if item then
        local parts = { strsplit(":", item) }
        for i = 18, 20 do
            local gemId = tonumber(parts[i])
            if gemId and gemId > 0 then
                filled = filled + 1
            end
        end
    end
    return n, filled
end

function Inspect:FindUnitToken(name, realm)
    if not name then
        return nil
    end
    local function matches(unit)
        if not UnitExists(unit) then
            return false
        end
        local uName, uRealm = UnitName(unit)
        if uName ~= name then
            return false
        end
        if realm and realm ~= "" and uRealm and uRealm ~= "" and uRealm ~= realm then
            return false
        end
        return true
    end
    if matches("target") then
        return "target"
    end
    if matches("mouseover") then
        return "mouseover"
    end
    for i = 1, 4 do
        local u = "party" .. i
        if matches(u) then
            return u
        end
    end
    for i = 1, 40 do
        local u = "raid" .. i
        if matches(u) then
            return u
        end
    end
    return nil
end

function Inspect:ScanUnit(unit)
    if not unit or not UnitExists(unit) then
        return nil
    end
    local totalIlvl = 0
    local slots = 0
    local enchantTotal = 0
    local enchantMissing = 0
    local gemTotal = 0
    local gemMissing = 0

    for slot = INVSLOT_HEAD, INVSLOT_MAINHAND do
        local link = GetInventoryItemLink(unit, slot)
        if link then
            local ilvl = C_Item and C_Item.GetDetailedItemLevelInfo and C_Item.GetDetailedItemLevelInfo(link)
            if ilvl and ilvl > 0 then
                totalIlvl = totalIlvl + ilvl
                slots = slots + 1
            end
        end
    end

    for _, slot in ipairs(ENCHANT_SLOTS) do
        local link = GetInventoryItemLink(unit, slot)
        if link then
            enchantTotal = enchantTotal + 1
            if ParseEnchantId(link) <= 0 then
                enchantMissing = enchantMissing + 1
            end
        end
    end

    for _, slot in ipairs(GEM_SLOTS) do
        local link = GetInventoryItemLink(unit, slot)
        if link then
            local sockets, filled = CountSockets(link)
            if sockets > 0 then
                gemTotal = gemTotal + sockets
                gemMissing = gemMissing + math.max(0, sockets - filled)
            end
        end
    end

    if slots == 0 then
        return nil
    end

    local checks = enchantTotal + gemTotal
    local missing = enchantMissing + gemMissing
    local opti = checks > 0 and math.floor(((checks - missing) / checks) * 100 + 0.5) or nil

    return {
        ilvl = totalIlvl / slots,
        opti = opti,
        missingEnchants = enchantMissing,
        missingGems = gemMissing,
        fetchedAt = time(),
    }
end

function Inspect:ApplyGear(person, gear, opts)
    opts = opts or {}
    if not person or not gear then
        return false
    end
    person.gear = gear
    if opts.silent then
        return true
    end
    local key = person.key
    if not key and person.name then
        key = person.realm and (person.name .. "-" .. person.realm) or person.name
    end
    GB.API:DispatchInternal("GUILDBEACON_CANDIDATE_UPDATED", key, person)
    return true
end

function Inspect:TryImmediateScan(person, force, opts)
    opts = opts or {}
    if not person then
        return false, false
    end
    if not force and person.gear and person.gear.fetchedAt and (time() - person.gear.fetchedAt) < 300 then
        return false, false
    end
    local name, realm = person.name, person.realm
    if not name then
        local W = GB.UI and GB.UI.Widgets
        if W and person.key then
            name, realm = W:ParseNameRealm(person.key)
        end
    end
    local unit = self:FindUnitToken(name, realm)
    if not unit then
        return false, false
    end
    local gear = self:ScanUnit(unit)
    if gear then
        self:ApplyGear(person, gear, opts)
        return true, false
    end
    if CanInspect and CanInspect(unit) and NotifyInspect then
        pendingKey = person.key
        pendingPerson = person
        pendingSilent = opts.silent == true
        NotifyInspect(unit)
        return false, true
    end
    return false, false
end

function Inspect:RequestForPerson(person, force)
    if not person then
        return false
    end
    if not force and person.gear and person.gear.fetchedAt and (time() - person.gear.fetchedAt) < 300 then
        return true
    end
    local name, realm = person.name, person.realm
    if not name then
        local W = GB.UI and GB.UI.Widgets
        if W and person.key then
            name, realm = W:ParseNameRealm(person.key)
        end
    end
    local unit = self:FindUnitToken(name, realm)
    if not unit then
        return false
    end
    if not CanInspect(unit) then
        return false
    end
    pendingKey = person.key
    pendingPerson = person
    pendingSilent = false
    NotifyInspect(unit)
    return true
end

function Inspect:OnInspectReady()
    if not pendingPerson then
        return
    end
    local name, realm = pendingPerson.name, pendingPerson.realm
    if not name and pendingPerson.key then
        local W = GB.UI and GB.UI.Widgets
        if W then
            name, realm = W:ParseNameRealm(pendingPerson.key)
        end
    end
    local unit = self:FindUnitToken(name, realm)
    if not unit then
        pendingPerson = nil
        pendingKey = nil
        pendingSilent = nil
        return
    end
    local gear = self:ScanUnit(unit)
    if gear then
        local person = pendingPerson
        local silent = pendingSilent
        self:ApplyGear(person, gear, { silent = silent })
        if silent and person then
            local key = person.key
            GB.API:DispatchInternal("GUILDBEACON_CANDIDATE_UPDATED", key, person)
        end
    end
    pendingPerson = nil
    pendingKey = nil
    pendingSilent = nil
    if GB.UI.DashboardLite and GB.UI.DashboardLite.RefreshDetail then
        GB.UI.DashboardLite:RefreshDetail()
    end
end

function Inspect:Init()
    if frame then
        return
    end
    frame = CreateFrame("Frame")
    frame:RegisterEvent("INSPECT_READY")
    frame:SetScript("OnEvent", function(_, event)
        if event == "INSPECT_READY" then
            Inspect:OnInspectReady()
        end
    end)
end

function Inspect:Shutdown()
    if frame then
        frame:UnregisterAllEvents()
        frame:SetScript("OnEvent", nil)
        frame = nil
    end
    pendingKey = nil
    pendingPerson = nil
    pendingSilent = nil
end
