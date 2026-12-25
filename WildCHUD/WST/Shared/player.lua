---@type "WildCHUD Swing Timer"
local addon_name = select(1, ...)
---@class addon_data
local addon_data = select(2, ...)
local L = addon_data.localization.get

--[[==========================================================================================]]--
--[[===================================== INITIALIZATION =====================================]]--
--[[==========================================================================================]]--

local player                = {}
addon_data.player           = player

local hunter

local MAINHAND_SLOT         = ItemLocation:CreateFromEquipmentSlot(INVSLOT_MAINHAND)
local OFFHAND_SLOT          = ItemLocation:CreateFromEquipmentSlot(INVSLOT_OFFHAND)
local RANGED_SLOT           = ItemLocation:CreateFromEquipmentSlot(INVSLOT_RANGED)

local GetSpellInfo          = addon_data.spells.GetSpellInfo
local IsCurrentSpell        = addon_data.spells.IsCurrentSpell
local IsQueuedSpell         = addon_data.spells.IsQueuedSpell
local IsSwingResetSpell     = addon_data.spells.IsSwingResetSpell
local IsExcludedSpell       = addon_data.spells.IsExcludedSpell
local IsSwingResetItemSpell = addon_data.items.IsSwingResetItemSpell
local IsExplosiveSpell      = addon_data.items.IsExplosiveSpell
local SimpleRound           = addon_data.utils.SimpleRound
local GetWeaponSpeed        = addon_data.utils.GetWeaponSpeed
local GetTimePreciseSec     = GetTimePreciseSec

-- Constants used for identifying the player
---@type ClassFile
local PLAYER_CLASS              = select(2, UnitClass("player"))
---@type WOWGUID
local PLAYER_GUID               = UnitGUID("player")
player.class                    = PLAYER_CLASS
player.guid                     = PLAYER_GUID
player.isRanged                 = PLAYER_CLASS == "HUNTER" or PLAYER_CLASS == "MAGE" or PLAYER_CLASS == "PRIEST" or PLAYER_CLASS == "WARLOCK"
player.isDruid                  = PLAYER_CLASS == "DRUID"
player.inCombat                 = false
player.isAttacking              = false
player.isMoving                 = false

-- Frame displaying player's swing timer
player.frame                    = nil

-- Values pertaining to the mainhand swing timer
player.mainSpeedBase            = GetWeaponSpeed(INVSLOT_MAINHAND)
player.mainSpeed                = player.mainSpeedBase
player.mainSwingTimer           = 0
player.mainSpeedPrev            = nil
player.mainID                   = GetInventoryItemID("player", 16)
player.mainSpeedChanged         = false
player.mainSpeedSecret          = false
player.mainSpeedDesync          = false

-- Values pertaining to the offhand swing timer
player.offSpeedBase             = GetWeaponSpeed(INVSLOT_OFFHAND)
player.offSpeed                 = player.offSpeedBase
player.offSwingTimer            = 0
player.offSpeedPrev             = nil
player.offID                    = GetInventoryItemID("player", 17)
player.offSpeedChanged          = false
player.offSpeedSecret           = false
player.offSpeedDesync           = false

-- Ranged weapon id for checking if the ranged weapon has been changed
player.rangedSpeedBase          = GetWeaponSpeed(INVSLOT_RANGED)
player.rangedSpeed              = player.rangedSpeedBase
player.rangedSpeedPrev          = nil
player.rangedID                 = GetInventoryItemID("player", 18)
player.rangedSpeedChanged       = false
player.rangedSpeedSecret        = false

-- Most recently measured attack speed scale
player.speedScale               = 1
player.rangedSpeedScale         = 1

-- Player's wielding states for checking whether to display conditional elements
player.hasTwoHand               = false
player.hasOffHand               = false
player.hasShield                = false
player.hasRanged                = false

-- Values for special handling of swing timers when swapping weapons
player.tsWeaponSwap             = nil
player.delayOffHand             = false

-- Value for limiting offhand swing timer when not attacking
local OFFHAND_IDLE_LIMIT        = 0.4500

-- Value for time spent casting past completion of the swing timer, used in case of cast failing/being canceled
local spell_overflow_duration   = 0

player.tsPrevUnqueuedSpell      = 0

-- Values for more precise calculation of swing timer after attack speed changes
player.tsPrevMhSwing            = 0
player.tsPrevOhSwing            = 0
player.tsPrevOhLimit            = 0
player.tsPrevAuraMain           = 0
player.tsPrevAuraOff            = 0
player.tsPrevParry              = 0
player.tsPrevSpeed              = 0
local BACKDATE_WINDOW           = 0.5000

-- Values for handling swing timer pushback due to facing or range issues
player.flagSwingError           = false
local mh_overflow               = 0
local oh_overflow               = 0
local SWING_ERROR_THRESHOLD     = 0.1000
local SWING_ERROR_PUSHBACK      = 0.5000

-- Values for proper handling of swing timer when shapeshifting as a druid
player.isShifting               = false
local shift_scale               = nil
local shift_speed               = nil

-- Seconds after which the bar is claimed to be idle
local IDLE_THRESHOLD            = 1.0000
-- Seconds over which the bar should fade
local FADE_DURATION             = 1.0000
local idleTime                  = 0
local fadingState               = 0

-- Values pertaining to UI sizing for quicker access
---@type Frame|StatusBar|Texture
local main_bar
---@type Texture
local main_spark
---@type FontString
local main_left_text
---@type FontString
local main_right_text
---@type Frame|StatusBar|Texture
local off_bar
---@type Texture
local off_spark
---@type FontString
local off_left_text
---@type FontString
local off_right_text

local settings                  = {}
player.default_settings         = {
    enabled = true,
    enable_onehanding = true,
    enable_dualwielding = true,
    enable_twohanding = true,
    width = 300,
    height = 12,
    fontsize = 10,
    point = "CENTER",
    rel_point = "CENTER",
    x_offset = 0,
    y_offset = -200,
    in_combat_alpha = 1.0,
    ooc_alpha = 0.25,
    fade_when_idle = false,
    is_locked = false,
    show_left_text = true,
    show_right_text = true,
    show_offhand = true,
    show_border = false,
    combined_bar = false,
    fill_empty = true,
    main_r = 0.1, main_g = 0.1, main_b = 0.9, main_a = 1.0,
    main_text_r = 1.0, main_text_g = 1.0, main_text_b = 1.0, main_text_a = 1.0,
    off_r = 0.1, off_g = 0.1, off_b = 0.9, off_a = 1.0,
    off_text_r = 1.0, off_text_g = 1.0, off_text_b = 1.0, off_text_a = 1.0,
    advanced_speed_scaling = true,
    swing_error_pushback = false,
}

function player.LoadSettings()
    settings = addon_data.settings.player

    hunter = addon_data.hunter
end

function player.RestoreDefaults()
    for setting, value in pairs(player.default_settings) do
        settings[setting] = value
    end
    player.UpdateVisualsOnSettingsChange()
    player.UpdateConfigPanelValues()
end

--[[============================================================================================]]--
--[[====================================== LOGIC RELATED =======================================]]--
--[[============================================================================================]]--

