--- First-run member welcome (non-officer).

local GB = GuildBeacon
local MemberOnboarding = {}
GB.UI.MemberOnboarding = MemberOnboarding

local frame

local function W()
    return GB.UI and GB.UI.Widgets
end

local function IsOfficer()
    if not IsInGuild() then
        return false
    end
    local rank = select(3, GetGuildInfo("player"))
    return rank ~= nil and rank <= 2
end

function MemberOnboarding:ShouldShow()
    local ui = GB.API:GetModuleConfig().ui
    if ui.memberOnboardingSeen then
        return false
    end
    if not IsInGuild() then
        return false
    end
    return not IsOfficer()
end

function MemberOnboarding:MarkSeen()
    GB.API:GetModuleConfig().ui.memberOnboardingSeen = true
end

function MemberOnboarding:EnsureFrame()
    if frame then
        return frame
    end
    local widgets = W()
    if not widgets then
        return nil
    end
    local f = CreateFrame("Frame", "GuildBeaconMemberOnboarding", UIParent)
    f:SetSize(400, 240)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    f:Hide()
    widgets:ApplyWindowChrome(f)
    widgets:ApplyModernSurface(f, "bgPrimary", true)

    local title = widgets:CreateGoldFontString(f, 15)
    title:SetPoint("TOPLEFT", 20, -18)
    title:SetText(GB.L("MEMBER_ONBOARD_TITLE"))

    local body = widgets:CreateBodyFontString(f)
    body:SetPoint("TOPLEFT", 20, -48)
    body:SetWidth(360)
    body:SetJustifyH("LEFT")
    body:SetText(table.concat({
        GB.L("MEMBER_ONBOARD_LINE1"),
        "",
        GB.L("MEMBER_ONBOARD_LINE2"),
    }, "\n"))

    local btn = widgets:CreateButton(f, 140, 28, GB.L("MEMBER_ONBOARD_OPEN"), function()
        MemberOnboarding:MarkSeen()
        f:Hide()
        if GB.UI.MemberPortal and GB.UI.MemberPortal.Open then
            GB.UI.MemberPortal:Open()
        end
    end, "primary")
    btn:SetPoint("BOTTOMRIGHT", -20, 16)

    frame = f
    return f
end

function MemberOnboarding:MaybeShow()
    if not self:ShouldShow() then
        return
    end
    local f = self:EnsureFrame()
    if f then
        f:Show()
    end
end
