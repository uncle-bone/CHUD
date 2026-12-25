-- ======================================================
-- WildCHUDCastbars :: Spell colours (player castbar)
-- Colours the player castbar by the spell's school (Fire, Frost, Shadow ...).
-- The game doesn't tell addons a spell's school, so this file ships a list
-- of every class's cast-time / channelled spells (one spell ID each; the
-- name is read from the game, so every rank and every language matches),
-- plus your own picks per spell (a school, your own colour, or off).
-- Player only: your own casts are never secret, target / focus can be.
-- ======================================================
local S = {}
_G.WildCHUDCastbar_SpellColors = S

S.SCHOOLS = { "physical", "holy", "fire", "nature", "frost", "shadow", "arcane" }
S.LABEL = { physical = "Physical", holy = "Holy", fire = "Fire", nature = "Nature",
    frost = "Frost", shadow = "Shadow", arcane = "Arcane", own = "Own colour", off = "No colour" }
S.DEFAULT = {
    physical = { 0.85, 0.75, 0.55 }, holy = { 1.00, 0.90, 0.40 }, fire = { 1.00, 0.45, 0.05 },
    nature = { 0.30, 0.90, 0.25 }, frost = { 0.45, 0.80, 1.00 }, shadow = { 0.60, 0.35, 0.95 },
    arcane = { 1.00, 0.45, 0.95 },
}

-- spell ID (any rank) -> school
S.BUILTIN = {
    -- Mage
    [116] = "frost", [10] = "frost", [120] = "frost", [44614] = "frost", [30455] = "frost", [31687] = "frost",
    [133] = "fire", [11366] = "fire", [2948] = "fire", [2120] = "fire", [2136] = "fire", [11113] = "fire",
    [5143] = "arcane", [30451] = "arcane", [118] = "arcane", [12051] = "arcane", [5504] = "arcane",
    [587] = "arcane", [759] = "arcane", [1459] = "arcane", [3561] = "arcane", [3562] = "arcane", [3567] = "arcane",
    [3563] = "arcane", [3565] = "arcane", [3566] = "arcane", [10059] = "arcane", [11416] = "arcane",
    [11417] = "arcane", [11418] = "arcane", [11419] = "arcane", [11420] = "arcane", [5143] = "arcane",
    -- Warlock
    [686] = "shadow", [689] = "shadow", [1120] = "shadow", [5138] = "shadow", [755] = "shadow",
    [5782] = "shadow", [710] = "shadow", [1098] = "shadow", [688] = "shadow", [697] = "shadow",
    [712] = "shadow", [691] = "shadow", [30146] = "shadow", [6201] = "shadow", [693] = "shadow",
    [2362] = "shadow", [698] = "shadow", [30108] = "shadow", [27243] = "shadow", [5484] = "shadow",
    [5697] = "shadow", [126] = "shadow", [132] = "shadow", [1122] = "shadow", [18540] = "shadow",
    [6229] = "shadow", [1949] = "fire", [348] = "fire", [5676] = "fire", [6353] = "fire",
    [5740] = "fire", [29722] = "fire", [5699] = "shadow",
    -- Priest
    [585] = "holy", [14914] = "holy", [2054] = "holy", [2050] = "holy", [2060] = "holy", [2061] = "holy",
    [596] = "holy", [2006] = "holy", [9484] = "holy", [32546] = "holy", [47540] = "holy", [2096] = "holy",
    [8092] = "shadow", [15407] = "shadow", [8129] = "shadow", [605] = "shadow", [48045] = "shadow",
    [34914] = "shadow", [32379] = "shadow", [453] = "shadow",
    -- Shaman
    [403] = "nature", [421] = "nature", [331] = "nature", [8004] = "nature", [1064] = "nature",
    [2008] = "nature", [51514] = "nature", [2645] = "nature", [556] = "nature", [6196] = "nature",
    [51505] = "fire",
    -- Druid
    [5176] = "nature", [5185] = "nature", [8936] = "nature", [20484] = "nature", [339] = "nature",
    [2637] = "nature", [740] = "nature", [16914] = "nature", [50464] = "nature", [33786] = "nature",
    [2908] = "nature", [18960] = "nature", [50769] = "nature", [20739] = "nature",
    [2912] = "arcane",
    -- Paladin
    [635] = "holy", [19750] = "holy", [7328] = "holy", [879] = "holy", [2812] = "holy", [24275] = "holy",
    [13819] = "holy", [23214] = "holy", [2878] = "holy", [19740] = "holy",
    -- Hunter
    [19434] = "physical", [34120] = "physical", [56641] = "physical", [2643] = "physical",
    [982] = "nature", [136] = "nature", [1515] = "nature", [1513] = "nature", [1002] = "nature",
    [6197] = "nature", [1510] = "arcane", [883] = "nature", [2641] = "nature",
    -- Death Knight / Evoker (retail)
    [45524] = "frost", [49184] = "frost", [356995] = "arcane", [357208] = "fire", [361469] = "nature",
    -- everyone
    [8690] = "arcane",
}

