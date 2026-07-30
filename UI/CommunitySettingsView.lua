--- Officer community tools — polls, duo, bench roulette, co-play stats.

local GB = GuildBeacon
local View = {}
GB.UI.CommunitySettingsView = View

local function W()
    return GB.UI and GB.UI.Widgets
end

function View:Render(parent, opts)
    opts = opts or {}
    local widgets = W()
    if not parent or not widgets then
        return 0
    end
    local innerW = opts.innerW or 600
    local onRefresh = opts.onRefresh or function() end
    local gs = GB.Internal.GuildStore
    if gs and not gs:IsOfficer() then
        local locked = widgets:CreateMutedFontString(parent)
        locked:SetPoint("TOPLEFT", 0, 0)
        locked:SetWidth(innerW)
        locked:SetText(GB.L("COMMUNITY_OFFICER_ONLY"))
        return 24
    end

    local Polls = GB.Modules.Community and GB.Modules.Community.Polls
    local Pairing = GB.Modules.Community and GB.Modules.Community.Pairing
    local Roulette = GB.Modules.Roster and GB.Modules.Roster.BenchRoulette
    local CoPlay = GB.Modules.Sessions and GB.Modules.Sessions.CoPlay

    local y = 0
    local function advance(h)
        y = y - h - 6
    end
    local function place(widget, h)
        widget:ClearAllPoints()
        widget:SetPoint("TOPLEFT", 0, y)
        advance(h or 22)
    end

    local title = widgets:CreateGoldFontString(parent, 11)
    title:SetText(GB.L("COMMUNITY_SETTINGS_TITLE"))
    place(title, 16)

    local hint = widgets:CreateMutedFontString(parent)
    hint:SetWidth(innerW)
    hint:SetJustifyH("LEFT")
    hint:SetText(GB.L("COMMUNITY_SETTINGS_HINT"))
    place(hint, 28)

    local pollBox = widgets:CreateEditBox(parent, innerW - 80, 22)
    pollBox:SetText("")
    place(pollBox, 22)

    local pollBtn = widgets:CreateButton(parent, 72, 22, GB.L("POLL_CREATE"), function()
        if Polls then
            local q = pollBox:GetText() or ""
            if q ~= "" then
                Polls:Create(q)
                pollBox:SetText("")
                GB.API:Print(GB.L("POLL_CREATED"))
                onRefresh()
            end
        end
    end, "primary")
    pollBtn:ClearAllPoints()
    pollBtn:SetPoint("LEFT", pollBox, "RIGHT", 6, 0)

    local duoBtn = widgets:CreateButton(parent, 140, 24, GB.L("DUO_SUGGEST"), function()
        if Pairing then
            local s = Pairing:SuggestDuo()
            if s then
                GB.API:Print(GB.L("DUO_SUGGESTED"), s.a, s.b)
            else
                GB.API:Print(GB.L("DUO_NONE"))
            end
            onRefresh()
        end
    end, "ghost")
    place(duoBtn, 24)

    local latest = Pairing and Pairing:GetLatest()
    if latest then
        local duoFs = widgets:CreateMutedFontString(parent)
        duoFs:SetWidth(innerW)
        duoFs:SetJustifyH("LEFT")
        duoFs:SetText(string.format(GB.L("DUO_LATEST"), latest.a or "?", latest.b or "?"))
        place(duoFs, 14)
    end

    local benchBtn = widgets:CreateButton(parent, 160, 24, GB.L("BENCH_ROULETTE"), function()
        if Roulette then
            local pick = Roulette:Pick()
            if pick then
                if pick.anonymous then
                    -- message already printed
                else
                    GB.API:Print(GB.L("BENCH_PICKED"), pick.key)
                end
            else
                GB.API:Print(GB.L("BENCH_NONE"))
            end
            onRefresh()
        end
    end, "ghost")
    place(benchBtn, 24)

    local record = gs and gs:GetRecord()
    local community = record and record.community
    local profileComm = GB.API:GetProfile()
    profileComm.community = profileComm.community or {}
    local benchAnon = (community and community.benchRouletteAnonymous) or profileComm.community.benchRouletteAnonymous
    local cbBenchAnon = widgets:CreateCheckbox(parent, GB.L("BENCH_ANON_MODE"), benchAnon == true, function(c)
        if record and record.community then
            record.community.benchRouletteAnonymous = c
            if gs.TouchMeta then
                gs:TouchMeta()
            end
        else
            profileComm.community.benchRouletteAnonymous = c
        end
    end, innerW)
    place(cbBenchAnon, 22)

    local lastBench = Roulette and Roulette:GetLastPick()
    if lastBench then
        local benchFs = widgets:CreateMutedFontString(parent)
        benchFs:SetWidth(innerW)
        if Roulette:IsAnonymous() then
            benchFs:SetText(string.format(GB.L("BENCH_LAST_ANON"), lastBench.poolSize or "?"))
        else
            benchFs:SetText(string.format(GB.L("BENCH_LAST"), lastBench.key or "?"))
        end
        place(benchFs, 14)
    end

    if CoPlay then
        local coTitle = widgets:CreateGoldFontString(parent, 10)
        coTitle:SetText(GB.L("COPLAY_TITLE"))
        place(coTitle, 14)
        local pairs = CoPlay:GetTopPairs(4)
        if #pairs == 0 then
            local empty = widgets:CreateMutedFontString(parent)
            empty:SetWidth(innerW)
            empty:SetText(GB.L("COPLAY_EMPTY"))
            place(empty, 14)
        else
            for _, pair in ipairs(pairs) do
                local line = widgets:CreateMutedFontString(parent)
                line:SetWidth(innerW)
                line:SetText(string.format(GB.L("COPLAY_PAIR"), pair.a, pair.b, pair.count))
                place(line, 14)
            end
        end
    end

    return math.abs(y) + 8
end
