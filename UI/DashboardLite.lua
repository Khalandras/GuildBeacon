--- Officer dashboard — Nox-styled shell (plain frame, reliable layout).

local GB = GuildBeacon
local Branding = GB.Internal.Branding
local Lite = {}
GB.UI.DashboardLite = Lite

local LAYOUT = {
    W = 720,
    H = 560,
    HEADER = 44,
    STATUS = 24,
    TABS = 36,
    FOOTER = 26,
    PAD = 12,
    LIST_RATIO = 0.35,
    ROW_H = 38,
    ROW_POOL = 28,
}

local TAB_IDS = { "triage", "pipeline", "beacon", "settings" }
local TAB_LABEL_KEYS = {
    triage = "TAB_TRIAGE",
    pipeline = "TAB_PIPELINE",
    beacon = "TAB_BEACON",
    settings = "TAB_SETTINGS",
}

local function W()
    return GB.UI and GB.UI.Widgets
end

local function GetUI()
    return GB.API:GetModuleConfig().ui
end

local function GetStore()
    return GB.Modules.Candidates and GB.Modules.Candidates.Store
end

local function GetScheduler()
    return GB.Modules.Beacon and GB.Modules.Beacon.Scheduler
end

local function NormalizeTab(tab)
    tab = tab and string.lower(tostring(tab)) or "triage"
    if tab == "inbox" or tab == "dashboard" or tab == "dash" then
        return "triage"
    end
    if tab == "candidates" or tab == "candidats" then
        return "pipeline"
    end
    if tab == "config" or tab == "tests" or tab == "test" then
        return "settings"
    end
    for _, id in ipairs(TAB_IDS) do
        if id == tab then
            return tab
        end
    end
    return "triage"
end

local function AnchorFill(child, parent, pad)
    pad = pad or 0
    child:ClearAllPoints()
    child:SetPoint("TOPLEFT", parent, "TOPLEFT", pad, -pad)
    child:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -pad, pad)
end

