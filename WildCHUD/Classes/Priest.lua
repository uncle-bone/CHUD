-- Priest, for WildCHUD and Priest HUD: what each spec shows. (c) 2026 LimJahey1337, all rights reserved.
-- WildCHUD's class file (2026-10-23 [B]), cut out of Priest HUD 0.1.1 (5234f02) unchanged. dev\build.py puts it in
-- both: WildCHUD loads it beside the core (Classes\Priest.lua); Priest HUD's single file carries it inline.
--
--   Discipline    Power Word: Shield, Holy Fire on your target, Penance, Focused Casting (Martyrdom); Inner Focus,
--                 Power Infusion (on an ally: timed from your cast, their name over it)
--   Holy          Power Word: Shield, Holy Fire on your target, Prayer of Mending, Holy Purpose (Searing Light's free
--                 Holy Nova); Inner Focus, Blessed Recovery
--   Shadow        Power Word: Shield, Mind Blast, Shadow Word: Pain, Devouring Plague, Vampiric Embrace and your
--                 Shadow Weaving stacks on your target; utility Shadow Word: Death, Silence; Shadowform (a reminder),
--                 Spirit Tap
--
--   Every spec    health and mana bars; a utility row of Psychic Scream, Fade and Fear Ward; a bottom row of Power
--                 Word: Fortitude and Inner Fire (each a reminder when missing), Divine Spirit, Shadow Protection (a
--                 reminder when missing), the spec's own, and
--                 your best mana potion; an Undead priest's Touch of Weakness and Dark Sacrifice with the racials. A
--                 spell you lack the mana for turns blue (Blizzard's out-of-power look). Talents and their procs show
--                 once learned.

local _, ns = ...
local C = {}
ns.classes = ns.classes or {}
ns.classes.PRIEST = C
C.standalone = "PriestHUD"   -- the class's own HUD: WildCHUD steps aside while it is loaded
C.code = "PRHUD"   -- share codes: Priest HUD's own prefix in both, so a layout moves either way
C.SPECS = { "discipline", "holy", "shadow" }   -- talent-tree order (his procedure for every class HUD)
C.SPEC_ALIAS = { disc = "discipline" }   -- spec disc
C.LETTERS = { discipline = "d", holy = "h", shadow = "s" }   -- each spec's letter in a share code: never change one
C.LEVELING = "shadow"   -- Priest HUD 0.1.0: the display before the first talent point (Spirit Tap)
-- A long priest name, for the name under the icons (Mage HUD: Counterspell; Warrior HUD: Retaliation; Druid HUD:
-- Innervate)
C.LABEL_SAMPLE = "Mind Blast"
C.UTIL_SAY = "Psychic Scream, Fade, Fear Ward"   -- Priest HUD 0.1.1: what "utility on" names
-- 2026-12-07 [B], his ask ("How about Power Infusion?"): cast on an ally, it is timed from your cast with the ally's
-- name over it (Paladin HUD's Oath of Light, Druid HUD's Innervate); on you it reads the buff. 15 s (SpellMisc 10060,
-- DurationIndex 8, live 71309).
C.CAST_NOTE = { ["Power Infusion"] = true }

-- Priest HUD 0.1.0 (2026-10-22 [A]), the first pass, his to revise. Built as a copy of Mage HUD 0.1.2 (Paladin HUD
-- 0.1.8's framework: charge buffs read by their own IDs, buffs with no timer, bottom-row slots after the last buff,
-- "Add from other specs" in talent-tree order; Mage HUD's needTalent and iconLive), with the mage's spells taken out.
-- Every spell here is checked against Forever's own data, not Classic memory:
--   * the priest trainer as Forever's client listed it (Not Learned Yet's capture, 2026-10-09, a human priest: 38
--     spells, levels 1-60), which teaches Fear Ward and Devouring Plague at 20 to every race, Shadow Word: Death at 32,
--     and Penance (40) and Prayer of Mending (50) as higher ranks of talents;
--   * the talent tree (wago DB2 1.60.1.70450, TraitTree 1114: Discipline, Holy and Shadow side by side at x 1020-2820,
--     5020-6820 and 9080-10880, the warrior's, paladin's and mage's layout), whose active talents are Inner Focus,
--     Penance, Power Infusion (Discipline), Holy Nova, Prayer of Mending, Binding Heal (Holy), Silence, Vampiric
--     Embrace, Shadowform and Mind Flay (Shadow);
--   * cooldowns, durations and charges from SpellCooldowns, SpellDuration and SpellAuraOptions, same build;
--   * Blizzard's "World of Warcraft: Forever Class Deep Dives - Priest and Warrior" (2026-09-30).
-- Forever reuses Season of Discovery rune IDs as real talents here too (Penance 402174, Prayer of Mending 401859, Binding
-- Heal 401937, Soul Warding 402000, Renewed Hope 425280, Divine Aegis 431622), so the tree is the test, not
-- AcquireMethod (Shaman HUD's lesson). Mind Spike, Serendipity and Surge of Light are in the data and on neither the
-- trainer nor the tree: left out.
-- Two of the deep dive's numbers disagree with 70450's data, which is newer: Shadow Word: Death's cooldown (deep dive
-- 15 s, data 18 s, Forever's 1309595) and Vampiric Embrace's (deep dive 1 min, data 30 s). The slots show the game's
-- own cooldown either way.
-- Smite, Mind Flay, Holy Nova, Binding Heal and the heals have no cooldown to show, so no slot (Warrior HUD's Heroic
-- Strike rule).
-- Specs in talent-tree order (Discipline, Holy, Shadow), his procedure for every class HUD: build the first, match
-- the second to it, the third to the second, then the first. Power Word: Shield leads every top row; Holy Fire is the
-- second in Discipline and Holy. Each spec's talents come after.
-- Priest HUD 0.1.1, his rule (2026-10-22 [A]): "discipline and holy are healer specs. shadow is the only actual dps
-- spec. i dont think we should track the shadow words or mind blast outside of shadow. holy and disc only really dps
-- with smite or pennance". So Mind Blast, Shadow Word: Pain, Shadow Word: Death and Devouring Plague are Shadow's alone
-- (Add from other specs still offers them). Smite has no cooldown, so no slot; Holy Fire stays, as what Power in Light
-- asks Smite and Penance for, and what Searing Light's Holy Purpose comes from. Fear Ward moved to the utility row
-- (slot 3 in every spec), so the healers' bottom rows are not two past their top rows.
-- Rows at their fullest (every talent, the utility row on, a potion carried): Discipline and Holy 4/3/5, Shadow 6/5/5,
-- his Mage HUD rule ("make sure one row isnt especially crowded").
-- Talent buffs (his Mage HUD 0.1.2 rule, "any buffs/charges caused by talent points"): every talent in TraitTree 1114
-- checked for a buff or charge it puts on you or a stack it puts on the target. Martyrdom's Focused Casting 27828,
-- Searing Light's Holy Purpose 1284536 (your next Holy Nova free), Blessed Recovery's heal 27813, Spirit Tap 15271 and
-- Shadow Weaving 15258 on the target (yours alone on Forever, the deep dive). Left out: Inspiration and Divine Aegis
-- (on the healed target, not you or your enemy), Blackout (a stun), Dark Inspiration (a 10 s party Spirit buff that
-- every Mind Blast renews), Litany of Light (a mana refund, no aura).
local MODES = {
  discipline = {
    label = "Discipline", color = { 0.85, 0.85, 1 },
    slots = {
      { kind = "cd", name = "Power Word: Shield", short = "Shield", powerTint = true },     -- 4 s (Soul Warding: less)
      -- Holy Fire has no cooldown on Forever (70450); its 10 s burn on the target is what Power in Light ("Smite and
      -- Penance deal more to targets afflicted with your Holy Fire or Shadow Word: Pain") asks you to keep up
      { kind = "debuff", name = "Holy Fire", short = "Holy Fire" },
      { kind = "cd", name = "Penance", powerTint = true },                                  -- talent, 12 s
      -- Martyrdom 14531 puts Focused Casting 27828 on you after a melee or ranged crit taken, 6 s (no pushback). The
      -- buff wears Blink's icon, so the slot shows the talent's (Mage HUD's Impact).
      { kind = "stacks", name = "Martyrdom", short = "Focused", iconSpell = 14531, max = 1, dur = 6,
        buffs = { "Focused Casting" } },
    },
    util = {},
    long = {
      { kind = "active", name = "Inner Focus", short = "Focus" },        -- talent: up till your next spell (no timer), 3 min
      { kind = "active", name = "Power Infusion", short = "Infusion" },  -- talent: 15 s, 3 min
    },
  },
  holy = {
    label = "Holy", color = { 1, 0.9, 0.55 },
    slots = {
      { kind = "cd", name = "Power Word: Shield", short = "Shield", powerTint = true },
      { kind = "debuff", name = "Holy Fire", short = "Holy Fire" },
      { kind = "cd", name = "Prayer of Mending", short = "Mending", powerTint = true },     -- talent, 10 s
      -- Searing Light 14909 gives Holy Fire's ticks a chance to put Holy Purpose 1284536 on you, 10 s, one charge:
      -- your next Holy Nova costs no mana (Clearcasting's pattern: the slot is the talent, the buff its own name)
      { kind = "stacks", name = "Searing Light", short = "Purpose", iconSpell = 1284536, max = 1, dur = 10,
        buffs = { "Holy Purpose" } },
    },
    util = {},
    long = {
      { kind = "active", name = "Inner Focus", short = "Focus" },
      -- Blessed Recovery 27811 heals you over 6 s (27813, the same name) after a crit or a big hit taken: a buff on
      -- you, so the bottom row, which holds the buffs
      { kind = "stacks", name = "Blessed Recovery", short = "Recovery", iconSpell = 27813, max = 1, dur = 6 },
    },
  },
  shadow = {
    label = "Shadow", color = { 0.65, 0.45, 0.95 },
    slots = {
      { kind = "cd", name = "Power Word: Shield", short = "Shield", powerTint = true },
      { kind = "cd", name = "Mind Blast", short = "Mind Blast", powerTint = true },         -- 8 s
      { kind = "debuff", name = "Shadow Word: Pain", short = "SW: Pain" },                  -- 18 s
      -- Devouring Plague: every priest's at 20 on Forever (the deep dive); 24 s on the target, a 24 s cooldown
      { kind = "debuffcd", name = "Devouring Plague", short = "Plague", powerTint = true },
      { kind = "debuffcd", name = "Vampiric Embrace", short = "Embrace", powerTint = true },  -- talent: 30 s, 30 s
      -- Shadow Weaving 15257 puts 15258 on the target, up to 5 stacks, 15 s, yours alone on Forever (the deep dive:
      -- "only benefits the casting Priest"). Mage HUD's Winter's Chill: shown once the talent is.
      { kind = "debuff", name = "Shadow Weaving", short = "Weaving", needTalent = "Shadow Weaving" },
    },
    util = {
      -- Shadow Word: Death: 18 s, baseline at 32 on Forever; Early Demise makes it Shadow's execute
      { kind = "cd", name = "Shadow Word: Death", short = "SW: Death", powerTint = true },
      { kind = "cd", name = "Silence", powerTint = true },                                  -- talent, 45 s
    },
    long = {
      -- Shadowform: a reminder when you are out of it, out of combat (Druid HUD's Mark warning)
      { kind = "buff", name = "Shadowform", short = "Form", warn = true, selfBuff = true },
      -- Spirit Tap 15270 puts 15271 on you after a kill, 15 s (Spirit up, regen while casting)
      { kind = "stacks", name = "Spirit Tap", short = "Spirit Tap", iconSpell = 15271, max = 1, dur = 15 },
    },
  },
}
-- Top rows are written out whole above. The utility row's shared head goes in front of each spec's own spells here:
-- Psychic Scream (30 s), Fade (30 s) and Fear Ward (3 min; every priest's at 20 on Forever) everywhere, Shadow's own
-- after. Bottom, after Fortitude and Inner Fire: the spec's own, then the mana potions (Classic item IDs, Druid HUD's list: Major,
-- Superior, Greater, plain, Lesser, Minor; the count is all of them, the icon your best). The potion can empty and
-- hide, so it comes last and never shifts a spell. Every slot table its own: a slot keeps per-slot state.
local function front(list, head)
  for i = #head, 1, -1 do table.insert(list, 1, head[i]) end
end
for _, mode in pairs(MODES) do
  front(mode.util, { { kind = "cd", name = "Psychic Scream", short = "Scream", powerTint = true },
    { kind = "cd", name = "Fade", powerTint = true },
    { kind = "active", name = "Fear Ward", short = "Fear Ward" } })
  mode.long[#mode.long + 1] = { kind = "item", ids = { 13444, 13443, 6149, 3827, 3385, 2455 }, short = "Mana" }
end

-- The buff row, drawn in every spec. warn: say so under the display when it is missing out of combat (Druid HUD's
-- Mark warning, Warrior HUD's Battle Shout). Fortitude: yours, another priest's, or Prayer of Fortitude (the read is
-- every helpful aura on you). Inner Fire: 20 charges on Forever (SpellAuraOptions), the count shown.
-- 0.1.0: a mode's bottom-row slots without an after go after the last of these.
local BUFFROW = {
  { kind = "buff", name = "Power Word: Fortitude", short = "Fortitude", warn = true, warnText = "Fortitude", selfBuff = true,
    alt = { "Prayer of Fortitude" } },
  { kind = "buff", name = "Inner Fire", short = "Inner Fire", warn = true, selfBuff = true },
  -- 2026-12-05 [B], a Priest HUD player: "could you please add divine spirit for Shadow". Every priest's on Forever (the
  -- trainer teaches it at 30, Prayer of Spirit at 60; in no talent tree, 70959), so it joins this row, the same slot in
  -- every spec, his shared-spell rule. 1 hour, yours or another priest's. No warning when missing: Fortitude and Inner
  -- Fire are the reminders; this one shows dim when it's down.
  { kind = "buff", name = "Divine Spirit", short = "Spirit", selfBuff = true, alt = { "Prayer of Spirit" } },
  -- 2026-12-07 [B], the same player: "could you add shadow protection and a warning similar to inner fire! I always
  -- forget this buff". His pick: this re-pack, every spec, the reminder. Every priest's on Forever (the trainer at 30,
  -- skill line 78; Prayer of Shadow Protection at 56; 71309), 10 min (20 the prayer), yours or another priest's.
  -- "Sh. Prot": "Shadow Prot" is 41 px at the names' 7 px, past the small row's 40 px box.
  { kind = "buff", name = "Shadow Protection", short = "Sh. Prot", warn = true, selfBuff = true,
    alt = { "Prayer of Shadow Protection" } },
}
C.MODES = MODES
C.BUFFROW = BUFFROW

-- Used only when a tooltip gives no duration.
C.FALLBACK_DURATION = {   -- Priest HUD 0.1.0: Forever's SpellDuration rows (wago DB2 1.60.1.70450), rank 1; the tooltip wins when read
  ["Shadow Word: Pain"] = 18, ["Holy Fire"] = 10, ["Devouring Plague"] = 24, ["Vampiric Embrace"] = 30,
  ["Shadow Weaving"] = 15, ["Psychic Scream"] = 8, ["Silence"] = 5, ["Power Word: Fortitude"] = 3600,
  ["Prayer of Fortitude"] = 3600, ["Inner Fire"] = 600, ["Fear Ward"] = 180, ["Power Infusion"] = 15, ["Fade"] = 10,
  ["Divine Spirit"] = 3600, ["Prayer of Spirit"] = 3600,   -- 2026-12-05: 70959's SpellDuration
  ["Shadow Protection"] = 600, ["Prayer of Shadow Protection"] = 1200,   -- 2026-12-07: 71309's SpellDuration (6, 40)
}

C.SELF_ONLY = { ["Inner Focus"] = true, ["Inner Fire"] = true, ["Shadowform"] = true, ["Fade"] = true }   -- Priest HUD 0.1.0

-- Priest HUD 0.1.0: the talents' buffs (SpellEffect's trigger spells and SpellName, 70450), each slot keyed by its
-- talent: Martyrdom's Focused Casting 27828, Searing Light's Holy Purpose 1284536, Blessed Recovery's heal 27813, Spirit
-- Tap 15271, and Shadow Weaving's 15258 on the target. Every other priest slot's aura is its own cast's ID.
C.procIDs = { ["Martyrdom"] = { 27828 }, ["Searing Light"] = { 1284536 }, ["Blessed Recovery"] = { 27813 },
  ["Spirit Tap"] = { 15271 }, ["Shadow Weaving"] = { 15258 } }

C.iconFile = {   -- Priest HUD 0.1.0: SpellMisc's icons for the priest's own IDs (wago DB2 1.60.1.70450)
  ["Power Word: Shield"] = 135940, ["Mind Blast"] = 136224, ["Shadow Word: Pain"] = 136207, ["Holy Fire"] = 135972,
  ["Penance"] = 237545, ["Martyrdom"] = 136107, ["Focused Casting"] = 135736, ["Prayer of Mending"] = 135944,
  ["Searing Light"] = 135922, ["Holy Purpose"] = 135922, ["Blessed Recovery"] = 135877, ["Devouring Plague"] = 252997,
  ["Vampiric Embrace"] = 136230, ["Shadow Weaving"] = 136123, ["Silence"] = 136164, ["Shadowform"] = 136200,
  ["Spirit Tap"] = 136188, ["Psychic Scream"] = 136184, ["Fade"] = 135994, ["Shadow Word: Death"] = 136149,
  ["Fear Ward"] = 135902, ["Inner Focus"] = 135863, ["Power Infusion"] = 135939, ["Power Word: Fortitude"] = 135987,
  ["Prayer of Fortitude"] = 135941, ["Inner Fire"] = 135926,
  ["Divine Spirit"] = 135898, ["Prayer of Spirit"] = 135946,   -- 2026-12-05: 70959's SpellMisc
  ["Shadow Protection"] = 136121, ["Prayer of Shadow Protection"] = 135945,   -- 2026-12-07: 71309's SpellMisc
}

-- The priest's racial spells (2026-12-05 [B]), the same player: "touch of weakness + Dark Sacrifice". On Forever only
-- the priest has class spells a race alone learns (SkillLineAbility's race masks, 70959: two per race). They join the
-- core's racials (hud.RACIALS: this character's race's only, a Racials group in edit mode's Add list, on by default at
-- the end of every spec's bottom row) through the core's --@only:PRIEST line, so no other class's build changes.
-- Scourge (Undead), race mask 16, both taught by the trainer:
--   Touch of Weakness 2652: a 10 min buff on you, spent by the next melee hit you take (no cooldown): a buff slot, dim
--     while it's down.
--   Dark Sacrifice 1277324 (Forever's own): 15 s turning your health into mana, a 10 min cooldown: an active.
-- The other races' (Desperate Prayer, Chastise, Divine Grace, Feedback, Starshards, Elune's Grace, Confounding Flash,
-- Contingency Plan, Hex of Weakness, Shadowguard) are parked in Priest HUD's WORKING.md: one line each here when wanted.
C.RACIALS = {
  { race = "Scourge", kind = "buff", name = "Touch of Weakness", short = "Touch", id = 2652, icon = 136143, dur = 600 },
  { race = "Scourge", kind = "active", name = "Dark Sacrifice", short = "Sacrifice", id = 1277324, icon = 5852175, dur = 15 },
}

-- Add from other specs: a slot's name in that list when it isn't the spell's (the buff's name, not its talent's)
C.ADD_NAMES = { Mana = "Mana Potion", Focused = "Focused Casting", Purpose = "Holy Purpose" }

-- Every game language (2026-11-09): this class's spells by ID, for the core's LOC.
-- @@SPELLIDS-BEGIN (generated by WildCHUD\dev\gen_spell_ids.py from Forever's SpellName, 1.60.1.70888; do not edit by hand)
C.spellIDs = {
  ["Blessed Recovery"] = 27811, ["Dark Sacrifice"] = 1277324, ["Devouring Plague"] = 2944, ["Divine Spirit"] = 14752,
  ["Eureka!"] = 1259823, ["Fade"] = 586, ["Fear Ward"] = 6346, ["Focused Casting"] = 27828, ["Holy Fire"] = 14914,
  ["Holy Purpose"] = 1284536, ["Inner Fire"] = 588, ["Inner Focus"] = 14751, ["Mana Potion"] = 3452,
  ["Martyrdom"] = 14531, ["Mind Blast"] = 8092, ["Penance"] = 402174, ["Power Infusion"] = 10060,
  ["Power Word: Fortitude"] = 1243, ["Power Word: Shield"] = 17, ["Prayer of Fortitude"] = 21562,
  ["Prayer of Mending"] = 401859, ["Prayer of Shadow Protection"] = 27683, ["Prayer of Spirit"] = 27681,
  ["Psychic Scream"] = 8122, ["Sacrifice"] = 7812, ["Searing Light"] = 14909, ["Shadow Protection"] = 976,
  ["Shadow Weaving"] = 15257, ["Shadow Word: Death"] = 401955, ["Shadow Word: Pain"] = 589, ["Shadowform"] = 15473,
  ["Shield"] = 9116, ["Silence"] = 15487, ["Spirit Tap"] = 15270, ["Touch of Weakness"] = 2652,
  ["Vampiric Embrace"] = 15286,
}
-- @@SPELLIDS-END
