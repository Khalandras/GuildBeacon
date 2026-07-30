--- Roster tab — filter toolbar, member list, attendance heatmap (MVP).

local GB = GuildBeacon
local View = {}
GB.UI.RosterView = View

local LIST_RATIO = 0.38
local ROW_H = 36
local ROW_POOL = 40
local HEATMAP_DAYS = 7

local FILTERS = { "all", "core", "bench", "trial" }
local FILTER_LABEL_KEYS = {
    all = "ROSTER_FILTER_ALL",
    core = "ROSTER_FILTER_CORE",
    bench = "ROSTER_FILTER_BENCH",
    trial = "ROSTER_FILTER_TRIAL",
}

local function W()
    return GB.UI and GB.UI.Widgets
end

local function GetStore()
    return GB.Modules.Roster and GB.Modules.Roster.Store
end

local function GetUI()
    return GB.API:GetModuleConfig().ui
end

local function ClearChildren(parent)
    if not parent then
        return
    end
    local children = { parent:GetChildren() }
    for _, child in ipairs(children) do
        child:Hide()
        child:SetParent(nil)
    end
end

local function StatusLabel(status)
    local key = "ROSTER_STATUS_" .. string.upper(status or "core")
    local text = GB.L(key)
    if text == key then
        return status or "core"
    end
    return text
end