function player.OnUpdate(elapsed)
    if not settings.enabled then return end

    if player.isSwapping then
        if IsCurrentSpell(6603) then
            player.isAttacking = true
            player.isSwapping = false
        end
    end

    player.UpdateMainSwingTimer(elapsed)
    player.UpdateOffSwingTimer(elapsed)

    player.UpdateVisualsOnUpdate()
end

do
    ---@type FunctionContainer?
    local swapTimer = nil
    local swapFunc = function()
        player.isSwapping = false
    end

    function player.StartTargetSwapping()
        player.isSwapping = true
        if swapTimer then
            swapTimer:Cancel()
        end
        swapTimer = C_Timer.NewTimer(0.500, swapFunc)
    end
end

function player.OnPlayerLogin()
    player.UpdateMainWeapon()
    player.UpdateOffWeapon()
    player.UpdateRangedWeapon()
end

function player.ScaleMainSwingTimer()
    local ts = GetTimePreciseSec()

    if player.isShifting then return end

    local dtPivot
    if player.tsPrevAuraMain ~= 0 then
        dtPivot = ts - player.tsPrevAuraMain
        player.tsPrevAuraMain = 0
    else
        dtPivot = ts - player.tsPrevSpeed
    end
    if player.mainSpeedChanged
            and player.mainSpeedPrev
            and player.mainSpeed then
        local speed = player.mainSpeed
        local scale = speed / player.mainSpeedPrev
        local timer = player.mainSwingTimer
        if settings.advanced_speed_scaling and dtPivot < BACKDATE_WINDOW then
            local post = dtPivot < timer and dtPivot or timer
            local pre = timer - post
            timer = scale * pre + post

            local dtParry = ts - player.tsPrevParry
            if dtParry < dtPivot then
                post = dtParry
                pre = timer - post
                local maxParryHaste = speed * 0.80
                if pre > maxParryHaste then
                    timer = maxParryHaste + post
                else
                    timer = pre + post
                end
            end
        else
            timer = timer * scale
        end
        addon_data.utils.DebugPrint("SCALE", string.format("%.3f/%.3f -> %.3f/%.3f", player.mainSwingTimer, player.mainSpeedPrev, timer, player.mainSpeed))
        player.mainSwingTimer = timer
        player.tsPrevMhSwing = ts - timer
    end
end

function player.ScaleOffSwingTimer()
    local ts = GetTimePreciseSec()

    local dtPivot
    if player.tsPrevAuraOff ~= 0 then
        dtPivot = ts - player.tsPrevAuraOff
        player.tsPrevAuraOff = 0
    else
        dtPivot = ts - player.tsPrevSpeed
    end
    local inBackdateWindow = dtPivot < BACKDATE_WINDOW
    if player.offSpeedChanged
            and player.hasOffHand
            and player.offSpeedPrev
            and player.offSpeed then
        local speed = player.offSpeed
        local scale = speed / player.offSpeedPrev
        local timer = player.offSwingTimer
        if settings.advanced_speed_scaling and inBackdateWindow then
            local post = dtPivot < timer and dtPivot or timer
            local pre = timer - post
            timer = scale * pre + post

            if not player.isAttacking then
                local limit = OFFHAND_IDLE_LIMIT * speed
                if timer > limit then
                    timer = limit
                end
            end
        else
            timer = timer * scale
        end
        player.offSwingTimer = timer
        player.tsPrevOhSwing = ts - timer
    end
end

function player.OnAttackSpeedChanged()
    if not settings.enabled then return end

    player.tsPrevSpeed = GetTimePreciseSec()

    player.UpdateMainWeaponSpeed()
    player.UpdateOffWeaponSpeed()
    player.UpdateRangedWeaponSpeed()

    if player.isShifting then
        local new_spd_mh = player.mainSpeed
        shift_speed = new_spd_mh
        if not shift_scale then
            shift_scale = new_spd_mh / player.mainSpeedPrev
            player.mainSpeed = player.mainSpeedPrev
            return
        else
            player.mainSpeed = new_spd_mh / shift_scale
            player.mainSpeedChanged = player.mainSpeed ~= player.mainSpeedPrev
        end
    end
end

function player.OnInventoryChange()
    local oldMainID   = player.mainID
    local oldOffID    = player.offID
    local oldRangedID = player.rangedID

    local HAD_OFFHAND = player.hasOffHand
    local HAD_TWOHAND = player.hasTwoHand

    local resetTimers = false

    player.UpdateMainWeapon()
    player.UpdateOffWeapon()
    player.UpdateRangedWeapon()

    if player.mainID ~= oldMainID or player.offID ~= oldOffID or player.rangedID ~= oldRangedID then
        resetTimers = true
    end

    if resetTimers then
        local elapsed
        if player.tsWeaponSwap then
            elapsed = GetTimePreciseSec() - player.tsWeaponSwap
            --arbitrary 1s bound for SPELL_UPDATE_COOLDOWN event being related to weapon swap
            if elapsed > 1 then elapsed = nil end
        end
        player.ResetMainSwingTimer(elapsed)
        if player.delayOffhand then
            player.DelayOffSwingTimer(elapsed)
        else
            player.ResetOffSwingTimer(elapsed)
        end

        ---Temporary patch for bugged WoW: Forever weapon swap handling.
        if player.hasOffHand and addon_data.utils.IsForeverWow() then
            if HAD_OFFHAND then
                player.UpdateOffSwingTimer(player.offSpeed * 0.5)
            elseif HAD_TWOHAND then
                player.UpdateOffSwingTimer(player.offSpeed * (1 - OFFHAND_IDLE_LIMIT))
            else
                player.DelayOffSwingTimer(elapsed)
            end
        end
    end
end

function player.UpdateMainWeapon()
    player.mainID           = GetInventoryItemID("player", INVSLOT_MAINHAND)
    player.mainSpeedBase    = GetWeaponSpeed(INVSLOT_MAINHAND)

    if C_Item.DoesItemExist(MAINHAND_SLOT) then
        player.hasTwoHand   = C_Item.GetItemInventoryType(MAINHAND_SLOT) == Enum.InventoryType.Index2HweaponType
    else
        player.hasTwoHand   = false
    end

    player.UpdateMainWeaponSpeed()
end

function player.UpdateOffWeapon()
    player.offID            = GetInventoryItemID("player", INVSLOT_OFFHAND)
    player.offSpeedBase     = GetWeaponSpeed(INVSLOT_OFFHAND)

    if C_Item.DoesItemExist(OFFHAND_SLOT) then
        local itemType = C_Item.GetItemInventoryType(OFFHAND_SLOT)
        player.hasOffHand   = itemType == Enum.InventoryType.IndexWeaponType or
                                itemType == Enum.InventoryType.IndexWeaponoffhandType
        player.hasShield    = itemType == Enum.InventoryType.IndexShieldType
    else
        player.hasOffHand   = false
        player.hasShield    = false
    end

    player.UpdateOffWeaponSpeed()
    player.UpdateOffHandDisplay()
end

