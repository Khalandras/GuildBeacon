--- Officer dashboard — Nox-styled shell (plain frame, reliable layout).

local GB = GuildBeacon
local Branding = GB.Internal.Branding
local Lite = {}
GB.UI.DashboardLite = Lite

local LAYOUT = {
    W = 780,
    H = 580,
    MIN_W = 520,
    MIN_H = 400,
    MAX_W = 720,
    MAX_H = 600,
    HEADER = 44,
    STATUS = 28,
    TABS = 38,
    FOOTER = 28,
    PAD = 12,
    LIST_RATIO = 0.36,
    ROW_H = 40,
    ROW_POOL = 28,
    PIPE_TOOLBAR_H = 52,
    TRIAGE_TOOLBAR_H = 30,
    APP_TOOLBAR_H = 54,
    KPI_BAND_H = 28,
}

local TAB_HINT_KEYS = {
    applications = "TAB_HINT_APPLICATIONS",
    campaigns = "TAB_HINT_CAMPAIGNS",
    settings = "TAB_HINT_SETTINGS",
}

local TAB_IDS = { "applications", "campaigns", "settings" }
local TAB_LABEL_KEYS = {
    applications = "TAB_APPLICATIONS",
    campaigns = "TAB_CAMPAIGNS",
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
    return GB.Modules.Campaigns and GB.Modules.Campaigns.Scheduler
end

local function GetCampaignConfig()
    local store = GB.Modules.Campaigns and GB.Modules.Campaigns.Store
    return store and store:GetGlobal()
end

local function NormalizeTab(tab)
    tab = tab and string.lower(tostring(tab)) or "applications"
    if tab == "inbox" or tab == "dashboard" or tab == "dash" or tab == "triage" then
        return "applications"
    end
    if tab == "candidates" or tab == "candidats" or tab == "pipeline" then
        return "applications"
    end
    if tab == "config" or tab == "tests" or tab == "test" or tab == "sync" then
        return "settings"
    end
    if tab == "beacon" or tab == "campagnes" then
        return "campaigns"
    end
    if tab == "overview" or tab == "synthese" or tab == "synthèse" or tab == "roster" or tab == "effectif" then
        return "applications"
    end
    for _, id in ipairs(TAB_IDS) do
        if id == tab then
            return tab
        end
    end
    return "applications"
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
    fw = math.max(LAYOUT.MIN_W, math.min(LAYOUT.MAX_W, fw))
    fh = math.max(LAYOUT.MIN_H, math.min(LAYOUT.MAX_H, fh))
    if fw ~= self.frame:GetWidth() or fh ~= self.frame:GetHeight() then
        self.frame:SetSize(fw, fh)
    end
    local ui = GetUI()
    ui.frameWidth = fw
    ui.frameHeight = fh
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

    local pipeH = 0
    if self:GetActiveTab() == "applications" then
        pipeH = LAYOUT.KPI_BAND_H + LAYOUT.APP_TOOLBAR_H
    end
    if self.kpiBand then
        self.kpiBand:SetShown(self:GetActiveTab() == "applications" and pipeH > 0)
        if self:GetActiveTab() == "applications" and pipeH > 0 then
            self.kpiBand:SetSize(innerW, LAYOUT.KPI_BAND_H)
            self.kpiBand:ClearAllPoints()
            self.kpiBand:SetPoint("TOPLEFT", self.splitView, "TOPLEFT", 0, 0)
            local kpiView = GB.UI.ApplicationsView
            if kpiView then
                kpiView:RenderKPIBand(self.kpiBand, {
                    innerW = innerW,
                    onNavigate = function(tabId, navOpts)
                        if navOpts and navOpts.filter then
                            GetUI().applicationFilter = navOpts.filter
                        end
                        Lite:SelectTab(tabId, navOpts)
                    end,
                    onRefresh = function()
                        Lite:RefreshApplicationsList()
                    end,
                })
            end
        end
    end
    if self.applicationsToolbar then
        self.applicationsToolbar:SetShown(self:GetActiveTab() == "applications" and pipeH > 0)
        if self:GetActiveTab() == "applications" and pipeH > 0 then
            self.applicationsToolbar:SetSize(innerW, LAYOUT.APP_TOOLBAR_H)
            self.applicationsToolbar:ClearAllPoints()
            self.applicationsToolbar:SetPoint("TOPLEFT", self.splitView, "TOPLEFT", 0, -LAYOUT.KPI_BAND_H)
            local tb = GB.UI.ApplicationsToolbar
            if tb and tb.Ensure then
                tb:Ensure(self.applicationsToolbar, {
                    innerW = innerW,
                    onRefresh = function()
                        Lite:RefreshApplicationsList()
                    end,
                    onCreate = function()
                        local dlg = GB.UI.CreateCandidateDialog
                        if dlg then
                            dlg:Show({
                                onCreated = function(key)
                                    Lite.selectedKey = key
                                    GetUI().selectedKey = key
                                    Lite:Refresh()
                                end,
                            })
                        end
                    end,
                })
            end
        end
    end
    if self.pipelineToolbar then
        self.pipelineToolbar:Hide()
    end
    if self.triageToolbar then
        self.triageToolbar:Hide()
    end
    local paneH = bodyH - pipeH
    local listPad = 4

    self.listPane:SetSize(listW, paneH)
    self.listPane:ClearAllPoints()
    self.listPane:SetPoint("TOPLEFT", self.splitView, "TOPLEFT", 0, -pipeH)

    self.listScroll:SetSize(listW - listPad * 2, paneH - listPad * 2)
    self.listScroll:ClearAllPoints()
    self.listScroll:SetPoint("TOPLEFT", self.listPane, "TOPLEFT", listPad, -listPad)

    self.listDivider:SetSize(1, paneH)
    self.listDivider:ClearAllPoints()
    self.listDivider:SetPoint("TOPLEFT", self.splitView, "TOPLEFT", listW + 4, -pipeH)

    if self.detailMsgScroll and self.detailBody then
        self.detailBody:SetWidth(detailW - 32)
    end

    self.detailPanel:SetSize(detailW, paneH)
    self.detailPanel:ClearAllPoints()
    self.detailPanel:SetPoint("TOPLEFT", self.splitView, "TOPLEFT", listW + 9, -pipeH)

    local rowW = listW - 38
    for i = 1, LAYOUT.ROW_POOL do
        local row = self.listRows[i]
        if row then
            row:SetWidth(rowW)
            row.subtitle:SetWidth(rowW - 14)
        end
    end
    if self.listEmptyPanel then
        self.listEmptyPanel:SetWidth(math.min(rowW, 248))
    end
    if self.detailEmptyPanel then
        local panelW = math.min(detailW - 40, 300)
        self.detailEmptyPanel:SetSize(panelW, 120)
        if self.detailEmptyTitle then
            self.detailEmptyTitle:SetWidth(panelW - 24)
        end
        if self.detailEmptyHint then
            self.detailEmptyHint:SetWidth(panelW - 24)
        end
    end

    self.detailBody:SetWidth(detailW - 32)
    self.fullText:SetWidth(innerW - 24)

    if self.selectedKey then
        self:ApplyDetailScrollLayout(0)
    end

    local base = self.frame:GetFrameLevel()
    self.headerBand:SetFrameLevel(base + 30)
    self.statusStrip:SetFrameLevel(base + 25)
    self.tabBar:SetFrameLevel(base + 25)
    self.footer:SetFrameLevel(base + 25)
    self.body:SetFrameLevel(base + 15)

    self.layout = { innerW = innerW, bodyH = bodyH, detailW = detailW }
end

function Lite:LayoutDetailBottom(onPipeline)
    if not self.detailBottomDock then
        return 140
    end
    onPipeline = true
    local dock = self.detailBottomDock
    local pad = 10
    local notesH = 38
    local composeTitleH = 14
    local composeH = 28
    local actionH = 24
    local row2H = onPipeline and 24 or 0
    local gap = 8
    local dockH = pad + 14 + notesH + gap + composeTitleH + 4 + composeH + gap + actionH
        + (onPipeline and (gap + row2H) or 0) + pad

    dock:SetHeight(dockH)
    dock:ClearAllPoints()
    dock:SetPoint("BOTTOMLEFT", self.detailPanel, "BOTTOMLEFT", 8, 8)
    dock:SetPoint("BOTTOMRIGHT", self.detailPanel, "BOTTOMRIGHT", -8, 8)

    local bottomY = pad
    if onPipeline and self.actionBarRow2 then
        self.actionBarRow2:ClearAllPoints()
        self.actionBarRow2:SetPoint("BOTTOMLEFT", dock, "BOTTOMLEFT", pad, bottomY)
        self.actionBarRow2:SetPoint("BOTTOMRIGHT", dock, "BOTTOMRIGHT", -pad, bottomY)
        self.actionBarRow2:SetHeight(row2H)
        bottomY = bottomY + row2H + gap
    end

    if self.actionBar then
        self.actionBar:ClearAllPoints()
        self.actionBar:SetPoint("BOTTOMLEFT", dock, "BOTTOMLEFT", pad, bottomY)
        self.actionBar:SetPoint("BOTTOMRIGHT", dock, "BOTTOMRIGHT", -pad, bottomY)
        self.actionBar:SetHeight(actionH)
    end

    if self.detailComposeRow then
        self.detailComposeRow:ClearAllPoints()
        self.detailComposeRow:SetPoint("BOTTOMLEFT", self.actionBar, "TOPLEFT", 0, gap)
        self.detailComposeRow:SetPoint("BOTTOMRIGHT", self.actionBar, "TOPRIGHT", 0, gap)
        self.detailComposeRow:SetHeight(composeH)
    end

    if self.btnSendReply then
        self.btnSendReply:ClearAllPoints()
        self.btnSendReply:SetPoint("RIGHT", self.detailComposeRow, "RIGHT", 0, 0)
    end
    if self.btnDiscord then
        self.btnDiscord:ClearAllPoints()
        self.btnDiscord:SetPoint("RIGHT", self.btnSendReply, "LEFT", -4, 0)
    end
    if self.detailReplyBox then
        self.detailReplyBox:ClearAllPoints()
        self.detailReplyBox:SetPoint("LEFT", self.detailComposeRow, "LEFT", 0, 0)
        local rightAnchor = self.btnDiscord or self.btnSendReply
        self.detailReplyBox:SetPoint("RIGHT", rightAnchor, "LEFT", -8, 0)
        self.detailReplyBox:SetHeight(24)
    end

    if self.detailComposeTitle then
        self.detailComposeTitle:ClearAllPoints()
        self.detailComposeTitle:SetPoint("BOTTOMLEFT", self.detailComposeRow, "TOPLEFT", 0, 4)
    end

    if self.detailNotesBox then
        self.detailNotesBox:ClearAllPoints()
        self.detailNotesBox:SetPoint("BOTTOMLEFT", self.detailComposeTitle, "TOPLEFT", 0, gap - 2)
        self.detailNotesBox:SetPoint("BOTTOMRIGHT", self.detailComposeRow, "TOPRIGHT", 0, gap - 2)
        self.detailNotesBox:SetHeight(notesH)
    end

    if self.detailNotesLabel then
        self.detailNotesLabel:ClearAllPoints()
        self.detailNotesLabel:SetPoint("BOTTOMLEFT", self.detailNotesBox, "TOPLEFT", 0, 4)
    end

    return dockH + 16
end

function Lite:ApplyDetailScrollLayout(trialOffset, insightOffset, fieldsOffset, ownerOffset)
    trialOffset = trialOffset or 0
    insightOffset = insightOffset or 0
    fieldsOffset = fieldsOffset or 0
    ownerOffset = ownerOffset or 0
    local onPipeline = true
    self:LayoutDetailBottom(onPipeline)

    if not self.detailMsgScroll then
        return
    end
    local topOffset = 88 + trialOffset + insightOffset + fieldsOffset + ownerOffset
    self.detailMsgScroll:ClearAllPoints()
    self.detailMsgScroll:SetPoint("TOPLEFT", self.detailPanel, "TOPLEFT", 10, -topOffset)
    if self.selectedKey and self.detailBottomDock and self.detailBottomDock:IsShown() then
        self.detailMsgScroll:SetPoint("BOTTOMRIGHT", self.detailBottomDock, "TOPRIGHT", -2, -10)
    else
        self.detailMsgScroll:SetPoint("BOTTOMRIGHT", self.detailPanel, "BOTTOMRIGHT", -10, 24)
    end
end

function Lite:IsFrameUsable()
    if not self.frame or not self.headerBand or not self.body then
        return false
    end
    if self.headerBand:GetParent() ~= self.frame or self.body:GetParent() ~= self.frame then
        return false
    end
    local left = self.frame:GetLeft()
    if left and left < -1000 then
        return false
    end
    if self.frame:GetParent() ~= UIParent then
        return false
    end
    return true
end

function Lite:ClearRefs()
    self.frame = nil
    self.headerBand = nil
    self.body = nil
    self.tabButtons = nil
    self.listRows = nil
    self._eventsSubscribed = nil
    if GB.Internal and GB.Internal.EventBus then
        GB.Internal.EventBus:UnsubscribeAll(Lite)
    end
    self.liveEventFrame = nil
    if self.statusTicker and self.statusTicker.Cancel then
        self.statusTicker:Cancel()
    end
    self.statusTicker = nil
    self.splitView = nil
    self.fullView = nil
    self.listScroll = nil
    self.listPane = nil
    self.listContent = nil
    self.detailPanel = nil
    self.detailMsgScroll = nil
    self.detailMsgContent = nil
    self.inset = nil
    self.campaignsHost = nil
end

function Lite:EnsureFrame()
    if self:IsFrameUsable() then
        return true
    end
    self:ClearRefs()

    local widgets = W()
    if widgets and widgets.ReleaseNamedDashboardFrame then
        widgets:ReleaseNamedDashboardFrame("GuildBeaconDashboardLite")
    end
    if not widgets then
        return false
    end

    local ui = GetUI()
    local fw = math.max(LAYOUT.MIN_W, math.min(LAYOUT.MAX_W, ui.frameWidth or LAYOUT.W))
    local fh = math.max(LAYOUT.MIN_H, math.min(LAYOUT.MAX_H, ui.frameHeight or LAYOUT.H))
    ui.frameWidth = fw
    ui.frameHeight = fh

    local f = CreateFrame("Frame", "GuildBeaconDashboardLite", UIParent)
    f:Hide()
    f:SetSize(fw, fh)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    f:SetFrameLevel(100)
    f:SetClipsChildren(false)
    f:EnableMouse(true)
    f:SetMovable(true)
    if f.SetResizable then
        f:SetResizable(true)
    end
    if f.SetResizeBounds then
        f:SetResizeBounds(LAYOUT.MIN_W, LAYOUT.MIN_H, LAYOUT.MAX_W, LAYOUT.MAX_H)
    end
    f:SetScript("OnSizeChanged", function()
        if Lite.frame and Lite.frame:IsShown() then
            Lite:ApplyLayout()
        end
    end)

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
    self.statusContext = widgets:CreateMutedFontString(self.statusStrip)
    self.statusContext:SetPoint("CENTER", 0, 0)
    self.statusCountdown = widgets:CreateMutedFontString(self.statusStrip)
    self.statusCountdown:SetPoint("RIGHT", self.statusStrip, "RIGHT", -110, 0)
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
        local hintKey = TAB_HINT_KEYS[tabId]
        if hintKey then
            widgets:SetTooltip(btn, GB.L(TAB_LABEL_KEYS[tabId]), GB.L(hintKey))
        end
        self.tabButtons[tabId] = btn
    end

    self.body = CreateFrame("Frame", nil, f)

    self.splitView = CreateFrame("Frame", nil, self.body)
    widgets:ApplyModernSurface(self.splitView, "bgPrimary", false)

    self.pipelineToolbar = CreateFrame("Frame", nil, self.splitView)
    self.pipelineToolbar:Hide()

    self.triageToolbar = CreateFrame("Frame", nil, self.splitView)
    self.triageToolbar:Hide()

    self.kpiBand = CreateFrame("Frame", nil, self.splitView)
    self.kpiBand:Hide()

    self.applicationsToolbar = CreateFrame("Frame", nil, self.splitView)
    self.applicationsToolbar:Hide()

    self.fullView = CreateFrame("Frame", nil, self.body)
    widgets:ApplyModernSurface(self.fullView, "bgPrimary", false)
    self.fullView:Hide()

    self.campaignsHost = CreateFrame("Frame", nil, self.fullView)
    AnchorFill(self.campaignsHost, self.fullView, 0)
    self.campaignsHost:Hide()

    self.rosterHost = CreateFrame("Frame", nil, self.fullView)
    AnchorFill(self.rosterHost, self.fullView, 0)
    self.rosterHost:Hide()

    self.overviewHost = CreateFrame("Frame", nil, self.fullView)
    AnchorFill(self.overviewHost, self.fullView, 0)
    self.overviewHost:Hide()

    self.settingsHost = CreateFrame("Frame", nil, self.fullView)
    AnchorFill(self.settingsHost, self.fullView, 0)
    self.settingsHost:Hide()

    self.listPane = CreateFrame("Frame", nil, self.splitView)
    widgets:ApplyListPane(self.listPane)

    self.listScroll = widgets:CreateScrollArea(self.listPane, 200, 200)
    self.listContent = self.listScroll.content

    self.listDivider = widgets:CreateDivider(self.splitView, 200, true)

    self.detailPanel = CreateFrame("Frame", nil, self.splitView)
    widgets:ApplyDetailPanel(self.detailPanel)

    self.detailEmptyPanel = CreateFrame("Frame", nil, self.detailPanel)
    widgets:ApplyEmptyStatePanel(self.detailEmptyPanel, 280, 120)
    self.detailEmptyPanel:SetPoint("CENTER", 0, 24)
    self.detailEmptyTitle = widgets:CreateGoldFontString(self.detailEmptyPanel, 12)
    self.detailEmptyTitle:SetPoint("TOP", self.detailEmptyPanel.gbEmptyMark, "BOTTOM", 0, -8)
    self.detailEmptyTitle:SetWidth(256)
    self.detailEmptyTitle:SetJustifyH("CENTER")
    self.detailEmptyTitle:SetText(GB.L("DETAIL_EMPTY"))
    self.detailEmptyHint = widgets:CreateMutedFontString(self.detailEmptyPanel)
    self.detailEmptyHint:SetPoint("TOP", self.detailEmptyTitle, "BOTTOM", 0, -6)
    self.detailEmptyHint:SetWidth(256)
    self.detailEmptyHint:SetJustifyH("CENTER")
    self.detailEmptyHint:SetText(GB.L("DETAIL_EMPTY_HINT"))
    self.detailEmptyPanel:Hide()

    self.listRows = {}
    for i = 1, LAYOUT.ROW_POOL do
        local row = widgets:CreateListRow(self.listContent, 180, LAYOUT.ROW_H)
        row:SetScript("OnClick", function()
            Lite:OnRowClick(row)
        end)
        row:SetScript("OnMouseUp", function(_, button)
            if button == "RightButton" and row.itemKey and Lite:GetActiveTab() == "triage" then
                Lite:OnRowClick(row)
                Lite:ShowTriageMenu(row.itemKey, row.msgId, row)
            elseif button == "LeftButton" and IsShiftKeyDown() and row.itemKey then
                if widgets:CopyToClipboard(row.itemKey) then
                    GB.API:Print(GB.L("COPIED_NAME"), row.itemKey)
                end
            end
        end)
        row:Hide()
        self.listRows[i] = row
    end

    self.listEmpty = widgets:CreateBodyFontString(self.listContent)
    self.listEmpty:SetPoint("TOP", 0, -20)
    self.listEmpty:SetJustifyH("CENTER")
    self.listEmpty:SetTextColor(0.42, 0.38, 0.47)
    self.listEmpty:Hide()

    self.listEmptyPanel = CreateFrame("Frame", nil, self.listContent)
    widgets:ApplyEmptyStatePanel(self.listEmptyPanel, 248, 168)
    self.listEmptyPanel:SetPoint("TOP", 0, -20)
    self.listEmptyPanel:Hide()

    self.listEmptyText = widgets:CreateBodyFontString(self.listEmptyPanel)
    self.listEmptyText:SetPoint("TOP", self.listEmptyPanel.gbEmptyMark, "BOTTOM", 0, -8)
    self.listEmptyText:SetWidth(220)
    self.listEmptyText:SetJustifyH("CENTER")

    self.listEmptyHint = widgets:CreateMutedFontString(self.listEmptyPanel)
    self.listEmptyHint:SetPoint("TOP", self.listEmptyText, "BOTTOM", 0, -6)
    self.listEmptyHint:SetWidth(220)
    self.listEmptyHint:SetJustifyH("CENTER")

    self.listEmptyBtn1 = widgets:CreateButton(self.listEmptyPanel, 140, 22, GB.L("EMPTY_TEST_CAPTURE"), function()
        local name = UnitName("player")
        if name and SendChatMessage then
            SendChatMessage(GB.L("EMPTY_TEST_MSG"), "WHISPER", nil, name)
            GB.API:Print(GB.L("EMPTY_TEST_SENT"))
        end
    end, "primary")
    self.listEmptyBtn1:SetPoint("TOP", self.listEmptyHint, "BOTTOM", 0, -10)

    self.listEmptyBtn2 = widgets:CreateButton(self.listEmptyPanel, 140, 22, GB.L("EMPTY_OPEN_CAMPAIGNS"), function()
        Lite:SelectTab("campaigns")
    end, "ghost")
    self.listEmptyBtn2:SetPoint("TOP", self.listEmptyBtn1, "BOTTOM", 0, -4)

    self.listEmptyBtn3 = widgets:CreateButton(self.listEmptyPanel, 140, 22, GB.L("EMPTY_OPEN_IMPORT"), function()
        if GB.UI.ImportDialog and GB.UI.ImportDialog.Open then
            GB.UI.ImportDialog:Open()
        end
    end, "ghost")
    self.listEmptyBtn3:SetPoint("TOP", self.listEmptyBtn2, "BOTTOM", 0, -4)

    self.detailTitle = widgets:CreateGoldFontString(self.detailPanel, 14)
    self.detailTitle:SetPoint("TOPLEFT", 14, -12)

    self.detailStatus = widgets:CreateMutedFontString(self.detailPanel)
    self.detailStatus:SetPoint("LEFT", self.detailTitle, "RIGHT", 10, 0)

    self.detailMeta = widgets:CreateMutedFontString(self.detailPanel)
    self.detailMeta:SetPoint("TOPLEFT", 14, -34)
    self.detailMeta:SetWidth(280)
    self.detailMeta:SetJustifyH("LEFT")

    widgets:ApplySectionDivider(self.detailPanel, -50, 12)

    self.detailInsightBar = CreateFrame("Frame", nil, self.detailPanel)
    self.detailInsightBar:SetPoint("TOPLEFT", 12, -58)
    self.detailInsightBar:SetSize(280, 1)
    self.detailInsightBar:Hide()

    self.detailThreadLabel = widgets:CreateGoldFontString(self.detailPanel, 10)
    self.detailThreadLabel:SetPoint("TOPLEFT", 14, -56)
    self.detailThreadLabel:SetText(GB.L("DETAIL_MESSAGES"))

    self.detailTagsBar = CreateFrame("Frame", nil, self.detailPanel)
    self.detailTagsBar:SetPoint("TOPLEFT", 14, -70)
    self.detailTagsBar:SetHeight(24)

    self.detailTrialBar = CreateFrame("Frame", nil, self.detailPanel)
    self.detailTrialBar:SetPoint("TOPLEFT", 14, -96)
    self.detailTrialBar:SetSize(280, 80)
    self.detailTrialBar:Hide()

    self.detailOwnerBar = CreateFrame("Frame", nil, self.detailPanel)
    self.detailOwnerBar:SetPoint("TOPLEFT", 14, -52)
    self.detailOwnerBar:SetSize(280, 52)
    self.detailOwnerBar:Hide()

    self.detailFieldsBar = CreateFrame("Frame", nil, self.detailPanel)
    self.detailFieldsBar:SetPoint("TOPLEFT", 14, -108)
    self.detailFieldsBar:SetSize(280, 120)
    self.detailFieldsBar:Hide()

    self.detailMsgScroll = widgets:CreateScrollArea(self.detailPanel, 300, 200)
    self.detailMsgScroll:SetPoint("TOPLEFT", 10, -88)
    self.detailMsgScroll:SetPoint("BOTTOMRIGHT", -10, 140)
    self.detailMsgContent = self.detailMsgScroll.content

    self.detailBody = widgets:CreateBodyFontString(self.detailMsgContent)
    self.detailBody:SetPoint("TOPLEFT", 4, -4)
    self.detailBody:SetWidth(280)
    self.detailBody:SetJustifyH("LEFT")
    self.detailBody:SetJustifyV("TOP")

    self.detailBottomDock = CreateFrame("Frame", nil, self.detailPanel)
    widgets:ApplyPanelBackdrop(self.detailBottomDock)
    self.detailBottomDock:Hide()

    self.detailNotesLabel = widgets:CreateMutedFontString(self.detailBottomDock)
    self.detailNotesLabel:SetText(GB.L("DETAIL_NOTES"))

    self.detailNotesBox = CreateFrame("EditBox", nil, self.detailBottomDock)
    widgets:StyleEditBox(self.detailNotesBox)
    self.detailNotesBox:SetAutoFocus(false)
    if self.detailNotesBox.SetMultiLine then
        self.detailNotesBox:SetMultiLine(true)
    end
    self.detailNotesBox:SetScript("OnEditFocusLost", function(box)
        local store = GetStore()
        local key = Lite.selectedKey
        if store and key then
            store:SetNotes(key, box:GetText() or "")
        end
    end)

    self.detailComposeTitle = widgets:CreateGoldFontString(self.detailBottomDock, 10)
    self.detailComposeTitle:SetText(GB.L("DETAIL_REPLY_LABEL"))

    self.detailComposeRow = CreateFrame("Frame", nil, self.detailBottomDock)
    self.detailComposeRow:SetHeight(28)

    self.detailReplyBox = CreateFrame("EditBox", nil, self.detailComposeRow)
    widgets:StyleEditBox(self.detailReplyBox)
    self.detailReplyBox:SetAutoFocus(false)
    self.detailReplyBox:SetHeight(24)
    self.detailReplyBox:SetScript("OnEnterPressed", function(self)
        Lite:SendReplyFromCompose()
        self:ClearFocus()
    end)

    self.btnSendReply = widgets:CreateButton(self.detailComposeRow, 72, 24, GB.L("BTN_SEND_REPLY"), function()
        Lite:SendReplyFromCompose()
    end, "primary")
    self.btnDiscord = widgets:CreateButton(self.detailComposeRow, 68, 24, GB.L("BTN_DISCORD"), function()
        Lite:InsertDiscordInvite()
    end, "ghost")
    widgets:SetTooltip(self.btnDiscord, GB.L("BTN_DISCORD"), GB.L("TIP_DISCORD"))
    widgets:SetTooltip(self.btnSendReply, GB.L("BTN_SEND_REPLY"), GB.L("TIP_SEND_REPLY"))
    widgets:SetTooltip(self.detailReplyBox, GB.L("DETAIL_REPLY_LABEL"), GB.L("TIP_COMPOSE_REPLY"))

    self.actionBar = CreateFrame("Frame", nil, self.detailBottomDock)
    self.actionBar:SetHeight(24)

    self.actionBarRow2 = CreateFrame("Frame", nil, self.detailBottomDock)
    self.actionBarRow2:SetHeight(24)
    self.actionBarRow2:Hide()

    self.btnReply = widgets:CreateButton(self.actionBar, 76, 24, GB.L("BTN_REPLY"), function()
        Lite:ReplyToSelected()
    end, "ghost")
    self.btnReply:SetPoint("LEFT", 0, 0)

    self.btnRead = widgets:CreateButton(self.actionBar, 56, 24, GB.L("BTN_MARK_READ_SHORT"), function()
        Lite:MarkSelectedRead()
    end, "ghost")
    self.btnRead:SetPoint("LEFT", self.btnReply, "RIGHT", 4, 0)

    self.btnContact = widgets:CreateButton(self.actionBar, 72, 24, GB.L("STATUS_CONTACTED"), function()
        Lite:SetSelectedStatus("contacted")
    end, "ghost")
    self.btnContact:SetPoint("LEFT", self.btnReply, "RIGHT", 4, 0)

    self.btnTrial = widgets:CreateButton(self.actionBar, 56, 24, GB.L("STATUS_TRIAL"), function()
        Lite:SetSelectedStatus("trial")
    end, "ghost")
    self.btnTrial:SetPoint("LEFT", self.btnContact, "RIGHT", 4, 0)

    self.btnPipeline = widgets:CreateButton(self.actionBar, 1, 1, "", nil, "ghost")
    self.btnPipeline:Hide()

    self.btnAccept = widgets:CreateButton(self.actionBarRow2, 72, 24, GB.L("STATUS_ACCEPTED"), function()
        Lite:SetSelectedStatus("accepted")
    end, "ghost")
    self.btnAccept:SetPoint("LEFT", self.actionBarRow2, "LEFT", 0, 0)

    self.btnClose = widgets:CreateButton(self.actionBarRow2, 72, 24, GB.L("BTN_CLOSE_CANDIDATE"), function()
        local actions = GB.UI.CandidateActions
        if actions and Lite.selectedKey then
            actions:ShowCloseMenu(Lite.btnClose, Lite.selectedKey, function()
                Lite:Refresh()
            end)
        end
    end, "ghost")
    self.btnClose:SetPoint("LEFT", self.btnAccept, "RIGHT", 4, 0)

    self.btnReadPipeline = widgets:CreateButton(self.actionBarRow2, 56, 24, GB.L("BTN_MARK_READ_SHORT"), function()
        Lite:MarkSelectedRead()
    end, "ghost")
    self.btnReadPipeline:SetPoint("LEFT", self.actionBarRow2, "LEFT", 0, 0)
    self.btnAccept:SetPoint("LEFT", self.btnReadPipeline, "RIGHT", 4, 0)

    widgets:SetTooltip(self.btnReply, GB.L("BTN_REPLY"), GB.L("TIP_REPLY"))
    widgets:SetTooltip(self.btnRead, GB.L("BTN_MARK_READ_SHORT"), GB.L("BTN_MARK_READ"))
    widgets:SetTooltip(self.btnReadPipeline, GB.L("BTN_MARK_READ_SHORT"), GB.L("BTN_MARK_READ"))
    widgets:SetTooltip(self.btnContact, GB.L("STATUS_CONTACTED"), GB.L("STATUS_CONTACTED"))
    widgets:SetTooltip(self.btnTrial, GB.L("STATUS_TRIAL"), GB.L("STATUS_TRIAL"))
    widgets:SetTooltip(self.btnAccept, GB.L("STATUS_ACCEPTED"), GB.L("STATUS_ACCEPTED"))
    widgets:SetTooltip(self.btnClose, GB.L("BTN_CLOSE_CANDIDATE"), GB.L("CLOSE_PROMPT"))

    self.fullText = widgets:CreateBodyFontString(self.fullView)
    self.fullText:SetPoint("TOPLEFT", 14, -200)
    self.fullText:SetPoint("BOTTOMRIGHT", -14, 14)
    self.fullText:SetJustifyH("LEFT")
    self.fullText:SetJustifyV("TOP")

    self.syncSettingsHost = CreateFrame("Frame", nil, self.fullView)
    self.syncSettingsHost:SetPoint("TOPLEFT", 10, -10)
    self.syncSettingsHost:SetSize(640, 180)
    self.syncSettingsHost:Hide()

    self.footer = CreateFrame("Frame", nil, f)
    widgets:ApplyModernSurface(self.footer, "bgSecondary", false)
    self.footerSigil = widgets:CreateDiamondMark(self.footer, 10, "phosphor")
    self.footerSigil:SetPoint("LEFT", 10, 0)
    local footerUrl = GetUI().footerUrl or ""
    self.footerUrl = widgets:CreateMutedFontString(self.footer)
    if footerUrl ~= "" then
        self.footerUrl:SetPoint("LEFT", self.footerSigil, "RIGHT", 6, 0)
        self.footerUrl:SetText(footerUrl)
    else
        self.footerUrl:SetText("")
    end
    local footerVer = widgets:CreateMutedFontString(self.footer)
    footerVer:SetPoint("RIGHT", -8, 0)
    footerVer:SetText(string.format("v%s", GB.Version or "?"))
    self.footerHint = widgets:CreateMutedFontString(self.footer)
    if footerUrl ~= "" then
        self.footerHint:SetPoint("LEFT", self.footerUrl, "RIGHT", 10, 0)
    else
        self.footerHint:SetPoint("LEFT", self.footerSigil, "RIGHT", 6, 0)
    end
    self.footerHint:SetPoint("RIGHT", footerVer, "LEFT", -10, 0)
    self.footerHint:SetJustifyH("CENTER")
    self.footerHint:SetText(GB.L("KEYBOARD_HINT"))

    self.activeTab = NormalizeTab(ui.lastTab)
    self.selectedKey = ui.selectedKey
    self.listItems = {}

    self:ApplyLayout()
    self:UpdateTabs()
    self:SubscribeEvents()
    self:Refresh()

    f:SetScript("OnHide", function()
        f:StopMovingOrSizing()
    end)
    f:SetScript("OnKeyDown", function(_, key)
        Lite:OnKeyDown(key)
    end)

    UISpecialFrames = UISpecialFrames or {}
    if not tContains(UISpecialFrames, "GuildBeaconDashboardLite") then
        tinsert(UISpecialFrames, "GuildBeaconDashboardLite")
    end

    f:Hide()
    return true
end

function Lite:SubscribeEvents()
    if self._eventsSubscribed then
        return
    end
    self._eventsSubscribed = true

    local bus = GB.Internal and GB.Internal.EventBus
    if bus then
        local function liveRefresh()
            if Lite.frame and Lite.frame:IsShown() then
                Lite:Refresh()
            end
        end
        bus:Subscribe(Lite, "GUILDBEACON_INBOX_MESSAGE", liveRefresh)
        bus:Subscribe(Lite, "GUILDBEACON_CANDIDATE_UPDATED", function()
            if Lite.frame and Lite.frame:IsShown() then
                Lite:RefreshList()
                Lite:RefreshDetail()
                Lite:UpdateStatusBar()
            end
        end)
        bus:Subscribe(Lite, "GUILDBEACON_CAMPAIGN_POSTED", liveRefresh)
        bus:Subscribe(Lite, "GUILDBEACON_BEACON_POSTED", liveRefresh)
        bus:Subscribe(Lite, "GUILDBEACON_CHANNELS_UPDATED", function()
            if Lite.frame and Lite.frame:IsShown() then
                local tab = Lite:GetActiveTab()
                if tab == "campaigns" or tab == "settings" then
                    Lite:Refresh()
                end
            end
        end)
        bus:Subscribe(Lite, "GUILDBEACON_INBOX_READ", function()
            if Lite.frame and Lite.frame:IsShown() then
                Lite:RefreshList()
                Lite:RefreshDetail()
                Lite:UpdateStatusBar()
            end
        end)
    end

    if not self.liveEventFrame then
        local f = CreateFrame("Frame")
        f:RegisterEvent("CHANNEL_UI_UPDATE")
        f:SetScript("OnEvent", function()
            if Lite.frame and Lite.frame:IsShown() then
                local tab = Lite:GetActiveTab()
                if tab == "campaigns" or tab == "settings" then
                    Lite:Refresh()
                end
            end
        end)
        self.liveEventFrame = f
    end

    if not self.statusTicker then
        self.statusTicker = C_Timer.NewTicker(15, function()
            if Lite.frame and Lite.frame:IsShown() then
                Lite:UpdateStatusBar()
            end
        end)
    end
end

function Lite:GetActiveTab()
    return self.activeTab or "applications"
end

function Lite:SelectTab(tabId, opts)
    tabId = NormalizeTab(tabId)
    self.activeTab = tabId
    GetUI().lastTab = tabId
    if tabId == "applications" then
        local onboarding = GB.UI.Onboarding
        if onboarding and onboarding.MarkCheck then
            onboarding:MarkCheck("inbox")
        end
        if not GetUI().recruitModeSeen then
            GetUI().recruitModeSeen = true
            GB.API:Print(GB.L("RECRUIT_MODE_HINT"))
        end
    elseif tabId == "campaigns" then
        local onboarding = GB.UI.Onboarding
        if onboarding and onboarding.MarkCheck then
            onboarding:MarkCheck("campaign")
        end
    end
    if opts and opts.statusFilter ~= nil then
        GetUI().statusFilter = opts.statusFilter
    end
    if opts and opts.filter ~= nil then
        GetUI().applicationFilter = opts.filter
    end
    self:Refresh()
end

function Lite:OnKeyDown(key)
    if not self.frame or not self.frame:IsShown() then
        return
    end
    if key == "ESCAPE" then
        self.frame:Hide()
        return
    end
    if key == "R" and self.selectedKey and self:GetActiveTab() == "applications" then
        if self.detailReplyBox and self.detailReplyBox:HasFocus() then
            self:SendReplyFromCompose()
        else
            self:ReplyToSelected()
        end
        return
    end
    local idx = tonumber(key)
    if idx and idx >= 1 and idx <= #TAB_IDS then
        self:SelectTab(TAB_IDS[idx])
    end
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
    if not store or not self.selectedKey then
        return
    end
    if self.selectedMsgId then
        store:MarkMessageRead(self.selectedMsgId)
    else
        for _, msg in ipairs(store:GetMessages()) do
            if msg.from == self.selectedKey and not msg.read then
                store:MarkMessageRead(msg.id)
            end
        end
    end
    self:RefreshList()
    self:RefreshDetail()
    self:UpdateStatusBar()
end

function Lite:ShowTriageMenu(key, msgId, anchor)
    local Menus = GB.UI.ContextMenus
    local store = GetStore()
    if not Menus or not store or not key then
        return
    end
    Menus:ShowTriageMenu(anchor or self.frame, {
        onMarkRead = msgId and function()
            store:MarkMessageRead(msgId)
            Lite:RefreshList()
            Lite:RefreshDetail()
            Lite:UpdateStatusBar()
        end or nil,
        onArchive = msgId and function()
            store:ArchiveMessage(msgId)
            Lite:Refresh()
        end or nil,
        onPipeline = function()
            store:SetStatus(key, "contacted")
            Lite:SelectTab("pipeline")
            Lite.selectedKey = key
            GetUI().selectedKey = key
            Lite:Refresh()
        end,
        onCopy = function()
            local widgets = W()
            if widgets and widgets:CopyToClipboard(key) then
                GB.API:Print(GB.L("COPIED_NAME"), key)
            end
        end,
    })
end

function Lite:CanPostLive()
    return true
end

function Lite:OpenPipelineForSelected()
    if not self.selectedKey then
        return
    end
    GetUI().selectedKey = self.selectedKey
    self:SelectTab("pipeline")
end

function Lite:ReplyToSelected()
    if not self.selectedKey then
        return
    end
    local actions = GB.Modules.Replies and GB.Modules.Replies.Actions
    if actions and actions.BuildWhisper and self.detailReplyBox then
        self.detailReplyBox:SetText(actions:BuildWhisper(self.selectedKey))
        self.detailReplyBox:SetFocus()
        return
    end
    if actions and actions.OpenReply then
        actions:OpenReply(self.selectedKey)
    elseif W() then
        W():OpenWhisper(self.selectedKey)
    end
end

function Lite:GetDiscordInviteUrl()
    local rec = GB.API:GetModuleConfig().recruitment or {}
    local url = rec.discordInviteUrl or ""
    return (url:match("^%s*(.-)%s*$") or "")
end

function Lite:InsertDiscordInvite()
    local url = self:GetDiscordInviteUrl()
    if url == "" then
        if GB.API then
            GB.API:Print(GB.L("DISCORD_NOT_SET"))
        end
        return
    end
    local widgets = W()
    if widgets and widgets.CopyToClipboard and widgets:CopyToClipboard(url) then
        if GB.API then
            GB.API:Print(GB.L("DISCORD_COPIED"))
        end
    end
    if self.detailReplyBox then
        local cur = self.detailReplyBox:GetText() or ""
        if not cur:find(url, 1, true) then
            if cur == "" then
                self.detailReplyBox:SetText(url)
            else
                self.detailReplyBox:SetText(cur .. " " .. url)
            end
        end
        self.detailReplyBox:SetFocus()
    end
end

function Lite:SendReplyFromCompose()
    if not self.selectedKey or not self.detailReplyBox then
        return
    end
    local actions = GB.Modules.Replies and GB.Modules.Replies.Actions
    if not actions or not actions.SendReply then
        return
    end
    local text = self.detailReplyBox:GetText() or ""
    if actions:SendReply(self.selectedKey, text) then
        self.detailReplyBox:SetText("")
        if GB.API then
            GB.API:Print(GB.L("REPLY_SEND_OK"), self.selectedKey)
        end
        self:RefreshDetail()
        self:RefreshList()
    end
end

function Lite:SetSelectedStatus(status)
    local store = GetStore()
    if not store or not self.selectedKey then
        return
    end
    local ok, err = store:SetStatus(self.selectedKey, status)
    if ok == false and err == "need_spec" then
        GB.API:Print(GB.L("TRIAL_NEED_SPEC"))
        return
    end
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
    local isSplit = active == "applications"
    self.splitView:SetShown(isSplit)
    self.fullView:SetShown(not isSplit)
end

function Lite:UpdateStatusBar()
    if not self.statusBeacon then
        return
    end
    local store = GetStore()
    local scheduler = GetScheduler()
    local config = GetCampaignConfig() or {}
    local beaconOn = config.enabled
    if beaconOn then
        self.statusBeacon:SetText("|cff45c4b0" .. GB.L("CAMPAIGNS_ON_SHORT") .. "|r")
    else
        self.statusBeacon:SetText("|cff7a7088" .. GB.L("CAMPAIGNS_OFF_SHORT") .. "|r")
    end
    local tab = self:GetActiveTab()
    local hintKey = TAB_HINT_KEYS[tab]
    if self.statusContext and hintKey then
        self.statusContext:SetText(GB.L(hintKey))
    end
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
    if widgets and self.tabButtons and self.tabButtons.applications then
        local apps = GB.Modules.Candidates and GB.Modules.Candidates.Applications
        local kpis = apps and apps.GetKPIs and apps:GetKPIs() or {}
        local badge = (kpis.toHandle or 0) > 0 and kpis.toHandle or nil
        widgets:SetTabBadge(self.tabButtons.applications, badge)
    end
end

function Lite:PersonHasUnreadMessages(key)
    local store = GetStore()
    if not store or not key then
        return false
    end
    for _, msg in ipairs(store:GetMessages()) do
        if msg.from == key and not msg.archived and not msg.read then
            return true
        end
    end
    return false
end

function Lite:CollectListItems()
    local apps = GB.Modules.Candidates and GB.Modules.Candidates.Applications
    local ownership = GB.Modules.Candidates and GB.Modules.Candidates.Ownership
    if not apps then
        return {}
    end
    local ui = GetUI()
    local raw = apps:GetItems({
        filter = ui.applicationFilter or "to_handle",
        search = ui.searchQuery,
        sort = ui.applicationSort or "priority",
    })
    local items = {}
    for _, entry in ipairs(raw) do
        local person = entry.person
        local sub = person.status or "new"
        local insightMod = GB.Modules.Candidates and GB.Modules.Candidates.PlayerInsight
        if insightMod then
            local insightLine = insightMod:FormatCompact(insightMod:Build(person))
            if insightLine ~= "" then
                sub = insightLine
            end
        end
        if ownership then
            local ownerShort = ownership:GetOwnerShort(person)
            if ownerShort then
                sub = sub .. " · " .. ownerShort
            else
                sub = sub .. " · " .. GB.L("OWNER_NONE_SHORT")
            end
        end
        items[#items + 1] = {
            key = entry.key,
            label = entry.key,
            sub = sub,
            unread = entry.unread,
            person = person,
        }
    end
    return items
end

function Lite:RefreshList()
    local widgets = W()
    local store = GetStore()
    if not widgets or not self.listContent or not store then
        return
    end
    self.listItems = self:CollectListItems()
    local count = #self.listItems
    local tab = self:GetActiveTab()
    local showEmpty = count == 0 and tab == "applications"
    if self.listEmptyPanel then
        self.listEmptyPanel:SetShown(showEmpty)
        if showEmpty and self.listEmptyText then
            self.listEmptyText:SetText(GB.L("APPLICATIONS_EMPTY"))
            if self.listEmptyHint then
                self.listEmptyHint:SetText(GB.L("APPLICATIONS_EMPTY_HINT"))
            end
            if self.listEmptyBtn1 then
                self.listEmptyBtn1:Hide()
            end
        end
    end
    if self.listEmpty then
        self.listEmpty:Hide()
    end

    local selected = self.selectedKey
    local rowGap = 2
    local y = 0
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
            local person = entry.person or store:GetPerson(entry.key)
            if person and person.status then
                row.badge:SetText(widgets:StatusBadgeText(person.status))
            else
                row.badge:SetText("")
            end
            local ambassador = GB.Modules.Candidates.Ambassador
            if ambassador and person and person.referredBy then
                local badge = ambassador:FormatBadge(person)
                if badge ~= "" then
                    row.subtitle:SetText((entry.sub or "") .. " " .. badge)
                end
            end
            widgets:SetListRowSelected(row, entry.key == selected)
            widgets:SetListRowUnread(row, entry.unread == true)
            local rowH = widgets:MeasureListRowHeight(row, LAYOUT.ROW_H)
            row:SetHeight(rowH)
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", 0, -y)
            row:Show()
            y = y + rowH + rowGap
        else
            row.itemKey = nil
            row.msgId = nil
            row:Hide()
        end
    end

    local contentH = math.max(y + 8, 40)
    self.listContent:SetHeight(contentH)
    if self.listScroll and self.listScroll.UpdateContentHeight then
        self.listScroll:UpdateContentHeight(contentH)
    end
end

function Lite:BuildDetailBody(person, messages)
    local parts = {}
    if messages and #messages > 0 then
        local sorted = {}
        for _, msg in ipairs(messages) do
            sorted[#sorted + 1] = msg
        end
        table.sort(sorted, function(a, b)
            return (a.at or 0) < (b.at or 0)
        end)
        for _, msg in ipairs(sorted) do
            local prefix = msg.outbound and GB.L("MSG_YOU_PREFIX") or GB.L("MSG_THEM_PREFIX")
            parts[#parts + 1] = string.format("%s [%s] %s", prefix, date("%H:%M", msg.at or 0), msg.body or "")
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
        if self.detailEmptyPanel then
            self.detailEmptyPanel:Show()
        end
        self.detailTitle:SetText("")
        self.detailStatus:SetText("")
        self.detailMeta:SetText("")
        if self.detailThreadLabel then
            self.detailThreadLabel:Hide()
        end
        if self.detailTagsBar then
            self.detailTagsBar:Hide()
        end
        if self.detailTrialBar then
            self.detailTrialBar:Hide()
        end
        if self.detailNotesBox then
            self.detailNotesBox:Hide()
        end
        if self.detailNotesLabel then
            self.detailNotesLabel:Hide()
        end
        if self.detailBottomDock then
            self.detailBottomDock:Hide()
        end
        if self.detailComposeTitle then
            self.detailComposeTitle:Hide()
        end
        if self.detailComposeRow then
            self.detailComposeRow:Hide()
        end
        if self.detailMsgScroll then
            self.detailMsgScroll:Hide()
        end
        self:ApplyDetailScrollLayout(0)
        self.detailBody:SetText("")
        self.actionBar:Hide()
        if self.actionBarRow2 then
            self.actionBarRow2:Hide()
        end
        return
    end

    if self.detailEmptyPanel then
        self.detailEmptyPanel:Hide()
    end
    if self.detailThreadLabel then
        self.detailThreadLabel:Show()
    end
    if self.detailMsgScroll then
        self.detailMsgScroll:Show()
    end

    if self.detailBottomDock then
        self.detailBottomDock:Show()
    end
    if self.detailComposeTitle then
        self.detailComposeTitle:Show()
    end
    if self.detailComposeRow then
        self.detailComposeRow:Show()
    end

    self.actionBar:Show()
    local onPipeline = true
    if self.actionBarRow2 then
        self.actionBarRow2:SetShown(onPipeline)
    end
    if self.btnContact then
        self.btnContact:SetShown(onPipeline)
    end
    if self.btnTrial then
        self.btnTrial:SetShown(onPipeline)
    end
    if self.btnPipeline then
        self.btnPipeline:Hide()
    end
    if self.btnRead then
        self.btnRead:Hide()
    end
    if self.btnReadPipeline then
        self.btnReadPipeline:SetShown(onPipeline)
    end
    if self.btnAccept then
        self.btnAccept:SetShown(onPipeline)
    end
    if self.btnClose then
        self.btnClose:SetShown(onPipeline)
    end

    local person = store:GetPerson(self.selectedKey)
    local messages = store:GetMessagesForPerson(self.selectedKey)

    if person and self.detailNotesBox then
        if not self.detailNotesBox:HasFocus() then
            self.detailNotesBox:SetText(person.notes or "")
        end
        self.detailNotesBox:Show()
        if self.detailNotesLabel then
            self.detailNotesLabel:Show()
        end
    end

    self.detailTitle:SetText(self.selectedKey)

    if widgets and person then
        local showStatus = person.status or "new"
        self.detailStatus:SetText(widgets:StatusBadgeText(showStatus))
    elseif person then
        self.detailStatus:SetText(person.status or "new")
    else
        self.detailStatus:SetText("")
    end

    if person then
        local meta = date("%Y-%m-%d %H:%M", person.lastSeen or time())
        if person.messageCount and person.messageCount > 0 then
            meta = meta .. string.format(" · %d msg", person.messageCount)
        end
        self.detailMeta:SetText(meta)
        local recruitment = GB.Modules.Candidates and GB.Modules.Candidates.Recruitment
        if recruitment and recruitment.FormatJourney then
            local journey = recruitment:FormatJourney(person)
            if journey ~= "" then
                self.detailMeta:SetText(meta .. "\n" .. journey)
            end
        end
    else
        self.detailMeta:SetText("")
    end

    local insightOffset = 0
    local ownerOffset = 0
    local fieldsOffset = 0
    local insightMod = GB.Modules.Candidates and GB.Modules.Candidates.PlayerInsight
    if person and insightMod then
        if self._insightFetchKey ~= self.selectedKey then
            self._insightFetchKey = self.selectedKey
            insightMod:FetchForPerson(person, {
                onRefresh = function()
                    Lite:RefreshDetail()
                end,
            })
        end
    elseif not person then
        self._insightFetchKey = nil
    end
    if person and insightMod and self.detailInsightBar then
        local insightH = insightMod:RenderCard(self.detailInsightBar, person, {
            innerW = (self.layout and self.layout.detailW or 300) - 28,
            onRefresh = function()
                Lite:RefreshDetail()
            end,
        })
        if insightH > 4 then
            self.detailInsightBar:SetHeight(insightH)
            self.detailInsightBar:Show()
            insightOffset = insightH + 8
            self.detailThreadLabel:ClearAllPoints()
            self.detailThreadLabel:SetPoint("TOPLEFT", 14, -58 - insightOffset)
        else
            self.detailInsightBar:Hide()
        end
    elseif self.detailInsightBar then
        self.detailInsightBar:Hide()
    end

    local ownerBar = GB.UI.OwnershipBar
    if ownerBar and self.detailOwnerBar then
        local ownerH = ownerBar:Render(self.detailOwnerBar, self.selectedKey, (self.layout and self.layout.detailW or 300) - 28, function()
            Lite:RefreshDetail()
            Lite:RefreshList()
        end)
        if ownerH > 0 then
            self.detailOwnerBar:SetHeight(ownerH)
            self.detailOwnerBar:ClearAllPoints()
            self.detailOwnerBar:SetPoint("TOPLEFT", 14, -52 - insightOffset)
            self.detailOwnerBar:Show()
            ownerOffset = ownerH + 6
        else
            ownerBar:Hide(self.detailOwnerBar)
        end
    end

    local fieldsUI = GB.UI.CandidateFields
    if fieldsUI and self.detailFieldsBar then
        local fieldsH = fieldsUI:Render(self.detailFieldsBar, self.selectedKey, (self.layout and self.layout.detailW or 300) - 28, function()
            Lite:RefreshDetail()
        end)
        if fieldsH > 0 then
            self.detailFieldsBar:SetHeight(fieldsH)
            self.detailFieldsBar:ClearAllPoints()
            self.detailFieldsBar:SetPoint("TOPLEFT", 14, -52 - insightOffset - ownerOffset)
            self.detailFieldsBar:Show()
            fieldsOffset = fieldsH + 6
        end
    end

    local ambassador = GB.Modules.Candidates.Ambassador
    if ambassador and person and person.referredBy then
        local badge = ambassador:FormatBadge(person)
        if badge ~= "" then
            self.detailMeta:SetText((self.detailMeta:GetText() or "") .. " · " .. badge)
        end
    end

    local tagsView = GB.UI.DetailTags
    if tagsView and self.detailTagsBar then
        local tagH = tagsView:Render(self.detailTagsBar, self.selectedKey, (self.layout and self.layout.detailW or 300) - 28, function()
            Lite:RefreshDetail()
        end)
        self.detailTagsBar:SetHeight(math.max(22, tagH))
        self.detailTagsBar:Show()
    end

    local trialOffset = 0
    local trialPanel = GB.UI.TrialPanel
    if trialPanel and self.detailTrialBar then
        local trialH = trialPanel:Render(self.detailTrialBar, self.selectedKey, function()
            Lite:RefreshDetail()
        end)
        if trialH > 0 then
            self.detailTrialBar:SetHeight(trialH)
            self.detailTrialBar:Show()
            trialOffset = trialH
        else
            self.detailTrialBar:Hide()
        end
    elseif self.detailTrialBar then
        self.detailTrialBar:Hide()
    end
    self:ApplyDetailScrollLayout(trialOffset, insightOffset, fieldsOffset, ownerOffset)

    local body = self:BuildDetailBody(person, messages)
    local threadView = GB.UI.DetailThread
    local detailW = (self.layout and self.layout.detailW or 300) - 32
    local textH
    if threadView and self.detailMsgContent then
        if self.detailBody then
            self.detailBody:Hide()
        end
        textH = threadView:Render(self.detailMsgContent, messages, detailW, {
            emptyText = person and person.lastMessage and person.lastMessage ~= "" and person.lastMessage or GB.L("DETAIL_THREAD_EMPTY"),
        })
    else
        if self.detailBody then
            self.detailBody:Show()
            self.detailBody:SetText(body ~= "" and body or GB.L("DETAIL_EMPTY"))
            textH = (self.detailBody:GetStringHeight() or 80) + 12
        else
            textH = 80
        end
    end
    if self.detailMsgScroll and self.detailMsgScroll.UpdateContentHeight then
        self.detailMsgScroll:UpdateContentHeight(textH)
    end
    if self.detailMsgScroll and self.detailMsgScroll.SetVerticalScroll then
        self.detailMsgScroll:SetVerticalScroll(0)
    end
end

function Lite:HideFullHosts()
    if self.campaignsHost then
        self.campaignsHost:Hide()
    end
    if self.rosterHost then
        self.rosterHost:Hide()
    end
    if self.overviewHost then
        self.overviewHost:Hide()
    end
    if self.settingsHost then
        self.settingsHost:Hide()
    end
    if self.syncSettingsHost then
        self.syncSettingsHost:Hide()
    end
    self.fullText:Hide()
end

function Lite:RenderOverview()
    local View = GB.UI.OverviewView
    if not View or not self.overviewHost then
        return
    end
    self:HideFullHosts()
    self.overviewHost:Show()
    local layout = self.layout or {}
    View:Render(self.overviewHost, {
        innerW = layout.innerW or 660,
        bodyH = layout.bodyH or 360,
        onNavigate = function(tabId, navOpts)
            Lite:SelectTab(tabId, navOpts)
        end,
    })
end

function Lite:RenderRoster()
    local View = GB.UI.RosterView
    if not View or not self.rosterHost then
        return
    end
    self:HideFullHosts()
    self.rosterHost:Show()
    local layout = self.layout or {}
    View:Render(self.rosterHost, {
        innerW = layout.innerW or 660,
        bodyH = layout.bodyH or 360,
        onRefresh = function()
            Lite:Refresh()
        end,
    })
end

function Lite:RenderCampaigns()
    local View = GB.UI.CampaignsView
    if not View or not self.campaignsHost then
        return
    end
    self:HideFullHosts()
    self.fullText:Hide()
    self.campaignsHost:Show()
    local layout = self.layout or {}
    View:Render(self.campaignsHost, {
        innerW = layout.innerW or 660,
        bodyH = layout.bodyH or 360,
        onRefresh = function()
            Lite:Refresh()
        end,
        canPostLive = function()
            return Lite:CanPostLive()
        end,
        onOpenSettings = function()
            Lite:SelectTab("settings")
        end,
    })
end

function Lite:RenderSettings()
    local widgets = W()
    if not widgets or not self.settingsHost then
        return
    end
    self:HideFullHosts()
    self.settingsHost:Show()

    local children = { self.settingsHost:GetChildren() }
    for _, child in ipairs(children) do
        child:Hide()
        child:SetParent(nil)
    end

    local layout = self.layout or {}
    local innerW = layout.innerW or 660
    local bodyH = layout.bodyH or 360
    local scroll = widgets:CreateScrollArea(self.settingsHost, innerW - 8, bodyH - 8)
    scroll:SetPoint("TOPLEFT", self.settingsHost, "TOPLEFT", 4, -4)
    local content = scroll.content
    content:SetWidth(innerW - 36)

    local y = -8
    local function placeFrame(frame, height)
        frame:ClearAllPoints()
        frame:SetPoint("TOPLEFT", 8, y)
        y = y - height - 12
    end

    local liteHost = CreateFrame("Frame", nil, content)
    liteHost:SetWidth(innerW - 40)
    local liteView = GB.UI.LiteSettingsView
    local liteH = 200
    if liteView then
        liteH = liteView:Render(liteHost, {
            innerW = innerW - 48,
            onRefreshChannels = function()
                Lite:Refresh()
            end,
            onRefresh = function()
                Lite:Refresh()
            end,
        }) or 200
    end
    liteHost:SetHeight(liteH)
    placeFrame(liteHost, liteH)

    local guildHost = CreateFrame("Frame", nil, content)
    guildHost:SetWidth(innerW - 40)
    local guildView = GB.UI.GuildStoreView
    local guildH = 120
    if guildView then
        guildH = guildView:Render(guildHost, {
            innerW = innerW - 48,
            onRefresh = function()
                Lite:Refresh()
            end,
        }) or 120
    end
    guildHost:SetHeight(guildH)
    placeFrame(guildHost, guildH)

    local repliesHost = CreateFrame("Frame", nil, content)
    repliesHost:SetWidth(innerW - 40)
    local repliesView = GB.UI.RepliesSettingsView
    local repliesH = 180
    if repliesView then
        repliesH = repliesView:Render(repliesHost, {
            innerW = innerW - 48,
        }) or 180
    end
    repliesHost:SetHeight(repliesH)
    placeFrame(repliesHost, repliesH)

    local gs = GB.Internal.GuildStore
    if gs and gs:IsOfficer() then
        local communityHost = CreateFrame("Frame", nil, content)
        communityHost:SetWidth(innerW - 40)
        local communityView = GB.UI.CommunitySettingsView
        local communityH = 200
        if communityView then
            communityH = communityView:Render(communityHost, {
                innerW = innerW - 48,
                onRefresh = function()
                    Lite:Refresh()
                end,
            }) or 200
        end
        communityHost:SetHeight(communityH)
        placeFrame(communityHost, communityH)
    end

    local syncHost = CreateFrame("Frame", nil, content)
    syncHost:SetWidth(innerW - 40)
    local syncView = GB.UI.SyncSettingsView
    local syncH = 160
    if syncView then
        syncH = syncView:Render(syncHost, {
            innerW = innerW - 48,
            onRefresh = function()
                Lite:Refresh()
            end,
        }) or 160
    end
    syncHost:SetHeight(math.max(160, syncH))
    placeFrame(syncHost, syncHost:GetHeight())

    local contentH = math.max(bodyH, math.abs(y) + 24)
    content:SetHeight(contentH)
    if scroll.UpdateContentHeight then
        scroll:UpdateContentHeight(contentH)
    end
end

function Lite:RefreshApplicationsList()
    self:RefreshList()
    local tb = GB.UI.ApplicationsToolbar
    if tb and tb.UpdateStates and self.applicationsToolbar then
        local fw = self.frame and self.frame:GetWidth() or 720
        tb:UpdateStates(self.applicationsToolbar, { innerW = fw - LAYOUT.PAD * 2 })
    end
    self:RefreshDetail()
end

function Lite:RefreshTriageList()
    self:RefreshApplicationsList()
end

function Lite:RefreshPipelineList()
    self:RefreshApplicationsList()
end

function Lite:Refresh()
    if not self.frame then
        return
    end
    self:ApplyLayout()
    self:UpdateTabs()
    self:UpdateStatusBar()
    if self:GetActiveTab() == "campaigns" then
        self:RenderCampaigns()
    elseif self:GetActiveTab() == "settings" then
        self:RenderSettings()
    else
        local onboarding = GB.UI.Onboarding
        if onboarding and onboarding.MarkCheck then
            onboarding:MarkCheck("inbox")
        end
        self:RefreshApplicationsList()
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
    if widgets and widgets.HideCompetitorDashboardFrames then
        widgets:HideCompetitorDashboardFrames("GuildBeaconDashboardLite")
    elseif widgets and widgets.HideAllDashboardFrames then
        widgets:HideAllDashboardFrames()
    end
    if widgets and widgets.ReleaseNamedDashboardFrame then
        widgets:ReleaseNamedDashboardFrame("GuildBeaconDashboard")
        widgets:ReleaseNamedDashboardFrame("GuildBeaconOfficerUI")
    end
    if not self:EnsureFrame() then
        return false
    end
    if tab then
        self:SelectTab(tab)
    else
        self.activeTab = NormalizeTab(GetUI().lastTab)
    end
    local left = self.frame:GetLeft()
    if not left or left < -1000 then
        self.frame:ClearAllPoints()
        self.frame:SetPoint("CENTER")
    end
    self.frame:Show()
    if self.frame.EnableKeyboard then
        self.frame:EnableKeyboard(true)
    end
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
    if widgets and widgets.ReleaseNamedDashboardFrame then
        widgets:ReleaseNamedDashboardFrame("GuildBeaconDashboardLite")
    elseif self.frame then
        self.frame:Hide()
    end
    self:ClearRefs()
end
