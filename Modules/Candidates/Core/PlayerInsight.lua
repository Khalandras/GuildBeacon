--- Unified player stats display — ilvl, RIO, progress, role, opti.

local GB = GuildBeacon
GB.Modules.Candidates = GB.Modules.Candidates or {}
local Insight = {}
GB.Modules.Candidates.PlayerInsight = Insight

local pendingKeys = {}
local LOADING_SEC = 10
local RETRY_EMPTY_SEC = 8

local function W()
    return GB.UI and GB.UI.Widgets
end

function Insight:GetIlvl(person)
    if not person then
        return nil
    end
    if person.gear and person.gear.ilvl and person.gear.ilvl > 0 then
        return math.floor(person.gear.ilvl + 0.5)
    end
    if person.hints and person.hints.ilvl then
        return person.hints.ilvl
    end
    if person.rio and person.rio.ilvl then
        return person.rio.ilvl
    end
    return nil
end

function Insight:GetOpti(person)
    if person and person.gear and person.gear.opti then
        return person.gear.opti, person.gear.missingEnchants, person.gear.missingGems
    end
    return nil
end

function Insight:Build(person, member)
    person = person or {}
    local rio = person.rio or (member and member.rio) or {}
    local role = rio.role
    if not role and person.tags then
        local map = { tank = "Tank", heal = "Heal", dps = "DPS" }
        for _, tag in ipairs(person.tags) do
            if map[tag] then
                role = map[tag]
                break
            end
        end
    end
    role = role or (person.hints and person.hints.role) or (member and member.mainRole)
    local roleMap = { heal = "Heal", tank = "Tank", dps = "DPS" }
    if role and roleMap[role] then
        role = roleMap[role]
    elseif role and type(role) == "string" and #role <= 4 then
        role = string.upper(string.sub(role, 1, 1)) .. string.sub(role, 2)
    end
    if not role and member and member.role and member.role ~= "unknown" then
        role = string.upper(string.sub(member.role, 1, 1)) .. string.sub(member.role, 2)
    end
    local maxKey = rio.maxKey or (person.hints and person.hints.maxKey)
    return {
        ilvl = self:GetIlvl(person),
        score = rio.score,
        maxKey = maxKey,
        role = role,
        raid = rio.raidShort or rio.raid,
        opti = self:GetOpti(person),
        class = person.class or (member and member.role),
        hasRio = rio.fetchedAt ~= nil,
        stale = rio.fetchedAt and (time() - rio.fetchedAt > 86400),
    }
end

function Insight:BuildForKey(key)
    local candStore = GB.Modules.Candidates and GB.Modules.Candidates.Store
    local rosterStore = GB.Modules.Roster and GB.Modules.Roster.Store
    local person = candStore and candStore:GetPerson(key)
    local member = rosterStore and rosterStore:GetMember(key)
    if person then
        return self:Build(person, member)
    end
    if member then
        return self:Build({ key = key, rio = member.rio, gear = member.gear, hints = member.hints }, member)
    end
    return self:Build({ key = key })
end

