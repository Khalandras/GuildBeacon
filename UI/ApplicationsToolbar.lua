--- Unified CRM filter toolbar for Candidatures tab.

local GB = GuildBeacon
local Toolbar = {}
GB.UI.ApplicationsToolbar = Toolbar

local FILTERS = {
    { id = "to_handle", labelKey = "FILTER_TO_HANDLE" },
    { id = "active", labelKey = "FILTER_ACTIVE" },
    { id = "closed", labelKey = "FILTER_CLOSED" },
    { id = "mine", labelKey = "FILTER_MINE" },
    { id = "all", labelKey = "FILTER_ALL" },
}

local SORT_IDS = { "priority", "recent", "rio", "status", "owner" }

local function W()
    return GB.UI and GB.UI.Widgets
end

local function GetUI()
    return GB.API:GetModuleConfig().ui
end

function Toolbar:UpdateStates(parent, opts)
    local refs = parent and parent._gbAppToolbar
    if not refs then
        return
    end
    local ui = GetUI()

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
            btn:SetAlpha((ui.applicationSort or "priority") == sortId and 1 or 0.65)
        end
    end

    for _, filter in ipairs(FILTERS) do
        local btn = refs.filterBtns and refs.filterBtns[filter.id]
        if btn then
            btn:SetAlpha((ui.applicationFilter or "to_handle") == filter.id and 1 or 0.65)
        end
    end
end

function Toolbar:Ensure(parent, opts)
    local widgets = W()
    if not parent or not widgets then
        return
    end
    opts = opts or {}
    if parent._gbAppToolbar then
        self:UpdateStates(parent, opts)
        return
    end

    local innerW = opts.innerW or 400
    local onRefresh = opts.onRefresh
    local onCreate = opts.onCreate
    local ui = GetUI()
    local refs = { sortBtns = {}, filterBtns = {} }

    local y = -4
    local fx = 4
    for _, filter in ipairs(FILTERS) do
        local label = GB.L(filter.labelKey)
        local filterId = filter.id
        local btn = widgets:CreateButton(parent, math.max(68, #label * 5 + 14), 20, label, function()
            ui.applicationFilter = filterId
            if onRefresh then
                onRefresh()
            end
        end)
        btn:SetPoint("TOPLEFT", fx, y)
        refs.filterBtns[filterId] = btn
        fx = fx + btn:GetWidth() + 4
    end

    if onCreate then
        local createBtn = widgets:CreateButton(parent, 88, 20, GB.L("CREATE_CANDIDATE"), function()
            onCreate()
        end, "primary")
        createBtn:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -4, y)
        refs.createBtn = createBtn
    end

    y = y - 26
    local search = widgets:CreateSearchBox(parent, math.min(160, innerW * 0.35), GB.L("SEARCH_PLACEHOLDER"), function(text)
        ui.searchQuery = text
        if onRefresh then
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
        local sortKey = "SORT_" .. string.upper(sortId)
        local label = GB.L(sortKey)
        if label == sortKey then
            label = sortId
        end
        local btn = widgets:CreateButton(parent, 58, 22, label, function()
            ui.applicationSort = sortId
            if onRefresh then
                onRefresh()
            end
        end)
        btn:SetPoint("TOPLEFT", sx, y)
        refs.sortBtns[sortId] = btn
        sx = sx + 62
    end

    parent._gbAppToolbar = refs
    self:UpdateStates(parent, opts)
end
