-- Warrior, for WildCHUD and Warrior HUD: what each spec shows. (c) 2026 LimJahey1337, all rights reserved.
-- WildCHUD's class file (2026-10-23 [B]), cut out of Warrior HUD (de012f9) by dev\port_class.py. dev\build.py
-- puts it in both: WildCHUD loads it beside the core (Classes\Warrior.lua); Warrior HUD's single file carries it inline.
--
--   Arms         Overpower, Mortal Strike, Bloodrage, Execute, Whirlwind, Rend, Slam, Spearing Strike; utility
--                Charge, Intercept, Hamstring, Victory Rush, Sunder Armor, Pummel (red outside Berserker Stance),
--                Thunder Clap, Shield Bash (hidden until shown; red without a shield or outside Battle and Defensive
--                Stance); Sweeping Strikes, Battle Shout, Recklessness, the rage potion, Shield Wall
--   Fury         Bloodthirst, Berserker Rage, Bloodrage, Execute, Whirlwind, Gore Drinker's and Flurry's charges
--                (when learned), Reckless Swings (when learned), Spearing Strike; utility as Arms' with Piercing Howl in
--                Sunder's place; Sunder Armor, Battle Shout,
--                Recklessness, the rage potion, Shield Wall, Death Wish
--                (Arms' and Fury's Shield Wall: red without a shield or outside Defensive Stance)
--   Protection   Shield Slam, Revenge, Bloodrage, Shield Block, Sunder Armor, Thunder Clap, Demoralizing Shout, Taunt,
--                Victory Rush; utility Charge, Shield Bash, Concussion Blow, Disarm; Last Stand, Battle Shout, Shield
--                Wall, the rage potion
--                (0.3.14: an icon two specs share in a row is in the same slot in both; see above the spec lists)
--
--   Every spec   health and rage bars; a bottom row of Battle Shout,
--                the big cooldowns and your best rage potion. Overpower, Revenge and Victory Rush glow gold while
--                the game says they can be used; a move you lack the rage for turns blue (Blizzard's out-of-power
--                look). Execute has no cooldown and shows no timer: it glows gold while the target is at or under
--                20% and you have the rage, and is dimmed otherwise.

local _, ns = ...
local C = {}
ns.classes = ns.classes or {}
ns.classes.WARRIOR = C
C.standalone = "WarriorHUD"   -- the class's own HUD: WildCHUD steps aside while it is loaded
C.code = "WHUD"   -- share codes: Warrior HUD's own prefix in both, so a layout moves either way
C.SPECS = { "arms", "fury", "protection" }   -- talent-tree order (his procedure for every class HUD)
C.SPEC_ALIAS = { prot = "protection" }
C.LETTERS = { arms = "a", fury = "f", protection = "p" }   -- each spec's letter in a share code: never change one
C.LEVELING = "arms"   -- the display before the first talent point
C.LABEL_SAMPLE = "Retaliation"   -- a long name of the class's, for the name under the icons
C.UTIL_SAY = "Charge, interrupts"   -- what "utility on" names
C.COLOR = "c79c6e"   -- the chat line's name colour (the class colour)
C.POWER = "Rage"   -- the class's power (edit mode's preview and its box)
C.STACKS_SEEN_OLD = "Gore Drinker"   -- an old one-flag "seen" memory meant this charge slot

