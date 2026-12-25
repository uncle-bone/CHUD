-- ======================================================
-- WildCHUDCastbars :: Controller (gamepad) support
-- Works in WoW: Forever's gamepad mode and on Retail with a controller.
--
-- Options window with a controller:
--   D-pad / left stick : move the gold highlight
--   Left / Right       : change a slider (otherwise move sideways)
--   X / Y              : slider -10 / +10 steps
--   A                  : click / toggle / open a texture or font list / pick
--   B                  : close an open list, otherwise close the window
--   LB / RB            : previous / next page (Player, Target, Focus ...)
--   LT / RT, R-stick   : scroll the page
--   Start / Back       : close the window
-- Input comes from Frame:EnableGamePadButton + OnGamePadButtonDown (only the
-- top-most enabled frame gets it). It is switched off before combat starts
-- (protected API) and while Blizzard's colour picker is open.
--
-- Castbar extras (C_GamePad): rumble when your cast is interrupted and the
-- controller light in your class colour while you cast.
-- Everything is skipped on clients without these APIs.
-- ======================================================

local WildCHUDCastbars = _G.WildCHUDCastbars
if not WildCHUDCastbars then return end

local Pad = {}
WildCHUDCastbars.Gamepad = Pad

local HAS_PAD_INPUT = CreateFrame("Frame").EnableGamePadButton ~= nil

local function Feat()
    local p = WildCHUDCastbars.db and WildCHUDCastbars.db.profile
    if not p then return {} end
    p.features = p.features or {}
    return p.features
end
local function Opt(key, default)
    local v = Feat()[key]
    if v == nil then return default end
    return v
end

function Pad.IsUsingGamepad()
    if IsUsingGamepad then
        local ok, r = pcall(IsUsingGamepad)
        if ok and r then return true end
    end
    return false
end

function Pad.IsPadEnabled()
    if C_GamePad and C_GamePad.IsEnabled then
        local ok, r = pcall(C_GamePad.IsEnabled)
        if ok then return r and true or false end
    end
    return false
end

-- ------------------------------------------------------
-- Geometry helpers
-- ------------------------------------------------------
local function Rect(f)
    local l, b, w, h = f:GetRect()
    if not l then return end
    local s = f:GetEffectiveScale()
    return l * s, b * s, w * s, h * s
end
local function Center(f)
    local l, b, w, h = Rect(f)
    if not l then return end
    return l + w / 2, b + h / 2
end
local function Inside(x, y, f)
    local l, b, w, h = Rect(f)
    if not l then return false end
    return x >= l and x <= l + w and y >= b and y <= b + h
end

local function Window() return _G.WildCHUDCastbarsOptions end
local function WindowOpen() local w = Window(); return w and w:IsShown() end
local function MediaPopup()
    local m = _G.WildCHUDCastbarsMediaPopup
    if m and m:IsShown() then return m end
end
local function BlizzColourPickerOpen()
    return _G.ColorPickerFrame and _G.ColorPickerFrame:IsShown()
end

local function ClippedAway(f, x, y, root)
    local p = f:GetParent()
    while p and p ~= UIParent do
        if p.GetObjectType and p:GetObjectType() == "ScrollFrame" and not Inside(x, y, p) then return true end
        if p == root then break end
        p = p:GetParent()
    end
    return false
end

local function IsCandidate(f, root)
    if not (f.IsVisible and f:IsVisible()) then return false end
    local t = f:GetObjectType()
    if t == "Slider" then
        if f.GetOrientation and f:GetOrientation() == "VERTICAL" then return false end
        if f.IsEnabled and not f:IsEnabled() then return false end
    elseif t == "Button" or t == "CheckButton" then
        if f.IsEnabled and not f:IsEnabled() then return false end
    else
        return false
    end
    if f.GetEffectiveAlpha and f:GetEffectiveAlpha() < 0.05 then return false end
    local _, _, w, h = Rect(f)
    if not w or w < 6 or h < 6 then return false end
    local x, y = Center(f)
    if not Inside(x, y, root) then return false end
    if ClippedAway(f, x, y, root) then return false end
    return true
