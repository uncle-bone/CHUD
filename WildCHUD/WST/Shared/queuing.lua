---@type "WildCHUD Swing Timer"
local addon_name = select(1, ...)
---@class addon_data
local addon_data = select(2, ...)
local L = addon_data.localization.get

--[[====================================================================================]]--
--[[================================== INITIALIZATION ==================================]]--
--[[====================================================================================]]--

local queuing               = {}
addon_data.queuing          = queuing

local IsCurrentSpell        = addon_data.spells.IsCurrentSpell
local GetSpellIDs           = addon_data.spells.GetSpellIDs

--- expose global variable for other addons to check queued state
---@type SpellID?
WildCHUDSwingQueued                  = nil

---@type table<SpellID, SpellPalette>
queuing.spellPalettes       = {}

--[[============================================================================================]]--
--[[===================================== VISUALS RELATED ======================================]]--
--[[============================================================================================]]--

local function ColorQueuedBars()
    if not WildCHUDSwingQueued then return end

    local spellPalette = queuing.spellPalettes[WildCHUDSwingQueued]
    if not spellPalette then return end

    local frame = addon_data.player.frame

    if spellPalette.MainHand then
        local bar = spellPalette.MainHand.bar
        local text = spellPalette.MainHand.text

        frame.main_bar:SetStatusBarColor(bar.r, bar.g, bar.b, bar.a)
        frame.main_bar.left_text:SetTextColor(text.r, text.g, text.b, text.a)
        frame.main_bar.right_text:SetTextColor(text.r, text.g, text.b, text.a)
    end

    if spellPalette.OffHand then
        local bar = spellPalette.OffHand.bar
        local text = spellPalette.OffHand.text

        frame.off_bar:SetStatusBarColor(bar.r, bar.g, bar.b, bar.a)
        frame.off_bar.left_text:SetTextColor(text.r, text.g, text.b, text.a)
        frame.off_bar.right_text:SetTextColor(text.r, text.g, text.b, text.a)
    end
end

local function UncolorQueuedBars()
    local settings = addon_data.settings.player

    local frame = addon_data.player.frame

    frame.main_bar:SetStatusBarColor(settings.main_r, settings.main_g, settings.main_b, settings.main_a)
    frame.main_bar.left_text:SetTextColor(settings.main_text_r, settings.main_text_g, settings.main_text_b, settings.main_text_a)
    frame.main_bar.right_text:SetTextColor(settings.main_text_r, settings.main_text_g, settings.main_text_b, settings.main_text_a)

    frame.off_bar:SetStatusBarColor(settings.off_r, settings.off_g, settings.off_b, settings.off_a)
    frame.off_bar.left_text:SetTextColor(settings.off_text_r, settings.off_text_g, settings.off_text_b, settings.off_text_a)
    frame.off_bar.right_text:SetTextColor(settings.off_text_r, settings.off_text_g, settings.off_text_b, settings.off_text_a)
end
queuing.UncolorQueuedBars = UncolorQueuedBars

---@param spellName string
---@param spellPalette SpellPalette
function queuing.RegisterSpell(spellName, spellPalette)
    for spellID, _ in pairs(GetSpellIDs(spellName)) do
        queuing.spellPalettes[spellID] = spellPalette
        if spellID == WildCHUDSwingQueued then
            UncolorQueuedBars()
        end
    end
    ColorQueuedBars()
end

---@param spellName string
function queuing.UnregisterSpell(spellName)
    for spellID, _ in pairs(GetSpellIDs(spellName)) do
        queuing.spellPalettes[spellID] = nil
        if spellID == WildCHUDSwingQueued then
            UncolorQueuedBars()
        end
    end
end

function queuing.UnregisterAllSpells()
    queuing.spellPalettes = {}
    UncolorQueuedBars()
end

--[[=====================================================================================]]--
--[[================================== EVENT HANDLING ===================================]]--
--[[=====================================================================================]]--

---@param unit UnitToken
---@param spellID SpellID
local function CheckQueueEvent(unit, spellID)
    if unit ~= "player" then return end

    if queuing.spellPalettes[spellID] then
        WildCHUDSwingQueued = spellID
        ColorQueuedBars()
    end
end

---@param unit UnitToken
---@param spellID SpellID
local function CheckDequeueEvent(unit, spellID)
    if unit ~= "player" then return end

    if spellID == WildCHUDSwingQueued then
        WildCHUDSwingQueued = nil
        UncolorQueuedBars()
    end
end

---@param unit UnitToken
---@param spellID SpellID
local function cbFunc(unit, spellID)
    if IsCurrentSpell(spellID) then
        CheckQueueEvent(unit, spellID)
    else
        CheckDequeueEvent(unit, spellID)
    end
end

local ticker

---@param unit UnitToken
---@param spellID SpellID
local function PeriodicCheck(unit, spellID)
    if ticker then
        ticker:Cancel()
    end

    ticker = C_Timer.NewTicker(0.025, function() cbFunc(unit, spellID) end, 16)
end

---@param unit UnitToken
---@param spellID SpellID
function queuing.OnUnitSpellCastInterrupted(unit, spellID)
    CheckDequeueEvent(unit, spellID)
end

function queuing.OnPlayerTargetChanged()
    WildCHUDSwingQueued = nil
    UncolorQueuedBars()
end

---@param unit UnitToken
---@param spellID SpellID
function queuing.OnUnitSpellCastSent(unit, spellID)
    CheckQueueEvent(unit, spellID)
end

---@param unit UnitToken
---@param spellID SpellID
function queuing.OnUnitSpellCastSucceeded(unit, spellID)
    CheckDequeueEvent(unit, spellID)
end

---@param unit UnitToken
---@param spellID SpellID
function queuing.OnUnitSpellCastFailed(unit, spellID)
    CheckDequeueEvent(unit, spellID)
end

-- This function exists to handle edge cases of heroic strike/cleave toggling.
---@param unit UnitToken
---@param spellID SpellID
function queuing.OnUnitSpellCastFailedQuiet(unit, spellID)
    if unit ~= "player" then return end

    if queuing.spellPalettes[spellID] then
        PeriodicCheck(unit, spellID)
    end
end