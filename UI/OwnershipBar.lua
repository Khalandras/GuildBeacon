--- Ownership and follow-up controls on candidate detail.

local GB = GuildBeacon
local Bar = {}
GB.UI.OwnershipBar = Bar

local function W()
    return GB.UI and GB.UI.Widgets
end

local function GetOwnership()
    return GB.Modules.Candidates and GB.Modules.Candidates.Ownership
end

local function GetStore()
    return GB.Modules.Candidates and GB.Modules.Candidates.Store
end

function Bar:ShowAssignMenu(anchor, personKey, onRefresh)
    local ownership = GetOwnership()
    if not ownership or not anchor or not personKey then
        return
    end
    local menuFrame = Bar._menuFrame
    if not menuFrame then
        menuFrame = CreateFrame("Frame", "GuildBeaconAssignMenu", UIParent, "UIDropDownMenuTemplate")
        Bar._menuFrame = menuFrame
    end
    local menuList = {
        {
            text = GB.L("ASSIGN_ME"),
            notCheckable = true,
            func = function()
                ownership:AssignToMe(personKey)
                if onRefresh then onRefresh() end
            end,
        },
        {
            text = GB.L("OWNER_CLEAR"),
            notCheckable = true,
            func = function()
                ownership:ClearOwner(personKey)
                if onRefresh then onRefresh() end
            end,
        },
    }
    local officers = ownership:ListGuildOfficers()
    local recent = ownership:ListRecentOwners(GetStore())
    local seen = {}
    for _, key in ipairs(officers) do
        seen[key] = true
    end
    for _, key in ipairs(recent) do
        if not seen[key] then
            seen[key] = true
            officers[#officers + 1] = key
        end
    end
    for _, officerKey in ipairs(officers) do
        menuList[#menuList + 1] = {
            text = officerKey,
            notCheckable = true,
            func = function()
                ownership:Assign(personKey, officerKey)
                if onRefresh then onRefresh() end
            end,
        }
    end
    EasyMenu(menuList, menuFrame, anchor, 0, 0, "MENU", 2)
end

function Bar:Render(parent, personKey, width, onRefresh)
    local widgets = W()
    local ownership = GetOwnership()
    local store = GetStore()
    if not parent or not widgets or not ownership or not store or not personKey then
        return 0
    end
    local person = store:GetPerson(personKey)
    if not person then
        return 0
    end

    if not parent._gbOwnerBar then
        parent._gbOwnerBar = CreateFrame("Frame", nil, parent)
        parent._gbOwnerBar.ownerText = widgets:CreateBodyFontString(parent._gbOwnerBar)
        parent._gbOwnerBar.btnAssignMe = widgets:CreateButton(parent._gbOwnerBar, 88, 22, GB.L("ASSIGN_ME"), nil, "ghost")
        parent._gbOwnerBar.btnAssignTo = widgets:CreateButton(parent._gbOwnerBar, 88, 22, GB.L("ASSIGN_TO"), nil, "ghost")
        parent._gbOwnerBar.btnFollowTomorrow = widgets:CreateButton(parent._gbOwnerBar, 72, 22, GB.L("FOLLOWUP_TOMORROW"), nil, "ghost")
        parent._gbOwnerBar.btnFollow3d = widgets:CreateButton(parent._gbOwnerBar, 40, 22, GB.L("FOLLOWUP_3D"), nil, "ghost")
    end
    local bar = parent._gbOwnerBar
    bar:SetSize(width or 300, 52)
    bar:Show()

    local ownerLabel
    if person.owner and person.owner ~= "" then
        ownerLabel = string.format(GB.L("OWNER_LABEL"), person.owner)
        if ownership:IsFollowUpDue(person) then
            ownerLabel = ownerLabel .. " · " .. GB.L("FOLLOWUP_DUE")
        elseif person.nextActionAt then
            ownerLabel = ownerLabel .. " · " .. date("%d/%m", person.nextActionAt)
        end
    else
        ownerLabel = GB.L("OWNER_NONE")
    end
    if person.source and person.source ~= "" then
        local srcKey = "SOURCE_" .. string.upper(person.source)
        local srcLabel = GB.L(srcKey)
        if srcLabel ~= srcKey then
            ownerLabel = ownerLabel .. " · " .. srcLabel
        end
    end
    bar.ownerText:SetPoint("TOPLEFT", 0, -2)
    bar.ownerText:SetWidth(width - 8)
    bar.ownerText:SetText(ownerLabel)

    bar.btnAssignMe:SetScript("OnClick", function()
        ownership:AssignToMe(personKey)
        if onRefresh then onRefresh() end
    end)
    bar.btnAssignMe:SetPoint("TOPLEFT", 0, -20)

    bar.btnAssignTo:SetScript("OnClick", function()
        Bar:ShowAssignMenu(bar.btnAssignTo, personKey, onRefresh)
    end)
    bar.btnAssignTo:SetPoint("LEFT", bar.btnAssignMe, "RIGHT", 4, 0)

    bar.btnFollowTomorrow:SetScript("OnClick", function()
        ownership:SetFollowUp(personKey, time() + 86400, "")
        if onRefresh then onRefresh() end
    end)
    bar.btnFollowTomorrow:SetPoint("LEFT", bar.btnAssignTo, "RIGHT", 8, 0)

    bar.btnFollow3d:SetScript("OnClick", function()
        ownership:SetFollowUp(personKey, time() + 3 * 86400, "")
        if onRefresh then onRefresh() end
    end)
    bar.btnFollow3d:SetPoint("LEFT", bar.btnFollowTomorrow, "RIGHT", 4, 0)

    return 52
end

function Bar:Hide(parent)
    if parent and parent._gbOwnerBar then
        parent._gbOwnerBar:Hide()
    end
end