end

local function Collect(root, out)
    out = out or {}
    for _, c in ipairs({ root:GetChildren() }) do
        if c:IsShown() then
            if IsCandidate(c, root) then out[#out + 1] = c end
            Collect(c, out)
        end
    end
    return out
end

local function Candidates()
    local m = MediaPopup()
    if m then return Collect(m), m end
    local w = Window()
    if not w then return {}, nil end
    return Collect(w), w
end

-- ------------------------------------------------------
-- Focus
-- ------------------------------------------------------
local input, hl, hint, watcher
local focus
local held, heldT, heldRepeat
local stickT = 0

local function SetFocus(f)
    if focus and focus ~= f then
        local leave = focus:GetScript("OnLeave")
        if leave then pcall(leave, focus) end
    end
    focus = f
    if not hl then return end
    if not f then hl:Hide() return end
    hl:ClearAllPoints()
    hl:SetPoint("TOPLEFT", f, "TOPLEFT", -3, 3)
    hl:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 3, -3)
    hl:Show()
    local enter = f:GetScript("OnEnter")
    if enter then pcall(enter, f) end
end

local function FocusValid(list)
    if not focus then return false end
    for _, c in ipairs(list) do if c == focus then return true end end
    return false
end

local function FirstOf(list)
    local best, bx, by
    for _, c in ipairs(list) do
        local x, y = Center(c)
        if x and (not best or y > by + 4 or (math.abs(y - by) <= 4 and x < bx)) then best, bx, by = c, x, y end
    end
    return best
end

local function Nearest(list, dir)
    local fx, fy = Center(focus)
    if not fx then return nil end
    local best, bestScore
    for _, c in ipairs(list) do
        if c ~= focus then
            local x, y = Center(c)
            local dx, dy = x - fx, y - fy
            local ok, score
            if dir == "down" then ok = dy < -4; score = -dy + math.abs(dx) * 0.45
            elseif dir == "up" then ok = dy > 4; score = dy + math.abs(dx) * 0.45
            elseif dir == "right" then ok = dx > 4 and math.abs(dy) < 30; score = dx + math.abs(dy) * 2
            else ok = dx < -4 and math.abs(dy) < 30; score = -dx + math.abs(dy) * 2 end
            if ok and (not bestScore or score < bestScore) then best, bestScore = c, score end
        end
    end
    return best
end

-- scroll the scroll area (or list) the focus is in
local function Scroll(delta)
    local m = MediaPopup()
    if m then
        local wheel = m:GetScript("OnMouseWheel")
        if wheel then pcall(wheel, m, delta) return true end
        return false
    end
    local w = Window()
    local sf = w and w.scroll
    if sf then
        local wheel = sf:GetScript("OnMouseWheel")
        if wheel then pcall(wheel, sf, delta) return true end
    end
    return false
end

local Move
Move = function(dir, retried)
    local list = Candidates()
    if #list == 0 then SetFocus(nil) return end
    if not FocusValid(list) then SetFocus(FirstOf(list)) return end
    local n = Nearest(list, dir)
    if n then SetFocus(n) return end
    if not retried and (dir == "down" or dir == "up") and Scroll(dir == "down" and -1 or 1) then
        C_Timer.After(0.05, function() Move(dir, true) end)
    end
end

local function SliderStep(sl, sign, mult)
    local lo, hi = sl:GetMinMaxValues()
    local step = (sl.GetValueStep and sl:GetValueStep()) or 0
    if not step or step <= 0 then step = ((hi or 1) - (lo or 0)) / 100 end
    local v = (sl:GetValue() or 0) + sign * step * (mult or 1)
    if lo and v < lo then v = lo end
    if hi and v > hi then v = hi end
    sl:SetValue(v)
end

local function RefocusSoon()
    C_Timer.After(0.08, function()
        local list = Candidates()
        if not FocusValid(list) then SetFocus(FirstOf(list)) end
    end)
end