function player.UpdateRangedWeapon()
    player.rangedID         = GetInventoryItemID("player", INVSLOT_RANGED)
    player.rangedSpeedBase  = GetWeaponSpeed(INVSLOT_RANGED)

    if C_Item.DoesItemExist(RANGED_SLOT) then
        local itemType = C_Item.GetItemInventoryType(RANGED_SLOT)
        player.hasRanged    = itemType == Enum.InventoryType.IndexRangedType or
                                itemType == Enum.InventoryType.IndexRangedrightType or
                                itemType == Enum.InventoryType.IndexThrownType
    else
        player.hasRanged    = false
    end

    player.UpdateRangedWeaponSpeed()
    hunter.UpdateRangedDisplay()
end

function player.UpdateMainWeaponSpeed()
    local attackSpeed, _ = UnitAttackSpeed("player")
    player.SetMainWeaponSpeed(attackSpeed)
end

function player.UpdateOffWeaponSpeed()
    local _, offhandAttackSpeed = UnitAttackSpeed("player")
    if not offhandAttackSpeed then return end
    player.SetOffWeaponSpeed(offhandAttackSpeed)
end

function player.UpdateRangedWeaponSpeed()
    local speed, _, _, _, _, _  = UnitRangedDamage("player")
    if issecretvalue(speed) or speed == 0 then return end

    if not issecretvalue(speed) then
        player.rangedSpeedSecret = false
        player.SetRangedWeaponSpeed(speed)
    else
        player.rangedSpeedSecret = true
        player.SetRangedWeaponSpeed(player.rangedSpeedScale * player.rangedSpeedBase)
    end
end

function player.SetMainWeaponSpeed(speed)
    local isSecret  = issecretvalue(speed)
    local nearStart = player.mainSwingTimer < player.mainSpeed / 2
    local canScale  = not isSecret and (not player.mainSpeedSecret or not player.inCombat)

    addon_data.utils.DebugPrint(string.format("%.3f", player.mainSpeed), "->", string.format("%.3f", speed), "wasS?", player.mainSpeedSecret, "isS?", isSecret, string.format("%.3f/%.3f", player.mainSwingTimer, player.mainSpeed))

    if canScale then
        player.mainSpeedDesync = false

        main_bar:SetMinMaxValues(0, speed)
        player.mainSpeedPrev = player.mainSpeed
        player.mainSpeed = speed
        player.mainSpeedChanged = speed ~= player.mainSpeedPrev
        player.speedScale = speed / player.mainSpeedBase
        player.ScaleMainSwingTimer()
    elseif nearStart then
        main_bar:SetMinMaxValues(0, speed)
        if not isSecret then
            player.mainSpeedDesync = false

            player.mainSpeedPrev = player.mainSpeed
            player.mainSpeed = speed
            player.mainSpeedChanged = speed ~= player.mainSpeedPrev
            player.speedScale = speed / player.mainSpeedBase
        else
            player.mainSpeedDesync = true
        end
    end

    player.mainSpeedSecret = isSecret
end

function player.SetOffWeaponSpeed(speed)
    if not player.hasOffHand then return end

    local isSecret  = issecretvalue(speed)
    local nearStart = player.offSwingTimer < player.offSpeed / 2
    local canScale  = not isSecret and (not player.offSpeedSecret or not player.inCombat)

    if canScale then
        player.offSpeedDesync = false

        off_bar:SetMinMaxValues(0, speed)
        player.offSpeedPrev = player.offSpeed
        player.offSpeed = speed
        player.offSpeedChanged = speed ~= player.offSpeedPrev
        player.speedScale = speed / player.offSpeedBase
        player.ScaleOffSwingTimer()
    elseif nearStart then
        off_bar:SetMinMaxValues(0, speed)
        if not isSecret then
            player.offSpeedDesync = false

            player.offSpeedPrev = player.offSpeed
            player.offSpeed = speed
            player.offSpeedChanged = speed ~= player.offSpeedPrev
            player.speedScale = speed / player.offSpeedBase
        else
            player.offSpeedDesync = true
        end
    end

    player.offSpeedSecret = isSecret
end

function player.SetRangedWeaponSpeed(speed)
    if not player.hasRanged then return end
    if player.rangedSpeedSecret then return end

    player.rangedSpeedPrev = player.rangedSpeed
    player.rangedSpeed = speed
    player.rangedSpeedChanged = speed ~= player.rangedSpeedPrev
    player.rangedSpeedScale = speed / player.rangedSpeedBase
    if player.rangedSpeedChanged then
        if not hunter.auto_shot_ready then
            hunter.shotTimer = hunter.shotTimer * (speed / player.rangedSpeedPrev)
        end
    end
    hunter.UpdateShootCastSpeed()
    hunter.UpdateStatusBarBounds()
end

function player.ResetMainSwingTimer(carry)
    local ts = GetTimePreciseSec()
    player.tsPrevMhSwing = ts - (carry or 0)
    mh_overflow = 0
    player.mainSwingTimer = 0
    idleTime = 0
    if carry then
        player.UpdateMainSwingTimer(carry)
    end
    if player.isShifting then
        player.isShifting = false
        if shift_speed then
            player.mainSpeed = shift_speed
            player.mainSpeedChanged = true
            player.tsPrevSpeed = ts
            player.ScaleMainSwingTimer()
        end
        shift_scale = nil
        shift_speed = nil
    end
end

function player.ResetOffSwingTimer(carry)
    if player.hasOffHand then
        local ts = GetTimePreciseSec()
        player.tsPrevOhSwing = ts - (carry or 0)
        oh_overflow = 0
        player.offSwingTimer = 0
        if carry then
            player.UpdateOffSwingTimer(carry)
        end
    end
end

function player.DelayOffSwingTimer(carry)
    if player.hasOffHand then
        local offhandDelay = player.mainSpeed - player.offSpeed / 2
        player.ResetOffSwingTimer((carry or 0) - offhandDelay)
    end
end

function player.OnSpellUpdateCooldown(spellID)
    -- nil, 3018 (shoot), and 2764 (throw) fire on a weapon or ranged swap in combat
    -- 3018 (shoot) and 2764 (throw) fire on a weapon swap out of combat
    if spellID == nil or spellID == 3018 or spellID == 2764 then
        player.tsWeaponSwap = GetTimePreciseSec()
    end
end

local RESET_SPELL_CLASSES = {
    ["WARRIOR"] = true,
    ["DRUID"] = true,
}

local function isResetSpell(spellID)
    if IsSwingResetItemSpell(spellID) then return true end
    if IsSwingResetSpell(spellID) then return true end

    return false
end

local function isExcludedSpell(spellID)
    if IsExplosiveSpell(spellID) then return true end
    if IsExcludedSpell(spellID) then return true end

    return false
end


