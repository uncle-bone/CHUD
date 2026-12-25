-- WildCHUD native swing timer. Self-contained: no external addon, no Ace libraries,
-- no separate settings window. Based on the WeaponSwingTimer layout and swing behavior.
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

  local function clamp(v, lo, hi, def)
    v = tonumber(v) or def
    if v < lo then v = lo elseif v > hi then v = hi end
    return v
  end

  local function newRow(parent, label, color)
    local b = CreateFrame("StatusBar", nil, parent)
    b:EnableMouse(false)
    b:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    b:SetMinMaxValues(0, 1)
    b:SetValue(0)
    b.back = b:CreateTexture(nil, "BACKGROUND"); b.back:SetAllPoints()
    b.back:SetColorTexture(0, 0, 0, 0.65)
    b.edge = b:CreateTexture(nil, "BACKGROUND", nil, -2)
    b.edge:SetPoint("TOPLEFT", -2, 2); b.edge:SetPoint("BOTTOMRIGHT", 2, -2)
    b.edge:SetColorTexture(0, 0, 0, 0.95)
    b.rim = b:CreateTexture(nil, "BACKGROUND", nil, -1)
    b.rim:SetPoint("TOPLEFT", -1, 1); b.rim:SetPoint("BOTTOMRIGHT", 1, -1)
    b.rim:SetColorTexture(0.42, 0.42, 0.45, 1)
    b.gloss = b:CreateTexture(nil, "OVERLAY", nil, -8); b.gloss:SetAllPoints(); b.gloss:Hide()
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.text:SetFontObject(_G.SystemFont_Tiny or GameFontHighlightSmall)
    b.text:SetPoint("RIGHT", b, "RIGHT", -4, 0)
    b.text:SetText("")
    b.tag = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.tag:SetFontObject(_G.SystemFont_Tiny or GameFontHighlightSmall)
    b.tag:SetPoint("LEFT", b, "LEFT", 4, 0)
    b.tag:SetTextColor(1, 1, 1, 0.85)
    LOC.fix(b.tag, label)
    return { bar = b, text = b.text, color = color }
  end

  local f = CreateFrame("Frame", "WildCHUDPlayerSwingBar", hud)
  f:EnableMouse(false); f:Hide()
  W.playerFrame = f
  local defs = {
    { kind = W.order[1], label = "Main Hand", color = { 1, 0.76, 0.28 } },
    { kind = W.order[2], label = "Off Hand", color = { 0.68, 0.80, 1 } },
    { kind = W.order[3], label = "Ranged", color = { 0.45, 0.92, 0.52 } },
  }
  for i, def in ipairs(defs) do
    local row = newRow(f, def.label, def.color)
    row.kind, row.label = def.kind, def.label
    W.rows[i] = row
    W.byKind[def.kind] = row
  end

  local tf = CreateFrame("Frame", "WildCHUDTargetSwingBar", hud)
  tf:EnableMouse(false); tf:Hide()
  W.targetFrame = tf
  local tmain = newRow(tf, "Target", { 0.82, 0.32, 0.32 })
  tmain.label = "Target"
  local toff = newRow(tf, "Target Off Hand", { 0.68, 0.48, 0.48 })
  toff.label = "Target Off Hand"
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
    W.bw = clamp(d and d.swingW, 120, 600, 300)
    W.bh = clamp(d and d.swingH, 6, 36, 12)
    W.balpha = clamp(d and d.swingAlpha, 0.15, 1, 1)
    local b = row.bar
    b:SetSize(W.bw, W.bh)
    b:SetAlpha(W.balpha)
    if row.color then b:SetStatusBarColor(row.color[1], row.color[2], row.color[3], 1) end
    local t = W.theme
    local tex = (t and (t.barTex or t.comboAtlas)) or "Interface\\TargetingFrame\\UI-StatusBar"
    b:SetStatusBarTexture(tex)
    local bb = (t and t.barBack) or { 0, 0, 0, 0.65 }
    b.back:SetColorTexture(bb[1], bb[2], bb[3], math.max(0.35, bb[4] or 0.65))
    local rc = (t and t.rimColor) or { 0.42, 0.42, 0.45, 1 }
    b.rim:Show(); b.rim:SetColorTexture(rc[1], rc[2], rc[3], rc[4] or 1)
    local ec = (t and t.edgeColor) or { 0, 0, 0, 0.95 }
    b.edge:Show(); b.edge:SetColorTexture(ec[1], ec[2], ec[3], ec[4] or 0.95)
    if t and t.barGloss then b.gloss:SetTexture(t.barGloss); b.gloss:Show() else b.gloss:Hide() end
  end
  local function applyStyle()
    for _, row in ipairs(W.rows) do applyStyleRow(row) end
    for _, row in ipairs(W.trows) do applyStyleRow(row) end
  end

  local function clearRow(row)
    row.live, row.ends, row.swing = nil, nil, nil
    row.bar:SetValue(0)
    row.text:SetText("")
  end

  local function tickPlayer()
    local now, any = GetTime(), false
    for _, row in ipairs(W.rows) do
      if row.live then
        any = true
        local left = row.ends - now
        if left < 0 then left = 0 end
        local span = row.swing or 1
        local v = 1 - left / span
        if v < 0 then v = 0 elseif v > 1 then v = 1 end
        row.bar:SetValue(v)
        row.text:SetText(left > 0 and string.format("%.1f", left) or "")
        if left <= 0 then
          row.live = nil
          row.bar:SetValue(0)
          row.text:SetText("")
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
    if not d or (hud.edit and hud.edit.on) then return end
    if not W.targetOn() or not W.targetExists then return end
    local speed = W.tMainSpeed
    if type(speed) ~= "number" or speed <= 0 then return end
    local e = (W.tMainElapsed or 0) + elapsed
    while e >= speed do e = e - speed end
    W.tMainElapsed = e
    local left = speed - e
    W.tmain.bar:SetValue(e / speed)
    W.tmain.text:SetText(string.format("%.1f", left > 0 and left or 0))
    local ospeed = W.tOffSpeed
    if type(ospeed) == "number" and ospeed > 0 and W.toff.bar:IsShown() then
      local oe = (W.tOffElapsed or 0) + elapsed
      while oe >= ospeed do oe = oe - ospeed end
      W.tOffElapsed = oe
      local oleft = ospeed - oe
      W.toff.bar:SetValue(oe / ospeed)
      W.toff.text:SetText(string.format("%.1f", oleft > 0 and oleft or 0))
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
    local combat = plain(hud.inCombat) or (InCombatLockdown and plain(InCombatLockdown())) or false

    if edit then
      for _, row in ipairs(W.rows) do if row.live then clearRow(row) end end
    end
    local master = d.swingOn ~= false
    local shown = {}
    for i, row in ipairs(W.rows) do
      local playShow = master and (row.live ~= nil or (combat and row.speed ~= nil))
      local editShow = edit and (i == 1 or row.speed ~= nil)
      local show = W.onKind(row.kind) and (playShow or editShow)
      shown[row] = show
      if edit and show and not row.live then
        row.bar:SetValue(0.65)
        row.text:SetText("1.2")
      elseif not edit and not row.live then
        row.bar:SetValue(0)
        row.text:SetText("")
      end
    end
    if not layoutRows(f, W.rows, shown) then f:Hide() else f:Show() end

    local tshown = {}
    for _, row in ipairs(W.trows) do tshown[row] = false end
    local showTarget = W.targetOn() and (edit or (W.targetExists and W.tMainSpeed ~= nil))
    if showTarget then
      if edit then
        tshown[W.tmain] = true
        tshown[W.toff] = true
      else
        tshown[W.tmain] = true
        tshown[W.toff] = W.tOffSpeed ~= nil
      end
    end
    local anyT = layoutRows(tf, W.trows, tshown)
    if anyT then
      tf:Show()
      if edit then
        W.tmain.bar:SetValue(0.65); W.tmain.text:SetText("1.2")
        W.toff.bar:SetValue(0.4); W.toff.text:SetText("1.8")
        tf:SetScript("OnUpdate", nil)
      else
        if W.tMainElapsed == nil then W.tMainElapsed = 0 end
        if not tf:GetScript("OnUpdate") then tf:SetScript("OnUpdate", targetTick) end
      end
    else
      tf:Hide()
      tf:SetScript("OnUpdate", nil)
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
        if row.live and row.speed and not (hud.edit and hud.edit.on) then startRow(row, row.speed) end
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
    W.theme = t
    if db() then sync(); W.update() end
  end
  W.refreshSpeeds = function(restart)
    W.refreshPlayer(restart)
    W.refreshTarget(false)
  end
end
