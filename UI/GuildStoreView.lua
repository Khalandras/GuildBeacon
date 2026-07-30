--- Guild store status panel (multi-officer data).

local GB = GuildBeacon
local View = {}
GB.UI.GuildStoreView = View

local function W()
    return GB.UI and GB.UI.Widgets
end

function View:Render(parent, opts)
    opts = opts or {}
    local widgets = W()
    local gs = GB.Internal.GuildStore
    if not parent or not widgets or not gs then
        return 0
    end
    local innerW = opts.innerW or 600
    local profile = GB.API:GetProfile()
    local status = gs:GetStatus()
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
    title:SetText(GB.L("GUILDSTORE_TITLE"))
    place(title, 16)

    local cb = widgets:CreateCheckbox(parent, GB.L("GUILDSTORE_ENABLE"), profile.useGuildStore ~= false, function(checked)
        profile.useGuildStore = checked
        if checked then
            gs:MigrateProfile(profile)
        end
        if opts.onRefresh then
            opts.onRefresh()
        end
    end)
    place(cb, 22)

    if status.inGuild then
        local keyFs = widgets:CreateMutedFontString(parent)
        keyFs:SetWidth(innerW)
        keyFs:SetJustifyH("LEFT")
        keyFs:SetText(string.format(GB.L("GUILDSTORE_KEY"), status.guildKey or "?"))
        place(keyFs, 14)

        if status.updatedBy then
            local metaFs = widgets:CreateMutedFontString(parent)
            metaFs:SetWidth(innerW)
            metaFs:SetJustifyH("LEFT")
            metaFs:SetText(string.format(GB.L("GUILDSTORE_META"),
                status.updatedBy or "?",
                status.updatedAt and date("%Y-%m-%d %H:%M", status.updatedAt) or "—"))
            place(metaFs, 14)
        end
    else
        local noGuild = widgets:CreateMutedFontString(parent)
        noGuild:SetWidth(innerW)
        noGuild:SetText(GB.L("GUILDSTORE_NO_GUILD"))
        place(noGuild, 14)
    end

    local hint = widgets:CreateMutedFontString(parent)
    hint:SetWidth(innerW)
    hint:SetJustifyH("LEFT")
    hint:SetText(GB.L("GUILDSTORE_HINT"))
    place(hint, 28)

    return math.abs(y) + 8
end
