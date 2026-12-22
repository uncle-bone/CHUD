-- Rogue, for WildCHUD and Rogue HUD: what each spec shows. (c) 2026 LimJahey1337, all rights reserved.
-- WildCHUD's class file (2026-10-23 [B]), cut out of Rogue HUD (d603ed3) by dev\port_class.py. dev\build.py
-- puts it in both: WildCHUD loads it beside the core (Classes\Rogue.lua); Rogue HUD's single file carries it inline.
--
--   Assassination   Slice and Dice, Rupture, Expose Armor, Shank, Venom, Garrote, Mutilate
--   Combat          Slice and Dice, Rupture, Expose Armor, Shank, Riposte (gold after a parry), Sinister Strike
--   Subtlety        Slice and Dice, Rupture, Expose Armor, Shank, Hemorrhage, Ghostly Strike, Ambush (gold while it
--                   can be used: in Stealth, or after Ghostly Strike), Death Mark (its 6 s on the target, then its
--                   cooldown; when learned), Premeditation
--   (Expose Armor: its time left in the middle, its stack count top left; the builders turn blue while you lack
--   the energy)
--   Every spec      health, energy and combo points; utility Kick, Gouge, Kidney Shot, Blind, Feint,
--                   Sprint; bottom row: the poison on each weapon (warned when missing), Evasion, Vanish, then the
--                   talent cooldowns you have (Cold Blood, Blade Flurry, Adrenaline Rush, Preparation), Thistle Tea
--   (an icon two specs share in a row is in the same slot in both; see above the spec lists)

local _, ns = ...
local C = {}
ns.classes = ns.classes or {}
ns.classes.ROGUE = C
C.standalone = "RogueHUD"   -- the class's own HUD: WildCHUD steps aside while it is loaded
C.code = "RHUD"   -- share codes: Rogue HUD's own prefix in both, so a layout moves either way
C.SPECS = { "assassination", "combat", "subtlety" }   -- talent-tree order (his procedure for every class HUD)
C.SPEC_ALIAS = { assa = "assassination", sin = "assassination", sub = "subtlety" }
C.LETTERS = { assassination = "a", combat = "c", subtlety = "s" }   -- each spec's letter in a share code: never change one
C.LEVELING = "assassination"   -- the display before the first talent point
C.LABEL_SAMPLE = "Retaliation"   -- a long name of the class's, for the name under the icons
C.UTIL_SAY = "Kick, Gouge"   -- what "utility on" names
C.COLOR = "fff569"   -- the chat line's name colour (the class colour)
C.imbue = true   -- the core's optional imbue piece
C.POWER = "Energy"   -- the class's power (edit mode's preview and its box)

