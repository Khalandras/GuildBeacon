--- Chat channel helpers — guild/say/yell and joined channels (/1, /2, …).

local GB = GuildBeacon
local Channels = {}
GB.Modules.Campaigns.Channels = Channels

local BUILTIN_LABELS = {
    guild = "CHANNEL_GUILD",
    say = "CHANNEL_SAY",
    yell = "CHANNEL_YELL",
}

local discovered = {}
local eventFrame

local function L(key, fallback)
    if GB.L then
        return GB.L(key)
    end
    return fallback or key
end

local function ChannelNamesEqual(a, b)
    if not a or not b then
        return false
    end
    if strcmputf8i then
        return strcmputf8i(a, b) == 0
    end
    return strlower(a) == strlower(b)
end

local function RememberChannel(channelId, name)
    channelId = tonumber(channelId)
    if channelId and channelId > 0 and name and name ~= "" then
        discovered[channelId] = name
        return true
    end
    return false
end

--- Retail GetChannelList returns id, name, disabled triplets (not name/id pairs).
local function ForEachJoinedChannel(callback)
    if not GetChannelList then
        return
    end
    local list = { GetChannelList() }
    for i = 1, #list, 3 do
        local channelId = tonumber(list[i])
        local name = list[i + 1]
        local disabled = list[i + 2]
        if channelId and name and name ~= "" then
            callback(channelId, name, disabled)
        end
    end
end

function Channels:SyncDiscoveredFromAPI()
    local fresh = {}
    ForEachJoinedChannel(function(channelId, name)
        if RememberChannel(channelId, name) then
            fresh[channelId] = true
        end
    end)

    if GetNumDisplayChannels and GetChannelDisplayInfo then
        local n = GetNumDisplayChannels()
        for i = 1, n do
            local name, header, _, channelNumber = GetChannelDisplayInfo(i)
            if not header and name and channelNumber and channelNumber > 0 then
                local channelId = self:ResolveChannelIdByName(name) or channelNumber
                RememberChannel(channelId, name)
                fresh[channelId] = true
            end
        end
    end

    local maxFrames = NUM_CHAT_WINDOWS or 10
    for i = 1, maxFrames do
        local cf = _G["ChatFrame" .. i]
        if cf and cf.channelList then
            for channelId, name in pairs(cf.channelList) do
                if RememberChannel(channelId, name) then
                    fresh[channelId] = true
                end
            end
        end
    end

    for channelId in pairs(discovered) do
        if not fresh[channelId] then
            discovered[channelId] = nil
        end
    end
end

function Channels:Init()
    if eventFrame then
        return
    end
    eventFrame = CreateFrame("Frame")
    eventFrame:RegisterEvent("CHAT_MSG_CHANNEL_NOTICE")
    eventFrame:RegisterEvent("CHANNEL_UI_UPDATE")
    eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
    eventFrame:SetScript("OnEvent", function(_, event, text, _, _, channelName, _, _, _, channelId)
        if event == "CHANNEL_UI_UPDATE" or event == "PLAYER_ENTERING_WORLD" then
            Channels:SyncDiscoveredFromAPI()
            Channels:RemapAllCampaignChannels()
            return
        end
        if event ~= "CHAT_MSG_CHANNEL_NOTICE" then
            return
        end
        local id = tonumber(channelId)
        if not id or id <= 0 then
            return
        end
        local name = channelName
        if (not name or name == "") and type(text) == "string" then
            name = text:match("^%d+%.%s*(.+)$") or text
        end
        RememberChannel(id, name)
    end)
    self:SyncDiscoveredFromAPI()
    self:RemapAllCampaignChannels()
end

function Channels:Shutdown()
    if not eventFrame then
        return
    end
    eventFrame:UnregisterAllEvents()
    eventFrame:SetScript("OnEvent", nil)
    eventFrame = nil
end

function Channels:JoinZoneDefaults()
    if not EnumerateServerChannels then
        return
    end
    local available = { EnumerateServerChannels() }
    local function alreadyJoined(name)
        local found
        ForEachJoinedChannel(function(_, chName)
            if chName == name then
                found = true
            end
        end)
        return found
    end
    local function tryJoin(name)
        if not name or name == "" or alreadyJoined(name) then
            return
        end
        if JoinPermanentChannel then
            pcall(JoinPermanentChannel, name)
        elseif JoinChannelByName then
            pcall(JoinChannelByName, name)
        end
    end
    for _, name in ipairs(available) do
        tryJoin(name)
    end
end

function Channels:RefreshDiscovery(joinZoneChannels)
    self:Init()
    if joinZoneChannels then
        self:JoinZoneDefaults()
    end
    self:SyncDiscoveredFromAPI()
    self:RemapAllCampaignChannels()
    if joinZoneChannels and C_Timer and C_Timer.After then
        C_Timer.After(0.4, function()
            Channels:SyncDiscoveredFromAPI()
            Channels:RemapAllCampaignChannels()
            if GB.API and GB.API.DispatchInternal then
                GB.API:DispatchInternal("GUILDBEACON_CHANNELS_UPDATED")
            end
        end)
    end
