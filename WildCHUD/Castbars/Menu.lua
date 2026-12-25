-- ======================================================
-- WildCHUDCastbars :: Forever menu
-- Own options window in the WoW: Forever style (deep teal, gold trim),
-- matching Extra Bleed Tracker Targets. Open with /chud castconfig (also /chud castconfig, /chud castconfig),
-- the AddOns compartment, or Settings > AddOns > WildCHUDCastbars.
-- "/chud castconfig ace" still opens the old AceConfig window.
-- ======================================================

local WildCHUDCastbars = _G.WildCHUDCastbars
local C = _G.WildCHUDCastbar_Compat
if not WildCHUDCastbars or not C then return end

local Menu = {}
WildCHUDCastbars.Menu = Menu

local WHITE = "Interface\\Buttons\\WHITE8X8"
local LOGO = "Interface\\Icons\\Spell_Nature_Lightning"
local T = {
    bg = { 0.03, 0.12, 0.16 },
    inset = { 0.02, 0.08, 0.11 },
    row = { 0.06, 0.20, 0.25 },
    goldLight = { 1.00, 0.91, 0.64 },
    gold = { 0.93, 0.78, 0.48 },
    goldDeep = { 0.66, 0.51, 0.27 },
    goldDark = { 0.45, 0.34, 0.17 },
    tealTop = { 0.12, 0.50, 0.60 },
    tealBottom = { 0.03, 0.22, 0.30 },
    selTop = { 0.18, 0.70, 0.82 },
    selBottom = { 0.05, 0.40, 0.52 },
    fillTop = { 0.40, 0.88, 0.96 },
    fillBottom = { 0.08, 0.50, 0.66 },
    cream = { 1.00, 0.95, 0.82 },
}

local function Profile() return WildCHUDCastbars.db and WildCHUDCastbars.db.profile end
local function Feat()
    local p = Profile()
    if not p then return {} end
    p.features = p.features or {}
    return p.features
end
local function Unit(unit)
    local p = Profile()
    if not p then return {} end
    if unit == "player" then return p end
    p[unit] = p[unit] or {}
    return p[unit]
end
local function LSM() return LibStub and LibStub("LibSharedMedia-3.0", true) end
local function Col(c, dr, dg, db, da)
    if type(c) ~= "table" then return dr, dg, db, da end
    if c.r then return c.r or dr, c.g or dg, c.b or db, c.a or da end
    return c[1] or dr, c[2] or dg, c[3] or db, c[4] or da
end

local function gradient(texture, bottom, top, alpha)
    alpha = alpha or 1
    texture:SetColorTexture(1, 1, 1, 1)
    if texture.SetGradient and CreateColor then
        texture:SetGradient("VERTICAL", CreateColor(bottom[1], bottom[2], bottom[3], alpha),
            CreateColor(top[1], top[2], top[3], alpha))
    else
        texture:SetColorTexture(bottom[1], bottom[2], bottom[3], alpha)
    end
end

