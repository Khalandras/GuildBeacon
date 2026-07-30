--- Minimap launcher via LibDBIcon (compatible MinimapButtonButton et collecteurs LDB).

local GB = GuildBeacon
local MinimapButton = {}
GB.UI = GB.UI or {}
GB.UI.MinimapButton = MinimapButton

local LDB_NAME = "GuildBeacon"
local ICON_PATH = "Interface\\AddOns\\GuildBeacon\\media\\minimap_icon"
-- Spell torch fallback only if TGA missing
local FALLBACK_ICON = 135026

local function GetUI()
    return GB.API:GetModuleConfig().ui
end

local function GetMinimapDb()
    local ui = GetUI()
    ui.minimap = ui.minimap or {}
    local db = ui.minimap
    if db.minimapPos == nil and ui.minimapAngle ~= nil then
        db.minimapPos = ui.minimapAngle
    end
    if db.hide == nil then
        db.hide = ui.minimapHide == true
    end
    return db
end

local function SyncLegacyFlags()
    local ui = GetUI()
    local db = GetMinimapDb()
    ui.minimapHide = db.hide == true
    if db.minimapPos ~= nil then
        ui.minimapAngle = db.minimapPos
    end
end

local function OpenDashboard()
    local ui = GetUI()
    local mode = ui.dashboardMode or "lite"
    if mode == "nox" and GB.UI.Dashboard and GB.UI.Dashboard.Open then
        GB.UI.Dashboard:Open()
    elseif GB.UI.DashboardLite and GB.UI.DashboardLite.Open then
        GB.UI.DashboardLite:Open()
    end
end

local function TooltipTitle()
    if GB.Internal.Branding and GB.Internal.Branding.Title then
        return GB.Internal.Branding:Title()
    end
    return "GuildBeacon"
end

function MinimapButton:DestroyLegacyButton()
    local legacy = _G.GuildBeaconMinimapButton
    if legacy then
        legacy:Hide()
        legacy:SetParent(nil)
        _G.GuildBeaconMinimapButton = nil
    end
    self.legacyButton = nil
end

function MinimapButton:EnsureLDB()
    if self.ldbObject then
        return self.ldbObject
    end
    local LDB = LibStub and LibStub("LibDataBroker-1.1", true)
    if not LDB then
        return nil
    end
    local icon = ICON_PATH
    local obj = LDB:NewDataObject(LDB_NAME, {
        type = "launcher",
        icon = icon,
        iconCoords = { 0.12, 0.88, 0.12, 0.88 },
        OnClick = function(_, button)
            if button == "LeftButton" then
                OpenDashboard()
            end
        end,
        OnTooltipShow = function(tip)
            if not tip or not tip.AddLine then
                return
            end
            tip:AddLine(TooltipTitle())
            tip:AddLine(GB.L("MINIMAP_HINT"), 0.7, 0.7, 0.7)
        end,
    })
    self.ldbObject = obj
    return obj
end

function MinimapButton:Register()
    if self.registered then
        return true
    end
    local LDBIcon = LibStub and LibStub("LibDBIcon-1.0", true)
    local obj = self:EnsureLDB()
    if not LDBIcon or not obj then
        return false
    end
    self:DestroyLegacyButton()
    local db = GetMinimapDb()
    if not LDBIcon:IsRegistered(LDB_NAME) then
        LDBIcon:Register(LDB_NAME, obj, db)
    end
    self.LDBIcon = LDBIcon
    self.registered = true
    return true
end

function MinimapButton:GetButton()
    if not self.registered or not self.LDBIcon then
        return nil
    end
    return self.LDBIcon:GetMinimapButton(LDB_NAME)
end

function MinimapButton:UpdateBadge()
    local btn = self:GetButton() or self.legacyButton
    if not btn then
        return
    end
    local store = GB.Modules.Candidates and GB.Modules.Candidates.Store
    local count = store and store.GetUnreadCount and store:GetUnreadCount() or 0
    if count > 0 then
        if not btn.gbBadge then
            btn.gbBadge = btn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            btn.gbBadge:SetPoint("TOPRIGHT", 2, -2)
        end
        btn.gbBadge:SetText(count > 9 and "9+" or tostring(count))
        btn.gbBadge:SetTextColor(1, 0.84, 0.35)
        btn.gbBadge:Show()
    elseif btn.gbBadge then
        btn.gbBadge:Hide()
    end
