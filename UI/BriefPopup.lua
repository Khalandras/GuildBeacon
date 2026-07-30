--- Pre-raid officer brief (non-blocking popup).

local GB = GuildBeacon
local BriefPopup = {}
GB.UI.BriefPopup = BriefPopup

local frame

local function W()
    return GB.UI and GB.UI.Widgets
end

function BriefPopup:EnsureFrame()
    if frame then
        return frame
    end
    local widgets = W()
    if not widgets then
        return nil
    end
    local f = CreateFrame("Frame", "GuildBeaconBriefPopup", UIParent)
    f:SetSize(400, 340)
    f:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -40, -120)
    f:SetFrameStrata("HIGH")
    f:Hide()
    widgets:ApplyWindowChrome(f)
    widgets:ApplyModernSurface(f, "bgPrimary", true)

    f.title = widgets:CreateGoldFontString(f, 14)
    f.title:SetPoint("TOPLEFT", 16, -14)
    f.title:SetText(GB.L("BRIEF_TITLE"))

    f.body = widgets:CreateBodyFontString(f)
    f.body:SetPoint("TOPLEFT", 16, -40)
    f.body:SetWidth(368)
    f.body:SetJustifyH("LEFT")
    f.body:SetJustifyV("TOP")

    f.close = widgets:CreateCloseButton(f, function()
        f:Hide()
    end)

    local okBtn = widgets:CreateButton(f, 100, 26, GB.L("BRIEF_GOTIT"), function()
        f:Hide()
    end, "primary")
    okBtn:SetPoint("BOTTOMRIGHT", -16, 14)

    local dashBtn = widgets:CreateButton(f, 120, 26, GB.L("BRIEF_OPEN_DASH"), function()
        f:Hide()
        if GB.UI.SlashCommands and GB.UI.SlashCommands.OpenDashboard then
            GB.UI.SlashCommands.OpenDashboard("overview")
        end
    end)
    dashBtn:SetPoint("BOTTOMLEFT", 16, 14)

    frame = f
    return f
end

function BriefPopup:RefreshBody()
    local f = self:EnsureFrame()
    if not f then
        return
    end
    local collector = GB.Modules.Brief and GB.Modules.Brief.Collector
    local data = collector and collector:Build() or {}
    local lines = {}

    if data.needs and data.needs ~= "" then
        lines[#lines + 1] = GB.L("BRIEF_NEEDS") .. ": " .. data.needs
    else
        lines[#lines + 1] = GB.L("BRIEF_NEEDS") .. ": " .. GB.L("LINEUP_ROSTER_FULL")
    end

    lines[#lines + 1] = string.format(GB.L("BRIEF_AVAIL"),
        data.availability.yes or 0, data.availability.maybe or 0, data.availability.no or 0)

    if data.trials and #data.trials > 0 then
        lines[#lines + 1] = GB.L("BRIEF_TRIALS") .. ": " .. table.concat(data.trials, ", ")
    else
        lines[#lines + 1] = GB.L("BRIEF_TRIALS") .. ": —"
    end

    if data.absent and #data.absent > 0 then
        local names = {}
        for _, a in ipairs(data.absent) do
            if a.note and a.note ~= "" then
                names[#names + 1] = a.key .. " (" .. a.note .. ")"
            else
                names[#names + 1] = a.key
            end
        end
        lines[#lines + 1] = GB.L("BRIEF_ABSENT") .. ": " .. table.concat(names, ", ")
    end

    if data.brb and #data.brb > 0 then
        local names = {}
        for _, entry in ipairs(data.brb) do
            if entry.note and entry.note ~= "" then
                names[#names + 1] = entry.key .. " (" .. entry.note .. ")"
            else
                names[#names + 1] = entry.key
            end
        end
        lines[#lines + 1] = GB.L("BRIEF_BRB") .. ": " .. table.concat(names, ", ")
    end

    if data.sessionsActive and data.sessionsActive > 0 then
        lines[#lines + 1] = string.format(GB.L("BRIEF_SESSIONS"), data.sessionsActive)
    end

    if data.focus then
        local focusParts = {}
        for i = 1, 3 do
            if data.focus[i] and data.focus[i] ~= "" then
                focusParts[#focusParts + 1] = data.focus[i]
            end
        end
        if #focusParts > 0 then
            lines[#lines + 1] = GB.L("BRIEF_FOCUS") .. ": " .. table.concat(focusParts, " · ")
        end
    end

    f.body:SetText(table.concat(lines, "\n\n"))
end

function BriefPopup:Show()
    local f = self:EnsureFrame()
    if not f then
        return
    end
    self:RefreshBody()
    f:Show()
    if f.Raise then
        f:Raise()
    end
end
