--- Sync preferences (no HTTP in-game).

local GB = GuildBeacon
local Meta = {}
GB.Modules.Sync.KhalandrasMeta = Meta

local DEFAULT_SITE = "https://khalandras.eu/guildbeacon/import"

local function GetProfile()
    return GB.API:GetProfile()
end

function Meta:GetConfig()
    local profile = GetProfile()
    profile.sync = profile.sync or {}
    local sync = profile.sync
    if sync.exportReminderDays == nil then
        sync.exportReminderDays = 7
    end
    if sync.lastExportAt == nil then
        sync.lastExportAt = 0
    end
    if sync.lastReminderAt == nil then
        sync.lastReminderAt = 0
    end
    if sync.khalandrasOptIn == nil then
        sync.khalandrasOptIn = false
    end
    if sync.promoOptIn == nil then
        sync.promoOptIn = false
    end
    if sync.siteUrl == nil or sync.siteUrl == "" then
        sync.siteUrl = DEFAULT_SITE
    end
    return sync
end

function Meta:GetSiteImportUrl()
    return self:GetConfig().siteUrl or DEFAULT_SITE
end

function Meta:RecordExport()
    local sync = self:GetConfig()
    sync.lastExportAt = time()
    GB.API:DispatchInternal("GUILDBEACON_EXPORT_READY", sync.lastExportAt)
end

function Meta:DaysSinceExport()
    local sync = self:GetConfig()
    if not sync.lastExportAt or sync.lastExportAt == 0 then
        return nil
    end
    return math.floor((time() - sync.lastExportAt) / 86400)
end

function Meta:ShouldRemind()
    local sync = self:GetConfig()
    local days = sync.exportReminderDays or 7
    if days <= 0 then
        return false
    end
    local since = self:DaysSinceExport()
    if since == nil then
        return true
    end
    return since >= days
end

function Meta:MarkReminderShown()
    self:GetConfig().lastReminderAt = time()
end

function Meta:CanRemindToday()
    local sync = self:GetConfig()
    local last = sync.lastReminderAt or 0
    if last == 0 then
        return true
    end
    return date("%Y-%m-%d", last) ~= date("%Y-%m-%d")
end

function Meta:BuildMetaBlock(extra)
    extra = extra or {}
    local gs = GB.Internal.GuildStore
    return {
        generator = "GuildBeacon",
        exportedBy = UnitName("player"),
        realm = GetRealmName(),
        guildKey = gs and gs:GetGuildKey() or nil,
        khalandrasOptIn = self:GetConfig().khalandrasOptIn,
        siteUrl = self:GetSiteImportUrl(),
        promoOptIn = self:GetConfig().promoOptIn,
        updatedAt = time(),
        updatedBy = UnitName("player"),
        extra = extra,
    }
end
