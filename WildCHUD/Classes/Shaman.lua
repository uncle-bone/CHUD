-- Shaman, for WildCHUD and Shaman HUD: what each spec shows. (c) 2026 LimJahey1337, all rights reserved.
-- WildCHUD's class file (2026-10-23 [B]), cut out of Shaman HUD (693a44f) by dev\port_class.py. dev\build.py
-- puts it in both: WildCHUD loads it beside the core (Classes\Shaman.lua); Shaman HUD's single file carries it inline.
--
--   Elemental     Earth Shock, Flame Shock, Chain Lightning, Lightning Mastery; Clearcasting (Elemental
--                 Focus) as Druid HUD draws it: brackets beside your character, or an icon in the Plain theme
--   Enhancement   Earth Shock, Flame Shock, Stormstrike, Maelstrom Weapon's and Flurry's charges (when learned), Fire
--                 Nova, Rage of the Farseer, Improved Stormstrike's mana proc (when learned); your weapon imbue
--                 (warned when missing)
--   Restoration   Earth Shock, Riptide (on your friendly target, or you), Nature's Swiftness, Mana Tide Totem; Water
--                 Shield is its shield
--
--   Every spec    health and mana bars (the five-second rule and the regen tick on mana); a utility row (off until you
--                 show it) of Frost Shock, Grounding, Earthbind and Stoneclaw Totems and Totemic Call; a bottom
--                 row of your shield (Lightning Shield, or Water Shield; warned when missing out of combat), your four
--                 totems (Earth, Fire, Water, Air: the totem that is down and its time left, read from the game, in
--                 combat too) and your best mana potion. 0.1.4: a spec's long cooldowns are in its top row. 0.1.1: a
--                 spell two specs show sits in the same row and the same slot in both. A move you lack the mana for
--                 turns blue (Blizzard's out-of-power look). 0.1.2: edit mode's "Add from other specs" puts another
--                 spec's icon in this one.

local _, ns = ...
local C = {}
ns.classes = ns.classes or {}
ns.classes.SHAMAN = C
C.standalone = "ShamanHUD"   -- the class's own HUD: WildCHUD steps aside while it is loaded
C.code = "SHUD"   -- share codes: Shaman HUD's own prefix in both, so a layout moves either way
C.SPECS = { "elemental", "enhancement", "restoration" }   -- talent-tree order (his procedure for every class HUD)
C.SPEC_ALIAS = { ele = "elemental", enh = "enhancement", enhance = "enhancement", resto = "restoration" }
C.LETTERS = { elemental = "e", enhancement = "n", restoration = "r" }   -- each spec's letter in a share code: never change one
C.LEVELING = "elemental"   -- the display before the first talent point
C.LABEL_SAMPLE = "Projection"   -- a long name of the class's, for the name under the icons (kept at launch's rename to
-- Totemic Call: it only sets the label width, and changing it would move every shaman label)
C.UTIL_LINE = "Frost Shock, the utility totems and Totemic Call"   -- what "utility on" says, whole
C.COLOR = "0070de"   -- the chat line's name colour (the class colour)
C.imbue = true   -- the core's optional imbue piece
C.totems = true   -- the core's optional totems piece
C.clearcasting = true   -- the core's optional clearcasting piece
C.NO_FORM_EVENT = true   -- the shapeshift event goes unheard (Shaman HUD: rows never follow Ghost Wolf)