-- 0.1.0 (2026-10-21 [A]), the first pass, his to revise. Sources, per Warrior HUD's rule (Forever's own, not Classic
-- memory): Forever's trainer as his client listed it (NotLearnedYet trainer_seed_rogue.json, 2026-10-09), Forever's
-- talent tree (wago DB2 1.60.1.70450, TraitTree 1111: Assassination x 1020-2820, Combat 5020-6820, Subtlety
-- 9080-10880, the warrior's layout) and the Forever guides (wowtbc.gg's Assassination page: "Keep Slice and Dice
-- active. Keep Venom active. Cast Eviscerate only if it won't delay Venom or Slice and Dice. Cast Mutilate";
-- Instant Poison on the main hand, Deadly on the off hand). Combat and Subtlety have no Forever rotation page yet, so
-- they draw what their own talents add. Every slot is drawn only once its spell is learned.
-- Builders and Eviscerate have no cooldown, so Warrior HUD's Heroic Strike rule left them out; his look at that,
-- "rogue just feels poorly arranged or lacking abilitys? like assassin has 4 moves on its top bar", then "lets see your
-- build": the builders are usable slots, and only turn blue. Then, his: "remove eviscerate and move expose armor up to
-- the top row. top left tracks its stacks, middle shows its remaining duration on the target", then "its just
-- printing the live readout. this would behave the same as eclipse on the container it displays on": the stack count
-- is the aura's own (Blizzard's mirror in combat, as Eclipse's), only moved to the top left.
-- Slots, his procedure (2026-10-20 [B], every class HUD): the specs in tree order (Assassination, Combat,
-- Subtlety); build 1, match 2 to 1, match 3 to 2 then 1. A spell two specs draw in a row has the same slot number:
--   top      Slice and Dice 1, Rupture 2, Expose Armor 3, Shank 4 (2026-11-10: shared, so ahead of each spec's own)
--   utility  one list in every spec
--   bottom   one list in every spec: the poisons, the shared cooldowns, then the talent cooldowns (each drawn only
--            once learned, so a spec sees its own), Thistle Tea last (it hides when you carry none)
local MODES = {
  assassination = {
    label = "Assassination", color = { 0.45, 0.8, 0.3 },
    slots = {
      { kind = "buff", name = "Slice and Dice", short = "Slice" },
      { kind = "debuff", name = "Rupture" },
      -- 0.1.0, his: "move expose armor up to the top row" (from the utility row), in Eviscerate's slot 3
      { kind = "debuff", name = "Expose Armor", short = "Expose", countTop = true },
      -- 2026-11-10, a player's ask (his: "you are missing the skill Shank for rogues. Its important to track"):
      -- Forever 1.60.1.70888's trainer ability 1329283/1329549 (level 24/44, skill line 38), every spec: an off-hand
      -- strike for energy, 10 s cooldown (SpellCooldowns; Flash of Steel shortens it). Slot 4 in every spec.
      { kind = "cd", name = "Shank", powerTint = true },
      -- Forever 1.60.1.70888 (2026-11-10): Venom is no longer a finisher. The passive talent Venom 1329328 makes Shank
      -- put the buff 1310703 on you for 6 s (SpellDuration). The passive never reaches the spellbook and is an aura
      -- of the same name, as Paladin's Vengeance, so the slot is shown by the talent and reads the buff by its ID.
      { kind = "stacks", name = "Venom", iconSpell = 1310703, max = 1, dur = 6 },
      { kind = "debuff", name = "Garrote" },
      { kind = "usable", name = "Mutilate", powerTint = true, quiet = true },   -- the builder (trainer, level 40)
    },
  },
  combat = {
    label = "Combat", color = { 0.9, 0.3, 0.2 },
    slots = {
      { kind = "buff", name = "Slice and Dice", short = "Slice" },
      { kind = "debuff", name = "Rupture" },
      { kind = "debuff", name = "Expose Armor", short = "Expose", countTop = true },
      { kind = "cd", name = "Shank", powerTint = true },   -- slot 4, as in Assassination
      -- talent 14251: "A strike that becomes active after parrying an opponent's attack" (6 s cooldown)
      { kind = "cd", name = "Riposte", react = true, powerTint = true },
      { kind = "usable", name = "Sinister Strike", short = "Sinister", powerTint = true, quiet = true },   -- the builder
    },
  },
  subtlety = {
    label = "Subtlety", color = { 0.6, 0.45, 0.95 },
    slots = {
      { kind = "buff", name = "Slice and Dice", short = "Slice" },
      { kind = "debuff", name = "Rupture" },
      { kind = "debuff", name = "Expose Armor", short = "Expose", countTop = true },
      { kind = "cd", name = "Shank", powerTint = true },   -- slot 4, as in Assassination
      { kind = "debuff", name = "Hemorrhage", short = "Hemo" },   -- talent 16511: "increased Rupture damage", 15 s
      { kind = "active", name = "Ghostly Strike", short = "Ghostly" },   -- talent 14278: dodge for 7 s, 20 s cooldown
      -- Gold while the game says it can be cast: in Stealth, or for 7 s after Ghostly Strike (1.60.1.70888: 1329326,
      -- "Next Ambush or Garrote does not require Stealth"; it was Cutthroat's before). No cooldown to show.
      { kind = "usable", name = "Ambush", powerTint = true },
      -- 0.1.4 (2026-11-20 [C]), his "yes fix all of the hud addons according to the changes": Forever's launch took
      -- Thousand Cuts out of the tree (Nov 3 notes) and gave Subtlety Death Mark 1316709 (row 7): a finisher, 25
      -- Energy, 20 yards, marks the target for 6 s, storing damage it then deals at once; 10 s cooldown (wago DB2
      -- 1.60.1.70959). Its mark on the target, then the cooldown. In Thousand Cuts' place, so Premeditation keeps its.
      { kind = "debuffcd", name = "Death Mark", short = "Mark", powerTint = true },
      { kind = "cd", name = "Premeditation", short = "Premed" },   -- talent 14183, 2 min
    },
  },
}
do   -- 0.1.0: the shared rows, in a block (the main chunk is near Lua 5.1's 200-local limit)
  local UTIL = {   -- 0.1.0: every spec's utility row; a fresh table per spec (a slot keeps per-slot state)
    { kind = "cd", name = "Kick", powerTint = true },
    { kind = "debuffcd", name = "Gouge", powerTint = true },
    { kind = "debuffcd", name = "Kidney Shot", short = "Kidney", powerTint = true },
    { kind = "debuffcd", name = "Blind" },
    { kind = "cd", name = "Feint", powerTint = true },
    { kind = "active", name = "Sprint" },   -- 0.1.0, his: "oh move sprint to utility also"
  }
  -- 0.1.0, his: "lets have mh/oh be their own special bar", then "put the mh and oh poisons back on the bottom bar",
  -- "on the left side": the poisons lead the bottom row again (the poison bar is gone)
  local LONG = {   -- 0.1.0: every spec's bottom row after the poisons
    { kind = "active", name = "Evasion" },
    { kind = "active", name = "Vanish" },   -- the buff is 11327, not the cast (hud.procIDs)
    { kind = "active", name = "Cold Blood", short = "Cold" },   -- Assassination talent
    { kind = "active", name = "Blade Flurry", short = "Flurry" },   -- Combat talent
    { kind = "active", name = "Adrenaline Rush", short = "Adren" },   -- Combat talent
    { kind = "cd", name = "Preparation", short = "Prep" },   -- Subtlety talent
  }
  local function copyList(l) local t = {} for i, d in ipairs(l) do local c = {} for k, v in pairs(d) do c[k] = v end t[i] = c end return t end
  for _, mode in pairs(MODES) do
    mode.combo = true                 -- Druid HUD's combo row, as its cat form had
    mode.util = copyList(UTIL)
    mode.long = copyList(LONG)
    -- Thistle Tea (item 7676, energy) ends every bottom row, as Warrior HUD's rage potions do; hidden when you carry none
    mode.long[#mode.long + 1] = { kind = "item", ids = { 7676 }, short = "Tea" }
  end
end

-- The buff row, drawn in every spec: the poison on each weapon. warn: say so under the display when it is missing out
-- of combat (Druid HUD's Mark warning). A slot shows once you know a poison and have a weapon in that hand. Its icon is
-- the poison the guide names for that hand (Instant main, Deadly off); any poison counts.
local BUFFROW = {
  { kind = "imbue", name = "Main Hand Poison", short = "MH", hand = "main", warn = true, warnName = "Main hand poison" },
  { kind = "imbue", name = "Off Hand Poison", short = "OH", hand = "off", warn = true, warnName = "Off hand poison" },
}
C.MODES = MODES
C.BUFFROW = BUFFROW

-- Used only when a tooltip gives no duration.
C.FALLBACK_DURATION = {   -- Forever's SpellDuration rows (wago DB2 1.60.1.70450), rank 1; the tooltip wins when read
  ["Garrote"] = 18, ["Expose Armor"] = 30, ["Gouge"] = 4, ["Blind"] = 10, ["Hemorrhage"] = 15, ["Sap"] = 25,
  ["Evasion"] = 15, ["Sprint"] = 15, ["Vanish"] = 10, ["Blade Flurry"] = 15, ["Adrenaline Rush"] = 15,
  ["Ghostly Strike"] = 7, ["Death Mark"] = 6,   -- 0.1.4: 70959
}

C.SELF_ONLY = { ["Slice and Dice"] = true, ["Venom"] = true, ["Cold Blood"] = true, ["Evasion"] = true,
  ["Sprint"] = true, ["Vanish"] = true, ["Blade Flurry"] = true, ["Adrenaline Rush"] = true, ["Ghostly Strike"] = true }

-- Auras that are another spell than the one cast, which the spellbook therefore does not list (Forever's game data,
-- wago DB2 1.60.1.70450, SpellEffect's trigger spell). IDs read in game join them.
C.procIDs = { ["Vanish"] = { 11327, 11329 },   -- 0.1.0: Vanish 1856/1857 put 11327/11329 on you (SpellEffect 64)
  ["Venom"] = { 1310703 } }   -- 2026-11-10 (1.60.1.70888): Shank puts it on you when the talent Venom 1329328 is taken

-- Finishers' lengths by combo point (1-5), when the tooltip can't be read (the core's hud.cpDuration). Venom left
-- 2026-11-10: no longer a finisher (1.60.1.70888).
C.pips = true   -- personal: floating combo points on the target nameplate
C.PIP_BUILDERS = { ["Sinister Strike"] = true, ["Mutilate"] = true, ["Hemorrhage"] = true, ["Ambush"] = true, ["Ghostly Strike"] = true, ["Premeditation"] = true }
C.CP_FALLBACK = { ["Slice and Dice"] = { 9, 12, 15, 18, 21 }, ["Rupture"] = { 8, 10, 12, 14, 16 },
  ["Kidney Shot"] = { 1, 2, 3, 4, 5 } }

C.iconFile = {   -- 0.1.0: SpellMisc 1.60.1.70450, the rogue skill lines 38/39/253 and the talents
  ["Slice and Dice"] = 132306, ["Rupture"] = 132302, ["Venom"] = 135341, ["Garrote"] = 132297, ["Riposte"] = 132336,
  ["Hemorrhage"] = 136168, ["Ghostly Strike"] = 136136, ["Ambush"] = 132282, ["Death Mark"] = 132094,
  ["Premeditation"] = 136183, ["Kick"] = 132219, ["Gouge"] = 132155, ["Kidney Shot"] = 132298, ["Blind"] = 136175,
  ["Expose Armor"] = 132354, ["Feint"] = 132294, ["Evasion"] = 136205, ["Sprint"] = 132307, ["Vanish"] = 132331,
  ["Cold Blood"] = 135988, ["Blade Flurry"] = 132350, ["Adrenaline Rush"] = 136206, ["Preparation"] = 136121,
  ["Mutilate"] = 132304, ["Sinister Strike"] = 136189,
  ["Shank"] = 132323,   -- 2026-11-10: SpellMisc 1.60.1.70888, Shank 1329283
  ["Main Hand Poison"] = 132273, ["Off Hand Poison"] = 132290,   -- Instant Poison's and Deadly Poison's
}

-- Add from other specs: a slot's name in that list when it isn't the spell's (the buff's name, not its talent's)
C.ADD_NAMES = { Tea = "Thistle Tea" }

-- Every game language (2026-11-09): this class's spells by ID, for the core's LOC.
-- @@SPELLIDS-BEGIN (generated by WildCHUD\dev\gen_spell_ids.py from Forever's SpellName, 1.60.1.70888; do not edit by hand)
C.spellIDs = {
  ["Adrenaline Rush"] = 13750, ["Ambush"] = 8676, ["Blade Flurry"] = 13877, ["Blind"] = 2094,
  ["Clearcasting"] = 457342, ["Cold Blood"] = 14177, ["Crippling Poison"] = 3408, ["Deadly Poison"] = 2818,
  ["Deadly Poison II"] = 2819, ["Death Mark"] = 1316709, ["Eureka!"] = 1259812, ["Evasion"] = 5277,
  ["Expose Armor"] = 8647, ["Feint"] = 1966, ["Flametongue Totem"] = 8227, ["Flurry"] = 12319, ["Garrote"] = 703,
  ["Ghostly Strike"] = 14278, ["Gouge"] = 1776, ["Hemorrhage"] = 16511, ["Instant Poison"] = 8679, ["Kick"] = 1766,
  ["Kidney Shot"] = 408, ["Mind-numbing Poison"] = 5760, ["Mutilate"] = 1329, ["Premeditation"] = 14183,
  ["Preparation"] = 14185, ["Retaliation"] = 20230, ["Riposte"] = 14251, ["Rupture"] = 1943, ["Sap"] = 2070,
  ["Shadowmeld"] = 20580, ["Shank"] = 1329283, ["Sinister Strike"] = 1752, ["Slice and Dice"] = 5171,
  ["Sprint"] = 2983, ["Subtlety"] = 17118, ["Thistle Tea"] = 9513, ["Vanish"] = 1856, ["Venom"] = 1310703,
  ["Windfury Totem"] = 8512, ["Wound Poison"] = 13218,
}
-- @@SPELLIDS-END