end

function Channels:IsBuiltin(token)
    return token == "guild" or token == "say" or token == "yell"
end

function Channels:ParseChannelId(token)
    if type(token) ~= "string" then
        return nil
    end
    return tonumber(token:match("^channel:(%d+)$"))
end

function Channels:MakeToken(channelId)
    return "channel:" .. tostring(channelId)
end

function Channels:ResolveChannelIdByName(name)
    if not name or name == "" then
        return nil
    end
    local found
    ForEachJoinedChannel(function(channelId, chName)
        if ChannelNamesEqual(chName, name) then
            found = channelId
        end
    end)
    if found then
        return found
    end
    if GetChannelName then
        local id = select(1, GetChannelName(name))
        if id and id > 0 then
            return id
        end
    end
    return nil
end

function Channels:GetDisplayNumberForName(name, channelId)
    if GetNumDisplayChannels and GetChannelDisplayInfo and name then
        for i = 1, GetNumDisplayChannels() do
            local dName, header, _, channelNumber = GetChannelDisplayInfo(i)
            if not header and dName and channelNumber and channelNumber > 0 then
                if ChannelNamesEqual(dName, name) then
                    return channelNumber
                end
            end
        end
    end
    if channelId then
        local idx = 0
        local display
        ForEachJoinedChannel(function(id)
            idx = idx + 1
            if id == channelId then
                display = idx
            end
        end)
        return display
    end
    return nil
end

function Channels:ResolveSendChannelId(channelId, name)
    name = name or self:FindJoinedName(channelId)
    if name and name ~= "" and GetChannelName then
        local sendId = select(1, GetChannelName(name))
        if sendId and sendId > 0 then
            return sendId
        end
    end
    if channelId and GetChannelName then
        local _, chName = GetChannelName(channelId)
        if chName and chName ~= "" then
            return channelId
        end
    end
    return channelId
end

function Channels:RemapLegacyToken(token)
    local oldId = self:ParseChannelId(token)
    if not oldId then
        return token
    end
    if GetNumDisplayChannels and GetChannelDisplayInfo then
        for i = 1, GetNumDisplayChannels() do
            local name, header, _, channelNumber = GetChannelDisplayInfo(i)
            if not header and name and channelNumber == oldId then
                local realId = self:ResolveChannelIdByName(name)
                if realId then
                    return self:MakeToken(realId)
                end
            end
        end
    end
    if GetChannelName then
        local _, chName = GetChannelName(oldId)
        if chName and chName ~= "" then
            local resolved = self:ResolveChannelIdByName(chName)
            if resolved then
                return self:MakeToken(resolved)
            end
        end
    end
    return token
end

function Channels:RemapCampaignChannels(campaign)
    if not campaign or not campaign.channels then
        return
    end
    for i, token in ipairs(campaign.channels) do
        campaign.channels[i] = self:RemapLegacyToken(token)
    end
end

function Channels:RemapAllCampaignChannels()
    local store = GB.Modules.Campaigns and GB.Modules.Campaigns.Store
    local config = store and store:GetGlobal()
    if not config or not config.list then
        return
    end
    for _, campaign in ipairs(config.list) do
        self:RemapCampaignChannels(campaign)
    end
end

function Channels:FindJoinedName(channelId)
    if not channelId then
        return nil
    end
    channelId = tonumber(channelId)
    ForEachJoinedChannel(function(id, name)
        if id == channelId and name and name ~= "" then
            RememberChannel(channelId, name)
        end
    end)
    if discovered[channelId] then
        return discovered[channelId]
    end
    if GetChannelName then
        local _, name = GetChannelName(channelId)
        if name and name ~= "" then
            RememberChannel(channelId, name)
            return name
        end
    end
    local found
    ForEachJoinedChannel(function(id, name)
        if id == channelId then
            found = name
        end
    end)
    if found then
        RememberChannel(channelId, found)
    end
    return found
end

function Channels:FormatLabel(token)
    if not token or token == "" then
        return "?"
    end
    if token == "guild" then
        local TemplatesMod = GB.Modules.Campaigns and GB.Modules.Campaigns.Templates
        local Store = GB.Modules.Campaigns and GB.Modules.Campaigns.Store
        if TemplatesMod and TemplatesMod.ResolveGuildName and Store then
            local name = TemplatesMod.ResolveGuildName(Store:GetGlobal())
            if name and name ~= "" then
                return name
            end
        end
    end
    local labelKey = BUILTIN_LABELS[token]
    if labelKey then
        return L(labelKey, token)
    end
    local channelId = self:ParseChannelId(token)
    if channelId then
        local name = self:FindJoinedName(channelId) or L("CHANNEL_JOINED", "joined")
        local displayNum = self:GetDisplayNumberForName(name, channelId) or channelId
        return string.format("/%d %s", displayNum, name)
    end
    return tostring(token)
