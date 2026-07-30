--- Membre+ delegates — officer UI (assign + suggestions).

local GB = GuildBeacon
local View = {}
GB.UI.CampaignHelpersView = View

local SCOPE_KEYS = {
    { field = "guild", labelKey = "HELPER_SCOPE_RECRUIT" },
    { field = "raid_night", labelKey = "HELPER_SCOPE_RAID" },
    { field = "spotlight", labelKey = "HELPER_SCOPE_OTHER" },
}

local function W()
    return GB.UI and GB.UI.Widgets
end

local function Access()
    return GB.Modules.Campaigns and GB.Modules.Campaigns.CampaignAccess
end

local function RenderScopeRow(parent, y, innerW, entry, onChange)
    local widgets = W()
    local acc = Access()
    if not widgets or not entry then
        return y
    end
    entry.scopes = entry.scopes or {}
    local x = 0
    for _, spec in ipairs(SCOPE_KEYS) do
        local checked = entry.scopes[spec.field] == true
        local cb = widgets:CreateCheckbox(parent, GB.L(spec.labelKey), checked, function(c)
            entry.scopes[spec.field] = c
            if acc and acc.TouchShared then
                acc:TouchShared()
            end
            if onChange then
                onChange()
            end
        end, 100)
        cb:SetPoint("TOPLEFT", x, y)
        x = x + 108
    end
    return y - 24
end

function View:Render(parent, opts)
    opts = opts or {}
    local widgets = W()
    local acc = Access()
    local campaigns = opts.campaigns
    if not parent or not widgets or not campaigns or not acc then
        return 0
    end

    campaigns.helpers = campaigns.helpers or {}
    if campaigns.helpersEnabled == nil then
        campaigns.helpersEnabled = true
    end

    local innerW = opts.innerW or 560
    local y = 0

    local title = widgets:CreateGoldFontString(parent, 11)
    title:SetPoint("TOPLEFT", 0, y)
    title:SetText(GB.L("HELPER_SETTINGS_TITLE"))
    y = y - 18

    local hint = widgets:CreateMutedFontString(parent)
    hint:SetPoint("TOPLEFT", 0, y)
    hint:SetWidth(innerW)
    hint:SetJustifyH("LEFT")
    hint:SetText(GB.L("HELPER_SETTINGS_HINT"))
    y = y - (hint:GetStringHeight() or 28) - 6

    local cbEnable = widgets:CreateCheckbox(parent, GB.L("HELPER_SETTINGS_ENABLE"), campaigns.helpersEnabled ~= false, function(c)
        campaigns.helpersEnabled = c
        acc:TouchShared()
    end, innerW - 16)
    cbEnable:SetPoint("TOPLEFT", 0, y)
    y = y - 26

    local addLabel = widgets:CreateMutedFontString(parent)
    addLabel:SetPoint("TOPLEFT", 0, y)
    addLabel:SetText(GB.L("HELPER_ADD_LABEL"))
    y = y - 16

    local addRow = CreateFrame("Frame", nil, parent)
    addRow:SetSize(innerW, 24)
    addRow:SetPoint("TOPLEFT", 0, y)
    local addBox = widgets:CreateEditBox(addRow, innerW - 100, 22)
    addBox:SetPoint("LEFT", 0, 0)
    addBox:SetText("")
    local addBtn = widgets:CreateButton(addRow, 88, 22, GB.L("HELPER_ADD_BTN"), function()
        local key = acc:NormalizeKey(addBox:GetText())
        if key and acc:AddHelper(key, { guild = true }, campaigns) then
            addBox:SetText("")
            GB.API:Print(GB.L("HELPER_ADDED"), key)
            if opts.onRefresh then
                opts.onRefresh()
            end
        end
    end, "ghost")
    addBtn:SetPoint("RIGHT", 0, 0)
    y = y - 30

    local suggestions = acc:GetSuggestions(campaigns)
    if #suggestions > 0 then
        local sugTitle = widgets:CreateGoldFontString(parent, 10)
        sugTitle:SetPoint("TOPLEFT", 0, y)
        sugTitle:SetText(GB.L("HELPER_SUGGESTIONS_TITLE"))
        y = y - 16

        local sugHint = widgets:CreateMutedFontString(parent)
        sugHint:SetPoint("TOPLEFT", 0, y)
        sugHint:SetWidth(innerW)
        sugHint:SetJustifyH("LEFT")
        sugHint:SetText(GB.L("HELPER_SUGGESTIONS_HINT"))
        y = y - (sugHint:GetStringHeight() or 14) - 4

        local shown = 0
        for _, sug in ipairs(suggestions) do
            if shown >= 5 then
                break
            end
            shown = shown + 1
            local row = CreateFrame("Frame", nil, parent)
            row:SetSize(innerW, 22)
            row:SetPoint("TOPLEFT", 0, y)
            local nameFs = widgets:CreateBodyFontString(row)
            nameFs:SetPoint("LEFT", 0, 0)
            nameFs:SetWidth(innerW - 100)
            nameFs:SetJustifyH("LEFT")
            nameFs:SetText(string.format("%s — %s", sug.key, GB.L(sug.reasonKey)))
            local sugBtn = widgets:CreateButton(row, 88, 20, GB.L("HELPER_SUGGEST_ADD"), function()
                if acc:AddHelper(sug.key, sug.scopes, campaigns) then
                    GB.API:Print(GB.L("HELPER_ADDED"), sug.key)
                    if opts.onRefresh then
                        opts.onRefresh()
                    end
                end
            end, "primary")
            sugBtn:SetPoint("RIGHT", 0, 0)
            y = y - 24
        end
        y = y - 4
    end

    local listTitle = widgets:CreateGoldFontString(parent, 10)
    listTitle:SetPoint("TOPLEFT", 0, y)
    listTitle:SetText(GB.L("HELPER_LIST_TITLE"))
    y = y - 16

    local keys = {}
    for key in pairs(campaigns.helpers) do
        keys[#keys + 1] = key
    end
    table.sort(keys)

    if #keys == 0 then
        local emptyFs = widgets:CreateMutedFontString(parent)
        emptyFs:SetPoint("TOPLEFT", 0, y)
        emptyFs:SetWidth(innerW)
        emptyFs:SetJustifyH("LEFT")
        emptyFs:SetText(GB.L("HELPER_LIST_EMPTY"))
        y = y - 20
    else
        for _, key in ipairs(keys) do
            local entry = campaigns.helpers[key]
            local nameFs = widgets:CreateGoldFontString(parent, 10)
            nameFs:SetPoint("TOPLEFT", 0, y)
            nameFs:SetText(key)
            y = y - 16
            y = RenderScopeRow(parent, y, innerW, entry, opts.onRefresh)
            local delBtn = widgets:CreateButton(parent, 88, 20, GB.L("HELPER_REMOVE_BTN"), function()
                if acc:RemoveHelper(key, campaigns) then
                    if opts.onRefresh then
                        opts.onRefresh()
                    end
                end
            end, "ghost")
            delBtn:SetPoint("TOPLEFT", 0, y)
            y = y - 28
        end
    end

    return math.abs(y) + 8
end
