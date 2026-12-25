-- Druid, for WildCHUD: what each form shows. (c) 2026 LimJahey1337, all rights reserved.
-- WildCHUD's class file (2026-10-23 [B]), cut out of Druid HUD 2.4.7 (362a4ea) by dev\port_druid.py. Druid HUD
-- stays its own add-on, untouched (his rule: "not actually altering druidhud but its our template"); WildCHUD
-- steps aside while it is loaded.
--
--   The display follows your form, not your talents: Cat, Bear, Moonkin (Balance), and out of form Resto (once
--   Swiftmend or Wild Growth is learned) or Caster. The menu's Caster HUD picks by hand. Three looks and Druid
--   HUD's fourth, Wildshape (the form's art round the bars); Clearcasting's vines, orange in cat or bear, green
--   otherwise; Innervate with the friend it went on; the Omen of Clarity cooldown; combo points over the target.

local _, ns = ...
local C = {}
ns.classes = ns.classes or {}
ns.classes.DRUID = C
C.standalone = "DruidHUD"   -- the class's own HUD: WildCHUD steps aside while it is loaded
C.code = "DHUD"   -- share codes: Druid HUD's own prefix in both, so a layout moves either way
C.SPECS = { "level", "healer", "cat", "bear", "balance" }   -- the forms, in Druid HUD's share-code order
C.LETTERS = { level = "l", healer = "h", cat = "c", bear = "b", balance = "m" }   -- each form's letter in a share code: never change one
C.LEVELING = "level"   -- the display with nothing else to go on (Caster)
C.LABEL_SAMPLE = "Innervate"   -- a long name of the class's, for the name under the icons
C.COLOR = "ff7d0a"   -- the chat line's name color (the class color)
C.EDIT_FORMS = { level = "Caster", healer = "Resto", cat = "Cat", bear = "Bear", balance = "Moonkin" }   -- edit mode's names
C.ADD_FROM = { "healer", "balance", "cat", "bear", "level" }   -- "Add from other forms": its order
C.forms = true   -- the core's optional forms piece: the display by form (C.modeKey), the Caster HUD pick, the words
C.wildshape = true   -- the core's optional Wildshape theme (src\druid\, media\wildshape\)
C.clearcasting = true   -- the core's optional clearcasting piece: the vines
C.CC_ART = { feral = 510823, caster = 450929 }   -- the vines by file number: cat and bear (mode.feral), the rest
C.pips = true   -- the core's optional floating combo points
C.NO_UTIL = true   -- no utility row: Druid HUD's four pieces, so its share codes read both ways
C.CAST_NOTE = { ["Innervate"] = true }   -- cast on a friend: timed from your cast, the friend's name over it
C.SPENT_BY_CAST = "Nature's Swiftness"   -- a buff your next cast spends
C.AURAS_UNLEARNED = true   -- Druid HUD's rule: debuffs and heals over time show whenever the client has the spell
C.LONG_AFTER = "Thorns"   -- a bottom-row slot with no after follows Thorns, as does the top row's overflow
C.CC_SEEN = "omenSeen"   -- Druid HUD's saved names for what it has seen, so its saved table means the same
C.STACKS_SEEN_KEY = { Eclipse = "eclipseSeen" }
C.MAXSLOTS = 12   -- the top row's most icons (Druid HUD's since 2.1.4; the core's 16 is every spec's full row)

