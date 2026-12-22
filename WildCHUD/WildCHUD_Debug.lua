-- WildCHUD: vitals for a bug report.
-- (c) 2026 LimJahey1337, all rights reserved (see NOTICE.txt).
-- Copied from Druid HUD 2.4.6's DruidHUD_Debug.lua (2026-10-20 [C]); the dated notes are Druid HUD's.
--
-- 2.4.0 (2026-10-09 [A]), his ask: a debug command that gives the vitals when a player has a complex error, and
-- one that still runs when the add-on itself is broken. So this file stands apart from WildCHUD.lua: it loads
-- FIRST (the TOC lists it first), owns its own command, and only reads what the main file left behind, every read
-- guarded. If WildCHUD.lua stops partway through loading, /wchuddebug still opens and says so.
--
--   /wchuddebug (or /wchuddebug, or /chud debug while the main file runs)
--
-- It keeps the last few Lua errors that name WildCHUD, in memory only (never saved), by chaining onto the game's
-- error handler and passing every error on unchanged, so BugSack and the default error frame see them as before.
-- A full client freeze stops all add-on code, this one included; nothing inside the game can report that.

local ADDON = ...
local D = {}
WildCHUD_Debug = D
D.errors = {}

-- the last five errors that come from WildCHUD's files
do
  local prev = geterrorhandler and geterrorhandler()
  if prev and seterrorhandler then
    seterrorhandler(function(msg, ...)
      local ok = pcall(function()
        local m = tostring(msg)
        if m:find("WildCHUD", 1, true) then
          table.insert(D.errors, 1, (date and date("%H:%M:%S") or "") .. " " .. m:sub(1, 300))
          D.errors[6] = nil
        end
      end)
      return prev(msg, ...)
    end)
  end
end

local function plainv(v)
  if issecretvalue and issecretvalue(v) then return "secret" end
  return v
end

