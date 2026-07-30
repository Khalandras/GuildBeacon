--- GB-WIDGETS-BUILD 20260630B
--- Nox design system for GuildBeacon (no BackdropTemplate).

local GB = GuildBeacon
local WHITE_TEX = "Interface\\Buttons\\WHITE8X8"

local Widgets = {}
GB.UI = GB.UI or {}
GB.UI.Widgets = Widgets
GB.WIDGETS_BUILD = "20260624H"

local DASHBOARD_FRAME_NAMES = {
    "GuildBeaconDashboard",
    "GuildBeaconOfficerUI",
    "GuildBeaconDashboardLite",
}

local function Hex(hex)
    hex = (hex or ""):gsub("#", "")
    if #hex < 6 then
        return 0, 0, 0
    end
    return tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255
end

local function ColorToken(hex, alpha)
    local r, g, b = Hex(hex)
    return { r, g, b, alpha or 1 }
end

local function Token(name)
    local t = Widgets.TOKENS[name] or Widgets.TOKENS.bgPrimary
    return t[1], t[2], t[3], t[4]
end

local function SetTexColor(tex, r, g, b, a)
    if not tex then
        return
    end
    a = a or 1
    if tex.SetTexture then
        tex:SetTexture(WHITE_TEX)
    end
    if tex.SetVertexColor then
        tex:SetVertexColor(r, g, b)
        if tex.SetAlpha then
            tex:SetAlpha(a)
        end
    elseif tex.SetColorTexture then
        tex:SetColorTexture(r, g, b, a)
    end
end

local function SetTextColor(fs, r, g, b, a)
    if not fs then
        return
    end
    if a and a < 1 then
        fs:SetTextColor(r, g, b, a)
    else
        fs:SetTextColor(r, g, b)
    end
end

local function StripBackdrop(frame)
    if not frame then
        return
    end
    if frame.SetBackdrop then
        pcall(frame.SetBackdrop, frame, nil)
    end
    if frame.NineSlice and frame.NineSlice.Hide then
        frame.NineSlice:Hide()
    end
end

local function StyleScrollBar(scroll)
    local bar = scroll and scroll.ScrollBar
    if not bar then
        return
    end
    StripBackdrop(bar)
    if bar.Background then
        bar.Background:Hide()
    end
    if bar.ScrollUpButton then
        bar.ScrollUpButton:Hide()
    end
    if bar.ScrollDownButton then
        bar.ScrollDownButton:Hide()
    end
    if bar.SetWidth then
        bar:SetWidth(8)
    end
    local track = bar.Track or bar.trackBG
    if track then
        track:SetTexture(WHITE_TEX)
        SetTexColor(track, Token("bgElevated"))
    end
    local thumb = bar.Thumb or (bar.GetThumbTexture and bar:GetThumbTexture())
    if thumb then
        thumb:SetTexture(WHITE_TEX)
        SetTexColor(thumb, Token("phosphor"))
        if thumb.SetAlpha then
            thumb:SetAlpha(0.75)
        end
    end
end

local function SolidBg(frame, r, g, b, a)
    if not frame then
        return
    end
    local tex = frame.gbSolidBg
    if tex and tex.GetParent and not tex:GetParent() then
        frame.gbSolidBg = nil
        tex = nil
    end
    if not tex then
        tex = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
        tex:SetAllPoints()
        frame.gbSolidBg = tex
    end
    SetTexColor(tex, r, g, b, a or 1)
end

local function OutlineEdge(frame, key, setup)
    local edge = frame[key]
    if edge and edge.GetParent and not edge:GetParent() then
        frame[key] = nil
        edge = nil
    end
    if not edge then
        edge = frame:CreateTexture(nil, "BORDER", nil, 2)
        frame[key] = edge
    end
    edge:SetTexture(WHITE_TEX)
    edge:ClearAllPoints()
    setup(edge)
    return edge
end

Widgets.TOKENS = {
    abyss = ColorToken("040408"),
    bgPrimary = ColorToken("08080e"),
    bgSecondary = ColorToken("0e0c14"),
    bgElevated = ColorToken("141018"),
    bgSurface = ColorToken("1a1522"),
    bgHover = ColorToken("221c2c", 0.85),
    gold = ColorToken("d4af37"),
    phosphor = ColorToken("b794f6"),
    nox = ColorToken("2d1848"),
    wine = ColorToken("6b1d3a"),
    wineHover = ColorToken("8b2550"),
    textPrimary = ColorToken("f2f0f5"),
    textSecondary = ColorToken("a89cb8"),
    textMuted = ColorToken("7a7088"),
    border = ColorToken("3a3248"),
    borderHair = ColorToken("d4af37", 0.18),
    success = ColorToken("45c4b0"),
    warning = ColorToken("d4a84b"),
    error = ColorToken("c45c5c"),
    info = ColorToken("6b8cce"),
}

Widgets.STATUS_COLORS = {
    new = ColorToken("d4af37"),
    contacted = ColorToken("6b8cce"),
    trial = ColorToken("b794f6"),
    accepted = ColorToken("45c4b0"),
    rejected = ColorToken("c45c5c"),
    archived = ColorToken("6b6178"),
}

function Widgets:ApplyTheme(themeName)
    if not themeName then
        local ui = GB.API and GB.API.GetModuleConfig and GB.API:GetModuleConfig().ui
        themeName = ui and ui.theme or "default"
    end
    self._theme = themeName
    local phosphorHex = (themeName == "nox") and "b794f6" or "8c2a3a"
    self.TOKENS.phosphor = ColorToken(phosphorHex)
end

Widgets:ApplyTheme("default")

Widgets.SPACING = {
    xs = 4,
    sm = 8,
    md = 12,
    lg = 16,
    xl = 24,
}

function Widgets:ClearFrameChildren(frame)
    if not frame then
        return
    end
    local children = { frame:GetChildren() }
    for _, child in ipairs(children) do
        child:Hide()
        child:SetParent(nil)
    end
end

