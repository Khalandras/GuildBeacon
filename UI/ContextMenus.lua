--- Shared context menus for dashboard list rows.

local GB = GuildBeacon
local Menus = {}
GB.UI.ContextMenus = Menus

local menuFrame

local function EnsureMenuFrame()
    if menuFrame then
        return menuFrame
    end
    menuFrame = CreateFrame("Frame", "GuildBeaconContextMenu", UIParent, "UIDropDownMenuTemplate")
    return menuFrame
end

function Menus:ShowTriageMenu(anchor, handlers)
    if not anchor or not handlers then
        return
    end
    local frame = EnsureMenuFrame()
    local function Initialize(_, level)
        if level ~= 1 then
            return
        end
        local info = UIDropDownMenu_CreateInfo()
        if handlers.onMarkRead then
            info.text = GB.L("MENU_MARK_READ")
            info.notCheckable = true
            info.func = handlers.onMarkRead
            UIDropDownMenu_AddButton(info)
        end
        if handlers.onArchive then
            info = UIDropDownMenu_CreateInfo()
            info.text = GB.L("MENU_ARCHIVE")
            info.notCheckable = true
            info.func = handlers.onArchive
            UIDropDownMenu_AddButton(info)
        end
        if handlers.onPipeline then
            info = UIDropDownMenu_CreateInfo()
            info.text = GB.L("MENU_OPEN_PIPELINE")
            info.notCheckable = true
            info.func = handlers.onPipeline
            UIDropDownMenu_AddButton(info)
        end
        if handlers.onCopy then
            info = UIDropDownMenu_CreateInfo()
            info.text = GB.L("MENU_COPY_NAME")
            info.notCheckable = true
            info.func = handlers.onCopy
            UIDropDownMenu_AddButton(info)
        end
    end
    UIDropDownMenu_Initialize(frame, Initialize, "MENU")
    ToggleDropDownMenu(1, nil, frame, anchor, 0, 0)
end