local function Activate(f)
    if not f or f:GetObjectType() == "Slider" then return end
    f:Click("LeftButton")
    C_Timer.After(0.08, function()
        if MediaPopup() then SetFocus(FirstOf((Candidates())))
        elseif focus and not focus:IsVisible() then SetFocus(FirstOf((Candidates()))) end
    end)
end

local function CloseWindow()
    local m = MediaPopup()
    if m then m:Hide(); RefocusSoon() return end
    local w = Window()
    if w then w:Hide() end
end

-- previous / next page of the left navigation
local function StepPage(sign)
    if MediaPopup() then return end
    local w = Window()
    local nav = w and w.navButtons
    if not nav or #nav == 0 then return end
    local cur = 1
    for i, b in ipairs(nav) do if b.selected then cur = i break end end
    local n = cur + sign
    if n < 1 then n = #nav elseif n > #nav then n = 1 end
    nav[n]:Click("LeftButton")
    C_Timer.After(0.08, function() SetFocus(FirstOf((Candidates()))) end)
end

local ACTIONS = {
    PADDUP = function() Move("up") end,
    PADDDOWN = function() Move("down") end,
    PADDLEFT = function()
        if focus and focus:GetObjectType() == "Slider" then SliderStep(focus, -1) else Move("left") end
    end,
    PADDRIGHT = function()
        if focus and focus:GetObjectType() == "Slider" then SliderStep(focus, 1) else Move("right") end
    end,
    PAD3 = function() if focus and focus:GetObjectType() == "Slider" then SliderStep(focus, -1, 10) end end,
    PAD4 = function() if focus and focus:GetObjectType() == "Slider" then SliderStep(focus, 1, 10) end end,
    PAD1 = function()
        local list = Candidates()
        if not FocusValid(list) then SetFocus(FirstOf(list)) return end
        Activate(focus)
    end,
    PAD2 = CloseWindow,
    PADLSHOULDER = function() StepPage(-1) end,
    PADRSHOULDER = function() StepPage(1) end,
    PADLTRIGGER = function() Scroll(1); RefocusSoon() end,
    PADRTRIGGER = function() Scroll(-1); RefocusSoon() end,
    PADBACK = CloseWindow,
    PADFORWARD = CloseWindow,
}
local REPEAT = { PADDUP = true, PADDDOWN = true, PADDLEFT = true, PADDRIGHT = true, PAD3 = true, PAD4 = true }

local Disable

