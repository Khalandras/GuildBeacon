--- Aggregate data for pre-raid brief.

local GB = GuildBeacon
GB.Modules.Brief = GB.Modules.Brief or {}
local Collector = {}
GB.Modules.Brief.Collector = Collector

function Collector:Build()
    local out = {
        trials = {},
        needs = "",
        needsShort = "",
        absent = {},
        brb = {},
        availability = { yes = 0, maybe = 0, no = 0 },
        sessionsActive = 0,
        focus = {},
    }

    local candStore = GB.Modules.Candidates and GB.Modules.Candidates.Store
    if candStore and candStore.GetPeople then
        for key, person in pairs(candStore:GetPeople()) do
            if person.status == "trial" then
                out.trials[#out.trials + 1] = key
            end
        end
    end

    local campStore = GB.Modules.Campaigns and GB.Modules.Campaigns.Store
    local lineup = GB.Modules.Campaigns and GB.Modules.Campaigns.LineupTonight
    if campStore and lineup then
        local global = campStore:GetGlobal()
        if global then
            out.needs = lineup:GetNeedsList(global)
            out.needsShort = lineup:GetNeedsShort(global)
        end
    end

    local avail = GB.Modules.Roster and GB.Modules.Roster.Availability
    if avail then
        out.availability = avail:CountByStatus()
        out.absent = avail:GetAbsentMembers()
    end

    local brb = GB.Modules.Roster and GB.Modules.Roster.Brb
    if brb then
        out.brb = brb:ListBrbTonight()
    end

    local sessions = GB.Modules.Sessions and GB.Modules.Sessions.Store
    if sessions then
        out.sessionsActive = sessions:CountActive()
    end

    local community = GB.Modules.Community and GB.Modules.Community.Store
    if community then
        out.focus = community:GetFocus()
    end

    return out
end
