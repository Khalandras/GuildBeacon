--- Campaign config access and migration helpers.

local GB = GuildBeacon
local Store = {}
GB.Modules.Campaigns = GB.Modules.Campaigns or {}
GB.Modules.Campaigns.Store = Store

function Store:Ensure(profile)
    profile = profile or GB.API:GetModuleConfig()
    local gs = GB.Internal.GuildStore
    if gs and gs:IsEnabled() then
        local record = gs:GetRecord()
        if record then
            if not record.campaigns then
                if not profile.campaigns then
                    if GB.MigrateBeaconToCampaigns then
                        GB.MigrateBeaconToCampaigns(profile)
                    end
                end
                record.campaigns = profile.campaigns or {}
                gs:TouchMeta()
            end
            return record.campaigns
        end
    end
    if not profile.campaigns then
        if GB.MigrateBeaconToCampaigns then
            GB.MigrateBeaconToCampaigns(profile)
        end
    end
    profile.campaigns = profile.campaigns or {}
    return profile.campaigns
end

function Store:GetGlobal()
    return self:Ensure()
end

function Store:GetCampaign(id)
    local cfg = self:GetGlobal()
    for _, campaign in ipairs(cfg.list or {}) do
        if campaign.id == id then
            return campaign
        end
    end
end

function Store:GetCampaignList()
    return self:GetGlobal().list or {}
end

function Store:GetActiveCampaigns()
    local cfg = self:GetGlobal()
    local out = {}
    if not cfg.enabled then
        return out
    end
    for _, campaign in ipairs(cfg.list or {}) do
        if campaign.enabled then
            out[#out + 1] = campaign
        end
    end
    return out
end

function Store:EnsureCampaignState(campaign)
    campaign.state = campaign.state or {}
    campaign.state.templateIndex = campaign.state.templateIndex or 1
    campaign.state.channelIndex = campaign.state.channelIndex or 1
    campaign.state.lastPostedAt = campaign.state.lastPostedAt or 0
    campaign.state.lastPostedBody = campaign.state.lastPostedBody or ""
    campaign.state.postsToday = campaign.state.postsToday or 0
    campaign.state.postsDayKey = campaign.state.postsDayKey or ""
    campaign.state.completePostedToday = campaign.state.completePostedToday or false
    return campaign.state
end

function Store:EnsureGlobalState(cfg)
    cfg = cfg or self:GetGlobal()
    cfg.state = cfg.state or {}
    cfg.state.postHistory = cfg.state.postHistory or {}
    return cfg.state
end