local function Build()
    if input then return end
    input = CreateFrame("Frame", "WildCHUDCastbars_GamepadInput", UIParent)
    input:Hide()
    input:EnableMouse(false)
    input:SetScript("OnGamePadButtonDown", function(_, button)
        local fn = ACTIONS[button]
        if fn then pcall(fn) end
        if REPEAT[button] then held, heldT, heldRepeat = button, 0, false end
    end)
    input:SetScript("OnGamePadButtonUp", function(_, button) if button == held then held = nil end end)
    input:SetScript("OnGamePadStick", function(_, stick, x, y)
        if type(stick) ~= "string" then return end
        local now = GetTime()
        if now - stickT < 0.16 then return end
        x, y = tonumber(x) or 0, tonumber(y) or 0
        if stick:find("Right") or stick:find("Camera") or stick:find("Look") then
            if math.abs(y) > 0.55 then stickT = now; Scroll(y > 0 and 1 or -1) end
        elseif stick:find("Left") or stick:find("Movement") then
            if math.abs(y) > 0.6 and math.abs(y) >= math.abs(x) then stickT = now; pcall(ACTIONS[y > 0 and "PADDUP" or "PADDDOWN"])
            elseif math.abs(x) > 0.6 then stickT = now; pcall(ACTIONS[x > 0 and "PADDRIGHT" or "PADDLEFT"]) end
        end
    end)
    input:SetScript("OnUpdate", function(_, elapsed)
        if not held then return end
        heldT = heldT + elapsed
        if heldT >= (heldRepeat and 0.08 or 0.35) then
            heldT, heldRepeat = 0, true
            local fn = ACTIONS[held]
            if fn then pcall(fn) end
        end
    end)

    hl = CreateFrame("Frame", nil, UIParent)
    hl:SetFrameStrata("TOOLTIP")
    hl:Hide()
    local e = {}
    for i = 1, 4 do e[i] = hl:CreateTexture(nil, "OVERLAY"); e[i]:SetColorTexture(1, 0.82, 0.1, 0.95) end
    e[1]:SetPoint("TOPLEFT"); e[1]:SetPoint("TOPRIGHT"); e[1]:SetHeight(2)
    e[2]:SetPoint("BOTTOMLEFT"); e[2]:SetPoint("BOTTOMRIGHT"); e[2]:SetHeight(2)
    e[3]:SetPoint("TOPLEFT"); e[3]:SetPoint("BOTTOMLEFT"); e[3]:SetWidth(2)
    e[4]:SetPoint("TOPRIGHT"); e[4]:SetPoint("BOTTOMRIGHT"); e[4]:SetWidth(2)

    hint = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    hint:SetHeight(22)
    hint:SetFrameStrata("DIALOG")
    if hint.SetBackdrop then
        hint:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
        hint:SetBackdropColor(0.03, 0.12, 0.16, 0.95)
        hint:SetBackdropBorderColor(0.93, 0.78, 0.48, 1)
    end
    hint.text = hint:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    hint.text:SetPoint("CENTER")
    hint.text:SetText("|cffe6c27aController:|r  D-pad move   Left/Right adjust   X/Y big step   A select   B back   LB/RB page   LT/RT scroll   Start close")
    hint:Hide()

    -- keeps an eye on the window / combat / Blizzard colour picker while open
    watcher = CreateFrame("Frame")
    watcher.t = 0
    watcher:SetScript("OnUpdate", function(self, el)
        self.t = self.t + el
        if self.t < 0.2 then return end
        self.t = 0
        Pad.Refresh()
    end)
    watcher:Hide()
end

Disable = function()
    held = nil
    if focus then
        local leave = focus:GetScript("OnLeave")
        if leave then pcall(leave, focus) end
    end
    focus = nil
    if input then
        input:Hide()
        if not (InCombatLockdown and InCombatLockdown()) and input.EnableGamePadButton then
            pcall(input.EnableGamePadButton, input, false)
            if input.EnableGamePadStick then pcall(input.EnableGamePadStick, input, false) end
        end
    end
    if hl then hl:Hide() end
    if hint then hint:Hide() end
end

function Pad.Refresh()
    if not HAS_PAD_INPUT then return end
    if not WindowOpen() then
        Disable()
        if watcher then watcher:Hide() end
        return
    end
    Build()
    watcher:Show()
    local want = Opt("padMenu", true) and Pad.IsUsingGamepad()
        and not (InCombatLockdown and InCombatLockdown())
        and not BlizzColourPickerOpen()
    if not want then Disable() return end
    if input:IsShown() then return end
    local w = Window()
    input:ClearAllPoints()
    input:SetAllPoints(w)
    input:SetFrameStrata(w:GetFrameStrata())
    input:SetFrameLevel(w:GetFrameLevel() + 50)
    input:Show()
    pcall(input.EnableGamePadButton, input, true)
    if input.EnableGamePadStick then pcall(input.EnableGamePadStick, input, true) end
    hint:ClearAllPoints()
    hint:SetPoint("TOPLEFT", w, "BOTTOMLEFT", 0, -2)
    hint:SetPoint("TOPRIGHT", w, "BOTTOMRIGHT", 0, -2)
    hint:Show()
    C_Timer.After(0.1, function()
        if input:IsShown() and not focus then SetFocus(FirstOf((Candidates()))) end
    end)
end

-- hook the window when the menu opens
if WildCHUDCastbars.Menu and WildCHUDCastbars.Menu.Open then
    hooksecurefunc(WildCHUDCastbars.Menu, "Open", function()
        local w = Window()
        if w and not w._pcbPadHooked then
            w._pcbPadHooked = true
            w:HookScript("OnShow", function() C_Timer.After(0.15, Pad.Refresh) end)
            w:HookScript("OnHide", function() Pad.Refresh() end)
        end
        C_Timer.After(0.15, Pad.Refresh)
    end)