---When a player's non-instant, non-queued spell cast concludes, there are four distinct effects that this can have on the swing timer.
---
---First, if the cast succeeds, then the swing timer will be reset.
---
---Second, if the cast is canceled, interrupted, or otherwise fails before the swing timer has fully progressed (ready to swing), then 
---the swing timer will not be effected, and the swing will go off at the normal time.
---
---Third, if the cast is canceled, interrupted, or otherwise fails after the swing timer as fully progressed (would have swung if not 
---for the spell being cast) and the player has an attack queued (is auto attacking), then the swing timer will be reset and the overflow 
---(that casting duration which exceeded the expected swing time) will be removed from the time until the next swing. This can be 
---visualized as the swing timer having reset as normal at the expected time, but without a swing having had occurred.
---
---Fourth, if the cast is canceled, interrupted, or otherwise fails after the swing timer has fully progressed but the player does not 
---have an attack queued, then the swing timer will not be reset, instead remaining fully progressed to attack immediately after the 
---player initiates an attack.
---@param unit UnitId
---@param spellID SpellID
---@param didCastSucceed? true|false
local function CheckSpellSwingReset(unit, spellID, didCastSucceed)
    if unit ~= "player" then return end

    if isExcludedSpell(spellID) then return end

    --Filter this functionality for only approved classes. Temporary? Goal classes would be Warrior, Rogue, Shaman, Paladin, Hunter.
    if not RESET_SPELL_CLASSES[PLAYER_CLASS] then return end

    local isInstant = GetSpellInfo(spellID).castTime <= 0

    if isInstant and not (didCastSucceed and isResetSpell(spellID)) then return end

    if didCastSucceed then
        player.ResetMainSwingTimer()
        player.ResetOffSwingTimer()
    else
        if player.mainSwingTimer > player.mainSpeed and spell_overflow_duration > 0 and player.isAttacking then
            player.ResetMainSwingTimer(spell_overflow_duration)
        end
    end
    spell_overflow_duration = 0
end

function player.OnUnitSpellCastSucceeded(unit, spellID)
    if unit ~= "player" then return end

    if not IsQueuedSpell(spellID) then
        player.tsPrevUnqueuedSpell = GetTimePreciseSec()
        CheckSpellSwingReset("player", spellID, true)
    end
end

function player.OnUnitSpellCastInterrupted(unit, spellID)
    CheckSpellSwingReset(unit, spellID, false)
end

function player.OnUnitSpellCastFailed(unit, spellID)
    CheckSpellSwingReset(unit, spellID, false)
end

function player.OnUnitSpellCastFailedQuiet(unit, spellID)
    CheckSpellSwingReset(unit, spellID, false)
end

function player.LimitOffSwingTimer()
    if player.hasOffHand then
        local limit = OFFHAND_IDLE_LIMIT * player.offSpeed
        if player.offSwingTimer > limit then
            player.tsPrevOhLimit = GetTimePreciseSec()
            player.offSwingTimer = limit
            return true
        else
            return false
        end
    end
end

function player.OnInCombatChanged(inCombat)
    player.inCombat = inCombat
    player.frame:SetAlpha(inCombat and settings.in_combat_alpha or settings.ooc_alpha)
end

function player.ZeroizeSwingTimers()
    player.mainSwingTimer = player.mainSpeed
    player.offSwingTimer = player.offSpeed * OFFHAND_IDLE_LIMIT
end

function player.OnUiErrorMessage()
    if settings.swing_error_pushback then
        player.flagSwingError = true
    end
end

function player.UpdateMainSparkDisplay()
    if player.mainSpeedDesync then
        main_spark:Hide()
    else
        if addon_data.settings.appearance.sparks and player.mainSwingTimer < player.mainSpeed then
            main_spark:Show()
            local bar_size = min(player.mainSwingTimer * settings.width / player.mainSpeed, settings.width)
            if settings.fill_empty then
                main_spark:SetPoint("LEFT", bar_size - 8, 0)
            else
                main_spark:SetPoint("RIGHT", -bar_size + 8, 0)
            end
        else
            main_spark:Hide()
        end
    end
end

function player.UpdateOffSparkDisplay()
    if player.hasOffHand then
        if player.offSpeedDesync then
            off_spark:Hide()
        else
            if player.offSwingTimer < 0 then
                off_spark:Hide()
            elseif settings.show_offhand and (settings.combined_bar or addon_data.settings.appearance.sparks and player.offSwingTimer < player.offSpeed) then
                off_spark:Show()
                local bar_size = min(player.offSwingTimer * settings.width / player.offSpeed, settings.width)
                if settings.fill_empty then
                    off_spark:SetPoint("LEFT", bar_size - 8, 0)
                else
                    off_spark:SetPoint("RIGHT", -bar_size + 8, 0)
                end
            else
                off_spark:Hide()
            end
        end
    else
        off_spark:Hide()
    end
end

function player.UpdateMainSwingTimer(elapsed)
    if settings.enabled then
        local mainSpeed      = player.mainSpeed
        local mainSwingTimer = player.mainSwingTimer + elapsed
        local overflow       = mainSwingTimer - mainSpeed

        if not player.mainSpeedDesync and mainSwingTimer > mainSpeed then
            mainSwingTimer = mainSpeed
        end

        if overflow < elapsed then
            spell_overflow_duration = 0
        end

        if overflow > 0 then
            if player.isAttacking then
                mh_overflow = mh_overflow + overflow
                if player.flagSwingError and mh_overflow > SWING_ERROR_THRESHOLD then
                    mainSwingTimer = mainSwingTimer - (SWING_ERROR_PUSHBACK - SWING_ERROR_THRESHOLD)
                    player.tsPrevMhSwing = GetTimePreciseSec() - mainSwingTimer
                    mh_overflow = 0
                end
            end
            if UnitCastingInfo("player") then
                spell_overflow_duration = spell_overflow_duration + overflow
            end
            idleTime = idleTime + overflow
        end

        player.mainSwingTimer = mainSwingTimer
        if settings.fill_empty then
            main_bar:SetValue(mainSwingTimer)
        else
            main_bar:SetValue(mainSpeed - mainSwingTimer)
        end
        main_right_text:SetText(max(SimpleRound(mainSpeed - mainSwingTimer, 0.1), 0))

        player.UpdateMainSparkDisplay()
    end
end

function player.UpdateOffSwingTimer(elapsed)
    if settings.enabled then
        if player.hasOffHand then
            local offSpeed      = player.offSpeed
            local offSwingTimer = player.offSwingTimer + elapsed

            if not player.isAttacking and offSwingTimer > OFFHAND_IDLE_LIMIT * offSpeed then
                offSwingTimer = OFFHAND_IDLE_LIMIT * offSpeed
            end

            local overflow = offSwingTimer - offSpeed

            if overflow > 0 then
                oh_overflow = oh_overflow + overflow
                if player.flagSwingError and oh_overflow > SWING_ERROR_THRESHOLD then
                    offSwingTimer = offSwingTimer - (SWING_ERROR_PUSHBACK - SWING_ERROR_THRESHOLD)
                    player.tsPrevOhSwing = GetTimePreciseSec() - offSwingTimer
                    oh_overflow = 0
                end
            end

            player.offSwingTimer = offSwingTimer
            if settings.fill_empty then
                off_bar:SetValue(offSwingTimer)
            else
                off_bar:SetValue(offSpeed - offSwingTimer)
            end
            off_right_text:SetText(max(SimpleRound(offSpeed - offSwingTimer, 0.1), 0))

            player.UpdateOffSparkDisplay()
        end
    end
end

function WildCHUD_GetSwingTimers()
    return player.mainSwingTimer, player.offSwingTimer
end