function Lite:ApplyLayout()
    if not self.frame or not self.headerBand then
        return
    end
    local fw, fh = self.frame:GetWidth(), self.frame:GetHeight()
    local pad = LAYOUT.PAD
    local innerW = fw - pad * 2
    local top = LAYOUT.HEADER + LAYOUT.STATUS + LAYOUT.TABS + pad
    local bodyH = math.max(80, fh - top - LAYOUT.FOOTER - pad)
    local listW = math.floor(innerW * LAYOUT.LIST_RATIO)
    local detailW = innerW - listW - 9

    self.headerBand:SetSize(fw, LAYOUT.HEADER)
    self.headerBand:ClearAllPoints()
    self.headerBand:SetPoint("TOPLEFT", self.frame, "TOPLEFT", 0, 0)
    if self.sigil then
        self.sigil:ClearAllPoints()
        self.sigil:SetPoint("TOPLEFT", self.headerBand, "TOPLEFT", 8, -11)
    end
    if self.titleBtn then
        self.titleBtn:SetSize(fw - 52, LAYOUT.HEADER)
        self.titleBtn:ClearAllPoints()
        self.titleBtn:SetPoint("TOPLEFT", self.headerBand, "TOPLEFT", 30, 0)
    end
    if self.close then
        self.close:ClearAllPoints()
        self.close:SetPoint("TOPRIGHT", self.headerBand, "TOPRIGHT", -6, -6)
    end

    self.statusStrip:SetSize(innerW, LAYOUT.STATUS)
    self.statusStrip:ClearAllPoints()
    self.statusStrip:SetPoint("TOPLEFT", self.headerBand, "BOTTOMLEFT", pad, 0)

    self.tabBar:SetSize(innerW, LAYOUT.TABS)
    self.tabBar:ClearAllPoints()
    self.tabBar:SetPoint("TOPLEFT", self.statusStrip, "BOTTOMLEFT", 0, 0)

    local tabW = math.floor((innerW - 6) / #TAB_IDS)
    local tx = 2
    for _, id in ipairs(TAB_IDS) do
        local btn = self.tabButtons[id]
        if btn then
            btn:SetWidth(tabW)
            btn:ClearAllPoints()
            btn:SetPoint("TOPLEFT", self.tabBar, "TOPLEFT", tx, -2)
            tx = tx + tabW
        end
    end

    self.footer:SetSize(innerW, LAYOUT.FOOTER)
    self.footer:ClearAllPoints()
    self.footer:SetPoint("BOTTOMLEFT", self.frame, "BOTTOMLEFT", pad, pad)

    self.body:SetWidth(innerW)
    self.body:ClearAllPoints()
    self.body:SetPoint("TOPLEFT", self.tabBar, "BOTTOMLEFT", 0, -pad)
    self.body:SetPoint("BOTTOMRIGHT", self.footer, "TOPRIGHT", -pad, 0)

    AnchorFill(self.splitView, self.body, 0)
    AnchorFill(self.fullView, self.body, 0)

    self.listScroll:SetSize(listW, bodyH)
    self.listScroll:ClearAllPoints()
    self.listScroll:SetPoint("TOPLEFT", self.splitView, "TOPLEFT", 0, 0)

    self.listDivider:SetSize(1, bodyH)
    self.listDivider:ClearAllPoints()
    self.listDivider:SetPoint("TOPLEFT", self.splitView, "TOPLEFT", listW + 4, 0)

    if self.detailMsgScroll and self.detailBody then
        self.detailBody:SetWidth(detailW - 32)
    end

    self.detailPanel:SetSize(detailW, bodyH)
    self.detailPanel:ClearAllPoints()
    self.detailPanel:SetPoint("TOPLEFT", self.splitView, "TOPLEFT", listW + 9, 0)

    local rowW = listW - 38
    for i = 1, LAYOUT.ROW_POOL do
        local row = self.listRows[i]
        if row then
            row:SetWidth(rowW)
            row.subtitle:SetWidth(rowW - 14)
        end
    end
    if self.listEmpty then
        self.listEmpty:SetWidth(rowW)
    end

    self.detailBody:SetWidth(detailW - 32)
    self.fullText:SetWidth(innerW - 24)

    local base = self.frame:GetFrameLevel()
    self.headerBand:SetFrameLevel(base + 30)
    self.statusStrip:SetFrameLevel(base + 25)
    self.tabBar:SetFrameLevel(base + 25)
    self.footer:SetFrameLevel(base + 25)
    self.body:SetFrameLevel(base + 15)
end

function Lite:EnsureFrame()
    if self.frame and self.headerBand and self.body then
        return true
    end

    local widgets = W()
    if widgets and widgets.PurgeLegacyDashboardFrames then
        widgets:PurgeLegacyDashboardFrames()
    end
    if not widgets then
        return false
    end

    local ui = GetUI()
    local fw = ui.frameWidth or LAYOUT.W
    local fh = ui.frameHeight or LAYOUT.H

    local f = CreateFrame("Frame", "GuildBeaconDashboardLite", UIParent)
    f:SetSize(fw, fh)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    f:SetFrameLevel(100)
    f:SetClipsChildren(false)
    f:EnableMouse(true)
    f:SetMovable(true)

    self.frame = f
    widgets:ApplyWindowChrome(f)

    self.headerBand = widgets:CreateTitleBand(f, fw, LAYOUT.HEADER)
    widgets:EnableDrag(self.headerBand, f)

    self.sigil = widgets:CreateSigil(self.headerBand, 22)

    self.titleBtn = CreateFrame("Button", nil, self.headerBand)
    self.titleBtn:EnableMouse(true)
    widgets:EnableDrag(self.titleBtn, f)
    local title = widgets:CreateGoldFontString(self.titleBtn, 15)
    title:SetPoint("LEFT", 8, 0)
    title:SetText(Branding:Title() .. " · " .. GB.L("DASHBOARD_TITLE"))

    self.close = widgets:CreateCloseButton(self.headerBand, function()
        f:Hide()
    end)

    self.statusStrip = CreateFrame("Frame", nil, f)
    widgets:ApplyStatusStrip(self.statusStrip)
    self.statusBeacon = widgets:CreateMutedFontString(self.statusStrip)
    self.statusBeacon:SetPoint("LEFT", 10, 0)
    self.statusCountdown = widgets:CreateMutedFontString(self.statusStrip)
    self.statusCountdown:SetPoint("CENTER", 0, 0)
    self.statusStats = widgets:CreateMutedFontString(self.statusStrip)
    self.statusStats:SetPoint("RIGHT", -10, 0)

    self.tabBar = CreateFrame("Frame", nil, f)
    widgets:DecorateTabBar(self.tabBar)

    self.tabButtons = {}
    for _, tabId in ipairs(TAB_IDS) do
        local btn = widgets:CreateTabButton(self.tabBar, GB.L(TAB_LABEL_KEYS[tabId]), function()
            Lite:SelectTab(tabId)
        end)
        btn.tabId = tabId
        self.tabButtons[tabId] = btn
    end

    self.body = CreateFrame("Frame", nil, f)

    self.splitView = CreateFrame("Frame", nil, self.body)
    widgets:ApplyModernSurface(self.splitView, "bgPrimary", false)

    self.fullView = CreateFrame("Frame", nil, self.body)
    widgets:ApplyModernSurface(self.fullView, "bgPrimary", false)
    self.fullView:Hide()

    self.listScroll = widgets:CreateScrollArea(self.splitView, 200, 200)
    self.listContent = self.listScroll.content

    self.listDivider = widgets:CreateDivider(self.splitView, 200, true)

    self.detailPanel = CreateFrame("Frame", nil, self.splitView)
    widgets:ApplyModernSurface(self.detailPanel, "bgElevated", true)

    self.listRows = {}
    for i = 1, LAYOUT.ROW_POOL do
        local row = widgets:CreateListRow(self.listContent, 180, LAYOUT.ROW_H)
        row:SetScript("OnClick", function()
            Lite:OnRowClick(row)
        end)
        row:Hide()
        self.listRows[i] = row
    end

    self.listEmpty = widgets:CreateBodyFontString(self.listContent)
    self.listEmpty:SetPoint("TOP", 0, -36)
    self.listEmpty:SetJustifyH("CENTER")
    self.listEmpty:SetTextColor(0.42, 0.38, 0.47)

    self.detailTitle = widgets:CreateGoldFontString(self.detailPanel, 14)
    self.detailTitle:SetPoint("TOPLEFT", 14, -12)

    self.detailStatus = widgets:CreateMutedFontString(self.detailPanel)
    self.detailStatus:SetPoint("LEFT", self.detailTitle, "RIGHT", 10, 0)

    self.detailMeta = widgets:CreateMutedFontString(self.detailPanel)
    self.detailMeta:SetPoint("TOPLEFT", 14, -32)

    self.detailMsgScroll = widgets:CreateScrollArea(self.detailPanel, 300, 200)
    self.detailMsgScroll:SetPoint("TOPLEFT", 10, -50)
    self.detailMsgScroll:SetPoint("BOTTOMRIGHT", -10, 38)
    self.detailMsgContent = self.detailMsgScroll.content

    self.detailBody = widgets:CreateBodyFontString(self.detailMsgContent)
    self.detailBody:SetPoint("TOPLEFT", 4, -4)
    self.detailBody:SetWidth(280)
    self.detailBody:SetJustifyH("LEFT")
    self.detailBody:SetJustifyV("TOP")

    self.actionBar = CreateFrame("Frame", nil, self.detailPanel)
    self.actionBar:SetPoint("BOTTOMLEFT", 10, 10)
    self.actionBar:SetPoint("BOTTOMRIGHT", -10, 10)
    self.actionBar:SetHeight(26)

    self.btnRead = widgets:CreateButton(self.actionBar, 84, 22, GB.L("BTN_MARK_READ"), function()
        Lite:MarkSelectedRead()
    end, "ghost")
    self.btnRead:SetPoint("LEFT", 0, 0)

    self.btnContact = widgets:CreateButton(self.actionBar, 84, 22, GB.L("STATUS_CONTACTED"), function()
        Lite:SetSelectedStatus("contacted")
    end, "primary")
    self.btnContact:SetPoint("LEFT", self.btnRead, "RIGHT", 4, 0)

    self.btnTrial = widgets:CreateButton(self.actionBar, 72, 22, GB.L("STATUS_TRIAL"), function()
        Lite:SetSelectedStatus("trial")
    end, "ghost")
    self.btnTrial:SetPoint("LEFT", self.btnContact, "RIGHT", 4, 0)

    self.fullText = widgets:CreateBodyFontString(self.fullView)
    self.fullText:SetPoint("TOPLEFT", 14, -14)
    self.fullText:SetPoint("BOTTOMRIGHT", -14, 14)
    self.fullText:SetJustifyH("LEFT")
    self.fullText:SetJustifyV("TOP")

    self.footer = CreateFrame("Frame", nil, f)
    widgets:ApplyModernSurface(self.footer, "bgSecondary", false)
    self.footerSigil = widgets:CreateDiamondMark(self.footer, 10, "phosphor")
    self.footerSigil:SetPoint("LEFT", 10, 0)
    local footerLeft = widgets:CreateMutedFontString(self.footer)
    footerLeft:SetPoint("LEFT", self.footerSigil, "RIGHT", 6, 0)
    footerLeft:SetText(GB.L("FOOTER_PORTAL"))
    local footerVer = widgets:CreateMutedFontString(self.footer)
    footerVer:SetPoint("RIGHT", -8, 0)
    footerVer:SetText(string.format("v%s", GB.Version or "?"))

    self.activeTab = NormalizeTab(ui.lastTab)
    self.selectedKey = ui.selectedKey
    self.listItems = {}

    self:ApplyLayout()
    self:UpdateTabs()
    self:Refresh()

    f:SetScript("OnHide", function()
        f:StopMovingOrSizing()
    end)

    UISpecialFrames = UISpecialFrames or {}
    if not tContains(UISpecialFrames, "GuildBeaconDashboardLite") then
        tinsert(UISpecialFrames, "GuildBeaconDashboardLite")
    end

    return true
end

function Lite:GetActiveTab()
    return self.activeTab or "triage"
end

function Lite:SelectTab(tabId)
    tabId = NormalizeTab(tabId)
    self.activeTab = tabId
    GetUI().lastTab = tabId
    self:Refresh()
end

function Lite:OnRowClick(row)
    if not row or not row.itemKey then
        return
    end
    self.selectedKey = row.itemKey
    GetUI().selectedKey = row.itemKey
    self.selectedMsgId = row.msgId
    self:Refresh()
end

function Lite:MarkSelectedRead()
    local store = GetStore()
    if not store or not self.selectedMsgId then
        return
    end
    store:MarkMessageRead(self.selectedMsgId)
    self:Refresh()
end

function Lite:SetSelectedStatus(status)
    local store = GetStore()
    if not store or not self.selectedKey then
        return
    end
    store:SetStatus(self.selectedKey, status)
    self:Refresh()
end

function Lite:UpdateTabs()
    local widgets = W()
    if not widgets then
        return
    end
    local active = self:GetActiveTab()
    for tabId, btn in pairs(self.tabButtons or {}) do
        widgets:SetTabSelected(btn, tabId == active)
    end
    local isSplit = active == "triage" or active == "pipeline"
    self.splitView:SetShown(isSplit)
    self.fullView:SetShown(not isSplit)
end

function Lite:UpdateStatusBar()
    if not self.statusBeacon then
        return
    end
    local store = GetStore()
    local scheduler = GetScheduler()
    local config = GB.API:GetModuleConfig().beacon or {}
    local beaconOn = config.enabled
    self.statusBeacon:SetText(beaconOn and GB.L("BEACON_ON_SHORT") or GB.L("BEACON_OFF_SHORT"))
    if beaconOn and scheduler and scheduler.GetSecondsUntilNextPost then
        local sec = scheduler:GetSecondsUntilNextPost()
        if sec and sec > 0 then
            local mins = math.ceil(sec / 60)
            self.statusCountdown:SetText(string.format(GB.L("STATUS_NEXT_POST"), mins, mins))
        else
            self.statusCountdown:SetText("")
        end
    else
        self.statusCountdown:SetText("")
    end
    if store then
        local stats = store:GetStats()
        local unread = store:GetUnreadCount()
        self.statusStats:SetText(string.format(GB.L("STATUS_COUNTERS"), stats.new or 0, stats.trial or 0, unread))
    end
    local widgets = W()
    if widgets and self.tabButtons and self.tabButtons.triage then
        local unread = store and store:GetUnreadCount() or 0
        widgets:SetTabBadge(self.tabButtons.triage, unread > 0 and unread or nil)
    end
end

function Lite:CollectListItems()
    local store = GetStore()
    if not store then
        return {}
    end
    if self:GetActiveTab() == "pipeline" then
        local ui = GetUI()
        local people = store:GetSortedPeople(ui.statusFilter, ui.searchQuery, ui.sortBy)
        local items = {}
        for _, person in ipairs(people) do
            items[#items + 1] = {
                key = person.key or person.name,
                label = person.key or person.name,
                sub = person.status or "new",
                person = person,
            }
        end
        return items
    end
    local triage = store:GetTriageItems()
    local items = {}
    for _, item in ipairs(triage) do
        local label = item.key or "?"
        local sub = ""
        if item.msg and item.msg.body then
            sub = (item.msg.body or ""):sub(1, 48)
        end
        items[#items + 1] = {
            key = item.key,
            msgId = item.msg and item.msg.id,
            label = label,
            sub = sub,
            unread = item.unread,
            item = item,
        }
    end
    return items
end

function Lite:RefreshList()
    local widgets = W()
    if not widgets or not self.listContent then
        return
    end
    self.listItems = self:CollectListItems()
    local count = #self.listItems
    local tab = self:GetActiveTab()
    self.listEmpty:SetText(tab == "triage" and GB.L("INBOX_EMPTY") or GB.L("CANDIDATES_EMPTY"))
    self.listEmpty:SetShown(count == 0)

    local selected = self.selectedKey
    for i = 1, LAYOUT.ROW_POOL do
        local row = self.listRows[i]
        local entry = self.listItems[i]
        if entry then
            row.itemKey = entry.key
            row.msgId = entry.msgId
            row.title:SetText(entry.label)
            row.subtitle:SetText(entry.sub or "")
            if entry.unread then
                row.unreadMark:Show()
            else
                row.unreadMark:Hide()
            end
            if entry.person and entry.person.status then
                row.badge:SetText(widgets:StatusBadgeText(entry.person.status))
            else
                row.badge:SetText("")
            end
            widgets:SetListRowSelected(row, entry.key == selected)
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", 0, -(i - 1) * (LAYOUT.ROW_H + 2))
            row:Show()
        else
            row.itemKey = nil
            row.msgId = nil
            row:Hide()
        end
    end

    local contentH = math.max(LAYOUT.ROW_H * count + 8, 40)
    self.listContent:SetHeight(contentH)
    if self.listScroll and self.listScroll.UpdateContentHeight then
        self.listScroll:UpdateContentHeight(contentH)
    end
end

function Lite:BuildDetailBody(person, messages)
    local parts = {}
    if person and person.notes and person.notes ~= "" then
        parts[#parts + 1] = GB.L("DETAIL_NOTES") .. ":\n" .. person.notes
    end
    if messages and #messages > 0 then
        for i = #messages, 1, -1 do
            local msg = messages[i]
            parts[#parts + 1] = string.format("[%s] %s", date("%H:%M", msg.at or 0), msg.body or "")
        end
    elseif person and person.lastMessage and person.lastMessage ~= "" then
        parts[#parts + 1] = person.lastMessage
    end
    return table.concat(parts, "\n\n")
end

function Lite:RefreshDetail()
    local widgets = W()
    local store = GetStore()
    if not store or not self.selectedKey then
        self.detailTitle:SetText(GB.L("DETAIL_EMPTY"))
        self.detailStatus:SetText("")
        self.detailMeta:SetText("")
        self.detailBody:SetText("")
        self.actionBar:Hide()
        if self.detailMsgScroll and self.detailMsgScroll.UpdateContentHeight then
            self.detailMsgScroll:UpdateContentHeight(40)
        end
        return
    end

    self.actionBar:Show()
    local person = store:GetPerson(self.selectedKey)
    local messages = store:GetMessagesForPerson(self.selectedKey)
    self.detailTitle:SetText(self.selectedKey)

    if widgets and person then
        self.detailStatus:SetText(widgets:StatusBadgeText(person.status or "new"))
    elseif person then
        self.detailStatus:SetText(person.status or "new")
    else
        self.detailStatus:SetText("")
    end

    if person then
        local meta = date("%Y-%m-%d %H:%M", person.lastSeen or time())
        if person.rio and person.rio.score then
            meta = meta .. string.format(" · RIO %d", person.rio.score)
        end
        if person.messageCount and person.messageCount > 0 then
            meta = meta .. string.format(" · %d msg", person.messageCount)
        end
        self.detailMeta:SetText(meta)
    else
        self.detailMeta:SetText("")
    end

    local body = self:BuildDetailBody(person, messages)
    self.detailBody:SetText(body ~= "" and body or GB.L("DETAIL_EMPTY"))
    local textH = (self.detailBody:GetStringHeight() or 80) + 12
    if self.detailMsgScroll and self.detailMsgScroll.UpdateContentHeight then
        self.detailMsgScroll:UpdateContentHeight(textH)
    end
    if self.detailMsgScroll and self.detailMsgScroll.SetVerticalScroll then
        self.detailMsgScroll:SetVerticalScroll(0)
    end
end

function Lite:RenderBeacon()
    local config = GB.API:GetModuleConfig().beacon or {}
    local scheduler = GetScheduler()
    local preview = scheduler and scheduler:Preview() or "n/a"
    local lines = {
        GB.L("TAB_BEACON"),
        "",
        string.format("%s: %s", GB.L("CFG_DRY_RUN"), config.dryRun and GB.L("YES") or GB.L("NO")),
        string.format("%s: %s", GB.L("BEACON_ON_SHORT"), config.enabled and GB.L("YES") or GB.L("BEACON_OFF_SHORT")),
        "",
        GB.L("BEACON_PREVIEW") .. " " .. preview,
        "",
        GB.L("LITE_BEACON_HINT"),
    }
    self.fullText:SetText(table.concat(lines, "\n"))
end

function Lite:RenderSettings()
    local ui = GetUI()
    local stats = GetStore() and GetStore():GetStats()
    local lines = {
        GB.L("TAB_SETTINGS"),
        "",
        string.format("GuildBeacon v%s", GB.Version or "?"),
        string.format(GB.L("UI_MODE_LABEL") .. ": %s", ui.dashboardMode or "lite"),
        string.format("Widgets build: %s", GB.WIDGETS_BUILD or "n/a"),
        "",
    }
    if stats then
        lines[#lines + 1] = string.format(GB.L("CANDIDATES_STATS"), stats.total, stats.new, stats.trial)
    end
    lines[#lines + 1] = ""
    lines[#lines + 1] = GB.L("LITE_SETTINGS_HINT")
    self.fullText:SetText(table.concat(lines, "\n"))
end

function Lite:Refresh()
    if not self.frame then
        return
    end
    self:ApplyLayout()
    self:UpdateTabs()
    self:UpdateStatusBar()
    if self:GetActiveTab() == "beacon" then
        self:RenderBeacon()
    elseif self:GetActiveTab() == "settings" then
        self:RenderSettings()
    else
        self:RefreshList()
        if not self.selectedKey and self.listItems[1] then
            self.selectedKey = self.listItems[1].key
            GetUI().selectedKey = self.selectedKey
            self.selectedMsgId = self.listItems[1].msgId
        end
        self:RefreshDetail()
    end
end

function Lite:Open(tab)
    local widgets = W()
    if widgets and widgets.PurgeLegacyDashboardFrames then
        widgets:PurgeLegacyDashboardFrames()
    end
    if not self:EnsureFrame() then
        return false
    end
    if tab then
        self:SelectTab(tab)
    else
        self.activeTab = NormalizeTab(GetUI().lastTab)
    end
    self.frame:Show()
    if self.frame.Raise then
        self.frame:Raise()
    end
    self:Refresh()
    return true
end

function Lite:Hide()
    if self.frame then
        self.frame:Hide()
    end
end

function Lite:IsShown()
    return self.frame and self.frame:IsShown()
end

function Lite:ResetUI()
    local widgets = W()
    if widgets and widgets.PurgeLegacyDashboardFrames then
        widgets:PurgeLegacyDashboardFrames()
    end
    if self.frame then
        self.frame:Hide()
        for _, child in ipairs({ self.frame:GetChildren() }) do
            child:SetParent(nil)
        end
        self.frame:SetParent(nil)
    end
    self.frame = nil
    self.headerBand = nil
    self.body = nil
    self.tabButtons = nil
    self.listRows = nil
    self.splitView = nil
    self.fullView = nil
end