-- 0.3.0 (2026-10-20 [C]): three rows, his: "i think we need to split it into 3 rows. because if players want these
-- toggled on then it looks scuffed". slots: the top row, the spec's rotation; util: the utility row, situational
-- moves (off by default, E.PIECE_OFF); long: after the buffs on the bottom row, the big cooldowns. What each
-- rotation uses is from Forever's own sources, gathered 2026-10-20: the talent tree (wago DB2 1.60.1.70450, which
-- abilities each tree's talents improve) and the Forever guides (mmonster's rotation trainer, built on Forever's
-- costs and cooldowns; wowtbc.gg's Forever pages; Zockify's Forever leveling guide). Heroic Strike and Cleave are in
-- every rotation but have no cooldown to show. Every slot is drawn only once its spell is learned.
-- Shared moves keep the same order in every spec (his rule, 2.1.27: "Shared icons share the same screen location
-- if possible"). Which move needs which stance is Classic's, unconfirmed on Forever.
-- 0.3.1, his question: "are those actually in the game". Seven were not, and are gone: Raging Blow, Shockwave,
-- Meathook, Rallying Cry, Enraged Regeneration, Commanding Shout and Valor of Azeroth, Season of Discovery runes left
-- in the shared game data. Forever's SkillLineAbility (wago 1.60.1.70450) marks them AcquireMethod 3, where every
-- trainer spell is 0, Victory Rush (a rune Forever made a level-20 spell) included; Blizzard's Forever warrior deep
-- dive and the beta-data trainer list (wowforevertools.com) have none of them.
-- 0.3.2 (2026-10-20 [C]), the strict cut, his go: "sure go for it. cut specs down and remove the dead spells". A
-- spec keeps a move only when a Forever guide uses it for that spec (mmonster's rotation trainer, wowtbc.gg's
-- Forever pages, Zockify's Forever leveling guide) or it is one of that spec's own talents; the rest are gone, not
-- hidden. Fury has no Charge: neither Fury source uses it. Dropped though real (trainer spells): Retaliation,
-- Intimidating Shout, Mocking Blow, Challenging Shout.
-- 0.3.14, his rule (2026-10-20 [C]): "they need to be the same slots. the icons dont move between specs. charge is
-- where it is for arms fury or prot. normalize positions. were reordering icons not the bars or the whole hud". An
-- icon two specs have in the same row has the same slot number in both:
--   top      Bloodrage 3, Execute 4, Whirlwind 5, Spearing Strike 8 (0.3.16: last in Arms and Fury)
--   utility  Charge 1, Intercept 2, Hamstring 3, Victory Rush 4, Pummel 6, Thunder Clap 7, Shield Bash 8
--            (0.3.15: Arms' and Fury's utility rows are one list)
--   bottom   Battle Shout 2, Recklessness 3, the rage potion 4, Shield Wall 5
-- Where his Arms and Fury orders disagreed, his later Fury order won; Fury's Death Wish moved last in its bottom row, as
-- Arms has no icon for its old slot 3. Not lined up yet: Protection's Shield Bash (2nd; hidden in Arms and Fury, so
-- last there) and Shield Wall (its bottom row has four icons; Wall's slot is the fifth).
local MODES = {
  arms = {
    -- 0.3.5, his order (2026-10-20 [C]): "Top: overpower, mortal, bloodrage, rend, whirlwind, execute, slam. Mid:
    -- Sunder Charge Victory "Hamstri..." Spear Thunder. Bottom: Sweep Shout reck Rage potion"
    label = "Arms", color = { 0.95, 0.6, 0.25 },
    slots = {
      { kind = "cd", name = "Overpower", react = true, powerTint = true },
      { kind = "cd", name = "Mortal Strike", short = "Mortal", powerTint = true },
      { kind = "active", name = "Bloodrage" },
      { kind = "usable", name = "Execute", under = 0.2, powerTint = true },   -- 0.3.6: no cooldown to show
      { kind = "cd", name = "Whirlwind", powerTint = true },
      { kind = "debuff", name = "Rend" },   -- 0.3.14: after Whirlwind, Execute and Whirlwind in Fury's slots
      { kind = "cd", name = "Slam", powerTint = true },   -- Forever: 18 s cooldown
      -- 0.3.16, his: "we can move spear to the end of row 1 for both arms and fury. its ambiguously a dps or utility
      -- spell depending on the application." (0.3.3 had it in the utility row: "Spear is a pvp ability for
      -- dismounting people"). A talent: shown once learned.
      { kind = "cd", name = "Spearing Strike", short = "Spear", powerTint = true },
    },
    util = {
      -- 0.3.15, his: "looks like fury is missing some icons arms uses like charge. We want this kind of consistency".
      -- Arms' and Fury's utility rows are one list, the same icons with the same rules; only slot 5 differs (Sunder
      -- here; Fury's Sunder is in its bottom row, and Piercing Howl takes its slot). A talent in it (Piercing Howl)
      -- shows only once learned.
      { kind = "cd", name = "Charge" },
      { kind = "cd", name = "Intercept", powerTint = true },
      { kind = "debuff", name = "Hamstring", short = "Ham" },   -- the whole name read "Hamstri..." in the small row
      { kind = "cd", name = "Victory Rush", short = "Victory", react = true },
      { kind = "debuff", name = "Sunder Armor", short = "Sunder" },
      -- 0.3.7, his: "add pummel tracking for arms but make it red unless theyre in berserker stance"
      { kind = "cd", name = "Pummel", powerTint = true, stance = 19 },
      -- his: "Thunderclap isnt needed for arms. thats mainly a prot move. hidden in arms"
      { kind = "debuffcd", name = "Thunder Clap", short = "Thunder" },
      -- 0.3.8, his: "add shield bash as well but leave it hidden and its red unless you have a shield on and are in
      -- battle/defensive stance"
      { kind = "cd", name = "Shield Bash", short = "Bash", powerTint = true, stance = { 17, 18 }, shield = true, off = true },
    },
    long = {
      { kind = "active", name = "Sweeping Strikes", short = "Sweep", lead = true },   -- lead: before the buffs
      { kind = "active", name = "Recklessness", short = "Reck" },
      { rage = true },   -- 0.3.14: the rage potion before Shield Wall, as in Fury
      -- 0.3.9, his: "add shield wall to both fury and arms cooldowns also" (red outside Defensive or without a shield)
      { kind = "active", name = "Shield Wall", short = "Wall", stance = 18, shield = true },
    },
  },
  fury = {
    -- 0.3.13, his order (2026-10-20 [C]): "fury looks good. final order for icons. top: bloodthirst berserk bloodrage
    -- execute whirlwind gore flurry. Middle: intercept, ham, vitctory, howl, pummel. Bottom: sunder shout wish reck
    -- rage wall"
    label = "Fury", color = { 0.9, 0.2, 0.15 },
    slots = {
      { kind = "cd", name = "Bloodthirst", powerTint = true },
      { kind = "active", name = "Berserker Rage", short = "Berserker" },
      { kind = "active", name = "Bloodrage" },
      { kind = "usable", name = "Execute", under = 0.2, powerTint = true },   -- 0.3.6: no cooldown to show
      { kind = "cd", name = "Whirlwind", powerTint = true },
      -- 0.3.10, his: "we should add a tracker for gore drinker stacks. its a deep fury talent". Forever's data (wago
      -- DB2 1.60.1.70450): the talent puts the buff 1323969 on you, 3 charges for 8 s, each melee hit spending one for
      -- a heal. Shown once the talents read say it's learned (or the buff has been seen); the count is the buff's own.
      -- Melee hits aren't casts, so nothing counts it from casts: in combat the mirror draws Blizzard's count.
      { kind = "stacks", name = "Gore Drinker", short = "Gore", iconSpell = 1323969, max = 3, dur = 8 },
      -- 0.3.11, his: "gore drinker should be on the top row since its a core ability" (it was in the bottom row)
      -- 0.3.12, his: "we want to add a flurry tracker as well. another deep fury talent that gives charges when you
      -- crit". Forever's data (wago DB2 1.60.1.70450): the talent 12319 (5 ranks) puts the buff 12966 on you after a
      -- melee crit, 3 charges for 15 s, each swing spending one. Shown as Gore Drinker is, beside it.
      { kind = "stacks", name = "Flurry", iconSpell = 12966, max = 3, dur = 15 },
      -- 0.3.23 (2026-11-20 [C]), his "yes fix all of the hud addons according to the changes": Forever's launch talent
      -- Reckless Swings 1329555 (Fury row 4, Nov 3 notes): 25% of base health, your next 4 melee attacks give extra
      -- Rage for 8 s, 15 s cooldown (wago DB2 1.60.1.70959). Lit with its 8 s while up, then its cooldown. A rotation
      -- move, so before Spear, which stays last in both top rows (his 0.3.16); in Fury that puts Spear one place right
      -- of Arms' Spear when every icon shows.
      { kind = "active", name = "Reckless Swings", short = "Reckless" },
      -- 0.3.16, his: "we can move spear to the end of row 1 for both arms and fury. its ambiguously a dps or utility
      -- spell depending on the application." (0.3.3 had it in the utility row: "Spear is a pvp ability for
      -- dismounting people"). A talent: shown once learned.
      { kind = "cd", name = "Spearing Strike", short = "Spear", powerTint = true },
    },
    util = {   -- 0.3.15: Arms' list (see there); slot 5 is Piercing Howl
      { kind = "cd", name = "Charge" },
      { kind = "cd", name = "Intercept", powerTint = true },
      { kind = "debuff", name = "Hamstring", short = "Ham" },
      { kind = "cd", name = "Victory Rush", short = "Victory", react = true },
      { kind = "debuff", name = "Piercing Howl", short = "Howl" },
      -- 0.3.7, his: "add pummel tracking for arms but make it red unless theyre in berserker stance"
      { kind = "cd", name = "Pummel", powerTint = true, stance = 19 },
      -- his: "Thunderclap isnt needed for arms. thats mainly a prot move. hidden in arms"
      { kind = "debuffcd", name = "Thunder Clap", short = "Thunder" },
      -- 0.3.8, his: "add shield bash as well but leave it hidden and its red unless you have a shield on and are in
      -- battle/defensive stance"
      { kind = "cd", name = "Shield Bash", short = "Bash", powerTint = true, stance = { 17, 18 }, shield = true, off = true },
    },
    long = {
      { kind = "debuff", name = "Sunder Armor", short = "Sunder", lead = true },   -- lead: before the shout
      { kind = "active", name = "Recklessness", short = "Reck" },
      { rage = true },   -- the rage potion goes here, before Shield Wall (his order), not last
      -- 0.3.9, his: "add shield wall to both fury and arms cooldowns also" (red outside Defensive or without a shield)
      { kind = "active", name = "Shield Wall", short = "Wall", stance = 18, shield = true },
      { kind = "active", name = "Death Wish", short = "Wish" },   -- 0.3.14: last, the slot Arms has no icon for
    },
  },
  protection = {
    label = "Protection", color = { 0.45, 0.65, 1 },
    slots = {
      { kind = "cd", name = "Shield Slam", short = "Slam", powerTint = true },
      { kind = "cd", name = "Revenge", react = true, powerTint = true },
      { kind = "active", name = "Bloodrage" },   -- 0.3.14: third, as in Arms and Fury
      { kind = "active", name = "Shield Block", short = "Block" },
      { kind = "debuff", name = "Sunder Armor", short = "Sunder" },
      { kind = "debuffcd", name = "Thunder Clap", short = "Thunder" },
      { kind = "debuff", name = "Demoralizing Shout", short = "Demo" },
      { kind = "debuffcd", name = "Taunt" },
      { kind = "cd", name = "Victory Rush", short = "Victory", react = true },
    },
    util = {
      { kind = "cd", name = "Charge" },
      { kind = "cd", name = "Shield Bash", short = "Bash", powerTint = true },
      { kind = "debuffcd", name = "Concussion Blow", short = "Concuss" },
      { kind = "debuffcd", name = "Disarm" },
    },
    long = {
      { kind = "active", name = "Last Stand", short = "Stand", lead = true },   -- 0.3.14: Battle Shout second, as elsewhere
      { kind = "active", name = "Shield Wall", short = "Wall" },
    },
  },
}
-- The rage potions (Classic item IDs, all in Forever's data: Mighty, Great, plain; the count is all of them, the icon
-- your best) end every bottom row, as Druid HUD's bear rows end. 0.3.5: no shared tail any more; each spec lists its
-- own Victory Rush and Bloodrage where it wants them (every slot table its own: a slot keeps per-slot state).
-- 0.3.13: a spec may place it with { rage = true } (Fury: before Shield Wall, his order).
for _, mode in pairs(MODES) do
  local at = #mode.long + 1
  for i, d in ipairs(mode.long) do if d.rage then at = i end end
  mode.long[at] = { kind = "item", ids = { 13442, 5633, 5631 }, short = "Rage" }
end

-- The buff row, drawn in every spec. warn: say so under the display when it is missing out of combat (Druid HUD's
-- Mark and Thorns warning). Battle Shout warns whatever your rage (his rule, 2026-10-20 [C]: "I dont think tracking
-- rage should matter for alerting players that battle shout is not up"). Forever's tables (build 1.60.1.70450) list
-- it at 10 rage; a shout from any warrior in the group counts, as the read is every helpful aura on you.
-- 0.3.1: Battle Shout alone. Commanding Shout and Valor of Azeroth left with the other Season of Discovery spells
-- (see the spec lists above).
local BUFFROW = {
  { kind = "buff", name = "Battle Shout", short = "Shout", warn = true, selfBuff = true },
}
C.MODES = MODES
C.BUFFROW = BUFFROW

-- Used only when a tooltip gives no duration.
C.FALLBACK_DURATION = {   -- Forever's SpellDuration rows (wago DB2 1.60.1.70425), rank 1; the tooltip wins when read
  ["Rend"] = 9, ["Sunder Armor"] = 30, ["Thunder Clap"] = 10, ["Hamstring"] = 15, ["Demoralizing Shout"] = 45,
  ["Taunt"] = 3, ["Challenging Shout"] = 6, ["Intimidating Shout"] = 8, ["Concussion Blow"] = 5, ["Disarm"] = 10,
  ["Battle Shout"] = 180,
  ["Bloodrage"] = 10, ["Berserker Rage"] = 10, ["Sweeping Strikes"] = 20, ["Death Wish"] = 30, ["Recklessness"] = 15,
  ["Retaliation"] = 15, ["Shield Wall"] = 12, ["Shield Block"] = 7, ["Last Stand"] = 20,
  ["Piercing Howl"] = 6, ["Mocking Blow"] = 6,   -- 0.2.0: 70425, as above
  ["Reckless Swings"] = 8,   -- 0.3.23: 70959
}

C.SELF_ONLY = { ["Bloodrage"] = true, ["Berserker Rage"] = true, ["Sweeping Strikes"] = true, ["Death Wish"] = true,
  ["Recklessness"] = true, ["Retaliation"] = true, ["Shield Wall"] = true, ["Shield Block"] = true, ["Last Stand"] = true,
  ["Battle Shout"] = true, ["Reckless Swings"] = true }

-- Auras that are another spell than the one cast, which the spellbook therefore does not list (Forever's game data,
-- wago DB2 wow_cn_beta 1.60.1.70425, SpellEffect's trigger spell): Bloodrage 2687 puts 29131 on you, Last Stand
-- 12975 puts 12976 on you, Intimidating Shout 5246 fears its target with 20511. IDs read in game join them.
C.procIDs = { ["Bloodrage"] = { 29131 }, ["Last Stand"] = { 12976 }, ["Intimidating Shout"] = { 20511 },
  ["Gore Drinker"] = { 1323969 },   -- 0.3.10: the talent is 1323967, its buff 1323969 (build 1.60.1.70450)
  ["Flurry"] = { 12966 } }          -- 0.3.12: the talent is 12319, the warrior's buff 12966

C.iconFile = {
  ["Battle Shout"] = 132333, ["Berserker Rage"] = 136009, ["Bloodrage"] = 132277, ["Bloodthirst"] = 136012,
  ["Challenging Shout"] = 132091, ["Charge"] = 132337, ["Concussion Blow"] = 132325,
  ["Death Wish"] = 136146, ["Demoralizing Shout"] = 132366, ["Disarm"] = 132343,
  ["Execute"] = 135358, ["Hamstring"] = 132316, ["Intercept"] = 132307, ["Intimidating Shout"] = 132154,
  ["Last Stand"] = 135871, ["Mortal Strike"] = 132355, ["Overpower"] = 132223,
  ["Pummel"] = 132938, ["Recklessness"] = 132109,
  ["Rend"] = 132155, ["Retaliation"] = 132336, ["Revenge"] = 132353, ["Shield Bash"] = 132357,
  ["Shield Block"] = 132110, ["Shield Slam"] = 134951, ["Shield Wall"] = 132362,
  ["Spearing Strike"] = 135124, ["Sunder Armor"] = 132363, ["Sweeping Strikes"] = 132306, ["Taunt"] = 136080,
  ["Thunder Clap"] = 136105, ["Victory Rush"] = 132342, ["Whirlwind"] = 132369,
  ["Mocking Blow"] = 132350, ["Piercing Howl"] = 136147, ["Slam"] = 132340,   -- 0.2.0, SpellMisc 70425
  ["Reckless Swings"] = 132334,   -- 0.3.23, SpellMisc 70959
}

-- Add from other specs: a slot's name in that list when it isn't the spell's (the buff's name, not its talent's)
C.ADD_NAMES = { Rage = "Rage Potion" }

-- Every game language (2026-11-09): this class's spells by ID, for the core's LOC.
-- @@SPELLIDS-BEGIN (generated by WildCHUD\dev\gen_spell_ids.py from Forever's SpellName, 1.60.1.70888; do not edit by hand)
C.spellIDs = {
  ["Bash"] = 5211, ["Battle Shout"] = 5242, ["Battle Stance"] = 2457, ["Berserker Rage"] = 18499,
  ["Berserker Stance"] = 2458, ["Block"] = 107, ["Bloodrage"] = 2687, ["Bloodthirst"] = 23881,
  ["Challenging Shout"] = 1161, ["Charge"] = 100, ["Concussion Blow"] = 12809, ["Death Wish"] = 12328,
  ["Defensive Stance"] = 71, ["Demoralizing Shout"] = 1160, ["Disarm"] = 676, ["Eureka!"] = 1259813,
  ["Execute"] = 5308, ["Flurry"] = 12319, ["Gore Drinker"] = 1323967, ["Hamstring"] = 1715, ["Intercept"] = 20252,
  ["Intimidating Shout"] = 5246, ["Last Stand"] = 12975, ["Mocking Blow"] = 694, ["Mortal Strike"] = 12294,
  ["Overpower"] = 7384, ["Piercing Howl"] = 12323, ["Pummel"] = 6552, ["Rage Potion"] = 6617,
  ["Reckless Swings"] = 1329554, ["Recklessness"] = 1719, ["Rend"] = 772, ["Retaliation"] = 20230,
  ["Revenge"] = 6572, ["Shield Bash"] = 72, ["Shield Block"] = 2565, ["Shield Slam"] = 23922, ["Shield Wall"] = 871,
  ["Slam"] = 1464, ["Spearing Strike"] = 1310222, ["Sunder Armor"] = 7386, ["Sweeping Strikes"] = 12292,
  ["Taunt"] = 355, ["Thunder Clap"] = 6343, ["Victory Rush"] = 402927, ["Whirlwind"] = 1680,
}
-- @@SPELLIDS-END
