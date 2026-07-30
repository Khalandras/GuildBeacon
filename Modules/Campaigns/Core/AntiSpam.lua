--- Per-campaign anti-spam guards.

local GB = GuildBeacon
local AntiSpam = {}
GB.Modules.Campaigns.AntiSpam = AntiSpam

local Store = GB.Modules.Campaigns.Store

local function DayKey()
    return date("%Y-%m-%d")
end

function AntiSpam:RefreshDayCounter(campaign)
    Store:EnsureCampaignState(campaign)
    local key = DayKey()
    if campaign.state.postsDayKey ~= key then
        campaign.state.postsDayKey = key
        campaign.state.postsToday = 0
        campaign.state.completePostedToday = false
    end
end

function AntiSpam:CanPost(campaign, message)
    Store:EnsureCampaignState(campaign)
    self:RefreshDayCounter(campaign)
    local anti = campaign.antiSpam or {}
    local now = time()
    local minGap = math.max(60, anti.minSecondsBetweenPosts or 300)
    local lastAt = campaign.state.lastPostedAt or 0
    if now - lastAt < minGap then
        return false, "cooldown"
    end
    local maxPerDay = anti.maxPostsPerDay
    if maxPerDay and maxPerDay > 0 and (campaign.state.postsToday or 0) >= maxPerDay then
        return false, "daily_cap"
    end
    local allowRepeat = anti.allowRepeatAfter or 0
    if campaign.state.lastPostedBody == message then
        if allowRepeat <= 0 then
            return false, "duplicate"
        end
        if now - lastAt < allowRepeat then
            return false, "duplicate"
        end
    end
    return true
end

function AntiSpam:RecordPost(campaign, message, opts)
    Store:EnsureCampaignState(campaign)
    self:RefreshDayCounter(campaign)
    opts = opts or {}
    campaign.state.lastPostedAt = time()
    campaign.state.lastPostedBody = message
    campaign.state.postsToday = (campaign.state.postsToday or 0) + 1
    if opts.rosterComplete then
        campaign.state.completePostedToday = true
    end
end

function AntiSpam:SecondsUntilNext(campaign)
    Store:EnsureCampaignState(campaign)
    local anti = campaign.antiSpam or {}
    local minGap = math.max(60, anti.minSecondsBetweenPosts or 300)
    local elapsed = time() - (campaign.state.lastPostedAt or 0)
    return math.max(0, minGap - elapsed)
end