local dimmed = {}
local function uiAlpha() return tonumber(Feat().uiAlpha) or 0.95 end
local function dim(apply) dimmed[#dimmed + 1] = apply; apply(uiAlpha()) end
local function applyOpacity() local a = uiAlpha(); for _, fn in ipairs(dimmed) do fn(a) end end

-- ------------------------------------------------------------
-- Apply every setting to the live bars
-- ------------------------------------------------------------
local function ApplyText(bar, cfg)
    if not bar or not bar.spellName then return end
    local p = Profile() or {}
    local font = cfg.font or p.font or GameFontHighlightSmall:GetFont()
    local size = tonumber(cfg.textSize) or 12
    bar.spellName:SetFont(font, size, "OUTLINE")
    if bar.timeText then bar.timeText:SetFont(font, size, "OUTLINE") end
    if bar.bg then bar.bg:SetColorTexture(Col(cfg.bgColor, 0, 0, 0, 1)) end
end

local function ApplyOtherChannelTicks(unit, bar, cfg)
    if not bar then return end
    if cfg.showChannelTicks == false then
        WildCHUDCastbars:HideOtherChannelTicks(bar)
        return
    end
    local _, _, _, _, _, _, _, spellID = UnitChannelInfo(unit)
    WildCHUDCastbars:ShowOtherChannelTicks(bar, spellID, cfg)
end

function Menu.ApplyAll()
    local p = Profile()
    if not p then return end
    if WildCHUDCastbars.castBar then
        WildCHUDCastbars:UpdateCastBarLayout()
        ApplyText(WildCHUDCastbars.castBar, p)
        if p.showChannelTicks == false then
            WildCHUDCastbars:HideChannelTicks(WildCHUDCastbars.castBar)
        elseif WildCHUDCastbars.castBar.isChannel then
            WildCHUDCastbars:OnPlayerSpellcastChannelUpdate("player")
        end
    end
    if WildCHUDCastbars.targetCastBar and WildCHUDCastbars.UpdateTargetCastBarLayout then
        WildCHUDCastbars:UpdateTargetCastBarLayout()
        ApplyText(WildCHUDCastbars.targetCastBar, Unit("target"))
        ApplyOtherChannelTicks("target", WildCHUDCastbars.targetCastBar, Unit("target"))
    end
    local FB = _G.WildCHUDCastbarFocus
    if FB and FB.castBar and FB.UpdateCastBarLayout then
        FB:UpdateCastBarLayout()
        ApplyText(FB.castBar, Unit("focus"))
        ApplyOtherChannelTicks("focus", FB.castBar, Unit("focus"))
    end
    if WildCHUDCastbars.RefreshBlizzardBars then pcall(WildCHUDCastbars.RefreshBlizzardBars, WildCHUDCastbars) end
    if WildCHUDCastbars.Features and WildCHUDCastbars.Features.Apply then pcall(WildCHUDCastbars.Features.Apply) end
end

-- ------------------------------------------------------------
-- Widgets (same look as Extra Bleed Tracker Targets)
-- ------------------------------------------------------------
local window
local controls = {}     -- refresh functions of the current page
local updating = false

local function changed()
    Menu.ApplyAll()
    for _, fn in ipairs(controls) do fn() end
end

local function flatButton(parent, width, height, text)
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    b:SetSize(width, height)
    b:SetBackdrop({ edgeFile = WHITE, edgeSize = 1 })
    b.fill = b:CreateTexture(nil, "BACKGROUND")
    b.fill:SetPoint("TOPLEFT", 1, -1)
    b.fill:SetPoint("BOTTOMRIGHT", -1, 1)
    b.label = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.label:SetPoint("LEFT", 4, 0)
    b.label:SetPoint("RIGHT", -4, 0)
    b.label:SetWordWrap(false)
    b.label:SetText(text or "")
    function b:Paint()
        if self.selected then
            gradient(self.fill, T.selBottom, T.selTop)
            self:SetBackdropBorderColor(T.goldLight[1], T.goldLight[2], T.goldLight[3], 1)
        elseif self.hovered and self:IsEnabled() then
            gradient(self.fill, T.goldDeep, T.gold)
            self:SetBackdropBorderColor(T.goldLight[1], T.goldLight[2], T.goldLight[3], 1)
        else
            gradient(self.fill, T.goldDark, T.goldDeep)
            self:SetBackdropBorderColor(T.gold[1], T.gold[2], T.gold[3], 0.9)
        end
        self.label:SetAlpha(self:IsEnabled() and 1 or 0.4)
    end
    function b:SetSelected(v) self.selected = v and true or false; self:Paint() end
    function b:SetLabel(v) self.label:SetText(v) end
    b:SetScript("OnEnter", function(self)
        self.hovered = true; self:Paint()
        if self.tooltip then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(self.tooltip, 1, 1, 1, 1, true)
            GameTooltip:Show()
        end
    end)
    b:SetScript("OnLeave", function(self) self.hovered = false; self:Paint(); GameTooltip:Hide() end)
    b:SetScript("OnEnable", function(self) self:Paint() end)
    b:SetScript("OnDisable", function(self) self:Paint() end)
    b:Paint()
    return b
end

local function header(parent, x, y, width, text)
    local bar = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    bar:SetPoint("TOPLEFT", x, y)
    bar:SetSize(width, 20)
    bar:SetBackdrop({ edgeFile = WHITE, edgeSize = 1 })
    bar:SetBackdropBorderColor(T.gold[1], T.gold[2], T.gold[3], 1)
    local fill = bar:CreateTexture(nil, "BACKGROUND")
    fill:SetPoint("TOPLEFT", 1, -1)
    fill:SetPoint("BOTTOMRIGHT", -1, 1)
    gradient(fill, T.goldDark, T.goldDeep)
    local mark = bar:CreateTexture(nil, "ARTWORK")
    mark:SetPoint("TOPLEFT", 1, -1)
    mark:SetPoint("BOTTOMLEFT", 1, 1)
    mark:SetWidth(3)
    mark:SetColorTexture(T.goldLight[1], T.goldLight[2], T.goldLight[3], 1)
    local label = bar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    label:SetPoint("LEFT", 10, 0)
    label:SetText(text)
    label:SetTextColor(T.cream[1], T.cream[2], T.cream[3])
    return bar
end

local function tip(frame, title, text)
    if not text then return end
    frame:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(title, 1, 0.82, 0)
        GameTooltip:AddLine(text, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    frame:HookScript("OnLeave", function() GameTooltip:Hide() end)
end

local function check(parent, x, y, spec)
    local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    cb:SetPoint("TOPLEFT", x, y)
    cb:SetSize(26, 26)
    local label = cb.text or cb.Text
    if not label then
        label = cb:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        label:SetPoint("LEFT", cb, "RIGHT", 2, 0)
    end
    label:SetFontObject("GameFontHighlight")
    label:SetText(spec.text)
    cb:SetScript("OnClick", function(self)
        if updating then return end
        spec.set(self:GetChecked() and true or false)
        if spec.rebuild then Menu.Rebuild() else changed() end
    end)
    tip(cb, spec.text, spec.tip)
    controls[#controls + 1] = function() updating = true; cb:SetChecked(spec.get() and true or false); updating = false end
    return 28
end

local function slider(parent, x, y, width, spec)
    local caption = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    caption:SetPoint("TOPLEFT", x, y)
    caption:SetText(spec.text)
    local valueText = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    valueText:SetPoint("TOPRIGHT", parent, "TOPLEFT", x + width, y)
    local s = CreateFrame("Slider", nil, parent, "BackdropTemplate")
    s:SetPoint("TOPLEFT", x, y - 20)
    s:SetSize(width, 14)
    s:SetOrientation("HORIZONTAL")
    s:SetMinMaxValues(spec.min, spec.max)
    s:SetValueStep(spec.step or 1)
    s:SetObeyStepOnDrag(true)
    s:EnableMouseWheel(true)
    s:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    dim(function(a) s:SetBackdropColor(T.inset[1], T.inset[2], T.inset[3], a) end)
    s:SetBackdropBorderColor(T.goldDeep[1], T.goldDeep[2], T.goldDeep[3], 1)
    local thumb = s:CreateTexture(nil, "OVERLAY")
    thumb:SetColorTexture(T.goldLight[1], T.goldLight[2], T.goldLight[3], 1)
    thumb:SetSize(10, 20)
    s:SetThumbTexture(thumb)
    local fill = s:CreateTexture(nil, "ARTWORK")
    fill:SetPoint("TOPLEFT", 1, -1)
    fill:SetPoint("BOTTOMLEFT", 1, 1)
    fill:SetPoint("RIGHT", thumb, "CENTER")
    gradient(fill, T.fillBottom, T.fillTop)
    local step = spec.step or 1
    local function show(v)
        if spec.fmt then valueText:SetText(spec.fmt(v))
        elseif step < 1 then valueText:SetFormattedText("%.2f", v)
        else valueText:SetText(math.floor(v + 0.5)) end
    end
    s:SetScript("OnValueChanged", function(_, v)
        v = math.floor(v / step + 0.5) * step
        show(v)
        if updating then return end
        spec.set(v)
        Menu.ApplyAll()
    end)
    s:SetScript("OnMouseWheel", function(self, d) self:SetValue(self:GetValue() + d * step) end)
    tip(s, spec.text, spec.tip)
    controls[#controls + 1] = function()
        updating = true
        local v = tonumber(spec.get()) or spec.min
        s:SetValue(v); show(v)
        local off = spec.disabled and spec.disabled()
        s:SetEnabled(not off)
        s:SetAlpha(off and 0.4 or 1)
        updating = false
    end
    return 44
end

local function segments(parent, x, y, spec)
    local caption = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    caption:SetPoint("TOPLEFT", x, y)
    caption:SetText(spec.text)
    local buttons = {}
    local w = spec.width or 86
    for i, opt in ipairs(spec.options) do
        local b = flatButton(parent, w, 22, opt[2])
        b:SetPoint("TOPLEFT", x + (i - 1) * (w + 4), y - 18)
        b:SetScript("OnClick", function()
            spec.set(opt[1])
            if spec.rebuild then Menu.Rebuild() else changed() end
        end)
        buttons[i] = b
    end
    controls[#controls + 1] = function()
        local cur = spec.get()
        for i, opt in ipairs(spec.options) do buttons[i]:SetSelected(opt[1] == cur) end
    end
    return 46
end

local function colorSwatch(parent, x, y, spec)
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    b:SetPoint("TOPLEFT", x, y - 2)
    b:SetSize(22, 22)
    b:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    b:SetBackdropBorderColor(T.gold[1], T.gold[2], T.gold[3], 1)
    local label = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    label:SetPoint("LEFT", b, "RIGHT", 8, 0)
    label:SetText(spec.text)
    local function paint()
        local r, g, bb, a = Col(spec.get(), 1, 1, 1, 1)
        b:SetBackdropColor(r, g, bb, a)
    end
    b:SetScript("OnClick", function()
        local r, g, bb, a = Col(spec.get(), 1, 1, 1, 1)
        local function apply(restore)
            local nr, ng, nb, na
            if restore then
                nr, ng, nb, na = restore.r, restore.g, restore.b, restore.a
            else
                nr, ng, nb = ColorPickerFrame:GetColorRGB()
                na = spec.alpha and (ColorPickerFrame.GetColorAlpha and ColorPickerFrame:GetColorAlpha()
                    or (OpacitySliderFrame and 1 - OpacitySliderFrame:GetValue())) or 1
            end
            spec.set({ nr, ng, nb, na or 1 })
            paint()
            Menu.ApplyAll()
        end
        local prev = { r = r, g = g, b = bb, a = a }
        if ColorPickerFrame.SetupColorPickerAndShow then
            ColorPickerFrame:SetupColorPickerAndShow({
                r = r, g = g, b = bb, opacity = a, hasOpacity = spec.alpha and true or false,
                swatchFunc = function() apply() end,
                opacityFunc = function() apply() end,
                cancelFunc = function() apply(prev) end,
            })
        else
            ColorPickerFrame.func = function() apply() end
            ColorPickerFrame.opacityFunc = function() apply() end
            ColorPickerFrame.cancelFunc = function() apply(prev) end
            ColorPickerFrame.hasOpacity = spec.alpha and true or false
            ColorPickerFrame.opacity = 1 - (a or 1)
            ColorPickerFrame:SetColorRGB(r, g, bb)
            ColorPickerFrame:Hide(); ColorPickerFrame:Show()
        end
    end)
    tip(b, spec.text, spec.tip)
    controls[#controls + 1] = paint
    return 28
end

-- LibSharedMedia picker (statusbar textures / fonts): button + scrolling list
local mediaPopup
local function OpenMediaList(anchor, kind, current, onPick)
    local lsm = LSM()
    if not lsm then return end
    if not mediaPopup then
        mediaPopup = CreateFrame("Frame", "WildCHUDCastbarsMediaPopup", UIParent, "BackdropTemplate")
        mediaPopup:SetFrameStrata("FULLSCREEN_DIALOG")
        mediaPopup:SetSize(240, 262)
        mediaPopup:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
        mediaPopup:SetBackdropColor(T.inset[1], T.inset[2], T.inset[3], 0.98)
        mediaPopup:SetBackdropBorderColor(T.gold[1], T.gold[2], T.gold[3], 1)
        mediaPopup:EnableMouse(true)
        mediaPopup.rows = {}
        for i = 1, 12 do
            local r = flatButton(mediaPopup, 230, 20, "")
            r:SetPoint("TOPLEFT", 5, -5 - (i - 1) * 21)
            r.tex = r:CreateTexture(nil, "ARTWORK")
            r.tex:SetPoint("TOPLEFT", 2, -2)
            r.tex:SetPoint("BOTTOMRIGHT", -2, 2)
            r.tex:SetAlpha(0.55)
            mediaPopup.rows[i] = r
        end
        mediaPopup:EnableMouseWheel(true)
        mediaPopup:SetScript("OnMouseWheel", function(self, d)
            self.first = math.max(1, math.min(self.first - d * 3, math.max(1, #self.list - 11)))
            self:Fill()
        end)
        function mediaPopup:Fill()
            for i, r in ipairs(self.rows) do
                local name = self.list[self.first + i - 1]
                if name then
                    r:SetLabel(name)
                    r:SetSelected(name == self.current)
                    if self.kind == "statusbar" then
                        r.tex:SetTexture(LSM():Fetch("statusbar", name)); r.tex:Show()
                    else
                        r.tex:Hide()
                        local path = LSM():Fetch("font", name)
                        if path then pcall(r.label.SetFont, r.label, path, 12, "") end
                    end
                    r:SetScript("OnClick", function() self:Hide(); self.onPick(name) end)
                    r:Show()
                else
                    r:Hide()
                end
            end
        end
        tinsert(UISpecialFrames, "WildCHUDCastbarsMediaPopup")
    end
    local list = {}
    for _, n in ipairs(lsm:List(kind)) do list[#list + 1] = n end
    mediaPopup.list, mediaPopup.kind, mediaPopup.current, mediaPopup.onPick = list, kind, current, onPick
    mediaPopup.first = 1
    for i, n in ipairs(list) do if n == current then mediaPopup.first = math.max(1, i - 5) end end
    mediaPopup:ClearAllPoints()
    mediaPopup:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
    mediaPopup:Fill()
    mediaPopup:SetFrameStrata((window and window:GetFrameStrata() == "FULLSCREEN_DIALOG") and "TOOLTIP" or "FULLSCREEN_DIALOG")
    mediaPopup:Show()
    mediaPopup:Raise()
end

local function mediaPicker(parent, x, y, spec)
    local caption = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    caption:SetPoint("TOPLEFT", x, y)
    caption:SetText(spec.text)
    local b = flatButton(parent, 240, 22, "")
    b:SetPoint("TOPLEFT", x, y - 18)
    b:SetScript("OnClick", function(self)
        if mediaPopup and mediaPopup:IsShown() then mediaPopup:Hide() return end
        OpenMediaList(self, spec.kind, spec.get(), function(name)
            spec.set(name)
            changed()
        end)
    end)
    controls[#controls + 1] = function() b:SetLabel((spec.get() or "Default") .. "  |cffe6c27av|r") end
    return 46
end

local function note(parent, x, y, width, text)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetPoint("TOPLEFT", x, y)
    fs:SetWidth(width)
    fs:SetJustifyH("LEFT")
    fs:SetText(text)
    fs:SetTextColor(T.cream[1], T.cream[2], T.cream[3], 0.85)
    return math.max(16, (fs:GetStringHeight() or 14) + 6)
end

local function button(parent, x, y, spec)
    local b = flatButton(parent, spec.width or 180, 24, spec.text)
    b:SetPoint("TOPLEFT", x, y)
    b.tooltip = spec.tip
    b:SetScript("OnClick", function() spec.func(b) end)
    if spec.refresh then controls[#controls + 1] = function() spec.refresh(b) end end
    return 30
end

-- ------------------------------------------------------------
-- Page specs
-- ------------------------------------------------------------
local function KeyOf(unit, key) return { get = function() return Unit(unit)[key] end,
    set = function(v) Unit(unit)[key] = v end } end
local function Bind(spec, unit, key)
    local k = KeyOf(unit, key); spec.get = spec.get or k.get; spec.set = spec.set or k.set; return spec
end

local UNIT_NAMES = { player = "Player", target = "Target", focus = "Focus", pet = "Pet" }

local function BarPage(unit)
    local items = {}
    local function add(s) items[#items + 1] = s end
    add({ t = "header", text = UNIT_NAMES[unit] .. " castbar" })
    add(Bind({ t = "check", text = "Enable " .. UNIT_NAMES[unit] .. " castbar" }, unit, "enabled"))
    if unit ~= "pet" then
        add({ t = "check", text = "Hide Blizzard's " .. UNIT_NAMES[unit]:lower() .. " castbar",
            get = function() return Unit(unit).hideDefaultBar ~= false end,
            set = function(v) Unit(unit).hideDefaultBar = v end })
    end

    add({ t = "header", text = "Size & position" })
    if unit == "player" then
        add(Bind({ t = "seg", text = "Width", width = 90,
            options = { { "set", "Custom" }, { "essential", "Essentials" }, { "utility", "Utility" } },
            get = function() return Unit(unit).widthSyncMode or "set" end }, unit, "widthSyncMode"))
        add({ t = "check", text = "Count the spell icon in the width (bar + icon = row width)",
            get = function() return Unit(unit).syncIncludeIcon ~= false end,
            set = function(v) Unit(unit).syncIncludeIcon = v end,
            disabled = function() return (Unit(unit).widthSyncMode or "set") == "set" end })
        add(Bind({ t = "seg", text = "Anchor to", width = 90,
            options = { { "screen", "Screen" }, { "essential", "Essentials" }, { "utility", "Utility" } },
            get = function() return Unit(unit).anchorTo or "screen" end }, unit, "anchorTo"))
        add(Bind({ t = "seg", half = true, text = "Side", width = 70,
            options = { { "below", "Below" }, { "above", "Above" } },
            get = function() return Unit(unit).anchorSide or "below" end,
            disabled = function() return (Unit(unit).anchorTo or "screen") == "screen" end }, unit, "anchorSide"))
        add(Bind({ t = "slider", half = true, text = "Gap", min = -50, max = 100,
            get = function() return Unit(unit).anchorGap or 2 end,
            disabled = function() return (Unit(unit).anchorTo or "screen") == "screen" end }, unit, "anchorGap"))
        add(Bind({ t = "slider", half = true, text = "Nudge left / right", min = -200, max = 200,
            get = function() return Unit(unit).anchorNudgeX or 0 end,
            disabled = function() return (Unit(unit).anchorTo or "screen") == "screen" end }, unit, "anchorNudgeX"))
    end
    add(Bind({ t = "slider", half = true, text = "Width", min = 60, max = 600,
        disabled = function() return unit == "player" and (Unit(unit).widthSyncMode or "set") ~= "set" end }, unit, "width"))
    add(Bind({ t = "slider", half = true, text = "Height", min = 6, max = 60 }, unit, "height"))
    local onScreen = function() return unit == "player" and (Unit(unit).anchorTo or "screen") ~= "screen" end
    add(Bind({ t = "slider", half = true, text = "X position", min = -1200, max = 1200, disabled = onScreen }, unit, "offsetX"))
    add(Bind({ t = "slider", half = true, text = "Y position", min = -800, max = 800, disabled = onScreen }, unit, "offsetY"))
    add({ t = "note", text = "Tip: use |cffe6c27aMove bars|r on the left to drag every bar into place." })

    add({ t = "header", text = "Icon & text" })
    if unit == "player" then
        add({ t = "check", text = "Show pushback (+0.5 when damage pushes your cast back)",
            get = function() return Unit(unit).showPushback ~= false end,
            set = function(v) Unit(unit).showPushback = v end })
        add({ t = "check", text = "Show channel ticks",
            tip = "Show the timing tick marks on the player castbar while channeling.",
            get = function() return Unit(unit).showChannelTicks ~= false end,
            set = function(v) Unit(unit).showChannelTicks = v end })
    elseif unit == "target" or unit == "focus" then
        add({ t = "check", text = "Show channel ticks",
            tip = "Show the timing tick marks on this castbar while channeling.",
            get = function() return Unit(unit).showChannelTicks ~= false end,
            set = function(v) Unit(unit).showChannelTicks = v end })
    end
    if unit == "player" and select(2, UnitClass("player")) == "EVOKER" then
        add({ t = "header", text = "Evoker: Mass Disintegrate" })
        add({ t = "seg", text = "Mass Disintegrate", width = 80,
            options = { { "auto", "Auto" }, { "on", "Always" }, { "off", "Off" } },
            tip = "Scalecommander: after each finished Fire Breath / Eternity Surge (Devastation) the next Disintegrate is shown as Mass Disintegrate, in its own colour. Auto = only when the game shows you have the talent; pick Always if Auto doesn't catch it.",
            get = function() return Unit(unit).massDisintegrate or "auto" end,
            set = function(v) Unit(unit).massDisintegrate = v end })
        add({ t = "color", half = true, text = "Mass Disintegrate colour",
            get = function() local c = Unit(unit).massDisintegrateColor or { 0.25, 0.9, 0.45 }; return { c[1], c[2], c[3], 1 } end,
            set = function(v) Unit(unit).massDisintegrateColor = { v[1], v[2], v[3] } end })
        add({ t = "header", text = "Icon" })
    end
    add({ t = "check", half = true, text = "Show spell icon",
        get = function() return Unit(unit).showCastIcon ~= false end,
        set = function(v) Unit(unit).showCastIcon = v end })
    add(Bind({ t = "seg", half = true, text = "Icon side", width = 70,
        options = { { "left", "Left" }, { "right", "Right" } },
        get = function() return Unit(unit).iconSide or "left" end }, unit, "iconSide"))
    add({ t = "slider", half = true, text = "Icon width", min = 8, max = 80,
        get = function() local w = WildCHUDCastbar_IconSize(Unit(unit)); return w end,
        set = function(v) Unit(unit).iconWidth = v end })
    add({ t = "slider", half = true, text = "Icon height", min = 8, max = 80,
        disabled = function() return Unit(unit).iconMatchHeight == true end,
        get = function() local _, h = WildCHUDCastbar_IconSize(Unit(unit)); return h end,
        set = function(v) Unit(unit).iconHeight = v end })
    add({ t = "slider", half = true, text = "Icon X (left / right)", min = -200, max = 200,
        tip = "Moves the icon from its spot next to the bar, on whichever side it is. Negative = left, positive = right.",
        get = function() return Unit(unit).iconOffsetX or 0 end,
        set = function(v) Unit(unit).iconOffsetX = v end })
    add({ t = "slider", half = true, text = "Icon Y (up / down)", min = -200, max = 200,
        tip = "Moves the icon up (positive) or down (negative).",
        get = function() return Unit(unit).iconOffsetY or 0 end,
        set = function(v) Unit(unit).iconOffsetY = v end })
    add({ t = "check", half = true, text = "Icon: match bar height",
        tip = "The icon is always exactly as tall as the bar, so its border lines up with the bar's.",
        get = function() return Unit(unit).iconMatchHeight == true end,
        set = function(v) Unit(unit).iconMatchHeight = v end })
    add(Bind({ t = "slider", half = true, text = "Text size", min = 6, max = 30 }, unit, "textSize"))
    add(Bind({ t = "seg", text = "Timer", width = 100,
        options = { { "remaining", "1.2" }, { "both", "1.2 / 2.5" }, { "none", "Off" } },
        get = function() return Unit(unit).timerFormat or (unit == "player" and "both" or "remaining") end }, unit, "timerFormat"))
    if unit == "player" then
        add({ t = "seg", text = "Timer decimals", width = 70, options = { { 1, "0.0" }, { 0, "0" } },
            get = function() return Unit(unit).timerDecimals == 0 and 0 or 1 end,
            set = function(v) Unit(unit).timerDecimals = v end })
    end
    add(Bind({ t = "check", text = "Cut long spell names at the timer" }, unit, "truncateName"))
    if unit ~= "player" then
        add({ t = "check", text = "Show who they are casting at  (Shadow Bolt > You)",
            tip = "Adds the caster's target after the spell name. \"You\" in red when it is coming at you, players in class colour.",
            get = function() return Unit(unit).showCastTarget ~= false end,
            set = function(v) Unit(unit).showCastTarget = v end })
    end
    add({ t = "media", half = true, kind = "font", text = "Font",
        get = function() return Unit(unit).fontName or (Profile() or {}).fontName end,
        set = function(v) Unit(unit).fontName = v; local l = LSM(); Unit(unit).font = l and l:Fetch("font", v) end })
    add({ t = "media", half = true, kind = "statusbar", text = "Bar texture",
        get = function() return Unit(unit).textureName end,
        set = function(v) Unit(unit).textureName = v; local l = LSM(); Unit(unit).texture = l and l:Fetch("statusbar", v) end })

    add({ t = "header", text = "Colours" })
    add(Bind({ t = "color", half = true, alpha = true, text = "Background" }, unit, "bgColor"))
    if unit == "player" then
        add({ t = "seg", text = "Bar colour", width = 90, rebuild = true,
            options = { { "class", "Class" }, { "ombre", "Rainbow" }, { "custom", "Custom" } },
            get = function() local p = Unit(unit); if p.colorMode == "class" and p.ombre then return "ombre" end return p.colorMode or "class" end,
            set = function(v) local p = Unit(unit); p.colorMode = v; p.ombre = (v == "ombre") end })
        if Unit(unit).colorMode == "custom" then
            add(Bind({ t = "color", half = true, alpha = true, text = "Gradient start" }, unit, "customColor"))
            add(Bind({ t = "color", half = true, alpha = true, text = "Gradient end" }, unit, "customColor2"))
        end
        add(Bind({ t = "slider", half = true, text = "Queue window (sec)", min = 0, max = 1, step = 0.05,
            tip = "Coloured zone at the end of the bar: press your next spell once the bar reaches it." }, unit, "queueWindow"))
        add(Bind({ t = "color", half = true, alpha = true, text = "Queue window colour" }, unit, "queueWindowColor"))
        -- Empower colours only exist on Retail (Evoker). Hidden on WoW Forever.
        if C.HAS_EMPOWER then
            add({ t = "header", text = "Empower cast colours" })
            for i = 1, 4 do
                add({ t = "color", half = true, alpha = true, text = "Stage " .. i .. " tick",
                    get = function() local e = Unit(unit).empowerStageColors; return e and e[i] end,
                    set = function(v) local p = Unit(unit); p.empowerStageColors = p.empowerStageColors or {}; p.empowerStageColors[i] = v end })
                add({ t = "color", half = true, alpha = true, text = "Stage " .. i .. " segment",
                    get = function() local e = Unit(unit).empowerSegColors; return e and e[i] end,
                    set = function(v) local p = Unit(unit); p.empowerSegColors = p.empowerSegColors or {}; p.empowerSegColors[i] = v end })
            end
        end
    else
        add(Bind({ t = "color", half = true, alpha = true, text = "Cast colour" }, unit, "castBarColor"))
        if unit ~= "pet" then
            add(Bind({ t = "color", half = true, alpha = true, text = "Can't interrupt colour",
                tip = "Colour used when the cast cannot be interrupted." }, unit, "castBarProtectedColor"))
        end
        if unit == "target" or unit == "focus" then
            add({ t = "check", text = "Highlight important casts",
                tip = "Casts the game marks as important (for example deadly if not interrupted) get their own colour while you can still kick them.",
                get = function() return Unit(unit).highlightImportant ~= false end,
                set = function(v) Unit(unit).highlightImportant = v end })
            add({ t = "color", half = true, alpha = true, text = "Important cast colour",
                get = function() return Unit(unit).castBarImportantColor or { 1, 0.1, 0.9, 1 } end,
                set = function(v) Unit(unit).castBarImportantColor = v end })
        end
    end
    return items
end

local function FeaturesPage()
    local items = {}
    local function add(s) items[#items + 1] = s end
    local function F(key, default)
        return { get = function() local v = Feat()[key]; if v == nil then return default end return v end,
                 set = function(v) Feat()[key] = v end }
    end
    local function withF(spec, key, default) local b = F(key, default); spec.get, spec.set = b.get, b.set; return spec end
    add({ t = "header", text = "Look" })
    add(withF({ t = "check", text = "Spark", tip = "Bright moving edge at the end of the fill on every bar." }, "spark", true))
    add({ t = "header", text = "Player castbar" })
    add(withF({ t = "check", text = "Latency zone",
        tip = "Red zone at the end of the bar showing your ping. Once the fill reaches it you can already press your next spell." }, "latency", true))
    add(withF({ t = "color", alpha = true, text = "Latency colour" }, "latencyColor", { 1, 0.1, 0.1, 0.55 }))
    add(withF({ t = "check", text = "Show cast target  (Fireball > Hogger)" }, "castTarget", false))
    add({ t = "header", text = "Interrupts" })
    add(withF({ t = "check", text = "Flash \"Interrupted\" / \"Failed\" on the bar",
        tip = "When a cast is interrupted the bar turns red with a short fade. Your own failed casts flash grey." }, "interruptFeedback", true))
    add(withF({ t = "check", half = true, text = "Flash \"Success\" when a cast finishes",
        tip = "The bar flashes green with a short fade when a cast with a cast time completes (player, target, focus and pet bars). Instant spells don't flash." }, "successFeedback", false))
    add(withF({ t = "color", half = true, text = "Success colour" }, "successColor", { 0.15, 0.75, 0.25, 1 }))
    add(withF({ t = "check", text = "Show the spell's icon on the Success flash" }, "successIcon", true))
    add(withF({ t = "check", text = "Shield on casts that can't be interrupted (target / focus)" }, "shield", true))
    add({ t = "header", text = "Menu" })
    add(withF({ t = "slider", text = "Window opacity", min = 0.3, max = 1, step = 0.05,
        set = function(v) Feat().uiAlpha = v; applyOpacity() end }, "uiAlpha", 0.95))
    items[#items].set = function(v) Feat().uiAlpha = v; applyOpacity() end
    return items
end

local newProfileName = ""
local function ProfilesPage()
    local items = {}
    local function add(s) items[#items + 1] = s end
    local db = WildCHUDCastbars.db
    add({ t = "header", text = "Profiles" })
    if not (db and db.GetProfiles) then
        add({ t = "note", text = "Profiles are not available (AceDB missing)." })
        return items
    end
    add({ t = "note", text = "Current profile: |cffe6c27a" .. tostring(db:GetCurrentProfile()) .. "|r" })
    local list = db:GetProfiles({})
    table.sort(list)
    for _, name in ipairs(list) do
        add({ t = "button", half = true, text = name, width = 250,
            refresh = function(b) b:SetSelected(name == db:GetCurrentProfile()) end,
            func = function() db:SetProfile(name); Menu.ApplyAll(); Menu.Rebuild() end })
    end
    add({ t = "input", text = "New profile name",
        get = function() return newProfileName end, set = function(v) newProfileName = v end })
    add({ t = "button", text = "Create & switch", func = function()
        local n = strtrim(newProfileName or "")
        if n ~= "" then db:SetProfile(n); newProfileName = ""; Menu.ApplyAll(); Menu.Rebuild() end
    end })
    add({ t = "header", text = "Copy / reset" })
    for _, name in ipairs(list) do
        if name ~= db:GetCurrentProfile() then
            add({ t = "button", half = true, width = 250, text = "Copy from: " .. name,
                func = function() db:CopyProfile(name); Menu.ApplyAll(); Menu.Rebuild() end })
        end
    end
    add({ t = "button", text = "Reset this profile", tip = "Click twice to reset the current profile to defaults.",
        func = function(b)
            if not b.armed then
                b.armed = true; b:SetLabel("|cffff5555Click again to reset|r")
                C_Timer.After(3, function() b.armed = false; b:SetLabel("Reset this profile") end)
                return
            end
            db:ResetProfile(); Menu.ApplyAll(); Menu.Rebuild()
        end })
    add({ t = "header", text = "Other" })
    add({ t = "button", text = "Open old (Ace) options", func = function()
        if WildCHUDCastbars.OpenAceOptions then window:Hide(); WildCHUDCastbars.OpenAceOptions("") end
    end })
    return items
end

local spellToAdd = ""
local function SpellColorsPage()
    local SC = _G.WildCHUDCastbar_SpellColors
    local items = {}
    local function add(x) items[#items + 1] = x end
    add({ t = "header", text = "Spell colours (player castbar)" })
    if not SC then
        add({ t = "note", text = "Spell colours are not loaded." })
        return items
    end
    add({ t = "check", text = "Colour the player castbar by spell school",
        tip = "Frost spells light blue, Fire orange, Shadow purple ... Spells not on the list keep your normal castbar colour.",
        get = function() return Profile() and Profile().schoolColorOn == true end,
        set = function(v) Profile().schoolColorOn = v end })
    add({ t = "note", text = "Only the player castbar: your own casts can always be read. Interrupted / failed colours still show." })
    add({ t = "header", text = "School colours" })
    for _, school in ipairs(SC.SCHOOLS) do
        add({ t = "color", half = true, text = SC.LABEL[school],
            get = function() local r, g, b = SC.SchoolRGB(school); return { r, g, b, 1 } end,
            set = function(v)
                local p = Profile()
                p.schoolColors = p.schoolColors or {}
                p.schoolColors[school] = { v[1], v[2], v[3] }
            end })
    end
    add({ t = "button", text = "Reset school colours", func = function()
        Profile().schoolColors = nil
        Menu.Rebuild()
    end })
    add({ t = "header", text = "School textures" })
    add({ t = "check", text = "Change the castbar texture by spell school",
        tip = "Own switch, works with or without the colours. Each school can have its own SharedMedia texture; Default keeps your normal castbar texture.",
        get = function() return Profile() and Profile().schoolTexOn == true end,
        set = function(v) Profile().schoolTexOn = v end })
    for _, school in ipairs(SC.SCHOOLS) do
        add({ t = "media", half = true, kind = "statusbar", text = SC.LABEL[school],
            get = function() return SC.SchoolTextures()[school] end,
            set = function(v) SC.SchoolTextures()[school] = v end })
    end
    add({ t = "button", text = "Reset school textures", func = function()
        Profile().schoolTextures = nil
        Menu.Rebuild()
    end })
    add({ t = "note", text = "Light or flat textures show the school colours best; dark, heavily shaded ones mute them." })
    add({ t = "header", text = "Your spells" })
    add({ t = "note", text = "Each spell you know that has a cast time. Click its school to change it (Auto = the built-in school), or click the colour box for your own colour. \"No colour\" keeps your normal castbar colour for that spell. The last button is the spell's texture: Auto = its school's texture; click to pick one, right-click for Auto." })
    local list = SC.ListSpells()
    if #list == 0 then
        add({ t = "note", text = "|cffff8080No spells with a cast time found yet.|r Add one below." })
    end
    for _, sp in ipairs(list) do
        add({ t = "spellrow", name = sp.name, id = sp.id })
    end
    add({ t = "header", text = "Add a spell" })
    add({ t = "input", half = true, text = "Spell name or ID",
        get = function() return spellToAdd end, set = function(v) spellToAdd = v end })
    add({ t = "button", half = true, text = "Add", width = 120, func = function()
        if SC.AddSpell(spellToAdd) then spellToAdd = "" end
        Menu.Rebuild()
    end })
    return items
end

local PAGES = {
    { key = "player", label = "Player", build = function() return BarPage("player") end },
    { key = "spellcolors", label = "Spell Colours", build = SpellColorsPage },
    { key = "target", label = "Target", build = function() return BarPage("target") end },
    { key = "focus", label = "Focus", build = function() return BarPage("focus") end },
    { key = "pet", label = "Pet", build = function() return BarPage("pet") end },
    { key = "features", label = "Features", build = FeaturesPage },
    { key = "controller", label = "Controller", build = function()
        return (WildCHUDCastbars.Gamepad and WildCHUDCastbars.Gamepad.PageItems and WildCHUDCastbars.Gamepad.PageItems()) or {}
    end },
    { key = "profiles", label = "Profiles", build = ProfilesPage },
}

-- ------------------------------------------------------------
-- Page renderer (two-column flow; "half" items pair up)
-- ------------------------------------------------------------
local CONTENT_W = 540
local HALF_W = 250

local function input(parent, x, y, spec)
    local caption = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    caption:SetPoint("TOPLEFT", x, y)
    caption:SetText(spec.text)
    local box = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
    box:SetPoint("TOPLEFT", x + 6, y - 18)
    box:SetSize(230, 24)
    box:SetAutoFocus(false)
    box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    box:SetScript("OnTextChanged", function(self) spec.set(self:GetText()) end)
    box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    controls[#controls + 1] = function() if not box:HasFocus() then box:SetText(spec.get() or "") end end
    return 46
end

-- one spell on the Spell Colours page: icon, name, school button, own colour
local SCHOOL_CYCLE = { "auto", "physical", "holy", "fire", "nature", "frost", "shadow", "arcane", "own", "off" }
local function spellRow(parent, x, y, spec)
    local SC = _G.WildCHUDCastbar_SpellColors
    local key = spec.name:lower()
    local icon = parent:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", x, y - 2)
    icon:SetSize(20, 20)
    icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    local tex = spec.id and ((C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(spec.id))
        or (GetSpellTexture and GetSpellTexture(spec.id)))
    icon:SetTexture(tex or 134400)
    local label = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    label:SetPoint("LEFT", icon, "RIGHT", 6, 0)
    label:SetWidth(148)
    label:SetWordWrap(false)
    label:SetJustifyH("LEFT")
    label:SetText(spec.name)
    local b = flatButton(parent, 150, 22, "")
    b:SetPoint("TOPLEFT", x + 178, y - 1)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b.tooltip = "Left-click: next school. Right-click: back to the built-in school (Auto)."
    local sw = CreateFrame("Button", nil, parent, "BackdropTemplate")
    sw:SetPoint("LEFT", b, "RIGHT", 8, 0)
    sw:SetSize(20, 20)
    sw:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    sw:SetBackdropBorderColor(T.gold[1], T.gold[2], T.gold[3], 1)
    -- texture button (own texture for this spell, or Auto = school texture)
    local tb = flatButton(parent, 160, 22, "")
    tb:SetPoint("LEFT", sw, "RIGHT", 8, 0)
    tb:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    tb.prev = tb:CreateTexture(nil, "ARTWORK")
    tb.prev:SetPoint("TOPLEFT", 2, -2)
    tb.prev:SetPoint("BOTTOMRIGHT", -2, 2)
    tb.prev:SetAlpha(0.45)
    local function paintTex()
        local own = SC.SpellTextures()[key]
        local nameNow = SC.TextureNameFor(spec.name, spec.id)
        local path = SC.Fetch(nameNow)
        if path then tb.prev:SetTexture(path); tb.prev:Show() else tb.prev:Hide() end
        local txt = own and own or ("Auto" .. (nameNow and (": " .. nameNow) or ""))
        if not SC.TexEnabled() then txt = "|cff888888" .. txt .. "|r" end
        tb:SetLabel(txt)
    end
    tb:SetScript("OnClick", function(self, btn)
        if btn == "RightButton" then
            SC.SpellTextures()[key] = nil
            paintTex()
            return
        end
        OpenMediaList(self, "statusbar", SC.SpellTextures()[key], function(n)
            SC.SpellTextures()[key] = n
            paintTex()
        end)
    end)
    tip(tb, "Texture", "Left-click: pick a texture for this spell. Right-click: Auto (its school's texture). Needs \"Change the castbar texture by spell school\" on.")
    controls[#controls + 1] = paintTex
    local function Mode() return SC.Picks()[key] or "auto" end
    local function paint()
        local m = Mode()
        local school = (m == "auto") and SC.BuiltinSchool(spec.name, spec.id) or m
        local r, g, bb
        if m == "own" then
            local c = SC.OwnColors()[key]
            r, g, bb = (c and c[1]) or 1, (c and c[2]) or 1, (c and c[3]) or 1
        elseif m == "off" then
            r, g, bb = 0.3, 0.3, 0.3
        elseif school then
            r, g, bb = SC.SchoolRGB(school)
        else
            r, g, bb = 0.3, 0.3, 0.3
        end
        local text = (m == "auto") and ("Auto: " .. (school and SC.LABEL[school] or "none")) or SC.LABEL[m]
        b:SetLabel(("|cff%02x%02x%02x%s|r"):format(r * 255, g * 255, bb * 255, text))
        sw:SetBackdropColor(r, g, bb, 1)
    end
    b:SetScript("OnClick", function(_, btn)
        local picks = SC.Picks()
        if btn == "RightButton" then
            picks[key] = nil
        else
            local cur, nxt = Mode(), "auto"
            for i, v in ipairs(SCHOOL_CYCLE) do
                if v == cur then nxt = SCHOOL_CYCLE[i % #SCHOOL_CYCLE + 1] end
            end
            if nxt == "auto" and not SC.BuiltinSchool(spec.name, spec.id) then nxt = "physical" end
            picks[key] = (nxt ~= "auto") and nxt or nil
        end
        paint(); paintTex()
    end)
    sw:SetScript("OnClick", function()
        local own = SC.OwnColors()
        local c = own[key] or { 1, 1, 1 }
        local function apply(restore)
            local nr, ng, nb
            if restore then nr, ng, nb = restore[1], restore[2], restore[3] else nr, ng, nb = ColorPickerFrame:GetColorRGB() end
            own[key] = { nr, ng, nb }
            SC.Picks()[key] = "own"
            paint()
        end
        local prev = { c[1], c[2], c[3] }
        if ColorPickerFrame.SetupColorPickerAndShow then
            ColorPickerFrame:SetupColorPickerAndShow({ r = c[1], g = c[2], b = c[3], hasOpacity = false,
                swatchFunc = function() apply() end, cancelFunc = function() apply(prev) end })
        else
            ColorPickerFrame.func = function() apply() end
            ColorPickerFrame.cancelFunc = function() apply(prev) end
            ColorPickerFrame.hasOpacity = false
            ColorPickerFrame:SetColorRGB(c[1], c[2], c[3])
            ColorPickerFrame:Hide(); ColorPickerFrame:Show()
        end
    end)
    tip(sw, "Own colour", "Pick any colour for this spell.")
    controls[#controls + 1] = paint
    return 26
end

local RENDER = {
    spellrow = spellRow,
    check = check, seg = segments, color = colorSwatch, media = mediaPicker, button = button, input = input,
    slider = function(p, x, y, s) return slider(p, x, y, s.half and HALF_W - 10 or CONTENT_W - 20, s) end,
}

local currentPage = "player"

local function RenderPage(scrollChild, items)
    local y, col, rowH = -4, 0, 0
    for _, it in ipairs(items) do
        if it.t == "header" then
            if col == 1 then y = y - rowH; col = 0; rowH = 0 end
            y = y - 6
            header(scrollChild, 0, y, CONTENT_W, it.text)
            y = y - 28
        elseif it.t == "note" then
            if col == 1 then y = y - rowH; col = 0; rowH = 0 end
            y = y - note(scrollChild, 4, y, CONTENT_W - 8, it.text)
        else
            local x = 4
            if it.half then
                x = col == 1 and (HALF_W + 24) or 4
            elseif col == 1 then
                y = y - rowH; col = 0; rowH = 0
            end
            local h = RENDER[it.t](scrollChild, x, y, it)
            if it.half then
                rowH = math.max(rowH, h)
                if col == 1 then y = y - rowH; col = 0; rowH = 0 else col = 1 end
            else
                y = y - h
            end
        end
    end
    if col == 1 then y = y - rowH end
    return -y + 10
end

function Menu.Rebuild()
    if not window then return end
    if window.page then window.page:Hide(); window.page:SetParent(nil) end
    wipe(controls)
    local sf = window.scroll
    local child = CreateFrame("Frame", nil, sf)
    child:SetSize(CONTENT_W, 10)
    sf:SetScrollChild(child)
    window.page = child
    local def
    for _, p in ipairs(PAGES) do if p.key == currentPage then def = p end end
    local h = RenderPage(child, def.build())
    child:SetHeight(h)
    sf:SetVerticalScroll(0)
    for _, b in ipairs(window.navButtons) do b:SetSelected(b.key == currentPage) end
    for _, fn in ipairs(controls) do fn() end
end

-- ------------------------------------------------------------
-- Move mode: show every bar and drag it into place
-- ------------------------------------------------------------
local moveMode = false
local moveTicker

local function MovableBars()
    local list = {}
    local function add(unit, bar) if bar then list[#list + 1] = { unit = unit, bar = bar } end end
    add("player", WildCHUDCastbars.GetCastBar and WildCHUDCastbars:GetCastBar())
    add("target", WildCHUDCastbars.GetTargetCastBar and WildCHUDCastbars:GetTargetCastBar())
    add("focus", _G.WildCHUDCastbarFocus and _G.WildCHUDCastbarFocus.GetCastBar and _G.WildCHUDCastbarFocus:GetCastBar())
    local _, cls = UnitClass("player")
    if WildCHUDCastbars.Features and (cls == "WARLOCK" or cls == "HUNTER" or cls == "MAGE" or Unit("pet").enabled) then
        add("pet", WildCHUDCastbars.Features.ShowPetPreview(true))
    end
    return list
end

local function SetMoveMode(on)
    moveMode = on
    local bars = MovableBars()
    for _, e in ipairs(bars) do
        local bar, unit = e.bar, e.unit
        bar:SetMovable(on)
        bar:EnableMouse(on)
        if on then
            bar:RegisterForDrag("LeftButton")
            bar:SetScript("OnDragStart", function(self) self:StartMoving() end)
            bar:SetScript("OnDragStop", function(self)
                self:StopMovingOrSizing()
                local cx, cy = self:GetCenter()
                local ux, uy = UIParent:GetCenter()
                local cfg = Unit(unit)
                cfg.anchorPoint = "CENTER"
                cfg.offsetX = math.floor(cx - ux + 0.5)
                cfg.offsetY = math.floor(cy - uy + 0.5)
                if unit == "player" then cfg.anchorTo = "screen" end   -- dragged: placed freely now
                changed()
            end)
        else
            bar:SetScript("OnDragStart", nil)
            bar:SetScript("OnDragStop", nil)
        end
    end
    if on then
        if WildCHUDCastbars.ShowPreviewCastBar then WildCHUDCastbars:ShowPreviewCastBar() end
        if WildCHUDCastbars.ShowTargetPreviewCastBar then WildCHUDCastbars:ShowTargetPreviewCastBar() end
        if _G.WildCHUDCastbarFocus and _G.WildCHUDCastbarFocus.ShowFocusPreviewCastBar then _G.WildCHUDCastbarFocus:ShowFocusPreviewCastBar() end
        -- keep the previews alive while moving
        moveTicker = C_Timer.NewTicker(5, function()
            for _, e in ipairs(bars) do if e.bar.previewTimer then e.bar.previewTimer = 0 end end
        end)
    else
        if moveTicker then moveTicker:Cancel(); moveTicker = nil end
        if WildCHUDCastbars.HidePreviewCastBar then WildCHUDCastbars:HidePreviewCastBar() end
        if WildCHUDCastbars.HideTargetPreviewCastBar then WildCHUDCastbars:HideTargetPreviewCastBar() end
        if _G.WildCHUDCastbarFocus and _G.WildCHUDCastbarFocus.HideFocusPreviewCastBar then _G.WildCHUDCastbarFocus:HideFocusPreviewCastBar() end
        if WildCHUDCastbars.Features then WildCHUDCastbars.Features.ShowPetPreview(false) end
    end
    if window and window.moveButton then
        window.moveButton:SetSelected(on)
        window.moveButton:SetLabel(on and "Lock bars" or "Move bars")
    end
end
Menu.SetMoveMode = SetMoveMode

-- ------------------------------------------------------------
-- Window
-- ------------------------------------------------------------
local function styleWindow(frame, headerHeight)
    frame:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    dim(function(a) frame:SetBackdropColor(T.bg[1], T.bg[2], T.bg[3], a) end)
    frame:SetBackdropBorderColor(T.gold[1], T.gold[2], T.gold[3], 1)
    local inner = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    inner:SetPoint("TOPLEFT", 3, -3)
    inner:SetPoint("BOTTOMRIGHT", -3, 3)
    inner:SetBackdrop({ edgeFile = WHITE, edgeSize = 1 })
    inner:SetBackdropBorderColor(T.goldLight[1], T.goldLight[2], T.goldLight[3], 0.35)
    inner:EnableMouse(false)
    local band = frame:CreateTexture(nil, "BORDER")
    band:SetPoint("TOPLEFT", 4, -4)
    band:SetPoint("TOPRIGHT", -4, -4)
    band:SetHeight(headerHeight)
    gradient(band, T.tealBottom, T.tealTop)
    local rule = frame:CreateTexture(nil, "ARTWORK")
    rule:SetPoint("TOPLEFT", band, "BOTTOMLEFT")
    rule:SetPoint("TOPRIGHT", band, "BOTTOMRIGHT")
    rule:SetHeight(2)
    gradient(rule, T.goldDeep, T.goldLight)
end

local function Build()
    if window then return end
    window = CreateFrame("Frame", "WildCHUDCastbarsOptions", UIParent, "BackdropTemplate")
    window:SetSize(780, 640)
    window:SetPoint("CENTER")
    window:SetFrameStrata("DIALOG")
    window:SetToplevel(true)
    window:SetClampedToScreen(true)
    window:SetMovable(true)
    window:EnableMouse(true)
    window:RegisterForDrag("LeftButton")
    window:SetScript("OnDragStart", function(self) self:StartMoving() end)
    window:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    styleWindow(window, 62)

    local logo = window:CreateTexture(nil, "ARTWORK")
    logo:SetPoint("TOPLEFT", 18, -16)
    logo:SetSize(36, 36)
    logo:SetTexture(LOGO)
    logo:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    local title = window:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
    title:SetPoint("TOPLEFT", 64, -16)
    title:SetText("WildCHUD Castbars")
    title:SetTextColor(T.goldLight[1], T.goldLight[2], T.goldLight[3])
    local sub = window:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -5)
    sub:SetText("Player, target, focus and pet castbars." .. (C.IS_FOREVER and "  |cffe6c27aWoW Forever|r" or "") .. "  Drag to move, corner to resize.")
    sub:SetTextColor(T.cream[1], T.cream[2], T.cream[3])
    local close = CreateFrame("Button", nil, window, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -6, -6)

    -- navigation
    header(window, 16, -78, 170, "Castbars")
    window.navButtons = {}
    for i, p in ipairs(PAGES) do
        local b = flatButton(window, 170, 26, p.label)
        b:SetPoint("TOPLEFT", 16, -104 - (i - 1) * 30)
        b.key = p.key
        b:SetScript("OnClick", function() currentPage = p.key; Menu.Rebuild() end)
        window.navButtons[i] = b
    end
    window.moveButton = flatButton(window, 170, 26, "Move bars")
    window.moveButton:SetPoint("BOTTOMLEFT", 16, 52)
    window.moveButton.tooltip = "Shows every bar so you can drag it. Click again to lock."
    window.moveButton:SetScript("OnClick", function() SetMoveMode(not moveMode) end)
    local reset = flatButton(window, 170, 26, "Test cast (player)")
    reset:SetPoint("BOTTOMLEFT", 16, 20)
    reset.tooltip = "Click to show or hide a preview of the player cast bar."
    reset:SetScript("OnClick", function()
        if WildCHUDCastbars.ShowPreviewCastBar then
            if WildCHUDCastbars.previewActive then
                if WildCHUDCastbars.HidePreviewCastBar then WildCHUDCastbars:HidePreviewCastBar() end
            else
                WildCHUDCastbars:ShowPreviewCastBar()
            end
        end
    end)

    -- content area
    local area = CreateFrame("Frame", nil, window, "BackdropTemplate")
    area:SetPoint("TOPLEFT", 202, -78)
    area:SetPoint("BOTTOMRIGHT", -16, 16)
    area:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    dim(function(a) area:SetBackdropColor(T.inset[1], T.inset[2], T.inset[3], a * 0.8) end)
    area:SetBackdropBorderColor(T.goldDeep[1], T.goldDeep[2], T.goldDeep[3], 1)
    local sf = CreateFrame("ScrollFrame", nil, area)
    sf:SetPoint("TOPLEFT", 8, -8)
    sf:SetPoint("BOTTOMRIGHT", -8, 8)
    sf:EnableMouseWheel(true)
    sf:SetScript("OnMouseWheel", function(self, d)
        local child = self:GetScrollChild()
        local max = math.max(0, (child and child:GetHeight() or 0) - self:GetHeight())
        self:SetVerticalScroll(math.max(0, math.min(max, self:GetVerticalScroll() - d * 40)))
    end)
    window.scroll = sf

    -- ------------------------------------------------------------
    -- Minimise button (next to the X) and a drag corner to resize
    -- ------------------------------------------------------------
    local FULL_W, FULL_H, MIN_H = 780, 640, 70
    local MIN_SCALE, MAX_SCALE = 0.55, 1.6

    -- pin the window by its top-left corner, so it shrinks / grows from there
    local function PinTopLeft(scale)
        local left, top = window:GetLeft(), window:GetTop()
        if not (left and top) then return end
        local old = window:GetScale()
        scale = scale or old
        -- same spot on screen at the new scale
        local x, y = left * old / scale, top * old / scale
        window:SetScale(scale)
        window:ClearAllPoints()
        window:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, y)
    end

    local grip = CreateFrame("Button", nil, window)
    grip:SetSize(18, 18)
    grip:SetPoint("BOTTOMRIGHT", -3, 3)
    grip:SetFrameLevel(window:GetFrameLevel() + 20)
    grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
    grip.tooltip = "Drag to make the window bigger or smaller. Right-click: normal size."
    grip:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
        GameTooltip:SetText(self.tooltip, 1, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    grip:SetScript("OnLeave", function() GameTooltip:Hide() end)
    grip:RegisterForClicks("RightButtonUp")
    grip:SetScript("OnClick", function()
        PinTopLeft(1)
        Feat().menuScale = 1
    end)
    grip:SetScript("OnMouseDown", function(self, btn)
        if btn ~= "LeftButton" then return end
        PinTopLeft()
        local ui = UIParent:GetEffectiveScale()
        local cx, cy = GetCursorPosition()
        -- the window's top-left corner and the cursor, in screen pixels
        local s0 = window:GetScale()
        local tlx, tly = window:GetLeft() * s0 * ui, window:GetTop() * s0 * ui
        local d0 = math.max(40, math.sqrt((cx - tlx) ^ 2 + (cy - tly) ^ 2))
        self:SetScript("OnUpdate", function()
            local x, y = GetCursorPosition()
            local d = math.sqrt((x - tlx) ^ 2 + (y - tly) ^ 2)
            local s = math.max(MIN_SCALE, math.min(MAX_SCALE, s0 * d / d0))
            s = math.floor(s * 100 + 0.5) / 100
            if s ~= window:GetScale() then PinTopLeft(s) end
        end)
    end)
    grip:SetScript("OnMouseUp", function(self)
        self:SetScript("OnUpdate", nil)
        Feat().menuScale = window:GetScale()
    end)
    grip:SetScript("OnHide", function(self) self:SetScript("OnUpdate", nil) end)
    window.grip = grip

    -- Blizzard's own "hide" button art, the same size as the X beside it
    local mini = CreateFrame("Button", nil, window)
    do
        local w, h = close:GetSize()
        if not w or w < 16 then w, h = 32, 32 end
        mini:SetSize(w, h)
    end
    mini:SetPoint("RIGHT", close, "LEFT", 4, 0)
    mini:SetFrameLevel(close:GetFrameLevel())
    mini:SetNormalTexture("Interface\\Buttons\\UI-Panel-HideButton-Up")
    mini:SetPushedTexture("Interface\\Buttons\\UI-Panel-HideButton-Down")
    mini:SetDisabledTexture("Interface\\Buttons\\UI-Panel-HideButton-Disabled")
    mini:SetHighlightTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Highlight", "ADD")
    mini.tooltip = "Minimise: only the title bar stays, so you can see your bars."
    mini:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(self.tooltip, 1, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    mini:SetScript("OnLeave", function() GameTooltip:Hide() end)
    local hiddenKids = {}
    local function Restore()
        window.minimised = false
        window:SetHeight(FULL_H)
        for i = 1, #hiddenKids do
            local o = hiddenKids[i]
            if o and o.Show then pcall(o.Show, o) end
        end
        wipe(hiddenKids)
        mini.tooltip = "Minimise: only the title bar stays, so you can see your bars."
    end
    local function Fold()
        window.minimised = true
        -- hide everything that starts below the title bar: child frames
        -- and the window's own texts / lines
        wipe(hiddenKids)
        local line = (window:GetTop() or 0) - MIN_H + 4
        local function fold(o)
            if o == close or o == mini or not (o.IsShown and o.Hide and o.GetTop) then return end
            if not o:IsShown() then return end
            local top = o:GetTop()
            if top and top < line then
                hiddenKids[#hiddenKids + 1] = o
                o:Hide()
            end
        end
        for _, k in ipairs({ window:GetChildren() }) do pcall(fold, k) end
        for _, r in ipairs({ window:GetRegions() }) do pcall(fold, r) end
        window:SetHeight(MIN_H)
        if mediaPopup then mediaPopup:Hide() end
        mini.tooltip = "Open the window again."
    end
    local function SetMinimised(on)
        on = on and true or false
        if (window.minimised and true or false) == on then return end
        PinTopLeft()
        if on then Fold() else Restore() end
    end
    mini:RegisterForClicks("AnyUp")
    mini:SetScript("OnClick", function() SetMinimised(not window.minimised) end)
    window.SetMinimised = SetMinimised
    -- minimised: a click anywhere on the title bar opens it again
    -- (dragging still moves it); otherwise a double-click folds it
    local downX, downY
    window:SetScript("OnMouseDown", function(_, btn)
        if btn == "LeftButton" then downX, downY = GetCursorPosition() end
    end)
    window:SetScript("OnMouseUp", function(self, btn)
        if btn ~= "LeftButton" then return end
        local cx, cy = GetCursorPosition()
        local moved = downX and (math.abs(cx - downX) + math.abs(cy - downY)) > 6
        downX, downY = nil, nil
        if moved then self.pcbLastClick = nil return end
        if self.minimised then
            SetMinimised(false)
            self.pcbLastClick = nil
            return
        end
        local now = GetTime()
        local top = self:GetTop()
        local eff = self:GetEffectiveScale()
        local inHeader = top and (top * eff - cy) <= 64 * eff
        if inHeader and self.pcbLastClick and now - self.pcbLastClick < 0.35 then
            self.pcbLastClick = nil
            SetMinimised(true)
        else
            self.pcbLastClick = inHeader and now or nil
        end
    end)

    -- your saved window size
    do
        local s = tonumber(Feat().menuScale)
        if s and s >= MIN_SCALE and s <= MAX_SCALE and s ~= 1 then window:SetScale(s) end
    end

    window:SetScript("OnHide", function(self)
        self:SetFrameStrata("DIALOG")   -- may have been raised above the Settings window
        if mediaPopup then mediaPopup:Hide() end
        if moveMode then SetMoveMode(false) end
    end)
    tinsert(UISpecialFrames, "WildCHUDCastbarsOptions")
    applyOpacity()
end

function Menu.Open(page)
    Build()
    if page then currentPage = page end
    -- opening it (slash command, minimap, a page link) always unfolds it
    if window.minimised and window.SetMinimised then window.SetMinimised(false) end
    window:Show()
    Menu.Rebuild()
end

function Menu.Toggle()
    if window and window:IsShown() and window.minimised and window.SetMinimised then
        window.SetMinimised(false)          -- folded up: open it instead of closing it
    elseif window and window:IsShown() then
        window:Hide()
    else
        Menu.Open()
    end
end

-- ------------------------------------------------------------
-- Open from WildCHUD menu and /chud castconfig
-- ------------------------------------------------------------
WildCHUDCastbars.OpenAceOptions = function()
    if WildCHUDCastbars.OpenLegacyOptions then WildCHUDCastbars.OpenLegacyOptions() end
end
WildCHUDCastbars.OpenOptions = function(page)
    Menu.Open(page)
end
function WildCHUDCastbars_OnAddonCompartmentClick()
    Menu.Toggle()
end

-- WildCHUD 0.2.23: cast bar settings are in the /chud menu, not a separate Settings category.

local boot = CreateFrame("Frame")
boot:RegisterEvent("PLAYER_LOGIN")
boot:SetScript("OnEvent", function()
    C_Timer.After(1, function() pcall(Menu.ApplyAll) end)
end)