function D.report()
  local out = {}
  local function add(k, f)
    local ok, v = pcall(f)
    if not ok then v = "error: " .. tostring(v) end
    out[#out + 1] = k .. ": " .. tostring(v)
  end
  local db, hud = WildCHUDDB, WildCHUDFrame
  if db then db = db[select(2, UnitClass("player"))] end
  local facts
  if hud and hud.debugFacts then pcall(function() facts = hud.debugFacts() end) end
  local function onoff(v) return v == false and "off" or "on" end
  add("WildCHUD", function()
    local meta = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
    return tostring(meta(ADDON, "Version"))
  end)
  add("main file", function()
    if not hud then return "NOT LOADED (the HUD frame was never made)" end
    if not facts then return "loaded only in part (it stopped before its last section)" end
    return "loaded, " .. tostring(facts.version)
  end)
  add("client", function() local v, b, d, t = GetBuildInfo(); return ("%s (%s, %s) toc %s, %s"):format(v, b, d, t, GetLocale()) end)
  add("player", function()
    local _, class = UnitClass("player"); local _, race = UnitRace("player")
    return ("%s %s, level %s"):format(tostring(race), tostring(class), tostring(UnitLevel("player")))
  end)
  -- Shaman HUD 0.1.0 and 0.1.3: a class's own pieces, each only when its class file switches it on (hud.classFile)
  local cf = hud and rawget(hud, "classFile")
  if cf and cf.forms then   -- WildCHUD 0.1.0: the druid's display follows the form (Druid HUD's line)
    add("form", function() return ("%s, display %s"):format(tostring(plainv(GetShapeshiftFormID())), tostring(hud and hud.modeKey)) end)
  else
  add("spec", function() return ("display %s (menu %s), stance %s"):format(tostring(hud and hud.modeKey),
    tostring(db and db.spec), tostring(plainv(GetShapeshiftFormID()))) end)
  end
  if cf and cf.totems then
    -- what the game lets add-ons read of each totem slot (Earth, Fire, Water, Air)
    add("totems", function()
      local secretv = issecretvalue or function() return false end
      local t = {}
      for _, sl in ipairs({ 2, 1, 3, 4 }) do
        local sec
        pcall(function() sec = C_Secrets.ShouldTotemSlotBeSecret(sl) end)
        local ok, have = pcall(GetTotemInfo, sl)
        local state = (not ok and "unreadable") or (secretv(have) and "secret") or (have and "down") or "none"
        if sec ~= nil and not secretv(sec) and sec then state = state .. " (slot secret)" end
        t[#t + 1] = ({ "fire", "earth", "water", "air" })[sl] .. " " .. state
      end
      return table.concat(t, ", ")
    end)
  end
  if cf and cf.imbue then
    add("imbue", function()   -- the soonest on either weapon
      if not (hud and hud.readImbue) then return "unknown (main file)" end
      local left = hud.readImbue()
      return left == nil and "can't be read" or left == false and "none" or ("%d min left"):format(math.floor(left / 60))
    end)
  end
  if cf and cf.clearcasting then
    -- tracking, and what the cost read sees now (each probe's mana cost)
    add("clearcasting", function()
      if not (hud and hud.cc and db) then return "unknown (main file)" end
      local c = {}
      for _, n in ipairs(hud.cc.PROBES) do
        local v = hud.cc.costOf(n)
        c[#c + 1] = n .. " " .. tostring(v)
      end
      local by = hud.cc.byCost()
      return ("tracking %s, theme %s, talent %s, seen %s, by cost %s (%s), brackets %s"):format(onoff(db.overlay),
        tostring(db.theme), tostring(hud.talents and hud.talents[cf.CC_TALENT] or 0), tostring(db.ccSeen or false),
        by == nil and "nothing to go on" or tostring(by), table.concat(c, ", "), tostring(hud.cc.shown))
    end)
  end
  add("state", function()
    return ("combat %s, edit %s, test %s, shown %s, alpha %s"):format(tostring(InCombatLockdown()),
      tostring(hud and hud.edit and hud.edit.on), tostring(hud and hud.testing or false), tostring(db and db.shown),
      tostring(hud and hud:GetAlpha()))
  end)
  add("look", function()
    if not db then return "no saved settings yet" end
    -- 2026-11-26: each row's own spacing (unset: it follows gap)
    return ("theme %s, scale %s, gap %s (top %s, utility %s, bottom %s)"):format(tostring(db.theme), tostring(db.scale),
      tostring(db.gap), tostring(db.gapTop), tostring(db.gapUtil), tostring(db.gapBottom))
  end)
  add("settings", function()
    if not db then return "no saved settings yet" end
    local hidden = {}
    for f, v in pairs(db.formShown or {}) do if v == false then hidden[#hidden + 1] = f end end
    table.sort(hidden)
    local util = {}   -- 0.3.0: the specs showing the utility row (off by default; shown is a saved false)
    for f, v in pairs(db.pieceHidden or {}) do if type(v) == "table" and v.util == false then util[#util + 1] = f end end
    table.sort(util)
    return ("always %s, locked %s, mirrors %s, hidden in %s, utility row in %s"):format(
      onoff(db.showAlways), tostring(db.locked), onoff(db.mirrors), #hidden > 0 and table.concat(hidden, " ") or "none",
      #util > 0 and table.concat(util, " ") or "none")
  end)
  add("mirrors", function()
    local M = hud and hud.mir
    if not M then return "unknown (main file)" end
    return ("%s (scanned %s, built %s, failed %s)"):format(facts and facts.mirrors or "?", tostring(M.scanned or false),
      tostring(M.built or false), tostring(M.failed or "no"))
  end)
  if hud and hud.abc and select(2, UnitClass("player")) == "MAGE" then
    add("arcane blast", function()   -- Mage HUD 0.1.6: the cost reader (count, its first stack, the cost read now)
      local A = hud.abc
      return ("by cost %s, count %s, cost %s, last %s"):format(A.live and "started" or "not started", tostring(A.n),
        tostring(A.c), tostring(A.pos))
    end)
  end
  add("detection", function() return facts and facts.detection or "unknown (main file)" end)
  add("screen", function()
    local w, h = GetPhysicalScreenSize()
    return ("%sx%s, UI scale %.3f"):format(tostring(w), tostring(h), UIParent:GetEffectiveScale())
  end)
  add("layout", function()
    if not (facts and hud.share) then return "unavailable (the main file did not finish loading)" end
    local ok, code = pcall(hud.share.export)
    return ok and code or "unavailable (settings not loaded)"
  end)
  add("add-ons", function()
    local n = (C_AddOns and C_AddOns.GetNumAddOns or GetNumAddOns)()
    local loaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
    local info = (C_AddOns and C_AddOns.GetAddOnInfo) or GetAddOnInfo
    local t = {}
    for i = 1, n do local name = info(i); if name and loaded(i) then t[#t + 1] = name end end
    table.sort(t)
    return #t .. ": " .. table.concat(t, ", ")
  end)
  out[#out + 1] = "errors: " .. (#D.errors == 0 and "none this session" or "")
  for i, e in ipairs(D.errors) do out[#out + 1] = "  " .. i .. ") " .. e end
  return table.concat(out, "\n")
end

-- A copy box of its own (the main file's share box may be the thing that broke).
function D.show()
  local f = D.frame
  if not f then
    f = CreateFrame("Frame", "WildCHUDDebugBox", UIParent, "BasicFrameTemplateWithInset")
    f:SetSize(460, 380)
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 120)
    f:SetFrameStrata("FULLSCREEN_DIALOG")
    f:EnableMouse(true)
    f:SetMovable(true); f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving); f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f.title = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    f.title:SetPoint("TOP", f, "TOP", 0, -5)
    f.title:SetText("WildCHUD vitals")
    f.hint = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    f.hint:SetPoint("TOPLEFT", f, "TOPLEFT", 16, -32)
    f.hint:SetWidth(428); f.hint:SetJustifyH("LEFT")
    f.hint:SetText("Having a problem? Copy this (Ctrl+C) and paste it with your report.")
    local well = CreateFrame("Frame", nil, f)
    well:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -52)
    well:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -14, 12)
    local bg = well:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(); bg:SetColorTexture(0, 0, 0, 0.85)
    f.box = CreateFrame("EditBox", nil, well)
    f.box:SetMultiLine(true)
    f.box:SetFontObject("ChatFontSmall")
    f.box:SetPoint("TOPLEFT", well, "TOPLEFT", 6, -4)
    f.box:SetPoint("BOTTOMRIGHT", well, "BOTTOMRIGHT", -6, 4)
    f.box:SetAutoFocus(false)
    f.box:SetScript("OnEscapePressed", function() f:Hide() end)
    f.box:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
    -- read-only: any typing puts the report back
    f.box:SetScript("OnTextChanged", function(self, user) if user then self:SetText(f.text or ""); self:HighlightText() end end)
    if UISpecialFrames then table.insert(UISpecialFrames, "WildCHUDDebugBox") end
    D.frame = f
  end
  local ok, text = pcall(D.report)
  f.text = ok and text or ("the report itself failed: " .. tostring(text))
  f.box:SetText(f.text)
  f:Show()
  f.box:SetFocus()
  f.box:HighlightText()
end

SLASH_WILDCHUDDEBUG1 = "/chuddebug"
SLASH_WILDCHUDDEBUG2 = "/wchuddebug"
SLASH_WILDCHUDDEBUG3 = "/wildchuddebug"
SlashCmdList["WILDCHUDDEBUG"] = function() D.show() end
