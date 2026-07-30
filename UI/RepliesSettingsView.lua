--- Reply template editor by candidate status.

local GB = GuildBeacon
local View = {}
GB.UI.RepliesSettingsView = View

local STATUSES = { "new", "contacted", "trial", "accepted", "rejected" }

local function W()
    return GB.UI and GB.UI.Widgets
end

local function GetTemplates()
    return GB.Modules.Replies and GB.Modules.Replies.Templates
end

function View:Render(parent, opts)
    opts = opts or {}
    local widgets = W()
    local Templates = GetTemplates()
    if not parent or not widgets or not Templates then
        return 0
    end

    local innerW = opts.innerW or 600
    local onRefresh = opts.onRefreshPreview or function() end
    local cfg = Templates:GetConfig()
    cfg.templates = cfg.templates or {}

    local y = 0
    local title = widgets:CreateGoldFontString(parent, 12)
    title:SetPoint("TOPLEFT", 0, y)
    title:SetText(GB.L("REPLIES_SETTINGS_TITLE"))
    y = y - 22

    local hint = widgets:CreateMutedFontString(parent)
    hint:SetPoint("TOPLEFT", 0, y)
    hint:SetWidth(innerW)
    hint:SetJustifyH("LEFT")
    hint:SetText(GB.L("REPLIES_SETTINGS_HINT"))
    y = y - (hint:GetStringHeight() or 28) - 8

    for _, status in ipairs(STATUSES) do
        local label = widgets:CreateMutedFontString(parent)
        label:SetPoint("TOPLEFT", 0, y)
        label:SetText(widgets:StatusLabel(status))
        y = y - 16

        local box = widgets:CreateEditBox(parent, innerW, 22)
        box:SetPoint("TOPLEFT", 0, y)
        box:SetText(Templates:ForStatus(status))
        box:SetScript("OnTextChanged", function(self)
            cfg.templates[status] = self:GetText() or ""
            onRefresh()
        end)
        box:SetScript("OnEnterPressed", function(self)
            cfg.templates[status] = self:GetText() or ""
            self:ClearFocus()
        end)
        y = y - 30
    end

    return math.abs(y) + 8
end
