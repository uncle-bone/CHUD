---@type "WildCHUD Swing Timer"
local addon_name = select(1, ...)
---@class addon_data
local addon_data = select(2, ...)
local L = addon_data.localization.get

local core                  = addon_data.core
local castbar               = addon_data.castbar
local hunter                = addon_data.hunter
local player                = addon_data.player
local queuing               = addon_data.queuing
local target                = addon_data.target
local utils                 = addon_data.utils

local PLAYER_IS_HUNTER      = addon_data.player.class == "HUNTER"

local frame                 = core.core_frame
tinsert(core.events, "COMBAT_LOG_EVENT_UNFILTERED")

function frame:COMBAT_LOG_EVENT_UNFILTERED()
    local combatInfo = {C_CombatLog.GetCurrentEventInfo()}

    queuing.OnCombatLogUnfiltered(combatInfo)
    player.OnCombatLogUnfiltered(combatInfo)
    target.OnCombatLogUnfiltered(combatInfo)
    hunter.OnCombatLogUnfiltered(combatInfo)
    if PLAYER_IS_HUNTER then
        castbar.OnCombatLogUnfiltered(combatInfo)
    end
end

function frame:PLAYER_TARGET_CHANGED()
    utils.DebugPrint("PLAYER_TARGET_CHANGED")
    player.OnPlayerTargetChanged()
    queuing.OnPlayerTargetChanged()
    target.OnPlayerTargetChanged()
end

function frame:UNIT_SPELLCAST_SENT(unitTarget, _, _, spellID)
    if unitTarget == "player" then
        hunter.OnUnitSpellCastSent(spellID)
        queuing.OnUnitSpellCastSent(unitTarget, spellID)
    end
end