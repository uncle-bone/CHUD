---@type "WildCHUD Swing Timer"
local addon_name = select(1, ...)
---@class addon_data
local addon_data = select(2, ...)
local L = addon_data.localization.get

local hunter                = addon_data.hunter

local PLAYER_GUID           = addon_data.player.guid

local AUTO_SHOT_IDS         = addon_data.spells.GetSpellIDs(
    L"Auto Shot",
    L"Shoot"
)
local MULTI_SHOT_IDS        = addon_data.spells.GetSpellIDs(L"Multi-Shot")
local STEADY_SHOT_IDS       = addon_data.spells.GetSpellIDs(L"Steady Shot")
local FEIGN_IDS             = addon_data.spells.GetSpellIDs(L"Feign Death")
local TSA_IDS               = addon_data.spells.GetSpellIDs(L"Trueshot Aura")
local AIMED_IDS             = addon_data.spells.GetSpellIDs(L"Aimed Shot")
local WEAPON_SHOOT_IDS      = addon_data.spells.GetSpellIDs(
    L"Shoot Bow",
    L"Throw",
    L"Shoot Gun",
    L"Shoot Crossbow"
)

function hunter.OnUnitSpellCastSucceeded(spellID)
    hunter.casting = false
    if AUTO_SHOT_IDS[spellID] then
        hunter.FeignFullReset = false
        hunter.last_shot_time = GetTime()
        addon_data.player.UpdateRangedWeaponSpeed()
        hunter.ResetShotTimer()
    elseif AIMED_IDS[spellID] then
        hunter.ResetShotTimer()
        hunter.shotTimer = hunter.windupSpeed + hunter.shootSpeed
    elseif FEIGN_IDS[spellID] then
        hunter.FeignStatus = true
        hunter.FeignDeath()
    elseif TSA_IDS[spellID] then
        hunter.FeignDeath()
    elseif WEAPON_SHOOT_IDS[spellID] then
        hunter.last_shot_time = GetTime()
        addon_data.player.UpdateRangedWeaponSpeed()
        hunter.ResetShotTimer()
        hunter.isShooting = false
    end
end

-- Using combat log to detect pushback hits as well as starting to use spell cast events to replace the old version of detection that was implied
function hunter.OnCombatLogUnfiltered(combatInfo)
    local sourceGUID = combatInfo[4]
    if sourceGUID == PLAYER_GUID then
        local subevent = combatInfo[2]
        if subevent == "SPELL_CAST_START" then
            local spellID = combatInfo[12]
            hunter.FeignStatus = false
            hunter.StartCastingSpell(spellID)

            if STEADY_SHOT_IDS[spellID] or MULTI_SHOT_IDS[spellID] then
                hunter.spell_GCD = 1.5
                hunter.spell_GCD_Time = GetTime()
            end
        end
    end
end