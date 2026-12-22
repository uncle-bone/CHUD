-- Paladin, for WildCHUD and Paladin HUD: what each spec shows. (c) 2026 LimJahey1337, all rights reserved.
-- WildCHUD's class file (2026-10-23 [B]), cut out of Paladin HUD (51ebc57) by dev\port_class.py. dev\build.py
-- puts it in both: WildCHUD loads it beside the core (Classes\Paladin.lua); Paladin HUD's single file carries it inline.
--
--   Holy          Holy Shock, Light's Vigil, Divine Favor, Judgement, Consecration; utility Hammer of Justice,
--                 Blessing of Freedom, Blessing of Protection, Turn Undead; Lay on Hands, Oath of Light (timed from
--                 your cast, the ally's name over it), Divine Intervention
--   Protection    your seal, Judgement, Holy Strike, Holy Shield (red without a shield), Consecration, Swift
--                 Judgement; utility Hammer of Justice, Exorcism, Blessing of Freedom, Blessing of Protection;
--                 Righteous Fury (a reminder when it's missing), Templar's Bulwark, Lay on Hands
--   Retribution   your seal, Judgement, Holy Strike, Consecration, Hammer of Wrath (dimmed unless the target is at or
--                 under 20%); utility Hammer of Justice, Repentance, Exorcism, Blessing of Freedom, Blessing of
--                 Protection; Lay on Hands
--
--   Every spec    health and mana bars; a bottom row of your aura and your blessing (each a reminder when missing),
--                 the spec's big cooldowns, Divine Protection, Divine Shield and your best mana potion. A move you
--                 lack the mana for turns blue (Blizzard's out-of-power look).

local _, ns = ...
local C = {}
ns.classes = ns.classes or {}
ns.classes.PALADIN = C
C.standalone = "PaladinHUD"   -- the class's own HUD: WildCHUD steps aside while it is loaded
C.code = "PHUD"   -- share codes: Paladin HUD's own prefix in both, so a layout moves either way
C.SPECS = { "holy", "protection", "retribution" }   -- talent-tree order (his procedure for every class HUD)
C.SPEC_ALIAS = { prot = "protection", ret = "retribution" }
C.LETTERS = { holy = "h", protection = "p", retribution = "r" }   -- each spec's letter in a share code: never change one
C.LEVELING = "retribution"   -- the display before the first talent point
C.LABEL_SAMPLE = "Retribution"   -- a long name of the class's, for the name under the icons
C.UTIL_SAY = "Hammer of Justice, Freedom, Protection"   -- what "utility on" names
C.COLOR = "f58cba"   -- the chat line's name colour (the class colour)
C.SLASH_EXTRA = { "/wchudpally" }   -- more commands for the menu
C.pallypower = true   -- the core's optional pallypower piece
C.CAST_NOTE = { ["Oath of Light"] = true }   -- 0.1.12: cast on an ally: timed from your cast, the ally's name over it

-- Paladin HUD 0.1.0 (2026-10-20 [A]), the first pass, his to revise. Every spell here is checked against Forever's
-- own data, not Classic memory:
--   * the paladin trainer as Forever's client listed it (Not Learned Yet's capture, 2026-10-09: 50 spells, levels
--     1-60), which is where Holy Strike (10 s), Seal of Fury and Light's Vigil come from;
--   * the talent tree (wago DB2 1.60.1.70450, TraitTree 1100: Holy, Protection and Retribution side by side at x
--     1020-2820, 5020-6820 and 9080-10880), whose active talents are Holy Shock, Light's Vigil, Divine Favor, Voice of
--     Truth (Holy), Swift Judgement, Templar's Bulwark, Holy Shield (Protection), Seal of Command and Repentance
--     (Retribution);
--   * cooldowns and durations from SpellCooldowns and SpellDuration, same build.
-- Season of Discovery leftovers are out (Warrior HUD 0.3.1's lesson): Crusader Strike, Divine Storm, Hammer of the
-- Righteous, Shield of Righteousness, Avenging Wrath, Beacon of Light, Divine Sacrifice, Sacred Shield, Seal of
-- Martyrdom, Rebuke are in the shared game data but on neither the trainer nor the talent tree. Hammer of the
-- Righteous (407632) is marked AcquireMethod 0, not 3, so that filter alone does not catch the paladin's: the trainer
-- and the tree are the test.
-- Judgement on Forever does not consume the seal (its tooltip: "Does not consume the Seal").
-- under (on a cd slot too, 0.1.0): dimmed unless an enemy target is at or under that share of its health.
-- 0.1.1, his ask: "make them the same slot across specs ... shared spells across specs dont move if possible." His
-- method (same day): specs in talent-tree order (Holy, Protection, Retribution, as Warrior HUD's Arms, Fury, Prot);
-- build the first, match the second to it where they share, the third to the second, then to the first; the rest is
-- free. Run either way across the trees it gives these lists: each row opens with the spells all three share, then
-- the ones Protection and Retribution share, and the spec's own come after them. So Judgement is always the first top
-- slot, Hammer of Justice the first utility slot, Lay on Hands the first bottom slot after the buffs.
local MODES = {
  holy = {
    label = "Holy", color = { 1, 0.85, 0.4 },
    slots = {
      { kind = "cd", name = "Judgement", powerTint = true },                           -- 10 s
      { kind = "cd", name = "Consecration", short = "Consec", powerTint = true },      -- 8 s
      { kind = "cd", name = "Holy Shock", short = "Shock", powerTint = true },         -- talent, 10 s
      { kind = "cd", name = "Light's Vigil", short = "Vigil", powerTint = true },      -- talent, 6 s
      { kind = "active", name = "Divine Favor", short = "Favor" },                    -- talent, 2 min
      -- 0.1.4, his: "did you check for talents like flurry from warrior that give stacks/buffs?" Forever's data (wago
      -- DB2 1.60.1.70450): the talent 426065 (2 ranks) puts 437063 on you after a Holy Shock or Flash of Light crit,
      -- one charge for 15 s, spent by your next Holy Light (cast faster). Shown once learned, as Warrior HUD's Flurry.
      { kind = "stacks", name = "Infusion of Light", short = "Infusion", iconSpell = 437063, max = 1, dur = 15 },
    },
    util = {
      { kind = "cd", name = "Turn Undead", short = "Turn", powerTint = true },
    },
    long = {
      -- 0.1.12 (2026-11-20 [C]), his "yes fix all of the hud addons according to the changes": Forever's launch took
      -- Voice of Truth out (Nov 3 notes) and gave Holy Oath of Light 1328548 (row 4): 5 min on one ally (only one
      -- Oath at a time), more healing from your Holy Light, Flash of Light and Holy Shock on them (wago DB2
      -- 1.60.1.70959). The buff sits on someone else, out of the HUD's reach in combat, so it is timed from your cast
      -- with the ally's name over it (C.CAST_NOTE, Druid HUD's Innervate way); on you it reads the buff. In Voice of
      -- Truth's place, so Divine Intervention keeps its slot.
      { kind = "active", name = "Oath of Light", short = "Oath" },                     -- talent, 5 min on an ally
      { kind = "cd", name = "Divine Intervention", short = "DI" },                     -- 1 h
    },
  },
  protection = {
    label = "Protection", color = { 0.45, 0.65, 1 },
    slots = {
      { kind = "cd", name = "Judgement", powerTint = true },                           -- 10 s
      { kind = "cd", name = "Consecration", short = "Consec", powerTint = true },      -- 8 s
      { kind = "buff", name = "Seal of Fury", short = "Seal", selfBuff = true, addKey = "Seal",
        alt = { "Seal of Righteousness", "Seal of Command", "Seal of Wisdom", "Seal of Light", "Seal of Justice", "Seal of the Crusader" } },
      { kind = "cd", name = "Holy Strike", short = "Strike", powerTint = true },       -- Forever, 10 s
      { kind = "active", name = "Holy Shield", short = "Shield", shield = true },      -- talent, 10 s; needs a shield
      { kind = "cd", name = "Swift Judgement", short = "Swift" },                       -- talent, 1 min
      -- 0.1.4 (as Infusion of Light above): Reckoning 20177 (5 ranks) stores extra attacks after a block or a crit
      -- taken, the buff 1326084, up to 4, no timer, all spent on your next swing; Redoubt 20127 (5 ranks) puts 20128
      -- on you when hit, block chance for 10 s or 5 blocks.
      { kind = "stacks", name = "Reckoning", short = "Reck", iconSpell = 1326084, max = 4, dur = 0 },
      { kind = "stacks", name = "Redoubt", iconSpell = 20128, max = 5, dur = 10 },
      -- 0.1.5, his: "apply the 3 in their appropriate specs". Iron Creed 1311034 (5 ranks): while Righteous Fury is up,
      -- Holy Strike puts 1311033 on you, damage taken down for 6 s.
      { kind = "stacks", name = "Iron Creed", short = "Creed", iconSpell = 1311033, max = 1, dur = 6 },
    },
    util = {
      { kind = "cd", name = "Exorcism", powerTint = true },                            -- undead and demons only
    },
    long = {
      { kind = "active", name = "Templar's Bulwark", short = "Bulwark" },              -- talent, 5 min
      { kind = "buff", name = "Righteous Fury", short = "Fury", warn = true, selfBuff = true },
    },
  },
  retribution = {
    label = "Retribution", color = { 0.95, 0.45, 0.55 },
    slots = {
      { kind = "cd", name = "Judgement", powerTint = true },                           -- 10 s
      { kind = "cd", name = "Consecration", short = "Consec", powerTint = true },      -- 8 s
      { kind = "buff", name = "Seal of Command", short = "Seal", selfBuff = true, addKey = "Seal",
        alt = { "Seal of Righteousness", "Seal of Fury", "Seal of Wisdom", "Seal of Light", "Seal of Justice", "Seal of the Crusader" } },
      { kind = "cd", name = "Holy Strike", short = "Strike", powerTint = true },
      -- "Only usable on enemies that have 20% or less health" (its tooltip, 6 s)
      { kind = "cd", name = "Hammer of Wrath", short = "Wrath", powerTint = true, under = 0.2 },
      -- 0.1.4 (as Infusion of Light above): Vengeance 20049 (3 ranks) puts 20050 on you after a crit, Physical and Holy
      -- damage up, stacking to 3, 30 s. Forever's Flurry for the paladin. Patch sweep (2026-11-20 [C]): stacks to 5
      -- since launch (Nov 3 notes; 20050 CumulativeAura 5 in wago DB2 1.60.1.70790 and 70959).
      { kind = "stacks", name = "Vengeance", short = "Venge", iconSpell = 20050, max = 5, dur = 30 },
      -- 0.1.5 (as Iron Creed): Vindication 9452 (3 ranks): your melee hits may put 440668 on you, Attack Power up for
      -- 30 s (and 440667, of the same name, on the target, which a self read never sees). Twist of Light 1310735: when
      -- you replace your Seal of Command, Righteousness, Fury or Justice, an Echo of it (1311703, 1311704, 1311701,
      -- 1311705), one charge, no timer, spent by your next melee attack. buffs: the names the slot reads, the talent's
      -- own name being none of them. Patch sweep (2026-11-20 [C]): launch (Nov 3 notes) made the talent 1310735
      -- Unsealed Wrath: your melee attacks store a copy of your active Seal, the same four Echoes, now up to 3 stacks for
      -- 15 s, all spent when an attack lands with a different Seal (wago DB2 1.60.1.70959). The HUD finds a talent by
      -- name, so on an English client the old name never showed.
      { kind = "stacks", name = "Vindication", short = "Vind", iconSpell = 440668, max = 1, dur = 30 },
      { kind = "stacks", name = "Unsealed Wrath", short = "Echo", iconSpell = 1310735, max = 3, dur = 15,
        buffs = { "Echo of Command", "Echo of Righteousness", "Echo of Fury", "Echo of Justice" } },
    },
    util = {
      { kind = "cd", name = "Exorcism", powerTint = true },
      { kind = "debuffcd", name = "Repentance", short = "Repent" },                    -- talent, 1 min
    },
    long = {},
  },
}
-- Top rows are written out whole above: Judgement and Consecration in every spec, then the Seal and Holy Strike in
-- Protection and Retribution (Holy has neither, so its own spells start at slot 3). The other two rows' shared heads
-- go in front of each spec's own spells here. Utility: Hammer of Justice, Freedom, Protection everywhere, then Exorcism's
-- slot. Bottom, after Aura and Blessing: Lay on Hands, Divine Protection and Divine Shield (5 min each) everywhere,
-- the spec's own after them, and the mana potions last of all (Classic item IDs, Druid HUD's list: Major, Superior,
-- Greater, plain, Lesser, Minor; the count is all of them, the icon your best), so a potion slot that empties never
-- shifts a spell. Every slot table its own: a slot keeps per-slot state.
local function front(list, head)
  for i = #head, 1, -1 do table.insert(list, 1, head[i]) end
end
for _, mode in pairs(MODES) do
  front(mode.util, { { kind = "cd", name = "Hammer of Justice", short = "HoJ", powerTint = true },
    { kind = "cd", name = "Blessing of Freedom", short = "Freedom", powerTint = true },
    { kind = "cd", name = "Blessing of Protection", short = "BoP", powerTint = true } })
  front(mode.long, { { kind = "cd", name = "Lay on Hands", short = "LoH" },                -- 20 min
    { kind = "active", name = "Divine Protection", short = "DivProt" },
    { kind = "active", name = "Divine Shield", short = "Bubble" } })
  mode.long[#mode.long + 1] = { kind = "item", ids = { 13444, 13443, 6149, 3827, 3385, 2455 }, short = "Mana" }
end

-- The buff row, drawn in every spec. warn: say so under the display when it is missing out of combat (Druid HUD's
-- Mark warning, Warrior HUD's Battle Shout). Any of your auras counts, and any blessing, yours or another paladin's
-- (the read is every helpful aura on you). Forever 1.60.1.70450 named Blessing of Salvation "Salvation" and its
-- greater form "Mass Salvation"; 0.1.12: the launch removed both and Blessing of Light (Nov 3 notes, wago DB2
-- 1.60.1.70790), so the list holds what is left. PallyPower's Salvation assignments stay the core's (hud.pp).
-- 0.1.0: a mode's bottom-row slots without an after go after the last of these.
-- 0.1.3: pp, the PallyPower assignment the slot follows when there is one (hud.pp, below).
local BUFFROW = {
  { kind = "buff", name = "Devotion Aura", short = "Aura", warn = true, warnText = "Aura", selfBuff = true, pp = "aura",
    alt = { "Retribution Aura", "Concentration Aura", "Shadow Resistance Aura", "Frost Resistance Aura", "Fire Resistance Aura" } },
  { kind = "buff", name = "Blessing of Might", short = "Blessing", warn = true, warnText = "Blessing", selfBuff = true, pp = "blessing",
    alt = { "Greater Blessing of Might", "Blessing of Wisdom", "Greater Blessing of Wisdom", "Blessing of Kings",
      "Greater Blessing of Kings" } },
}
C.MODES = MODES
C.BUFFROW = BUFFROW

-- Used only when a tooltip gives no duration.
C.FALLBACK_DURATION = {   -- Paladin HUD 0.1.0: Forever's SpellDuration rows (wago DB2 1.60.1.70450), rank 1; the tooltip wins when read
  ["Repentance"] = 6, ["Hammer of Justice"] = 3, ["Turn Undead"] = 10,
  ["Seal of Fury"] = 30, ["Seal of Righteousness"] = 30, ["Seal of Command"] = 30, ["Seal of Wisdom"] = 30,
  ["Seal of Light"] = 30, ["Seal of Justice"] = 30, ["Seal of the Crusader"] = 30,
  ["Holy Shield"] = 10, ["Divine Shield"] = 10, ["Divine Protection"] = 6, ["Templar's Bulwark"] = 8,
  ["Oath of Light"] = 300, ["Righteous Fury"] = 1800,   -- 0.1.12: Oath of Light 1328548, 70959
}

C.SELF_ONLY = { ["Divine Favor"] = true, ["Holy Shield"] = true, ["Divine Shield"] = true, ["Divine Protection"] = true,
  ["Templar's Bulwark"] = true, ["Righteous Fury"] = true, ["Seal of Fury"] = true,
  ["Seal of Righteousness"] = true, ["Seal of Command"] = true, ["Seal of Wisdom"] = true, ["Seal of Light"] = true,
  ["Seal of Justice"] = true, ["Seal of the Crusader"] = true }   -- Paladin HUD 0.1.0

-- Auras that are another spell than the one cast, which the spellbook therefore does not list (Forever's game data,
-- wago DB2 wow_cn_beta 1.60.1.70425, SpellEffect's trigger spell): Bloodrage 2687 puts 29131 on you, Last Stand
-- 12975 puts 12976 on you, Intimidating Shout 5246 fears its target with 20511. IDs read in game join them.
-- Paladin HUD 0.1.4: the talents' buffs (SpellEffect and SpellName, 70450); every other paladin slot's aura is its own
-- cast's ID.
C.procIDs = { ["Vengeance"] = { 20050 }, ["Reckoning"] = { 1326084 }, ["Redoubt"] = { 20128 },
  ["Infusion of Light"] = { 437063 }, ["Iron Creed"] = { 1311033 }, ["Vindication"] = { 440668 },   -- 0.1.5
  ["Unsealed Wrath"] = { 1311701, 1311703, 1311704, 1311705 } }   -- patch sweep: was Twist of Light

C.iconFile = {   -- Paladin HUD 0.1.0: the paladin skill lines (594/267/184) in SkillLineAbility and SpellMisc, 70450
  ["Blessing of Freedom"] = 135968, ["Blessing of Kings"] = 135995,
  ["Blessing of Might"] = 135906, ["Blessing of Protection"] = 135964, ["Blessing of Wisdom"] = 135970,
  ["Infusion of Light"] = 236254, ["Reckoning"] = 135882, ["Redoubt"] = 132110, ["Vengeance"] = 132275,   -- 0.1.4
  ["Iron Creed"] = 135925, ["Vindication"] = 135985, ["Unsealed Wrath"] = 135878,   -- 0.1.5
  ["Concentration Aura"] = 135933, ["Consecration"] = 135926, ["Devotion Aura"] = 135893, ["Divine Favor"] = 135915,
  ["Divine Intervention"] = 136106, ["Divine Protection"] = 135954, ["Divine Shield"] = 135896,
  ["Exorcism"] = 135903, ["Fire Resistance Aura"] = 135824, ["Frost Resistance Aura"] = 135865,
  ["Greater Blessing of Kings"] = 135993,
  ["Greater Blessing of Might"] = 135908, ["Greater Blessing of Wisdom"] = 135912, ["Hammer of Justice"] = 135963,
  ["Hammer of Wrath"] = 132326, ["Holy Shield"] = 135880, ["Holy Shock"] = 135972, ["Holy Strike"] = 626003,
  ["Judgement"] = 135959, ["Lay on Hands"] = 135928, ["Light's Vigil"] = 236256,
  ["Repentance"] = 135942, ["Retribution Aura"] = 135873, ["Righteous Fury"] = 135962,
  ["Seal of Command"] = 132347, ["Seal of Fury"] = 135957, ["Seal of Justice"] = 135971, ["Seal of Light"] = 135917,
  ["Seal of Righteousness"] = 132325, ["Seal of Wisdom"] = 135960, ["Seal of the Crusader"] = 135924,
  ["Shadow Resistance Aura"] = 136192, ["Swift Judgement"] = 236258, ["Templar's Bulwark"] = 236264,
  ["Turn Undead"] = 135983, ["Oath of Light"] = 135909,   -- 0.1.12: SpellMisc 70959
}

-- Add from other specs: a slot's name in that list when it isn't the spell's (the buff's name, not its talent's)
C.ADD_NAMES = { Mana = "Mana Potion", Seal = "Seal" }

-- Every game language (2026-11-09): this class's spells by ID, for the core's LOC.
-- @@SPELLIDS-BEGIN (generated by WildCHUD\dev\gen_spell_ids.py from Forever's SpellName, 1.60.1.70888; do not edit by hand)
C.spellIDs = {
  ["Blessing of Freedom"] = 1044, ["Blessing of Kings"] = 20217, ["Blessing of Might"] = 19740,
  ["Blessing of Protection"] = 1022, ["Blessing of Wisdom"] = 19742, ["Concentration Aura"] = 19746,
  ["Consecration"] = 20116, ["Devotion Aura"] = 465, ["Divine Favor"] = 20216, ["Divine Intervention"] = 19752,
  ["Divine Protection"] = 498, ["Divine Shield"] = 642, ["Echo of Command"] = 1311703, ["Echo of Fury"] = 1311701,
  ["Echo of Justice"] = 1311705, ["Echo of Righteousness"] = 1311704, ["Exorcism"] = 879,
  ["Fire Resistance Aura"] = 19891, ["Frost Resistance Aura"] = 19888, ["Greater Blessing of Kings"] = 25898,
  ["Greater Blessing of Might"] = 25782, ["Greater Blessing of Wisdom"] = 25894, ["Hammer of Justice"] = 853,
  ["Hammer of Wrath"] = 24239, ["Holy Shield"] = 20925, ["Holy Shock"] = 20473, ["Holy Strike"] = 678,
  ["Infusion of Light"] = 53672, ["Iron Creed"] = 1311033, ["Judgement"] = 20271, ["Lay on Hands"] = 633,
  ["Light's Vigil"] = 1310909, ["Mana Potion"] = 3452, ["Oath of Light"] = 1328548, ["Reckoning"] = 20177,
  ["Redoubt"] = 20127, ["Repentance"] = 20066, ["Retribution Aura"] = 7294, ["Righteous Fury"] = 25780,
  ["Seal of Command"] = 20375, ["Seal of Fury"] = 20163, ["Seal of Justice"] = 20164, ["Seal of Light"] = 20165,
  ["Seal of Righteousness"] = 20154, ["Seal of Wisdom"] = 20166, ["Seal of the Crusader"] = 20162,
  ["Shadow Resistance Aura"] = 19876, ["Shield"] = 9116, ["Swift Judgement"] = 1310994,
  ["Templar's Bulwark"] = 1311015, ["Turn Undead"] = 2878, ["Unsealed Wrath"] = 1310735, ["Vengeance"] = 20049,
  ["Vindication"] = 67, ["Wrath"] = 429139,
}
-- @@SPELLIDS-END