--- Elevated panel (shadcn-like card).
function Widgets:CreateCard(parent, opts)
    opts = opts or {}
    local card = CreateFrame("Frame", nil, parent)
    card:SetClipsChildren(true)
    self:ApplyModernSurface(card, opts.surface or "bgElevated", false)
    self:ApplyFrameOutline(card, opts.outlineAlpha or 0.28)

    local accent = card:CreateTexture(nil, "ARTWORK", nil, 2)
    accent:SetWidth(2)
    accent:SetPoint("TOPLEFT", 0, -1)
    accent:SetPoint("BOTTOMLEFT", 0, 1)
    SetTexColor(accent, Token(opts.accentToken or "phosphor"))
    if accent.SetAlpha then
        accent:SetAlpha(opts.accentAlpha or 0.5)
    end
    card.gbAccentBar = accent

    local pad = self.SPACING.md
    local headerH = 0
    if opts.title and opts.title ~= "" then
        card.title = self:CreateSectionFontString(card)
        card.title:SetPoint("TOPLEFT", pad + 4, -self.SPACING.sm)
        card.title:SetText(opts.title)
        headerH = 24
    else
        headerH = self.SPACING.sm
    end

    card.body = CreateFrame("Frame", nil, card)
    card.body:SetPoint("TOPLEFT", pad, -(headerH + self.SPACING.xs))
    card.body:SetPoint("BOTTOMRIGHT", -pad, self.SPACING.sm)
    card.headerH = headerH

    function card:SetContentHeight(bodyH)
        bodyH = bodyH or 0
        local h = card.headerH + Widgets.SPACING.xs + bodyH + Widgets.SPACING.sm + Widgets.SPACING.sm
        card:SetHeight(h)
        return h
    end

    return card
end

--- Compact metric chip (label + value).
function Widgets:CreateStatChip(parent, label, value, opts)
    opts = opts or {}
    local chip = CreateFrame("Frame", nil, parent)
    local padH, padV = 8, 5

    chip.bg = chip:CreateTexture(nil, "BACKGROUND")
    chip.bg:SetAllPoints()
    SetTexColor(chip.bg, Token(opts.bg or "bgSurface"))
    self:ApplyFrameOutline(chip, 0.2)

    chip.label = self:CreateMutedFontString(chip)
    chip.label:SetPoint("TOPLEFT", padH, -padV)
    do
        local font, _, flags = chip.label:GetFont()
        chip.label:SetFont(font, 9, flags or "")
    end
    chip.label:SetText(label or "")

    chip.value = self:CreateBodyFontString(chip)
    chip.value:SetPoint("TOPLEFT", chip.label, "BOTTOMLEFT", 0, -1)
    do
        local font, _, flags = chip.value:GetFont()
        chip.value:SetFont(font, 12, flags or "")
    end
    if opts.r and opts.g and opts.b then
        chip.value:SetTextColor(opts.r, opts.g, opts.b)
    elseif opts.token then
        SetTextColor(chip.value, Token(opts.token))
    end
    chip.value:SetText(value or "—")

    local w = math.max(chip.label:GetStringWidth() or 0, chip.value:GetStringWidth() or 0) + padH * 2
    local h = padV * 2 + 10 + 14
    chip:SetSize(math.max(opts.minW or 52, w), h)
    return chip
end

--- Flow layout for stat chips (wraps to next row).
function Widgets:LayoutStatGrid(parent, metrics, innerW)
    if not parent or not metrics then
        return 0
    end
    innerW = innerW or 260
    local gap = 6
    local x, y = 0, 0
    local rowH = 0
    for _, m in ipairs(metrics) do
        local chip = self:CreateStatChip(parent, m.label, m.value, m.opts)
        if x > 0 and (x + chip:GetWidth()) > innerW then
            x = 0
            y = y - rowH - gap
            rowH = 0
        end
        chip:SetPoint("TOPLEFT", x, y)
        x = x + chip:GetWidth() + gap
        rowH = math.max(rowH, chip:GetHeight())
    end
    return math.abs(y) + rowH
end

function Widgets:ApplySectionDivider(parent, offsetY, inset)
    if not parent then
        return nil
    end
    inset = inset or self.SPACING.md
    offsetY = offsetY or 0
    local key = "gbSectionRule_" .. tostring(offsetY)
    if parent[key] then
        return parent[key]
    end
    local line = parent:CreateTexture(nil, "ARTWORK")
    line:SetHeight(1)
    line:SetPoint("TOPLEFT", inset, offsetY)
    line:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -inset, offsetY)
    SetTexColor(line, Token("border"))
    if line.SetAlpha then
        line:SetAlpha(0.55)
    end
    parent[key] = line
    return line
end

function Widgets:ApplyDetailPanel(frame)
    if not frame then
        return
    end
    self:ApplyModernSurface(frame, "bgElevated", false)
    self:ApplyFrameOutline(frame, 0.32)
end

function Widgets:ApplyListPane(frame)
    if not frame then
        return
    end
    self:ApplyModernSurface(frame, "bgSecondary", false)
    if frame.gbListInset then
        return
    end
    local inset = frame:CreateTexture(nil, "BACKGROUND", nil, -1)
    inset:SetPoint("TOPLEFT", 6, -6)
    inset:SetPoint("BOTTOMRIGHT", -6, 6)
    SetTexColor(inset, Token("bgPrimary"))
    if inset.SetAlpha then
        inset:SetAlpha(0.35)
    end
    frame.gbListInset = inset
end

function Widgets:RGB(name)
    return Token(name)
end

function Widgets:ApplyOpaqueBackground(frame, r, g, b, a)
    SolidBg(frame, r, g, b, a)
end

function Widgets:ApplyHairline(frame, alpha)
    if not frame or frame.gbHairline then
        return
    end
    local line = frame:CreateTexture(nil, "OVERLAY", nil, 7)
    line:SetPoint("TOPLEFT", 1, -1)
    line:SetPoint("TOPRIGHT", -1, -1)
    line:SetHeight(1)
    SetTexColor(line, Token("borderHair"))
    if line.SetAlpha then
        line:SetAlpha(alpha or 0.35)
    end
    frame.gbHairline = line