local function Profile() local P = _G.WildCHUDCastbars; return P and P.db and P.db.profile end
function S.Enabled() local p = Profile(); return p and p.schoolColorOn == true end
function S.Picks() local p = Profile(); if not p then return {} end; p.spellSchool = p.spellSchool or {}; return p.spellSchool end
function S.OwnColors() local p = Profile(); if not p then return {} end; p.spellOwnColor = p.spellOwnColor or {}; return p.spellOwnColor end
function S.SchoolRGB(school)
    local p = Profile()
    local c = p and p.schoolColors and p.schoolColors[school]
    local d = S.DEFAULT[school] or S.DEFAULT.physical
    if type(c) == "table" then return c[1] or c.r or d[1], c[2] or c.g or d[2], c[3] or c.b or d[3] end
    return d[1], d[2], d[3]
end

local function NameOf(id)
    if C_Spell and C_Spell.GetSpellName then
        local ok, n = pcall(C_Spell.GetSpellName, id)
        if ok and n then return n end
    end
    if GetSpellInfo then return (GetSpellInfo(id)) end
end
S.NameOf = NameOf

-- localised spell name -> built-in school (built once)
local byName
local function ByName()
    if byName then return byName end
    byName = {}
    for id, school in pairs(S.BUILTIN) do
        local n = NameOf(id)
        if n then byName[n:lower()] = byName[n:lower()] or { school = school, id = id } end
    end
    return byName
end
function S.BuiltinSchool(name, spellID)
    if spellID and S.BUILTIN[spellID] then return S.BUILTIN[spellID] end
    local e = name and ByName()[name:lower()]
    return e and e.school
end

-- r, g, b for the spell, or nil (use the normal castbar colour)
function S.ColorFor(name, spellID)
    if not S.Enabled() or not name then return nil end
    local key = name:lower()
    local pick = S.Picks()[key]
    if pick == "off" then return nil end
    if pick == "own" then
        local c = S.OwnColors()[key]
        if type(c) == "table" then return c[1] or 1, c[2] or 1, c[3] or 1 end
        return nil
    end
    local school = pick or S.BuiltinSchool(name, spellID)
    if not school then return nil end
    return S.SchoolRGB(school)
end

-- ------------------------------------------------------------
-- Textures (optional, own switch): one SharedMedia statusbar texture per
-- school, and a per-spell override. Stored by SharedMedia name; a name that
-- no longer exists (its addon was turned off) is ignored.
-- ------------------------------------------------------------
local function LSM() return LibStub and LibStub("LibSharedMedia-3.0", true) end
function S.TexEnabled() local p = Profile(); return p and p.schoolTexOn == true end
function S.SchoolTextures() local p = Profile(); if not p then return {} end; p.schoolTextures = p.schoolTextures or {}; return p.schoolTextures end
function S.SpellTextures() local p = Profile(); if not p then return {} end; p.spellTexture = p.spellTexture or {}; return p.spellTexture end
function S.Fetch(mediaName)
    local lsm = LSM()
    if not (lsm and mediaName) then return nil end
    local ok, path = pcall(lsm.Fetch, lsm, "statusbar", mediaName, true)
    return ok and path or nil
end
-- SharedMedia name of the texture this spell gets, or nil
function S.TextureNameFor(name, spellID)
    if not name then return nil end
    local key = name:lower()
    local own = S.SpellTextures()[key]
    if own then return own end
    local pick = S.Picks()[key]
    if pick == "off" then return nil end
    local school = (pick and pick ~= "own") and pick or S.BuiltinSchool(name, spellID)
    return school and S.SchoolTextures()[school] or nil
end
-- texture path for the castbar, or nil (keep your normal texture)
function S.TextureFor(name, spellID)
    if not S.TexEnabled() then return nil end
    return S.Fetch(S.TextureNameFor(name, spellID))
end

local function Known(id)
    if IsPlayerSpell and IsPlayerSpell(id) then return true end
    if IsSpellKnown and IsSpellKnown(id) then return true end
    if C_SpellBook and C_SpellBook.IsSpellKnown then
        local ok, k = pcall(C_SpellBook.IsSpellKnown, id)
        if ok and k then return true end
    end
    return false
end

-- the spells to list on the options page: built-in ones you know + your own
function S.ListSpells()
    local out, seen = {}, {}
    for id in pairs(S.BUILTIN) do
        local n = NameOf(id)
        if n and not seen[n:lower()] and Known(id) then
            seen[n:lower()] = true
            out[#out + 1] = { name = n, id = id }
        end
    end
    for key, pick in pairs(S.Picks()) do
        if not seen[key] then
            seen[key] = true
            local p = Profile()
            local disp = (p and p.spellNames and p.spellNames[key]) or key
            out[#out + 1] = { name = disp, id = nil, custom = true }
        end
    end
    table.sort(out, function(a, b) return a.name < b.name end)
    return out
end

-- add a spell by name or ID (it shows in the list; Physical until you pick)
function S.AddSpell(text)
    text = tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if text == "" then return false end
    local name = tonumber(text) and NameOf(tonumber(text)) or text
    if not name then return false end
    local key = name:lower()
    local p = Profile(); if not p then return false end
    p.spellNames = p.spellNames or {}
    p.spellNames[key] = name
    local picks = S.Picks()
    if picks[key] == nil then picks[key] = S.BuiltinSchool(name) or "physical" end
    return true
end