--[[============================================================================================]]--
--[[===================================== VISUALS RELATED ======================================]]--
--[[============================================================================================]]--

function player.UpdateOffHandDisplay()
    local frame = player.frame
    if player.hasOffHand and settings.show_offhand and not settings.combined_bar then
        frame:SetHeight(settings.height * 2 + 2)
        off_bar:Show()
        off_left_text:SetShown(settings.show_left_text)
        off_right_text:SetShown(settings.show_right_text)
    else
        frame:SetHeight(settings.height)
        off_bar:Hide()
        off_left_text:Hide()
        off_right_text:Hide()
    end

    player.UpdateOffSparkDisplay()

    addon_data.appearance.UpdateExampleFrameSettings()
end

function player.UpdateVisualsOnUpdate()
    local frame = player.frame
    if settings.enabled and (
        player.hasTwoHand and settings.enable_twohanding or
        player.hasOffHand and settings.enable_dualwielding or
        not (player.hasTwoHand or player.hasOffHand) and settings.enable_onehanding
    ) then
        if not frame:IsShown() then
            player.UpdateVisualsOnSettingsChange()
        end
        if settings.fade_when_idle then
            if player.isAttacking then
                idleTime = 0
            end
            if idleTime < IDLE_THRESHOLD then
                if fadingState > 0 then
                    fadingState = 0
                    frame:SetAlpha(player.inCombat and settings.in_combat_alpha or settings.ooc_alpha)
                end
            else
                if fadingState == 0 then
                    fadingState = 1
                elseif fadingState == 1 then
                    local settingsAlpha = player.inCombat and settings.in_combat_alpha or settings.ooc_alpha
                    local fadeTime = idleTime - IDLE_THRESHOLD
                    local fadePercent = max(1 - fadeTime / FADE_DURATION, 0)
                    frame:SetAlpha(fadePercent * settingsAlpha)
                    if fadePercent == 0 then
                        fadingState = 2
                    end
                end
            end
        end
    else
        local edit = _G.WildCHUDFrame and _G.WildCHUDFrame.edit and _G.WildCHUDFrame.edit.on
        if not (edit and settings.enabled) then frame:Hide() end
    end
end

function player.UpdateVisualsOnSettingsChange()
    local frame = player.frame
    if settings.enabled and (
        player.hasTwoHand and settings.enable_twohanding or
        player.hasOffHand and settings.enable_dualwielding or
        not (player.hasTwoHand or player.hasOffHand) and settings.enable_onehanding
    ) then
        frame:Show()
        frame:ClearAllPoints()
        frame:SetPoint(settings.point, UIParent, settings.rel_point, settings.x_offset, settings.y_offset)
        frame:SetWidth(settings.width)
        frame:SetAlpha(player.inCombat and settings.in_combat_alpha or settings.ooc_alpha)
        if player.hasOffHand and settings.show_offhand and not settings.combined_bar then
            frame:SetHeight((settings.height * 2) + 2)
        else
            frame:SetHeight(settings.height)
        end

        addon_data.appearance.SetupFrame(frame, settings.show_border)

        addon_data.appearance.SetupBar(main_bar, settings.show_border)
        addon_data.appearance.SetupBar(off_bar, settings.show_border)

        main_bar:SetStatusBarColor(settings.main_r, settings.main_g, settings.main_b, settings.main_a)
        off_bar:SetStatusBarColor(settings.off_r, settings.off_g, settings.off_b, settings.off_a)

        main_bar:SetHeight(settings.height)
        off_bar:SetHeight(settings.height)

        main_spark:SetSize(16, settings.height)
        main_spark:ClearPoint("LEFT")
        main_spark:ClearPoint("RIGHT")
        off_spark:SetSize(16, settings.height)
        off_spark:ClearPoint("LEFT")
        off_spark:ClearPoint("RIGHT")

        if player.mainSwingTimer then
            if settings.fill_empty then
                main_bar:SetValue(player.mainSwingTimer)
                if player.hasOffHand then
                    off_bar:SetValue(player.offSwingTimer)
                end
            else
                main_bar:SetValue(player.mainSpeed - player.mainSwingTimer)
                if player.hasOffHand then
                    off_bar:SetValue(player.offSpeed - player.offSwingTimer)
                end
            end
        end

        player.UpdateMainSparkDisplay()
        player.UpdateOffSparkDisplay()

        main_left_text:SetPoint("TOPLEFT", 5, -(settings.height / 2) + (settings.fontsize / 2))
        main_left_text:SetTextColor(settings.main_text_r, settings.main_text_g, settings.main_text_b, settings.main_text_a)
        main_left_text:SetFont(addon_data.utils.GetFont(), settings.fontsize)
        main_right_text:SetPoint("TOPRIGHT", -5, -(settings.height / 2) + (settings.fontsize / 2))
        main_right_text:SetTextColor(settings.main_text_r, settings.main_text_g, settings.main_text_b, settings.main_text_a)
        main_right_text:SetFont(addon_data.utils.GetFont(), settings.fontsize)

        main_left_text:SetShown(settings.show_left_text)
        main_right_text:SetShown(settings.show_right_text)

        off_left_text:SetPoint("BOTTOMLEFT", 5, (settings.height / 2) - (settings.fontsize / 2))
        off_left_text:SetTextColor(settings.off_text_r, settings.off_text_g, settings.off_text_b, settings.off_text_a)
        off_left_text:SetFont(addon_data.utils.GetFont(), settings.fontsize)
        off_right_text:SetPoint("BOTTOMRIGHT", -5, (settings.height / 2) - (settings.fontsize / 2))
        off_right_text:SetTextColor(settings.off_text_r, settings.off_text_g, settings.off_text_b, settings.off_text_a)
        off_right_text:SetFont(addon_data.utils.GetFont(), settings.fontsize)

        if player.hasOffHand and settings.show_offhand and not settings.combined_bar then
            off_bar:Show()
            off_left_text:SetShown(settings.show_left_text)
            off_right_text:SetShown(settings.show_right_text)
        else
            off_bar:Hide()
            off_left_text:Hide()
            off_right_text:Hide()
        end

        if (not settings.swing_error_pushback) then
            player.flagSwingError = false
        end

        fadingState = 0
        idleTime = 0
    else
        frame:Hide()
    end
end

function player.OnFrameDragStart()
    if not settings.is_locked then
        player.frame:StartMoving()
    end
end

function player.OnFrameDragStop()
    local frame = player.frame
    frame:StopMovingOrSizing()
    local point, _, rel_point, x_offset, y_offset = frame:GetPoint()
    if x_offset < 20 and x_offset > -20 then
        x_offset = 0
    end
    settings.point = point
    settings.rel_point = rel_point
    settings.x_offset = SimpleRound(x_offset, 1)
    settings.y_offset = SimpleRound(y_offset, 1)
    player.UpdateVisualsOnSettingsChange()
    player.UpdateConfigPanelValues()
end