end

function Widgets:ApplyFrameOutline(frame, alpha)
    local a = alpha or 0.55
    local r, g, b = Token("border")
    local top = OutlineEdge(frame, "gbOutlineTop", function(edge)
        edge:SetHeight(1)
        edge:SetPoint("TOPLEFT", 0, 0)
        edge:SetPoint("TOPRIGHT", 0, 0)
    end)
    SetTexColor(top, r, g, b, a)
    local bottom = OutlineEdge(frame, "gbOutlineBottom", function(edge)
        edge:SetHeight(1)
        edge:SetPoint("BOTTOMLEFT", 0, 0)
        edge:SetPoint("BOTTOMRIGHT", 0, 0)
    end)
    SetTexColor(bottom, r, g, b, a)
    local left = OutlineEdge(frame, "gbOutlineLeft", function(edge)
        edge:SetWidth(1)
        edge:SetPoint("TOPLEFT", 0, 0)
        edge:SetPoint("BOTTOMLEFT", 0, 0)
    end)
    SetTexColor(left, r, g, b, a)
    local right = OutlineEdge(frame, "gbOutlineRight", function(edge)
        edge:SetWidth(1)
        edge:SetPoint("TOPRIGHT", 0, 0)
        edge:SetPoint("BOTTOMRIGHT", 0, 0)
    end)
    SetTexColor(right, r, g, b, a)
end

function Widgets:ApplyModernSurface(frame, tokenName, hairline)
    local r, g, b, a = Token(tokenName or "bgSecondary")
    SolidBg(frame, r, g, b, a)
    if hairline ~= false then
        self:ApplyHairline(frame, 0.22)
    end
end

function Widgets:ApplyPanelBackdrop(frame, tokenName)
    self:ApplyModernSurface(frame, tokenName or "bgSecondary", true)
    self:ApplyFrameOutline(frame, 0.35)
end

function Widgets:ApplyInsetBackdrop(frame)
    self:ApplyModernSurface(frame, "bgElevated", true)
end

function Widgets:ApplyWindowChrome(frame)
    SolidBg(frame, Token("abyss"))
    self:ApplyFrameOutline(frame, 0.55)
    if frame.gbTopGlow then
        return
    end
    local glow = frame:CreateTexture(nil, "ARTWORK", nil, 7)
    glow:SetPoint("TOPLEFT", 1, -1)
    glow:SetPoint("TOPRIGHT", -1, -1)
    glow:SetHeight(1)
    SetTexColor(glow, Token("phosphor"))
    if glow.SetAlpha then
        glow:SetAlpha(0.45)
    end
    frame.gbTopGlow = glow
end

function Widgets:ApplyStatusStrip(frame)
    self:ApplyModernSurface(frame, "bgSecondary", false)
    if frame.gbStatusRule then
        return
    end
    local rule = frame:CreateTexture(nil, "OVERLAY")
    rule:SetPoint("BOTTOMLEFT", 8, 0)
    rule:SetPoint("BOTTOMRIGHT", -8, 0)
    rule:SetHeight(1)
    SetTexColor(rule, Token("border"))
    if rule.SetAlpha then
        rule:SetAlpha(0.4)
    end
    frame.gbStatusRule = rule
end

function Widgets:DecorateTabBar(frame)
    if frame.gbTabRule then
        return
    end
    local rule = frame:CreateTexture(nil, "ARTWORK")
    rule:SetPoint("BOTTOMLEFT", 0, 0)
    rule:SetPoint("BOTTOMRIGHT", 0, 0)
    rule:SetHeight(1)
    SetTexColor(rule, Token("border"))
    if rule.SetAlpha then
        rule:SetAlpha(0.5)
    end
    frame.gbTabRule = rule
end

function Widgets:CreateTitleBand(parent, width, height)
    local band = CreateFrame("Frame", nil, parent)
    height = height or 44
    band:SetSize(width, height)
    local signal = band:CreateTexture(nil, "ARTWORK", nil, 7)
    signal:SetPoint("TOPLEFT", 0, 0)
    signal:SetPoint("TOPRIGHT", 0, 0)
    signal:SetHeight(3)
    SetTexColor(signal, Token("wine"))
    local base = band:CreateTexture(nil, "BACKGROUND")
    base:SetAllPoints()
    SetTexColor(base, Token("abyss"))
    local wash = band:CreateTexture(nil, "BACKGROUND", nil, 1)
    wash:SetPoint("TOPLEFT", 0, 0)
    wash:SetPoint("TOPRIGHT", 0, 0)
    wash:SetHeight(math.min(height, math.floor(height * 0.55)))
    local nr, ng, nb, na = Token("nox")
    SetTexColor(wash, nr, ng, nb, 0.22)
    local accent = band:CreateTexture(nil, "ARTWORK")
    accent:SetPoint("TOPLEFT", 12, -1)
    accent:SetPoint("TOPRIGHT", -12, -1)
    accent:SetHeight(1)
    SetTexColor(accent, Token("phosphor"))
    if accent.SetAlpha then
        accent:SetAlpha(0.5)
    end
    local line = band:CreateTexture(nil, "OVERLAY")
    line:SetPoint("BOTTOMLEFT", 12, 0)
    line:SetPoint("BOTTOMRIGHT", -12, 0)
    line:SetHeight(1)
    SetTexColor(line, Token("gold"))
    if line.SetAlpha then
        line:SetAlpha(0.55)
    end
    return band
end

function Widgets:ApplyDiamondTexture(tex, size, tokenName, alpha)
    if not tex then
        return
    end
    size = size or 8
    tex:SetTexture(WHITE_TEX)
    tex:SetSize(size, size)
    if tex.SetRotation then
        tex:SetRotation(math.rad(45))
    end
    SetTexColor(tex, Token(tokenName or "gold"))
    if alpha and tex.SetAlpha then
        tex:SetAlpha(alpha)
    end
end

