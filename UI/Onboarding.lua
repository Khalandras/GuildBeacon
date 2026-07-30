--- First-run officer onboarding with checklist.

local GB = GuildBeacon
local Onboarding = {}
GB.UI.Onboarding = Onboarding

local CHECK_IDS = { "open", "inbox", "campaign", "sim" }

local frame

local function W()
    return GB.UI and GB.UI.Widgets
end

local function GetUI()
    return GB.API:GetModuleConfig().ui
end

local function EnsureChecks()
    local ui = GetUI()
    ui.onboardingChecks = ui.onboardingChecks or {}
    return ui.onboardingChecks
end

function Onboarding:MarkCheck(id)
    local checks = EnsureChecks()
    checks[id] = true
    if self.frame and self.frame:IsShown() then
        self:RefreshChecklist()
    end
end

function Onboarding:IsSoloRecruiter()
    return not IsInGuild()
end

function Onboarding:ShouldShow()
    local ui = GetUI()
    if ui.onboardingSeen then
        return false
    end
    if IsInGuild() then
        local rank = select(3, GetGuildInfo("player"))
        return rank ~= nil and rank <= 2
    end
    return true
end

function Onboarding:MarkSeen()
    GB.API:GetModuleConfig().ui.onboardingSeen = true
end

function Onboarding:ChecklistLine(id)
    local checks = EnsureChecks()
    local key = "ONBOARDING_CHK_" .. string.upper(id)
    local mark = checks[id] and "|cff45c4b0✓|r" or "○"
    return mark .. " " .. GB.L(key)
end

function Onboarding:RefreshChecklist()
    local f = frame
    if not f or not f.onboardingBody then
        return
    end
    local intro
    if self:IsSoloRecruiter() then
        intro = table.concat({
            GB.L("ONBOARDING_SOLO_LINE1"),
            "",
            GB.L("ONBOARDING_SOLO_LINE2"),
            "",
            GB.L("ONBOARDING_SOLO_LINE3"),
        }, "\n")
    else
        intro = table.concat({
            GB.L("ONBOARDING_LINE1"),
            "",
            GB.L("ONBOARDING_LINE2"),
            "",
            GB.L("ONBOARDING_LINE3"),
        }, "\n")
    end
    local lines = { intro, "", GB.L("ONBOARDING_CHECKLIST_TITLE") }
    for _, id in ipairs(CHECK_IDS) do
        lines[#lines + 1] = self:ChecklistLine(id)
    end
    f.onboardingBody:SetText(table.concat(lines, "\n"))
end

function Onboarding:EnsureFrame()
    if frame then
        return frame
    end
    local widgets = W()
    if not widgets then
        return nil
    end

    local f = CreateFrame("Frame", "GuildBeaconOnboarding", UIParent)
    f:SetSize(440, 340)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    f:SetFrameLevel(250)
    f:Hide()
    widgets:ApplyWindowChrome(f)
    widgets:ApplyModernSurface(f, "bgPrimary", true)

    local title = widgets:CreateGoldFontString(f, 15)
    title:SetPoint("TOPLEFT", 20, -18)
    title:SetText(GB.L("ONBOARDING_TITLE"))

    local body = widgets:CreateBodyFontString(f)
    body:SetPoint("TOPLEFT", 20, -48)
    body:SetWidth(400)
    body:SetJustifyH("LEFT")
    body:SetJustifyV("TOP")
    f.onboardingBody = body

    local btn = widgets:CreateButton(f, 120, 28, GB.L("ONBOARDING_GOTIT"), function()
        Onboarding:MarkSeen()
        f:Hide()
        if GB.UI.SlashCommands and GB.UI.SlashCommands.OpenDashboard then
            local tab = Onboarding:IsSoloRecruiter() and "campaigns" or "triage"
            GB.UI.SlashCommands.OpenDashboard(tab)
        end
    end, "primary")
    btn:SetPoint("BOTTOMRIGHT", -20, 16)

    frame = f
    return f
end

function Onboarding:MaybeShow()
    if not self:ShouldShow() then
        return
    end
    local f = self:EnsureFrame()
    if not f then
        return
    end
    self:MarkCheck("open")
    self:RefreshChecklist()
    f:Show()
    if f.Raise then
        f:Raise()
    end
end