function player.InitializeVisuals()
    player.frame = CreateFrame("Frame", addon_name .. "PlayerFrame", UIParent)
    local frame = player.frame
    frame:SetMovable(true)
    frame:EnableMouse(not settings.is_locked)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", player.OnFrameDragStart)
    frame:SetScript("OnDragStop", player.OnFrameDragStop)

    -- Create a holder frame for raising text frame level
    frame.textFrame = CreateFrame("Frame", nil, frame)
    frame.textFrame:SetFrameLevel(10)
    frame.textFrame:SetAllPoints()

    -- Create a holder frame for raising spark frame level
    frame.sparkFrame = CreateFrame("Frame", nil, frame)
    frame.sparkFrame:SetFrameLevel(9)
    frame.sparkFrame:SetAllPoints()

    -- Create the main hand bar
    frame.main_bar = CreateFrame("StatusBar", nil, frame)
    main_bar = frame.main_bar
    main_bar:SetPoint("LEFT")
    main_bar:SetPoint("RIGHT")
    main_bar:SetPoint("TOP")
    -- Create the main spark
    frame.main_spark = frame.sparkFrame:CreateTexture(nil,"OVERLAY")
    main_spark = frame.main_spark
    main_spark:SetPoint("TOP")
    main_spark:SetTexture('Interface/AddOns/WildCHUD/WST/images/Spark')
    -- Create the main hand bar left text
    main_bar.left_text = frame.textFrame:CreateFontString(nil, "OVERLAY")
    main_left_text = main_bar.left_text
    main_left_text:SetFont(addon_data.utils.GetFont(), settings.fontsize)
    main_left_text:SetText(L"Main-Hand")
    main_left_text:SetJustifyV("MIDDLE")
    main_left_text:SetJustifyH("LEFT")
    -- Create the main hand bar right text
    main_bar.right_text = frame.textFrame:CreateFontString(nil, "OVERLAY")
    main_right_text = main_bar.right_text
    main_right_text:SetFont(addon_data.utils.GetFont(), settings.fontsize)
    main_right_text:SetJustifyV("MIDDLE")
    main_right_text:SetJustifyH("RIGHT")

    -- Create the off hand bar
    frame.off_bar = CreateFrame("StatusBar", nil, frame)
    off_bar = frame.off_bar
    off_bar:SetPoint("LEFT")
    off_bar:SetPoint("RIGHT")
    off_bar:SetPoint("BOTTOM")
    -- Create the off spark
    frame.off_spark = frame.sparkFrame:CreateTexture(nil,"OVERLAY")
    off_spark = frame.off_spark
    off_spark:SetPoint("BOTTOM")
    off_spark:SetTexture('Interface/AddOns/WildCHUD/WST/images/Spark')
    -- Create the off hand bar left text
    off_bar.left_text = frame.textFrame:CreateFontString(nil, "OVERLAY")
    off_left_text = off_bar.left_text
    off_left_text:SetFont(addon_data.utils.GetFont(), settings.fontsize)
    off_left_text:SetText(L"Off-Hand")
    off_left_text:SetJustifyV("MIDDLE")
    off_left_text:SetJustifyH("LEFT")
    -- Create the off hand bar right text
    off_bar.right_text = frame.textFrame:CreateFontString(nil, "OVERLAY")
    off_right_text = off_bar.right_text
    off_right_text:SetFont(addon_data.utils.GetFont(), settings.fontsize)
    off_right_text:SetJustifyV("MIDDLE")
    off_right_text:SetJustifyH("RIGHT")

    player.UpdateVisualsOnSettingsChange()
    player.UpdateVisualsOnUpdate()
    frame:Show()
end

--[[============================================================================================]]--
--[[================================== CONFIG WINDOW RELATED ===================================]]--
--[[============================================================================================]]--

local config = addon_data.config

function player.UpdateConfigPanelValues()
    local panel = player.config_frame
    panel.enabled_checkbox:SetChecked(settings.enabled)
    panel.one_handing_checkbox:SetChecked(settings.enable_onehanding)
    panel.dual_wielding_checkbox:SetChecked(settings.enable_dualwielding)
    panel.two_handing_checkbox:SetChecked(settings.enable_twohanding)
    panel.enabled_checkbox:SetChecked(settings.enabled)
    panel.enabled_checkbox:SetChecked(settings.enabled)
    panel.show_offhand_checkbox:SetChecked(settings.show_offhand)
    panel.show_border_checkbox:SetChecked(settings.show_border)
    panel.combined_bar_checkbox:SetChecked(settings.combined_bar)
    panel.fill_empty_checkbox:SetChecked(settings.fill_empty)
    panel.show_left_text_checkbox:SetChecked(settings.show_left_text)
    panel.show_right_text_checkbox:SetChecked(settings.show_right_text)
    panel.fade_when_idle_checkbox:SetChecked(settings.fade_when_idle)
    panel.width_editbox:SetText(tostring(settings.width))
    panel.width_editbox:SetCursorPosition(0)
    panel.height_editbox:SetText(tostring(settings.height))
    panel.height_editbox:SetCursorPosition(0)
    panel.fontsize_editbox:SetText(tostring(settings.fontsize))
    panel.fontsize_editbox:SetCursorPosition(0)
    panel.x_offset_editbox:SetText(tostring(settings.x_offset))
    panel.x_offset_editbox:SetCursorPosition(0)
    panel.y_offset_editbox:SetText(tostring(settings.y_offset))
    panel.y_offset_editbox:SetCursorPosition(0)
    panel.main_color_picker.foreground:SetColorTexture(
        settings.main_r, settings.main_g, settings.main_b, settings.main_a)
    panel.main_text_color_picker.foreground:SetColorTexture(
        settings.main_text_r, settings.main_text_g, settings.main_text_b, settings.main_text_a)
    panel.off_color_picker.foreground:SetColorTexture(
        settings.off_r, settings.off_g, settings.off_b, settings.off_a)
    panel.off_text_color_picker.foreground:SetColorTexture(
        settings.off_text_r, settings.off_text_g, settings.off_text_b, settings.off_text_a)
    panel.in_combat_alpha_slider:SetValue(settings.in_combat_alpha)
    panel.in_combat_alpha_slider.editbox:SetCursorPosition(0)
    panel.ooc_alpha_slider:SetValue(settings.ooc_alpha)
    panel.ooc_alpha_slider.editbox:SetCursorPosition(0)
    panel.advanced_speed_scaling:SetChecked(settings.advanced_speed_scaling)
    panel.swing_error_pushback:SetChecked(settings.swing_error_pushback)
end

function player.EnabledCheckBoxOnClick(self)
    settings.enabled = self:GetChecked()
    player.UpdateVisualsOnSettingsChange()
end

function player.OneHandingCheckBoxOnClick(self)
    settings.enable_onehanding = self:GetChecked()
    player.UpdateVisualsOnSettingsChange()
end

function player.DualWieldingCheckBoxOnClick(self)
    settings.enable_dualwielding = self:GetChecked()
    player.UpdateVisualsOnSettingsChange()
end

function player.TwoHandingCheckBoxOnClick(self)
    settings.enable_twohanding = self:GetChecked()
    player.UpdateVisualsOnSettingsChange()
end

function player.ShowOffHandCheckBoxOnClick(self)
    settings.show_offhand = self:GetChecked()
    player.UpdateVisualsOnSettingsChange()
end