function Widgets:CreateDiamondMark(parent, size, tokenName)
    size = size or 10
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetSize(size, size)
    frame.mark = frame:CreateTexture(nil, "ARTWORK")
    frame.mark:SetPoint("CENTER")
    self:ApplyDiamondTexture(frame.mark, math.floor(size * 0.65), tokenName)
    return frame
end

function Widgets:CreateSigil(parent, size)
    size = size or 22
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetSize(size, size)
    frame:EnableMouse(false)
    local glow = frame:CreateTexture(nil, "BACKGROUND")
    glow:SetSize(size, size)
    glow:SetPoint("CENTER")
    SetTexColor(glow, Token("phosphor"))
    if glow.SetAlpha then
        glow:SetAlpha(0.12)
    end
    frame.mark = frame:CreateTexture(nil, "ARTWORK")
    frame.mark:SetPoint("CENTER")
    self:ApplyDiamondTexture(frame.mark, math.max(8, math.floor(size * 0.42)), "gold")
    return frame
end

function Widgets:CreateCloseButton(parent, onClick)
    local btn = CreateFrame("Button", nil, parent)
    btn:SetSize(22, 22)
    btn.bg = btn:CreateTexture(nil, "BACKGROUND")
    btn.bg:SetAllPoints()
    SetTexColor(btn.bg, 0, 0, 0, 0)
    btn.border = btn:CreateTexture(nil, "BORDER")
    btn.border:SetPoint("TOPLEFT", -1, 1)
    btn.border:SetPoint("BOTTOMRIGHT", 1, -1)
    SetTexColor(btn.border, Token("border"))
    if btn.border.SetAlpha then
        btn.border:SetAlpha(0.45)
    end
    btn.lineA = btn:CreateTexture(nil, "ARTWORK")
    btn.lineA:SetSize(10, 1)
    btn.lineA:SetPoint("CENTER")
    if btn.lineA.SetRotation then
        btn.lineA:SetRotation(math.rad(45))
    end
    btn.lineB = btn:CreateTexture(nil, "ARTWORK")
    btn.lineB:SetSize(10, 1)
    btn.lineB:SetPoint("CENTER")
    if btn.lineB.SetRotation then
        btn.lineB:SetRotation(math.rad(-45))
    end
    local mr, mg, mb = Token("textSecondary")
    SetTexColor(btn.lineA, mr, mg, mb, 0.9)
    SetTexColor(btn.lineB, mr, mg, mb, 0.9)
    btn:SetScript("OnClick", onClick)
    self:SetTooltip(btn, GB.L("BTN_CLOSE") or "Close", GB.L("TIP_CLOSE_ESC") or "Escape")
    return btn
end

function Widgets:CreateGoldFontString(parent, size)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    SetTextColor(fs, Token("gold"))
    if size then
        local font, _, fontFlags = fs:GetFont()
        fs:SetFont(font, size, fontFlags or "")
    end
    return fs
end

function Widgets:CreateSectionFontString(parent)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    SetTextColor(fs, Token("textPrimary"))
    return fs
end

function Widgets:CreateMutedFontString(parent)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    SetTextColor(fs, Token("textSecondary"))
    return fs
end

function Widgets:CreateBodyFontString(parent)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    SetTextColor(fs, Token("textPrimary"))
    return fs
end

function Widgets:CreateInsetSection(parent, title)
    local section = CreateFrame("Frame", nil, parent)
    section:SetClipsChildren(true)
    self:ApplyPanelBackdrop(section)
    section.title = self:CreateGoldFontString(section, 11)
    section.title:SetPoint("TOPLEFT", 10, -7)
    section.title:SetText(title or "")
    section.inner = CreateFrame("Frame", nil, section)
    section.inner:SetPoint("TOPLEFT", 8, -24)
    section.inner:SetPoint("BOTTOMRIGHT", -8, 8)
    return section
end

function Widgets:StyleEditBox(box)
    if not box then
        return
    end
    StripBackdrop(box)
    if box.Left then
        box.Left:Hide()
    end
    if box.Right then
        box.Right:Hide()
    end
    if box.Middle then
        SetTexColor(box.Middle, Token("bgPrimary"))
    else
        SolidBg(box, Token("bgPrimary"))
        self:ApplyFrameOutline(box, 0.35)
    end
    SetTextColor(box, Token("textPrimary"))
    if box.SetTextInsets then
        box:SetTextInsets(6, 6, 4, 4)
    end
    if box.SetFont then
        local font, fontSize, fontFlags = GameFontHighlightSmall:GetFont()
        if font then
            box:SetFont(font, fontSize or 12, fontFlags or "")
        end
    end
    if not box.gbFocusBound then
        box.gbFocusBound = true
        box:HookScript("OnEditFocusGained", function(self)
            if self.Middle then
                SetTexColor(self.Middle, Token("bgSurface"))
            end
            Widgets:ApplyFrameOutline(self, 0.75)
        end)
        box:HookScript("OnEditFocusLost", function(self)
            if self.Middle then
                SetTexColor(self.Middle, Token("bgPrimary"))
            end
            Widgets:ApplyFrameOutline(self, 0.35)
        end)
    end
end

function Widgets:CreateEditBox(parent, width, height)
    local box = CreateFrame("EditBox", nil, parent)
    box:SetSize(width or 48, height or 22)
    box:SetAutoFocus(false)
    self:StyleEditBox(box)
    box:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
    end)
    return box
end

function Widgets:CreateMultilineEditBox(parent, width, height)
    local box = CreateFrame("EditBox", nil, parent)
    box:SetSize(width or 200, height or 80)
    box:SetAutoFocus(false)
    if box.SetMultiLine then
        box:SetMultiLine(true)
    end
    if box.SetMaxLetters then
        box:SetMaxLetters(500)
    end
    self:StyleEditBox(box)
    if box.SetTextInsets then
        box:SetTextInsets(6, 6, 6, 6)
    end
    box:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
    end)
    return box
end

