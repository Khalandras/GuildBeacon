--- Tag pills row for candidate detail panels.

local GB = GuildBeacon
local DetailTags = {}
GB.UI.DetailTags = DetailTags

local popupsReady = false

local function W()
    return GB.UI and GB.UI.Widgets
end

local function GetStore()
    return GB.Modules.Candidates and GB.Modules.Candidates.Store
end

local function ClearBar(bar)
    if not bar then
        return
    end
    local children = { bar:GetChildren() }
    for _, child in ipairs(children) do
        child:Hide()
        child:SetParent(nil)
    end
end

function DetailTags:EnsurePopups()
    if popupsReady then
        return
    end
    popupsReady = true
    StaticPopupDialogs.GUILDBEACON_ADD_TAG = {
        text = GB.L("POPUP_ADD_TAG"),
        button1 = GB.L("POPUP_CONFIRM"),
        button2 = GB.L("POPUP_CANCEL"),
        hasEditBox = 1,
        maxLetters = 24,
        OnShow = function(self, data)
            self.personKey = data
            if self.editBox then
                self.editBox:SetText("")
            end
        end,
        OnAccept = function(self)
            local store = GetStore()
            local key = self.personKey
            local tag = self.editBox and strtrim(self.editBox:GetText() or "") or ""
            if store and key and tag ~= "" then
                store:AddTag(key, tag)
            end
            if self.onRefresh then
                self.onRefresh()
            end
        end,
        timeout = 0,
        whileDead = true,
        hideOnEscape = true,
        preferredIndex = 3,
    }
end

function DetailTags:ShowAddTag(personKey, onRefresh)
    self:EnsurePopups()
    local dialog = StaticPopup_Show("GUILDBEACON_ADD_TAG", nil, nil, personKey)
    if dialog then
        dialog.onRefresh = onRefresh
    end
end

function DetailTags:Render(bar, personKey, maxWidth, onRefresh)
    local widgets = W()
    local store = GetStore()
    if not bar or not widgets or not store or not personKey then
        return 0
    end
    ClearBar(bar)
    maxWidth = maxWidth or 280

    local label = widgets:CreateMutedFontString(bar)
    label:SetPoint("LEFT", 0, 0)
    label:SetText(GB.L("DETAIL_TAGS"))

    local x = 42
    local rowH = 22
    for _, tag in ipairs(store:GetTags(personKey)) do
        local pill = widgets:CreateTagPill(bar, tag, function()
            store:RemoveTag(personKey, tag)
            if onRefresh then
                onRefresh()
            end
        end)
        local pw = pill:GetWidth()
        if x + pw > maxWidth then
            x = 42
            rowH = rowH + 24
        end
        pill:SetPoint("TOPLEFT", x, -(rowH - 20))
        x = x + pw + 4
    end

    local addW = 52
    if x + addW > maxWidth then
        x = 42
        rowH = rowH + 24
    end
    local addBtn = widgets:CreateButton(bar, addW, 20, GB.L("BTN_ADD_TAG"), function()
        DetailTags:ShowAddTag(personKey, onRefresh)
    end, "ghost")
    addBtn:SetPoint("TOPLEFT", x, -(rowH - 20))

    return rowH
end
