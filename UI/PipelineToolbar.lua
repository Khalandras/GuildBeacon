--- Shared pipeline filter toolbar (persistent widgets — safe while typing in search).

local GB = GuildBeacon
local Toolbar = {}
GB.UI.PipelineToolbar = Toolbar

local PRESET_FILTERS = {
    { id = "", labelKey = "FILTER_ACTIVE" },
    { id = "@accepted_recent", labelKey = "FILTER_ACCEPTED_RECENT" },
    { id = "@stale", labelKey = "FILTER_STALE" },
    { id = "@trial_active", labelKey = "FILTER_TRIAL_ACTIVE" },
    { id = "@archived", labelKey = "FILTER_ARCHIVED" },
}

local SORT_IDS = { "recent", "rio", "status" }

local function W()
    return GB.UI and GB.UI.Widgets
end

local function GetUI()
    return GB.API:GetModuleConfig().ui
end

local function FilterActive(ui, filterId)
    local current = ui.statusFilter or ""
    if filterId == "" then
        return current == ""
    end
    return current == filterId
end

function Toolbar:UpdateStates(parent, opts)
    local refs = parent and parent._gbPipeToolbar
    if not refs then
        return
    end
    local ui = GetUI()
    opts = opts or {}

    if refs.search and not refs.search:HasFocus() then
        local q = ui.searchQuery or ""
        if (refs.search:GetText() or "") ~= q then
            refs.search:SetText(q)
        end
        if refs.search.placeholder then
            if q ~= "" then
                refs.search.placeholder:Hide()
            elseif not refs.search:HasFocus() then
                refs.search.placeholder:Show()
            end
        end
    end

    for _, sortId in ipairs(SORT_IDS) do
        local btn = refs.sortBtns and refs.sortBtns[sortId]
        if btn then
            btn:SetAlpha((ui.sortBy or "recent") == sortId and 1 or 0.65)
        end
    end

    for _, filter in ipairs(PRESET_FILTERS) do
        local btn = refs.filterBtns and refs.filterBtns[filter.id]
        if btn then
            btn:SetAlpha(FilterActive(ui, filter.id) and 1 or 0.65)
        end
    end
end

function Toolbar:Ensure(parent, opts)
    local widgets = W()
    if not parent or not widgets then
        return
    end
    opts = opts or {}
    if parent._gbPipeToolbar then
        self:UpdateStates(parent, opts)
        return
    end

    local innerW = opts.innerW or 400
    local onSearch = opts.onSearch
    local onRefresh = opts.onRefresh
    local ui = GetUI()
    local refs = { sortBtns = {}, filterBtns = {} }

    local y = -4
    local search = widgets:CreateSearchBox(parent, math.min(160, innerW * 0.35), GB.L("SEARCH_PLACEHOLDER"), function(text)
        ui.searchQuery = text
        if onSearch then
            onSearch()
        elseif onRefresh then
            onRefresh()
        end
    end)
    search:SetPoint("TOPLEFT", 4, y)
    if search.SetText and ui.searchQuery and ui.searchQuery ~= "" then
        search:SetText(ui.searchQuery)
        if search.placeholder then
            search.placeholder:Hide()
        end
    end
    refs.search = search

    local sx = 170
    for _, sortId in ipairs(SORT_IDS) do
        local btn = widgets:CreateButton(parent, 58, 22, GB.L("SORT_" .. string.upper(sortId)), function()
            ui.sortBy = sortId
            if onRefresh then
                onRefresh()
            end
        end)
        btn:SetPoint("TOPLEFT", sx, y)
        refs.sortBtns[sortId] = btn
        sx = sx + 62
    end
    y = y - 28

    local fx = 4
    for _, filter in ipairs(PRESET_FILTERS) do
        local label = GB.L(filter.labelKey)
        local filterId = filter.id
        local btn = widgets:CreateButton(parent, math.max(72, #label * 5 + 16), 20, label, function()
            local current = ui.statusFilter or ""
            ui.statusFilter = (current == filterId) and "" or filterId
            if onRefresh then
                onRefresh()
            end
        end)
        btn:SetPoint("TOPLEFT", fx, y)
        refs.filterBtns[filterId] = btn
        fx = fx + btn:GetWidth() + 4
    end

    parent._gbPipeToolbar = refs
    self:UpdateStates(parent, opts)
end

--- @deprecated Use Ensure — kept for older call sites.
function Toolbar:Render(parent, opts)
    self:Ensure(parent, opts)
end