function Widgets:CreateCheckbox(parent, label, checked, onToggle, widthOrOpts)
    local BOX = 14
    local width
    if type(widthOrOpts) == "number" then
        width = widthOrOpts
    elseif type(widthOrOpts) == "table" then
        width = widthOrOpts.width
    end

    local row = CreateFrame("Button", nil, parent)
    row:SetHeight(20)
    row:EnableMouse(true)
    row:RegisterForClicks("LeftButtonUp")

    local box = CreateFrame("Frame", nil, row)
    box:SetSize(BOX, BOX)
    box:SetPoint("LEFT", 0, 0)

    local bg = box:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    SetTexColor(bg, Token("bgPrimary"))
    self:ApplyFrameOutline(box, 0.45)
    box.bg = bg

    local mark = box:CreateTexture(nil, "ARTWORK")
    mark:SetSize(6, 6)
    mark:SetPoint("CENTER")
    SetTexColor(mark, Token("phosphor"))
    box.mark = mark

    local function setVisual(on)
        mark:SetShown(on)
        if on then
            SetTexColor(bg, Token("bgSurface"))
        else
            SetTexColor(bg, Token("bgPrimary"))
        end
    end

    row.SetChecked = function(self, state)
        self.checked = state and true or false
        setVisual(self.checked)
    end
    row.GetChecked = function(self)
        return self.checked and true or false
    end

    row.label = self:CreateBodyFontString(row)
    row.label:SetPoint("LEFT", box, "RIGHT", 8, 0)
    row.label:SetText(label or "")
    if width then
        row:SetWidth(width)
        row.label:SetWidth(math.max(20, width - BOX - 8))
    else
        local textW = (row.label:GetStringWidth() or 0) + BOX + 12
        row:SetWidth(math.max(140, textW))
    end

    row:SetScript("OnClick", function()
        row:SetChecked(not row:GetChecked())
        if onToggle then
            onToggle(row:GetChecked())
        end
    end)
    row:SetScript("OnEnter", function()
        SetTexColor(bg, Token("bgHover"))
    end)
    row:SetScript("OnLeave", function()
        setVisual(row:GetChecked())
    end)

    row:SetChecked(checked)
    return row
end

function Widgets:StyleButton(btn, variant)
    variant = variant or "secondary"
    if variant == "primary" then
        SetTexColor(btn.bg, Token("wine"))
        btn.border:Hide()
        btn.text:SetTextColor(1, 0.98, 0.96)
    elseif variant == "danger" then
        local r, g, b = Token("error")
        SetTexColor(btn.bg, r * 0.65, g * 0.65, b * 0.65, 1)
        btn.border:Hide()
        btn.text:SetTextColor(1, 0.95, 0.95)
    elseif variant == "ghost" then
        SetTexColor(btn.bg, 0, 0, 0, 0)
        btn.border:Hide()
        SetTextColor(btn.text, Token("textSecondary"))
    else
        SetTexColor(btn.bg, 0, 0, 0, 0)
        btn.border:Show()
        SetTexColor(btn.border, Token("border"))
        if btn.border.SetAlpha then
            btn.border:SetAlpha(0.65)
        end
        SetTextColor(btn.text, Token("textPrimary"))
    end
    btn.variant = variant
end

local function ApplyButtonHover(btn)
    if not btn or btn.gbHoverBound then
        return
    end
    btn.gbHoverBound = true
    local widgets = Widgets
    btn:SetScript("OnEnter", function(self)
        if self.variant == "ghost" or self.variant == "secondary" then
            SetTexColor(self.bg, Token("bgHover"))
            if self.border and self.border.Show then
                self.border:Show()
                SetTexColor(self.border, Token("phosphor"))
                if self.border.SetAlpha then
                    self.border:SetAlpha(0.35)
                end
            end
        elseif self.variant == "primary" then
            SetTexColor(self.bg, Token("wineHover"))
        end
    end)
    btn:SetScript("OnLeave", function(self)
        widgets:StyleButton(self, self.variant)
    end)
end

function Widgets:CreateButton(parent, width, height, label, onClick, variant)
    local btn = CreateFrame("Button", nil, parent)
    btn:SetSize(width or 96, height or 28)
    btn:EnableMouse(true)
    btn:RegisterForClicks("LeftButtonUp")
    btn.bg = btn:CreateTexture(nil, "BACKGROUND")
    btn.bg:SetAllPoints()
    btn.border = btn:CreateTexture(nil, "BORDER")
    btn.border:SetPoint("TOPLEFT", -1, 1)
    btn.border:SetPoint("BOTTOMRIGHT", 1, -1)
    btn.text = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    btn.text:SetPoint("CENTER")
    btn.text:SetText(label or "")
    self:StyleButton(btn, variant)
    ApplyButtonHover(btn)
    if onClick then
        btn:SetScript("OnClick", onClick)
    end
    return btn
end

