--- Chat-style message thread for candidate detail panel.

local GB = GuildBeacon
local Thread = {}
GB.UI.DetailThread = Thread

local WHITE_TEX = "Interface\\Buttons\\WHITE8X8"

local function W()
    return GB.UI and GB.UI.Widgets
end

local function Token(name)
    local widgets = W()
    if widgets and widgets.RGB then
        return widgets:RGB(name)
    end
    return 0.5, 0.5, 0.5, 1
end

local function SetBubbleBg(tex, tokenName, alpha)
    if not tex then
        return
    end
    tex:SetTexture(WHITE_TEX)
    local r, g, b = Token(tokenName)
    tex:SetVertexColor(r, g, b)
    if tex.SetAlpha then
        tex:SetAlpha(alpha or 1)
    end
end

local function ClearChildren(parent)
    if not parent then
        return
    end
    local children = { parent:GetChildren() }
    for _, child in ipairs(children) do
        child:Hide()
        child:SetParent(nil)
    end
end

local function SortMessages(messages)
    local sorted = {}
    for _, msg in ipairs(messages or {}) do
        sorted[#sorted + 1] = msg
    end
    table.sort(sorted, function(a, b)
        return (a.at or 0) < (b.at or 0)
    end)
    return sorted
end

function Thread:Render(parent, messages, width, opts)
    opts = opts or {}
    local widgets = W()
    if not parent or not widgets then
        return 40
    end
    width = width or 280
    ClearChildren(parent)

    local sorted = SortMessages(messages)
    if #sorted == 0 then
        local empty = widgets:CreateMutedFontString(parent)
        empty:SetWidth(width - 8)
        empty:SetPoint("TOPLEFT", 4, -8)
        empty:SetJustifyH("LEFT")
        empty:SetText(opts.emptyText or GB.L("DETAIL_THREAD_EMPTY"))
        return math.max(40, (empty:GetStringHeight() or 20) + 16)
    end

    local y = -4
    local gap = 6
    local bubbleW = width - 16
    for _, msg in ipairs(sorted) do
        local outbound = msg.outbound == true
        local prefix = outbound and GB.L("MSG_YOU_PREFIX") or GB.L("MSG_THEM_PREFIX")
        local timeStr = date("%d/%m %H:%M", msg.at or time())
        local body = msg.body or ""

        local bubble = CreateFrame("Frame", nil, parent)
        bubble:SetWidth(bubbleW)

        local bg = bubble:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        if outbound then
            SetBubbleBg(bg, "wine", 0.35)
        else
            SetBubbleBg(bg, "bgElevated", 0.95)
        end

        local header = widgets:CreateMutedFontString(bubble)
        header:SetWidth(bubbleW - 16)
        if outbound then
            header:SetPoint("TOPRIGHT", -8, -6)
            header:SetJustifyH("RIGHT")
            header:SetText(string.format("%s  ·  |cffb794f6%s|r", timeStr, prefix))
        else
            header:SetPoint("TOPLEFT", 8, -6)
            header:SetJustifyH("LEFT")
            header:SetText(string.format("|cffd4af37%s|r  ·  %s", prefix, timeStr))
        end

        local bodyFs = widgets:CreateBodyFontString(bubble)
        bodyFs:SetWidth(bubbleW - 16)
        bodyFs:SetJustifyV("TOP")
        if outbound then
            bodyFs:SetPoint("TOPRIGHT", -8, -22)
            bodyFs:SetJustifyH("RIGHT")
        else
            bodyFs:SetPoint("TOPLEFT", 8, -22)
            bodyFs:SetJustifyH("LEFT")
        end
        bodyFs:SetText(body)

        local bodyH = math.max(14, bodyFs:GetStringHeight() or 14)
        local bubbleH = bodyH + 30
        bubble:SetHeight(bubbleH)
        if outbound then
            bubble:SetPoint("TOPRIGHT", -4, y)
        else
            bubble:SetPoint("TOPLEFT", 4, y)
        end
        y = y - bubbleH - gap
    end

    local totalH = math.abs(y) + 8
    parent:SetHeight(totalH)
    return totalH
end