end

-- ------------------------------------------------------
-- Castbar extras
-- ------------------------------------------------------
function Pad.Rumble(strength)
    if not (C_GamePad and C_GamePad.SetVibration) then return end
    if not Pad.IsUsingGamepad() then return end
    strength = math.max(0, math.min(1, tonumber(strength) or 0.6))
    pcall(C_GamePad.SetVibration, strength >= 0.6 and "High" or "Low", strength)
end

local ledOn = false
local function Light(on)
    if not (C_GamePad and C_GamePad.SetLedColor and C_GamePad.ClearLedColor) then return end
    if on then
        if not Pad.IsUsingGamepad() then return end
        local _, class = UnitClass("player")
        local c = class and ((C_ClassColor and C_ClassColor.GetClassColor and C_ClassColor.GetClassColor(class))
            or (RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]))
        if not c then return end
        local col = (c.GetRGB and c) or CreateColor(c.r, c.g, c.b)
        if pcall(C_GamePad.SetLedColor, col) then ledOn = true end
    elseif ledOn then
        ledOn = false
        pcall(C_GamePad.ClearLedColor)
    end
end

local ev = CreateFrame("Frame")
local function Reg(event, unit)
    if C_EventUtils and C_EventUtils.IsEventValid and not C_EventUtils.IsEventValid(event) then return end
    if unit then pcall(ev.RegisterUnitEvent, ev, event, unit) else pcall(ev.RegisterEvent, ev, event) end
end
Reg("PLAYER_REGEN_DISABLED")   -- fires just before combat lockdown
Reg("PLAYER_REGEN_ENABLED")
Reg("INPUT_DEVICE_INTERFACE_TRANSITION")
Reg("GAME_PAD_ACTIVE_CHANGED")
Reg("GAME_PAD_DISCONNECTED")
Reg("UNIT_SPELLCAST_INTERRUPTED", "player")
Reg("UNIT_SPELLCAST_START", "player")
Reg("UNIT_SPELLCAST_CHANNEL_START", "player")
Reg("UNIT_SPELLCAST_STOP", "player")
Reg("UNIT_SPELLCAST_CHANNEL_STOP", "player")
Reg("UNIT_SPELLCAST_FAILED", "player")
ev:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_DISABLED" then
        Disable(); Light(false)
    elseif event == "UNIT_SPELLCAST_INTERRUPTED" then
        if Opt("padRumble", false) then Pad.Rumble(Opt("padRumbleStrength", 0.6)) end
        Light(false)
    elseif event == "UNIT_SPELLCAST_START" or event == "UNIT_SPELLCAST_CHANNEL_START" then
        if Opt("padLight", false) then Light(true) end
    elseif event == "UNIT_SPELLCAST_STOP" or event == "UNIT_SPELLCAST_CHANNEL_STOP" or event == "UNIT_SPELLCAST_FAILED" then
        Light(false)
    else
        if event == "GAME_PAD_DISCONNECTED" then Light(false) end
        Pad.Refresh()
    end
end)

-- ------------------------------------------------------
-- Blizzard's gamepad castbar (Forever gamepad mode) follows "Hide Blizzard bar"
-- ------------------------------------------------------
local function HideGamepadBar()
    local f = _G.GamepadPlayerCastingBarFrame
    if not f then return false end
    local cfg = WildCHUDCastbars.db and WildCHUDCastbars.db.profile
    local hide = cfg and cfg.hideDefaultBar ~= false
    if hide then
        if f.SetAlpha then f:SetAlpha(0) end
        if f.SetScale then f:SetScale(0.01) end
    elseif f._pcbPadHidden then
        if f.SetAlpha then f:SetAlpha(1) end
        if f.SetScale then f:SetScale(1) end
    end
    f._pcbPadHidden = hide or nil
    if not f._psbHooked then
        f._psbHooked = true
        hooksecurefunc(f, "Show", function(self)
            local c = WildCHUDCastbars.db and WildCHUDCastbars.db.profile
            if c and c.hideDefaultBar ~= false then
                if self.SetAlpha then self:SetAlpha(0) end
                if self.SetScale then self:SetScale(0.01) end
            end
        end)
    end
    return true
