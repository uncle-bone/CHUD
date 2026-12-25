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
    swingColorHunterCooldown = { 0.95, 0.95, 0.95, 1 },
    swingColorHunterCast = { 0.85, 0.15, 0.1, 1 },
    swingColorHunterZone = { 0.95, 0.2, 0.15, 1 },
    swingColorTarget = { 0.8, 0.1, 0.1, 1 },
    swingColorTargetOff = { 0.8, 0.1, 0.1, 1 },
    swingColorText = { 1, 1, 1, 1 },
    swingColorMainText = { 1, 1, 1, 1 },
    swingColorOffText = { 1, 1, 1, 1 },
    swingColorTargetText = { 1, 1, 1, 1 },
    swingColorSlam = { 0.9, 0.15, 0.05, 1 },
    swingColorQueueMH = { 0.9, 0.6, 0.1, 1 },
    swingColorQueueOH = { 0.9, 0.6, 0.1, 1 },
    swingColorCleaveMH = { 0.1, 0.8, 0.2, 1 },
    swingColorCleaveOH = { 0.1, 0.8, 0.2, 1 },
    swingColorMaul = { 0.67, 0.47, 0.47, 1 },
    swingColorRaptor = { 0.67, 0.83, 0.45, 1 },
    swingColorQueueText = { 1, 1, 1, 1 },
    swingColorCleaveText = { 1, 1, 1, 1 },
    swingColorMaulText = { 1, 1, 1, 1 },
    swingColorRaptorText = { 1, 1, 1, 1 },
    swingColorPalaTwist = { 1, 0.996, 0.722, 1 },
    swingColorPalaGCD = { 1, 0, 0, 0.8 },
    swingColorShieldBlock = { 0.2, 0.55, 1.0, 0.9 },
    swingColorSlice = { 0.95, 0.82, 0.22, 0.95 },
    swingColorEnergyTick = { 1.0, 0.82, 0.18, 1 },
    swingColorClipBase = { 0.35, 0.65, 0.95, 1 },
  }
  local FONT_FACES = {
    ["Default"] = nil,
    ["Arial Narrow"] = "Fonts\\ARIALN.TTF",
    ["Friz Quadrata"] = "Fonts\\FRIZQT__.TTF",
    ["Friz Quadrata Bold"] = "Fonts\\FRIZQT___CYR.TTF",
    ["Skull"] = "Fonts\\SKULL.TTF",
    ["Morpheus"] = "Fonts\\MORPHEUS.TTF",
    ["Porky"] = "Fonts\\PORKY.TTF",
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
    local d = db()
    local face = d and FONT_FACES[d.swingFontFace]
    if face then return face end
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
    row.palaTwist = row.bar:CreateTexture(nil, "OVERLAY", nil, 3)
    row.palaTwist:SetColorTexture(1, 0.996, 0.722, 1)
    row.palaTwist:Hide()
    row.palaGCD = row.bar:CreateTexture(nil, "OVERLAY", nil, 4)
    row.palaGCD:SetColorTexture(1, 0, 0, 0.8)
    row.palaGCD:Hide()
    row.offSpark = row.bar:CreateTexture(nil, "OVERLAY", nil, 5)
    row.offSpark:SetTexture(MEDIA .. "Spark")
    if row.offSpark.SetBlendMode then pcall(row.offSpark.SetBlendMode, row.offSpark, "ADD") end
    row.offSpark:Hide()
    if i == 3 then
      -- Hunter shot bar: stand-still zone and its marker line (adapted from ShotWindow's aim window).
      row.hzone = row.bar:CreateTexture(nil, "ARTWORK", nil, 6)
      row.hzone:Hide()
      row.hzoneLine = row.bar:CreateTexture(nil, "ARTWORK", nil, 7)
      row.hzoneLine:Hide()
    end
    W.rows[i] = row
    W.byKind[def.kind] = row
  end
  local _, pclass = UnitClass("player")
  W.playerClass = plain and plain(pclass) or pclass
  -- Shot classes (0.2.35): Hunters (Auto Shot) and wand users (Shoot, 5019). Their Ranged row is the shot bar.
  local SHOT_CLASS = { HUNTER = true, MAGE = true, PRIEST = true, WARLOCK = true }
  local shotClass = SHOT_CLASS[W.playerClass] or nil
  W.shotClass = shotClass and W.playerClass or nil
  W.attacking, W.queued, W.sentTarget = false, nil, nil
  -- Shot bar state (adapted from WeaponSwingTimer's hunter module).
  local H = {
    windup = 0.5, shoot = 0, shotTimer = 0.5, lastShot = 0, ready = true,
    casting = false, isShooting = false, feign = false, feignReset = false,
    gcd = 0, gcdAt = 0, lateAt = nil, moving = false, nativeRanged = false,
  }
  W.hunter = H
  W.rows[3].hunter = shotClass or nil
  -- WoW Forever exposes C_SwingTimer; its energy regenerates continuously, so the 2 s energy tick bar is off there
  -- (SuperSwingTimer makes the same exception).
  W.isForever = (type(C_SwingTimer) == "table") or nil

  -- Class helper bars under the swing rows (adapted from SuperSwingTimer): Warrior Shield Block, Rogue Slice &
  -- Dice, Hunter cast clip bar and the Rogue / Druid energy tick bar. Shaman weave markers live on the main bar.
  local auraLeft = api.auraLeft
  local helpers = {}
  W.hbars = helpers
  local function newHelper(key, h)
    local b = CreateFrame("StatusBar", nil, f)
    b:EnableMouse(false)
    b:SetStatusBarTexture(BAR_STYLES.Classic)
    b:SetMinMaxValues(0, 1)
    b:SetValue(0)
    b.back = b:CreateTexture(nil, "BACKGROUND"); b.back:SetAllPoints(); b.back:SetColorTexture(0, 0, 0, 0.5)
    b:Hide()
    local o = { key = key, bar = b, h = h or 4, want = false }
    helpers[#helpers + 1] = o
    return o
  end
  local hShield, hSlice, hCast
  local hasEnergyTick = false
  if W.playerClass == "WARRIOR" then
    hShield = newHelper("shield", 4)
  elseif W.playerClass == "ROGUE" then
    hSlice = newHelper("slice", 4)
    hasEnergyTick = not W.isForever
  elseif W.playerClass == "DRUID" then
    hasEnergyTick = not W.isForever
  elseif W.playerClass == "HUNTER" then
    hCast = newHelper("hunterCast", 5)
  end
  -- Shaman weave assist (SuperSwingTimer): safe-cast marker, cast spark and Windfury ICD bar on the main-hand bar.
  -- The Windfury and energy tick strips use OVERLAY sublevel 1, the lowest allowed: above the bar fill, below the sparks.
  local r1 = W.rows[1]
  if W.playerClass == "SHAMAN" then
    r1.weaveMark = r1.bar:CreateTexture(nil, "OVERLAY", nil, 6)
    r1.weaveMark:SetColorTexture(0.45, 0.75, 1, 1)
    r1.weaveMark:Hide()
    r1.weaveSpark = r1.bar:CreateTexture(nil, "OVERLAY", nil, 7)
    r1.weaveSpark:SetTexture(MEDIA .. "Spark")
    if r1.weaveSpark.SetBlendMode then pcall(r1.weaveSpark.SetBlendMode, r1.weaveSpark, "ADD") end
    r1.weaveSpark:Hide()
    r1.wfBar = r1.bar:CreateTexture(nil, "OVERLAY", nil, 1)
    r1.wfBar:Hide()
  end
  if hasEnergyTick then
    r1.etBar = r1.bar:CreateTexture(nil, "OVERLAY", nil, 1)
    r1.etBar:Hide()
  end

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
    if kind == W.order[3] then return d.swingRangedOn ~= false end
    local weaponOk
    if W.hasOff then weaponOk = d.swingEnableDual ~= false
    elseif W.hasTwo then weaponOk = d.swingEnableTwo ~= false
    else weaponOk = d.swingEnableOne ~= false end
    if not weaponOk then return false end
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
    local isTarget = (row == W.tmain or row == W.toff)
    local bw, bh, gap = W.bw, W.bh, W.gap
    local fs = setting("swingFont", 6, 24, 10)
    local alphaBase = W.balpha
    if isTarget then
      bw = setting("swingTargetW", 120, 600, W.bw)
      bh = setting("swingTargetH", 6, 36, W.bh)
      fs = setting("swingTargetFont", 6, 24, fs)
      alphaBase = alphaBase * clamp(d.swingTargetAlpha, 15, 100, 100) / 100
    end
    row.bw, row.bh, row.gap = bw, bh, gap
    local b = row.bar
    b:SetSize(bw, bh)
    local inCombat = (InCombatLockdown and plain(InCombatLockdown())) or false
    local editing = (hud.edit and hud.edit.on) or hud.menuShown
    local ooc = clamp(d.swingOocAlpha, 0, 100, 25) / 100
    local inc = clamp(d.swingInCombatAlpha, 0, 100, 100) / 100
    local alpha = alphaBase * ((inCombat or editing) and inc or ooc)
    if d.swingFadeIdle == true and not inCombat and not editing and not row.live then alpha = 0 end
    b:SetAlpha(alpha)
    local c = getColor(row.colorKey)
    if row.hunter then c = getColor("swingColorHunterCooldown") end
    local textKey = "swingColorMainText"
    if row == W.rows[2] then textKey = "swingColorOffText"
    elseif row == W.tmain or row == W.toff then textKey = "swingColorTargetText" end
    local tc = getColor(textKey)
    if d.swingQueuedColors ~= false and W.queued then
      local main = (row == W.rows[1])
      local qkey, qtext
      if W.queued == "heroic" then
        qkey = main and "swingColorQueueMH" or "swingColorQueueOH"
        qtext = "swingColorQueueText"
      elseif W.queued == "cleave" then
        if d.swingCleaveColors ~= false then
          qkey = main and "swingColorCleaveMH" or "swingColorCleaveOH"
          qtext = "swingColorCleaveText"
        else
          qkey = main and "swingColorQueueMH" or "swingColorQueueOH"
          qtext = "swingColorQueueText"
        end
      elseif W.queued == "maul" and main and d.swingMaulColors ~= false then
        qkey = "swingColorMaul"; qtext = "swingColorMaulText"
      elseif W.queued == "raptor" and main and d.swingRaptorColors ~= false then
        qkey = "swingColorRaptor"; qtext = "swingColorRaptorText"
      end
      if qkey and (main or row == W.rows[2]) then
        c = getColor(qkey)
        tc = getColor(qtext or "swingColorQueueText")
      end
    end
    b:SetStatusBarColor(c[1], c[2], c[3], c[4])
    b:SetStatusBarTexture(BAR_STYLES[d.swingBarStyle] or BAR_STYLES.Classic)
    local bgA = setting("swingBackAlpha", 0, 100, 50) / 100
    if bgA > 0 then
      b.back:SetColorTexture(0, 0, 0, bgA)
      b.back:Show()
    else
      b.back:Hide()
    end
    local fp = fontPath()
    b.text:SetTextColor(tc[1], tc[2], tc[3], tc[4])
    b.tag:SetTextColor(tc[1], tc[2], tc[3], tc[4])
    pcall(b.text.SetFont, b.text, fp, fs)
    pcall(b.tag.SetFont, b.tag, fp, fs)
    row.tag:SetShown(d.swingShowLeft ~= false)
    row.text:SetShown(d.swingShowRight ~= false)
    row.spark:SetSize(16, bh)
    if row.offSpark then
      local oc = getColor("swingColorOff")
      row.offSpark:SetSize(16, bh)
      pcall(row.offSpark.SetVertexColor, row.offSpark, oc[1], oc[2], oc[3], oc[4] or 1)
    end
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
    row.spark:SetPoint("CENTER", row.bar, "LEFT", value * (row.bw or W.bw), 0)
    row.spark:Show()
  end

  local function spellInfoByID(id)
    if type(id) ~= "number" then return nil end
    local info
    if C_Spell and C_Spell.GetSpellInfo then
      local ok, r = pcall(C_Spell.GetSpellInfo, id)
      if ok then info = r end
    end
    if not info and GetSpellInfo then
      -- Classic returns name, rank, icon, castTime as separate values; newer clients return a table.
      local r = { pcall(GetSpellInfo, id) }
      if r[1] then
        if type(r[2]) == "table" then info = r[2]
        elseif type(r[2]) == "string" then info = { name = r[2], castTime = r[5] } end
      end
    end
    if type(info) == "table" then return info.name, tonumber(info.castTime) or 0 end
    if type(info) == "string" then return info, 0 end
  end
  local function spellNameByID(id)
    return spellInfoByID(id)
  end

  -- Queued attacks (Heroic Strike, Cleave, Maul, Raptor Strike): matched by spell ID so every rank
  -- and every game language works. Each class sees only its own queued attacks.
  local QUEUE_IDS = {
    heroic = { 78, 284, 285, 1608, 11564, 11565, 11566, 11567, 25286, 29707, 30324 },
    cleave = { 845, 7369, 11608, 11609, 20569, 25231, 47519, 47520 },
    maul = { 6807, 6808, 6809, 8972, 9745, 9880, 9881 },
    raptor = { 2973, 14260, 14261, 14262, 14263, 14264, 14265, 14266 },
  }
  local QUEUE_BY_ID = {}
  for kind, ids in pairs(QUEUE_IDS) do for _, id in ipairs(ids) do QUEUE_BY_ID[id] = kind end end
  local CLASS_QUEUE = {
    WARRIOR = { heroic = true, cleave = true },
    DRUID = { maul = true },
    HUNTER = { raptor = true },
  }
  local function queueKindFor(id)
    local kind = type(id) == "number" and QUEUE_BY_ID[id] or nil
    if not kind then
      local n = spellNameByID(id)
      if type(n) == "string" then
        n = n:lower()
        if n == "heroic strike" then kind = "heroic"
        elseif n == "cleave" then kind = "cleave"
        elseif n == "maul" then kind = "maul"
        elseif n == "raptor strike" then kind = "raptor" end
      end
    end
    local allowed = kind and CLASS_QUEUE[W.playerClass]
    if allowed and allowed[kind] then return kind end
  end

  -- Hunter shot bar spell IDs: Auto Shot, weapon Shoot, Feign Death, Aimed Shot, Trueshot Aura.
  local AUTO_IDS = { [75] = true, [5019] = true }
  local SHOOT_IDS = { [2480] = true, [7918] = true, [7919] = true, [2764] = true }
  local FEIGN_IDS = { [5384] = true }
  local AIMED_IDS = { [19434] = true, [20900] = true, [20901] = true, [20902] = true, [20903] = true, [20904] = true, [27065] = true, [49049] = true, [49050] = true }
  local TSA_IDS = { [19506] = true, [20905] = true, [20906] = true, [27066] = true }
  local MULTI_IDS = { [2643] = true, [14288] = true, [14289] = true, [14290] = true, [25294] = true, [27021] = true }
  local STEADY_IDS = { [34120] = true, [49051] = true, [49052] = true, [56641] = true }

  local function hunterKindOf(id)
    if type(id) ~= "number" then return nil end
    if AUTO_IDS[id] then return "auto" end
    if W.playerClass == "HUNTER" then
      if AIMED_IDS[id] then return "aimed" end
      if FEIGN_IDS[id] then return "feign" end
      if TSA_IDS[id] then return "tsa" end
      if SHOOT_IDS[id] then return "shoot" end
    end
    local n = spellNameByID(id)
    if type(n) == "string" then
      n = n:lower()
      if n == "auto shot" then return "auto" end
      if W.playerClass == "HUNTER" then
        if n == "aimed shot" then return "aimed" end
        if n == "feign death" then return "feign" end
        if n == "trueshot aura" then return "tsa" end
        if n == "shoot bow" or n == "shoot gun" or n == "shoot crossbow" or n == "throw" then return "shoot" end
      end
    end
    return nil
  end
  local function hunterGcdShot(id, name)
    if W.playerClass ~= "HUNTER" then return false end
    if type(id) == "number" and (MULTI_IDS[id] or STEADY_IDS[id]) then return true end
    local n = type(name) == "string" and name or spellNameByID(id)
    if type(n) == "string" then
      n = n:lower()
      return n == "multi-shot" or n == "steady shot"
    end
    return false
  end

  local function hunterWindup()
    -- Auto Shot's cast (wind-up) uses ranged haste, quiver haste included (WeaponSwingTimer's Forever model).
    if type(GetRangedHaste) == "function" then
      local ok, h = pcall(GetRangedHaste)
      if ok then
        h = plain(h)
        if type(h) == "number" and h == h and h > -100 then return 0.5 / (1 + h / 100) end
      end
    end
    return 0.5
  end
  local function hunterSpeed()
    local row = W.rows[3]
    local s = row and row.speed
    if type(s) ~= "number" or s <= 0 then
      s = nil
      if type(UnitAttackSpeed) == "function" then
        local ok, _, _, ranged = pcall(UnitAttackSpeed, "player")
        if ok then
          ranged = plain(ranged)
          if type(ranged) == "number" and ranged > 0 and ranged == ranged and ranged < math.huge then s = ranged end
        end
      end
    end
    H.windup = hunterWindup()
    if not s then return nil end
    if H.feignReset then s = s + 0.15 end
    return s
  end
  local function hunterLatency()
    local d = db()
    if d and d.swingHunterLatency == false then return 0 end
    if type(GetNetStats) ~= "function" then return 0 end
    local ok, _, _, home, world = pcall(GetNetStats)
    if not ok then return 0 end
    local ms = world or home
    if plain then ms = plain(ms) end
    if type(ms) ~= "number" or ms ~= ms or ms <= 0 then return 0 end
    return ms / 1000
  end
  local function hunterResetShotTimer(now)
    local speed = hunterSpeed()
    if not speed then return end
    local combined = H.windup + H.shoot
    now = now or GetTime()
    if (now + 0.05 - H.lastShot) > (speed - combined) then
      H.shotTimer, H.ready = combined, true
    elseif now ~= H.lastShot and not H.casting then
      H.shotTimer, H.ready = now - H.lastShot, false
    elseif H.casting then
      if (now - H.lastShot) > (3 * speed) then H.shotTimer = combined end
    else
      H.shotTimer, H.ready = speed + H.shoot, false
    end
  end
  local function hunterFeignDeath(now)
    now = now or GetTime()
    H.lastShot = now
    H.feignReset = true
    hunterResetShotTimer(now)
  end
  local function hunterAutoShotFired(now, cycle)
    now = now or GetTime()
    H.feignReset, H.lastShot = false, now
    if W.refreshPlayer then W.refreshPlayer(false) end
    local speed = hunterSpeed()
    if type(cycle) == "number" and cycle > 0 then
      -- Forever: PLAYER_SWING's duration is the authoritative cycle length for this swing.
      W.rows[3].speed = cycle
      H.shotTimer = cycle
    else
      H.shotTimer = (speed and (speed + H.shoot)) or H.shotTimer
    end
    H.ready = H.shotTimer <= (H.windup + H.shoot)
  end
  if W.playerClass == "HUNTER" and type(hooksecurefunc) == "function" and type(JumpOrAscendStart) == "function" then
    -- Jumping out of Feign Death resets Auto Shot, so restart the shot bar as well.
    pcall(hooksecurefunc, "JumpOrAscendStart", function()
      if H.feign then H.feign = false; hunterFeignDeath() end
    end)
  end
  local function hunterCastSucceeded(id, now)
    local k = hunterKindOf(id)
    if not k then return end
    if k == "auto" then
      -- Forever: PLAYER_SWING is the only authority for the Auto Shot timer; the cast event never resets it
      -- (WeaponSwingTimer's Forever model). Without PLAYER_SWING the cast event resets the timer.
      if not H.nativeRanged then
        hunterAutoShotFired(now)
        if W.update then pcall(W.update) end
      end
    elseif k == "aimed" then
      if not H.nativeRanged then
        hunterResetShotTimer(now)
        H.shotTimer, H.ready = H.windup + H.shoot, true
      end
    elseif k == "feign" then
      H.feign = true
      hunterFeignDeath(now)
    elseif k == "tsa" then
      hunterFeignDeath(now)
    elseif k == "shoot" then
      if H.nativeRanged then
        H.isShooting = false
      else
        H.lastShot, H.feignReset, H.isShooting = now, false, false
        if W.refreshPlayer then W.refreshPlayer(false) end
        hunterResetShotTimer(now)
      end
    end
  end
  local function hunterCastStopped(id)
    local k = hunterKindOf(id)
    if k == "auto" then H.casting = false
    elseif k == "shoot" then H.isShooting = false
    end
  end
  local function hunterFailedQuiet(id, now)
    local d = db()
    if not d or d.swingHunterDelay == false then return end
    if hunterKindOf(id) ~= "auto" then return end
    local speed = hunterSpeed()
    if not speed then return end
    local combined = H.windup + H.shoot
    if not H.casting and H.isShooting and (now - H.lastShot) > (speed - combined) then
      H.shotTimer = combined + 0.5
    end
  end
  local function hunterCastStarted(id, name, now)
    H.feign = false
    local k = hunterKindOf(id)
    if k == "auto" or k == "shoot" then return end
    local _, ct = spellInfoByID(id)
    if not H.casting and (ct or 0) > 0 then H.casting = true end
    if hunterGcdShot(id, name) then
      H.gcdAt, H.gcd = now, 1.5
    end
  end
  local function hunterTick(elapsed, now)
    if not W.shotClass then return end
    local speed = hunterSpeed()
    local combined = H.windup + H.shoot
    if speed then
      local cycle = speed + H.shoot
      if cycle > combined then
        H.shotTimer = H.shotTimer - elapsed
        if H.casting or not H.isShooting then
          if H.shotTimer < combined then H.shotTimer = combined end
        elseif H.shotTimer < 0 then
          H.shotTimer = 0
        end
        H.ready = H.shotTimer <= combined
      else
        H.shotTimer, H.ready = combined, true
      end
    end
    if H.gcdAt + 1.5 > now then H.gcd = 1.5 - (now - H.gcdAt) else H.gcd = 0 end
    if H.isShooting and not H.casting and H.shotTimer <= 0.001 then
      if not H.lateAt then H.lateAt = now end
    else
      H.lateAt = nil
    end
  end
  local function hunterDraw(row, preview, now)
    local d = db()
    if not d then return end
    local b = row.bar
    local bw, bh = row.bw or W.bw, row.bh or W.bh
    H.windup = hunterWindup()
    local combined = H.windup + H.shoot
    local oneBar = d.swingHunterOneBar == true
    local fillEmpty = d.swingFillEmpty ~= false
    local showText = d.swingHunterText ~= false
    local cCooldown = getColor("swingColorHunterCooldown")
    local cCast = getColor("swingColorHunterCast")
    local cZone = getColor("swingColorHunterZone")
    local clip = { 1, 0.6, 0.1, 1 }
    local z, ln = row.hzone, row.hzoneLine
    local function hideZone()
      if z then z:Hide() end
      if ln then ln:Hide() end
    end
    local function setZone(w, lineX, alpha, r, g, bl)
      if not z then return end
      if w <= 0 then hideZone(); return end
      local x = fillEmpty and (bw - w) or 0
      z:ClearAllPoints()
      z:SetPoint("LEFT", b, "LEFT", x, 0)
      z:SetSize(w, bh)
      z:SetColorTexture(r, g, bl, alpha)
      z:Show()
      if ln then
        ln:ClearAllPoints()
        ln:SetPoint("CENTER", b, "LEFT", lineX, 0)
        ln:SetSize(2, bh + 4)
        ln:SetColorTexture(r, g, bl, 0.95)
        ln:Show()
      end
    end
    if preview then
      local v = fillEmpty and 0.35 or 0.65
      b:SetMinMaxValues(0, 1)
      b:SetValue(v)
      b:SetStatusBarColor(cCooldown[1], cCooldown[2], cCooldown[3], cCooldown[4] or 1)
      row.text:SetText(showText and "1.2" or "")
      placeSpark(row, v)
      if d.swingHunterZone == false then hideZone()
      else
        local w = bw * 0.3
        setZone(w, fillEmpty and (bw - w) or w, 0.35, cZone[1], cZone[2], cZone[3])
      end
      return
    end
    local speed = hunterSpeed()
    if not speed then hideZone(); return end
    local cycle = speed + H.shoot
    if cycle < combined then cycle = combined end
    local timer = H.shotTimer
    if timer < 0 then timer = 0 elseif timer > cycle then timer = cycle end
    local ready = timer <= combined
    local maxV, val, col
    local gold = { 0.8, 0.64, 0.0, 1 }
    local zoneOn = d.swingHunterZone ~= false
    local lead = 0.5 + hunterLatency()
    -- Inside the stand-still window: the last 0.5 s plus your latency before the shot.
    local inside = zoneOn and timer <= lead + 0.0001 and (oneBar or ready)
    if oneBar then
      maxV = cycle
      val = fillEmpty and (cycle - timer) or timer
      col = ready and cCast or (H.gcd > 0.2 and gold or cCooldown)
    elseif ready then
      maxV = combined
      val = fillEmpty and (combined - timer) or timer
      col = cCast
    else
      maxV = cycle - combined
      local left = timer - combined
      if left < 0 then left = 0 elseif left > maxV then left = maxV end
      val = fillEmpty and (maxV - left) or left
      col = H.gcd > 0.5 and gold or cCooldown
    end
    if maxV <= 0 then maxV = 1 end
    -- Moving inside the stand-still window clips Auto Shot: the whole bar turns amber (ShotWindow's clip color).
    if inside and H.moving then col = clip end
    b:SetMinMaxValues(0, maxV)
    b:SetValue(val)
    b:SetStatusBarColor(col[1], col[2], col[3], col[4] or 1)
    row.text:SetText(showText and string.format("%.1f", timer) or "")
    local ratio = val / maxV
    if ratio < 0 then ratio = 0 elseif ratio > 1 then ratio = 1 end
    placeSpark(row, ratio)
    -- Stand-still zone (adapted from ShotWindow's aim window): the last 0.5 s plus your latency
    -- before the shot. It turns amber while you move inside it and pulses while a shot is late.
    if not zoneOn then hideZone(); return end
    local span
    if oneBar then span = cycle
    elseif ready then span = combined end
    if not span or span <= 0 then hideZone(); return end
    local zl = math.min(lead, span)
    local w = zl / span * bw
    local alpha, r, g, bl = 0.35, cZone[1], cZone[2], cZone[3]
    if inside then alpha = 0.65 end
    if H.lateAt then
      alpha = 0.6 + 0.4 * math.cos((now - H.lateAt) * math.pi * 2.5)
    end
    if H.moving then r, g, bl = clip[1], clip[2], clip[3] end
    setZone(w, fillEmpty and (bw - w) or w, alpha, r, g, bl)
  end

  -- A queued attack that fails quietly (toggled off) stays colored only while the game still holds
  -- it as the current spell; WeaponSwingTimer checks the same way.
  local qTicker
  local function cancelQueueCheck()
    if qTicker then qTicker:Cancel(); qTicker = nil end
  end
  local function startQueueCheck(id, kind)
    cancelQueueCheck()
    if not (C_Timer and C_Timer.NewTicker and type(IsCurrentSpell) == "function") then return end
    qTicker = C_Timer.NewTicker(0.025, function()
      local ok, cur = pcall(IsCurrentSpell, id)
      if ok and cur then return end
      cancelQueueCheck()
      if W.queued == kind then
        W.queued = nil
        applyStyle()
        if W.update then pcall(W.update) end
      end
    end, 16)
  end

  -- Shaman weave assist (adapted from SuperSwingTimer): weave spell families, safe-cast marker, cast spark
  -- and the Windfury ICD bar. Spell lists follow SuperSwingTimer's Forever data.
  local WEAVE_IDS, WEAVE_NAME = {}, {}
  local function weaveAdd(ids, r, g, b)
    for _, id in ipairs(ids) do
      WEAVE_IDS[id] = { r = r, g = g, b = b }
      local n = spellNameByID(id)
      if n then WEAVE_NAME[n] = id end
    end
  end
  weaveAdd({ 403, 529, 548, 915, 943, 6041, 10391, 10392, 15207, 15208, 25448, 25449 }, 0.45, 0.75, 1.0)   -- Lightning Bolt
  weaveAdd({ 421, 930, 2860, 10605, 25439, 25442 }, 0.15, 0.45, 0.95)                                        -- Chain Lightning
  weaveAdd({ 331, 332, 547, 913, 939, 959, 8005, 10395, 10396, 25357, 25391, 25396 }, 0.25, 0.9, 0.35)      -- Healing Wave
  weaveAdd({ 8004, 8008, 8010, 10466, 10467, 10468, 25420 }, 0.55, 1.0, 0.55)                                -- Lesser Healing Wave
  weaveAdd({ 1064, 10622, 10623, 25422, 25423 }, 1.0, 0.9, 0.2)                                              -- Chain Heal
  local WV = { casting = false, startAt = 0, endAt = 0, id = nil, lastId = nil, anchorStart = nil, anchorDur = nil }
  local function weaveCastTime(id)
    local _, ct = spellInfoByID(id)
    ct = (tonumber(ct) or 0) / 1000
    if ct > 0 then return ct end
  end
  local function weaveBegin(id, now)
    if W.playerClass ~= "SHAMAN" or type(id) ~= "number" or not WEAVE_IDS[id] then return end
    local ct = weaveCastTime(id)
    local startAt, endAt = now, ct and (now + ct) or nil
    if type(UnitCastingInfo) == "function" then
      local ok, name, _, _, sMs, eMs, _, _, _, sid = pcall(UnitCastingInfo, "player")
      if ok then
        sMs, eMs, sid = plain(sMs), plain(eMs), plain(sid)
        local lid = type(sid) == "number" and sid or (type(name) == "string" and WEAVE_NAME[plain(name)] or nil)
        if (not lid or lid == id) and type(sMs) == "number" and type(eMs) == "number" and eMs > sMs then
          if eMs > 1e6 then sMs, eMs = sMs / 1000, eMs / 1000 end
          if now - sMs < 0.5 then startAt, endAt = sMs, eMs end
        end
      end
    end
    if not endAt or endAt <= startAt then return end
    WV.casting, WV.id, WV.lastId = true, id, id
    WV.startAt, WV.endAt = startAt, endAt
    local r = W.rows[1]
    if r.live and r.swing and r.ends then WV.anchorStart, WV.anchorDur = r.ends - r.swing, r.swing
    else WV.anchorStart, WV.anchorDur = nil, nil end
  end
  local function weaveEnd(id)
    if W.playerClass ~= "SHAMAN" then return end
    if type(id) == "number" and WEAVE_IDS[id] then
      WV.lastId = id
      if WV.id and WV.id ~= id then return end
    elseif WV.casting and type(id) == "number" then
      return
    end
    WV.casting, WV.id = false, nil
    WV.anchorStart, WV.anchorDur = nil, nil
  end

  local ev = CreateFrame("Frame")
  for _, en in ipairs({ "PLAYER_ENTER_COMBAT", "PLAYER_LEAVE_COMBAT", "PLAYER_TARGET_CHANGED", "UI_ERROR_MESSAGE",
      "PLAYER_ENTERING_WORLD", "PLAYER_STARTED_MOVING", "PLAYER_STOPPED_MOVING", "START_AUTOREPEAT_SPELL", "STOP_AUTOREPEAT_SPELL" }) do
    pcall(ev.RegisterEvent, ev, en)
  end
  for _, en in ipairs({ "UNIT_AURA", "UNIT_SPELLCAST_SENT", "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_SUCCEEDED",
      "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_FAILED_QUIET", "UNIT_SPELLCAST_INTERRUPTED" }) do
    pcall(ev.RegisterUnitEvent, ev, en, "player")
  end
  ev:SetScript("OnEvent", function(_, event, a1, a2, a3, a4)
    local d = db()
    if not d then return end
    local now = GetTime()
    if event == "PLAYER_ENTER_COMBAT" then
      W.attacking = true
      applyStyle()
      if W.update then pcall(W.update) end
    elseif event == "UI_ERROR_MESSAGE" then
      if d.swingErrorPushback == true then
        local m = ""
        if type(a2) == "string" then m = a2
        else
          local key = type(a1) == "number" and tonumber(a1) or nil
          if key and _G and type(_G[key]) == "string" then m = _G[key] elseif type(a1) == "string" then m = a1 end
        end
        m = tostring(m):lower()
        if m:find("range", 1, true) or m:find("facing", 1, true) or m:find("front", 1, true) or m:find("behind", 1, true) or m:find("too far", 1, true) then
          for _, row in ipairs(W.rows) do
            if row.live and row.ends and row.ends - now < 0.8 then
              row.ends = math.min(row.ends + 0.5, now + (row.swing or 2.5))
            end
          end
        end
      end
    elseif event == "PLAYER_LEAVE_COMBAT" then
      W.attacking = false
      applyStyle()
      if W.update then pcall(W.update) end
    elseif event == "PLAYER_STARTED_MOVING" then
      if W.shotClass then
        H.moving = true
        if W.playerClass == "HUNTER" and H.feign then H.feign = false; hunterFeignDeath(now) end
      end
    elseif event == "PLAYER_STOPPED_MOVING" then
      H.moving = false
    elseif event == "START_AUTOREPEAT_SPELL" then
      if W.shotClass then
        H.isShooting = true
        if W.update then pcall(W.update) end
      end
    elseif event == "STOP_AUTOREPEAT_SPELL" then
      if W.shotClass then
        H.isShooting = false
        if W.update then pcall(W.update) end
      end
    elseif event == "PLAYER_ENTERING_WORLD" then
      -- A loading screen can swallow STOP_AUTOREPEAT_SPELL, so ask the client again (ShotWindow does the same).
      if W.shotClass then
        if C_Spell and type(C_Spell.IsAutoRepeatSpell) == "function" then
          local ok, v = pcall(C_Spell.IsAutoRepeatSpell, W.playerClass == "HUNTER" and 75 or 5019)
          if ok then
            v = plain(v)
            if type(v) == "boolean" then H.isShooting = v end
          end
        end
        if W.update then pcall(W.update) end
      end
    elseif event == "PLAYER_TARGET_CHANGED" then
      W.queued, W.sentTarget = nil, nil
      cancelQueueCheck()
      local off = W.rows[2]
      if off and off.live and d.swingOffPartial ~= false then
        local span = off.swing or 1
        if off.ends - now > span * 0.55 then off.ends = now + span * 0.55 end
      end
      applyStyle()
      if W.update then pcall(W.update) end
    elseif event == "UNIT_AURA" then
      -- Buff-driven helper bars wake the swing frame when its update loop is idle (for example Shield Block out of combat).
      if (hShield or hSlice) and not f:GetScript("OnUpdate") then
        if W.update then pcall(W.update) end
      end
    elseif event == "UNIT_SPELLCAST_SENT" then
      W.sentTarget = a2
      local q = queueKindFor(a4)
      if q then W.queued = q; applyStyle() end
      if W.playerClass == "HUNTER" and SHOOT_IDS[a4] then H.isShooting = true end
    elseif event == "UNIT_SPELLCAST_START" then
      if a1 == "player" then
        if W.shotClass then hunterCastStarted(a3, nil, now) end
        if W.playerClass == "SHAMAN" then weaveBegin(a3, now) end
      end
    elseif event == "UNIT_SPELLCAST_STOP" then
      if a1 == "player" then
        if H.casting then H.casting = false end
        if W.playerClass == "SHAMAN" then weaveEnd(a3) end
      end
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
      if a1 == "player" then
        local id = a3
        if H.casting then H.casting = false end
        local q = queueKindFor(id)
        if q and W.queued == q then W.queued = nil; applyStyle() end
        if W.shotClass then hunterCastSucceeded(id, now) end
        if W.playerClass == "SHAMAN" then weaveEnd(id) end
      end
    elseif event == "UNIT_SPELLCAST_FAILED" or event == "UNIT_SPELLCAST_INTERRUPTED" then
      if a1 == "player" then
        local id = a3
        if H.casting then H.casting = false end
        local q = queueKindFor(id)
        if q and W.queued == q then W.queued = nil; applyStyle() end
        if W.shotClass then hunterCastStopped(id) end
        if W.playerClass == "SHAMAN" then weaveEnd(id) end
      end
    elseif event == "UNIT_SPELLCAST_FAILED_QUIET" then
      if a1 == "player" then
        local id = a3
        local q = queueKindFor(id)
        if q then startQueueCheck(id, q) end
        if W.shotClass then hunterFailedQuiet(id, now) end
        if W.playerClass == "SHAMAN" then weaveEnd(id) end
      end
    end
  end)

  -- Marker x from the bar's left edge for a time before the swing ends.
  -- Fill-from-empty bars fill toward the right end; non-fill bars drain toward the left end.
  local function markerX(fillEmpty, seconds, span)
    if fillEmpty then return W.bw * (1 - seconds / span) end
    return W.bw * (seconds / span)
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
    local fillEmpty = d.swingFillEmpty ~= false
    if d.swingSlamBar ~= false and use then
      local delay = clamp(d.swingSlamDelayMs, 20, 500, 100) / 1000
      local c = getColor("swingColorSlam")
      row.slamBar:SetColorTexture(c[1], c[2], c[3], c[4] or 1)
      row.slamBar:ClearAllPoints()
      if fillEmpty then
        row.slamBar:SetPoint("RIGHT", row.bar, "RIGHT", 0, 0)
      else
        row.slamBar:SetPoint("LEFT", row.bar, "LEFT", 0, 0)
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
      row.slamGCD:ClearAllPoints()
      row.slamGCD:SetPoint("CENTER", row.bar, "LEFT", markerX(fillEmpty, 1.5, span), 0)
      row.slamGCD:Show()
    else
      row.slamGCD:Hide()
    end
  end

  local function updatePaladinMarkers(row, left, span)
    local d = db()
    if not d or row ~= W.rows[1] or W.playerClass ~= "PALADIN" or type(span) ~= "number" or span <= 0 then
      if row.palaTwist then row.palaTwist:Hide() end
      if row.palaGCD then row.palaGCD:Hide() end
      return
    end
    local fillEmpty = d.swingFillEmpty ~= false
    local off = clamp(d.swingPalaOffset, 0, 30, 6)
    local function place(tex, on, sec, colorKey)
      if not on or span <= sec then tex:Hide(); return end
      local c = getColor(colorKey)
      tex:SetColorTexture(c[1], c[2], c[3], c[4] or 1)
      tex:SetSize(2, W.bh + off * 2)
      tex:ClearAllPoints()
      tex:SetPoint("CENTER", row.bar, "LEFT", markerX(fillEmpty, sec, span), 0)
      tex:Show()
    end
    place(row.palaTwist, d.swingPalaTwist == true, 0.4, "swingColorPalaTwist")
    place(row.palaGCD, d.swingPalaGCD == true, 1.5, "swingColorPalaGCD")
  end

  local function clearRow(row)
    row.live, row.ends, row.swing = nil, nil, nil
    row.bar:SetMinMaxValues(0, 1)
    row.bar:SetValue(0)
    row.text:SetText("")
    row.spark:Hide()
    if row.slamBar then row.slamBar:Hide() end
    if row.slamGCD then row.slamGCD:Hide() end
    if row.palaTwist then row.palaTwist:Hide() end
    if row.palaGCD then row.palaGCD:Hide() end
    if row.offSpark then row.offSpark:Hide() end
    if row.hzone then row.hzone:Hide() end
    if row.hzoneLine then row.hzoneLine:Hide() end
    if row.weaveMark then row.weaveMark:Hide() end
    if row.weaveSpark then row.weaveSpark:Hide() end
    if row.wfBar then row.wfBar:Hide() end
    if row.etBar then row.etBar:Hide() end
  end

  -- 2 s energy tick (Rogue, Druid cat; not on Forever): the tick restarts at each +20 energy gain (SuperSwingTimer).
  local EN = { prev = nil, anchor = nil }
  local SHIELD_NAMES, SLICE_NAMES, WF_NAMES = { "Shield Block" }, { "Slice and Dice" }, { "Windfury Weapon", "Windfury" }
  local function energyTickIn(energy, now)
    local prev = EN.prev
    EN.prev = energy
    if type(prev) == "number" and (energy - prev == 20 or energy - prev == 40) then EN.anchor = now end
    if type(EN.anchor) ~= "number" then return nil end
    local expected = EN.anchor + 2
    if now > expected + 0.3 then
      local ok, mx = pcall(UnitPowerMax, "player")
      mx = ok and plain(mx) or nil
      if type(mx) == "number" and energy >= mx then
        EN.anchor = expected
        expected = EN.anchor + 2
      else
        EN.anchor = nil
        return nil
      end
    end
    local t = expected - now
    if t < 0 then t = 0 end
    return t
  end

  -- Shaman weave markers on the main-hand bar: safe-cast marker, cast spark and the Windfury ICD bar.
  local function weaveTick(now)
    local row = W.rows[1]
    local d = db()
    if not row or not d then return end
    local mark, spark, wf = row.weaveMark, row.weaveSpark, row.wfBar
    local live = row.live and row.swing and row.ends and row.swing > 0
    local fillEmpty = d.swingFillEmpty ~= false
    local bw, bh = row.bw or W.bw, row.bh or W.bh
    local lat = hunterLatency()
    if live and d.swingWeave ~= false and WV.lastId then
      local ct = WV.casting and (WV.endAt - WV.startAt) or weaveCastTime(WV.lastId)
      local total = ct and (ct + lat) or nil
      if total and total < row.swing then
        local info = WEAVE_IDS[WV.lastId] or { r = 0.45, g = 0.75, b = 1 }
        mark:SetColorTexture(info.r, info.g, info.b, 0.9)
        mark:SetSize(2, bh + 8)
        mark:ClearAllPoints()
        mark:SetPoint("CENTER", row.bar, "LEFT", markerX(fillEmpty, total, row.swing), 0)
        mark:Show()
      else
        mark:Hide()
      end
    else
      mark:Hide()
    end
    if live and d.swingWeave ~= false and WV.casting and WV.endAt > WV.startAt then
      local span, ends = row.swing, row.ends
      local progress = (now - WV.startAt) / (WV.endAt - WV.startAt)
      if progress < 0 then progress = 0 elseif progress > 1 then progress = 1 end
      local remain = WV.endAt - now
      if remain < 0 then remain = 0 end
      -- The cast clips the next swing when it lands past it (latency included): the spark turns red.
      local clipped = (now + lat + remain) > (ends + 0.02)
      local aStart, aDur = WV.anchorStart, WV.anchorDur
      if type(aStart) ~= "number" or type(aDur) ~= "number" or aDur <= 0 then aStart, aDur = ends - span, span end
      local startFrac = (WV.startAt - aStart) / aDur
      local impactFrac = (WV.endAt + lat - aStart) / aDur
      local frac = startFrac + (impactFrac - startFrac) * progress
      if frac < 0 then frac = 0 elseif frac > 1 then frac = 1 end
      if clipped then spark:SetVertexColor(1, 0.15, 0.15, 0.95) else spark:SetVertexColor(0, 0.44, 0.87, 0.95) end
      spark:SetSize(16, bh)
      spark:ClearAllPoints()
      spark:SetPoint("CENTER", row.bar, "LEFT", frac * bw, 0)
      spark:Show()
    else
      spark:Hide()
    end
    -- Windfury ICD: 3 s internal cooldown counted from the last main-hand swing: red, orange (>0.5 s), green (ready).
    local wfOn = live and d.swingWindfury ~= false and auraLeft and auraLeft(WF_NAMES) ~= nil
    local rem = wfOn and (3.0 - (now - (W.lastMHAt or 0))) or nil
    if rem and rem > 0 and rem <= 3.0 then
      if rem > 2.0 then wf:SetColorTexture(1, 0, 0, 0.85)
      elseif rem > 0.5 then wf:SetColorTexture(1, 0.65, 0, 0.85)
      else wf:SetColorTexture(0, 1, 0, 0.85) end
      wf:ClearAllPoints()
      wf:SetPoint("BOTTOMRIGHT", row.bar, "BOTTOMRIGHT", 0, 0)
      wf:SetSize(3, math.max(1, bh * rem / 3.0))
      wf:Show()
    else
      wf:Hide()
    end
  end

  -- Buff-driven helper bars (Shield Block, Slice & Dice): true while one should show, also when no swing row is live.
  local function helperBuffActive(d)
    if not d or not auraLeft then return false end
    if hShield and d.swingShieldBlock ~= false then
      local rem = auraLeft(SHIELD_NAMES)
      if type(rem) == "number" and rem > 0 then return true end
    end
    if hSlice and d.swingSliceDice ~= false then
      local rem = auraLeft(SLICE_NAMES)
      if type(rem) == "number" and rem > 0 then return true end
    end
    return false
  end

  -- Class helper bars under the swing rows (SuperSwingTimer): Shield Block, Slice & Dice, Hunter cast clip
  -- bar and the energy tick bar. Returns true while any helper bar is shown (keeps the tick loop alive).
  local function updateHelpers(now, elapsed)
    local d = db()
    if not d then return false end
    for _, o in ipairs(helpers) do o.want = false end
    if not f:IsShown() then
      for _, o in ipairs(helpers) do o.bar:Hide() end
      return false
    end
    if hShield then
      local rem, dur
      if auraLeft then rem, dur = auraLeft(SHIELD_NAMES) end
      if d.swingShieldBlock ~= false and rem and dur and dur > 0 then
        local c = getColor("swingColorShieldBlock")
        hShield.bar:SetMinMaxValues(0, dur)
        hShield.bar:SetValue(math.min(rem, dur))
        hShield.bar:SetStatusBarColor(c[1], c[2], c[3], c[4] or 1)
        hShield.want = true
      end
    end
    if hSlice then
      local rem, dur
      if auraLeft then rem, dur = auraLeft(SLICE_NAMES) end
      if d.swingSliceDice ~= false and rem and dur and dur > 0 then
        local c = getColor("swingColorSlice")
        hSlice.bar:SetMinMaxValues(0, dur)
        hSlice.bar:SetValue(math.min(rem, dur))
        hSlice.bar:SetStatusBarColor(c[1], c[2], c[3], c[4] or 1)
        if rem <= 4 then hSlice.bar:SetAlpha(0.55 + 0.45 * math.abs(math.sin(now * 6))) else hSlice.bar:SetAlpha(1) end
        hSlice.want = true
      end
    end
    if hasEnergyTick then
      local okType = true
      if W.playerClass == "DRUID" then
        local ok, pt = pcall(UnitPowerType, "player")
        okType = ok and plain(pt) == 3
      end
      local row = W.rows[1]
      local et = row.etBar
      local en
      if d.swingEnergyTick ~= false and okType and type(UnitPower) == "function" then
        local ok
        ok, en = pcall(UnitPower, "player")
        en = ok and plain(en) or nil
      end
      local mx
      if type(en) == "number" and type(UnitPowerMax) == "function" then
        local ok
        ok, mx = pcall(UnitPowerMax, "player")
        mx = ok and plain(mx) or nil
      end
      if type(en) == "number" and en < (tonumber(mx) or math.huge) then
        local tin = energyTickIn(en, now)
        if tin then
          local c = getColor("swingColorEnergyTick")
          local bh = row.bh or W.bh
          local frac = tin / 2
          if frac > 1 then frac = 1 elseif frac < 0 then frac = 0 end
          et:SetColorTexture(c[1], c[2], c[3], c[4] or 1)
          et:ClearAllPoints()
          et:SetPoint("BOTTOMRIGHT", row.bar, "BOTTOMLEFT", -3, 0)
          et:SetSize(3, math.max(1, bh * frac))
          et:Show()
        else
          et:Hide()
        end
      else
        et:Hide()
      end
    end
    if hCast then
      if d.swingHunterCast ~= false and type(UnitCastingInfo) == "function" then
        local ok, name, _, _, sMs, eMs, _, _, _, sid = pcall(UnitCastingInfo, "player")
        local n = ok and type(name) == "string" and plain(name) or nil
        sMs, eMs, sid = plain(sMs), plain(eMs), plain(sid)
        local isCast, isMulti = false, false
        if n then
          if type(sid) == "number" then
            isCast = (STEADY_IDS[sid] or AIMED_IDS[sid] or MULTI_IDS[sid]) and true or false
            isMulti = MULTI_IDS[sid] == true
          else
            local ln = n:lower()
            isCast = ln == "steady shot" or ln == "aimed shot" or ln == "multi-shot"
            isMulti = ln == "multi-shot"
          end
        end
        if isCast and type(sMs) == "number" and type(eMs) == "number" and eMs > sMs then
          local a, b = sMs, eMs
          if b > 1e6 then a, b = a / 1000, b / 1000 end
          local dur = math.max(b - a, 0.01)
          local remain = math.max(b - now, 0)
          local base = getColor("swingColorClipBase")
          local r, g, bl, al = base[1], base[2], base[3], base[4] or 1
          if hunterSpeed() and H.isShooting and H.shotTimer > 0 then
            -- Steady Shot and Aimed Shot have a 0.5 s grace; Multi-Shot has none (SuperSwingTimer's clip verdict).
            local safety = math.max(hunterLatency(), 0.03)
            local grace = isMulti and 0 or 0.5
            if remain <= math.max(H.shotTimer + grace - safety, 0) then r, g, bl = 0.2, 0.78, 0.25
            else r, g, bl = 1, 0, 0 end
          end
          hCast.bar:SetMinMaxValues(0, dur)
          hCast.bar:SetValue(math.min(dur, math.max(0, dur - remain)))
          hCast.bar:SetStatusBarColor(r, g, bl, al)
          hCast.want = true
        end
      end
    end
    if W.playerClass == "SHAMAN" then weaveTick(now) end
    local y = -2
    for _, o in ipairs(helpers) do
      local b = o.bar
      if o.want then
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 0, y)
        b:SetPoint("TOPRIGHT", f, "BOTTOMRIGHT", 0, y)
        b:SetHeight(o.h)
        b:Show()
        y = y - o.h - 2
      else
        b:Hide()
      end
    end
    return y < -2
  end

  local function tickPlayer(_, elapsed)
    local d = db()
    local fillEmpty = not d or d.swingFillEmpty ~= false
    local now = GetTime()
    local any = updateHelpers(now, elapsed)
    if W.shotClass then hunterTick(elapsed or 0, now) end
    local offRow = W.rows[2]
    if offRow and offRow.live and not W.attacking and (not d or d.swingOffPartial ~= false) then
      local span = offRow.swing or 1
      local left = offRow.ends - now
      if left < span * 0.55 then
        offRow.ends = now + span * 0.55
      end
    end
    local preview = (hud.edit and hud.edit.on) or hud.menuShown
    for _, row in ipairs(W.rows) do
      if row.hunter then
        if row.bar:IsShown() and not preview then
          any = true
          hunterDraw(row, false, now)
        end
      elseif row.live then
        any = true
        local left = row.ends - now
        if left < 0 then left = 0 end
        local span = row.swing or 1
        local ratio = left / span
        if ratio < 0 then ratio = 0 elseif ratio > 1 then ratio = 1 end
        local v = fillEmpty and (1 - ratio) or ratio
        row.bar:SetValue(v)
        row.text:SetText(left > 0 and string.format("%.1f", left) or "")
        placeSpark(row, v)
        updateSlamMarkers(row, left, span)
        updatePaladinMarkers(row, left, span)
        if row == W.rows[1] and d and d.swingCombined == true then
          if offRow and offRow.live then
            local oleft = offRow.ends - now
            if oleft < 0 then oleft = 0 end
            local ospan = offRow.swing or 1
            local oratio = oleft / ospan
            if oratio < 0 then oratio = 0 elseif oratio > 1 then oratio = 1 end
            local ov = fillEmpty and (1 - oratio) or oratio
            if ov > 0.005 and ov < 0.995 then
              row.offSpark:ClearAllPoints()
              row.offSpark:SetPoint("CENTER", row.bar, "LEFT", ov * W.bw, 0)
              row.offSpark:Show()
            else
              row.offSpark:Hide()
            end
          else
            row.offSpark:Hide()
          end
        end
        if left <= 0 then
          row.live = nil
          row.bar:SetValue(0)
          row.text:SetText("")
          row.spark:Hide()
          if row.slamBar then row.slamBar:Hide() end
          if row.slamGCD then row.slamGCD:Hide() end
          if row.palaTwist then row.palaTwist:Hide() end
          if row.palaGCD then row.palaGCD:Hide() end
        end
      end
    end
    if not any then
      f:SetScript("OnUpdate", nil)
      -- Helper-only display (Shield Block or Slice & Dice out of combat): drop the empty container when it ends.
      if not preview then
        local rowShown = false
        for _, row in ipairs(W.rows) do if row.bar:IsShown() then rowShown = true; break end end
        if not rowShown then f:Hide() end
      end
    end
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
    local v = fillEmpty and (1 - ratio) or ratio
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
        local ov = fillEmpty and (1 - oratio) or oratio
        W.toff.bar:SetValue(ov)
        W.toff.text:SetText(string.format("%.1f", oleft > 0 and oleft or 0))
        placeSpark(W.toff, ov)
      end
    end
  end

  local function layoutRows(parent, rows, shown)
    local y, n, maxW = 0, 0, 0
    for _, row in ipairs(rows) do
      local b = row.bar
      if shown[row] then
        local bw, bh, gp = row.bw or W.bw, row.bh or W.bh, row.gap or W.gap
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, -y)
        b:SetSize(bw, bh)
        b:Show()
        y = y + bh + gp
        if bw > maxW then maxW = bw end
        n = n + 1
      else
        b:Hide()
        row.spark:Hide()
      end
    end
    if n == 0 then return false end
    parent:SetSize(math.max(1, maxW), math.max(1, y - (W.gap or 0)))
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
    local hasOff = W.rows[2] and W.rows[2].speed ~= nil
    local combined = d.swingCombined == true and hasOff and master and W.onKind(W.order[2])
    for _, row in ipairs(W.rows) do
      local on = master and W.onKind(row.kind)
      if row.kind == W.order[2] and combined then on = false end
      if not on then clearRow(row) end
      local playShow
      if row.hunter then
        -- On a shot class (Hunter, wand users) the ranged row is the shot bar. It plays while the shot cycle is live.
        playShow = on and row.speed ~= nil and (combat or W.attacking or H.isShooting or H.casting)
      else
        playShow = on and (row.live ~= nil or (combat and row.speed ~= nil))
      end
      local show = on and (preview or playShow)
      shown[row] = show
      if show then
        if preview then
          if row.hunter then
            hunterDraw(row, true, GetTime())
          else
            local v = (d.swingFillEmpty ~= false) and 0.35 or 0.65
            row.bar:SetValue(v)
            row.text:SetText("1.2")
            placeSpark(row, v)
            updateSlamMarkers(row, 1.2, 2.5)
            updatePaladinMarkers(row, 1.2, 2.5)
          end
        elseif row.hunter then
          -- Drawn each frame by tickPlayer.
        elseif not row.live then
          row.bar:SetValue(0)
          row.text:SetText("")
          row.spark:Hide()
          if row.slamBar then row.slamBar:Hide() end
          if row.slamGCD then row.slamGCD:Hide() end
          if row.palaTwist then row.palaTwist:Hide() end
          if row.palaGCD then row.palaGCD:Hide() end
        end
      elseif row.hzone then
        row.hzone:Hide()
        if row.hzoneLine then row.hzoneLine:Hide() end
      end
    end
    if combined and preview and W.rows[1].offSpark then
      local ov = (d.swingFillEmpty ~= false) and 0.4 or 0.6
      W.rows[1].offSpark:ClearAllPoints()
      W.rows[1].offSpark:SetPoint("CENTER", W.rows[1].bar, "LEFT", ov * (W.rows[1].bw or W.bw), 0)
      W.rows[1].offSpark:Show()
    elseif W.rows[1].offSpark and not (combined and W.rows[1].live) then
      W.rows[1].offSpark:Hide()
    end
    if layoutRows(f, W.rows, shown) then
      f:Show()
    elseif (not preview) and helperBuffActive(d) then
      -- Buff-driven helper bar with no swing row: keep the empty container up so the helper strip can show.
      f:SetSize(math.max(1, W.bw), 1)
      f:Show()
    else
      f:Hide()
    end
    if preview then
      f:SetScript("OnUpdate", nil)
      for _, o in ipairs(helpers) do o.bar:Hide() end
    elseif f:IsShown() and not f:GetScript("OnUpdate") then
      -- Helper bars (SuperSwingTimer) keep the update loop alive with the shot bar.
      f:SetScript("OnUpdate", tickPlayer)
    end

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
    local d = db()
    local now = GetTime()
    local keep = {}
    for _, row in ipairs(W.rows) do
      if row.live and row.swing and row.swing > 0 then
        local left = row.ends - now
        if left < 0 then left = 0 end
        keep[row.kind] = left / row.swing
      end
    end
    local function put(kind, v)
      if type(v) == "number" and v > 0 and v == v and v < math.huge then
        local row = W.byKind[kind]
        if row then
          local old = row.speed
          row.speed = v
          if row.hunter and old and old > 0 and old ~= v and not H.ready then
            local bonus = H.feignReset and 0.15 or 0
            H.shotTimer = H.shotTimer * ((v + bonus) / (old + bonus))
          end
          if not restart and row.live and old and old ~= v and d and d.swingAdvancedScaling ~= false and keep[kind] then
            row.swing = v
            if row.ends then row.ends = now + v * keep[kind] end
          end
        end
      end
    end
    put(W.order[1], mh); put(W.order[2], oh); put(W.order[3], ranged)
    W.hasOff = type(oh) == "number" and oh > 0
    W.hasTwo = false
    if not W.hasOff and GetInventoryItemID and C_Item and C_Item.GetItemInventoryType and Enum and Enum.InventoryType then
      local id = GetInventoryItemID("player", 16)
      if id then
        local ok2, it = pcall(C_Item.GetItemInventoryType, 16)
        if ok2 and it == Enum.InventoryType.Index2HweaponType then W.hasTwo = true end
      end
    end
    if restart then
      for _, row in ipairs(W.rows) do
        if row.live and row.speed and not row.hunter and not (hud.edit and hud.edit.on) and not hud.menuShown then startRow(row, row.speed) end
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
    local now = GetTime()
    if row.hunter then
      -- Shot bar (Auto Shot or wand Shoot): PLAYER_SWING ranged is the shot; its duration is the swing cycle.
      W.attacking = true
      H.nativeRanged = true
      hunterAutoShotFired(now, d)
      if W.update then W.update() end
      return
    end
    if row == W.rows[1] then
      W.lastMHAt = now
      if W.shotClass and H.nativeRanged then
        -- Forever: a melee swing restarts the ranged shot countdown as well (WeaponSwingTimer's Forever model).
        H.lastShot = now
        local s = hunterSpeed()
        if s then H.shotTimer, H.ready = s + H.shoot, false end
      end
    end
    W.attacking = true
    if row == W.rows[1] and W.queued then W.queued = nil; applyStyle() end
    if row.speed == nil then row.speed = d end
    startRow(row, d)
    if W.update then W.update() end
  end
  W.dead = function()
    for _, row in ipairs(W.rows) do if row.live then clearRow(row) end end
    W.tMainElapsed, W.tOffElapsed = 0, 0
    W.queued, W.sentTarget = nil, nil
    cancelQueueCheck()
    H.lastShot, H.ready, H.casting, H.isShooting, H.feign, H.feignReset = 0, true, false, false, false, false
    H.gcd, H.gcdAt, H.lateAt, H.shotTimer, H.moving = 0, 0, nil, H.windup, false
    WV.casting, WV.id, WV.anchorStart, WV.anchorDur = false, nil, nil, nil
    W.lastMHAt, EN.prev, EN.anchor = nil, nil, nil
    applyStyle()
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
