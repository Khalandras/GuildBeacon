--- Solo / no-guild recruitment preset.

local GB = GuildBeacon
local SoloSetup = {}
GB.Modules.Campaigns.SoloSetup = SoloSetup

local function OnlyGuildChannel(channels)
    return #channels == 1 and channels[1] == "guild"
end

function SoloSetup:RestoreGuildChannels(profile)
    local patched = profile.ui and profile.ui.soloPatchedCampaignIds
    if patched then
        for _, camp in ipairs(profile.campaigns.list or {}) do
            if camp.id and patched[camp.id] then
                camp.channels = { "guild" }
            end
        end
        profile.ui.soloPatchedCampaignIds = nil
        return
    end
    if not profile.ui.soloPresetApplied then
        return
    end
    for _, camp in ipairs(profile.campaigns.list or {}) do
        if camp.channels and #camp.channels == 1 and camp.channels[1] == "say" then
            if camp.type == "guild" or camp.id == "guild" or camp.id == "raid_night" or camp.type == "raid_night" then
                camp.channels = { "guild" }
            end
        end
    end
end

function SoloSetup:ApplyToProfile(profile)
    if not profile then
        return
    end
    profile.ui = profile.ui or {}
    profile.campaigns = profile.campaigns or {}

    if IsInGuild and IsInGuild() then
        if profile.ui.soloPatchedCampaignIds or profile.ui.soloPresetApplied then
            self:RestoreGuildChannels(profile)
            profile.ui.soloPresetApplied = nil
        end
        return
    end

    if profile.ui.soloPresetApplied then
        return
    end

    local campaigns = profile.campaigns
    campaigns.onlyWhenOfficer = false
    if not campaigns.guildDisplayName or campaigns.guildDisplayName == "" then
        campaigns.guildDisplayName = UnitName("player") or (GB.L and GB.L("GUILD_FALLBACK")) or "Recruitment"
    end

    profile.ui.soloPatchedCampaignIds = {}
    for _, camp in ipairs(campaigns.list or {}) do
        camp.channels = camp.channels or {}
        if OnlyGuildChannel(camp.channels) then
            if camp.id then
                profile.ui.soloPatchedCampaignIds[camp.id] = true
            end
            camp.channels = { "say" }
        end
    end

    profile.ui.soloPresetApplied = true
end

function SoloSetup:EnsureCurrent()
    local profile = GB.API and GB.API:GetProfile()
    if profile then
        self:ApplyToProfile(profile)
    end
end