-- 0.1.0 (2026-10-20 [B]): three rows as Warrior HUD's: slots, the top row, the spec's rotation; util, the utility row,
-- situational moves (off by default, E.PIECE_OFF); long, after the totems on the bottom row, the big cooldowns.
-- Every spell was checked against Forever's own data (wago DB2 wow_cn_beta 1.60.1.70450): its trainer list as his
-- client read it (NotLearnedYet\dev\trainer_seed_shaman.json, 2026-10-09) or its shaman talent tree (TraitTree 1082).
-- Not the Season of Discovery filter Warrior HUD used: Forever made several shaman runes talents (Water Shield,
-- Lava Burst, Riptide, Maelstrom Weapon), while Earth Shield, Lava Lash and Healing Rain are neither trained nor in
-- the tree, so not in Forever. The rotations are wowtbc.gg's Forever guides (level 30, beta). Lightning Bolt, Chain
-- Heal and the Healing Waves are in every rotation but have no cooldown to show. Every slot is drawn only once its
-- spell is learned. Shared moves keep the same order in every spec (his rule, 2.1.27: "Shared icons share the same
-- screen location if possible"). Cooldowns (70450): the shocks share 6 s, Chain Lightning 6 s, Lava Burst 10 s,
-- Riptide 6 s, Stormstrike 8 s, Fire Nova 10 s; Elemental Mastery, Nature's Swiftness and Rage of the Farseer 3 min,
-- Mana Tide 5 min.
-- Elemental Mastery: Blizzard's Forever deep dive lists it under removed talents, but build 70450 still has it in the
-- tree with Forever's own text (Lava Burst in it), and the Forever Elemental guide uses it. It shows only once learned.
-- Patch sweep (2026-11-20 [C]): Forever's launch notes (Nov 3) renamed two spells, same IDs, and the HUD finds spells
-- by name, so on an English client both slots never showed: Elemental Mastery 16166 is Lightning Mastery (Lightning Bolt
-- faster, no Chain Lightning cooldown, 15 s, 3 min) and Totemic Projection 437009 is Totemic Call (your totems come to
-- you, 30 s cooldown, was 60). The same notes took Lava Burst out of the tree (wago DB2 1.60.1.70790 and 70959), and
-- Call of Thunder (a passive) took its place. Its slot is gone (his "yes fix all of the hud addons according to the
-- changes"), so Chain Lightning and Lightning Mastery move one place left in Elemental's top row; no other spec had it.
-- 0.1.1 (2026-10-20 [B]), his: "please try to normalize the positions of icons. make them the same slot across specs
-- like lay on hands will always be a long cooldown. it should never move between specs. shared spells across specs
-- dont move if possible." The rule Warrior HUD 0.3.14 and Paladin HUD 0.1.1 keep: a spell is in one row in every
-- spec, and a spell two specs show sits at the same slot number (counted as drawn, left to right) in both. His order
-- for building it, the same day: the specs in talent-tree order, "build 1, match 2 to 1 where applicable, match 3 to
-- 2, or 1 ... beyond that its arbitrary". So Elemental is laid out first, the spells the others share ahead of its
-- own so they keep their slots; Enhancement takes Elemental's slots for what they share, Restoration Enhancement's
-- (then Elemental's); each spec's own fill in after; slots that can hide go last.
--   top     Earth Shock (every spec's interrupt, and in Enhancement's rotation), Flame Shock (Elemental,
--           Enhancement), then the spec's own, its long cooldowns among them (0.1.4)
--   utility one list in every spec
--   bottom  one list in every spec: the shield, the four totems, the mana potions; then Enhancement's weapon imbue
-- 0.1.0 had Earth Shock in Elemental's and Restoration's utility rows, the imbue before the totems (moving all four
-- one slot in Enhancement) and Nature's Swiftness in Restoration's top row.
-- 0.1.4 (2026-10-21 [B]), his, on 0.1.3 in edit mode: "so the shaman icons are kind of odd. like resto has only 2 icons
-- total? but all specs bottom rows are huge because of the totem trackers". His screenshot: Restoration's top row two
-- icons, its bottom row eleven. Seven of the eleven were 0.1.1's one shared list: every spec drew all four specs'
-- long cooldowns (edit mode and showall show the unlearned too) and a greyed imbue. Now each long cooldown is its own
-- spec's, in that spec's top row, as each Forever guide puts it in the rotation (Elemental Mastery and Rage of the
-- Farseer "with any on-use effects"; Nature's Swiftness with Healing Wave or Chain Heal; Mana Tide when the group gains
-- most), and as Druid HUD put Nature's Swiftness in Restoration's top row (his: "its pivotal to resto"). The imbue is
-- Enhancement's alone. A spell in no list of a spec's (another tree's talent) comes by Add from other specs. Each spell
-- is still in one row in every spec, and no shared spell moves. Rows (all shown):
--   Elemental    E. Shock, Flame, Lava, Chain, Mastery (Clearcasting in Plain) | Shield, the totems, Mana
--   Enhancement  E. Shock, Flame, Storm, Maelstrom, Flurry, Nova, Farseer, SS Mana | Shield, the totems, Mana, Imbue
--   Restoration  E. Shock, Riptide, Swiftness, Mana Tide | Shield, the totems, Mana
local function utilRow()   -- the utility row's situational moves, the same in every spec
  return {   -- a fresh table each call: a slot keeps per-slot state
    { kind = "debuff", name = "Frost Shock", short = "Frost" },
    { kind = "cd", name = "Grounding Totem", short = "Grounding" },
    { kind = "cd", name = "Earthbind Totem", short = "Earthbind" },
    { kind = "cd", name = "Stoneclaw Totem", short = "Stoneclaw" },
    { kind = "cd", name = "Totemic Call", short = "Call" },   -- patch sweep: was Totemic Projection
  }
end
local function longRow(spec)   -- the bottom row's own slots (the totems go between, BUFFROW)
  local res = spec == "restoration"
  local row = {
    -- one shield at a time; Restoration's is Water Shield, the others' Lightning Shield (each counts the other)
    { kind = "buff", name = res and "Water Shield" or "Lightning Shield", alt = { res and "Lightning Shield" or "Water Shield" },
      short = "Shield", warn = true, selfBuff = true, lead = true, addKey = "Shield" },
    -- (the totems, BUFFROW)
    -- the mana potions (Druid HUD's list: Major, Superior, Greater, plain, Lesser, Minor; the count is all of them, the
    -- icon your best)
    { kind = "item", ids = { 13444, 13443, 6149, 3827, 3385, 2455 }, short = "Mana" },
  }
  if spec == "enhancement" then
    -- Enhancement's guide starts with Windfury Weapon: any imbue counts (60 minutes on Forever, the deep dive). The
    -- others' guides name none (0.1.4: none in their lists; Add from other specs has it); last, after the shared slots
    row[#row + 1] = { kind = "imbue", name = "Windfury Weapon", alt = { "Flametongue Weapon", "Frostbrand Weapon", "Rockbiter Weapon" },
      short = "Imbue", warn = true, warnName = "Weapon imbue" }
  end
  return row
end
local MODES = {
  elemental = {
    -- wowtbc.gg (Forever, level 30): totems; Elemental Mastery with any on-use effects; keep Flame Shock; Lava Burst
    -- if the target has Flame Shock; Chain Lightning; Lightning Bolt; Flame Shock while moving.
    label = "Elemental", color = { 0.3, 0.6, 1 },
    slots = {
      { kind = "cd", name = "Earth Shock", short = "E. Shock", powerTint = true },   -- the interrupt
      { kind = "debuffcd", name = "Flame Shock", short = "Flame" },
      { kind = "cd", name = "Chain Lightning", short = "Chain", powerTint = true },
      { kind = "active", name = "Lightning Mastery", short = "Mastery" },   -- 0.1.4: talent, 3 min, 15 s (was Elemental Mastery)
      -- 0.1.3: Elemental Focus's Clearcasting, as Druid HUD's (hud.cc): this icon in the Plain theme only, the
      -- brackets in the others; last, so showing or hiding it moves nothing
      { kind = "buff", name = "Clearcasting", fitOwn = true, ccIcon = true, icon = "Interface\\Icons\\Spell_Shadow_ManaBurn" },
    },
    util = utilRow(),
    long = longRow("elemental"),
  },
  enhancement = {
    -- wowtbc.gg (Forever, level 30): Windfury Weapon; totems; Rage of the Farseer with any on-use effects; Lightning
    -- Bolt at 5 Maelstrom Weapon; Stormstrike; Flame Shock or Earth Shock (Earth Shock if Flame Shock is on); Fire
    -- Nova.
    label = "Enhancement", color = { 1, 0.7, 0.25 },
    slots = {
      { kind = "cd", name = "Earth Shock", short = "E. Shock", powerTint = true },
      { kind = "debuffcd", name = "Flame Shock", short = "Flame" },
      { kind = "cd", name = "Stormstrike", short = "Storm", powerTint = true },
      -- Forever's data: the talent 408498 (5 ranks) puts the buff 408505 on you from melee hits, up to 5 stacks for
      -- 30 s; at 5 Lightning Bolt is instant. The talent 16256 puts the shaman's Flurry buff 16257 on you after a
      -- melee crit, 3 charges for 15 s (Warrior HUD's is 12966). Shown once the talents read says learned (or the
      -- buff has been seen); the count is the buff's own, and Blizzard's mirror draws it in combat.
      { kind = "stacks", name = "Maelstrom Weapon", short = "Maelstrom", iconSpell = 408505, max = 5, dur = 30 },
      { kind = "stacks", name = "Flurry", iconSpell = 16257, max = 3, dur = 15 },
      { kind = "cd", name = "Fire Nova", short = "Nova", powerTint = true },   -- Forever: needs a Fire totem down
      { kind = "active", name = "Rage of the Farseer", short = "Farseer" },   -- 0.1.4: talent, 3 min, 25 s
      -- 0.1.3, his: "you can add a tracker for stormstrikes mana proc". Forever's talent Improved Stormstrike (1223031)
      -- gives a chance on Stormstrike of its buff 1238931 (same name): mana regeneration while casting, 15 s, no
      -- charges, so no count (max 1). Shown once learned or seen, as the charge slots; last, so it moves nothing.
      { kind = "stacks", name = "Improved Stormstrike", short = "SS Mana", iconSpell = 1238931, max = 1, dur = 15 },
    },
    util = utilRow(),
    long = longRow("enhancement"),
  },
  restoration = {
    -- wowtbc.gg (Forever, level 30): totems; keep Water Shield; Ancestral Healing on the tank; Mana Tide when the
    -- group gains most; Nature's Swiftness with Healing Wave or Chain Heal; Riptide on the tank; Chain Heal; Healing
    -- Wave or Lesser Healing Wave.
    label = "Restoration", color = { 0.25, 0.85, 0.55 },
    slots = {
      { kind = "cd", name = "Earth Shock", short = "E. Shock", powerTint = true },   -- the interrupt
      { kind = "active", name = "Riptide", onTarget = true },   -- its heal on a friendly target (or you), then 12 s (since launch)
      { kind = "active", name = "Nature's Swiftness", short = "Swiftness" },   -- 0.1.4: talent, 3 min
      { kind = "cd", name = "Mana Tide Totem", short = "Mana Tide" },          -- 0.1.4: talent, 5 min
    },
    util = utilRow(),
    long = longRow("restoration"),
  },
}

-- The buff row, drawn in every spec: your four totem slots, in the shaman's order (Forever's SHAMAN_TOTEM_PRIORITIES:
-- Earth, Fire, Water, Air; GetTotemInfo's slots are Fire 1, Earth 2, Water 3, Air 4). Each shows when you know a
-- totem of its element. totems: the element's trainer totems (Forever's SpellTotems, build 1.60.1.70450: Earth 2,
-- Air 3, Fire 4, Water 5), the first known one the slot's picture when nothing is down.
local BUFFROW = {
  { kind = "totem", name = "Earth Totem", short = "Earth", slot = 2,
    totems = { "Strength of Earth Totem", "Stoneskin Totem", "Earthbind Totem", "Stoneclaw Totem", "Tremor Totem" } },
  { kind = "totem", name = "Fire Totem", short = "Fire", slot = 1,
    totems = { "Searing Totem", "Magma Totem", "Flametongue Totem", "Frost Resistance Totem" } },
  { kind = "totem", name = "Water Totem", short = "Water", slot = 3,
    totems = { "Mana Spring Totem", "Healing Stream Totem", "Mana Tide Totem", "Poison Cleansing Totem",
      "Disease Cleansing Totem", "Fire Resistance Totem" } },
  { kind = "totem", name = "Air Totem", short = "Air", slot = 4,
    totems = { "Windfury Totem", "Grace of Air Totem", "Grounding Totem", "Nature Resistance Totem", "Sentry Totem",
      "Windwall Totem" } },
}
local TOTEM_SLOT = {}   -- a totem's name -> its slot, for the slot's picture from your last cast
for _, def in ipairs(BUFFROW) do for _, n in ipairs(def.totems) do TOTEM_SLOT[n] = def.slot end end
C.TOTEM_SLOT = TOTEM_SLOT
C.MODES = MODES
C.BUFFROW = BUFFROW

-- Clearcasting (the core's hud.cc): the spells its buff makes free, read for their cost while the aura is
-- hidden in combat, and the talent that gives it
C.CC_PROBES = { "Lightning Bolt", "Chain Lightning", "Earth Shock", "Flame Shock", "Frost Shock", "Fire Nova" }
C.CC_TALENT = "Elemental Focus"

-- Used only when a tooltip gives no duration.
C.FALLBACK_DURATION = {   -- Forever's SpellDuration rows (wago DB2 1.60.1.70450), rank 1; the tooltip wins when read
  ["Flame Shock"] = 12, ["Frost Shock"] = 8, ["Stormstrike"] = 12, ["Riptide"] = 15,
  ["Lightning Shield"] = 600, ["Water Shield"] = 600, ["Lightning Mastery"] = 15, ["Rage of the Farseer"] = 25,
}

C.SELF_ONLY = { ["Lightning Shield"] = true, ["Water Shield"] = true, ["Lightning Mastery"] = true,
  ["Nature's Swiftness"] = true, ["Rage of the Farseer"] = true }

-- Auras that are another spell than the one cast, which the spellbook therefore does not list (Forever's game data,
-- wago DB2 wow_cn_beta 1.60.1.70450): the charge buffs of passive talents. IDs read in game join them.
C.procIDs = {
  ["Maelstrom Weapon"] = { 408505 },   -- the talent is 408498, its buff 408505 (5 stacks, 30 s)
  ["Flurry"] = { 16257 },              -- the talent is 16256, the shaman's buff 16257 (Warrior HUD's is 12966)
  ["Improved Stormstrike"] = { 1238931 },   -- 0.1.3: the talent is 1223031, its mana buff 1238931 (15 s)
  ["Clearcasting"] = { 16246 } }       -- 0.1.3: Elemental Focus 16164's buff (Druid HUD's is 16870)

C.iconFile = {
  ["Flame Shock"] = 135813, ["Earth Shock"] = 136026, ["Frost Shock"] = 135849,
  ["Chain Lightning"] = 136015, ["Lightning Mastery"] = 136111, ["Stormstrike"] = 132314,
  ["Maelstrom Weapon"] = 237584, ["Flurry"] = 132152, ["Fire Nova"] = 135824, ["Rage of the Farseer"] = 136012,
  ["Riptide"] = 252995, ["Nature's Swiftness"] = 136076, ["Lightning Shield"] = 136051, ["Water Shield"] = 132315,
  ["Totemic Call"] = 538574, ["Windfury Weapon"] = 136018, ["Flametongue Weapon"] = 135814,
  ["Frostbrand Weapon"] = 135847, ["Rockbiter Weapon"] = 136086,
  ["Strength of Earth Totem"] = 136023, ["Stoneskin Totem"] = 136098, ["Earthbind Totem"] = 136102,
  ["Stoneclaw Totem"] = 136097, ["Tremor Totem"] = 136108, ["Searing Totem"] = 135825, ["Magma Totem"] = 135826,
  ["Flametongue Totem"] = 136040, ["Frost Resistance Totem"] = 135866, ["Mana Spring Totem"] = 136053,
  ["Healing Stream Totem"] = 135127, ["Mana Tide Totem"] = 135861, ["Poison Cleansing Totem"] = 136070,
  ["Disease Cleansing Totem"] = 136019, ["Fire Resistance Totem"] = 135832, ["Windfury Totem"] = 136114,
  ["Grace of Air Totem"] = 136046, ["Grounding Totem"] = 136039, ["Nature Resistance Totem"] = 136061,
  ["Sentry Totem"] = 136082, ["Windwall Totem"] = 136022,
}

-- Add from other specs: a slot's name in that list when it isn't the spell's (the buff's name, not its talent's)
C.ADD_NAMES = { Mana = "Mana Potion", Imbue = "Weapon imbue" }

-- Every game language (2026-11-09): this class's spells by ID, for the core's LOC.
-- @@SPELLIDS-BEGIN (generated by WildCHUD\dev\gen_spell_ids.py from Forever's SpellName, 1.60.1.70888; do not edit by hand)
C.spellIDs = {
  ["Chain Lightning"] = 421, ["Clearcasting"] = 16246, ["Disease Cleansing Totem"] = 8170, ["Earth Shock"] = 8042,
  ["Earthbind"] = 3600, ["Earthbind Totem"] = 2484, ["Elemental Focus"] = 16164, ["Fire Nova"] = 8349,
  ["Fire Resistance Totem"] = 8184, ["Flame Shock"] = 8050, ["Flametongue Totem"] = 8227,
  ["Flametongue Weapon"] = 436519, ["Flurry"] = 16257, ["Frost Resistance Totem"] = 8181, ["Frost Shock"] = 8056,
  ["Frostbrand Weapon"] = 8033, ["Grace of Air Totem"] = 8835, ["Grounding Totem"] = 8177,
  ["Healing Stream Totem"] = 5394, ["Improved Stormstrike"] = 1223031, ["Lightning Bolt"] = 403,
  ["Lightning Mastery"] = 16166, ["Lightning Shield"] = 324, ["Maelstrom Weapon"] = 408498, ["Magma Totem"] = 8187,
  ["Mana Potion"] = 3452, ["Mana Spring Totem"] = 5675, ["Mana Tide"] = 16191, ["Mana Tide Totem"] = 16190,
  ["Nature Resistance Totem"] = 10595, ["Nature's Swiftness"] = 16188, ["Poison Cleansing Totem"] = 8166,
  ["Rage of the Farseer"] = 425336, ["Riptide"] = 408521, ["Rockbiter Weapon"] = 8017, ["Searing Totem"] = 3599,
  ["Sentry Totem"] = 6495, ["Shield"] = 9116, ["Stoneclaw Totem"] = 5730, ["Stoneskin Totem"] = 8071,
  ["Stormstrike"] = 17364, ["Strength of Earth Totem"] = 8075, ["Totemic Call"] = 437009, ["Tremor Totem"] = 8143,
  ["Water Shield"] = 408510, ["Windfury Totem"] = 8512, ["Windfury Weapon"] = 8232, ["Windwall Totem"] = 15107,
}
-- @@SPELLIDS-END
