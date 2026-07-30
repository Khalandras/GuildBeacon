--- RaiderIO profile enrichment (optional).

local GB = GuildBeacon
GB.Modules.Candidates = GB.Modules.Candidates or {}
local Enrichment = {}
GB.Modules.Candidates.Enrichment = Enrichment

local CACHE_TTL = 3600

local RAID_DIFF = {
    [14] = "N",
    [15] = "H",
    [16] = "M",
    [17] = "LFR",
}

function Enrichment:IsAvailable()
    return RaiderIO ~= nil and type(RaiderIO.GetProfile) == "function"
end

function Enrichment:ExtractScore(profile)
    if not profile then
        return 0
    end
    local mk = profile.mythicKeystoneProfile
    if not mk then
        return 0
    end
    if mk.hasRenderableData == false then
        return 0
    end
    local score = mk.currentScore or mk.score or 0
    if score <= 0 and mk.mplusCurrent and mk.mplusCurrent.score then
        score = mk.mplusCurrent.score
    end
    if score <= 0 and mk.warbandCurrentScore and mk.warbandCurrentScore > 0 then
        score = mk.warbandCurrentScore
    end
    if score <= 0 and mk.mainCurrentScore and mk.mainCurrentScore > 0 then
        score = mk.mainCurrentScore
    end
    return score or 0
end

function Enrichment:ExtractMaxKey(mk)
    if not mk then
        return nil
    end
    if mk.maxDungeonLevel and mk.maxDungeonLevel > 0 then
        return mk.maxDungeonLevel
    end
    local best = 0
    for _, level in ipairs(mk.dungeons or {}) do
        if level and level > best then
            best = level
        end
    end
    return best > 0 and best or nil
end