function View:Render(parent, opts)
    local widgets = W()
    local store = GetStore()
    if not parent or not widgets or not store then
        return
    end
    opts = opts or {}
    local innerW = opts.innerW or 660
    local bodyH = opts.bodyH or 360
    local onRefresh = opts.onRefresh

    ClearChildren(parent)

    local ui = GetUI()
    ui.rosterFilter = ui.rosterFilter or "all"
    ui.rosterSelectedKey = ui.rosterSelectedKey

    local root = CreateFrame("Frame", nil, parent)
    root:SetSize(innerW, bodyH)
    root:SetPoint("TOPLEFT", 0, 0)

    local toolbar = CreateFrame("Frame", nil, root)
    toolbar:SetPoint("TOPLEFT", 8, -4)
    toolbar:SetSize(innerW - 16, 32)

    local filterX = 0
    for _, filterId in ipairs(FILTERS) do
        local btn = widgets:CreateTabButton(toolbar, GB.L(FILTER_LABEL_KEYS[filterId]), function()
            ui.rosterFilter = filterId
            if onRefresh then
                onRefresh()
            end
        end)
        btn:SetSize(72, 26)
        btn:ClearAllPoints()
        btn:SetPoint("LEFT", filterX, 0)
        widgets:SetTabSelected(btn, ui.rosterFilter == filterId)
        filterX = filterX + 76
    end

    local importBtn = widgets:CreateButton(toolbar, 140, 26, GB.L("ROSTER_IMPORT_GUILD"), function()
        local added = store:ImportFromGuild()
        GB.API:Print(GB.L("ROSTER_IMPORT_DONE"), added or 0)
        if onRefresh then
            onRefresh()
        end
    end)
    importBtn:SetSize(140, 26)
    importBtn:ClearAllPoints()
    importBtn:SetPoint("RIGHT", 0, 0)

    local listW = math.floor((innerW - 20) * LIST_RATIO)
    local detailW = innerW - listW - 28
    local paneH = bodyH - 44

    local listPane = CreateFrame("Frame", nil, root)
    widgets:ApplyModernSurface(listPane, "bgElevated", true)
    listPane:SetSize(listW, paneH)
    listPane:SetPoint("TOPLEFT", 8, -40)

    local listScroll = widgets:CreateScrollArea(listPane, listW - 8, paneH - 8)
    listScroll:SetPoint("TOPLEFT", 4, -4)
    local listContent = listScroll.content

    local divider = widgets:CreateDivider(root, paneH, true)
    divider:SetPoint("TOPLEFT", listPane, "TOPRIGHT", 6, 0)

    local detailPane = CreateFrame("Frame", nil, root)
    widgets:ApplyModernSurface(detailPane, "bgElevated", true)
    detailPane:SetSize(detailW, paneH)
    detailPane:SetPoint("TOPLEFT", divider, "TOPRIGHT", 6, 0)

    local members = store:ListByStatus(ui.rosterFilter == "all" and nil or ui.rosterFilter)
    if #members == 0 then
        local empty = widgets:CreateBodyFontString(listContent)
        empty:SetPoint("TOP", 0, -24)
        empty:SetWidth(listW - 24)
        empty:SetJustifyH("CENTER")
        empty:SetTextColor(0.42, 0.38, 0.47)
        empty:SetText(GB.L("ROSTER_EMPTY"))
    end

    local y = 0
    for i = 1, math.min(#members, ROW_POOL) do
        local member = members[i]
        local key = member.key or "?"
        local row = widgets:CreateListRow(listContent, listW - 16, ROW_H)
        row:SetPoint("TOPLEFT", 0, -y)
        row.itemKey = key
        local title = row.title or row.nameLabel
        if title then
            title:SetText(key)
        end
        local sub = row.subtitle or row.metaLabel
        if sub then
            local insightMod = GB.Modules.Candidates and GB.Modules.Candidates.PlayerInsight
            local candStore = GB.Modules.Candidates and GB.Modules.Candidates.Store
            local person = member.candidateKey and candStore and candStore:GetPerson(member.candidateKey)
            if not person and candStore then
                person = candStore:GetPerson(key)
            end
            local insight = insightMod and insightMod:Build(person or { key = key, rio = member.rio, gear = member.gear }, member)
            local insightLine = insightMod and insightMod:FormatCompact(insight, 48) or ""
            if insightLine ~= "" then
                sub:SetText(insightLine)
            else
                sub:SetText(string.format("%s · %s", member.role or "?", StatusLabel(member.status)))
            end
        end
        row:SetScript("OnClick", function()
            ui.rosterSelectedKey = key
            if onRefresh then
                onRefresh()
            end
        end)
        if ui.rosterSelectedKey == key then
            widgets:SetListRowSelected(row, true)
        else
            widgets:SetListRowSelected(row, false)
        end
        y = y + ROW_H + 2
    end
    listContent:SetHeight(math.max(paneH, y + 8))

    local selectedKey = ui.rosterSelectedKey
    local member = selectedKey and store:GetMember(selectedKey)
    if not member and members[1] then
        selectedKey = members[1].key
        ui.rosterSelectedKey = selectedKey
        member = members[1]
    end

    if not member then
        local hint = widgets:CreateBodyFontString(detailPane)
        hint:SetPoint("CENTER")
        hint:SetWidth(detailW - 24)
        hint:SetJustifyH("CENTER")
        hint:SetTextColor(0.42, 0.38, 0.47)
        hint:SetText(GB.L("ROSTER_SELECT_HINT"))
        return
    end

    local nameFs = widgets:CreateGoldFontString(detailPane, 14)
    nameFs:SetPoint("TOPLEFT", 12, -12)
    nameFs:SetText(member.key)

    local roleFs = widgets:CreateMutedFontString(detailPane)
    roleFs:SetPoint("TOPLEFT", 12, -34)
    roleFs:SetText(string.format("%s: %s", GB.L("ROSTER_ROLE"), member.role or GB.L("ROSTER_UNKNOWN")))

    local statusFs = widgets:CreateMutedFontString(detailPane)
    statusFs:SetPoint("TOPLEFT", 12, -50)
    statusFs:SetText(string.format("%s: %s", GB.L("ROSTER_STATUS_LABEL"), StatusLabel(member.status)))

    local candStore = GB.Modules.Candidates and GB.Modules.Candidates.Store
    local person = (member.candidateKey and candStore and candStore:GetPerson(member.candidateKey))
        or (candStore and candStore:GetPerson(member.key))
    local insightMod = GB.Modules.Candidates and GB.Modules.Candidates.PlayerInsight
    local insightHost = CreateFrame("Frame", nil, detailPane)
    insightHost:SetPoint("TOPLEFT", 12, -68)
    insightHost:SetSize(detailW - 24, 80)
    local insightH = 0
    if insightMod then
        if not person and candStore then
            person = { key = member.key, name = member.key, rio = member.rio, gear = member.gear }
        end
        insightH = insightMod:RenderCard(insightHost, person, {
            innerW = detailW - 36,
            member = member,
            onRefresh = onRefresh,
        }) or 0
    end
    insightHost:SetHeight(math.max(1, insightH))

    local heatY = -72 - math.max(0, insightH)
    local heatTitle = widgets:CreateGoldFontString(detailPane, 11)
    heatTitle:SetPoint("TOPLEFT", 12, heatY)
    heatTitle:SetText(GB.L("ROSTER_HEATMAP_TITLE"))

    local hx = 12
    for day = 1, HEATMAP_DAYS do
        local cell = CreateFrame("Button", nil, detailPane)
        cell:SetSize(22, 22)
        cell:SetPoint("TOPLEFT", hx, heatY - 20)
        local r, g, b = store:GetAttendanceColor(member, day)
        widgets:ApplyModernSurface(cell, "bgPrimary", false)
        local tex = cell:CreateTexture(nil, "BACKGROUND")
        tex:SetAllPoints()
        tex:SetColorTexture(r, g, b, 0.85)
        cell:SetScript("OnClick", function()
            store:ToggleAttendance(member.key, day)
            if onRefresh then
                onRefresh()
            end
        end)
        cell:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(string.format(GB.L("ROSTER_HEATMAP_DAY"), day))
            GameTooltip:Show()
        end)
        cell:SetScript("OnLeave", function()
            GameTooltip:Hide()
        end)
        hx = hx + 26
    end

    local legend = widgets:CreateMutedFontString(detailPane)
    legend:SetPoint("TOPLEFT", 12, heatY - 48)
    legend:SetText(GB.L("ROSTER_HEATMAP_HINT"))

    local absenceCb = widgets:CreateCheckbox(detailPane, GB.L("ROSTER_LONG_ABSENCE"), member.longAbsence == true, function(checked)
        store:SetLongAbsence(member.key, checked, member.absenceNote or "")
        if onRefresh then
            onRefresh()
        end
    end)
    absenceCb:SetPoint("TOPLEFT", 12, heatY - 68)

    local absenceNoteBox = widgets:CreateEditBox(detailPane, detailW - 36, 22)
    absenceNoteBox:SetPoint("TOPLEFT", 12, heatY - 92)
    absenceNoteBox:SetText(member.absenceNote or "")
    absenceNoteBox:SetScript("OnEnterPressed", function(self)
        store:SetLongAbsence(member.key, member.longAbsence == true, self:GetText() or "")
        self:ClearFocus()
    end)
    absenceNoteBox:SetScript("OnEditFocusLost", function(self)
        store:SetLongAbsence(member.key, member.longAbsence == true, self:GetText() or "")
    end)

    local lootTitle = widgets:CreateGoldFontString(detailPane, 10)
    lootTitle:SetPoint("TOPLEFT", 12, heatY - 118)
    lootTitle:SetText(GB.L("ROSTER_LOOT_INTENT"))

    local lootIntents = { "bis", "tier", "os", "none" }
    local lootLabels = {
        bis = "ROSTER_LOOT_BIS",
        tier = "ROSTER_LOOT_TIER",
        os = "ROSTER_LOOT_OS",
        none = "ROSTER_LOOT_NONE",
    }
    local lootX = 12
    for _, intent in ipairs(lootIntents) do
        local btn = widgets:CreateButton(detailPane, 56, 22, GB.L(lootLabels[intent]), function()
            store:SetLootIntent(member.key, intent)
            if onRefresh then
                onRefresh()
            end
        end, (member.lootIntent or "none") == intent and "primary" or "ghost")
        btn:SetSize(56, 22)
        btn:SetPoint("TOPLEFT", lootX, heatY - 136)
        lootX = lootX + 60
    end

    local btnY = heatY - 168
    local statuses = { "core", "bench", "trial" }
    for _, st in ipairs(statuses) do
        local btn = widgets:CreateButton(detailPane, 80, 24, StatusLabel(st), function()
            store:SetMemberStatus(member.key, st)
            if onRefresh then
                onRefresh()
            end
        end)
        btn:SetSize(80, 24)
        btn:SetPoint("TOPLEFT", 12, btnY)
        btnY = btnY - 28
    end

    local removeBtn = widgets:CreateButton(detailPane, 100, 24, GB.L("ROSTER_REMOVE"), function()
        store:RemoveMember(member.key)
        ui.rosterSelectedKey = nil
        if onRefresh then
            onRefresh()
        end
    end)
    removeBtn:SetSize(100, 24)
    removeBtn:SetPoint("BOTTOMLEFT", 12, 12)
end
