--- Whisper reply templates by candidate status.

local GB = GuildBeacon
local Templates = {}
GB.Modules.Replies = GB.Modules.Replies or {}
GB.Modules.Replies.Templates = Templates

local function DefaultBodies()
    if GetLocale and GetLocale() == "frFR" then
        return {
            new = "Salut ! Merci pour ton message. Quelle est ta spec et tes dispos raid / M+ ?",
            contacted = "Salut ! On a bien recu ton message. On te recontacte tres vite pour la suite.",
            trial = "Salut ! Pour ton essai, voici les infos : {guild}. Dis-moi si tu as des questions.",
            accepted = "Bienvenue dans la guilde ! On est ravis de t'avoir avec nous.",
            rejected = "Salut, merci pour ton interet. On ne peut pas donner suite pour l'instant, bonne continuation !",
            archived = "Salut !",
        }
    end
    return {
        new = "Hi! Thanks for reaching out. What is your spec and availability for raid / M+?",
        contacted = "Hi! We got your message and will follow up soon.",
        trial = "Hi! Here is info for your trial with {guild}. Let me know if you have questions.",
        accepted = "Welcome to the guild! Glad to have you with us.",
        rejected = "Hi, thanks for your interest. We cannot move forward right now — best of luck!",
        archived = "Hi!",
    }
end

function Templates:GetConfig()
    local cfg = GB.API:GetModuleConfig().replies or {}
    cfg.templates = cfg.templates or {}
    return cfg
end

function Templates:ForStatus(status)
    local cfg = self:GetConfig()
    local custom = cfg.templates[status]
    if custom and custom ~= "" then
        return custom
    end
    local defaults = DefaultBodies()
    return defaults[status] or defaults.new
end

function Templates:Render(body, person)
    if not body then
        return ""
    end
    person = person or {}
    local CampaignTemplates = GB.Modules.Campaigns and GB.Modules.Campaigns.Templates
    local globalConfig = GB.Modules.Campaigns and GB.Modules.Campaigns.Store and GB.Modules.Campaigns.Store:GetGlobal()
    local guild
    if CampaignTemplates and CampaignTemplates.ResolveGuildName then
        guild = CampaignTemplates.ResolveGuildName(globalConfig)
    else
        guild = GetGuildInfo("player") or ""
    end
    local player = UnitName("player") or ""
    body = body:gsub("{name}", person.name or person.key or "")
    body = body:gsub("{key}", person.key or "")
    body = body:gsub("{guild}", guild)
    body = body:gsub("{player}", player)
    body = body:gsub("{status}", person.status or "new")
    local rio = person.rio and person.rio.score or 0
    body = body:gsub("{rio}", tostring(rio))
    local rec = GB.API:GetModuleConfig().recruitment or {}
    local discord = (rec.discordInviteUrl or ""):match("^%s*(.-)%s*$") or ""
    body = body:gsub("{discord}", discord)
    return body
end
