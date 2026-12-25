-- ======================================================
-- WildCHUDCastbars :: Compat
-- Loads before the castbar files. Makes the addon run the same on Retail
-- (12.x) and WoW Forever (interface 16xxx, client "Camelot").
--
--  * WildCHUDCastbar_Compat.IS_FOREVER      -> true on the Forever client
--  * WildCHUDCastbar_Compat.HAS_EMPOWER     -> false on Forever (no Evoker empower casts);
--                                  the menus hide the empower colour settings
--  * RegisterEvent/RegisterUnitEvent never error on an event the client
--    does not know (e.g. UNIT_SPELLCAST_EMPOWER_* on Forever)
--  * CastingDuration/ChannelDuration: Retail's secret-safe duration objects
--    when available, otherwise a small numeric object with the same methods
-- ======================================================

local Compat = {}
_G.WildCHUDCastbar_Compat = Compat

local build = select(4, GetBuildInfo()) or 0
Compat.INTERFACE = build
Compat.IS_FOREVER = build >= 16000 and build < 20000
Compat.HAS_EMPOWER = (not Compat.IS_FOREVER) and (C_Spell ~= nil and C_Spell.GetSpellEmpowerInfo ~= nil)

-- ------------------------------------------------------------
-- Events
-- ------------------------------------------------------------
function Compat.RegisterEvent(frame, event)
    local ok = pcall(frame.RegisterEvent, frame, event)
    return ok
end

-- Unit-filtered registration: the frame only wakes for these units instead of
-- every unit in the raid / every nameplate. Falls back to a plain event.
function Compat.RegisterUnitEvent(frame, event, ...)
    if frame.RegisterUnitEvent then
        local ok = pcall(frame.RegisterUnitEvent, frame, event, ...)
        if ok then return true end
    end
    return Compat.RegisterEvent(frame, event)
end

-- ------------------------------------------------------------
-- Duration objects
-- ------------------------------------------------------------
local Dur = {}
Dur.__index = Dur
function Dur:GetTotalDuration()
    local t = self.e - self.s
    if t < 0.001 then t = 0.001 end
    return t
end
function Dur:GetRemainingDuration()
    local r = self.e - GetTime()
    if r < 0 then r = 0 end
    return r
end
function Dur:GetElapsedDuration()
    local x = GetTime() - self.s
    local t = self.e - self.s
    if x > t then x = t end
    if x < 0 then x = 0 end
    return x
end

local function FromInfo(fn, unit)
    if not fn then return nil end
    local name, _, _, startMS, endMS = fn(unit)
    if not name or not startMS or not endMS then return nil end
    return setmetatable({ s = startMS / 1000, e = endMS / 1000 }, Dur)
end

function Compat.CastingDuration(unit)
    if UnitCastingDuration then return UnitCastingDuration(unit) end
    return FromInfo(UnitCastingInfo, unit)
end

function Compat.ChannelDuration(unit)
    if UnitChannelDuration then return UnitChannelDuration(unit) end
    return FromInfo(UnitChannelInfo, unit)
end

function Compat.EmpoweredChannelDuration(unit)
    if UnitEmpoweredChannelDuration then return UnitEmpoweredChannelDuration(unit) end
    return Compat.ChannelDuration(unit)
end

-- Secret-safe "bool and a or b" (Retail passes secret booleans for
-- notInterruptible; Forever passes plain ones).
function Compat.Pick(bool, a, b)
    if C_CurveUtil and C_CurveUtil.EvaluateColorValueFromBoolean then
        return C_CurveUtil.EvaluateColorValueFromBoolean(bool, a, b)
    end
    if bool then return a end
    return b
end

function Compat.IsSecret(v)
    return issecretvalue ~= nil and issecretvalue(v) or false
end

-- Retail specializations do not exist on Forever
function Compat.GetSpecID()
    if PlayerUtil and PlayerUtil.GetCurrentSpecID then
        local ok, id = pcall(PlayerUtil.GetCurrentSpecID)
        if ok then return id end
    end
    return nil
end

-- ------------------------------------------------------------
-- Cast target for target / focus bars:  "Shadow Bolt > You"
-- Secret-safe: names go through SetFormattedText, never compared when secret.
-- ------------------------------------------------------------
local function Safe(fn, ...)
    if not fn then return nil end
    local ok, a, b = pcall(fn, ...)
    if not ok or Compat.IsSecret(a) then return nil end
    return a, b
end

local function ClassHex(unit)
    local _, cls = Safe(UnitClass, unit)
    if not cls or Compat.IsSecret(cls) then return nil end
    local c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[cls]
    if not c then return nil end
    return string.format("%02x%02x%02x", math.floor(c.r * 255 + 0.5), math.floor(c.g * 255 + 0.5), math.floor(c.b * 255 + 0.5))
end

-- red for anything you can attack, class colour for friendly players
-- (you included), green for friendly NPCs, grey when the client won't say
function Compat.UnitHex(unit)
    if not unit or not Safe(UnitExists, unit) then return "d8d8d8" end
    if Safe(UnitCanAttack, "player", unit) then return "ff2020" end
    if Safe(UnitIsPlayer, unit) then return ClassHex(unit) or "d8d8d8" end
    return "40ff40"
end

local function TargetLabel(unit)
    local tu = unit .. "target"
    if not Safe(UnitExists, tu) then return nil end
    if Safe(UnitIsUnit, tu, "player") then return "You", Compat.UnitHex("player") end
    local ok, name = pcall(UnitName, tu)
    if not ok or name == nil then return nil end
    return name, Compat.UnitHex(tu)
end

local function SetCastNameRaw(bar, name, unit, enabled)
    bar.pcbCastName = name
    bar.pcbCastTarget = nil
    local tn, hex
    if enabled then tn, hex = TargetLabel(unit) end
    if tn == nil then
        bar.spellName:SetText(name)
        bar.pcbCastTarget = false
        return
    end
    bar.pcbCastTarget = tn
    bar.spellName:SetFormattedText("%s |cff%s> %s|r", name, hex, tn)
end

-- never leaves the bar without its spell name, whatever the client returns
function Compat.SetCastName(bar, name, unit, enabled)
    local ok = pcall(SetCastNameRaw, bar, name, unit, enabled)
    if not ok then
        bar.pcbCastName, bar.pcbCastTarget = nil, nil
        bar.spellName:SetText(name)
    end
end

-- called on every poll tick while the bar is shown: only rewrites the text
-- when the caster switched targets mid-cast
function Compat.RefreshCastTarget(bar, unit, enabled)
    if not enabled or bar.pcbCastName == nil then return end
    local old = bar.pcbCastTarget
    if Compat.IsSecret(old) then return end
    local tn = TargetLabel(unit)
    if Compat.IsSecret(tn) then return end
    if (tn or false) == old then return end
    Compat.SetCastName(bar, bar.pcbCastName, unit, enabled)
end
