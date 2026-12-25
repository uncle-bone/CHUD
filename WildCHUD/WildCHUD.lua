-- WildCHUD 0.2.29. One display that follows your class and your spec.
-- WildCHUD is an edited copy of CHUD 0.1.15. Original code and art: LimJahey1337; see NOTICE.txt.
-- (c) 2026 LimJahey1337, all rights reserved (see NOTICE.txt).
-- WildCHUD's core (2026-10-23 [B]): the framework every class HUD shares, cut out of Priest HUD 0.1.1 so that one fix
-- reaches WildCHUD and every class HUD built from it. His rule, 2026-10-23 [B]: "a fix for class hud fixes its
-- respective standalone version". dev\build.py writes this file as WildCHUD (every class's file beside it, under
-- Classes\) and as each class's own HUD (that class's file inlined at the top). What a class shows lives in its file.
-- WildCHUD was built from Mage HUD 0.1.2, itself Paladin HUD 0.1.8 and Warrior HUD 0.3.19's framework (Druid HUD
-- 2.4.6 with the druid parts removed; his rule, 2026-10-20 [C]: "were just using druidhud but plugging in all of the
-- warrior identity and removing the druid part"). The framework is Druid HUD's: the bars, edit mode, the menu, share
-- codes, the mirrors and the cast timers. Dated notes below are Druid HUD's, Warrior HUD's, Paladin HUD's, Mage HUD's
-- and WildCHUD's history, kept for why the framework is the way it is.
--
-- The display is your spec: the talent tree holding most of your points, or the one the menu's Spec (/chud spec)
-- names. Before your first talent point it shows your class's leveling spec. The top row is the spec's moves and its
-- procs; the situational ones have a utility row of their own, off until you show it (the menu's Show Utility Row,
-- /chud utility on). Every spec: health and mana bars, the utility row, a bottom row of your class's buffs (each a
-- reminder when missing), the spec's own, and your best potion. A spell you lack the power for turns blue (Blizzard's
-- out-of-power look). Talents and their procs show once learned.
-- Spells are looked up by name (Forever's own names, from its game data), so ranks and revised IDs do not matter,
-- and a slot whose spell you have not learned is simply not drawn. Values the client keeps secret (Midnight rules:
-- your mana is secret on Forever, in combat and out) are handed to Blizzard widgets untouched and never compared.
--
--   /chud               the menu (open / close)
--   /chud status        status in chat
--   /chud spec auto|<spec>   which spec's display (auto: your talent points; the specs are your class's)
--   /chud unlock|lock   drag it into place, then lock
--   /chud scale 1.2     size
--   /chud theme wild|radiant|plain|smooth|forged|flat|crimson|azure|emerald|violet|amber|midnight   the look
--   /chud combo bar|circles|diamonds|squares|stars   the combo point style
--   /chud gap 10        space between the icons, -10 to 16
--   /chud opacity 10-100   the whole HUD's opacity
--   /chud overlay on|off   track Clearcasting in the HUD (Plain's icon and Omen of Clarity's timer)
--   /chud mirrors on|off   real auras in combat through Blizzard's mirrors (on), or the cast timers and
--                           remembered buffs alone (off)
--   /chud showall       every icon of every spec on screen, whether you know the spell or not, until
--                           /chud showall again (or a reload)
--   /chud test          every slot of the display in use lit for 15 seconds, for a screenshot
--   /chud debug        the add-on's vitals in a copy box, for a bug report (WildCHUD_Debug.lua;
--                           /wchuddebug runs it even when this file failed to load)
--   /chud click on|off   click-to-cast buttons in all rows; per row: click top|bottom|util on|off
--   /chud edit          edit mode straight away (again, or Done, closes it); not in combat
--   /chud bind          keybinds: hover a HUD icon and press a key to bind that spot; Delete clears, Escape closes
--   /chud swing on|off  movable swing timer bars in combat (Edit mode drags them)
--   /chud swingconfig   open /chud (swing timer settings are in the menu)
--   /chud castbar on|off  built-in cast bar on or off
--   /chud castconfig    open /chud (cast bar settings are in the menu)
--   /chud stance on|off  movable stance / aura bar: stances, forms, auras and aspects (Edit mode drags it)

--   /chud always on|off   on: the HUD always shows; off: only in combat
--   /chud idlefade on|off|auto   fade the HUD when idle; auto (default): on while QuietHUD is on,
--                           using QuietHUD's opacity and timing
--   /chud nametags on|off   the names under the icons
--   /chud namesize 7-10  the names' size in px (default 7)
--   /chud vertical 0-100  the space between the bars and rows in % (default 100; names hide where it runs out)
--   /chud compact on|off  Compact: names off, the rows drawn in for the theme (the menu's box)
--   /chud health on|off  the health bar on top of the bars (default on)
--   /chud utility on|off   the utility row in every spec (default off)
--   /chud hide|show
--   /chud reset         back to defaults
--   (/wchud is short for /chud)

local ADDON, ns = ...
local VERSION = "0.2.36"
local _, CLASS = UnitClass("player")
local C = ns and ns.classes and ns.classes[CLASS]   -- the class's file (Classes\*.lua): what its specs show
if not C then return end
-- WildCHUD 0.2.7: stop double overlays. If another add-on also loads SpellActivationOverlay (the standalone add-on,
-- old CHUD, or a class HUD), WildCHUD's built-in copy shuts down and leaves one display.
local function addonLoaded(name)
  local api = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
  if not api or not name then return false end
  local ok, loaded = pcall(api, name)
  return ok and loaded and true or false
end
if addonLoaded("SpellActivationOverlay") then _G.WildCHUDSAOExternal = "SpellActivationOverlay"
elseif addonLoaded("CHUD") then _G.WildCHUDSAOExternal = "CHUD"
elseif addonLoaded("ClassHUD") then _G.WildCHUDSAOExternal = "ClassHUD" end
-- WildCHUD steps aside for a class whose own HUD is loaded (the TOC's OptionalDeps load those first), so no one sees
-- two HUDs
if C.standalone and addonLoaded(C.standalone) then _G.WildCHUDSAOExternal = C.standalone; return end

local defaults = { x = 0, y = -140, scale = 1.3, locked = true, shown = true, theme = "wild", gap = 6, mirrors = true, showAlways = true, nametags = true, nameSize = 7, opacity = 1, spec = "auto", overlay = true, side = true, swing = true, stance = true, comboStyle = "bar", minimap = true }   -- Druid HUD 2.4.6's, less its druid settings; 0.2.0: spec; 0.1.3: overlay (Clearcasting); personal: side (extra bar), comboStyle (combo row look)
-- WildCHUD 0.1.0 (Druid, 2026-10-23 [B]): Druid HUD's own settings for a class file that switches its pieces on: the
-- Caster HUD pick (healer, balance) in place of the spec (C.forms), the floating combo points (C.pips)
if C.forms then defaults.spec, defaults.healer, defaults.balance = nil, "auto", "auto" end
if C.pips then defaults.pips = true end
local db

local menuQuiet = false   -- the menu runs slash commands without chat replies
local function say(msg) if menuQuiet then return end DEFAULT_CHAT_FRAME:AddMessage("|cff" .. (C.COLOR or "ffffff") .. "WildCHUD:|r " .. msg) end   -- the class's color (its file)

local secret = issecretvalue or function() return false end
-- The secret test must come first: comparing a secret value with anything, nil included,
-- is itself the error.
local function plain(v) if secret(v) or v == nil then return nil end return v end
local MANA = (Enum and Enum.PowerType and Enum.PowerType.Mana) or 0
-- The class's power (its file: C.POWER, "Mana" unless it says Rage or Energy), for edit mode's preview and its box
local POWER = (Enum and Enum.PowerType and Enum.PowerType[C.POWER or "Mana"]) or ({ Mana = 0, Rage = 1, Energy = 3 })[C.POWER or "Mana"]
local MEDIA = "Interface\\AddOns\\" .. (ADDON or "WildCHUD") .. "\\media\\"

---------------------------------------------------------------------------------------------
-- Spell knowledge, by name.
---------------------------------------------------------------------------------------------
---------------------------------------------------------------------------------------------
-- Every game language (2026-11-09). The HUD names spells in English, but a German (or any other) client's
-- spellbook, auras and spell functions use its own language, so nothing matched: a deDE player had 39 spells known
-- and no icons. LOC.ID holds one Forever spell ID per English name, baked from Forever's own spell table by
-- WildCHUD\dev\gen_spell_ids.py, and the client names each ID in its own language. Names coming in from the game
-- (spellbook, auras, casts) become English; names going out (cooldowns, costs, icons) become the client's.
-- An English client skips it all.
---------------------------------------------------------------------------------------------
local LOC = { toEN = {}, toLoc = {} }
LOC.ID = (C and C.spellIDs) or {}   -- WildCHUD: the class file's own table (C.spellIDs, gen_spell_ids.py classhud)
function LOC.build()
  if LOC.built then return end
  LOC.built = true
  wipe(LOC.toEN); wipe(LOC.toLoc)
  local lang = GetLocale and GetLocale() or "enUS"
  if lang == "enUS" or lang == "enGB" or not (C_Spell and C_Spell.GetSpellName) then return end
  for en, id in pairs(LOC.ID or {}) do
    local ok, n = pcall(C_Spell.GetSpellName, id)
    n = ok and plain(n) or nil
    if type(n) == "string" and n ~= "" and n ~= en then
      LOC.toLoc[en] = n
      if LOC.toEN[n] == nil then LOC.toEN[n] = en end
    end
  end
end
-- English -> the client's name, and back. Anything unknown, secret or not a string passes through unchanged.
function LOC.loc(en) if secret(en) or type(en) ~= "string" then return en end LOC.build(); return LOC.toLoc[en] or en end
function LOC.en(n) if secret(n) or type(n) ~= "string" then return n end LOC.build(); return LOC.toEN[n] or n end

---------------------------------------------------------------------------------------------
-- Languages (2.4.10, his: "integrate a language selection like chathush did", "have it auto set to the users
-- client language"). The HUD's own text is written in English here; Locales\<code>.lua maps it to each language
-- (ns.LOCALES.de = { ["Lock"] = "Sperren", ... }), and text with no entry stays English. The menu's Language box
-- (db.lang, nil = Auto) follows the game's language by default. Spell names in the HUD's text (nametags, warnings,
-- the Add list) are the game's own when the HUD speaks the game's language. The debug window stays English: it is
-- pasted into reports. Each language is named in itself; the names are byte escapes, so this file stays ASCII.
---------------------------------------------------------------------------------------------
LOC.LOCALES = (select(2, ...) or {}).LOCALES or {}
LOC.LANGS = { { "auto", "Auto (game language)" }, { "en", "English" }, { "de", "Deutsch" },
              { "fr", "Fran\195\167ais" }, { "es", "Espa\195\177ol" },
              { "ru", "\208\160\209\131\209\129\209\129\208\186\208\184\208\185" } }
LOC.GAME = { deDE = "de", frFR = "fr", esES = "es", esMX = "es", ruRU = "ru" }
LOC.lang = "en"
LOC.texts = setmetatable({}, { __mode = "k" })   -- labels that stay on screen, set again on a language change
function LOC.game() return LOC.GAME[GetLocale and GetLocale() or ""] or "en" end
function LOC.setLang(code)
  if code == nil or code == "auto" then code = LOC.game() end
  LOC.lang = LOC.LOCALES[code] and code or "en"
end
function LOC.T(s)
  local t = type(s) == "string" and LOC.LOCALES[LOC.lang]
  return t and t[s] or s
end
function LOC.fix(obj, s) LOC.texts[obj] = s; obj:SetText(LOC.T(s)); return obj end
function LOC.retext() for obj, s in pairs(LOC.texts) do obj:SetText(LOC.T(s)) end end
function LOC.spell(en) if LOC.lang ~= "en" and LOC.lang == LOC.game() then return LOC.loc(en) end return en end
function LOC.word(en) local t = LOC.LOCALES[LOC.lang]; return t and t[en] or LOC.spell(en) end   -- the HUD's word, else the game's name
local T = LOC.T

local known = {}
local function scanSpellbook()
  wipe(known)
  LOC.built = nil   -- the client's names again with each spellbook change
  local ok = pcall(function()
    local bank = Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or "player"
    local lines = C_SpellBook.GetNumSpellBookSkillLines()
    for i = 1, lines do
      local li = C_SpellBook.GetSpellBookSkillLineInfo(i)
      if li and li.itemIndexOffset and li.numSpellBookItems then
        for j = li.itemIndexOffset + 1, li.itemIndexOffset + li.numSpellBookItems do
          local name = C_SpellBook.GetSpellBookItemName(j, bank)
          if name then known[name] = true end
        end
      end
    end
  end)
  if not ok then
    pcall(function()
      local i = 1
      while true do
        local name = GetSpellBookItemName(i, "spell")
        if not name then break end
        known[name] = true
        i = i + 1
      end
    end)
  end
  LOC.build()   -- a spell known by its own language's name is known by its English one too
  for en, n in pairs(LOC.toLoc) do if known[n] then known[en] = true end end
end

local function spellExists(name)
  if C_Spell and C_Spell.DoesSpellExist then
    local ok, r = pcall(C_Spell.DoesSpellExist, LOC.loc(name))
    if ok then return r end
  end
  return true
end

---------------------------------------------------------------------------------------------
-- What each spec shows. kind: buff (on you), debuff (yours on the target), hot (yours on
-- the target, helpful), cd (spell cooldown), active (buff on you while it lasts, the
-- spell's cooldown otherwise), debuffcd (the same three steps for a debuff on the target:
-- ready, on the target, cooling down), item (consumables, best first; ammo = the ammo slot's, Hunter HUD), usable (no
-- cooldown to show, only whether it can be used now: Execute, Ambush; quiet = never gold), stacks (a charge buff on
-- you, with its count), imbue (a temporary enchant: Rogue HUD's poison on one weapon, hand = "main" or "off"; Shaman
-- HUD's, no hand: either weapon), totem (Shaman HUD: one of your four totem slots, the totem down there and its time
-- left). active's onTarget: or yours on a friendly target (Shaman HUD). His rule from Druid HUD: a move with a cooldown
-- is one icon.
-- On a cd slot: react = glow gold while the game says the move can be used now (Overpower after a dodge, Revenge after
-- a block, dodge or parry, Victory Rush after a kill, Riposte after a parry); powerTint = blue while you lack the
-- power for it (a usable slot too); stance = red while you're out of the stance it needs (17 Battle, 18 Defensive, 19
-- Berserker; a list when more than one will do); shield = red too without a shield on. countTop = the aura's stack
-- count top left, not bottom right (Rogue HUD's Expose Armor). On any slot: off = hidden until the player shows it
-- (edit mode, a click); warn = say so under the display when it is missing out of combat; lead = a bottom-row slot
-- that goes before the shared buffs (Shaman HUD: the totems). On a usable slot: under = the target's health it needs,
-- as a fraction (Execute 0.2).
---------------------------------------------------------------------------------------------
-- The class's lists come from its file: MODES, one per spec (label, color, slots = the top row, util = the utility
-- row, long = the bottom row's own), and BUFFROW, the bottom row's buffs in every spec. Every slot table its own: a
-- slot keeps per-slot state.
local MODES = C.MODES
local BUFFROW = C.BUFFROW
---------------------------------------------------------------------------------------------
-- Frames.
---------------------------------------------------------------------------------------------
local hud = CreateFrame("Frame", "WildCHUDFrame", UIParent)
hud.hasCombo = false
for _, m in pairs(MODES) do if m.combo then hud.hasCombo = true end end
-- WildCHUD 0.2.2: copy a saved settings table from CHUD once, including every spec and Druid form.
hud.copyTable = function(t, seen)
  if type(t) ~= "table" then return t end
  seen = seen or {}
  if seen[t] then return seen[t] end
  local out = {}
  seen[t] = out
  for k, v in pairs(t) do out[hud.copyTable(k, seen)] = hud.copyTable(v, seen) end
  return out
end
hud.LOC = LOC   -- the dry run's window on the language table
-- WildCHUD 0.1.0 (Druid): what the displays are called in the menus (Druid HUD's forms, everyone else's specs), and
-- the edit window's extra height for the druid's Caster art row
hud.WORD, hud.WORDS = C.forms and "form" or "spec", C.forms and "forms" or "specs"
hud.EDIT_DY = C.wildshape and 34 or 0

-- Racials (2026-11-12 [B]). A Hunter HUD player: "Could you please add a way to add Blood furry to the hud?"; his,
-- "adding racial cooldowns to all of the huds would be privy", and on how: "for racials they should just show the race
-- of that character. for example i dont need to see blood fury on a list for a troll". So they are a group of their own
-- in edit mode's Add list, after the specs, holding only this character's race's, and a ticked one joins the bottom row
-- as any added icon does. On by default (his, 2026-11-12: "we want these on by default in all of the specs"): every
-- spec starts with them ticked, and unticking one is what gets saved (hud.added).
-- Forever's own racials, not Classic's: every racial skill line's actives with a cooldown (wago DB2 1.60.1.70888,
-- SkillLineAbility, SpellCooldowns, SpellDuration, SpellMisc). Orcs gained Shatter Curse, Trolls Rapid Regeneration,
-- Night Elves Elune's Light, Humans Will to Survive, Gnomes Eureka! (one ID per class; the name finds yours); the
-- Skyborne share Walk on Air, and each of their two races (95 High Order, 96 Windshaper) has one more. Left out:
-- Cultivation (herbalism, 15 min) and Find Treasure (no cooldown). active: its own aura on you while it lasts, then the
-- cooldown; cd: the cooldown alone (the escapes, and the ones whose buff is another spell). race: UnitRace's file name.
-- Held on hud, never as locals: the main chunk is at Lua 5.1's limit of 200.
hud.RACIALS = {
  { race = "Human", kind = "active", name = "Perception", id = 20600, icon = 136090, dur = 20 },
  { race = "Human", kind = "cd", name = "Will to Survive", short = "Survive", id = 1259718, icon = 136129 },
  { race = "Orc", kind = "active", name = "Blood Fury", short = "Blood Fury", id = 20572, icon = 135726, dur = 15 },
  { race = "Orc", kind = "active", name = "Shatter Curse", short = "Shatter", id = 1299026, icon = 136082, dur = 8 },
  { race = "Dwarf", kind = "active", name = "Stoneform", id = 20594, icon = 136225, dur = 8 },
  { race = "NightElf", kind = "active", name = "Elune's Light", short = "Elune", id = 1259799, icon = 136057, dur = 15 },
  { race = "NightElf", kind = "cd", name = "Shadowmeld", id = 20580, icon = 132089 },
  { race = "Scourge", kind = "cd", name = "Will of the Forsaken", short = "Forsaken", id = 7744, icon = 136187 },
  { race = "Scourge", kind = "cd", name = "Cannibalize", short = "Cannibal", id = 20577, icon = 132278 },
  { race = "Tauren", kind = "cd", name = "War Stomp", short = "Stomp", id = 20549, icon = 132368 },
  { race = "Gnome", kind = "active", name = "Eureka!", short = "Eureka", id = 1259813, icon = 4226119, dur = 8 },
  { race = "Gnome", kind = "active", name = "Escape Artist", short = "Escape", id = 20589, icon = 132309, dur = 3 },
  { race = "Troll", kind = "active", name = "Berserking", id = 20554, icon = 135727, dur = 15 },
  { race = "Troll", kind = "active", name = "Rapid Regeneration", short = "Regen", id = 1260270, icon = 1850550, dur = 6 },
  { race = "Skyborne", kind = "active", name = "Walk on Air", short = "Walk", id = 1259416, icon = 132845, dur = 10 },
  { race = "Skyborne", kind = "cd", name = "Read Leyline", short = "Leyline", id = 1259705, icon = 236219, raceID = 95 },
  { race = "Skyborne", kind = "cd", name = "Skysight", id = 1259686, icon = 1029587, raceID = 96 },
}
-- 2026-12-05 [B]: the priest's racial spells (PRIEST.lua's C.RACIALS, a race's own class spells), after the seventeen
for _, r in ipairs(C.RACIALS or {}) do hud.RACIALS[#hud.RACIALS + 1] = r end
-- This character's, as slot entries (the bottom row's, like any added icon): read once, since a race never changes.
-- An unreadable race keeps them all, and the Add list then shows only the learned ones (E.racialListed).
function hud.racialSetup()
  hud.racial = {}
  -- 2026-11-14 [C]: the druid too, now that Druid HUD 2.5.0 has them (his: "we want racials on all 9"). The
  -- other classes' builds keep the two lines above (a no-op there), so they stay byte for byte as packed.
  local ok, _, race, raceID = pcall(UnitRace, "player")
  if not ok then race, raceID = nil, nil end
  race, raceID = plain(race), tonumber(plain(raceID))
  C.spellIDs = C.spellIDs or {}
  C.iconFile = C.iconFile or {}
  C.FALLBACK_DURATION = C.FALLBACK_DURATION or {}
  C.SELF_ONLY = C.SELF_ONLY or {}
  for _, r in ipairs(hud.RACIALS) do
    if type(race) ~= "string" or (r.race == race and not (r.raceID and raceID and r.raceID ~= raceID)) then
      hud.racial[#hud.racial + 1] = { kind = r.kind, name = r.name, short = r.short, racial = true }
      -- every game language, the Test's picture, the timer when no tooltip says, and the buff on you whatever the
      -- cast aimed at: the class's own tables, unless it names the spell itself
      if not LOC.ID[r.name] then LOC.ID[r.name] = r.id end
      if not C.iconFile[r.name] then C.iconFile[r.name] = r.icon end
      if r.dur and not C.FALLBACK_DURATION[r.name] then C.FALLBACK_DURATION[r.name] = r.dur end
      if r.kind == "active" then C.SELF_ONLY[r.name] = true end
      if r.kind == "buff" then C.SELF_ONLY[r.name] = true end
    end
  end
end
hud.racialSetup()

hud:SetSize(360, 182)   -- 2.0.2: 10 px more so the warning line clears the buff row; 2.2.1: +14, below
hud:SetMovable(true)
hud:SetClampedToScreen(true)
hud:RegisterForDrag("LeftButton")
hud:SetScript("OnDragStart", function(self) if not db.locked and not (hud.edit and hud.edit.on) then self:StartMoving() end end)
hud:SetScript("OnDragStop", function(self)
  self:StopMovingOrSizing()
  hud.storeDragged()
end)

local bg = hud:CreateTexture(nil, "BACKGROUND")
bg:SetAllPoints()
bg:SetColorTexture(0, 0, 0, 0.35)
bg:Hide()

local modeText = hud:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
modeText:SetPoint("TOP", hud, "TOP", 0, -2)

local function makeBar(height)
  local b = CreateFrame("StatusBar", nil, hud)
  b:SetSize(300, height)
  b:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
  local back = b:CreateTexture(nil, "BACKGROUND")
  back:SetAllPoints()
  back:SetColorTexture(0, 0, 0, 0.6)
  b.back = back
  b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  b.text:SetPoint("CENTER")
  b.gain = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  b.gain:SetPoint("RIGHT", b, "RIGHT", -3, 0)
  b.gain:SetTextColor(0.6, 0.85, 1)
  return b
end

local bar = makeBar(14)
bar:SetPoint("TOP", hud, "TOP", 0, -16)

-- The mana bar under a form's energy or rage.
local manaBar = makeBar(11)
manaBar:SetPoint("TOP", bar, "BOTTOM", 0, -2)
manaBar:SetStatusBarColor(0.3, 0.55, 1)
manaBar.text:SetFontObject(_G.SystemFont_Tiny or GameFontHighlightSmall)
manaBar:Hide()

-- Health (2.4.6, the first player request on the CurseForge page, _fike: "Would love if you could add an HP bar in
-- it as well"): the top of the stack, the form's bar under it. hud.hpShift is how far it pushes everything below
-- down; off (/chud health off) it is 0 and the stack starts at the form's bar as before.
local HP_H = 11
local hpBar = makeBar(HP_H)
hpBar.text:SetFontObject(_G.SystemFont_Tiny or GameFontHighlightSmall)
hpBar:Hide()                                                -- hud.placeStack shows and anchors it
hud.hpShift, hud.rowShift, hud.stackBottom, hud.manaStep, hud.powerOn, hud.manaOn = 0, 0, 30, 13, true, true

-- Combo points (1.9.0, his pick): a row of five segments under the energy bar, above mana.
-- One StatusBar from 0 to 5 with four dividers laid over it, so a count the client hands
-- over secret still draws (a StatusBar takes secret values; comparing them is not allowed).
-- When the count is readable, the lit segments ramp yellow to red and the row glows gold,
-- faint at four and strong at five (1.9.1, his ask); when it is secret they stay one
-- orange, with no glow.
local COMBO_RAMP = { { 1, 0.85, 0.2 }, { 1, 0.68, 0.15 }, { 1, 0.52, 0.1 }, { 1, 0.36, 0.1 }, { 1, 0.2, 0.15 } }
local comboBar = makeBar(7)
comboBar:SetPoint("TOP", bar, "BOTTOM", 0, -4)
comboBar:SetMinMaxValues(0, 5)
comboBar:SetValue(0)
comboBar.dividers = {}
for i = 1, 4 do
  local t = comboBar:CreateTexture(nil, "OVERLAY", nil, 1)
  t:SetColorTexture(0, 0, 0, 1)
  t:SetWidth(3)
  t:SetPoint("TOP", comboBar, "TOPLEFT", i * 60, 0)
  t:SetPoint("BOTTOM", comboBar, "BOTTOMLEFT", i * 60, 0)
  comboBar.dividers[i] = t
end
comboBar.glow = comboBar:CreateTexture(nil, "BACKGROUND", nil, -4)
comboBar.glow:Hide()
-- The trim frames the whole bar block, energy down to mana (his call: "it can circle the
-- entire block of bars mana to energy for simplicity and cleanliness"). The outline art is
-- drawn for one thin bar, so it is nine-sliced (6 px margins, its line is 5 px) to keep the
-- line one thickness when stretched tall. anchorBlock() re-points it when mana comes or goes.
local trimLayer = CreateFrame("Frame", nil, comboBar)   -- above all three bars' frame art
trimLayer:SetAllPoints(hud)
trimLayer:SetFrameLevel((bar:GetFrameLevel() or 1) + 4)   -- 2026-12-08: was + 2; two up for the incoming heals (hud.healBuild)
comboBar.trim = trimLayer:CreateTexture(nil, "OVERLAY", nil, -6)
comboBar.trim:SetBlendMode("ADD")
comboBar.trim:Hide()
comboBar.trim2 = trimLayer:CreateTexture(nil, "OVERLAY", nil, -5)  -- a second pass: solid at five
comboBar.trim2:SetBlendMode("ADD")
comboBar.trim2:Hide()
-- The radiating aura (1.15.0, his ask: at four "a little more fanned out ... like its
-- radiating energy"): soft light fanning 20 px out from the trim line, breathing slowly,
-- fainter at four and brighter at five. media\Radiant_Aura is a ring made for nine-slicing.
local AURA_PAD, AURA_BREATH = 22, 1.8   -- px beyond the bars (line at 20 px in), s per breath
comboBar.aura = trimLayer:CreateTexture(nil, "OVERLAY", nil, -7)   -- under the trim line
comboBar.aura:SetTexture(MEDIA .. "Radiant_Aura")
comboBar.aura:SetBlendMode("ADD")
if comboBar.aura.SetTextureSliceMargins then pcall(comboBar.aura.SetTextureSliceMargins, comboBar.aura, 24, 24, 24, 24) end
comboBar.aura:Hide()
comboBar.auraLevel = 0
trimLayer:SetScript("OnUpdate", function()
  local a = comboBar.aura
  if not a:IsShown() then return end
  local base = comboBar.auraLevel >= 5 and 0.75 or 0.45
  local p = 0.5 + 0.5 * math.sin(GetTime() * 2 * math.pi / AURA_BREATH)
  a:SetVertexColor(1, 0.8, 0.35, base - 0.2 + 0.4 * p)
end)
comboBar:Hide()

-- Personal addition: combo point styles. The default is the segmented bar above.
-- Other styles draw five shapes across the same row: circles, diamonds or squares.
-- The look is saved in db.comboStyle and applies to the main combo row and the
-- floating combo points.
do
  local p = CreateFrame("Frame", "WildCHUDComboStyle", comboBar)
  p:SetAllPoints(comboBar)
  p:SetFrameLevel((comboBar:GetFrameLevel() or 1) + 1)
  p.cells = {}
  for i = 1, 5 do
    local ring = p:CreateTexture(nil, "ARTWORK")
    local fill = p:CreateTexture(nil, "OVERLAY")
    ring:SetSize(10, 10)
    fill:SetSize(6, 6)
    fill:Hide()
    for _, t in ipairs({ ring, fill }) do
      if t.SetTexelSnappingBias then pcall(t.SetTexelSnappingBias, t, 0) end
      if t.SetSnapToPixelGrid then pcall(t.SetSnapToPixelGrid, t, false) end
    end
    p.cells[i] = { ring = ring, fill = fill }
  end
  p:Hide()
  hud.comboPips = p
end
hud.COMBO_STYLES = { { "bar", "Bar" }, { "circles", "Circles" }, { "diamonds", "Diamonds" }, { "squares", "Squares" }, { "stars", "Stars" } }
hud.comboPipFiles = { circles = { "Combo_Circle", "Combo_CircleFill" }, diamonds = { "Combo_Diamond", "Combo_DiamondFill" }, squares = { "Combo_Square", "Combo_SquareFill" }, stars = { "Combo_Star", "Combo_StarFill" } }
hud.comboStyleNow = function()
  local v = db and db.comboStyle
  for _, s in ipairs(hud.COMBO_STYLES) do if s[1] == v then return v end end
  return "bar"
end
hud.comboPipSkin = function(style)
  local p = hud.comboPips
  if not p or p.style == style then return end
  p.style = style
  local f = hud.comboPipFiles[style] or hud.comboPipFiles.circles
  for _, c in ipairs(p.cells) do
    c.ring:SetTexture(MEDIA .. f[1])
    c.fill:SetTexture(MEDIA .. f[2])
  end
end
hud.layoutComboPips = function()
  local p = hud.comboPips
  if not p then return end
  local w = comboBar:GetWidth() or 300
  local size = (p.style or "circles") == "circles" and 11 or 10
  for i, c in ipairs(p.cells) do
    local x = w * (i - 0.5) / 5
    c.ring:ClearAllPoints()
    c.ring:SetPoint("CENTER", comboBar, "TOPLEFT", x, -3.5)
    c.ring:SetSize(size, size)
    c.fill:ClearAllPoints()
    c.fill:SetPoint("CENTER", comboBar, "TOPLEFT", x, -3.5)
    c.fill:SetSize(size * 0.62, size * 0.62)
  end
end
hud.showComboStyle = function(n, on)
  local p, bar = hud.comboPips, comboBar
  local style = n and hud.comboStyleNow() or "bar"
  local pip = on and style ~= "bar" and n ~= nil
  if pip then
    hud.comboPipSkin(style)
    hud.layoutComboPips()
    p:Show()
    local c = COMBO_RAMP[math.max(1, math.min(5, n))]
    for i, cell in ipairs(p.cells) do
      local lit = i <= n
      if lit then
        cell.ring:SetVertexColor(math.min(1, c[1] * 0.8 + 0.2), math.min(1, c[2] * 0.8 + 0.2), math.min(1, c[3] * 0.8 + 0.2), 1)
        cell.fill:SetVertexColor(c[1], c[2], c[3], 1); cell.fill:Show()
      else
        cell.ring:SetVertexColor(0.35, 0.35, 0.38, 0.85); cell.fill:Hide()
      end
    end
  elseif p then p:Hide() end
  local base = not pip
  local st = bar:GetStatusBarTexture()
  if st then st:SetShown(base) end
  if bar.back then bar.back:SetShown(base) end
  for _, t in ipairs(bar.dividers or {}) do t:SetShown(base) end
end

-- The proc-style highlight at five points (1.10.0, his ask: "a highlighter type gold glow
-- like what you'd see around a new spell that floated to your hotbar"). Blizzard's proc art
-- is a square flipbook made for buttons and squashes on a 300x7 bar, so this is the same
-- idea drawn for the bar's shape, and a flash when the fifth point lands. 1.14.0, his ask
-- ("can we just go with a shimmer instead of racing though?"): no streaks lapping the rim;
-- a soft glint sweeps once along the top and bottom of the trim together, eased, then rests.
local ANTS, SHIMMER_CYCLE, SHIMMER_SWEEP, ANT_PAD = 2, 3.2, 1.6, 3   -- glints, s per cycle, s moving
local antLayer = CreateFrame("Frame", nil, comboBar)
antLayer:SetPoint("TOPLEFT", -ANT_PAD, ANT_PAD)
antLayer:SetPoint("BOTTOMRIGHT", ANT_PAD, -ANT_PAD)
antLayer:SetFrameLevel((comboBar:GetFrameLevel() or 1) + 5)   -- 2026-12-08: was + 3 (hud.healBuild); still under the spark (+ 6)
antLayer.ants = {}
for i = 1, ANTS do
  local t = antLayer:CreateTexture(nil, "OVERLAY")
  t:SetTexture(MEDIA .. "Smooth_Ant")
  t:SetBlendMode("ADD")
  t:SetVertexColor(1, 0.85, 0.35, 1)
  -- They move by fractions of a pixel every frame; snapped, they would shiver.
  if t.SetSnapToPixelGrid then t:SetSnapToPixelGrid(false) end
  if t.SetTexelSnappingBias then t:SetTexelSnappingBias(0) end
  antLayer.ants[i] = t
end
antLayer.flash = antLayer:CreateTexture(nil, "OVERLAY", nil, 1)
antLayer.flash:SetTexture(MEDIA .. "Smooth_Glow")
antLayer.flash:SetBlendMode("ADD")
antLayer.flash:SetPoint("TOPLEFT", -10, 10)
antLayer.flash:SetPoint("BOTTOMRIGHT", 10, -10)
antLayer.flash:Hide()
antLayer.phase = 0

local function placeAnts(self)
  local w, h = self:GetWidth(), self:GetHeight()
  local t = self.phase * SHIMMER_CYCLE            -- seconds into this cycle
  if t >= SHIMMER_SWEEP then
    for _, a in ipairs(self.ants) do a:Hide() end
    return
  end
  local u = t / SHIMMER_SWEEP
  local e = u * u * (3 - 2 * u)                   -- eased: slow in, slow out
  local x = -45 + e * (w + 90)
  local alpha = math.sin(math.pi * u)             -- fades in and out at the ends
  for i, a in ipairs(self.ants) do
    a:ClearAllPoints()
    a:SetPoint("CENTER", self, "TOPLEFT", x, i == 1 and 0 or -h)
    a:SetSize(90, 12)
    a:SetVertexColor(1, 0.88, 0.45, 0.9 * alpha)
    a:Show()
  end
end

antLayer:SetScript("OnUpdate", function(self, elapsed)
  self.phase = (self.phase + (elapsed or 0) / SHIMMER_CYCLE) % 1
  placeAnts(self)
  if self.flashAt then
    local t = GetTime() - self.flashAt
    if t < 0.45 then
      self.flash:SetVertexColor(1, 0.9, 0.5, 1 - t / 0.45); self.flash:Show()
    else
      self.flash:Hide(); self.flashAt = nil
    end
  end
end)
antLayer:Hide()

-- The bar stack (2.4.6, his: "make each bar hideable", per form in edit mode; "Show Health Bar" for all of them):
-- health, the form's power, combo, mana, each one that shows hung under the one before with the stock gaps (2 under
-- health and power, 4 round the combo row). hud.hpShift: what health on top adds (the Wildshape tails and race posts
-- answer to it). hud.rowShift: how far the stack's bottom moved from the stock one (health off, every bar shown, mana
-- counted), which the rows, the HUD's height and Wildshape's sill follow. Mana that a form doesn't show (its power is
-- mana) is counted as in the stock stack, so its rows stay where they always were.
local function barHidden(name) return hud.edit.pieceHidden and hud.edit.pieceHidden(name) or false end
hud.barHidden = barHidden
-- Druid HUD 2.4.6, his ("literally 1px lower not 4. it was a hair adjustment"): in the Wildshape theme the stack starts
-- hud.hpNudge lower, under the vine (applyTheme sets it; 0 in every other theme and class)
hud.hpNudge = 0
-- 2026-11-20 [C]: energy in Bear Form too. Forever changed Furor in the beta's 10-16 build: "Furor now allows the player
-- to retain the Energy they had when they were last in Cat Form even if they go into Bear or Dire Bear Form" (Bear
-- still stops it building). A player's ask on the CurseForge page (Nekodas: "would it be possible to see energy in bear
-- mode too - seeing that it doesnt deplete?"), and his call: "just a 'show always' option for the energy bar". So the
-- box that was there, Show energy in every form, now means every form. Bear's thin slot under rage is mana's, so
-- energy gets a thin bar of its own under mana there (hud.energyBar), and the rows below move down 13 px to make
-- room: only in Bear, only when ticked. hud.energyRead: the pool while the box is ticked and Cat Form known (ok, cur,
-- max; a pool the client reports empty shows full in edit mode and not at all in play). hud.energyPlace (from
-- hud.placeStack) hangs the bar under mana and says how much room it takes; hud.energyBear (from update) fills it.
function hud.energyRead(preview)
  if not (C.forms and db and db.energyAll and known["Cat Form"]) then return false end
  local E = (Enum and Enum.PowerType and Enum.PowerType.Energy) or 3
  local ok, e = pcall(UnitPower, "player", E)
  local ok2, ex = pcall(UnitPowerMax, "player", E)
  if not ok or not ok2 then return false end
  if not secret(ex) and (ex or 0) <= 0 then
    if not preview then return false end
    e, ex = 100, 100                                         -- edit mode lights every tracker, as the power preview does
  end
  return true, e, ex
end
function hud.energyPlace(mode, mana)
  local eb = hud.energyBar
  eb:ClearAllPoints()
  eb:SetPoint("TOP", manaBar, "BOTTOM", 0, -2)
  hud.energyRoom = (C.forms and mana and mode == MODES.bear and hud.energyRead(hud.edit and hud.edit.on and hud.edit.form)) and true or false
  if not hud.energyRoom then eb:Hide() end
  return hud.energyRoom and 13 or 0
end
function hud.placeStack(mode)
  local hp = not barHidden("health")                         -- per form; the menu box sets every form
  local power, combo, mana = not barHidden("power"), hud.comboOn(mode), not barHidden("mana")
  hud.powerOn, hud.manaOn = power, mana
  local nudge = (hp and not barHidden("art")) and hud.hpNudge or 0
  hud.hpShift = hp and HP_H + 2 + nudge or 0
  hpBar:SetShown(hp)
  bar:SetShown(power)
  if not mana then manaBar:Hide() end
  local prev, y = nil, 16 + nudge
  local function put(f, h, gap)
    f:ClearAllPoints()
    if prev then f:SetPoint("TOP", prev, "BOTTOM", 0, -gap); y = y + gap
    else f:SetPoint("TOP", hud, "TOP", 0, -(16 + nudge)) end
    y, prev = y + h, f
  end
  if hp then put(hpBar, HP_H, 0) end
  if power then put(bar, 14, 2) end
  if combo then put(comboBar, 7, 4) end
  local gap = prev == comboBar and 4 or 2
  manaBar:ClearAllPoints()
  if prev then manaBar:SetPoint("TOP", prev, "BOTTOM", 0, -gap)
  else manaBar:SetPoint("TOP", hud, "TOP", 0, -(16 + nudge)); gap = 0 end
  hud.stackBottom = y                                         -- without mana (the HUD adds it when mana shows)
  hud.manaStep = 11 + gap + hud.energyPlace(mode, mana)   -- 2026-11-20: and energy's own bar under mana in Bear Form
  local stock = 16 + 14 + (combo and 11 + 4 or 2) + 11
  hud.rowShift = y + (mana and hud.manaStep or 0) - stock
end

local BLOCK_PAD = 4
local function anchorBlock()
  local bottom = manaBar:IsShown() and manaBar or comboBar
  local top = hpBar:IsShown() and hpBar or (bar:IsShown() and bar or comboBar)   -- 2.4.6: the first bar that shows
  if comboBar.blockBottom == bottom and comboBar.blockTop == top then return end
  comboBar.blockBottom, comboBar.blockTop = bottom, top
  for _, t in ipairs({ comboBar.trim, comboBar.trim2, antLayer }) do
    t:ClearAllPoints()
    t:SetPoint("TOPLEFT", top, "TOPLEFT", -BLOCK_PAD, BLOCK_PAD)
    t:SetPoint("BOTTOMRIGHT", bottom, "BOTTOMRIGHT", BLOCK_PAD, -BLOCK_PAD)
  end
  comboBar.aura:ClearAllPoints()
  comboBar.aura:SetPoint("TOPLEFT", top, "TOPLEFT", -AURA_PAD, AURA_PAD)
  comboBar.aura:SetPoint("BOTTOMRIGHT", bottom, "BOTTOMRIGHT", AURA_PAD, -AURA_PAD)
end

local function setComboProc(on)
  if on then
    if not antLayer:IsShown() then antLayer.flashAt = GetTime(); antLayer.phase = 0; antLayer:Show() end
  else
    antLayer:Hide(); antLayer.flash:Hide(); antLayer.flashAt = nil
  end
end

-- The regen spark: orange while the five-second rule runs, white on the tick cycle.
-- Its own layer above both bars (1.4.2: drawn on the hud it sat under the bars' fill and
-- showed only past the blue, his report), a glow plus a solid core line so it reads on blue.
local sparkLayer = CreateFrame("Frame", nil, hud)
sparkLayer:SetAllPoints(hud)
sparkLayer:SetFrameLevel((bar:GetFrameLevel() or 1) + 6)   -- 2026-12-08: was + 5; two up with the rest (hud.healBuild)
local spark = sparkLayer:CreateTexture(nil, "OVERLAY")
spark:SetTexture("Interface\\CastingBar\\UI-CastingBar-Spark")
spark:SetBlendMode("ADD")
spark:SetSize(24, 32)
spark:Hide()
local sparkCore = sparkLayer:CreateTexture(nil, "OVERLAY", nil, 1)
sparkCore:SetColorTexture(1, 1, 1, 1)
sparkCore:SetWidth(2)
sparkCore:Hide()


local function makeSlot(size)
  local s = CreateFrame("Frame", nil, hud)
  s:SetSize(size, size)
  s.size = size
  s.glow = s:CreateTexture(nil, "BACKGROUND")
  s.glow:SetPoint("TOPLEFT", -2, 2)
  s.glow:SetPoint("BOTTOMRIGHT", 2, -2)
  s.glow:SetColorTexture(1, 1, 1, 1)
  s.glow:Hide()
  s.icon = s:CreateTexture(nil, "ARTWORK")
  s.icon:SetAllPoints()
  s.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  s.cd = CreateFrame("Cooldown", nil, s, "CooldownFrameTemplate")
  s.cd:SetAllPoints()
  s.cd:SetDrawEdge(false)
  if s.cd.SetHideCountdownNumbers then s.cd:SetHideCountdownNumbers(false) end
  hud.fitCountdown(s.cd, size)
  s.count = s:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
  s.count:SetPoint("BOTTOMRIGHT", s, "BOTTOMRIGHT", -1, 1)
  s.label = s:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  s.label:SetPoint("TOP", s, "BOTTOM", 0, -1)
  s.labelW = size + 14
  s.label:SetWidth(s.labelW)
  s.label:SetWordWrap(false)
  s.note = s:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  s.note:SetPoint("BOTTOM", s, "TOP", 0, 2)
  s.note:SetTextColor(0.4, 1, 0.5)
  -- Personal addition: the slot's keybind label (shown when the slot has a key).
  s.key = s:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  s.key:SetPoint("TOPRIGHT", s, "TOPRIGHT", 1, -1)
  s.key:SetJustifyH("RIGHT")
  s.key:SetTextColor(1, 0.9, 0.55)
  s.key:SetShadowOffset(1, -1)
  pcall(function() s.key:SetFont(STANDARD_TEXT_FONT, 8, "OUTLINE") end)
  s.key:Hide()
  -- Personal addition: click-to-cast buttons are made on demand, one per form, by
  -- hud.ensureClicks (see below), so no secure frame sits inside the HUD.
  s:Hide()
  return s
end

local ICON, GAP, MAXSLOTS = 34, 6, C.MAXSLOTS or 16   -- 0.1.0: 16, every spec's full row (Druid HUD: 12 since 2.1.4, his word: no strict limit; the druid's file keeps its 12)
local SMALL = 26
local SMALL_LABEL_GAP = 18   -- label width (SMALL + 14) plus 4 px between labels, less SMALL
-- 2.4.0, his catch on the hero shot: Blizzard draws the cooldown numbers at one size, so "56m"
-- on a small icon spilled past both edges. The numbers get a font sized to the icon: three
-- quarters of the stock size on the small row, never bigger than stock. Same face and outline.
-- 2.4.0, his (2026-10-09): "use innervates font for everything, boom theres our fix. unfortunately simple but it
-- works". Every name under an icon is drawn at one size: the size "Innervate" needs to fit a bottom-row name box
-- (SMALL + 14) at default spacing. Found once per font (face, stock size, outline) by measuring for real, stepping
-- down 0.2 at a time - the font snaps to whole pixel sizes, so width is not linear in size (his game: "Omen CD"
-- 52 at 10, 45 at 7.6, 39.7 at 7.4) - never below 70%. A name still too long ends in "...", and widening the
-- spacing gives it room. Measured on a string of our own anchored only to UIParent: on Forever a width read through
-- the HUD's anchor chain can come back secret (memory wow_secret_anchoring_geometry). The per-name shrinking it
-- replaces (a1b9b71) is in dev\DruidHUD.lua.pre-uniformlabel-2026-10-09.bak.
-- Then the hero shot showed "Omen..." still cut ("Omen CD" is wider than "Innervate" at one size); his: "we have
-- longer words that sounds like its shortened by mistake". So the one size is the smallest that fits EVERY default
-- name in its own box at default spacing (top row ICON + 14, bottom row SMALL + 14): no stock name ends in "...".
hud.labelSizes = {}
-- The largest whole-pixel size (WoW draws whole pixels: 7.5 drew as 8) at which `text` is not cut in a `box`-wide
-- name. His /run, 2026-10-09: the shared size came out 7.5, drawn at 8, where "Omen-CD" is 45.8 wide in its 40 box
-- ("box 40 true"): the old estimate-then-step skipped Omen-CD (its first guess fell under the floor) and its 2 px
-- margin only guessed at WoW's cut-off (his: "your scaling cut off measures the generated images, character limit
-- is on the text box"). So the ruler is given the name's own box and asked the box's own rule, IsTruncated, at
-- each whole size down to `floor` of stock. Not cut at any size: stock, and it ends in "...".
hud.labelSize = function(file, px, flags, text, box, floor)
  text, box, floor = text or C.LABEL_SAMPLE, box or SMALL + 14, floor or 0.6   -- a long name of the class's (its file)
  local key = table.concat({ tostring(file), tostring(px), tostring(flags), text, box, floor }, "|")
  if hud.labelSizes[key] then return hud.labelSizes[key] end
  local size = px
  pcall(function()
    local r = hud.labelRuler
    if not r then
      local h = CreateFrame("Frame", nil, UIParent)
      h:SetSize(1, 1); h:SetPoint("CENTER"); h:SetAlpha(0)
      r = h:CreateFontString(nil, "OVERLAY")
      r:SetPoint("CENTER", h, "CENTER")
      r:SetWordWrap(false)
      hud.labelRuler = r
    end
    r:SetWidth(box)
    local function cut(sz)
      r:SetFont(file, sz, flags)
      r:SetText(text)
      local t = r.IsTruncated and r:IsTruncated()
      if t ~= nil and not (issecretvalue and issecretvalue(t)) then return t end
      local w = r:GetStringWidth()   -- no IsTruncated: the drawn width, with a pixel to spare
      if w == nil or (issecretvalue and issecretvalue(w)) then return nil end
      return w > box - 1
    end
    local first = cut(px)
    if first ~= true then return end   -- fits at stock, or unreadable: keep stock
    for sz = math.floor(px + 0.5) - 1, math.ceil(px * floor - 0.001), -1 do
      local c = cut(sz)
      if c == nil then return end
      if not c then size = sz; return end
    end
  end)
  hud.labelSizes[key] = size
  return size
end
-- The name under an icon: its short label, or the spell's first word; Clearcasting (fitOwn) keeps its whole name.
hud.labelText = function(def)
  local en = def.fitOwn and def.name or def.short or (def.name:gsub(" %(Feral%)", ""):gsub("^(%w+).*", "%1"))
  -- 2.4.10: the names under the icons follow the game's language as a whole, since only the game can name its spells
  -- in its language: in English (his labels) unless the HUD speaks the game's own language. Then a spell takes the
  -- game's name and an item slot the HUD's word (his: "language breaks the spells": German picked on an English client
  -- mixed the two, and a short label that is also a menu word took the menu's translation, Arcane Shot's "Arcane").
  if LOC.lang == "en" or LOC.lang ~= LOC.game() then return en end
  if def.kind == "item" or not def.name then return T(en) end
  local n = LOC.loc(def.name)
  if n ~= def.name then return n end                      -- a name the game has
  return T(en)                                            -- else the HUD's word (a totem or poison slot's own)
end
-- 2.4.0, his (2026-10-09): "ok it was 10px how many is it now" / "then thats our adjuster, please add a font
-- dropdown with 7-10 px". The names' size is the player's pick (db.nameSize, 7-10, default 7: the size the
-- every-name fit found in his client, af52b29). A larger pick can end a long name in "..."; spacing widens
-- the boxes. The automatic every-name fit it replaces is in dev\DruidHUD.lua.pre-namesize-2026-10-09.bak.
hud.nameSize = function() return math.max(7, math.min(10, tonumber(db and db.nameSize) or 7)) end
hud.fitLabel = function(s)
  local fs = s.label
  pcall(function()
    local file, px, flags = fs:GetFont()
    if not file then return end
    if not s.labelStock then s.labelStock = { file, px } end
    file, px = s.labelStock[1], s.labelStock[2]
    -- 2.4.0, his: "could we just put clearcasting in smaller font, fuck it honestly. its probably still readable".
    -- Clearcasting (fitOwn) keeps its full name at its own size, fitted to its own box, down to half size.
    if s.fitOwn then fs:SetFont(file, math.min(hud.nameSize(), hud.labelSize(file, px, flags, fs:GetText() or "", s.labelW or (s.size or SMALL) + 14, 0.5)), flags)
    else fs:SetFont(file, hud.nameSize(), flags) end
  end)
end
hud.cdFonts = {}
hud.fitCountdown = function(cd, size)
  pcall(function()   -- all inside: a client without these methods just keeps the stock numbers
    if not (cd.SetCountdownFont and cd.GetCountdownFontString) then return end
    local name = "WildCHUDCountdown" .. size
    if not hud.cdFonts[size] then
      local file, px, flags = cd:GetCountdownFontString():GetFont()
      if not file or not px then return end
      CreateFont(name):SetFont(file, math.min(px, math.floor(px * 0.75 * size / SMALL + 0.5)), flags)
      hud.cdFonts[size] = true
    end
    cd:SetCountdownFont(name)
  end)
end
local slots, rowSlots, utilSlots = {}, {}, {}
hud.rangeLists = { slots, rowSlots, utilSlots }   -- 0.1.9: the range ticker's
hud.rowKeys = { "top", "bottom", "util" }   -- personal addition: stable row names for keybind buttons
for i = 1, MAXSLOTS do slots[i] = makeSlot(ICON) end
for i = 1, #BUFFROW + 10 do rowSlots[i] = makeSlot(SMALL) end   -- 2.1.8: room for a mode's long row
for i = 1, 14 do utilSlots[i] = makeSlot(SMALL) end   -- 0.3.0: the utility row, small icons as the bottom row's
slots.piece, rowSlots.piece, utilSlots.piece = "top", "bottom", "util"   -- each row's edit-mode piece
-- Personal addition: an extra movable bar for procs and passive target debuffs (Demonic Brand,
-- Decimation, Nightfall...). Horizontal or vertical; dragged in edit mode. Display only;
-- /chud side on|off switches it, /chud side horizontal|vertical turns it.
hud.sideFrame = CreateFrame("Frame", "WildCHUDSideBar", hud)
hud.sideFrame:SetFrameStrata("MEDIUM")
hud.sideFrame:SetFrameLevel((hud:GetFrameLevel() or 1) + 4)   -- under Blizzard's aura mirrors (+7/+8), over the HUD slots
hud.sideFrame:Hide()
local sideSlots = {}
for i = 1, 10 do
  local s = makeSlot(SMALL)
  s:SetParent(hud.sideFrame)
  s:SetFrameLevel((hud.sideFrame:GetFrameLevel() or 0) + 1)
  s.label:Hide(); s.note:Hide(); if s.key then s.key:Hide() end
  sideSlots[i] = s
end
hud.sideScratch = makeSlot(SMALL)
hud.sideScratch:Hide()

local warnText = hud:CreateFontString(nil, "OVERLAY", "GameFontNormal")
warnText:SetPoint("BOTTOM", hud, "BOTTOM", 0, 2)
warnText:SetTextColor(1, 0.35, 0.3)

---------------------------------------------------------------------------------------------
-- Themes (1.5.0). "plain" is the original bare-bones look. "smooth" keeps every size and
-- position and changes only the finish: satin bars with a glass sheen in a black-and-steel
-- rim, a bevelled steel frame on each icon (1.7.0, his ask: "nicer borders on the spell
-- boxes"), soft halos for icon glows, and outlined text. The feathered backing panel is off (his call: "not so much the tinting in
-- the background") but kept for a theme that wants it. Its textures ship in media\
-- (made by dev\make_theme_media.py). /chud theme plain|smooth switches live.
---------------------------------------------------------------------------------------------
local THEMES, theme = {
  plain = {
    barTex = "Interface\\TargetingFrame\\UI-StatusBar", barBack = { 0, 0, 0, 0.6 },
    reachFrame = 2, reachGlow = 2,   -- 2026-12-05 vertical spacing: no frame; a lit glow is a solid 2-unit border
    -- 2026-12-06 [B] Compact's icon spacing per row, his values ("smooth/radiant/forged are 5 top 5 bottom spacing, plain
    -- is top 0 bottom 2"); the utility row takes the bottom row's (both small icons; my pick, not his)
    compactRows = { top = 0, util = 2, bottom = 2 },
  },
  smooth = {
    barTex = MEDIA .. "Smooth_BarFill", barBack = { 0.02, 0.02, 0.03, 0.8 }, barEdge = true,
    barGloss = MEDIA .. "Smooth_BarGloss",
    glowTex = MEDIA .. "Smooth_Glow", glowPad = 12, iconFrame = MEDIA .. "Smooth_IconBorder",
    outline = true, panel = false,
    comboAura = true,   -- 1.16.0, his call: the radiating aura at four and five in smooth too
    -- 2026-12-05 vertical spacing: what the theme draws past an icon (its frame; a lit glow) and past the bars (their
    -- rim), measured in the mock. At the tight end the frames stay 1 apart and a lit glow may run onto the next part
    -- (fitFrames: his pick T, 2026-12-02, "id say T. being some of the other huds use 3 rows of bars"). Radiant and
    -- Forged inherit it.
    reachFrame = 3, reachGlow = 8.5, reachBars = 2, fitFrames = true,
    -- 2026-12-06 [B] Compact's icon spacing per row, his values ("smooth/radiant/forged are 5 top 5 bottom spacing, plain
    -- is top 0 bottom 2"); the utility row takes the bottom row's (both small icons; my pick, not his); Radiant and Forged inherit it
    compactRows = { top = 5, util = 5, bottom = 5 },
  },
}
-- "radiant" (1.10.0) is smooth plus the proc-style gold highlight on the combo row at five
-- points. Smooth keeps its plain gold halo: his call, "it would be a shame to lose it".
-- 1.11.0, his ask ("use more blizzard art rather than just bare trim"): radiant's bars are
-- Blizzard's own. The frame and backing are Forever's cast bar (ui-castingbar-frame and
-- -background, anchored as CastingBarFrame.xml anchors them); the fills are the player
-- frame's own energy, rage and mana bars; the combo row fills with the cast bar's gold.
-- Every one is loaded by Forever's own UI (Mainline family files in the forever branch).
THEMES.radiant = setmetatable({
  comboProc = true, barEdge = false, barGloss = false,
  reachBars = 0,   -- 2026-12-05 vertical spacing: the cast bar frame draws nothing past the bars
  frameAtlas = "ui-castingbar-frame", backAtlas = "ui-castingbar-background",
  -- 2.4.6: the player frame's fills are off (kept here, unused, as fillAtlasOff). Their art has a dark bevel painted
  -- into its edges (1 of 10 px top and bottom, 2 of 124 at the ends), so on our bars the bright part sat inside its
  -- frame; his look, 2026-10-18: "the energy mana and rage bars are just slightly undersized for their frames". They
  -- now wear the theme's own fill, tinted by type, as the health bar does (his pick of the two ways: "lets do a").
  -- A StatusBar resizes its fill on every update, so the bevel could not be cropped off in place.
  fillAtlasOff = { [0] = "UI-HUD-UnitFrame-Player-PortraitOn-Bar-Mana", [1] = "UI-HUD-UnitFrame-Player-PortraitOn-Bar-Rage",
    [3] = "UI-HUD-UnitFrame-Player-PortraitOn-Bar-Energy" },
  -- mana keeps the art's blue (his: "can we use the same blue as before?"): its mean color, (6, 84, 191), over the
  -- flat fill's 82% mean (dev: measured from Forever's copy of atlas file 4631591); rage likewise, (205, 39, 24) (his:
  -- "rage seems kind of pink too. can we do the old rage bar color?")
  -- then 15% darker, (0.98, 0.18, 0.12) -> (0.83, 0.15, 0.10) (his: "energy is fine. make the rage darker")
  -- energy: smooth's yellow 15% darker (his: "keep cat darker tho", "this looks good too")
  -- health: POWER_COLOR's red 15% darker, a look he asked for ("can we make the health bar darker... i just want to see")
  fillColor = { [0] = { 0.03, 0.40, 0.91 }, [1] = { 0.83, 0.15, 0.10 }, [3] = { 0.85, 0.72, 0.17 },
                health = { 0.64, 0.07, 0.07 }, healthGreen = { 0.085, 0.64, 0.085 } },   -- WildCHUD 0.1.2 (Druid HUD 2.4.9): the green, 15% darker as the red is
  comboAtlas = "ui-castingbar-filling-standard",
  -- 1.12.0, his ask: "an actual gold shimmer trim around the bar when you hit 4 combo
  -- points and 5 points, 4 points would be transparent, 5 would be solid". The trim is the
  -- gold outline Forever's cast bar flashes on a finished cast, laid over the frame.
  comboTrim = "ui-castingbar-full-glow-standard",
}, { __index = THEMES.smooth })
-- Every theme name ever saved, mapped to the one it means now; Druid HUD's Wildshape names land on radiant. One
-- table, not two: the main chunk's Lua 5.1 local budget.
-- WildCHUD 0.1.0 (Druid): Druid HUD's "wildshape" for the druid alone (C.wildshape). Its words: radiant's bars inside
-- living trim that follows the form; cat and bear wear their own sets, Moonkin Form the balance set, every other form
-- and no form the resto set (or the race's trim); no mode label (his rule). Every other class has no such theme.
-- 2026-12-06 [B]: his values from the HUD Tuner (dev), Wildshape: rows 3.5, warning line 0; then "Vertical slider is
-- good now". A theme's fit = { rows, warn, bars } sets that gap outright (hud.fitGap); unset ones are measured.
if C.wildshape then THEMES.wildshape = setmetatable({ wildshape = true, noLabel = true, fit = { rows = 3.5, warn = 0 } }, { __index = THEMES.radiant }) end
-- Forged Iron (2026-11-06), his pick of three mock-ups, thinned at his "too thick for boarders": smooth's sizes and
-- halos in riveted iron with ember seams; the bars sit in an iron housing (hud.forgeBuild), the icons in thin iron frames.
THEMES.forged = setmetatable({ barTex = MEDIA .. "Forged_BarFill", barGloss = false, forge = true, stackOut = 5, reachFrame = 2.5, reachBars = 5,   -- (the housing; 2026-12-05)
  iconFrame = MEDIA .. "Forged_IconBorder", iconOut = 2.5, rimColor = { 0.30, 0.13, 0.05, 1 }, edgeColor = { 0.02, 0.02, 0.02, 1 },
  barBack = { 0.04, 0.035, 0.03, 0.92 } }, { __index = THEMES.smooth })
-- Personal additions: more looks. Flat is a clean, low-glow variant of Smooth. Crimson,
-- Azure, Emerald, Violet, Amber and Midnight are palette variants with tinted icon frames and glows.
-- Wild is the WildCHUD default: deep forest green with a soft green glow.
THEMES.flat = setmetatable({
  barTex = MEDIA .. "Smooth_BarFill", barBack = { 0.03, 0.03, 0.035, 0.92 }, barEdge = true, barGloss = false,
  outline = false, panel = false, glowTex = false, iconFrame = false, iconEdge = true, comboAura = false,
  rimColor = { 0.28, 0.30, 0.34, 1 }, edgeColor = { 0.01, 0.01, 0.01, 0.95 },
  reachFrame = 2, reachGlow = 2, reachBars = 2, compactRows = { top = 5, util = 5, bottom = 5 },
}, { __index = THEMES.smooth })
THEMES.crimson = setmetatable({
  barBack = { 0.07, 0.015, 0.02, 0.92 }, rimColor = { 0.62, 0.13, 0.12, 1 }, edgeColor = { 0.08, 0.01, 0.01, 0.95 },
  glowColor = { 1, 0.35, 0.30 }, iconFrameTint = { 1, 0.42, 0.38 },
  comboAtlas = "ui-castingbar-filling-standard", comboAura = true,
}, { __index = THEMES.smooth })
THEMES.azure = setmetatable({
  barBack = { 0.015, 0.035, 0.07, 0.92 }, rimColor = { 0.15, 0.40, 0.70, 1 }, edgeColor = { 0.01, 0.03, 0.07, 0.95 },
  glowColor = { 0.45, 0.75, 1 }, iconFrameTint = { 0.55, 0.80, 1 },
  comboAtlas = "ui-castingbar-filling-standard", comboAura = true,
}, { __index = THEMES.smooth })
THEMES.emerald = setmetatable({
  barBack = { 0.015, 0.06, 0.035, 0.92 }, rimColor = { 0.16, 0.50, 0.30, 1 }, edgeColor = { 0.01, 0.05, 0.02, 0.95 },
  glowColor = { 0.45, 1, 0.60 }, iconFrameTint = { 0.50, 1, 0.65 },
  comboAtlas = "ui-castingbar-filling-standard", comboAura = true,
}, { __index = THEMES.smooth })
THEMES.violet = setmetatable({
  barBack = { 0.04, 0.015, 0.07, 0.92 }, rimColor = { 0.42, 0.22, 0.65, 1 }, edgeColor = { 0.05, 0.01, 0.08, 0.95 },
  glowColor = { 0.78, 0.50, 1 }, iconFrameTint = { 0.80, 0.55, 1 },
  comboAtlas = "ui-castingbar-filling-standard", comboAura = true,
}, { __index = THEMES.smooth })
-- WildCHUD looks: Wild is the default, with Amber and Midnight as extra palettes.
THEMES.wild = setmetatable({
  barBack = { 0.02, 0.055, 0.045, 0.94 }, rimColor = { 0.22, 0.58, 0.42, 1 }, edgeColor = { 0.015, 0.04, 0.03, 0.95 },
  glowColor = { 0.50, 1, 0.78 }, iconFrameTint = { 0.55, 1, 0.80 },
  comboAtlas = "ui-castingbar-filling-standard", comboAura = true,
}, { __index = THEMES.smooth })
THEMES.amber = setmetatable({
  barBack = { 0.07, 0.045, 0.01, 0.92 }, rimColor = { 0.68, 0.44, 0.12, 1 }, edgeColor = { 0.08, 0.04, 0.01, 0.95 },
  glowColor = { 1, 0.72, 0.32 }, iconFrameTint = { 1, 0.76, 0.40 },
  comboAtlas = "ui-castingbar-filling-standard", comboAura = true,
}, { __index = THEMES.smooth })
THEMES.midnight = setmetatable({
  barBack = { 0.015, 0.02, 0.06, 0.94 }, rimColor = { 0.18, 0.24, 0.56, 1 }, edgeColor = { 0.01, 0.015, 0.07, 0.95 },
  glowColor = { 0.52, 0.62, 1 }, iconFrameTint = { 0.58, 0.68, 1 },
  comboAtlas = "ui-castingbar-filling-standard", comboAura = true,
}, { __index = THEMES.smooth })
local THEME_NAME = { plain = "plain", smooth = "smooth", radiant = "radiant", forged = "forged", flat = "flat",
  crimson = "crimson", azure = "azure", emerald = "emerald", violet = "violet", wild = "wild", amber = "amber",
  midnight = "midnight", wildshape = "radiant", wildradiant = "radiant" }
if C.wildshape then THEME_NAME.wildshape, THEME_NAME.wildradiant = "wildshape", "wildshape" end
theme = THEMES.plain   -- until the saved choice loads

-- WildCHUD 0.1.0 (Druid): the Wildshape art, Druid HUD 2.4.7's as it stands (its dated notes are Druid HUD's). The
-- Wildshape files (Wildshape_*.lua, loaded after this one) draw the forms through hud.wsRuntime and hud.wsAnim.
hud.wsLift = 0   -- how far the art lifts the rows (Wildshape only; 0 for every other theme and class)
if C.wildshape then

  local WS = MEDIA .. "wildshape\\"
  local WS_TOP = 16                                          -- the top bar's top edge
  local WS_MID = { cat = 22, bear = 13.5, resto = 7, balance = 7,     -- caps' centre below it
    nightelf = 7, tauren = 7, skyborne = 7 }                        -- the race trims: resto's geometry
  local wsArt = {
    glowL = hud:CreateTexture(nil, "BACKGROUND", nil, 1),
    glowR = hud:CreateTexture(nil, "BACKGROUND", nil, 1),
    hang = hud:CreateTexture(nil, "BACKGROUND", nil, 3),
    capL = hud:CreateTexture(nil, "BORDER", nil, 0),
    capR = hud:CreateTexture(nil, "BORDER", nil, 0),
  }
  local wsEdges = {}
  for i = 1, 4 do wsEdges[i] = hud:CreateTexture(nil, "BACKGROUND", nil, 2) end
  wsArt.glowL:SetBlendMode("ADD"); wsArt.glowR:SetBlendMode("ADD")
  hud.wsArt, hud.wsEdges = wsArt, wsEdges   -- 2.3.0: Wildshape_Anim.lua moves them
  -- The top vine is drawn over the bars' fill and frames; its art is clear of the numbers.
  local wsTop = CreateFrame("Frame", nil, hud)
  wsTop:SetAllPoints(hud)
  wsTop:SetFrameLevel((bar:GetFrameLevel() or 1) + 3)   -- 2026-12-08: was + 1; the incoming heals and the bar's top layer take + 1, + 2 (hud.healBuild)
  wsArt.vine = wsTop:CreateTexture(nil, "ARTWORK")

  local function wsPut(t, file, x, y, w, h)
    t:SetTexture(file); t:SetTexCoord(0, 1, 0, 1)
    t:ClearAllPoints(); t:SetPoint("TOPLEFT", hud, "TOPLEFT", x, -y); t:SetSize(w, h); t:Show()
  end

  -- /druidhud preview moonkin: the balance set without Moonkin Form (for screenshots, and to
  -- see the look before the form is learned). Moonkin is no HUD mode of its own, so caster
  -- mode with the balance trim is exactly what the form shows. Not saved. Kept on the hud
  -- frame, not in a local: the main chunk is at WoW's (Lua 5.1) limit of 200 locals.
  function hud.wsFormArt()
    if hud.wsPreview then return hud.wsPreview end
    if hud.modeKey == "balance" then return "balance" end   -- 2.1.9: balance on, in caster form
    local id = GetShapeshiftFormID and GetShapeshiftFormID() or 0
    if id == 1 then return "cat" end
    if id == 5 or id == 8 then return "bear" end
    if id == 31 then return "balance" end
    if hud.modeKey == "healer" then return "resto" end      -- healers keep the resto trim
    local pick = db.casterArt
    if pick and pick ~= "auto" then return pick end
    return hud.wsRaceArt() or "resto"
  end

  -- 2.4.0: caster form while leveling wears the player's race (his call, 2026-10-08: "either we go
  -- with some default druid esque hud or race based huds, tauren nightelf and skybourne"). Static art,
  -- no animation ("the racial huds wouldnt need to be animated per say"). Forever's Skyborne race
  -- token is unverified, so it matches loosely; an unknown race keeps resto. Fields on hud, not
  -- locals: the main chunk is at Lua 5.1's limit of 200.
  function hud.wsRaceArt()
    local _, tok = UnitRace("player")
    tok = type(tok) == "string" and tok:lower() or ""
    if tok == "nightelf" then return "nightelf" end
    if tok == "tauren" then return "tauren" end
    if tok:find("sky", 1, true) or tok:find("highborn", 1, true) then return "skyborne" end
  end
  hud.wsPreviewArt = { moonkin = "balance", nightelf = "nightelf", tauren = "tauren", skyborne = "skyborne" }
  -- His catch, 2026-10-08: "just the bottom bars leave that little air gap ... and correct it on the resto bar
  -- after". The sill strip moves up by this much (UI units); the race caps' own sill ends are lifted to match
  -- in their art (dev\theme_race, the 1.5x stretch with RACE_GAP 2.6).
  hud.wsSillLift = { resto = 2.25, nightelf = 2.6, tauren = 2.6, skyborne = 2.6 }
  -- 2.4.3: the forms whose trim is still files of ours. Cat, bear, resto and balance are drawn from the game's own
  -- textures (Wildshape_Runtime.lua) and their baked pictures no longer ship (his principle, 2026-10-12).
  hud.wsFiles = { nightelf = true, tauren = true, skyborne = true }

  -- The art hangs the icon row 14 px under the stack (hudkit's icons_y). The other themes keep
  -- the row fixed at 58 (70 with combo), which leaves caster and moonkin, one bar tall, with
  -- the hang 14 px too high over the icons; hud.wsLift raises both rows to meet it there.
  -- hud.relayout, set once buildSlots exists, re-lays the rows for the given combo state.
  -- (Fields on hud, not locals: the main chunk is at Lua 5.1's limit of 200.)
  hud.wsLift = 0

  -- Places (or hides) the art. Re-anchors only when the form or the bar stack changes.
  hud.wsKey = false   -- the last placement's key: false re-places the art at the next update
  function hud.wildshapeArt(combo, mana)
    -- 2.4.6, his: "make the arts hideable for each form" (edit mode's Art box)
    local form = theme.wildshape and not hud.barHidden("art") and hud.wsFormArt() or nil
    hud.wsForm = form   -- 2026-12-06: the vertical spacing fits the bars to this form's rim (hud.barsReach)
    local key = form and (form .. (combo and "+c" or "") .. (mana and "+m" or "") .. "+h" .. hud.hpShift .. "+s" .. hud.stackBottom .. "+r" .. hud.rowShift) or nil
    if key == hud.wsKey then return end
    hud.wsKey = key
    -- 2.4.6: the stack's bottom edge from hud.placeStack (health, hidden bars), mana added when it shows
    local bottom = hud.stackBottom + (mana and hud.manaStep or 0)
    local lift = form and math.max(0, (combo and 70 or 58) + hud.rowShift - (bottom + 14)) or 0
    if lift ~= hud.wsLift then
      hud.wsLift = lift
      if hud.relayout then hud.relayout(combo) end
    end
    if not form then
      for _, t in pairs(wsArt) do t:Hide() end
      for _, t in ipairs(wsEdges) do t:Hide() end
      if hud.wsRuntime then hud.wsRuntime(nil) end
      if hud.wsAnim then hud.wsAnim(nil) end
      return
    end
    local mid, f = WS_TOP + WS_MID[form], WS .. form .. "_"
    -- 2026-10-12: cat, bear, resto and balance are drawn from the game's own textures (Wildshape_Runtime.lua). They
    -- ship no files (2.4.3), so a build the client refused leaves no trim for that form, and no motion.
    if not hud.wsFiles[form] then
      local drawn = hud.wsRuntime and hud.wsRuntime(form, mid, WS_TOP - 35, bottom + 2 - (hud.wsSillLift[form] or 0), hud.hpShift)
      for _, t in pairs(wsArt) do t:Hide() end
      for _, t in ipairs(wsEdges) do t:Hide() end
      if hud.wsAnim then hud.wsAnim(drawn and form or nil, mid, f, WS_TOP - 35, bottom) end
      return
    end
    if hud.wsRuntime then hud.wsRuntime(nil) end              -- a race trim: put away the form drawn before
    wsPut(wsArt.glowL, f .. "glow", -66, mid - 64, 128, 128)
    wsPut(wsArt.glowR, f .. "glow", 298, mid - 64, 128, 128); wsArt.glowR:SetTexCoord(1, 0, 0, 1)
    -- 2.4.6: with the health bar the posts are 14 longer, so their feet stay on the lowered trim (dev\make_tail_masks.py,
    -- LENGTHEN; his: "small copy pastes and blending")
    local hp = hud.hpShift > 0 and "_hp" or ""
    wsPut(wsArt.capL, f .. "cap_left" .. hp, -66, mid - 64, 128, 128)
    wsPut(wsArt.capR, f .. "cap_right" .. hp, 298, mid - 64, 128, 128)
    wsPut(wsArt.vine, f .. "vine_top", 30, WS_TOP - 35, 300, 38)
    -- 2.1.13: no pendant. Each form's *_hang art hung from the bar's centre straight through the
    -- top row; 2.1.12 opened a gap to show them and his call after seeing it was "get rid of them
    -- for now. and remove the gap". The gap build is dev\DruidHUD.lua.2.1.12-hanggap-variant-2026-10-06.bak.
    wsArt.hang:Hide()
    for i = 1, 4 do                                          -- 96-wide tiles, flipped
      local w = math.min(96, 300 - (i - 1) * 96)
      wsPut(wsEdges[i], f .. "edge", 30 + (i - 1) * 96, bottom + 2 - (hud.wsSillLift[form] or 0), w, 12)
      wsEdges[i]:SetTexCoord(0, w / 96, 1, 0)
    end
    if hud.wsAnim then hud.wsAnim(form, mid, f, WS_TOP - 35, bottom) end   -- 2.3.0: the motion (Wildshape_Anim.lua)
  end
end

-- A bar's fill for a power type in the current theme: Blizzard's own art where the theme
-- names one (drawn untinted), otherwise the theme's texture tinted by type.
local POWER_COLOR = { [3] = { 1, 0.85, 0.2 }, [1] = { 0.9, 0.25, 0.2 }, [0] = { 0.3, 0.55, 1 }, health = { 0.75, 0.08, 0.08 }, healthGreen = { 0.10, 0.75, 0.10 } }   -- 2.4.6, his: "Im used to a red health bar from classic. Lets try red"; deeper than rage so bear's two bars part
local function paintBar(b, ptype)
  -- WildCHUD 0.1.2 (Druid HUD 2.4.9): Korbraga's ask (2026-11-08): "is there any way of changing the color of the HP bar? Personally prefer the
  -- green and it contrasts better against the red rage bar when in Bear form" (/x healthcolor, the menu's Green box)
  if ptype == "health" and db and db.hpGreen then ptype = "healthGreen" end
  local atlas = theme and theme.fillAtlas and theme.fillAtlas[ptype]
  local tex = atlas or theme.barTex
  if b.fillKey ~= tex then b:SetStatusBarTexture(tex); b.fillKey = tex end
  if atlas then b:SetStatusBarColor(1, 1, 1)
  else local c = theme.fillColor and theme.fillColor[ptype] or POWER_COLOR[ptype] or POWER_COLOR[0]; b:SetStatusBarColor(c[1], c[2], c[3]) end
end

local panel = hud:CreateTexture(nil, "BACKGROUND", nil, -8)
panel:SetPoint("TOPLEFT", hud, "TOPLEFT", -14, 10)
panel:SetPoint("BOTTOMRIGHT", hud, "BOTTOMRIGHT", 14, -10)
panel:SetTexture(MEDIA .. "Smooth_Panel")
panel:SetVertexColor(0, 0, 0, 0.5)
panel:Hide()

-- 2026-11-20 [C]: energy's own thin bar, under mana in Bear Form (hud.energyPlace). Made after the other bars.
hud.energyBar = makeBar(11)
hud.energyBar.text:SetFontObject(_G.SystemFont_Tiny or GameFontHighlightSmall)
hud.energyBar:Hide()
for _, b in ipairs({ bar, manaBar, comboBar, hpBar, hud.energyBar }) do
  b.edge = b:CreateTexture(nil, "BACKGROUND", nil, -2)   -- black outline
  b.edge:SetPoint("TOPLEFT", -2, 2)
  b.edge:SetPoint("BOTTOMRIGHT", 2, -2)
  b.edge:SetColorTexture(0, 0, 0, 0.95)
  b.edge:Hide()
  b.rim = b:CreateTexture(nil, "BACKGROUND", nil, -1)    -- steel line inside it
  b.rim:SetPoint("TOPLEFT", -1, 1)
  b.rim:SetPoint("BOTTOMRIGHT", 1, -1)
  b.rim:SetColorTexture(0.42, 0.42, 0.45, 1)
  b.rim:Hide()
  b.gloss = b:CreateTexture(nil, "OVERLAY", nil, -8)     -- under the numbers
  b.gloss:SetAllPoints()
  b.gloss:Hide()
  b.frame = b:CreateTexture(nil, "OVERLAY", nil, -7)     -- a theme's bar frame art
  b.frame:SetPoint("TOPLEFT", -2, 2)
  b.frame:SetPoint("BOTTOMRIGHT", 2, -2)
  b.frame:Hide()
end

-- Forged Iron (2026-11-06): a riveted iron housing round the bar stack, cut into pieces (media\Forged_*) so it fits any
-- stack: corners, edges and a plate that shows, ember-lit, in the gaps between the bars. It follows the top and bottom
-- bar shown, so it re-fits whenever a bar shows or hides. Built in a function: the main chunk's local budget is spent.
hud.forgeBuild = function()
  local F = {}
  local function piece(path, sub)
    local t = hud:CreateTexture(nil, "BACKGROUND", nil, sub)
    t:SetTexture(path); t:Hide(); F[#F + 1] = t
    return t
  end
  local plate = piece(MEDIA .. "Forged_Plate", -7)
  local tl, tr, bl, br = piece(MEDIA .. "Forged_Corner_TL", -6), piece(MEDIA .. "Forged_Corner_TR", -6), piece(MEDIA .. "Forged_Corner_BL", -6), piece(MEDIA .. "Forged_Corner_BR", -6)
  local et, eb, el, er = piece(MEDIA .. "Forged_Edge_T", -6), piece(MEDIA .. "Forged_Edge_B", -6), piece(MEDIA .. "Forged_Edge_L", -6), piece(MEDIA .. "Forged_Edge_R", -6)
  local order = { hpBar, bar, comboBar, manaBar, hud.energyBar }   -- top to bottom, as placeStack stacks them
  hud.forgeFit = function()
    local top, bot
    if theme and theme.forge then
      for _, b in ipairs(order) do if b:IsShown() then top = top or b; bot = b end end
    end
    if not top then for _, t in ipairs(F) do t:Hide() end return end
    local o = theme.stackOut
    for _, t in ipairs(F) do t:ClearAllPoints() end
    plate:SetPoint("TOPLEFT", top, "TOPLEFT"); plate:SetPoint("BOTTOMRIGHT", bot, "BOTTOMRIGHT")
    tl:SetPoint("BOTTOMRIGHT", top, "TOPLEFT"); tl:SetSize(o, o)
    tr:SetPoint("BOTTOMLEFT", top, "TOPRIGHT"); tr:SetSize(o, o)
    bl:SetPoint("TOPRIGHT", bot, "BOTTOMLEFT"); bl:SetSize(o, o)
    br:SetPoint("TOPLEFT", bot, "BOTTOMRIGHT"); br:SetSize(o, o)
    et:SetPoint("BOTTOMLEFT", top, "TOPLEFT"); et:SetPoint("BOTTOMRIGHT", top, "TOPRIGHT"); et:SetHeight(o)
    eb:SetPoint("TOPLEFT", bot, "BOTTOMLEFT"); eb:SetPoint("TOPRIGHT", bot, "BOTTOMRIGHT"); eb:SetHeight(o)
    el:SetPoint("TOPRIGHT", top, "TOPLEFT"); el:SetPoint("BOTTOMRIGHT", bot, "BOTTOMLEFT"); el:SetWidth(o)
    er:SetPoint("TOPLEFT", top, "TOPRIGHT"); er:SetPoint("BOTTOMLEFT", bot, "BOTTOMRIGHT"); er:SetWidth(o)
    for _, t in ipairs(F) do t:Show() end
  end
  for _, b in ipairs(order) do b:HookScript("OnShow", hud.forgeFit); b:HookScript("OnHide", hud.forgeFit) end
end
hud.forgeBuild()

-- Incoming heals on the health bar (2026-12-08 [B]). A Druid HUD player's ask (2026-11-29): "its possible to see in
-- the health bar how much are you going to be healed equal to the basic UI?"; his "Add it to these packs". Forever
-- keeps the amount secret, in a fight and out of it, so the HUD never reads it: the client's heal-prediction calculator
-- clamps it to the missing health, and a second StatusBar, its left edge on the health fill's right edge, takes it as
-- its value (HealBot's route; dev\heal_probe proved it in his client 2026-12-07, in dungeons and solo: "yep green bar
-- is seeing the heals"). Its color is the health bar's own, see-through (his: "incoming heals should just be a
-- transparent shade of the like color. not green incoming heals on a red health bar"). The bar's numbers move to a
-- layer above it with the bar's frame art and sheen, so the heal sits in the frame as the fill does (his: "mesh the
-- incoming heals into the bar frame, it was popping out"); the layers over the bars (the vine, the trim, the ants,
-- the spark, the aura mirrors) went two levels up for it, in the order they had. Built in a function: the main
-- chunk's local budget is spent.
hud.healBuild = function()
  if not (CreateUnitHealPredictionCalculator and UnitGetDetailedHealPrediction) then return end
  local ok, calc = pcall(CreateUnitHealPredictionCalculator)
  if not ok or not calc then return end
  local clamp = Enum and Enum.UnitIncomingHealClampMode and Enum.UnitIncomingHealClampMode.MissingHealth
  if clamp ~= nil and calc.SetIncomingHealClampMode then pcall(calc.SetIncomingHealClampMode, calc, clamp) end
  if calc.SetIncomingHealOverflowPercent then pcall(calc.SetIncomingHealOverflowPercent, calc, 1) end
  local heal = CreateFrame("StatusBar", nil, hpBar)
  heal:SetFrameLevel((hpBar:GetFrameLevel() or 1) + 1)
  heal:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
  heal.alpha = 0.45                                        -- how see-through the shade is
  heal:SetSize(hpBar:GetWidth(), hpBar:GetHeight())
  heal:SetMinMaxValues(0, 1)
  heal:SetValue(0)
  local top = CreateFrame("Frame", nil, hpBar)             -- the numbers, the frame art and the sheen, over the heal
  top:SetAllPoints(hpBar)
  top:SetFrameLevel((hpBar:GetFrameLevel() or 1) + 2)
  hpBar.text:SetParent(top); hpBar.frame:SetParent(top); hpBar.gloss:SetParent(top)
  hpBar:HookScript("OnSizeChanged", function(_, w, h) heal:SetSize(w, h) end)   -- Compact's width
  hud.healBar, hud.healTop = heal, top
  -- the theme's fill (paintBar's choice for health), and the anchor on the health fill's end
  local function sync()
    local fill = hpBar:GetStatusBarTexture()
    if heal.anchor ~= fill then
      heal:ClearAllPoints(); heal:SetPoint("TOPLEFT", fill, "TOPRIGHT"); heal.anchor = fill
    end
    if heal.texKey ~= hpBar.fillKey and hpBar.fillKey then   -- texKey, not fillKey: the dry runs count bars by fillKey
      heal:SetStatusBarTexture(hpBar.fillKey); heal.texKey = hpBar.fillKey
      heal.r = nil                                         -- the color again on the new texture
    end
    local r, g, b = hpBar:GetStatusBarColor()              -- the health bar's color (red, green, the theme's)
    if r and (r ~= heal.r or g ~= heal.g or b ~= heal.b) then
      heal.r, heal.g, heal.b = r, g, b
      heal:SetStatusBarColor(r, g, b, heal.alpha)
    end
  end
  local function draw()
    UnitGetDetailedHealPrediction("player", "player", calc)
    heal:SetMinMaxValues(0, calc:GetMaximumHealth())
    heal:SetValue((calc:GetIncomingHeals()))
  end
  -- every health redraw and every UNIT_HEAL_PREDICTION; nothing here compares or reads the amount
  hud.healUpdate = function()
    if not hpBar:IsShown() then return end
    sync()
    if not pcall(draw) then pcall(heal.SetValue, heal, 0) end
  end
end
hud.healBuild()

local allSlots = {}
for _, s in ipairs(slots) do allSlots[#allSlots + 1] = s end
for _, s in ipairs(rowSlots) do allSlots[#allSlots + 1] = s end
for _, s in ipairs(utilSlots) do allSlots[#allSlots + 1] = s end
for _, s in ipairs(sideSlots) do allSlots[#allSlots + 1] = s end   -- personal: the proc bar's icons share the look
for _, s in ipairs(allSlots) do
  s.edge = s:CreateTexture(nil, "BACKGROUND", nil, 1)
  s.edge:SetPoint("TOPLEFT", -1, 1)
  s.edge:SetPoint("BOTTOMRIGHT", 1, -1)
  s.edge:SetColorTexture(0, 0, 0, 1)
  s.edge:Hide()
  -- 2.2.0: the icon frame sits on its own layer, above Blizzard's mirrors (containers at the
  -- hud's level + 6 and + 7), so a mirrored icon wears the same frame.
  s.top = CreateFrame("Frame", nil, s)
  s.top:SetAllPoints()
  s.top:SetFrameLevel((s:GetFrameLevel() or 1) + 8)
  s.frame = s.top:CreateTexture(nil, "OVERLAY", nil, -1)
  s.frame:SetPoint("TOPLEFT", -3, 3)
  s.frame:SetPoint("BOTTOMRIGHT", 3, -3)
  s.frame:Hide()
end

-- Every font string the HUD owns, with its original font, so outlining can be undone.
local fontStrings = { modeText, warnText, bar.text, bar.gain, manaBar.text, manaBar.gain, hpBar.text, hud.energyBar.text }
for _, s in ipairs(allSlots) do
  fontStrings[#fontStrings + 1] = s.count; fontStrings[#fontStrings + 1] = s.label; fontStrings[#fontStrings + 1] = s.note
end
local origFont = {}

-- WildCHUD 0.1.2 (Druid HUD 2.4.9): Korbraga's ask (2026-11-08): "Is it possible to hide the "Caster/Bear/Cat" text?" The menu's Show form or spec name
-- box (/x formname); Wildshape never shows it (his rule).
function hud.applyLabel() modeText:SetShown(not theme.noLabel and (not db or db.formName ~= false)) end

local function applyTheme(name)
  theme = THEMES[name] or THEMES.plain
  hud.hpNudge = theme.wildshape and 1 or 0                  -- Druid HUD 2.4.6: room under the vine for the health bar
  panel:SetShown(theme.panel and true or false)
  hud.applyLabel()
  modeText:ClearAllPoints(); modeText:SetPoint("TOP", hud, "TOP", 0, -2 + (theme.stackOut or 0))
  hud.wsKey = false                                        -- Druid HUD: the next update re-places the art
  for _, b in ipairs({ bar, manaBar, comboBar, hpBar, hud.energyBar }) do
    b.fillKey = nil
    b.back:ClearAllPoints()
    if theme.backAtlas then
      b.back:SetAtlas(theme.backAtlas); b.back:SetVertexColor(1, 1, 1, 1)
      b.back:SetPoint("TOPLEFT", -1, 1); b.back:SetPoint("BOTTOMRIGHT", 1, -1)
    else
      local c = theme.barBack; b.back:SetColorTexture(c[1], c[2], c[3], c[4]); b.back:SetAllPoints()
    end
    if theme.frameAtlas then b.frame:SetAtlas(theme.frameAtlas); b.frame:Show() else b.frame:Hide() end
    b.edge:SetShown(theme.barEdge and true or false)
    b.rim:SetShown(theme.barEdge and true or false)
    local rc, ec = theme.rimColor or { 0.42, 0.42, 0.45, 1 }, theme.edgeColor or { 0, 0, 0, 0.95 }
    b.rim:SetColorTexture(rc[1], rc[2], rc[3], rc[4]); b.edge:SetColorTexture(ec[1], ec[2], ec[3], ec[4])
    if theme.barGloss then b.gloss:SetTexture(theme.barGloss); b.gloss:Show() else b.gloss:Hide() end
  end
  if hud.stance and hud.stance.skin then hud.stance.skin(theme) end   -- WildCHUD 0.2.16: the stance / aura bar follows the theme
  if hud.wst and hud.wst.skin then hud.wst.skin(theme) end   -- 0.2.26: native swing timer follows the theme
  if hud.castBars and hud.castBars.skin then hud.castBars.skin(theme) end   -- 0.2.26: native cast bars follow the theme
  paintBar(manaBar, 0)
  paintBar(hpBar, "health")
  if theme.comboTrim then
    for _, t in ipairs({ comboBar.trim, comboBar.trim2 }) do
      t:SetAtlas(theme.comboTrim)
      if t.SetTextureSliceMargins then pcall(t.SetTextureSliceMargins, t, 6, 6, 6, 6) end
    end
  end
  comboBar.trim:Hide(); comboBar.trim2:Hide(); comboBar.glow:Hide(); comboBar.aura:Hide()
  local ct = theme.comboAtlas or theme.barTex
  comboBar:SetStatusBarTexture(ct); comboBar.fillKey = ct
  local cg = comboBar.glow
  cg:ClearAllPoints()
  if theme.glowTex then
    cg:SetTexture(theme.glowTex); cg:SetBlendMode("ADD")
    cg:SetPoint("TOPLEFT", -10, 10); cg:SetPoint("BOTTOMRIGHT", 10, -10)
  else
    cg:SetColorTexture(1, 1, 1, 1); cg:SetBlendMode("BLEND")
    cg:SetPoint("TOPLEFT", -2, 2); cg:SetPoint("BOTTOMRIGHT", 2, -2)
  end
  for _, s in ipairs(allSlots) do
    s.glow:ClearAllPoints()
    if theme.glowTex then
      s.glow:SetTexture(theme.glowTex)
      s.glow:SetBlendMode("ADD")
      s.glow:SetPoint("TOPLEFT", -theme.glowPad, theme.glowPad)
      s.glow:SetPoint("BOTTOMRIGHT", theme.glowPad, -theme.glowPad)
    else
      s.glow:SetColorTexture(1, 1, 1, 1)
      s.glow:SetBlendMode("BLEND")
      s.glow:SetPoint("TOPLEFT", -2, 2)
      s.glow:SetPoint("BOTTOMRIGHT", 2, -2)
    end
    s.edge:SetShown(theme.iconEdge and true or false)
    if theme.iconFrame then
      s.frame:SetTexture(theme.iconFrame); s.frame:Show()
      local ic = theme.iconFrameTint
      if ic then s.frame:SetVertexColor(ic[1], ic[2], ic[3], 1) else s.frame:SetVertexColor(1, 1, 1, 1) end
    else s.frame:Hide() end
    local io = theme.iconOut or 3
    s.frame:ClearAllPoints(); s.frame:SetPoint("TOPLEFT", -io, io); s.frame:SetPoint("BOTTOMRIGHT", io, -io)
    -- His catch, 2026-10-08: "the words under each icon are eaten a little by the silver trim ... the words are
    -- uniformly framed to the icon and not the optional trim". The steel frame overhangs the icon by 3 px and
    -- draws above the label, so with a frame the label hangs from the frame's bottom edge, not the icon's.
    s.label:ClearAllPoints(); s.label:SetPoint("TOP", s, "BOTTOM", 0, theme.iconFrame and -((theme.iconOut or 3) + 1) or -1)
  end
  if hud.forgeFit then hud.forgeFit() end
  if hud.mirTheme then hud.mirTheme() end   -- 2.2.0: the mirrors' green rims follow the theme
  for _, fs in ipairs(fontStrings) do
    local ok, file, size, flags = pcall(fs.GetFont, fs)
    if ok and file then
      if not origFont[fs] then origFont[fs] = { file, size, flags } end
      local o = origFont[fs]
      pcall(fs.SetFont, fs, o[1], o[2], theme.outline and "OUTLINE" or o[3])
    end
  end
  for _, s in ipairs(allSlots) do hud.fitLabel(s) end   -- the reset above put long labels back to full size
end

-- 2026-11-26 [B]: each icon row has its own spacing. A player on Druid HUD's page: "Is it possible to adjust the spacing
-- between the icons on the middle and bottom bars individually?"; his pick, "One slider per row". db.gapTop, gapBottom
-- and gapUtil; a row with none set follows db.gap, the one setting before this (and what /chud gap N still sets for
-- every row), so nothing moves on update.
hud.ROWGAP = { top = "gapTop", bottom = "gapBottom", util = "gapUtil" }
hud.CLICKROW = { top = "clickTop", bottom = "clickBottom", util = "clickUtil" }   -- 0.2.10: click buttons on/off for each icon row
function hud.rowGap(piece)
  local k = hud.ROWGAP[piece]
  -- 2026-12-06 [B], his: Compact "should lock in the top/bottom row spacing": while it is on, each row's is the theme's
  -- (theme.compactRows); your own stay saved, and come back with Compact off
  local cr = hud.compactOn() and theme.compactRows
  if cr and cr[piece] then return cr[piece] end
  return (db and (k and db[k] or db.gap)) or GAP
end
-- "/chud gap top 4", "gap bottom -2", "gap util 8" (or "utility"): the row's piece and the number, or nil
function hud.gapRow(msg)
  local w, n = (msg or ""):lower():match("^%s*%S+%s+(%a+)%s+(%S+)")
  if w == "utility" then w = "util" end
  if not (w and hud.ROWGAP[w] and tonumber(n)) or (w == "util" and C.NO_UTIL) then return end
  return w, tonumber(n)
end

-- 2026-11-30 [B]: vertical spacing, one slider for the whole HUD. A player: "maybe you could add a setting for the
-- vertical spacing to make it a little more compact". His design, first for grimjaur (2026-11-12): "a diagonal slider
-- to pull the hud in and condense it ... we would use our current layout as the "end point""; now vertical only (the
-- rows have their own sideways spacing), and the names "simply vanish when their space is occupied, naturally
-- integrating all outcomes into one system". db.squeeze 0..1 (nil: 1, today's layout). Each socket's height (E.tops)
-- slides from today's toward its tight end (hud.tightH); the frame shrinks round its centre by what they gave up.
function hud.squeezeK()
  local v = db and tonumber(db.squeeze)
  return v and math.max(0, math.min(1, v)) or 1
end
-- 2026-12-05 [B], his look at 0%: "at 0% spacing there is a gap between the top row of icons and the resource bars",
-- "plain only has conflicts because fitting is limited to our trimmed variants, plain was not considered yet", and
-- Wildshape "has some overlap". The tight end was each part plus 6, the bars counted with the stock mana row even
-- where nothing is drawn there (the main bar is mana, or the class has none): 19-21 units of nothing under the bars.
-- Now each part ends at what it draws (hud.contentH: the bars down to the last that shows) plus the theme's own gap
-- to the part under it (hud.fitGap). Wildshape's bars keep their height: the art hangs the top row 14 under them.
function hud.contentH()
  local mana = hud.manaDrawn   -- settled by update, after the layout pass (see there)
  if mana == nil then mana = hud.manaOn end
  local bars = (hud.stackBottom or 43) + (mana and hud.manaStep or 0) - 16
  return { bars = bars, top = ICON, util = SMALL, bottom = SMALL }
end
-- 2026-12-06 [B], his look in game at the fit: "the only one with a gap still between the top row of icons and the
-- resource bars is wildshape". Wildshape's bars kept the art's full hang (14, from the pendants cut in 2.1.13). What hangs
-- under the bars is only the trim strip (12 tall, its top 2 - wsSillLift under them); how far each form's strip visibly
-- reaches below its top (alpha over 40 of 255; dev\vspace_fix_tools\ws_rim.py) is its rim. His 12-05 clip of the Night
-- Elf trim agrees (the purple rim ends 6.15 under the bars). So the race trims' top row comes up 3-5; cat, bear, resto
-- and balance (rims 10.3-12.9) stay at the hang.
hud.wsRimDepth = { nightelf = 6.75, tauren = 6.94, skyborne = 5.63, cat = 10.12, bear = 8.25, balance = 10.88, resto = 10.88 }
function hud.barsReach()   -- how far the bars, or the art under them, draw past the bars' bottom
  local f = theme.wildshape and hud.wsForm
  local d = f and hud.wsRimDepth[f]
  if d then return 2 - (hud.wsSillLift[f] or 0) + d end
  return theme.reachBars or 0
end
-- the room between a part and the next: neither one's frame on the other's, nor a lit glow on the other's icon
-- (fitFrames: on its frame)
function hud.fitGap(p, nxt)
  local k = (p == "bars" or nxt == "bars") and "bars" or (nxt == nil or nxt == "warn") and "warn" or "rows"
  local set = theme.fit and theme.fit[k]   -- 2026-12-06: a theme's own gap, his tuned values (THEMES.wildshape)
  if set then return set end
  local fr, gl = theme.reachFrame or 3, theme.reachGlow or 8.5
  if theme.fitFrames then gl = fr end
  local function reach(q)   -- a part's frame and glow reach (the bars: their rim or housing)
    if q == "bars" then local b = hud.barsReach(); return b, b end
    if q == "top" or q == "util" or q == "bottom" then return fr, gl end
    return 0, 0   -- the warning line, or nothing under the last part
  end
  local pf, pg = reach(p)
  local nf, ng = reach(nxt)
  return math.max(pg + nf, pf + ng) + 1
end
function hud.tightH(order)
  local c, t = hud.contentH(), {}
  local hang = theme.wildshape and not hud.barHidden("art") and not hud.wsRimDepth[hud.wsForm or ""]   -- 2026-12-06: a known form fits its rim
  for i, p in ipairs(order) do
    -- 2026-12-06: Wildshape draws the rows hud.wsLift over their sockets (the hang's 14), so the bars' socket keeps it
    local lift = p == "bars" and hud.wsLift or 0
    if c[p] and not (p == "bars" and hang) then t[p] = math.ceil(c[p] + hud.fitGap(p, order[i + 1]) + lift) end
  end
  return t
end
-- 2026-12-01 [B]: Compact, one box on the menu. His: "a clever option to help people who are lazy and dont want to
-- use edit", "a compact mode thats just a fixed size". Names off and the rows drawn in, one fixed look per theme: one
-- value "would look roomy in Plain and cramped in the glow themes" (his: "Absolutely. Nail on the head"), so each gap
-- comes from what the theme draws past its content (measured in the mock, UI units): reachFrame, an icon's frame;
-- reachGlow, a lit glow; reachBars, the bars' rim or housing round them. His pick of three looks, B: a lit glow reaches
-- the next part's frame, never its icon. Edit mode's Vertical spacing and Nametags wait while it is on.
-- 2026-12-06 [B]: the slider fit (12-05) took those gaps over for the slider's tight end (hud.fitGap, with his T rule as
-- fitFrames); his words at that look: "Vertical slider is good now. Compact checks out also". So Compact is now that
-- end, held (E.tops), with no gap code of its own.
-- 2026-12-02, his: "Wildshape should just not offer compact mode. it can be scaled down if they wish. We would have to
-- readapt the bars. Future update for sure." So never in Wildshape; db.compact stays for the other themes.
function hud.compactOn() return db and db.compact and not theme.wildshape and true or false end
-- A row's names hide while its socket is shorter than its icons and a name: the next part sits where they were
function hud.namesCovered(piece)
  if hud.compactOn() then return true end   -- 2026-12-01: Compact has no names
  if not piece or hud.squeezeK() >= 1 then return false end
  local E = hud.edit
  if E.pieceFloat(piece) then return false end   -- an unsocketed row has nothing under it
  local _, h = E.tops(E.stack())
  return h[piece] < (piece == "top" and ICON or SMALL) + hud.nameSize() + 6   -- a name, 1 px under its icon, and the next row's glow
end
-- 2026-12-05: a friend's name (Innervate, Oath of Light) sits 2 over its icon, under the part above. It hides where
-- the slider leaves it no room there (that part's frame or rim, and its names while they show), as names do. His
-- 12-02 shot: Innervate's "Test Player" lay over the top row at 0%.
hud.NOTE_H = 10   -- GameFontHighlightSmall
function hud.noteCovered(piece)
  if hud.compactOn() then return true end   -- Compact has no friend's names either (its 2026-12-02 rule)
  if not piece or hud.squeezeK() >= 1 then return false end
  local E = hud.edit
  if E.pieceFloat(piece) then return false end
  local order, prev = E.stack(), nil
  for i, p in ipairs(order) do if p == piece then prev = order[i - 1] end end
  if not prev or prev == "warn" then return false end   -- the warning line's socket never tightens
  local _, h = E.tops(order)
  local room = h[prev] - (hud.contentH()[prev] or 0) - (prev == "bars" and hud.wsLift or 0)   -- (Wildshape's rows sit wsLift up)
  local reach = prev == "bars" and hud.barsReach() or (theme.reachFrame or 3)
  local names = prev ~= "bars" and db.nametags ~= false and not hud.namesCovered(prev)
  return room < reach + (names and 1 + hud.nameSize() or 0) + 2 + hud.NOTE_H + 1
end

-- 2026-12-02 [B]: Compact is a small rectangle (his: "normalize the health bar to the length of the rest of the hud.
-- Were trying to make compact a small rectangle"). The bars take the width of the widest row that is socketed and
-- shown (layoutRow keeps each row's), never under COMPACT_BARS_MIN so the numbers fit, and the combo row's dividers
-- follow. Compact off: 300, as always.
hud.COMPACT_BARS_MIN = 150
function hud.fitBars()
  local w = 300
  if hud.compactOn() then
    local widest
    for _, list in ipairs({ slots, rowSlots, utilSlots }) do
      local p = list.piece
      if list.compactW and not barHidden(p) and not (hud.edit.pieceFloat and hud.edit.pieceFloat(p)) then
        widest = math.max(widest or 0, list.compactW)
      end
    end
    if widest then w = math.max(hud.COMPACT_BARS_MIN, math.floor(widest + 0.5)) end
  end
  if hud.barsW == w then return end
  hud.barsW = w
  for _, b in ipairs({ hpBar, bar, manaBar, comboBar, hud.energyBar }) do b:SetWidth(w) end
  for i, t in ipairs(comboBar.dividers) do
    t:ClearAllPoints()
    t:SetPoint("TOP", comboBar, "TOPLEFT", i * w / 5, 0)
    t:SetPoint("BOTTOM", comboBar, "BOTTOMLEFT", i * w / 5, 0)
  end
  if hud.layoutComboPips then hud.layoutComboPips() end
  if hud.forgeFit then hud.forgeFit() end
end

local function layoutRow(list, n, size, y, minGap)
  -- 2.1.17: a labelled row (minGap, at the default spacing) moves with the spacing setting by the
  -- same amount as the top row. His report: "the icon spacing only works for the 1 minute
  -- cooldown abilitys not the long cd ones". 2.1.19: no floor; tight settings overlap the
  -- labels, the player's call (as Bartender4 allows negative spacing). 2026-11-26: the row's own spacing.
  local set = hud.rowGap(list.piece)
  local extra = math.max(0, set - GAP)   -- spacing beyond the default, given to the labels
  local GAP = minGap and (minGap + set - GAP) or set
  -- 2026-12-02: Compact has no labels, so a labelled row gives up their room: its own number, never closer than
  -- touching (a number picked to sit 2 apart with labels would overlap without them)
  if minGap and hud.compactOn() then GAP = math.max(set, 0) end
  -- 2.4.1: an unsocketed icon sits where it was left (its centre, container units); the row closes up around it
  local float, socketed = hud.iconFloat, 0
  local covered = hud.namesCovered(list.piece)   -- 2026-11-30: vertical spacing
  local noteHid = hud.noteCovered(list.piece)   -- 2026-12-05: a friend's name
  for i = 1, n do if not (float and float(list[i].def)) then socketed = socketed + 1 end end
  local width = socketed * size + (socketed - 1) * GAP
  list.compactW = socketed > 0 and width or nil   -- 2026-12-02: Compact's bars take the widest row's width
  local left = -width / 2
  local bx, by = 0, 0
  if hud.layoutOff then bx, by = hud.layoutOff("bars") end
  list.rowY, list.rowSize = y, size   -- 2.4.1: an empty row still has a box there in edit mode
  local j = 0
  for i = 1, n do
    local ox, oy = hud.layoutRel(list.piece)
    local f = float and float(list[i].def)
    if not f then j = j + 1 end
    if list[i] ~= (hud.edit and hud.edit.dragIcon) then   -- 2.4.1: an icon pulled out stays on the cursor
      list[i]:ClearAllPoints()
      if f then list[i]:SetPoint("CENTER", hud, "TOP", f[1] - bx, f[2] - by)
      else list[i]:SetPoint("TOPLEFT", hud, "TOP", left + (j - 1) * (size + GAP) + ox, y + oy) end
    end
    -- 2.4.0, his: "make the words actually respond to their available space like if they increase icon
    -- spacing it shows the full words". A label is its stock width at the default spacing and widens
    -- by every pixel of spacing added beyond it; tighter spacing keeps the stock width.
    local s = list[i]
    local w = math.max(size + 14 + extra, s.def and s.def.labelBox or 0)
    if s.labelW ~= w then s.labelW = w; s.label:SetWidth(w); hud.fitLabel(s) end
    s.namesCovered = covered
    s.label:SetShown(db.nametags ~= false and not covered)   -- the Nametags option, on every layout pass
    if s.note then s.note:SetShown(not noteHid) end
  end
  hud.fitBars()
end

local function applyPosition()
  hud:ClearAllPoints()
  local bx, by = 0, 0
  if hud.layoutOff then bx, by = hud.layoutOff("bars") end
  local x, y = db.x, db.y
  if hud.spot then x, y = hud.spot() end   -- 2.4.1: this form's own container spot, when it has one
  hud:SetPoint("CENTER", UIParent, "CENTER", x + bx, y + by)
  hud:SetScale(db.scale)
end

local testUntil = 0   -- the Test lights the display until then

---------------------------------------------------------------------------------------------
-- 0.1.3 (2026-10-21 [B]), his: "clearcasting should behave the same as druid which has clearcasting also". Druid
-- HUD's Clearcasting, for Elemental Focus (16164: a 10% chance on a Fire, Frost or Nature damage spell; its buff 16246
-- makes the next elemental damage spell cost no mana, one charge, 15 s; Forever's data, wago DB2 70450):
--   - WildCHUD 0.2.12: WildCHUD draws no Clearcasting proc overlay of its own. The bundled SpellActivationOverlay
--     draws all proc overlays for every class (Druid Omen of Clarity and Shaman Elemental Focus included);
--   - in combat, where the aura can be hidden, it's read from the spell costs (below) for the Plain icon and the timer;
--   - "Track Clearcasting procs" in the menu (/chud overlay on|off) switches the HUD tracking off or on.
-- Not ported: Omen of Clarity's 10 s internal cooldown icon. Elemental Focus has none in Forever's data
-- (SpellAuraOptions: no ProcCategoryRecovery; Omen of Clarity's is 10000 ms).
---------------------------------------------------------------------------------------------
hud.cc = { base = {} }
function hud.cc.show() end
function hud.cc.hide() end

-- Clearcasting in combat (Druid HUD's way). It procs mid-fight, so there is no earlier reading to remember, and the
-- aura can be hidden. Spell costs are never secret (GetSpellPowerCost carries no secret flag in Forever's docs), and
-- Clearcasting makes the next elemental damage spell cost nothing: when every one of them that has shown a real cost
-- reads 0, Clearcasting is up. It is timed 15 s from when it is first seen, and ends when the cost comes back. The
-- probes are the spells its buff touches (16246's class mask in Forever's SpellClassOptions, 70450). Maelstrom Weapon
-- at five makes only Lightning Bolt free, so it never reads as Clearcasting: the other probes still cost.
hud.cc.PROBES = C.CC_PROBES or {}
-- WildCHUD 0.1.0 (Druid): the saved names of what the HUD has seen, the class file's when it has its own (Druid HUD's
-- omenSeen; a stacks slot's in C.STACKS_SEEN_KEY, Eclipse's eclipseSeen), so that add-on's saved table means the same
hud.CC_SEEN = C.CC_SEEN or "ccSeen"
hud.cc.COMBO = (Enum and Enum.PowerType and Enum.PowerType.ComboPoints) or 4   -- Druid HUD: a finisher's points aren't a cost   -- the class file's (Shaman HUD: the spells Elemental Focus's buff touches)
function hud.cc.costOf(name)
  local ok, list = pcall(C_Spell.GetSpellPowerCost, LOC.loc(name))
  if not ok or type(list) ~= "table" or secret(list) then return nil end
  local total
  for _, c in ipairs(list) do
    if type(c) == "table" and plain(c.type) ~= nil and plain(c.type) ~= hud.cc.COMBO then
      local n = plain(c.cost)
      if n then total = (total or 0) + n end
    end
  end
  return total
end
-- true: free costs seen (Clearcasting); false: normal costs; nil: nothing to go on. A zero only counts when there is
-- proof it is not simply a free spell: that spell has been seen at a real cost (collected in and out of combat), or
-- Clearcasting itself was read for real before the aura went hidden (seenAt).
function hud.cc.byCost()
  local C = hud.cc
  local now = GetTime()
  if C.costAt and now - C.costAt < 0.1 then return C.costVal end
  local zero, paid, proven = 0, 0, false
  for _, n in ipairs(C.PROBES) do
    if known[n] then
      local c = C.costOf(n)
      if c and c > 0 then C.base[n] = c; paid = paid + 1
      elseif c == 0 then zero = zero + 1; if C.base[n] then proven = true end end
    end
  end
  local res
  if paid > 0 then res = false
  elseif zero > 0 and (proven or C.seenAt) then res = true
  else res = nil end
  C.costAt, C.costVal = now, res
  return res
end
function hud.cc.fromCost()
  local C = hud.cc
  local on = C.byCost()
  if on then
    C.seenAt = C.seenAt or GetTime()
    if GetTime() - C.seenAt < 15 then return { duration = 15, expirationTime = C.seenAt + 15 } end
    return nil
  end
  if on == false then C.seenAt = nil end
  return nil
end
-- The Plain icon shows once Elemental Focus is learned, or a proc has been seen (db.ccSeen), as Druid HUD's waits for
-- Omen of Clarity.
function hud.ccKnown()
  if not C.clearcasting then return false end
  -- Druid HUD: Omen of Clarity is in the spellbook (known); Elemental Focus is a passive talent (talents)
  return known[C.CC_TALENT] or (hud.talents and (hud.talents[C.CC_TALENT] or 0) > 0) or (db and db[hud.CC_SEEN]) or false
end

---------------------------------------------------------------------------------------------
-- Reading auras and cooldowns without tripping on secret values.
--
-- On Forever, in combat, most auras are secret to addons, and GetAuraDataBySpellName is
-- flagged RequiresNonSecretAura: for a secret aura it returns nothing at all, which looks
-- exactly like "not there". That is why debuffs on the target went dark in fights. So the
-- lookup tries three ways in turn:
--   1. by name (works whenever the aura is not secret, e.g. out of combat);
--   2. walking your own auras on the unit (GetUnitAuras) and matching the name, or the
--      spell ID's name, wherever those fields are readable;
--   3. by aura instance: when a new aura of yours lands on the target just after you cast a
--      spell, that instance is remembered as that spell (needs readable instance IDs).
-- Timers go through Blizzard's duration objects (GetAuraDuration, GetSpellCooldownDuration
-- into SetCooldownFromDurationObject), which the Cooldown widget accepts from addons even
-- when the numbers inside are secret; plain SetCooldown refuses secret numbers from addons.
---------------------------------------------------------------------------------------------
local tracked = {}      -- aura instance ID on the target -> spell name, from cast pairing
local lastCast = nil    -- { name =, t = } of your last successful cast

local function spellNameOf(id)
  id = plain(id)
  if not id then return nil end
  local n
  pcall(function() n = C_Spell.GetSpellName(id) end)
  return LOC.en(plain(n))
end

local function scanAuras(unit, filter, name)
  if not C_UnitAuras or not C_UnitAuras.GetUnitAuras then return nil end
  -- 0.2.14: one aura list per unit and filter per frame. Several slots read the same list in one update.
  local now = GetTime()
  local key = unit .. "|" .. filter
  local cache = hud.scanCache or {}
  hud.scanCache = cache
  local e = cache[key]
  local list
  if e and e.at == now then
    list = e.list
  else
    local ok
    ok, list = pcall(C_UnitAuras.GetUnitAuras, unit, filter)
    if not ok or type(list) ~= "table" then list = nil end
    cache[key] = { at = now, list = list }
  end
  if not list then return nil end
  for _, aura in ipairs(list) do
    if type(aura) == "table" then
      if LOC.en(plain(aura.name)) == name or spellNameOf(aura.spellId) == name then return aura end
      local id = plain(aura.auraInstanceID)
      if id and unit == "target" and tracked[id] == name then return aura end
    end
  end
end

local function readAura(unit, filter, name)
  if C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName then
    local ok, r = pcall(C_UnitAuras.GetAuraDataBySpellName, unit, LOC.loc(name), filter)
    if ok and r then hud.mirLearn(name, r); return r end   -- 2.2.0: its spell ID, for the mirrors
  end
  local a = scanAuras(unit, filter, name)
  if a then hud.mirLearn(name, a); return a end
  -- 2.4.4: no AuraUtil.ForEachAura fallback. While Edit Mode is open AuraUtil reads Blizzard's sample-aura
  -- provider, which builds its sample auras once, on first use (EditModeAuraDataProvider.lua:39). Opening Edit
  -- Mode fires UNIT_AURA at once, so the HUD built them under its own taint, and every party frame that read
  -- them was tainted until /reload. The C_UnitAuras reads above never touch that provider.
  return nil
end

---------------------------------------------------------------------------------------------
-- Buff memory: your own buffs through combat.
--
-- In combat Forever hides most of your own buffs from addons too (Mark of the Wild and
-- Thorns went dark, 2026-09-28; Clearcasting stays readable). Out of combat their real
-- timers can be read, so each read is remembered, and while auras are hidden a buff the
-- HUD last saw is carried on its remembered timer until that runs out. Casting one of them
-- on yourself in combat starts a fresh memory from the spell's tooltip. Out of combat the
-- real answer always replaces the memory, present or absent. Blind spot: a buff removed
-- early in combat (dispelled, clicked off, Nature's Grasp spent) counts on to its end.
---------------------------------------------------------------------------------------------
local buffMemory = {}   -- name -> { exp =, dur =, count = }

local function aurasHidden()
  -- 0.2.14: the answer is kept for one frame; one update asks it many times.
  local now = GetTime()
  if hud.auraHidAt == now then return hud.auraHidVal end
  local C = C_Secrets
  local v
  if C and C.ShouldAurasBeSecret then
    local ok, h = pcall(C.ShouldAurasBeSecret)
    if ok then h = plain(h); if h ~= nil then v = h end end
  end
  if v == nil then v = (InCombatLockdown and InCombatLockdown()) and true or false end
  hud.auraHidAt, hud.auraHidVal = now, v
  return v
end

local function remember(name, a)
  local dur, exp = plain(a.duration), plain(a.expirationTime)
  if dur == nil or exp == nil then return end
  if dur <= 0 or exp <= 0 then exp, dur = math.huge, 0 end
  buffMemory[name] = { exp = exp, dur = dur, count = plain(a.applications) }
end

local function findAura(unit, filter, name)
  local r = readAura(unit, filter, name)
  if unit ~= "player" or filter ~= "HELPFUL" then return r end
  if r then
    remember(name, r)
    -- 0.1.3 (Druid HUD): a proc already running when combat starts keeps its real start time, so the burn does not
    -- restart from full when the cost read takes over.
    if C.clearcasting and name == "Clearcasting" then
      local d, e = plain(r.duration), plain(r.expirationTime)
      if d and e and d > 0 then hud.cc.seenAt = e - d end
    end
    return r
  end
  if not aurasHidden() then
    buffMemory[name] = nil
    if C.clearcasting and name == "Clearcasting" then hud.cc.seenAt = nil end
    return nil
  end
  if C.clearcasting and name == "Clearcasting" then return hud.cc.fromCost() end   -- Shaman HUD 0.1.3
  local m = buffMemory[name]
  if not m then return nil end
  if GetTime() >= m.exp then buffMemory[name] = nil; return nil end
  if m.exp == math.huge then return { duration = 0, expirationTime = 0, applications = m.count } end
  return { duration = m.dur, expirationTime = m.exp, applications = m.count }
end

local function findAnyAura(unit, filter, def)
  if def.ppOn then   -- Paladin HUD 0.1.3: a PallyPower assignment, and only it (or its Greater form) counts
    for _, n in ipairs(hud.pp.accept(def.ppOn)) do
      local a = findAura(unit, filter, n)
      if a then return a end
    end
    return nil
  end
  local a = findAura(unit, filter, def.name)
  if a or not def.alt then return a end
  for _, n in ipairs(def.alt) do
    a = findAura(unit, filter, n)
    if a then return a end
  end
end

local function glow(s, r, g, b, a)
  if r then
    local t = theme and theme.glowColor
    if t then r, g, b = r * t[1], g * t[2], b * t[3] end
    s.glow:SetVertexColor(r, g, b, a or 0.9); s.glow:Show()
  else s.glow:Hide() end
end

local function durationObjectCooldown(cd, obj)
  if obj and cd.SetCooldownFromDurationObject then
    return (pcall(cd.SetCooldownFromDurationObject, cd, obj))
  end
  return false
end

local function showAura(s, aura, unit)
  if aura then
    s.icon:SetDesaturated(false)
    s:SetAlpha(1)
    local duration, expiration = aura.duration, aura.expirationTime
    if secret(duration) or secret(expiration) then
      local done = false
      local id = plain(aura.auraInstanceID)
      if id and unit and C_UnitAuras and C_UnitAuras.GetAuraDuration then
        local ok, obj = pcall(C_UnitAuras.GetAuraDuration, unit, id)
        if ok then done = durationObjectCooldown(s.cd, obj) end
      end
      if not done and s.cd.SetCooldownFromExpirationTime then
        done = (pcall(s.cd.SetCooldownFromExpirationTime, s.cd, expiration, duration))
      end
      if not done then s.cd:Clear() end
    elseif duration and expiration and duration > 0 then
      s.cd:SetCooldown(expiration - duration, duration)
    else
      s.cd:Clear()
    end
    local n = plain(aura.applications)
    if not (n and n > 1) then n = plain(aura.charges) end   -- Mage HUD 0.1.2: charges, as Combustion's crits left
    s.count:SetText((n and n > 1) and n or "")
  else
    s.icon:SetDesaturated(true)
    s:SetAlpha(0.35)
    s.cd:Clear()
    s.count:SetText("")
  end
end

local function showCooldown(s, name)
  local ok, info = pcall(C_Spell.GetSpellCooldown, LOC.loc(name))
  if not ok or not info then
    s:SetAlpha(0.35); s.cd:Clear(); return
  end
  local start, duration = info.startTime, info.duration
  local onCd = false
  if secret(start) or secret(duration) then
    -- Secret cooldown: hand Blizzard's duration object to the widget. Whether it is running
    -- is asked of the object; if even that is secret, leave the icon undimmed.
    local okD, obj = pcall(C_Spell.GetSpellCooldownDuration, LOC.loc(name), true)
    if okD and durationObjectCooldown(s.cd, obj) then
      local z
      pcall(function() z = obj:IsZero() end)
      onCd = (plain(z) == false)
    else
      s.cd:Clear()
    end
  elseif duration and duration > 1.5 then
    s.cd:SetCooldown(start, duration)
    onCd = true
  else
    s.cd:Clear()
  end
  s.icon:SetDesaturated(onCd)
  s:SetAlpha(onCd and 0.7 or 1)
  s.count:SetText("")
  return onCd
end

---------------------------------------------------------------------------------------------
-- Cast pairing: an aura of yours that lands on the target within a second of your cast is
-- remembered as that spell, by its instance ID (see the aura notes above).
---------------------------------------------------------------------------------------------
-- The aura can land a moment before or after the cast event, so arrivals of yours that
-- came first wait here briefly for the cast that explains them.
local pending = {}      -- aura instance ID -> arrival time, not yet paired

local function onCast(spellID)
  local name = spellNameOf(spellID)
  if not name then return end
  local now = GetTime()
  lastCast = { name = name, t = now }
  for id, t in pairs(pending) do
    if now - t < 1.0 and not tracked[id] then tracked[id] = name end
    pending[id] = nil
  end
end

local function onTargetAura(info)
  if type(info) ~= "table" or secret(info) then return end
  if plain(info.isFullUpdate) then wipe(tracked) end
  local removed = plain(info.removedAuraInstanceIDs)
  if type(removed) == "table" then
    for _, id in ipairs(removed) do id = plain(id); if id then tracked[id] = nil end end
  end
  local added = plain(info.addedAuras)
  if type(added) ~= "table" then return end
  for _, aura in ipairs(added) do
    if type(aura) == "table" then
      local id = plain(aura.auraInstanceID)
      local mine
      if id and C_UnitAuras and C_UnitAuras.IsAuraFilteredOutByInstanceID then
        pcall(function() mine = (plain(C_UnitAuras.IsAuraFilteredOutByInstanceID("target", id, "HARMFUL|PLAYER")) == false) end)
      end
      local recent = lastCast and (GetTime() - lastCast.t) < 1.0
      if id and mine and not tracked[id] then
        if recent then tracked[id] = lastCast.name else pending[id] = GetTime() end
      end
    end
  end
end

---------------------------------------------------------------------------------------------
-- Cast timers: what the HUD shows for your debuffs on an enemy while in combat.
--
-- In combat Forever refuses every aura query on the target from addon code ("Auras cannot
-- be accessed when secret while tainted", measured 2026-09-28), and even the UNIT_AURA
-- payload arrives secret. What stays readable is your own successful casts and your
-- target's GUID. So, as vanilla-era addons did before debuff timers existed: when you cast
-- a tracked debuff on your target and the target's auras change within half a second (the
-- sign it landed; a resist changes nothing), a timer starts for that spell on that mob,
-- running for the spell's own listed duration, read from its tooltip so ranks come out
-- right. Timers are kept per mob, so switching away and back keeps them. Blind spots: an
-- early break (Roots on damage), a dispel, or another druid's overwrite; the timer then
-- runs out on schedule. Out of combat the real aura is readable again and wins.
---------------------------------------------------------------------------------------------
local DEBUFFS = {}      -- names of every debuff slot, filled from MODES
for _, mode in pairs(MODES) do
  for _, list in ipairs({ mode.slots, mode.util or {}, mode.long or {} }) do   -- 0.3.0: the utility row too
    for _, def in ipairs(list) do
      if def.kind == "debuff" or def.kind == "debuffcd" then
        DEBUFFS[def.name] = true
        for _, n in ipairs(def.alt or {}) do DEBUFFS[n] = true end   -- WildCHUD 0.1.0 (Warlock): a slot of several (the curses)
      end
    end
  end
end

-- Used only when a tooltip gives no duration (the class's file: Forever's SpellDuration rows).
local FALLBACK_DURATION = C.FALLBACK_DURATION

local durationCache = {}
local function spellDuration(spellID, name)
  if durationCache[spellID] then return durationCache[spellID] end
  local d
  local desc
  pcall(function() desc = C_Spell.GetSpellDescription(spellID) end)
  desc = plain(desc)
  -- 0.1.0: a finisher's length by combo point ("Lasts longer per combo point: 1 point : 9 sec ... 5 points: 21 sec");
  -- the points are the ones you had when the cast was sent (hud.sentCP). Never cached: the next cast may differ.
  local perCP = C.CP_FALLBACK and hud.cpDuration(desc, name)   -- a class with finishers (its file's CP_FALLBACK)
  if perCP then return perCP end
  if type(desc) == "string" then
    -- The last "N sec" or "N min" in the text is the effect's length ("... over 12 sec.",
    -- "Lasts 40 sec.", "... up to 27 sec.").
    for n, unit in desc:gmatch("(%d+%.?%d*)%s*(%a+)") do
      local u = unit:lower()
      if u == "sec" or u == "seconds" or u == "second" or u == "sek" then d = tonumber(n)
      elseif u == "min" or u == "minutes" or u == "minute" then d = tonumber(n) * 60 end
    end
  end
  d = d or FALLBACK_DURATION[name]
  if d then durationCache[spellID] = d end
  return d
end

-- 0.1.0: the per-point lengths (1-5) out of a finisher's tooltip, or Forever's own when it can't be read; nil for a
-- spell that doesn't scale. Each "N point(s)" segment's last "X sec" is its length (Rupture: "... over 8 secs").
hud.CP_FALLBACK = C.CP_FALLBACK or {}   -- the class's file (Rogue HUD's Slice and Dice, Rupture, Venom, Kidney Shot)
hud.cpDuration = function(desc, name)
  local t
  if type(desc) == "string" and desc:find("%d+ points?%s*:") then
    t = {}
    local marks = {}
    for at, n in desc:gmatch("()(%d+) points?%s*:") do marks[#marks + 1] = { at = at, n = tonumber(n) } end
    for i, m in ipairs(marks) do
      local seg = desc:sub(m.at, marks[i + 1] and marks[i + 1].at - 1 or #desc)
      local v
      for x, unit in seg:gmatch("(%d+%.?%d*)%s*(%a+)") do
        local u = unit:lower()
        if u:find("^sec") then v = tonumber(x) elseif u:find("^min") then v = tonumber(x) * 60 end
      end
      if m.n and v then t[m.n] = v end
    end
    if next(t) == nil then t = nil end
  end
  t = t or hud.CP_FALLBACK[name]
  if not t then return nil end
  local cp = hud.sentCP or 5
  return t[math.max(1, math.min(5, cp))] or t[5]
end

local castTimers = {}   -- target GUID -> spell name -> { start =, duration = }
local pendingCast       -- { name =, spellID =, guid =, t = } awaiting the landing sign
local lastTargetAuraAt = 0

local function startTimer(c)
  local d = spellDuration(c.spellID, c.name)
  if not d or not c.guid then return end
  castTimers[c.guid] = castTimers[c.guid] or {}
  castTimers[c.guid][c.name] = { start = c.t, duration = d }
end

local HOTS = {}         -- names of every heal-over-time slot
for _, mode in pairs(MODES) do
  for _, list in ipairs({ mode.slots, mode.util or {}, mode.long or {} }) do   -- 0.3.0: the utility row too
    for _, def in ipairs(list) do
      if def.kind == "hot" then HOTS[def.name] = true end
    end
  end
end

local function onDebuffCast(spellID)
  local name = spellNameOf(spellID)
  if not name or not (DEBUFFS[name] or HOTS[name]) then return end
  local guid = plain(UnitGUID("target"))
  if not guid then return end
  -- Debuffs go on enemies, heals over time on friends; anything else went elsewhere.
  if DEBUFFS[name] and not plain(UnitCanAttack("player", "target")) then return end
  if HOTS[name] and not plain(UnitIsFriend("player", "target")) then return end
  local c = { name = name, spellID = plain(spellID), guid = guid, t = GetTime() }
  if c.t - lastTargetAuraAt < 0.3 then
    startTimer(c)          -- the aura change came first
  else
    pendingCast = c        -- wait up to half a second for it
  end
end

local function onTargetAuraChanged()
  local now = GetTime()
  lastTargetAuraAt = now
  if pendingCast and now - pendingCast.t < 0.5 then
    startTimer(pendingCast)
  end
  pendingCast = nil
end

local function castTimerFor(name)
  local guid = plain(UnitGUID("target"))
  local t = guid and castTimers[guid] and castTimers[guid][name]
  if not t then return nil end
  if GetTime() >= t.start + t.duration then castTimers[guid][name] = nil; return nil end
  return t
end
-- WildCHUD 0.1.0 (Warlock): a debuff slot of several names (alt: the curses, the banes) takes the newest of your cast
-- timers among them, and says whose it is.
hud.debuffTimer = function(def)
  local best, bname
  for i = 0, #(def.alt or {}) do
    local n = i == 0 and (def.base or def.name) or def.alt[i]
    local t = castTimerFor(n)
    if t and (not best or t.start > best.start) then best, bname = t, n end
  end
  return best, bname
end

local function tidyCastTimers()
  if not pendingCast and next(castTimers) == nil then return end
  local now = GetTime()
  if pendingCast and now - pendingCast.t >= 0.5 then pendingCast = nil end
  if plain(UnitIsDead("target")) then
    local guid = plain(UnitGUID("target"))
    if guid then castTimers[guid] = nil end
  end
  for guid, list in pairs(castTimers) do
    for name, t in pairs(list) do
      if now >= t.start + t.duration then list[name] = nil end
    end
    if next(list) == nil then castTimers[guid] = nil end
  end
end

---------------------------------------------------------------------------------------------
-- Buffs you cast in combat, where your own auras are hidden: a buff of yours cast on yourself
-- starts a remembered timer from its tooltip (UNIT_SPELLCAST_SENT carries the name you cast at).
-- Every warrior buff the HUD shows lands on you (the shouts reach your party and you), so all of
-- them count as self-cast (SELF_ONLY).
---------------------------------------------------------------------------------------------
local sentTargets = {}   -- castGUID -> target name as sent (may be secret)

local function isMyName(n)
  if n == nil or secret(n) then return false end
  if n == "" then return true end
  local base = n:match("^([^%-]+)") or n
  local mine = { plain(UnitName("player")) }
  pcall(function() local a, b = UnitNameUnmodified("player"); mine[#mine + 1] = plain(a); if plain(a) and plain(b) then mine[#mine + 1] = plain(a) .. " " .. plain(b) end end)
  for _, m in ipairs(mine) do if m == n or m == base then return true end end
  return false
end

local function onSpellSent(target, castGUID)
  local g = plain(castGUID)
  if g then sentTargets[g] = target == nil and "" or target end
  -- 0.1.0: the points a finisher is about to spend, before the server takes them (SUCCEEDED may already read 0).
  -- Combo points read plain on Forever (Druid HUD's Feral Helper, 2026-10-01); a secret count leaves the last one.
  if C.CP_FALLBACK then pcall(function()   -- a class with finishers
    local cp = GetComboPoints and GetComboPoints("player", "target")
    if not secret(cp) and type(cp) == "number" and cp > 0 then hud.sentCP = cp end
  end) end
end

local SELF_ONLY = C.SELF_ONLY   -- buffs only ever on you (the class's file)
local SELF_BUFFS = {}   -- every buff on you the HUD shows
for _, mode in pairs(MODES) do
  for _, list in ipairs({ mode.slots, mode.util or {}, mode.long or {} }) do   -- 0.3.0: the utility row too
    for _, def in ipairs(list) do
      if def.kind == "buff" or def.kind == "active" then SELF_BUFFS[def.name] = true end
    end
  end
end
for _, def in ipairs(hud.racial) do   -- 2026-11-12: this race's racials, should one be added
  if def.kind == "active" then SELF_BUFFS[def.name] = true end
  if def.kind == "buff" then SELF_BUFFS[def.name] = true end
end
-- A heal over time on yourself is a buff on you like any other (1.4.1: he self-casts
-- while leveling, with no target or an enemy targeted).
for name in pairs(HOTS) do SELF_BUFFS[name] = true end
for _, def in ipairs(BUFFROW) do
  SELF_BUFFS[def.name] = true
  for _, n in ipairs(def.alt or {}) do SELF_BUFFS[n] = true end
end

local function onSelfBuffCast(castGUID, spellID)
  local name = spellNameOf(spellID)
  if not name then return end
  -- Druid HUD: Nature's Swiftness is spent by your next cast (the class file's C.SPENT_BY_CAST)
  if C.SPENT_BY_CAST and name ~= C.SPENT_BY_CAST then buffMemory[C.SPENT_BY_CAST] = nil end
  if not SELF_BUFFS[name] or not aurasHidden() then return end
  local g = plain(castGUID)
  local sent = g and sentTargets[g]
  if not SELF_ONLY[name] and not isMyName(sent) then return end
  local d = spellDuration(plain(spellID), name)
  if not d then return end
  buffMemory[name] = { exp = GetTime() + d, dur = d }
end

-- WildCHUD 0.1.0 (Druid HUD's Innervate): a spell you cast on a friend (the class file's C.CAST_NOTE) is timed from your
-- cast and shows the friend's name over its slot, since the buff on them is out of reach. Every cast clears its sent name.
hud.castOn = {}   -- spell name -> { start =, duration =, name = (nil for self) }
function hud.onNoteCast(castGUID, spellID)
  local g = plain(castGUID)
  local name = g and sentTargets[g]
  if g then sentTargets[g] = nil end
  local spell = spellNameOf(spellID)
  if not (C.CAST_NOTE and spell and C.CAST_NOTE[spell]) then return end
  local d = spellDuration(plain(spellID), spell) or 20
  hud.castOn[spell] = { start = GetTime(), duration = d, name = (not isMyName(name)) and name or nil }
end
function hud.castOnActive(spell)
  local c = C.CAST_NOTE and C.CAST_NOTE[spell] and hud.castOn[spell]
  if c and GetTime() >= c.start + c.duration then hud.castOn[spell] = nil; c = nil end
  return c or nil
end

-- 2.1.9: talents by name and rank, read the way Forever's own talent window does
-- (Blizzard_PlayerSpells/Camelot): passive talents never reach the spellbook. nil if refused.
-- 2.1.15: consumables. A slot lists item IDs best first; the count is all of them in your bags,
-- the icon the best one carried (or iconItem, fixed), the sweep the item's own cooldown (potions
-- share one). Every call is guarded and secret values are only handed to the widget.
-- Hunter HUD 0.1.0: ammo = the ammo slot's item (INVSLOT_AMMO, 0), its count every one of it your bags hold (the
-- client's count for that slot); nothing equipped, nothing shown.
hud.AMMO_SLOT = INVSLOT_AMMO or 0
hud.classFile = C   -- the debug file reads the class's switches (totems, imbue, clearcasting) here
-- 0.2.14: bag counts are cached. The cache is dropped when bags, gear or spells change, so a full redraw
-- no longer asks the client for every healthstone and potion ID.
hud.itemCache = {}
hud.itemGen = 0
hud.itemInfo = function(def)
  local c = hud.itemCache[def]
  local gen = hud.itemGen
  if c and c.gen == gen then return c.total, c.best end
  local total, best = 0, nil
  if def.ammo then
    local ok, id = pcall(GetInventoryItemID, "player", hud.AMMO_SLOT)
    local ok2, n = pcall(GetInventoryItemCount, "player", hud.AMMO_SLOT)
    id, n = ok and plain(id) or nil, ok2 and plain(n) or 0
    if id then total, best = n, id end
  else
    for _, id in ipairs(def.ids) do
      local ok, n = pcall(C_Item.GetItemCount, id)
      n = ok and plain(n) or 0
      if n > 0 then total = total + n; best = best or id end
    end
  end
  hud.itemCache[def] = { gen = gen, total = total, best = best }
  return total, best
end
hud.itemCooling = function(id)
  local ok, start, dur = pcall(C_Container.GetItemCooldown, id)
  if not ok then return false end
  start, dur = plain(start), plain(dur)
  return (start and dur and dur > 1.5 and start + dur > GetTime()) and true or false, start, dur
end
-- 2026-11-14 [C]: a guildmate's report through him: over 1000 the ammo count ran off its icon (26 px wide; "1000" is 26
-- px in the number font with its outline). His: "can we just change values over 1000 to (1k or 1.1k)". Rounded down,
-- so it never shows more than you carry: 1999 is 1.9k, 12345 is 12k ("1.1k" is 23 px, "10k" 20).
hud.shortCount = function(n)
  local k = n < 10000 and math.floor(n / 100) / 10 or math.floor(n / 1000)
  return (k == math.floor(k) and "%dk" or "%.1fk"):format(k)
end
hud.itemShown = function(def)
  if def.keep then return true end   -- WildCHUD 0.1.0 (Warlock): Soul Shards, shown dimmed at none
  local total, best = hud.itemInfo(def)
  return total > 0 or hud.itemCooling(best or def.ids[1])
end
hud.showItem = function(s, def)
  local total, best = hud.itemInfo(def)
  local id = def.iconItem or best or def.ids[1]
  local okT, tex = pcall(C_Item.GetItemIconByID, id)
  tex = (okT and tex) or 134400
  if s.itemTex ~= tex then s.icon:SetTexture(tex); s.itemTex = tex end
  glow(s)
  s.count:SetText(total > 0 and total or "")
  if def.ammo and total >= 1000 then s.count:SetText(hud.shortCount(total)) end
  local cooling, start, dur = hud.itemCooling(best or def.ids[1])
  if cooling then
    s.cd:SetCooldown(start, dur); s.icon:SetDesaturated(false); s:SetAlpha(0.6)
  else
    s.cd:Clear(); s.icon:SetDesaturated(total == 0); s:SetAlpha(total > 0 and 1 or 0.35)
  end
end

-- 2.1.35: a haste proc read from a probe spell's cast time (Nature's Grace from Wrath). hud.cpBase
-- is the probe's usual time: taken out of combat without the buff, and raised whenever a longer
-- time is seen (gear changes). A proc's 3 s start from the first fast reading; a reading still fast
-- after 3 s is taken as a fresh proc.
hud.showCastProc = function(s, def)
  local ct
  local okI, info = pcall(C_Spell.GetSpellInfo, LOC.loc(def.probe))
  if okI and info then ct = plain(info.castTime) end
  local hidden = aurasHidden()
  local real = (not hidden) and readAura("player", "HELPFUL", def.name) or nil
  if ct and ct > 0 then
    if (not hidden and not real) or not hud.cpBase or ct > hud.cpBase then hud.cpBase = ct end
  end
  local now, exp = GetTime(), nil
  if real then
    exp = plain(real.expirationTime)
  elseif hidden and ct and hud.cpBase and ct <= hud.cpBase * def.factor then
    if not hud.cpAt or now - hud.cpAt >= def.dur then hud.cpAt = now end
    exp = hud.cpAt + def.dur
  else
    hud.cpAt = nil
  end
  glow(s); s.count:SetText("")
  if exp and exp > now then
    s.icon:SetDesaturated(false); s:SetAlpha(1); s.cd:SetCooldown(exp - def.dur, def.dur)
    return true
  else
    s.icon:SetDesaturated(true); s:SetAlpha(1); s.cd:Clear()
    return false
  end
end

-- 0.2.0 (2026-10-20 [C]): the spec, read in the same pass. Forever's class talents are one tree with the three specs
-- side by side (warrior, paladin, mage, priest: x 1020-2820, 5020-6820 and 9080-10880), so the third of the tree's
-- width a talent sits in names its spec: no name lists to keep up. The largest tree is the talent tree, should a config
-- list others. The class's file has its tree's notes. Hunter HUD 0.1.0: a class file's SPEC_BOUNDS (two x values, the
-- gaps' middles) replace the thirds, for a tree with a stray node far out (the hunter's 1091 at x 102800 would stretch
-- the width tenfold and put every real talent in the first third).
-- hud.specPoints: points per spec, the first tree first;
-- hud.specAuto: the spec with the most (a tie goes to the first), nil with none spent.
hud.SPECS = C.SPECS
hud.SPEC_ORDER = { { "auto", "Auto" } }   -- the menu's Spec
hud.SPEC_ARG = { auto = "auto" }
for _, k in ipairs(C.SPECS) do
  hud.SPEC_ORDER[#hud.SPEC_ORDER + 1] = { k, MODES[k].label }
  hud.SPEC_ARG[k] = k
end
for a, k in pairs(C.SPEC_ALIAS or {}) do hud.SPEC_ARG[a] = k end
hud.SPEC_BOUNDS = C.SPEC_BOUNDS or false   -- false, not nil: a frame answers any missing key
hud.TALENT_EVENTS = { TRAIT_CONFIG_UPDATED = true, TRAIT_CONFIG_LIST_UPDATED = true, PLAYER_TALENT_UPDATE = true,
  ACTIVE_TALENT_GROUP_CHANGED = true, CHARACTER_POINTS_CHANGED = true }
function hud.specFromTrees(trees)
  local big, pts, at = nil, { 0, 0, 0 }, nil
  for _, t in ipairs(trees or {}) do if t.lo and (not big or t.n > big.n) then big = t end end
  if big and big.hi > big.lo then
    for _, r in ipairs(big.ranks) do
      local b = hud.SPEC_BOUNDS
      local i = b and (r[1] < b[1] and 1 or r[1] < b[2] and 2 or 3)
        or math.min(3, math.floor((r[1] - big.lo) * 3 / (big.hi - big.lo + 1)) + 1)
      pts[i] = pts[i] + r[2]
    end
  end
  for i = 1, 3 do if pts[i] > (at and pts[at] or 0) then at = i end end
  hud.specPoints = trees and pts or nil
  hud.specAuto = (at and hud.SPECS[at]) or hud.specByIndex()
end
function hud.specByIndex()
  -- The spec the client's own spec picker reports (spec index in talent-tree order), when
  -- the talent tree cannot say. nil if the client gives no number.
  local idx
  pcall(function()
    local f = C_SpecializationInfo and C_SpecializationInfo.GetSpecialization
    if f then idx = plain(f()) end
  end)
  if type(idx) ~= "number" then
    pcall(function() if GetSpecialization then idx = plain(GetSpecialization()) end end)
  end
  if type(idx) == "number" and hud.SPECS[idx] then return hud.SPECS[idx] end
end
function hud.specText()
  local p = hud.specPoints
  return p and ("%d/%d/%d"):format(p[1], p[2], p[3]) or "unread"
end

hud.readTalents = function()
  local found, trees = {}, {}
  local ok = pcall(function()
    -- The active talent config: the retail trait API (C_ClassTalents) first, then the
    -- spec group's combat config.
    local cfg
    pcall(function()
      if C_ClassTalents and C_ClassTalents.GetActiveConfigID then cfg = plain(C_ClassTalents.GetActiveConfigID()) end
    end)
    if not cfg then
      pcall(function()
        local sg = C_SpecializationInfo.GetActiveSpecGroup()
        cfg = plain(C_SpecializationInfo.GetCombatConfigIDForSpecGroup(sg))
      end)
    end
    local info = cfg and C_Traits.GetConfigInfo(cfg)
    if not (info and info.treeIDs) then error("no talent config") end
    for _, tree in ipairs(info.treeIDs) do
      local t = { n = 0, ranks = {} }
      trees[#trees + 1] = t
      for _, node in ipairs(C_Traits.GetTreeNodes(tree) or {}) do
        local n = C_Traits.GetNodeInfo(cfg, node)
        local rank = n and (plain(n.activeRank) or plain(n.currentRank))
        local x = n and plain(n.posX)
        if x then
          t.n = t.n + 1
          t.lo, t.hi = math.min(t.lo or x, x), math.max(t.hi or x, x)
          if rank and rank > 0 then t.ranks[#t.ranks + 1] = { x, rank } end
        end
        if rank and rank > 0 and n.activeEntry then
          local e = C_Traits.GetEntryInfo(cfg, n.activeEntry.entryID)
          local d = e and C_Traits.GetDefinitionInfo(e.definitionID)
          local name = d and (LOC.en(plain(d.overrideName)) or spellNameOf(d.spellID))
          if name then found[name] = rank end
        end
      end
    end
  end)
  hud.talents = ok and found or nil
  hud.specFromTrees(ok and trees or nil)
end

-- 2.1.9: charge counters kept from your casts (Eclipse): gain on one spell, spend on another.
hud.stacks = {}
-- 0.3.12: which charge buffs have been seen on you, by name (Gore Drinker, Flurry); a seen one keeps its slot when the
-- talents can't be read. 0.3.10-0.3.11 kept one flag for every charge slot, and Gore Drinker was the only one then.
hud.seenStacks = function()
  if not db then return nil end
  -- Warrior HUD 0.3.10-0.3.11 kept one seen flag; its file names the one charge slot it meant (C.STACKS_SEEN_OLD)
  if db.stacksSeen == true then db.stacksSeen = C.STACKS_SEEN_OLD and { [C.STACKS_SEEN_OLD] = true } or {} end
  if type(db.stacksSeen) ~= "table" then db.stacksSeen = {} end
  return db.stacksSeen
end
-- WildCHUD 0.1.0 (Druid): a charge buff seen, by the class file's own saved name when it has one (Druid HUD's
-- eclipseSeen, C.STACKS_SEEN_KEY), else in db.stacksSeen
function hud.stackSeen(name)
  local k = C.STACKS_SEEN_KEY and C.STACKS_SEEN_KEY[name]
  if k then return db and db[k] or false end
  local seen = hud.seenStacks()
  return seen and seen[name] or false
end
function hud.markStackSeen(name)
  local k = C.STACKS_SEEN_KEY and C.STACKS_SEEN_KEY[name]
  if k then if db and not db[k] then db[k] = true end return end
  local seen = hud.seenStacks()
  if seen then seen[name] = true end
end
hud.onStackCast = function(spellID)
  local name = spellNameOf(spellID)
  if not name then return end
  for _, mode in pairs(MODES) do
    for _, def in ipairs(mode.slots) do
      if def.kind == "stacks" and (name == def.gain or name == def.spend) then
        local st = hud.stacks[def.name] or { n = 0, exp = 0 }
        hud.stacks[def.name] = st
        if GetTime() >= st.exp then st.n = 0 end
        if name == def.gain then
          st.n = math.min(def.max, st.n + def.gainN); st.exp = GetTime() + def.dur
        elseif st.n > 0 then
          st.n = st.n - 1
        end
      end
    end
  end
end

-- Shaman HUD 0.1.0 (2026-10-20 [B]): totems (a class file's C.totems; its TOTEM_SLOT, name -> slot). Forever's own API (Gethe/wow-ui-source `forever`, build 1.60.1.70450): GetTotemInfo
-- answers in secret values while C_Secrets.ShouldTotemSlotBeSecret(slot) says so (when that is, is unmeasured in his
-- client); GetTotemDuration(slot) hands back a duration object, which the Cooldown widget takes from add-ons; and
-- Texture:SetTexture and SetAlphaFromBoolean take secret values from add-ons. So a totem slot never compares anything
-- secret: the totem's picture and timer go straight to the widgets, and under them a second picture (the slot's last
-- totem, greyed) shows through while nothing is down. Blizzard's own totem tracker reads the same calls.
hud.totemMem = {}   -- slot -> the icon of the last totem seen or cast there
-- the slot's picture when nothing can be read: the last totem there, else the first of its element you know
hud.totemIcon = function(def)
  if hud.totemMem[def.slot] then return hud.totemMem[def.slot] end
  for _, n in ipairs(def.totems) do
    if known[n] then
      local t
      pcall(function() t = plain(C_Spell.GetSpellTexture(LOC.loc(n))) end)
      return t or hud.iconFile[n]
    end
  end
  return hud.iconFile[def.totems[1]]
end
hud.onTotemCast = function(spellID)
  local name = spellNameOf(spellID)
  local slot = name and C.TOTEM_SLOT and C.TOTEM_SLOT[name]
  if not slot then return end
  local t
  pcall(function() t = plain(C_Spell.GetSpellTexture(plain(spellID))) end)
  hud.totemMem[slot] = t or hud.iconFile[name] or hud.totemMem[slot]
end
hud.showTotem = function(s, def)
  glow(s); s.count:SetText("")
  if s.under then s.under:Hide() end
  local ok, have, _, start, dur, icon = pcall(GetTotemInfo, def.slot)
  local hidden = ok and (secret(have) or secret(start) or secret(dur) or secret(icon))
  if ok and not hidden and have ~= nil then
    if have and dur and dur > 0 and icon then
      hud.totemMem[def.slot] = icon
      s.icon:SetTexture(icon); s.icon:SetDesaturated(false); s.icon:SetAlpha(1); s:SetAlpha(1)
      s.cd:SetCooldown(start, dur)
      return true
    end
    s.icon:SetTexture(hud.totemIcon(def)); s.icon:SetDesaturated(true); s.icon:SetAlpha(1); s:SetAlpha(0.35); s.cd:Clear()
    return false
  end
  -- Secret, or nothing readable: the greyed picture underneath, and over it whatever the game hands over.
  s:SetAlpha(1)
  if not s.under then
    s.under = s:CreateTexture(nil, "ARTWORK", nil, -1)
    s.under:SetAllPoints(); s.under:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  end
  s.under:SetTexture(hud.totemIcon(def)); s.under:SetDesaturated(true); s.under:SetAlpha(0.35); s.under:Show()
  s.icon:SetDesaturated(false)
  if hidden and s.icon.SetAlphaFromBoolean and pcall(s.icon.SetTexture, s.icon, icon)
      and pcall(s.icon.SetAlphaFromBoolean, s.icon, have, 1, 0) then
    local okD, obj = pcall(GetTotemDuration, def.slot)
    if not (okD and durationObjectCooldown(s.cd, obj)) then s.cd:Clear() end
  else
    s.icon:SetAlpha(0); s.cd:Clear()
  end
  return nil
end

-- 0.1.0: the poison on one weapon (a temporary enchant), read as Forever's own buff frame reads it, and as Shaman HUD
-- 0.1.0 reads its imbue: C_Item.GetWeaponEnchantInfo per Enum.WeaponSlot (build 1.60.1.70450), the old
-- GetWeaponEnchantInfo where that is missing. hand: "main" or "off". Returns the seconds left; false: none; nil: it
-- can't be told. Which Enum.WeaponSlot is which hand is read from its key's name (MainHand / OffHand), unmeasured on
-- Forever: a key naming neither falls back to the old call's order (main hand first).
hud.imbueCache = {}
hud.readImbue = function(hand)
  local now = GetTime()
  local key = hand or "any"   -- nil: Shaman HUD asks for either hand; Lua tables reject a nil key
  local c = hud.imbueCache[key]
  if c and now - c.at < 0.2 then
    local v = c.v
    if type(v) == "number" then v = math.max(0, v - (now - c.at)) end
    return v
  end
  local left, any, unread, matched = nil, false, false, false
  local function take(has, ms)
    if secret(has) or secret(ms) then unread = true; return end
    if has then
      any = true
      ms = tonumber(ms)
      if ms and (not left or ms / 1000 < left) then left = ms / 1000 end
    end
  end
  if C_Item and C_Item.GetWeaponEnchantInfo and Enum and Enum.WeaponSlot then
    pcall(function()
      for key, slotID in pairs(Enum.WeaponSlot) do
        local k = tostring(key):lower()
        if hand == nil or (hand == "main" and k:find("main")) or (hand == "off" and k:find("off")) then   -- nil: either (Shaman HUD)
          matched = true
          local list = C_Item.GetWeaponEnchantInfo(slotID)
          if secret(list) then unread = true
          elseif type(list) == "table" then
            if list.hasEnchant ~= nil then take(list.hasEnchant, list.timeLeft) end
            for _, e in pairs(list) do if type(e) == "table" then take(e.hasEnchant, e.timeLeft) end end
          end
        end
      end
    end)
  end
  if not matched then
    local ok2, hasM, msM, _, _, hasO, msO = pcall(GetWeaponEnchantInfo)
    if not ok2 then
      hud.imbueCache[key] = { at = now, v = nil }
      return nil
    end
    if hand ~= "off" then take(hasM, msM) end
    if hand ~= "main" then take(hasO, msO) end
  end
  local v
  if any then v = left or 0
  elseif unread then v = nil
  else v = false end
  hud.imbueCache[key] = { at = now, v = v }
  return v
end
-- 0.1.0: a weapon in that hand (16 main, 17 off), by its item class (2, a weapon); nil: it can't be read yet.
hud.weaponIn = function(hand)
  local id = plain(GetInventoryItemID and GetInventoryItemID("player", hand == "off" and 17 or 16))
  if not id then return false end
  local info = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
  if not info then return nil end
  local ok, _, _, _, _, _, classID = pcall(info, id)
  classID = ok and plain(classID) or nil
  if classID == nil then return nil end
  return classID == 2
end
-- 0.1.0: any poison known, by the spellbook's names ("Instant Poison", "Deadly Poison II", ...)
hud.POISONS = { ["Instant Poison"] = true, ["Deadly Poison"] = true, ["Crippling Poison"] = true,
  ["Mind-numbing Poison"] = true, ["Wound Poison"] = true }
hud.imbueMem = {}
hud.showImbue = function(s, def)
  glow(s); s.count:SetText("")
  local hand = def.hand or "any"   -- Shaman HUD's slot names no hand: the soonest imbue on either weapon
  local left, now = hud.readImbue(def.hand), GetTime()
  local m = hud.imbueMem[hand]
  if left then
    local exp = now + left
    if not m or exp > m.exp + 5 or exp < m.exp - 5 then m = { exp = exp, dur = left }; hud.imbueMem[hand] = m   -- a fresh poison
    else m.exp = exp end
  elseif left == false then
    m = nil; hud.imbueMem[hand] = nil
  elseif not m then
    s.icon:SetDesaturated(false); s:SetAlpha(1); s.cd:Clear()   -- nothing can be told: bright and unlit, no nag
    return true
  end
  if m and m.exp > now then
    s.icon:SetDesaturated(false); s:SetAlpha(1)
    if m.dur > 0 then s.cd:SetCooldown(m.exp - m.dur, m.dur) else s.cd:Clear() end
    return true
  end
  hud.imbueMem[hand] = nil
  if hand == "main" and hud.totemWeapon() then
    s.icon:SetDesaturated(false); s:SetAlpha(1); s.cd:Clear()   -- a shaman's totem fills the main hand: no nag
    return true
  end
  if not def.hand then s.icon:SetDesaturated(true); s:SetAlpha(0.35); s.cd:Clear(); return false end   -- Shaman HUD: dimmed, no glow
  s.icon:SetDesaturated(true); s:SetAlpha(0.8); s.cd:Clear()
  glow(s, 1, 0.15, 0.1, 0.5)   -- missing: the buff row's red, at half strength (Druid HUD 1.7.1)
  return false
end
-- 0.1.0: his ask, "it should not come up if someone has windfury or if the rogue is using a sharpening stone. some
-- temporary weapon enhancement". Stones, oils and a shaman's weapon imbue are temporary enchants (Sharpen Weapon 2828:
-- effect 54), which readImbue already counts whatever they are. Forever's Windfury and Flametongue Totems are not:
-- they're buffs on the player (SpellEffect 1.60.1.70450: area aura 65; 8516/10608/10610 aura 99), so the weapon reads
-- bare. They count for the main hand, as Classic's totems did. Hidden in combat, so the last read out of combat holds.
hud.TOTEM_WEAPON = { "Windfury Totem", "Flametongue Totem" }
hud.totemWeapon = function()
  if InCombatLockdown and InCombatLockdown() and hud.totemWeaponMem ~= nil then return hud.totemWeaponMem end
  local on = false
  for _, name in ipairs(hud.TOTEM_WEAPON) do
    if readAura("player", "HELPFUL", name) then on = true; break end
  end
  hud.totemWeaponMem = on
  return on
end

---------------------------------------------------------------------------------------------
-- Mirrors (2.2.0): the real aura in combat, drawn by Blizzard.
--
-- In combat Forever hides auras from addon code, which is why debuffs ran on cast timers and
-- buffs on memory. Blizzard's AuraContainer (CustomAuraContainerTemplate, Forever 1.60.1) still
-- draws them: the addon hands it a spell-ID filter and a Texture, Cooldown and FontString of
-- its own, and Blizzard fills them in. Nothing can be read back, and while auras are secret
-- the drawn button refuses all addon access, so:
--   * each tracked aura has one mirror, pinned out of combat to an anchor frame of ours; the
--     anchor follows whichever slot shows that aura in the current form;
--   * in combat the slot underneath draws the "not up" picture (grey, or the cooldown); the
--     mirror covers it while the aura is there and vanishes when it is not;
--   * the green "up" glow of active and debuffcd slots is the mirror's own child texture, so it
--     shows exactly while the aura does; the slot never draws it under a mirror.
-- Built from Blizzard's own source (Blizzard_AuraContainer). Tested on Forever with ACProbe
-- 0.1.0/0.1.1 (2026-10-06): real auras drawn in combat, the buttons refused to addon code,
-- slots switched on and off in combat. Spell IDs: every rank in the spellbook (Forever lists
-- them all), the highest rank by name, and any ID read off a readable aura (kept in
-- WildCHUDDB.auraIDs: another druid's Mark rank), and for the procs, which no spellbook lists,
-- their buff IDs from game data (hud.procIDs). Where the client has no AuraContainer, or with
-- /chud mirrors off, the old timers run as before.
-- Everything lives on hud: the main chunk is at Lua 5.1's 200-local limit.
---------------------------------------------------------------------------------------------
hud.mir = { list = {}, byKey = {}, book = {} }

-- Auras that are another spell than the one cast, which the spellbook therefore does not list (Forever's game data,
-- wago DB2 wow_cn_beta 1.60.1.70425, SpellEffect's trigger spell): Bloodrage 2687 puts 29131 on you, Last Stand
-- 12975 puts 12976 on you, Intimidating Shout 5246 fears its target with 20511. IDs read in game join them.
-- The class's file adds its talents' buffs, each keyed by the slot's name.
hud.procIDs = C.procIDs or {}
-- 0.1.5: a charge slot's buff, read by its own IDs. The talent itself is a spell of the same name (Vengeance 20049,
-- the buff 20050), and a passive talent may sit on you as an aura with no timer: a read by name could find that one
-- instead. So: by ID when the client can (C_UnitAuras.GetPlayerAuraBySpellID); by name otherwise, an aura whose ID
-- is readable and not the buff's skipped. A slot with no IDs listed (none here) reads by name, as Warrior HUD's.
hud.stackBuff = function(def)
  local ids = hud.procIDs[def.name]
  if ids and C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID then
    for _, id in ipairs(ids) do
      local ok, r = pcall(C_UnitAuras.GetPlayerAuraBySpellID, id)
      if ok and r then return r end
    end
    return nil
  end
  local names = { def.name }
  for _, n in ipairs(def.buffs or {}) do names[#names + 1] = n end
  for _, n in ipairs(names) do
    local a = findAura("player", "HELPFUL", n)
    local id = a and plain(a.spellId)
    local own = not (a and ids and id)
    if not own then for _, x in ipairs(ids) do if x == id then own = true end end end
    if a and own then return a end
  end
end

-- Mage HUD 0.1.6 (2026-11-21 [C]): Arcane Blast's stacks in a fight, read from Arcane Blast's own mana cost. A player's
-- report (German client, level 30 Arcane, mirrors on and working): "Its in a Fight, it alsmost never lightens up".
-- Forever has four Arcane Blast buffs with one icon (wago DB2 1.60.1.71037), three of them hidden from the game's buff
-- display, which is all a mirror can draw. The one the tooltip names, 400573, raises Arcane Blast's cost by 100% a
-- stack, and a spell's cost reads in combat (Druid HUD's Clearcasting). His (2026-11-21): "the mana thing is fine as
-- long as it can still adapt to bosses or outside sources like Eureka reducing the mana cost". So no cost is taken as a
-- fixed level; the reader follows the cost's steps:
--   * a rise with your own Arcane Blast just before it (up to 1 s), at least halfway to the next stack's, is a stack;
--   * a fall to under 1/sqrt(n+1) of the cost before is the n stacks spent or run out: spending them divides the cost
--     by n+1, and the outside changes in the data move it far less (Eureka -10%, Arcane Power +30%);
--   * any other change is from outside (a boss, a buff) and moves nothing;
--   * a cost of 0 is Clearcasting: your Arcane Blasts are counted from the casts till a cost shows again;
--   * an Arcane Blast at a real cost that raises nothing means four (or, as the 18 s run out, one again).
-- The reader starts at a first stack's rise (the cost up by 1.6 to 2.6 times with your Arcane Blast); if the game's
-- buff never raises it (a hidden one), the slot stays as it was. Out of a fight the buff itself is read, as before,
-- and the reader starts from it.
hud.abc = { n = 0, steps = {}, casts = {} }
function hud.abc.sample()
  local A = hud.abc
  local c = known["Arcane Blast"] and hud.cc.costOf("Arcane Blast") or nil
  A.c = c
  if not c or c <= 0 then return end
  if A.pos and math.abs(c - A.pos) > A.pos * 0.02 then A.steps[#A.steps + 1] = { t = GetTime(), r = c / A.pos } end
  A.pos = c
end
-- Your cast (UNIT_SPELLCAST_SUCCEEDED, readable in combat): true for an Arcane Blast. The cost read just before it
-- (k.c) says whether Clearcasting was up.
function hud.abc.cast(id)
  local A, now = hud.abc, GetTime()
  if id == nil or secret(id) then return false end
  while A.casts[1] and A.casts[1].t < now - 3 do table.remove(A.casts, 1) end
  local c = A.c
  A.sample()
  local ab = spellNameOf(id) == "Arcane Blast"
  A.casts[#A.casts + 1] = { t = now, ab = ab, c = c }
  return ab
end
function hud.abc.resolve()
  local A, now = hud.abc, GetTime()
  local dur = A.dur or 18
  while A.steps[1] do
    local st, hit = A.steps[1], nil
    for _, k in ipairs(A.casts) do
      if k.ab and not k.used and k.t >= st.t - 1 and k.t <= st.t + 0.3 then hit = k; break end
    end
    if st.r > 1.05 and not hit and now < st.t + 0.3 then break end   -- its cast may yet come
    table.remove(A.steps, 1)
    local step = (A.n + 2) / (A.n + 1)
    if st.r < 1 / math.sqrt(math.max(A.n, 1) + 1) then   -- spent or run out; with an Arcane Blast, begun again
      A.n, A.at = 0, nil
      if hit then hit.used = true; A.n, A.at = 1, hit.t end
    elseif hit and A.n < 4 and st.r >= math.sqrt(step) then   -- a stack
      hit.used = true
      if A.n == 0 then
        A.at = hit.t
        if st.r >= 1.6 and st.r <= 2.6 then A.live = true end
      end
      A.n = A.n + 1
    end   -- anything else is from outside
  end
  for _, k in ipairs(A.casts) do
    if k.ab and not k.used and now >= k.t + 1 then
      k.used = true
      if A.live then
        if not (k.c and k.c > 0 and A.c and A.c > 0) then   -- Clearcasting's 0: counted, and the cost it will show
          if A.n == 0 then A.at = k.t end
          if A.n < 4 and A.pos then A.pos = A.pos * (A.n + 2) / (A.n + 1) end
          A.n = math.min(4, A.n + 1)
        elseif A.at and k.t >= A.at + dur - 1.5 then   -- run out as it was cast: begun again
          A.n, A.at = 1, k.t
        else
          A.n = 4
        end
      end
    end
  end
end
-- Out of a fight: the buff itself, read as before, is where the reader starts.
function hud.abc.seed(st, def)
  local A = hud.abc
  local up = st.n > 0 and GetTime() < st.exp
  A.dur = (st.dur and st.dur > 0) and st.dur or def.dur
  A.n = up and math.min(4, st.n) or 0
  A.at = (up and st.exp ~= math.huge) and (st.exp - A.dur) or nil
  wipe(A.steps)
  for _, k in ipairs(A.casts) do k.used = true end
end
-- The slot in a fight, once the reader has started: the count and the 18 s from the first stack. Blizzard's mirror,
-- where the game lets it draw, still covers it. A count of 0 leaves the slot to the code below (dimmed).
function hud.abc.show(s, def, st)
  local A = hud.abc
  A.sample(); A.resolve()
  if not (A.live and aurasHidden()) then return false end
  if A.n == 0 then st.n = 0; return false end
  local d = A.dur or def.dur
  s.icon:SetAlpha(1); glow(s)
  s.icon:SetDesaturated(false); s:SetAlpha(1); s.count:SetText(A.n)
  if A.at and GetTime() < A.at + d then s.cd:SetCooldown(A.at, d) else s.cd:Clear() end
  return true
end

-- Which auras get a mirror, as { unit, filter } pairs. 2.2.0: the procs too (Plain's Clearcasting
-- icon, Eclipse, Nature's Grace); the Clearcasting brackets stay the HUD's own drawing.
hud.mirSpecs = function(def)
  local k = def.kind
  if k == "buff" or k == "stacks" or k == "castproc" then return { { "player", "HELPFUL" } } end
  if k == "debuff" then return { { "target", "HARMFUL|PLAYER" } } end
  if k == "debuffcd" then return { { "target", "HARMFUL|PLAYER", rim = true } } end
  -- A heal over time: on a friendly target, else on you (as the slot reads it).
  if k == "hot" then return { { "target", "HELPFUL|PLAYER" }, { "player", "HELPFUL", own = true } } end
  if k == "active" then
    local t = { { "player", "HELPFUL", rim = true } }
    if def.onTarget then t[2] = { "target", "HELPFUL|PLAYER", rim = true } end
    return t
  end
end

hud.mirScanBook = function()
  local book = {}
  pcall(function()
    local bank = Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or "player"
    for i = 1, C_SpellBook.GetNumSpellBookSkillLines() do
      local li = C_SpellBook.GetSpellBookSkillLineInfo(i)
      if li and li.itemIndexOffset and li.numSpellBookItems then
        for j = li.itemIndexOffset + 1, li.itemIndexOffset + li.numSpellBookItems do
          local info = C_SpellBook.GetSpellBookItemInfo(j, bank)
          local n, id = info and LOC.en(plain(info.name)), info and plain(info.spellID)
          if n and id then book[n] = book[n] or {}; book[n][id] = true end
        end
      end
    end
  end)
  hud.mir.book, hud.mir.scanned, hud.mir.dirty = book, true, true
end

-- An aura read while readable carries its spell ID: keep it, so a rank the spellbook lacks
-- (another druid's Mark) joins the filter at the next chance out of combat.
hud.mirLearn = function(name, aura)
  if not db or secret(aura) or type(aura) ~= "table" then return end
  local id = plain(aura.spellId)
  if not id then return end
  db.auraIDs = db.auraIDs or {}
  local t = db.auraIDs[name]
  if t and t[id] then return end
  if not t then t = {}; db.auraIDs[name] = t end
  t[id] = true
  hud.mir.dirty = true
end

hud.mirIDs = function(m)
  local ids, n, sig = {}, 0, {}
  local function put(id) if id and not ids[id] then ids[id] = true; n = n + 1; sig[#sig + 1] = id end end
  for _, name in ipairs(m.names) do
    if m.idsOnly then for _, id3 in ipairs(hud.procIDs[name] or {}) do put(id3) end; break end   -- 0.1.5
    for id in pairs(hud.mir.book[name] or {}) do put(id) end
    local id
    pcall(function() id = plain(C_Spell.GetSpellInfo(LOC.loc(name)).spellID) end)
    put(id)
    for id2 in pairs(db.auraIDs and db.auraIDs[name] or {}) do put(id2) end
    for _, id3 in ipairs(hud.procIDs[name] or {}) do put(id3) end
  end
  table.sort(sig)
  return ids, n, table.concat(sig, ",")
end

-- The theme's touches: the stack count outlined where the slots' numbers are, and the green
-- "up" glow drawn as glow(s, 0.2, 1, 0.3) draws it on a slot.
hud.mirRim = function(m)
  local fs = m.countFS
  if fs then
    if not m.countFont then local file, size, flags = fs:GetFont(); m.countFont = { file, size, flags } end
    local o = m.countFont
    if o[1] then fs:SetFont(o[1], o[2], theme.outline and "OUTLINE" or o[3]) end
  end
  local t = m.rimTex
  if not t then return end
  t:ClearAllPoints()
  if theme.glowTex then
    t:SetTexture(theme.glowTex); t:SetBlendMode("ADD")
    t:SetPoint("TOPLEFT", -theme.glowPad, theme.glowPad); t:SetPoint("BOTTOMRIGHT", theme.glowPad, -theme.glowPad)
  else
    t:SetColorTexture(1, 1, 1, 1); t:SetBlendMode("BLEND")
    t:SetPoint("TOPLEFT", -2, 2); t:SetPoint("BOTTOMRIGHT", 2, -2)
  end
  t:SetVertexColor((theme.glowColor and 0.2 * theme.glowColor[1] or 0.2), (theme.glowColor and 1 * theme.glowColor[2] or 1), (theme.glowColor and 0.3 * theme.glowColor[3] or 0.3), 0.9)
end

-- The regions Blizzard fills. They must be children of the button.
hud.mirInit = function(m, b)
  local icon = b:CreateTexture(nil, "ARTWORK")
  icon:SetAllPoints()
  icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  b:SetIcon(icon)
  local cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
  cd:SetAllPoints()
  cd:SetDrawEdge(false)
  cd.noCooldownCount = true   -- OmniCC: Blizzard draws this one's numbers
  if cd.SetHideCountdownNumbers then cd:SetHideCountdownNumbers(false) end
  hud.fitCountdown(cd, SMALL)   -- the mirrors carry buffs, mostly on the small row; mirPlace refits
  m.cd = cd
  b:SetDurationCooldown(cd)
  local count = b:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
  if m.countTop then count:SetPoint("TOPLEFT", 1, -1) else count:SetPoint("BOTTOMRIGHT", -1, 1) end
  b:SetApplicationCount(count)
  m.countFS = count
  if m.rim then m.rimTex = b:CreateTexture(nil, "BACKGROUND") end
  pcall(hud.mirRim, m)
end

-- Built once, out of combat, after the spellbook is read: two containers (you, your target)
-- and one mirror per tracked aura across every form, all switched off until placed.
hud.mirBuild = function()
  local M = hud.mir
  if M.built or M.failed or not M.scanned or not db or db.mirrors == false or InCombatLockdown() then return false end
  M.built = true
  local ok, err = pcall(function()
    M.c = {}
    for i, unit in ipairs({ "player", "target" }) do
      local c = CreateFrame("AuraContainer", nil, hud, "CustomAuraContainerTemplate")
      assert(c and c.AddAuraSlot, "no AuraContainer")
      c:SetPoint("TOPLEFT")
      c:SetSize(1, 1)
      c:SetFrameLevel((hud:GetFrameLevel() or 1) + 6 + i)   -- over the slots, under their frames (+8); 2026-12-08: was + 5 + i, over the ants (hud.healBuild)
      c:SetUnit(unit)
      M.c[unit] = c
    end
  end)
  if not ok then M.failed, M.c = tostring(err), nil; return false end
  local function addOne(def, key, unit, filter, rim, own)
    if M.byKey[key] then return M.byKey[key] end
    local m = { key = key, unit = unit, filter = filter, rim = rim, own = own, names = { def.name }, countTop = def.countTop }
    for _, a in ipairs(def.alt or {}) do m.names[#m.names + 1] = a end
    m.idsOnly = def.kind == "stacks" and hud.procIDs[def.name] and true or nil   -- 0.1.5: the buff's IDs only (hud.stackBuff)
    m.anchor = CreateFrame("Frame", nil, hud)
    m.anchor:SetSize(1, 1)
    local ids
    ids, m.n, m.sig = hud.mirIDs(m)
    local c = M.c[m.unit]
    local okA, btn = pcall(c.AddAuraSlot, c, key, m.filter,
      { candidateFilters = { includeSpellIDs = ids }, initializeFrame = function(b) hud.mirInit(m, b) end })
    if okA and btn then
      m.btn = btn
      pcall(function() btn:ClearAllPoints(); btn:SetAllPoints(m.anchor); btn:EnableMouse(false) end)
      pcall(c.SetAuraSlotEnabled, c, key, false)
      M.byKey[key] = m
      M.list[#M.list + 1] = m
    else
      M.errors = (M.errors or 0) + 1
    end
    return M.byKey[key]
  end
  local function add(def)
    local specs = hud.mirSpecs(def)
    if not specs then return end
    def.mirrors = {}
    for _, sp in ipairs(specs) do
      local m = addOne(def, def.kind .. "|" .. sp[1] .. "|" .. sp[2] .. "|" .. def.name, sp[1], sp[2], sp.rim, sp.own)
      if m then def.mirrors[#def.mirrors + 1] = m end
    end
    def.sideMirrors = nil
    if hud.sideEligible and hud.sideEligible(def) then
      def.sideMirrors = {}
      local sp = specs[1]
      local m = addOne(def, "side|" .. def.kind .. "|" .. sp[1] .. "|" .. sp[2] .. "|" .. def.name, sp[1], sp[2], sp.rim, sp.own)
      if m then m.side = true; def.sideMirrors[1] = m end
    end
  end
  for _, mode in pairs(MODES) do
    for _, d in ipairs(mode.slots) do add(d) end
    for _, d in ipairs(mode.util or {}) do add(d) end   -- 0.3.0
    for _, d in ipairs(mode.long or {}) do add(d) end
  end
  for _, d in ipairs(BUFFROW) do add(d) end
  for _, d in ipairs(hud.racial) do add(d) end   -- 2026-11-12: this race's racials
  for _, list in pairs(hud.customDefs or {}) do for _, d in ipairs(list) do add(d) end end   -- personal addition: custom tracked icons
  for _, c in pairs(M.c) do pcall(c.SetEnabled, c, true) end
  M.dirty = false
  return true
end

-- Personal addition: rebuild the mirrors after the custom icon list changes. The old
-- containers are switched off and hidden; the new ones are built out of combat only.
hud.mirRebuild = function()
  local M = hud.mir
  if InCombatLockdown and InCombatLockdown() then M.rebuild = true; return end
  M.rebuild = nil
  if M.c then
    for _, c in pairs(M.c) do
      if M.list then for _, m in ipairs(M.list) do pcall(c.SetAuraSlotEnabled, c, m.key, false) end end
      pcall(c.SetEnabled, c, false)
      pcall(c.Hide, c)
    end
  end
  M.c, M.list, M.byKey, M.built, M.errors, M.dirty = nil, {}, {}, false, nil, false
  M.applyDirty = true
  hud.mirBuild()
  if M.c then M.dirty = true; hud.mirRefresh() end
end

-- A slot whose aura Blizzard is drawing: mirrors built, on, and with IDs to match.
hud.mirLive = function(def)
  local ms = hud.mir.c and db.mirrors ~= false and def.mirrors
  return (ms and ms[1] and ms[1].n > 0) and true or false
end

-- Placement, by buildSlots: every mirror off, then each shown slot's mirrors on its slot.
hud.mirClearWants = function()
  local M = hud.mir
  for _, m in ipairs(M.list) do if m.want then m.want = false; M.applyDirty = true end end
end
hud.mirPlace = function(def, s)
  local M = hud.mir
  for _, m in ipairs(def.mirrors or {}) do
    m.anchor:ClearAllPoints()
    m.anchor:SetAllPoints(s)
    if m.cd and s.size then hud.fitCountdown(m.cd, s.size) end
    if not m.want then m.want = true; M.applyDirty = true end
  end
end
-- A heal over time on you counts only while no friendly target is selected.
hud.mirOwn = function(def, wanted)
  local M = hud.mir
  local off = not wanted
  for _, m in ipairs(def.mirrors or {}) do
    if m.own and m.off ~= off then m.off = off; M.applyDirty = true end
  end
end
-- Switch mirrors on and off: container calls, allowed in combat (measured). 0.2.14: only when a want changed.
hud.mirApply = function()
  local M = hud.mir
  if not M.c then return end
  local on = db.mirrors ~= false
  if not M.applyDirty and M.on == on then return end
  M.applyDirty, M.on = false, on
  for _, m in ipairs(M.list) do
    local want = (on and m.want and not m.off and m.n > 0) and true or false
    if want ~= (m.on or false) then
      local c = M.c[m.unit]
      if pcall(c.SetAuraSlotEnabled, c, m.key, want) then m.on = want else M.applyDirty = true end
    end
  end
end
-- New spell IDs (a rank learned, an aura seen) reach the filters out of combat.
hud.mirRefresh = function()
  local M = hud.mir
  if not M.c or InCombatLockdown() then return end
  if M.themeDirty then M.themeDirty = nil; for _, m in ipairs(M.list) do pcall(hud.mirRim, m) end end
  if not M.dirty then return end
  M.dirty = false
  for _, m in ipairs(M.list) do
    local ids, n, sig = hud.mirIDs(m)
    if sig ~= m.sig then
      local c = M.c[m.unit]
      if pcall(c.SetAuraSlotCandidateFilters, c, m.key, { includeSpellIDs = ids }) then m.n, m.sig = n, sig; M.applyDirty = true end
    end
  end
end
-- The target container does not follow target changes by itself.
hud.mirTarget = function()
  local c = hud.mir.c and hud.mir.c.target
  if c then pcall(c.UpdateAllAuras, c) end
end
hud.mirTheme = function() hud.mir.themeDirty = true; hud.mirRefresh() end
-- The slot under a live mirror, in combat: not up. Only the icon dims, so a label stays as
-- bright as the aura Blizzard may be drawing over it.
hud.mirUnder = function(s)
  s:SetAlpha(1)
  s.icon:SetDesaturated(true)
  s.icon:SetAlpha(0.35)
  s.cd:Clear()
  s.count:SetText("")
end
hud.mirStatus = function()
  local M = hud.mir
  if db.mirrors == false then return T("off") end
  if M.failed then return T("unavailable on this client") end
  if not M.c then return T("not built yet (out of combat, after the spellbook loads)") end
  local live = 0
  for _, m in ipairs(M.list) do if m.on then live = live + 1 end end
  -- 0.3.18, his wording: "the HUD's layout" (was "this form")
  return T("on, %d built, %d showing in the HUD's layout%s"):format(#M.list, live, M.errors and T(", %s failed"):format(tostring(M.errors)) or "")
end

local function showActive(s, def)
  -- 2.2.0: under a live mirror in combat, the cooldown; the mirror draws the buff and its glow. Druid HUD: Innervate's
  -- cast timer still shows (it may sit on someone the mirror cannot see), with the friend's name (hud.castOnActive).
  local mirrored = hud.mirLive(def)
  if mirrored and aurasHidden() then
    local cast = hud.castOnActive(def.name)
    if s.note and C.CAST_NOTE then
      if cast and cast.name then pcall(s.note.SetText, s.note, cast.name) else s.note:SetText("") end
    end
    if cast then
      s.icon:SetDesaturated(false); s:SetAlpha(1); s.count:SetText("")
      s.cd:SetCooldown(cast.start, cast.duration)
      glow(s, 0.2, 1, 0.3)
    else
      glow(s)
      showCooldown(s, def.name)
    end
    return
  end
  local aura, unit = findAura("player", "HELPFUL", def.name), "player"
  if not aura and def.onTarget and plain(UnitExists("target")) and plain(UnitIsFriend("player", "target")) then
    aura, unit = findAura("target", "HELPFUL|PLAYER", def.name), "target"
  end
  local cast = hud.castOnActive(def.name)
  if cast and unit == "player" and aura then cast.name = nil end   -- on you means a self-cast, whatever the sent name said
  if s.note and C.CAST_NOTE then
    if cast and cast.name then pcall(s.note.SetText, s.note, cast.name) else s.note:SetText("") end
  end
  if aura then
    showAura(s, aura, unit)
    if mirrored then glow(s) else glow(s, 0.2, 1, 0.3) end   -- 2.2.0: the mirror's own rim glows
  elseif cast then
    s.icon:SetDesaturated(false); s:SetAlpha(1); s.count:SetText("")
    s.cd:SetCooldown(cast.start, cast.duration)
    glow(s, 0.2, 1, 0.3)
  else
    glow(s)
    showCooldown(s, def.name)
  end
end

-- 2.2.1, his ask (2026-10-06): "We need the test to populate all of the icons for each
-- respective form im in, or balance/resto/leveling depending on what im set to." For the
-- Test's 15 seconds every slot of the display in use is drawn lit, as if each spell were up:
-- a running timer on spells, buffs and debuffs (Mark and Thorns long ones), a count on
-- consumables (what you carry, or 5), Eclipse at full stacks, Omen of Clarity ready. Timers
-- are staggered by slot so the row doesn't read as one sweep. Nothing real is touched.
hud.testLen = { debuff = 18, hot = 15, debuffcd = 20, active = 15, buff = 15, cd = 24, castproc = 15,
  totem = 300, imbue = 3600 }   -- Shaman HUD 0.1.0: a 5-minute totem; Rogue HUD 0.1.0: an hour-long poison or imbue
hud.showTest = function(s, def, i)
  glow(s); s.icon:SetDesaturated(false); s.icon:SetAlpha(1); s.icon:SetVertexColor(1, 1, 1)
  s:SetAlpha(1); s.count:SetText("")
  if s.note then s.note:SetText(C.CAST_NOTE and C.CAST_NOTE[def.name] and T("Test Player") or "") end   -- Druid HUD: Innervate's friend
  if s.under then s.under:Hide() end   -- 0.1.0: a totem slot's greyed picture
  if def.kind == "item" then
    local total, best = hud.itemInfo(def)
    local tex
    pcall(function() tex = C_Item.GetItemIconByID(def.iconItem or best or def.ids[1]) end)
    tex = tex or 134400
    if s.itemTex ~= tex then s.icon:SetTexture(tex); s.itemTex = tex end
    s.count:SetText(total > 0 and total or 5); s.cd:Clear()
    return true
  end
  if def.kind == "usable" then s.cd:Clear(); glow(s, 1, 0.82, 0.2); return true end
  if def.kind == "icd" then s.cd:Clear(); return true end   -- Druid HUD: ready   -- 0.3.6: no timer, lit as usable
  local len
  if def.selfBuff then len = FALLBACK_DURATION[def.name] or 600
  elseif def.kind == "stacks" then len = def.dur > 0 and def.dur or 15; s.count:SetText(def.max > 1 and def.max or "")
  else len = hud.testLen[def.kind] or 15 end
  local into = ((i or 1) % 4) * 0.15 * len   -- how far each timer has already run
  s.cd:SetCooldown(testUntil - 15 - into, len)
  if def.kind == "active" or def.kind == "debuffcd" then glow(s, 0.2, 1, 0.3) end
  return true
end

-- 0.3.6: whether an enemy target is at or under a share of its health (Execute's 20%). His: "Execute will always read
-- usable with rage available i think. it just fails because it doesnt have a valid target but it is castable": the
-- 20% is the server's check, not the client's usable test, so the HUD reads the target's health itself. false: no
-- living enemy target, or one above it; nil: its health is secret (a boss fight may hide it), so it can't be told.
hud.targetUnder = function(frac)
  if not plain(UnitExists("target")) or plain(UnitIsDead("target")) or plain(UnitCanAttack("player", "target")) == false then
    return false
  end
  local cur, max = UnitHealth("target"), UnitHealthMax("target")
  if secret(cur) or secret(max) or type(cur) ~= "number" or type(max) ~= "number" or max <= 0 then return nil end
  return cur <= max * frac
end

-- 0.3.7: the stance you're in, by Classic's numbers (17 Battle, 18 Defensive, 19 Berserker). Where GetShapeshiftFormID
-- gives nothing, the stance bar's active button by its spell's name (0.1.0's read). nil: it can't be told.
hud.STANCE_OF = { ["Battle Stance"] = 17, ["Defensive Stance"] = 18, ["Berserker Stance"] = 19 }
hud.stanceNow = function()
  local id = plain(GetShapeshiftFormID and GetShapeshiftFormID())
  if id then return id end
  local found
  pcall(function()
    for i = 1, GetNumShapeshiftForms() or 0 do
      local _, active, _, spellID = GetShapeshiftFormInfo(i)
      if plain(active) then found = hud.STANCE_OF[spellNameOf(spellID) or ""]; return end
    end
  end)
  return found
end
-- 0.3.8: false only when the stance can be read and is none of the ones needed (a number, or a list of them).
hud.stanceOk = function(need)
  local now = hud.stanceNow()
  if now == nil then return true end
  if type(need) ~= "table" then return now == need end
  for _, n in ipairs(need) do if n == now then return true end end
  return false
end
-- 0.3.8: a shield in the off hand, by its equip slot's token (INVTYPE_SHIELD, the same in every language; Forever's
-- SpellEquippedItems asks Shield Bash for armor subclass mask 64, a shield). nil: the item can't be read yet.
hud.hasShield = function()
  local id = plain(GetInventoryItemID and GetInventoryItemID("player", 17))
  if not id then return false end
  local info = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
  if not info then return nil end
  local ok, _, _, _, loc = pcall(info, id)
  loc = ok and plain(loc) or nil
  if not loc then return nil end
  return loc == "INVTYPE_SHIELD"
end

-- 0.3.9: whether a slot's stance or shield need is unmet (the red); false when it can't be told
hud.wrongFor = function(def)
  return (def.stance and not hud.stanceOk(def.stance)) or (def.shield and hud.hasShield() == false) or false
end

function hud.showSlotKind(s, def, hasTarget, i)   -- 0.1.9: was showSlot, now wrapped by it (range, below)
  local top = def.countTop and true or false   -- 0.1.0: Expose Armor's count top left (slots move between rows)
  if s.countTop ~= top then
    s.count:ClearAllPoints()
    if top then s.count:SetPoint("TOPLEFT", s, "TOPLEFT", 1, -1) else s.count:SetPoint("BOTTOMRIGHT", s, "BOTTOMRIGHT", -1, 1) end
    s.countTop = top
  end
  if hud.testing then return hud.showTest(s, def, i) end
  -- 2.2.0: with a live mirror, in combat the slot draws "not up" and Blizzard's mirror covers
  -- it while the aura is there (see Mirrors above). Out of combat the real read runs as before.
  local mirrored = not hud.sideReading and hud.mirLive(def)
  local under = mirrored and aurasHidden()
  if not under then s.icon:SetAlpha(1) end
  if def.kind == "buff" then
    if under then glow(s); hud.mirUnder(s); return nil end
    local aura = findAnyAura("player", "HELPFUL", def)
    showAura(s, aura, "player")
    if def.iconLive then hud.liveIcon(s, def, aura) end   -- Mage HUD 0.1.0: the armor that's up
    if def.warn then
      -- Missing: a red glow at half strength (1.7.1, his ask: "a little less pronounced").
      if aura then glow(s) else glow(s, 1, 0.15, 0.1, 0.5); s:SetAlpha(0.8) end
    end
    return aura
  elseif def.kind == "debuff" then
    if under then hud.mirUnder(s); return end
    -- WildCHUD 0.1.0 (Warlock): a slot of several (alt: the curses, the banes) reads whichever of yours is on the
    -- target; iconLive shows its picture, from the aura out of combat and from your cast's name in it
    local aura = hasTarget and (def.alt and findAnyAura("target", "HARMFUL|PLAYER", def)
      or findAura("target", "HARMFUL|PLAYER", def.name)) or nil
    local timer, tname
    if hasTarget and not aura and aurasHidden() then timer, tname = hud.debuffTimer(def) end   -- 2.1.33: memory only while hidden
    if timer then
      -- Estimated from your cast; the real aura is unreadable in combat.
      s.icon:SetDesaturated(false); s:SetAlpha(1); s.count:SetText("")
      s.cd:SetCooldown(timer.start, timer.duration)
      if def.iconLive then hud.liveIconOf(s, def, tname) end
    else
      showAura(s, aura, "target")
      if def.iconLive then hud.liveIcon(s, def, aura) end
    end
  elseif def.kind == "hot" then
    -- On a friendly target, the target's; otherwise the heal went on you (self-cast with
    -- no target or an enemy targeted), so yours.
    local friend = hasTarget and plain(UnitIsFriend("player", "target"))
    if mirrored then hud.mirOwn(def, not friend) end
    if under then hud.mirUnder(s); return end
    if not friend then showAura(s, findAura("player", "HELPFUL", def.name), "player"); return end
    local aura = friend and findAura("target", "HELPFUL|PLAYER", def.name) or nil
    local timer = (friend and not aura and aurasHidden()) and castTimerFor(def.name) or nil   -- 2.1.33
    if timer then
      s.icon:SetDesaturated(false); s:SetAlpha(1); s.count:SetText("")
      s.cd:SetCooldown(timer.start, timer.duration)
    else
      showAura(s, aura, "target")
    end
  elseif def.kind == "debuffcd" then
    -- Ready / on the target / cooling down.
    if under then glow(s); showCooldown(s, def.name); return end
    local aura = hasTarget and findAura("target", "HARMFUL|PLAYER", def.name) or nil
    local timer = (hasTarget and not aura and aurasHidden()) and castTimerFor(def.name) or nil   -- 2.1.33: memory only while hidden
    if aura then
      showAura(s, aura, "target")
      if mirrored then glow(s) else glow(s, 0.2, 1, 0.3) end   -- 2.2.0: the mirror's own rim glows
    elseif timer then
      s.icon:SetDesaturated(false); s:SetAlpha(1); s.count:SetText("")
      s.cd:SetCooldown(timer.start, timer.duration); glow(s, 0.2, 1, 0.3)
    else
      glow(s); showCooldown(s, def.name)
    end
  elseif def.kind == "active" then
    showActive(s, def)
    if def.stance or def.shield then   -- 0.3.9: Shield Wall in Arms and Fury, red as Shield Bash is
      if hud.wrongFor(def) then s.icon:SetVertexColor(1, 0.3, 0.3) else s.icon:SetVertexColor(1, 1, 1) end
    end
  elseif def.kind == "item" then
    hud.showItem(s, def)
  elseif def.kind == "imbue" then
    return hud.showImbue(s, def)
  elseif def.kind == "totem" then
    return hud.showTotem(s, def)
  elseif def.kind == "castproc" then
    if under then glow(s); hud.mirUnder(s); return end   -- 2.2.0: the real proc, no cast-time guess
    return hud.showCastProc(s, def)
  elseif def.kind == "stacks" then
    local st = hud.stacks[def.name] or { n = 0, exp = 0 }
    hud.stacks[def.name] = st
    if def.name == "Arcane Blast" and hud.abc.show(s, def, st) then return end
    if under then glow(s); hud.mirUnder(s); return end   -- 2.2.0: Blizzard's count over the real buff
    if not aurasHidden() then          -- the real buff, whenever it can be read
      local a = hud.stackBuff(def)
      if a then
        st.n = plain(a.applications) or 1
        if st.n == 0 then st.n = plain(a.charges) or 1 end   -- Mage HUD 0.1.2: a buff of charges counts them
        if st.n == 0 then st.n = 1 end
        st.dur = plain(a.duration)   -- 0.1.2: the buff's own timer, when it says (Arcane Blast's 8 s or SoD's 15)
        local e = plain(a.expirationTime)
        -- Paladin HUD 0.1.4: no duration (Reckoning's stored attacks) = up till spent; 0.1.5: only for a slot whose buff
        -- has none (dur 0), so nothing timed is ever held up
        st.exp = (e == 0 and def.dur == 0) and math.huge or e or 0
        hud.markStackSeen(def.name)
      else
        st.n = 0
      end
    elseif hud.sideReading then
      local a = hud.stackBuff(def)
      if a then
        local n2 = plain(a.applications)
        if not n2 or n2 == 0 then n2 = plain(a.charges) end
        local e = plain(a.expirationTime)
        if n2 and n2 > 0 and e and e > 0 then
          st.n, st.exp, st.dur = n2, e, plain(a.duration)
          hud.markStackSeen(def.name)
        end
      end
    end
    if def.name == "Arcane Blast" and not aurasHidden() then hud.abc.seed(st, def) end
    glow(s)
    if st.n > 0 and GetTime() < st.exp then
      s.icon:SetDesaturated(false); s:SetAlpha(1); s.count:SetText(def.max > 1 and st.n or "")   -- 0.1.4: one charge, no count
      local d = (st.dur and st.dur > 0) and st.dur or def.dur   -- 0.1.2
      if st.exp == math.huge then s.cd:Clear() else s.cd:SetCooldown(st.exp - d, d) end
    else
      st.n = 0
      s.icon:SetDesaturated(true); s:SetAlpha(1); s.count:SetText(""); s.cd:Clear()
    end
  elseif def.kind == "icd" then   -- WildCHUD 0.1.0 (Druid HUD): a proc's internal cooldown, from its last proc (hud.omenAt)
    glow(s); s.count:SetText("")
    local at = hud.omenAt
    if at and GetTime() < at + def.icd then
      s.icon:SetDesaturated(true); s:SetAlpha(1)
      s.cd:SetCooldown(at, def.icd)
    else
      s.icon:SetDesaturated(false); s:SetAlpha(1); s.cd:Clear()
    end
  elseif def.kind == "usable" then
    -- 0.3.6, his (2026-10-20 [C]): "Execute isnt a cooldown, so the only relevant metric to track is wether its usable
    -- or not". No timer, not even the global cooldown's. Gold: in range and the game says yes; blue: in range, short
    -- of rage; dimmed: out of range (no target, or one above 20%), or the game says no (the wrong stance). Secret
    -- target health: bright and unlit, as nothing can be said.
    s.cd:Clear(); s.count:SetText(""); s.icon:SetVertexColor(1, 1, 1); s.icon:SetDesaturated(false); s:SetAlpha(1)
    glow(s)
    local range = true
    if def.under then range = hud.targetUnder(def.under); hud.underWatch = def.under end
    local ok, can, noPower = pcall(C_Spell.IsSpellUsable, LOC.loc(def.name))
    if ok then can, noPower = plain(can), plain(noPower) else can, noPower = nil, nil end
    if range == false then
      s.icon:SetDesaturated(true); s:SetAlpha(0.7)
    elseif def.powerTint and noPower then
      s.icon:SetVertexColor(0.4, 0.5, 1)
    elseif range and can and not def.quiet then
      glow(s, 1, 0.82, 0.2)   -- 0.1.0: a builder (quiet) never
    elseif range and can == false then
      s.icon:SetDesaturated(true); s:SetAlpha(0.7)
    end
  else
    local onCd = showCooldown(s, def.name)
    if def.under then   -- Paladin HUD 0.1.0: Hammer of Wrath, dimmed unless an enemy target is at or under 20%
      hud.underWatch = def.under
      if hud.targetUnder(def.under) == false then s.icon:SetDesaturated(true); s:SetAlpha(0.7) end
    end
    if def.powerTint or def.react or def.stance or def.shield then
      -- The game's own yes/no (Druid HUD's Shifting Power tint, 2.1.7): measured readable on Forever in combat for
      -- "not enough power"; whether the reactive yes (a dodge, a block, under 20%) reads in combat is unmeasured.
      local ok, can, noPower = pcall(C_Spell.IsSpellUsable, LOC.loc(def.name))
      can, noPower = ok and plain(can), ok and plain(noPower)
      -- 0.3.7: out of the stance it needs, red over everything (his: "red unless theyre in berserker stance"); an
      -- unknown stance draws no red. 0.3.8: no shield on, where one is needed, red the same way.
      local wrong = hud.wrongFor(def)
      if wrong then s.icon:SetVertexColor(1, 0.3, 0.3)
      elseif def.powerTint and noPower then s.icon:SetVertexColor(0.4, 0.5, 1) else s.icon:SetVertexColor(1, 1, 1) end
      if def.react and can and not onCd and not wrong then glow(s, 1, 0.82, 0.2) else glow(s) end
    end
  end
end

-- WildCHUD 0.1.9, a player's ask on WildCHUD's page (2026-11-22): "Any way to have the skill icons detect range?"
-- His go-ahead: "yes go for it". Red, the wrong stance's red, when the game says your target is out of the slot's
-- spell's range, as on Blizzard's bars. Forever answers C_Spell.IsSpellInRange in a fight, in the open world and in
-- dungeons (his readings, 2026-11-22). No target, a spell with no range or the wrong kind of target (a heal on an
-- enemy), an unknown spell or a hidden answer all say nil: no red. Slots that read you (buffs) or no spell (items,
-- imbues, totems, the proc timer) never ask. Order: the wrong stance's red, then range's, then the blue of short
-- power, which range's red covers.
hud.noRange = { buff = true, item = true, imbue = true, totem = true, icd = true }
hud.outOfRange = function(def)
  if hud.noRange[def.kind] then return false end
  local f = (C_Spell and C_Spell.IsSpellInRange) or IsSpellInRange
  if not f then return false end
  local ok, r = pcall(f, LOC.loc(def.name), "target")
  if not ok then return false end
  r = plain(r)
  return r == false or r == 0   -- the old global answers 1/0
end
local function showSlot(s, def, hasTarget, i)
  if s.rangeRed then s.icon:SetVertexColor(1, 1, 1); s.rangeRed = nil end   -- only the red this drew, before the kind's own
  local aura = hud.showSlotKind(s, def, hasTarget, i)
  local rdef = (hasTarget and not hud.testing) and def or nil   -- what the range ticker asks about
  if s.rangeDef ~= rdef or hud.rangesDirty then   -- WildCHUD 0.2.8: ask the game only when target or slot changes
    s.rangeDef = rdef
    s.rangeNow = (rdef and hud.outOfRange(rdef)) and true or nil
  end
  if s.rangeNow and s.rangeDef then s.icon:SetVertexColor(1, 0.3, 0.3); s.rangeRed = true end
  return aura
end

-- 2.2.1: icons by file ID, for spells this character hasn't learned: the client gives a spell's texture by name only
-- once it is known, so the Test (which shows every slot) would draw "?" for them. 0.1.0: the warrior skill lines'
-- copies in Forever's own tables (SkillLineAbility 26/256/257 and SpellMisc, wago DB2 1.60.1.70425). Used only when
-- the name gives nothing.
hud.iconFile = C.iconFile or {}   -- the class's file: SpellMisc's icons for its own IDs

-- A spell entry's picture: for its slot, and (0.3.17, Druid HUD 2.4.7) for edit mode's list of the other specs' icons.
function hud.defTexture(def)
  local tex = def.icon   -- 2.1.14: a fixed icon for buffs that are no spell of yours
  if not tex and def.kind == "totem" then tex = hud.totemIcon(def) end   -- 0.1.0: the slot's last totem
  if not tex and def.iconSpell then pcall(function() tex = C_Spell.GetSpellTexture(LOC.loc(def.iconSpell)) end) end   -- 2.1.35
  if not tex then pcall(function() tex = C_Spell.GetSpellTexture(LOC.loc(def.name)) end) end
  if not tex and def.iconFrom then pcall(function() tex = C_Spell.GetSpellTexture(LOC.loc(def.iconFrom)) end) end
  -- 2.2.1: the client may answer an unlearned name with its own question mark; that is no icon.
  local t = plain(tex)   -- never compare a secret
  if t == 134400 or (type(t) == "string" and t:lower():find("questionmark")) then tex = nil end
  if not tex then tex = hud.iconFile[def.name] or (def.base and hud.iconFile[def.base]) end   -- 2.2.1
  return tex
end

-- Mage HUD 0.1.0: a slot of several spells (the Armor) shows the one that's up, its picture read off the aura out of
-- combat; with none up, the slot's own picture again. In combat the mirror draws the real one, and a remembered buff
-- (no picture) keeps the last.
hud.liveIcon = function(s, def, aura)
  local t = aura and plain(aura.icon)
  if t then
    if s.liveTex ~= t then s.icon:SetTexture(t); s.liveTex = t end
  elseif not aura and s.liveTex then
    s.icon:SetTexture(hud.defTexture(def) or 134400); s.liveTex = nil
  end
end
-- WildCHUD 0.1.0 (Warlock): the same by a spell's name, for a debuff timed from your cast while the aura is hidden
hud.liveIconOf = function(s, def, name)
  local t
  pcall(function() t = plain(C_Spell.GetSpellTexture(LOC.loc(name))) end)
  t = t or hud.iconFile[name]
  if t and s.liveTex ~= t then s.icon:SetTexture(t); s.liveTex = t end
end

local function iconFor(s, def)
  s.itemTex = nil         -- 2.1.15: item slots repaint their icon in showItem
  s.liveTex = nil         -- Mage HUD 0.1.0: hud.liveIcon
  if s.under then s.under:Hide() end   -- Shaman HUD 0.1.0: slots are reused across specs: no totem picture carried over
  s.icon:SetTexture(hud.defTexture(def) or 134400)
  s.icon:SetVertexColor(1, 1, 1)   -- slots are reused across forms: no tint carried over
  s.icon:SetAlpha(1)               -- 2.2.0: nor a mirror's dimmed icon
  glow(s)
  if s.note then s.note:SetText("") end
  s.fitOwn = def.fitOwn
  s.label:SetText(hud.labelText(def))
  s.label:SetShown(db.nametags ~= false and not s.namesCovered)   -- 2.4.0, his: an option to turn nametags off, "Nametags"
  hud.fitLabel(s)
end

---------------------------------------------------------------------------------------------
-- Mana regen: the five-second rule and the tick.
--
-- When mana goes down, spirit regen stops for five seconds; the spark sweeps the mana bar
-- in orange over those five seconds. Afterwards, if mana has been arriving in steps two
-- seconds apart (vanilla ticks), a white spark sweeps once per tick so you can see the
-- next one coming, and the last tick's size shows at the bar's right end. If mana arrives
-- continuously instead (the modern engine's regen), there is no tick to draw and only the
-- five-second sweep is shown. Readable only while the client lets addons see mana; while
-- it is secret the five-second rule is started from mana-costing casts instead.
---------------------------------------------------------------------------------------------
local regen = { last = nil, fsrAt = nil, gainAt = nil, gain = nil, ticking = false, fast = 0 }

local function readMana()
  local ok, m = pcall(UnitPower, "player", MANA)
  local ok2, mx = pcall(UnitPowerMax, "player", MANA)
  if not ok or not ok2 then return nil, nil end
  return m, mx
end

local function onManaChanged()
  local m = plain((readMana()))
  if not m then regen.last = nil; return end
  local now = GetTime()
  if regen.last then
    if m < regen.last then
      regen.fsrAt = now
    elseif m > regen.last then
      if regen.gainAt then
        local dt = now - regen.gainAt
        if dt > 1.7 and dt < 2.4 then
          regen.ticking, regen.fast = true, 0
        elseif dt < 1.2 then
          regen.fast = regen.fast + 1
          if regen.fast >= 3 then regen.ticking = false end
        end
      end
      regen.gainAt, regen.gain = now, m - regen.last
    end
  end
  regen.last = m
end

local function onSpellcast(spellID)
  -- Only needed when mana itself cannot be read.
  if plain((readMana())) then return end
  local id = plain(spellID)
  if not id or not C_Spell or not C_Spell.GetSpellPowerCost then return end
  local ok, costs = pcall(C_Spell.GetSpellPowerCost, id)
  if not ok or type(costs) ~= "table" then return end
  for _, c in ipairs(costs) do
    local t, n = plain(c.type), plain(c.cost)
    if t == MANA and n and n > 0 then regen.fsrAt = GetTime(); return end
  end
end

local manaHost -- the bar currently showing mana, or nil
local function hideSpark() spark:Hide(); sparkCore:Hide() end
local function stopSparkDrive()
  if hud.sparkDriving then hud.sparkDriving = false; hud:SetScript("OnUpdate", nil) end
end
local function drawSpark()
  if not manaHost or not manaHost:IsShown() or not db or not db.shown or (hud:GetAlpha() or 1) <= 0.01 then
    hideSpark(); stopSparkDrive(); return
  end
  local now = GetTime()
  local frac, r, g, b
  if regen.fsrAt and now - regen.fsrAt < 5 then
    frac, r, g, b = (now - regen.fsrAt) / 5, 1, 0.6, 0.2
  elseif regen.ticking and regen.gainAt and now - regen.gainAt < 10 then
    local m, mx = readMana()
    m, mx = plain(m), plain(mx)
    if m and mx and m >= mx then hideSpark(); stopSparkDrive(); return end
    frac, r, g, b = ((now - regen.gainAt) % 2) / 2, 1, 1, 1
  else
    hideSpark(); stopSparkDrive(); return
  end
  if not hud.sparkDriving then hud.sparkDriving = true; hud:SetScript("OnUpdate", drawSpark); hud.sparkAt = nil end
  -- 0.2.14: 30 frames a second is smooth for a spark that crosses the bar in 2-5 s. It skips the
  -- widget writes and the mana read on the frames between.
  if hud.sparkAt and now - hud.sparkAt < 0.033 then return end
  hud.sparkAt = now
  local S = hud.sparkState or {}
  hud.sparkState = S
  local w, h = manaHost:GetWidth(), manaHost:GetHeight()
  local x = frac * w
  if S.host ~= manaHost then
    S.host = manaHost
    spark:ClearAllPoints(); spark:SetPoint("CENTER", manaHost, "LEFT", x, 0)
    sparkCore:ClearAllPoints(); sparkCore:SetPoint("CENTER", manaHost, "LEFT", x, 0)
  else
    spark:SetPoint("CENTER", manaHost, "LEFT", x, 0)
    sparkCore:SetPoint("CENTER", manaHost, "LEFT", x, 0)
  end
  if S.h2 ~= h * 2 then S.h2 = h * 2; spark:SetHeight(h * 2) end
  if S.h ~= h then S.h = h; sparkCore:SetHeight(h) end
  if S.r ~= r or S.g ~= g or S.b ~= b then
    S.r, S.g, S.b = r, g, b
    spark:SetVertexColor(r, g, b); sparkCore:SetVertexColor(r, g, b)
  end
  spark:Show(); sparkCore:Show()
end

local function drawGain(host)
  if regen.gain and regen.gainAt and GetTime() - regen.gainAt < 10 and regen.ticking then
    host.gain:SetText("+" .. regen.gain)
  else
    host.gain:SetText("")
  end
end

---------------------------------------------------------------------------------------------
-- The update.
---------------------------------------------------------------------------------------------
local currentMode
local activeSlots, activeRow, activeUtil = {}, {}, {}

-- 0.2.0 (2026-10-20 [C]), his: "Right now the abilitys are tied to stances, We want them to reflect relevant
-- abilities for each spec warrior has". The menu's pick (db.spec) when it names a spec; else the spec holding the
-- most talent points (hud.specFromTrees); before the first point, the class's leveling spec (its file).
local function currentModeKey()
  if C.modeKey then return C.modeKey(db, known, hud.talents) end   -- WildCHUD 0.1.0 (Druid): the form, not the talents
  if db and MODES[db.spec] then return db.spec end
  return hud.specAuto or C.LEVELING
end

local function usable(def)
  -- Several possible spellbook names (alt): take the first one known; with nothing known,
  -- the first the client has at all.
  if def.alt then
    def.base = def.base or def.name
    local pick
    -- Paladin HUD 0.1.3: the aura or blessing PallyPower assigns you, when there is one (hud.pp)
    local want = def.pp and hud.pp.assigned(def.pp)
    def.ppOn = want or nil
    if want and (known[want] or next(known) == nil) then pick = want end
    for i = 0, pick and -1 or #def.alt do
      local n = i == 0 and def.base or def.alt[i]
      if known[n] then pick = n; break end
    end
    if not pick then
      for i = 0, #def.alt do
        local n = i == 0 and def.base or def.alt[i]
        if spellExists(n) then pick = n; break end
      end
    end
    def.name = pick or def.base
  end
  if def.unlessKnown and known[def.unlessKnown] then return false end
  -- /chud showall: everything, known or not (his ask: not timed; it stays until off).
  -- legacy: Classic-only spells Forever replaced (Feral FF by plain Faerie Fire, Tiger's Fury
  -- by Shifting Power); shown only when known, or showall doubles them up (his screenshots,
  -- 2026-10-05: "some duplicate entries").
  -- 0.1.3 (Druid HUD 2.1.11/2.1.14): Clearcasting shows once. The brackets in Radiant and Smooth, the icon in Plain
  -- (his, for Druid HUD: "plain can use the clearcasting icon instead of the wings for a more vanilla style hud").
  -- "Track Clearcasting procs" (db.overlay) switches it off, before showall, so showall keeps that choice. It is a
  -- buff, never a spellbook spell: shown once Elemental Focus is learned or a proc has been seen.
  if (def.ccIcon or def.kind == "icd") and not (db and db.overlay) then return false end   -- Druid HUD: Omen's cooldown too
  if def.ccIcon and db.theme ~= "plain" then return false end
  if def.ccIcon then return hud.showAll or hud.testing or hud.ccKnown() end
  -- 2.2.1: the Test shows every slot too, for its 15 seconds (see hud.showTest).
  if hud.showAll or hud.testing then return (not def.legacy) or known[def.name] or false end
  if def.kind == "item" then return hud.itemShown(def) end
  if def.kind == "icd" then return known[def.name] or (db and db[hud.CC_SEEN]) or false end   -- Druid HUD: Omen of Clarity's
  if def.kind == "imbue" and def.hand then   -- Rogue HUD 0.1.0: a poison known and a weapon in that hand (unreadable gear: shown); Shaman HUD's, no hand, goes by its spell
    if hud.weaponIn(def.hand) == false then return false end
    if next(known) == nil then return true end
    for n in pairs(known) do
      local base = LOC.en((n:gsub(" [IVX]+$", "")))   -- a poison's rank ("II") off, then its English name
      if hud.POISONS[base] then return true end
    end
    return false
  end
  if def.kind == "stacks" then
    return (hud.talents and (hud.talents[def.name] or 0) > 0) or hud.stackSeen(def.name)
  end
  if def.kind == "castproc" then return (hud.talents and (hud.talents[def.name] or 0) > 0) or false end
  if def.needTalent then return (hud.talents and (hud.talents[def.needTalent] or 0) > 0) or false end   -- Mage HUD 0.1.0
  if def.kind == "totem" then   -- Shaman HUD 0.1.0: a totem slot shows once you know a totem of its element
    if next(known) == nil then return true end
    for _, n in ipairs(def.totems) do if known[n] then return true end end
    return false
  end
  if not spellExists(def.name) then return false end
  if next(known) == nil then return true end
  if def.unlessKnown and known[def.unlessKnown] then return false end
  -- 0.1.0: every spell slot waits until the spell is learned, debuffs too (Druid HUD drew its debuffs and heals over
  -- time whenever the client had the spell), so a leveling warrior's rows grow as the trainer teaches. WildCHUD 0.1.0:
  -- the druid keeps Druid HUD's rule (C.AURAS_UNLEARNED): only a cooldown, an active and a self-buff wait.
  if C.AURAS_UNLEARNED and not (def.kind == "cd" or def.kind == "active" or def.kind == "debuffcd" or def.selfBuff) then return true end
  return known[def.name] or false
end

-- 2.2.1, his report: "our bars need a little more spacing between the first and second row,
-- innervate clips on "test player"". The bottom row is 14 px lower (top -122, or -134 under the
-- combo row): the name over an Innervate (BOTTOM to the icon's TOP, +2) used to sit in the top
-- row's label band. The frame grew by the same 14 px.
local function buildSlots(mode)
  wipe(activeSlots)
  hud.sideList = nil
  hud.mirClearWants()
  -- 0.3.17 (Druid HUD 2.4.7): icons added from other specs (edit mode) keep the row they have there, after this spec's
  -- own. One that finds its row full goes in another: the top row's into the bottom row, the bottom row's into the top,
  -- the utility row's into the bottom, then the top. So a ticked icon is drawn while a row has room.
  local added, overTop, overBot, overUtil = hud.added(hud.layoutForm()), {}, {}, {}
  for _, def in ipairs(mode.slots) do
    if #activeSlots < MAXSLOTS and usable(def) then activeSlots[#activeSlots + 1] = def end
  end
  for _, e in ipairs(added) do
    if e.row == "top" and usable(e.def) then
      if #activeSlots < MAXSLOTS then activeSlots[#activeSlots + 1] = e.def else overTop[#overTop + 1] = e.def end
    end
  end
  wipe(activeRow)
  -- 2.1.26, his rule: "Mark thorns, grasp omen, each bottom row ends this way". A mode's own
  -- bottom-row slots go after the shared buff their after names (the last, unless they name one: Rogue HUD's off hand poison), in order.
  for _, d in ipairs(mode.long or {}) do   -- 0.3.5: lead slots go before the buffs (his Arms order: Sweep, Shout)
    if d.lead and #activeRow < #rowSlots and usable(d) then activeRow[#activeRow + 1] = d end
  end
  -- WildCHUD 0.1.0 (Druid HUD's rule): a class file's C.LONG_AFTER is the buff a slot with no after follows, and the
  -- top row's overflow goes there too (the druid's Thorns: "Mark thorns, grasp omen, each bottom row ends this way")
  local anchor, spilled = C.LONG_AFTER, false
  for bi, def in ipairs(BUFFROW) do
    if #activeRow < #rowSlots and usable(def) then activeRow[#activeRow + 1] = def end
    for _, d in ipairs(mode.long or {}) do
      local after = d.after or anchor
      local here = after == nil and bi == #BUFFROW or after == (def.base or def.name)
      if not d.lead and here and #activeRow < #rowSlots and usable(d) then activeRow[#activeRow + 1] = d end
    end
    for _, e in ipairs(added) do   -- 0.3.17: an added bottom-row icon, after this spec's own (a lead one too)
      local d = e.def
      local after = d.after or anchor
      local here = after == nil and bi == #BUFFROW or after == (def.base or def.name)   -- Paladin HUD 0.1.2: the 0.1.0 rule
      if e.row == "bottom" and here and usable(d) then
        if #activeRow < #rowSlots then activeRow[#activeRow + 1] = d else overBot[#overBot + 1] = d end
      end
    end
    if anchor and anchor == (def.base or def.name) then
      for _, d in ipairs(overTop) do if #activeRow < #rowSlots then activeRow[#activeRow + 1] = d end end
      spilled = true
    end
  end
  if not spilled then
    for _, d in ipairs(overTop) do if #activeRow < #rowSlots then activeRow[#activeRow + 1] = d end end
  end
  wipe(activeUtil)   -- 0.3.0: the utility row
  for _, def in ipairs(mode.util or {}) do
    if #activeUtil < #utilSlots and usable(def) then activeUtil[#activeUtil + 1] = def end
  end
  for _, e in ipairs(added) do
    if e.row == "util" and usable(e.def) then
      if #activeUtil < #utilSlots then activeUtil[#activeUtil + 1] = e.def else overUtil[#overUtil + 1] = e.def end
    end
  end
  for _, d in ipairs(overBot) do if #activeSlots < MAXSLOTS then activeSlots[#activeSlots + 1] = d end end
  for _, d in ipairs(overUtil) do
    if #activeRow < #rowSlots then activeRow[#activeRow + 1] = d elseif #activeSlots < MAXSLOTS then activeSlots[#activeSlots + 1] = d end
  end
  -- 2.4.0 (2026-10-08 [A]): hidden icons and rows (editmode.lua); freehand spots are laid in layoutRow.
  hud.arrange(activeSlots, activeRow, activeUtil)
  for i = 1, MAXSLOTS do
    local s, def = slots[i], activeSlots[i]
    s.def = def
    if def then iconFor(s, def); s:Show(); hud.mirPlace(def, s); if hud.hideInPlay(def) then s:Hide() end else s:Hide(); glow(s) end
  end
  for i = 1, #rowSlots do
    local s, def = rowSlots[i], activeRow[i]
    s.def = def
    if def then iconFor(s, def); s:Show(); hud.mirPlace(def, s); if hud.hideInPlay(def) then s:Hide() end else s:Hide() end
  end
  for i = 1, #utilSlots do
    local s, def = utilSlots[i], activeUtil[i]
    s.def = def
    if def then iconFor(s, def); s:Show(); hud.mirPlace(def, s) else s:Hide(); glow(s) end
  end
  layoutRow(slots, #activeSlots, ICON, (hud.comboOn(mode) and -70 or -58) + hud.wsLift - hud.rowShift)
  -- The buff row's labels are wider than its 26 px icons (2.0.1: his screenshots read
  -- "MarkThornsGrasp"), so that row keeps at least 18 px between icons, room for each label.
  layoutRow(rowSlots, #activeRow, SMALL, (hud.comboOn(mode) and -134 or -122) + hud.wsLift - hud.rowShift, SMALL_LABEL_GAP)
  -- 0.3.0: the utility row has no stock place; its socket's top (E.tops) is the whole of its y
  layoutRow(utilSlots, #activeUtil, SMALL, 0, SMALL_LABEL_GAP)
  hud.mirApply()
end

hud.relayout = function(combo)
  layoutRow(slots, #activeSlots, ICON, (combo and -70 or -58) + hud.wsLift - hud.rowShift)
  layoutRow(rowSlots, #activeRow, SMALL, (combo and -134 or -122) + hud.wsLift - hud.rowShift, SMALL_LABEL_GAP)
  layoutRow(utilSlots, #activeUtil, SMALL, 0, SMALL_LABEL_GAP)
end

-- Mana as 0-100 through Blizzard's own curve, which also works while mana is secret.
local function manaPercent()
  local curve = CurveConstants and CurveConstants.ScaleTo100
  if not UnitPowerPercent or not curve then return nil end
  local ok, v = pcall(UnitPowerPercent, "player", MANA, false, curve)
  if ok then return v end
end

-- Whether this form's combo row shows (2.4.6, a player's ask, Vryllak: "hide/remove combo points ... from other
-- add-ons"; his call, "allow the bar to be turned off in /edit since thats a deeper level edit request"). Hidden, the
-- stack closes up as in a form without one. Edit mode's Hide combo box, stored with the form's hidden pieces.
function hud.comboOn(mode)
  return (mode and mode.combo and not (hud.edit.pieceHidden and hud.edit.pieceHidden("combo"))) and true or false
end

-- Health as 0-100 the same way (2.4.6, his: "can it show health as a % value as well though like mana").
local function healthPercent()
  local curve = CurveConstants and CurveConstants.ScaleTo100
  if not UnitHealthPercent or not curve then return nil end
  local ok, v = pcall(UnitHealthPercent, "player", false, curve)
  if ok then return v end
end

-- Numbers on every bar, and the percentage on mana and health. Secret values cannot be compared or
-- formatted in Lua, but FontString:SetFormattedText takes them (AllowedWhenTainted on this
-- client), so they are handed over as they are.
local function setBar(b, cur, max, percent)   -- percent: manaPercent or healthPercent, for the (n%)
  if secret(cur) or secret(max) then
    b._bCur, b._bMax, b._tCur, b._tMax, b._tPct = nil, nil, nil, nil, nil
    pcall(b.SetMinMaxValues, b, 0, max)
    pcall(b.SetValue, b, cur)
    local ok = false
    if percent then
      local p = percent()
      if p ~= nil then ok = pcall(b.text.SetFormattedText, b.text, "%d / %d  (%.0f%%)", cur, max, p) end
    end
    if not ok then ok = pcall(b.text.SetFormattedText, b.text, "%d / %d", cur, max) end
    if not ok then ok = pcall(b.text.SetText, b.text, cur) end
    if not ok then b.text:SetText("") end
    return nil, nil
  end
  cur, max = cur or 0, max or 0
  local top = max > 0 and max or 1
  if b._bMax ~= top then b:SetMinMaxValues(0, top); b._bMax = top end
  if b._bCur ~= cur then b:SetValue(cur); b._bCur = cur end
  local pct = percent and max > 0 and math.floor(cur / max * 100 + 0.5) or nil
  if b._tCur ~= cur or b._tMax ~= max or b._tPct ~= pct then
    b._tCur, b._tMax, b._tPct = cur, max, pct
    if max <= 0 then
      b.text:SetText("")
    elseif pct then
      b.text:SetFormattedText("%d / %d  (%d%%)", cur, max, pct)
    else
      b.text:SetFormattedText("%d / %d", cur, max)
    end
  end
  return cur, max
end

-- 0.1.3 (Druid HUD): Clearcasting each update. A proc read (for real or from the costs) marks it seen, for the Plain
-- icon and Omen of Clarity's timer. WildCHUD 0.2.12: no Clearcasting overlay is drawn here; bundled SAO draws it.
function hud.cc.update(mode)
  if not C.clearcasting then return end   -- the class file's (Shaman HUD); every other class: no reads
  local C = hud.cc
  if not aurasHidden() then C.byCost() end   -- normal costs, collected out of combat
  local a = findAura("player", "HELPFUL", "Clearcasting")
  if a and not db[hud.CC_SEEN] then db[hud.CC_SEEN] = true; currentMode = nil end
  -- Druid HUD: Omen of Clarity's internal cooldown (an icd slot): a new proc (seenAt moves) starts it, in any form
  if C.seenAt and C.seenAt ~= hud.omenLast then
    hud.omenLast, hud.omenAt = C.seenAt, C.seenAt
    if not db[hud.CC_SEEN] then db[hud.CC_SEEN] = true; currentMode = nil end
  end
end

-- WildCHUD 0.1.2 (Druid HUD 2.4.9): Korbraga's asks on Druid HUD's CurseForge page (2026-11-08), built at his go-ahead ("lets go with a and get it
-- worked up so i can see it in wow forever"). These two are the druid's: energy in every form and the shift marks.
-- Both are off until ticked.
-- Energy: "can it be made so the energy bar is always visible? The new talents let you retain energy when you shift".
-- A form whose own bar is mana shows energy in the thin slot under it, the slot Cat and Bear give to mana, so nothing
-- moves. Bear Form, which emptied energy until Forever changed Furor, has a bar of its own since 2026-11-20 (see
-- hud.energyRead). The client's numbers go to the bar as they come, secret or not; a pool it reports empty (max 0)
-- hides the bar rather than draw a guess.
function hud.energyUnder(preview)
  if not (C.forms and db and db.energyAll and hud.manaOn and known["Cat Form"]) then return false end
  local E = (Enum and Enum.PowerType and Enum.PowerType.Energy) or 3
  local ok, e = pcall(UnitPower, "player", E)
  local ok2, ex = pcall(UnitPowerMax, "player", E)
  if not ok or not ok2 then return false end
  if not secret(ex) and (ex or 0) <= 0 then
    if not preview then return false end
    e, ex = 100, 100                                         -- edit mode lights every tracker, as the power preview does
  end
  paintBar(manaBar, E)
  manaBar.gain:SetText("")
  manaBar:Show()
  setBar(manaBar, e, ex, nil)
  return true
end
-- 2026-11-20 [C]: Bear Form's energy bar, under mana (see hud.energyRead above hud.placeStack). Hidden in every other
-- form, and whenever mana isn't drawn (it hangs from the mana bar).
function hud.energyBear(preview, under)
  local eb = hud.energyBar
  local ok, e, ex
  if under and hud.energyRoom then ok, e, ex = hud.energyRead(preview) end
  if not ok then eb:Hide(); return end
  paintBar(eb, (Enum and Enum.PowerType and Enum.PowerType.Energy) or 3)
  eb:Show()
  setBar(eb, e, ex, nil)
end

-- Shift marks: "Marks on the mana bar that show the cost of shifting" (his pick of two, "a"). One mark per combat form
-- you know, at the mana it costs to shift into it, in the color of the form's name; forms that cost the same share
-- the mark, split top to bottom. The cost is the game's (GetSpellPowerCost, never secret), so a talent that cuts it
-- counts, and a free shift (Clearcasting) draws none. Each mark rides an invisible bar of its own, filled as far as
-- the cost is of your mana: the client lays the fill out, so a secret mana pool still places it.
hud.SHIFT_FORMS = { { "Cat Form", mode = "cat" }, { "Dire Bear Form", "Bear Form", mode = "bear" }, { "Moonkin Form", mode = "balance" } }
function hud.shiftCost(names)
  for _, n in ipairs(names) do
    if known[n] then
      local cost
      pcall(function()
        for _, c in ipairs(C_Spell.GetSpellPowerCost(LOC.loc(n)) or {}) do
          if plain(c.type) == MANA then cost = plain(c.cost) end
        end
      end)
      return cost
    end
  end
end
function hud.shiftMarks(host)
  local on = C.forms and db and db.shiftMarks and host and host:IsShown()
  for _, b in ipairs({ bar, manaBar }) do
    if b.shiftLines and (b ~= host or not on) then for _, t in ipairs(b.shiftLines) do t:Hide() end end
  end
  if not on then
    if hud.shiftBars then for _, sb in ipairs(hud.shiftBars) do sb:Hide() end end
    return
  end
  local F = hud.SHIFT_FORMS
  if not hud.shiftBars then
    hud.shiftBars = {}
    for i = 1, #F do
      local sb = CreateFrame("StatusBar", nil, hud)
      sb:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
      sb:SetStatusBarColor(0, 0, 0, 0)                       -- never seen: only its fill's right edge is used
      hud.shiftBars[i] = sb
    end
  end
  if not host.shiftLines then
    host.shiftLines = {}
    for i = 1, #F do
      local edge = host:CreateTexture(nil, "OVERLAY", nil, -6)   -- over the fill, gloss and frame art, under the numbers
      edge:SetColorTexture(0, 0, 0, 0.85)
      local line = host:CreateTexture(nil, "OVERLAY", nil, -5)
      local c = MODES[F[i].mode].color
      line:SetColorTexture(c[1], c[2], c[3], 1)
      host.shiftLines[2 * i - 1], host.shiftLines[2 * i] = edge, line
    end
  end
  local _, mx = readMana()
  local costs = {}
  for i = 1, #F do
    local c = hud.shiftCost(F[i])
    if c and c > 0 and (secret(mx) or (mx and c < mx)) then costs[i] = c end
  end
  local h = host:GetHeight()
  for i = 1, #F do
    local sb, edge, line, c = hud.shiftBars[i], host.shiftLines[2 * i - 1], host.shiftLines[2 * i], costs[i]
    if c then
      local k, r = 0, 0                                        -- the forms on this mark, and this one's place (top first)
      for j = 1, #F do if costs[j] == c then k = k + 1; if j < i then r = r + 1 end end end
      if sb.host ~= host then sb:ClearAllPoints(); sb:SetAllPoints(host); sb.host = host end
      pcall(sb.SetMinMaxValues, sb, 0, mx)
      sb:SetValue(c)
      sb:Show()
      local key = k .. "/" .. r .. "/" .. h
      if line.key ~= key then
        line.key = key
        local fill = sb:GetStatusBarTexture()
        edge:ClearAllPoints(); edge:SetPoint("CENTER", fill, "RIGHT", 0, 0); edge:SetSize(4, h)
        line:ClearAllPoints(); line:SetPoint("TOP", fill, "TOPRIGHT", 0, -h * r / k); line:SetSize(2, h / k)
      end
      edge:SetShown(r == 0); line:Show()
    else
      sb:Hide(); edge:Hide(); line:Hide()
    end
  end
end

-- Personal addition: click-to-cast in combat too. Every slot has one secure button per
-- form ("mode"), made on UIParent so the HUD's frames stay unprotected. Out of combat,
-- each form is laid out once to read where every shown icon lands and which spell or
-- item it holds; its buttons are placed there and get their secure spell/item
-- attributes. A visibility state driver on the shapeshift form shows the right form's
-- buttons in combat, so the game does the cast and the HUD can still change rows.
hud.parkClick = function(c)
  if not c then return end
  c.armedKey = nil
  c.mouseOn = false   -- 0.2.34: the button was mouse-disabled; armForm must not think it is still on
  if c.on or c.vis ~= "hide" then
    c.on = false
    c:SetAttribute("type1", nil)
    c:SetAttribute("spell", nil)
    c:SetAttribute("item", nil)
    c:EnableMouse(false)
    if c.vis ~= "hide" and type(RegisterStateDriver) == "function" then
      c.vis = "hide"
      pcall(RegisterStateDriver, c, "visibility", "hide")
    end
  end
end
hud.hideAllClicks = function()
  if InCombatLockdown and InCombatLockdown() then return end
  for _, list in ipairs({ slots, rowSlots, utilSlots }) do
    for _, s in ipairs(list) do
      if s.clicks then for _, c in pairs(s.clicks) do hud.parkClick(c) end end
    end
  end
end
hud.clickButton = function(s, form)
  s.clicks = s.clicks or {}
  local c = s.clicks[form]
  if c then return c end
  c = CreateFrame("Button", nil, UIParent, "SecureActionButtonTemplate")
  -- MEDIUM, just over the HUD: a HIGH button sat over Blizzard windows (talents at MEDIUM, level 5000+) and
  -- caught their clicks even while the HUD itself was behind them. Low level keeps it under game panels.
  c:SetFrameStrata("MEDIUM")
  c:SetFrameLevel((hud:GetFrameLevel() or 1) + 10)
  c:RegisterForClicks("AnyDown")
  c:EnableMouse(false)
  if type(RegisterStateDriver) == "function" then pcall(RegisterStateDriver, c, "visibility", "hide") end
  c:SetScript("OnEnter", function(self)
    local d = self.clickDef
    if not self.on or not d or not d.name then return end
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(LOC.spell(d.name) or d.name, 1, 1, 1)
    GameTooltip:Show()
  end)
  c:SetScript("OnLeave", function() GameTooltip:Hide() end)
  s.clicks[form] = c
  return c
end
-- Personal addition: keybinds for the HUD icons. Each slot has a hidden secure key
-- button per form with the same spell or item as its click button. The player binds a key
-- to it with the game's own bindings (SetBindingClick, saved in the normal bindings), so
-- it works in and out of combat without moving the mouse. "Bind keys" mode: hover an
-- icon and press a key; Delete clears it; Escape closes.
hud.keyBtns = {}
hud.keyBtnName = function(rowKey, i, form)
  -- Spec classes: one key per spot, so the same keys work in every spec (a spec can only change
  -- out of combat, when the spot's spell can be re-armed). Forms classes: one set per form.
  if not C.forms then return "WildCHUDKey_" .. tostring(rowKey) .. tostring(i) end
  local f = tostring(form or "form"):gsub("[^%w]", "_")
  return "WildCHUDKey_" .. tostring(rowKey) .. tostring(i) .. "_" .. f
end
hud.keyButton = function(rowKey, i, form)
  local name = hud.keyBtnName(rowKey, i, form)
  local b = hud.keyBtns[name]
  if b then return b end
  b = CreateFrame("Button", name, UIParent, "SecureActionButtonTemplate")
  b:SetFrameStrata("MEDIUM")
  b:SetFrameLevel((hud:GetFrameLevel() or 1) + 9)
  b:RegisterForClicks("AnyDown")
  b:EnableMouse(false)
  b:SetSize(1, 1)
  b:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
  b:Show()
  b.form, b.rowKey, b.idx = form, rowKey, i
  hud.keyBtns[name] = b
  return b
end
hud.setKeyButton = function(b, kind, value)
  if not b then return end
  -- 0.2.14: skip the secure attribute writes when the button already holds this spell or item.
  if b._kind == kind and b._value == value then return end
  b._kind, b._value = kind, value
  if kind == "item" then
    -- Same string form the click buttons need on this client (see hud.armForm).
    b:SetAttribute("type1", "item"); b:SetAttribute("item", "item:" .. tostring(value)); b:SetAttribute("spell", nil)
  elseif kind == "spell" then
    b:SetAttribute("type1", "spell"); b:SetAttribute("spell", value); b:SetAttribute("item", nil)
  else
    b:SetAttribute("type1", nil); b:SetAttribute("spell", nil); b:SetAttribute("item", nil)
  end
  b:SetAttribute("unit", nil)
end
hud.keyActionName = function(name) return "CLICK " .. tostring(name) .. ":LeftButton" end
hud.keyBound = function(name)
  if type(GetBindingKey) ~= "function" then return nil end
  local ok, k = pcall(GetBindingKey, hud.keyActionName(name))
  return ok and k or nil
end
hud.keyText = function(key)
  if type(key) ~= "string" then return "" end
  local t
  pcall(function()
    if GetBindingText then t = GetBindingText(key, "KEY_", true) or GetBindingText(key) end
  end)
  if type(t) == "string" and t ~= "" then return t end
  return key
end
hud.refreshKeyLabels = function()
  local form = hud.modeKey
  if not form then return end
  for li, list in ipairs({ slots, rowSlots, utilSlots }) do
    local rowKey = hud.rowKeys[li]
    for i, s in ipairs(list) do
      if s.key then
        local txt
        if s.def and s:IsShown() then
          local name = hud.keyBtnName(rowKey, i, form)
          local kb = hud.keyBtns[name]
          if kb and kb:GetAttribute("type1") then
            local key = hud.keyBound(name)
            if key then txt = hud.keyText(key) end
          end
        end
        if txt and txt ~= "" then s.key:SetText(txt); s.key:Show() else s.key:Hide() end
      end
    end
  end
end
hud.unbindKey = function(name)
  if type(GetBindingKey) ~= "function" or type(SetBinding) ~= "function" then return end
  local action = hud.keyActionName(name)
  for _ = 1, 8 do
    local k = GetBindingKey(action)
    if not k then break end
    SetBinding(k)
  end
  if SaveBindings and GetCurrentBindingSet then pcall(SaveBindings, GetCurrentBindingSet()) end
end
hud.bindKey = function(name, key)
  if type(SetBindingClick) ~= "function" then error("SetBindingClick is missing") end
  hud.unbindKey(name)
  SetBindingClick(key, name, "LeftButton")
  if SaveBindings and GetCurrentBindingSet then pcall(SaveBindings, GetCurrentBindingSet()) end
end
hud.setClickMouse = function(on)
  for _, list in ipairs({ slots, rowSlots, utilSlots }) do
    for _, s in ipairs(list) do
      if s.clicks then
        for _, c in pairs(s.clicks) do
          if c.on and c.mouseOn ~= (on and true or false) then c.mouseOn = on and true or false; c:EnableMouse(on and true or false) end
        end
      end
    end
  end
end
hud.bind = { on = false, MOD_KEYS = { LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true,
  LALT = true, RALT = true, LMETA = true, RMETA = true } }
hud.bind.setStatus = function(text)
  local f = hud.bind.barFrame
  if f and f.status then f.status:SetText(text or "") end
end
hud.bind.iconName = function(s)
  local d = s and s.def
  if not d then return "icon" end
  return LOC.spell(d.name) or d.short or "icon"
end
hud.bind.makeBar = function()
  local f = hud.bind.barFrame
  if f then return f end
  f = CreateFrame("Frame", "WildCHUDBindBar", UIParent, "BasicFrameTemplateWithInset")
  f:SetSize(460, 118)
  f:SetPoint("TOP", UIParent, "TOP", 0, -170)
  f:SetFrameStrata("DIALOG")
  f:SetClampedToScreen(true)
  f.title = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  f.title:SetPoint("TOP", 0, -5)
  f.title:SetText("WildCHUD keybinds")
  f.hint = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  f.hint:SetPoint("TOPLEFT", 16, -32)
  f.hint:SetWidth(428); f.hint:SetJustifyH("LEFT")
  f.hint:SetText("Hover a HUD icon and press a key to bind it. Press Delete to clear the key. Escape closes.")
  f.status = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  f.status:SetPoint("TOPLEFT", 16, -64)
  f.status:SetWidth(428); f.status:SetJustifyH("LEFT")
  f.status:SetTextColor(1, 0.9, 0.55)
  f.done = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  f.done:SetSize(70, 22); f.done:SetPoint("BOTTOMRIGHT", -12, 10); f.done:SetText("Done")
  f.done:SetScript("OnClick", function() hud.bind.stop() end)
  f:Hide()
  hud.bind.barFrame = f
  return f
end
hud.bind.makeCapture = function()
  local cap = hud.bind.capFrame
  if cap then return cap end
  cap = CreateFrame("Frame", "WildCHUDBindCapture", UIParent)
  cap:SetAllPoints(UIParent)
  cap:EnableMouse(false)
  cap:Hide()
  cap:SetScript("OnUpdate", function(self, elapsed)
    if not hud.bind.on then return end
    self.t = (self.t or 0) + (elapsed or 0)
    if self.t < 0.05 then return end
    self.t = 0
    hud.bind.updateHover()
  end)
  cap:SetScript("OnKeyDown", function(_, key) hud.bind.onKey(key) end)
  hud.bind.capFrame = cap
  return cap
end
hud.bind.highlight = function(s)
  local hi = hud.bind.hi
  if not hi then
    hi = CreateFrame("Frame", "WildCHUDBindHighlight", UIParent)
    hi:SetFrameStrata("DIALOG")
    hi:SetFrameLevel(50)
    hi:EnableMouse(false)
    hi.edges = {}
    for i = 1, 4 do
      local t = hi:CreateTexture(nil, "OVERLAY")
      t:SetColorTexture(1, 0.82, 0.2, 1)
      hi.edges[i] = t
    end
    hi:Hide()
    hud.bind.hi = hi
  end
  if not s then hi:Hide(); return end
  hi:ClearAllPoints()
  hi:SetAllPoints(s)
  local e, px = hi.edges, 2
  e[1]:ClearAllPoints(); e[1]:SetPoint("TOPLEFT"); e[1]:SetPoint("TOPRIGHT"); e[1]:SetHeight(px)
  e[2]:ClearAllPoints(); e[2]:SetPoint("BOTTOMLEFT"); e[2]:SetPoint("BOTTOMRIGHT"); e[2]:SetHeight(px)
  e[3]:ClearAllPoints(); e[3]:SetPoint("TOPLEFT"); e[3]:SetPoint("BOTTOMLEFT"); e[3]:SetWidth(px)
  e[4]:ClearAllPoints(); e[4]:SetPoint("TOPRIGHT"); e[4]:SetPoint("BOTTOMRIGHT"); e[4]:SetWidth(px)
  hi:Show()
end
hud.bind.hoverSlot = function()
  local x, y = GetCursorPosition()
  for li, list in ipairs({ slots, rowSlots, utilSlots }) do
    for i, s in ipairs(list) do
      if s.def and s:IsShown() then
        local over = false
        if MouseIsOver then
          over = MouseIsOver(s) and true or false
        elseif x and y then
          local sc = s:GetEffectiveScale() or 1
          local l, r, b, t = s:GetLeft(), s:GetRight(), s:GetBottom(), s:GetTop()
          if l and r and b and t then over = x / sc >= l and x / sc <= r and y / sc >= b and y / sc <= t end
        end
        if over then return s, li, i end
      end
    end
  end
end
hud.bind.updateHover = function()
  local s, li, i = hud.bind.hoverSlot()
  if s ~= hud.bind.hovered then
    hud.bind.hovered, hud.bind.hoverLi, hud.bind.hoverI = s, li, i
    hud.bind.highlight(s)
    if s then
      local form = hud.modeKey
      local name = form and hud.keyBtnName(hud.rowKeys[li], i, form)
      local kb = name and hud.keyBtns[name]
      local key = kb and kb:GetAttribute("type1") and hud.keyBound(name)
      hud.bind.setStatus(hud.bind.iconName(s) .. ": " .. (key and ("key " .. hud.keyText(key)) or "not bound"))
    else
      hud.bind.setStatus("Hover a HUD icon and press a key.")
    end
  end
end
hud.bind.onKey = function(key)
  if not hud.bind.on then return end
  if key == "ESCAPE" then hud.bind.stop(); return end
  if hud.bind.MOD_KEYS[key] then return end
  if InCombatLockdown and InCombatLockdown() then hud.bind.setStatus("Not in combat."); return end
  local s = hud.bind.hovered
  if not s then hud.bind.setStatus("Hover a HUD icon first."); return end
  local form = hud.modeKey
  local name = form and hud.keyBtnName(hud.rowKeys[hud.bind.hoverLi], hud.bind.hoverI, form)
  local kb = name and hud.keyBtns[name]
  if not (kb and kb:GetAttribute("type1")) then
    hud.bind.setStatus("This icon has no spell to cast.")
    return
  end
  if key == "DELETE" then
    hud.unbindKey(name)
    hud.refreshKeyLabels()
    hud.bind.setStatus(hud.bind.iconName(s) .. ": key cleared.")
    return
  end
  if key == "UNKNOWN" or key == "" then return end
  local combo = (IsAltKeyDown() and "ALT-" or "") .. (IsControlKeyDown() and "CTRL-" or "")
    .. (IsShiftKeyDown() and "SHIFT-" or "") .. key
  local ok, err = pcall(hud.bindKey, name, combo)
  if ok then
    hud.refreshKeyLabels()
    hud.bind.setStatus("Bound " .. hud.keyText(combo) .. " to " .. hud.bind.iconName(s) .. ".")
  else
    hud.bind.setStatus("Could not bind: " .. tostring(err))
  end
end
hud.bind.start = function()
  if hud.bind.on then return end
  if InCombatLockdown and InCombatLockdown() then say(T("not in combat.")); return end
  if not db or not db.shown then say(T("the HUD is hidden.")); return end
  if hud.edit and hud.edit.on then hud.edit.stop() end
  local m = _G.WildCHUDMenu
  if m and m:IsShown() then m:Hide() end
  hud.bind.on = true
  hud.bind.hovered = nil
  hud.bind.makeBar():Show()
  hud.bind.setStatus("Hover a HUD icon and press a key.")
  hud.setClickMouse(false)
  local cap = hud.bind.makeCapture()
  cap.t = 0
  cap:Show()
  cap:EnableKeyboard(true)
  pcall(function() cap:SetPropagateKeyboardInput(false) end)
  if hud.ensureClicks then hud.ensureClicks(true) end
  hud.refreshKeyLabels()
end
hud.bind.stop = function()
  if not hud.bind.on then return end
  hud.bind.on = false
  if hud.bind.barFrame then hud.bind.barFrame:Hide() end
  local cap = hud.bind.capFrame
  if cap then
    cap:EnableKeyboard(false)
    cap:Hide()
    pcall(function() cap:SetPropagateKeyboardInput(true) end)
  end
  hud.bind.hovered = nil
  hud.bind.highlight(nil)
  if not (InCombatLockdown and InCombatLockdown()) then
    hud.clickSig, hud.clickNext, hud.clickArmKey = nil, nil, nil
    if hud.ensureClicks then hud.ensureClicks(true) end
  end
  hud.refreshKeyLabels()
end
hud.bind.toggle = function()
  if hud.bind.on then
    hud.bind.stop(); say(T("keybinds closed."))
  else
    hud.bind.start()
    if hud.bind.on then say(T("keybinds: hover a HUD icon and press a key. Delete clears it. Escape closes.")) end
  end
end
hud.bind.watch = CreateFrame("Frame")
hud.bind.watch:RegisterEvent("UPDATE_BINDINGS")
hud.bind.watch:SetScript("OnEvent", function() if hud.refreshKeyLabels then hud.refreshKeyLabels() end end)
-- Shapeshift form index for Cat, Bear and Moonkin, as the "stance:N" state condition uses it.
hud.clickFormIndexes = function()
  local idx = {}
  if type(GetShapeshiftFormInfo) ~= "function" then return idx end
  for i = 1, 12 do
    local ok, _, _, _, spellID = pcall(GetShapeshiftFormInfo, i)
    if not ok or not spellID or secret(spellID) then break end
    if spellID == 768 and not idx.cat then idx.cat = i end
    if (spellID == 5487 or spellID == 9634) and not idx.bear then idx.bear = i end
    if spellID == 24858 and not idx.moon then idx.moon = i end
  end
  return idx
end
-- Find the shapeshift conditional that matches the live form, using the game's own
-- macro parser. Stores what it learns, so a client whose numbering differs still works.
hud.clickIdxLearn = function(idx)
  if type(SecureCmdOptionParse) ~= "function" then return end
  local function parse(s)
    local ok, r = pcall(SecureCmdOptionParse, s .. " 1; 0")
    return ok and r == "1"
  end
  local id = GetShapeshiftFormID and GetShapeshiftFormID() or 0
  local kind = id == 1 and "cat" or ((id == 5 or id == 8) and "bear") or (id == 31 and "moon") or nil
  if not kind then return end
  local cond = db.clickCond or "stance"
  local good
  for n = 1, 12 do if parse("[" .. cond .. ":" .. n .. "]") then good = n; break end end
  if not good then
    for _, c in ipairs({ "stance", "form" }) do
      for n = 1, 12 do
        if parse("[" .. c .. ":" .. n .. "]") then good = n; cond = c; db.clickCond = c; break end
      end
      if good then break end
    end
  end
  if good then
    idx[kind] = good
    db.clickIdx = db.clickIdx or {}
    db.clickIdx[kind] = good
  end
end
-- The visibility rule for one form's buttons, from the shapeshift forms and the saved
-- HUD options. Only called out of combat.
hud.clickVis = function(form, idx)
  if db.formShown and db.formShown[form] == false then return "hide" end
  local pre = (db.showAlways == false) and "combat," or ""
  -- Spec classes (Warlock and the rest): no forms to switch between, and the spec cannot
  -- change in combat. Only the spec on screen shows its buttons.
  if not C.forms then
    if form ~= (hud.modeKey or C.LEVELING) then return "hide" end
    return (pre ~= "") and "[combat] show; hide" or "show"
  end
  local cnd = db.clickCond or "stance"
  local balanceOff = db.balance == "off"
  local function fc(n) return "[" .. pre .. cnd .. ":" .. n .. "]" end
  local function hideOthers(extraNoform)
    local parts = {}
    if idx.cat then parts[#parts + 1] = fc(idx.cat) .. " hide" end
    if idx.bear then parts[#parts + 1] = fc(idx.bear) .. " hide" end
    if idx.moon and not balanceOff then parts[#parts + 1] = fc(idx.moon) .. " hide" end
    if extraNoform then parts[#parts + 1] = "[" .. pre .. "noform] hide" end
    parts[#parts + 1] = (pre ~= "") and "[combat] show" or "show"
    return table.concat(parts, "; ") .. "; hide"
  end
  if form == "cat" then
    return idx.cat and (fc(idx.cat) .. " show; hide") or "hide"
  elseif form == "bear" then
    return idx.bear and (fc(idx.bear) .. " show; hide") or "hide"
  end
  local balanceCaster = (not balanceOff) and (db.balance == "on"
    or (db.balance == "auto" and hud.talents and (hud.talents["Eclipse"] or 0) > 0))
  local healerOn = false
  if C.isHealer then pcall(function() healerOn = C.isHealer(db, known) and true or false end) end
  local casterMode = balanceCaster and "balance" or (healerOn and "healer" or (C.LEVELING or "level"))
  if form == "balance" then
    local parts = {}
    if idx.moon and not balanceOff then parts[#parts + 1] = fc(idx.moon) .. " show" end
    if balanceCaster then parts[#parts + 1] = "[" .. pre .. "noform] show" end
    if #parts == 0 then return "hide" end
    return table.concat(parts, "; ") .. "; hide"
  end
  if form == casterMode then return hideOthers(balanceCaster) end
  if balanceCaster and form == (healerOn and "healer" or C.LEVELING) then return hideOthers(true) end
  return "hide"
end
-- Signature of what currently shows (out of combat), to know when to re-measure.
hud.clickSigNow = function()
  local parts = { tostring(db.scale), tostring(db.x), tostring(db.y), tostring(hud.modeKey),
    tostring(db.clickCast), tostring(db.clickTop), tostring(db.clickBottom), tostring(db.clickUtil),
    tostring(db.showAlways), tostring(db.balance), tostring(db.healer) }
  for _, f in pairs(db.formShown or {}) do parts[#parts + 1] = tostring(f) end
  for li, list in ipairs({ slots, rowSlots, utilSlots }) do
    for i, s in ipairs(list) do
      if s:IsShown() and s.def then
        local l, t = s:GetLeft(), s:GetTop()
        local d = s.def
        parts[#parts + 1] = li .. ":" .. i .. ":" .. tostring(l) .. "," .. tostring(t) .. ":" .. tostring(d.kind) .. ":" .. tostring(d.name or d.short)
      end
    end
  end
  return table.concat(parts, "|")
end
-- Read the rects and defs of the slot frames as they are now (one form's live layout).
hud.clickRects = function()
  local rects = {}
  for _, list in ipairs({ slots, rowSlots, utilSlots }) do
    for _, s in ipairs(list) do
      local d = s.def
      if d and s:IsShown() then
        local l, r, b, t = s:GetLeft(), s:GetRight(), s:GetBottom(), s:GetTop()
        if l and r and b and t then
          rects[s] = { l = l, r = r, b = b, t = t, scale = s:GetEffectiveScale() or 1, def = d }
        end
      end
    end
  end
  return rects
end
-- Place and arm one form's buttons from a table of slot -> rect/def.
hud.armForm = function(form, rects, idx)
  local vis = hud.clickVis(form, idx)
  local uiScale = UIParent:GetEffectiveScale() or 1
  local clickOn = db.clickCast ~= false
  local mouseOn = clickOn and not (hud.bind and hud.bind.on)
  -- Forms classes: arm key buttons for the live form only, so a key bound in Cat Form never casts in Bear Form.
  local armKeys = (not C.forms) or form == (hud.keyLiveForm or hud.modeKey)
  for li, list in ipairs({ slots, rowSlots, utilSlots }) do
    local rowKey = hud.rowKeys[li]
    local rowClick = clickOn and not (db[hud.CLICKROW[rowKey]] == false)
    for i, s in ipairs(list) do
      local r = rects[s]
      local kind, value
      if r and vis ~= "hide" then
        local d = r.def
        if d.kind == "item" then
          local best
          if hud.itemInfo then
            local ok, _, b2 = pcall(hud.itemInfo, d)
            if ok then best = b2 end
          end
          value = d.iconItem or best or (d.ids and d.ids[1])
          kind = value and "item" or nil
        elseif d.name then
          kind, value = "spell", LOC.loc(d.name)
        end
      end
      local c
      if kind and rowClick then
        c = hud.clickButton(s, form)   -- only slots that show in this form get a button
        local k = r.scale / uiScale
        local x = math.floor(r.l * k + 0.5)
        local y = math.floor(r.t * k + 0.5)
        local w = math.floor((r.r - r.l) * k + 0.5)
        local h = math.floor((r.t - r.b) * k + 0.5)
        local key = vis .. "|" .. kind .. "|" .. tostring(value) .. "|" .. x .. "," .. y .. "," .. w .. "," .. h
        if c.armedKey ~= key or c.clickDef ~= r.def then   -- write only when something moved or changed
          c.armedKey = key
          c:ClearAllPoints()
          c:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", r.l * k, r.t * k)
          c:SetSize((r.r - r.l) * k, (r.t - r.b) * k)
          if kind == "item" then
            -- This client's SecureCmdItemParse wants "item:<id>"; a bare number is parsed as an inventory slot and errors.
            c:SetAttribute("type1", "item"); c:SetAttribute("item", "item:" .. tostring(value)); c:SetAttribute("spell", nil)
          else
            c:SetAttribute("type1", "spell"); c:SetAttribute("spell", value); c:SetAttribute("item", nil)
          end
          c:SetAttribute("unit", nil)
          c.clickDef = r.def
        end
        if not c.on then c.on = true end
        if c.mouseOn ~= mouseOn then c.mouseOn = mouseOn; c:EnableMouse(mouseOn) end
        if c.vis ~= vis then
          c.vis = vis
          c.armedKey = nil
          pcall(RegisterStateDriver, c, "visibility", vis)
        end
      else
        c = s.clicks and s.clicks[form]
        if c then c.clickDef = nil; hud.parkClick(c) end
      end
      local kb = hud.keyButton(rowKey, i, form)
      if armKeys and kind then hud.setKeyButton(kb, kind, value) else hud.setKeyButton(kb, nil) end
    end
  end
  -- Spec classes: park the buttons of every other spec (after a spec switch out of combat).
  if not C.forms and vis ~= "hide" then
    for _, list in ipairs({ slots, rowSlots, utilSlots }) do
      for _, s in ipairs(list) do
        if s.clicks then
          for f, c in pairs(s.clicks) do
            if f ~= form then c.clickDef = nil; hud.parkClick(c) end
          end
        end
      end
    end
  end
  return vis
end
hud.refreshClicks = function()
  if InCombatLockdown and InCombatLockdown() then return end
  if hud.edit and hud.edit.on then return end
  hud.clickSig, hud.clickNext, hud.clickArmKey = nil, nil, nil
  if hud.ensureClicks then pcall(hud.ensureClicks, true) end
end
hud.ensureClicks = function(force)
  if InCombatLockdown and InCombatLockdown() then return end
  if hud.edit and hud.edit.on then hud.hideAllClicks(); return end
  if not db or not db.shown then return end
  -- At most twice a second, unless the form or the edit just changed. Stops the
  -- per-event updates from re-arming the buttons all the time.
  local now, key = GetTime(), hud.modeKey
  if not force and now < (hud.clickNext or 0) and key == hud.clickArmKey then return end
  hud.clickNext = now + 0.5
  local sig = hud.clickSigNow()
  if not force and sig == hud.clickSig then
    hud.armLiveClicks()   -- keep the live form's buttons exact (out of combat)
    return
  end
  hud.clickSig = sig
  if type(RegisterStateDriver) ~= "function" then hud.hideAllClicks(); return end
  if db.clickCast == false then hud.hideAllClicks() end   -- keybind buttons still arm below
  local idx = hud.clickFormIndexes()
  if type(db.clickIdx) == "table" then
    for k, v in pairs(db.clickIdx) do if idx[k] == nil or type(v) == "number" then idx[k] = v end end
  end
  hud.clickIdxLearn(idx)
  -- Measure every form: lay it out like update does, read each shown icon's place and
  -- def, then restore.
  local wasShown = hud:IsShown()
  if not wasShown then hud:Show() end
  local origKey = hud.modeKey
  hud.keyLiveForm = origKey or currentModeKey()
  local forms, found = {}, {}
  if C.forms then
    for form in pairs(MODES) do forms[#forms + 1] = form end
    table.sort(forms)
  else
    forms[1] = origKey or C.LEVELING   -- spec classes: only the spec on screen needs buttons
  end
  for _, form in ipairs(forms) do
    hud.modeKey = form
    local mode = MODES[form]
    hud.placeStack(mode)
    hud.nativeH = (hud.comboOn(mode) and 194 or 182) + hud.rowShift
    hud:SetHeight(hud.nativeH)
    buildSlots(mode)
    hud.applyLayout()
    found[form] = hud.clickRects()
  end
  hud.clickMeas = found
  hud.modeKey = origKey
  currentMode = nil
  if not wasShown then hud:Hide() end
  for _, form in ipairs(forms) do hud.armForm(form, found[form], idx) end
  -- Restore the live display (update re-lays the current form; the signature now matches),
  -- then arm the current form from its live icons so it is always exact.
  currentMode = nil
  if hud.doUpdate then hud.doUpdate() end
  hud.armLiveClicks()
  if hud.refreshKeyLabels then hud.refreshKeyLabels() end
end
-- Arm the form on screen now from the icons themselves (out of combat only).
hud.armLiveClicks = function()
  if InCombatLockdown and InCombatLockdown() then return end
  if hud.edit and hud.edit.on then return end
  if not db or not db.shown then return end
  if type(RegisterStateDriver) ~= "function" then return end
  local key = hud.modeKey
  if not key or not MODES[key] then return end
  hud.keyLiveForm = key
  local idx = hud.clickFormIndexes()
  if type(db.clickIdx) == "table" then
    for k, v in pairs(db.clickIdx) do if idx[k] == nil or type(v) == "number" then idx[k] = v end end
  end
  local rects = hud.clickRects()
  local vis = hud.armForm(key, rects, idx)
  hud.clickArmKey = key
  if vis ~= "hide" then
    for _, list in ipairs({ slots, rowSlots, utilSlots }) do
      for _, s in ipairs(list) do
        if s:IsShown() and s.def then
          local c = s.clicks and s.clicks[key]
          if c and c.on and c.clickDef ~= s.def then hud.clickBadForm = key end
        end
      end
    end
  end
end
-- /chud clicks: report what the click buttons hold against the icons on screen.
hud.clickDump = function()
  local key = currentMode
  say("clicks: mode=" .. tostring(key) .. " form=" .. tostring(GetShapeshiftForm and GetShapeshiftForm()) .. " id=" .. tostring(GetShapeshiftFormID and GetShapeshiftFormID()))
  local idx = hud.clickFormIndexes()
  if type(db.clickIdx) == "table" then
    for k, v in pairs(db.clickIdx) do if idx[k] == nil or type(v) == "number" then idx[k] = v end end
  end
  say("clicks: idx cat=" .. tostring(idx.cat) .. " bear=" .. tostring(idx.bear) .. " moon=" .. tostring(idx.moon) .. " cond=" .. tostring(db.clickCond) .. " bad=" .. tostring(hud.clickBadForm))
  local meas = hud.clickMeas and hud.clickMeas[key]
  if meas then
    for li, list in ipairs({ slots, rowSlots, utilSlots }) do
      for i, s in ipairs(list) do
        local m = meas[s]
        if (s.def and s:IsShown() and not m) or (not s.def and m) or (m and s.def and m.def ~= s.def) then
          say("clicks: MEASURED differs row" .. li .. " #" .. i .. " live=" .. tostring(s.def and (s.def.name or s.def.short)) .. " meas=" .. tostring(m and m.def and (m.def.name or m.def.short)))
        end
      end
    end
  end
  local ui = UIParent:GetEffectiveScale() or 1
  for li, list in ipairs({ slots, rowSlots, utilSlots }) do
    for i, s in ipairs(list) do
      if s.def and s:IsShown() then
        local c = s.clicks and s.clicks[key]
        local sx = (s:GetLeft() or 0) * (s:GetEffectiveScale() or 1) / ui
        local sy = (s:GetTop() or 0) * (s:GetEffectiveScale() or 1) / ui
        local bx, by = 0, 0
        if c then bx = (c:GetLeft() or 0) * (c:GetEffectiveScale() or 1) / ui; by = (c:GetTop() or 0) * (c:GetEffectiveScale() or 1) / ui end
        local cn = c and c.clickDef and (c.clickDef.name or c.clickDef.short) or "-"
        if (c and c.clickDef ~= s.def) or (c and math.abs(bx - sx) > 1) then
          say(("clicks: ROW%d #%d icon %s at %.0f,%.0f | btn %s at %.0f,%.0f vis=%s on=%s shown=%s"):format(li, i, tostring(s.def.name or s.def.short), sx, sy, tostring(cn), bx, by, tostring(c and c.vis), tostring(c and c.on), tostring(c and c:IsShown())))
        end
      end
    end
  end
  say("clicks: done")
end

-- Personal addition: the extra proc and passive-debuff bar. It shows procs (stacks slots) and
-- passive target debuffs (debuff slots with needTalent, e.g. Demonic Brand), not normal DoTs.
-- It is a child of the HUD container, so it moves and scales with the HUD. Its place is saved as
-- offsets from the HUD's top centre in db.sideRX, db.sideRY, plus db.sideDir (horizontal or vertical).
hud.sideDirNow = function() return (db and db.sideDir == "vertical") and "vertical" or "horizontal" end
hud.sideEligible = function(def)
  if type(def) ~= "table" then return false end
  -- Procs are short "stacks" buffs; long self buffs (Demonic Sacrifice, Bane of Havoc) stay off this bar.
  if def.kind == "stacks" then return not (type(def.dur) == "number" and def.dur > 60) end
  -- Passive target debuffs are "debuff" slots gated by a talent (Demonic Brand, Shadow Weaving...).
  if (def.kind == "debuff" or def.kind == "debuffcd") and def.needTalent then return true end
  -- Personal: Clearcasting-style buffs and cast procs (Nature's Grace) also belong on this bar.
  if def.kind == "buff" and def.ccIcon then return true end
  if def.kind == "castproc" then return true end
  return false
end
hud.sideMirror = function(def)
  local ms = hud.mir.c and db and db.mirrors ~= false and def.sideMirrors
  if ms and ms[1] and ms[1].n > 0 then return ms[1] end
  return nil
end
hud.sideLearned = function(def)
  if not def then return false end
  if def.kind == "stacks" then
    return (hud.talents and (hud.talents[def.name] or 0) > 0) or hud.stackSeen(def.name)
      or (hud.stacks[def.name] and hud.stacks[def.name].n > 0) or false
  end
  if def.kind == "castproc" then return (hud.talents and (hud.talents[def.name] or 0) > 0) or false end
  if def.kind == "buff" and def.ccIcon then return hud.ccKnown and hud.ccKnown() or true end
  if def.needTalent then return (hud.talents and (hud.talents[def.needTalent] or 0) > 0) or false end
  return true
end
hud.sideCandidates = function()
  local form = hud.layoutForm()
  local mode = MODES[form]
  local out, seen = {}, {}
  local function add(def)
    if not hud.sideEligible(def) then return end
    local k = hud.iconKey(def)
    if k and not seen[k] then seen[k] = true; out[#out + 1] = def end
  end
  if mode then
    for _, list in ipairs({ mode.slots or {}, mode.util or {}, mode.long or {} }) do
      for _, def in ipairs(list) do add(def) end
    end
  end
  for _, def in ipairs(BUFFROW or {}) do add(def) end
  for _, e in ipairs(hud.added(form)) do add(e.def) end
  return out
end
hud.sideDefaultY = function(h)
  local bottom, E = 0, hud.edit
  if E and E.tops and E.stack then
    local st = E.stack()
    local tops, hh = E.tops(st)
    for _, p in ipairs(st) do
      local b = (tops[p] or 0) - (hh[p] or 0)
      if b < bottom then bottom = b end
    end
  end
  return bottom - 8 - (h or SMALL) / 2
end
hud.sidePos = function()
  local rx, ry = hud.sideRX, hud.sideRY
  if type(rx) ~= "number" then rx = 0 end
  if type(ry) ~= "number" then ry = -160 end
  return rx, ry
end
hud.sidePlace = function(count)
  local f = hud.sideFrame
  if not f or not db then return end
  local n = math.max(1, tonumber(count or hud.sideCount) or 1)
  local horiz = hud.sideDirNow() ~= "vertical"
  local gap = 4
  local cell = SMALL + gap
  for i, s in ipairs(sideSlots) do
    s:ClearAllPoints()
    if i <= n then
      if horiz then s:SetPoint("TOPLEFT", f, "TOPLEFT", (i - 1) * cell, 0)
      else s:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -(i - 1) * cell) end
    end
  end
  local w = horiz and (n * cell - gap) or SMALL
  local h = horiz and SMALL or (n * cell - gap)
  f:SetSize(w, h)
  f:SetScale(1)   -- inherits the HUD's scale
  local rx, ry = db.sideRX, db.sideRY
  if type(rx) ~= "number" or type(ry) ~= "number" then rx, ry = 0, hud.sideDefaultY(h) end
  hud.sideRX, hud.sideRY, hud.sideW, hud.sideH = rx, ry, w, h
  f:ClearAllPoints()
  f:SetPoint("CENTER", hud, "TOP", rx, ry)
end
hud.sideEditFit = function()
  local f = hud.sideFrame
  if not f then return end
  local m = hud.sideMoverFrame
  if not m then
    m = CreateFrame("Frame", nil, f)
    m:SetFrameLevel((hud:GetFrameLevel() or 0) + 42)   -- above the green container (+38) so the proc bar can be dragged
    m.fill = m:CreateTexture(nil, "BACKGROUND"); m.fill:SetAllPoints()
    m.edges = {}
    for i = 1, 4 do m.edges[i] = m:CreateTexture(nil, "BORDER") end
    m.edges[1]:SetPoint("TOPLEFT"); m.edges[1]:SetPoint("TOPRIGHT"); m.edges[1]:SetHeight(1)
    m.edges[2]:SetPoint("BOTTOMLEFT"); m.edges[2]:SetPoint("BOTTOMRIGHT"); m.edges[2]:SetHeight(1)
    m.edges[3]:SetPoint("TOPLEFT"); m.edges[3]:SetPoint("BOTTOMLEFT"); m.edges[3]:SetWidth(1)
    m.edges[4]:SetPoint("TOPRIGHT"); m.edges[4]:SetPoint("BOTTOMRIGHT"); m.edges[4]:SetWidth(1)
    m.name = m:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    m.name:SetPoint("BOTTOM", f, "TOP", 0, 4)
    m.name:SetJustifyH("CENTER")
    LOC.fix(m.name, "Proc and debuff bar")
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
      local sx, sy = hud.sidePos()
      self.from = { x, y, sx, sy }
      self.paint(true)
      self:SetScript("OnUpdate", function()
        local fr = self.from
        if not fr then return end
        local cx, cy = GetCursorPosition()
        local sc = f:GetEffectiveScale() or 1
        local rx, ry = fr[3] + (cx - fr[1]) / sc, fr[4] + (cy - fr[2]) / sc
        if hud.edit and hud.edit.align then rx, ry = hud.edit.align(rx, ry, f:GetWidth(), f:GetHeight(), f) end
        db.sideRX, db.sideRY = math.floor(rx + 0.5), math.floor(ry + 0.5)
        hud.sidePlace()
        if hud.edit and hud.edit.on and hud.edit.fit then hud.edit.fit() end
      end)
    end)
    m:SetScript("OnMouseUp", function(self)
      if not self.from then return end
      self:SetScript("OnUpdate", nil)
      self.from = nil
      self.paint(false)
      hud.sidePlace()
      if hud.edit and hud.edit.on and hud.edit.fit then hud.edit.fit() end
    end)
    m.hide = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
    m.hide:SetSize(22, 22)
    m.hide:SetFrameLevel((hud:GetFrameLevel() or 0) + 43)   -- above the green container (+38)
    m.hide.label = m.hide:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    m.hide.label:SetPoint("LEFT", m.hide, "RIGHT", 24, 1)
    LOC.fix(m.hide.label, "Hide")
    hud.edit.gripButton(m, m):SetPoint("LEFT", m.hide, "RIGHT", 2, 0)
    m.hide:SetScript("OnClick", function(self)
      db.side = not (self:GetChecked() and true or false)
      update()
      if hud.edit and hud.edit.on then hud.sideEditFit() end
      refreshMenu()
    end)
    hud.sideMoverFrame = m
  end
  m:ClearAllPoints()
  m:SetPoint("TOPLEFT", f, "TOPLEFT", -6, 6)
  m:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 6, -6)
  m.name:ClearAllPoints()
  m.name:SetPoint("BOTTOM", f, "TOP", 0, 4)
  m.hide:ClearAllPoints()
  m.hide:SetPoint("BOTTOMLEFT", f, "TOPRIGHT", 4, -4)
  m.hide:SetChecked(db and db.side == false)
  m:Show(); m.hide:Show()
end
hud.sideUpdate = function(hasTarget)
  local f = hud.sideFrame
  if not f then return end
  local edit = hud.edit and hud.edit.on
  local test = hud.testing and not edit
  local on = db and db.side ~= false
  local function hideMover()
    local m = hud.sideMoverFrame
    if m then m:Hide(); if m.hide then m.hide:Hide() end end
  end
  if not on and not edit then
    f:Hide(); hideMover()
    for i, s in ipairs(sideSlots) do
      if s.sideDef then s.sideDef = nil; s.sidePreview = nil; s:SetAlpha(1); s.icon:SetDesaturated(false); s.count:SetText(""); s.cd:Clear() end
      s:Hide()
    end
    return
  end
  local n = 0
  local function place(def, preview)
    n = n + 1
    local s = sideSlots[n]
    if not s then n = n - 1; return nil end
    if s.sideDef ~= def or s.sidePreview ~= preview then
      s.sideDef = def
      s.sidePreview = preview and true or nil
      iconFor(s, def)
      s.glow:Hide(); s.cd:Clear(); s.count:SetText("")
      s.label:Hide(); s.note:Hide(); if s.key then s.key:Hide() end
      s:SetAlpha(1); s.icon:SetDesaturated(false)
    end
    s:Show()
    return s
  end
  local list = hud.sideList
  if not list then list = hud.sideCandidates(); hud.sideList = list end
  if edit or test then
    for _, def in ipairs(list) do
      if not place(def, true) then break end
    end
  elseif on then
    local fixed = InCombatLockdown and InCombatLockdown()
    local now = GetTime()
    hud.sideReading = true
    for _, m in ipairs(hud.mir.list or {}) do if m.side and m.want then m.want = false; hud.mir.applyDirty = true end end
    local function activeRead(s, def)
      if def.kind == "stacks" then
        if hud.sideScratch then hud.showSlotKind(hud.sideScratch, def, hasTarget, 1) end
        local st = hud.stacks[def.name]
        if st and st.n > 0 and now < st.exp then
          s.icon:SetDesaturated(false); s.icon:SetAlpha(1); s:SetAlpha(1)
          s.count:SetText(def.max > 1 and st.n or "")
          if st.exp == math.huge then s.cd:Clear()
          else
            local d = (st.dur and st.dur > 0) and st.dur or def.dur or 0
            if d > 0 then s.cd:SetCooldown(st.exp - d, d) else s.cd:Clear() end
          end
          return true
        end
      elseif def.kind == "buff" then
        local a = findAura("player", "HELPFUL", def.name)
        if a then showAura(s, a, "player"); return true end
      elseif def.kind == "debuff" or def.kind == "debuffcd" then
        if hasTarget then
          local aura = def.alt and findAnyAura("target", "HARMFUL|PLAYER", def) or findAura("target", "HARMFUL|PLAYER", def.name)
          local timer, tname
          if not aura and aurasHidden() then timer, tname = hud.debuffTimer(def) end
          if aura then
            showAura(s, aura, "target")
            if def.iconLive then hud.liveIcon(s, def, aura) end
            return true
          elseif timer then
            s.icon:SetDesaturated(false); s:SetAlpha(1); s.count:SetText("")
            s.cd:SetCooldown(timer.start, timer.duration)
            if def.iconLive then hud.liveIconOf(s, def, tname) end
            return true
          end
        end
      elseif def.kind == "castproc" then
        if hud.showSlotKind(s, def, hasTarget, 1) then return true end
      end
      return false
    end
    if fixed then
      -- In combat the slots stay in one place: Blizzard's side mirrors draw the real auras over them.
      for _, def in ipairs(list) do
        if hud.sideLearned(def) then
        local s = place(def, false)
        if not s then break end
        local m = hud.sideMirror(def)
        if m then
          m.anchor:ClearAllPoints(); m.anchor:SetAllPoints(s)
          if m.cd and s.size then hud.fitCountdown(m.cd, s.size) end
          if not m.want then m.want = true; hud.mir.applyDirty = true end
          s.icon:SetDesaturated(true); s:SetAlpha(0.35); s.cd:Clear(); s.count:SetText("")
        else
          if not activeRead(s, def) then
            s.icon:SetDesaturated(true); s:SetAlpha(0.35); s.cd:Clear(); s.count:SetText("")
          end
        end
        end
      end
    else
      -- Out of combat show only the slots that are active.
      for _, def in ipairs(list) do
        if def.kind == "castproc" then
          local s = place(def, false)
          if s and not activeRead(s, def) then
            s:Hide(); s.sideDef = nil; s.sidePreview = nil; n = n - 1
          end
        else
          local s = place(def, false)
          if s and not activeRead(s, def) then
            s:Hide(); s.sideDef = nil; s.sidePreview = nil; n = n - 1
          end
        end
      end
    end
    hud.sideReading = nil
    if fixed and hud.mirApply then hud.mirApply() end
  end
  for i = n + 1, #sideSlots do
    local s = sideSlots[i]
    if s.sideDef then s.sideDef = nil; s.sidePreview = nil; s:SetAlpha(1); s.icon:SetDesaturated(false); s.count:SetText("") end
    s:Hide(); s.cd:Clear()
  end
  if n > 0 or edit then
    hud.sideCount = n
    hud.sidePlace(edit and math.max(n, 1) or n)
    f:Show()
  else
    f:Hide()
  end
  if edit then
    local sig = tostring(hud.sideRX) .. ":" .. tostring(hud.sideRY) .. ":" .. tostring(hud.sideW) .. ":" .. tostring(hud.sideH)
    local moved = sig ~= hud.sideBoxSig
    hud.sideBoxSig = sig
    if moved and hud.edit.fit then hud.edit.fit() end
    hud.sideEditFit()
  else
    hideMover()
  end
end

-- Swing timer (WildCHUD 0.2.26): native module in WildSwingTimer.lua.

hud.wst = {}
hud.wst.setup = function()
  -- 0.2.35: class helper bars read their player buffs through the HUD's own aura reader (findAura keeps
  -- buffs through combat with its buff memory). The names are remembered when cast in combat.
  SELF_BUFFS["Shield Block"], SELF_BUFFS["Slice and Dice"], SELF_BUFFS["Windfury Weapon"] = true, true, true
  local function auraLeft(names)
    for _, n in ipairs(names) do
      local a = findAura("player", "HELPFUL", n)
      if a then
        local dur, exp = plain(a.duration), plain(a.expirationTime)
        if type(exp) == "number" and exp > 0 then
          local now = GetTime()
          if type(dur) == "number" and dur > 0 then
            local rem = exp - now
            if rem > 0 then return rem, dur end
          end
        end
      end
    end
  end
  ns.NativeSwing.setup(hud, { db = function() return db end, plain = plain, secret = secret, LOC = LOC, spellName = spellNameOf, auraLeft = auraLeft })
  hud.wstUpdate = hud.wst.update
end
hud.wst.setup()

---------------------------------------------------------------------------------------------
-- Stance / aura bar (WildCHUD 0.2.16): a movable row of clickable icons for the forms the
-- game lists in its stance bar (Warrior stances, Druid forms, Paladin auras, and any other
-- class with shapeshift forms), plus buff auras the stance bar leaves out (Hunter aspects,
-- and Paladin auras if the client keeps them out of the stance bar). The active icon gets a
-- gold ring; forms that can't be used now are grey. Icons cast their spell through secure
-- buttons on UIParent (armed out of combat, as the HUD's click buttons are). The frame is a
-- child of the HUD container; Edit mode drags its blue box; its offset from the HUD's top
-- centre is saved in db.stanceRX / db.stanceRY.
---------------------------------------------------------------------------------------------
hud.stance = {}
hud.stance.setup = function()
  local S = hud.stance
  S.SIZE, S.GAP = 36, 4
  S.AURAS = {
    HUNTER = { "Aspect of the Hawk", "Aspect of the Monkey", "Aspect of the Cheetah",
      "Aspect of the Pack", "Aspect of the Beast", "Aspect of the Wild" },
    PALADIN = { "Devotion Aura", "Retribution Aura", "Concentration Aura",
      "Shadow Resistance Aura", "Frost Resistance Aura", "Fire Resistance Aura" },
  }
  S.CLASSES = { WARRIOR = true, DRUID = true, PALADIN = true }
  S.bg = { 0, 0, 0, 0.65 }
  S.ring = { 0.35, 0.35, 0.4, 1 }
  S.active = { 1, 0.82, 0.25, 1 }

  local f = CreateFrame("Frame", "WildCHUDStanceBar", hud)
  S.frame = f
  f:SetSize(S.SIZE, S.SIZE)
  f:Hide()
  S.rows, S.buttons = {}, {}

  local function newButton()
    local b = CreateFrame("Frame", nil, f)
    b:SetSize(S.SIZE, S.SIZE)
    b.bg = b:CreateTexture(nil, "BACKGROUND")
    b.bg:SetAllPoints()
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetPoint("TOPLEFT", 2, -2)
    b.icon:SetPoint("BOTTOMRIGHT", -2, 2)
    b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    b.edges = {}
    for i = 1, 4 do b.edges[i] = b:CreateTexture(nil, "OVERLAY") end
    b.edges[1]:SetPoint("TOPLEFT"); b.edges[1]:SetPoint("TOPRIGHT"); b.edges[1]:SetHeight(1)
    b.edges[2]:SetPoint("BOTTOMLEFT"); b.edges[2]:SetPoint("BOTTOMRIGHT"); b.edges[2]:SetHeight(1)
    b.edges[3]:SetPoint("TOPLEFT"); b.edges[3]:SetPoint("BOTTOMLEFT"); b.edges[3]:SetWidth(1)
    b.edges[4]:SetPoint("TOPRIGHT"); b.edges[4]:SetPoint("BOTTOMRIGHT"); b.edges[4]:SetWidth(1)
    b.cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
    b.cd:SetAllPoints(b.icon)
    b.cd:SetDrawEdge(false)
    pcall(b.cd.SetDrawSwipe, b.cd, true)
    pcall(b.cd.SetSwipeColor, b.cd, 0, 0, 0, 0.7)
    b.cd:Clear()
    return b
  end

  local function paint(b, row)
    local c = row.active and S.active or S.ring
    for i = 1, 4 do b.edges[i]:SetColorTexture(c[1], c[2], c[3], 1) end
    b.bg:SetColorTexture(S.bg[1], S.bg[2], S.bg[3], S.bg[4] or 0.65)
    local dim = row.castable == false and not row.active
    if dim then b.icon:SetVertexColor(0.4, 0.4, 0.4) else b.icon:SetVertexColor(1, 1, 1) end
    b.icon:SetAlpha(row.active and 1 or (dim and 0.85 or 0.92))
  end

  local function hideMover()
    local m = S.mover
    if m then m:Hide(); if m.hide then m.hide:Hide() end end
  end

  local function editFit()
    local m = S.mover
    if not m then
      m = CreateFrame("Frame", nil, f)
      m:SetFrameLevel((hud:GetFrameLevel() or 0) + 42)
      m.fill = m:CreateTexture(nil, "BACKGROUND"); m.fill:SetAllPoints()
      m.edges = {}
      for i = 1, 4 do m.edges[i] = m:CreateTexture(nil, "BORDER") end
      m.edges[1]:SetPoint("TOPLEFT"); m.edges[1]:SetPoint("TOPRIGHT"); m.edges[1]:SetHeight(1)
      m.edges[2]:SetPoint("BOTTOMLEFT"); m.edges[2]:SetPoint("BOTTOMRIGHT"); m.edges[2]:SetHeight(1)
      m.edges[3]:SetPoint("TOPLEFT"); m.edges[3]:SetPoint("BOTTOMLEFT"); m.edges[3]:SetWidth(1)
      m.edges[4]:SetPoint("TOPRIGHT"); m.edges[4]:SetPoint("BOTTOMRIGHT"); m.edges[4]:SetWidth(1)
      m.name = m:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
      LOC.fix(m.name, "Stance / aura bar")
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
        self.from = { x, y, S.rx or 0, S.ry or 0 }
        self.paint(true)
        self:SetScript("OnUpdate", function()
          local fr = self.from
          if not fr then return end
          local cx, cy = GetCursorPosition()
          local sc = f:GetEffectiveScale() or 1
          local rx, ry = fr[3] + (cx - fr[1]) / sc, fr[4] + (cy - fr[2]) / sc
          if hud.edit and hud.edit.align then rx, ry = hud.edit.align(rx, ry, S.w, S.h, f) end
          db.stanceRX, db.stanceRY = math.floor(rx + 0.5), math.floor(ry + 0.5)
          S.update()
        end)
      end)
      m:SetScript("OnMouseUp", function(self)
        if not self.from then return end
        self:SetScript("OnUpdate", nil)
        self.from = nil
        self.paint(false)
        S.update()
      end)
      m.hide = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
      m.hide:SetSize(22, 22)
      m.hide:SetFrameLevel((hud:GetFrameLevel() or 0) + 43)
      m.hide.label = m.hide:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
      m.hide.label:SetPoint("LEFT", m.hide, "RIGHT", 24, 1)
      LOC.fix(m.hide.label, "Hide")
      hud.edit.gripButton(m, m):SetPoint("LEFT", m.hide, "RIGHT", 2, 0)
      m.hide:SetScript("OnClick", function(self)
        db.stance = not (self:GetChecked() and true or false)
        S.update()
        if hud.edit and hud.edit.fit then hud.edit.fit() end
        if hud.refreshMenuNow then hud.refreshMenuNow() end
      end)
      S.mover = m
    end
    m:ClearAllPoints()
    m:SetPoint("TOPLEFT", f, "TOPLEFT", -6, 6)
    m:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 6, -6)
    m.name:ClearAllPoints()
    m.name:SetPoint("BOTTOM", f, "TOP", 0, 4)
    m.hide:ClearAllPoints()
    m.hide:SetPoint("BOTTOMLEFT", f, "TOPRIGHT", 4, -4)
    m.hide:SetChecked(db and db.stance == false)
    m:Show(); m.hide:Show()
  end

  local function iconOf(name, spellID, given)
    local tex, getter = nil, C_Spell and C_Spell.GetSpellTexture
    if getter and spellID then local ok, t = pcall(getter, plain(spellID)); if ok then tex = plain(t) end end
    if not tex and getter then local ok, t = pcall(getter, LOC.loc(name)); if ok then tex = plain(t) end end
    if not tex and getter and LOC.ID and LOC.ID[name] then local ok, t = pcall(getter, LOC.ID[name]); if ok then tex = plain(t) end end
    if not tex and given then tex = plain(given) end
    if tex == 134400 or (type(tex) == "string" and tex:lower():find("questionmark")) then tex = nil end
    return tex or hud.iconFile[name] or 134400
  end

  local function newClick()
    local c = CreateFrame("Button", nil, UIParent, "SecureActionButtonTemplate")
    c:SetFrameStrata("MEDIUM")
    c:SetFrameLevel((hud:GetFrameLevel() or 1) + 10)
    c:RegisterForClicks("AnyDown")
    c:EnableMouse(true)
    c:SetScript("OnEnter", function(self)
      local row = self.row
      if not row then return end
      GameTooltip:SetOwner(self, "ANCHOR_TOP")
      GameTooltip:SetText(row.cast or LOC.spell(row.name) or row.name, 1, 1, 1)
      GameTooltip:Show()
    end)
    c:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return c
  end
  local function setVis(c, vis)
    if c.vis == vis then return end
    c.vis = vis
    if type(RegisterStateDriver) == "function" then pcall(RegisterStateDriver, c, "visibility", vis)
    elseif vis == "show" then c:Show() else c:Hide() end
  end
  local function park(c)
    if not c then return end
    c.row = nil
    c:SetAttribute("type1", nil)
    c:SetAttribute("spell", nil)
    c:SetAttribute("item", nil)
    c:SetAttribute("unit", nil)
    setVis(c, "hide")
  end

  S.supported = function()
    if S.CLASSES[CLASS] or S.AURAS[CLASS] then return true end
    if InCombatLockdown and InCombatLockdown() then return #(S.rows or {}) > 0 end
    local num
    pcall(function() num = plain(GetNumShapeshiftForms and GetNumShapeshiftForms()) end)
    return type(num) == "number" and num > 0
  end

  local function armClicks()
    if InCombatLockdown and InCombatLockdown() then return end
    local edit = hud.edit and hud.edit.on
    local show = db and db.shown ~= false and db.stance ~= false and S.frame and S.frame:IsShown() and not edit
    for i, row in ipairs(S.rows or {}) do
      local b = row.button
      local c = b and b.click
      if show and row.cast then
        if not c then c = newClick(); b.click = c end
        c.row = row
        if c.lastCast ~= row.cast then
          c.lastCast = row.cast
          c:SetAttribute("type1", "spell")
          c:SetAttribute("spell", row.cast)
          c:SetAttribute("item", nil)
          c:SetAttribute("unit", nil)
        end
        local left, bottom = b:GetLeft(), b:GetBottom()
        if left and bottom then
          local k = (b:GetEffectiveScale() or 1) / (UIParent:GetEffectiveScale() or 1)
          local x = math.floor(left * k + 0.5)
          local y = math.floor(bottom * k + 0.5)
          local w = math.floor((b:GetWidth() or S.SIZE) * k + 0.5)
          local h = math.floor((b:GetHeight() or S.SIZE) * k + 0.5)
          local key = tostring(x) .. "," .. tostring(y) .. "," .. w .. "," .. h
          if c.posKey ~= key then
            c.posKey = key
            c:ClearAllPoints()
            c:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x, y)
            c:SetSize(w, h)
          end
          setVis(c, "show")
        end
      elseif c then
        if c.vis ~= "hide" or c.row then park(c); c.posKey = nil; c.lastCast = nil end
      end
    end
  end
  S.arm = armClicks

  S.update = function()
    if not db then return end
    local edit = hud.edit and hud.edit.on
    local play = db.stance ~= false and db.shown ~= false
    S.rx = type(db.stanceRX) == "number" and db.stanceRX or nil
    S.ry = type(db.stanceRY) == "number" and db.stanceRY or nil
    local rows = S.rows or {}
    if #rows == 0 or (not play and not edit) then
      f:Hide(); hideMover(); S.shown = false
      S.arm()
      return
    end
    for i, row in ipairs(rows) do
      local b = row.button
      if row.kind == "form" then
        local ok, _, active, castable = pcall(GetShapeshiftFormInfo, row.i)
        if ok then
          local a, c = plain(active), plain(castable)
          if a ~= nil then row.active = a and true or false end
          if c ~= nil then row.castable = c and true or false end
        end
        if b and b.cd then
          local okc, start, dur, en = pcall(GetShapeshiftFormCooldown, row.i)
          start, dur, en = plain(start), plain(dur), plain(en)
          if okc and type(start) == "number" and type(dur) == "number" and dur > 0 and en ~= false then
            b.cd:SetCooldown(start, dur)
          else
            b.cd:Clear()
          end
        end
      else
        row.active = findAura("player", "HELPFUL", row.name) ~= nil
      end
      if b then paint(b, row) end
    end
    local n = #rows
    local h = S.SIZE
    local rx, ry = S.rx, S.ry
    if type(rx) ~= "number" then rx = 0; S.rx = rx end
    if type(ry) ~= "number" then
      -- WildCHUD 0.2.21: sit under the swing timer or the HUD, inside the green box
      local base = -(hud:GetHeight() or 182) - 8
      local wb = hud.wst and hud.wst.bottom and hud.wst.bottom()
      if wb then base = wb end
      ry = base - 8 - h / 2; S.ry = ry
    end
    S.w = n * S.SIZE + math.max(0, n - 1) * S.GAP
    S.h = h
    if S.w ~= f:GetWidth() or S.h ~= f:GetHeight() then f:SetSize(S.w, S.h) end
    f:ClearAllPoints()
    f:SetPoint("CENTER", hud, "TOP", rx, ry)
    f:Show()
    S.shown = true
    if edit then
      editFit()
      local sig = tostring(rx) .. ":" .. tostring(ry) .. ":" .. tostring(S.w) .. ":" .. tostring(S.h)
      if sig ~= S.boxSig then S.boxSig = sig; if hud.edit and hud.edit.fit then hud.edit.fit() end end
    else
      hideMover()
      S.boxSig = nil
    end
    S.arm()
  end
  hud.stanceUpdate = S.update

  S.refresh = function()
    if not S.frame then return end
    if not (InCombatLockdown and InCombatLockdown()) then
      local rows, seen = {}, {}
      local num
      pcall(function() num = plain(GetNumShapeshiftForms and GetNumShapeshiftForms()) end)
      for i = 1, num or 0 do
        local ok, tex, active, castable, spellID = pcall(GetShapeshiftFormInfo, i)
        if ok and (tex or spellID) then
          spellID = plain(spellID)
          local name = spellID and spellNameOf(spellID)
          local cast
          if spellID and C_Spell and C_Spell.GetSpellName then pcall(function() cast = plain(C_Spell.GetSpellName(spellID)) end) end
          if not name then name = LOC.en(cast) end
          if name and not cast then cast = LOC.loc(name) end
          if name and not seen[name] then
            seen[name] = true
            rows[#rows + 1] = { kind = "form", i = i, name = name, cast = cast,
              icon = iconOf(name, spellID, tex), active = plain(active) and true or false,
              castable = plain(castable) ~= false }
          end
        end
      end
      local list = S.AURAS[CLASS]
      if list then
        local hasBook = next(known) ~= nil
        for _, name in ipairs(list) do
          if not seen[name] and (not hasBook or known[name]) and spellExists(name) then
            seen[name] = true
            rows[#rows + 1] = { kind = "aura", name = name, cast = LOC.loc(name),
              icon = iconOf(name, LOC.ID and LOC.ID[name]), active = false, castable = true }
          end
        end
      end
      for i, row in ipairs(rows) do
        local b = S.buttons[i]
        if not b then b = newButton(); S.buttons[i] = b end
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", f, "TOPLEFT", (i - 1) * (S.SIZE + S.GAP), 0)
        b.icon:SetTexture(row.icon or 134400)
        b.cd:Clear()
        b:Show()
        row.button = b
      end
      for i = #rows + 1, #S.buttons do
        local b = S.buttons[i]
        b:Hide()
        if b.click then park(b.click); b.click.posKey = nil; b.click.lastCast = nil end
      end
      S.rows = rows
    end
    if S.update then S.update() end
  end
  hud.stanceRefresh = S.refresh

  S.skin = function(t)
    if type(t) ~= "table" then return end
    local bb = t.barBack
    if bb then S.bg = { bb[1], bb[2], bb[3], math.max(bb[4] or 0.6, 0.75) } end
    local rc = t.rimColor
    if rc then S.ring = { rc[1], rc[2], rc[3], 1 } end
    local gc = t.glowColor
    if gc then S.active = { gc[1], gc[2], gc[3], 1 } else S.active = { 1, 0.82, 0.25, 1 } end
    for i, b in ipairs(S.buttons or {}) do if S.rows and S.rows[i] then paint(b, S.rows[i]) end end
  end
  S.update()
end
hud.stance.setup()

-- Cast bars (WildCHUD 0.2.26): native module in WildCastbar.lua.

hud.castBars = {}
hud.castBars.setup = function()
  ns.NativeCastbar.setup(hud, { db = function() return db end, plain = plain, secret = secret, LOC = LOC })
  hud.castBarsUpdate = hud.castBars.update
end
hud.castBars.setup()

local function update()
  if not db or not db.shown then
    if hud.hideAllClicks then hud.hideAllClicks() end
    if hud.sideFrame then hud.sideFrame:Hide() end
    return
  end
  if hud.pp.changed() then currentMode = nil end   -- Paladin HUD 0.1.3: a new PallyPower assignment, a new icon
  if hud.mir.rebuild and not (InCombatLockdown and InCombatLockdown()) then hud.mirRebuild() end
  if hud.mirBuild() then currentMode = nil end   -- 2.2.0: once, out of combat; re-place the slots
  hud.mirRefresh()
  tidyCastTimers()
  -- 2.2.1: the Test's start and end rebuild the slots (it shows every one while it runs).
  local testing = (hud.edit and hud.edit.on) or GetTime() < testUntil
  if testing ~= (hud.testing or false) then hud.testing = testing; currentMode = nil end
  if hud.applyShown then hud.applyShown(testing) end
  local key = (hud.edit and hud.edit.on and hud.edit.form) or currentModeKey()
  hud.modeKey = key
  local mode = MODES[key]
  if key ~= currentMode then
    currentMode = key
    modeText:SetText(T(mode.label))
    modeText:SetTextColor(mode.color[1], mode.color[2], mode.color[3])
    hud.placeStack(mode)                                   -- 2.4.6: health and the hidden bars
    hud.nativeH = (hud.comboOn(mode) and 194 or 182) + hud.rowShift   -- warning line sits 10 px clear of the buff labels
    hud:SetHeight(hud.nativeH)   -- 2026-11-30: less what the vertical spacing takes in (hud.applyLayout)
    buildSlots(mode)
    hud.applyLayout()
    if hud.edit.on then hud.edit.fit() end
    if hud.refreshKeyLabels then hud.refreshKeyLabels() end
  end

  -- Health (2.4.6) on top; secret health draws like secret power, through setBar.
  if hpBar:IsShown() then
    paintBar(hpBar, "health")
    setBar(hpBar, UnitHealth("player"), UnitHealthMax("player"), healthPercent)
    if hud.healUpdate then hud.healUpdate() end            -- 2026-12-08: incoming heals (hud.healBuild)
  end

  -- Power: the form's own bar, and mana under it while shapeshifted.
  local ptype = plain(UnitPowerType("player"))
  -- 2.4.6, his: "when i select form profiles energy and rage dont show up. i have to actually be in the form". Edit
  -- mode previewing a form shows that form's power (and mana under it), read by type; a pool the client reports
  -- empty out of form (max 0) shows full, as edit mode lights every tracker.
  local preview = hud.edit and hud.edit.on and hud.edit.form
  local cur, max
  if preview then
    ptype = POWER   -- every spec has the class's one power (Warrior HUD: rage; Rogue HUD: energy; the rest mana)
    local mp = MODES[preview] and MODES[preview].power   -- WildCHUD 0.1.0 (Druid HUD): a form's own (cat energy, bear rage)
    if mp then ptype = (Enum and Enum.PowerType and Enum.PowerType[mp]) or ({ Mana = 0, Rage = 1, Energy = 3 })[mp] end
    local p, px = UnitPower("player", ptype), UnitPowerMax("player", ptype)
    if (plain(px) or 0) <= 0 then p, px = 100, 100 end
    paintBar(bar, ptype)
    cur, max = setBar(bar, p, px, ptype == MANA and manaPercent or nil)
  else
    paintBar(bar, ptype)
    cur, max = setBar(bar, UnitPower("player"), UnitPowerMax("player"), ptype == MANA and manaPercent or nil)
  end
  local mcur, mmax
  if ptype == MANA then
    if not hud.energyUnder(preview) then manaBar:Hide() end   -- WildCHUD 0.1.2 (Druid HUD 2.4.9): energy in the empty slot, when ticked
    manaHost = bar
    mcur, mmax = cur, max
  elseif ptype ~= nil then
    local m, mx = readMana()
    if mode.manaUnder and m ~= nil and mx ~= nil and hud.manaOn then   -- 2.4.6: unless hidden in edit mode; 0.1.0: no stance has mana under rage
      paintBar(manaBar, MANA)                                -- WildCHUD 0.1.2 (Druid HUD 2.4.9): the slot may have held energy
      manaBar:Show()
      mcur, mmax = setBar(manaBar, m, mx, manaPercent)
      manaHost = manaBar
    else
      manaBar:Hide(); manaHost = nil
    end
    bar.gain:SetText("")
  else
    -- Power type unreadable: no way to know which bar is mana.
    manaBar:Hide(); manaHost = nil
    bar.gain:SetText("")
  end
  if manaHost then drawGain(manaHost) end
  hud.shiftMarks(manaHost)                                   -- WildCHUD 0.1.2 (Druid HUD 2.4.9)
  hud.energyBear(preview, manaHost == manaBar)              -- 2026-11-20: energy under mana in Bear Form, when ticked

  -- Combo points.
  if hud.comboOn(mode) then
    local cp = 0
    -- The points you can spend on THIS target (2.1.0; his report on the Feral Helper, which
    -- read the same way: "the combo tracker does not read based off of its target"). The pool
    -- first could show points built on another mob; the target's count is the spendable one,
    -- the pool only a fallback when GetComboPoints is missing.
    if GetComboPoints then
      local okcp, v = pcall(GetComboPoints, "player", "target")
      if okcp then cp = v or 0 end
    elseif Enum and Enum.PowerType and Enum.PowerType.ComboPoints then
      local okcp, v = pcall(UnitPower, "player", Enum.PowerType.ComboPoints)
      if okcp then cp = v end
    end
    if not secret(cp) and cp == nil then cp = 0 end
    -- /chud test (1.13.0, his ask: quicker results): one pretend point every 2 s from
    -- the start, held at five to the end, so the ramp, the trim at four and five, the
    -- shimmer and the flash all show in one run.
    if GetTime() < testUntil then
      cp = math.min(5, math.floor((GetTime() - (testUntil - 15)) / 2) + 1)
    end
    comboBar:Show()
    comboBar:SetValue(cp)          -- a secret count goes straight to the widget
    local n = plain(cp)
    hud.showComboStyle(n, true)     -- personal: bar, circles, diamonds or squares
    if n then
      local c = COMBO_RAMP[math.max(1, math.min(5, n))]
      comboBar:SetStatusBarColor(c[1], c[2], c[3])
      if theme.comboAura then
        -- Smooth and radiant: the radiating aura round the bar block at four and five.
        -- Radiant adds Blizzard's gold trim, see-through at four, solid (two passes) at five.
        comboBar.glow:Hide()
        anchorBlock()
        comboBar.aura:SetShown(n >= 4); comboBar.auraLevel = n
        local trim = theme.comboTrim ~= nil
        comboBar.trim:SetShown(trim and n >= 4); comboBar.trim:SetVertexColor(1, 0.82, 0.4, n >= 5 and 1 or 0.45)   -- warmed from lemon to gold
        comboBar.trim2:SetShown(trim and n >= 5); comboBar.trim2:SetVertexColor(1, 0.82, 0.4, 0.8)
      elseif n >= 4 then comboBar.glow:SetVertexColor(1, 0.8, 0.25, n >= 5 and 0.8 or 0.4); comboBar.glow:Show() else comboBar.glow:Hide() end
      setComboProc(n >= 5 and theme.comboProc)
    else
      comboBar:SetStatusBarColor(1, 0.45, 0.12); comboBar.glow:Hide(); setComboProc(false)
      comboBar.trim:Hide(); comboBar.trim2:Hide(); comboBar.aura:Hide()
    end
  else
    comboBar:Hide(); setComboProc(false); hud.showComboStyle(nil, false)
  end
  if C.wildshape then hud.wildshapeArt(hud.comboOn(mode), manaBar:IsShown()) end   -- WildCHUD 0.1.0 (Druid)
  -- 2026-12-05: the slider's tight end (and Compact's, the same since 2026-12-06) counts the mana row only while it
  -- shows, which is settled only here, after the layout pass, so a change lays the HUD out again
  hud.manaDrawn = manaBar:IsShown()
  local vsKey = tostring(hud.manaDrawn) .. (hud.wsForm or "")   -- 2026-12-06: and Wildshape's form (its rim)
  if hud.squeezeK() >= 1 and not hud.compactOn() then hud.vsKey = nil
  elseif hud.vsKey ~= vsKey then
    hud.vsKey = vsKey
    hud.applyLayout()
  end

  -- Slots and the buff row.
  local hasTarget = plain(UnitExists("target"))
  for i, def in ipairs(activeSlots) do showSlot(slots[i], def, hasTarget, i) end
  local warnings = hud.warnBuf
  if not warnings then warnings = {}; hud.warnBuf = warnings end
  wipe(warnings)
  local inCombat = InCombatLockdown and InCombatLockdown()
  for i, def in ipairs(activeRow) do
    local aura = showSlot(rowSlots[i], def, hasTarget, i + 1)
    if def.warn and not aura and not inCombat then warnings[#warnings + 1] = T("%s missing"):format(def.ppOn and LOC.spell(def.ppOn) or (def.warnName or def.warnText) and LOC.word(def.warnName or def.warnText) or LOC.spell(def.name)) end   -- Paladin HUD 0.1.0: warnText, for a slot of several names; Rogue HUD 0.1.0: warnName (the hand, "Main Hand Poison")
  end
  for i, def in ipairs(activeUtil) do showSlot(utilSlots[i], def, hasTarget, i + 2) end
  hud.rangesDirty = nil
  hud.mirRefresh()   -- an ID learned by this update's reads joins its filter now
  hud.mirApply()     -- a heal over time's own-or-target choice follows the target
  hud.cc.update(mode)   -- 0.1.3: Clearcasting's brackets
  if hud.sideUpdate then hud.sideUpdate(hasTarget) end   -- personal: extra bar for procs and passive target debuffs
  if hud.wstUpdate then pcall(hud.wstUpdate) end   -- WildCHUD 0.2.22: built-in swing timer
  if hud.stanceUpdate then hud.stanceUpdate() end   -- WildCHUD 0.2.16: the movable stance / aura bar
  if hud.castBarsUpdate then pcall(hud.castBarsUpdate) end   -- WildCHUD 0.2.22: built-in cast bars

  -- 2.4.0: the low-mana warning is gone. Forever hides mana from add-ons in combat, so it could only
  -- fire out of combat, under a mana bar already showing the percentage. His: "setting a command for
  -- something that does nothing doesnt need to be honored" - its command went with it.
  local wt = #warnings > 0 and table.concat(warnings, "   ") or ""
  if hud.warnLast ~= wt then hud.warnLast = wt; warnText:SetText(wt); if hud.edit and hud.edit.on then hud.edit.fit() end end
  if not inCombat and hud.ensureClicks then pcall(hud.ensureClicks) end   -- personal addition: place/arm the click buttons for every form
  drawSpark()
end
hud.doUpdate = update
-- WildCHUD 0.2.8: high-frequency events share a redraw. A full redraw runs at most once per
-- 0.08 s from events (power, cooldowns, auras, health); the 0.5 s ticker still refreshes.
hud.evGap = 0.08
hud.evAt = 0
function hud.evTick()
  local now = GetTime()
  if now < (hud.evNext or 0) then return end
  hud.evPending = false
  hud.evFrame:SetScript("OnUpdate", nil)
  hud.evFrame:Hide()
  hud.evAt = now
  if db then update() end
end
function hud.requestUpdate(gap)
  gap = gap or hud.evGap
  local now = GetTime()
  if not hud.evPending and now - hud.evAt >= gap then
    hud.evAt = now
    update()
    return
  end
  if not hud.evPending then
    hud.evPending = true
    hud.evNext = hud.evAt + gap
    if not hud.evFrame then
      hud.evFrame = CreateFrame("Frame")
      hud.evFrame:Hide()
    end
    hud.evFrame:SetScript("OnUpdate", hud.evTick)
    hud.evFrame:Show()
  end
end

---------------------------------------------------------------------------------------------
-- Commands and events.
---------------------------------------------------------------------------------------------
local function setLocked(locked)
  db.locked = locked
  if hud.edit and hud.edit.on then bg:Hide(); hud:EnableMouse(false); return end
  if locked then bg:Hide(); hud:EnableMouse(false)
  else bg:Show(); hud:EnableMouse(true) end
end

---------------------------------------------------------------------------------------------
-- The menu (1.6.0): /chud with nothing after it opens and closes it. Every control runs
-- the same slash command you could type, quietly, so the menu and the commands can never
-- disagree. Built on first open; Escape closes it.
---------------------------------------------------------------------------------------------
-- the menu's Theme list
local THEME_ORDER = { { "wild", "Wild" }, { "radiant", "Radiant" }, { "plain", "Plain" }, { "smooth", "Smooth" } }
THEME_ORDER[#THEME_ORDER + 1] = { "forged", "Forged Iron" }
THEME_ORDER[#THEME_ORDER + 1] = { "flat", "Flat" }
THEME_ORDER[#THEME_ORDER + 1] = { "crimson", "Crimson" }
THEME_ORDER[#THEME_ORDER + 1] = { "azure", "Azure" }
THEME_ORDER[#THEME_ORDER + 1] = { "emerald", "Emerald" }
THEME_ORDER[#THEME_ORDER + 1] = { "violet", "Violet" }
THEME_ORDER[#THEME_ORDER + 1] = { "amber", "Amber" }
THEME_ORDER[#THEME_ORDER + 1] = { "midnight", "Midnight" }
if C.wildshape then table.insert(THEME_ORDER, 1, { "wildshape", "Wildshape" }) end   -- Druid HUD's first
local menu
local refreshMenu = function() end

local function quietly(line)
  menuQuiet = true
  local ok, err = pcall(SlashCmdList.WILDCHUD, line)
  menuQuiet = false
  if not ok then error(err) end
  refreshMenu()
end

-- 2.4.1 (2026-10-10 [A]): edit mode is sockets, his design: "the icons socket into the bars, the bars socket into
-- the container. all behave like typical sockets in wow. you left click (with or without a modifier) and pull. it
-- snaps out and drags almost immediately after." Unlock rows and Freehand are gone (his: someone "makes freehand
-- edits or unlocks rows and then unlocks outside the edit menu, it breaks").
--   The container (green) - the whole HUD; drag it to move the HUD.
--   The bars (blue)       - power bars, top row, bottom row, warnings: four sockets stacked top to bottom. Pull one
--                           out and drop it in the container: it takes the nearest socket, the others close up.
--                           Drop it outside: it is unsocketed and stays where it was let go (his, 2026-10-10:
--                           "holding shift only lets you resort not unsocket").
--   The icons             - Shift + drag pulls one out of its row; drop it on a row, between the icons where it
--                           goes, or anywhere else and it stays there, unsocketed. A plain drag on an icon drags its
--                           row; a click hides or shows it.
-- Each form has its own (the form boxes on the edit bar). Saved per form:
--   db.sockets[form] = { order = { piece x4 }, top = { icon, ... }, bottom = { icon, ... },   (only when changed)
--                        pfloat = { [piece] = { x, y } },   an unsocketed piece: its offset from its stock place
--                        float = { [icon] = { x, y } } }    an unsocketed icon: its centre, container units
--   Both are stored from the screen's centre, not the container's spot: an unsocketed part belongs to the screen,
--   so moving the container leaves it where it is (his, 2026-10-10: "the container still owns them when theyre
--   unsocketed so moving it moves them").
--   db.pieceHidden[form][piece] = true      a hidden bar or row (its socket stays, empty in play)
--   db.hidden[form][icon] = true            a hidden icon (its row closes up in play); false: shown, for an icon
--                                           that starts hidden (0.3.8, a slot's off = true)
-- Snap is a grid for the container drag (his: "grid snapping").
hud.edit = { GRID = 8 }
local E = hud.edit
E.PIECES = { { "bars", "Bars" }, { "top", "Top row" }, { "util", "Utility row" }, { "bottom", "Bottom row" }, { "warn", "Warnings" } }
E.DEFAULT_ORDER = { "bars", "top", "util", "bottom", "warn" }
if C.NO_UTIL then   -- WildCHUD 0.1.0 (Druid): no utility row, Druid HUD's four pieces (its share codes read both ways)
  table.remove(E.PIECES, 3); table.remove(E.DEFAULT_ORDER, 3)
end
-- 0.3.0: the stock stack the rows' fixed places were drawn for (no utility row); offsets are measured against it,
-- so with the utility row in, everything under it moves down by its height and nothing above it moves
E.REF_ORDER = { "bars", "top", "bottom", "warn" }
E.PIECE_OFF = { util = true }   -- pieces hidden until shown: the utility row (its saved false means shown)
E.FORMS = {}   -- 0.2.0: the specs, as Druid HUD's forms
for i, k in ipairs(C.SPECS) do E.FORMS[i] = { k, (C.EDIT_FORMS or {})[k] or MODES[k].label } end   -- Druid: Moonkin's name

-- an icon's key: its spell name, or for an item slot (Tea, Rage, Mana) its short label
function hud.iconKey(d) return d and (d.name or d.short) end

-- Saved data older layouts left: the 2.4.0 arrange order, row offsets (Unlock rows) and freehand spots. Sockets
-- replace all three, so they are dropped rather than half-applied.
function E.migrate()
  if not db then return end
  if db.snapVer ~= 2 then
    if db.editSnap == false then db.editSnap = nil end
    db.snapVer = 2
  end
  db.order, db.layout, db.free, db.editUnlock = nil, nil, nil, nil
  db.swing, db.swingRX, db.swingRY, db.swingMain, db.swingOff, db.swingRanged = nil, nil, nil, nil, nil, nil   -- 0.2.21: old swing timer settings
  -- Personal addition: old off-screen floating icons are gone; show the icons in their rows again.
  if type(db.sockets) == "table" then
    for _, S in pairs(db.sockets) do
      if type(S) == "table" and S.float then S.float = nil end
    end
  end
end

function hud.layoutForm() return hud.modeKey or C.LEVELING end
-- this form's table in db[k]; made when asked to (make), tidied away again when empty (E.tidy)
function E.mine(k, make)
  local f = hud.layoutForm()
  local t = db and db[k] and db[k][f]
  if not t and make then db[k] = db[k] or {}; t = {}; db[k][f] = t end
  return t
end
function E.tidy(k)
  local f = hud.layoutForm()
  if db[k] and db[k][f] and not next(db[k][f]) then db[k][f] = nil end
  if db[k] and not next(db[k]) then db[k] = nil end
end

-- 0.3.17 (2026-10-20 [C]), his: "we want to take the recent features added to druidhud as well. you can see whats new
-- in 2.4.7". Druid HUD 2.4.7's icons from other forms, as icons from other specs: a list in edit mode. An added icon is
-- the other spec's own entry, so it tracks the same way (mirrors and cast timers are built for every spec's entries at
-- load) and keeps its rules (a stance or shield red, a start hidden); it sits in the row it has there (top, utility or
-- bottom), after this spec's own. From there it moves and hides like any other icon. It isn't held to the one-slot rule
-- (above the spec lists): it is the player's own addition.
--   db.added[spec][key] = true      key: the entry's spell name, or an item's label
--                         = false   a racial unticked (2026-11-12: racials are on in every spec unless unticked)
-- The list holds every entry of every spec once, under the spec it comes from (the talent trees' order). Paladin HUD
-- 0.1.2: addKey names a slot the specs share under different spell names (its Seal), so it counts as one icon.
E.ADD_FROM = {}
for i, k in ipairs(C.ADD_FROM or C.SPECS) do E.ADD_FROM[i] = k end   -- the druid's own order (Druid HUD 2.4.7)
function hud.addKey(d) return d.addKey or d.base or d.name or d.short end
function E.catalogue()
  if E.addList then return E.addList end
  local C = { list = {}, byKey = {}, native = {} }
  for _, f in ipairs(E.ADD_FROM) do
    local mode, own = MODES[f], {}
    C.native[f] = own
    for _, r in ipairs({ { mode.slots, "top" }, { mode.util or {}, "util" }, { mode.long or {}, "bottom" } }) do
      for _, d in ipairs(r[1]) do
        local k = hud.addKey(d)
        own[k] = true
        if not C.byKey[k] and not d.legacy then
          local e = { key = k, def = d, home = f, row = r[2] }
          C.byKey[k] = e
          C.list[#C.list + 1] = e
        end
      end
    end
  end
  -- 2026-11-12 [B]: this race's racials, a group after the specs (home "racial"); no spec has one of its own, so every
  -- spec lists them, and a ticked one joins the bottom row
  for _, d in ipairs(hud.racial) do
    local k = hud.addKey(d)
    if not C.byKey[k] then
      local e = { key = k, def = d, home = "racial", row = "bottom" }
      C.byKey[k] = e
      C.list[#C.list + 1] = e
    end
  end
  E.addList = C
  return C
end
-- the racial group lists only what this character has learned, once the spellbook is read (the Skyborne's two races
-- share a file name; a racial is never learned late, so an unlearned one is another race's)
function E.racialListed(d) return next(known) == nil or known[d.name] or false end
-- the icons added to a spec, in the list's order (never one the spec has of its own). 2026-11-12: this race's learned
-- racials are in unless unticked (saved false), so every spec starts with them.
function E.addedOn(A, e)
  if e.home == "racial" then return not (A and A[e.key] == false) and E.racialListed(e.def) end
  return A and A[e.key] or false
end
function hud.added(form)
  local A, out = db and db.added and db.added[form], {}
  local C = E.catalogue()
  for _, e in ipairs(C.list) do
    if E.addedOn(A, e) and C.native[form] and not C.native[form][e.key] then out[#out + 1] = e end
  end
  -- Personal addition: the form's custom tracked icons, after the class's own added ones.
  for _, d in ipairs(hud.customDefs and hud.customDefs[form] or {}) do
    if d.on ~= false then out[#out + 1] = { key = d.name, def = d, home = "custom", row = "top" } end
  end
  return out
end
function E.isAdded(key)
  local A, e = E.mine("added"), E.catalogue().byKey[key]
  if e and e.home == "racial" then return not (A and A[key] == false) end
  return A and A[key] or false
end
function E.setAdded(key, v)
  local e = E.catalogue().byKey[key]
  local t = E.mine("added", true)
  if e and e.home == "racial" then   -- on is the default, so only an unticked racial is saved
    if v then t[key] = nil else t[key] = false end
  else
    t[key] = v and true or nil
  end
  E.tidy("added")
  currentMode = nil; update(); hud.applyLayout()
  if E.addFrame and E.addFrame:IsShown() then E.paintAdd() end
end

---------------------------------------------------------------------------------------------
-- Custom tracked icons (personal addition). Add any spell by name or spell ID to the form
-- being edited: a cooldown, an ability with its buff, a buff on you, a debuff on target,
-- a heal over time, or a usable glow for a proc. Saved as plain data in db.custom[form];
-- the runtime defs in hud.customDefs carry the mirrors, so saved data never holds frames.
---------------------------------------------------------------------------------------------
hud.customKinds = {
  { "cd", "Cooldown" },
  { "active", "Ability + buff" },
  { "buff", "Buff on you" },
  { "debuff", "Debuff on target" },
  { "hot", "Heal over time" },
  { "usable", "Usable glow (proc)" },
}
hud.customDefs = {}
function hud.customKindLabel(kind)
  for _, k in ipairs(hud.customKinds) do if k[1] == kind then return k[2] end end
  return "Cooldown"
end
-- A spell name or spell ID typed by the player -> its English base name and (when known) ID.
function hud.resolveCustomSpell(input)
  if type(input) ~= "string" then return nil end
  input = input:match("^%s*(.-)%s*$")
  if input == "" then return nil end
  local id = tonumber(input)
  local name
  if id then
    name = spellNameOf(id)
    if not name then
      pcall(function()
        if C_Spell and C_Spell.GetSpellInfo then local i = C_Spell.GetSpellInfo(id); name = i and i.name end
      end)
    end
    if not name then pcall(function() name = GetSpellInfo(id) end) end
    name = LOC.en(plain(name))
  else
    name = LOC.en(input)
    pcall(function()
      if C_Spell and C_Spell.GetSpellInfo then
        local i = C_Spell.GetSpellInfo(LOC.loc(name)); if i then id = plain(i.spellID) end
      end
    end)
    if not known[name] and not id and not spellExists(name) then return nil end
  end
  if type(name) ~= "string" or name == "" then return nil end
  return name, id
end
function hud.registerCustomDef(def)
  local k = def.kind
  if k == "debuff" or k == "debuffcd" then DEBUFFS[def.name] = true end
  if k == "buff" or k == "active" or k == "hot" then SELF_BUFFS[def.name] = true end
  if k == "hot" then HOTS[def.name] = true end
end
function hud.syncCustom()
  local saved = (db and type(db.custom) == "table") and db.custom or {}
  local runtime = {}
  for form in pairs(MODES) do
    local list, out = saved[form], {}
    if type(list) == "table" then
      for _, e in ipairs(list) do
        if type(e) == "table" and type(e.name) == "string" and e.name ~= "" then
          local kind = "cd"
          for _, k in ipairs(hud.customKinds) do if k[1] == e.kind then kind = k[1] end end
          local d = { kind = kind, name = e.name, short = e.short, iconSpell = e.iconSpell,
                      on = e.on ~= false and true or false, custom = true,
                      selfBuff = (kind == "buff" or kind == "active" or kind == "hot") and true or nil }
          hud.registerCustomDef(d)
          out[#out + 1] = d
        end
      end
    end
    runtime[form] = out
  end
  hud.customDefs = runtime
  hud.sideList = nil
  if hud.mirRebuild then hud.mirRebuild() end
end
function hud.addCustom(form, input, kind)
  if InCombatLockdown and InCombatLockdown() then return false, "combat" end
  local name, id = hud.resolveCustomSpell(input)
  if not name then return false, "unknown" end
  db.custom = db.custom or {}
  local t = db.custom[form]; if not t then t = {}; db.custom[form] = t end
  for _, e in ipairs(t) do if e.name == name then return false, "dup" end end
  t[#t + 1] = { name = name, kind = kind or "cd", iconSpell = id, on = true }
  hud.syncCustom()
  currentMode = nil; update()
  return true, name
end
function hud.toggleCustom(form, name, on)
  local t = db.custom and db.custom[form]; if not t then return end
  for _, e in ipairs(t) do if e.name == name then e.on = on and true or false end end
  hud.syncCustom()
  currentMode = nil; update()
end
function hud.removeCustom(form, name)
  local t = db.custom and db.custom[form]; if not t then return end
  for i = #t, 1, -1 do if t[i].name == name then table.remove(t, i) end end
  if not next(t) then db.custom[form] = nil end
  hud.syncCustom()
  currentMode = nil; update()
end

-- Health has one switch underneath, each form's (2.4.6, his: the menu's Show Health Bar "is just supposed to be the
-- shorthand of edit", so edit mode can show it again too). The menu box and /chud health set every form at once;
-- the box is ticked while every form shows it.
-- 2026-11-29 [B]: the resource bar the same way, key "power" (a player's ask on Rogue HUD's page: "add an option to
-- also hide the resource bar, like with the health bar"; his: "add a show resource bar toggle to every hud"). The
-- menu's Show Health Bar / Show Resource Bar and /chud health / power set every spec; edit mode's Show: boxes set
-- one. Ticked while every spec shows it.
function hud.setBarAll(key, on)
  for _, f in ipairs(E.FORMS) do
    local k = f[1]
    if on then
      local t = db.pieceHidden and db.pieceHidden[k]
      if t then t[key] = nil; if not next(t) then db.pieceHidden[k] = nil end end
    else
      db.pieceHidden = db.pieceHidden or {}
      db.pieceHidden[k] = db.pieceHidden[k] or {}
      db.pieceHidden[k][key] = true
    end
  end
  if db.pieceHidden and not next(db.pieceHidden) then db.pieceHidden = nil end
end
function hud.barAll(key)
  for _, f in ipairs(E.FORMS) do
    local t = db.pieceHidden and db.pieceHidden[f[1]]
    if t and t[key] then return false end
  end
  return true
end
function hud.setHealthAll(on) hud.setBarAll("health", on) end
function hud.healthAll() return hud.barAll("health") end
-- 0.3.0: the utility row the same way (off by default, so shown is a saved false): the menu's Show Utility Row and
-- /chud utility set every spec; edit mode's Hide box on the row sets one. Ticked while every spec shows it.
function hud.setUtilAll(on)
  for _, f in ipairs(E.FORMS) do
    local k = f[1]
    db.pieceHidden = db.pieceHidden or {}
    local t = db.pieceHidden[k] or {}
    if on then t.util = false else t.util = nil end
    db.pieceHidden[k] = next(t) and t or nil
  end
  if db.pieceHidden and not next(db.pieceHidden) then db.pieceHidden = nil end
end
function hud.utilAll()
  for _, f in ipairs(E.FORMS) do
    local t = db.pieceHidden and db.pieceHidden[f[1]]
    if not (t and t.util == false) then return false end
  end
  return true
end

-- The five sockets, top to bottom, for this form (an order saved without the utility row is not this version's).
function E.order()
  local S = E.mine("sockets")
  local o = S and S.order
  if o and #o == #E.DEFAULT_ORDER then return o end
  return E.DEFAULT_ORDER
end

-- the socketed pieces, in order (an unsocketed one is out of the stack, and the rest close up)
function E.stack()
  local S, out = E.mine("sockets"), {}
  for _, p in ipairs(E.order()) do
    -- 0.3.0: the utility row, off, closes up in play (it starts off, so its gap would greet every new player);
    -- while editing it keeps its socket, greyed, so it can be shown again
    local closed = E.PIECE_OFF[p] and not E.on and E.pieceHidden(p)
    if not (S and S.pfloat and S.pfloat[p]) and not closed then out[#out + 1] = p end
  end
  return out
end
-- The container's spot, per form (his catch, 2026-10-10: edits in bear, then Reset in cat, and "the container resets
-- on bear ... its just the container thats hearing outside calls"). A form moved in edit mode keeps its own spot in
-- db.sockets[form].spot; a form without one uses the shared spot, db.x / db.y (the menu's Unlock drag, the stock
-- place after Reset all).
function hud.spot()
  local S = E.mine("sockets")
  local s = S and S.spot
  if s then return s[1], s[2] end
  return db.x, db.y
end
-- 2.4.1, his design: once any form has an Edit mode layout (its own container spot, a socket order, a row order, an
-- unsocketed part), the menu's Unlock greys out: those forms ignore Unlock's drag. Show ticks and hidden icons do not
-- count; they move nothing.
hud.EDIT_LAYOUT_MSG = "Your layout is set in Edit mode. Move the HUD there, or use Reset all to use Lock again."   -- T() where shown
function hud.hasEditLayout()
  for _, S in pairs(db and db.sockets or {}) do
    if S.spot or S.order or S.top or S.bottom or S.util or (S.float and next(S.float)) or (S.pfloat and next(S.pfloat)) then
      return true
    end
  end
  return false
end
function E.setSpot(x, y)
  local S = E.mine("sockets", true)
  S.spot = { x, y }
end

-- an unsocketed piece's or icon's place, turned from the screen's centre into the container's current spot
function E.pieceFloat(piece)
  local S = E.mine("sockets")
  local f = S and S.pfloat and S.pfloat[piece]
  if f then local x, y = hud.spot(); return { f[1] - x, f[2] - y } end
end
function hud.iconFloat(def)
  local S = E.mine("sockets")
  local f = def and S and S.float and S.float[hud.iconKey(def)]
  if f then local x, y = hud.spot(); return { f[1] - x, f[2] - y } end
end

-- Each socket's top edge (from the HUD frame's top) when the pieces stack in this order. Heights: the bars 42 (54
-- with the combo row) and the top row 64 are the stock layout's own steps; the bottom row 48 is its icons and names.
-- Offsets are measured against the stock order stacked the same way, so the stock order is never moved.
function E.tops(order, native)
  local mode = MODES[hud.layoutForm()]
  local h = { bars = (hud.comboOn(mode) and 54 or 42) + hud.rowShift, top = 64, util = 48, bottom = 48, warn = 18 }   -- 2.4.6: + health and hidden bars
  -- 2026-11-30: the vertical spacing slides each height toward what the part holds (native: today's, always)
  local k = native and 1 or hud.squeezeK()
  -- 2026-12-06: Compact is the slider's tight end, held (the fit took over its gaps, hud.fitGap)
  if not native and hud.compactOn() then k = 0 end
  if k < 1 then
    for p, v in pairs(hud.tightH(order)) do
      if v < h[p] then h[p] = math.floor(v + k * (h[p] - v) + 0.5) end
    end
  end
  local y, t = -16, {}
  for _, p in ipairs(order) do t[p] = y; y = y - h[p] end
  return t, h
end

-- A piece's offset from its stock place: where its socket puts it (or where it was left, unsocketed), plus the drag
-- while one is held.
function hud.layoutOff(piece)
  local dx, dy = 0, 0
  local f = E.pieceFloat(piece)
  if f then dx, dy = f[1], f[2]
  else
    local a, b = E.tops(E.stack()), E.tops(E.REF_ORDER, true)   -- 2026-11-30: from today's stock place
    dy = (a[piece] or 0) - (b[piece] or 0)
  end
  local d = E.drag
  if d and d.piece == piece then return dx + d.dx, dy + d.dy end
  return dx, dy
end
-- a row's or the warnings' offset inside the HUD frame: its own, less the bars' (the frame carries the bars and the
-- theme's art around them, so the bars move by moving the frame)
function hud.layoutRel(piece)
  local bx, by = hud.layoutOff("bars")
  local x, y = hud.layoutOff(piece)
  return x - bx, y - by
end

function hud.applyLayout()
  E.migrate()
  applyPosition()
  local wx, wy = hud.layoutRel("warn")
  -- 2026-11-30: the frame is shorter by what the vertical spacing took in, round its centre; the warning line sits
  -- on the frame's bottom, which rose by that much, so it comes back down by it
  local give = 0
  if hud.squeezeK() < 1 or hud.compactOn() then
    local st = E.stack()
    local _, hn = E.tops(st, true)
    local _, hk = E.tops(st)
    for _, p in ipairs(st) do give = give + (hn[p] - hk[p]) end
  end
  hud.squeezeGive = give
  if hud.nativeH then hud:SetHeight(hud.nativeH - give) end
  warnText:ClearAllPoints()
  warnText:SetPoint("BOTTOM", hud, "BOTTOM", wx, 2 + wy - give)
  local mode = MODES[hud.layoutForm()]
  hud.relayout(hud.comboOn(mode))
  hud.applyShown(hud.testing)
  -- hidden pieces: gone in play, greyed while editing (the rows are emptied in hud.arrange instead)
  local function a(piece) return E.pieceHidden(piece) and (E.on and 0.35 or 0) or 1 end
  for _, f in ipairs({ bar, manaBar, comboBar, hpBar, hud.energyBar, sparkLayer, modeText }) do f:SetAlpha(a("bars")) end
  warnText:SetAlpha(a("warn"))
  if E.on then E.paintHidden(); E.fit() end
end

-- Whether the HUD shows: "Show in" (a form unticked hides it there) and "Show HUD always" (2.4.0, his ask,
-- 2026-10-09: unticked, "only loads it in combat"). Edit mode and the Test always show it. Alpha, not Hide:
-- the HUD holds Blizzard's aura mirrors, and alpha is safe to change in combat.
hud.inCombat = (InCombatLockdown and InCombatLockdown()) and true or false
function hud.applyShown(testing)
  local off = db.formShown and db.formShown[hud.modeKey or C.LEVELING] == false
  if db.showAlways == false and not hud.inCombat and not testing then off = true end
  -- 2.4.1, his: an opacity slider that "just controls opacity of the entire apparatus": the HUD (and everything on it)
  local op = (db.opacity or 1) * hud.fade.alpha(testing)
  local a = (off and not E.on) and 0 or op
  hud:SetAlpha(a)
  if _G["WildCHUDComboPips"] then _G["WildCHUDComboPips"]:SetAlpha(op) end   -- Druid HUD: the floating combo points
end

-- 2.4.5, his ask 2026-10-16: an idle fade of the HUD's own, switched on when QuietHUD (an add-on that fades the rest
-- of his HUD when he is idle) is enabled, so a player with both sees them agree. His rules: "we arent handing control
-- of druidhud to quiethud. just druidhud can recognize its enabled and behaves accordingly", "make it recognize
-- quiethuds opacity as well", "the point is compatibility if users have both". So the HUD runs its own fade and only
-- READS QuietHUD: whether it is loaded and switched on, and its opacity and timing settings (QuietHUDDB, its saved
-- table; nothing is ever written to it). Any value missing or not a number falls back to QuietHUD's own default.
-- db.idleFade: nil = auto (on while QuietHUD is on), true or false = his pick (menu box, /chud idlefade).
-- Awake: in combat, a target, or moving. "linger" seconds after the last of those the HUD (vines and pips too) fades
-- from "Opacity when active" down to the idle opacity, and comes back as soon as one is true again. Edit mode and the
-- Test stay solid. With the fade on and no QuietHUD: full when awake, gone when idle, the same timing.
hud.fade = { k = 1, last = 0, moving = false, IN = 0.15 }
function hud.fade.quiet()
  -- 0.2.14: the fade tick calls this several times a frame; one look every 0.5 s is enough.
  local F = hud.fade
  local now = GetTime()
  if F.qAt and now - F.qAt < 0.5 then return F.qVal end
  local loaded = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
  local val
  if loaded and loaded("QuietHUD") then val = type(QuietHUDDB) == "table" and QuietHUDDB or {} end
  F.qAt, F.qVal = now, val
  return val
end
-- One QuietHUD setting, or its default (QuietHUD 1.4.0's FIELDS) when unreadable.
function hud.fade.qnum(key, def, lo, hi)
  local Q = hud.fade.quiet()
  local v = Q and Q[key]
  if type(v) ~= "number" or secret(v) then return def end
  return math.max(lo, math.min(hi, v))
end
function hud.fade.wanted()
  if db and db.idleFade ~= nil then return db.idleFade end
  local Q = hud.fade.quiet()
  return Q ~= nil and Q.enabled ~= false
end
function hud.fade.alpha(testing)
  local F = hud.fade
  if not F.on or E.on or testing then return 1 end
  local peak, floor = 1, 0
  if F.quiet() then peak, floor = F.qnum("base", 0.6, 0, 1), F.qnum("idle", 0, 0, 1) end
  floor = math.min(floor, peak)
  return floor + (peak - floor) * F.k
end
hud.fade.f = CreateFrame("Frame")
hud.fade.f:RegisterEvent("PLAYER_LOGIN")
hud.fade.f:RegisterEvent("PLAYER_STARTED_MOVING")
hud.fade.f:RegisterEvent("PLAYER_STOPPED_MOVING")
hud.fade.f:RegisterEvent("PLAYER_TARGET_CHANGED")
local function fadeTick(self, dt)
  if not db then return end
  local F, now = hud.fade, GetTime()
  if not F.on then F.f:SetScript("OnUpdate", nil); return end
  -- QuietHUD can be switched on or off while playing; auto follows it.
  if not F.wanted() then
    F.on, F.k, F.last, F.nextCheck = false, 1, now, now + 1
    hud.applyShown(hud.testing)
    F.f:SetScript("OnUpdate", nil)
    return
  end
  if hud.inCombat or F.moving or F.target then F.last = now end
  local want = (now - F.last < F.qnum("linger", 4, 0, 60)) and 1 or 0
  if F.k ~= want then
    local step = dt / (want > F.k and F.IN or F.qnum("fadeOutSeconds", 0.35, 0.05, 10))
    F.k = want > F.k and math.min(1, F.k + step) or math.max(0, F.k - step)
  end
  -- also when only QuietHUD's opacities changed (he moved its slider while the HUD sat still)
  local a = F.alpha(hud.testing)
  if a ~= F.applied and db then F.applied = a; hud.applyShown(hud.testing) end
end
-- On or off by the setting (and by QuietHUD in auto). The per-frame ticker runs only while the fade is on;
-- while it is off, a 1 s timer checks whether it should start (WildCHUD 0.2.8).
function hud.fade.refresh()
  local F = hud.fade
  F.qAt = nil
  F.on = F.wanted()
  F.k, F.last, F.nextCheck = 1, GetTime(), nil
  if db and db.shown and db.idleFade ~= false and F.on then F.f:SetScript("OnUpdate", fadeTick)
  else F.f:SetScript("OnUpdate", nil) end
  if db then hud.applyShown(hud.testing) end
end
C_Timer.NewTicker(1, function()
  local F = hud.fade
  if db and db.shown and db.idleFade ~= false and not F.on and F.wanted() then hud.fade.refresh() end
end)
function hud.fade.event(_, event)
  if event == "PLAYER_LOGIN" then
    hud.fade.moving = IsPlayerMoving and IsPlayerMoving() and true or false
    hud.fade.target = UnitExists("target") and true or false
    hud.fade.refresh()
  elseif event == "PLAYER_TARGET_CHANGED" then
    hud.fade.target = UnitExists("target") and true or false
  else
    hud.fade.moving = event == "PLAYER_STARTED_MOVING"
  end
end
hud.fade.f:SetScript("OnEvent", hud.fade.event)

-- Paladin HUD 0.1.3 (2026-10-21 [A]): PallyPower. His: "is there any point or potential to integrate pally power into
-- the hud?", then (with a screenshot of PallyPower's buff bar beside the HUD) "proceed ... i think we could add an option
-- to let it hook onto paladin hud". Two parts, both only while PallyPower is loaded:
--   * Assignments (db.ppAssign: nil = auto, on while PallyPower is loaded; true or false = his pick). The HUD READS
--     PallyPower's assignment tables, never writes them (Druid HUD's QuietHUD rule: "we arent handing control of
--     druidhud to quiethud. just druidhud can recognize its enabled and behaves accordingly"). The Aura slot shows the
--     aura PallyPower assigns you (PallyPower_AuraAssignments[you], an index into PallyPower.Auras) and counts only
--     that one; the Blessing slot the blessing you are assigned for your own class (PallyPower_Assignments[you]
--     [class ID], into PallyPower.Spells), or its Greater form. The reminder names it ("Concentration Aura missing").
--     No assignment (or none for paladins): the slot takes any aura or blessing, as before.
--   * Dock (0.1.3-0.1.7): PallyPower's bar held beside the HUD, placed from edit mode. Removed in 0.1.8, his: "lets
--     remove the docking feature. its kind of clunky and if someone just wants to move pallypower then it just adds
--     another step. We can park it as an idea for later if someone requests it". Parked whole in
--     PaladinHUD\dev\parked\ (the 0.1.7 file and what was learned).
-- WildCHUD: a class file switches it on (C.pallypower); for every other class PallyPower counts as not loaded.
hud.pp = {}
function hud.pp.loaded()
  if not C.pallypower then return false end
  local loaded = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
  return loaded and loaded("PallyPower") and type(PallyPower) == "table" or false
end
function hud.pp.useAssign()
  if db and db.ppAssign == false then return false end
  return hud.pp.loaded()
end
-- the spell name PallyPower assigns you: kind "aura" or "blessing"; nil when none, unreadable, or switched off
function hud.pp.assigned(kind)
  if not hud.pp.useAssign() then return nil end
  local P = PallyPower
  local me = P.player
  if type(me) ~= "string" then return nil end
  local i, list
  if kind == "aura" then
    i, list = type(PallyPower_AuraAssignments) == "table" and PallyPower_AuraAssignments[me], P.Auras
  else
    local A = type(PallyPower_Assignments) == "table" and PallyPower_Assignments[me]
    local cid = type(P.ClassToID) == "table" and P.ClassToID[CLASS]
    i, list = type(A) == "table" and cid and A[cid], P.Spells
  end
  if type(i) ~= "number" or i <= 0 or type(list) ~= "table" then return nil end
  local n = list[i]
  if type(n) ~= "string" or secret(n) or n == "" then return nil end
  return n
end
-- the auras that count for an assigned name: itself and its Greater form (Salvation's: Mass Salvation, on Forever)
function hud.pp.accept(n)
  local t = { n, "Greater " .. n }
  if n:find("Salvation", 1, true) then
    for _, s in ipairs({ "Salvation", "Mass Salvation", "Blessing of Salvation", "Greater Blessing of Salvation" }) do t[#t + 1] = s end
  end
  return t
end
-- true when an assignment changed since the last look (the slots are rebuilt for the new icon)
function hud.pp.changed()
  local a, b = hud.pp.assigned("aura") or "", hud.pp.assigned("blessing") or ""
  local key = a .. "|" .. b
  if key == hud.pp.lastKey then return false end
  hud.pp.lastKey = key
  return true
end

hud.combatWatch = CreateFrame("Frame")
hud.combatWatch:RegisterEvent("PLAYER_REGEN_DISABLED")
hud.combatWatch:RegisterEvent("PLAYER_REGEN_ENABLED")
hud.combatWatch:SetScript("OnEvent", function(_, event)
  hud.inCombat = event == "PLAYER_REGEN_DISABLED"
  if db then hud.applyShown(hud.testing) end
end)

function E.pieceHidden(piece)
  local P = E.mine("pieceHidden")
  local v = P and P[piece]
  if v == nil then return E.PIECE_OFF[piece] or false end
  return v
end

-- stored only when it differs from the piece's default (a shown utility row is a saved false)
function E.hidePiece(piece, v)
  v = v and true or false
  local P = E.mine("pieceHidden", true)
  if v == (E.PIECE_OFF[piece] or false) then P[piece] = nil else P[piece] = v end
  E.tidy("pieceHidden")
  currentMode = nil; update(); hud.applyLayout()
end

-- WildCHUD 0.2.17: bars move freely. Drag them near another bar and they line up with it.
-- The old grid snap is gone; Snap (on by default) now turns this near-bar snap on or off.
function E.snap(v)
  return math.floor(v + 0.5)
end
-- WildCHUD 0.2.21: the old grid steps for the container drag (grid lines show every other step).
function E.gridSnap(v)
  if db and db.editSnap ~= false then
    local g = E.GRID or 8
    return math.floor(v / g + 0.5) * g
  end
  return E.snap(v)
end
-- A frame's box in edit units from the HUD's top centre (x right, y up).
function E.rectOfFrame(fr)
  if not fr then return nil end
  local cx, cy = fr:GetCenter()
  if not cx then return nil end
  local hs = hud:GetEffectiveScale() or 1
  local fs = fr:GetEffectiveScale() or 1
  local hx, hy = hud:GetCenter()
  local w = (fr:GetWidth() or 0) * fs / hs
  local h = (fr:GetHeight() or 0) * fs / hs
  local x = (cx * fs - hx * hs) / hs
  local y = (cy * fs - hy * hs) / hs - (hud:GetHeight() or 182) / 2
  return { cx = x, cy = y, l = x - w / 2, r = x + w / 2, b = y - h / 2, t = y + h / 2 }
end
-- WildCHUD 0.2.21: the real visible box of a piece, in HUD units from the HUD's top centre.
-- Rows use their visible icons and the bars use the visible HUD bars, not the padded edit boxes.
function E.pieceRect(piece, mover)
  local function join(u, fr)
    if not fr or not fr:IsShown() then return u end
    local r = E.rectOfFrame(fr)
    if not r then return u end
    if not u then
      return { l = r.l, r = r.r, b = r.b, t = r.t, cx = r.cx, cy = r.cy }
    end
    u.l = math.min(u.l, r.l); u.r = math.max(u.r, r.r)
    u.b = math.min(u.b, r.b); u.t = math.max(u.t, r.t)
    u.cx = (u.l + u.r) / 2; u.cy = (u.b + u.t) / 2
    return u
  end
  local u
  if piece == "bars" then
    for _, fr in ipairs({ hpBar, bar, comboBar, manaBar, hud.energyBar }) do u = join(u, fr) end
  elseif piece == "top" or piece == "util" or piece == "bottom" then
    local list = E.rowFrames(piece)
    local n = piece == "top" and #activeSlots or piece == "util" and #activeUtil or #activeRow
    for i = 1, n do
      local s = list[i]
      if s and s:IsShown() and not hud.iconFloat(s.def) then u = join(u, s) end
    end
  elseif piece == "warn" then
    local r = E.rectOfFrame(warnText)
    if r then
      local tw = warnText:GetStringWidth() or 0
      if tw > 1 then
        local w = math.max(24, tw + 8)
        r.l, r.r = r.cx - w / 2, r.cx + w / 2
      elseif mover and mover:IsShown() then
        local mr = E.rectOfFrame(mover)
        if mr then r = mr end
      end
      u = r
    end
  end
  if not u and mover and mover:IsShown() then u = E.rectOfFrame(mover) end
  return u
end

-- Every other shown bar or row a dragged box can snap to.
function E.candidateRects(ownFrame, ownPiece)
  local out = {}
  local function add(fr, piece)
    if not fr or fr == ownFrame or not fr:IsShown() then return end
    local r = piece and E.pieceRect(piece, fr) or E.rectOfFrame(fr)
    if r then out[#out + 1] = r end
  end
  for _, p in ipairs(E.PIECES) do
    local key = p[1]
    if key ~= ownPiece then
      local m = E.movers and E.movers[key]
      if m and m:IsShown() then add(m, key) end
    end
  end
  if hud.sideFrame and hud.sideFrame:IsShown() then add(hud.sideFrame) end
  if hud.stance and hud.stance.frame and hud.stance.frame:IsShown() and hud.stance.w then add(hud.stance.frame) end
  if hud.castBars and hud.castBars.list then
    for _, e in ipairs(hud.castBars.list) do
      local fr = e.frame or e.bar
      if fr and fr:IsShown() then add(fr) end
    end
  end
  if hud.wst and hud.wst.list then
    for _, e in ipairs(hud.wst.list) do
      local fr = e.frame or e.bar
      if fr and fr:IsShown() then add(fr) end
    end
  end
  return out
end

-- Line a dragged element up with any other shown element when its middle or edge is close.
-- Middle-to-middle alignment wins first (so elements line up evenly), then edges, then the grid.
function E.align(cx, cy, w, h, ownFrame, ownPiece)
  if not db or db.editSnap == false then return cx, cy end
  local near = 20
  local step = E.GRID or 8
  local gh = hud:GetHeight() or 182
  local gox, goy = 0, -gh / 2
  local cand = E.candidateRects(ownFrame, ownPiece)
  local function snapAxis(v, half, centers, lows, highs, origin)
    local bestD, best
    for _, c in ipairs(centers) do
      local d = c - v
      local ad = math.abs(d)
      if ad <= near and (not bestD or ad < bestD) then bestD, best = ad, d end
    end
    if best then return v + best, true end
    for _, c in ipairs(lows) do
      local d = c - (v - half)
      local ad = math.abs(d)
      if ad <= near and (not bestD or ad < bestD) then bestD, best = ad, d end
    end
    for _, c in ipairs(highs) do
      local d = c - (v + half)
      local ad = math.abs(d)
      if ad <= near and (not bestD or ad < bestD) then bestD, best = ad, d end
    end
    for _, c in ipairs(highs) do
      local d = c - (v - half)
      local ad = math.abs(d)
      if ad <= near and (not bestD or ad < bestD) then bestD, best = ad, d end
    end
    for _, c in ipairs(lows) do
      local d = c - (v + half)
      local ad = math.abs(d)
      if ad <= near and (not bestD or ad < bestD) then bestD, best = ad, d end
    end
    if best then return v + best, true end
    local g = origin + math.floor((v - origin) / step + 0.5) * step
    return g, false
  end
  local xc, xl, xr, yc, yl, yr = {}, {}, {}, {}, {}, {}
  for _, c in ipairs(cand) do
    xc[#xc + 1] = c.cx; xl[#xl + 1] = c.l; xr[#xr + 1] = c.r
    yc[#yc + 1] = c.cy; yl[#yl + 1] = c.b; yr[#yr + 1] = c.t
  end
  local nx = snapAxis(cx, w / 2, xc, xl, xr, gox)
  local ny = snapAxis(cy, h / 2, yc, yl, yr, goy)
  return nx, ny
end

-- The container: the HUD's own spot (hud.spot: this form's, or the shared db.x / db.y), which every socket hangs off. The frame itself sits at the spot
-- plus the bars' offset, so take that back out of a drag.
-- Read the spot from the frame's centre, never GetPoint: a drag re-anchors the frame to the nearest screen edge or
-- corner (BOTTOM in the lower third), so GetPoint's offsets are not from the centre. (His catch: dragged low, it
-- "snaps back to the default position".)
function hud.storeDragged()
  local hx, hy = hud:GetCenter()
  local ux, uy = UIParent:GetCenter()
  local k = UIParent:GetEffectiveScale() / hud:GetEffectiveScale()
  local bx, by = hud.layoutOff("bars")
  local x, y = hx - ux * k - bx, hy - uy * k - by
  -- in edit mode the drop snaps to the grid
  local S = E.mine("sockets")
  if E.on then E.setSpot(E.gridSnap(x), E.gridSnap(y))
  elseif S and S.spot then E.setSpot(math.floor(x + 0.5), math.floor(y + 0.5))
  else db.x, db.y = math.floor(x + 0.5), math.floor(y + 0.5) end
  applyPosition()
  if E.on then E.drawGrid(); E.fit() end
end

-- The cursor in container units: the HUD's own scale, x from the spot's centre line, y from the stock top edge.
-- Measured from the spot (hud.spot), never the frame: the frame moves while the bars are held.
function E.cursor()
  local x, y = GetCursorPosition()
  local s = hud:GetEffectiveScale()
  local ux, uy = UIParent:GetCenter()
  local k = UIParent:GetEffectiveScale() / s
  local px, py = hud.spot()
  return x / s - ux * k - px, y / s - uy * k - py - hud:GetHeight() / 2
end

-- Drop a piece into socket i (1 = top): it leaves its place and the others close up around it.
function E.dropPiece(piece, i)
  local S = E.mine("sockets", true)
  if S.pfloat then S.pfloat[piece] = nil; if not next(S.pfloat) then S.pfloat = nil end end
  local o = {}
  for _, p in ipairs(E.stack()) do if p ~= piece then o[#o + 1] = p end end
  i = math.max(1, math.min(#o + 1, i))
  table.insert(o, i, piece)
  for _, p in ipairs(E.order()) do   -- the unsocketed ones keep a place in the list, after the stack
    local there = false
    for _, q in ipairs(o) do if q == p then there = true end end
    if not there then o[#o + 1] = p end
  end
  local same = true
  for k = 1, #E.DEFAULT_ORDER do if o[k] ~= E.DEFAULT_ORDER[k] then same = false end end
  S.order = (not same) and o or nil
  E.tidy("sockets")
  currentMode = nil; update(); hud.applyLayout()
end

-- Unsocket a piece: it stays where it was let go (its offset from its stock place, on the grid with Snap on).
function E.floatPiece(piece, x, y)
  local S = E.mine("sockets", true)
  S.pfloat = S.pfloat or {}
  local px, py = hud.spot()
  S.pfloat[piece] = { E.snap(x + px), E.snap(y + py) }   -- from the screen's centre
  currentMode = nil; update(); hud.applyLayout()
  E.snapFloatPiece(piece)
end
-- WildCHUD 0.2.17: line a let-go bar up with a nearby bar, if one is close.
function E.snapFloatPiece(piece)
  local m = E.movers and E.movers[piece]
  local S = E.mine("sockets")
  local f = S and S.pfloat and S.pfloat[piece]
  if not (m and m:IsShown() and f) then return end
  local r = E.pieceRect(piece, m)
  if not r then return end
  local nx, ny = E.align(r.cx, r.cy, r.r - r.l, r.t - r.b, m, piece)
  local dx, dy = nx - r.cx, ny - r.cy
  if math.abs(dx) < 0.01 and math.abs(dy) < 0.01 then return end
  f[1] = f[1] + dx; f[2] = f[2] + dy
  currentMode = nil; update(); hud.applyLayout()
end

-- Which socket a piece held at frame height y would land in: the one whose middle is nearest, counting the others
-- as they close up without it.
function E.socketAt(piece, y)
  local o = {}
  for _, p in ipairs(E.stack()) do if p ~= piece then o[#o + 1] = p end end
  local best, bestD = 1, math.huge
  for i = 1, #o + 1 do
    local try = {}
    for k = 1, #o do try[k] = o[k] end
    table.insert(try, i, piece)
    local t, h = E.tops(try)
    local d = math.abs((t[piece] - h[piece] / 2) - y)
    if d < bestD then best, bestD = i, d end
  end
  return best
end

-- A row's icons as they stand (every icon, hidden ones too, while editing), and its slots (0.3.0: three rows).
function E.rowList(row) return row == "top" and activeSlots or row == "util" and activeUtil or activeRow end
function E.rowFrames(row) return row == "top" and slots or row == "util" and utilSlots or rowSlots end
function E.rowKeys(row)
  local list, out = E.rowList(row), {}
  for i = 1, #list do out[i] = hud.iconKey(list[i]) end
  return out
end

-- Drop an icon into a row at place i: it leaves its own row, the rest close up. A row holds as many as its slots.
function E.dropIcon(key, row, i)
  local rows = { top = E.rowKeys("top"), util = E.rowKeys("util"), bottom = E.rowKeys("bottom") }
  for _, l in pairs(rows) do
    for k = #l, 1, -1 do if l[k] == key then table.remove(l, k) end end
  end
  local dest = rows[row]
  if #dest >= #E.rowFrames(row) then return false end
  local S = E.mine("sockets", true)
  local pos, seen = #dest + 1, 0   -- i counts the socketed icons; unsocketed ones keep their places in the list
  for k = 1, #dest do
    if not (S.float and S.float[dest[k]]) then
      seen = seen + 1
      if seen == i then pos = k; break end
    end
  end
  table.insert(dest, pos, key)
  S.top, S.util, S.bottom = rows.top, rows.util, rows.bottom
  if S.float then S.float[key] = nil; if not next(S.float) then S.float = nil end end
  currentMode = nil; update(); hud.applyLayout()
  return true
end

-- Unsocket an icon: it stays where it was let go (its centre, container units; on the grid with Snap on). It keeps
-- its slot in its row's list, so it is still drawn; the row closes up around the gap.
function E.floatIcon(key, x, y)
  local S = E.mine("sockets", true)
  S.float = S.float or {}
  local px, py = hud.spot()
  S.float[key] = { E.snap(x + px), E.snap(y + py) }   -- from the screen's centre
  currentMode = nil; update(); hud.applyLayout()
end

-- buildSlots' lists, put in this form's socket order: icons the player placed go where they were put, in that
-- order; icons not placed yet (a spell learned since) keep their stock row, after the placed ones. In play a hidden
-- icon leaves its row and the row closes up; while editing it stays, greyed, so a click brings it back.
function hud.arrange(top, bottom, util)
  local S = E.mine("sockets")
  if S and (S.top or S.bottom or S.util) then
    local def = {}
    for _, l in ipairs({ top, util, bottom }) do
      for _, d in ipairs(l) do local k = hud.iconKey(d); if k then def[k] = d end end
    end
    local nt, nu, nb, used = {}, {}, {}, {}
    local function put(list, k, cap)
      if def[k] and not used[k] and #list < cap then list[#list + 1] = def[k]; used[k] = true end
    end
    for _, k in ipairs(S.top or {}) do put(nt, k, MAXSLOTS) end
    for _, k in ipairs(S.util or {}) do put(nu, k, #utilSlots) end
    for _, k in ipairs(S.bottom or {}) do put(nb, k, #rowSlots) end
    for _, d in ipairs(top) do put(nt, hud.iconKey(d), MAXSLOTS) end
    for _, d in ipairs(util) do put(nu, hud.iconKey(d), #utilSlots) end
    for _, d in ipairs(bottom) do put(nb, hud.iconKey(d), #rowSlots) end
    for _, l in ipairs({ top, util }) do   -- a full top or utility row spills into the bottom
      for _, d in ipairs(l) do put(nb, hud.iconKey(d), #rowSlots) end
    end
    wipe(top); wipe(util); wipe(bottom)
    for i = 1, #nt do top[i] = nt[i] end
    for i = 1, #nu do util[i] = nu[i] end
    for i = 1, #nb do bottom[i] = nb[i] end
  end
  if E.on then return end
  if E.pieceHidden("top") then wipe(top) end
  if E.pieceHidden("util") then wipe(util) end
  if E.pieceHidden("bottom") then wipe(bottom) end
  local R = E.mine("removed")
  if R then
    for _, list in ipairs({ top, util, bottom }) do
      for i = #list, 1, -1 do if R[hud.iconKey(list[i])] then table.remove(list, i) end end
    end
  end
  for _, list in ipairs({ top, util, bottom }) do   -- 0.3.8: always asked, an icon can start hidden
    for i = #list, 1, -1 do if E.isHidden(list[i]) then table.remove(list, i) end end
  end
end

-- buildSlots asks this of each icon after showing it (a freehand leftover; a hidden icon is now out of its row)
function hud.hideInPlay() return false end

-- WildCHUD 0.2.17: a solid little square button beside Hide. Click and hold it to drag that bar.
function E.gripButton(owner, mover)
  if owner._grip then return owner._grip end
  local g = CreateFrame("Button", nil, mover)
  g:SetSize(22, 22)
  g:SetFrameLevel((mover:GetFrameLevel() or 1) + 6)
  g.bg = g:CreateTexture(nil, "BACKGROUND"); g.bg:SetAllPoints()
  g.bg:SetColorTexture(0.32, 0.58, 0.95, 0.95)
  g.edge = {}
  for i = 1, 4 do g.edge[i] = g:CreateTexture(nil, "BORDER") end
  g.edge[1]:SetPoint("TOPLEFT"); g.edge[1]:SetPoint("TOPRIGHT"); g.edge[1]:SetHeight(1)
  g.edge[2]:SetPoint("BOTTOMLEFT"); g.edge[2]:SetPoint("BOTTOMRIGHT"); g.edge[2]:SetHeight(1)
  g.edge[3]:SetPoint("TOPLEFT"); g.edge[3]:SetPoint("BOTTOMLEFT"); g.edge[3]:SetWidth(1)
  g.edge[4]:SetPoint("TOPRIGHT"); g.edge[4]:SetPoint("BOTTOMRIGHT"); g.edge[4]:SetWidth(1)
  for i = 1, 4 do g.edge[i]:SetColorTexture(0.95, 0.98, 1, 1) end
  g:SetScript("OnEnter", function(self)
    self.bg:SetColorTexture(0.55, 0.78, 1, 1)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText("Drag to move")
    GameTooltip:Show()
  end)
  g:SetScript("OnLeave", function(self)
    self.bg:SetColorTexture(0.32, 0.58, 0.95, 0.95)
    GameTooltip:Hide()
  end)
  g:SetScript("OnMouseDown", function(_, btn)
    if btn ~= "LeftButton" then return end
    local d = owner:GetScript("OnMouseDown")
    if d then d(owner, "LeftButton") end
  end)
  g:SetScript("OnMouseUp", function()
    local u = owner:GetScript("OnMouseUp")
    if u then u(owner) end
  end)
  owner._grip = g
  return g
end

-- One mover per piece: a blue box over it with its name, Blizzard Edit Mode's look; yellow while held.
-- Press and pull: past a few pixels the piece comes out of its socket and follows the cursor; let go and it stays
-- where it was dropped (lined up with a nearby bar).
local function moverFor(key, label)
  local m = CreateFrame("Frame", nil, hud)
  m:SetFrameLevel(hud:GetFrameLevel() + 40)
  m.fill = m:CreateTexture(nil, "BACKGROUND")
  m.fill:SetAllPoints()
  m.edges = {}
  for i = 1, 4 do m.edges[i] = m:CreateTexture(nil, "BORDER") end
  m.edges[1]:SetPoint("TOPLEFT"); m.edges[1]:SetPoint("TOPRIGHT"); m.edges[1]:SetHeight(1)
  m.edges[2]:SetPoint("BOTTOMLEFT"); m.edges[2]:SetPoint("BOTTOMRIGHT"); m.edges[2]:SetHeight(1)
  m.edges[3]:SetPoint("TOPLEFT"); m.edges[3]:SetPoint("BOTTOMLEFT"); m.edges[3]:SetWidth(1)
  m.edges[4]:SetPoint("TOPRIGHT"); m.edges[4]:SetPoint("BOTTOMRIGHT"); m.edges[4]:SetWidth(1)
  -- the name sits left of the box, where the HUD has open space, so it never covers an icon
  m.name = m:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  m.name:SetPoint("RIGHT", m, "LEFT", -6, 0)
  m.name:SetJustifyH("RIGHT")
  m.name:SetText(T(label))
  function m.paint(held)
    local r, g, b = 0.25, 0.6, 1
    if held then r, g, b = 1, 0.82, 0 end
    m.fill:SetColorTexture(r, g, b, 0.28)
    m.name:SetTextColor(r, g, b)
    for i = 1, 4 do m.edges[i]:SetColorTexture(r, g, b, 1) end
  end
  m.paint(false)
  m:EnableMouse(true)
  m:SetScript("OnMouseDown", function(_, btn) if btn == "LeftButton" then E.grabPiece(key) end end)
  m:SetScript("OnMouseUp", function() E.release() end)
  -- Hide, right of the box; the box itself stays while editing so it can be unticked
  m.hide = CreateFrame("CheckButton", nil, m, "UICheckButtonTemplate")
  m.hide:SetSize(22, 22)
  m.hide:SetPoint("LEFT", m, "RIGHT", 4, 0)
  m.hide.label = m.hide:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  m.hide.label:SetPoint("LEFT", m.hide, "RIGHT", 24, 1)
  LOC.fix(m.hide.label, "Hide")
  E.gripButton(m, m):SetPoint("LEFT", m.hide, "RIGHT", 2, 0)
  m.hide:SetScript("OnClick", function(self) E.hidePiece(key, self:GetChecked()) end)
  if key == "bars" then
    -- 2.4.6: a Show row under Hide, one box per bar, ticked while it shows in this form (his: "make each bar
    -- hideable", then "switch these buttons to say show and be checked"). E.paintHidden shows the ones this
    -- spec has and lines them up.
    m.subs = {}
    m.showLabel = m:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    LOC.fix(m.showLabel, "Show:")
    local boxes = { { "health", "Health" }, { "power", "Power" }, { "combo", "Combo" }, { "mana", "Mana" } }
    if C.wildshape then boxes[#boxes + 1] = { "art", "Art" } end   -- Druid HUD 2.4.6: "make the arts hideable for each form"
    for _, b in ipairs(boxes) do
      local c = CreateFrame("CheckButton", nil, m, "UICheckButtonTemplate")
      c:SetSize(20, 20)
      c.label = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
      c.label:SetPoint("LEFT", c, "RIGHT", 0, 1)
      LOC.fix(c.label, b[2])
      c.key = b[1]
      c:SetScript("OnClick", function(self) E.hidePiece(self.key, not self:GetChecked()) end)
      m.subs[#m.subs + 1] = c
      m["hide" .. b[2]] = c
    end
  end
  m.key = key
  return m
end

-- Press on a piece (its box, or an icon in it without Shift): it pulls out once the cursor has moved 4 px.
function E.grabPiece(piece)
  local x, y = E.cursor()
  E.held = { piece = piece, x = x, y = y }
  local m = E.movers[piece]
  m:SetScript("OnUpdate", function()
    local h = E.held
    if not h then return end
    local cx, cy = E.cursor()
    if not E.drag and math.abs(cx - h.x) + math.abs(cy - h.y) <= 4 then return end
    if not E.drag then E.drag = { piece = piece }; m.paint(true) end
    E.drag.dx, E.drag.dy = cx - h.x, cy - h.y
    hud.applyLayout()
    local r = E.pieceRect(piece, m)
    if r then
      local nx, ny = E.align(r.cx, r.cy, r.r - r.l, r.t - r.b, m, piece)
      local sx, sy = nx - r.cx, ny - r.cy
      if math.abs(sx) > 0.01 or math.abs(sy) > 0.01 then
        E.drag.dx = E.drag.dx + sx
        E.drag.dy = E.drag.dy + sy
        hud.applyLayout()
      end
    end
  end)
end

-- Press on an icon with Shift: it pulls out of its row and follows the cursor.
function E.grabIcon(s)
  local x, y = E.cursor()
  E.held = { icon = s, x = x, y = y, key = hud.iconKey(s.def) }
  s:SetScript("OnUpdate", function(self)
    local h = E.held
    if not h then return end
    local cx, cy = E.cursor()
    if not h.moved and math.abs(cx - h.x) + math.abs(cy - h.y) <= 4 then return end
    if not h.moved then h.moved = true; E.dragIcon = self; E.fit() end
    local bx, by = hud.layoutOff("bars")   -- container units to the frame's own
    self:ClearAllPoints()
    self:SetPoint("CENTER", hud, "TOP", cx - bx, cy - by)
  end)
end

-- Let go: a pulled piece drops into the nearest socket; a pulled icon drops into the row under the cursor, between
-- the icons where it lands (off every row, it goes back where it was); a press that never pulled is a click.
function E.release()
  local h = E.held
  E.held = nil
  if not h then return end
  if h.piece then
    local m = E.movers[h.piece]
    m:SetScript("OnUpdate", nil); m.paint(false)
    if E.drag then
      local ox, oy = hud.layoutOff(h.piece)   -- where it is now, drag included
      E.drag = nil
      E.floatPiece(h.piece, ox, oy)   -- WildCHUD 0.2.17: a dragged piece stays where it is let go
    elseif h.icon then
      E.toggleHide(hud.iconKey(h.icon.def))
    end
    return
  end
  local s = h.icon
  s:SetScript("OnUpdate", nil)
  E.dragIcon = nil
  if not h.moved then E.toggleHide(h.key); return end
  local cx, cy = E.cursor()
  local row = E.rowUnder()
  if row then
    if not E.dropIcon(h.key, row, E.placeIn(row, h.key)) then currentMode = nil; update(); hud.applyLayout() end
  else
    E.removeIcon(s)   -- personal addition: dropped off every row, the icon is removed
  end
end

-- The container's box, container units: the HUD's width and the socketed stack's height, a little margin round it.
function E.box()
  local tops, h = E.tops(E.stack())
  local bottom = -16
  for _, p in ipairs(E.stack()) do bottom = math.min(bottom, tops[p] - h[p]) end
  local half = hud:GetWidth() / 2
  local l, r, top, b = -half - 10, half + 10, 0, bottom - 6
  if hud.sideFrame and hud.sideFrame:IsShown() and type(hud.sideRX) == "number" and type(hud.sideRY) == "number" then
    local sw, sh = hud.sideW or SMALL, hud.sideH or SMALL
    l = math.min(l, hud.sideRX - sw / 2 - 6)
    r = math.max(r, hud.sideRX + sw / 2 + 6)
    top = math.max(top, hud.sideRY + sh / 2 + 6)
    b = math.min(b, hud.sideRY - sh / 2 - 6)
  end
  if hud.wst and hud.wst.list then
    for _, e in ipairs(hud.wst.list) do
      if e.shown and e.frame and e.frame:IsShown() and type(e.rx) == "number" and type(e.ry) == "number" then
        local sw, sh = e.w or 300, e.h or 12
        l = math.min(l, e.rx - sw / 2 - 6)
        r = math.max(r, e.rx + sw / 2 + 6)
        top = math.max(top, e.ry + sh / 2 + 6)
        b = math.min(b, e.ry - sh / 2 - 6)
      end
    end
  end
  if hud.stance and hud.stance.frame and hud.stance.frame:IsShown() and type(hud.stance.rx) == "number" and type(hud.stance.ry) == "number" then
    local sw, sh = hud.stance.w or 36, hud.stance.h or 36
    l = math.min(l, hud.stance.rx - sw / 2 - 6)
    r = math.max(r, hud.stance.rx + sw / 2 + 6)
    top = math.max(top, hud.stance.ry + sh / 2 + 6)
    b = math.min(b, hud.stance.ry - sh / 2 - 6)
  end
  if hud.castBars and hud.castBars.list then
    for _, e in ipairs(hud.castBars.list) do
      if e.shown and e.frame and e.frame:IsShown() and type(e.rx) == "number" and type(e.ry) == "number" then
        local sw, sh = e.w or 220, e.h or 14
        local pad = 22
        l = math.min(l, e.rx - sw / 2 - pad)
        r = math.max(r, e.rx + sw / 2 + pad)
        top = math.max(top, e.ry + sh / 2 + 6)
        b = math.min(b, e.ry - sh / 2 - 6)
      end
    end
  end
  return l, r, top, b
end
function E.inContainer(x, y)
  local l, r, t, b = E.box()
  return x >= l and x <= r and y <= t and y >= b
end

-- the row whose box the cursor is over, or nil (an empty row keeps a box, see E.fit)
function E.rowUnder()
  local x, cy = GetCursorPosition()
  for _, row in ipairs({ "top", "util", "bottom" }) do
    local m = E.movers[row]
    if m and m:IsShown() then
      local s = m:GetEffectiveScale()
      local l, r, b, t = m:GetLeft(), m:GetRight(), m:GetBottom(), m:GetTop()
      if l and x / s >= l and x / s <= r and cy / s >= b and cy / s <= t then return row end
    end
  end
end

-- where in a row the dropped icon goes: after every other icon whose middle is left of the cursor
function E.placeIn(row, key)
  local x = GetCursorPosition()
  local list, n = E.rowFrames(row), #E.rowList(row)
  local i = 1
  for k = 1, n do
    local s = list[k]
    if s.def and hud.iconKey(s.def) ~= key and not hud.iconFloat(s.def) then
      local cx = s:GetCenter()
      if cx and cx * s:GetEffectiveScale() < x then i = i + 1 end
    end
  end
  return i
end

-- The container: green, under the bars' boxes, over the whole stack. Drag it to move the HUD. Works locked or not;
-- the lock is for play.
function E.grip()
  if E.allGrip then return E.allGrip end
  local g = CreateFrame("Frame", nil, hud)
  g:SetFrameLevel(hud:GetFrameLevel() + 38)
  g.fill = g:CreateTexture(nil, "BACKGROUND"); g.fill:SetAllPoints()
  g.text = g:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  LOC.fix(g.text, "Move all")
  function g.paint(held)
    if held then g.fill:SetColorTexture(1, 0.82, 0, 0.22) else g.fill:SetColorTexture(0.2, 0.75, 0.3, 0.22) end
  end
  g.paint(false)
  -- The container drags itself rather than through StartMoving: each frame it moves the HUD's spot and lays the
  -- HUD out again, so unsocketed parts (which belong to the screen) stay put, the bars among them, though the
  -- frame is theirs. Let go: the spot snaps to the grid (or to whole pixels with Snap off).
  g:EnableMouse(true)
  g:SetScript("OnMouseDown", function(self, btn)
    if btn ~= "LeftButton" then return end
    local x, y = GetCursorPosition()
    local px, py = hud.spot()
    self.from = { x, y, px, py }
    self.paint(true)
    self:SetScript("OnUpdate", function()
      local cx, cy = GetCursorPosition()
      local s, f = hud:GetEffectiveScale(), self.from
      E.setSpot(f[3] + (cx - f[1]) / s, f[4] + (cy - f[2]) / s)
      hud.applyLayout()
    end)
  end)
  g:SetScript("OnMouseUp", function(self)
    if not self.from then return end
    self:SetScript("OnUpdate", nil)
    self.from = nil
    self.paint(false)
    local px, py = hud.spot()
    E.setSpot(E.gridSnap(px), E.gridSnap(py))
    hud.applyLayout(); E.drawGrid()
  end)
  E.allGrip = g
  return g
end

-- Draws edit mode over the HUD: the container, a box per bar or row, the icons ready to be pulled.
function E.fit()
  if not E.on then return end
  local M = E.movers
  -- 2.4.6: round the bars that show (any can be hidden); all hidden, the box keeps the power bar's place
  local shown = {}
  for _, b in ipairs({ hpBar, bar, comboBar, manaBar, hud.energyBar }) do if b:IsShown() then shown[#shown + 1] = b end end
  local first, low = shown[1] or bar, shown[#shown] or bar
  M.bars:ClearAllPoints()
  M.bars:SetPoint("TOPLEFT", first, "TOPLEFT", -4, 4); M.bars:SetPoint("BOTTOMRIGHT", low, "BOTTOMRIGHT", 4, -4)
  M.bars:Show()
  -- A row's box covers its socketed icons, never the one being pulled (his catch, 2026-10-10: anchored to it, the
  -- box stretched after the cursor, so every drop landed back in the row). Empty, the row keeps a box of its own, one
  -- icon wide, where its icons would be, so icons can be dropped back in (his: "bar has no identity of its own").
  local function row(m, list, n, piece)
    m:ClearAllPoints()
    local first, last
    for i = 1, n do
      local s = list[i]
      if s ~= E.dragIcon and not hud.iconFloat(s.def) then first = first or s; last = s end
    end
    if first then
      m:SetPoint("TOPLEFT", first, "TOPLEFT", -6, 6); m:SetPoint("BOTTOMRIGHT", last, "BOTTOMRIGHT", 6, -16)
    else
      local ox, oy = hud.layoutRel(piece)
      local sz = list.rowSize or ICON
      m:SetPoint("TOPLEFT", hud, "TOP", ox - sz / 2 - 6, (list.rowY or -58) + oy + 6)
      m:SetSize(sz + 12, sz + 22)
    end
    m:Show()
  end
  row(M.top, slots, #activeSlots, "top")
  if M.util then row(M.util, utilSlots, #activeUtil, "util") end   -- WildCHUD 0.1.0 (Druid): NO_UTIL builds no util box
  row(M.bottom, rowSlots, #activeRow, "bottom")
  M.warn:ClearAllPoints()
  local ww = math.floor(warnText:GetStringWidth() or 0)
  M.warn:SetPoint("BOTTOM", warnText, "BOTTOM", 0, -3)
  if ww > 1 then M.warn:SetSize(math.max(40, ww + 12), 20) else M.warn:SetSize(170, 20) end
  M.warn:Show()
  if not E.gridFrame or not E.gridFrame:IsShown() then E.drawGrid() end
  -- the container is the HUD's own spot, so it stays put when the bars (which carry the frame) change sockets
  local g = E.grip()
  local bx, by = hud.layoutOff("bars")
  local l, r, top, bottom = E.box()
  local half = hud:GetWidth() / 2
  g:ClearAllPoints()
  g:SetPoint("TOPLEFT", hud, "TOP", l - bx, top - by)
  g:SetPoint("BOTTOMRIGHT", hud, "TOP", r - bx, bottom - by)
  g.text:ClearAllPoints()
  g.text:SetPoint("BOTTOMRIGHT", g, "TOPRIGHT", 0, 2); g.text:SetTextColor(0.3, 0.9, 0.4)
  g:Show()
  for _, list in ipairs({ slots, rowSlots, utilSlots }) do
    for _, s in ipairs(list) do
      E.hookIcon(s)
      s.baseLevel = s.baseLevel or s:GetFrameLevel()
      s:SetFrameLevel(hud:GetFrameLevel() + 45)   -- above the boxes, so a click or Shift + drag reaches the icon
      s:EnableMouse(true)
      if s.clicks then for _, c in pairs(s.clicks) do hud.parkClick(c) end end   -- personal addition: no click-to-cast while editing
    end
  end
  if E.tool then
    E.tool.hint:SetText(T("Drag green: the HUD. Drag blue: a bar or the proc bar. Shift + drag: an icon. Drop outside to remove; click hides. Drop a spell or macro on a row to add it."))
    E.tool.hint:SetWidth(560)
  end
  -- Personal addition: a drop area over the HUD. It takes the mouse only while a spell or
  -- item is on the cursor, so a drop from the spellbook can add or move an icon.
  local d = E.drop()
  local bx, by = hud.layoutOff("bars")
  local l, r, top, bottom = E.box()
  d:ClearAllPoints()
  d:SetPoint("TOPLEFT", hud, "TOP", l - bx - 40, top - by + 20)
  d:SetPoint("BOTTOMRIGHT", hud, "TOP", r - bx + 40, bottom - by - 40)
  d:Show()
  if hud.sideEditFit then hud.sideEditFit() end
end

---------------------------------------------------------------------------------------------
-- Hidden icons, per form. In play a hidden icon drops out of its row and the row closes up.
-- While editing it stays, greyed, so a click brings it back.
---------------------------------------------------------------------------------------------
function E.isHidden(def)
  if not def then return false end
  local H = E.mine("hidden")
  local v = H and H[hud.iconKey(def)]
  if v == nil then return def.off or false end   -- 0.3.8: off = starts hidden; its saved false means shown
  return v
end
-- 0.3.8: whether the icon of this name starts hidden in the form being edited
function E.offByDefault(name)
  local mode = MODES[hud.layoutForm()]
  if not mode then return false end
  for _, list in ipairs({ mode.slots, mode.util or {}, mode.long or {} }) do
    for _, d in ipairs(list) do if hud.iconKey(d) == name then return d.off or false end end
  end
  for _, e in ipairs(hud.added(hud.layoutForm())) do   -- 0.3.17: an added icon keeps its start
    if hud.iconKey(e.def) == name then return e.def.off or false end
  end
  return false
end

-- Greyed while hidden: the Test's drawing, then dimmed. (hud.showTest is looked up per call.)
E.showTest = hud.showTest
hud.showTest = function(s, def, i)
  local r = E.showTest(s, def, i)
  if E.on and (E.isHidden(def) or E.pieceHidden(s.row)) then
    s.icon:SetDesaturated(true); s:SetAlpha(0.35); s.cd:Clear(); glow(s)
  end
  return r
end

for _, s in ipairs(slots) do s.row = "top" end
for _, s in ipairs(rowSlots) do s.row = "bottom" end
for _, s in ipairs(utilSlots) do s.row = "util" end

function E.toggleHide(name)
  local H = E.mine("hidden", true)
  local off = E.offByDefault(name)
  local now = H[name]
  if now == nil then now = off end
  if (not now) == off then H[name] = nil else H[name] = not now end   -- back to its default: nothing saved
  E.tidy("hidden")
  currentMode = nil; update(); E.fit()
end

-- Each box shows whether its piece is hidden, its Hide box ticked to match.
function E.paintHidden()
  for _, p in ipairs(E.PIECES) do
    local m = E.movers and E.movers[p[1]]
    if m then
      local h = E.pieceHidden(p[1])
      m.hide:SetChecked(h)
      m.name:SetText(h and T("%s (hidden)"):format(T(p[2])) or T(p[2]))
    end
  end
  local bm = E.movers and E.movers.bars
  if bm and bm.subs then
    local f = hud.layoutForm()
    local mode = MODES[f]
    -- which this spec has (a warrior: health and rage); combo and mana stay for a mode that asks for them
    local has = { health = true, power = true, combo = mode and mode.combo, mana = mode and mode.manaUnder,
                  art = C.wildshape and db.theme == "wildshape" }   -- Druid HUD: the Wildshape art hides per form too
    -- the power bar by its name (Druid HUD, his: "cat should have energy. bear has rage"); the key stays "power"
    bm.hidePower.label:SetText(T(mode and mode.power or C.POWER or "Mana"))
    bm.showLabel:ClearAllPoints()
    bm.showLabel:SetPoint("TOPLEFT", bm.hide, "BOTTOMLEFT", 4, -2)
    local prev
    for _, c in ipairs(bm.subs) do
      local on = has[c.key] and true or false
      c:SetShown(on)
      if on then
        c:ClearAllPoints()
        if prev then c:SetPoint("LEFT", prev.label, "RIGHT", 6, -1) else c:SetPoint("LEFT", bm.showLabel, "RIGHT", 2, -1) end
        c:SetChecked(not E.pieceHidden(c.key))
        prev = c
      end
    end
  end
end

-- Faint grid lines while editing with Snap on, every other GRID step (the steps between are still snapped to),
-- centred on the screen; the two centre lines a little brighter. WildCHUD 0.2.21: the grid is back.
function E.drawGrid()
  if not E.on or not db then
    if E.gridFrame then E.gridFrame:Hide() end
    return
  end
  local g = E.gridFrame
  if not g then
    g = CreateFrame("Frame", "WildCHUDEditGrid", UIParent)
    g:SetFrameStrata("LOW")
    g:SetFrameLevel(0)
    g:EnableMouse(false)
    g.lines = {}
    E.gridFrame = g
  end
  g:ClearAllPoints()
  g:SetAllPoints(UIParent)
  g:Show()
  local W = UIParent:GetWidth() or 1920
  local H = UIParent:GetHeight() or 1080
  local hs = hud:GetEffectiveScale() or 1
  local us = UIParent:GetEffectiveScale() or 1
  local hx, hy = hud:GetCenter()
  if not hx or not hy then return end
  local hudH = hud:GetHeight() or 182
  local ox = (hx * hs) / us
  local oy = (hy * hs + hudH * hs / 2) / us
  local k = hs / us
  local step = E.GRID or 8
  local cx = ox
  local cy = oy - hudH / 2 * k
  local texs, n = g.lines, 0
  local function line(x1, y1, x2, y2, r, gg, b, a)
    n = n + 1
    local t = texs[n]
    if not t then t = g:CreateTexture(nil, "BACKGROUND"); texs[n] = t end
    t:ClearAllPoints()
    t:SetColorTexture(r, gg, b, a)
    t:SetPoint("BOTTOMLEFT", g, "BOTTOMLEFT", x1, y1)
    if x1 == x2 then t:SetSize(1, y2 - y1) else t:SetSize(x2 - x1, 1) end
    t:Show()
  end
  local xmin, xmax = (0 - cx) / k, (W - cx) / k
  local kmin = math.floor(xmin / step) - 1
  local kmax = math.ceil(xmax / step) + 1
  for i = kmin, kmax do
    local px = math.floor(cx + i * step * k + 0.5)
    if i == 0 then line(px, 0, px, H, 0.75, 0.9, 1, 0.62)
    elseif i % 8 == 0 then line(px, 0, px, H, 0.75, 0.9, 1, 0.28)
    else line(px, 0, px, H, 0.75, 0.9, 1, 0.16) end
  end
  local ymin, ymax = (0 - cy) / k, (H - cy) / k
  local jmin = math.floor(ymin / step) - 1
  local jmax = math.ceil(ymax / step) + 1
  for i = jmin, jmax do
    local py = math.floor(cy + i * step * k + 0.5)
    if i == 0 then line(0, py, W, py, 0.75, 0.9, 1, 0.62)
    elseif i % 8 == 0 then line(0, py, W, py, 0.75, 0.9, 1, 0.28)
    else line(0, py, W, py, 0.75, 0.9, 1, 0.16) end
  end
  for i = n + 1, #texs do texs[i]:Hide() end
end

-- Right-click or drag off every row while editing: take it off the bars for good. A custom tracked
-- icon leaves the tracked list; a racial or an icon added from another spec is unticked; the spec's own
-- is removed for this form (Reset brings it back).
function E.removeIcon(s)
  local def = s and s.def
  if not def or not E.on then return end
  local f, key = hud.layoutForm(), hud.iconKey(def)
  local S = E.mine("sockets")
  if S then
    if S.float and S.float[key] then
      S.float[key] = nil
      if not next(S.float) then S.float = nil end
    end
    for _, rk in ipairs({ "top", "util", "bottom" }) do
      local list = S[rk]
      if list then
        for i = #list, 1, -1 do if list[i] == key then table.remove(list, i) end end
        if #list == 0 then S[rk] = nil end
      end
    end
    E.tidy("sockets")
  end
  local H = E.mine("hidden")
  if H and H[key] ~= nil then H[key] = nil; E.tidy("hidden") end
  if def.custom then
    hud.removeCustom(f, def.name)
    if E.addFrame and E.addFrame:IsShown() then E.paintAdd() end
    return
  end
  local e = E.catalogue().byKey[hud.addKey(def)]
  if e and (e.home == "racial" or not E.catalogue().native[f][e.key]) and E.isAdded(e.key) then
    E.setAdded(e.key, false)
  else
    local R = E.mine("removed", true)
    R[key] = true
    currentMode = nil; update(); hud.applyLayout()
    if E.on then E.fit() end
  end
end

-- Icons while editing: Shift + press pulls the icon; a plain press is its row's (pull the row, or click to hide),
-- except an unsocketed icon's, which is the icon's own.
function E.hookIcon(s)
  if s.editHooked then return end
  s.editHooked = true
  s:SetScript("OnMouseDown", function(self, btn)
    if not E.on or not self.def then return end
    if btn == "RightButton" then E.removeIcon(self); return end
    if btn ~= "LeftButton" then return end
    -- an unsocketed icon is its own (his catch: dragged again, it "moves the bar container not the icon")
    if IsShiftKeyDown() or hud.iconFloat(self.def) then E.grabIcon(self)
    else
      E.grabPiece(self.row)
      E.held.icon = self   -- a press that never pulls is a click on this icon
    end
  end)
  s:SetScript("OnMouseUp", function() if E.on then E.release() end end)
end

-- Back to the default, this form only: stock sockets, stock rows, nothing hidden, and no container spot of its own,
-- so it sits where Lock has the HUD (the middle, unless Lock moved it). Reset undoes Edit completely, so once every
-- form is back Lock is usable again (his catch, 2026-10-10: moved the container, hit Reset, and Lock still greyed).
-- The other forms keep theirs (his catch, 2026-10-10: the container "hearing outside calls").
function E.reset()
  for _, k in ipairs({ "sockets", "pieceHidden", "hidden", "added", "removed" }) do
    if db[k] then db[k][hud.layoutForm()] = nil; E.tidy(k) end
  end
  currentMode = nil; update(); hud.applyLayout()
  if E.addFrame and E.addFrame:IsShown() then E.paintAdd() end
end

-- The bar at the top of the screen: the form being edited, its Show box, snap, copy, reset, done; the look below.
-- 0.2.34: hover tooltips for every setting, edit mode's controls included.
E.tip = function(frame, tip, title)
  if not frame or not tip then return end
  if frame.SetMotionScriptsWhileDisabled then frame:SetMotionScriptsWhileDisabled(true) end
  frame:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    if title and title ~= "" then
      GameTooltip:AddLine(T(title), 1, 1, 1)
      GameTooltip:AddLine(T(tip), 0.9, 0.9, 0.9, 1, true)
    else
      GameTooltip:SetText(T(tip), 1, 1, 1, 1, true)
    end
    GameTooltip:Show()
  end)
  frame:SetScript("OnLeave", function() GameTooltip:Hide() end)
end
E.TIPS = {
  scale = "Size of the whole HUD.",
  ["gap top"] = "Space between the icons in the top row.",
  ["gap bottom"] = "Space between the icons in the bottom row.",
  ["gap util"] = "Space between the icons in the utility row.",
  vertical = "Vertical spacing between the HUD rows: 0% is tight, 100% is the stock spacing.",
  ["Show"] = "Show the HUD in the form or spec you are editing.",
  ["Snap"] = "Snap bars and icons to the grid while you drag them.",
  ["Nametags"] = "Show a text label under each icon. Off hides every label.",
  ["Size"] = "Text size of the icon labels, from 7 to 10 pixels.",
  ["Caster art"] = "Art shown around the HUD out of form. Auto uses your race's art.",
  ["Copy to all"] = "Copy the layout of the form or spec you are editing to every other form or spec.",
  ["Reset"] = "Reset the layout of the form or spec you are editing.",
  ["Done"] = "Close edit mode and return to the menu.",
  ["Add"] = "Open the list of icons from other forms or specs that you can add.",
  ["Proc bar"] = "Switch the proc and debuff bar between horizontal and vertical.",
  ["Form"] = "Click to edit the HUD layout for this form or spec.",
  ["Track a spell"] = "Type a spell name or spell ID, pick its kind, then click Add.",
  ["Kind"] = "Pick the kind of tracker for the new icon: cooldown, buff or debuff.",
  ["Add icon"] = "Add this spell to the bar as your own tracked icon.",
}
function E.bar()
  if E.tool then return E.tool end
  local function etip(frame, key, title)
    E.tip(frame, type(key) == "string" and E.TIPS[key] or key, title or (type(key) == "string" and key or nil))
  end
  local t = CreateFrame("Frame", "WildCHUDEditBar", UIParent, "BasicFrameTemplateWithInset")
  t:SetSize(C.EDIT_WIDTH or 530, 314 + hud.EDIT_DY)   -- 2026-11-26: +52, the row spacings' second line; WildCHUD 0.1.0: + the druid's Caster art row (34); 2.4.0: +60 wide for the Show box; +152 tall for the Look section; 2.4.1: form row in, level row out; 0.1.0: -34, no Caster art row; 0.3.17: +28, Add from other specs; Hunter HUD 0.1.0: a class file's EDIT_WIDTH, 600 for "Show in Beast Mastery" (his: "beast mastery and marksmanship cause the done button to run off")
  t:SetPoint("TOP", UIParent, "TOP", 0, -90)
  t:SetFrameStrata("DIALOG")
  t.title = t:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  t.title:SetPoint("TOP", 0, -5)
  LOC.fix(t.title, "WildCHUD - Edit mode")
  -- 2.4.1, his: Done and the X return to the menu ("when i close edit it does not return to the dhud menu"); combat
  -- just closes it (E.watch)
  function E.toMenu()
    E.stop()
    if not (menu and menu:IsShown()) then SlashCmdList.WILDCHUD("") end
  end
  if type(t.CloseButton) == "table" then t.CloseButton:SetScript("OnClick", function() E.toMenu() end) end
  local function box(label, anchor, x, y, onClick)
    local c = CreateFrame("CheckButton", nil, t, "UICheckButtonTemplate")
    c:SetSize(24, 24)
    c:SetPoint("LEFT", anchor, "RIGHT", x, y)
    c.label = c:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    c.label:SetPoint("LEFT", c, "RIGHT", 2, 0)
    LOC.fix(c.label, label)
    c:SetScript("OnClick", function(self) onClick(self:GetChecked()) end)
    if E.TIPS[label] then etip(c, label); etip(c.label, label) end
    return c
  end
  -- 2.4.0, his: "the show in form check boxes could be moved to edit on their respective drop downs, just a
  -- show option". Ticked: this form shows the HUD (the menu's old "Show in" boxes, one form at a time).
  -- 2.4.1, his: "1 click edits are very user friendly, a dropdown is two" - the Editing dropdown became one box
  -- per form; a click loads that form's HUD to edit, and only the form being edited is ticked.
  local function rowStart(y)
    local a = CreateFrame("Frame", nil, t)
    a:SetSize(1, 24); a:SetPoint("TOPLEFT", 10, y)
    return a
  end
  t.forms = {}
  local prev, gap = rowStart(-36), 0
  for _, f in ipairs(E.FORMS) do
    local c = box(f[2], prev, gap, 0, function() E.show(f[1]) end)
    etip(c, "Form", f[2]); etip(c.label, "Form", f[2])
    t.forms[f[1]] = c
    prev, gap = c.label, 16
  end
  t.shown = box("Show", rowStart(-64), 0, 0, function(v)
    db.formShown = db.formShown or {}
    db.formShown[E.form] = v and true or false
    currentMode = nil; update()
  end)
  t.snap = box("Snap", t.shown.label, 12, 0, function(v) db.editSnap = v and nil or false; db.snapVer = 2; E.drawGrid() end)
  t.reset = CreateFrame("Button", nil, t, "UIPanelButtonTemplate")
  -- 2.4.0: moved here from the menu's Layout tab (a layout tool belongs with the layout editor).
  t.copyAll = CreateFrame("Button", nil, t, "UIPanelButtonTemplate")
  t.copyAll:SetSize(130, 22); t.copyAll:SetPoint("LEFT", t.snap.label, "RIGHT", 14, 0); LOC.fix(t.copyAll, C.forms and "Copy to all forms" or "Copy to all specs")
  t.copyAll:SetScript("OnClick", function() E.copyAll() end)
  etip(t.copyAll, "Copy to all")
  t.reset:SetSize(70, 22); t.reset:SetPoint("LEFT", t.copyAll, "RIGHT", 6, 0); LOC.fix(t.reset, "Reset")
  t.reset:SetScript("OnClick", function() E.reset() end)
  etip(t.reset, "Reset")
  t.done = CreateFrame("Button", nil, t, "UIPanelButtonTemplate")
  t.done:SetSize(70, 22); t.done:SetPoint("LEFT", t.reset, "RIGHT", 6, 0); LOC.fix(t.done, "Done")
  etip(t.done, "Done")
  -- 2.4.1, his: "when you hit done on edit, it returns you to the dhud menu"
  t.done:SetScript("OnClick", function() E.toMenu() end)
  -- 0.3.17 (Druid HUD 2.4.7): the list of other specs' icons, for the spec being edited (E.paintAdd)
  t.add = CreateFrame("Button", nil, t, "UIPanelButtonTemplate")
  t.add:SetSize(170, 22); t.add:SetPoint("TOPLEFT", 14, -92); LOC.fix(t.add, C.forms and "Add from other forms" or "Add from other specs")
  etip(t.add, "Add")
  t.add:SetScript("OnClick", function() E.toggleAdd() end)
  -- Personal addition: turn the proc and passive-debuff bar horizontal or vertical.
  t.sideDir = CreateFrame("Button", nil, t, "UIPanelButtonTemplate")
  t.sideDir:SetSize(170, 22); t.sideDir:SetPoint("TOPLEFT", 190, -92)
  etip(t.sideDir, "Proc bar")
  t.sideDir:SetScript("OnClick", function()
    db.sideDir = hud.sideDirNow() == "horizontal" and "vertical" or "horizontal"
    if E.refreshSideDir then E.refreshSideDir() end
    update()
  end)
  E.refreshSideDir = function()
    if E.tool and E.tool.sideDir then
      LOC.fix(E.tool.sideDir, hud.sideDirNow() == "vertical" and "Proc bar: vertical" or "Proc bar: horizontal")
    end
  end
  E.refreshSideDir()

  -- 2.4.0, his: "couldnt we just put layout in general and look in edit". The menu's Look tab, here: every
  -- tracker is lit while editing, so a look change shows on a full HUD. It applies to all forms, not the one
  -- being edited, hence the heading.
  local hd = t:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  hd:SetPoint("TOPLEFT", 16, -126); LOC.fix(hd, C.forms and "Look (all forms)" or "Look (all specs)")
  local dy = hud.EDIT_DY
  if C.wildshape then
    -- WildCHUD 0.1.0 (Druid HUD 2.4.1): Caster art, the Wildshape trim out of form (the race's, or a form's)
    local function dd(text, x, w, list, get, set)
      local lb = t:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
      lb:SetPoint("TOPLEFT", x, -154); LOC.fix(lb, text)
      local d = CreateFrame("DropdownButton", nil, t, "WowStyle1DropdownTemplate")
      d:SetWidth(w)
      d:SetPoint("LEFT", lb, "RIGHT", 8, 0)
      d:SetupMenu(function(_, root)
        for _, c in ipairs(list) do
          root:CreateRadio(T(c[2]), function(v) return get() == v end, function(v) set(v); refreshMenu() end, c[1])
        end
      end)
      d.label = lb
      etip(d, "Caster art"); etip(lb, "Caster art")
      return d
    end
    t.casterArt = dd("Caster art", 16, 150, { { "auto", "Auto (race)" }, { "nightelf", "Night Elf" }, { "tauren", "Tauren" },
      { "skyborne", "Skyborne" }, { "balance", "Balance" }, { "resto", "Resto" } },
      function() return db.casterArt or "auto" end, function(v) db.casterArt = v; hud.wsKey = false; update() end)
  end
  local function sl(x, lo, hi, step, cmd, fmt, cap, line)
    local ly = (line or 0) * 52   -- 2026-11-26: a second line of sliders, the row spacings
    local c = t:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    c:SetPoint("TOPLEFT", x, -154 - dy - ly)
    local s = CreateFrame("Slider", nil, t, "UISliderTemplateWithLabels")
    s:SetPoint("TOPLEFT", x + 2, -172 - dy - ly)
    s:SetSize(230, 16)
    s:SetMinMaxValues(lo, hi)
    s:SetValueStep(step)
    if s.SetObeyStepOnDrag then s:SetObeyStepOnDrag(true) end
    if type(s.Text) == "table" then s.Text:SetText("") end
    if type(s.Low) == "table" then s.Low:SetText(fmt:format(lo)) end
    if type(s.High) == "table" then s.High:SetText(fmt:format(hi)) end
    s.cap, s.capFmt = c, cap
    local capKey = type(cap) == "string" and (cap:match("^([^:]+)") or cap) or nil
    etip(c, cmd, capKey); etip(s, cmd, capKey)
    s:SetScript("OnValueChanged", function(_, value, userInput)
      if not userInput then return end
      quietly(cmd .. " " .. math.floor(value / step + 0.5) * step)
    end)
    return s
  end
  t.scale = sl(16, 0.5, 2.5, 0.05, "scale", "%.2f", "Scale: %.2f")
  -- 2026-11-26 [B]: one slider per icon row (his pick), in the rows' order down the HUD, where Icon spacing was
  t.gapTop = sl(280, -10, 16, 1, "gap top", "%d", "Top row spacing: %d")
  if C.NO_UTIL then
    t.gapBottom = sl(16, -10, 16, 1, "gap bottom", "%d", "Bottom row spacing: %d", 1)
  else
    t.gapUtil = sl(16, -10, 16, 1, "gap util", "%d", "Utility row spacing: %d", 1)
    t.gapBottom = sl(280, -10, 16, 1, "gap bottom", "%d", "Bottom row spacing: %d", 1)
  end
  -- 2026-11-30 [B]: vertical spacing, the right column after the row spacings (the druid: beside Bottom row spacing;
  -- a class with a utility row: beside Nametags). No taller bar: on his 768-tall screen a third line ran the bar over
  -- the HUD's top. 100% is today's layout, 0% the tightest; the caption carries the number, so no end labels (the
  -- hint line sits under them).
  t.squeeze = sl(280, 0, 100, 5, "vertical", "%d%%", "Vertical spacing: %d%%", C.NO_UTIL and 1 or 2)
  if type(t.squeeze.Low) == "table" then t.squeeze.Low:SetText("") end
  if type(t.squeeze.High) == "table" then t.squeeze.High:SetText("") end
  t.nametags = CreateFrame("CheckButton", nil, t, "UICheckButtonTemplate")
  t.nametags:SetSize(24, 24)
  t.nametags:SetPoint("TOPLEFT", 12, -258 - dy)
  t.nametags.label = t.nametags:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  t.nametags.label:SetPoint("LEFT", t.nametags, "RIGHT", 2, 0)
  LOC.fix(t.nametags.label, "Nametags")
  etip(t.nametags, "Nametags"); etip(t.nametags.label, "Nametags")
  t.nametags:SetScript("OnClick", function(self) quietly("nametags " .. (self:GetChecked() and "on" or "off")) end)
  -- 2.4.0, his: "a font dropdown with 7-10 px variable put it on the same row as the nametags check. it and
  -- "nametags" become gray when nametags is unchecked".
  t.nameSizeLabel = t:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  t.nameSizeLabel:SetPoint("LEFT", t.nametags.label, "RIGHT", 24, 0); LOC.fix(t.nameSizeLabel, "Size")
  etip(t.nameSizeLabel, "Size")
  t.nameSize = CreateFrame("DropdownButton", nil, t, "WowStyle1DropdownTemplate")
  t.nameSize:SetWidth(80)
  t.nameSize:SetPoint("LEFT", t.nameSizeLabel, "RIGHT", 8, 0)
  etip(t.nameSize, "Size")
  t.nameSize:SetupMenu(function(_, root)
    for px = 7, 10 do
      root:CreateRadio(px .. " px", function(v) return hud.nameSize() == v end, function(v) quietly("namesize " .. v) end, px)
    end
  end)

  t.hint = t:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  t.hint:SetPoint("BOTTOM", 0, 12)
  E.tool = t
  return t
end

-- Edit a form: update() treats it as the current form and keeps the Test lighting on.
function E.show(form)
  E.form = form
  currentMode = nil; update()
  local t = E.bar()
  E.fit()
  for k, c in pairs(t.forms) do c:SetChecked(k == form) end
  -- 0.1.0, his: "the done button is getting pushed off the screen slightly due to the check box "show in
  -- assassination" (longest spec name we've seen yet)". The bar is as wide as its button row with the longest
  -- spec's Show box (measured, the same in every spec, so it never jumps), and never under its stock 530 (WildCHUD:
  -- or the class file's EDIT_WIDTH, Hunter HUD's 600, set before this was measured).
  local widest = 0
  for _, f in ipairs(E.FORMS) do
    t.shown.label:SetText("Show in " .. f[2])
    local w = plain(t.shown.label:GetStringWidth())
    if w and w > widest then widest = w end
  end
  local snapW = plain(t.snap.label:GetStringWidth()) or 30
  t:SetWidth(math.max(C.EDIT_WIDTH or 530, math.ceil(10 + 26 + widest + 12 + 26 + snapW + 14 + 130 + 6 + 70 + 6 + 70 + 16)))
  for _, f in ipairs(E.FORMS) do if f[1] == form then t.shown.label:SetText(T("Show in %s"):format(T(f[2]))) end end
  t.shown:SetChecked(not (db.formShown and db.formShown[form] == false))
  t.snap:SetChecked(db.editSnap ~= false)
  E.refreshLook()
  E.drawGrid()
  E.paintHidden()
  if E.addFrame and E.addFrame:IsShown() then E.paintAdd() end
end

-- The edit bar's Look section follows the saved settings (also after a command or Reset all).
function E.refreshLook()
  local t = E.tool
  if not t then return end
  if E.refreshSideDir then E.refreshSideDir() end
  if t.casterArt then   -- WildCHUD 0.1.0 (Druid HUD): Caster art, live in the Wildshape theme only
    if t.casterArt.GenerateMenu then t.casterArt:GenerateMenu() end
    local ws = db.theme == "wildshape"
    t.casterArt:SetEnabled(ws)
    t.casterArt.label:SetFontObject(ws and "GameFontHighlight" or "GameFontDisable")
  end
  for _, s in ipairs({ { t.scale, db.scale }, { t.gapTop, hud.rowGap("top") }, { t.gapUtil, hud.rowGap("util") },
      { t.gapBottom, hud.rowGap("bottom") }, { t.squeeze, math.floor(hud.squeezeK() * 100 + 0.5) } }) do
    if s[1] then   -- no utility row on the druid
      s[1]:SetValue(s[2])
      s[1].cap:SetText(T(s[1].capFmt):format(s[2]))
    end
  end
  -- 2026-12-01: while Compact (the menu) is on, its spacing and no names stand; these wait, greyed and unchanged
  local cp = hud.compactOn()
  if cp then t.squeeze.cap:SetText(T("Vertical spacing: Compact")) end
  t.squeeze.cap:SetFontObject(cp and "GameFontDisable" or "GameFontHighlight")
  if cp then t.squeeze:Disable() else t.squeeze:Enable() end
  -- 2026-12-06: and each row's spacing, held at the theme's (the slider shows it, greyed)
  for _, sl in pairs({ top = t.gapTop, util = t.gapUtil, bottom = t.gapBottom }) do   -- (no utility row on the druid)
    sl.cap:SetFontObject(cp and "GameFontDisable" or "GameFontHighlight")
    if cp then sl:Disable() else sl:Enable() end
  end
  local on = db.nametags ~= false
  t.nametags:SetChecked(on and not cp)
  t.nametags:SetEnabled(not cp)
  if t.nameSize.GenerateMenu then t.nameSize:GenerateMenu() end
  t.nameSize:SetEnabled(on and not cp)
  t.nametags.label:SetFontObject((on and not cp) and "GameFontHighlight" or "GameFontDisable")
  t.nameSizeLabel:SetFontObject((on and not cp) and "GameFontHighlight" or "GameFontDisable")
end

-- Copy the edited form's layout to every form (was the menu's "Copy this form's layout to all").
function E.copyAll()
  local f = E.form or hud.modeKey or C.LEVELING
  local function copy(v)
    if type(v) ~= "table" then return v end
    local c = {}
    for k, x in pairs(v) do c[k] = copy(x) end
    return c
  end
  for _, k in ipairs({ "sockets", "pieceHidden", "hidden", "added", "removed" }) do
    local mine = db[k] and db[k][f]
    db[k] = nil
    if mine then
      db[k] = {}
      for _, g in ipairs(E.FORMS) do db[k][g[1]] = copy(mine) end
    end
  end
  currentMode = nil; update()
  if E.on then E.show(f) end
end

-- 0.3.17 (Druid HUD 2.4.7): the other specs' icons, in a box beside the edit bar ("Add from other specs"). One click
-- ticks an icon and the spec being edited shows it; untick and it goes. Grouped under the spec each comes from, in two
-- columns. A spell this character hasn't learned is greyed: ticked, it shows once learned, as the spec's own icons do.
E.ADD_NAMES = C.ADD_NAMES or {}   -- the class's file: the buff's name, not its talent's
function E.addLearned(d)
  if d.kind == "item" or next(known) == nil then return true end
  if d.kind == "stacks" then
    return (hud.talents and (hud.talents[d.name] or 0) > 0) or hud.stackSeen(d.name)
  end
  if d.kind == "castproc" then return (hud.talents and (hud.talents[d.name] or 0) > 0) or false end
  if d.needTalent then return (hud.talents and (hud.talents[d.needTalent] or 0) > 0) or false end   -- Mage HUD 0.1.0
  if d.ccIcon then return hud.ccKnown() end   -- Shaman HUD 0.1.3 (Druid HUD 2.4.7's rule)
  if known[hud.addKey(d)] or known[d.name] then return true end
  for _, a in ipairs(d.alt or {}) do if known[a] then return true end end
  return false
end
function E.addPanel()
  local p = E.addFrame
  if p then return p end
  local t = E.bar()
  p = CreateFrame("Frame", "WildCHUDAddIcons", t, "BasicFrameTemplateWithInset")
  p:SetPoint("TOPLEFT", t, "TOPRIGHT", 4, 0)
  p:SetClampedToScreen(true)
  p.title = p:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  p.title:SetPoint("TOP", 0, -5)
  if type(p.CloseButton) == "table" then p.CloseButton:SetScript("OnClick", function() p:Hide() end) end
  p.note = p:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  p.note:SetPoint("BOTTOMLEFT", 14, 10)
  p.note:SetText(T("Grey: not learned yet. It shows once learned."))
  -- Personal addition: custom tracked icons controls.
  p.custTitle = p:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  p.custBox = CreateFrame("EditBox", nil, p, "InputBoxTemplate")
  p.custBox:SetSize(130, 20)
  p.custBox:SetAutoFocus(false)
  p.custBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  p.custKind = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
  p.custKind:SetSize(150, 22)
  E.tip(p.custKind, E.TIPS["Kind"], "Kind")
  p.custAdd = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
  p.custAdd:SetSize(50, 22)
  p.custAdd:SetText("Add")
  E.tip(p.custBox, E.TIPS["Track a spell"], "Track a spell")
  E.tip(p.custAdd, E.TIPS["Add icon"], "Add")
  p.custMsg = p:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  p.custRows = {}
  p.custPick = 1
  p.custKind:SetScript("OnClick", function()
    p.custPick = p.custPick % #hud.customKinds + 1
    E.paintAdd()
  end)
  p.custAdd:SetScript("OnClick", function()
    local ok, why = hud.addCustom(hud.layoutForm(), p.custBox:GetText(), hud.customKinds[p.custPick][1])
    if ok then
      p.custBox:SetText("")
      p.custMsg:SetText("Added " .. tostring(why) .. ".")
    elseif why == "dup" then
      p.custMsg:SetText("Already on this list.")
    elseif why == "combat" then
      p.custMsg:SetText("Not in combat.")
    else
      p.custMsg:SetText("Spell not found. Type its name or spell ID.")
    end
    E.paintAdd()
  end)
  p.custBox:SetScript("OnEnterPressed", function() p.custAdd:GetScript("OnClick")(p.custAdd) end)
  p.heads, p.boxes = {}, {}
  p:Hide()
  E.addFrame = p
  return p
end
function E.toggleAdd()
  local p = E.addPanel()
  if p:IsShown() then p:Hide() else p:Show(); E.paintAdd() end
end
-- The list for the spec being edited. Each spec's group stays whole; the biggest groups are placed first, each into
-- the shorter column, then each column reads in the usual spec order.
function E.paintAdd()
  local p = E.addPanel()
  local f, cat = hud.layoutForm(), E.catalogue()   -- WildCHUD 0.1.0: not C, which is the class file below (NO_UTIL)
  local names = {}
  for _, g in ipairs(E.FORMS) do names[g[1]] = T(g[2]) end
  p.title:SetText(T("Add to %s"):format(names[f] or ""))
  local groups = {}
  for i, h in ipairs(E.ADD_FROM) do
    local items = {}
    for _, e in ipairs(cat.list) do if e.home == h and not cat.native[f][e.key] then items[#items + 1] = e end end
    if #items > 0 then groups[#groups + 1] = { home = h, items = items, at = i } end
  end
  local racial = {}   -- 2026-11-12: this race's racials, last
  for _, e in ipairs(cat.list) do if e.home == "racial" and E.racialListed(e.def) then racial[#racial + 1] = e end end
  if #racial > 0 then groups[#groups + 1] = { home = "racial", items = racial, at = #E.ADD_FROM + 1 } end
  names.racial = T("Racials")
  local bySize = {}
  for i, g in ipairs(groups) do bySize[i] = g end
  table.sort(bySize, function(a, b) if #a.items ~= #b.items then return #a.items > #b.items end return a.at < b.at end)
  local cols, n = { {}, {} }, { 0, 0 }
  for _, g in ipairs(bySize) do
    local c = n[1] <= n[2] and 1 or 2
    cols[c][#cols[c] + 1] = g
    n[c] = n[c] + 1 + #g.items
  end
  local LINE, COLW, TOP = 20, 170, -30
  local nh, nb = 0, 0
  -- what the three rows hold now: a ticked icon left out of them is red, and once every row is full the unticked
  -- ones wait (edit mode lists every icon, hidden ones too)
  local placed, lost = {}, false
  for _, list in ipairs({ activeSlots, activeRow, activeUtil }) do for _, d in ipairs(list) do placed[d] = true end end
  local full = #activeSlots >= MAXSLOTS and #activeRow >= #rowSlots and (C.NO_UTIL or #activeUtil >= #utilSlots)   -- Druid: two rows
  for c = 1, 2 do
    table.sort(cols[c], function(a, b) return a.at < b.at end)
    local x, line = 14 + (c - 1) * COLW, 0
    for _, g in ipairs(cols[c]) do
      nh = nh + 1
      local hd = p.heads[nh] or p:CreateFontString(nil, "OVERLAY", "GameFontNormal")
      p.heads[nh] = hd
      hd:ClearAllPoints(); hd:SetPoint("TOPLEFT", x + 2, TOP - line * LINE - 4)
      hd:SetText(names[g.home] or g.home)
      hd:Show()
      line = line + 1
      for _, e in ipairs(g.items) do
        nb = nb + 1
        local b = p.boxes[nb]
        if not b then
          b = CreateFrame("CheckButton", nil, p, "UICheckButtonTemplate")
          b:SetSize(20, 20)
          b.pic = b:CreateTexture(nil, "ARTWORK")
          b.pic:SetSize(16, 16); b.pic:SetPoint("LEFT", b, "RIGHT", 1, 0)
          b.label = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
          b.label:SetPoint("LEFT", b.pic, "RIGHT", 4, 0)
          b:SetScript("OnClick", function(self) E.setAdded(self.key, self:GetChecked()) end)
          p.boxes[nb] = b
        end
        local d = e.def
        b.key = e.key
        b:ClearAllPoints(); b:SetPoint("TOPLEFT", x, TOP - line * LINE)
        local tex
        if d.kind == "item" then pcall(function() tex = C_Item.GetItemIconByID(d.ids[1]) end) else tex = hud.defTexture(d) end
        b.pic:SetTexture(tex or 134400)
        b.label:SetText(E.ADD_NAMES[d.short] and LOC.word(E.ADD_NAMES[d.short]) or d.name and LOC.spell(d.name) or d.short)
        local on = E.isAdded(e.key)
        b.label:SetFontObject((E.addLearned(d) and (on or not full)) and "GameFontHighlightSmall" or "GameFontDisableSmall")
        b.noRoom = on and not placed[d] and usable(d) or false
        if b.noRoom then b.label:SetTextColor(1, 0.3, 0.25); lost = true end
        b:SetChecked(on)
        b:SetEnabled(on or not full)
        b:Show()
        line = line + 1
      end
    end
  end
  for i = nh + 1, #p.heads do p.heads[i]:Hide() end
  for i = nb + 1, #p.boxes do p.boxes[i]:Hide() end
  -- Personal addition: the form's custom tracked icons, and the add row under them.
  local clist = (db.custom and db.custom[f]) or {}
  local cy = TOP - math.max(n[1], n[2]) * LINE - 26
  p.custTitle:ClearAllPoints(); p.custTitle:SetPoint("TOPLEFT", 14, cy)
  p.custTitle:SetText("Custom tracked icons")
  cy = cy - 20
  local crow = 0
  for _, e in ipairs(clist) do
    crow = crow + 1
    local r = p.custRows[crow]
    if not r then
      r = CreateFrame("CheckButton", nil, p, "UICheckButtonTemplate")
      r:SetSize(20, 20)
      r.label = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
      r.label:SetPoint("LEFT", r, "RIGHT", 4, 0)
      r.del = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
      r.del:SetSize(34, 18); r.del:SetText("x")
      r:SetScript("OnClick", function(self)
        hud.toggleCustom(self.owner, self.key, self:GetChecked()); E.paintAdd()
      end)
      r.del:SetScript("OnClick", function(self)
        hud.removeCustom(self.owner, self.key); E.paintAdd()
      end)
      p.custRows[crow] = r
    end
    r.owner, r.key = f, e.name
    r:ClearAllPoints(); r:SetPoint("TOPLEFT", 14, cy)
    r:SetChecked(e.on ~= false)
    r.label:SetText(LOC.spell(e.name) or e.name)
    r.del:ClearAllPoints(); r.del:SetPoint("TOPLEFT", 240, cy - 1)
    r:Show(); r.del:Show()
    cy = cy - 22
  end
  for i = crow + 1, #p.custRows do p.custRows[i]:Hide(); p.custRows[i].del:Hide() end
  p.custBox:ClearAllPoints(); p.custBox:SetPoint("TOPLEFT", 14, cy - 4)
  p.custKind:ClearAllPoints(); p.custKind:SetPoint("LEFT", p.custBox, "RIGHT", 6, 0)
  p.custKind:SetText("Type: " .. hud.customKindLabel(hud.customKinds[p.custPick][1]))
  p.custAdd:ClearAllPoints(); p.custAdd:SetPoint("LEFT", p.custKind, "RIGHT", 6, 0)
  p.custMsg:ClearAllPoints(); p.custMsg:SetPoint("TOPLEFT", 14, cy - 30)
  p.note:ClearAllPoints(); p.note:SetPoint("TOPLEFT", 14, cy - 48)
  p.note:SetText(T(lost and "Red: no room in the rows. Untick one to make room."
    or full and (C.NO_UTIL and "Both rows are full. Untick one to add another." or "Every row is full. Untick one to add another.")
    or "Grey: not learned yet. It shows once learned."))
  local custH = 34 + crow * 22 + 48
  p:SetSize(14 + 2 * COLW + 10, -TOP + math.max(n[1], n[2]) * LINE + 30 + custH)
end

-- Personal addition: drop a spell from the spellbook on a row. The drop area is a frame
-- that takes the mouse only while the cursor carries something.
function E.drop()
  if E.dropFrame then return E.dropFrame end
  local f = CreateFrame("Frame", nil, UIParent)
  f:SetFrameStrata("HIGH")
  f:SetFrameLevel(50)
  f:EnableMouse(false)
  f:SetScript("OnUpdate", function(self, elapsed)
    if not E.on then return end
    self.t = (self.t or 0) + (elapsed or 0)
    if self.t < 0.1 then return end   -- 10 checks a second is enough
    self.t = 0
    local has = (GetCursorInfo and GetCursorInfo() ~= nil) and true or false
    if has ~= self.mouse then self.mouse = has; self:EnableMouse(has) end
  end)
  f:SetScript("OnMouseUp", function(self)
    self.mouse = false; self:EnableMouse(false)
    E.acceptDrop()
  end)
  E.dropFrame = f
  return f
end
-- The spell name on the cursor (spellbook, or a picked-up spell from an action button).
-- Clients differ in what GetCursorInfo returns and which spellbook functions they have,
-- so this tries the lookups in turn and ends with the spell's tooltip name.
function E.cursorSpellName()
  local info = { GetCursorInfo() }
  local t, nums
  for _, v in ipairs(info) do
    if type(v) == "string" and not t then t = v
    elseif type(v) == "number" and not secret(v) then nums = nums or {}; nums[#nums + 1] = v end
  end
  if not t then return nil, "no type" end
  if t == "item" or t == "money" then return nil, t end
  local function clean(v) if type(v) == "string" and v ~= "" and not secret(v) then return plain(v) end end
  -- Personal addition: a dragged macro resolves to the spell it casts (GetMacroSpell, or its /cast line).
  if t == "macro" then
    local idx = nums and nums[1]
    local spell, body
    if idx and GetMacroInfo then pcall(function() local _, _, b = GetMacroInfo(idx); body = b end) end
    if idx and GetMacroSpell then
      pcall(function()
        local a, b, c = GetMacroSpell(idx)
        for _, v in ipairs({ a, b, c }) do
          if type(v) == "number" and not secret(v) then
            local nm = spellNameOf(v)
            if not nm then pcall(function() local i = C_Spell and C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(v); nm = i and i.name end) end
            if not nm then pcall(function() if GetSpellInfo then nm = GetSpellInfo(v) end end) end
            nm = clean(nm)
            if nm then spell = nm; break end
          elseif type(v) == "string" and v ~= "" and not secret(v) then
            spell = plain(v); break
          end
        end
      end)
    end
    if not spell and type(body) == "string" then
      for line in body:gmatch("[^\r\n]+") do
        local cmd, rest = line:match("^%s*/(%a+)%s+(.+)$")
        cmd = cmd and cmd:lower()
        if cmd == "cast" or cmd == "use" or cmd == "castsequence" then
          rest = rest:gsub("%b[]", "")
          local token = rest:match("^%s*([^;,\r\n]+)")
          if token then token = token:match("^%s*(.-)%s*$") end
          if token and token ~= "" and not token:find("%") then spell = token; break end
        end
      end
    end
    if spell then local nm = LOC.en(spell) or spell; return nm, nil, "macro" end
    return nil, "macro without a spell"
  end
  local bank = (Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player) or "player"
  local name
  for _, n in ipairs(nums or {}) do
    if not name then
      pcall(function() local s = C_SpellBook and C_SpellBook.GetSpellBookItemName; if s then name = s(n, bank) end end)
      if not name then pcall(function() if GetSpellBookItemName then name = GetSpellBookItemName(n, "spell") end end) end
      if not name then pcall(function() if GetSpellName then name = GetSpellName(n, 0) end end) end
      if not name then pcall(function() if GetSpellName then name = GetSpellName(n, 1) end end) end
      if not name then pcall(function() local f = C_Spell and C_Spell.GetSpellInfo; local i = f and f(n); if i then name = i.name end end) end
      if not name then pcall(function() if GetSpellInfo then name = GetSpellInfo(n) end end) end
      if not name then pcall(function() if spellNameOf then name = spellNameOf(n) end end) end
      if not name then pcall(function() local a = C_ActionBar and C_ActionBar.GetActionInfo; if a then local _, id = a(n) end end) end
    end
  end
  name = clean(name)
  if name then return name end
  -- Tell the game to put the cursor's spell on a hidden tooltip and read its first line.
  local tip = E.dropTip
  if not tip then
    tip = CreateFrame("GameTooltip", "WildCHUDDropTip", UIParent, "GameTooltipTemplate")
    E.dropTip = tip
  end
  local function tipText()
    local ok, v = pcall(function()
      local fs = tip.TextLeft1 or _G["WildCHUDDropTipTextLeft1"]
      return fs and fs:GetText()
    end)
    if ok and v then return v end
    local ok2, v2 = pcall(function() return tip:GetText() end)
    if ok2 then return v2 end
  end
  tip:SetOwner(UIParent, "ANCHOR_NONE")
  local tries = {}
  for _, n in ipairs(nums or {}) do
    tries[#tries + 1] = function() tip:SetHyperlink("spell:" .. n) end
    tries[#tries + 1] = function() tip:SetSpellByID(n) end
    tries[#tries + 1] = function() tip:SetSpellBookItem(n, bank) end
    tries[#tries + 1] = function() tip:SetSpellBookItem(n, "spell") end
    tries[#tries + 1] = function() if C_SpellBook and C_SpellBook.SetSpellBookItem then C_SpellBook.SetSpellBookItem(tip, n, bank) end end
  end
  for _, fn in ipairs(tries) do
    pcall(fn)
    name = clean(tipText())
    if name then break end
  end
  tip:Hide()
  if name then return name end
  return nil, table.concat(info, "|")
end
function E.acceptDrop()
  if not E.on then return end
  local t = GetCursorInfo and GetCursorInfo()
  if not t then return end
  local name, why = E.cursorSpellName()
  if not name then
    if ClearCursor then ClearCursor() end
    say(T("Only spells and spell macros can be dropped on the HUD.") .. " (" .. tostring(why) .. ")")
    return
  end
  local row = E.rowUnder()
  if ClearCursor then ClearCursor() end
  if not row then
    say(T("Drop the spell or macro on a row of the HUD."))
    return
  end
  local form = hud.layoutForm()
  local en = hud.resolveCustomSpell(plain(name) or name)
  if not en then
    say(T("That spell is not known to the HUD."))
    return
  end
  local key
  for _, list in ipairs({ activeSlots, activeRow, activeUtil }) do
    for _, d in ipairs(list) do
      if hud.iconKey(d) == en or d.base == en then key = hud.iconKey(d); break end
    end
    if key then break end
  end
  if not key and E.catalogue then
    local e = E.catalogue().byKey and E.catalogue().byKey[en]
    if e then
      key = e.key
      if not E.isAdded(key) then E.setAdded(key, true) end
    end
  end
  if key then
    if not E.dropIcon(key, row, E.placeIn(row, key)) then
      say(T("%s does not fit on that row."):format(LOC.spell(en) or en))
    end
    return
  end
  local ok, res = hud.addCustom(form, en, "cd")
  if not ok then
    say(T("Could not add %s."):format(LOC.spell(en) or en))
    return
  end
  key = res
  if not E.dropIcon(key, row, E.placeIn(row, key)) then
    say(T("%s was added to the top row."):format(LOC.spell(en) or en))
  end
end

function E.start()
  if InCombatLockdown and InCombatLockdown() then say(T("not in combat.")); return end
  if hud.bind and hud.bind.on then hud.bind.stop() end
  E.movers = E.movers or {}
  for _, p in ipairs(E.PIECES) do E.movers[p[1]] = E.movers[p[1]] or moverFor(p[1], p[2]) end
  E.on = true
  -- edit mode owns moving: the legacy /chud unlock drag is off while it is open (his rule: keep lock and
  -- unlock for legacy users, edit mode takes priority); Done puts the lock back as it was
  bg:Hide(); hud:EnableMouse(false)
  testUntil = GetTime() + 3600
  if menu then menu:Hide() end
  E.bar():Show()
  E.show(currentModeKey())   -- the live form, never the last one drawn
  E.drawGrid()
  if hud.wstUpdate then pcall(hud.wstUpdate) end
  if hud.castBarsUpdate then pcall(hud.castBarsUpdate) end
end

function E.stop()
  E.on = false
  testUntil = 0
  for _, list in ipairs({ slots, rowSlots, utilSlots }) do
    for _, s in ipairs(list) do
      s:EnableMouse(false); s:SetScript("OnUpdate", nil)
      if s.baseLevel then s:SetFrameLevel(s.baseLevel) end
    end
  end
  for _, m in pairs(E.movers or {}) do m:Hide(); m:SetScript("OnUpdate", nil) end
  if E.allGrip and E.allGrip.from then   -- closed mid-drag (combat): keep the spot, on the grid
    E.allGrip:SetScript("OnUpdate", nil); E.allGrip.from = nil; E.allGrip.paint(false)
    local px, py = hud.spot()
    E.setSpot(E.gridSnap(px), E.gridSnap(py))
  end
  E.held, E.drag, E.dragIcon = nil, nil, nil
  if hud.wst and hud.wst.hideMovers then hud.wst.hideMovers() end
  if hud.castBars and hud.castBars.hideMovers then hud.castBars.hideMovers() end
  if E.allGrip then E.allGrip:Hide() end
  if E.tool then E.tool:Hide() end
  if E.addFrame then E.addFrame:Hide() end
  if E.gridFrame then E.gridFrame:Hide() end
  if E.dropFrame then E.dropFrame.mouse = false; E.dropFrame:EnableMouse(false); E.dropFrame:Hide() end
  if hud.sideMoverFrame then
    hud.sideMoverFrame:SetScript("OnUpdate", nil); hud.sideMoverFrame.from = nil; hud.sideMoverFrame.paint(false); hud.sideMoverFrame:Hide()
    if hud.sideMoverFrame.hide then hud.sideMoverFrame.hide:Hide() end
  end
  if hud.hasEditLayout() then db.locked = true end   -- Unlock is out while an Edit layout is in use
  setLocked(db.locked)
  hud.clickSig, hud.clickNext, hud.clickArmKey = nil, nil, nil   -- personal addition: re-measure the click buttons after editing
  currentMode = nil; update()
  if hud.refreshClicks then hud.refreshClicks() end
  if hud.castBarsUpdate then pcall(hud.castBarsUpdate) end
end

-- Combat closes every window that is not for combat (his rule, 2026-10-10: "enter combat should always close any
-- addon thats not combat related"): edit mode (never left half-open), the menu, the share window, the Reset all popup.
E.watch = CreateFrame("Frame")
E.watch:RegisterEvent("PLAYER_REGEN_DISABLED")
E.watch:SetScript("OnEvent", function()
  if E.on then E.stop() end
  if hud.bind and hud.bind.on then hud.bind.stop() end
  if menu and menu:IsShown() then menu:Hide() end
  if hud.share and hud.share.frame and hud.share.frame:IsShown() then hud.share.frame:Hide() end
  if StaticPopup_Hide then StaticPopup_Hide("WildCHUD_RESET_ALL") end
end)

-- read-outs for the dry-run tests (dev\proto_menu\edit_test.py)
function E.dbgTop() local t = {} for i = 1, #activeSlots do t[i] = activeSlots[i] end return t end
function E.dbgBottom() local t = {} for i = 1, #activeRow do t[i] = activeRow[i] end return t end
function E.dbgUtil() local t = {} for i = 1, #activeUtil do t[i] = activeUtil[i] end return t end
function E.dbgArt() return hud.wsFormArt and hud.wsFormArt() end   -- Druid HUD: the Wildshape trim in use
function E.dbgSlot(row, i) return E.rowFrames(row)[i] end
function E.rowW(row) return E.rowFrames(row).compactW end   -- 2026-12-02: a row's width
function E.dbgWarnAlpha() return warnText:GetAlpha() end

-- 2.4.0 (2026-10-08 [A]): layout share codes. His ask: "an export/import code system for people to share
-- their layouts". A code carries exactly what edit mode edits, nothing else (his rule, 2026-10-09: "every
-- variable you can edit in dhud edit"): the HUD's spot (Move all) and, per form, the bars' socket order, the
-- icons' order in each row, hidden bars and hidden icons (2.4.1 sockets; a 2.4.0 code's row offsets and freehand
-- spots are skipped, the rest of it still applies). The look (theme, caster art, animation, scale, spacing),
-- Show in, the warnings and the healer/balance detection stay the player's own.
-- Format: C.code .. "1:" (Priest HUD's "PRHUD1:") .. "k=v;k=v;..." .. "." .. checksum - plain short text (no base64, so the whole code stays
-- small enough to show at once: his "for me i like to see the whole import string"). Import reads only the
-- keys below, clamps every number, and applies nothing unless the whole code is good.
-- Everything hangs on hud (the main chunk's Lua 5.1 local budget).
hud.share = {}
local S = hud.share
S.PREFIX = C.code .. "1:"   -- the class's own: WildCHUD and the class's HUD read each other's codes
S.FORMS = {}
for i, k in ipairs(C.SPECS) do S.FORMS[i] = k end
S.PIECES = { "bars", "top", "util", "bottom", "warn" }
if C.NO_UTIL then table.remove(S.PIECES, 3) end   -- WildCHUD 0.1.0 (Druid): Druid HUD's four, so its codes read both ways

function S.sum(s)
  local h = 0
  for i = 1, #s do h = (h * 31 + s:byte(i)) % 65521 end
  return ("%04x"):format(h)
end

-- Keys: t theme, a caster art, n animate, s scale, g spacing, v the specs shown (1/0 in S.FORMS order);
-- then per spec, its letter (the class's file: C.LETTERS) and: q = the bars' sockets, top to bottom (five piece letters);
-- k = the top row's icons in order; j = the bottom row's; u = the utility row's (0.3.0); h = hidden pieces (piece
-- letters); s = shown pieces that start hidden (0.3.0: the utility row); x = hidden icons;
-- e = unsocketed pieces (piece letter, x, y); y = unsocketed icons (icon, x, y); numbers two characters (S.n2);
-- a = icons added from other specs (0.3.17; an older version skips the key, as it skips any it doesn't know);
-- r = racials unticked (2026-11-12: they are on unless unticked, so a code names only the ones turned off, and another
-- race's code leaves this race's on).
-- An icon is two characters, a hash of its name, so a code means the same icons whatever spells a later
-- version adds.
S.T = { radiant = "r", plain = "p", smooth = "s" }
S.F = C.LETTERS
S.P = { bars = "b", top = "t", util = "u", bottom = "o", warn = "w", combo = "c", health = "l", power = "p", mana = "m" }
if C.wildshape then S.T.wildshape, S.P.art = "w", "a" end   -- Druid HUD's: the Wildshape theme, its art hidden per form
S.CH = "0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ"
function S.back(map, short) for long, s in pairs(map) do if s == short then return long end end end

-- 2026-11-12 [B]: a racial is hashed as "Racial " .. its name. Under their own names Cannibalize took Divine
-- Protection's hash and Read Leyline Divine Shield's (a paladin's); prefixed, all seventeen are clear of every class's
-- icons and of each other (classhud_dry checks every race against the class's list).
S.RACIAL = {}
for _, r in ipairs(hud.RACIALS) do S.RACIAL[r.name] = true end
function S.hk(name)
  if S.RACIAL[name] then name = "Racial " .. name end
  local h = 0
  for i = 1, #name do h = (h * 131 + name:byte(i)) % 3844 end
  local a, b = math.floor(h / 62) + 1, h % 62 + 1
  return S.CH:sub(a, a) .. S.CH:sub(b, b)
end
-- A freehand number in two characters: -1900..1900 (screen offsets, well past any monitor at the smallest scale).
function S.n2(v)
  v = math.max(-1900, math.min(1900, math.floor(v + 0.5))) + 1900
  local a, b = math.floor(v / 62) + 1, v % 62 + 1
  return S.CH:sub(a, a) .. S.CH:sub(b, b)
end
function S.n2back(c)
  local a, b = S.CH:find(c:sub(1, 1), 1, true), S.CH:find(c:sub(2, 2), 1, true)
  if not a or not b then return nil end
  local v = (a - 1) * 62 + (b - 1) - 1900
  if v > 1900 then return nil end
  return v
end

-- the icons a form can show (a copied layout can hold another form's; a code carries only the form's own and, 0.3.17,
-- the ones added to it)
function S.canon(form)
  local mode, t = MODES[form], {}
  if not mode then return t end
  for _, group in ipairs({ mode.slots or {}, mode.util or {}, BUFFROW, mode.long or {} }) do
    for _, d in ipairs(group) do local k = hud.iconKey(d); if k then t[k] = true end end
  end
  for _, e in ipairs(hud.added(form)) do local k = hud.iconKey(e.def); if k then t[k] = true end end
  return t
end

-- 0.3.17: an added icon's hash -> its key in db.added
function S.addKnown()
  local t = {}
  for _, e in ipairs(E.catalogue().list) do t[S.hk(e.key)] = e.key end
  return t
end

-- every icon any form can show, by its hash (and how many different icons there are, for the tests)
function S.known()
  local t, names, n = {}, {}, 0
  for _, f in ipairs(S.FORMS) do
    local mode = MODES[f]
    if mode then
      for _, group in ipairs({ mode.slots or {}, mode.util or {}, BUFFROW, mode.long or {} }) do
        for _, d in ipairs(group) do
          local k = hud.iconKey(d)
          if k then
            t[S.hk(k)] = k
            if not names[k] then names[k] = true; n = n + 1 end
          end
        end
      end
    end
  end
  for _, d in ipairs(hud.racial) do   -- 2026-11-12: this race's racials, in every spec's bottom row unless unticked
    local k = hud.iconKey(d)
    t[S.hk(k)] = k
    if not names[k] then names[k] = true; n = n + 1 end
  end
  return t, n
end

function S.export()
  local kv = {}
  local function put(k, v) kv[#kv + 1] = k .. "=" .. v end
  put("p", ("%d,%d"):format(db.x or 0, db.y or 0))   -- the HUD's spot (Move all)
  for _, f in ipairs(S.FORMS) do
    local F = S.F[f]
    local own = S.canon(f)
    local SK = db.sockets and db.sockets[f]
    if SK and SK.spot then put(F .. "p", ("%d,%d"):format(SK.spot[1], SK.spot[2])) end
    if SK and SK.order then
      local o = {}
      for _, pc in ipairs(SK.order) do o[#o + 1] = S.P[pc] end
      put(F .. "q", table.concat(o))
    end
    for _, r in ipairs({ { "top", "k" }, { "bottom", "j" }, { "util", "u" } }) do
      local list = SK and SK[r[1]]
      if list then
        local n = {}
        for _, name in ipairs(list) do if own[name] then n[#n + 1] = S.hk(name) end end
        put(F .. r[2], table.concat(n))
      end
    end
    if SK and SK.pfloat then
      local n = {}
      for _, pc in ipairs(S.PIECES) do
        local v = SK.pfloat[pc]
        if v then n[#n + 1] = S.P[pc] .. S.n2(v[1]) .. S.n2(v[2]) end
      end
      if #n > 0 then put(F .. "e", table.concat(n)) end
    end
    if SK and SK.float then
      local n = {}
      for name, v in pairs(SK.float) do if own[name] then n[#n + 1] = S.hk(name) .. S.n2(v[1]) .. S.n2(v[2]) end end
      table.sort(n)
      if #n > 0 then put(F .. "y", table.concat(n)) end
    end
    local PH = db.pieceHidden and db.pieceHidden[f]
    if PH then
      local h = {}
      for _, p in ipairs(S.PIECES) do if PH[p] then h[#h + 1] = S.P[p] end end
      -- 2.4.6: the bars and the art hidden one by one (not socketed pieces)
      for _, p in ipairs({ "combo", "health", "power", "mana", "art" }) do if PH[p] and S.P[p] then h[#h + 1] = S.P[p] end end
      put(F .. "h", table.concat(h))
      local s = {}
      for _, p in ipairs(S.PIECES) do if PH[p] == false then s[#s + 1] = S.P[p] end end
      if #s > 0 then put(F .. "s", table.concat(s)) end
    end
    local H = db.hidden and db.hidden[f]
    if H then
      local n, w = {}, {}
      for name, v in pairs(H) do if own[name] then local l = v and n or w; l[#l + 1] = S.hk(name) end end
      table.sort(n); table.sort(w)
      if #n > 0 then put(F .. "x", table.concat(n)) end
      if #w > 0 then put(F .. "w", table.concat(w)) end   -- 0.3.8: shown, though it starts hidden
    end
    local n = {}
    for _, e in ipairs(hud.added(f)) do if e.home ~= "racial" then n[#n + 1] = S.hk(e.key) end end
    table.sort(n)
    if #n > 0 then put(F .. "a", table.concat(n)) end   -- 0.3.17: added from other specs
    local A, r = db.added and db.added[f], {}
    if A then
      for _, e in ipairs(E.catalogue().list) do if e.home == "racial" and A[e.key] == false then r[#r + 1] = S.hk(e.key) end end
    end
    table.sort(r)
    if #r > 0 then put(F .. "r", table.concat(r)) end   -- 2026-11-12: racials unticked
  end
  local body = table.concat(kv, ";")
  return S.PREFIX .. body .. "." .. S.sum(body)
end

-- Returns a fresh settings table, or nil and the reason. Touches nothing.
function S.parse(code)
  code = type(code) == "string" and code:gsub("%s", "") or ""
  if code:sub(1, #S.PREFIX) ~= S.PREFIX then
    if code:match("^" .. C.code .. "%d+:") then return nil, "made by a newer WildCHUD: update the add-on" end
    return nil, "not a WildCHUD code"
  end
  local body, sum = code:sub(#S.PREFIX + 1):match("^(.+)%.(%x%x%x%x)$")
  if not body or S.sum(body) ~= sum then return nil, "the code is cut off or damaged" end
  local function clamp(v, lo, hi) v = tonumber(v); if not v then return nil end; return math.max(lo, math.min(hi, v)) end
  local known, addable = S.known(), S.addKnown()
  local out = { sockets = {}, hidden = {}, pieceHidden = {}, added = {} }
  for k, v in body:gmatch("([^=;]+)=([^;]*)") do
    local px, py = v:match("^(%-?%d+),(%-?%d+)$")
    if k == "p" and px then out.pos = { clamp(px, -4000, 4000), clamp(py, -4000, 4000) }
    elseif #k == 2 and S.back(S.F, k:sub(1, 1)) then
      local f, what = S.back(S.F, k:sub(1, 1)), k:sub(2)
      local function mine(t) out[t][f] = out[t][f] or {}; return out[t][f] end
      local sx, sy = v:match("^(%-?%d+),(%-?%d+)$")
      if what == "p" and sx then mine("sockets").spot = { clamp(sx, -4000, 4000), clamp(sy, -4000, 4000) }
      elseif what == "q" then
        local o, seen = {}, {}
        for c in v:gmatch(".") do
          local pc = S.back(S.P, c)
          if pc and not seen[pc] then seen[pc] = true; o[#o + 1] = pc end
        end
        if #o == #E.DEFAULT_ORDER then mine("sockets").order = o end
      elseif what == "k" or what == "j" or what == "u" then
        local list = {}
        for c in v:gmatch("..") do if known[c] then list[#list + 1] = known[c] end end
        mine("sockets")[what == "k" and "top" or what == "u" and "util" or "bottom"] = list
      elseif what == "e" then
        for c, x2, y2 in v:gmatch("(%w)(%w%w)(%w%w)") do
          local pc = S.back(S.P, c)
          x2, y2 = S.n2back(x2), S.n2back(y2)
          if pc and x2 and y2 then local SK = mine("sockets"); SK.pfloat = SK.pfloat or {}; SK.pfloat[pc] = { x2, y2 } end
        end
      elseif what == "y" then
        for c, x2, y2 in v:gmatch("(%w%w)(%w%w)(%w%w)") do
          x2, y2 = S.n2back(x2), S.n2back(y2)
          if known[c] and x2 and y2 then local SK = mine("sockets"); SK.float = SK.float or {}; SK.float[known[c]] = { x2, y2 } end
        end
      elseif what == "h" then
        for c in v:gmatch(".") do local pc = S.back(S.P, c); if pc then mine("pieceHidden")[pc] = true end end
      elseif what == "s" then
        for c in v:gmatch(".") do local pc = S.back(S.P, c); if pc and E.PIECE_OFF[pc] then mine("pieceHidden")[pc] = false end end
      elseif what == "x" then
        for c in v:gmatch("..") do if known[c] then mine("hidden")[known[c]] = true end end
      elseif what == "w" then
        for c in v:gmatch("..") do if known[c] then mine("hidden")[known[c]] = false end end
      elseif what == "a" then
        for c in v:gmatch("..") do if addable[c] then mine("added")[addable[c]] = true end end
      elseif what == "r" then   -- 2026-11-12: a racial unticked (another race's are not in this list, so skipped)
        for c in v:gmatch("..") do
          local e = addable[c] and E.catalogue().byKey[addable[c]]
          if e and e.home == "racial" then mine("added")[e.key] = false end
        end
      end
    end
    -- anything else (a later version's extra keys, an icon this version lacks) is skipped, never applied
  end
  if not out.pos then return nil, "the code has no HUD position in it" end
  for _, k in ipairs({ "sockets", "hidden", "pieceHidden", "added" }) do
    for f, t in pairs(out[k]) do if not next(t) then out[k][f] = nil end end
    if not next(out[k]) then out[k] = nil end
  end
  return out
end

function S.import(code)
  local t, why = S.parse(code)
  if not t then return false, why end
  db.x, db.y = t.pos[1], t.pos[2]
  db.sockets, db.hidden, db.pieceHidden, db.added = t.sockets, t.hidden, t.pieceHidden, t.added
  db.removed = nil
  db.layout, db.free = nil, nil
  if hud.hasEditLayout() then setLocked(true) end
  currentMode = nil
  applyPosition(); update()
  return true
end

-- WildCHUD 0.2.6: full settings backup and restore. Unlike the layout codes above, this saves every saved
-- WildCHUD setting for every class, plus the bundled SpellActivationOverlay options. The format is a small
-- JSON-like tree with a checksum, parsed without loadstring, so a pasted code cannot run Lua code.
function S.backup()
  local skip = { auraIDs = true, stacksSeen = true, [hud.CC_SEEN] = true, __chudCopied = true }
  for _, k in pairs(C.STACKS_SEEN_KEY or {}) do skip[k] = true end
  local function esc(str)
    return '"' .. str:gsub('[%z\1-\31\\"]', function(ch)
      if ch == '"' then return '\\"'
      elseif ch == '\\' then return '\\\\'
      elseif ch == '\n' then return '\\n'
      elseif ch == '\r' then return '\\r'
      elseif ch == '\t' then return '\\t'
      else return ('\\u%04x'):format(ch:byte()) end
    end) .. '"'
  end
  local function enc(v, depth)
    local tv = type(v)
    if tv == 'boolean' then return v and 'true' or 'false'
    elseif tv == 'number' then
      if v ~= v or v == math.huge or v == -math.huge then return '0' end
      return ('%.14g'):format(v)
    elseif tv == 'string' then return esc(v)
    elseif tv == 'table' then
      if depth > 30 then return 'null' end
      local n = 0
      local arr = true
      for k in pairs(v) do
        if type(k) ~= 'number' or k < 1 or k % 1 ~= 0 then arr = false; break end
        if k > n then n = k end
      end
      if arr then
        for i = 1, n do if v[i] == nil then arr = false; break end end
      end
      if arr then
        local out = {}
        for i = 1, n do out[i] = enc(v[i], depth + 1) or 'null' end
        return '[' .. table.concat(out, ',') .. ']'
      end
      local keys = {}
      for k, val in pairs(v) do
        local tk = type(k)
        local tval = type(val)
        if (tk == 'string' or tk == 'number') and not (tk == 'string' and skip[k])
          and (tval == 'string' or tval == 'number' or tval == 'boolean' or tval == 'table') then
          keys[#keys + 1] = { k = k, sortKey = (tk == 'number' and '#' or '') .. tostring(k) }
        end
      end
      table.sort(keys, function(a, b) return a.sortKey < b.sortKey end)
      local out = {}
      for i, e in ipairs(keys) do
        local val = enc(v[e.k], depth + 1)
        if val then
          local kk = type(e.k) == 'number' and ('#' .. tostring(e.k)) or e.k
          out[#out + 1] = esc(kk) .. ':' .. val
        end
      end
      return '{' .. table.concat(out, ',') .. '}'
    end
    return nil
  end
  local payload = enc({ db = WildCHUDDB, sao = WildCHUDSADB }, 0)
  return 'WCHUDSET1:' .. S.sum(payload) .. ':' .. payload
end

function S.backupDecode(code)
  if type(code) ~= 'string' then return nil, 'the code is empty' end
  code = code:match('^%s*(.-)%s*$')
  local prefix = 'WCHUDSET1:'
  if code:sub(1, #prefix) ~= prefix then return nil, 'this is not a WildCHUD settings backup' end
  local rest = code:sub(#prefix + 1)
  local sum, payload = rest:match('^(%x%x%x%x):(.+)$')
  if not sum or S.sum(payload) ~= sum then return nil, 'the code is cut off or damaged' end
  local pos, len = 1, #payload
  local function fail(msg) error({ msg = msg }, 0) end
  local function skip()
    while pos <= len do
      local ch = payload:sub(pos, pos)
      if ch == ' ' or ch == '\n' or ch == '\r' or ch == '\t' then pos = pos + 1 else break end
    end
  end
  local parseValue
  local function parseString()
    pos = pos + 1
    local out = {}
    while pos <= len do
      local ch = payload:sub(pos, pos)
      if ch == '"' then pos = pos + 1; return table.concat(out) end
      if ch == '\\' then
        pos = pos + 1
        local e = payload:sub(pos, pos)
        if e == '"' or e == '\\' or e == '/' then out[#out + 1] = e; pos = pos + 1
        elseif e == 'n' then out[#out + 1] = '\n'; pos = pos + 1
        elseif e == 'r' then out[#out + 1] = '\r'; pos = pos + 1
        elseif e == 't' then out[#out + 1] = '\t'; pos = pos + 1
        elseif e == 'b' then out[#out + 1] = '\b'; pos = pos + 1
        elseif e == 'f' then out[#out + 1] = '\f'; pos = pos + 1
        elseif e == 'u' then
          local hex = payload:sub(pos + 1, pos + 4)
          if not hex:match('^%x%x%x%x$') then fail('the code has a bad character escape') end
          local n = tonumber(hex, 16)
          if n < 128 then out[#out + 1] = string.char(n)
          elseif n < 2048 then out[#out + 1] = string.char(192 + math.floor(n / 64), 128 + n % 64)
          else out[#out + 1] = string.char(224 + math.floor(n / 4096), 128 + math.floor(n / 64) % 64, 128 + n % 64) end
          pos = pos + 5
        else fail('the code has a bad character escape') end
      else
        if ch:byte() < 32 then fail('the code has an unreadable character') end
        out[#out + 1] = ch; pos = pos + 1
      end
    end
    fail('the code is cut off')
  end
  local function parseNumber()
    local s = payload:sub(pos):match('^-?%d+%.?%d*[eE]?[+-]?%d*')
    if not s or s == '' then fail('the code has a bad number') end
    pos = pos + #s
    local n = tonumber(s)
    if not n then fail('the code has a bad number') end
    return n
  end
  local function parseTable()
    local opener = payload:sub(pos, pos)
    pos = pos + 1
    local t = {}
    skip()
    local closer = opener == '[' and ']' or '}'
    if payload:sub(pos, pos) == closer then pos = pos + 1; return t end
    if opener == '[' then
      local i = 1
      while true do
        skip(); t[i] = parseValue(); i = i + 1
        skip(); local ch = payload:sub(pos, pos)
        if ch == ',' then pos = pos + 1
        elseif ch == ']' then pos = pos + 1; return t
        else fail('the code has a broken list') end
      end
    end
    while true do
      skip()
      if payload:sub(pos, pos) ~= '"' then fail('the code has a broken setting name') end
      local k = parseString()
      if k:sub(1, 1) == '#' then local n = tonumber(k:sub(2)); if n then k = n end end
      skip()
      if payload:sub(pos, pos) ~= ':' then fail('the code has a missing value') end
      pos = pos + 1
      skip(); t[k] = parseValue()
      skip(); local ch = payload:sub(pos, pos)
      if ch == ',' then pos = pos + 1
      elseif ch == '}' then pos = pos + 1; return t
      else fail('the code has a broken setting list') end
    end
  end
  parseValue = function()
    skip()
    local ch = payload:sub(pos, pos)
    if ch == '"' then return parseString()
    elseif ch == '{' or ch == '[' then return parseTable()
    elseif payload:sub(pos, pos + 3) == 'true' then pos = pos + 4; return true
    elseif payload:sub(pos, pos + 4) == 'false' then pos = pos + 5; return false
    elseif payload:sub(pos, pos + 3) == 'null' then pos = pos + 4; return nil
    elseif ch == '-' or ch:match('%d') then return parseNumber()
    end
    fail('the code has a bad value')
  end
  local ok, res = pcall(function()
    local v = parseValue()
    skip()
    if pos <= len then fail('the code has extra text') end
    return v
  end)
  if not ok then return nil, type(res) == 'table' and res.msg or 'the code is damaged' end
  return res
end

function S.restore(code)
  local data, why = S.backupDecode(code)
  if not data then return false, why end
  if type(data) ~= 'table' or type(data.db) ~= 'table' then return false, 'the backup has no WildCHUD settings' end
  if hud.edit and hud.edit.on then hud.edit.stop() end
  local new = data.db
  new.__chudCopied = true
  WildCHUDDB = new
  if type(data.sao) == 'table' then WildCHUDSADB = data.sao end
  db = WildCHUDDB[CLASS] or {}
  WildCHUDDB[CLASS] = db
  hud.db = db
  for k, v in pairs(defaults) do if db[k] == nil then db[k] = v end end
  db.theme = THEME_NAME[db.theme] or defaults.theme
  if not ({ bar = true, circles = true, diamonds = true, squares = true, stars = true })[db.comboStyle] then db.comboStyle = defaults.comboStyle end
  if type(db.scale) ~= 'number' then db.scale = defaults.scale end
  db.scale = math.max(0.5, math.min(2.5, db.scale))
  if type(db.opacity) ~= 'number' then db.opacity = defaults.opacity end
  db.opacity = math.max(0.1, math.min(1, db.opacity))
  LOC.setLang(db.lang); LOC.retext()
  applyPosition(); applyTheme(db.theme)
  if hud.hasEditLayout() then db.locked = true end
  setLocked(db.locked)
  if db.shown == false then hud:Hide() else hud:Show() end
  if hud.syncCustom then hud.syncCustom() end
  currentMode = nil; update()
  for _, s in ipairs(allSlots) do hud.fitLabel(s) end
  if hud.minimapUpdate then hud.minimapUpdate() end
  if hud.fade and hud.fade.refresh then hud.fade.refresh() end
  return true
end

-- WildCHUD 0.2.6: a quick self-check for players and bug reports (/chud check). It names what loaded,
-- what is missing, and what can conflict, without changing any setting.
function hud.selfCheck()
  local lines, nok, nwarn, nfail = {}, 0, 0, 0
  local function add(state, label, detail)
    local tag = state == "ok" and "|cff55dd77[OK]|r" or state == "warn" and "|cffffcc44[WARN]|r" or "|cffff5555[FAIL]|r"
    if state == "ok" then nok = nok + 1 elseif state == "warn" then nwarn = nwarn + 1 else nfail = nfail + 1 end
    lines[#lines + 1] = tag .. " " .. label .. (detail and (" - " .. tostring(detail)) or "")
  end
  local loadedFn = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
  local function isLoaded(name)
    if not loadedFn then return false end
    local ok, v = pcall(loadedFn, name)
    return ok and v and true or false
  end
  local meta = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
  local ver, icon
  if meta then pcall(function() ver = meta(ADDON, "Version"); icon = meta(ADDON, "IconTexture") end) end
  add(type(hud.doUpdate) == "function" and "ok" or "fail", "main file", type(hud.doUpdate) == "function" and ("v" .. VERSION) or "stopped early")
  add(ver == VERSION and "ok" or "warn", "addon version", tostring(ver or "unknown") .. " (code " .. VERSION .. ")")
  add(type(WildCHUDDB) == "table" and type(db) == "table" and "ok" or "fail", "saved settings", type(db) == "table" and tostring(CLASS) or "not loaded")
  add(type(C) == "table" and type(MODES) == "table" and "ok" or "fail", "class file", tostring(CLASS or "unknown"))
  local mspec = MODES and MODES[hud.modeKey or ""]
  add(mspec and "ok" or "warn", "current spec", mspec and T(mspec.label) or tostring(hud.modeKey or "none"))
  local nknown = 0
  for _ in pairs(known) do nknown = nknown + 1 end
  add(nknown > 0 and "ok" or "warn", "spells known", nknown .. " found")
  add(type(hud.share) == "table" and type(hud.share.export) == "function" and type(hud.share.import) == "function"
    and type(hud.share.backup) == "function" and type(hud.share.restore) == "function" and "ok" or "fail",
    "layout and backup", "ready")
  add(hud.edit and hud.sideFrame and hud.sideUpdate and "ok" or "fail", "edit and proc bar",
    (hud.edit and hud.sideFrame) and "ready" or "not built")
  add(icon and tostring(icon):find("WildCHUD_Icon", 1, true) and "ok" or "warn", "addon icon", tostring(icon or "missing"))
  add(type(WildCHUDSADB) == "table" and "ok" or "warn", "SpellActivationOverlay settings",
    type(WildCHUDSADB) == "table" and "loaded" or "not saved yet")
  add(type(SpellActivationOverlay_OnLoad) == "function" and _G.SpellActivationOverlayAddonFrame and "ok" or "warn",
    "SpellActivationOverlay", type(SpellActivationOverlay_OnLoad) == "function" and "loaded" or "not loaded")
  local extSao = _G.WildCHUDSAOExternal
  if extSao then add("warn", "SpellActivationOverlay provider", extSao .. " is also loaded; WildCHUD built-in copy is off")
  else add("ok", "SpellActivationOverlay provider", "WildCHUD built-in copy active") end
  if isLoaded("CHUD") or isLoaded("ClassHUD") then
    add("fail", "addon conflict", "CHUD is also loaded. Disable it.")
  else
    add("ok", "addon conflict", "no CHUD or ClassHUD loaded")
  end
  if C.standalone and isLoaded(C.standalone) then add("warn", "standalone HUD", C.standalone .. " is loaded")
  else add("ok", "standalone HUD", "overlap check clear") end
  add(hud.minimapButton and hud.minimapButton:IsShown() and "ok" or "warn", "minimap button",
    hud.minimapButton and (hud.minimapButton:IsShown() and "shown" or "hidden") or "not made")
  if type(RegisterStateDriver) == "function" then add("ok", "click-to-cast support", "available")
  else add("warn", "click-to-cast support", "missing RegisterStateDriver") end
  local lang = db and (db.lang or LOC.lang or "en")
  if lang == "en" or (LOC.LOCALES and LOC.LOCALES[lang]) then add("ok", "language", tostring(lang))
  else add("warn", "language", tostring(lang) .. " locale missing; English shown") end
  return lines, nok, nwarn, nfail
end

-- The box shows the whole code, wrapped, already selected, so Ctrl+C / Ctrl+V is the whole job. Sized for the
-- largest code there can be (every spec freehand, every icon placed, hidden and added, every part moved). 0.3.19, his:
-- "no make the box fit the largest code": that code is 1,434 characters (dev\share_fit.py, through wowmock); Druid HUD's
-- 400 x 424 window had been sized for 1,000, and Warrior's utility row and added icons outgrew it. At 560 wide it wraps
-- to about 21 lines of chat font in a 348 px box, with 15% to spare for the client measuring text differently.
-- Shaman HUD 0.1.2 (dev\share_fit.py, the same measure): its largest code is 1,074 characters, 15 lines, 60% of this
-- box; 0.1.1's 882 filled 88% of the old 400 x 424 one, past the 85% line. 0.1.3 (Clearcasting, SS Mana): 1,142, 16
-- lines, 64%.
-- 2.4.0 (2026-10-09 [A]): facts only this file's locals hold, for WildCHUD_Debug.lua's vitals (/chud debug,
-- /wchuddebug). The vitals live in that file, loaded first, so a broken main file cannot take them with it.
function hud.debugFacts()
  local n = 0
  for _ in pairs(known) do n = n + 1 end
  return {
    version = VERSION,
    mirrors = hud.mirStatus(),
    detection = C.forms and ("resto %s, %d spells known, mana regen %s"):format(C.isHealer(db, known) and "yes" or "no", n,   -- Druid HUD's
      regen.ticking and "in 2-second ticks" or (regen.gainAt and "continuous" or "not seen yet"))
      or ("spec %s (menu %s, talent points %s), %d spells known"):format(tostring(currentModeKey()),
      tostring(db and db.spec), hud.specText(), n),
  }
end

function S.dialog(mode)
  local d = S.frame
  if not d then
    d = CreateFrame("Frame", "WildCHUDShare", UIParent, "BasicFrameTemplateWithInset")
    d:SetSize(560, 484)   -- 0.3.19: was 400 x 424
    d:SetPoint("CENTER", UIParent, "CENTER", 0, 130)   -- 0.3.19: 30 lower, so its top edge stays where it was
    d:SetClampedToScreen(true)
    d:SetFrameStrata("FULLSCREEN_DIALOG")
    d:EnableMouse(true)
    d.title = d:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    d.title:SetPoint("TOP", d, "TOP", 0, -5)
    d.hint = d:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    d.hint:SetPoint("TOPLEFT", d, "TOPLEFT", 18, -34)
    d.hint:SetWidth(524); d.hint:SetJustifyH("LEFT")
    -- a dark well with a thin edge, the text box filling it
    d.well = CreateFrame("Frame", nil, d)
    d.well:SetPoint("TOPLEFT", d, "TOPLEFT", 16, -64)
    d.well:SetPoint("TOPRIGHT", d, "TOPRIGHT", -16, -64)
    d.well:SetHeight(360)   -- 0.3.19: was 300
    local edge = d.well:CreateTexture(nil, "BACKGROUND")
    edge:SetAllPoints(); edge:SetColorTexture(0.45, 0.4, 0.3, 0.9)
    local bg = d.well:CreateTexture(nil, "BORDER")
    bg:SetPoint("TOPLEFT", 1, -1); bg:SetPoint("BOTTOMRIGHT", -1, 1); bg:SetColorTexture(0, 0, 0, 0.85)
    d.box = CreateFrame("EditBox", nil, d.well)
    d.box:SetMultiLine(true)
    d.box:SetFontObject("ChatFontNormal")
    d.box:SetPoint("TOPLEFT", d.well, "TOPLEFT", 8, -6)
    d.box:SetPoint("BOTTOMRIGHT", d.well, "BOTTOMRIGHT", -8, 6)
    d.box:SetAutoFocus(false)
    d.box:SetScript("OnEscapePressed", function() d:Hide() end)
    d.box:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
    d.well:EnableMouse(true)
    d.well:SetScript("OnMouseDown", function() d.box:SetFocus() end)
    d.msg = d:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    d.msg:SetPoint("TOPLEFT", d.well, "BOTTOMLEFT", 2, -8)
    d.msg:SetWidth(240); d.msg:SetJustifyH("LEFT")
    d.ok = CreateFrame("Button", nil, d, "UIPanelButtonTemplate")
    d.ok:SetSize(100, 22)
    d.ok:SetPoint("BOTTOMRIGHT", d, "BOTTOMRIGHT", -16, 12)
    d.ok:SetScript("OnClick", function()
      if d.mode == "restore" then
        local ok, why = S.restore(d.box:GetText())
        if ok then
          d:Hide(); refreshMenu()
          say(T("settings restored. Reload (/reload) if a SpellActivationOverlay option looks unchanged."))
        else
          d.msg:SetText("|cffff5050" .. T("Not restored: %s."):format(T(why or "invalid code")) .. "|r")
        end
        return
      end
      if d.mode ~= "import" then d:Hide(); return end
      local ok, why = S.import(d.box:GetText())
      if ok then d:Hide(); refreshMenu() else d.msg:SetText("|cffff5050" .. T("Not imported: %s."):format(T(why)) .. "|r") end
    end)
    if UISpecialFrames then table.insert(UISpecialFrames, "WildCHUDShare") end
    S.frame = d
  end
  d.mode = mode
  d.msg:SetText("")
  if mode == "import" then
    LOC.fix(d.title, "Import a layout")
    LOC.fix(d.hint, "Paste a WildCHUD code (Ctrl+V). It sets the layout only; your look and settings stay as they are.")
    d.box:SetText("")
    LOC.fix(d.ok, "Import")
  elseif mode == "backup" then
    LOC.fix(d.title, "Back up settings")
    LOC.fix(d.hint, "Copy this code (Ctrl+C) and keep it safe. It holds all WildCHUD settings for every class, plus SpellActivationOverlay options.")
    d.box:SetText(S.backup())
    LOC.fix(d.ok, "Done")
  elseif mode == "restore" then
    LOC.fix(d.title, "Restore settings")
    LOC.fix(d.hint, "Paste a WildCHUD backup code (Ctrl+V). It replaces all WildCHUD settings for every class.")
    d.box:SetText("")
    LOC.fix(d.ok, "Restore")
  else
    LOC.fix(d.title, "Export your layout")
    LOC.fix(d.hint, C.forms and "Copy the code (Ctrl+C) and share it. It holds every form's layout, as set in edit mode."
      or "Copy the code (Ctrl+C) and share it. It holds the HUD's layout, as set in edit mode.")   -- 0.3.18, his wording
    d.box:SetText(S.export())
    LOC.fix(d.ok, "Done")
  end
  d:Show()
  d.box:SetFocus()
  d.box:HighlightText()
end

-- 2.4.0 (2026-10-08 [A]): the tabbed menu. Its settings: db.formShown.

local function buildMenu()
  local m = CreateFrame("Frame", "WildCHUDMenu", UIParent, "BasicFrameTemplateWithInset")
  -- WildCHUD 0.2.6: the settings live in a scrolling page. The menu never grows taller than the screen,
  -- so every option stays reachable on small screens and at high UI scale.
  local uiH = (UIParent and UIParent:GetHeight()) or 768
  m:SetSize(448, math.max(380, math.min(700, uiH - 80)))
  m:SetPoint("CENTER", UIParent, "CENTER", 0, 60)
  m:SetFrameStrata("DIALOG")
  m:SetMovable(true); m:EnableMouse(true); m:SetClampedToScreen(true)
  m:RegisterForDrag("LeftButton")
  m:SetScript("OnDragStart", m.StartMoving)
  m:SetScript("OnDragStop", m.StopMovingOrSizing)
  if UISpecialFrames then table.insert(UISpecialFrames, "WildCHUDMenu") end
  m.title = m:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  m.title:SetPoint("TOP", m, "TOP", 0, -5)
  m.title:SetText("WildCHUD " .. VERSION)
  m.logo = m:CreateTexture(nil, "ARTWORK")   -- WildCHUD 0.2.5: addon icon in the menu header
  m.logo:SetSize(24, 24)
  m.logo:SetPoint("TOPLEFT", m, "TOPLEFT", 12, -4)
  m.logo:SetTexture(MEDIA .. "WildCHUD_Icon.tga")
  local function newScroll(suffix)
    local sf = CreateFrame("ScrollFrame", "WildCHUDMenu" .. suffix .. "Scroll", m, "UIPanelScrollFrameTemplate")
    sf:SetPoint("TOPLEFT", m, "TOPLEFT", 8, -64)
    sf:SetPoint("BOTTOMRIGHT", m, "BOTTOMRIGHT", -26, 58)
    local child = CreateFrame("Frame", nil, sf)
    child:SetWidth(408)
    sf:SetScrollChild(child)
    return sf, child
  end
  m.scroll, m.scrollChild = newScroll("General")
  m.scrollSwing, m.scrollSwingChild = newScroll("Swing")
  m.scrollCast, m.scrollCastChild = newScroll("Cast")
  m.tabBtns = {}
  local function showTab(name)
    local map = { general = m.scroll, swing = m.scrollSwing, cast = m.scrollCast }
    for k, sf in pairs(map) do
      if k == name then sf:Show() else sf:Hide() end
      if sf.SetVerticalScroll then sf:SetVerticalScroll(0) end
      if sf.UpdateScrollChildRect then sf:UpdateScrollChildRect() end
    end
    m.tab = name
    for k, b in pairs(m.tabBtns) do
      local fs = b.GetFontString and b:GetFontString()
      if fs and fs.SetTextColor then
        if k == name then fs:SetTextColor(1, 0.82, 0) else fs:SetTextColor(0.8, 0.8, 0.8) end
      end
    end
  end
  m.showTab = showTab
  for i, def in ipairs({ { "general", "General" }, { "swing", "Swing timer" }, { "cast", "Cast bars" } }) do
    local b = CreateFrame("Button", nil, m, "UIPanelButtonTemplate")
    b:SetSize(i == 1 and 104 or 122, 22)
    b:SetPoint("TOPLEFT", m, "TOPLEFT", i == 1 and 16 or (i == 2 and 124 or 250), -34)
    LOC.fix(b, def[2])
    b:SetScript("OnClick", function() showTab(def[1]) end)
    m.tabBtns[def[1]] = b
  end

  local page, y   -- the page being built and its cursor
  -- 0.2.34: every setting carries a hover tooltip that says what it does.
  local TIPS = {
    ["Show HUD always (off: only in combat)"] = "Show the HUD out of combat too. When off, the HUD appears only in combat.",
    ["Fade when idle (auto with QuietHUD)"] = "Fade the HUD when you are idle. Auto follows QuietHUD.",
    ["PallyPower assignments (auto)"] = "Use your PallyPower aura and blessing assignments for the paladin reminders.",
    ["Track Clearcasting procs"] = "Show the Clearcasting tracker and its proc icon when Clearcasting is up.",
    ["Shift cost marks on mana"] = "Show marks on the mana bar for the mana that shifting costs.",
    ["Caster HUD"] = "Pick the caster display: Auto, Caster, Resto or Balance.",
    ["Spec"] = "Pick the spec or form display. Auto follows your talents.",
    ["Language"] = "Pick the language of the WildCHUD text.",
    ["Theme"] = "Pick the look of the WildCHUD bars and icons.",
    ["Combo points"] = "Pick the shape used for combo points.",
    ["Animate Wildshape"] = "Animate the Wildshape theme when you change form.",
    ["Floating combo points"] = "Show combo points above your target's nameplate.",
    ["Green"] = "Use a green health bar. Off uses the red health color.",
    ["Show Health Bar"] = "Show the health bar in every spec or form.",
    ["Show Resource Bar"] = "Show the mana, rage or energy bar in every spec or form.",
    ["Show form name"] = "Show your current form name above the bars.",
    ["Show spec name"] = "Show your current spec name above the bars.",
    ["Show Utility Row"] = "Show the extra row of utility spells.",
    ["Proc and debuff bar"] = "Show the movable bar of short procs and talent-learned debuffs.",
    ["Stance / aura bar"] = "Show the movable bar of stances, forms and auras you can click.",
    ["Show minimap button"] = "Show the minimap button that opens this menu.",
    ["Top row"] = "Click the icons in the top row to cast them.",
    ["Bottom row"] = "Click the icons in the bottom row to cast them.",
    ["Utility row"] = "Click the icons in the utility row to cast them.",
    ["Lock"] = "Lock the HUD in place. When off, drag the HUD to move it.",
    ["Edit"] = "Open edit mode to move the bars and rows, hide icons and change their layout.",
    ["Export"] = "Copy a share code of your layout to the clipboard.",
    ["Import"] = "Paste a share code to load a layout.",
    ["Backup settings"] = "Copy a code of all your WildCHUD settings to the clipboard.",
    ["Restore settings"] = "Paste a settings backup code to restore your settings.",
    ["Reset all"] = "Reset every WildCHUD setting to its default value.",
  }
  local SWING_TIPS = {
    ["Swing timer"] = "Turn the swing timer bars on or off.",
    ["Main hand"] = "Main-hand swing bar: show or hide it here; the color button sets its bar color.",
    ["Off hand"] = "Off-hand swing bar: show or hide it here; the color button sets its bar color.",
    ["Ranged"] = "Ranged swing bar: show or hide it here; the color button sets its bar color. For hunters this is the Auto Shot bar; for mages, priests and warlocks it is the wand Shoot bar.",
    ["Target"] = "Target swing bar: show or hide it here; the color button sets its bar color.",
    ["Target off hand"] = "Show the target's off-hand swing bar when the target dual-wields.",
    ["Left text"] = "Show the bar name on the left side of each swing bar.",
    ["Right text"] = "Show the time remaining on the right side of each swing bar.",
    ["Sparks"] = "Show the moving spark on the swing bars.",
    ["Fill from empty"] = "Fill each swing bar from empty toward the next swing. Off drains the bar toward the swing.",
    ["Border"] = "Show a border around the swing bars.",
    ["Bar texture"] = "Bar texture used for the swing timer bars.",
    ["Border style"] = "Border texture used when Border is on.",
    ["Target off"] = "Color of the target's off-hand swing bar.",
    ["Main text"] = "Text color of the main-hand swing bar.",
    ["Off text"] = "Text color of the off-hand swing bar.",
    ["Target text"] = "Text color of the target swing bar.",
    ["Combined main/off bar"] = "Draw the off-hand swing on the main-hand bar with a second spark.",
    ["Partial off-hand timer"] = "Let the off-hand bar keep moving at a partial rate while you are not attacking.",
    ["One-handing"] = "Show the swing bar when you have one one-handed weapon.",
    ["Dual-wielding"] = "Show both swing bars when you have two one-handed weapons.",
    ["Two-handing"] = "Show the swing bar when you use a two-handed weapon.",
    ["Swing error pushback"] = "Push the swing bar back when the game reports a range, facing or line of sight error.",
    ["Fade when idle"] = "Hide the swing bars when you are idle out of combat.",
    ["Queued colors"] = "Color the swing bar while a queued ability (Heroic Strike, Cleave, Maul or Raptor Strike) waits for the swing.",
    ["Cleave colors"] = "Use separate colors for a queued Cleave.",
    ["Advanced speed scaling"] = "Keep the swing bar smooth when your attack speed changes from haste or a parry.",
    ["Font"] = "Font used for the swing timer text.",
    ["Slam delay"] = "Show the Slam delay window at the end of the main-hand swing; the slider sets its length in milliseconds.",
    ["Slam GCD spark"] = "Show a spark 1.5 seconds before the swing where a Slam global cooldown falls.",
    ["Slam one-hand"] = "Also show Slam markers while one-handing.",
    ["Slam marker"] = "Color of the Slam delay window and GCD spark.",
    ["Seal twist marker"] = "Show a marker at the seal twist timing on the main-hand bar.",
    ["Seal twist GCD marker"] = "Show a marker at the global cooldown timing on the main-hand bar.",
    ["Twist"] = "Color of the seal twist marker.",
    ["GCD"] = "Color of the seal twist global cooldown marker.",
    ["One-bar mode"] = "Show the shot as one bar that fills from left to right over the full shot cycle.",
    ["Show shot text"] = "Show the time remaining on the shot bar.",
    ["Auto Shot delay timer"] = "Show the extra 0.5 second delay when Auto Shot fails to start, such as when you move.",
    ["Shoot delay timer"] = "Show the extra 0.5 second delay when wand Shoot fails to start, such as when you move.",
    ["Stand-still zone"] = "Show a zone at the end of the shot bar. Stand still inside the zone so Auto Shot or wand Shoot is not delayed.",
    ["Shot cooldown"] = "Shot bar color while the shot is on cooldown.",
    ["Shot cast"] = "Shot bar color while the shot is casting.",
    ["Shot zone"] = "Color of the stand-still zone.",
    ["Cast clip bar"] = "Show a small bar under the swing bars while you cast Steady Shot, Aimed Shot or Multi-Shot. It turns green when the cast finishes before the next Auto Shot and red when the cast delays Auto Shot.",
    ["Cast color"] = "Base color of the cast clip bar when there is no verdict yet. The bar turns green when the cast is safe and red when it clips.",
    ["Shield Block bar"] = "Show a small blue bar under the swing bars with the time left on your Shield Block.",
    ["Shield Block"] = "Color of the Shield Block bar.",
    ["Slice & Dice bar"] = "Show a small bar under the swing bars with the time left on your Slice and Dice. It flashes in the last 4 seconds.",
    ["Slice & Dice"] = "Color of the Slice and Dice bar.",
    ["Energy tick bar"] = "Show a small bar beside the main-hand bar that runs down to your next 2 second energy tick.",
    ["Energy tick"] = "Color of the energy tick bar.",
    ["Weave assist"] = "Show a marker on the main-hand bar where a spell cast fits before your next swing, and a moving spark while you cast a spell. The spark turns red when the cast delays the swing.",
    ["Windfury ICD bar"] = "Show a small bar at the right end of the main-hand bar with the time left on your Windfury Weapon internal cooldown: red, orange, then green when ready.",
    ["Maul colors"] = "Color the main-hand swing bar while Maul is queued.",
    ["Raptor Strike colors"] = "Color the main-hand swing bar while Raptor Strike is queued.",
    ["Maul"] = "Color of the main-hand swing bar while Maul is queued.",
    ["Maul text"] = "Text color while Maul is queued.",
    ["Raptor Strike"] = "Color of the main-hand swing bar while Raptor Strike is queued.",
    ["Raptor text"] = "Text color while Raptor Strike is queued.",
    ["Heroic main"] = "Color of the main-hand swing bar while Heroic Strike is queued.",
    ["Heroic off"] = "Color of the off-hand swing bar while Heroic Strike is queued.",
    ["Cleave main"] = "Color of the main-hand swing bar while Cleave is queued.",
    ["Cleave off"] = "Color of the off-hand swing bar while Cleave is queued.",
    ["Queued text"] = "Text color while Heroic Strike is queued.",
    ["Cleave text"] = "Text color while Cleave is queued.",
  }
  local CAST_TIPS = {
    ["Cast bar"] = "Turn the cast bars on or off.",
    ["Target"] = "Show your target's cast bar.",
    ["Focus"] = "Show your focus target's cast bar; the color button sets its bar color.",
    ["Pet"] = "Show your pet's cast bar; the color button sets its bar color.",
    ["Icon"] = "Show the spell icon beside the cast bar.",
    ["Hide Blizzard bars"] = "Hide Blizzard's own cast bars while WildCHUD's cast bars are on.",
    ["Spark"] = "Show the moving spark on the cast bar.",
    ["Rainbow"] = "Cycle the cast bar through rainbow colors.",
    ["Shield"] = "Show a shield around casts that cannot be interrupted.",
    ["Class color"] = "Color your own cast bar with your class color.",
    ["Show tenths"] = "Show the cast timer with one decimal place.",
    ["Cut long names"] = "Shorten long spell names so they fit inside the cast bar.",
    ["Icon matches bar height"] = "Make the cast bar icon square, as tall as the bar.",
    ["Channel ticks"] = "Show tick marks on channeled spells.",
    ["Hide timer while channeling"] = "Hide the cast timer while you are channeling.",
    ["Show pushback"] = "Show a mark and the time lost when a cast is pushed back.",
    ["Show cast target"] = "Show the name of the unit the cast is aimed at.",
    ["Highlight casts at you"] = "Highlight enemy casts that target you.",
    ["Flash interrupted / failed"] = "Flash the bar when a cast is interrupted or fails.",
    ["Flash success"] = "Flash the bar when a cast succeeds.",
    ["Success icon"] = "Show the spell icon when a cast succeeds.",
    ["Latency zone"] = "Show the latency zone at the end of your cast bar.",
    ["Spell school colors"] = "Color each cast bar by the spell's school.",
    ["Change texture by school"] = "Use a different bar texture for each spell school.",
    ["Bar texture"] = "Bar texture used for the cast bars.",
    ["Icon side"] = "Side of the cast bar where the icon is shown.",
    ["Timer format"] = "How the cast timer is written.",
    ["Font"] = "Font used for the cast bar text.",
    ["Background"] = "Color of the cast bar background.",
    ["Your cast"] = "Color of your own cast bar.",
    ["Target/Focus"] = "Color of your target's cast bar.",
    ["Can't interrupt"] = "Color of casts that cannot be interrupted.",
    ["Text"] = "Color of the cast bar text.",
    ["Tick"] = "Color of the channel tick marks.",
    ["Important"] = "Color of important casts that are not aimed at you.",
    ["Queue"] = "Color of the queue window at the end of the cast bar.",
    ["Latency"] = "Color of the latency zone.",
    ["Success"] = "Color of the success flash.",
    ["Physical"] = "Color of Physical school casts when Spell school colors is on.",
    ["Holy"] = "Color of Holy school casts when Spell school colors is on.",
    ["Fire"] = "Color of Fire school casts when Spell school colors is on.",
    ["Nature"] = "Color of Nature school casts when Spell school colors is on.",
    ["Frost"] = "Color of Frost school casts when Spell school colors is on.",
    ["Shadow"] = "Color of Shadow school casts when Spell school colors is on.",
    ["Arcane"] = "Color of Arcane school casts when Spell school colors is on.",
  }
  local SLIDER_TIPS = {
    scale = "Size of the whole HUD.",
    vertical = "Vertical spacing between the HUD rows: 0% is tight, 100% is the stock spacing.",
    ["gap top"] = "Space between the icons in the top row.",
    ["gap bottom"] = "Space between the icons in the bottom row.",
    ["gap util"] = "Space between the icons in the utility row.",
    opacity = "Opacity of the HUD, as a percent.",
    swingwidth = "Width of the swing timer bars.",
    swingheight = "Height of the swing timer bars.",
    swinggap = "Space between the swing timer bars.",
    swingfont = "Font size of the swing timer text.",
    swingopacity = "Opacity of the swing timer bars, as a percent.",
    swingbackalpha = "Opacity of the dark background behind the swing bars.",
    swingtargetwidth = "Width of the target swing bar.",
    swingtargetheight = "Height of the target swing bar.",
    swingtargetfont = "Font size of the target swing bar text.",
    swingtargetalpha = "Opacity of the target swing bar.",
    swingslamdelay = "Length of the Slam delay window at the end of the main-hand swing, in milliseconds.",
    swingpaloff = "How far the paladin markers extend above and below the bar.",
    swingcombatalpha = "Opacity of the swing bars while in combat.",
    swingooc = "Opacity of the swing bars out of combat.",
    castwidth = "Width of the cast bars.",
    castheight = "Height of the cast bars.",
    casttext = "Font size of the cast bar text.",
    casticonwidth = "Width of the cast bar icon.",
    casticonheight = "Height of the cast bar icon.",
    casticonx = "Horizontal offset of the cast bar icon.",
    casticony = "Vertical offset of the cast bar icon.",
    castopacity = "Opacity of the cast bars, as a percent.",
    castcombatalpha = "Opacity of the cast bars while in combat.",
    castqueue = "How long before the end of a cast the bar changes to the queue color.",
  }
  local tips = TIPS
  local function tipText(key)
    if type(key) ~= "string" then return nil end
    local t = SLIDER_TIPS[key] or tips[key] or TIPS[key] or SWING_TIPS[key] or CAST_TIPS[key]
    if t then return t end
    local school = key:match("^(%a+) texture$")
    if school then return "Texture used for " .. school:lower() .. " casts when Change texture by school is on." end
  end
  local function tipOn(frame, key, title)
    local tip = tipText(key)
    if not frame or not tip then return end
    if frame.SetMotionScriptsWhileDisabled then frame:SetMotionScriptsWhileDisabled(true) end
    frame:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      if title and title ~= "" then
        GameTooltip:AddLine(T(title), 1, 1, 1)
        GameTooltip:AddLine(T(tip), 0.9, 0.9, 0.9, 1, true)
      else
        GameTooltip:SetText(T(tip), 1, 1, 1, 1, true)
      end
      GameTooltip:Show()
    end)
    frame:SetScript("OnLeave", function() GameTooltip:Hide() end)
  end
  local function heading(text)
    local h = page:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    h:SetPoint("TOPLEFT", page, "TOPLEFT", 18, y)
    LOC.fix(h, text)
    y = y - 20
    return h
  end
  local function check(text, onClick, x)
    local c = CreateFrame("CheckButton", nil, page, "UICheckButtonTemplate")
    c:SetSize(24, 24)
    c:SetPoint("TOPLEFT", page, "TOPLEFT", x or 16, y)
    c.label = c:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    c.label:SetPoint("LEFT", c, "RIGHT", 4, 0)
    LOC.fix(c.label, text)
    c:SetScript("OnClick", function(self) onClick(self:GetChecked() and true or false) end)
    tipOn(c, text); tipOn(c.label, text)
    if not x then y = y - 26 end
    return c
  end
  -- A label on the left, Blizzard's dropdown on the right (Gold Ledger's pattern, proven on Forever).
  local function dropdown(text, list, get, set)
    local l = page:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    l:SetPoint("TOPLEFT", page, "TOPLEFT", 18, y - 6)
    LOC.fix(l, text)
    local dd = CreateFrame("DropdownButton", nil, page, "WowStyle1DropdownTemplate")
    dd:SetWidth(190)
    dd:SetPoint("TOPRIGHT", page, "TOPRIGHT", -18, y)
    dd:SetupMenu(function(_, root)
      for _, c in ipairs(list) do
        root:CreateRadio(T(c[2]), function(v) return get() == v end, function(v) set(v); refreshMenu() end, c[1])
      end
    end)
    dd.label = l
    tipOn(dd, text); tipOn(l, text)
    y = y - 32
    return dd
  end
  local function button(text, w, onClick)
    local b = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
    b:SetSize(w, 22)
    b:SetPoint("TOP", page, "TOP", 0, y)
    LOC.fix(b, text)
    b:SetScript("OnClick", onClick)
    tipOn(b, text, text)
    y = y - 28
    return b
  end
  local function styleRefresh()
    if hud.wstUpdate then pcall(hud.wstUpdate) end
    if hud.castBarsUpdate then pcall(hud.castBarsUpdate) end
  end
  local function styleFlag(key, value)
    db[key] = value
    styleRefresh()
  end
  local function colorButton(text, key, def, alpha, x)
    local b = CreateFrame("Button", nil, page, "BackdropTemplate")
    b:SetSize(20, 20)
    b:SetPoint("TOPLEFT", page, "TOPLEFT", x or 16, y - 2)
    b:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    b.label = page:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    b.label:SetPoint("LEFT", b, "RIGHT", 4, 0)
    LOC.fix(b.label, text)
    tipOn(b, text, text); tipOn(b.label, text, text)
    function b.paint()
      local c = type(db[key]) == "table" and db[key] or def
      b:SetBackdropColor(c[1] or 1, c[2] or 1, c[3] or 1, alpha and (c[4] or 1) or 1)
      b:SetBackdropBorderColor(0.75, 0.75, 0.75, 1)
    end
    b.paint()
    m.colorBtns = m.colorBtns or {}
    m.colorBtns[#m.colorBtns + 1] = b
    b:SetScript("OnClick", function()
      local c = type(db[key]) == "table" and db[key] or def
      local r, g, bb, a = c[1] or 1, c[2] or 1, c[3] or 1, c[4] or 1
      local function apply(restore)
        local nr, ng, nb, na
        if restore then
          nr, ng, nb, na = restore.r, restore.g, restore.b, restore.a
        else
          nr, ng, nb = ColorPickerFrame:GetColorRGB()
          na = alpha and (ColorPickerFrame.GetColorAlpha and ColorPickerFrame:GetColorAlpha()
            or (OpacitySliderFrame and 1 - OpacitySliderFrame:GetValue())) or 1
        end
        db[key] = { nr, ng, nb, na or 1 }
        -- Repaint every swatch: two controls can share one color key (hunter Ranged and Shot cooldown).
        for _, cb in ipairs(m.colorBtns or {}) do cb.paint() end
        styleRefresh()
      end
      local prev = { r = r, g = g, b = bb, a = a }
      if ColorPickerFrame.SetupColorPickerAndShow then
        ColorPickerFrame:SetupColorPickerAndShow({
          r = r, g = g, b = bb, opacity = a, hasOpacity = alpha and true or false,
          swatchFunc = function() apply() end,
          opacityFunc = function() apply() end,
          cancelFunc = function() apply(prev) end,
        })
      else
        ColorPickerFrame.func = function() apply() end
        ColorPickerFrame.opacityFunc = function() apply() end
        ColorPickerFrame.cancelFunc = function() apply(prev) end
        ColorPickerFrame.hasOpacity = alpha and true or false
        ColorPickerFrame.opacity = 1 - (a or 1)
        ColorPickerFrame:SetColorRGB(r, g, bb)
        ColorPickerFrame:Hide(); ColorPickerFrame:Show()
      end
    end)
    return b
  end
  local function newPage()
    page = m.scrollChild
    y = -6
    m.pages[#m.pages + 1] = page
    return page
  end
  m.pages = {}

  newPage()
  m.always = check("Show HUD always (off: only in combat)", function(v) quietly("always " .. (v and "on" or "off")) end)
  m.idleFade = check("Fade when idle (auto with QuietHUD)", function(v) quietly("idlefade " .. (v and "on" or "off")) end)
  -- Paladin HUD 0.1.3: PallyPower (hud.pp); the same /chud pallypower commands. A class file's C.pallypower.
  if C.pallypower then
    m.ppAssign = check("PallyPower assignments (auto)", function(v) quietly("pallypower assign " .. (v and "on" or "off")) end)
  end
  -- WildCHUD 0.1.0 (Druid): Druid HUD's order, Clearcasting and the floating combo points above Health
  if C.forms and C.clearcasting then m.overlay = check("Track Clearcasting procs", function(v) quietly("overlay " .. (v and "on" or "off")) end) end
  -- Druid HUD 2.4.6: combo points over the target's nameplate (the same /chud pips)
  if C.pips then m.pips = check("Floating combo points", function(v) quietly("pips " .. (v and "on" or "off")) end) end
  -- 2.4.6, his: a "Show Health Bar" check box (the same /chud health; edit mode hides it in one form)
  -- WildCHUD 0.1.2 (Druid HUD 2.4.9), Korbraga's asks (2026-11-08): Green on the health row; the name; the druid's energy and shift marks
  m.hpGreen = check("Green", function(v) quietly("healthcolor " .. (v and "green" or "red")) end, 170)
  m.health = check("Show Health Bar", function(v) quietly("health " .. (v and "on" or "off")) end)
  -- 2026-12-01 [B]: Compact beside Show Resource Bar, as Green sits beside Show Health Bar (the menu is no taller;
  -- the longest label on that line, English, ends at 159). The same /chud compact.
  m.compact = check("Compact", function(v) quietly("compact " .. (v and "on" or "off")) end, 170)
  m.compact:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(theme.wildshape and T("Compact isn't offered in the Wildshape theme: Scale makes the HUD smaller.")
      or T("Names off and the rows drawn in, spaced for your theme. Vertical spacing, Icon spacing and Nametags wait while it's on."), 1, 1, 1, 1, true)
    GameTooltip:Show()
  end)
  m.compact:SetScript("OnLeave", function() GameTooltip:Hide() end)
  m.compact.label:SetScript("OnEnter", m.compact:GetScript("OnEnter"))
  m.compact.label:SetScript("OnLeave", function() GameTooltip:Hide() end)
  -- 2026-11-29 [B]: the resource bar in every spec (the same /chud power; edit mode hides it in one spec)
  m.power = check("Show Resource Bar", function(v) quietly("power " .. (v and "on" or "off")) end)
  m.formName = check(C.forms and "Show form name" or "Show spec name", function(v) quietly("formname " .. (v and "on" or "off")) end)
  if C.forms then
  m.energyAll = check("Show energy in every form", function(v) quietly("energy " .. (v and "on" or "off")) end)
  m.energyAll:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(T("Energy under the mana bar out of Cat Form, Bear Form included."), 1, 1, 1, 1, true)
    GameTooltip:Show()
  end)
  m.energyAll:SetScript("OnLeave", function() GameTooltip:Hide() end)
  m.energyAll.label:SetScript("OnEnter", m.energyAll:GetScript("OnEnter"))
  m.energyAll.label:SetScript("OnLeave", function() GameTooltip:Hide() end)
  m.shiftMarks = check("Shift cost marks on mana", function(v) quietly("shiftmarks " .. (v and "on" or "off")) end)
  end
  -- 0.3.0: the utility row, every spec (the same /chud utility; edit mode hides it in one spec)
  if not C.NO_UTIL then m.util = check("Show Utility Row", function(v) quietly("utility " .. (v and "on" or "off")) end) end
  -- Personal addition: the extra proc and passive-debuff bar (the same /chud side)
  m.side = check("Proc and debuff bar", function(v) quietly("side " .. (v and "on" or "off")) end)

  if hud.stance and hud.stance.supported and hud.stance.supported() then   -- WildCHUD 0.2.16
    m.stance = check("Stance / aura bar", function(v) quietly("stance " .. (v and "on" or "off")) end)
  end
  m.minimap = check("Show minimap button", function(v) quietly("minimap " .. (v and "on" or "off")) end)
  -- 0.1.3: Druid HUD's box (the same /chud overlay): the brackets, or Plain's icon
  if C.clearcasting and not C.forms then m.overlay = check("Track Clearcasting procs", function(v) quietly("overlay " .. (v and "on" or "off")) end) end
  -- Personal addition: click-to-cast buttons on/off for each icon row (the same /chud click top|bottom|util on|off).
  heading("Clickable buttons")
  m.clickTop = check("Top row", function(v) quietly("click top " .. (v and "on" or "off")) end, 16)
  m.clickTop.piece = "top"
  m.clickBottom = check("Bottom row", function(v) quietly("click bottom " .. (v and "on" or "off")) end, 150)
  m.clickBottom.piece = "bottom"
  y = y - 26
  if not C.NO_UTIL then
    m.clickUtil = check("Utility row", function(v) quietly("click util " .. (v and "on" or "off")) end, 16)
    m.clickUtil.piece = "util"
    y = y - 26
  end
  -- 2.4.1, his: "'Unlock' is a check button on the main menu. edit is the advanced mode." (the same /chud
  -- unlock and lock)
  -- 2.4.1, his: "lets invert unlock to lock. so its checked by default". Unticked = drag the HUD.
  m.lockBox = check("Lock", function(v) quietly(v and "lock" or "unlock") end)
  if m.lockBox.SetMotionScriptsWhileDisabled then m.lockBox:SetMotionScriptsWhileDisabled(true) end   -- tooltip on the greyed box
  local function lockTip(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    if hud.hasEditLayout() then
      GameTooltip:SetText(T(hud.EDIT_LAYOUT_MSG), 1, 1, 1, 1, true)
    else
      GameTooltip:AddLine(T("Lock"), 1, 1, 1)
      GameTooltip:AddLine(T(TIPS["Lock"]), 0.9, 0.9, 0.9, 1, true)
    end
    GameTooltip:Show()
  end
  m.lockBox:SetScript("OnEnter", lockTip)
  m.lockBox.label:SetScript("OnEnter", lockTip)
  m.lockBox:SetScript("OnLeave", function() GameTooltip:Hide() end)
  m.lockBox.label:SetScript("OnLeave", function() GameTooltip:Hide() end)
  y = y - 6
  -- 2.4.1, his: "we mirror the scale and icon spacing in the main /dhud menu and the edit feature". The same
  -- commands as edit mode's sliders, so either one moves the other (refreshMenu reads both back).
  -- 2026-11-26: col 0 or 1 is a half-width slider in that column of the line, which the caller moves past
  local function slider(lo, hi, step, cmd, fmt, cap, col)
    local x = col == 1 and 224 or 18
    local c = page:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    c:SetPoint("TOPLEFT", page, "TOPLEFT", x, y)
    local s = CreateFrame("Slider", nil, page, "UISliderTemplateWithLabels")
    s:SetPoint("TOPLEFT", page, "TOPLEFT", col == 1 and 232 or 30, y - 18)
    s:SetSize(col and 160 or 360, 16)
    s:SetMinMaxValues(lo, hi)
    s:SetValueStep(step)
    if s.SetObeyStepOnDrag then s:SetObeyStepOnDrag(true) end
    if type(s.Text) == "table" then s.Text:SetText("") end
    if type(s.Low) == "table" then s.Low:SetText(fmt:format(lo)) end
    if type(s.High) == "table" then s.High:SetText(fmt:format(hi)) end
    s.cap, s.capFmt = c, cap
    local capKey = type(cap) == "string" and (cap:match("^([^:]+)") or cap) or nil
    local tipKey = (SLIDER_TIPS[cmd] and cmd) or capKey
    tipOn(c, tipKey, capKey); tipOn(s, tipKey, capKey)
    s:SetScript("OnValueChanged", function(_, value, userInput)
      if not userInput then return end
      quietly(cmd .. " " .. math.floor(value / step + 0.5) * step)
    end)
    if not col then y = y - 50 end
    return s
  end
  if C.forms then
    -- Druid HUD 2.1.x: out of form, the Caster HUD (Auto: Resto once Swiftmend or Wild Growth is learned, Moonkin in
    -- Moonkin Form). The resto and balance commands still set the two fields one at a time.
    m.casterHud = dropdown("Caster HUD", { { "auto", "Auto" }, { "level", "Caster" }, { "healer", "Resto" }, { "balance", "Balance" } },
      function()
        if db.balance == "on" then return "balance" end
        if db.healer == "on" then return "healer" end
        if db.healer == "off" then return "level" end
        return "auto"
      end,
      function(v)
        local set = ({ auto = { "auto", "auto" }, level = { "off", "moonkin" }, healer = { "on", "moonkin" }, balance = { "auto", "on" } })[v]
        db.healer, db.balance = set[1], set[2]
        currentMode = nil; update()
      end)
  else
    -- 0.2.0: which spec's display; Auto follows the talent points (the same /chud spec)
    m.spec = dropdown("Spec", hud.SPEC_ORDER, function() return db.spec or "auto" end, function(v) quietly("spec " .. v) end)
    m.spec:SetWidth(200)   -- 0.1.3: "Auto (Beast Mastery)" whole (150 cut it, in English too; Spanish needs 200)
  end
  -- 0.1.3 (Druid HUD 2.4.10), his: "integrate a language selection like chathush did", "have it auto set to the users
  -- client language". Each language named in itself; only those this build has words for (the Locales folder).
  local langs = {}
  for _, l in ipairs(LOC.LANGS) do if l[1] == "auto" or l[1] == "en" or LOC.LOCALES[l[1]] then langs[#langs + 1] = l end end
  m.lang = dropdown("Language", langs, function() return db.lang or "auto" end, function(v) LOC.apply(v) end)
  m.lang:SetWidth(180)   -- "Auto (game language)" whole (150 cut it)
  -- 2.4.1, his: "theme moves to the menu from edit"
  m.theme = dropdown("Theme", THEME_ORDER, function() return db.theme end, function(v) quietly("theme " .. v) end)
  if hud.hasCombo then
    m.comboStyle = dropdown("Combo points", hud.COMBO_STYLES, function() return hud.comboStyleNow() end, function(v)
      db.comboStyle = v; update()
    end)
  end
  -- Druid HUD 2.3.0: Wildshape in motion (the same /chud anim; Wildshape_Anim.lua)
  if C.wildshape then m.anim = check("Animate Wildshape", function(v) quietly("anim " .. (v and "on" or "off")) end) end
  y = y - 4
  if C.NO_UTIL then
    m.scale = slider(0.5, 2.5, 0.05, "scale", "%.2f", "Scale: %.2f", 0)
    m.squeeze = slider(0, 100, 5, "vertical", "%d%%", "Vertical: %d%%", 1)   -- 2026-12-06: the druid's Vertical (below)
    y = y - 50
  else
    m.scale = slider(0.5, 2.5, 0.05, "scale", "%.2f", "Scale: %.2f")
  end
  -- 2026-11-26 [B]: one slider per icon row (his pick), two to a line under an "Icon spacing" caption: Druid HUD's
  -- menu is 732 tall and his UI scale is 1 (a 768-tall screen), so two full-width sliders would run it off the screen
  m.gapHead = page:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  m.gapHead:SetPoint("TOPLEFT", page, "TOPLEFT", 18, y); LOC.fix(m.gapHead, "Icon spacing")
  y = y - 20
  m.gapTop = slider(-10, 16, 1, "gap top", "%d", "Top row: %d", 0)
  -- 2026-12-06 [B]: Vertical spacing in the menu too, his: "we can add the vertical slider to the menu since the other
  -- two sliders are present in both menu and edit as well". The same /chud vertical as edit mode's slider, greyed in
  -- Compact; in the right column, as in edit mode, and no taller menu: beside Bottom row where a class has a utility
  -- row; on the druid (its row line full, its menu 754 tall on his 768-tall screen) beside Scale, above. (On Opacity's
  -- line, Russian "Opacity: 100%" ran past half a line.)
  if C.NO_UTIL then
    m.gapBottom = slider(-10, 16, 1, "gap bottom", "%d", "Bottom row: %d", 1)
    y = y - 50
    m.opacity = slider(10, 100, 5, "opacity", "%d%%", "Opacity: %d%%")
  else
    m.gapUtil = slider(-10, 16, 1, "gap util", "%d", "Utility row: %d", 1)
    y = y - 50
    m.gapBottom = slider(-10, 16, 1, "gap bottom", "%d", "Bottom row: %d", 0)
    m.squeeze = slider(0, 100, 5, "vertical", "%d%%", "Vertical: %d%%", 1)
    y = y - 50
    m.opacity = slider(10, 100, 5, "opacity", "%d%%", "Opacity: %d%%")
  end

  -- WildCHUD 0.2.32: swing timer and cast bar settings live on separate wider tabs.
  local mainPage, mainY = page, y
  page, y = m.scrollSwingChild, -6
  tips = SWING_TIPS
  -- 0.2.35: Hunters and wand users (Mage, Priest, Warlock) share the shot bar on the Ranged row.
  local shotClass = CLASS == "HUNTER" or CLASS == "MAGE" or CLASS == "PRIEST" or CLASS == "WARLOCK"
  local forever = type(C_SwingTimer) == "table"
  heading("Swing timer")
  m.swing = check("Swing timer", function(v) quietly("swing " .. (v and "on" or "off")) end)
  m.swingMain = check("Main hand", function(v) quietly("swing main " .. (v and "on" or "off")) end, 16)
  m.swingOff = check("Off hand", function(v) quietly("swing off " .. (v and "on" or "off")) end, 160)
  y = y - 26
  m.swingRanged = check("Ranged", function(v) quietly("swing ranged " .. (v and "on" or "off")) end, 16)
  m.swingTarget = check("Target", function(v) quietly("swing target " .. (v and "on" or "off")) end, 160)
  y = y - 26
  m.swingTargetOff = check("Target off hand", function(v) styleFlag("swingTargetOffOn", v) end, 16)
  m.swingShowLeft = check("Left text", function(v) styleFlag("swingShowLeft", v) end, 220)
  y = y - 26
  m.swingShowRight = check("Right text", function(v) styleFlag("swingShowRight", v) end, 16)
  m.swingSparks = check("Sparks", function(v) styleFlag("swingSparks", v) end, 220)
  y = y - 26
  m.swingFill = check("Fill from empty", function(v) styleFlag("swingFillEmpty", v) end, 16)
  m.swingBorder = check("Border", function(v) styleFlag("swingBorder", v) end, 160)
  y = y - 26
  m.swingW = slider(120, 600, 10, "swingwidth", "%d", "Swing width: %d", 0)
  m.swingH = slider(6, 36, 2, "swingheight", "%d", "Swing height: %d", 1)
  y = y - 50
  m.swingGap = slider(0, 20, 1, "swinggap", "%d", "Swing gap: %d", 0)
  m.swingFont = slider(6, 24, 1, "swingfont", "%d", "Swing text: %d", 1)
  y = y - 50
  m.swingAlpha = slider(15, 100, 5, "swingopacity", "%d%%", "Swing opacity: %d%%", 0)
  m.swingBackAlpha = slider(0, 100, 5, "swingbackalpha", "%d%%", "Swing background: %d%%", 1)
  y = y - 50
  m.swingStyle = dropdown("Bar texture", { { "Classic", "Classic" }, { "Plain", "Plain" }, { "Minimalist", "Minimalist" }, { "Cooldown Manager Bar", "Cooldown Manager" } },
    function() return db.swingBarStyle or "Classic" end, function(v) db.swingBarStyle = v; styleRefresh() end)
  m.swingBorderStyle = dropdown("Border style", { { "Cooldown Manager Bar", "Cooldown Manager Bar" }, { "Cooldown Manager Bar (Grey)", "Cooldown Manager Bar (Grey)" }, { "Classic Castbar", "Classic Castbar" }, { "Classic Castbar (Gold)", "Classic Castbar (Gold)" }, { "Blizzard Swing Timer", "Blizzard Swing Timer" }, { "Black Pixel Line", "Black Pixel Line" } },
    function() return db.swingBorderStyle or "Cooldown Manager Bar" end, function(v) db.swingBorderStyle = v; styleRefresh() end)
  colorButton("Main hand", "swingColorMain", { 0.1, 0.1, 0.9, 1 }, false, 16)
  colorButton("Off hand", "swingColorOff", { 0.1, 0.1, 0.9, 1 }, false, 160)
  y = y - 26
  colorButton("Ranged", shotClass and "swingColorHunterCooldown" or "swingColorRanged", { 0.95, 0.95, 0.95, 1 }, false, 16)
  colorButton("Target", "swingColorTarget", { 0.8, 0.1, 0.1, 1 }, false, 160)
  y = y - 26
  colorButton("Target off", "swingColorTargetOff", { 0.8, 0.1, 0.1, 1 }, false, 16)
  y = y - 26
  colorButton("Main text", "swingColorMainText", { 1, 1, 1, 1 }, true, 16)
  colorButton("Off text", "swingColorOffText", { 1, 1, 1, 1 }, true, 220)
  y = y - 26
  colorButton("Target text", "swingColorTargetText", { 1, 1, 1, 1 }, true, 16)
  y = y - 26

  heading("Swing timer behavior")
  m.swingCombined = check("Combined main/off bar", function(v) styleFlag("swingCombined", v) end)
  m.swingOffPartial = check("Partial off-hand timer", function(v) styleFlag("swingOffPartial", v) end, 220)
  y = y - 26
  m.swingEnableOne = check("One-handing", function(v) styleFlag("swingEnableOne", v) end, 16)
  m.swingEnableDual = check("Dual-wielding", function(v) styleFlag("swingEnableDual", v) end, 220)
  y = y - 26
  m.swingEnableTwo = check("Two-handing", function(v) styleFlag("swingEnableTwo", v) end, 16)
  m.swingErrorPushback = check("Swing error pushback", function(v) styleFlag("swingErrorPushback", v) end, 220)
  y = y - 26
  m.swingFadeIdle = check("Fade when idle", function(v) styleFlag("swingFadeIdle", v) end, 16)
  -- 0.2.34: only the classes with a queued-attack ability see its settings. The Warrior has two
  -- (Heroic Strike and Cleave), so it keeps a master switch; Maul and Raptor Strike each have one toggle.
  if CLASS == "WARRIOR" then
    m.swingQueuedColors = check("Queued colors", function(v) styleFlag("swingQueuedColors", v) end, 16)
    m.swingCleaveColors = check("Cleave colors", function(v) styleFlag("swingCleaveColors", v) end, 220)
  end
  y = y - 26
  m.swingAdvanced = check("Advanced speed scaling", function(v) styleFlag("swingAdvancedScaling", v) end, 16)
  y = y - 26
  m.swingInCombatAlpha = slider(0, 100, 5, "swingcombatalpha", "%d%%", "In combat: %d%%", 0)
  m.swingOocAlpha = slider(0, 100, 5, "swingooc", "%d%%", "Out of combat: %d%%", 1)
  y = y - 50
  m.swingFontFace = dropdown("Font", { { "Default", "Default" }, { "Arial Narrow", "Arial Narrow" }, { "Friz Quadrata", "Friz Quadrata" }, { "Friz Quadrata Bold", "Friz Quadrata Bold" }, { "Skull", "Skull" }, { "Morpheus", "Morpheus" }, { "Porky", "Porky" } },
    function() return db.swingFontFace or "Default" end, function(v) db.swingFontFace = v; styleRefresh() end)
  y = y - 4

  heading("Target swing bar")
  m.swingTw = slider(120, 600, 10, "swingtargetwidth", "%d", "Target width: %d", 0)
  m.swingTh = slider(6, 36, 2, "swingtargetheight", "%d", "Target height: %d", 1)
  y = y - 50
  m.swingTf = slider(6, 24, 1, "swingtargetfont", "%d", "Target text: %d", 0)
  m.swingTa = slider(15, 100, 5, "swingtargetalpha", "%d%%", "Target opacity: %d%%", 1)
  y = y - 50

  -- 0.2.35: Shot bar settings: Hunter Auto Shot, or the wand Shoot bar for Mage, Priest and Warlock.
  if shotClass then
    heading(CLASS == "HUNTER" and "Hunter shot bar" or "Wand shot bar")
    m.swingHunterOneBar = check("One-bar mode", function(v) styleFlag("swingHunterOneBar", v) end, 16)
    m.swingHunterText = check("Show shot text", function(v) styleFlag("swingHunterText", v) end, 160)
    y = y - 26
    m.swingHunterDelay = check(CLASS == "HUNTER" and "Auto Shot delay timer" or "Shoot delay timer", function(v) styleFlag("swingHunterDelay", v) end, 16)
    m.swingHunterZone = check("Stand-still zone", function(v) styleFlag("swingHunterZone", v) end, 190)
    y = y - 26
    colorButton("Shot cooldown", "swingColorHunterCooldown", { 0.95, 0.95, 0.95, 1 }, false, 16)
    colorButton("Shot cast", "swingColorHunterCast", { 0.85, 0.15, 0.1, 1 }, false, 140)
    colorButton("Shot zone", "swingColorHunterZone", { 0.95, 0.2, 0.15, 1 }, false, 264)
    y = y - 26
    if CLASS == "HUNTER" then
      m.swingHunterCast = check("Cast clip bar", function(v) styleFlag("swingHunterCast", v) end, 16)
      y = y - 26
      colorButton("Cast color", "swingColorClipBase", { 0.35, 0.65, 0.95, 1 }, false, 16)
      y = y - 26
    end
  end

  if CLASS == "WARRIOR" then
    heading("Warrior swing markers")
    m.swingSlamBar = check("Slam delay", function(v) styleFlag("swingSlamBar", v) end)
    m.swingSlamGCD = check("Slam GCD spark", function(v) styleFlag("swingSlamGCD", v) end, 160)
    y = y - 26
    m.swingSlamOne = check("Slam one-hand", function(v) styleFlag("swingSlamOneHand", v and true or nil) end, 16)
    colorButton("Slam marker", "swingColorSlam", { 0.9, 0.15, 0.05, 1 }, false, 160)
    y = y - 26
    m.swingSlamMs = slider(20, 500, 5, "swingslamdelay", "%d", "Slam delay: %d ms", 0)
    y = y - 50
    m.swingShieldBlock = check("Shield Block bar", function(v) styleFlag("swingShieldBlock", v) end, 16)
    colorButton("Shield Block", "swingColorShieldBlock", { 0.2, 0.55, 1.0, 0.9 }, true, 180)
    y = y - 26
  end

  if CLASS == "PALADIN" then
    heading("Paladin swing markers")
    m.swingPalaTwist = check("Seal twist marker", function(v) styleFlag("swingPalaTwist", v) end)
    m.swingPalaGCD = check("Seal twist GCD marker", function(v) styleFlag("swingPalaGCD", v) end, 220)
    y = y - 26
    colorButton("Twist", "swingColorPalaTwist", { 1, 0.996, 0.722, 1 }, false, 16)
    colorButton("GCD", "swingColorPalaGCD", { 1, 0, 0, 0.8 }, true, 220)
    y = y - 26
    m.swingPalaOffset = slider(0, 30, 1, "swingpaloff", "%d", "Paladin marker offset: %d", 0)
    y = y - 50
  end

  if CLASS == "ROGUE" then
    heading("Rogue helper bars")
    m.swingSliceDice = check("Slice & Dice bar", function(v) styleFlag("swingSliceDice", v) end, 16)
    if not forever then m.swingEnergyTick = check("Energy tick bar", function(v) styleFlag("swingEnergyTick", v) end, 200) end
    y = y - 26
    colorButton("Slice & Dice", "swingColorSlice", { 0.95, 0.82, 0.22, 0.95 }, true, 16)
    if not forever then colorButton("Energy tick", "swingColorEnergyTick", { 1.0, 0.82, 0.18, 1 }, true, 180) end
    y = y - 26
  end

  if CLASS == "DRUID" and not forever then
    heading("Druid helper bars")
    m.swingEnergyTick = check("Energy tick bar", function(v) styleFlag("swingEnergyTick", v) end, 16)
    colorButton("Energy tick", "swingColorEnergyTick", { 1.0, 0.82, 0.18, 1 }, true, 180)
    y = y - 26
  end

  if CLASS == "SHAMAN" then
    heading("Shaman weave assist")
    m.swingWeave = check("Weave assist", function(v) styleFlag("swingWeave", v) end, 16)
    m.swingWindfury = check("Windfury ICD bar", function(v) styleFlag("swingWindfury", v) end, 160)
    y = y - 26
  end

  if CLASS == "WARRIOR" then
    heading("Queued ability colors")
    colorButton("Heroic main", "swingColorQueueMH", { 0.9, 0.6, 0.1, 1 }, false, 16)
    colorButton("Heroic off", "swingColorQueueOH", { 0.9, 0.6, 0.1, 1 }, false, 220)
    y = y - 26
    colorButton("Cleave main", "swingColorCleaveMH", { 0.1, 0.8, 0.2, 1 }, false, 16)
    colorButton("Cleave off", "swingColorCleaveOH", { 0.1, 0.8, 0.2, 1 }, false, 220)
    y = y - 26
    colorButton("Queued text", "swingColorQueueText", { 1, 1, 1, 1 }, true, 16)
    colorButton("Cleave text", "swingColorCleaveText", { 1, 1, 1, 1 }, true, 220)
    y = y - 26
  elseif CLASS == "DRUID" then
    heading("Maul queuing")
    m.swingMaulColors = check("Maul colors", function(v) styleFlag("swingMaulColors", v) end)
    colorButton("Maul", "swingColorMaul", { 0.67, 0.47, 0.47, 1 }, false, 16)
    colorButton("Maul text", "swingColorMaulText", { 1, 1, 1, 1 }, true, 220)
    y = y - 26
  elseif CLASS == "HUNTER" then
    heading("Raptor Strike queuing")
    m.swingRaptorColors = check("Raptor Strike colors", function(v) styleFlag("swingRaptorColors", v) end)
    colorButton("Raptor Strike", "swingColorRaptor", { 0.67, 0.83, 0.45, 1 }, false, 16)
    colorButton("Raptor text", "swingColorRaptorText", { 1, 1, 1, 1 }, true, 220)
    y = y - 26
  end

  m.scrollSwingChild:SetHeight(math.max(10, -y + 14))
  page, y = m.scrollCastChild, -6
  tips = CAST_TIPS
  heading("Cast bar")
  m.castBar = check("Cast bar", function(v) quietly("castbar " .. (v and "on" or "off")) end)
  m.castTarget = check("Target", function(v) quietly("castbar target " .. (v and "on" or "off")) end, 16)
  m.castFocus = check("Focus", function(v) quietly("castbar focus " .. (v and "on" or "off")) end, 160)
  y = y - 26
  m.castPet = check("Pet", function(v) quietly("castbar pet " .. (v and "on" or "off")) end, 16)
  m.castIcon = check("Icon", function(v) styleFlag("castIconOn", v) end, 160)
  y = y - 26
  m.castHide = check("Hide Blizzard bars", function(v) styleFlag("castHideBlizz", v) end, 16)
  m.castSparks = check("Spark", function(v) styleFlag("castSparks", v) end, 160)
  m.castRainbow = check("Rainbow", function(v) styleFlag("castRainbow", v) end, 310)
  y = y - 26
  m.castShield = check("Shield", function(v) styleFlag("castShield", v) end, 16)
  m.castClass = check("Class color", function(v) styleFlag("castClassColor", v) end, 160)
  y = y - 26
  m.castDec = check("Show tenths", function(v) styleFlag("castDecimals", v and 1 or 0) end, 16)
  m.castTrunc = check("Cut long names", function(v) styleFlag("castTruncateName", v) end, 160)
  y = y - 26
  m.castW = slider(100, 600, 10, "castwidth", "%d", "Cast width: %d", 0)
  m.castH = slider(10, 40, 2, "castheight", "%d", "Cast height: %d", 1)
  y = y - 50
  m.castText = slider(7, 24, 1, "casttext", "%d", "Cast text: %d", 0)
  m.castIconWidth = slider(8, 80, 1, "casticonwidth", "%d", "Icon width: %d", 1)
  y = y - 50
  m.castIconHeight = slider(8, 80, 1, "casticonheight", "%d", "Icon height: %d", 0)
  y = y - 50
  m.castIconX = slider(-200, 200, 1, "casticonx", "%d", "Icon X offset: %d", 0)
  m.castIconY = slider(-200, 200, 1, "casticony", "%d", "Icon Y offset: %d", 1)
  y = y - 50
  m.castIconMatch = check("Icon matches bar height", function(v) styleFlag("castIconMatch", v) end, 16)
  y = y - 26
  m.castAlpha = slider(15, 100, 5, "castopacity", "%d%%", "Cast opacity: %d%%", 0)
  y = y - 50
  m.castCombatAlpha = slider(15, 100, 5, "castcombatalpha", "%d%%", "In combat opacity: %d%%", 0)
  y = y - 50
  m.castStyle = dropdown("Bar texture", { { "Blizzard", "Blizzard" }, { "Classic", "Classic" }, { "Plain", "Plain" }, { "Minimalist", "Minimalist" }, { "Cooldown Manager Bar", "Cooldown Manager" } },
    function() return db.castBarStyle or "Blizzard" end, function(v) db.castBarStyle = v; styleRefresh() end)
  m.castIconSide = dropdown("Icon side", { { "left", "Left" }, { "right", "Right" } },
    function() return db.castIconSide or "left" end, function(v) db.castIconSide = v; styleRefresh() end)
  m.castTimer = dropdown("Timer format", { { "auto", "Original" }, { "both", "1.2 / 2.5" }, { "remaining", "1.2" }, { "none", "Off" } },
    function() return db.castTimerFmt or "auto" end, function(v) db.castTimerFmt = v; styleRefresh() end)
  colorButton("Background", "castColorBg", { 0, 0, 0, 1 }, true, 16)
  colorButton("Your cast", "castColorPlayer", { 0.95, 0.78, 0.35, 1 }, true, 160)
  y = y - 26
  colorButton("Target/Focus", "castColorTarget", { 0, 1, 0, 1 }, false, 16)
  colorButton("Pet", "castColorPet", { 0.4, 0.8, 1, 1 }, false, 160)
  y = y - 26
  colorButton("Can't interrupt", "castColorProtected", { 1, 0.5, 0, 1 }, false, 16)
  colorButton("Text", "castColorText", { 1, 1, 1, 1 }, true, 160)
  y = y - 26
  heading("Cast markers")
  m.castTicks = check("Channel ticks", function(v) styleFlag("castChannelTicks", v) end, 16)
  colorButton("Tick", "castColorTicks", { 1, 1, 1, 0.75 }, true, 220)
  y = y - 26

  heading("Cast bar behavior")
  m.castHideChannel = check("Hide timer while channeling", function(v) styleFlag("castHideChannel", v) end)
  m.castShowPushback = check("Show pushback", function(v) styleFlag("castShowPushback", v) end, 220)
  y = y - 26
  m.castShowTarget = check("Show cast target", function(v) styleFlag("castShowTarget", v) end, 16)
  m.castHighlight = check("Highlight casts at you", function(v) styleFlag("castHighlight", v) end, 220)
  y = y - 26
  m.castInterruptFeedback = check("Flash interrupted / failed", function(v) styleFlag("castInterruptFeedback", v) end, 16)
  m.castSuccessFlash = check("Flash success", function(v) styleFlag("castSuccessFlash", v) end, 220)
  y = y - 26
  m.castSuccessIcon = check("Success icon", function(v) styleFlag("castSuccessIcon", v) end, 16)
  m.castLatency = check("Latency zone", function(v) styleFlag("castLatency", v) end, 220)
  y = y - 26
  m.castSchoolColor = check("Spell school colors", function(v) styleFlag("castSchoolColor", v) end, 16)
  m.castSchoolTex = check("Change texture by school", function(v) styleFlag("castSchoolTex", v) end, 220)
  y = y - 26
  for _, sc in ipairs({ { "Physical", "Physical" }, { "Holy", "Holy" }, { "Fire", "Fire" }, { "Nature", "Nature" }, { "Frost", "Frost" }, { "Shadow", "Shadow" }, { "Arcane", "Arcane" } }) do
    local key = "castSchoolTex" .. sc[1]
    m[key] = dropdown(sc[2] .. " texture", { { "Default", "Default" }, { "Classic", "Classic" }, { "Plain", "Plain" }, { "Minimalist", "Minimalist" }, { "Cooldown Manager Bar", "Cooldown Manager" } },
      function() return db[key] or "Default" end, function(v) db[key] = v; styleRefresh() end)
  end
  m.castFontFace = dropdown("Font", { { "Default", "Default" }, { "Arial Narrow", "Arial Narrow" }, { "Friz Quadrata", "Friz Quadrata" }, { "Friz Quadrata Bold", "Friz Quadrata Bold" }, { "Skull", "Skull" }, { "Morpheus", "Morpheus" }, { "Porky", "Porky" } },
    function() return db.castFontFace or "Default" end, function(v) db.castFontFace = v; styleRefresh() end)
  m.castQueue = slider(0, 1, 0.05, "castqueue", "%.2f", "Queue window: %.2f s", 0)
  colorButton("Focus", "castColorFocus", { 0, 1, 0, 1 }, false, 16)
  colorButton("Important", "castColorImportant", { 1, 0.1, 0.9, 1 }, false, 220)
  y = y - 26
  colorButton("Queue", "castColorQueue", { 1, 0, 1, 0.5 }, true, 16)
  colorButton("Latency", "castColorLatency", { 1, 0.1, 0.1, 0.55 }, true, 220)
  y = y - 26
  colorButton("Success", "castColorSuccess", { 0.15, 0.75, 0.25, 1 }, false, 16)
  colorButton("Physical", "castSchoolPhysical", { 0.85, 0.75, 0.55, 1 }, false, 220)
  y = y - 26
  colorButton("Holy", "castSchoolHoly", { 1, 0.9, 0.4, 1 }, false, 16)
  colorButton("Fire", "castSchoolFire", { 1, 0.45, 0.05, 1 }, false, 220)
  y = y - 26
  colorButton("Nature", "castSchoolNature", { 0.3, 0.9, 0.25, 1 }, false, 16)
  colorButton("Frost", "castSchoolFrost", { 0.45, 0.8, 1, 1 }, false, 220)
  y = y - 26
  colorButton("Shadow", "castSchoolShadow", { 0.6, 0.35, 0.95, 1 }, false, 16)
  colorButton("Arcane", "castSchoolArcane", { 1, 0.45, 0.95, 1 }, false, 220)
  y = y - 26

  m.scrollCastChild:SetHeight(math.max(10, -y + 14))
  page, y = mainPage, mainY
  tips = TIPS

  -- 2.4.0, his: "couldnt we just put layout in general and look in edit" and "edit just needs to be a tiny bar
  -- that says edit". One page, no tabs: the Look settings live in edit mode's bar now.
  y = y - 4
  m.edit = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
  m.edit:SetSize(108, 22)
  m.edit:SetPoint("TOP", page, "TOP", -58, y)
  LOC.fix(m.edit, "Edit")
  m.edit:SetScript("OnClick", function() hud.edit.start() end)
  tipOn(m.edit, "Edit", "Edit")
  -- Personal addition: the keybind mode button, beside Edit.
  m.bind = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
  m.bind:SetSize(108, 22)
  m.bind:SetPoint("TOP", page, "TOP", 58, y)
  LOC.fix(m.bind, "Bind keys")
  m.bind:SetScript("OnClick", function() hud.bind.toggle() end)
  m.bind:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(T("Hover a HUD icon and press a key to bind that spot. Delete clears the key. Escape closes."), 1, 1, 1, 1, true)
    GameTooltip:Show()
  end)
  m.bind:SetScript("OnLeave", function() GameTooltip:Hide() end)
  y = y - 28
  heading("Share")
  m.export = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
  m.export:SetSize(122, 22)
  m.export:SetPoint("TOPLEFT", page, "TOPLEFT", 18, y)
  LOC.fix(m.export, "Export")
  m.export:SetScript("OnClick", function() hud.share.dialog("export") end)
  tipOn(m.export, "Export", "Export")
  m.import = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
  m.import:SetSize(122, 22)
  m.import:SetPoint("TOPRIGHT", page, "TOPRIGHT", -18, y)
  LOC.fix(m.import, "Import")
  m.import:SetScript("OnClick", function() hud.share.dialog("import") end)
  tipOn(m.import, "Import", "Import")
  y = y - 30
  m.backup = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
  m.backup:SetSize(122, 22)
  m.backup:SetPoint("TOPLEFT", page, "TOPLEFT", 18, y)
  LOC.fix(m.backup, "Backup settings")
  m.backup:SetScript("OnClick", function() hud.share.dialog("backup") end)
  tipOn(m.backup, "Backup settings", "Backup settings")
  m.restore = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
  m.restore:SetSize(122, 22)
  m.restore:SetPoint("TOPRIGHT", page, "TOPRIGHT", -18, y)
  LOC.fix(m.restore, "Restore settings")
  m.restore:SetScript("OnClick", function() hud.share.dialog("restore") end)
  tipOn(m.restore, "Restore settings", "Restore settings")
  y = y - 28

  -- 2.4.0, his: "the test feature is also accomplished in edit so that button can be removed. the command
  -- stays" (edit mode lights every tracker; /chud test is unchanged).
  local reset = CreateFrame("Button", nil, m, "UIPanelButtonTemplate")
  reset:SetSize(122, 22)
  reset:SetPoint("BOTTOMRIGHT", m, "BOTTOMRIGHT", -18, 30)
  LOC.fix(reset, "Reset all")
  -- 2.4.1, his: "reset all needs to be the chief ... it gives you a second yes/no button". Blizzard's own popup.
  StaticPopupDialogs["WildCHUD_RESET_ALL"] = {
    text = "Reset everything in WildCHUD?", button1 = YES or "Yes", button2 = NO or "No",
    OnAccept = function() quietly("reset") end,
    -- above the menu (both would be DIALOG); the popup frames are shared, so put the strata back after
    OnShow = function(self) self:SetFrameStrata("FULLSCREEN_DIALOG") end,
    OnHide = function(self) self:SetFrameStrata("DIALOG") end,
    timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
  }
  reset:SetScript("OnClick", function()
    StaticPopupDialogs["WildCHUD_RESET_ALL"].text = T("Reset everything in WildCHUD?")   -- 2.4.10: in the language of the moment
    StaticPopup_Show("WildCHUD_RESET_ALL")
  end)
  tipOn(reset, "Reset all", "Reset all")
  m.reset = reset

  m.scrollChild:SetHeight(math.max(10, -y + 14))
  m.status = m:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  m.status:SetPoint("BOTTOM", m, "BOTTOM", 0, 12)

  m:SetScript("OnShow", function()
    hud.menuShown = true
    showTab(m.tab or "general")
    refreshMenu()
    if hud.wstUpdate then pcall(hud.wstUpdate) end
    if hud.castBarsUpdate then pcall(hud.castBarsUpdate) end
    if hud.refreshClicks then hud.refreshClicks() end
  end)
  m:HookScript("OnHide", function()
    hud.menuShown = false
    if hud.wstUpdate then pcall(hud.wstUpdate) end
    if hud.castBarsUpdate then pcall(hud.castBarsUpdate) end
    if hud.refreshClicks then hud.refreshClicks() end
  end)
  m:Hide()
  return m
end

refreshMenu = function()
  if hud.edit and hud.edit.refreshLook then hud.edit.refreshLook() end
  if not menu or not menu:IsShown() then return end
  hud.SPEC_ORDER[1][2] = T("Auto (%s)"):format(T(MODES[hud.specAuto or C.LEVELING].label))   -- what Auto picks now (0.1.3: in the language)
  for _, d in ipairs({ menu.theme, menu.spec or menu.casterHud, menu.lang, menu.comboStyle }) do if d.GenerateMenu then d:GenerateMenu() end end
  menu.always:SetChecked(db.showAlways ~= false)
  menu.idleFade:SetChecked(hud.fade.on and true or false)
  if menu.ppAssign then   -- Paladin HUD 0.1.3
    local ppOn = hud.pp.loaded()
    menu.ppAssign:SetChecked(hud.pp.useAssign() and true or false)
    for _, c in ipairs({ menu.ppAssign }) do   -- greyed without PallyPower
      c:SetEnabled(ppOn); c.label:SetFontObject(ppOn and "GameFontHighlight" or "GameFontDisable")
    end
  end
  if menu.bind then LOC.fix(menu.bind, hud.bind and hud.bind.on and "Close keybinds" or "Bind keys") end
  menu.health:SetChecked(hud.healthAll())
  menu.power:SetChecked(hud.barAll("power"))              -- 2026-11-29 [B]
  menu.compact:SetChecked(hud.compactOn())                -- 2026-12-01 [B]
  menu.compact:SetEnabled(not theme.wildshape)            -- 2026-12-02: not offered in Wildshape
  menu.compact.label:SetFontObject(theme.wildshape and "GameFontDisable" or "GameFontHighlight")
  menu.hpGreen:SetChecked(db.hpGreen and true or false)   -- WildCHUD 0.1.2 (Druid HUD 2.4.9)
  menu.formName:SetChecked(db.formName ~= false)
  menu.formName:SetEnabled(not theme.noLabel)             -- Wildshape never shows it
  menu.formName.label:SetFontObject(theme.noLabel and "GameFontDisable" or "GameFontHighlight")
  if menu.energyAll then menu.energyAll:SetChecked(db.energyAll and true or false) end
  if menu.shiftMarks then menu.shiftMarks:SetChecked(db.shiftMarks and true or false) end
  if menu.util then menu.util:SetChecked(hud.utilAll()) end
  if menu.side then menu.side:SetChecked(db.side ~= false) end
  if menu.swing then menu.swing:SetChecked(db.swingOn ~= false) end
  if menu.swingMain then menu.swingMain:SetChecked(db.swingMainOn ~= false) end
  if menu.swingOff then menu.swingOff:SetChecked(db.swingOffOn ~= false) end
  if menu.swingRanged then menu.swingRanged:SetChecked(db.swingRangedOn ~= false) end
  if menu.swingTarget then menu.swingTarget:SetChecked(db.swingTargetOn ~= false) end
  if menu.castBar then menu.castBar:SetChecked(db.castOn ~= false) end
  if menu.castTarget then menu.castTarget:SetChecked(db.castTargetOn ~= false) end
  if menu.castFocus then menu.castFocus:SetChecked(db.castFocusOn ~= false) end
  if menu.castPet then menu.castPet:SetChecked(db.castPetOn == true) end
  if menu.castIcon then menu.castIcon:SetChecked(db.castIconOn ~= false) end
  if menu.castHide then menu.castHide:SetChecked(db.castHideBlizz ~= false) end
  if menu.swingTargetOff then menu.swingTargetOff:SetChecked(db.swingTargetOffOn ~= false) end
  if menu.swingSparks then menu.swingSparks:SetChecked(db.swingSparks ~= false) end
  if menu.swingFill then menu.swingFill:SetChecked(db.swingFillEmpty ~= false) end
  if menu.swingBorder then menu.swingBorder:SetChecked(db.swingBorder == true) end
  if menu.swingSlamBar then menu.swingSlamBar:SetChecked(db.swingSlamBar ~= false) end
  if menu.swingSlamGCD then menu.swingSlamGCD:SetChecked(db.swingSlamGCD ~= false) end
  if menu.swingSlamOne then menu.swingSlamOne:SetChecked(db.swingSlamOneHand == true) end
  if menu.castTicks then menu.castTicks:SetChecked(db.castChannelTicks ~= false) end
  if menu.castSparks then menu.castSparks:SetChecked(db.castSparks ~= false) end
  if menu.castShield then menu.castShield:SetChecked(db.castShield ~= false) end
  if menu.castClass then menu.castClass:SetChecked(db.castClassColor ~= false) end
  if menu.castDec then menu.castDec:SetChecked(db.castDecimals ~= 0) end
  if menu.castTrunc then menu.castTrunc:SetChecked(db.castTruncateName and true or false) end

  if menu.castIconMatch then menu.castIconMatch:SetChecked(db.castIconMatch == true) end
  if menu.swingCombined then menu.swingCombined:SetChecked(db.swingCombined == true) end
  if menu.swingOffPartial then menu.swingOffPartial:SetChecked(db.swingOffPartial ~= false) end
  if menu.swingFadeIdle then menu.swingFadeIdle:SetChecked(db.swingFadeIdle == true) end
  if menu.swingQueuedColors then menu.swingQueuedColors:SetChecked(db.swingQueuedColors ~= false) end
  if menu.swingCleaveColors then menu.swingCleaveColors:SetChecked(db.swingCleaveColors ~= false) end
  if menu.swingHunterOneBar then menu.swingHunterOneBar:SetChecked(db.swingHunterOneBar == true) end
  if menu.swingHunterText then menu.swingHunterText:SetChecked(db.swingHunterText ~= false) end
  if menu.swingHunterDelay then menu.swingHunterDelay:SetChecked(db.swingHunterDelay ~= false) end
  if menu.swingHunterZone then menu.swingHunterZone:SetChecked(db.swingHunterZone ~= false) end
  if menu.swingHunterCast then menu.swingHunterCast:SetChecked(db.swingHunterCast ~= false) end
  if menu.swingShieldBlock then menu.swingShieldBlock:SetChecked(db.swingShieldBlock ~= false) end
  if menu.swingSliceDice then menu.swingSliceDice:SetChecked(db.swingSliceDice ~= false) end
  if menu.swingEnergyTick then menu.swingEnergyTick:SetChecked(db.swingEnergyTick ~= false) end
  if menu.swingWeave then menu.swingWeave:SetChecked(db.swingWeave ~= false) end
  if menu.swingWindfury then menu.swingWindfury:SetChecked(db.swingWindfury ~= false) end
  if menu.swingMaulColors then menu.swingMaulColors:SetChecked(db.swingMaulColors ~= false) end
  if menu.swingRaptorColors then menu.swingRaptorColors:SetChecked(db.swingRaptorColors ~= false) end
  if menu.swingAdvanced then menu.swingAdvanced:SetChecked(db.swingAdvancedScaling ~= false) end
  if menu.swingEnableOne then menu.swingEnableOne:SetChecked(db.swingEnableOne ~= false) end
  if menu.swingEnableDual then menu.swingEnableDual:SetChecked(db.swingEnableDual ~= false) end
  if menu.swingEnableTwo then menu.swingEnableTwo:SetChecked(db.swingEnableTwo ~= false) end
  if menu.swingErrorPushback then menu.swingErrorPushback:SetChecked(db.swingErrorPushback == true) end
  if menu.swingShowLeft then menu.swingShowLeft:SetChecked(db.swingShowLeft ~= false) end
  if menu.swingShowRight then menu.swingShowRight:SetChecked(db.swingShowRight ~= false) end
  if menu.swingPalaTwist then menu.swingPalaTwist:SetChecked(db.swingPalaTwist == true) end
  if menu.swingPalaGCD then menu.swingPalaGCD:SetChecked(db.swingPalaGCD == true) end
  if menu.castHideChannel then menu.castHideChannel:SetChecked(db.castHideChannel == true) end
  if menu.castShowPushback then menu.castShowPushback:SetChecked(db.castShowPushback ~= false) end
  if menu.castShowTarget then menu.castShowTarget:SetChecked(db.castShowTarget ~= false) end
  if menu.castHighlight then menu.castHighlight:SetChecked(db.castHighlight ~= false) end
  if menu.castInterruptFeedback then menu.castInterruptFeedback:SetChecked(db.castInterruptFeedback ~= false) end
  if menu.castSuccessFlash then menu.castSuccessFlash:SetChecked(db.castSuccessFlash == true) end
  if menu.castRainbow then menu.castRainbow:SetChecked(db.castRainbow == true) end
  if menu.castSuccessIcon then menu.castSuccessIcon:SetChecked(db.castSuccessIcon ~= false) end
  if menu.castLatency then menu.castLatency:SetChecked(db.castLatency ~= false) end
  if menu.castSchoolColor then menu.castSchoolColor:SetChecked(db.castSchoolColor == true) end
  if menu.castSchoolTex then menu.castSchoolTex:SetChecked(db.castSchoolTex == true) end
  if menu.stance then menu.stance:SetChecked(db.stance ~= false) end
  if menu.minimap then menu.minimap:SetChecked(db.minimap ~= false) end
  if menu.overlay then menu.overlay:SetChecked(db.overlay and true or false) end
  if menu.pips then menu.pips:SetChecked(db.pips ~= false) end   -- Druid HUD 2.4.6
  if menu.clickTop then   -- 0.2.10: click buttons for each row
    local master = db.clickCast ~= false
    for _, c in pairs({ menu.clickTop, menu.clickUtil, menu.clickBottom }) do
      c:SetChecked(master and db[hud.CLICKROW[c.piece]] ~= false)
      c:SetEnabled(master)
      c.label:SetFontObject(master and "GameFontHighlight" or "GameFontDisable")
    end
  end
  if menu.anim then   -- Druid HUD 2.3.0: live in the Wildshape theme only
    local ws = db.theme == "wildshape"
    menu.anim:SetChecked(db.anim ~= false)
    menu.anim:SetEnabled(ws)
    menu.anim.label:SetFontObject(ws and "GameFontHighlight" or "GameFontDisable")
  end
  local edited = hud.hasEditLayout()
  menu.lockBox:SetChecked(db.locked ~= false or edited)
  menu.lockBox:SetEnabled(not edited)
  menu.lockBox.label:SetText(T(edited and "Lock (Edit layout in use)" or "Lock"))
  menu.lockBox.label:SetFontObject(edited and "GameFontDisable" or "GameFontHighlight")
  for _, s in ipairs({ { menu.scale, db.scale }, { menu.gapTop, hud.rowGap("top") }, { menu.gapUtil, hud.rowGap("util") },
      { menu.gapBottom, hud.rowGap("bottom") }, { menu.opacity, math.floor((db.opacity or 1) * 100 + 0.5) },
      { menu.squeeze, math.floor(hud.squeezeK() * 100 + 0.5) },
      { menu.swingW, tonumber(db.swingW) or 300 }, { menu.swingH, tonumber(db.swingH) or 12 },
      { menu.swingGap, tonumber(db.swingGap) or 2 }, { menu.swingFont, tonumber(db.swingFont) or 10 },
      { menu.swingAlpha, math.floor((db.swingAlpha or 1) * 100 + 0.5) },
      { menu.swingBackAlpha, tonumber(db.swingBackAlpha) or 50 },
      { menu.swingSlamMs, tonumber(db.swingSlamDelayMs) or 100 },
      { menu.swingOocAlpha, tonumber(db.swingOocAlpha) or 25 },
      { menu.swingInCombatAlpha, tonumber(db.swingInCombatAlpha) or 100 },
      { menu.swingPalaOffset, tonumber(db.swingPalaOffset) or 6 },
      { menu.swingTw, tonumber(db.swingTargetW) or tonumber(db.swingW) or 300 },
      { menu.swingTh, tonumber(db.swingTargetH) or tonumber(db.swingH) or 12 },
      { menu.swingTf, tonumber(db.swingTargetFont) or tonumber(db.swingFont) or 10 },
      { menu.swingTa, tonumber(db.swingTargetAlpha) or 100 },
      { menu.castW, tonumber(db.castW) or 220 }, { menu.castH, tonumber(db.castH) or 18 },
      { menu.castText, tonumber(db.castText) or 12 },
      { menu.castAlpha, math.floor((db.castAlpha or 1) * 100 + 0.5) },
      { menu.castCombatAlpha, tonumber(db.castCombatAlpha) or 100 },
      { menu.castIconWidth, tonumber(db.castIconWidth) or tonumber(db.castIconSize) or 18 },
      { menu.castIconHeight, tonumber(db.castIconHeight) or tonumber(db.castIconSize) or 18 },
      { menu.castIconX, tonumber(db.castIconX) or 0 }, { menu.castIconY, tonumber(db.castIconY) or 0 },
      { menu.castQueue, tonumber(db.castQueue) or 0.4 } }) do
    if s[1] then   -- no utility row on the druid
      s[1]:SetValue(s[2])
      s[1].cap:SetText(T(s[1].capFmt):format(s[2]))
    end
  end
  if menu.colorBtns then for _, b in ipairs(menu.colorBtns) do b.paint() end end
  -- 2026-12-06: the menu's Vertical waits in Compact, greyed and captioned so, as edit mode's does
  local cp = hud.compactOn()
  if cp then menu.squeeze.cap:SetText(T("Vertical: Compact")) end
  menu.squeeze.cap:SetFontObject(cp and "GameFontDisable" or "GameFontHighlight")
  if cp then menu.squeeze:Disable() else menu.squeeze:Enable() end
  for _, sl in pairs({ top = menu.gapTop, util = menu.gapUtil, bottom = menu.gapBottom }) do   -- and the rows', held
    sl.cap:SetFontObject(cp and "GameFontDisable" or "GameFontHighlight")
    if cp then sl:Disable() else sl:Enable() end
  end
  if C.forms then   -- Druid HUD: the form's display, no Auto to name
    menu.status:SetText(T("Mode: %s"):format(T(currentMode and MODES[currentMode] and MODES[currentMode].label or "none")))
  else
    menu.status:SetText(T("Spec: %s%s"):format(T(currentMode and MODES[currentMode] and MODES[currentMode].label or "none"),
      MODES[db.spec] and "" or T(" (auto)")))
  end
end
hud.refreshMenuNow = refreshMenu


-- 2.4.10: a new language takes effect at once (the menu's Language box, /chud language): the labels that stay,
-- then the HUD and edit mode drawn again.
function LOC.apply(code)
  db.lang = (code ~= "auto") and code or nil
  LOC.setLang(db.lang)
  LOC.retext()
  currentMode = nil; update()
  if hud.stanceRefresh then hud.stanceRefresh() end
  if hud.castBarsUpdate then pcall(hud.castBarsUpdate) end
  for _, s in ipairs(allSlots) do hud.fitLabel(s) end
  if E.on and E.form then E.show(E.form) end
  refreshMenu()
end

local function toggleMenu()
  menu = menu or buildMenu()
  if menu:IsShown() then menu:Hide() else menu:Show(); refreshMenu() end
end
hud.toggleMenu = toggleMenu

-- WildCHUD 0.2.6: a draggable minimap button opens the menu with one click. Its angle is saved in
-- db.minimapAngle; /chud minimap on|off (and the menu box) shows or hides it.
function hud.minimapPlace()
  local b = hud.minimapButton
  if not b or not Minimap then return end
  local w, h = Minimap:GetWidth(), Minimap:GetHeight()
  local a = math.rad(tonumber(db and db.minimapAngle) or 315)
  b:ClearAllPoints()
  b:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * ((w or 140) / 2 + 14), math.sin(a) * ((h or 140) / 2 + 14))
end
function hud.minimapUpdate()
  if not Minimap then return end
  local b = hud.minimapButton
  if not b then
    b = CreateFrame("Button", "WildCHUDMinimapButton", Minimap)
    b:SetSize(32, 32)
    b:SetMovable(true)
    b:SetFrameStrata("MEDIUM")
    b:SetFrameLevel((Minimap:GetFrameLevel() or 1) + 8)
    b.bg = b:CreateTexture(nil, "BACKGROUND")
    b.bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    b.bg:SetAllPoints()
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetTexture(MEDIA .. "WildCHUD_Icon.tga")
    b.icon:SetPoint("TOPLEFT", 5, -5); b.icon:SetPoint("BOTTOMRIGHT", -5, 5)
    b.border = b:CreateTexture(nil, "OVERLAY")
    b.border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    b.border:SetSize(54, 54); b.border:SetPoint("TOPLEFT")
    b:RegisterForClicks("LeftButtonUp")
    b:RegisterForDrag("LeftButton")
    b:SetScript("OnMouseDown", function(self) self.moved = false end)
    b:SetScript("OnDragStart", function(self)
      self.dragging, self.moved = true, true
      self:SetScript("OnUpdate", function()
        if not self.dragging or not Minimap then return end
        local mx, my = Minimap:GetCenter()
        if not (mx and my) then return end
        local x, y = GetCursorPosition()
        local sc = (UIParent and UIParent:GetEffectiveScale()) or 1
        local a = math.deg(math.atan2(y / sc - my, x / sc - mx))
        db.minimapAngle = math.floor(a + 0.5)
        hud.minimapPlace()
      end)
    end)
    b:SetScript("OnDragStop", function(self)
      self.dragging = false; self:SetScript("OnUpdate", nil)
      local a = tonumber(db and db.minimapAngle) or 315
      db.minimapAngle = math.floor((((a + 180) % 360) - 180) + 0.5)
      hud.minimapPlace()
    end)
    b:SetScript("OnClick", function(self, button)
      if button == "LeftButton" and not self.moved and hud.toggleMenu then hud.toggleMenu() end
      self.moved = false
    end)
    b:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_LEFT")
      GameTooltip:ClearLines()
      GameTooltip:AddLine("WildCHUD")
      GameTooltip:AddLine(T("Left click: open menu. Drag: move the button."), 1, 1, 1, true)
      GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    hud.minimapButton = b
  end
  b:SetShown(db and db.minimap ~= false)
  hud.minimapPlace()
end

SLASH_WILDCHUD1 = "/chud"
SLASH_WILDCHUD2 = "/wildchud"
SLASH_WILDCHUD3 = "/wchud"
for i, s in ipairs(C.SLASH_EXTRA or {}) do _G["SLASH_WILDCHUD" .. (i + 3)] = s end   -- a class file's own (Paladin's /wchudpally)
SlashCmdList["WILDCHUD"] = function(msg)
  local cmd, arg = msg:match("^%s*(%S*)%s*(%S*)")
  cmd = (cmd or ""):lower()
  arg = (arg or ""):lower()
  if cmd == "" then
    toggleMenu()
  elseif cmd == "importchud" or cmd == "copyfromchud" then
    -- WildCHUD 0.2.2: copy all saved settings from CHUD again, then reload.
    local src = CHUDDB or ClassHUDDB
    if type(src) == "table" then
      local copy = hud.copyTable(src)
      copy.__chudCopied = true
      WildCHUDDB = copy
      if type(SpellActivationOverlayDB) == "table" and not WildCHUDSADB then
        WildCHUDSADB = hud.copyTable(SpellActivationOverlayDB)
      end
      say("CHUD settings copied to WildCHUD. Reload the UI (/reload) to use them.")
    else
      say("CHUD saved settings are not loaded. Enable CHUD for one login, or copy CHUD's SavedVariables file to WildCHUD.lua, then use /chud importchud.")
    end
  elseif cmd == "addicon" then
    -- personal addition: /chud addicon <spell name or ID> [cd|active|buff|debuff|hot|usable]
    local rest = msg:match("^%s*%S+%s+(.+)$") or ""
    local kind = "cd"
    local namePart, k = rest:match("^(.-)%s+([%a]+)$")
    if namePart then
      for _, ck in ipairs(hud.customKinds) do
        if ck[1] == k:lower() then kind = ck[1]; rest = namePart end
      end
    end
    local ok, why = hud.addCustom(hud.layoutForm(), rest, kind)
    say(ok and ("added custom icon: " .. tostring(why)) or why == "dup" and "already on this form's list."
      or why == "combat" and "not in combat." or "spell not found.")
  elseif cmd == "delicon" then
    local rest = msg:match("^%s*%S+%s+(.+)$") or ""
    local name = hud.resolveCustomSpell(rest)
    if name then hud.removeCustom(hud.layoutForm(), name); say("removed custom icon: " .. name)
    else say("spell not found in the custom list.") end
  elseif cmd == "click" then
    local a, b = msg:match("^%s*%S*%s*(%S*)%s*(%S*)")
    a = (a or ""):lower(); b = (b or ""):lower()
    local piece = ({ top = "top", bottom = "bottom", util = "util", utility = "util" })[a]
    if piece == "util" and C.NO_UTIL then piece = nil end
    local rk = piece and hud.CLICKROW[piece]
    if rk and (b == "on" or b == "off") then
      db[rk] = (b == "off") and false or nil
      hud.clickSig, hud.clickNext, hud.clickArmKey = nil, nil, nil
      if InCombatLockdown and InCombatLockdown() then hud.hideAllClicks() else hud.ensureClicks(true) end
      say((piece == "top" and "top row" or piece == "util" and "utility row" or "bottom row") .. " click buttons: " .. b .. " (out of combat only).")
    elseif a == "on" or a == "off" then
      db.clickCast = a == "on"
      hud.clickSig, hud.clickNext, hud.clickArmKey = nil, nil, nil
      if InCombatLockdown and InCombatLockdown() then hud.hideAllClicks() else hud.ensureClicks(true) end
      say("click-to-cast: " .. a .. " (out of combat only).")
    else
      say("click-to-cast is " .. ((db.clickCast == false) and "off" or "on") .. " (out of combat only). /chud click on|off, or /chud click top|bottom|util on|off")
    end
  elseif cmd == "custom" then
    local list = (db and db.custom and db.custom[hud.layoutForm()]) or {}
    if #list == 0 then say("no custom tracked icons on this form.") end
    for _, e in ipairs(list) do say((e.on ~= false and "[on] " or "[off] ") .. e.name .. " - " .. hud.customKindLabel(e.kind)) end
  elseif cmd == "clicks" then
    hud.clickDump()
  elseif cmd == "check" or cmd == "selfcheck" then
    local lines, nok, nwarn, nfail = hud.selfCheck()
    for _, line in ipairs(lines) do say(line) end
    say(("self-check: %d OK, %d warning(s), %d failed."):format(nok, nwarn, nfail))
  elseif cmd == "debug" then
    if WildCHUD_Debug then WildCHUD_Debug.show() else say(T("the debug file did not load.")) end
  elseif cmd == "edit" then
    -- 2.4.0, his ask: a quick way into edit mode without the menu
    if hud.edit.on then hud.edit.stop() else hud.edit.start() end
  elseif cmd == "bind" or cmd == "keys" then
    -- personal addition: keybind mode (the menu's Bind keys button)
    if hud.bind then
      if arg == "off" then hud.bind.stop() elseif arg == "on" then hud.bind.start() else hud.bind.toggle() end
    end
  elseif cmd == "unlock" and hud.hasEditLayout() then
    say(T(hud.EDIT_LAYOUT_MSG))   -- the command stays; it just does nothing while an Edit layout is in use
  elseif cmd == "unlock" then
    setLocked(false)
    if hud.edit and hud.edit.on then say(T("unlocked: edit mode is open and moves the HUD; the drag works after Done."))
    else say(T("unlocked: drag the display, then /chud lock.")) end
  elseif cmd == "lock" then
    setLocked(true); say(T("locked."))
  -- WildCHUD 0.1.0 (Druid HUD): the Caster HUD's two fields, the floating combo points, the Wildshape preview and motion
  elseif C.forms and cmd == "balance" and (arg == "auto" or arg == "on" or arg == "off") then
    db.balance = arg; currentMode = nil; hud.wsKey = false; update()
    say(T(arg == "on" and "balance: on (the Balance HUD in caster form too)." or arg == "auto" and "balance: auto (in Moonkin Form)." or "balance: off (never)."))
  elseif C.forms and (cmd == "resto" or cmd == "healer") and (arg == "auto" or arg == "on" or arg == "off") then
    db.healer = arg; currentMode = nil; update(); say(T("resto detection: %s."):format(arg))
  elseif C.pips and cmd == "pips" and (arg == "on" or arg == "off") then
    db.pips = arg == "on"; update()
    say(T(arg == "on" and "floating combo points on." or "floating combo points off."))
  elseif C.wildshape and cmd == "preview" and (hud.wsPreviewArt[arg] or arg == "off") then
    hud.wsPreview = hud.wsPreviewArt[arg]; hud.wsKey = false; update()
    local _, tok = UnitRace("player")
    say(arg == "off" and T("preview off.")
      or (T("previewing the %s trim (Wildshape theme, caster form). /chud preview off ends it."):format(arg)
        .. (arg ~= "moonkin" and T(" Your race reads as \"%s\"."):format(tostring(tok)) or "")))
  elseif C.wildshape and cmd == "anim" then
    -- Druid HUD 2.3.0: the Wildshape theme's motion, all of it or one part (Wildshape_Anim.lua)
    say(hud.wsAnimCmd and hud.wsAnimCmd(arg) or T("the animation file did not load."))
  elseif (cmd == "combo" or cmd == "combostyle") and ({ bar = true, circles = true, diamonds = true, squares = true, stars = true })[arg] then
    db.comboStyle = arg; update()
    say(T("combo points style: %s."):format(arg))
  elseif cmd == "combo" or cmd == "combostyle" then
    say(T("combo points style: %s. Choices: bar, circles, diamonds, squares, stars."):format(hud.comboStyleNow()))
  elseif cmd == "scale" and tonumber(arg) then
    db.scale = math.max(0.5, math.min(2.5, tonumber(arg))); applyPosition(); say(T("scale %.2f."):format(db.scale))
  elseif cmd == "opacity" and tonumber(arg) then
    db.opacity = math.max(10, math.min(100, math.floor(tonumber(arg) + 0.5))) / 100
    hud.applyShown(hud.testing)
    say(T("opacity %d%%."):format(math.floor(db.opacity * 100 + 0.5)))
  elseif cmd == "gap" and tonumber(arg) then
    -- 2026-11-26: every row, as before the row spacings (each row's own is cleared, so all follow this)
    db.gap = math.max(-10, math.min(16, math.floor(tonumber(arg) + 0.5)))
    for _, k in pairs(hud.ROWGAP) do db[k] = nil end
    currentMode = nil; update()
    say(T("icon spacing %d."):format(db.gap))
  elseif cmd == "gap" and hud.gapRow(msg) then
    local piece, v = hud.gapRow(msg)
    local k = hud.ROWGAP[piece]
    db[k] = math.max(-10, math.min(16, math.floor(v + 0.5))); currentMode = nil; update()
    say(T(({ top = "top row spacing %d.", bottom = "bottom row spacing %d.", util = "utility row spacing %d." })[piece]):format(db[k]))
  elseif (cmd == "vertical" or cmd == "squeeze") and tonumber(arg) then
    -- 2026-11-30 [B]: vertical spacing in %, 100 = today's layout (stored as nil), 0 = the tightest
    local v = math.max(0, math.min(100, math.floor(tonumber(arg) + 0.5)))
    db.squeeze = v < 100 and v / 100 or nil
    currentMode = nil; update()
    say(T("vertical spacing %d%%."):format(v))
  elseif cmd == "compact" and (arg == "on" or arg == "off") then
    -- 2026-12-01 [B]: Compact (the menu's box): names off, the rows drawn in for the theme; off gives back your own
    if arg == "on" and theme.wildshape then say(T("Compact isn't offered in the Wildshape theme: Scale makes the HUD smaller.")) return end
    db.compact = arg == "on" or nil
    currentMode = nil; update()
    say(T(arg == "on" and "compact on: names off and the rows drawn in, spaced for your theme." or "compact off: your own spacing and names."))
  elseif cmd == "theme" and THEME_NAME[arg] == arg then
    db.theme = arg; applyTheme(arg); currentMode = nil; update(); say(T("theme: %s."):format(arg))
  elseif cmd == "mirrors" and (arg == "on" or arg == "off") then
    -- 2.2.0: Blizzard's mirrors of the real auras in combat, or the old timers alone.
    db.mirrors = (arg == "on"); currentMode = nil; update()
    say(T("real auras in combat (Blizzard's mirrors): %s."):format(hud.mirStatus()))
  elseif not C.forms and cmd == "spec" and hud.SPEC_ARG[arg] then
    -- 0.2.0: which spec's display; auto (the default) follows the talent points
    db.spec = hud.SPEC_ARG[arg]; currentMode = nil; update()
    say(db.spec == "auto" and T("spec: auto, by your talent points (%s now)."):format(T(MODES[currentModeKey()].label))
      or T("spec: %s, whatever your talents. /chud spec auto follows them again."):format(T(MODES[db.spec].label)))
  elseif cmd == "showall" then
    hud.showAll = not hud.showAll; currentMode = nil; update()
    say(T(hud.showAll and (C.forms and "showing every icon of every form, known or not; shift forms to see each. /chud showall again ends it."
        or "showing every icon of every spec, known or not; pick each spec in the menu to see it. /chud showall again ends it.")
      or "showall off: only spells you know."))
  elseif cmd == "test" then
    testUntil = GetTime() + 15
    -- Druid HUD: a pretend Innervate on another player over the same 15 seconds (a C.CAST_NOTE spell)
    for name in pairs(C.CAST_NOTE or {}) do hud.castOn[name] = { start = GetTime(), duration = 15, name = T("Test Player"), test = true } end
    update()
    C_Timer.After(15.1, update)
    say(T("every icon of this spec's display is lit for 15 seconds."))
  elseif cmd == "overlay" and C.clearcasting and (arg == "on" or arg == "off") then
    -- 0.1.3 (Druid HUD): Clearcasting tracking (Plain's icon and Omen of Clarity's timer; bundled SAO draws the proc overlay)
    db.overlay = (arg == "on"); currentMode = nil; update()
    say(T(arg == "on" and "Clearcasting tracking on." or "Clearcasting tracking off."))
  elseif cmd == "side" and (arg == "on" or arg == "off") then
    db.side = arg == "on"; update()
    say(T(arg == "on" and "proc and debuff bar on." or "proc and debuff bar off."))
  elseif cmd == "side" and (arg == "horizontal" or arg == "vertical") then
    -- (see above; kept next to side on/off)
    db.sideDir = arg; update()
    say(T(arg == "vertical" and "proc and debuff bar: vertical." or "proc and debuff bar: horizontal."))
  elseif cmd == "side" then
    db.side = not (db.side ~= false); update()
    say(T(db.side and "proc and debuff bar on (%s)." or "proc and debuff bar off."):format(hud.sideDirNow()))
  elseif cmd == "swingconfig" or cmd == "swingoptions" then
    if menu then menu:Show(); refreshMenu(); if menu.showTab then menu.showTab("swing") end end
    say(T("Swing timer settings are in the /chud menu."))
  elseif cmd == "castconfig" or cmd == "castoptions" then
    if menu then menu:Show(); refreshMenu(); if menu.showTab then menu.showTab("cast") end end
    say(T("Cast bar settings are in the /chud menu."))
  elseif cmd == "swingwidth" or cmd == "swingheight" or cmd == "swingopacity" or cmd == "swinggap"
      or cmd == "swingfont" or cmd == "swingbackalpha" or cmd == "swingslamdelay" or cmd == "casticonsize"
      or cmd == "swingooc" or cmd == "swingcombatalpha" or cmd == "swingpaloff" or cmd == "castqueue"
      or cmd == "swingtargetwidth" or cmd == "swingtargetheight" or cmd == "swingtargetfont" or cmd == "swingtargetalpha"
      or cmd == "castcombatalpha" or cmd == "casticonwidth" or cmd == "casticonheight" or cmd == "casticonx" or cmd == "casticony"
      or cmd == "castwidth" or cmd == "castheight" or cmd == "casttext" or cmd == "castopacity" then
    local n = tonumber(arg)
    if n then
      if cmd == "swingwidth" then db.swingW = math.max(120, math.min(600, math.floor(n + 0.5)))
      elseif cmd == "swingheight" then db.swingH = math.max(6, math.min(36, math.floor(n + 0.5)))
      elseif cmd == "swingopacity" then db.swingAlpha = math.max(15, math.min(100, math.floor(n + 0.5))) / 100
      elseif cmd == "swinggap" then db.swingGap = math.max(0, math.min(20, math.floor(n + 0.5)))
      elseif cmd == "swingfont" then db.swingFont = math.max(6, math.min(24, math.floor(n + 0.5)))
      elseif cmd == "swingbackalpha" then db.swingBackAlpha = math.max(0, math.min(100, math.floor(n + 0.5)))
      elseif cmd == "swingslamdelay" then db.swingSlamDelayMs = math.max(20, math.min(500, math.floor(n + 0.5)))
      elseif cmd == "swingooc" then db.swingOocAlpha = math.max(0, math.min(100, math.floor(n + 0.5)))
      elseif cmd == "swingcombatalpha" then db.swingInCombatAlpha = math.max(0, math.min(100, math.floor(n + 0.5)))
      elseif cmd == "swingpaloff" then db.swingPalaOffset = math.max(0, math.min(30, math.floor(n + 0.5)))
      elseif cmd == "swingtargetwidth" then db.swingTargetW = math.max(120, math.min(600, math.floor(n + 0.5)))
      elseif cmd == "swingtargetheight" then db.swingTargetH = math.max(6, math.min(36, math.floor(n + 0.5)))
      elseif cmd == "swingtargetfont" then db.swingTargetFont = math.max(6, math.min(24, math.floor(n + 0.5)))
      elseif cmd == "swingtargetalpha" then db.swingTargetAlpha = math.max(15, math.min(100, math.floor(n + 0.5)))
      elseif cmd == "casticonsize" then db.castIconWidth = math.max(8, math.min(80, math.floor(n + 0.5))); db.castIconHeight = db.castIconWidth
      elseif cmd == "castcombatalpha" then db.castCombatAlpha = math.max(15, math.min(100, math.floor(n + 0.5)))
      elseif cmd == "casticonwidth" then db.castIconWidth = math.max(8, math.min(80, math.floor(n + 0.5)))
      elseif cmd == "casticonheight" then db.castIconHeight = math.max(8, math.min(80, math.floor(n + 0.5)))
      elseif cmd == "casticonx" then db.castIconX = math.max(-200, math.min(200, math.floor(n + 0.5)))
      elseif cmd == "casticony" then db.castIconY = math.max(-200, math.min(200, math.floor(n + 0.5)))
      elseif cmd == "castqueue" then db.castQueue = math.max(0, math.min(1, n))
      elseif cmd == "castwidth" then db.castW = math.max(100, math.min(600, math.floor(n + 0.5)))
      elseif cmd == "castheight" then db.castH = math.max(10, math.min(40, math.floor(n + 0.5)))
      elseif cmd == "casttext" then db.castText = math.max(7, math.min(24, math.floor(n + 0.5)))
      elseif cmd == "castopacity" then db.castAlpha = math.max(15, math.min(100, math.floor(n + 0.5))) / 100
      end
      if cmd:sub(1, 5) == "swing" then if hud.wstUpdate then pcall(hud.wstUpdate) end
      else if hud.castBarsUpdate then pcall(hud.castBarsUpdate) end end
    end
  elseif cmd == "swing" then
    local w1, w2 = msg:match("^%s*%S*%s*(%S*)%s*(%S*)")
    w1 = (w1 or ""):lower(); w2 = (w2 or ""):lower()
    local W = hud.wst
    local ok, label, state = false, "", nil
    local keys = { main = "swingMainOn", off = "swingOffOn", ranged = "swingRangedOn", target = "swingTargetOn" }
    if keys[w1] and (w2 == "on" or w2 == "off") then
      db[keys[w1]] = w2 == "on"
      ok = true
      label, state = w1:sub(1, 1):upper() .. w1:sub(2) .. " ", w2
      if W and W.refresh then W.refresh() end
    else
      state = (w1 == "on" or w1 == "off") and w1 or nil
      if not state then
        state = (not (W and W.enabled and W.enabled())) and "on" or "off"
      end
      ok = (W and W.setEnabled and W.setEnabled(state == "on")) and true or false
    end
    if W and W.update then W.update() end
    if ok and menu and menu:IsShown() then refreshMenu() end
    say(T(ok and ("swing timer " .. label .. tostring(state) .. ".") or "Swing timer settings are not ready. Reload the UI."))
  elseif cmd == "castconfig" or cmd == "castsettings" or cmd == "castbars" then
    if menu then menu:Show(); refreshMenu() end
    say(T("Cast bar settings are in the /chud menu."))
  elseif cmd == "castbar" or cmd == "cast" then
    local W = hud.castBars
    local w1, w2 = msg:match("^%s*%S*%s*(%S*)%s*(%S*)")
    w1 = (w1 or ""):lower(); w2 = (w2 or ""):lower()
    local ok, label, state = false, "", nil
    if (w1 == "target" or w1 == "focus" or w1 == "pet") and (w2 == "on" or w2 == "off") then
      ok = (W and W.setUnit and W.setUnit(w1, w2 == "on")) and true or false
      label, state = w1 .. " ", w2
    else
      state = (w1 == "on" or w1 == "off") and w1 or nil
      local on
      if state then on = state == "on" else on = not (W and W.enabled and W.enabled()) end
      state = on and "on" or "off"
      ok = (W and W.setEnabled and W.setEnabled(on)) and true or false
    end
    if W and W.refresh then W.refresh() end
    if ok and menu and menu:IsShown() then refreshMenu() end
    say(T(ok and ("cast bar " .. label .. tostring(state) .. ".") or "Cast bar settings are not ready. Reload the UI."))
  elseif cmd == "stance" and (arg == "on" or arg == "off") then
    db.stance = arg == "on"
    if hud.stanceUpdate then hud.stanceUpdate() end
    say(T(arg == "on" and "stance and aura bar on." or "stance and aura bar off."))
  elseif cmd == "stance" then
    db.stance = not (db.stance ~= false)
    if hud.stanceUpdate then hud.stanceUpdate() end
    say(T(db.stance and "stance and aura bar on." or "stance and aura bar off."))
  elseif cmd == "minimap" and (arg == "on" or arg == "off") then
    db.minimap = arg == "on"
    if hud.minimapUpdate then hud.minimapUpdate() end
    say(T(arg == "on" and "minimap button on." or "minimap button off."))
  elseif cmd == "hide" then
    db.shown = false; hud:Hide()
    if hud.stanceUpdate then hud.stanceUpdate() end
    if hud.fade and hud.fade.refresh then hud.fade.refresh() end
    say(T("hidden. /chud show brings it back."))
  elseif cmd == "health" and (arg == "on" or arg == "off") then
    hud.setHealthAll(arg == "on"); currentMode = nil; update()
    say(T(arg == "on" and "health on: the health bar sits on top of the bars." or "health off: no health bar."))
  elseif (cmd == "power" or cmd == "resource") and (arg == "on" or arg == "off") then   -- 2026-11-29 [B]
    hud.setBarAll("power", arg == "on"); currentMode = nil; update()
    say(T(arg == "on" and "power on: the resource bar shows." or "power off: no resource bar."))
  elseif (cmd == "healthcolor" or cmd == "hpcolor") and (arg == "red" or arg == "green") then   -- WildCHUD 0.1.2 (Druid HUD 2.4.9)
    db.hpGreen = arg == "green" or nil; update()
    say(T(arg == "green" and "health bar: green." or "health bar: red."))
  elseif cmd == "formname" and (arg == "on" or arg == "off") then
    if arg == "off" then db.formName = false else db.formName = nil end
    hud.applyLabel()
    say(T(arg == "on" and (C.forms and "the form name shows over the bars." or "the spec name shows over the bars.")
      or (C.forms and "the form name is hidden." or "the spec name is hidden.")))
  elseif C.forms and cmd == "energy" and (arg == "on" or arg == "off") then
    db.energyAll = arg == "on" or nil; currentMode = nil; update()
    say(T(arg == "on" and "energy shows under the mana bar out of Cat Form, Bear Form included." or "energy shows in Cat Form only."))
  elseif C.forms and cmd == "shiftmarks" and (arg == "on" or arg == "off") then
    db.shiftMarks = arg == "on" or nil; update()
    say(T(arg == "on" and "shift-cost marks on the mana bar: one per form you know, in its color." or "shift-cost marks off."))
  elseif cmd == "utility" and (arg == "on" or arg == "off") then
    hud.setUtilAll(arg == "on"); currentMode = nil; update()
    say(arg == "on" and T("utility row on: %s, in a row of their own."):format(T(C.UTIL_LINE or (C.UTIL_SAY .. " and the other situational spells")))
      or T("utility row off."))
  elseif cmd == "nametags" and (arg == "on" or arg == "off") then
    db.nametags = arg == "on"; currentMode = nil; update()
    say(T(arg == "on" and "nametags on: each icon's name shows under it." or "nametags off: icons only."))
  elseif cmd == "namesize" and tonumber(arg) and tonumber(arg) >= 7 and tonumber(arg) <= 10 then
    db.nameSize = math.floor(tonumber(arg)); currentMode = nil; update()
    for _, s in ipairs(allSlots) do hud.fitLabel(s) end
    say(T("nametag size %d px."):format(db.nameSize))
  elseif cmd == "always" and (arg == "on" or arg == "off") then
    db.showAlways = arg == "on"; hud.applyShown(hud.testing)
    say(T(arg == "on" and "shown always." or "shown in combat only (edit mode and Test still show it)."))
  elseif cmd == "idlefade" and (arg == "on" or arg == "off" or arg == "auto") then
    if arg == "auto" then db.idleFade = nil else db.idleFade = arg == "on" end
    hud.fade.refresh()
    local q = hud.fade.on and hud.fade.quiet()
    say(T(arg == "auto" and (hud.fade.on and (q and "idle fade: auto, on, with QuietHUD's opacity and timing." or "idle fade: auto, on.") or "idle fade: auto, off.")
      or hud.fade.on and (q and "idle fade: on, with QuietHUD's opacity and timing." or "idle fade: on.") or "idle fade: off."))
  elseif cmd == "pallypower" and C.pallypower then   -- Paladin HUD 0.1.3 (hud.pp); two words after it, so read past arg
    local what, v = msg:match("^%s*%S*%s*(%S*)%s*(%S*)")
    if what == "assign" and (v == "on" or v == "off" or v == "auto") then
      if v == "auto" then db.ppAssign = nil else db.ppAssign = v == "on" end
      hud.pp.lastKey = nil; currentMode = nil; update()
    end
    local A, B = hud.pp.assigned("aura"), hud.pp.assigned("blessing")
    say(T("PallyPower %s; assignments %s%s%s. Commands: pallypower assign on/off/auto.")
      :format(T(hud.pp.loaded() and "loaded" or "not loaded"),
        db.ppAssign == nil and T("auto, ") or "", T(hud.pp.useAssign() and "on" or "off"),
        hud.pp.useAssign() and T(" (yours: %s, %s)"):format(A and LOC.spell(A) or T("no aura"), B and LOC.spell(B) or T("no blessing for paladins")) or ""))
  elseif cmd == "language" or cmd == "lang" then
    -- 2.4.10: the menu's Language box. auto follows the game's language.
    local codes = { "auto", "en" }
    for _, l in ipairs(LOC.LANGS) do if LOC.LOCALES[l[1]] then codes[#codes + 1] = l[1] end end
    if arg == "auto" or arg == "en" or LOC.LOCALES[arg] then LOC.apply(arg) end
    say(T("language: %s (%s). Choices: %s."):format(db.lang or "auto", LOC.lang, table.concat(codes, ", ")))
  elseif cmd == "show" then
    db.shown = true; hud:Show()
    if hud.fade and hud.fade.refresh then hud.fade.refresh() end
    currentMode = nil; update()
  elseif cmd == "reset" then
    -- 2.4.1, his: "reset all needs to be the chief" - it "didnt rein over all settings" (every form's layout,
    -- freehand, hidden icons and Show ticks survived it). Now everything goes; kept are only facts the HUD has
    -- learned about the client (aura IDs seen), which no setting chose.
    if hud.edit and hud.edit.on then hud.edit.stop() end
    local keep = { auraIDs = db.auraIDs, stacksSeen = db.stacksSeen, [hud.CC_SEEN] = db[hud.CC_SEEN] }
    for _, k in pairs(C.STACKS_SEEN_KEY or {}) do keep[k] = db[k] end   -- Druid HUD: eclipseSeen
    wipe(db)
    for k, v in pairs(keep) do db[k] = v end
    for k, v in pairs(defaults) do db[k] = v end
    applyPosition(); applyTheme(db.theme); setLocked(true); hud:Show(); currentMode = nil; update()
    for _, s in ipairs(allSlots) do hud.fitLabel(s) end
    LOC.setLang(db.lang); LOC.retext()   -- 2.4.10: the language is a setting too (back to Auto)
    if hud.minimapUpdate then hud.minimapUpdate() end
    if hud.fade and hud.fade.refresh then hud.fade.refresh() end
    say(T("everything reset."))
  else
    local n = 0
    for _ in pairs(known) do n = n + 1 end
    if C.forms then   -- Druid HUD's status: the mode and the resto detection, no talent points
      say(T("v%s: mode %s; theme %s; resto detection %s (%s); %d spells known; scale %.2f; %s; Clearcasting tracking %s; mana regen %s."):format(
        VERSION, currentMode or "none", db.theme, db.healer, T(C.isHealer(db, known) and "resto" or "not resto"), n, db.scale,
        T(db.locked and "locked" or "unlocked"), T(db.overlay and "on" or "off"),
        T(regen.ticking and "in 2-second ticks" or (regen.gainAt and "continuous" or "not seen yet"))))
    else
    say(T("v%s: spec %s (%s; talent points %s); theme %s; %d spells known; scale %.2f; %s%s."):format(
      VERSION, currentMode or "none", T(MODES[db.spec] and "your pick" or "auto"), hud.specText(), db.theme, n, db.scale,
      T(db.locked and "locked" or "unlocked"), C.clearcasting and T(db.overlay and "; Clearcasting tracking on" or "; Clearcasting tracking off") or ""))
    end
    say(T("real auras in combat (Blizzard's mirrors): %s."):format(hud.mirStatus()))
    if C.forms then
      say(T("/chud alone opens the menu. Commands: status, debug, edit, check, language auto/en/de/fr/es/ru, always on/off, idlefade on/off/auto, health on/off, healthcolor red/green, power on/off, formname on/off, energy on/off, shiftmarks on/off, pips on/off, side on/off/horizontal/vertical, minimap on/off, nametags on/off, namesize 7-10, unlock, lock, scale N, gap N, vertical 0-100, compact on/off, opacity 10-100, theme wildshape/wild/radiant/plain/smooth/forged/flat/crimson/azure/emerald/violet/amber/midnight, combo bar/circles/diamonds/squares/stars, anim on/off (or glow/shift/shimmer/particles), preview moonkin/nightelf/tauren/skyborne/off, resto auto/on/off, balance auto/on/off, overlay on/off, mirrors on/off, test, showall, hide, show, reset."))
    else
    say(T("/chud alone opens the menu. Commands: status, spec auto/%s, debug, edit, check, language auto/en/de/fr/es/ru, always on/off, idlefade on/off/auto, health on/off, healthcolor red/green, power on/off, formname on/off, utility on/off, side on/off/horizontal/vertical, minimap on/off, nametags on/off, namesize 7-10, unlock, lock, scale N, gap N, vertical 0-100, compact on/off, opacity 10-100, theme wildshape/wild/radiant/plain/smooth/forged/flat/crimson/azure/emerald/violet/amber/midnight, combo bar/circles/diamonds/squares/stars, anim on/off, mirrors on/off, test, showall, hide, show, reset."):format(table.concat(hud.SPECS, "/")))
    end
  end
  refreshMenu()
end

-- WildCHUD 0.2.11: keep the game's native spell alerts off while WildCHUD's bundled SpellActivationOverlay alerts are on.
function hud.muteGameAlerts()
  if _G.WildCHUDSAOExternal then return end
  if WildCHUDSADB and WildCHUDSADB.alert and WildCHUDSADB.alert.enabled == false then return end
  local getBool = (C_CVar and C_CVar.GetCVarBool) or GetCVarBool
  local setCvar = (C_CVar and C_CVar.SetCVar) or SetCVar
  if getBool and setCvar then
    local ok, on = pcall(getBool, "displaySpellActivationOverlays")
    if ok and on then pcall(setCvar, "displaySpellActivationOverlays", false) end
  end
end

local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:RegisterEvent("PLAYER_ENTERING_WORLD")
pcall(f.RegisterEvent, f, "CVAR_UPDATE")   -- 0.2.11: keep the game's spell alerts muted
f:RegisterEvent("SPELLS_CHANGED")
pcall(f.RegisterEvent, f, "BAG_UPDATE_DELAYED")   -- 2.1.15: consumables
-- 2.1.9: talent changes; 0.2.0: every event that can change the spec (unknown events error, hence pcall)
for ev in pairs(hud.TALENT_EVENTS) do pcall(f.RegisterEvent, f, ev) end
if not C.NO_FORM_EVENT then   -- Shaman HUD 0.1.0: none (its rows never follow Ghost Wolf)
  f:RegisterEvent("UPDATE_SHAPESHIFT_FORM")   -- 0.2.0: the rows stay; a stance changes which moves can be used
else
  pcall(f.RegisterEvent, f, "UPDATE_SHAPESHIFT_FORM")   -- WildCHUD 0.2.16: the stance / aura bar still follows a form change
end
f:RegisterEvent("PLAYER_TARGET_CHANGED")
f:RegisterEvent("PLAYER_REGEN_ENABLED")
f:RegisterEvent("PLAYER_REGEN_DISABLED")
f:RegisterEvent("PLAYER_DEAD")
f:RegisterEvent("SPELL_UPDATE_COOLDOWN")
pcall(f.RegisterEvent, f, "PLAYER_EQUIPMENT_CHANGED")   -- 0.3.8: Shield Bash's red follows the off hand; Rogue HUD 0.1.0: so does the off hand's poison slot
if C.imbue then   -- Rogue HUD 0.1.0: a class with weapon imbues (its file's C.imbue)
  pcall(f.RegisterUnitEvent, f, "UNIT_INVENTORY_CHANGED", "player")   -- a poison or imbue put on (Blizzard's buff frame)
end
if C.totems then pcall(f.RegisterEvent, f, "PLAYER_TOTEM_UPDATE") end   -- Shaman HUD 0.1.0: a totem down, run out or destroyed
f:RegisterUnitEvent("UNIT_POWER_FREQUENT", "player")
pcall(f.RegisterUnitEvent, f, "UNIT_HEALTH", "player", "target")   -- 2.4.6: the health bar; 0.3.6: Execute's range
pcall(f.RegisterUnitEvent, f, "UNIT_MAXHEALTH", "player")
if hud.healUpdate then pcall(f.RegisterUnitEvent, f, "UNIT_HEAL_PREDICTION", "player") end   -- 2026-12-08: incoming heals
f:RegisterUnitEvent("UNIT_AURA", "player", "target")
f:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
f:RegisterUnitEvent("UNIT_SPELLCAST_SENT", "player")
pcall(f.RegisterEvent, f, "UPDATE_SHAPESHIFT_FORMS")   -- WildCHUD 0.2.16: stance / aura bar list
pcall(f.RegisterEvent, f, "UPDATE_SHAPESHIFT_COOLDOWN")
pcall(f.RegisterEvent, f, "PLAYER_SWING")   -- 0.2.26: native swing timer
pcall(f.RegisterUnitEvent, f, "UNIT_ATTACK_SPEED", "player", "target")
pcall(f.RegisterEvent, f, "WEAPON_SLOT_CHANGED")
f:SetScript("OnEvent", function(self, event, a1, a2, a3, a4)
  if event == "ADDON_LOADED" then
    if a1 ~= ADDON then return end
    -- WildCHUD 0.2.2: one-time copy of settings from CHUD, including every spec and form layout.
    if not (type(WildCHUDDB) == "table" and WildCHUDDB.__chudCopied) then
      local src = CHUDDB or ClassHUDDB
      if type(src) == "table" then
        local copy = hud.copyTable(src)
        copy.__chudCopied = true
        WildCHUDDB = copy
        if type(SpellActivationOverlayDB) == "table" and not WildCHUDSADB then
          WildCHUDSADB = hud.copyTable(SpellActivationOverlayDB)
        end
      end
    end
    WildCHUDDB = WildCHUDDB or {}
    db = WildCHUDDB
    -- WildCHUD keeps each class's settings apart: the specs' keys repeat across classes (holy, protection)
    db[CLASS] = db[CLASS] or {}; db = db[CLASS]
    for k, v in pairs(defaults) do if db[k] == nil then db[k] = v end end
    hud.db = db   -- WildCHUD 0.1.0: the saved table the Wildshape files read (Druid HUD's own; WildCHUD's druid part)
    -- 2.4.6 dev builds kept health as one switch (db.health); it is per form now, so an off carries to every form
    if db.health == false then hud.setHealthAll(false) end
    db.health = nil
    db.theme = THEME_NAME[db.theme] or defaults.theme
    if not ({ bar = true, circles = true, diamonds = true, squares = true, stars = true })[db.comboStyle] then db.comboStyle = defaults.comboStyle end
    -- 0.3.5: layouts saved under 0.1.0's stance keys (battle, defensive, berserker) belong to no spec; dropped, or
    -- they would keep "Edit layout in use" greying out Lock with nothing left to edit (his saved file had two)
    for _, k in ipairs({ "sockets", "pieceHidden", "hidden", "formShown" }) do
      local t = db[k]
      if type(t) == "table" then
        for f in pairs(t) do if not MODES[f] then t[f] = nil end end
        if not next(t) then db[k] = nil end
      end
    end
    -- Rogue HUD 0.1.0: the poison bar was a piece of its own for a while (his: "put the mh and oh poisons back on the
    -- bottom bar"); its saved place, dock and hidden switch go, so nothing left of it reads as a layout in use
    for _, k in ipairs(C.imbue and { "sockets", "pieceHidden" } or {}) do
      local t = db[k]
      if type(t) == "table" then
        for f, S in pairs(t) do
          if type(S) == "table" then
            S.poison, S.dock = nil, nil
            if S.pfloat then S.pfloat.poison = nil; if not next(S.pfloat) then S.pfloat = nil end end
            if S.order then for _, p in ipairs(S.order) do if p == "poison" then S.order = nil; break end end end
            if not next(S) then t[f] = nil end
          end
        end
        if not next(t) then db[k] = nil end
      end
    end
    db.probe, db.diagnostics = nil, nil   -- 2.2.3: the debug recorders are gone; clear what older versions kept
    db.sideX, db.sideY = nil, nil   -- WildCHUD 0.2.1: old screen spots; the proc bar now docks inside the HUD
    LOC.setLang(db.lang); LOC.retext()   -- 2.4.10: the language (nil: the game's)
    self:UnregisterEvent("ADDON_LOADED")
    applyPosition()
    applyTheme(db.theme)
    if hud.hasEditLayout() then db.locked = true end   -- Unlock is out while an Edit layout is in use
    setLocked(db.locked)
    hud.syncCustom()   -- personal addition: load the saved custom tracked icons
    if hud.minimapUpdate then hud.minimapUpdate() end   -- WildCHUD 0.2.6
    if not db.shown then hud:Hide() end
    if hud.stanceRefresh then hud.stanceRefresh() end
    if hud.wstUpdate then pcall(hud.wstUpdate) end
    C_Timer.After(0, function() if hud.stance and hud.stance.arm then hud.stance.arm() end end)
    return
  end
  if not db then return end
  if event == "BAG_UPDATE_DELAYED" or event == "PLAYER_EQUIPMENT_CHANGED" or event == "UNIT_INVENTORY_CHANGED"
      or event == "SPELLS_CHANGED" or event == "PLAYER_ENTERING_WORLD" then
    hud.itemGen = (hud.itemGen or 0) + 1
  end
  if event == "UPDATE_SHAPESHIFT_FORMS" then
    if hud.stanceRefresh then hud.stanceRefresh() end
    return
  elseif event == "UPDATE_SHAPESHIFT_COOLDOWN" then
    if hud.stanceUpdate then hud.stanceUpdate() end
    return
  elseif event == "UPDATE_SHAPESHIFT_FORM" then
    if hud.stanceUpdate then hud.stanceUpdate() end
    if C.NO_FORM_EVENT then return end
  end
  if event == "PLAYER_SWING" then
    if hud.wst and hud.wst.onEvent then hud.wst.onEvent(a1, a2) end
    return
  elseif event == "UNIT_ATTACK_SPEED" or event == "WEAPON_SLOT_CHANGED" then
    if hud.wst and hud.wst.refresh then hud.wst.refresh(event == "WEAPON_SLOT_CHANGED") end
    return
  elseif event == "UNIT_POWER_FREQUENT" then
    onManaChanged()
    hud.requestUpdate()
    return
  elseif event == "UNIT_HEAL_PREDICTION" then
    hud.healUpdate()                                         -- 2026-12-08: the heal bar alone, no full redraw
    return
  elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
    onCast(a3)
    onDebuffCast(a3)
    onSelfBuffCast(a2, a3)
    hud.onNoteCast(a2, a3)   -- WildCHUD 0.1.0 (Druid HUD's Innervate)
    onSpellcast(a3)
    hud.onStackCast(a3)
    if CLASS == "MAGE" and hud.abc.cast(a3) then C_Timer.After(0.4, update); C_Timer.After(1.1, update) end
    hud.onTotemCast(a3)   -- 0.1.0: the totem slot's picture while the game keeps it secret
    if C.TOTEM_SLOT and not secret(a3) and a3 ~= nil and C.TOTEM_SLOT[spellNameOf(a3) or ""] then update() end   -- Shaman HUD 0.1.0: the secret test first
    return
  elseif event == "UNIT_SPELLCAST_SENT" then
    onSpellSent(a2, a3)
    return
  elseif event == "UNIT_HEALTH" and a1 == "target" then
    -- 0.3.6: the whole HUD redraws only when Execute's 20% is crossed (the 0.5 s tick covers the rest)
    if not hud.underWatch then return end
    local r = hud.targetUnder(hud.underWatch)
    if r == hud.underLast then return end
    hud.underLast = r
  elseif event == "UNIT_AURA" and a1 == "target" then
    onTargetAuraChanged()
    onTargetAura(a2)
    hud.requestUpdate()
    return
  elseif event == "UNIT_AURA" then
    hud.requestUpdate()
    return
  elseif event == "PLAYER_TARGET_CHANGED" then
    wipe(tracked); wipe(pending)
    hud.mirTarget()
    hud.rangesDirty = true
    if hud.wst and hud.wst.refreshTarget then hud.wst.refreshTarget(true); if hud.wst.update then hud.wst.update() end end
  elseif event == "PLAYER_DEAD" then
    wipe(buffMemory)
    hud.abc.n, hud.abc.at = 0, nil
    wipe(castTimers)   -- 2.1.33, his: "a death ends combat so the timers should decay upon death"
    pendingCast = nil
    if hud.wst and hud.wst.dead then hud.wst.dead() end
  elseif event == "CVAR_UPDATE" then
    if a1 == nil or a1 == "displaySpellActivationOverlays" then hud.muteGameAlerts() end
  elseif event == "BAG_UPDATE_DELAYED" or (C.imbue and event == "PLAYER_EQUIPMENT_CHANGED") then
    currentMode = nil   -- 2.1.15: a consumable gained or used up can add or drop its slot; 0.1.0: a weapon swap
  elseif hud.TALENT_EVENTS[event] then
    hud.readTalents(); currentMode = nil
  elseif event == "SPELL_UPDATE_COOLDOWN" or event == "UNIT_HEALTH" or event == "UNIT_MAXHEALTH" then
    hud.requestUpdate()
    return
  elseif event == "PLAYER_ENTERING_WORLD" or event == "SPELLS_CHANGED" then
    scanSpellbook()
    hud.mirScanBook()
    hud.readTalents()
    if hud.stanceRefresh then hud.stanceRefresh() end
    if hud.wst and hud.wst.refresh then hud.wst.refresh() end
    if hud.wstUpdate then pcall(hud.wstUpdate) end
    currentMode = nil
    regen.last = nil
    hud.rangesDirty = true
    if event == "PLAYER_ENTERING_WORLD" and not f.conflictChecked then
      f.conflictChecked = true
      local loadedFn = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
      local function hasAddon(name)
        if not loadedFn then return false end
        local ok, v = pcall(loadedFn, name)
        return ok and v and true or false
      end
      if hasAddon("CHUD") or hasAddon("ClassHUD") then
        say(T("CHUD is also loaded. CHUD and WildCHUD both include SpellActivationOverlay. WildCHUD's built-in copy is off. Disable CHUD."))
      elseif hasAddon("SpellActivationOverlay") then
        say(T("Standalone SpellActivationOverlay is also loaded. WildCHUD's built-in copy is off. Disable standalone SpellActivationOverlay to use WildCHUD's copy and its settings."))
      elseif _G.WildCHUDSAOExternal then
        say(T("%s is also loaded. WildCHUD's built-in SpellActivationOverlay is off to prevent double procs."):format(_G.WildCHUDSAOExternal))
      end
      -- WildCHUD 0.2.9: turn off the game's own spell alerts so only WildCHUD's SpellActivationOverlay alerts show.
      hud.muteGameAlerts()   -- 0.2.11: also runs on CVAR_UPDATE
    end
    if event == "PLAYER_ENTERING_WORLD" and not f.greeted then
      f.greeted = true
      say(T(C.forms and "v%s loaded. /chud unlock to move it, /chud test to see the Clearcasting brackets."   -- Druid HUD's
        or "v%s loaded. /chud opens the menu."):format(VERSION))
    end
  end
  update()
end)

-- WildCHUD 0.2.6: the 0.5 s and 0.2 s tickers pause while the HUD is hidden or fully faded, so an idle
-- display costs almost nothing. Events still wake the HUD when combat, a target, or a form change needs it.
function hud.idle()
  if not db or not db.shown then return true end
  if (hud:GetAlpha() or 0) <= 0.001 and not (hud.edit and hud.edit.on) and not hud.testing then return true end
  return false
end
C_Timer.NewTicker(0.5, function() if not hud.idle() then update() end end)
-- 0.1.9: range changes as you move and no event says so. Five times a second (Blizzard's bars' pace) each shown slot
-- asks again; only a change redraws.
C_Timer.NewTicker(0.2, function()
  if hud.idle() then return end
  for _, list in ipairs(hud.rangeLists) do
    for _, s in ipairs(list) do
      if s.rangeDef and s:IsShown() then
        local r = hud.outOfRange(s.rangeDef) and true or nil
        if r ~= s.rangeNow then s.rangeNow = r; update(); return end
      end
    end
  end
end)

-- WildCHUD 0.1.0 (Druid HUD 2.1.0-2.4.6): the floating combo points, for a class file that switches them on (C.pips).
-- Druid HUD's block as it stands; its dated notes are Druid HUD's. Only the druid's builds carry it (--@druid).
if C.pips then
---------------------------------------------------------------------------------------------
-- Combo pips over the mob that holds your points (2.1.0). Built and signed off in the Feral
-- Helper 0.2.6-0.2.12 (2026-10-01, his "combo point visuals are vetted"), then moved here at
-- his ask: "the combo points tracker should be baked into druidhud as combo points are just
-- a part of the feral class and this has nothing to do with a rotation".
--   * the mob is the target of your last builder, by GUID; an empty pool clears it (not
--     within 1 s of a builder: the cast event arrives before the combo update). A finisher
--     does not clear it by itself: its cast succeeds even when the hit misses, is dodged or
--     parried, and then the points stay on the mob (his report, 2026-10-02: a missed Rip
--     wiped the pips); the pool reading 0 is what says they were spent
--   * 2.4.2: in dungeons the game hides every GUID (UnitGUID of the target and of each nameplate is
--     SECRET there: PipProbe, his party run 2026-10-10), so the mob is held as the nameplate
--     unit it had at the builder and let go when that nameplate is removed; plate tokens,
--     GetNamePlateForUnit("target") and UnitIsUnit all stayed plain in that run
--   * drawn on that mob's base nameplate (enemy nameplates on); Plater and ThreatPlates hang
--     their frames on the same base plate, and nothing here touches theirs
--   * a redrawn HD socket and jewel (media\CP_socket, CP_gem; WoWAddonDev\DruidHUD_Feral\dev\
--     art\make_combo_hd.py) after Blizzard's Interface\ComboFrame\ComboPoint (file 130973)
--   * the jewel ramps like the combo row, yellow at 1 to red at 5, step 5 Forever's deep red
--   * searched only while you hold points
---------------------------------------------------------------------------------------------
do
  local CP_K, CP_STEP, PIP_RISE = 1.95, 30, 10
  local CP_SIZE = 12 * CP_K
  local PIP_RAMP = { { 1, 0.85, 0.2 }, { 1, 0.68, 0.15 }, { 1, 0.52, 0.1 }, { 1, 0.36, 0.1 }, { 0.9, 0.07, 0.07 } }
  local BUILDERS = C.PIP_BUILDERS   -- the class file's: the moves that put points on a mob

  local pips = CreateFrame("Frame", "WildCHUDComboPips", UIParent)
  pips:SetSize(4 * CP_STEP + CP_SIZE, CP_SIZE)
  pips:SetFrameStrata("HIGH")
  pips.gems = {}
      for i = 1, 5 do
      local s = pips:CreateTexture(nil, "BACKGROUND")
      s:SetTexture(MEDIA .. "CP_socket")
      s:SetSize(CP_SIZE, CP_SIZE)
      s:SetPoint("TOPLEFT", (i - 1) * CP_STEP, 0)
      local g = pips:CreateTexture(nil, "ARTWORK")
      g:SetTexture(MEDIA .. "CP_gem")
      g:SetAllPoints(s)
      g:Hide()
      pips.gems[i] = g
      pips.socks = pips.socks or {}
      pips.socks[i] = s
    for _, t in ipairs({ s, g }) do   -- smooth when scaled, as Blizzard's own combo art
      if t.SetTexelSnappingBias then pcall(t.SetTexelSnappingBias, t, 0) end
      if t.SetSnapToPixelGrid then pcall(t.SetSnapToPixelGrid, t, false) end
    end
  end
  pips:Hide()

  local owner, ownerToken, ownerAt   -- the mob's GUID, or its nameplate unit where GUIDs are secret
  local function targetGUID()
    local g
    pcall(function() g = UnitGUID("target") end)
    return plain(g)
  end
  local function targetPlateToken()
    local t
    pcall(function()
      local plate = C_NamePlate.GetNamePlateForUnit("target")
      t = plate and (plate.namePlateUnitToken or (plate.UnitFrame and plate.UnitFrame.unit))
    end)
    return plain(t)
  end
  local function targetIsOwner()
    if owner then return targetGUID() == owner end
    local same
    if ownerToken then pcall(function() same = UnitIsUnit("target", ownerToken) end) end
    return plain(same) == true
  end
  local function pool()
    local a, b
    pcall(function() a = UnitPower("player", hud.cc.COMBO) end)
    pcall(function() if GetComboPoints then b = GetComboPoints("player", "target") end end)
    a, b = plain(a), plain(b)
    if a then return a end
    if b and targetIsOwner() then return b end
    return nil
  end
  local function ownerPlate()
    local found
    pcall(function()
      if not owner then found = C_NamePlate.GetNamePlateForUnit(ownerToken); return end
      for _, plate in ipairs(C_NamePlate.GetNamePlates() or {}) do
        local u = plate.namePlateUnitToken or (plate.UnitFrame and plate.UnitFrame.unit)
        if u and plain(UnitGUID(u)) == owner then found = plate; return end
      end
    end)
    return found
  end

  local function updatePips()
    if db and db.pips == false then pips:Hide(); return end   -- 2.4.6: the Floating combo points box
    if not owner and not ownerToken then pips:Hide(); return end
    local n = pool()
    if n == 0 and GetTime() - (ownerAt or 0) > 1.0 then owner, ownerToken = nil, nil end
    if not n or n <= 0 then pips:Hide(); return end
    local plate = ownerPlate()
    if not plate then pips:Hide(); return end
    pips:ClearAllPoints()
    pips:SetPoint("BOTTOM", plate, "TOP", 0, PIP_RISE)
    local c = PIP_RAMP[math.min(5, n)]
    local style = hud.comboStyleNow()
    local files = style ~= "bar" and hud.comboPipFiles[style] or nil
    for i = 1, 5 do
      local sock, g = pips.socks and pips.socks[i], pips.gems[i]
      if sock then sock:SetTexture(MEDIA .. (files and files[1] or "CP_socket")) end
      g:SetTexture(MEDIA .. (files and files[2] or "CP_gem"))
      g:ClearAllPoints()
      if files then
        g:SetPoint("CENTER", sock, "CENTER"); g:SetSize(CP_SIZE * 0.62, CP_SIZE * 0.62)
      else
        g:SetPoint("TOPLEFT", sock, "TOPLEFT"); g:SetSize(CP_SIZE, CP_SIZE)
      end
      if i <= n then g:SetVertexColor(c[1], c[2], c[3]); g:Show() else g:Hide() end
    end
    pips:Show()
  end

  local ev = CreateFrame("Frame")
  ev:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
  ev:RegisterEvent("NAME_PLATE_UNIT_REMOVED")   -- the plate a dungeon mob was held by is gone
  ev:SetScript("OnEvent", function(_, event, unit, _, spellID)
    if event == "NAME_PLATE_UNIT_REMOVED" then
      if ownerToken and plain(unit) == ownerToken then ownerToken = nil; updatePips() end
      return
    end
    local name = spellNameOf(spellID)
    if name and BUILDERS[name] then
      owner, ownerAt = targetGUID(), GetTime()
      ownerToken = not owner and targetPlateToken() or nil
    end
    updatePips()
  end)
  C_Timer.NewTicker(0.1, function()
    if (owner or ownerToken) and db and db.shown and (hud:GetAlpha() or 0) > 0.001 then updatePips() end
  end)
end
end
