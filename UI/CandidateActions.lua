--- Close / reject candidate actions.

local GB = GuildBeacon
local Actions = {}
GB.UI.CandidateActions = Actions

local menuFrame

local function GetStore()
    return GB.Modules.Candidates and GB.Modules.Candidates.Store
end

function Actions:ShowCloseMenu(anchor, personKey, onRefresh)
    if not personKey or not anchor then
        return
    end
    local store = GetStore()
    if not store then
        return
    end
    local person = store:GetPerson(personKey)
    if not person then
        return
    end

    menuFrame = menuFrame or CreateFrame("Frame", "GuildBeaconCloseMenu", UIParent, "UIDropDownMenuTemplate")
    local menuList = {
        { text = GB.L("CLOSE_REJECT"), notCheckable = true, func = function()
            store:CloseCandidate(personKey, "reject", "bad_fit")
            if onRefresh then onRefresh() end
        end },
        { text = GB.L("CLOSE_GHOST"), notCheckable = true, func = function()
            store:CloseCandidate(personKey, "ghost", "ghost")
            if onRefresh then onRefresh() end
        end },
    }
    if person.status == "accepted" or person.status == "trial" then
        table.insert(menuList, 1, {
            text = GB.L("CLOSE_ARCHIVE"),
            notCheckable = true,
            func = function()
                if person.status == "trial" then
                    store:SetStatus(personKey, "accepted")
                end
                store:CloseCandidate(personKey, "archive_accepted", "")
                if onRefresh then onRefresh() end
            end,
        })
    end
    EasyMenu(menuList, menuFrame, anchor, 0, 0, "MENU", 2)
end
