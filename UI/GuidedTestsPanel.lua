--- Guided in-game test walkthrough (Réglages › Diagnostics).

local GB = GuildBeacon
local Panel = {}
GB.UI.GuidedTestsPanel = Panel

local STEPS = { "seed", "assign", "dry", "export", "clear" }

local function W()
    return GB.UI and GB.UI.Widgets
end

local function GetHarness()
    return GB.Internal and GB.Internal.TestHarness
end

local function RefreshDashboard()
    local lite = GB.UI.DashboardLite
    if lite and lite.Refresh then
        lite:Refresh()
    end
    local dash = GB.UI.Dashboard
    if dash and dash.Refresh then
        dash:Refresh()
    end
end

function Panel:RunStep(stepId)
    local harness = GetHarness()
    if not harness then
        GB.API:Print(GB.L("SETTINGS_DIAG_UNAVAILABLE"))
        return
    end
    if stepId == "seed" and harness.SimulateWhisper then
        harness:SimulateWhisper("TestRecruit-Hyjal", "Apply: heal 720, dispo soirs.")
        GB.API:Print(GB.L("GUIDED_STEP_SEED_DONE"))
    elseif stepId == "assign" then
        local store = GB.Modules.Candidates and GB.Modules.Candidates.Store
        local ownership = GB.Modules.Candidates and GB.Modules.Candidates.Ownership
        if store and ownership then
            for key in pairs(store:GetPeople()) do
                ownership:AssignToMe(key)
                break
            end
        end
        GB.API:Print(GB.L("GUIDED_STEP_ASSIGN_DONE"))
    elseif stepId == "dry" and harness.DryTickBeacon then
        harness:DryTickBeacon()
        GB.API:Print(GB.L("GUIDED_STEP_DRY_DONE"))
    elseif stepId == "export" then
        local serializer = GB.Modules.Sync and GB.Modules.Sync.Serializer
        if serializer and serializer.ToJSON and C_ChatInfo and C_ChatInfo.CopyChatLine then
            local json = serializer:ToJSON()
            if json then
                C_ChatInfo.CopyChatLine(json)
                GB.API:Print(GB.L("GUIDED_STEP_EXPORT_DONE"))
            end
        else
            GB.API:Print(GB.L("EXPORT_FAIL"))
        end
    elseif stepId == "clear" and harness.ClearTestData then
        harness:ClearTestData()
        GB.API:Print(GB.L("GUIDED_STEP_CLEAR_DONE"))
    end
    local ui = GB.API:GetModuleConfig().ui
    ui.guidedTests = ui.guidedTests or {}
    ui.guidedTests[stepId] = true
    RefreshDashboard()
end

function Panel:Render(parent, opts)
    local widgets = W()
    if not parent or not widgets then
        return 0
    end
    opts = opts or {}
    local innerW = opts.innerW or 600
    local ui = GB.API:GetModuleConfig().ui
    ui.guidedTests = ui.guidedTests or {}

    local y = 0
    local function place(widget, h)
        widget:ClearAllPoints()
        widget:SetPoint("TOPLEFT", 0, y)
        y = y - (h or 22) - 6
    end

    local title = widgets:CreateGoldFontString(parent, 11)
    title:SetText(GB.L("GUIDED_TESTS_TITLE"))
    place(title, 16)

    local hint = widgets:CreateMutedFontString(parent)
    hint:SetWidth(innerW)
    hint:SetJustifyH("LEFT")
    hint:SetText(GB.L("GUIDED_TESTS_HINT"))
    place(hint, 32)

    local labels = {
        seed = "GUIDED_STEP_SEED",
        assign = "GUIDED_STEP_ASSIGN",
        dry = "GUIDED_STEP_DRY",
        export = "GUIDED_STEP_EXPORT",
        clear = "GUIDED_STEP_CLEAR",
    }
    for _, stepId in ipairs(STEPS) do
        local done = ui.guidedTests[stepId]
        local mark = done and "|cff45c4b0✓|r " or "○ "
        local row = widgets:CreateMutedFontString(parent)
        row:SetWidth(innerW - 120)
        row:SetJustifyH("LEFT")
        row:SetText(mark .. GB.L(labels[stepId]))
        place(row, 14)

        local btn = widgets:CreateButton(parent, 100, 22, GB.L("GUIDED_RUN"), function()
            Panel:RunStep(stepId)
        end, done and "ghost" or "primary")
        btn:ClearAllPoints()
        btn:SetPoint("TOPRIGHT", 0, y + 20)
        y = y - 4
    end

    return math.abs(y) + 8
end