local MODES = {
  -- 2.1.8, his rule (2026-10-05): "the way the hud should be sorted is short cooldowns and
  -- bleeds/debuffs, long cooldowns/buffs ... generally short cooldowns are classified as 10
  -- seconds or less but for us we can just include shifting power since its also integral to
  -- the dps rotation. defensives can be placed with mark of the wild and that row of
  -- trackers". slots = the top row; long = the bottom row, ahead of the shared BUFFROW, with
  -- defensives last so they sit beside Mark of the Wild. 2.1.10, his change: "lets change our
  -- rule to 1 minute instead of 10 seconds" - a cooldown of 60 s or less is short. Lengths are
  -- Classic's unless Forever's are known; a defensive stays beside Mark whatever its length.
  cat = {
    label = "Cat", color = { 1, 0.85, 0.2 }, combo = true, feral = true, power = "Energy", manaUnder = true,
    -- 2.1.27, his rule: "Shared icons share the same screen location if possible, faerie fire
    -- first on all specs". Faerie Fire is first everywhere; cat and bear share Charge second;
    -- Clearcasting is sixth in cat, leveling and Balance; Moonfire and Roots follow Faerie Fire
    -- in leveling and Balance. Rows are centred, so a shorter row shifts by half an icon.
    slots = {
      -- Forever has no Feral version: plain Faerie Fire works in every form (his word,
      -- 2026-10-01). Classic's talent version takes the slot where it exists.
      { kind = "debuffcd", name = "Faerie Fire", short = "FF", unlessKnown = "Faerie Fire (Feral)" },
      { kind = "debuffcd", name = "Faerie Fire (Feral)", short = "FF", legacy = true },
      -- 2.1.4 (his picks, 2026-10-05). Feral Charge is one Forever talent with a cat and a
      -- bear version; the spellbook name is unconfirmed, so each slot takes the first of
      -- these names the spellbook has (alt).
      { kind = "cd", name = "Feral Charge (Cat)", alt = { "Feral Charge - Cat" }, short = "Charge" },
      { kind = "debuff", name = "Rip" }, { kind = "debuff", name = "Rake" },
      { kind = "active", name = "Tiger's Fury", legacy = true },
      -- Forever replaced Tiger's Fury with Shifting Power (+40 energy, no buff): a plain
      -- cooldown, ready or counting down (his ask, 2026-10-05: "shifting power only has 2
      -- states, on cooldown, or not on cooldown"). Unknown spells are not drawn, so each
      -- character shows whichever of the two it has.
      -- 2.1.7: blue when the mana isn't there (Blizzard's own out-of-mana look; the game's
      -- yes/no is the one mana reading an addon gets on Forever, where mana is secret even
      -- out of combat, measured 2026-10-05).
      { kind = "cd", name = "Shifting Power", short = "Shift", powerTint = true },   -- 2.4.0, his: "shifting can be changed to shift"
      -- A proc spent in the rotation, like Shifting Power: top row.
      { kind = "buff", name = "Clearcasting", fitOwn = true, ccIcon = true, icon = "Interface\\Icons\\Spell_Shadow_ManaBurn" },
    },
    long = {
      -- 2.1.23, his order for cat: "mark thorns dash berserk tea grasp omen" (2.1.22 had Dash
      -- and Berserk first). after = the shared-row buff these follow, in this order.
      -- 2.5.2 (2026-11-20 [C]), his "yes fix all of the hud addons according to the changes": Forever's launch took
      -- Berserk out of the Feral tree (Nov 3 notes; Primal Bite has its row 7 place), so its slot is gone here and in
      -- bear; it never drew in play (unlearned), so no icon moves and no Action bar key changes.
      { kind = "active", name = "Dash", after = "Thorns" },
      { kind = "item", ids = { 7676 }, short = "Tea", after = "Thorns" },   -- 2.1.15: Thistle Tea
    },
  },
  bear = {
    label = "Bear", color = { 0.9, 0.25, 0.2 }, feral = true, power = "Rage", manaUnder = true,
    -- 2.1.25, his order for bear's top row: "FF Charge Growl Lacerate Bite Enrage Bash Demo".
    slots = {
      { kind = "debuffcd", name = "Faerie Fire", short = "FF", unlessKnown = "Faerie Fire (Feral)" },
      { kind = "debuffcd", name = "Faerie Fire (Feral)", short = "FF", legacy = true },
      { kind = "cd", name = "Feral Charge (Bear)", alt = { "Feral Charge - Bear", "Feral Charge" }, short = "Charge" },
      -- 2.1.21, his ask: "one last thing we havent tracked for bear is taunt". Growl: a short
      -- cooldown, so top row; its taunt shows when the tooltip or the aura gives a length.
      { kind = "debuffcd", name = "Growl" },
      -- 2.1.4: Primal Bite (Forever's bear Mangle, 6 s cooldown) and Lacerate as a plain
      -- bleed timer, no stack count (stacks are unreadable in combat; each landed cast
      -- restarts the timer).
      { kind = "debuff", name = "Lacerate" },
      { kind = "cd", name = "Primal Bite", short = "Bite" },
      { kind = "active", name = "Enrage" }, { kind = "debuffcd", name = "Bash" },
      { kind = "debuff", name = "Demoralizing Roar", short = "Demo" },   -- 2.1.20 labels: his picks
      -- Bear Form can proc Clearcasting too (Omen of Clarity); every other form had this slot, bear did not.
      { kind = "buff", name = "Clearcasting", fitOwn = true, ccIcon = true, icon = "Interface\\Icons\\Spell_Shadow_ManaBurn" },
    },
    -- 2.1.24, his order for bear: "Mark Thorns AoE Regen Berserk Rage Grasp Omen".
    long = {
      { kind = "debuffcd", name = "Challenging Roar", short = "AoE", after = "Thorns" },
      { kind = "active", name = "Frenzied Regeneration", short = "Regen", after = "Thorns" },
      -- 2.1.15: rage potions, best first (Classic item IDs: Mighty, Great, plain). The count is
      -- all of them; the icon is the best one you carry.
      { kind = "item", ids = { 13442, 5633, 5631 }, short = "Rage", after = "Thorns" },
    },
  },
  -- 2.4.0 names, his (2026-10-09): "Clearcasting can be CC genuinely", "Regrow is Regrowth", "Natures
  -- grasp needs to be normalized to NG", "faerie fire feral and faerie fire , both can be FF".
  healer = {
    label = "Resto", color = { 0.3, 0.6, 1 }, mana = true,
    slots = {
      -- 2.4.0, his order (2026-10-09): "resto order: swiftmend wild regrowth rejuv ns clearcasting". Nature's
      -- Swiftness came up from the bottom row ("its pivotal to resto"); Clearcasting shows in Plain only.
      -- 2.1.30, his call: "wild growth should only be tracked as a cooldown anyways. thats too complicated to
      -- mimic a smart heal" (it heals the target's whole party). 2.1.32: HoT timers kept (his: "until it becomes
      -- an issue theres no reason to purge them"); the 2.1.31 no-HoT build is a variant .bak.
      { kind = "cd", name = "Swiftmend" },
      { kind = "cd", name = "Wild Growth" },
      { kind = "hot", name = "Regrowth" },
      { kind = "hot", name = "Rejuvenation", short = "Rejuv" },
      { kind = "active", name = "Nature's Swiftness", short = "NS" },   -- 2.1.28: his label (read as a second Swiftmend)
      { kind = "buff", name = "Clearcasting", fitOwn = true, ccIcon = true, icon = "Interface\\Icons\\Spell_Shadow_ManaBurn" },
    },
    long = {
      -- 2.4.0, his: "swap innervate with natures swiftness, then it has its space".
      { kind = "active", name = "Innervate", onTarget = true },
      -- 2.1.15: mana potions, best first (Classic IDs, Major to Minor); the count is every rank
      -- you carry, the icon the best one (2.1.16, his: "make the mana potions show your best too";
      -- Major's icon when you carry none).
      { kind = "item", ids = { 13444, 13443, 6149, 3827, 3385, 2455 }, short = "Mana" },
    },
  },
  level = {
    label = "Caster", color = { 0.5, 0.85, 0.4 }, mana = true,   -- 2026-10-17, his: "Caster is the proper term"
    slots = {
      -- 2.4.0, his order: "caster order: ff moonfire roots regrowth rejuv clearcasting".
      { kind = "debuff", name = "Faerie Fire", short = "FF" }, { kind = "debuff", name = "Moonfire" }, { kind = "debuff", name = "Entangling Roots", short = "Roots" },
      { kind = "hot", name = "Regrowth" }, { kind = "hot", name = "Rejuvenation", short = "Rejuv" },
      { kind = "buff", name = "Clearcasting", fitOwn = true, ccIcon = true, icon = "Interface\\Icons\\Spell_Shadow_ManaBurn" },
    },
    long = {
      { kind = "active", name = "Innervate", onTarget = true },
    },
  },
  -- 2.1.9 (his ask: "a command for me to enable balance's hud"). Same sort; his rule: "a
  -- bleed is a dot, any rule applying to a bleed applys to a dot". Spells from Forever's
  -- Balance tree (Wowhead's Forever calculator, read 2026-10-05).
  balance = {
    label = "Balance", color = { 0.6, 0.5, 1 }, mana = true,
    slots = {
      -- 2.4.0, his order (2026-10-09): "balance order: hurricane ff swarm moonfire grace eclipse roots
      -- clearcasting".
      { kind = "cd", name = "Hurricane" },
      { kind = "debuff", name = "Faerie Fire", short = "FF" }, { kind = "debuff", name = "Insect Swarm", short = "Swarm" },
      { kind = "debuff", name = "Moonfire" },
      -- 2.1.35, his ask: "the only other thing we want to track is natures grace procs". Forever's
      -- Nature's Grace: "All non-periodic spell criticals grace you with a blessing of nature,
      -- increasing your spellcasting speed and reducing your global cooldown by 10% for 3 sec."
      -- In combat the buff is hidden but Wrath's cast time is not (his probe: 1875 ms, plain, in
      -- and out of combat): Wrath at 95% of its usual time or less = the proc. Eclipse only touches
      -- Starfire, so Wrath stays a clean signal. Out of combat the real buff is read.
      { kind = "castproc", name = "Nature's Grace", short = "Grace", probe = "Wrath", factor = 0.95, dur = 3, iconSpell = 16880 },
      -- His placement: "eclipse stacks will be wherever clearcasting ends up". A passive
      -- talent (never in the spellbook): shown when the talents read say so or once the buff
      -- has been seen. Counted from casts in combat (buffs on you are hidden then): each Wrath
      -- adds 2 charges ("your next 2 Starfire spells", unconfirmed per cast), up to 4, and
      -- restarts 15 s; each Starfire spends one. Out of combat the real buff wins.
      { kind = "stacks", name = "Eclipse", iconSpell = 408248, iconFrom = "Starfire",   -- 2.1.36: Eclipse's own icon by spell ID (Forever's talent, Wowhead data); Starfire only as a fallback
         gain = "Wrath", gainN = 2, spend = "Starfire", max = 4, dur = 15 },
      { kind = "debuff", name = "Entangling Roots", short = "Roots" },
      -- Moonkin Form doubles Omen of Clarity's chance on Forever (its tooltip).
      { kind = "buff", name = "Clearcasting", fitOwn = true, ccIcon = true, icon = "Interface\\Icons\\Spell_Shadow_ManaBurn" },
    },
    long = {
      { kind = "active", name = "Innervate", onTarget = true },
      -- 2.1.15: mana potions, best first (Classic IDs, Major to Minor); the count is every rank
      -- you carry, the icon the best one (2.1.16, his: "make the mana potions show your best too";
      -- Major's icon when you carry none).
      { kind = "item", ids = { 13444, 13443, 6149, 3827, 3385, 2455 }, short = "Mana" },
      -- defensive
      { kind = "active", name = "Barkskin" },
    },
  },
}

-- The buff row, drawn in every form. alt: other buffs that count as this one.
-- warn: say so under the display when it is missing out of combat.
local BUFFROW = {
  { kind = "buff", name = "Mark of the Wild", alt = { "Gift of the Wild" }, short = "Mark", warn = true, selfBuff = true },
  { kind = "buff", name = "Thorns", short = "Thorns", warn = true, selfBuff = true },
  { kind = "active", name = "Nature's Grasp", short = "NG" },
  -- 2.1.4 (his pick, "tracked independant of form"): Omen of Clarity's 10 s internal
  -- cooldown (Forever's tooltip), started when a Clearcasting proc is seen. Bright: a proc
  -- can come; dimmed with a sweep: it cannot yet.
  { kind = "icd", name = "Omen of Clarity", short = "Omen-CD", icd = 10,   -- 2.4.0, his: "just put an arbitrary character inbetween omen and cd instead of a space"
    iconFrom = "Clearcasting",
    -- 2.4.0, his: "open the character limit up so that omen at 10px does not clip". Its name box alone is wider: it
    -- is always last in the bottom row (nothing to its right; "NG" to its left), so no name runs into it.
    labelBox = 64 },
}
C.MODES = MODES
C.BUFFROW = BUFFROW

-- The form, as Druid HUD reads it (its currentModeKey and isHealer). The core asks it with its own state: db (the
-- saved settings), known (the spellbook), talents (points by talent name). healer and balance are the Caster HUD
-- pick (the menu, /druidhud resto, /druidhud balance).
function C.isHealer(db, known)
  if db.healer == "on" then return true end
  if db.healer == "off" then return false end
  -- 2.1.29: Forever's healing talents (Wowhead's Forever data, 2026-10-06: no Lifebloom or
  -- Tree of Life in Forever).
  return known["Swiftmend"] or known["Wild Growth"] or false
end
function C.modeKey(db, known, talents)
  local id = GetShapeshiftFormID and GetShapeshiftFormID() or 0
  if id == 1 then return "cat" end
  if id == 5 or id == 8 then return "bear" end
  -- 2.1.9: Balance in Moonkin Form, or in caster form with /druidhud balance on.
  if db and db.balance ~= "off" and (id == 31 or (db.balance == "on" and id == 0)) then return "balance" end
  -- 2.1.34, his rule: "balance mode triggers off having at least 1 point in eclipse" (auto, no form).
  if db and db.balance == "auto" and id == 0 and talents and (talents["Eclipse"] or 0) > 0 then return "balance" end
  if C.isHealer(db, known) then return "healer" end
  return "level"
end

-- Clearcasting (the core's hud.cc): the spells its buff makes free, read for their cost while the aura is hidden in
-- combat (Druid HUD's CC_PROBES, cat, bear and caster in one list), and the talent that gives it
C.CC_PROBES = { "Claw", "Shred", "Rake", "Rip", "Ferocious Bite", "Ravage", "Maul", "Swipe", "Demoralizing Roar", "Healing Touch", "Moonfire", "Rejuvenation", "Regrowth", "Starfire" }
C.CC_TALENT = "Omen of Clarity"

-- Used only when a tooltip gives no duration (vanilla values).
C.FALLBACK_DURATION = {
  ["Innervate"] = 20, ["Rejuvenation"] = 12, ["Regrowth"] = 21, ["Mark of the Wild"] = 1800, ["Thorns"] = 600, ["Tiger's Fury"] = 6,
  ["Dash"] = 15, ["Nature's Grasp"] = 45, ["Enrage"] = 10, ["Frenzied Regeneration"] = 10,
  ["Moonfire"] = 12, ["Faerie Fire"] = 40, ["Faerie Fire (Feral)"] = 40, ["Entangling Roots"] = 27,
  ["Rip"] = 12, ["Rake"] = 9, ["Demoralizing Roar"] = 30, ["Insect Swarm"] = 12,
  ["Rejuvenation"] = 12, ["Regrowth"] = 21,   -- Classic lengths; the tooltip wins when read
}

C.SELF_ONLY = { ["Tiger's Fury"] = true, ["Enrage"] = true, ["Frenzied Regeneration"] = true,
  ["Dash"] = true, ["Nature's Grasp"] = true, ["Nature's Swiftness"] = true }

-- The procs' buff IDs, which no spellbook lists: from Forever's own game data (wago DB2,
-- wow_cn_beta 1.60.1.70235, SpellEffect). Omen of Clarity (16864) triggers Clearcasting 16870;
-- Nature's Grace the talent (16880) triggers the buff 16886. Eclipse's buff, not the talent
-- (408248): 408255, the one his own game recorded (auraIDs, 2026-10-06). IDs read in game join them.
C.procIDs = { ["Clearcasting"] = { 16870, 135700 }, ["Nature's Grace"] = { 16886 }, ["Eclipse"] = { 408255 } }

-- 2.2.1: icons by file ID, for spells this character hasn't learned: the client gives a
-- spell's texture by name only once it is known, so the Test (which shows every slot) drew
-- "?" for them (his report, 2026-10-06). Each is the druid skill line's copy of the spell in
-- Forever's own tables (SpellName, SkillLineAbility, SpellMisc on wago.tools, build
-- 1.60.1.70245). Used only when the name gives nothing.
C.iconFile = {
  ["Barkskin"] = 136097, ["Bash"] = 132114, ["Challenging Roar"] = 132117,
  ["Dash"] = 132120, ["Demoralizing Roar"] = 132121, ["Enrage"] = 132126,
  ["Entangling Roots"] = 136100, ["Faerie Fire"] = 136033, ["Feral Charge"] = 132183,
  ["Feral Charge (Bear)"] = 132183, ["Frenzied Regeneration"] = 132091,
  ["Gift of the Wild"] = 136078, ["Growl"] = 132270, ["Hurricane"] = 136018,
  ["Innervate"] = 136048, ["Insect Swarm"] = 136045, ["Lacerate"] = 132131,
  ["Mark of the Wild"] = 136078, ["Moonfire"] = 136096, ["Nature's Grace"] = 136062,
  ["Nature's Grasp"] = 136063, ["Nature's Swiftness"] = 136076, ["Omen of Clarity"] = 136017,
  ["Primal Bite"] = 132278, ["Rake"] = 132122, ["Regrowth"] = 136085, ["Rejuvenation"] = 136081,
  ["Rip"] = 132152, ["Shifting Power"] = 538514, ["Swiftmend"] = 134914, ["Thorns"] = 136104,
  ["Tiger's Fury"] = 132242, ["Wild Growth"] = 236153,
}

-- The floating combo points (the core's C.pips): the moves that put points on a mob (Druid HUD's BUILDERS)
C.PIP_BUILDERS = { ["Claw"] = true, ["Shred"] = true, ["Rake"] = true, ["Ravage"] = true, ["Pounce"] = true }

-- Add from other forms: an item slot's full name (Druid HUD's E.ADD_NAMES)
C.ADD_NAMES = { Tea = "Thistle Tea", Rage = "Rage Potion", Mana = "Mana Potion" }

-- Every game language (2026-11-09): this class's spells by ID, for the core's LOC.
-- @@SPELLIDS-BEGIN (generated by WildCHUD\dev\gen_spell_ids.py from Forever's SpellName, 1.60.1.70888; do not edit by hand)
C.spellIDs = {
  ["Barkskin"] = 22812, ["Bash"] = 5211, ["Bear Form"] = 5487, ["Bite"] = 17253, ["Cat Form"] = 768,
  ["Challenging Roar"] = 5209, ["Charge"] = 100, ["Claw"] = 1082, ["Clearcasting"] = 16870, ["Dash"] = 1850,
  ["Demoralizing Roar"] = 99, ["Dire Bear Form"] = 9634, ["Eclipse"] = 408248, ["Enrage"] = 5229,
  ["Entangling Roots"] = 339, ["Faerie Fire"] = 770, ["Feral Charge"] = 19675, ["Feral Charge (Bear)"] = 16979,
  ["Feral Charge (Cat)"] = 414924, ["Ferocious Bite"] = 22568, ["Frenzied Regeneration"] = 22842,
  ["Gift of the Wild"] = 21849, ["Growl"] = 6795, ["Healing Touch"] = 5185, ["Hurricane"] = 16914,
  ["Innervate"] = 29166, ["Insect Swarm"] = 5570, ["Lacerate"] = 414644, ["Mana Potion"] = 3452,
  ["Mark of the Wild"] = 1126, ["Maul"] = 6807, ["Moonfire"] = 8921, ["Moonkin Form"] = 24858,
  ["Nature's Grace"] = 16880, ["Nature's Grasp"] = 16689, ["Nature's Swiftness"] = 17116,
  ["Omen of Clarity"] = 16864, ["Pounce"] = 9005, ["Primal Bite"] = 407995, ["Rage Potion"] = 6617, ["Rake"] = 1822,
  ["Ravage"] = 6785, ["Regrowth"] = 8936, ["Rejuvenation"] = 774, ["Rip"] = 1079, ["Shifting Power"] = 1322605,
  ["Shred"] = 5221, ["Starfire"] = 2912, ["Swiftmend"] = 18562, ["Swipe"] = 769, ["Thistle Tea"] = 9513,
  ["Thorns"] = 467, ["Tiger's Fury"] = 5217, ["Wild Growth"] = 408120, ["Wrath"] = 5176,
}
-- @@SPELLIDS-END
