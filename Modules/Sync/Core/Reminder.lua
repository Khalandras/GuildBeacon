--- Export reminder (officers, configurable interval).

local GB = GuildBeacon
local Reminder = {}
GB.Modules.Sync.Reminder = Reminder

local function IsOfficer()
    if not IsInGuild() then
        return false
    end
    local rank = select(3, GetGuildInfo("player"))
    return rank ~= nil and rank <= 2
end

function Reminder:Tick()
    if not IsOfficer() then
        return
    end
    local meta = GB.Modules.Sync and GB.Modules.Sync.KhalandrasMeta
    if not meta then
        return
    end
    if not meta:ShouldRemind() or not meta:CanRemindToday() then
        return
    end
    meta:MarkReminderShown()
    local days = meta:DaysSinceExport()
    if days then
        GB.API:Print(GB.L("SYNC_REMIND_DAYS"), days, meta:GetSiteImportUrl())
    else
        GB.API:Print(GB.L("SYNC_REMIND_NEVER"), meta:GetSiteImportUrl())
    end
    GB.API:Print(GB.L("SYNC_REMIND_CMD"))
end
