--- Rotating officer contact for campaign placeholders {contact}.

local GB = GuildBeacon
local Guardian = {}
GB.Modules.Campaigns.Guardian = Guardian

function Guardian:ResolveContact(globalConfig)
    globalConfig = globalConfig or GB.Modules.Campaigns.Store:GetGlobal()
    local g = globalConfig.guardian
    if g and g.enabled and g.officers and #g.officers > 0 then
        local idx = g.index or 1
        if idx < 1 or idx > #g.officers then
            idx = 1
        end
        return g.officers[idx]
    end
    if globalConfig.contact and globalConfig.contact ~= "" then
        return globalConfig.contact
    end
    return UnitName("player") or ""
end

function Guardian:Advance(globalConfig)
    globalConfig = globalConfig or GB.Modules.Campaigns.Store:GetGlobal()
    local g = globalConfig.guardian
    if not g or not g.enabled or not g.officers or #g.officers < 2 then
        return
    end
    g.index = ((g.index or 1) % #g.officers) + 1
end

function Guardian:ParseOfficersList(text)
    local list = {}
    for part in string.gmatch(text or "", "[^,;]+") do
        part = strtrim(part)
        if part ~= "" then
            list[#list + 1] = part
        end
    end
    return list
end

function Guardian:FormatOfficersList(officers)
    return table.concat(officers or {}, ", ")
end