function Insight:FormatCompact(insight, maxLen)
    if not insight then
        return ""
    end
    maxLen = maxLen or 72
    local parts = {}
    if insight.ilvl then
        parts[#parts + 1] = insight.ilvl .. " ilvl"
    end
    if insight.score and insight.score > 0 then
        parts[#parts + 1] = "RIO " .. insight.score
    end
    if insight.maxKey and insight.maxKey > 0 then
        parts[#parts + 1] = "+" .. insight.maxKey
    end
    if insight.role and insight.role ~= "" then
        parts[#parts + 1] = insight.role
    end
    if insight.raid and insight.raid ~= "" then
        parts[#parts + 1] = insight.raid
    end
    if insight.opti then
        parts[#parts + 1] = string.format(GB.L("INSIGHT_OPTI_SHORT"), insight.opti)
    end
    local line = table.concat(parts, " · ")
    if #line > maxLen then
        return line:sub(1, maxLen - 1) .. "…"
    end
    return line
end

function Insight:OptiColor(pct)
    if not pct then
        return 0.55, 0.53, 0.60
    end
    if pct >= 85 then
        return 0.35, 0.78, 0.48
    elseif pct >= 65 then
        return 0.83, 0.68, 0.28
    end
    return 0.82, 0.38, 0.35
end

function Insight:HasDisplayData(insight)
    if not insight then
        return false
    end
    if insight.ilvl or insight.opti then
        return true
    end
    if insight.score and insight.score > 0 then
        return true
    end
    if insight.maxKey and insight.maxKey > 0 then
        return true
    end
    if insight.raid and insight.raid ~= "" then
        return true
    end
    if insight.role and insight.role ~= "" then
        return true
    end
    return false
end

function Insight:ShouldFetch(person, force)
    if not person or force then
        return force == true
    end
    local key = person.key or ""
    if key ~= "" and pendingKeys[key] then
        return false
    end
    local insight = self:Build(person)
    if self:HasDisplayData(insight) and not insight.stale then
        return false
    end
    local last = person._insightLastFetch or 0
    if self:HasDisplayData(insight) then
        return insight.stale == true
    end
    return time() - last >= RETRY_EMPTY_SEC
end

function Insight:FetchForPerson(person, opts)
    opts = opts or {}
    if not person then
        return false
    end
    local key = person.key or ""
    if not self:ShouldFetch(person, opts.force) then
        return false
    end
    if key ~= "" and pendingKeys[key] then
        return false
    end
    if key ~= "" then
        pendingKeys[key] = true
    end
    person._insightLastFetch = time()
    person._insightPhase = "rio"

    local function run()
        local config = GB.API:GetModuleConfig().candidates
        local enrich = GB.Modules.Candidates and GB.Modules.Candidates.Enrichment
        local inspect = GB.Modules.Candidates and GB.Modules.Candidates.Inspect
        local before = self:HasDisplayData(self:Build(person, opts.member))
        local changed = false
        local asyncInspect = false

        if config.enrichRaiderIO and enrich and enrich.EnrichPerson then
            local c = enrich:EnrichPerson(person, opts.force == true, { silent = true })
            if c then
                changed = true
            end
        end
        person._insightPhase = "inspect"
        if inspect and inspect.TryImmediateScan then
            local c, async = inspect:TryImmediateScan(person, opts.force == true, { silent = true })
            if c then
                changed = true
            end
            asyncInspect = async == true
        end

        if opts.member then
            local m = opts.member
            if person.rio then
                m.rio = person.rio
            end
            if person.gear then
                m.gear = person.gear
            end
        end

        if key ~= "" then
            pendingKeys[key] = nil
        end
        person._insightPhase = nil

        local after = self:HasDisplayData(self:Build(person, opts.member))
        if (changed or after ~= before) and key ~= "" then
            GB.API:DispatchInternal("GUILDBEACON_CANDIDATE_UPDATED", key, person)
        end

        if opts.onRefresh then
            if asyncInspect and C_Timer and C_Timer.After then
                C_Timer.After(0.05, opts.onRefresh)
            else
                opts.onRefresh()
            end
        end

        if not changed and not after and enrich and enrich.IsAvailable and enrich:IsAvailable() then
            local attempt = (opts._rioAttempt or 0) + 1
            if attempt < 4 and C_Timer and C_Timer.After then
                C_Timer.After(attempt * 0.75, function()
                    Insight:FetchForPerson(person, {
                        force = true,
                        member = opts.member,
                        onRefresh = opts.onRefresh,
                        _rioAttempt = attempt,
                    })
                end)
            end
        end
    end

    if C_Timer and C_Timer.After then
        C_Timer.After(0, run)
    else
        run()
    end
    return true
end

function Insight:RenderCard(parent, person, opts)
    opts = opts or {}
    local widgets = W()
    if not parent or not widgets then
        return 0
    end
    local innerW = opts.innerW or 280
    local onRefresh = opts.onRefresh
    local insight = self:Build(person, opts.member)
    local fetching = person and not self:HasDisplayData(insight)
        and (
            (person.key and pendingKeys[person.key])
            or (person._insightPhase ~= nil)
            or (person._insightLastFetch and time() - person._insightLastFetch < LOADING_SEC)
        )

    local function loadingText()
        if person and person._insightPhase == "inspect" then
            return GB.L("INSIGHT_LOADING_INSPECT")
        end
        if person and person._insightPhase == "rio" then
            return GB.L("INSIGHT_LOADING_RIO")
        end
        if person and person.key and pendingKeys[person.key] then
            return GB.L("INSIGHT_LOADING")
        end
        return GB.L("INSIGHT_LOADING")
    end

    widgets:ClearFrameChildren(parent)

    local card = widgets:CreateCard(parent, {
        title = GB.L("INSIGHT_TITLE"),
        surface = "bgSurface",
    })
    card:SetWidth(innerW)
    card:SetPoint("TOPLEFT", 0, 0)
    local body = card.body
    local bodyW = innerW - widgets.SPACING.md * 2 - 4
    local bodyY = 0

    if not self:HasDisplayData(insight) then
        local empty = widgets:CreateMutedFontString(body)
        empty:SetPoint("TOPLEFT", 0, bodyY)
        empty:SetWidth(bodyW)
        empty:SetJustifyH("LEFT")
        if fetching then
            empty:SetText(loadingText())
        else
            local enrich = GB.Modules.Candidates and GB.Modules.Candidates.Enrichment
            local inspect = GB.Modules.Candidates and GB.Modules.Candidates.Inspect
            if enrich and not enrich:IsAvailable() then
                empty:SetText(GB.L("INSIGHT_NO_RIO_ADDON"))
            elseif inspect and person and person.key then
                local name, realm = (person.key or ""):match("^([^%-]+)%-(.+)$")
                if name and not inspect:FindUnitToken(name, realm) then
                    empty:SetText(GB.L("INSIGHT_OFFLINE"))
                else
                    empty:SetText(GB.L("INSIGHT_EMPTY"))
                end
            else
                empty:SetText(GB.L("INSIGHT_EMPTY"))
            end
        end
        bodyY = bodyY - 32
    else
        local metrics = {}
        if insight.ilvl then
            metrics[#metrics + 1] = {
                label = GB.L("INSIGHT_CHIP_ILVL"),
                value = tostring(insight.ilvl),
                opts = { token = "gold", minW = 56 },
            }
        end
        if insight.score and insight.score > 0 then
            metrics[#metrics + 1] = {
                label = GB.L("INSIGHT_CHIP_RIO"),
                value = tostring(insight.score),
                opts = { token = "phosphor", minW = 56 },
            }
        end
        if insight.maxKey and insight.maxKey > 0 then
            metrics[#metrics + 1] = {
                label = GB.L("INSIGHT_CHIP_KEY"),
                value = "+" .. insight.maxKey,
                opts = { minW = 48 },
            }
        end
        if insight.role and insight.role ~= "" then
            metrics[#metrics + 1] = {
                label = GB.L("INSIGHT_CHIP_ROLE"),
                value = insight.role,
                opts = { minW = 52 },
            }
        end
        if insight.opti then
            local r, g, b = self:OptiColor(insight.opti)
            metrics[#metrics + 1] = {
                label = GB.L("INSIGHT_CHIP_OPTI"),
                value = insight.opti .. "%",
                opts = { r = r, g = g, b = b, minW = 52 },
            }
        end

        local gridH = widgets:LayoutStatGrid(body, metrics, bodyW)
        bodyY = bodyY - gridH - widgets.SPACING.sm

        if insight.raid and insight.raid ~= "" then
            local raidFs = widgets:CreateMutedFontString(body)
            raidFs:SetPoint("TOPLEFT", 0, bodyY)
            raidFs:SetWidth(bodyW)
            raidFs:SetJustifyH("LEFT")
            raidFs:SetText(string.format("%s: %s", GB.L("INSIGHT_RAID"), insight.raid))
            bodyY = bodyY - 16
        end

        if insight.stale then
            local staleFs = widgets:CreateMutedFontString(body)
            staleFs:SetPoint("TOPLEFT", 0, bodyY)
            staleFs:SetWidth(bodyW)
            staleFs:SetText(GB.L("INSIGHT_STALE"))
            bodyY = bodyY - 14
        end
    end

    local refreshBtn = widgets:CreateButton(body, 100, 22, GB.L("INSIGHT_REFRESH"), function()
        Insight:FetchForPerson(person, {
            force = true,
            member = opts.member,
            onRefresh = onRefresh,
        })
        if onRefresh then
            onRefresh()
        end
    end, "ghost")
    refreshBtn:SetPoint("TOPLEFT", 0, bodyY - 4)
    bodyY = bodyY - 28

    local totalH = card:SetContentHeight(math.abs(bodyY) + 4)
    return totalH
end
