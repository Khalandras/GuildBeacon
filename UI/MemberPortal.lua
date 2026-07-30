--- Member-facing portal (/gb membre).

local GB = GuildBeacon
local Portal = {}
GB.UI.MemberPortal = Portal

local PORTAL_W = 480
local PORTAL_H = 400

local TAB_IDS = { "home", "trial", "events", "directory", "focus", "play" }
local TAB_KEYS = {
    home = "PORTAL_TAB_HOME",
    trial = "PORTAL_TAB_TRIAL",
    events = "PORTAL_TAB_EVENTS",
    directory = "PORTAL_TAB_DIRECTORY",
    focus = "PORTAL_TAB_FOCUS",
    play = "PORTAL_TAB_PLAY",
}

local frame
local contentHost

local function W()
    return GB.UI and GB.UI.Widgets
end

local function IsOfficer()
    local mod = GB.Modules.MemberPortal and GB.Modules.MemberPortal.Module
    return mod and mod.IsOfficer and mod:IsOfficer()
end

local function ClearHost()
    if not contentHost then
        return
    end
    local children = { contentHost:GetChildren() }
    for _, child in ipairs(children) do
        child:Hide()
        child:SetParent(nil)
    end
end

function Portal:RenderHome(parent)
    local widgets = W()
    local avail = GB.Modules.Roster and GB.Modules.Roster.Availability
    if not widgets or not avail then
        return
    end

    local title = widgets:CreateGoldFontString(parent, 13)
    title:SetPoint("TOPLEFT", 12, -8)
    title:SetText(GB.L("PORTAL_AVAIL_TITLE"))

    local hint = widgets:CreateMutedFontString(parent)
    hint:SetPoint("TOPLEFT", 12, -30)
    hint:SetWidth(420)
    hint:SetText(GB.L("PORTAL_AVAIL_HINT"))

    local y = -58
    for _, status in ipairs({ "yes", "maybe", "no" }) do
        local label = GB.L("PORTAL_AVAIL_" .. string.upper(status))
        local btn = widgets:CreateButton(parent, 100, 28, label, function()
            avail:SetMyStatus(status)
            Portal:Refresh()
        end, avail:GetMyStatus() == status and "primary" or nil)
        btn:SetPoint("TOPLEFT", 12, y)
        y = y - 34
    end

    local counts = avail:CountByStatus()
    local summary = widgets:CreateBodyFontString(parent)
    summary:SetPoint("TOPLEFT", 12, y - 8)
    summary:SetWidth(420)
    summary:SetText(string.format(GB.L("PORTAL_AVAIL_SUMMARY"),
        counts.yes or 0, counts.maybe or 0, counts.no or 0))

    local brb = GB.Modules.Roster and GB.Modules.Roster.Brb
    if brb then
        local brbY = y - 44
        local brbTitle = widgets:CreateGoldFontString(parent, 11)
        brbTitle:SetPoint("TOPLEFT", 12, brbY)
        brbTitle:SetText(GB.L("BRB_TITLE"))
        brbY = brbY - 22

        local isBrb = brb:GetMyBrb()
        local brbBtn = widgets:CreateButton(parent, 140, 28, isBrb and GB.L("BRB_CANCEL") or GB.L("BRB_SET"), function()
            if isBrb then
                brb:SetMyBrb(false)
            else
                brb:SetMyBrb(true, "")
            end
            Portal:Refresh()
        end, isBrb and "ghost" or "primary")
        brbBtn:SetPoint("TOPLEFT", 12, brbY)
    end
end

