-- Warlock, for WildCHUD: what each spec shows. (c) 2026 LimJahey1337, all rights reserved.
-- WildCHUD's class file (2026-10-23 [B]), the first class written new rather than cut out of a standalone HUD.
-- "Warlock HUD" is taken on CurseForge, so the warlock has no standalone: WildCHUD alone carries it.
--
--   Affliction    Corruption, your Bane, your Curse and Immolate on the target, Siphon Life, Wrack; utility Amplify
--                 Curse; Shadow Trance (Nightfall), Soul Harvest
--   Demonology    the same four, Soul Fire, Decimation; utility Fel Domination; Demonic Sacrifice's buff, Soul Link
--   Destruction   the same four, Soul Fire, Shadowburn, Conflagrate; utility Bane of Havoc; Shadow and Flame,
--                 Pyroclasm
--
--   Every spec    health and mana bars; a utility row of Death Coil, Howl of Terror and Shadow Ward, the spec's own,
--                 then your Soulstone; a bottom row of your armor (a reminder when none is up), your Soul Shards,
--                 your weapon stone (a reminder when missing), the spec's own, your Healthstone and your best mana
--                 potion. A spell you lack the mana for turns blue (Blizzard's out-of-power look). Talents and their
--                 procs show once learned. Your pet is the game's own frame, as a hunter's is (his: "i have a warlock
--                 with a pet here, functions the same as a hunter pet").

local _, ns = ...
local C = {}
ns.classes = ns.classes or {}
ns.classes.WARLOCK = C
C.code = "WLHUD"   -- share codes (WHUD is Warrior HUD's); no standalone, so the prefix is WildCHUD's alone
C.SPECS = { "affliction", "demonology", "destruction" }   -- talent-tree order (his procedure for every class HUD)
C.SPEC_ALIAS = { aff = "affliction", affli = "affliction", demo = "demonology", destro = "destruction", dest = "destruction" }
C.LETTERS = { affliction = "a", demonology = "d", destruction = "x" }   -- each spec's letter in a share code: never change one
C.LEVELING = "affliction"   -- the display before the first talent point
C.LABEL_SAMPLE = "Shadowburn"   -- a long name of the class's, for the name under the icons
C.UTIL_SAY = "Death Coil, Howl of Terror, Shadow Ward"   -- what "utility on" names
C.COLOR = "9482c9"   -- the chat line's name colour (the class colour)
C.imbue = true   -- the core's optional imbue piece (Firestone and Spellstone are weapon imbues on Forever)

-- WildCHUD 0.1.0 (2026-10-23 [B]), the warlock's first pass, his to revise. Every spell here is checked against
-- Forever's own data, not Classic memory:
--   * the warlock trainer as Forever's client listed it (Not Learned Yet's capture, 2026-10-09: 147 rows, levels
--     1-60), which teaches Bane of Agony (8) and Bane of Doom (60) in place of Classic's Curse of Agony and Curse of
--     Doom, Soul Fire (48), and later ranks of the talents Shadowburn (24), Conflagrate (32), Siphon Life (38) and
--     Incinerate (50);
--   * the talent tree (wago DB2 1.60.1.70450, TraitTree 1116: Affliction, Demonology and Destruction side by side at
--     x 1020-2820, 5020-6820 and 9080-10280, no stray node, so the thirds of its width read the spec), whose active
--     talents are Siphon Life, Amplify Curse, Curse of Exhaustion, Wrack (Affliction), Demonic Sacrifice, Fel
--     Domination, Soul Link (Demonology), Shadowburn, Conflagrate, Bane of Havoc and Incinerate (Destruction);
--   * cooldowns, durations, charges and shared cooldown categories from SpellCooldowns, SpellDuration,
--     SpellAuraOptions and SpellCategories, same build;
--   * Blizzard's "World of Warcraft: Forever Class Deep Dives - Rogue and Warlock" (news 24310968): Curse of Agony and
--     Curse of Doom are Banes, one Bane per warlock on a target beside one Curse; Curse of Shadows is gone; Firestone
--     and Spellstone are weapon imbues; Wrack is the 31-point Affliction talent, Soul Link the 21-point Demonology one.
-- Forever reuses Season of Discovery rune IDs as real talents here too (Soul Harvest 437032, Pandemic 427712, Decimation
-- 440870, Demonic Pact 425464, Incinerate 412758, Fire and Brimstone 412751, Shadow and Flame 426316), so the tree is
-- the test, not AcquireMethod (Shaman HUD's lesson). Haunt, Unstable Affliction, Fel Armor, Shadowfury, Metamorphosis,
-- Backdraft and Curse of Shadows are in the data and on neither the trainer nor the tree: left out.
-- Cooldowns (SpellCooldowns, 70450): Shadowburn 15 s, Conflagrate 10 s, Soul Fire 1 min (Decimation shortens it),
-- Death Coil 2 min, Howl of Terror 40 s, Shadow Ward 30 s, Amplify Curse 3 min, Fel Domination 5 min, Bane of Doom
-- 1 min, Soulstone 30 min, Healthstone 2 min. Shadow Bolt, Searing Pain, Incinerate, Life Tap, the drains, Fear, Banish,
-- Rain of Fire, Hellfire and the summons have no cooldown to show, so no slot of their own (Warrior HUD's Heroic Strike
-- rule); Inferno and Ritual of Doom (an hour each) are left out.
-- Specs in talent-tree order (Affliction, Demonology, Destruction), his procedure for every class HUD: build the
-- first, match the second to it, the third to the second, then the first. Corruption, the Bane, the Curse and Immolate
-- lead every top row (trainer spells, so nothing learned later shifts them); Soul Fire is fifth in Demonology and
-- Destruction, the two that cast it; each spec's talents come after. The utility row's three and its Soulstone, and the
-- bottom row's Shards, imbue, Healthstone and potion, hold one slot in every spec: each spec has one utility spell and
-- two bottom-row ones of its own.
-- Rows at their fullest (every talent, the utility row on, a Soulstone, a Healthstone and a potion carried):
-- Affliction 6/5/7, Demonology 6/5/7, Destruction 7/5/7, his Mage HUD rule ("make sure one row isnt especially
-- crowded").
-- Talent buffs (his Mage HUD 0.1.2 rule, "any buffs/charges caused by talent points"): every talent in TraitTree 1116
-- checked for a buff it puts on you, every spell of its name and Forever's own (1.2M and up) first (Mage HUD's lesson).
-- Nightfall's Shadow Trance 17941 (10 s), Soul Harvest's 1242853 (10 s, mana), Decimation's 440873 (10 s, Soul Fire
-- faster), Demonic Sacrifice's four (2 h, one per demon), Shadow and Flame's Shadow 1293816 and Flame 426311 (20 s each),
-- Pyroclasm's 1293803 (10 s, damage up) and Bane of Havoc's 1324473 (5 min, on you while your Havoc is out). Left out:
-- Master Demonologist, Demonic Knowledge and Demonic Pact (passive while a demon is out, no timer), Demonic Brand and
-- Demonic Energies (on your pet), Improved Shadow Bolt's Shadow Vulnerability, Aftermath's daze and Pyroclasm's stun (on
-- the target, a chance). Pyroclasm's 1293803 and Havoc's 1324473 are what Forever's data offers under those names, aimed
-- at you, and nothing in DB2 triggers them (Forever's server-script pattern, Mage HUD's lesson): unproven until seen.
local MODES = {
  affliction = {
    label = "Affliction", color = { 0.55, 0.85, 0.4 },
    slots = {
      -- Siphon Life: the talent, 30 s on the target
      { kind = "debuff", name = "Siphon Life", short = "Siphon" },
      -- Wrack: the 31-point talent, 6 s on the target, raising your other Shadow DoTs' damage (the deep dive)
      { kind = "debuff", name = "Wrack" },
    },
    util = {
      -- Amplify Curse: talent, 3 min; on you for 30 s, one charge, till your next Curse or Bane takes it
      { kind = "active", name = "Amplify Curse", short = "Amplify" },
    },
    long = {
      -- Nightfall 18094: Corruption and Drain Life can put Shadow Trance 17941 on you, 10 s: your next Shadow Bolt is
      -- instant (Priest HUD's Holy Purpose pattern: the slot is the talent, the buff its own ID)
      { kind = "stacks", name = "Nightfall", short = "Trance", iconSpell = 17941, max = 1, dur = 10,
        buffs = { "Shadow Trance" } },
      -- Soul Harvest 437032 (Classic's Improved Drain Soul, renamed): a kill under your Drain Soul puts 1242853 on you,
      -- 10 s, mana regeneration up
      { kind = "stacks", name = "Soul Harvest", short = "Harvest", iconSpell = 1242853, max = 1, dur = 10 },
    },
  },
  demonology = {
    label = "Demonology", color = { 0.7, 0.45, 0.95 },
    slots = {
      { kind = "cd", name = "Soul Fire", short = "Soul Fire", powerTint = true },              -- 1 min
      -- Decimation 440870: your hits on a low-health enemy put 440873 on you, 10 s: Soul Fire casts faster (the deep
      -- dive: its cooldown is cut up to 90% too)
      { kind = "stacks", name = "Decimation", iconSpell = 440873, max = 1, dur = 10 },
      -- Demonic Brand 1293695 (Demonology talent, passive): Searing Pain brands the target (1293696) for 10 s; your
      -- pet's next 2/4/6 attacks on it deal extra damage. Passive, so the slot shows once the talent is learned.
      { kind = "debuff", name = "Demonic Brand", short = "Brand", iconSpell = 1293696, needTalent = "Demonic Brand" },
    },
    util = {
      { kind = "active", name = "Fel Domination", short = "Fel Dom" },                        -- talent: 15 s, 5 min
    },
    long = {
      -- Demonic Sacrifice: the 11-point talent; the buff the sacrificed demon leaves on you lasts 2 hours (the deep
      -- dive). One slot, whichever of the four is up (Forever's names, 70450: Burning Shadow 18789 for the Imp, Fel
      -- Stamina 18790 for the Voidwalker, Touch of Fire 18791 for the Sayaad, Fel Energy 18792 for the Felhunter)
      { kind = "stacks", name = "Demonic Sacrifice", short = "Sacrifice", iconSpell = 18789, max = 1, dur = 7200,
        buffs = { "Burning Shadow", "Fel Stamina", "Touch of Fire", "Fel Energy" } },
      -- Soul Link: the 21-point talent, 25228 on you while your demon is out (no timer); no reminder, as it needs a
      -- demon up and a sacrificed one leaves none
      { kind = "buff", name = "Soul Link", short = "Soul Link", selfBuff = true },
    },
  },
  destruction = {
    label = "Destruction", color = { 0.95, 0.45, 0.25 },
    slots = {
      { kind = "cd", name = "Soul Fire", short = "Soul Fire", powerTint = true },              -- 1 min
      { kind = "cd", name = "Shadowburn", powerTint = true },                                 -- talent: 15 s
      { kind = "cd", name = "Conflagrate", short = "Conflag", powerTint = true },             -- the 16-point talent: 10 s
    },
    util = {
      -- Bane of Havoc: the 21-point talent, a Bane on a second enemy that takes a share of your damage for 5 minutes;
      -- 1324473 is on you while it lasts (its own target is seldom yours, so the slot reads you)
      { kind = "stacks", name = "Bane of Havoc", short = "Havoc", iconSpell = 1324473, max = 1, dur = 300 },
    },
    long = {
      -- Shadow and Flame 426316: Shadowburn and Conflagrate put Shadow 1293816 or Flame 426311 on you, 20 s, damage up
      -- (the deep dive). One slot, either buff.
      { kind = "stacks", name = "Shadow and Flame", short = "Shad+Flame", iconSpell = 426311, max = 1, dur = 20,
        buffs = { "Shadow", "Flame" } },
      -- Pyroclasm: Forever's 1293803 on you, 10 s, damage up (unproven, above)
      { kind = "stacks", name = "Pyroclasm", iconSpell = 1293803, max = 1, dur = 10 },
    },
  },
}
-- Top rows: the four on the target go in front of each spec's own. The Bane is Bane of Agony or Bane of Doom, the
-- Curse any of the five (the Elements, Recklessness, Weakness, Tongues, Exhaustion): one of each per warlock on a target
-- (the deep dive), so one slot each reads whichever of yours is there, its picture the one up (iconLive). The Curse
-- leads with Curse of the Elements, which Forever made the curse for all magic damage. The utility row's shared head
-- goes in front, the Soulstone after (Soulstone Resurrection's 30 min, its items' shared cooldown); bottom, after the
-- armor: Soul Shards (the count is what your bags hold; shown at none too, dimmed), then the weapon stone (Firestone
-- and Spellstone apply weapon imbues on Forever, read as a shaman's imbue is: any imbue on a weapon counts), the
-- spec's own, then the Healthstones (Classic item IDs, every rank and its talent copies, best first; the count is all of
-- them, the icon your best) and the mana potions (Druid HUD's list). The Soulstone, Healthstone and potion can empty and
-- hide, so they come last and never shift a spell. Every slot table its own: a slot keeps per-slot state.
local function front(list, head)
  for i = #head, 1, -1 do table.insert(list, 1, head[i]) end
end
for _, mode in pairs(MODES) do
  front(mode.slots, { { kind = "debuff", name = "Corruption" },
    { kind = "debuff", name = "Bane of Agony", short = "Bane", iconLive = true, alt = { "Bane of Doom" } },
    { kind = "debuff", name = "Curse of the Elements", short = "Curse", iconLive = true,
      alt = { "Curse of Recklessness", "Curse of Weakness", "Curse of Tongues", "Curse of Exhaustion" } },
    { kind = "debuff", name = "Immolate" } })
  front(mode.util, { { kind = "cd", name = "Death Coil", short = "Death Coil", powerTint = true },
    { kind = "cd", name = "Howl of Terror", short = "Howl", powerTint = true },
    { kind = "active", name = "Shadow Ward", short = "Ward" } })
  mode.util[#mode.util + 1] = { kind = "item", ids = { 16896, 16895, 16893, 16892, 5232 }, short = "Soulstone" }
  -- the stone (Spellstone: Shadow damage and haste; Firestone: Fire damage and crit, the deep dive): either counts. The
  -- slot shows once you can make one, with Spellstone's picture once you know it (Firestone's from 28 to 36). One name
  -- in every spec, so it is one icon to edit mode, never another spec's to add.
  front(mode.long, { { kind = "item", ids = { 6265 }, short = "Shards", keep = true },
    { kind = "imbue", name = "Create Spellstone", alt = { "Create Firestone" }, short = "Imbue", warn = true,
      warnName = "Weapon stone" } })
  mode.long[#mode.long + 1] = { kind = "item", ids = { 19013, 19012, 9421, 19011, 19010, 5510, 19009, 19008, 5509,
    19007, 19006, 5511, 19005, 19004, 5512 }, short = "Health" }
  mode.long[#mode.long + 1] = { kind = "item", ids = { 13444, 13443, 6149, 3827, 3385, 2455 }, short = "Mana" }
end

-- The buff row, drawn in every spec. warn: say so under the display when it is missing out of combat (Druid HUD's
-- Mark warning, Warrior HUD's Battle Shout). Armor: Demon Armor, or Demon Skin before 20 (Fel Armor is a Season of
-- Discovery leftover, on neither the trainer nor the tree); iconLive (Mage HUD's Armor): the slot shows the one up.
-- A mode's bottom-row slots without an after go after the last of these.
local BUFFROW = {
  { kind = "buff", name = "Demon Armor", short = "Armor", warn = true, warnText = "Armor", selfBuff = true,
    iconLive = true, alt = { "Demon Skin" } },
}
C.MODES = MODES
C.BUFFROW = BUFFROW

-- Used only when a tooltip gives no duration.
C.FALLBACK_DURATION = {   -- Forever's SpellDuration rows (wago DB2 1.60.1.70450), rank 1; the tooltip wins when read
  ["Corruption"] = 12, ["Immolate"] = 15, ["Bane of Agony"] = 24, ["Bane of Doom"] = 60, ["Curse of the Elements"] = 300,
  ["Curse of Recklessness"] = 120, ["Curse of Weakness"] = 120, ["Curse of Tongues"] = 30, ["Curse of Exhaustion"] = 12,
  ["Siphon Life"] = 30, ["Wrack"] = 6, ["Shadow Ward"] = 30, ["Amplify Curse"] = 30, ["Fel Domination"] = 15,
  ["Demon Armor"] = 1800, ["Demon Skin"] = 1800, ["Demonic Brand"] = 10,
}

C.SELF_ONLY = { ["Shadow Ward"] = true, ["Amplify Curse"] = true, ["Fel Domination"] = true, ["Demon Armor"] = true,
  ["Demon Skin"] = true, ["Soul Link"] = true }   -- the buff on you, whatever the cast aimed at

-- The talents' buffs (SpellEffect, SpellAuraOptions and SpellName, 70450), each slot keyed by its talent. Every other
-- warlock slot's aura is its own cast's ID.
C.procIDs = { ["Nightfall"] = { 17941 }, ["Soul Harvest"] = { 1242853 }, ["Decimation"] = { 440873 },
  ["Demonic Brand"] = { 1293696 },
  ["Demonic Sacrifice"] = { 18789, 18790, 18791, 18792 }, ["Shadow and Flame"] = { 1293816, 426311 },
  ["Pyroclasm"] = { 1293803 }, ["Bane of Havoc"] = { 1324473 } }

C.iconFile = {   -- SpellMisc's icons for the warlock's own IDs (wago DB2 1.60.1.70450)
  ["Corruption"] = 136118, ["Immolate"] = 135817, ["Bane of Agony"] = 136139, ["Bane of Doom"] = 136122,
  ["Curse of the Elements"] = 615099, ["Curse of Recklessness"] = 136225, ["Curse of Weakness"] = 136138,
  ["Curse of Tongues"] = 136140, ["Curse of Exhaustion"] = 136162, ["Siphon Life"] = 136188, ["Wrack"] = 460687,
  ["Soul Fire"] = 135808, ["Decimation"] = 135808, ["Shadowburn"] = 136191, ["Conflagrate"] = 135807,
  ["Death Coil"] = 136145, ["Howl of Terror"] = 136147, ["Shadow Ward"] = 136121, ["Amplify Curse"] = 136132,
  ["Fel Domination"] = 136082, ["Bane of Havoc"] = 460695, ["Nightfall"] = 136223, ["Shadow Trance"] = 136223,
  ["Soul Harvest"] = 132851, ["Demonic Sacrifice"] = 136184, ["Soul Link"] = 136160, ["Shadow and Flame"] = 132847,
  ["Pyroclasm"] = 136194, ["Demon Armor"] = 136185, ["Demon Skin"] = 136185, ["Create Firestone"] = 134085,
  ["Create Spellstone"] = 134131,
}

-- Add from other specs: a slot's name in that list when it isn't the spell's (the buff's name, not its talent's)
C.ADD_NAMES = { Mana = "Mana Potion", Health = "Healthstone", Shards = "Soul Shards", Soulstone = "Soulstone",
  Trance = "Shadow Trance", Imbue = "Weapon stone" }

-- The spec read: Forever's warlock talents are one tree with Affliction, Demonology and Destruction side by side (wago
-- DB2, build 1.60.1.70450: TraitTree 1116, the three at x 1020-2820, 5020-6820 and 9080-10280, the other classes'
-- layout, no stray node), so the third of the tree's width a talent sits in names its spec.
-- hud.specPoints: points per spec, Affliction first;
-- hud.specAuto: the spec with the most (a tie goes to the first), nil with none spent.

-- Every game language (2026-11-09): this class's spells by ID, for the core's LOC.
-- @@SPELLIDS-BEGIN (generated by WildCHUD\dev\gen_spell_ids.py from Forever's SpellName, 1.60.1.70450; do not edit by hand)
C.spellIDs = {
  ["Amplify Curse"] = 18288, ["Bane"] = 17788, ["Bane of Agony"] = 980, ["Bane of Doom"] = 603,
  ["Bane of Havoc"] = 1225228, ["Burning Shadow"] = 18789, ["Conflagrate"] = 17962, ["Corruption"] = 172,
  ["Create Firestone"] = 6366, ["Create Spellstone"] = 2362, ["Curse of Exhaustion"] = 18223,
  ["Curse of Recklessness"] = 704, ["Curse of Tongues"] = 1714, ["Curse of Weakness"] = 702,
  ["Curse of the Elements"] = 440892, ["Death Coil"] = 6789, ["Decimation"] = 440870, ["Demonic Brand"] = 1293696,
  ["Demon Armor"] = 706,
  ["Demon Skin"] = 687, ["Demonic Sacrifice"] = 18788, ["Fel Domination"] = 18708, ["Fel Energy"] = 18792,
  ["Fel Stamina"] = 18790, ["Healthstone"] = 5720, ["Howl of Terror"] = 5484, ["Immolate"] = 348,
  ["Mana Potion"] = 3452, ["Nightfall"] = 18094, ["Pyroclasm"] = 18073, ["Sacrifice"] = 7812,
  ["Shadow Trance"] = 17941, ["Shadow Ward"] = 6229, ["Shadow and Flame"] = 426316, ["Shadowburn"] = 17877,
  ["Siphon Life"] = 18265, ["Soul Fire"] = 6353, ["Soul Harvest"] = 437032, ["Soul Link"] = 19028,
  ["Touch of Fire"] = 18791, ["Wrack"] = 1316697,
}
-- @@SPELLIDS-END
