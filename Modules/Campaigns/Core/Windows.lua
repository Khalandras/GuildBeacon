--- Campaign posting time windows.

local GB = GuildBeacon
local Windows = {}
GB.Modules.Campaigns.Windows = Windows

function Windows:ParseMinutes(hhmm)
    if not hhmm or hhmm == "" then
        return 0
    end
    local h, m = tostring(hhmm):match("^(%d+):(%d+)")
    return (tonumber(h) or 0) * 60 + (tonumber(m) or 0)
end

function Windows:MinutesNow()
    return tonumber(date("%H")) * 60 + tonumber(date("%M"))
end

function Windows:IsWithinRange(startMin, endMin, now)
    now = now or self:MinutesNow()
    if startMin <= endMin then
        return now >= startMin and now <= endMin
    end
    return now >= startMin or now <= endMin
end

function Windows:IsRaidDay(globalConfig)
    local cal = globalConfig.raidCalendar or {}
    if cal.raidDay == nil then
        return true
    end
    return tonumber(date("%w")) == tonumber(cal.raidDay)
end

function Windows:IsCampaignActive(campaign, globalConfig)
    campaign = campaign or {}
    globalConfig = globalConfig or {}
    local window = campaign.window or {}
    local mode = window.mode or "always"
    if mode == "always" or mode == "" then
        return true
    end
    if mode == "daily" then
        return self:IsWithinRange(
            self:ParseMinutes(window.start or "00:00"),
            self:ParseMinutes(window["end"] or window.stop or "23:59"))
    end
    if mode == "raid_calendar" then
        if not self:IsRaidDay(globalConfig) then
            return false
        end
        local cal = globalConfig.raidCalendar or {}
        return self:IsWithinRange(
            self:ParseMinutes(cal.windowStart or "18:30"),
            self:ParseMinutes(cal.windowEnd or "20:30"))
    end
    return true
end

function Windows:DescribeWindow(campaign, globalConfig)
    local window = campaign.window or {}
    local mode = window.mode or "always"
    if mode == "always" then
        return GB.L("WINDOW_ALWAYS")
    end
    if mode == "daily" then
        return string.format(GB.L("WINDOW_DAILY"), window.start or "?", window["end"] or window.stop or "?")
    end
    if mode == "raid_calendar" then
        local cal = globalConfig.raidCalendar or {}
        return string.format(GB.L("WINDOW_RAID_CAL"), cal.windowStart or "?", cal.windowEnd or "?")
    end
    return mode
end
