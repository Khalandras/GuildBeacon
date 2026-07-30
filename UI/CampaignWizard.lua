--- First-campaign setup wizard (message, channels, simulation).

local GB = GuildBeacon
local Wizard = {}
GB.UI.CampaignWizard = Wizard

local STEP_COUNT = 3

local function W()
    return GB.UI and GB.UI.Widgets
end

local function GetUI()
    return GB.API:GetModuleConfig().ui
end

local function GetCampaignConfig()
    local store = GB.Modules.Campaigns and GB.Modules.Campaigns.Store
    return store and store:GetGlobal()
end

local function GuildCampaign(config)
    if not config or not config.list then
        return nil
    end
    for _, camp in ipairs(config.list) do
        if camp.id == "guild" then
            return camp
        end
    end
    return config.list[1]
end

function Wizard:ShouldShow()
    local ui = GetUI()
    if ui.campaignWizardDone then
        return false
    end
    return GetCampaignConfig() ~= nil
end

function Wizard:MarkDone()
    GetUI().campaignWizardDone = true
end

function Wizard:Hide()
    if self.frame then
        self.frame:Hide()
    end
end

function Wizard:RenderStep()
    local f = self.frame
    if not f then
        return
    end
    local widgets = W()
    local step = self.step or 1
    local config = GetCampaignConfig()
    local campaign = GuildCampaign(config)
    local ChannelsMod = GB.Modules.Campaigns and GB.Modules.Campaigns.Channels

    if f.stepTitle then
        f.stepTitle:SetText(string.format(GB.L("WIZARD_STEP_TITLE"), step, STEP_COUNT))
    end
    if f.stepHint then
        local key = "WIZARD_STEP" .. step .. "_HINT"
        f.stepHint:SetText(GB.L(key))
    end

    widgets:ClearFrameChildren(f.body)

    local innerW = 400
    local y = 0

    if step == 1 and campaign then
        local TemplatesMod = GB.Modules.Campaigns and GB.Modules.Campaigns.Templates
        if TemplatesMod and TemplatesMod.EnsureTemplates then
            TemplatesMod:EnsureTemplates(campaign)
        end
        local tpl = TemplatesMod and TemplatesMod.GetActive and TemplatesMod:GetActive(campaign)
            or (campaign.templates and campaign.templates[1])
        if tpl then
            local label = widgets:CreateMutedFontString(f.body)
            label:SetPoint("TOPLEFT", 0, y)
            label:SetWidth(innerW)
            label:SetJustifyH("LEFT")
            label:SetText(GB.L("WIZARD_MSG_LABEL"))
            y = y - 18

            local box = widgets:CreateEditBox(f.body, innerW, 72)
            box:SetPoint("TOPLEFT", 0, y)
            box:SetText(tpl.body or "")
            box:SetScript("OnTextChanged", function(self)
                tpl.body = self:GetText() or ""
            end)
            f._msgBox = box
            y = y - 78
        end
    elseif step == 2 and campaign and ChannelsMod then
        ChannelsMod:Init()
        if ChannelsMod.RefreshDiscovery then
            ChannelsMod:RefreshDiscovery()
        end
        local function hasToken(token)
            return ChannelsMod:HasToken(campaign, token)
        end
        local function toggle(token, on)
            ChannelsMod:ToggleToken(campaign, token, on)
        end

        local builtins = ChannelsMod:GetBuiltinOptions() or {}
        for _, opt in ipairs(builtins) do
            local cb = widgets:CreateCheckbox(f.body, opt.label, hasToken(opt.token), function(c)
                toggle(opt.token, c)
            end, innerW)
            cb:SetPoint("TOPLEFT", 0, y)
            y = y - 24
        end

        local joined = ChannelsMod:GetJoinedOptions() or {}
        if #joined > 0 then
            local jTitle = widgets:CreateGoldFontString(f.body, 10)
            jTitle:SetPoint("TOPLEFT", 0, y)
            jTitle:SetText(GB.L("CHANNELS_JOINED_TITLE"))
            y = y - 16
            for _, opt in ipairs(joined) do
                local cb = widgets:CreateCheckbox(f.body, opt.label, hasToken(opt.token), function(c)
                    toggle(opt.token, c)
                end, innerW)
                cb:SetPoint("TOPLEFT", 0, y)
                y = y - 24
            end
        end

        if #(campaign.channels or {}) == 0 then
            toggle("guild", true)
        end
    elseif step == 3 and config then
        local simFs = widgets:CreateBodyFontString(f.body)
        simFs:SetPoint("TOPLEFT", 0, y)
        simFs:SetWidth(innerW)
        simFs:SetJustifyH("LEFT")
        simFs:SetJustifyV("TOP")
        simFs:SetText(GB.L("WIZARD_SIM_BODY"))
        y = y - 72

        local liveFs = widgets:CreateMutedFontString(f.body)
        liveFs:SetPoint("TOPLEFT", 0, y)
        liveFs:SetWidth(innerW)
        liveFs:SetJustifyH("LEFT")
        liveFs:SetText(GB.L("WIZARD_LIVE_NOTE"))
    end

    f.body:SetHeight(math.max(80, math.abs(y) + 8))
    self:OnStepShown()
