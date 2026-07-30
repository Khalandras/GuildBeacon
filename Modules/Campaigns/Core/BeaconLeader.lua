--- Designated officer for automatic campaign posts (multi-officer guild).

local GB = GuildBeacon
local BeaconLeader = {}
GB.Modules.Campaigns.BeaconLeader = BeaconLeader

function BeaconLeader:GetPlayerKey()
    local name = UnitName("player")
    if not name or name == "" then
        return nil
    end
    local realm = GetRealmName() or ""
    if realm ~= "" then
        return name .. "-" .. realm
    end
    return name
end

function BeaconLeader:GetLeader()
    local gs = GB.Internal.GuildStore
    if gs and gs:IsEnabled() then
        local record = gs:GetRecord()
        if record and record.meta and record.meta.beaconLeader and record.meta.beaconLeader ~= "" then
            return record.meta.beaconLeader
        end
    end
    local store = GB.Modules.Campaigns and GB.Modules.Campaigns.Store
    local cfg = store and store:GetGlobal()
    if cfg and cfg.beaconLeader and cfg.beaconLeader ~= "" then
        return cfg.beaconLeader
    end
    return nil
end

function BeaconLeader:SetLeader(key)
    key = strtrim(key or "")
    local store = GB.Modules.Campaigns and GB.Modules.Campaigns.Store
    local cfg = store and store:GetGlobal()
    if cfg then
        cfg.beaconLeader = key
    end
    local gs = GB.Internal.GuildStore
    if gs and gs:IsEnabled() and gs:GetRecord() then
        local record = gs:GetRecord()
        record.meta = record.meta or {}
        record.meta.beaconLeader = key
        if gs.TouchMeta then
            gs:TouchMeta()
        end
    end
end

function BeaconLeader:CanRunAutoPosts()
    if not IsInGuild() then
        return true
    end
    local leader = self:GetLeader()
    if not leader or leader == "" then
        return true
    end
    local me = self:GetPlayerKey()
    return me ~= nil and leader == me
end

function BeaconLeader:ClaimIfUnset()
    if self:GetLeader() then
        return false
    end
    local me = self:GetPlayerKey()
    if not me then
        return false
    end
    self:SetLeader(me)
    return true
end
