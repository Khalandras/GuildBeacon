--- Pre-export handoff checklist dialog.

local GB = GuildBeacon
local Dialog = {}
GB.UI.ExportHandoffDialog = Dialog

local frame

local function W()
    return GB.UI and GB.UI.Widgets
end

function Dialog:Hide()
    if frame then
        frame:Hide()
    end
end

function Dialog:Show(onProceed)
    local widgets = W()
    local handoff = GB.Modules.Sync and GB.Modules.Sync.Handoff
    if not widgets or not handoff then
        if onProceed then
            onProceed()
        end
        return
    end
    local warnings = handoff:GetPreExportChecks()
    if #warnings == 0 then
        if onProceed then
            onProceed()
        end
        return
    end

    if not frame then
        frame = CreateFrame("Frame", "GuildBeaconExportHandoff", UIParent, "BackdropTemplate")
        frame:SetSize(360, 200)
        frame:SetPoint("CENTER")
        frame:SetFrameStrata("DIALOG")
        widgets:ApplyModernSurface(frame, "bgPrimary", true)
        widgets:EnableDrag(frame, frame)

        frame.title = widgets:CreateGoldFontString(frame, 13)
        frame.title:SetPoint("TOP", 0, -12)

        frame.body = widgets:CreateBodyFontString(frame)
        frame.body:SetPoint("TOPLEFT", 16, -40)
        frame.body:SetWidth(328)
        frame.body:SetJustifyH("LEFT")

        frame.btnProceed = widgets:CreateButton(frame, 120, 26, GB.L("HANDOFF_EXPORT_PROCEED"), nil, "primary")
        frame.btnProceed:SetPoint("BOTTOMRIGHT", -16, 12)

        frame.btnCancel = widgets:CreateButton(frame, 100, 26, GB.L("HANDOFF_EXPORT_CANCEL"), function()
            Dialog:Hide()
        end, "ghost")
        frame.btnCancel:SetPoint("RIGHT", frame.btnProceed, "LEFT", -8, 0)

        widgets:CreateCloseButton(frame, function()
            Dialog:Hide()
        end)
    end

    frame.title:SetText(GB.L("HANDOFF_EXPORT_TITLE"))
    frame.body:SetText(table.concat(warnings, "\n"))
    frame.onProceed = onProceed
    frame.btnProceed:SetScript("OnClick", function()
        Dialog:Hide()
        if frame.onProceed then
            frame.onProceed()
        end
    end)
    frame:Show()
end

function Dialog:RunExport()
    local serializer = GB.Modules.Sync and GB.Modules.Sync.Serializer
    local meta = GB.Modules.Sync and GB.Modules.Sync.KhalandrasMeta
    local json = serializer and serializer:ToJSON()
    if json and C_ChatInfo and C_ChatInfo.CopyChatLine then
        C_ChatInfo.CopyChatLine(json)
        if meta then
            meta:RecordExport()
        end
        local label = serializer and serializer.GetSchemaLabel and serializer:GetSchemaLabel() or "v4"
        GB.API:Print(GB.L("EXPORT_DONE_SCHEMA"), label)
        return true
    end
    GB.API:Print(GB.L("EXPORT_FAIL"))
    return false
end

function Dialog:ExportWithChecklist()
    self:Show(function()
        Dialog:RunExport()
    end)
end
