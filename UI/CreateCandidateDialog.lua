--- Manual candidate creation dialog.

local GB = GuildBeacon
local Dialog = {}
GB.UI.CreateCandidateDialog = Dialog

local frame

local function W()
    return GB.UI and GB.UI.Widgets
end

local function GetStore()
    return GB.Modules.Candidates and GB.Modules.Candidates.Store
end

function Dialog:Hide()
    if frame then
        frame:Hide()
    end
end

function Dialog:Show(opts)
    opts = opts or {}
    local widgets = W()
    local store = GetStore()
    if not widgets or not store then
        return
    end

    if not frame then
        frame = CreateFrame("Frame", "GuildBeaconCreateCandidate", UIParent, "BackdropTemplate")
        frame:SetSize(320, 240)
        frame:SetPoint("CENTER")
        frame:SetFrameStrata("DIALOG")
        frame:SetMovable(true)
        frame:EnableMouse(true)
        widgets:ApplyModernSurface(frame, "bgPrimary", true)
        widgets:EnableDrag(frame, frame)

        frame.title = widgets:CreateGoldFontString(frame, 13)
        frame.title:SetPoint("TOP", 0, -12)
        frame.title:SetText(GB.L("CREATE_CANDIDATE"))

        frame.nameLabel = widgets:CreateMutedFontString(frame)
        frame.nameLabel:SetPoint("TOPLEFT", 16, -40)
        frame.nameLabel:SetText(GB.L("CREATE_NAME"))

        frame.nameEdit = widgets:CreateInputBox(frame, 280, 24, "")
        frame.nameEdit:SetPoint("TOPLEFT", 16, -56)

        frame.sourceLabel = widgets:CreateMutedFontString(frame)
        frame.sourceLabel:SetPoint("TOPLEFT", 16, -88)
        frame.sourceLabel:SetText(GB.L("CREATE_SOURCE"))

        frame.specLabel = widgets:CreateMutedFontString(frame)
        frame.specLabel:SetPoint("TOPLEFT", 16, -136)
        frame.specLabel:SetText(GB.L("FIELD_SPEC_ROLE"))

        frame.specEdit = widgets:CreateInputBox(frame, 280, 24, "")
        frame.specEdit:SetPoint("TOPLEFT", 16, -152)

        frame.notesLabel = widgets:CreateMutedFontString(frame)
        frame.notesLabel:SetPoint("TOPLEFT", 16, -184)
        frame.notesLabel:SetText(GB.L("CREATE_NOTES"))

        frame.notesEdit = widgets:CreateInputBox(frame, 280, 24, "")
        frame.notesEdit:SetPoint("TOPLEFT", 16, -200)

        frame.sourceBtns = {}
        local sources = { "discord", "manual", "referral" }
        local sx = 16
        for _, src in ipairs(sources) do
            local btn = widgets:CreateButton(frame, 88, 22, GB.L("SOURCE_" .. string.upper(src)), function()
                frame.selectedSource = src
                for _, b in ipairs(frame.sourceBtns) do
                    b:SetAlpha(b.sourceId == src and 1 or 0.6)
                end
            end, "ghost")
            btn.sourceId = src
            btn:SetPoint("TOPLEFT", sx, -108)
            frame.sourceBtns[#frame.sourceBtns + 1] = btn
            sx = sx + 92
        end

        frame.btnCreate = widgets:CreateButton(frame, 100, 26, GB.L("CREATE_SUBMIT"), function()
            Dialog:Submit()
        end, "primary")
        frame.btnCreate:SetPoint("BOTTOMRIGHT", -16, 12)

        frame.btnCancel = widgets:CreateButton(frame, 80, 26, GB.L("CREATE_CANCEL"), function()
            Dialog:Hide()
        end, "ghost")
        frame.btnCancel:SetPoint("RIGHT", frame.btnCreate, "LEFT", -8, 0)

        widgets:CreateCloseButton(frame, function()
            Dialog:Hide()
        end)
    end

    frame.selectedSource = opts.source or "manual"
    frame.nameEdit:SetText("")
    frame.specEdit:SetText("")
    frame.notesEdit:SetText(opts.notes or "")
    for _, btn in ipairs(frame.sourceBtns) do
        btn:SetAlpha(btn.sourceId == frame.selectedSource and 1 or 0.6)
    end
    frame.onCreated = opts.onCreated
    frame:Show()
    frame.nameEdit:SetFocus()
end

function Dialog:Submit()
    local store = GetStore()
    if not store or not frame then
        return
    end
    local key = strtrim(frame.nameEdit:GetText() or "")
    if key == "" then
        GB.API:Print(GB.L("CREATE_ERR_NAME"))
        return
    end
    if not key:find("-", 1, true) then
        local realm = GetRealmName()
        if realm and realm ~= "" then
            key = key .. "-" .. realm
        end
    end
    local ok, err = store:CreateManual(key, {
        source = frame.selectedSource or "manual",
        specRole = frame.specEdit:GetText(),
        notes = frame.notesEdit:GetText(),
        owner = GB.Modules.Candidates.Ownership and GB.Modules.Candidates.Ownership:GetOfficerKey(),
    })
    if not ok then
        if err == "exists" then
            GB.API:Print(GB.L("CREATE_ERR_EXISTS"), key)
        else
            GB.API:Print(GB.L("CREATE_ERR_GENERIC"))
        end
        return
    end
    GB.API:Print(GB.L("CREATE_OK"), key)
    Dialog:Hide()
    if frame.onCreated then
        frame.onCreated(key)
    end
end
