-- Mage, for WildCHUD and Mage HUD: what each spec shows. (c) 2026 LimJahey1337, all rights reserved.
-- WildCHUD's class file (2026-10-23 [B]), cut out of Mage HUD (248fb2c) by dev\port_class.py. dev\build.py
-- puts it in both: WildCHUD loads it beside the core (Classes\Mage.lua); Mage HUD's single file carries it inline.
--
--   Arcane        Fire Blast, Arcane Wrath, Presence of Mind, your Arcane Blast stacks, Missile Barrage, Clearcasting;
--                 Arcane Power
--   Fire          Fire Blast, Blast Wave, Improved Scorch's stacks on your target, Heating Up, Wake of Fire, Impact;
--                 Combustion
--   Frost         Fire Blast, Cone of Cold, Ice Barrier, Fingers of Frost, Winter's Chill on your target; utility Cold
--                 Snap; Ice Block
--
--   Every spec    health and mana bars; a utility row of Counterspell, Blink and Frost Nova (then Cone of Cold, or
--                 Frost's Cold Snap); a bottom row of Arcane Intellect and your armor (each a reminder when missing), Evocation,
--                 the spec's big cooldowns, your mana gem and your best mana potion. A spell you lack the mana for
--                 turns blue (Blizzard's out-of-power look). Talents and their procs show once learned.

local _, ns = ...
local C = {}
ns.classes = ns.classes or {}
ns.classes.MAGE = C
C.standalone = "MageHUD"   -- the class's own HUD: WildCHUD steps aside while it is loaded
C.code = "MHUD"   -- share codes: Mage HUD's own prefix in both, so a layout moves either way
C.SPECS = { "arcane", "fire", "frost" }   -- talent-tree order (his procedure for every class HUD)
C.SPEC_ALIAS = { arc = "arcane" }
C.LETTERS = { arcane = "a", fire = "f", frost = "r" }   -- each spec's letter in a share code: never change one
C.LEVELING = "frost"   -- the display before the first talent point
C.LABEL_SAMPLE = "Counterspell"   -- a long name of the class's, for the name under the icons
C.UTIL_SAY = "Counterspell, Blink, Frost Nova"   -- what "utility on" names
C.COLOR = "69ccf0"   -- the chat line's name colour (the class colour)

-- Mage HUD 0.1.0 (2026-10-21 [C]), the first pass, his to revise. Built as a copy of Paladin HUD 0.1.8 (Warrior HUD
-- 0.3.19's framework with the paladin's general fixes: charge buffs read by their own IDs, buffs with no timer,
-- bottom-row slots after the last buff, "Add from other specs" in talent-tree order), with PallyPower and the
-- paladin's spells taken out. Every spell here is checked against Forever's own data, not Classic memory:
--   * the mage trainer as Forever's client listed it (Not Learned Yet's capture, 2026-10-08: 38 spells, levels 1-60),
--     which teaches Pyroblast (24), Ice Lance (28), Arcane Blast (30), Blast Wave (36), Frostfire Bolt (40) and Ice
--     Barrier (46);
--   * the talent tree (wago DB2 1.60.1.70450, TraitTree 1112: Arcane, Fire and Frost side by side at x 1020-2820,
--     5020-6820 and 9080-10880, the warrior's and paladin's layout), whose active talents are Presence of Mind, Arcane
--     Power, Arcane Blast, Arcane Wrath (Arcane), Pyroblast, Blast Wave, Combustion (Fire), Ice Block, Cold Snap, Ice
--     Lance and Ice Barrier (Frost);
--   * cooldowns, durations and charges from SpellCooldowns, SpellDuration and SpellAuraOptions, same build.
-- Season of Discovery leftovers are out: Living Bomb, Icy Veins and Molten Armor are in the shared game data but on
-- neither the trainer nor the tree. Forever did make four SoD rune IDs real talents, so the tree is the test, not
-- AcquireMethod (Shaman HUD's lesson): Arcane Blast 400574, Missile Barrage 400588, Heating Up 400624 (Forever's Hot
-- Streak) and Fingers of Frost 400647.
-- The rotations are the Forever guides' (wowtbc.gg's Arcane, Fire and Frost pages, beta): Arcane fishes for Missile
-- Barrage with Arcane Blast and spends it on Arcane Missiles; Fire stacks Improved Scorch, then casts Pyroblast at
-- three Heating Up; Frost spends Fingers of Frost on Ice Lance; every spec uses Fire Blast on the move. Fireball,
-- Frostbolt, Frostfire Bolt, Arcane Missiles, Pyroblast and Ice Lance have no cooldown to show, so no slot.
-- Specs in talent-tree order (Arcane, Fire, Frost), his procedure for every class HUD: build the first, match the
-- second to it, the third to the second, then the first. Fire Blast is every top row's first slot; the utility row is
-- one list (Cone of Cold is in Frost's top row, so it ends the other two's utility rows); Evocation is the first bottom
-- slot after the buffs. Each talent slot waits until learned, so the ones that can hide come after the shared ones.
-- needTalent (Mage HUD 0.1.0): shown once that talent is learned, for a debuff no spellbook lists (Improved Scorch's
-- Fire Vulnerability).
-- 0.1.1, his: "make sure one row isnt especially crowded. blink should be in utility". 0.1.0 had seven icons in every
-- bottom row and three in Fire's top. Now, every talent learned and a gem and potion carried, no row holds more than
-- two icons more than another in its spec (Arcane 6/4/6, Fire 4/4/6, Frost 4/4/6): Presence of Mind joins Arcane's top
-- row (the guide's "Presence of Mind with Pyroblast"), Blast Wave goes back to Fire's, and Cold Snap, the reset you
-- save for a bad moment, joins Frost's utility row. Blink stays in the utility row in every spec. The gem and potion
-- still end every bottom row in the same two slots.
-- 0.1.2, his: "we want to include any buffs/charges caused by talent points from forever mage. the spec layouts look
-- good right now". Every Forever mage talent (TraitTree 1112, wago DB2 1.60.1.70450) checked for a buff or charge it
-- puts on you, its trigger spells and every spell of its name. Two were missing, both Forever's own, server-applied
-- (no spell triggers them in the data): Wake of Fire 1312934 (the talent Improved Fire Blast; Blizzard's deep dive:
-- "each non-trivial kill gives your next Fire Blast a large crit chance boost", 30 s, one charge) and Impact 1239832
-- ("the Mage's next Fire Blast hit will also Stun the target", 15 s, one charge; the deep dive doesn't name it). And one
-- stacking effect of a talent's, on the target as Fire Vulnerability is: Winter's Chill 12579, 5 stacks, 15 s. Each
-- goes at the end of its top row, so every approved slot keeps its place (Arcane 6/4/6, Fire 6/4/6, Frost 5/4/6).
-- Arcane Blast's buff: the deep dive's is 8 s and raises your other spells' damage, Forever's 1300176/1300177; 0.1.0
-- read only SoD's 15 s 400573. A charge slot now reads every buff of its name that sits on you, and its timer from the
-- buff itself. Counts: a buff of charges (applications 0, charges 2) shows its charges.
local MODES = {
  arcane = {
    label = "Arcane", color = { 0.75, 0.5, 1 },
    slots = {
      { kind = "cd", name = "Fire Blast", short = "Fire Blast", powerTint = true },        -- 8 s
      { kind = "cd", name = "Arcane Wrath", short = "Wrath", powerTint = true },           -- talent (Forever), 6 s
      { kind = "active", name = "Presence of Mind", short = "PoM" },     -- talent: up till your next spell, 3 min (0.1.1: from the bottom row)
      -- Charge buffs (Warrior HUD's Flurry kind: shown once learned, counted from the buff, mirrored in combat by the
      -- buff's own IDs, hud.procIDs). Forever's data (wago DB2 1.60.1.70450): Arcane Blast stacks a buff on you, up to
      -- 4 (0.1.2: Forever's 1300176/1300177, 8 s, your other spells' damage up and Arcane Blast's cost up, as the deep
      -- dive has it; SoD's 15 s 400573 read too); Missile Barrage 400588 puts 400589 on you, 15 s (your
      -- next Arcane Missiles faster and free); Arcane Concentration 11213 puts Clearcasting 12536 on you, one charge,
      -- 15 s (your next damage spell cheaper). buffs: the name the slot reads, the talent's own being another.
      -- Patch sweep (2026-11-20 [C]): Forever's design is 400573's (12% of Intellect as spell damage a stack, up to 4),
      -- 18 s since launch (Nov 3 notes; Nov 6 hotfix "not properly 18 seconds"; 400573 is 18 s in wago DB2 1.60.1.70959).
      -- dur is used only when the buff's own timer can't be read; it was the deep dive's 8 s.
      { kind = "stacks", name = "Arcane Blast", short = "Arc Blast", iconSpell = 400573, max = 4, dur = 18 },
      { kind = "stacks", name = "Missile Barrage", short = "Barrage", iconSpell = 400589, max = 1, dur = 15 },
      { kind = "stacks", name = "Arcane Concentration", short = "Clearcast", iconSpell = 12536, max = 1, dur = 15,
        buffs = { "Clearcasting" } },
    },
    util = {},
    long = {
      { kind = "active", name = "Arcane Power", short = "Power" },       -- talent: 15 s, 3 min
    },
  },
  fire = {
    label = "Fire", color = { 1, 0.5, 0.15 },
    slots = {
      { kind = "cd", name = "Fire Blast", short = "Fire Blast", powerTint = true },
      { kind = "cd", name = "Blast Wave", short = "Wave", powerTint = true },              -- talent, 45 s (0.1.1: back on top)
      -- Improved Scorch 11095 puts Fire Vulnerability 22959 on the target, up to 5 stacks, 30 s, yours alone on Forever
      -- (Blizzard's deep dive: it "only benefits the casting Mage"). No spellbook lists it: shown once the talent is.
      { kind = "debuff", name = "Fire Vulnerability", short = "Scorch", needTalent = "Improved Scorch" },
      -- Heating Up 400624 (Forever's Hot Streak) puts 400625 on you, up to 3 stacks, 20 s; at 3, Pyroblast casts in 1.5 s
      { kind = "stacks", name = "Heating Up", short = "Heating", iconSpell = 400625, max = 3, dur = 20 },
      -- 0.1.2: Improved Fire Blast (Forever's Wake of Fire) puts Wake of Fire 1312934 on you after a kill, 30 s, one
      -- charge: your next Fire Blast +50% crit. Clearcasting's pattern: the slot is the talent, the buff its own name.
      { kind = "stacks", name = "Improved Fire Blast", short = "Wake", iconSpell = 1312934, max = 1, dur = 30,
        buffs = { "Wake of Fire" } },
      -- 0.1.2: Impact puts 1239832 on you, 15 s, one charge: your next Fire Blast also stuns. The buff wears Fire
      -- Blast's own icon, which already leads this row, so the slot shows the talent's.
      { kind = "stacks", name = "Impact", short = "Impact", iconSpell = 11103, max = 1, dur = 15 },
    },
    util = {},
    long = {
      -- talent: up till 3 Fire crits (no timer; 28682, its crit chance, stacks as you hit), 3 min
      { kind = "active", name = "Combustion", short = "Combust" },
    },
  },
  frost = {
    label = "Frost", color = { 0.45, 0.75, 1 },
    slots = {
      { kind = "cd", name = "Fire Blast", short = "Fire Blast", powerTint = true },
      { kind = "cd", name = "Cone of Cold", short = "Cone", powerTint = true },            -- 10 s; the guide's, on the move
      { kind = "active", name = "Ice Barrier", short = "Barrier" },                        -- talent: a 60 s shield, 30 s
      -- Fingers of Frost 400647 puts 400669 on you, 1 or 2 charges by rank, 15 s: your next spells treat the target as
      -- Frozen (Ice Lance's 300%)
      { kind = "stacks", name = "Fingers of Frost", short = "Fingers", iconSpell = 400669, max = 2, dur = 15 },
      -- 0.1.2: Winter's Chill 11180 puts 12579 on the target, up to 5 stacks, 15 s, yours alone on Forever (the deep
      -- dive: it "only benefits the casting Mage"). Fire Vulnerability's twin: shown once the talent is.
      { kind = "debuff", name = "Winter's Chill", short = "Chill", needTalent = "Winter's Chill" },
    },
    util = {
      { kind = "cd", name = "Cold Snap", short = "Snap" },                                 -- talent, 10 min (0.1.1: from the bottom row)
    },
    long = {
      { kind = "active", name = "Ice Block", short = "Block" },                            -- talent: 10 s, 5 min
    },
  },
}
-- Top rows are written out whole above. The other two rows' shared heads go in front of each spec's own spells here.
-- Utility: Counterspell (30 s), Blink (15 s), Frost Nova (25 s) everywhere, then Cone of Cold outside Frost (Frost's
-- own Cold Snap is its fourth, 0.1.1). Bottom,
-- after Arcane Intellect and the armor: Evocation (8 min) everywhere, the spec's own after it, then your mana gem
-- (Forever's Ruby, Citrine, Jade, Agate: items 8008, 8007, 5513, 5514; a minute's cooldown) and the mana potions
-- (Classic item IDs, Druid HUD's list: Major, Superior, Greater, plain, Lesser, Minor; the count is all of them, the
-- icon your best). Both can empty and hide, so they come last and never shift a spell. Every slot table its own: a
-- slot keeps per-slot state.
local function front(list, head)
  for i = #head, 1, -1 do table.insert(list, 1, head[i]) end
end
for key, mode in pairs(MODES) do
  front(mode.util, { { kind = "cd", name = "Counterspell", short = "Counter", powerTint = true },
    { kind = "cd", name = "Blink", powerTint = true },
    { kind = "cd", name = "Frost Nova", short = "Nova", powerTint = true } })
  if key ~= "frost" then mode.util[#mode.util + 1] = { kind = "cd", name = "Cone of Cold", short = "Cone", powerTint = true } end
  front(mode.long, { { kind = "active", name = "Evocation" } })
  mode.long[#mode.long + 1] = { kind = "item", ids = { 8008, 8007, 5513, 5514 }, short = "Gem" }
  mode.long[#mode.long + 1] = { kind = "item", ids = { 13444, 13443, 6149, 3827, 3385, 2455 }, short = "Mana" }
end

-- The buff row, drawn in every spec. warn: say so under the display when it is missing out of combat (Druid HUD's
-- Mark warning, Warrior HUD's Battle Shout). Arcane Intellect: yours, another mage's, or Arcane Brilliance (the read
-- is every helpful aura on you). Armor: any of Forever's three, one at a time (Molten Armor is a Season of Discovery
-- leftover). iconLive (Mage HUD 0.1.0): the slot shows the armor that's up, not the first one known, since mages
-- switch between them.
-- 0.1.0: a mode's bottom-row slots without an after go after the last of these.
local BUFFROW = {
  { kind = "buff", name = "Arcane Intellect", short = "Intellect", warn = true, warnText = "Arcane Intellect", selfBuff = true,
    alt = { "Arcane Brilliance" } },
  { kind = "buff", name = "Mage Armor", short = "Armor", warn = true, warnText = "Armor", selfBuff = true, iconLive = true,
    alt = { "Ice Armor", "Frost Armor" } },
}
C.MODES = MODES
C.BUFFROW = BUFFROW

-- Used only when a tooltip gives no duration.
C.FALLBACK_DURATION = {   -- Mage HUD 0.1.0: Forever's SpellDuration rows (wago DB2 1.60.1.70450), rank 1; the tooltip wins when read
  ["Fire Vulnerability"] = 30, ["Frost Nova"] = 8, ["Cone of Cold"] = 6, ["Blast Wave"] = 6, ["Counterspell"] = 10,
  ["Arcane Intellect"] = 3600, ["Arcane Brilliance"] = 3600, ["Frost Armor"] = 1800, ["Ice Armor"] = 1800,
  ["Mage Armor"] = 1800, ["Ice Barrier"] = 60, ["Ice Block"] = 10, ["Evocation"] = 8, ["Arcane Power"] = 15,
  ["Winter's Chill"] = 15,   -- 0.1.2
}

C.SELF_ONLY = { ["Presence of Mind"] = true, ["Arcane Power"] = true, ["Combustion"] = true, ["Ice Barrier"] = true,
  ["Ice Block"] = true, ["Evocation"] = true, ["Frost Armor"] = true, ["Ice Armor"] = true, ["Mage Armor"] = true }   -- Mage HUD 0.1.0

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
C.procIDs = { ["Arcane Blast"] = { 1300176, 1300177, 400573, 400586 }, ["Missile Barrage"] = { 400589, 1326083, 467409 },
  ["Arcane Concentration"] = { 12536 }, ["Heating Up"] = { 400625 }, ["Fingers of Frost"] = { 400670, 400669 },
  ["Fire Vulnerability"] = { 22959 }, ["Combustion"] = { 28682 }, ["Improved Fire Blast"] = { 1312934 },
  ["Impact"] = { 1239832 }, ["Winter's Chill"] = { 12579 } }

C.iconFile = {   -- Mage HUD 0.1.0: SpellMisc's icons for the mage's own IDs (wago DB2 1.60.1.70450)
  ["Arcane Blast"] = 135735, ["Arcane Brilliance"] = 135869, ["Arcane Concentration"] = 136170,
  ["Arcane Intellect"] = 135932, ["Arcane Power"] = 136048, ["Arcane Wrath"] = 236222, ["Blast Wave"] = 135903,
  ["Blink"] = 135736, ["Clearcasting"] = 136170, ["Cold Snap"] = 135865, ["Combustion"] = 135824,
  ["Cone of Cold"] = 135852, ["Counterspell"] = 135856, ["Evocation"] = 136075, ["Fingers of Frost"] = 236227,
  ["Fire Blast"] = 135807, ["Fire Vulnerability"] = 135827, ["Frost Armor"] = 135843, ["Frost Nova"] = 135848,
  ["Heating Up"] = 135809, ["Ice Armor"] = 135843, ["Ice Barrier"] = 135988, ["Ice Block"] = 135841,
  ["Mage Armor"] = 135991, ["Missile Barrage"] = 236221, ["Presence of Mind"] = 136031,
  ["Improved Fire Blast"] = 135819, ["Wake of Fire"] = 135819, ["Impact"] = 135821, ["Winter's Chill"] = 135836,   -- 0.1.2
}

-- Add from other specs: a slot's name in that list when it isn't the spell's (the buff's name, not its talent's)
C.ADD_NAMES = { Mana = "Mana Potion", Gem = "Mana Gem", Clearcast = "Clearcasting", Wake = "Wake of Fire" }

-- Every game language (2026-11-09): this class's spells by ID, for the core's LOC.
-- @@SPELLIDS-BEGIN (generated by WildCHUD\dev\gen_spell_ids.py from Forever's SpellName, 1.60.1.70450; do not edit by hand)
C.spellIDs = {
  ["Arcane Blast"] = 16067, ["Arcane Brilliance"] = 23028, ["Arcane Concentration"] = 11213,
  ["Arcane Intellect"] = 1459, ["Arcane Power"] = 12042, ["Arcane Wrath"] = 1326079, ["Barrage"] = 19461,
  ["Blast Wave"] = 11113, ["Blink"] = 1953, ["Block"] = 107, ["Chill"] = 1308651, ["Clearcasting"] = 12536,
  ["Cold Snap"] = 12472, ["Combustion"] = 11129, ["Cone of Cold"] = 120, ["Counterspell"] = 2139,
  ["Evocation"] = 12051, ["Fingers of Frost"] = 400647, ["Fire Blast"] = 2136, ["Fire Vulnerability"] = 22959,
  ["Frost Armor"] = 168, ["Frost Nova"] = 122, ["Heating Up"] = 400624, ["Ice Armor"] = 7302,
  ["Ice Barrier"] = 11426, ["Ice Block"] = 11958, ["Impact"] = 11103, ["Improved Fire Blast"] = 11078,
  ["Improved Scorch"] = 11095, ["Mage Armor"] = 6117, ["Mana Potion"] = 3452, ["Missile Barrage"] = 400588,
  ["Presence of Mind"] = 12043, ["Scorch"] = 2948, ["Wake of Fire"] = 1312934, ["Winter's Chill"] = 11180,
  ["Wrath"] = 5176,
}
-- @@SPELLIDS-END
