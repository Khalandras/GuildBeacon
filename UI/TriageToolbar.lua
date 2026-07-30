--- Message list filters (unread, week, tagged).

local GB = GuildBeacon
local Toolbar = {}
GB.UI.TriageToolbar = Toolbar

local FILTERS = {
    { id = "all", labelKey = "TRIAGE_FILTER_ALL" },
    { id = "unread", labelKey = "TRIAGE_FILTER_UNREAD" },
    { id = "week", labelKey = "TRIAGE_FILTER_WEEK" },
    { id = "tagged", labelKey = "TRIAGE_FILTER_TAGGED" },
}

local function W()
    return GB.UI and GB.UI.Widgets
end

local function GetUI()
    return GB.API:GetModuleConfig().ui
end

function Toolbar:UpdateStates(parent)
    local refs = parent and parent._gbTriageToolbar
    if not refs then
        return
    end
    local current = GetUI().triageFilter or "all"
    for _, filter in ipairs(FILTERS) do
        local btn = refs.filterBtns and refs.filterBtns[filter.id]
        if btn then
            btn:SetAlpha(current == filter.id and 1 or 0.65)
        end
    end
end

function Toolbar:Ensure(parent, opts)
    local widgets = W()
    if not parent or not widgets then
        return
    end
    opts = opts or {}
    if parent._gbTriageToolbar then
        self:UpdateStates(parent)
        return
    end

    local innerW = opts.innerW or 400
    local onRefresh = opts.onRefresh
    local refs = { filterBtns = {} }

    local fx = 4
    for _, filter in ipairs(FILTERS) do
        local label = GB.L(filter.labelKey)
        local filterId = filter.id
        local btn = widgets:CreateButton(parent, math.max(68, #label * 5 + 14), 22, label, function()
            GetUI().triageFilter = filterId
            if onRefresh then
                onRefresh()
            end
        end)
        btn:SetPoint("TOPLEFT", fx, -4)
        refs.filterBtns[filterId] = btn
        fx = fx + btn:GetWidth() + 4
    end

    parent._gbTriageToolbar = refs
    self:UpdateStates(parent)
end

function Toolbar:MatchesFilter(entry, store)
    local filterId = GetUI().triageFilter or "all"
    if filterId == "all" then
        return true
    end
    if filterId == "unread" then
        return entry.unread == true
    end
    if filterId == "week" then
        local at = 0
        if entry.item and entry.item.at then
            at = entry.item.at
        elseif entry.item and entry.item.msg and entry.item.msg.at then
            at = entry.item.msg.at
        end
        return at > 0 and (time() - at) <= 7 * 86400
    end
    if filterId == "tagged" then
        local person = entry.person or (store and store:GetPerson(entry.key))
        if not person or not person.tags then
            return false
        end
        if #person.tags > 0 then
            return true
        end
        return false
    end
    return true
end