function Widgets:CreateTagPill(parent, label, onRemove)
    local text = label or ""
    local w = math.max(44, (#text * 6) + 16)
    local pill = CreateFrame("Button", nil, parent)
    pill:SetSize(w, 20)
    self:ApplyInsetBackdrop(pill)
    pill.label = self:CreateBodyFontString(pill)
    pill.label:SetPoint("CENTER", 0, 0)
    pill.label:SetText(text)
    pill:SetScript("OnClick", function()
        if onRemove then
            onRemove(pill, text)
        end
    end)
    self:SetTooltip(pill, text, GB.L("TIP_TAG_REMOVE"))
    return pill
end

function Widgets:SetTooltip(widget, title, body)
    if not widget then
        return
    end
    local prevEnter = widget:GetScript("OnEnter")
    local prevLeave = widget:GetScript("OnLeave")
    widget:SetScript("OnEnter", function(self, ...)
        if prevEnter then
            prevEnter(self, ...)
        end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if body then
            GameTooltip:SetText(title or "", 0.95, 0.93, 0.98)
            GameTooltip:AddLine(body, 0.66, 0.61, 0.72, true)
        else
            GameTooltip:SetText(title or "", 0.94, 0.93, 0.95, true)
        end
        GameTooltip:Show()
    end)
    widget:SetScript("OnLeave", function(self, ...)
        GameTooltip:Hide()
        if prevLeave then
            prevLeave(self, ...)
        end
    end)
end

function Widgets:EnableDrag(handle, mover, onStop)
    if not handle or not handle.RegisterForDrag then
        return
    end
    mover = mover or handle
    if mover.SetMovable then
        mover:SetMovable(true)
    end
    handle:EnableMouse(true)
    handle:RegisterForDrag("LeftButton")
    handle:SetScript("OnDragStart", function()
        mover:StartMoving()
    end)
    handle:SetScript("OnDragStop", function()
        mover:StopMovingOrSizing()
        if onStop then
            onStop(mover)
        end
    end)
end

function Widgets:CreateTabButton(parent, label, onClick)
    local btn = CreateFrame("Button", nil, parent)
    btn:SetHeight(34)
    btn:SetWidth(80)
    btn.bg = btn:CreateTexture(nil, "BACKGROUND")
    btn.bg:SetPoint("TOPLEFT", 4, -4)
    btn.bg:SetPoint("BOTTOMRIGHT", -4, 4)
    SetTexColor(btn.bg, 0, 0, 0, 0)
    btn.underline = btn:CreateTexture(nil, "ARTWORK")
    btn.underline:SetHeight(2)
    btn.underline:SetPoint("BOTTOMLEFT", 6, 3)
    btn.underline:SetPoint("BOTTOMRIGHT", -6, 3)
    SetTexColor(btn.underline, Token("phosphor"))
    if btn.underline.SetAlpha then
        btn.underline:SetAlpha(0)
    end
    btn.text = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    btn.text:SetPoint("CENTER", 0, 1)
    btn.text:SetText(label)
    SetTextColor(btn.text, Token("textMuted"))
    btn.badge = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    btn.badge:SetPoint("LEFT", btn.text, "RIGHT", 4, 1)
    SetTextColor(btn.badge, Token("gold"))
    btn.badge:Hide()
    btn:SetScript("OnClick", onClick)
    btn:SetScript("OnEnter", function(self)
        if not self.selected then
            SetTextColor(self.text, Token("textSecondary"))
            if self.underline.SetAlpha then
                self.underline:SetAlpha(0.35)
            end
        end
    end)
    btn:SetScript("OnLeave", function(self)
        Widgets:SetTabSelected(self, self.selected)
    end)
    return btn
end

function Widgets:SetTabSelected(btn, selected)
    btn.selected = selected
    if selected then
        SetTextColor(btn.text, Token("gold"))
        SetTexColor(btn.underline, Token("gold"))
        if btn.underline.SetAlpha then
            btn.underline:SetAlpha(0.9)
        end
        SetTexColor(btn.bg, Token("bgSurface"))
        if btn.bg.SetAlpha then
            btn.bg:SetAlpha(0.85)
        end
    else
        SetTextColor(btn.text, Token("textMuted"))
        SetTexColor(btn.underline, Token("phosphor"))
        if btn.underline.SetAlpha then
            btn.underline:SetAlpha(0)
        end
        SetTexColor(btn.bg, 0, 0, 0, 0)
    end
end

function Widgets:SetTabBadge(btn, count)
    if count and count > 0 then
        btn.badge:SetText(tostring(count))
        btn.badge:Show()
    else
        btn.badge:Hide()
    end
end

local function BindScrollWheel(scroll)
    if not scroll then
        return
    end
    scroll:EnableMouse(true)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        local step = math.max(20, math.floor((self:GetHeight() or 120) * 0.18))
        local cur = self:GetVerticalScroll()
        local maxV = self:GetVerticalScrollRange()
        if delta > 0 then
            self:SetVerticalScroll(math.max(0, cur - step))
        else
            self:SetVerticalScroll(math.min(maxV, cur + step))
        end
    end)
end

function Widgets:CreateScrollArea(parent, width, height)
    local shell = CreateFrame("Frame", nil, parent)
    shell:SetSize(width, height)
    shell:SetClipsChildren(true)
    self:ApplyModernSurface(shell, "bgSecondary", false)

    -- Plain ScrollFrame: no UIPanelScrollFrameTemplate (avoids magenta corner artifacts).
    local scroll = CreateFrame("ScrollFrame", nil, shell)
    scroll:SetPoint("TOPLEFT", 6, -6)
    scroll:SetPoint("BOTTOMRIGHT", -8, 6)
    BindScrollWheel(scroll)

    local innerW = math.max(40, (width or 200) - 20)
    local child = CreateFrame("Frame", nil, scroll)
    child:SetSize(innerW, math.max(40, (height or 200) - 12))
    scroll:SetScrollChild(child)
    scroll.content = child
    scroll.shell = shell

    scroll.ClearAllPoints = function()
        shell:ClearAllPoints()
    end
    scroll.SetPoint = function(_, ...)
        return shell:SetPoint(...)
    end
    scroll.SetSize = function(_, w, h)
        shell:SetSize(w, h)
        innerW = math.max(40, (w or width) - 20)
        child:SetWidth(innerW)
        if h then
            child:SetHeight(math.max(40, h - 12))
        end
    end
    scroll.SetHeight = function(_, h)
        shell:SetHeight(h)
        child:SetHeight(math.max(40, h - 12))
    end
    scroll.SetWidth = function(_, w)
        shell:SetWidth(w)
        innerW = math.max(40, w - 20)
        child:SetWidth(innerW)
    end
    scroll.GetHeight = function()
        return shell:GetHeight()
    end
    scroll.GetWidth = function()
        return shell:GetWidth()
    end
    scroll.UpdateContentHeight = function(_, contentH)
        child:SetHeight(math.max(40, contentH or 40))
    end
    return scroll
end

function Widgets:HideCompetitorDashboardFrames(keepName)
    for _, name in ipairs(DASHBOARD_FRAME_NAMES) do
        if name ~= keepName then
            local frame = _G[name]
            if frame and frame.Hide then
                frame:Hide()
                if frame.StopMovingOrSizing then
                    frame:StopMovingOrSizing()
                end
            end
        end
    end
end

function Widgets:HideAllDashboardFrames()
    self:HideCompetitorDashboardFrames(nil)
end

local function ClearDashboardUIModuleRefs(name)
    local ui = GB.UI
    if not ui or not name then
        return
    end
    if name == "GuildBeaconDashboardLite" and ui.DashboardLite and ui.DashboardLite.ClearRefs then
        ui.DashboardLite:ClearRefs()
    elseif (name == "GuildBeaconOfficerUI" or name == "GuildBeaconDashboard")
        and ui.Dashboard and ui.Dashboard.ClearFrameRefs then
        ui.Dashboard:ClearFrameRefs()
    end
end

function Widgets:ReleaseNamedDashboardFrame(name)
    local frame = name and _G[name]
    if not frame then
        ClearDashboardUIModuleRefs(name)
        return
    end
    ClearDashboardUIModuleRefs(name)
    frame:Hide()
    if frame.StopMovingOrSizing then
        frame:StopMovingOrSizing()
    end
    frame:UnregisterAllEvents()
    frame:SetScript("OnUpdate", nil)
    frame:SetScript("OnSizeChanged", nil)
    frame:SetScript("OnHide", nil)
    frame:SetScript("OnDragStart", nil)
    frame:SetScript("OnDragStop", nil)
    frame:ClearAllPoints()
    -- Off-screen: never detach children (SetParent(nil) orphans visible widgets on UIParent).
    frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", -10000, 10000)
    if _G[name] == frame then
        _G[name] = nil
    end
end

function Widgets:PurgeLegacyDashboardFrames()
    for _, name in ipairs(DASHBOARD_FRAME_NAMES) do
        self:ReleaseNamedDashboardFrame(name)
    end
end

function Widgets:CreateScrollList(parent, width, height)
    return self:CreateScrollArea(parent, width, height)
end

function Widgets:CreateDivider(parent, length, vertical)
    local line = parent:CreateTexture(nil, "ARTWORK")
    SetTexColor(line, Token("border"))
    if line.SetAlpha then
        line:SetAlpha(0.35)
    end
    if vertical then
        line:SetSize(1, length or 200)
    else
        line:SetSize(length or 200, 1)
    end
    return line
end

function Widgets:CreateSearchBox(parent, width, placeholder, onChange)
    local box = CreateFrame("EditBox", nil, parent)
    self:StyleEditBox(box)
    box:SetSize(width or 160, 22)
    box:SetAutoFocus(false)
    box:EnableMouse(true)
    box:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
    end)

    local function syncPlaceholder()
        if not box.placeholder then
            return
        end
        if box:HasFocus() or (box:GetText() or "") ~= "" then
            box.placeholder:Hide()
        else
            box.placeholder:Show()
        end
    end

    box:SetScript("OnTextChanged", function(self)
        syncPlaceholder()
        if onChange then
            onChange(self:GetText() or "")
        end
    end)

    if placeholder then
        box.placeholder = self:CreateMutedFontString(box)
        box.placeholder:SetPoint("LEFT", 4, 0)
        box.placeholder:SetText(placeholder)
        if box.placeholder.EnableMouse then
            box.placeholder:EnableMouse(false)
        end
        box:SetScript("OnEditFocusGained", syncPlaceholder)
        box:SetScript("OnEditFocusLost", syncPlaceholder)
        syncPlaceholder()
    end
    return box
