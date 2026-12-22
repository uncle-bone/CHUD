-- Hunter, for WildCHUD and Hunter HUD: what each spec shows. (c) 2026 LimJahey1337, all rights reserved.
-- WildCHUD's class file (2026-10-23 [B]), cut out of Hunter HUD (7e33b54) by dev\port_class.py. dev\build.py
-- puts it in both: WildCHUD loads it beside the core (Classes\Hunter.lua); Hunter HUD's single file carries it inline.
--
--   Beast Mastery  Arcane Shot, Aimed Shot, Serpent Sting and Hunter's Mark on your target, Intimidation, Summon
--                  Hawk; Bestial Wrath, Quick Shots (Deadly Aspects)
--   Marksmanship   the same four, Sniper Shot (its range charges while they last), Rapid Killing, Lone Wolf;
--                  utility Scatter Shot; Trueshot Aura (a reminder), Rapid Recuperation
--   Survival       the same four, Raptor Strike, Mongoose Bite and Counterattack (gold when the game lets you);
--                  utility Strider Kick, Deterrence; Resourcefulness, Expose Prey
--
--   Every spec     health and mana bars; a utility row of Concussive Shot, Disengage, Feign Death, Freezing Trap and
--                  Immolation Trap; a bottom row of your Aspect (a reminder when none is up), Rapid Fire, the spec's
--                  own, your ammo and your best mana potion. A spell you lack the mana for turns blue (Blizzard's
--                  out-of-power look). Talents and their procs show once learned.

local _, ns = ...
local C = {}
ns.classes = ns.classes or {}
ns.classes.HUNTER = C
C.standalone = "HunterHUD"   -- the class's own HUD: WildCHUD steps aside while it is loaded
C.code = "HHUD"   -- share codes: Hunter HUD's own prefix in both, so a layout moves either way
C.SPECS = { "beast", "marks", "survival" }   -- talent-tree order (his procedure for every class HUD)
C.SPEC_ALIAS = { bm = "beast", beastmastery = "beast", mm = "marks", marksmanship = "marks", sv = "survival", surv = "survival" }
C.LETTERS = { beast = "b", marks = "m", survival = "s" }   -- each spec's letter in a share code: never change one
C.LEVELING = "beast"   -- the display before the first talent point
C.LABEL_SAMPLE = "Disengage"   -- a long name of the class's, for the name under the icons
C.UTIL_SAY = "Concussive Shot, Disengage, Feign Death, the traps"   -- what "utility on" names
C.SPEC_BOUNDS = { 3920, 7950 }   -- fixed spec bounds on the tree's x (see below)
C.EDIT_WIDTH = 600   -- the edit bar's width (530 unless a spec's name needs more)