end

function MinimapButton:Refresh()
    local ui = GetUI()
    local db = GetMinimapDb()
    db.hide = ui.minimapHide == true
    if not self:Register() then
        self:EnsureLegacyFallback()
        if GetMinimapDb().hide and self.legacyButton then
            self.legacyButton:Hide()
        elseif self.legacyButton then
            self.legacyButton:Show()
            self:UpdateBadge()
        end
        return
    end
    if db.hide then
        self.LDBIcon:Hide(LDB_NAME)
    else
        self.LDBIcon:Show(LDB_NAME)
        if self.ldbObject then
            self.ldbObject.icon = ICON_PATH
        end
        local btn = self:GetButton()
        if btn and btn.icon then
            btn.icon:SetTexture(ICON_PATH)
            btn.icon:SetVertexColor(1, 1, 1, 1)
            if btn.icon.UpdateCoord then
                btn.icon:UpdateCoord()
            end
        end
        self:UpdateBadge()
    end
    SyncLegacyFlags()
end

--- Fallback when LibDBIcon unavailable (should not happen — libs are embedded).
function MinimapButton:EnsureLegacyFallback()
    if self.legacyButton or self.registered then
        return
    end
    if not Minimap then
        return
    end
    local btn = CreateFrame("Button", "GuildBeaconMinimapButton", Minimap)
    btn:SetSize(31, 31)
    btn:SetFrameStrata("MEDIUM")
    btn:SetFrameLevel(8)
    btn:RegisterForClicks("LeftButtonUp")
    btn:RegisterForDrag("LeftButton")
    local icon = btn:CreateTexture(nil, "ARTWORK")
    icon:SetSize(20, 20)
    icon:SetPoint("CENTER")
    icon:SetTexture(ICON_PATH)
    if not icon:GetTexture() then
        icon:SetTexture(FALLBACK_ICON)
    end
    local border = btn:CreateTexture(nil, "OVERLAY")
    border:SetSize(53, 53)
    border:SetPoint("TOPLEFT")
    border:SetTexture(136430)
    btn:SetScript("OnClick", OpenDashboard)
    btn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText(TooltipTitle())
        GameTooltip:AddLine(GB.L("MINIMAP_HINT"), 0.7, 0.7, 0.7)
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    local function snapAngle()
        local cx, cy = Minimap:GetCenter()
        local bx, by = btn:GetCenter()
        if cx and cy and bx and by then
            local db = GetMinimapDb()
            db.minimapPos = math.deg(math.atan2(by - cy, bx - cx))
            SyncLegacyFlags()
        end
        local rad = math.rad(GetMinimapDb().minimapPos or 220)
        btn:ClearAllPoints()
        btn:SetPoint("CENTER", Minimap, "CENTER", math.cos(rad) * 80, math.sin(rad) * 80)
    end
    btn:SetScript("OnDragStart", function()
        btn:StartMoving()
    end)
    btn:SetScript("OnDragStop", function()
        btn:StopMovingOrSizing()
        snapAngle()
    end)
    snapAngle()
    self.legacyButton = btn
    if GetMinimapDb().hide then
        btn:Hide()
    end
end

function MinimapButton:Initialize()
    local bus = GB.Internal and GB.Internal.EventBus
    if bus and not self._badgeSubscribed then
        self._badgeSubscribed = true
        local function refreshBadge()
            MinimapButton:UpdateBadge()
        end
        bus:Subscribe(self, "GUILDBEACON_INBOX_MESSAGE", refreshBadge)
        bus:Subscribe(self, "GUILDBEACON_INBOX_READ", refreshBadge)
        bus:Subscribe(self, "GUILDBEACON_CANDIDATE_UPDATED", refreshBadge)
    end
    C_Timer.After(0, function()
        MinimapButton:Refresh()
    end)
end
