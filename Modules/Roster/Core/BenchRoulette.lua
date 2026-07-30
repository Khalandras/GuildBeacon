--- Transparent bench roulette — pick a bench member at random.

local GB = GuildBeacon
local BenchRoulette = {}
GB.Modules.Roster.BenchRoulette = BenchRoulette

function BenchRoulette:IsAnonymous()
    local gs = GB.Internal.GuildStore
    local record = gs and gs:GetRecord()
    if record and record.community and record.community.benchRouletteAnonymous ~= nil then
        return record.community.benchRouletteAnonymous == true
    end
    local profile = GB.API:GetProfile()
    profile.community = profile.community or {}
    return profile.community.benchRouletteAnonymous == true
end

function BenchRoulette:Pick()
    local store = GB.Modules.Roster and GB.Modules.Roster.Store
    if not store then
        return nil
    end
    local bench = store:ListByStatus("bench")
    if #bench == 0 then
        return nil
    end
    local pick = bench[math.random(#bench)]
    local result = {
        key = pick.key,
        at = time(),
        poolSize = #bench,
    }
    local gs = GB.Internal.GuildStore
    if gs and gs:GetRecord() then
        local record = gs:GetRecord()
        record.roster = record.roster or {}
        record.roster.lastBenchPick = result
    end
    GB.API:DispatchInternal("GUILDBEACON_ROSTER_NEEDS_CHANGED", pick.key)
    if self:IsAnonymous() then
        result.anonymous = true
        GB.API:Print(GB.L("BENCH_PICKED_ANON"), result.poolSize or #bench)
    end
    return result
end

function BenchRoulette:GetLastPick()
    local gs = GB.Internal.GuildStore
    local record = gs and gs:GetRecord()
    return record and record.roster and record.roster.lastBenchPick
end
