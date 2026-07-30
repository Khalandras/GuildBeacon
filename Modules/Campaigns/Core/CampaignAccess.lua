--- Campaign permissions: officers + delegated Membre+ helpers.

local GB = GuildBeacon
local Access = {}
GB.Modules.Campaigns.CampaignAccess = Access

local SCOPE_TYPES = { "guild", "raid_night", "spotlight" }

local function GetStore()
    return GB.Modules.Campaigns and GB.Modules.Campaigns.Store
end

function Access:GetPlayerKey(name, realm)
    name = name or UnitName("player")
    if not name or name == "" then
        return nil
    end
    realm = realm or GetRealmName() or ""
    if realm ~= "" then
        return name .. "-" .. realm
    end
    return name
end

function Access:NormalizeKey(key)
    if not key or key == "" then
        return nil
    end
    key = strtrim(key)
    if key:find("-", 1, true) then
        return key
    end
    local realm = GetRealmName() or ""
    if realm ~= "" then
        return key .. "-" .. realm
    end
    return key
end

function Access:IsGuildOfficer(globalConfig, playerKey)
    globalConfig = globalConfig or (GetStore() and GetStore():GetGlobal())
    local maxRank = (globalConfig and globalConfig.minOfficerRank) or 1
    playerKey = playerKey or self:GetPlayerKey()

    if playerKey == self:GetPlayerKey() then
        if not IsInGuild() then
            return false
        end
        local rankIndex = select(3, GetGuildInfo("player"))
        return rankIndex ~= nil and rankIndex <= maxRank
    end

    local roster = GB.Modules.Roster and GB.Modules.Roster.Store
    if roster then
        local member = roster:GetMember(playerKey)
        if member and member.guildRank ~= nil then
            return member.guildRank <= maxRank
        end
    end
    return false
end

function Access:GetHelperEntry(playerKey, globalConfig)
    globalConfig = globalConfig or (GetStore() and GetStore():GetGlobal())
    if not globalConfig or globalConfig.helpersEnabled == false then
        return nil
    end
    playerKey = self:NormalizeKey(playerKey)
    if not playerKey then
        return nil
    end
    local helpers = globalConfig.helpers or {}
    return helpers[playerKey]
end

function Access:HelperHasScope(entry, campaign)
    if not entry then
        return false
    end
    if entry.all == true then
        return true
    end
    local scopes = entry.scopes or {}
    local campType = campaign and (campaign.type or campaign.id) or "guild"
    if scopes[campType] == true then
        return true
    end
    if campType == "guild" and scopes.recruitment == true then
        return true
    end
    if campType == "raid_night" and scopes.raid == true then
        return true
    end
    return false
end

function Access:IsHelper(playerKey, globalConfig, campaign)
    if self:IsGuildOfficer(globalConfig, playerKey) then
        return false
    end
    local entry = self:GetHelperEntry(playerKey, globalConfig)
    if not entry then
        return false
    end
    if not campaign then
        local scopes = entry.scopes or {}
        if entry.all then
            return true
        end
        for _, t in ipairs(SCOPE_TYPES) do
            if scopes[t] then
                return true
            end
        end
        if scopes.recruitment or scopes.raid then
            return true
        end
        return false
    end
    return self:HelperHasScope(entry, campaign)
end

function Access:CanOperateCampaign(globalConfig, campaign, opts)
    opts = opts or {}
    globalConfig = globalConfig or (GetStore() and GetStore():GetGlobal())
    if not globalConfig or not campaign then
        return false
    end
    if not globalConfig.onlyWhenOfficer then
        return true
    end
    local me = self:GetPlayerKey()
    if self:IsGuildOfficer(globalConfig, me) then
        return true
    end
    if globalConfig.helpersEnabled ~= false and self:IsHelper(me, globalConfig, campaign) then
        return true
    end
    return false
end

function Access:CanStartScheduler(globalConfig)
    globalConfig = globalConfig or (GetStore() and GetStore():GetGlobal())
    if not globalConfig then
        return false
    end
    if not globalConfig.onlyWhenOfficer then
        return true
    end
    local me = self:GetPlayerKey()
    if self:IsGuildOfficer(globalConfig, me) then
        return true
    end
    if globalConfig.helpersEnabled == false then
        return false
    end
    local store = GetStore()
    if not store then
        return false
    end
    for _, campaign in ipairs(store:GetCampaignList()) do
        if campaign.enabled and self:IsHelper(me, globalConfig, campaign) then
            return true
        end
    end
    return false
end