function Portal:RenderTrial(parent)
    local widgets = W()
    local cand = GB.Modules.Candidates and GB.Modules.Candidates.Store
    local trialStore = GB.Modules.Trial and GB.Modules.Trial.Store
    if not widgets or not cand then
        return
    end

    local title = widgets:CreateGoldFontString(parent, 13)
    title:SetPoint("TOPLEFT", 12, -8)
    title:SetText(GB.L("PORTAL_TAB_TRIAL"))

    local player = UnitName("player")
    local realm = GetRealmName()
    local keys = { player }
    if player and realm and realm ~= "" then
        keys[#keys + 1] = player .. "-" .. realm
    end

    local person
    for _, key in ipairs(keys) do
        person = cand:GetPerson(key)
        if person then
            break
        end
    end

    if not person or person.status ~= "trial" then
        local empty = widgets:CreateMutedFontString(parent)
        empty:SetPoint("TOPLEFT", 12, -36)
        empty:SetWidth(420)
        empty:SetText(GB.L("PORTAL_TRIAL_NONE"))
        return
    end

    local trial = trialStore and trialStore:EnsureTrial(person) or person.trial
    local body = widgets:CreateBodyFontString(parent)
    body:SetPoint("TOPLEFT", 12, -36)
    body:SetWidth(420)
    body:SetJustifyH("LEFT")

    local raidsDone = 0
    for _, done in ipairs(trial.raids or {}) do
        if done then
            raidsDone = raidsDone + 1
        end
    end
    local goal = trial.goalRaids or 3
    body:SetText(string.format(GB.L("PORTAL_TRIAL_PROGRESS"), raidsDone, goal, trial.notes or ""))
end

function Portal:RenderEvents(parent)
    local widgets = W()
    local community = GB.Modules.Community and GB.Modules.Community.Store
    if not widgets or not community then
        return
    end

    local title = widgets:CreateGoldFontString(parent, 13)
    title:SetPoint("TOPLEFT", 12, -8)
    title:SetText(GB.L("PORTAL_TAB_EVENTS"))

    local hint = widgets:CreateMutedFontString(parent)
    hint:SetPoint("TOPLEFT", 12, -30)
    hint:SetWidth(420)
    hint:SetText(GB.L("PORTAL_EVENTS_HINT"))

    local events = community:GetEvents()
    local y = -54
    if #events == 0 then
        local empty = widgets:CreateMutedFontString(parent)
        empty:SetPoint("TOPLEFT", 12, y)
        empty:SetText(GB.L("PORTAL_EVENTS_EMPTY"))
        return
    end

    local player = UnitName("player")
    local realm = GetRealmName()
    local playerKey = player and realm and realm ~= "" and (player .. "-" .. realm) or player

    for _, ev in ipairs(events) do
        if y > -300 then
            local row = widgets:CreateListRow(parent, 440, 40)
            row:SetPoint("TOPLEFT", 8, y)
            row.title:SetText(ev.title or GB.L("COMMUNITY_EVENT_DEFAULT"))
            row.subtitle:SetText(ev.when or "")
            local rsvp = ev.rsvp and ev.rsvp[playerKey]
            local yesBtn = widgets:CreateButton(parent, 48, 22, GB.L("PORTAL_RSVP_YES"), function()
                community:SetEventRsvp(ev.id, playerKey, "yes")
                Portal:Refresh()
            end, rsvp == "yes" and "primary" or "ghost")
            yesBtn:SetPoint("TOPLEFT", 12, y - 42)
            local noBtn = widgets:CreateButton(parent, 48, 22, GB.L("PORTAL_RSVP_NO"), function()
                community:SetEventRsvp(ev.id, playerKey, "no")
                Portal:Refresh()
            end, rsvp == "no" and "primary" or "ghost")
            noBtn:SetPoint("LEFT", yesBtn, "RIGHT", 4, 0)
            y = y - 72
        end
    end

    local Polls = GB.Modules.Community and GB.Modules.Community.Polls
    if Polls then
        local pollTitle = widgets:CreateGoldFontString(parent, 11)
        pollTitle:SetPoint("TOPLEFT", 12, y - 16)
        pollTitle:SetText(GB.L("PORTAL_POLLS_TITLE"))
        y = y - 40
        local polls = Polls:ListActive()
        if #polls == 0 then
            local emptyPoll = widgets:CreateMutedFontString(parent)
            emptyPoll:SetPoint("TOPLEFT", 12, y)
            emptyPoll:SetText(GB.L("PORTAL_POLLS_EMPTY"))
        else
            for _, poll in ipairs(polls) do
                if y > -320 then
                    local qFs = widgets:CreateBodyFontString(parent)
                    qFs:SetPoint("TOPLEFT", 12, y)
                    qFs:SetWidth(420)
                    qFs:SetJustifyH("LEFT")
                    qFs:SetText(poll.question or "?")
                    local optY = y - 20
                    for i, opt in ipairs(poll.options or {}) do
                        local optBtn = widgets:CreateButton(parent, 80, 22, opt, function()
                            Polls:Vote(poll.id, i)
                            Portal:Refresh()
                        end, "ghost")
                        optBtn:SetPoint("TOPLEFT", 12, optY)
                        optY = optY - 26
                    end
                    y = optY - 8
                end
            end
        end
    end
end

function Portal:RenderDirectory(parent)
    local widgets = W()
    local community = GB.Modules.Community and GB.Modules.Community.Store
    if not widgets or not community then
        return
    end
    community:EnsureDefaults()
    local y = -8
    local title = widgets:CreateGoldFontString(parent, 13)
    title:SetPoint("TOPLEFT", 12, y)
    title:SetText(GB.L("PORTAL_TAB_DIRECTORY"))
    y = y - 28

    for _, entry in ipairs(community:GetDirectory()) do
        local line = widgets:CreateBodyFontString(parent)
        line:SetPoint("TOPLEFT", 12, y)
        line:SetWidth(420)
        local contact = entry.contact ~= "" and entry.contact or GB.L("PORTAL_CONTACT_ASK")
        line:SetText(string.format("|cffd4af37%s|r — %s\n%s",
            entry.role or "?", contact, entry.note or ""))
        y = y - 36
    end
end

function Portal:RenderFocus(parent)
    local widgets = W()
    local community = GB.Modules.Community and GB.Modules.Community.Store
    if not widgets or not community then
        return
    end
    local focus = community:GetFocus()
    local title = widgets:CreateGoldFontString(parent, 13)
    title:SetPoint("TOPLEFT", 12, -8)
    title:SetText(GB.L("PORTAL_FOCUS_TITLE"))

    local officer = IsOfficer()
    for i = 1, 3 do
        local y = -28 - (i - 1) * 36
        if officer then
            local box = CreateFrame("EditBox", nil, parent)
            widgets:StyleEditBox(box)
            box:SetSize(420, 24)
            box:SetPoint("TOPLEFT", 12, y)
            box:SetAutoFocus(false)
            box:SetText(focus[i] or "")
            box:SetScript("OnEditFocusLost", function(self)
                community:SetFocusItem(i, self:GetText())
            end)
        else
            local line = widgets:CreateBodyFontString(parent)
            line:SetPoint("TOPLEFT", 12, y)
            line:SetWidth(420)
            local text = (focus[i] and focus[i] ~= "") and focus[i] or "—"
            line:SetText(string.format("• %s", text))
        end
    end
end

function Portal:RenderPlay(parent)
    local widgets = W()
    local sessions = GB.Modules.Sessions and GB.Modules.Sessions.Store
    if not widgets or not sessions then
        return
    end

    local title = widgets:CreateGoldFontString(parent, 13)
    title:SetPoint("TOPLEFT", 12, -8)
    title:SetText(GB.L("PORTAL_TAB_PLAY"))

    local createBtn = widgets:CreateButton(parent, 140, 26, GB.L("SESSION_CREATE_MPLUS"), function()
        sessions:CreateSession({ type = "mplus", bracket = "+10" })
        Portal:Refresh()
    end, "primary")
    createBtn:SetPoint("TOPRIGHT", -12, -8)

    local y = -40
    local list = sessions:ListActive()
    if #list == 0 then
        local empty = widgets:CreateMutedFontString(parent)
        empty:SetPoint("TOPLEFT", 12, y)
        empty:SetText(GB.L("SESSION_EMPTY"))
        return
    end

    for _, session in ipairs(list) do
        if y > -320 then
            local row = widgets:CreateListRow(parent, 440, 34)
            row:SetPoint("TOPLEFT", 8, y)
            row.title:SetText(string.format("%s · %s", session.title or "?", session.bracket or ""))
            row.subtitle:SetText(string.format("%s — %s", session.leader or "?", session.type or ""))
            row:SetScript("OnClick", function()
                sessions:RegisterInterest(session.id)
                GB.API:Print(GB.L("SESSION_INTEREST_OK"))
            end)
            y = y - 38
        end
    end

    local community = GB.Modules.Community and GB.Modules.Community.Store
    if community then
        local thanksTitle = widgets:CreateGoldFontString(parent, 11)
        thanksTitle:SetPoint("TOPLEFT", 12, y - 12)
        thanksTitle:SetText(GB.L("PORTAL_THANKS_TITLE"))
        local recent = community:GetRecentThanks(3)
        local ty = y - 30
        for _, t in ipairs(recent) do
            local line = widgets:CreateMutedFontString(parent)
            line:SetPoint("TOPLEFT", 12, ty)
            line:SetText(string.format("%s → %s", t.from or "?", t.to or "?"))
            ty = ty - 16
        end
    end
end

function Portal:EnsureFrame()
    if frame then
        return frame
    end
    local widgets = W()
    if not widgets then
        return nil
    end

    local f = CreateFrame("Frame", "GuildBeaconMemberPortal", UIParent)
    f:SetSize(PORTAL_W, PORTAL_H)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    f:Hide()
    widgets:ApplyWindowChrome(f)
    widgets:ApplyModernSurface(f, "bgPrimary", true)
    f:EnableMouse(true)

    f.headerBand = widgets:CreateTitleBand(f, PORTAL_W, 40)
    f.headerBand:SetPoint("TOPLEFT", 0, 0)

    local header = widgets:CreateGoldFontString(f.headerBand, 15)
    header:SetPoint("LEFT", 16, 0)
    header:SetText(GB.L("PORTAL_TITLE"))

    f.close = widgets:CreateCloseButton(f.headerBand, function()
        f:Hide()
    end)
    f.close:SetPoint("TOPRIGHT", f.headerBand, "TOPRIGHT", -6, -6)

    f.tabBar = CreateFrame("Frame", nil, f)
    f.tabBar:SetPoint("TOPLEFT", 12, -40)
    f.tabBar:SetSize(PORTAL_W - 24, 32)
    widgets:DecorateTabBar(f.tabBar)

    f.tabButtons = {}
    local tx = 0
    for _, tabId in ipairs(TAB_IDS) do
        local btn = widgets:CreateTabButton(f.tabBar, GB.L(TAB_KEYS[tabId]), function()
            Portal.activeTab = tabId
            Portal:Refresh()
        end)
        btn:SetSize(74, 28)
        btn:ClearAllPoints()
        btn:SetPoint("LEFT", tx, 0)
        btn.tabId = tabId
        f.tabButtons[tabId] = btn
        tx = tx + 78
    end

    contentHost = CreateFrame("Frame", nil, f)
    contentHost:SetPoint("TOPLEFT", 12, -78)
    contentHost:SetSize(PORTAL_W - 24, PORTAL_H - 92)
    widgets:ApplyModernSurface(contentHost, "bgElevated", false)

    f:SetScript("OnHide", function()
        f:StopMovingOrSizing()
    end)
    widgets:EnableDrag(f.headerBand, f)

    Portal.activeTab = "home"
    frame = f
    return f
end

function Portal:Refresh()
    local f = self:EnsureFrame()
    if not f or not contentHost then
        return
    end
    local widgets = W()
    local active = self.activeTab or "home"
    for tabId, btn in pairs(f.tabButtons or {}) do
        if widgets then
            widgets:SetTabSelected(btn, tabId == active)
        end
    end
    ClearHost()
    if active == "home" then
        self:RenderHome(contentHost)
    elseif active == "trial" then
        self:RenderTrial(contentHost)
    elseif active == "events" then
        self:RenderEvents(contentHost)
    elseif active == "directory" then
        self:RenderDirectory(contentHost)
    elseif active == "focus" then
        self:RenderFocus(contentHost)
    elseif active == "play" then
        self:RenderPlay(contentHost)
    end
end

function Portal:Open(tab)
    local f = self:EnsureFrame()
    if not f then
        return false
    end
    if tab then
        self.activeTab = tab
    end
    self:Refresh()
    f:Show()
    if f.Raise then
        f:Raise()
    end
    return true
end

function Portal:Hide()
    if frame then
        frame:Hide()
    end
end
