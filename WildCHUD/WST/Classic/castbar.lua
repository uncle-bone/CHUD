---@type "WildCHUD Swing Timer"
local addon_name = select(1, ...)
---@class addon_data
local addon_data = select(2, ...)
local L = addon_data.localization.get

local castbar               = addon_data.castbar

local PLAYER_GUID           = addon_data.player.guid

local MULTI_SHOT_IDS        = addon_data.spells.GetSpellIDs(L"Multi-Shot")
local AIMED_SHOT_IDS        = addon_data.spells.GetSpellIDs(L"Aimed Shot")

local PUSHBACK_EVENTS       = {
    ["SWING_DAMAGE"]            = true,
    ["ENVIRONMENTAL_DAMAGE"]    = true,
    ["RANGE_DAMAGE"]            = true,
    ["SPELL_DAMAGE"]            = true,
}

-- Using combat log to detect pushback hits as well as starting to use spell cast events to replace the old version of detection that was implied
function castbar.OnCombatLogUnfiltered(combatInfo)
    local sourceGUID = combatInfo[4]
    local destGUID = combatInfo[8]
    if sourceGUID == PLAYER_GUID then
        local subevent = combatInfo[2]

        if subevent == "SPELL_CAST_START" then
            local spellID = combatInfo[12]
            addon_data.hunter.FeignStatus = false
            if MULTI_SHOT_IDS[spellID] or AIMED_SHOT_IDS[spellID] then
                castbar.StartCastingSpell(spellID)
            end
        end
    elseif destGUID == PLAYER_GUID then
        local subevent = combatInfo[2]

        if PUSHBACK_EVENTS[subevent] then
            castbar.CastPushback()
        end
    end
end