--- Sync / export settings panel.

local GB = GuildBeacon
local View = {}
GB.UI.SyncSettingsView = View

local function W()
    return GB.UI and GB.UI.Widgets
end

local function GetMeta()
    return GB.Modules.Sync and GB.Modules.Sync.KhalandrasMeta
end

local function GetSerializer()
    return GB.Modules.Sync and GB.Modules.Sync.Serializer
end

local function GetHandoff()
    return GB.Modules.Sync and GB.Modules.Sync.Handoff
end

local function GetCapsule()
    return GB.Modules.Sync and GB.Modules.Sync.Capsule
end

local function CopyJSON(json, okMsg)
    if json and C_ChatInfo and C_ChatInfo.CopyChatLine then
        C_ChatInfo.CopyChatLine(json)
        GB.API:Print(okMsg or GB.L("EXPORT_DONE"))
        return true
    end
    GB.API:Print(GB.L("EXPORT_FAIL"))
    return false
end

local function DoExport()
    local dlg = GB.UI.ExportHandoffDialog
    if dlg and dlg.ExportWithChecklist then
        dlg:ExportWithChecklist()
        return
    end
    local serializer = GetSerializer()
    local meta = GetMeta()
    local json = serializer and serializer:ToJSON()
    if CopyJSON(json, nil) and meta then
        meta:RecordExport()
        local label = serializer and serializer.GetSchemaLabel and serializer:GetSchemaLabel() or "v4"
        GB.API:Print(GB.L("EXPORT_DONE_SCHEMA"), label)
    end
end

function View:Render(parent, opts)
    local widgets = W()
    local meta = GetMeta()
    local serializer = GetSerializer()
    if not parent or not widgets or not meta then
        return 0
    end
    opts = opts or {}
    local innerW = opts.innerW or 640
    local onRefresh = opts.onRefresh

    local children = { parent:GetChildren() }
    for _, child in ipairs(children) do
        child:Hide()
        child:SetParent(nil)
    end

    local sync = meta:GetConfig()
    local y = -8

    local title = widgets:CreateGoldFontString(parent, 13)
    title:SetPoint("TOPLEFT", 12, y)
    title:SetText(GB.L("SYNC_PANEL_TITLE"))
    y = y - 28

    local schemaFs = widgets:CreateMutedFontString(parent)
    schemaFs:SetPoint("TOPLEFT", 12, y)
    local label = serializer and serializer.GetSchemaLabel and serializer:GetSchemaLabel() or "v3"
    schemaFs:SetText(string.format(GB.L("SYNC_SCHEMA_LABEL"), label))
    y = y - 22

    local days = meta:DaysSinceExport()
    local lastFs = widgets:CreateMutedFontString(parent)
    lastFs:SetPoint("TOPLEFT", 12, y)
    if days then
        lastFs:SetText(string.format(GB.L("SYNC_LAST_EXPORT"), days))
    else
        lastFs:SetText(GB.L("SYNC_LAST_EXPORT_NEVER"))
    end
    y = y - 28

    local khCb = widgets:CreateCheckbox(parent, GB.L("SYNC_KHALANDRAS_OPTIN"), sync.khalandrasOptIn, function(checked)
        sync.khalandrasOptIn = checked
        if onRefresh then
            onRefresh()
        end
    end)
    khCb:SetPoint("TOPLEFT", 12, y)
    y = y - 28

    local promoCb = widgets:CreateCheckbox(parent, GB.L("SYNC_PROMO_OPTIN"), sync.promoOptIn, function(checked)
        sync.promoOptIn = checked
    end)
    promoCb:SetPoint("TOPLEFT", 12, y)
    y = y - 28

    local remindCb = widgets:CreateCheckbox(parent, GB.L("SYNC_REMIND_ENABLE"), (sync.exportReminderDays or 0) > 0, function(checked)
        sync.exportReminderDays = checked and 3 or 0
    end)
    remindCb:SetPoint("TOPLEFT", 12, y)
    y = y - 32

    local urlFs = widgets:CreateMutedFontString(parent)
    urlFs:SetPoint("TOPLEFT", 12, y)
    urlFs:SetWidth(innerW - 24)
    urlFs:SetText(GB.L("SYNC_SITE_URL") .. ": " .. (meta:GetSiteImportUrl() or ""))
    y = y - 36

    local multiFs = widgets:CreateMutedFontString(parent)
    multiFs:SetPoint("TOPLEFT", 12, y)
    multiFs:SetWidth(innerW - 24)
    multiFs:SetJustifyH("LEFT")
    multiFs:SetText(GB.L("SYNC_MULTI_OFFICER_HINT"))
    y = y - 40

    local webBtn = widgets:CreateButton(parent, 160, 26, GB.L("SYNC_OPEN_WEB_IMPORT"), function()
        local url = meta:GetSiteImportUrl() or "https://khalandras.eu/guildbeacon/import"
        if ChatFrame1 and ChatFrame1.AddMessage then
            ChatFrame1:AddMessage("|cffd4af37GuildBeacon|r — " .. url)
        end
        GB.API:Print(GB.L("SYNC_WEB_IMPORT_CHAT"), url)
    end, "ghost")
    webBtn:SetPoint("TOPLEFT", 12, y)
    y = y - 34

    local appsView = GB.UI.ApplicationsView
    if appsView and appsView.RenderOfficerLoad then
        y = y - 34
        appsView:RenderOfficerLoad(parent, { innerW = innerW, y = y })
        y = y - 22
    end

    local exportBtn = widgets:CreateButton(parent, 120, 28, GB.L("SYNC_EXPORT_NOW"), function()
        DoExport()
        if onRefresh then
            onRefresh()
        end
    end, "primary")
    exportBtn:SetPoint("TOPLEFT", 12, y)
    y = y - 36

    local importBtn = widgets:CreateButton(parent, 120, 28, GB.L("SYNC_IMPORT_BTN"), function()
        if GB.UI.ImportDialog and GB.UI.ImportDialog.Open then
            GB.UI.ImportDialog:Open()
        end
    end)
    importBtn:SetPoint("LEFT", exportBtn, "RIGHT", 8, 0)
    y = y - 40

    local capsuleBtn = widgets:CreateButton(parent, 130, 28, GB.L("SYNC_EXPORT_CAPSULE"), function()
        local capsule = GetCapsule()
        if capsule then
            local json = C_EncodingUtil and C_EncodingUtil.SerializeJSON and C_EncodingUtil.SerializeJSON(capsule:Build())
            CopyJSON(json, GB.L("SYNC_CAPSULE_DONE"))
        end
    end, "ghost")
    capsuleBtn:SetPoint("TOPLEFT", 12, y)

    local handoffBtn = widgets:CreateButton(parent, 130, 28, GB.L("SYNC_EXPORT_HANDOFF"), function()
        local handoff = GetHandoff()
        if handoff and handoff.ToJSON then
            CopyJSON(handoff:ToJSON(), GB.L("SYNC_HANDOFF_DONE"))
        end
    end, "ghost")
    handoffBtn:SetPoint("LEFT", capsuleBtn, "RIGHT", 8, 0)
    widgets:SetTooltip(handoffBtn, GB.L("SYNC_EXPORT_HANDOFF"), GB.L("SYNC_HANDOFF_HINT"))
    y = y - 36

    return math.abs(y) + 16
end

View.DoExport = DoExport
