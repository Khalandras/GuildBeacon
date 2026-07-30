--- Compact KPI band for Candidatures tab.

local GB = GuildBeacon
local View = {}
GB.UI.ApplicationsView = View

local function W()
    return GB.UI and GB.UI.Widgets
end

local function GetUI()
    return GB.API:GetModuleConfig().ui
end

function View:GetKPIs()
    local apps = GB.Modules.Candidates and GB.Modules.Candidates.Applications
    if apps and apps.GetKPIs then
        return apps:GetKPIs()
    end
    return {}
end

function View:RenderKPIBand(parent, opts)
    local widgets = W()
    if not parent or not widgets then
        return 0
    end
    opts = opts or {}
    local innerW = opts.innerW or 400
    local onNavigate = opts.onNavigate
    local onRefresh = opts.onRefresh

    if not parent._gbKpiBand then
        parent._gbKpiBand = CreateFrame("Frame", nil, parent)
        parent._gbKpiBand.buttons = {}
    end
    local band = parent._gbKpiBand
    band:SetSize(innerW, 26)
    band:ClearAllPoints()
    band:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
    band:Show()

    for _, btn in ipairs(band.buttons) do
        btn:Hide()
    end

    local kpis = self:GetKPIs()
    local meta = GB.Modules.Sync and GB.Modules.Sync.KhalandrasMeta
    local exportDays = meta and meta:DaysSinceExport()
    local tiles = {
        { label = GB.L("KPI_TO_HANDLE"), value = kpis.toHandle or 0, filter = "to_handle" },
        { label = GB.L("KPI_MINE"), value = kpis.mine or 0, filter = "mine" },
        { label = GB.L("KPI_TRIAL"), value = kpis.trial or 0, filter = "active" },
        { label = GB.L("KPI_UNREAD"), value = kpis.unread or 0, filter = "to_handle" },
    }
    if (kpis.unassigned or 0) > 0 then
        tiles[#tiles + 1] = { label = GB.L("KPI_UNASSIGNED"), value = kpis.unassigned, filter = "to_handle" }
    end
    if exportDays then
        tiles[#tiles + 1] = {
            label = GB.L("KPI_EXPORT"),
            value = string.format(GB.L("KPI_EXPORT_DAYS"), exportDays),
            action = "settings",
        }
    end

    local x = 4
    for i, tile in ipairs(tiles) do
        local btn = band.buttons[i]
        if not btn then
            btn = widgets:CreateButton(band, 80, 22, "", function()
                if tile.action == "settings" and onNavigate then
                    onNavigate("settings")
                elseif tile.filter and onNavigate then
                    GetUI().applicationFilter = tile.filter
                    onNavigate("applications", { filter = tile.filter })
                elseif onRefresh then
                    onRefresh()
                end
            end, "ghost")
            band.buttons[i] = btn
        end
        local text
        if type(tile.value) == "string" then
            text = string.format("%s %s", tile.label, tile.value)
        else
            text = string.format("%s (%d)", tile.label, tile.value)
        end
        btn:SetText(text)
        btn:SetWidth(math.max(72, #text * 5 + 12))
        btn:ClearAllPoints()
        btn:SetPoint("TOPLEFT", x, -2)
        btn:Show()
        x = x + btn:GetWidth() + 4
    end

    return 26
end

function View:RenderOfficerLoad(parent, opts)
    local widgets = W()
    local ownership = GB.Modules.Candidates and GB.Modules.Candidates.Ownership
    if not parent or not widgets or not ownership then
        return 0
    end
    opts = opts or {}
    local loads = ownership:GetLoadByOwner()
    local parts = {}
    for owner, count in pairs(loads) do
        local short = owner:match("^([^%-]+)") or owner
        parts[#parts + 1] = string.format("%s:%d", short, count)
    end
    table.sort(parts)
    if #parts == 0 then
        return 0
    end
    if not parent._gbLoadText then
        parent._gbLoadText = widgets:CreateMutedFontString(parent)
    end
    local fs = parent._gbLoadText
    fs:SetPoint("TOPLEFT", 4, opts.y or -30)
    fs:SetWidth(opts.innerW or 400)
    fs:SetText(GB.L("KPI_OFFICER_LOAD") .. " " .. table.concat(parts, " · "))
    fs:Show()
    return 18
end