function player.ShowBorderCheckBoxOnClick(self)
    settings.show_border = self:GetChecked()
    player.UpdateVisualsOnSettingsChange()
    addon_data.warrior.UpdateVisualsOnSettingsChange()
end

function player.CombinedBarCheckBoxOnClick(self)
    settings.combined_bar = self:GetChecked()
    player.UpdateVisualsOnSettingsChange()
end

function player.FillEmptyCheckBoxOnClick(self)
    settings.fill_empty = self:GetChecked()
    player.UpdateVisualsOnSettingsChange()
    if PLAYER_CLASS == "WARRIOR" then
        addon_data.warrior.OnBarChanged()
    elseif PLAYER_CLASS == "PALADIN" then
        addon_data.paladin.OnBarChanged()
    end
end

function player.ShowLeftTextCheckBoxOnClick(self)
    settings.show_left_text = self:GetChecked()
    player.UpdateVisualsOnSettingsChange()
end

function player.ShowRightTextCheckBoxOnClick(self)
    settings.show_right_text = self:GetChecked()
    player.UpdateVisualsOnSettingsChange()
end

function player.WidthEditBoxOnEnter(self)
    settings.width = tonumber(self:GetText())
    player.UpdateVisualsOnSettingsChange()
    if PLAYER_CLASS == "WARRIOR" then
        addon_data.warrior.OnBarChanged()
    elseif PLAYER_CLASS == "PALADIN" then
        addon_data.paladin.OnBarChanged()
    end
end

function player.HeightEditBoxOnEnter(self)
    settings.height = tonumber(self:GetText())
    player.UpdateVisualsOnSettingsChange()
end

function player.FontSizeEditBoxOnEnter(self)
    settings.fontsize = tonumber(self:GetText())
    player.UpdateVisualsOnSettingsChange()
end

function player.XOffsetEditBoxOnEnter(self)
    settings.x_offset = tonumber(self:GetText())
    player.UpdateVisualsOnSettingsChange()
end

function player.YOffsetEditBoxOnEnter(self)
    settings.y_offset = tonumber(self:GetText())
    player.UpdateVisualsOnSettingsChange()
end

function player.MainColorPickerOnClick()
    local colorTable = settings
    local r = "main_r"
    local g = "main_g"
    local b = "main_b"
    local a = "main_a"
    local updateFunc = function()
        player.UpdateConfigPanelValues()
        player.UpdateVisualsOnSettingsChange()
    end

    config.setup_color_picker(colorTable, r, g, b, a, updateFunc)
end

function player.MainTextColorPickerOnClick()
    local colorTable = settings
    local r = "main_text_r"
    local g = "main_text_g"
    local b = "main_text_b"
    local a = "main_text_a"
    local updateFunc = function()
        player.UpdateConfigPanelValues()
        player.UpdateVisualsOnSettingsChange()
    end

    config.setup_color_picker(colorTable, r, g, b, a, updateFunc)
end

function player.OffColorPickerOnClick()
    local colorTable = settings
    local r = "off_r"
    local g = "off_g"
    local b = "off_b"
    local a = "off_a"
    local updateFunc = function()
        player.UpdateConfigPanelValues()
        player.UpdateVisualsOnSettingsChange()
    end

    config.setup_color_picker(colorTable, r, g, b, a, updateFunc)
end

function player.OffTextColorPickerOnClick()
    local colorTable = settings
    local r = "off_text_r"
    local g = "off_text_g"
    local b = "off_text_b"
    local a = "off_text_a"
    local updateFunc = function()
        player.UpdateConfigPanelValues()
        player.UpdateVisualsOnSettingsChange()
    end

    config.setup_color_picker(colorTable, r, g, b, a, updateFunc)
end

function player.CombatAlphaOnValChange(self)
    settings.in_combat_alpha = tonumber(self:GetValue())
    player.UpdateVisualsOnSettingsChange()
end

function player.OOCAlphaOnValChange(self)
    settings.ooc_alpha = tonumber(self:GetValue())
    player.UpdateVisualsOnSettingsChange()
end

function player.AdvancedSpeedScalingOnClick(self)
    settings.advanced_speed_scaling = self:GetChecked()
    player.UpdateVisualsOnSettingsChange()
end

function player.SwingErrorPushbackOnClick(self)
    settings.swing_error_pushback = self:GetChecked()
    player.UpdateVisualsOnSettingsChange()
end

function player.FadeWhenIdleOnClick(self)
    settings.fade_when_idle = self:GetChecked()
    player.UpdateVisualsOnSettingsChange()
end

