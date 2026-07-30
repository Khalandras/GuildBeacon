--- Manual raid-night lineup and {needs} derivation.

local GB = GuildBeacon
local LineupTonight = {}
GB.Modules.Campaigns.LineupTonight = LineupTonight

LineupTonight.NEED_KEYS = { "tank", "heal", "melee", "range" }

local NEED_LABELS = {
    tank = { frFR = "tank", enUS = "tank" },
    heal = { frFR = "soigneur", enUS = "healer" },
    melee = { frFR = "melee", enUS = "melee" },
    range = { frFR = "distance", enUS = "ranged" },
}

local function GetLocaleKey()
    local locale = GetLocale and GetLocale() or "enUS"
    if locale == "frFR" then
        return "frFR"
    end
    return "enUS"
end

function LineupTonight:Ensure(globalConfig)
    globalConfig.lineupTonight = globalConfig.lineupTonight or {}
    local lineup = globalConfig.lineupTonight
    lineup.needs = lineup.needs or { tank = false, heal = false, melee = false, range = false }
    if lineup.raidTime == nil then
        lineup.raidTime = "20:30"
    end
    if lineup.enabled == nil then
        lineup.enabled = false
    end
    return lineup
end

function LineupTonight:GetNeedLabel(key)
    local bucket = NEED_LABELS[key]
    if not bucket then
        return key
    end
    return bucket[GetLocaleKey()] or bucket.enUS or key
end

function LineupTonight:GetNeedsList(globalConfig)
    local lineup = self:Ensure(globalConfig)
    local parts = {}
    for _, key in ipairs(self.NEED_KEYS) do
        if lineup.needs[key] then
            parts[#parts + 1] = self:GetNeedLabel(key)
        end
    end
    return table.concat(parts, ", ")
end

function LineupTonight:GetNeedsShort(globalConfig)
    local list = self:GetNeedsList(globalConfig)
    if list == "" then
        return GB.L("LINEUP_ROSTER_FULL")
    end
    return list
end

function LineupTonight:IsRosterFull(globalConfig)
    local lineup = self:Ensure(globalConfig)
    for _, key in ipairs(self.NEED_KEYS) do
        if lineup.needs[key] then
            return false
        end
    end
    return true
end

function LineupTonight:HasOpenSlots(globalConfig)
    return not self:IsRosterFull(globalConfig)
end

function LineupTonight:ShouldRunRaidCampaign(globalConfig, campaign)
    if campaign.type ~= "raid_night" then
        return true
    end
    if campaign.onlyWhenLineupActive ~= false then
        local lineup = self:Ensure(globalConfig)
        if not lineup.enabled then
            return false
        end
    end
    return true
end
