-- WildCHUD native cast bars. Self-contained: no external addon, no Ace libraries,
-- no separate settings window. Default look follows PlayersCastbars (used with permission).
local ADDON, ns = ...
local M = {}
ns.NativeCastbar = M

function M.setup(hud, api)
  local W = hud.castBars
  local plain, LOC = api.plain, api.LOC
  local db = api.db

  local SAMPLE_SPELL = "Sample Spell"
  local MEDIA = "Interface\\AddOns\\WildCHUD\\media\\wst\\"
  local BAR_TEXTURES = {
    ["Blizzard"] = "Interface\\TargetingFrame\\UI-StatusBar",
    ["Classic"] = MEDIA .. "Bar-Classic",
    ["Plain"] = MEDIA .. "Bar-Plain",
    ["Minimalist"] = MEDIA .. "Bar-Minimalist",
    ["Cooldown Manager Bar"] = MEDIA .. "Bar-CooldownManager",
  }
  local DEF_COLORS = {
    castColorBg = { 0, 0, 0, 1 },
    castColorPlayer = { 0.95, 0.78, 0.35, 1 },
    castColorTarget = { 0, 1, 0, 1 },
    castColorProtected = { 1, 0.5, 0, 1 },
    castColorPet = { 0.4, 0.8, 1, 1 },
    castColorText = { 1, 1, 1, 1 },
    castColorTicks = { 1, 1, 1, 0.75 },
  }
  -- Channel tick markers (PlayersCastbars feature): interval count for common channeled spells.
  local TICK_SPELLS = {
    ["Mind Flay"] = 3,
    ["Mind Sear"] = 5,
    ["Arcane Missiles"] = 5,
    ["Drain Life"] = 5,
    ["Drain Soul"] = 5,
    ["Health Funnel"] = 5,
    ["Hellfire"] = 8,
    ["Rain of Fire"] = 4,
    ["Volley"] = 6,
    ["Hurricane"] = 10,
    ["Evocation"] = 4,
    ["Penance"] = 3,
    ["Hymn of Hope"] = 4,
    ["Divine Hymn"] = 4,
    ["Tranquility"] = 4,
    ["Tranquillity"] = 4,
  }

  local function clamp(v, lo, hi, def)
    v = tonumber(v) or def
    if v < lo then v = lo elseif v > hi then v = hi end
    return v
  end
  local function setting(key, lo, hi, def)
    local d = db()
    return clamp(d and d[key], lo, hi, def)
  end
  local function getColor(key)
    local def = DEF_COLORS[key] or { 1, 1, 1, 1 }
    local d = db()
    local c = d and d[key]
    if type(c) ~= "table" then return def end
    return { tonumber(c[1]) or def[1], tonumber(c[2]) or def[2], tonumber(c[3]) or def[3], tonumber(c[4]) or def[4] }
  end
  local function classColor()
    local _, class = UnitClass("player")
    local c = RAID_CLASS_COLORS and class and RAID_CLASS_COLORS[class]
    if c then return { c.r or 1, c.g or 1, c.b or 1, 1 } end
    return { 1, 1, 1, 1 }
  end
  local function fontPath()
    local f = GameFontHighlight and GameFontHighlight:GetFont() or GameFontNormal and GameFontNormal:GetFont()
    return f or STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.ttf"
  end
  local function pick(bool, a, b)
    if C_CurveUtil and C_CurveUtil.EvaluateColorValueFromBoolean then
      local ok, v = pcall(C_CurveUtil.EvaluateColorValueFromBoolean, bool, a, b)
      if ok then return v end
    end
    if api.secret(bool) then return b end
    if bool then return a end
    return b
  end
  local function unitExists(unit)
    if unit == "player" then return true end
    local ok, ex = pcall(UnitExists, unit)
    return ok and plain(ex) and true or false
  end

  local function makeBar(name, key, unit, label)
    local f = CreateFrame("Frame", name, hud)
    f:EnableMouse(false); f:Hide()
    f.back = f:CreateTexture(nil, "BACKGROUND"); f.back:SetAllPoints()
    f.back:SetColorTexture(0, 0, 0, 1)
    -- kept for compatibility with edit bounds; the PlayersCastbars look has no rim or edge art
    f.edge = f:CreateTexture(nil, "BACKGROUND", nil, -2); f.edge:Hide()
    f.rim = f:CreateTexture(nil, "BACKGROUND", nil, -1); f.rim:Hide()

    f.iconFrame = CreateFrame("Frame", nil, f)
    f.iconBack = f.iconFrame:CreateTexture(nil, "BACKGROUND"); f.iconBack:SetAllPoints()
    f.iconBack:SetColorTexture(0, 0, 0, 1)
    f.icon = f.iconFrame:CreateTexture(nil, "ARTWORK")
    f.icon:SetPoint("TOPLEFT", 1, -1); f.icon:SetPoint("BOTTOMRIGHT", -1, 1)
    f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    f.iconFrame.edges = {}
    for i = 1, 4 do
      local t = f.iconFrame:CreateTexture(nil, "OVERLAY")
      f.iconFrame.edges[i] = t
      t:SetColorTexture(0, 0, 0, 1)
    end
    f.iconFrame.edges[1]:SetPoint("TOPLEFT"); f.iconFrame.edges[1]:SetPoint("TOPRIGHT"); f.iconFrame.edges[1]:SetHeight(1)
    f.iconFrame.edges[2]:SetPoint("BOTTOMLEFT"); f.iconFrame.edges[2]:SetPoint("BOTTOMRIGHT"); f.iconFrame.edges[2]:SetHeight(1)
    f.iconFrame.edges[3]:SetPoint("TOPLEFT"); f.iconFrame.edges[3]:SetPoint("BOTTOMLEFT"); f.iconFrame.edges[3]:SetWidth(1)
    f.iconFrame.edges[4]:SetPoint("TOPRIGHT"); f.iconFrame.edges[4]:SetPoint("BOTTOMRIGHT"); f.iconFrame.edges[4]:SetWidth(1)
    f.shield = f.iconFrame:CreateTexture(nil, "OVERLAY", nil, 7)
    if not (f.shield.SetAtlas and pcall(f.shield.SetAtlas, f.shield, "nameplates-InterruptShield")) then
      f.shield:SetTexture("Interface\\CastingBar\\UI-CastingBar-Small-Shield")
    end
    f.shield:SetSize(12, 14)
    f.shield:SetPoint("CENTER", f.iconFrame, "BOTTOMLEFT", 2, 2)
    f.shield:SetAlpha(0)

    f.status = CreateFrame("StatusBar", nil, f)
    f.status:EnableMouse(false)
    f.status:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    f.status:SetMinMaxValues(0, 1); f.status:SetValue(0)
    f.spark = f.status:CreateTexture(nil, "OVERLAY", nil, 7)
    f.spark:SetTexture("Interface\\CastingBar\\UI-CastingBar-Spark")
    if f.spark.SetBlendMode then pcall(f.spark.SetBlendMode, f.spark, "ADD") end
    f.spark:Hide()
    local fp = fontPath()
    f.nameText = f.status:CreateFontString(nil, "OVERLAY")
    f.nameText:SetJustifyH("LEFT")
    f.nameText:SetWordWrap(false)
    pcall(f.nameText.SetFont, f.nameText, fp, 12, "OUTLINE")
    f.timeText = f.status:CreateFontString(nil, "OVERLAY")
    f.timeText:SetJustifyH("RIGHT")
    pcall(f.timeText.SetFont, f.timeText, fp, 12, "OUTLINE")
    f.ticks = {}

    return { key = key, unit = unit, label = label, frameName = name, bar = f,
      rxKey = "cast" .. (key == "player" and "" or key:sub(1, 1):upper() .. key:sub(2)) .. "RX",
      ryKey = "cast" .. (key == "player" and "" or key:sub(1, 1):upper() .. key:sub(2)) .. "RY" }
  end

  W.list = {
    makeBar("WildCHUDPlayerCastBar", "player", "player", "Cast bar"),
    makeBar("WildCHUDTargetCastBar", "target", "target", "Target cast bar"),
    makeBar("WildCHUDFocusCastBar", "focus", "focus", "Focus cast bar"),
    makeBar("WildCHUDPetCastBar", "pet", "pet", "Pet cast bar"),
  }
  W.byUnit = {}
  for _, e in ipairs(W.list) do W.byUnit[e.unit] = e; e.frame = e.bar end
  W.bottomY = nil

  W.enabled = function()
    local d = db()
    return d ~= nil and d.castOn ~= false
  end
  W.unitOn = function(unit)
    local d = db()
    if not d or d.castOn == false then return false end
    if unit == "player" then return true end
    if unit == "target" then return d.castTargetOn ~= false end
    if unit == "focus" then return d.castFocusOn ~= false end
    if unit == "pet" then return d.castPetOn == true end
    return false
  end
  W.setEnabled = function(on)
    local d = db()
    if not d then return false end
    d.castOn = on and true or false
    W.update()
    return true
  end
  W.setUnit = function(unit, on)
    local d = db()
    if not d then return false end
    if unit == "target" then d.castTargetOn = on and true or false
    elseif unit == "focus" then d.castFocusOn = on and true or false
    elseif unit == "pet" then d.castPetOn = on and true or false
    else d.castOn = on and true or false end
    W.update()
    return true
  end
  W.refresh = function()
    if W.update then W.update() end
  end

  local function applyStyle()
    local d = db()
    if not d then return end
    local bw = setting("castW", 100, 600, 220)
    local bh = setting("castH", 8, 60, 18)
    local ts = setting("castText", 6, 30, 12)
    local alpha = clamp(d.castAlpha, 0.15, 1, 1)
    local iconOn = d.castIconOn ~= false
    local iconSide = d.castIconSide or "left"
    local iconSize = setting("castIconSize", 8, 60, bh)
    if iconSize > bh then iconSize = bh end
    local gap = iconOn and 3 or 0
    local statusW = math.max(30, bw - (iconOn and (iconSize + gap) or 0))
    local fp = fontPath()
    local tc = getColor("castColorText")
    local bg = getColor("castColorBg")
    local tex = BAR_TEXTURES[d.castBarStyle] or BAR_TEXTURES.Blizzard
    for _, e in ipairs(W.list) do
      local f = e.bar
      f:SetSize(bw, bh)
      f:SetAlpha(alpha)
      f.back:SetColorTexture(bg[1], bg[2], bg[3], bg[4])
      f.iconFrame:SetShown(iconOn)
      if iconOn then
        f.status:ClearAllPoints()
        if iconSide == "right" then
          f.iconFrame:ClearAllPoints()
          f.iconFrame:SetPoint("RIGHT", f, "RIGHT", 0, 0)
          f.status:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
          f.status:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -(iconSize + gap), 0)
        else
          f.iconFrame:ClearAllPoints()
          f.iconFrame:SetPoint("LEFT", f, "LEFT", 0, 0)
          f.status:SetPoint("TOPLEFT", f, "TOPLEFT", iconSize + gap, 0)
          f.status:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
        end
        f.iconFrame:SetSize(iconSize, iconSize)
      else
        f.status:ClearAllPoints()
        f.status:SetAllPoints(f)
      end
      f.status:SetStatusBarTexture(tex)
      f.nameText:SetFont(fp, ts, "OUTLINE")
      f.timeText:SetFont(fp, ts, "OUTLINE")
      f.nameText:SetTextColor(tc[1], tc[2], tc[3], tc[4])
      f.timeText:SetTextColor(tc[1], tc[2], tc[3], tc[4])
      f.nameText:ClearAllPoints()
      f.nameText:SetPoint("LEFT", f.status, "LEFT", 4, 0)
      f.timeText:ClearAllPoints()
      f.timeText:SetPoint("RIGHT", f.status, "RIGHT", -4, 0)
      local fmt = d.castTimerFmt
      if fmt == nil or fmt == "auto" then fmt = (e.unit == "player") and "both" or "remaining" end
      local showTime = fmt ~= "none"
      f.timeText:SetShown(showTime)
      local reserve = showTime and (ts * 5.6) or 0
      local nw = math.max(20, statusW - 8 - (d.castTruncateName and reserve or 0))
      f.nameText:SetWidth(nw)
      f.barW, f.barH, f.statusW = bw, bh, statusW
      f.spark:SetSize(16, bh)
      f.spark:ClearAllPoints()
      local fillTex = f.status.GetStatusBarTexture and f.status:GetStatusBarTexture()
      if fillTex then
        f.spark:SetPoint("CENTER", fillTex, "RIGHT", 0, 0)
      else
        f.spark:SetPoint("CENTER", f.status, "RIGHT", 0, 0)
      end
      if d.castSparks == false then f.spark:Hide() end
    end
  end

  local function setCastColor(f, channel, notInt, unit, sample)
    local d = db()
    if not d then return end
    local base
    if unit == "player" then
      if d.castClassColor ~= false then
        base = classColor()
      else
        base = getColor("castColorPlayer")
      end
    elseif unit == "pet" then
      base = getColor("castColorPet")
    else
      base = getColor("castColorTarget")
    end
    local prot = getColor("castColorProtected")
    local r, g, b, a
    if (unit == "target" or unit == "focus") and not sample then
      r = pick(notInt, prot[1], base[1])
      g = pick(notInt, prot[2], base[2])
      b = pick(notInt, prot[3], base[3])
      a = pick(notInt, prot[4], base[4])
      local shieldOn = d.castShield ~= false
      pcall(f.shield.SetAlpha, f.shield, pick(notInt, shieldOn and 1 or 0, 0))
    else
      r, g, b, a = base[1], base[2], base[3], base[4]
      pcall(f.shield.SetAlpha, f.shield, 0)
    end
    pcall(f.status.SetStatusBarColor, f.status, r, g, b, a or 1)
  end

  local function makeNumericDuration(s, e)
    local dur = { _s = s, _e = e }
    function dur:GetTotalDuration()
      local t = self._e - self._s
      if t < 0.001 then t = 0.001 end
      return t
    end
    function dur:GetRemainingDuration()
      local r = self._e - GetTime()
      if r < 0 then r = 0 end
      return r
    end
    function dur:GetElapsedDuration()
      local t = self._e - self._s
      local x = GetTime() - self._s
      if x > t then x = t end
      if x < 0 then x = 0 end
      return x
    end
    return dur
  end

  local function readCast(unit)
    local ok, name, _, texture, sMs, eMs, _, _, notInt = pcall(UnitCastingInfo, unit)
    if ok then
      if name then
        return { channel = false, name = name, texture = texture, sMs = sMs, eMs = eMs, notInt = notInt }
      end
    end
    ok, name, _, texture, sMs, eMs, _, notInt = pcall(UnitChannelInfo, unit)
    if ok then
      if name then
        return { channel = true, name = name, texture = texture, sMs = sMs, eMs = eMs, notInt = notInt }
      end
    end
    return nil
  end

  local function getDuration(unit, channel, sMs, eMs)
    local fn = channel and UnitChannelDuration or UnitCastingDuration
    if type(fn) == "function" then
      local ok, dur = pcall(fn, unit)
      if ok and dur then return dur end
    end
    local s, e = plain(sMs), plain(eMs)
    if type(s) == "number" and type(e) == "number" and e > s then
      return makeNumericDuration(s / 1000, e / 1000)
    end
    return nil
  end

  local function applyFill(f, dur, channel)
    local status = f.status
    local dir = Enum and Enum.StatusBarTimerDirection
    local interp = Enum and Enum.StatusBarInterpolation
    if status.SetTimerDuration and dir and interp then
      local now = GetTime()
      if f.timerAt == nil or f.channel ~= channel or now - f.timerAt > 0.2 then
        local d = channel and dir.RemainingTime or dir.ElapsedTime
        local ok = pcall(status.SetTimerDuration, status, dur, interp.Immediate, d)
        if ok then
          f.dur, f.channel, f.timerAt = dur, channel, now
          return
        end
      else
        return
      end
    end
    f.dur, f.channel = nil, channel
    local total
    if dur.GetTotalDuration then total = dur:GetTotalDuration() end
    local value
    if channel then
      if dur.GetRemainingDuration then value = dur:GetRemainingDuration() end
    else
      if dur.GetElapsedDuration then value = dur:GetElapsedDuration() end
    end
    total, value = plain(total), plain(value)
    pcall(status.SetMinMaxValues, status, 0, 1)
    if type(total) == "number" and total > 0 and type(value) == "number" then
      pcall(status.SetValue, status, value / total)
    else
      pcall(status.SetValue, status, 0)
    end
  end

  local function applyText(f, dur, unit)
    local d = db()
    if not d then return end
    local fmt = d.castTimerFmt
    if fmt == nil or fmt == "auto" then fmt = (unit == "player") and "both" or "remaining" end
    if fmt == "none" then f.timeText:SetText(""); return end
    local dec = (d.castDecimals == 0) and 0 or 1
    local remObj = dur.GetRemainingDuration and dur:GetRemainingDuration()
    local totObj = dur.GetTotalDuration and dur:GetTotalDuration()
    local rem, tot = plain(remObj), plain(totObj)
    if type(rem) == "number" and fmt == "both" and type(tot) == "number" then
      pcall(f.timeText.SetText, f.timeText, string.format("%." .. dec .. "f / %." .. dec .. "f", rem, tot))
    elseif type(rem) == "number" then
      pcall(f.timeText.SetText, f.timeText, string.format("%." .. dec .. "f", rem))
    else
      local ok = pcall(f.timeText.SetFormattedText, f.timeText, "%." .. dec .. "f", remObj)
      if not ok then pcall(f.timeText.SetText, f.timeText, "") end
    end
  end

  local function clearTicks(f)
    if not f.ticks then return end
    for _, t in ipairs(f.ticks) do t:Hide() end
  end
  local function drawTicks(f, n)
    if not f.ticks then return end
    if type(n) ~= "number" or n < 2 then clearTicks(f); return end
    local c = getColor("castColorTicks")
    local w = f.status:GetWidth()
    if type(w) ~= "number" or w < 10 then w = f:GetWidth() or 220 end
    for i = 1, n - 1 do
      local t = f.ticks[i]
      if not t then
        t = f.status:CreateTexture(nil, "OVERLAY", nil, 8)
        f.ticks[i] = t
      end
      t:SetColorTexture(c[1], c[2], c[3], c[4] or 0.75)
      t:SetWidth(2)
      t:ClearAllPoints()
      t:SetPoint("TOP", f.status, "TOPLEFT", w * i / n, 0)
      t:SetPoint("BOTTOM", f.status, "BOTTOMLEFT", w * i / n, 0)
      t:Show()
    end
    for i = n, #f.ticks do f.ticks[i]:Hide() end
  end
  local function updateChannelTicks(f, cast)
    local d = db()
    if not d or d.castChannelTicks == false or not cast.channel then clearTicks(f); return end
    local name = cast.name
    if LOC.en then name = LOC.en(name) or name end
    local n = TICK_SPELLS[name] or TICK_SPELLS[cast.name]
    drawTicks(f, n)
  end

  local function showCast(e, cast, dur)
    local f = e.bar
    local changed = false
    if not f:IsShown() then f:Show(); changed = true end
    f.casting = true
    pcall(f.nameText.SetText, f.nameText, cast.name)
    local texOk = pcall(f.icon.SetTexture, f.icon, cast.texture)
    if not texOk then pcall(f.icon.SetTexture, f.icon, 134400) end
    setCastColor(f, cast.channel, cast.notInt, e.unit, false)
    applyFill(f, dur, cast.channel)
    applyText(f, dur, e.unit)
    updateChannelTicks(f, cast)
    local d = db()
    if d and d.castSparks ~= false then f.spark:Show() else f.spark:Hide() end
    return changed
  end

  local function hideCast(e)
    local f = e.bar
    local changed = false
    if f:IsShown() then f:Hide(); changed = true end
    f.casting = nil
    f.dur, f.timerAt = nil, nil
    pcall(f.spark.Hide, f.spark)
    clearTicks(f)
    return changed
  end

  local function wantHideBlizz(unit)
    local d = db()
    return d and d.castOn ~= false and d.castHideBlizz ~= false and W.unitOn(unit)
  end
  local function hookBlizz(name, unit)
    local fr = _G[name]
    if not (fr and fr.HookScript) or fr._wildchudCastHook then return end
    fr._wildchudCastHook = true
    fr:HookScript("OnShow", function(self)
      if wantHideBlizz(unit) then
        pcall(self.SetAlpha, self, 0)
        if self.SetScale then pcall(self.SetScale, self, 0.01) end
      end
    end)
  end
  local function restoreBlizz(name, unit)
    local fr = _G[name]
    if not fr then return end
    if not wantHideBlizz(unit) then
      pcall(fr.SetAlpha, fr, 1)
      if fr.SetScale then pcall(fr.SetScale, fr, 1) end
    end
  end
  local function syncBlizz()
    hookBlizz("PlayerCastingBarFrame", "player")
    hookBlizz("CastingBarFrame", "player")
    hookBlizz("TargetFrameSpellBar", "target")
    hookBlizz("FocusFrameSpellBar", "focus")
    restoreBlizz("PlayerCastingBarFrame", "player")
    restoreBlizz("CastingBarFrame", "player")
    restoreBlizz("TargetFrameSpellBar", "target")
    restoreBlizz("FocusFrameSpellBar", "focus")
  end

  local function placePreview(f, e)
    local d = db()
    local fmt = d and d.castTimerFmt
    if fmt == nil or fmt == "auto" then fmt = (e.unit == "player") and "both" or "remaining" end
    local dec = (d and d.castDecimals == 0) and 0 or 1
    local rem = string.format("%." .. dec .. "f", 1.5)
    if fmt == "both" then
      pcall(f.timeText.SetText, f.timeText, rem .. " / " .. string.format("%." .. dec .. "f", 2.5))
    elseif fmt == "none" then
      pcall(f.timeText.SetText, f.timeText, "")
    else
      pcall(f.timeText.SetText, f.timeText, rem)
    end
  end

  local function sync()
    local d = db()
    if not d then return end
    applyStyle()
    local edit = hud.edit and hud.edit.on
    local preview = edit or (hud.menuShown and true) or false
    syncBlizz()
    if preview then
      W.wasPreview = true
      for _, e in ipairs(W.list) do
        local f = e.bar
        if W.unitOn(e.unit) then
          f.casting = nil
          f.dur, f.timerAt = nil, nil
          f.status:SetMinMaxValues(0, 1)
          f.status:SetValue(0.65)
          setCastColor(f, false, false, e.unit, true)
          pcall(f.nameText.SetText, f.nameText, LOC.spell and LOC.spell(SAMPLE_SPELL) or SAMPLE_SPELL)
          placePreview(f, e)
          if d.castChannelTicks ~= false then drawTicks(f, 4) else clearTicks(f) end
          pcall(f.icon.SetTexture, f.icon, 134400)
          if d.castSparks ~= false then f.spark:Show() else f.spark:Hide() end
          f:Show()
        else
          f.casting = nil
          f.dur, f.timerAt = nil, nil
          f:Hide()
          pcall(f.spark.Hide, f.spark)
          clearTicks(f)
          pcall(f.shield.SetAlpha, f.shield, 0)
        end
      end
    elseif W.wasPreview then
      W.wasPreview = false
      for _, e in ipairs(W.list) do
        e.bar:Hide()
        e.bar.casting = nil
        e.bar.dur, e.bar.timerAt = nil, nil
        pcall(e.bar.spark.Hide, e.bar.spark)
        clearTicks(e.bar)
      end
    end
  end

  local function hideMover(e)
    local m = e.mover
    if m then m:Hide() end
  end
  W.hideMovers = function()
    for _, e in ipairs(W.list) do hideMover(e) end
  end

  local function editFit(e, fr)
    local m = e.mover
    if not m then
      m = CreateFrame("Frame", nil, fr)
      m:SetFrameStrata("HIGH")
      m:SetFrameLevel((hud:GetFrameLevel() or 0) + 44)
      if m.SetClampedToScreen then m:SetClampedToScreen(false) end
      m.fill = m:CreateTexture(nil, "BACKGROUND"); m.fill:SetAllPoints()
      m.edges = {}
      for i = 1, 4 do m.edges[i] = m:CreateTexture(nil, "BORDER") end
      m.edges[1]:SetPoint("TOPLEFT"); m.edges[1]:SetPoint("TOPRIGHT"); m.edges[1]:SetHeight(1)
      m.edges[2]:SetPoint("BOTTOMLEFT"); m.edges[2]:SetPoint("BOTTOMRIGHT"); m.edges[2]:SetHeight(1)
      m.edges[3]:SetPoint("TOPLEFT"); m.edges[3]:SetPoint("BOTTOMLEFT"); m.edges[3]:SetWidth(1)
      m.edges[4]:SetPoint("TOPRIGHT"); m.edges[4]:SetPoint("BOTTOMRIGHT"); m.edges[4]:SetWidth(1)
      m.name = m:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
      pcall(m.name.SetFont, m.name, fontPath(), 12)
      LOC.fix(m.name, e.label)
      m.name:SetJustifyH("CENTER")
      function m.paint(held)
        local r, g, b = 0.25, 0.6, 1
        if held then r, g, b = 1, 0.82, 0 end
        m.fill:SetColorTexture(r, g, b, 0.28)
        m.name:SetTextColor(r, g, b)
        for i = 1, 4 do m.edges[i]:SetColorTexture(r, g, b, 1) end
      end
      m.paint(false)
      m:EnableMouse(true)
      m:SetScript("OnMouseDown", function(self, btn)
        if btn ~= "LeftButton" or not (hud.edit and hud.edit.on) then return end
        local x, y = GetCursorPosition()
        self.from = { x, y, e.rx or 0, e.ry or 0 }
        self.paint(true)
        self:SetScript("OnUpdate", function()
          local fr2 = self.from
          if not fr2 then return end
          local cx, cy = GetCursorPosition()
          local sc = hud:GetEffectiveScale() or 1
          local rx, ry = fr2[3] + (cx - fr2[1]) / sc, fr2[4] + (cy - fr2[2]) / sc
          if hud.edit and hud.edit.align then rx, ry = hud.edit.align(rx, ry, e.w or 220, e.h or 18, fr) end
          local d = db()
          d[e.rxKey], d[e.ryKey] = math.floor(rx + 0.5), math.floor(ry + 0.5)
          W.update()
        end)
      end)
      m:SetScript("OnMouseUp", function(self)
        if not self.from then return end
        self:SetScript("OnUpdate", nil)
        self.from = nil
        self.paint(false)
        W.update()
      end)
      local g = hud.edit.gripButton(m, m)
      g:SetPoint("LEFT", fr, "RIGHT", 8, 0)
      e.mover = m
    end
    m:ClearAllPoints()
    m:SetPoint("TOPLEFT", fr, "TOPLEFT", -6, 6)
    m:SetPoint("BOTTOMRIGHT", fr, "BOTTOMRIGHT", 6, -6)
    m.name:ClearAllPoints()
    m.name:SetPoint("BOTTOM", fr, "TOP", 0, 4)
    m:Show()
  end

  W.sync = sync
  W.update = function()
    local d = db()
    if not d then return end
    sync()
    local edit = hud.edit and hud.edit.on
    local base = -(hud:GetHeight() or 182) - 8
    local wb = hud.wst and hud.wst.bottom and hud.wst.bottom()
    if type(wb) == "number" then base = math.min(base, wb) end
    local st = hud.stance
    if st and d.stance ~= false and st.frame and st.frame:IsShown() and type(st.ry) == "number" then
      base = math.min(base, st.ry - (st.h or 36) / 2)
    end
    local slotBottom, lastBottom = base, nil
    for _, e in ipairs(W.list) do
      local fr = e.bar and e.bar or e.frame
      if fr then
        fr:EnableMouse(false)
        fr:SetScript("OnDragStart", nil)
        fr:SetScript("OnDragStop", nil)
        local w, h = fr:GetWidth() or 220, fr:GetHeight() or 18
        local rx = type(d[e.rxKey]) == "number" and d[e.rxKey] or 0
        local ry = type(d[e.ryKey]) == "number" and d[e.ryKey] or nil
        if type(ry) ~= "number" then ry = slotBottom - 8 - h / 2 end
        e.rx, e.ry, e.w, e.h = rx, ry, w, h
        if fr:IsShown() then
          fr:ClearAllPoints()
          fr:SetPoint("CENTER", hud, "TOP", rx, ry)
          lastBottom = ry - h / 2
          e.shown = true
          if edit then
            editFit(e, fr)
            local sig = tostring(rx) .. ":" .. tostring(ry) .. ":" .. tostring(w) .. ":" .. tostring(h)
            if sig ~= e.boxSig then
              e.boxSig = sig
              if hud.edit and hud.edit.fit then hud.edit.fit() end
            end
          else
            hideMover(e); e.boxSig = nil
          end
        else
          e.shown = false
          hideMover(e); e.boxSig = nil
        end
        slotBottom = ry - h / 2
      end
    end
    W.bottomY = lastBottom
  end
  W.bottom = function() return W.bottomY end

  local poll = CreateFrame("Frame")
  poll.elapsed = 0
  poll:SetScript("OnUpdate", function(self, elapsed)
    local d = db()
    if not d then return end
    if hud.edit and hud.edit.on then return end
    if hud.menuShown then return end
    if d.shown == false then
      for _, e in ipairs(W.list) do hideCast(e) end
      return
    end
    self.elapsed = self.elapsed + elapsed
    if self.elapsed < 0.05 then return end
    self.elapsed = 0
    local changed = false
    for _, e in ipairs(W.list) do
      local cast
      if W.unitOn(e.unit) and unitExists(e.unit) then
        cast = readCast(e.unit)
      end
      if cast then
        local dur = getDuration(e.unit, cast.channel, cast.sMs, cast.eMs)
        if dur then
          changed = showCast(e, cast, dur) or changed
        else
          changed = hideCast(e) or changed
        end
      else
        changed = hideCast(e) or changed
      end
    end
    if changed then W.update() end
  end)
  W.poll = poll
  W.register = function() end
  W.skin = function(t)
    -- The native cast bars keep the PlayersCastbars look; they do not follow the WildCHUD theme.
    if db() then pcall(sync); pcall(W.update) end
  end
end
