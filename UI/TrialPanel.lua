--- Trial checklist in candidate detail.

local GB = GuildBeacon
local TrialPanel = {}
GB.UI.TrialPanel = TrialPanel

local function W()
    return GB.UI and GB.UI.Widgets
end

local function GetTrialStore()
    return GB.Modules.Trial and GB.Modules.Trial.Store
end

local function GetCandidates()
    return GB.Modules.Candidates and GB.Modules.Candidates.Store
end

local function ClearBar(bar)
    local children = { bar:GetChildren() }
    for _, child in ipairs(children) do
        child:Hide()
        child:SetParent(nil)
    end
end

function TrialPanel:Render(bar, personKey, onRefresh)
    local widgets = W()
    local trialStore = GetTrialStore()
    local candidates = GetCandidates()
    if not bar or not widgets or not trialStore or not candidates or not personKey then
        return 0
    end
    local person = candidates:GetPerson(personKey)
    if not person or person.status ~= "trial" then
        ClearBar(bar)
        bar:Hide()
        return 0
    end
    bar:Show()
    ClearBar(bar)
    local trial = trialStore:EnsureTrial(person)
    local barW = bar:GetWidth() or 280

    local header = widgets:CreateGoldFontString(bar, 11)
    header:SetPoint("TOPLEFT", 0, 0)
    header:SetText(GB.L("TRIAL_PANEL_TITLE"))

    local sponsorLabel = widgets:CreateMutedFontString(bar)
    sponsorLabel:SetPoint("TOPLEFT", 0, -18)
    sponsorLabel:SetText(GB.L("TRIAL_SPONSOR"))

    local sponsorBox = CreateFrame("EditBox", nil, bar)
    widgets:StyleEditBox(sponsorBox)
    sponsorBox:SetSize(math.min(200, barW - 80), 22)
    sponsorBox:SetPoint("LEFT", sponsorLabel, "RIGHT", 6, 0)
    sponsorBox:SetAutoFocus(false)
    sponsorBox:SetText(trial.sponsor or person.referredBy or "")
    sponsorBox:SetScript("OnEditFocusLost", function(self)
        trialStore:SetSponsor(personKey, self:GetText())
    end)

    local y = -44
    for i = 1, trial.goalRaids or 3 do
        local label = string.format(GB.L("TRIAL_RAID_CHECK"), i)
        local cb = widgets:CreateCheckbox(bar, label, trial.raids[i] == true, function(checked)
            trialStore:SetRaidDone(personKey, i, checked)
            if onRefresh then
                onRefresh()
            end
        end)
        cb:SetPoint("TOPLEFT", 0, y)
        y = y - 24
    end

    local progress = widgets:CreateMutedFontString(bar)
    progress:SetPoint("TOPLEFT", 0, y)
    progress:SetText(string.format(GB.L("TRIAL_PROGRESS"),
        trialStore:CountCompleted(trial), trial.goalRaids or 3))
    y = y - 26

    local acceptBtn = widgets:CreateButton(bar, 72, 22, GB.L("TRIAL_DECIDE_ACCEPT"), function()
        trialStore:DecideTrial(personKey, "accept")
        if onRefresh then onRefresh() end
    end, "primary")
    acceptBtn:SetPoint("TOPLEFT", 0, y)

    local extendBtn = widgets:CreateButton(bar, 72, 22, GB.L("TRIAL_DECIDE_EXTEND"), function()
        trialStore:DecideTrial(personKey, "extend")
        if onRefresh then onRefresh() end
    end)
    extendBtn:SetPoint("LEFT", acceptBtn, "RIGHT", 4, 0)

    local rejectBtn = widgets:CreateButton(bar, 72, 22, GB.L("TRIAL_DECIDE_REJECT"), function()
        trialStore:DecideTrial(personKey, "reject")
        if onRefresh then onRefresh() end
    end)
    rejectBtn:SetPoint("LEFT", extendBtn, "RIGHT", 4, 0)

    return math.abs(y) + 30
end