end

function Widgets:CreateListRow(parent, width, height)
    local row = CreateFrame("Button", nil, parent)
    row:SetSize(width, height or 40)
    row.bg = row:CreateTexture(nil, "BACKGROUND")
    row.bg:SetPoint("TOPLEFT", 8, -2)
    row.bg:SetPoint("BOTTOMRIGHT", -4, 2)
    SetTexColor(row.bg, 0, 0, 0, 0)
    row.selBar = row:CreateTexture(nil, "ARTWORK", nil, 1)
    row.selBar:SetWidth(2)
    row.selBar:SetPoint("TOPLEFT", 6, -3)
    row.selBar:SetPoint("BOTTOMLEFT", 6, 3)
    SetTexColor(row.selBar, Token("phosphor"))
    if row.selBar.SetAlpha then
        row.selBar:SetAlpha(0)
    end
    row.rule = row:CreateTexture(nil, "BORDER")
    row.rule:SetHeight(1)
    row.rule:SetPoint("BOTTOMLEFT", 10, 0)
    row.rule:SetPoint("BOTTOMRIGHT", 2, 0)
    SetTexColor(row.rule, Token("border"))
    if row.rule.SetAlpha then
        row.rule:SetAlpha(0.35)
    end
    row.title = self:CreateSectionFontString(row)
    do
        local font, _, fontFlags = row.title:GetFont()
        row.title:SetFont(font, 12, fontFlags or "")
    end
    row.title:SetPoint("TOPLEFT", 16, -7)
    row.subtitle = self:CreateMutedFontString(row)
    row.subtitle:SetPoint("TOPLEFT", row.title, "BOTTOMLEFT", 0, -3)
    row.subtitle:SetWidth(math.max(40, width - 32))
    row.subtitle:SetJustifyH("LEFT")
    row.badge = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.badge:SetPoint("TOPRIGHT", -8, -6)
    SetTextColor(row.badge, Token("textMuted"))
    row.unreadMark = row:CreateTexture(nil, "OVERLAY")
    row.unreadMark:SetPoint("LEFT", 4, 0)
    self:ApplyDiamondTexture(row.unreadMark, 5, "gold")
    row.unreadMark:Hide()
    row:SetScript("OnEnter", function(self)
        if not self.selected then
            SetTexColor(self.bg, Token("bgHover"))
        end
    end)
    row:SetScript("OnLeave", function(self)
        Widgets:SetListRowSelected(self, self.selected)
        Widgets:SetListRowUnread(self, self.gbUnread == true)
    end)
    return row
end

