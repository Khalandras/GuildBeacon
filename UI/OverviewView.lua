--- Overview / Synthèse KPI tiles.



local GB = GuildBeacon

local View = {}

GB.UI.OverviewView = View



local function W()

    return GB.UI and GB.UI.Widgets

end



local function ClearChildren(parent)

    local children = { parent:GetChildren() }

    for _, child in ipairs(children) do

        child:Hide()

        child:SetParent(nil)

    end

end



local function CollectKPIs()

    local kpis = {}

    local cand = GB.Modules.Candidates and GB.Modules.Candidates.Store

    if cand then

        local stats = cand:GetStats()

        kpis[#kpis + 1] = { label = GB.L("KPI_NEW"), value = tostring(stats.new or 0), tab = "triage" }

        kpis[#kpis + 1] = { label = GB.L("KPI_TRIAL"), value = tostring(stats.trial or 0), tab = "pipeline" }

        kpis[#kpis + 1] = { label = GB.L("KPI_ACCEPTED"), value = tostring(stats.accepted or 0), tab = "pipeline" }

        kpis[#kpis + 1] = { label = GB.L("KPI_UNREAD"), value = tostring(cand:GetUnreadCount() or 0), tab = "triage" }

        local recStats = cand.GetRecruitmentStats and cand:GetRecruitmentStats() or {}

        if (recStats.staleCount or 0) > 0 then

            kpis[#kpis + 1] = {

                label = GB.L("KPI_STALE"),

                value = tostring(recStats.staleCount),

                tab = "pipeline",

                statusFilter = "@stale",

            }

        end

    end

    local roster = GB.Modules.Roster and GB.Modules.Roster.Store

    if roster then

        kpis[#kpis + 1] = { label = GB.L("KPI_ROSTER"), value = tostring(#roster:ListByStatus()), tab = "roster" }

    end

    local sessions = GB.Modules.Sessions and GB.Modules.Sessions.Store

    if sessions then

        kpis[#kpis + 1] = { label = GB.L("KPI_SESSIONS"), value = tostring(sessions:CountActive()), tab = nil }

    end

    local campStore = GB.Modules.Campaigns and GB.Modules.Campaigns.Store

    if campStore then

        local global = campStore:GetGlobal()

        local active = 0

        if global and global.list then

            for _, c in ipairs(global.list) do

                if c.enabled then

                    active = active + 1

                end

            end

        end

        kpis[#kpis + 1] = { label = GB.L("KPI_CAMPAIGNS"), value = tostring(active), tab = "campaigns" }

    end

    local avail = GB.Modules.Roster and GB.Modules.Roster.Availability

    if avail then

        local c = avail:CountByStatus()

        kpis[#kpis + 1] = {

            label = GB.L("KPI_AVAIL"),

            value = string.format("%d/%d/%d", c.yes or 0, c.maybe or 0, c.no or 0),

            tab = nil,

        }

    end

    return kpis

end



function View:Render(parent, opts)

    local widgets = W()

    if not parent or not widgets then

        return

    end

    opts = opts or {}

    local innerW = opts.innerW or 660

    local bodyH = opts.bodyH or 360

    local onNavigate = opts.onNavigate



    ClearChildren(parent)



    local root = CreateFrame("Frame", nil, parent)

    root:SetSize(innerW, bodyH)

    root:SetPoint("TOPLEFT", 0, 0)



    local title = widgets:CreateGoldFontString(root, 14)

    title:SetPoint("TOPLEFT", 12, -10)

    title:SetText(GB.L("OVERVIEW_TITLE"))



    local hint = widgets:CreateMutedFontString(root)

    hint:SetPoint("TOPLEFT", 12, -32)

    hint:SetText(GB.L("OVERVIEW_HINT"))



    local colW = math.floor((innerW - 48) / 4)

    local rowH = 72

    local kpis = CollectKPIs()

    local col, row = 0, 0

    local startY = -52

    for _, kpi in ipairs(kpis) do

        local tile = CreateFrame("Button", nil, root)

        widgets:ApplyModernSurface(tile, "bgElevated", true)

        tile:SetSize(colW, rowH)

        tile:SetPoint("TOPLEFT", 12 + col * (colW + 8), startY - row * (rowH + 8))



        local lbl = widgets:CreateMutedFontString(tile)

        lbl:SetPoint("TOPLEFT", 10, -10)

        lbl:SetText(kpi.label)



        local val = widgets:CreateGoldFontString(tile, 18)

        val:SetPoint("TOPLEFT", 10, -28)

        val:SetText(kpi.value)



        if kpi.tab and onNavigate then

            tile:SetScript("OnClick", function()

                onNavigate(kpi.tab, { statusFilter = kpi.statusFilter })

            end)

        end



        col = col + 1

        if col >= 4 then

            col = 0

            row = row + 1

        end

    end



    local cand = GB.Modules.Candidates and GB.Modules.Candidates.Store

    local recStats = cand and cand.GetRecruitmentStats and cand:GetRecruitmentStats() or {}

    local recY = startY - (row + 1) * (rowH + 8) - 8

    local recTitle = widgets:CreateGoldFontString(root, 12)

    recTitle:SetPoint("TOPLEFT", 12, recY)

    recTitle:SetText(GB.L("RECRUIT_SECTION_TITLE"))

    recY = recY - 20



    local recLines = {

        string.format(GB.L("RECRUIT_ACCEPTED_MONTH"), recStats.acceptedMonth or 0),

        string.format(GB.L("RECRUIT_STALE"), recStats.staleCount or 0),

    }

    if recStats.medianDaysToAccept then

        recLines[#recLines + 1] = string.format(GB.L("RECRUIT_MEDIAN_DAYS"), recStats.medianDaysToAccept)

    end

    if recStats.conversionPct then

        recLines[#recLines + 1] = string.format(GB.L("RECRUIT_CONVERSION"), recStats.conversionPct)

    end



    if (recStats.staleCount or 0) > 0 and onNavigate then

        local staleBtn = widgets:CreateButton(root, innerW - 24, 24, table.concat(recLines, " · "), function()

            onNavigate("pipeline", { statusFilter = "@stale" })

        end, "ghost")

        staleBtn:SetPoint("TOPLEFT", 12, recY)

    else

        local recBody = widgets:CreateMutedFontString(root)

        recBody:SetPoint("TOPLEFT", 12, recY)

        recBody:SetWidth(innerW - 24)

        recBody:SetJustifyH("LEFT")

        recBody:SetText(table.concat(recLines, " · "))

    end



    local exportBtn = widgets:CreateButton(root, 120, 28, GB.L("SYNC_EXPORT_NOW"), function()

        if GB.UI.SyncSettingsView and GB.UI.SyncSettingsView.DoExport then

            GB.UI.SyncSettingsView.DoExport()

        end

    end, "primary")

    exportBtn:SetPoint("BOTTOMRIGHT", -12, 44)



    local briefBtn = widgets:CreateButton(root, 140, 28, GB.L("BRIEF_SHOW_NOW"), function()

        if GB.UI.BriefPopup and GB.UI.BriefPopup.Show then

            GB.UI.BriefPopup:Show()

        end

    end, "primary")

    briefBtn:SetPoint("BOTTOMRIGHT", -12, 12)



    local portalBtn = widgets:CreateButton(root, 140, 28, GB.L("PORTAL_OPEN_CMD"), function()

        if GB.UI.MemberPortal and GB.UI.MemberPortal.Open then

            GB.UI.MemberPortal:Open()

        end

    end)

    portalBtn:SetPoint("BOTTOMLEFT", 12, 12)

end