end
Pad.HideGamepadBar = HideGamepadBar

local gpw = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "ADDON_LOADED", "GAME_PAD_ACTIVE_CHANGED", "GAME_PAD_CONNECTED" }) do
    if not (C_EventUtils and C_EventUtils.IsEventValid) or C_EventUtils.IsEventValid(e) then pcall(gpw.RegisterEvent, gpw, e) end
end
pcall(gpw.RegisterUnitEvent, gpw, "UNIT_SPELLCAST_START", "player")
gpw:SetScript("OnEvent", function(self)
    if HideGamepadBar() then
        self:UnregisterAllEvents()
        self:SetScript("OnEvent", nil)
    end
end)
if WildCHUDCastbars.RefreshBlizzardBars then
    hooksecurefunc(WildCHUDCastbars, "RefreshBlizzardBars", function() HideGamepadBar() end)
end

-- ------------------------------------------------------
-- Controller page for the options window
-- ------------------------------------------------------
function Pad.PageItems()
    local function F(key, default)
        return { get = function() local v = Feat()[key]; if v == nil then return default end return v end,
                 set = function(v) Feat()[key] = v end }
    end
    local function with(spec, key, default) local b = F(key, default); spec.get, spec.set = b.get, b.set; return spec end
    local items = {}
    local function add(s) items[#items + 1] = s end
    add({ t = "header", text = "Status" })
    add({ t = "note", text = "Controller support in the game: " .. (Pad.IsPadEnabled() and "|cff55ff55on|r" or "|cffaaaaaaoff|r")
        .. "      Playing with a controller right now: " .. (Pad.IsUsingGamepad() and "|cff55ff55yes|r" or "|cffaaaaaano|r") })
    add({ t = "header", text = "This window" })
    add({ t = "note", text = "D-pad / left stick: move     Left / Right: change a slider     X / Y: slider -10 / +10\n"
        .. "A: click, toggle, open a texture / font list or pick from it     B: close a list or the window\n"
        .. "LB / RB: previous / next page     LT / RT or right stick: scroll     Start / Back: close\n"
        .. "Open it without a keyboard: Game Menu > Options > AddOns > WildCHUDCastbars > Open WildCHUDCastbars, or the key binding "
        .. "'Toggle WildCHUDCastbars options' (Key Bindings > AddOns). Text boxes and Blizzard's colour picker still need mouse / keyboard." })
    add(with({ t = "check", text = "Use the controller in this window", rebuild = false,
        tip = "Switches on by itself while you play with a controller and off before combat." }, "padMenu", true))
    add({ t = "header", text = "Castbar" })
    add(with({ t = "check", text = "Rumble when my cast is interrupted",
        tip = "Short vibration when your own cast or channel is interrupted (moving while casting counts too)." }, "padRumble", false))
    add(with({ t = "slider", half = true, text = "Rumble strength", min = 0.1, max = 1, step = 0.05,
        fmt = function(v) return math.floor(v * 100 + 0.5) .. "%" end }, "padRumbleStrength", 0.6))
    add({ t = "button", half = true, text = "Test rumble", width = 160, func = function() Pad.Rumble(Opt("padRumbleStrength", 0.6)) end })
    add(with({ t = "check", text = "Controller light in my class colour while casting",
        tip = "For controllers with a light bar (DualSense / DualShock)." }, "padLight", false))
    return items
end

-- ------------------------------------------------------
-- Key binding
-- ------------------------------------------------------
BINDING_HEADER_WILDCHUDCASTBARS = "WildCHUDCastbars"
BINDING_NAME_WildCHUDCastbar_TOGGLE_OPTIONS = "Toggle WildCHUDCastbars options"
function WildCHUDCastbars_ToggleOptions()
    if WildCHUDCastbars.Menu and WildCHUDCastbars.Menu.Toggle then WildCHUDCastbars.Menu.Toggle() end
end