function Widgets:MeasureListRowHeight(row, minHeight)
    minHeight = minHeight or 38
    if not row then
        return minHeight
    end
    local titleH = (row.title and row.title:GetStringHeight()) or 14
    local subH = 0
    if row.subtitle then
        local text = row.subtitle:GetText()
        if text and text ~= "" then
            subH = row.subtitle:GetStringHeight() or 0
        end
    end
    local bodyH = 6 + titleH
    if subH > 0 then
        bodyH = bodyH + 2 + subH
    end
    return math.max(minHeight, bodyH + 6)
end

function Widgets:SetListRowUnread(row, unread)
    if not row then
        return
    end
    row.gbUnread = unread and true or false
    if unread then
        row.unreadMark:Show()
        SetTexColor(row.selBar, Token("gold"))
        if row.selBar.SetAlpha then
            row.selBar:SetAlpha(row.selected and 0.9 or 0.45)
        end
        SetTextColor(row.title, Token("gold"))
    else
        row.unreadMark:Hide()
        if not row.selected then
            SetTexColor(row.selBar, Token("phosphor"))
            if row.selBar.SetAlpha then
                row.selBar:SetAlpha(0)
            end
            SetTextColor(row.title, Token("textPrimary"))
        end
    end
end

function Widgets:ApplyEmptyStatePanel(frame, width, height)
    if not frame then
        return
    end
    frame:SetSize(width or 220, height or 140)
    self:ApplyPanelBackdrop(frame)
    if frame.gbEmptyMark then
        return
    end
    local mark = self:CreateDiamondMark(frame, 12, "phosphor")
    mark:SetPoint("TOP", 0, -14)
    frame.gbEmptyMark = mark
end

function Widgets:ApplyComposeChrome(frame)
    if not frame then
        return
    end
    self:ApplyModernSurface(frame, "bgSurface", false)
    if frame.gbComposeAccent then
        return
    end
    local accent = frame:CreateTexture(nil, "ARTWORK")
    accent:SetPoint("TOPLEFT", 0, 0)
    accent:SetPoint("TOPRIGHT", 0, 0)
    accent:SetHeight(1)
    SetTexColor(accent, Token("phosphor"))
    if accent.SetAlpha then
        accent:SetAlpha(0.5)
    end
    frame.gbComposeAccent = accent
    self:ApplyFrameOutline(frame, 0.28)
end

function Widgets:SetListRowSelected(row, selected)
    row.selected = selected
    if selected then
        SetTexColor(row.bg, Token("bgSurface"))
        if row.bg.SetAlpha then
            row.bg:SetAlpha(0.9)
        end
        SetTexColor(row.selBar, Token("gold"))
        if row.selBar.SetAlpha then
            row.selBar:SetAlpha(0.85)
        end
        SetTextColor(row.title, Token("gold"))
    else
        SetTexColor(row.bg, 0, 0, 0, 0)
        SetTexColor(row.selBar, Token("phosphor"))
        if row.selBar.SetAlpha then
            row.selBar:SetAlpha(0)
        end
        SetTextColor(row.title, Token("textPrimary"))
    end
end

function Widgets:StatusColor(status)
    return self.STATUS_COLORS[status] or self.STATUS_COLORS.new
end

function Widgets:StatusBadgeText(status)
    local label = self:StatusLabel(status)
    local c = self:StatusColor(status)
    return string.format("|cff%02x%02x%02x%s|r", math.floor(c[1] * 255), math.floor(c[2] * 255), math.floor(c[3] * 255), label)
end

function Widgets:ChannelIcon(channel)
    if channel == "WHISPER" or channel == "whisper" or channel == "test-whisper" then
        return "|TInterface\\ChatFrame\\UI-ChatIcon-Whisper:14:14|t"
    elseif channel == "guild" or channel == "GUILD" then
        return "|TInterface\\ChatFrame\\UI-ChatIcon-Guild:14:14|t"
    elseif channel == "test" then
        return "|TInterface\\Buttons\\UI-GuildButton-PublicNote-Up:14:14|t"
    end
    return "|TInterface\\ChatFrame\\UI-ChatIcon-Chat:14:14|t"
end

function Widgets:FormatRelativeTime(ts)
    if not ts or ts == 0 then
        return "-"
    end
    local diff = time() - ts
    if diff < 60 then
        return GB.L("TIME_JUST_NOW")
    elseif diff < 3600 then
        return string.format(GB.L("TIME_MINUTES"), math.floor(diff / 60))
    elseif diff < 86400 then
        return string.format(GB.L("TIME_HOURS"), math.floor(diff / 3600))
    end
    return string.format(GB.L("TIME_DAYS"), math.floor(diff / 86400))
end

function Widgets:StatusLabel(status)
    local key = "STATUS_" .. string.upper(status or "NEW")
    return GB.L(key) or status
end

function Widgets:ParseNameRealm(fullName)
    if GB.IsSecret(fullName) then
        return fullName, nil
    end
    local name, realm = fullName:match("^([^%-]+)%-(.+)$")
    if name then
        return name, realm
    end
    return fullName, GetRealmName()
end

function Widgets:OpenWhisper(fullName, body)
    if not fullName or fullName == "" then
        return
    end
    local editBox = ChatEdit_ChooseBoxForSend and ChatEdit_ChooseBoxForSend()
    if editBox then
        ChatEdit_ActivateChat(editBox)
        local prefix = "/w " .. fullName .. " "
        if body and body ~= "" then
            editBox:SetText(prefix .. body)
        else
            editBox:SetText(prefix)
        end
    end
end

function Widgets:CopyToClipboard(text)
    if not text or text == "" then
        return false
    end
    if C_ChatInfo and C_ChatInfo.CopyChatLine then
        C_ChatInfo.CopyChatLine(text)
        return true
    end
    return false
end

function Widgets:Truncate(text, maxLen)
    if not text then
        return ""
    end
    if #text <= maxLen then
        return text
    end
    return text:sub(1, maxLen - 3) .. "..."
end

Widgets.ApplyDialogBackdrop = Widgets.ApplyWindowChrome
