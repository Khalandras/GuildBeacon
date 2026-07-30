--- JSON import dialog (merge into local candidate store).

local GB = GuildBeacon
local ImportDialog = {}
GB.UI.ImportDialog = ImportDialog

local frame

local function GetStore()
    return GB.Modules.Candidates and GB.Modules.Candidates.Store
end

function ImportDialog:EnsureFrame()
    if frame then
        return frame
    end
    local widgets = GB.UI.Widgets
    if not widgets then
        return nil
    end

    local f = CreateFrame("Frame", "GuildBeaconImportDialog", UIParent)
    f:SetSize(440, 320)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    f:SetFrameLevel(200)
    f:EnableMouse(true)
    f:Hide()
    widgets:ApplyWindowChrome(f)
    widgets:ApplyModernSurface(f, "bgPrimary", true)

    local title = widgets:CreateGoldFontString(f, 14)
    title:SetPoint("TOPLEFT", 16, -14)
    title:SetText(GB.L("IMPORT_TITLE"))

    local hint = widgets:CreateMutedFontString(f)
    hint:SetPoint("TOPLEFT", 16, -36)
    hint:SetWidth(408)
    hint:SetJustifyH("LEFT")
    hint:SetText(GB.L("IMPORT_HINT"))

    local boxFrame = CreateFrame("Frame", nil, f)
    boxFrame:SetPoint("TOPLEFT", 12, -58)
    boxFrame:SetPoint("BOTTOMRIGHT", -12, 48)
    widgets:ApplyInsetBackdrop(boxFrame)

    local edit = CreateFrame("EditBox", nil, boxFrame)
    edit:SetPoint("TOPLEFT", 8, -8)
    edit:SetPoint("BOTTOMRIGHT", -8, 8)
    edit:SetAutoFocus(false)
    if edit.SetMultiLine then
        edit:SetMultiLine(true)
    end
    widgets:StyleEditBox(edit)

    local mergeBtn = widgets:CreateButton(f, 120, 26, GB.L("IMPORT_MERGE"), function()
        local text = strtrim(edit:GetText() or "")
        if text == "" then
            GB.API:Print(GB.L("IMPORT_EMPTY"))
            return
        end
        local ok, result
        local merger = GB.Modules.Sync and GB.Modules.Sync.Merger
        if C_EncodingUtil and C_EncodingUtil.DeserializeJSON and merger then
            local parseOk, payload = pcall(C_EncodingUtil.DeserializeJSON, text)
            if parseOk and type(payload) == "table" then
                ok, result = merger:Merge(payload)
            end
        end
        if not ok then
            local store = GetStore()
            if store then
                ok, result = store:ImportJSON(text)
            end
        end
        if ok then
            if type(result) == "number" then
                GB.API:Print(GB.L("IMPORT_DONE_SCHEMA"), result)
            elseif type(result) == "table" then
                GB.API:Print(GB.L("IMPORT_DONE"), result.people or 0, result.messages or 0)
            else
                GB.API:Print(GB.L("IMPORT_DONE_SIMPLE"))
            end
            edit:SetText("")
            f:Hide()
            local lite = GB.UI.DashboardLite
            local dash = GB.UI.Dashboard
            if lite and lite.frame and lite.frame:IsShown() then
                lite:Refresh()
            elseif dash and dash.frame and dash.frame:IsShown() then
                dash:Refresh()
            end
        else
            GB.API:Print(GB.L("IMPORT_FAIL"), tostring(result))
        end
    end, "primary")
    mergeBtn:SetPoint("BOTTOMRIGHT", -16, 12)

    local cancelBtn = widgets:CreateButton(f, 90, 26, GB.L("POPUP_CANCEL"), function()
        f:Hide()
    end, "ghost")
    cancelBtn:SetPoint("RIGHT", mergeBtn, "LEFT", -8, 0)

    f.edit = edit
    frame = f
    return f
end

function ImportDialog:Open()
    local f = self:EnsureFrame()
    if not f then
        return
    end
    f:Show()
    if f.Raise then
        f:Raise()
    end
    if f.edit then
        f.edit:SetFocus()
    end
end