end

local function AddOption(opts, seen, token, label, channelId, name)
    if not token or seen[token] then
        return
    end
    seen[token] = true
    opts[#opts + 1] = {
        token = token,
        label = label,
        channelId = channelId,
        name = name,
    }
end

function Channels:CollectFromDisplayChannels(opts, seen)
    if not GetNumDisplayChannels or not GetChannelDisplayInfo then
        return
    end
    local n = GetNumDisplayChannels()
    for i = 1, n do
        local name, header, _, channelNumber = GetChannelDisplayInfo(i)
        if not header and name and channelNumber and channelNumber > 0 then
            local channelId = self:ResolveChannelIdByName(name)
            if channelId then
                local token = self:MakeToken(channelId)
                AddOption(opts, seen, token, string.format("/%d %s", channelNumber, name), channelId, name)
            end
        end
    end
end

function Channels:CollectFromChannelList(opts, seen)
    ForEachJoinedChannel(function(channelId, name)
        local token = self:MakeToken(channelId)
        local displayNum = self:GetDisplayNumberForName(name, channelId) or channelId
        AddOption(opts, seen, token, string.format("/%d %s", displayNum, name), channelId, name)
    end)
end

function Channels:CollectFromDiscovered(opts, seen)
    for channelId, name in pairs(discovered) do
        local token = self:MakeToken(channelId)
        local displayNum = self:GetDisplayNumberForName(name, channelId) or channelId
        AddOption(opts, seen, token, string.format("/%d %s", displayNum, name), channelId, name)
    end
end

function Channels:GetBuiltinOptions()
    local opts = {}
    if IsInGuild and IsInGuild() then
        opts[#opts + 1] = { token = "guild", label = self:FormatLabel("guild") }
    end
    opts[#opts + 1] = { token = "say", label = L("CHANNEL_SAY", "Say") }
    opts[#opts + 1] = { token = "yell", label = L("CHANNEL_YELL", "Yell") }
    return opts
end

function Channels:GetJoinedOptions()
    self:SyncDiscoveredFromAPI()
    local opts = {}
    local seen = {}
    self:CollectFromChannelList(opts, seen)
    self:CollectFromDisplayChannels(opts, seen)
    table.sort(opts, function(a, b)
        return (a.channelId or 999) < (b.channelId or 999)
    end)
    return opts
end

function Channels:GetAllOptions()
    local all = {}
    for _, opt in ipairs(self:GetBuiltinOptions()) do
        all[#all + 1] = opt
    end
    for _, opt in ipairs(self:GetJoinedOptions()) do
        all[#all + 1] = opt
    end
    return all
end

function Channels:HasToken(campaign, token)
    if not campaign or not token then
        return false
    end
    for _, ch in ipairs(campaign.channels or {}) do
        if ch == token then
            return true
        end
    end
    return false
end

function Channels:ToggleToken(campaign, token, enabled)
    if not campaign or not token then
        return
    end
    local channels = campaign.channels or {}
    local idx
    for i, ch in ipairs(channels) do
        if ch == token then
            idx = i
            break
        end
    end
    if enabled and not idx then
        channels[#channels + 1] = token
    elseif not enabled and idx then
        table.remove(channels, idx)
    end
    campaign.channels = channels
end

function Channels:Send(token, message)
    if not token or not message then
        return false
    end
    if token == "guild" then
        if not IsInGuild or not IsInGuild() then
            return false
        end
        return pcall(SendChatMessage, message, "GUILD")
    end
    if token == "say" then
        return pcall(SendChatMessage, message, "SAY")
    end
    if token == "yell" then
        return pcall(SendChatMessage, message, "YELL")
    end
    local channelId = self:ParseChannelId(token)
    if channelId then
        local name = self:FindJoinedName(channelId)
        local sendId = self:ResolveSendChannelId(channelId, name)
        if not sendId or sendId <= 0 then
            return false
        end
        if C_ChatInfo and C_ChatInfo.SendChatMessage then
            return pcall(C_ChatInfo.SendChatMessage, message, "CHANNEL", nil, sendId)
        end
        return pcall(SendChatMessage, message, "CHANNEL", nil, sendId)
    end
    return false
end

function Channels:PreviewPrefix(campaign)
    local list = campaign and campaign.channels or {}
    if #list == 0 then
        return ""
    end
    if campaign.rotateChannels and #list > 1 then
        return string.format("[%s]", L("CHANNEL_ROTATE", "rotate"))
    end
    return string.format("[%s] ", self:FormatLabel(list[1]))
end
