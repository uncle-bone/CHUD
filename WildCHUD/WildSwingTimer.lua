-- WildCHUD native swing timer. Self-contained: no external addon, no Ace libraries,
-- no separate settings window. Default look follows WeaponSwingTimer (used with permission).
local ADDON, ns = ...
local M = {}
ns.NativeSwing = M

function M.setup(hud, api)
  local W = hud.wst
  local plain, LOC = api.plain, api.LOC
  local db = api.db

  W.rows, W.byKind = {}, {}
  W.types = (Enum and Enum.PlayerSwingType) or { MainHand = 0, OffHand = 1, Ranged = 2 }
  W.order = { W.types.MainHand or 0, W.types.OffHand or 1, W.types.Ranged or 2 }
  W.theme = nil
  W.bw, W.bh, W.balpha, W.gap = 300, 12, 1, 2

  local MEDIA = "Interface\\AddOns\\WildCHUD\\media\\wst\\"
  local BAR_STYLES = {
    ["Classic"] = MEDIA .. "Bar-Classic",
    ["Plain"] = MEDIA .. "Bar-Plain",
    ["Minimalist"] = MEDIA .. "Bar-Minimalist",
    ["Cooldown Manager Bar"] = MEDIA .. "Bar-CooldownManager",
  }
  local BORDER_STYLES = {
    ["Cooldown Manager Bar"] = { file = MEDIA .. "Border-CooldownManager", l = -5, t = 4, r = 4, b = -4 },
    ["Cooldown Manager Bar (Grey)"] = { file = MEDIA .. "Border-CooldownManager-Grey", l = -5, t = 4, r = 4, b = -4 },
    ["Classic Castbar"] = { file = MEDIA .. "Border-ClassicCastbar", l = -9, t = 9, r = 9, b = -8 },
    ["Classic Castbar (Gold)"] = { file = MEDIA .. "Border-ClassicCastbar-Gold", l = -9, t = 9, r = 9, b = -8 },
    ["Blizzard Swing Timer"] = { file = MEDIA .. "Border-BlizzardSwingTimer", l = -6, t = 6, r = 6, b = -6 },
    ["Black Pixel Line"] = { file = MEDIA .. "Border-BlackPixelLine", l = -1, t = 1, r = 1, b = -1 },
  }
  local DEF_COLORS = {
    swingColorMain = { 0.1, 0.1, 0.9, 1 },
    swingColorOff = { 0.1, 0.1, 0.9, 1 },
    swingColorRanged = { 0.95, 0.95, 0.95, 1 },
    swingColorTarget = { 0.8, 0.1, 0.1, 1 },
    swingColorTargetOff = { 0.8, 0.1, 0.1, 1 },
    swingColorText = { 1, 1, 1, 1 },
    swingColorSlam = { 0.9, 0.15, 0.05, 1 },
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
  local function fontPath()
    local f = GameFontNormal and GameFontNormal:GetFont()
    return f or STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.ttf"
  end

  local function newRow(parent, label, colorKey)
    local b = CreateFrame("StatusBar", nil, parent)
    b:EnableMouse(false)
    b:SetStatusBarTexture(BAR_STYLES.Classic)
    b:SetMinMaxValues(0, 1)
    b:SetValue(0)
    b.back = b:CreateTexture(nil, "BACKGROUND")
    b.back:SetAllPoints()
    b.back:SetColorTexture(0, 0, 0, 0.5)
    b.border = CreateFrame("Frame", nil, b, "BackdropTemplate")
    if b.border.SetFrameLevel then b.border:SetFrameLevel((b:GetFrameLevel() or 1) + 2) end
    b.border:Hide()
    b.spark = b:CreateTexture(nil, "OVERLAY", nil, 2)
    b.spark:SetTexture(MEDIA .. "Spark")
    if b.spark.SetBlendMode then pcall(b.spark.SetBlendMode, b.spark, "ADD") end
    b.spark:Hide()
    local fp = fontPath()
    b.text = b:CreateFontString(nil, "OVERLAY")
    b.text:SetPoint("RIGHT", b, "RIGHT", -5, 0)
    b.text:SetJustifyH("RIGHT")
    pcall(b.text.SetFont, b.text, fp, 10)
    b.text:SetText("")
    b.tag = b:CreateFontString(nil, "OVERLAY")
    b.tag:SetPoint("LEFT", b, "LEFT", 5, 0)
    b.tag:SetJustifyH("LEFT")
    pcall(b.tag.SetFont, b.tag, fp, 10)
    LOC.fix(b.tag, label)
    return { bar = b, text = b.text, tag = b.tag, spark = b.spark, colorKey = colorKey }
  end

  local f = CreateFrame("Frame", "WildCHUDPlayerSwingBar", hud)
  f:EnableMouse(false); f:Hide()
  W.playerFrame = f
  local defs = {
    { kind = W.order[1], label = "Main-Hand", colorKey = "swingColorMain" },
    { kind = W.order[2], label = "Off-Hand", colorKey = "swingColorOff" },
    { kind = W.order[3], label = "Ranged", colorKey = "swingColorRanged" },
  }
  for i, def in ipairs(defs) do
    local row = newRow(f, def.label, def.colorKey)
    row.kind, row.label = def.kind, def.label
    -- Warrior Slam delay window (end of swing) and GCD spark (1.5 s before swing).
    row.slamBar = row.bar:CreateTexture(nil, "OVERLAY", nil, 3)
    row.slamBar:SetColorTexture(0.9, 0.15, 0.05, 1)
    row.slamBar:Hide()
    row.slamGCD = row.bar:CreateTexture(nil, "OVERLAY", nil, 4)
    row.slamGCD:SetTexture(MEDIA .. "Spark")
    if row.slamGCD.SetBlendMode then pcall(row.slamGCD.SetBlendMode, row.slamGCD, "ADD") end
    row.slamGCD:Hide()
    W.rows[i] = row
    W.byKind[def.kind] = row
  end
  local _, pclass = UnitClass("player")
  W.playerClass = plain and plain(pclass) or pclass

  local tf = CreateFrame("Frame", "WildCHUDTargetSwingBar", hud)
  tf:EnableMouse(false); tf:Hide()
  W.targetFrame = tf
  local tmain = newRow(tf, "Target", "swingColorTarget")
  tmain.label = "Target"
  local toff = newRow(tf, "Target Off-Hand", "swingColorTargetOff")
  toff.label = "Target Off-Hand"
  W.trows = { tmain, toff }
  W.tmain, W.toff = tmain, toff

  W.list = {
    { key = "wst", label = "Swing timer", frameName = "WildCHUDPlayerSwingBar",
      rxKey = "wstRX", ryKey = "wstRY", frame = f },
    { key = "wstTarget", label = "Target swing timer", frameName = "WildCHUDTargetSwingBar",
      rxKey = "wstTargetRX", ryKey = "wstTargetRY", frame = tf },
  }
  W.bottomY = nil

  W.enabled = function()
    local d = db()
    return d ~= nil and d.swingOn ~= false
  end
  W.targetOn = function()
    local d = db()
    return d ~= nil and d.swingOn ~= false and d.swingTargetOn ~= false
  end
  W.setEnabled = function(on)
    local d = db()
    if not d then return false end
    d.swingOn = on and true or false
    if W.update then W.update() end
    return true
  end
  W.onKind = function(kind)
    local d = db()
    if not d then return true end
    if kind == W.order[1] then return d.swingMainOn ~= false end
    if kind == W.order[2] then return d.swingOffOn ~= false end
    return d.swingRangedOn ~= false
  end

  local function applyStyleRow(row)
    local d = db()
    if not d then return end
    W.bw = setting("swingW", 120, 600, 300)
    W.bh = setting("swingH", 6, 36, 12)
    W.gap = setting("swingGap", 0, 20, 2)
    W.balpha = clamp(d.swingAlpha, 0.15, 1, 1)
    local b = row.bar
    b:SetSize(W.bw, W.bh)
    b:SetAlpha(W.balpha)
    local c = getColor(row.colorKey)
    b:SetStatusBarColor(c[1], c[2], c[3], c[4])
    b:SetStatusBarTexture(BAR_STYLES[d.swingBarStyle] or BAR_STYLES.Classic)
    local bgA = setting("swingBackAlpha", 0, 100, 50) / 100
    if bgA > 0 then
      b.back:SetColorTexture(0, 0, 0, bgA)
      b.back:Show()
    else
      b.back:Hide()
    end
    local tc = getColor("swingColorText")
    local fs = setting("swingFont", 6, 24, 10)
    local fp = fontPath()
    b.text:SetTextColor(tc[1], tc[2], tc[3], tc[4])
    b.tag:SetTextColor(tc[1], tc[2], tc[3], tc[4])
    pcall(b.text.SetFont, b.text, fp, fs)
    pcall(b.tag.SetFont, b.tag, fp, fs)
    row.tag:SetShown(d.swingShowLabels ~= false)
    row.text:SetShown(d.swingShowTime ~= false)
    row.spark:SetSize(16, W.bh)
    if d.swingBorder == true then
      local def = BORDER_STYLES[d.swingBorderStyle] or BORDER_STYLES["Cooldown Manager Bar"]
      b.border:ClearAllPoints()
      b.border:SetPoint("TOPLEFT", b, "TOPLEFT", def.l, def.t)
      b.border:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", def.r, def.b)
      b.border:SetBackdrop({ edgeFile = def.file, tile = true, tileSize = 16, edgeSize = 12 })
      b.border:SetBackdropBorderColor(1, 1, 1, 1)
      b.border:Show()
    else
      b.border:Hide()
    end
    row.tag:ClearAllPoints()
    row.tag:SetPoint("LEFT", b, "LEFT", 5, 0)
    row.text:ClearAllPoints()
    row.text:SetPoint("RIGHT", b, "RIGHT", -5, 0)
  end
  local function applyStyle()
    for _, row in ipairs(W.rows) do applyStyleRow(row) end
    for _, row in ipairs(W.trows) do applyStyleRow(row) end
  end

  local function placeSpark(row, value)
    local d = db()
    if not d or d.swingSparks == false then row.spark:Hide(); return end
    if type(value) ~= "number" or value <= 0.005 or value >= 0.995 then
      row.spark:Hide(); return
    end
    row.spark:ClearAllPoints()
    row.spark:SetPoint("CENTER", row.bar, "LEFT", value * W.bw, 0)
    row.spark:Show()
  end

  local function updateSlamMarkers(row, left, span)
    local d = db()
    if not d or row ~= W.rows[1] or W.playerClass ~= "WARRIOR" or type(span) ~= "number" or span <= 0 then
      if row.slamBar then row.slamBar:Hide() end
      if row.slamGCD then row.slamGCD:Hide() end
      return
    end
    local oneHand = d.swingSlamOneHand == true
    local twoHand = not (W.rows[2] and W.rows[2].speed)
    local use = twoHand or oneHand
    if d.swingSlamBar ~= false and use then
      local delay = clamp(d.swingSlamDelayMs, 20, 500, 100) / 1000
      local c = getColor("swingColorSlam")
      row.slamBar:SetColorTexture(c[1], c[2], c[3], c[4] or 1)
      row.slamBar:ClearAllPoints()
      if d.swingFillEmpty ~= false then
        row.slamBar:SetPoint("LEFT", row.bar, "LEFT", 0, 0)
      else
        row.slamBar:SetPoint("RIGHT", row.bar, "RIGHT", 0, 0)
      end
      row.slamBar:SetSize(math.max(2, delay / span * W.bw), W.bh)
      row.slamBar:Show()
    else
      row.slamBar:Hide()
    end
    if d.swingSlamGCD ~= false and use and span > 1.5 then
      local c = getColor("swingColorSlam")
      row.slamGCD:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
      row.slamGCD:SetSize(16, W.bh)
      local x
      if d.swingFillEmpty ~= false then x = W.bw * (1.5 / span)
      else x = W.bw * (1 - 1.5 / span) end
      row.slamGCD:ClearAllPoints()
      row.slamGCD:SetPoint("CENTER", row.bar, "LEFT", x, 0)
      row.slamGCD:Show()
    else
      row.slamGCD:Hide()
    end
  end

  local function clearRow(row)
    row.live, row.ends, row.swing = nil, nil, nil
    row.bar:SetValue(0)
    row.text:SetText("")
    row.spark:Hide()
    if row.slamBar then row.slamBar:Hide() end
    if row.slamGCD then row.slamGCD:Hide() end
  end

  local function tickPlayer()
    local d = db()
    local fillEmpty = not d or d.swingFillEmpty ~= false
    local now, any = GetTime(), false
    for _, row in ipairs(W.rows) do
      if row.live then
        any = true
        local left = row.ends - now
        if left < 0 then left = 0 end
        local span = row.swing or 1
        local ratio = left / span
        if ratio < 0 then ratio = 0 elseif ratio > 1 then ratio = 1 end
        local v = fillEmpty and ratio or (1 - ratio)
        row.bar:SetValue(v)
        row.text:SetText(left > 0 and string.format("%.1f", left) or "")
        placeSpark(row, v)
        updateSlamMarkers(row, left, span)
        if left <= 0 then
          row.live = nil
          row.bar:SetValue(0)
          row.text:SetText("")
          row.spark:Hide()
          if row.slamBar then row.slamBar:Hide() end
          if row.slamGCD then row.slamGCD:Hide() end
        end
      end
    end
    if not any then f:SetScript("OnUpdate", nil) end
  end

  local function startRow(row, dur)
    if not row then return end
    row.live, row.ends, row.swing = true, GetTime() + dur, dur
    row.bar:SetValue(0)
    row.text:SetText(string.format("%.1f", dur))
    if not f:GetScript("OnUpdate") then f:SetScript("OnUpdate", tickPlayer) end
  end

  local function targetTick(self, elapsed)
    local d = db()
    if not d or (hud.edit and hud.edit.on) or hud.menuShown then return end
    if not W.targetOn() or not W.targetExists then return end
    local speed = W.tMainSpeed
    if type(speed) ~= "number" or speed <= 0 then return end
    local fillEmpty = d.swingFillEmpty ~= false
    local e = (W.tMainElapsed or 0) + elapsed
    while e >= speed do e = e - speed end
    W.tMainElapsed = e
    local left = speed - e
    local ratio = left / speed
    local v = fillEmpty and ratio or (1 - ratio)
    W.tmain.bar:SetValue(v)
    W.tmain.text:SetText(string.format("%.1f", left > 0 and left or 0))
    placeSpark(W.tmain, v)
    if (d.swingTargetOffOn ~= false) and W.toff.bar:IsShown() then
      local ospeed = W.tOffSpeed
      if type(ospeed) == "number" and ospeed > 0 then
        local oe = (W.tOffElapsed or 0) + elapsed
        while oe >= ospeed do oe = oe - ospeed end
        W.tOffElapsed = oe
        local oleft = ospeed - oe
        local oratio = oleft / ospeed
        local ov = fillEmpty and oratio or (1 - oratio)
        W.toff.bar:SetValue(ov)
        W.toff.text:SetText(string.format("%.1f", oleft > 0 and oleft or 0))
        placeSpark(W.toff, ov)
      end
    end
  end

  local function layoutRows(parent, rows, shown)
    local y, n = 0, 0
    for _, row in ipairs(rows) do
      local b = row.bar
      if shown[row] then
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, -y)
        b:SetSize(W.bw, W.bh)
        b:Show()
        y = y + W.bh + W.gap
        n = n + 1
      else
        b:Hide()
        row.spark:Hide()
      end
    end
    if n == 0 then return false end
    parent:SetSize(W.bw, n * W.bh + math.max(0, n - 1) * W.gap)
    return true
  end

  local function sync()
    local d = db()
    if not d then return end
    applyStyle()
    local edit = hud.edit and hud.edit.on
    local preview = edit or (hud.menuShown and true) or false
    local master = d.swingOn ~= false
    local combat = plain(hud.inCombat) or (InCombatLockdown and plain(InCombatLockdown())) or false

    if preview ~= (W.sampling or false) then
      W.sampling = preview
      if preview then
        for _, row in ipairs(W.rows) do if row.live then clearRow(row) end end
        W.tMainElapsed, W.tOffElapsed = 0, 0
      else
        for _, row in ipairs(W.rows) do if not row.live then clearRow(row) end end
        for _, row in ipairs(W.trows) do row.bar:SetValue(0); row.text:SetText(""); row.spark:Hide() end
      end
    end

    local shown = {}
    for _, row in ipairs(W.rows) do
      local on = master and W.onKind(row.kind)
      if not on then clearRow(row) end
      local playShow = on and (row.live ~= nil or (combat and row.speed ~= nil))
      local show = on and (preview or playShow)
      shown[row] = show
      if show then
        if preview then
          local v = (d.swingFillEmpty ~= false) and 0.65 or 0.35
          row.bar:SetValue(v)
          row.text:SetText("1.2")
          placeSpark(row, v)
          updateSlamMarkers(row, 1.2, 2.5)
        elseif not row.live then
          row.bar:SetValue(0)
          row.text:SetText("")
          row.spark:Hide()
          if row.slamBar then row.slamBar:Hide() end
          if row.slamGCD then row.slamGCD:Hide() end
        end
      end
    end
    if not layoutRows(f, W.rows, shown) then f:Hide() else f:Show() end

    local tshown = {}
    for _, row in ipairs(W.trows) do tshown[row] = false end
    local targetOn = master and d.swingTargetOn ~= false
    local offOn = d.swingTargetOffOn ~= false
    local showTarget = targetOn and (preview or (W.targetExists and W.tMainSpeed ~= nil))
    if showTarget then
      tshown[W.tmain] = true
      if preview or (W.tOffSpeed ~= nil) then tshown[W.toff] = offOn end
    end
    local anyT = layoutRows(tf, W.trows, tshown)
    if anyT then
      tf:Show()
      if preview then
        local mv = (d.swingFillEmpty ~= false) and 0.65 or 0.35
        local ov = (d.swingFillEmpty ~= false) and 0.4 or 0.6
        W.tmain.bar:SetValue(mv); W.tmain.text:SetText("1.2"); placeSpark(W.tmain, mv)
        W.toff.bar:SetValue(ov); W.toff.text:SetText("1.8"); placeSpark(W.toff, ov)
        tf:SetScript("OnUpdate", nil)
      else
        if W.tMainElapsed == nil then W.tMainElapsed = 0 end
        if not tf:GetScript("OnUpdate") then tf:SetScript("OnUpdate", targetTick) end
      end
    else
      tf:Hide()
      tf:SetScript("OnUpdate", nil)
      for _, row in ipairs(W.trows) do row.bar:SetValue(0); row.text:SetText(""); row.spark:Hide() end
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
          if hud.edit and hud.edit.align then rx, ry = hud.edit.align(rx, ry, e.w or 300, e.h or 12, fr) end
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
    local slotBottom = base
    local lastBottom = nil
    for _, e in ipairs(W.list) do
      local fr = e.frame
      if fr then
        fr:EnableMouse(false)
        fr:SetScript("OnDragStart", nil)
        fr:SetScript("OnDragStop", nil)
        local w, h = fr:GetWidth() or 300, fr:GetHeight() or 12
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

  W.refreshPlayer = function(restart)
    if type(UnitAttackSpeed) ~= "function" then return end
    local ok, mh, oh, ranged = pcall(UnitAttackSpeed, "player")
    if not ok then return end
    mh, oh, ranged = plain(mh), plain(oh), plain(ranged)
    local function put(kind, v)
      if type(v) == "number" and v > 0 and v == v and v < math.huge then
        local row = W.byKind[kind]
        if row then row.speed = v end
      end
    end
    put(W.order[1], mh); put(W.order[2], oh); put(W.order[3], ranged)
    if restart then
      for _, row in ipairs(W.rows) do
        if row.live and row.speed and not (hud.edit and hud.edit.on) and not hud.menuShown then startRow(row, row.speed) end
      end
    end
  end

  W.refreshTarget = function(reset)
    if reset then
      W.tMainElapsed, W.tOffElapsed = 0, 0
      W.tMainSpeed, W.tOffSpeed = nil, nil
      W.tmain.speed, W.toff.speed = nil, nil
    end
    local ok, ex = pcall(UnitExists, "target")
    W.targetExists = ok and plain(ex) and true or false
    if not W.targetExists then return end
    if type(UnitAttackSpeed) ~= "function" then return end
    local ok2, mh, oh = pcall(UnitAttackSpeed, "target")
    if not ok2 then return end
    mh, oh = plain(mh), plain(oh)
    if type(mh) == "number" and mh > 0 and mh == mh and mh < math.huge then W.tMainSpeed = mh end
    if type(oh) == "number" and oh > 0 and oh == oh and oh < math.huge then W.tOffSpeed = oh else W.tOffSpeed = nil end
  end

  W.refresh = function(restart)
    W.refreshPlayer(restart)
    W.refreshTarget(false)
    W.update()
  end
  W.onEvent = function(dur, kind)
    local d = plain(dur)
    local k = plain(kind)
    local cfg = db()
    if not cfg or cfg.swingOn == false then return end
    if hud.edit and hud.edit.on then return end
    if hud.menuShown then return end
    if type(d) ~= "number" or d <= 0 or d ~= d or d == math.huge then return end
    if type(k) ~= "number" then return end
    local row = W.byKind[k]
    if not row or not W.onKind(k) then return end
    if row.speed == nil then row.speed = d end
    startRow(row, d)
    if W.update then W.update() end
  end
  W.dead = function()
    for _, row in ipairs(W.rows) do if row.live then clearRow(row) end end
    W.tMainElapsed, W.tOffElapsed = 0, 0
    W.update()
  end
  W.skin = function(t)
    -- The native swing timer keeps the WeaponSwingTimer look; it does not follow the WildCHUD theme.
    if db() then pcall(sync); pcall(W.update) end
  end
  W.refreshSpeeds = function(restart)
    W.refreshPlayer(restart)
    W.refreshTarget(false)
  end
end