function player.CreateConfigPanel(parent_panel)
    player.config_frame = CreateFrame("Frame", addon_name .. "PlayerConfigPanel", parent_panel)
    local panel = player.config_frame

    -- Title Text
    panel.title_text = config.TextFactory(panel, L"Player Swing Bar Settings", 20)
    panel.title_text:SetPoint("TOPLEFT", 10, -10)
    panel.title_text:SetTextColor(1, 0.82, 0, 1)

    -- Enabled Checkbox
    panel.enabled_checkbox = config.CheckBoxFactory(
        "PlayerEnabledCheckBox",
        panel,
        L"Enable",
        L"Enables the player's swing bars.",
        player.EnabledCheckBoxOnClick)
    panel.enabled_checkbox:SetPoint("TOPLEFT", 10, -40)
    -- One-Handing Checkbox
    panel.one_handing_checkbox = config.CheckBoxFactory(
        "PlayerOneHandingCheckBox",
        panel,
        L"One-Handing",
        L"Enable the player's swing bars while one-handing.",
        player.OneHandingCheckBoxOnClick,
        0.85)
    panel.one_handing_checkbox:SetPoint("TOPLEFT", 20, -80)
    -- Dual-Wielding Checkbox
    panel.dual_wielding_checkbox = config.CheckBoxFactory(
        "PlayerDualWieldingCheckBox",
        panel,
        L"Dual-Wielding",
        L"Enable the player's swing bars while dual-wielding.",
        player.DualWieldingCheckBoxOnClick,
        0.85)
    panel.dual_wielding_checkbox:SetPoint("TOPLEFT", 20, -100)
    -- Two-Handing Checkbox
    panel.two_handing_checkbox = config.CheckBoxFactory(
        "PlayerTwoHandingCheckBox",
        panel,
        L"Two-Handing",
        L"Enable the player's swing bars while two-handing.",
        player.TwoHandingCheckBoxOnClick,
        0.85)
    panel.two_handing_checkbox:SetPoint("TOPLEFT", 20, -120)
    -- Show Off-Hand Checkbox
    panel.show_offhand_checkbox = config.CheckBoxFactory(
        "PlayerShowOffHandCheckBox",
        panel,
        L"Show Off-Hand",
        L"Enables the player's off-hand swing bar.",
        player.ShowOffHandCheckBoxOnClick)
    panel.show_offhand_checkbox:SetPoint("TOPLEFT", 10, -110)
    -- Show Border Checkbox
    panel.show_border_checkbox = config.CheckBoxFactory(
        "PlayerShowBorderCheckBox",
        panel,
        L"Show Border",
        L"Enables the player bar's border.",
        player.ShowBorderCheckBoxOnClick)
    panel.show_border_checkbox:SetPoint("TOPLEFT", 10, -130)

    -- Combined Main/Off Bar Checkbox
    panel.combined_bar_checkbox = config.CheckBoxFactory(
        "PlayerCombinedBarCheckbox",
        panel,
        L"Combined Main/Off Bar",
        L"Combine the Main-Hand and Off-Hand swing timers into one bar, with the Off-Hand only displayed using a spark.",
        player.CombinedBarCheckBoxOnClick)
    panel.combined_bar_checkbox:SetPoint("TOPLEFT", 10, -150)
    -- Fill/Empty Checkbox
    panel.fill_empty_checkbox = config.CheckBoxFactory(
        "PlayerFillEmptyCheckBox",
        panel,
        L"Fill / Empty",
        L"Determines if the bar is full or empty when a swing is ready.",
        player.FillEmptyCheckBoxOnClick)
    panel.fill_empty_checkbox:SetPoint("TOPLEFT", 10, -170)
    -- Show Left Text Checkbox
    panel.show_left_text_checkbox = config.CheckBoxFactory(
        "PlayerShowLeftTextCheckBox",
        panel,
        L"Show Left Text",
        L"Enables the player's left side text.",
        player.ShowLeftTextCheckBoxOnClick)
    panel.show_left_text_checkbox:SetPoint("TOPLEFT", 10, -190)
    -- Show Right Text Checkbox
    panel.show_right_text_checkbox = config.CheckBoxFactory(
        "PlayerShowRightTextCheckBox",
        panel,
        L"Show Right Text",
        L"Enables the player's right side text.",
        player.ShowRightTextCheckBoxOnClick)
    panel.show_right_text_checkbox:SetPoint("TOPLEFT", 10, -210)
    -- Fade When Idle Checkbox
    panel.fade_when_idle_checkbox = config.CheckBoxFactory(
        "PlayerFadeWhenIdleCheckBox",
        panel,
        L"Fade When Idle",
        L"Causes the bar the begin fading after 2 seconds of idle time.",
        player.FadeWhenIdleOnClick)
    panel.fade_when_idle_checkbox:SetPoint("TOPLEFT", 10, -230)
    -- Width EditBox
    panel.width_editbox = config.EditBoxFactory(
        "PlayerWidthEditBox",
        panel,
        L"Bar Width",
        75,
        25,
        player.WidthEditBoxOnEnter)
    panel.width_editbox:SetPoint("TOPLEFT", 240, -60)
    -- Height EditBox
    panel.height_editbox = config.EditBoxFactory(
        "PlayerHeightEditBox",
        panel,
        L"Bar Height",
        75,
        25,
        player.HeightEditBoxOnEnter)
    panel.height_editbox:SetPoint("TOPLEFT", 320, -60)
    -- Font Size EditBox
    panel.fontsize_editbox = config.EditBoxFactory(
        "FontSizeEditBox",
        panel,
        "Font Size",
        75,
        25,
        player.FontSizeEditBoxOnEnter)
    panel.fontsize_editbox:SetPoint("TOPLEFT", 160, -60)
    -- X Offset EditBox
    panel.x_offset_editbox = config.EditBoxFactory(
        "PlayerXOffsetEditBox",
        panel,
        L"X Offset",
        75,
        25,
        player.XOffsetEditBoxOnEnter)
    panel.x_offset_editbox:SetPoint("TOPLEFT", 200, -110)
    -- Y Offset EditBox
    panel.y_offset_editbox = config.EditBoxFactory(
        "PlayerYOffsetEditBox",
        panel,
        L"Y Offset",
        75,
        25,
        player.YOffsetEditBoxOnEnter)
    panel.y_offset_editbox:SetPoint("TOPLEFT", 280, -110)
    -- Main-hand color picker
    panel.main_color_picker = config.color_picker_factory(
        "PlayerMainColorPicker",
        panel,
        settings.main_r, settings.main_g, settings.main_b, settings.main_a,
        L"Main-hand Bar Color",
        player.MainColorPickerOnClick)
    panel.main_color_picker:SetPoint("TOPLEFT", 205, -150)
    -- Main-hand color text picker
    panel.main_text_color_picker = config.color_picker_factory(
        "PlayerMainTextColorPicker",
        panel,
        settings.main_text_r, settings.main_text_g, settings.main_text_b, settings.main_text_a,
        L"Main-hand Bar Text Color",
        player.MainTextColorPickerOnClick)
    panel.main_text_color_picker:SetPoint("TOPLEFT", 205, -170)
    -- Off-hand color picker
    panel.off_color_picker = config.color_picker_factory(
        "PlayerOffColorPicker",
        panel,
        settings.off_r, settings.off_g, settings.off_b, settings.off_a,
        L"Off-hand Bar Color",
        player.OffColorPickerOnClick)
    panel.off_color_picker:SetPoint("TOPLEFT", 205, -200)
    -- Off-hand color text picker
    panel.off_text_color_picker = config.color_picker_factory(
        "PlayerOffTextColorPicker",
        panel,
        settings.off_text_r, settings.off_text_g, settings.off_text_b, settings.off_text_a,
        L"Off-hand Bar Text Color",
        player.OffTextColorPickerOnClick)
    panel.off_text_color_picker:SetPoint("TOPLEFT", 205, -220)
    -- In Combat Alpha Slider
    panel.in_combat_alpha_slider = config.SliderFactory(
        "PlayerInCombatAlphaSlider",
        panel,
        L"In Combat Alpha",
        0,
        1,
        0.05,
        player.CombatAlphaOnValChange)
    panel.in_combat_alpha_slider:SetPoint("TOPLEFT", 420, -60)
    -- Out Of Combat Alpha Slider
    panel.ooc_alpha_slider = config.SliderFactory(
        "PlayerOOCAlphaSlider",
        panel,
        L"Out of Combat Alpha",
        0,
        1,
        0.05,
        player.OOCAlphaOnValChange)
    panel.ooc_alpha_slider:SetPoint("TOPLEFT", 420, -110)
    -- Advanced Speed Scaling Checkbox
    panel.advanced_speed_scaling = config.CheckBoxFactory(
        "PlayerAdvancedSpeedScalingCheckBox",
        panel,
        L"Advanced Speed Scaling",
        L"Enables advanced swing timer updates on speed change events. Disabling this will make the swing timer's progress look more smooth when speed change events occur at the cost of accuracy.",
        player.AdvancedSpeedScalingOnClick)
    panel.advanced_speed_scaling:SetPoint("TOPLEFT", 180, -230)
    -- Swing Error Pushback Checkbox
    panel.swing_error_pushback = config.CheckBoxFactory(
        "PlayerSwingErrorPushbackCheckBox",
        panel,
        L"Swing Failed Pushback (Experimental)",
        L"Enables pushback of the swing timer when a swing fails due to being out of range or facing away from the target. The pushback is not fully accurate, but it does generally show how the timer behaves, and is more accurate than not.",
        player.SwingErrorPushbackOnClick)
    panel.swing_error_pushback:SetPoint("TOPLEFT", 180, -250)

    -- Return the final panel
    player.UpdateConfigPanelValues()
    return panel
end
