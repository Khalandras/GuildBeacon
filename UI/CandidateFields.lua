--- CRM structured fields on candidate detail.

local GB = GuildBeacon
local FieldsUI = {}
GB.UI.CandidateFields = FieldsUI

local FIELD_SPECS = {
    { id = "specRole", labelKey = "FIELD_SPEC_ROLE", required = true },
    { id = "schedule", labelKey = "FIELD_SCHEDULE" },
    { id = "logsUrl", labelKey = "FIELD_LOGS" },
    { id = "prevGuild", labelKey = "FIELD_PREV_GUILD" },
    { id = "motivation", labelKey = "FIELD_MOTIVATION" },
    { id = "discord", labelKey = "FIELD_DISCORD" },
}

local function W()
    return GB.UI and GB.UI.Widgets
end

local function GetStore()
    return GB.Modules.Candidates and GB.Modules.Candidates.Store
end

function FieldsUI:Render(parent, personKey, width, onRefresh)
    local widgets = W()
    local store = GetStore()
    if not parent or not widgets or not store or not personKey then
        return 0
    end
    local person = store:GetPerson(personKey)
    if not person then
        return 0
    end

    if not parent._gbFields then
        parent._gbFields = { edits = {} }
    end
    local refs = parent._gbFields
    width = width or 280
    local y = -4

    for _, spec in ipairs(FIELD_SPECS) do
        local label = widgets:CreateMutedFontString(parent)
        label:SetPoint("TOPLEFT", 4, y)
        label:SetText(GB.L(spec.labelKey) .. (spec.required and " *" or ""))

        local edit = refs.edits[spec.id]
        if not edit then
            edit = widgets:CreateInputBox(parent, width - 12, 22, "")
            refs.edits[spec.id] = edit
            edit:SetScript("OnEditFocusLost", function(self)
                local val = self:GetText() or ""
                if store:SetField(personKey, spec.id, val) and onRefresh then
                    onRefresh()
                end
            end)
        end
        local fieldsMod = GB.Modules.Candidates and GB.Modules.Candidates.Fields
        local val = fieldsMod and fieldsMod:Get(person, spec.id) or ""
        if not edit:HasFocus() then
            edit:SetText(val)
        end
        edit:SetPoint("TOPLEFT", 4, y - 16)
        edit:SetWidth(width - 12)
        edit:Show()
        label:Show()
        y = y - 42
    end

    return math.abs(y) + 4
end

function FieldsUI:Hide(parent)
    if not parent or not parent._gbFields then
        return
    end
    for _, edit in pairs(parent._gbFields.edits or {}) do
        edit:Hide()
    end
end