function Access:FormatHelperScopes(playerKey, globalConfig)
    globalConfig = globalConfig or (GetStore() and GetStore():GetGlobal())
    local entry = self:GetHelperEntry(playerKey, globalConfig)
    if not entry then
        return ""
    end
    if entry.all then
        return GB.L("HELPER_SCOPE_ALL")
    end
    local parts = {}
    local scopes = entry.scopes or {}
    if scopes.guild or scopes.recruitment then
        parts[#parts + 1] = GB.L("HELPER_SCOPE_RECRUIT")
    end
    if scopes.raid_night or scopes.raid then
        parts[#parts + 1] = GB.L("HELPER_SCOPE_RAID")
    end
    if scopes.spotlight then
        parts[#parts + 1] = GB.L("HELPER_SCOPE_OTHER")
    end
    if #parts == 0 then
        return GB.L("HELPER_SCOPE_NONE")
    end
    return table.concat(parts, ", ")
end

function Access:TouchShared()
    local gs = GB.Internal and GB.Internal.GuildStore
    if gs and gs.TouchMeta then
        gs:TouchMeta()
    end
    local Templates = GB.Modules.Campaigns and GB.Modules.Campaigns.Templates
    if Templates and Templates.TouchShared then
        Templates:TouchShared()
    end
end

function Access:SetHelperScopes(playerKey, scopes, globalConfig)
    globalConfig = globalConfig or (GetStore() and GetStore():GetGlobal())
    if not globalConfig then
        return false
    end
    playerKey = self:NormalizeKey(playerKey)
    if not playerKey then
        return false
    end
    globalConfig.helpers = globalConfig.helpers or {}
    globalConfig.helpers[playerKey] = globalConfig.helpers[playerKey] or {}
    local entry = globalConfig.helpers[playerKey]
    entry.scopes = scopes or {}
    entry.all = false
    entry.addedAt = entry.addedAt or time()
    entry.addedBy = entry.addedBy or self:GetPlayerKey()
    self:TouchShared()
    return true
end

function Access:AddHelper(playerKey, scopes, globalConfig)
    globalConfig = globalConfig or (GetStore() and GetStore():GetGlobal())
    playerKey = self:NormalizeKey(playerKey)
    if not playerKey or self:IsGuildOfficer(globalConfig, playerKey) then
        return false
    end
    return self:SetHelperScopes(playerKey, scopes, globalConfig)
end

function Access:RemoveHelper(playerKey, globalConfig)
    globalConfig = globalConfig or (GetStore() and GetStore():GetGlobal())
    playerKey = self:NormalizeKey(playerKey)
    if not globalConfig or not playerKey then
        return false
    end
    globalConfig.helpers = globalConfig.helpers or {}
    if not globalConfig.helpers[playerKey] then
        return false
    end
    globalConfig.helpers[playerKey] = nil
    self:TouchShared()
    return true
end

function Access:GetSuggestions(globalConfig)
    globalConfig = globalConfig or (GetStore() and GetStore():GetGlobal())
    local out = {}
    local seen = {}
    local helpers = globalConfig and globalConfig.helpers or {}

    local function push(key, reasonKey, scopes)
        key = self:NormalizeKey(key)
        if not key or seen[key] or helpers[key] then
            return
        end
        if self:IsGuildOfficer(globalConfig, key) then
            return
        end
        seen[key] = true
        out[#out + 1] = {
            key = key,
            reasonKey = reasonKey,
            scopes = scopes or { guild = true },
        }
    end

    local candStore = GB.Modules.Candidates and GB.Modules.Candidates.Store
    if candStore and candStore.GetPeople then
        for key, person in pairs(candStore:GetPeople()) do
            local st = person.status
            if st == "contacted" or st == "trial" or st == "accepted" then
                push(key, "HELPER_SUGGEST_CANDIDATE", { guild = true })
            end
        end
    end

    local roster = GB.Modules.Roster and GB.Modules.Roster.Store
    if roster and roster.GetMembers then
        for key, member in pairs(roster:GetMembers()) do
            if member.status == "trial" or member.status == "bench" then
                push(key, "HELPER_SUGGEST_ROSTER", { guild = true, raid_night = true })
            end
        end
    end

    if IsInGuild() then
        local healSugg = 0
        local total = GetNumGuildMembers()
        for i = 1, total do
            if healSugg >= 2 then
                break
            end
            local name, _, rankIndex, _, _, _, _, _, _, _, classFile = GetGuildRosterInfo(i)
            if name and rankIndex and rankIndex > (globalConfig.minOfficerRank or 1) then
                local key = Ambiguate(name, "none")
                if not seen[key] and not helpers[key] then
                    if classFile == "DRUID" or classFile == "PALADIN" or classFile == "PRIEST"
                        or classFile == "MONK" or classFile == "SHAMAN" or classFile == "EVOKER" then
                        push(key, "HELPER_SUGGEST_HEAL", { raid_night = true })
                        healSugg = healSugg + 1
                    end
                end
            end
        end
    end

    table.sort(out, function(a, b)
        return (a.key or "") < (b.key or "")
    end)
    return out
end

function Access:NotifyHelperOnLogin()
    local globalConfig = GetStore() and GetStore():GetGlobal()
    if not globalConfig or globalConfig.helpersEnabled == false then
        return
    end
    local me = self:GetPlayerKey()
    if not me or self:IsGuildOfficer(globalConfig, me) then
        return
    end
    if not self:IsHelper(me, globalConfig) then
        return
    end
    local ui = GB.API:GetModuleConfig().ui
    ui.helperOfferShownAt = ui.helperOfferShownAt or 0
    if time() - ui.helperOfferShownAt < 43200 then
        return
    end
    ui.helperOfferShownAt = time()
    local scopes = self:FormatHelperScopes(me, globalConfig)
    GB.API:Print(GB.L("HELPER_OFFER_TITLE"), scopes)
    GB.API:Print(GB.L("HELPER_OFFER_HINT"))
end