end

function Wizard:GoNext()
    if self.step < STEP_COUNT then
        self.step = self.step + 1
        self:RenderStep()
        return
    end
    local config = GetCampaignConfig()
    if config then
        config.dryRun = true
    end
    self:MarkDone()
    GB.API:Print(GB.L("WIZARD_DONE_SIM"))
    local onboarding = GB.UI.Onboarding
    if onboarding and onboarding.MarkCheck then
        onboarding:MarkCheck("campaign")
        onboarding:MarkCheck("sim")
    end
    self:Hide()
    local lite = GB.UI.DashboardLite
    if lite and lite.Refresh then
        lite:Refresh()
    end
end

function Wizard:GoLiveFinish()
    local config = GetCampaignConfig()
    if config then
        config.dryRun = false
    end
    self:MarkDone()
    GB.API:Print(GB.L("CAMPAIGN_MODE_LIVE_ON"))
    local onboarding = GB.UI.Onboarding
    if onboarding and onboarding.MarkCheck then
        onboarding:MarkCheck("campaign")
        onboarding:MarkCheck("sim")
    end
    self:Hide()
    local lite = GB.UI.DashboardLite
    if lite and lite.Refresh then
        lite:Refresh()
    end
end

function Wizard:EnsureFrame()
    if self.frame then
        return self.frame
    end
    local widgets = W()
    if not widgets then
        return nil
    end

    local f = CreateFrame("Frame", "GuildBeaconCampaignWizard", UIParent)
    f:SetSize(460, 340)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    f:SetFrameLevel(260)
    f:Hide()
    widgets:ApplyWindowChrome(f)
    widgets:ApplyModernSurface(f, "bgPrimary", true)

    local title = widgets:CreateGoldFontString(f, 14)
    title:SetPoint("TOPLEFT", 20, -16)
    title:SetText(GB.L("WIZARD_TITLE"))

    local stepTitle = widgets:CreateSectionFontString(f)
    stepTitle:SetPoint("TOPLEFT", 20, -40)
    f.stepTitle = stepTitle

    local stepHint = widgets:CreateMutedFontString(f)
    stepHint:SetPoint("TOPLEFT", 20, -58)
    stepHint:SetWidth(420)
    stepHint:SetJustifyH("LEFT")
    f.stepHint = stepHint

    local body = CreateFrame("Frame", nil, f)
    body:SetPoint("TOPLEFT", 20, -88)
    body:SetSize(420, 160)
    f.body = body

    local backBtn = widgets:CreateButton(f, 88, 26, GB.L("WIZARD_BACK"), function()
        if Wizard.step > 1 then
            Wizard.step = Wizard.step - 1
            Wizard:RenderStep()
        end
    end, "ghost")
    backBtn:SetPoint("BOTTOMLEFT", 20, 16)

    local skipBtn = widgets:CreateButton(f, 88, 26, GB.L("WIZARD_SKIP"), function()
        Wizard:MarkDone()
        Wizard:Hide()
    end, "ghost")
    skipBtn:SetPoint("BOTTOM", 0, 16)

    local nextBtn = widgets:CreateButton(f, 110, 26, GB.L("WIZARD_NEXT"), function()
        Wizard:GoNext()
    end, "primary")
    nextBtn:SetPoint("BOTTOMRIGHT", -20, 16)
    f.nextBtn = nextBtn

    local liveBtn = widgets:CreateButton(f, 130, 26, GB.L("WIZARD_FINISH_LIVE"), function()
        Wizard:GoLiveFinish()
    end, "primary")
    liveBtn:SetPoint("BOTTOMRIGHT", -20, 16)
    liveBtn:Hide()
    f.liveBtn = liveBtn

    f:SetScript("OnShow", function()
        Wizard:RenderStep()
        if f.nextBtn and f.liveBtn then
            if Wizard.step == STEP_COUNT then
                f.nextBtn:SetText(GB.L("WIZARD_FINISH_SIM"))
                f.liveBtn:Show()
            else
                f.nextBtn:SetText(GB.L("WIZARD_NEXT"))
                f.liveBtn:Hide()
            end
        end
    end)

    self.frame = f
    return f
end

function Wizard:MaybeShow()
    if not self:ShouldShow() then
        return
    end
    if self.frame and self.frame:IsShown() then
        return
    end
    local f = self:EnsureFrame()
    if not f then
        return
    end
    self.step = 1
    f:Show()
    if f.Raise then
        f:Raise()
    end
    self:RenderStep()
end

function Wizard:OnStepShown()
    local f = self.frame
    if not f or not f:IsShown() then
        return
    end
    if f.nextBtn and f.liveBtn then
        if self.step == STEP_COUNT then
            f.nextBtn:SetText(GB.L("WIZARD_FINISH_SIM"))
            f.liveBtn:Show()
        else
            f.nextBtn:SetText(GB.L("WIZARD_NEXT"))
            f.liveBtn:Hide()
        end
    end
end