function Enrichment:ExtractRole(profile)
    local mk = profile and profile.mythicKeystoneProfile
    if mk and mk.mplusCurrent and mk.mplusCurrent.roles then
        local parts = {}
        for _, entry in ipairs(mk.mplusCurrent.roles) do
            local role = entry[1]
            if role then
                local label = string.upper(string.sub(role, 1, 1)) .. string.sub(role, 2)
                if entry[2] == "partial" then
                    label = label .. "*"
                end
                parts[#parts + 1] = label
            end
        end
        if #parts > 0 then
            return table.concat(parts, "/")
        end
    end
    local rec = profile and profile.recruitmentProfile
    if rec then
        local roles = {}
        if rec.tank then
            roles[#roles + 1] = "Tank"
        end
        if rec.healer then
            roles[#roles + 1] = "Heal"
        end
        if rec.dps then
            roles[#roles + 1] = "DPS"
        end
        if #roles > 0 then
            return table.concat(roles, "/")
        end
    end
    return nil
end

function Enrichment:ExtractRaidSummary(profile)
    if not profile or not profile.raidProfile then
        return "", ""
    end
    local raid = profile.raidProfile
    local bestShort, bestLong

    local function summarizeProgress(rp)
        if not rp or not rp.progress then
            return
        end
        for j = #rp.progress, 1, -1 do
            local g = rp.progress[j]
            if g and ((g.kills or 0) > 0 or (g.progress and #g.progress > 0)) then
                local raidName = (rp.raid and (rp.raid.shortName or rp.raid.name)) or "?"
                local diff = RAID_DIFF[g.difficulty] or ("D" .. tostring(g.difficulty or "?"))
                local total = 0
                local kills = 0
                if g.progress and #g.progress > 0 then
                    total = #g.progress
                    for _, boss in ipairs(g.progress) do
                        if boss.killed then
                            kills = kills + 1
                        end
                    end
                else
                    kills = g.kills or 0
                    total = kills
                end
                local short = string.format("%s %d/%d %s", raidName, kills, total, diff)
                local long = short
                if not bestShort or kills > 0 then
                    bestShort = short
                    bestLong = long
                end
                return
            end
        end
    end

    if raid.raidProgress then
        for i = 1, #raid.raidProgress do
            local rp = raid.raidProgress[i]
            if rp.current then
                summarizeProgress(rp)
            end
        end
    end

    if not bestShort and raid.mainProgress then
        for i = 1, math.min(2, #raid.mainProgress) do
            local p = raid.mainProgress[i]
            if p and p.raid then
                local name = p.raid.shortName or p.raid.name or "?"
                local k = p.progressCount or 0
                local t = p.raid.numBosses or p.progressCount or 0
                bestShort = string.format("%s %d/%d", name, k, t)
                bestLong = bestShort
            end
        end
    end

    if not bestShort and raid.progress then
        local parts = {}
        for i = 1, math.min(2, #raid.progress) do
            local p = raid.progress[i]
            if p and p.shortName and p.progress then
                parts[#parts + 1] = string.format("%s %d/%d", p.shortName, p.progress.killCount or 0, p.progress.numBosses or 0)
            end
        end
        bestLong = table.concat(parts, ", ")
        bestShort = parts[1] or ""
    end

    return bestLong or "", bestShort or ""
end

function Enrichment:ResolveNameRealm(person)
    if not person then
        return nil, nil, nil
    end
    local name, realm = person.name, person.realm
    local key = person.key
    if (not name or name == "") and key then
        local W = GB.UI and GB.UI.Widgets
        if W and W.ParseNameRealm then
            name, realm = W:ParseNameRealm(key)
        else
            local n, r = key:match("^([^%-]+)%-(.+)$")
            name, realm = n or key, r
        end
    end
    if key and key:find("-", 1, true) then
        return name, realm, key
    end
    if name and realm then
        return name, realm, name .. "-" .. realm
    end
    return name, realm, key
end

function Enrichment:ProfileHasData(profile)
    if not profile or profile.success == false then
        return false
    end
    for _, value in pairs(profile) do
        if type(value) == "table" and value.hasRenderableData then
            return true
        end
    end
    return false
end

function Enrichment:ProfileToData(profile)
    if not profile or profile.success == false then
        return nil
    end
    local mk = profile.mythicKeystoneProfile
    if mk and mk.hasRenderableData == false then
        mk = nil
    end
    local raid, raidShort = self:ExtractRaidSummary(profile)
    local score = self:ExtractScore(profile)
    local maxKey = self:ExtractMaxKey(mk)
    local role = self:ExtractRole(profile)
    if (score == nil or score == 0) and not maxKey and not role and raidShort == "" and raid == "" then
        if not self:ProfileHasData(profile) then
            return nil
        end
    end
    return {
        score = score or 0,
        maxKey = maxKey,
        role = role,
        raid = raid,
        raidShort = raidShort,
        fetchedAt = time(),
    }
end

function Enrichment:BuildTries(name, realm, fullKey)
    local tries = {}
    local seen = {}
    local function add(...)
        local key = table.concat({ ... }, "\0")
        if seen[key] then
            return
        end
        seen[key] = true
        tries[#tries + 1] = { ... }
    end
    if fullKey and fullKey:find("-", 1, true) then
        add(fullKey)
    end
    if name and realm and realm ~= "" then
        add(name, realm)
        if name and realm then
            add(name .. "-" .. realm)
        end
    elseif name then
        add(name)
    end
    return tries
end

function Enrichment:Fetch(name, realm, fullKey)
    if not self:IsAvailable() then
        return nil
    end
    local tries = self:BuildTries(name, realm, fullKey)
    local lastProfile

    for _, args in ipairs(tries) do
        local ok, profile = pcall(RaiderIO.GetProfile, unpack(args))
        if ok and profile then
            lastProfile = profile
            if profile.success ~= false then
                local data = self:ProfileToData(profile)
                if data then
                    return data
                end
            end
        end
    end

    if lastProfile and lastProfile.success ~= false then
        return {
            score = self:ExtractScore(lastProfile),
            maxKey = self:ExtractMaxKey(lastProfile.mythicKeystoneProfile),
            role = self:ExtractRole(lastProfile),
            raid = (select(1, self:ExtractRaidSummary(lastProfile))),
            raidShort = (select(2, self:ExtractRaidSummary(lastProfile))),
            fetchedAt = time(),
        }
    end
    return nil
end

function Enrichment:EnrichPerson(person, force, opts)
    opts = opts or {}
    if not person or not GB.API:GetModuleConfig().candidates.enrichRaiderIO then
        return false
    end
    person.rio = person.rio or {}
    local fetchedAt = person.rio.fetchedAt or 0
    if not force and fetchedAt > 0 and time() - fetchedAt < CACHE_TTL then
        if person.rio.score and person.rio.score > 0 then
            return false
        end
        if person.rio.raidShort or person.rio.role or person.rio.maxKey then
            return false
        end
    end
    local name, realm, fullKey = self:ResolveNameRealm(person)
    local data = self:Fetch(name, realm, fullKey)
    local changed = false
    if data then
        person.rio = data
        changed = true
    elseif not person.rio.fetchedAt then
        person.rio.fetchedAt = time()
    end
    if not opts.silent then
        local key = person.key or fullKey or (name and realm and (name .. "-" .. realm)) or name
        if changed then
            GB.API:DispatchInternal("GUILDBEACON_CANDIDATE_UPDATED", key, person)
        end
    end
    return changed
end
