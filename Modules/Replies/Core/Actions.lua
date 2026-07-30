--- Build, prefill and send whisper replies from the dashboard.

local GB = GuildBeacon
GB.Modules.Replies = GB.Modules.Replies or {}
local Actions = {}
GB.Modules.Replies.Actions = Actions

local function GetTemplates()
    return GB.Modules.Replies and GB.Modules.Replies.Templates
end

local function GetWidgets()
    return GB.UI and GB.UI.Widgets
end

function Actions:BuildWhisper(personKey)
    local store = GB.Modules.Candidates and GB.Modules.Candidates.Store
    local person = store and store:GetPerson(personKey)
    local templates = GetTemplates()
    if not templates then
        return ""
    end
    local status = person and person.status or "new"
    local body = templates:ForStatus(status)
    return templates:Render(body, person or { key = personKey })
end

function Actions:SendReply(personKey, text)
    if not personKey or personKey == "" then
        return false
    end
    text = strtrim(text or "")
    if text == "" then
        return false
    end
    if InCombatLockdown and InCombatLockdown() then
        if GB.API then
            GB.API:Print(GB.L("REPLY_COMBAT_BLOCKED"))
        end
        return false
    end
    local ok = pcall(SendChatMessage, text, "WHISPER", nil, personKey)
    if not ok then
        if GB.API then
            GB.API:Print(GB.L("REPLY_SEND_FAIL"), personKey)
        end
        return false
    end
    local store = GB.Modules.Candidates and GB.Modules.Candidates.Store
    if store then
        store:AddMessage({
            channel = "whisper_out",
            from = personKey,
            body = text,
            at = time(),
            outbound = true,
            read = true,
        })
    end
    return true
end

function Actions:OpenReply(personKey)
    if not personKey or personKey == "" then
        return false
    end
    local widgets = GetWidgets()
    if not widgets or not widgets.OpenWhisper then
        return false
    end
    local body = self:BuildWhisper(personKey)
    widgets:OpenWhisper(personKey, body)
    return true
end