-- Hunter HUD 0.1.0 (2026-10-23 [A]), the first pass, his to revise. Built as a copy of Priest HUD 0.1.1 (Mage HUD
-- 0.1.2's framework: charge buffs read by their own IDs, buffs with no timer, bottom-row slots after the last buff,
-- "Add from other specs" in talent-tree order, needTalent and iconLive), with the priest's spells taken out.
-- Every spell here is checked against Forever's own data, not Classic memory:
--   * the hunter trainer as Forever's client listed it (Not Learned Yet's capture, 2026-10-09: 124 rows, levels
--     1-60), which teaches Aimed Shot at 20 to every hunter, and Counterattack (30), Trueshot Aura (32), Summon Hawk
--     (36) and Sniper Shot (48) as higher ranks of talents;
--   * the talent tree (wago DB2 1.60.1.70450, TraitTree 1091: Beast Mastery, Marksmanship and Survival side by side at
--     x 1020-2820, 5020-6820 and 9080-10880, the other classes' layout), whose active talents are Intimidation,
--     Bestial Wrath, Summon Hawk (Beast Mastery), Trueshot Aura, Scatter Shot, Sniper Shot (Marksmanship),
--     Deterrence, Counterattack and Strider Kick (Survival);
--   * cooldowns, durations, charges and shared cooldown categories from SpellCooldowns, SpellDuration,
--     SpellAuraOptions and SpellCategories, same build;
--   * Blizzard's "World of Warcraft: Forever Class Deep Dives - Hunter and Druid" (2026-09-30).
-- Forever reuses Season of Discovery rune IDs as real talents here too (Lone Wolf 415370, Rapid Killing 415405,
-- Resourcefulness 440529), so the tree is the test, not AcquireMethod (Shaman HUD's lesson). Kill Command, Kill Shot,
-- Chimera Shot, Explosive Shot, Steady Shot, Lock and Load, Aspect of the Viper and Aspect of the Falcon are in the data
-- and on neither the trainer nor the tree: left out. Wyvern Sting and Readiness are gone (the deep dive).
-- Shared cooldowns (SpellCategories): Aimed Shot and Multi-Shot share one (6 s), so Aimed Shot's slot is Multi-Shot's
-- too; Summon Hawk shares Arcane Shot's (6 s); Freezing and Frost Trap share one (30 s), Immolation and Explosive Trap
-- another (30 s). Arcane Shot no longer shares Aimed Shot's (the deep dive).
-- Wing Clip, Serpent Sting's recast, Multi-Shot on its own, Volley, Mend Pet and the stings without a cooldown have no
-- cooldown to show, so no slot of their own (Warrior HUD's Heroic Strike rule); Serpent Sting and Hunter's Mark are
-- read on the target.
-- Specs in talent-tree order (Beast Mastery, Marksmanship, Survival), his procedure for every class HUD: build the
-- first, match the second to it, the third to the second, then the first. Arcane Shot, Aimed Shot, Serpent Sting and
-- Hunter's Mark lead every top row (trainer spells, so nothing learned later shifts them); each spec's talents come
-- after.
-- Rows at their fullest (every talent, the utility row on, ammo and a potion carried): Beast Mastery 6/5/6,
-- Marksmanship 7/6/6, Survival 7/7/6, his Mage HUD rule ("make sure one row isnt especially crowded").
-- Talent buffs (his Mage HUD 0.1.2 rule, "any buffs/charges caused by talent points"): every talent in TraitTree 1091
-- checked for a buff or charge it puts on you. Deadly Aspects' Quick Shots 6150 (Hawk) and Quick Strikes 1299448
-- (Beast), Rapid Killing 415407 (your next Shot, 20 s, one charge), Rapid Recuperation 1242512 (15 s), Resourcefulness
-- 1242688 (30 s). Expose Prey 1310726 ("Mongoose Bite activated") lights Mongoose Bite itself. Left out: Frenzy 19615
-- (on your pet, not you), Intimidation's stun, Improved Concussive Shot's and Improved Wing Clip's (on the target, a
-- chance), Summon Hawk's hawks (summons, no aura).
-- 0.1.0, his question (2026-10-23 [A]): "does hunter have all its respective talent stacks if applicable?". A sweep
-- of every TraitTree 1091 talent for every spell of its name and every spell its text names found four more on you:
-- Expose Prey's 1310726 itself (1 charge, 10 s: now its own slot, the window's timer), Lone Wolf's 1310684 (no timer,
-- up while you have no pet), Sniper Shot's range buff (the cast's own aura on you, 3 charges, 10 s: the slot is now
-- active, the charges while they last, then the cooldown) and Bestial Wrath 1310831 (18 s, damage up, aimed at the
-- caster, which no spell in the data triggers: Forever's server-script pattern, Mage HUD's lesson, unproven; the
-- slot is now active, so it shows it if it lands on you, the cooldown otherwise; 19574 itself goes on the pet).
local MODES = {
  beast = {
    label = "Beast Mastery", color = { 0.95, 0.55, 0.35 },
    slots = {
      { kind = "cd", name = "Arcane Shot", short = "Arcane", powerTint = true },             -- 6 s (Summon Hawk's too)
      { kind = "cd", name = "Aimed Shot", short = "Aimed", powerTint = true },               -- 6 s, shared with Multi-Shot
      { kind = "debuff", name = "Serpent Sting", short = "Serpent" },                        -- 15 s
      { kind = "debuff", name = "Hunter's Mark", short = "Mark" },                           -- 2 min
      { kind = "cd", name = "Intimidation", short = "Intimidate", powerTint = true },        -- talent, 1 min
      -- Summon Hawk: the 16-point talent, two hawks at once, Arcane Shot's cooldown (the deep dive)
      { kind = "cd", name = "Summon Hawk", short = "Hawk", powerTint = true },
    },
    util = {},
    long = {
      -- Bestial Wrath: 19574 on your pet; Forever's 1310831 (18 s) aimed at the caster, if it lands on you (above)
      { kind = "active", name = "Bestial Wrath", short = "Wrath" },                          -- talent: 2 min
      -- Deadly Aspects 19552: in Aspect of the Hawk, Auto Shot can give you Quick Shots 6150 (ranged speed, 12 s); in
      -- Aspect of the Beast, melee gives Quick Strikes 1299448 (12 s). One slot, either buff.
      { kind = "stacks", name = "Deadly Aspects", short = "Quick", iconSpell = 6150, max = 1, dur = 12,
        buffs = { "Quick Shots", "Quick Strikes" } },
    },
  },
  marks = {
    label = "Marksmanship", color = { 0.55, 0.8, 0.45 },
    slots = {
      { kind = "cd", name = "Arcane Shot", short = "Arcane", powerTint = true },
      { kind = "cd", name = "Aimed Shot", short = "Aimed", powerTint = true },
      { kind = "debuff", name = "Serpent Sting", short = "Serpent" },
      { kind = "debuff", name = "Hunter's Mark", short = "Mark" },
      -- Sniper Shot: 4 s cast, 15 s; each cast puts its range buff on you (3 charges, 10 s), shown while it lasts
      { kind = "active", name = "Sniper Shot", short = "Sniper" },
      -- Rapid Killing 415405 puts 415407 on you after a kill (or a death under your Serpent Sting), 20 s, one charge:
      -- your next Shot hits harder (Priest HUD's Holy Purpose pattern: the slot is the talent, the buff its own ID)
      { kind = "stacks", name = "Rapid Killing", short = "Killing", iconSpell = 415407, max = 1, dur = 20 },
      -- Lone Wolf 415370: 1310684 on you while you have no pet, +20% damage (no timer: up till a pet comes, Paladin
      -- HUD's dur 0). Top row, not bottom: in the bottom it put Ammo and Mana a slot past Beast Mastery's.
      { kind = "stacks", name = "Lone Wolf", short = "Lone Wolf", iconSpell = 1310684, max = 1, dur = 0 },
    },
    util = {
      { kind = "cd", name = "Scatter Shot", short = "Scatter", powerTint = true },           -- talent, 30 s
    },
    long = {
      -- Trueshot Aura: the 21-point talent, 30 min; a reminder when it is down, out of combat (Priest HUD's Shadowform)
      { kind = "buff", name = "Trueshot Aura", short = "Trueshot", warn = true, selfBuff = true },
      -- Rapid Recuperation 1223987: Serpent Sting lets 1242512 on you keep your mana coming while casting, 15 s
      { kind = "stacks", name = "Rapid Recuperation", short = "Recup", iconSpell = 1242512, max = 1, dur = 15 },
    },
  },
  survival = {
    label = "Survival", color = { 0.9, 0.8, 0.4 },
    slots = {
      { kind = "cd", name = "Arcane Shot", short = "Arcane", powerTint = true },
      { kind = "cd", name = "Aimed Shot", short = "Aimed", powerTint = true },
      { kind = "debuff", name = "Serpent Sting", short = "Serpent" },
      { kind = "debuff", name = "Hunter's Mark", short = "Mark" },
      { kind = "cd", name = "Raptor Strike", short = "Raptor", powerTint = true },           -- 6 s, on your next swing
      -- Mongoose Bite: usable only after a dodge (or Expose Prey's 1310726 on your Hunter's Mark target); react glows
      -- it gold while the game says it can be used, as Warrior HUD's Overpower
      { kind = "cd", name = "Mongoose Bite", short = "Mongoose", powerTint = true, react = true },   -- 5 s
      { kind = "cd", name = "Counterattack", short = "Counter", powerTint = true, react = true },     -- talent: after a parry, 5 s
    },
    util = {
      { kind = "cd", name = "Strider Kick", short = "Strider", powerTint = true },           -- the 21-point talent, 8 s
      -- Deterrence: a defensive (beside Disengage and Feign Death); in the bottom row it put Ammo and Mana a slot past
      -- Beast Mastery's once Expose Prey came in
      { kind = "active", name = "Deterrence", short = "Deter" },                              -- talent: 10 s, 5 min
    },
    long = {
      -- Resourcefulness 440529: a melee or ranged crit can put 1242688 on you, 30 s, mana while casting
      { kind = "stacks", name = "Resourcefulness", short = "Resource", iconSpell = 1242688, max = 1, dur = 30 },
      -- Expose Prey 1310532: hits on your Hunter's Mark target can put 1310726 on you, 1 charge, 10 s: Mongoose Bite
      -- usable (the Mongoose slot glows too; this is the window's timer)
      { kind = "stacks", name = "Expose Prey", short = "Expose", iconSpell = 1310726, max = 1, dur = 10 },
    },
  },
}
-- Top rows are written out whole above. The utility row's shared head goes in front of each spec's own spells here:
-- Concussive Shot (12 s), Disengage (5 s), Feign Death (30 s), Freezing Trap and Immolation Trap (30 s each, usable in
-- combat on Forever) everywhere, the spec's own after. Bottom, after the Aspect: Rapid Fire (15 s, 5 min) first in
-- every spec, then the spec's own, then the ammo you have equipped (the count is what your bags hold of it), then the
-- mana potions (Classic item IDs, Druid HUD's list: Major, Superior, Greater, plain, Lesser, Minor; the count is all of
-- them, the icon your best). Ammo and the potion can empty and hide, so they come last and never shift a spell. Every
-- slot table its own: a slot keeps per-slot state.
local function front(list, head)
  for i = #head, 1, -1 do table.insert(list, 1, head[i]) end
end
for _, mode in pairs(MODES) do
  front(mode.util, { { kind = "cd", name = "Concussive Shot", short = "Concuss", powerTint = true },
    { kind = "cd", name = "Disengage", powerTint = true },
    { kind = "cd", name = "Feign Death", short = "Feign", powerTint = true },
    { kind = "cd", name = "Freezing Trap", short = "Freezing", powerTint = true },
    { kind = "cd", name = "Immolation Trap", short = "Immolate", powerTint = true } })
  front(mode.long, { { kind = "active", name = "Rapid Fire", short = "Rapid Fire" } })
  -- Hunter HUD 0.1.0: ammo, the ammo slot's item (hud.itemInfo); ids only for the Test's icon (Rough Arrow)
  mode.long[#mode.long + 1] = { kind = "item", ammo = true, ids = { 2512 }, short = "Ammo" }
  mode.long[#mode.long + 1] = { kind = "item", ids = { 13444, 13443, 6149, 3827, 3385, 2455 }, short = "Mana" }
end

-- The buff row, drawn in every spec. warn: say so under the display when it is missing out of combat (Druid HUD's
-- Mark warning, Warrior HUD's Battle Shout). Aspect: any of Forever's six, one at a time (Aspect of the Viper and of
-- the Falcon are Season of Discovery leftovers); iconLive (Mage HUD's Armor): the slot shows the aspect that's up.
-- 0.1.0: a mode's bottom-row slots without an after go after the last of these.
local BUFFROW = {
  { kind = "buff", name = "Aspect of the Hawk", short = "Aspect", warn = true, warnText = "Aspect", selfBuff = true,
    iconLive = true, alt = { "Aspect of the Monkey", "Aspect of the Cheetah", "Aspect of the Pack",
    "Aspect of the Beast", "Aspect of the Wild" } },
}
C.MODES = MODES
C.BUFFROW = BUFFROW

-- Used only when a tooltip gives no duration.
C.FALLBACK_DURATION = {   -- Hunter HUD 0.1.0: Forever's SpellDuration rows (wago DB2 1.60.1.70450), rank 1; the tooltip wins when read
  ["Serpent Sting"] = 15, ["Hunter's Mark"] = 120, ["Rapid Fire"] = 15, ["Deterrence"] = 10, ["Trueshot Aura"] = 1800,
  ["Sniper Shot"] = 10, ["Bestial Wrath"] = 18,
}

C.SELF_ONLY = { ["Rapid Fire"] = true, ["Deterrence"] = true, ["Trueshot Aura"] = true, ["Sniper Shot"] = true,
  ["Bestial Wrath"] = true }   -- Hunter HUD 0.1.0: the buff on you, whatever the cast aimed at

-- Auras that are another spell than the one cast, which the spellbook therefore does not list (Forever's game data,
-- wago DB2 wow_cn_beta 1.60.1.70425, SpellEffect's trigger spell): Bloodrage 2687 puts 29131 on you, Last Stand
-- 12975 puts 12976 on you, Intimidating Shout 5246 fears its target with 20511. IDs read in game join them.
-- Mage HUD 0.1.0: the talents' buffs (SpellEffect, SpellAuraOptions and SpellName, 70450), Improved Scorch's Fire
-- Vulnerability on the target (22959), and Combustion's crit-chance stacks (28682, beside its own 11129); every other
-- mage slot's aura is its own cast's ID.
-- 0.1.2: every buff of the name that sits on you with the buff's timer, Forever's own first: Arcane Blast's 8 s
-- 1300176/1300177 before SoD's 400573/400586, Missile Barrage's 1326083 and 467409 beside 400589, Fingers of Frost's
-- stacked 400670 before 400669 (its charges). New: Wake of Fire 1312934 (under its talent's name), Impact 1239832,
-- Winter's Chill 12579 on the target.
-- Hunter HUD 0.1.0: the talents' buffs (SpellEffect's trigger spells and SpellName, 70450), each slot keyed by its
-- talent: Deadly Aspects' Quick Shots 6150 and Quick Strikes 1299448, Rapid Killing's 415407, Rapid Recuperation's
-- 1242512 and Resourcefulness's 1242688. Every other hunter slot's aura is its own cast's ID.
C.procIDs = { ["Deadly Aspects"] = { 6150, 1299448 }, ["Rapid Killing"] = { 415407 },
  ["Rapid Recuperation"] = { 1242512 }, ["Resourcefulness"] = { 1242688 }, ["Lone Wolf"] = { 1310684 },
  ["Expose Prey"] = { 1310726 } }

C.iconFile = {   -- Hunter HUD 0.1.0: SpellMisc's icons for the hunter's own IDs (wago DB2 1.60.1.70450)
  ["Arcane Shot"] = 132218, ["Aimed Shot"] = 135130, ["Multi-Shot"] = 132330, ["Serpent Sting"] = 132204,
  ["Hunter's Mark"] = 132212, ["Intimidation"] = 132111, ["Bestial Wrath"] = 132127, ["Summon Hawk"] = 132158,
  ["Sniper Shot"] = 1412205, ["Rapid Killing"] = 132205, ["Raptor Strike"] = 132223, ["Mongoose Bite"] = 132215,
  ["Counterattack"] = 132336, ["Strider Kick"] = 132198, ["Concussive Shot"] = 135860, ["Disengage"] = 132294,
  ["Feign Death"] = 132293, ["Freezing Trap"] = 135834, ["Immolation Trap"] = 135813, ["Scatter Shot"] = 132153,
  ["Deterrence"] = 132369, ["Rapid Fire"] = 132208, ["Aspect of the Hawk"] = 136076, ["Aspect of the Monkey"] = 132159,
  ["Aspect of the Cheetah"] = 132242, ["Aspect of the Pack"] = 132267, ["Aspect of the Beast"] = 132252,
  ["Aspect of the Wild"] = 136074, ["Trueshot Aura"] = 132329, ["Quick Shots"] = 132347, ["Deadly Aspects"] = 136076,
  ["Quick Strikes"] = 132306, ["Rapid Recuperation"] = 236201, ["Resourcefulness"] = 132207,
  ["Lone Wolf"] = 132266, ["Expose Prey"] = 132215,
}

-- Add from other specs: a slot's name in that list when it isn't the spell's (the buff's name, not its talent's)
C.ADD_NAMES = { Mana = "Mana Potion", Ammo = "Ammo", Quick = "Quick Shots", Killing = "Rapid Killing" }

-- The spec read, as Hunter HUD noted it:
-- 0.2.0 (2026-10-20 [C]): the spec, read in the same pass. Hunter HUD 0.1.0: Forever's hunter talents are one tree
-- with Beast Mastery, Marksmanship and Survival side by side (wago DB2, build 1.60.1.70450: TraitTree 1091, the three
-- at x 1020-2820, 5020-6820 and 9080-10880, the other classes' layout), so where a talent sits across the tree names
-- its spec: no name lists to keep up. The largest tree is the talent tree, should a config list others.
-- Hunter HUD 0.1.0: by fixed bounds, the gaps' middles (x 3920 and 7950), not thirds of the tree's width: 1091 holds a
-- stray Lightning Reflexes node at x 102800, which would stretch the width tenfold and put every real talent in the
-- first third. Fixed bounds put it in Survival, its own tree, as they do the stray Improved Serpent Sting at x 6820,
-- y 39300 (Marksmanship).
-- hud.specPoints: points per spec, Beast Mastery first;
-- hud.specAuto: the spec with the most (a tie goes to the first), nil with none spent.

-- Every game language (2026-11-09): this class's spells by ID, for the core's LOC.
-- @@SPELLIDS-BEGIN (generated by WildCHUD\dev\gen_spell_ids.py from Forever's SpellName, 1.60.1.70450; do not edit by hand)
C.spellIDs = {
  ["Aimed Shot"] = 19434, ["Arcane Shot"] = 3044, ["Aspect of the Beast"] = 13161, ["Aspect of the Cheetah"] = 5118,
  ["Aspect of the Hawk"] = 13165, ["Aspect of the Monkey"] = 13163, ["Aspect of the Pack"] = 13159,
  ["Aspect of the Wild"] = 20043, ["Beast Mastery"] = 409368, ["Bestial Wrath"] = 19574, ["Concussive Shot"] = 5116,
  ["Counterattack"] = 19306, ["Deadly Aspects"] = 19552, ["Deterrence"] = 19263, ["Disengage"] = 781,
  ["Expose Prey"] = 1310532, ["Feign Death"] = 5384, ["Freezing Trap"] = 1499, ["Hunter's Mark"] = 1130,
  ["Immolate"] = 348, ["Immolation Trap"] = 13795, ["Intimidation"] = 19577, ["Lone Wolf"] = 409979,
  ["Mana Potion"] = 3452, ["Mongoose Bite"] = 1495, ["Multi-Shot"] = 2643, ["Quick Shots"] = 6150,
  ["Quick Strikes"] = 469144, ["Rapid Fire"] = 3045, ["Rapid Killing"] = 415405, ["Rapid Recuperation"] = 1223987,
  ["Raptor Strike"] = 2973, ["Resourcefulness"] = 440529, ["Scatter Shot"] = 19503, ["Serpent Sting"] = 1978,
  ["Sniper Shot"] = 1310687, ["Strider Kick"] = 1317257, ["Summon Hawk"] = 1293241, ["Trueshot Aura"] = 19506,
  ["Wrath"] = 5176,
}
-- @@SPELLIDS-END
