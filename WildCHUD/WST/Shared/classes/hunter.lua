---@type "WildCHUD Swing Timer"
local addon_name = select(1, ...)
---@class addon_data
local addon_data = select(2, ...)
local L = addon_data.localization.get

--[[==========================================================================================]]--
--[[===================================== INITIALIZATION =====================================]]--
--[[==========================================================================================]]--

local hunter                = {}
addon_data.hunter           = hunter

local player                = addon_data.player

local GetSpellIDs           = addon_data.spells.GetSpellIDs
local SimpleRound           = addon_data.utils.SimpleRound

local AUTO_SHOT_IDS         = GetSpellIDs(
    L"Auto Shot",
    L"Shoot"
)
local WEAPON_SHOOT_IDS      = GetSpellIDs(
    L"Shoot Bow",
    L"Throw",
    L"Shoot Gun",
    L"Shoot Crossbow"
)

local PLAYER_IS_HUNTER      = player.class == "HUNTER"
local PLAYER_IS_RANGED      = player.isRanged

hunter.windupSpeedBase      = 0.52
hunter.shootCastSpeedBase   = 0

--- Initializing variables for calculations and function calls
hunter.isShooting = false
-- added check below for range speed to default 3 on initialize 
hunter.windupSpeed = hunter.windupSpeedBase
hunter.shootSpeed = hunter.shootCastSpeedBase
hunter.shotTimer = hunter.windupSpeed + hunter.shootSpeed
hunter.last_shot_time = GetTime()
hunter.auto_shot_ready = true
hunter.FeignStatus = false
hunter.FeignFullReset = false
hunter.spell_GCD = 0
hunter.spell_GCD_Time = 0
hunter.casting = false

-- Seconds after which the bar is claimed to be idle
local IDLE_THRESHOLD        = 1.0000
-- Seconds over which the bar should fade
local FADE_DURATION         = 1.0000
local idleTime              = 0
local fadingState           = 0

local settings              = {}
hunter.default_settings     = {
    enabled = true,
    width = 300,
    height = 12,
    fontsize = 12,
    point = "CENTER",
    rel_point = "CENTER",
    x_offset = 0,
    y_offset = -260,
    in_combat_alpha = 1.0,
    ooc_alpha = 0.0,
    fade_when_idle = false,
    is_locked = false,
    show_text = true,
    show_autoshot_delay_timer = true,
    show_border = false,
    one_bar = false,
    cooldown_r = 0.95, cooldown_g = 0.95, cooldown_b = 0.95, cooldown_a = 1.0,
    auto_cast_r = 0.8, auto_cast_g = 0.0, auto_cast_b = 0.0, auto_cast_a = 1.0,
    show_on_melee = false,
}

function hunter.LoadSettings()
    settings = addon_data.settings.hunter
end

function hunter.RestoreDefaults()
    for setting, value in pairs(hunter.default_settings) do
        settings[setting] = value
    end
    hunter.UpdateVisualsOnSettingsChange()
    hunter.UpdateConfigPanelValues()
end

--[[============================================================================================]]--
--[[====================================== LOGIC RELATED =======================================]]--
--[[============================================================================================]]--

function hunter.UpdateShootCastSpeed()
    if not player.hasRanged then return end

    if PLAYER_IS_RANGED then
        hunter.shootCastSpeedBase = 0
    else
        local itemType = C_Item.GetItemInventoryTypeByID(player.rangedID)
        if itemType == Enum.InventoryType.IndexThrownType then
            hunter.shootCastSpeedBase = 0
        else
            hunter.shootCastSpeedBase = 1
        end
    end

    hunter.windupSpeed = hunter.windupSpeedBase * player.rangedSpeedScale
    hunter.shootSpeed = hunter.shootCastSpeedBase * player.rangedSpeedScale
end

function hunter.UpdateStatusBarBounds()
    if not hunter.frame or not player.hasRanged then return end

    if settings.one_bar then
        hunter.frame.shot_bar:SetMinMaxValues(0, player.rangedSpeed + hunter.shootSpeed)
        hunter.frame.multishot_clip_bar:SetMinMaxValues(0, player.rangedSpeed + hunter.shootSpeed)
        hunter.frame.auto_shot_cast_bar:SetMinMaxValues(0, player.rangedSpeed + hunter.shootSpeed)
        hunter.frame.auto_shot_cast_bar:SetValue(hunter.windupSpeed + hunter.shootSpeed)
    else
        if hunter.auto_shot_ready and hunter.shotTimer <= (hunter.windupSpeed + hunter.shootSpeed) then
            hunter.frame.shot_bar:SetMinMaxValues(0, hunter.windupSpeed + hunter.shootSpeed)
        else
            hunter.frame.shot_bar:SetMinMaxValues(hunter.windupSpeed + hunter.shootSpeed, player.rangedSpeed + hunter.shootSpeed)
        end
        hunter.frame.multishot_clip_bar:SetMinMaxValues(0, player.rangedSpeed + hunter.shootSpeed)
    end
end

--- Reset Swing Timer unhasted separately due to feign and other spells
function hunter.FeignDeath()
    hunter.last_shot_time = GetTime()
    if not hunter.FeignFullReset then
        player.rangedSpeed = player.rangedSpeedBase + 0.15
        hunter.FeignFullReset = true
    end
    hunter.ResetShotTimer()
end

--- Update timer for auto shot based on various conditions
function hunter.ResetShotTimer()
    -- The timer is reset to either the auto cast time or the difference between the time since the last shot and the current time depending on which is larger
    local curr_time = GetTime()

    if (curr_time + 0.05 - hunter.last_shot_time) > (player.rangedSpeed - (hunter.windupSpeed + hunter.shootSpeed)) then
        hunter.shotTimer = hunter.windupSpeed + hunter.shootSpeed
        hunter.auto_shot_ready = true

    elseif curr_time ~= hunter.last_shot_time and not hunter.casting then
        hunter.shotTimer = curr_time - hunter.last_shot_time
        hunter.auto_shot_ready = false

    elseif hunter.casting then
        if (curr_time - hunter.last_shot_time) > (3 * player.rangedSpeedScale) then
            hunter.shotTimer = hunter.windupSpeed + hunter.shootSpeed
        end
    else
        hunter.shotTimer = player.rangedSpeed + hunter.shootSpeed
        hunter.auto_shot_ready = false
    end
end

function hunter.UpdateAutoShotTimer(elapsed)
    local curr_time = GetTime()

    local preUpdateTimer = hunter.shotTimer

    hunter.shotTimer = hunter.shotTimer - elapsed

    if hunter.casting or not hunter.isShooting then
        hunter.shotTimer = max(hunter.shotTimer, hunter.windupSpeed + hunter.shootSpeed)
    else
        hunter.shotTimer = max(hunter.shotTimer, 0)
    end

    hunter.auto_shot_ready = hunter.shotTimer <= hunter.windupSpeed + hunter.shootSpeed

    if hunter.spell_GCD_Time + 1.5 > curr_time then
        hunter.spell_GCD = 1.5 - (curr_time - hunter.spell_GCD_Time)
    end

    if hunter.shotTimer == preUpdateTimer then
        idleTime = idleTime + elapsed
    else
        idleTime = 0
    end
end

function hunter.OnUpdate(elapsed)
    if settings.enabled and (PLAYER_IS_RANGED or settings.show_on_melee) then
        -- Check for feign death movement that causes swing reset
        if hunter.FeignStatus and player.isMoving then
            hunter.FeignDeath()
            hunter.FeignStatus = false
        end

        hunter.UpdateAutoShotTimer(elapsed)
        hunter.UpdateVisualsOnUpdate()
    end
end

-- detecting jumps out of a feign death to trigger a reset 
hooksecurefunc("JumpOrAscendStart", function()
    if hunter.FeignStatus then
        hunter.FeignDeath()
        hunter.FeignStatus = false
    end
end)

-- handling of stopping auto timer from starting
function hunter.StartCastingSpell(spellID)
    if not hunter.casting and UnitCanAttack("player", "target") then
        local castTime = C_Spell.GetSpellInfo(spellID).castTime
        if castTime > 0 and
                not AUTO_SHOT_IDS[spellID] and
                not WEAPON_SHOOT_IDS[spellID] then
            hunter.casting = true
        end
    end
end

function hunter.OnUnitSpellCastSent(spellID)
    if WEAPON_SHOOT_IDS[spellID] then
        hunter.isShooting = true
    end
end

function hunter.OnUnitSpellCastInterrupted(spellID)
    if AUTO_SHOT_IDS[spellID] then
        hunter.casting = false
    elseif WEAPON_SHOOT_IDS[spellID] then
        hunter.isShooting = false
    end
end

function hunter.OnUnitSpellCastFailed(spellID)
    if WEAPON_SHOOT_IDS[spellID] then
        hunter.isShooting = false
    end
end

--- triggered when auto shot is toggled on and attempts to begin casting, but can't
--- This causes 0.5 seconds of delay before it can try casting again
function hunter.OnUnitSpellCastFailedQuiet(spellID)
    local curr_time = GetTime()
    if settings.show_autoshot_delay_timer and AUTO_SHOT_IDS[spellID] then
        if not hunter.casting and hunter.isShooting 
        and (curr_time - hunter.last_shot_time) > (player.rangedSpeed - (hunter.windupSpeed + hunter.shootSpeed)) then
            hunter.shotTimer = hunter.windupSpeed + hunter.shootSpeed + 0.5
        end
    end
end

--[[============================================================================================]]--
--[[===================================== VISUALS RELATED ======================================]]--
--[[============================================================================================]]--

function hunter.UpdateRangedDisplay()
    local edit = _G.WildCHUDFrame and _G.WildCHUDFrame.edit and _G.WildCHUDFrame.edit.on
    hunter.frame:SetShown(settings.enabled and (edit or (player.hasRanged and (PLAYER_IS_RANGED or settings.show_on_melee))))
end

local isCastingAutoShot = false

function hunter.UpdateVisualsOnUpdate()
    if settings.enabled and (PLAYER_IS_RANGED or settings.show_on_melee) and player.hasRanged then
        local frame = hunter.frame
        local rangeSpeed = player.rangedSpeed
        local shotTimer = hunter.shotTimer
        local windupSpeed = hunter.windupSpeed
        local shootSpeed = hunter.shootSpeed
        local combinedSpeed = windupSpeed + shootSpeed

        frame.shot_bar_text:SetText(tostring(SimpleRound(shotTimer, 0.1)))
        if player.inCombat or hunter.isShooting or hunter.casting_shot then
            frame:SetAlpha(settings.in_combat_alpha)
        else
            frame:SetAlpha(settings.ooc_alpha)
        end
        if settings.one_bar then
            if hunter.spell_GCD > 0.2 then
                frame.shot_bar:SetStatusBarColor(0.8, 0.64, 0, 1)
            else
                frame.shot_bar:SetStatusBarColor(settings.cooldown_r, settings.cooldown_g, settings.cooldown_b, settings.cooldown_a)
            end
            frame.shot_bar:SetValue(rangeSpeed + shootSpeed - shotTimer)
            local offset = shotTimer * settings.width / (rangeSpeed + shootSpeed)
            frame.rightSpark:SetPoint("RIGHT", frame, "RIGHT", -offset + 8, 0)
        else
            if hunter.auto_shot_ready and shotTimer <= combinedSpeed then
                if not isCastingAutoShot then
                    isCastingAutoShot = true
                    frame.shot_bar:SetStatusBarColor(settings.auto_cast_r, settings.auto_cast_g, settings.auto_cast_b, settings.auto_cast_a)
                    frame.shot_bar:SetMinMaxValues(0, combinedSpeed)
                    if not addon_data.utils.IsForeverWow() then
                        frame.multishot_clip_bar:Hide()
                    end
                end

                local autoCastTimer = combinedSpeed - shotTimer
                frame.shot_bar:SetValue(autoCastTimer)

                local offset = autoCastTimer / 2 * settings.width / combinedSpeed
                frame.leftSpark:SetPoint("LEFT", frame, "CENTER", -offset - 8, 0)
                frame.rightSpark:SetPoint("RIGHT", frame, "CENTER", offset + 8, 0)
            else
                if isCastingAutoShot then
                    isCastingAutoShot = false
                    frame.shot_bar:SetMinMaxValues(combinedSpeed, rangeSpeed + shootSpeed)
                    if not addon_data.utils.IsForeverWow() then
                        frame.multishot_clip_bar:SetValue(0.5 * player.rangedSpeedScale + windupSpeed)
                        frame.multishot_clip_bar:SetShown(PLAYER_IS_HUNTER and addon_data.settings.castbar.show_multishot_clip_bar)
                    end
                end

                if hunter.spell_GCD > 0.5 then
                    frame.shot_bar:SetStatusBarColor(0.8, 0.64, 0, 1)
                else
                    frame.shot_bar:SetStatusBarColor(settings.cooldown_r, settings.cooldown_g, settings.cooldown_b, settings.cooldown_a)
                end
                frame.shot_bar:SetValue(shotTimer)

                local offset = (shotTimer - combinedSpeed) / 2 * settings.width / (rangeSpeed - windupSpeed)
                frame.leftSpark:SetPoint("LEFT", frame, "CENTER", -offset - 8, 0)
                frame.rightSpark:SetPoint("RIGHT", frame, "CENTER", offset + 8, 0)
            end
        end

        if not hunter.isShooting and settings.fade_when_idle then
            if idleTime < IDLE_THRESHOLD then
                if fadingState > 0 then
                    fadingState = 0
                end
            else
                if fadingState == 0 then
                    fadingState = 1
                elseif fadingState == 1 then
                    local fadeTime = idleTime - IDLE_THRESHOLD
                    local fadePercent = max(1 - fadeTime / FADE_DURATION, 0)
                    frame:SetAlpha(fadePercent * frame:GetAlpha())
                    if fadePercent == 0 then
                        fadingState = 2
                    end
                else
                    frame:SetAlpha(0)
                end
            end
        end
    end
end

function hunter.UpdateVisualsOnSettingsChange()
    local frame = hunter.frame
    if settings.enabled and (PLAYER_IS_RANGED or settings.show_on_melee) then
        frame:EnableMouse(not settings.is_locked)
        frame:ClearAllPoints()
        frame:SetPoint(settings.point, UIParent, settings.rel_point, settings.x_offset, settings.y_offset)
        frame:SetSize(settings.width, settings.height)

        addon_data.appearance.SetupFrame(frame, settings.show_border)


        if settings.one_bar then
            addon_data.appearance.SetupBar(frame.shot_bar, settings.show_border)
            addon_data.appearance.SetupBar(frame.auto_shot_cast_bar, settings.show_border)
            addon_data.appearance.SetupBar(frame.multishot_clip_bar, false)

            frame.shot_bar:SetFillStyle(Enum.StatusBarFillStyle.Standard)
            frame.multishot_clip_bar:SetFillStyle(Enum.StatusBarFillStyle.Reverse)

            frame.multishot_clip_bar:SetValue(0.5 * player.rangedSpeedScale + hunter.windupSpeed + hunter.shootSpeed)

            frame.auto_shot_cast_bar:SetStatusBarColor(settings.auto_cast_r, settings.auto_cast_g, settings.auto_cast_b, settings.auto_cast_a)
            frame.auto_shot_cast_bar:SetValue(hunter.windupSpeed + hunter.shootSpeed)
            frame.auto_shot_cast_bar:Show()
        else
            addon_data.appearance.SetupBar(frame.shot_bar, settings.show_border, "Bidirectional")
            addon_data.appearance.SetupBar(frame.multishot_clip_bar, false, "Bidirectional")

            frame.shot_bar:SetFillStyle(Enum.StatusBarFillStyle.Center)
            frame.multishot_clip_bar:SetFillStyle(Enum.StatusBarFillStyle.Center)

            frame.multishot_clip_bar:SetValue(0.5 * player.rangedSpeedScale + hunter.windupSpeed + hunter.shootSpeed)
            frame.auto_shot_cast_bar:Hide()
        end

        frame.shot_bar:SetStatusBarColor(settings.cooldown_r, settings.cooldown_g, settings.cooldown_b, settings.cooldown_a)
        frame.multishot_clip_bar:SetStatusBarColor(addon_data.settings.castbar.clip_r, addon_data.settings.castbar.clip_g, addon_data.settings.castbar.clip_b, addon_data.settings.castbar.clip_a)

        frame.leftSpark:SetHeight(settings.height)
        frame.leftSpark:SetShown(not settings.one_bar and addon_data.settings.appearance.sparks)
        frame.rightSpark:SetHeight(settings.height)
        frame.rightSpark:SetShown(addon_data.settings.appearance.sparks)

        frame.shot_bar_text:SetPoint("BOTTOMRIGHT", -5, (settings.height / 2) - (settings.fontsize / 2))
        frame.shot_bar_text:SetTextColor(1.0, 1.0, 1.0, 1.0)
        frame.shot_bar_text:SetFont(addon_data.utils.GetFont(), settings.fontsize)

        frame.multishot_clip_bar:SetShown(PLAYER_IS_HUNTER and not addon_data.utils.IsForeverWow() and addon_data.settings.castbar.show_multishot_clip_bar)
        frame.shot_bar_text:SetShown(settings.show_text)

        hunter.UpdateStatusBarBounds()
        hunter.UpdateRangedDisplay()

        fadingState = 0
        idleTime = 0
    else
        frame:Hide()
    end
end

function hunter.OnFrameDragStart()
    if not settings.is_locked then
        hunter.frame:StartMoving()
    end
end

function hunter.OnFrameDragStop()
    local frame = hunter.frame
    frame:StopMovingOrSizing()
    local point, _, rel_point, x_offset, y_offset = frame:GetPoint()
    if x_offset < 20 and x_offset > -20 then
        x_offset = 0
    end
    settings.point = point
    settings.rel_point = rel_point
    settings.x_offset = SimpleRound(x_offset, 1)
    settings.y_offset = SimpleRound(y_offset, 1)
    hunter.UpdateVisualsOnSettingsChange()
    hunter.UpdateConfigPanelValues()
end

function hunter.InitializeVisuals()
    -- Create the frame
    hunter.frame = CreateFrame("Frame", addon_name .. "ShootFrame", UIParent)
    local frame = hunter.frame

    frame:SetMovable(true)
    frame:EnableMouse(not settings.is_locked)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", hunter.OnFrameDragStart)
    frame:SetScript("OnDragStop", hunter.OnFrameDragStop)

    -- Create the shot bar
    frame.shot_bar = CreateFrame("StatusBar", nil, frame)
    frame.shot_bar:SetAllPoints()
    frame.shot_bar:SetFrameLevel(3)

    frame.textFrame = CreateFrame("Frame", nil, frame)
    frame.textFrame:SetFrameLevel(10)
    frame.textFrame:SetAllPoints()

    -- Create the shot bar text
    frame.shot_bar_text = frame.textFrame:CreateFontString(nil,"OVERLAY")
    frame.shot_bar_text:SetFont(addon_data.utils.GetFont(), settings.fontsize)
    frame.shot_bar_text:SetJustifyV("MIDDLE")
    frame.shot_bar_text:SetJustifyH("CENTER")

    frame.sparkFrame = CreateFrame("Frame", nil, frame)
    frame.sparkFrame:SetFrameLevel(5)
    frame.sparkFrame:SetAllPoints()

    frame.leftSpark = frame.sparkFrame:CreateTexture(nil, "OVERLAY")
    frame.leftSpark:SetTexture("Interface/AddOns/WildCHUD/WST/images/Spark")
    frame.leftSpark:SetSize(16, settings.height)

    frame.rightSpark = frame.sparkFrame:CreateTexture(nil, "OVERLAY")
    frame.rightSpark:SetTexture("Interface/AddOns/WildCHUD/WST/images/Spark")
    frame.rightSpark:SetSize(16, settings.height)

    -- Create the multishot clip bar
    frame.multishot_clip_bar = CreateFrame("StatusBar", nil, frame)
    frame.multishot_clip_bar:SetAllPoints()
    frame.multishot_clip_bar:SetFrameLevel(4)
    frame.multishot_clip_bar:SetShown(PLAYER_IS_HUNTER and addon_data.settings.castbar.show_multishot_clip_bar)
    -- Create the auto shot cast bar indicator
    frame.auto_shot_cast_bar = CreateFrame("StatusBar", nil, frame)
    frame.auto_shot_cast_bar:SetFillStyle(Enum.StatusBarFillStyle.Reverse)
    frame.auto_shot_cast_bar:SetAllPoints()
    frame.auto_shot_cast_bar:SetFrameLevel(2)
    frame.auto_shot_cast_bar:Hide()
    -- Show it off
    hunter.UpdateVisualsOnSettingsChange()
    hunter.UpdateVisualsOnUpdate()
end

--[[====================================================================================]]--
--[[================================== CONFIG WINDOW ===================================]]--
--[[====================================================================================]]--

local config = addon_data.config

function hunter.UpdateConfigPanelValues()
    local panel = hunter.config_frame
    panel.enabled_checkbox:SetChecked(settings.enabled)
    panel.show_autoshot_delay_checkbox:SetChecked(settings.show_autoshot_delay_timer)
    panel.show_border_checkbox:SetChecked(settings.show_border)
    panel.one_bar_checkbox:SetChecked(settings.one_bar)
    panel.show_text_checkbox:SetChecked(settings.show_text)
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
    panel.cooldown_color_picker.foreground:SetColorTexture(
        settings.cooldown_r, settings.cooldown_g, settings.cooldown_b, settings.cooldown_a)
    panel.autoshot_cast_color_picker.foreground:SetColorTexture(
        settings.auto_cast_r, settings.auto_cast_g, settings.auto_cast_b, settings.auto_cast_a)

    if settings.one_bar then
        panel.explanation:SetTexture('Interface/AddOns/WildCHUD/WST/images/HunterOneBarExplainedAlpha')
        panel.explanation:SetSize(350, 175)
        panel.explanation:SetPoint("TOPLEFT", -50, -405)
    else
        panel.explanation:SetTexture('Interface/AddOns/WildCHUD/WST/images/HunterBarExplainedFullAlpha')
        panel.explanation:SetSize(700, 175)
        panel.explanation:SetPoint("TOPLEFT", -48, -430)
    end
    panel.in_combat_alpha_slider:SetValue(settings.in_combat_alpha)
    panel.in_combat_alpha_slider.editbox:SetCursorPosition(0)
    panel.ooc_alpha_slider:SetValue(settings.ooc_alpha)
    panel.ooc_alpha_slider.editbox:SetCursorPosition(0)

    panel.show_on_melee_checkbox:SetChecked(settings.show_on_melee)
end

function hunter.EnabledCheckBoxOnClick(self)
    settings.enabled = self:GetChecked()
    hunter.UpdateVisualsOnSettingsChange()
end

function hunter.ShowAutoShotDelayCheckBoxOnClick(self)
    settings.show_autoshot_delay_timer = self:GetChecked()
    hunter.UpdateVisualsOnSettingsChange()
end

function hunter.ShowBorderCheckBoxOnClick(self)
    settings.show_border = self:GetChecked()
    hunter.UpdateVisualsOnSettingsChange()
end

function hunter.OneBarCheckBoxOnClick(self)
    settings.one_bar = self:GetChecked()
    hunter.UpdateVisualsOnSettingsChange()
    hunter.UpdateConfigPanelValues()
end

function hunter.ShowTextCheckBoxOnClick(self)
    settings.show_text = self:GetChecked()
    hunter.UpdateVisualsOnSettingsChange()
end

function hunter.FadeWhenIdleCheckBoxOnClick(self)
    settings.fade_when_idle = self:GetChecked()
    hunter.UpdateVisualsOnSettingsChange()
end

function hunter.WidthEditBoxOnEnter(self)
    settings.width = tonumber(self:GetText())
    hunter.UpdateVisualsOnSettingsChange()
end

function hunter.HeightEditBoxOnEnter(self)
    settings.height = tonumber(self:GetText())
    hunter.UpdateVisualsOnSettingsChange()
end

function hunter.FontSizeEditBoxOnEnter(self)
    settings.fontsize = tonumber(self:GetText())
    hunter.UpdateVisualsOnSettingsChange()
end

function hunter.XOffsetEditBoxOnEnter(self)
    settings.x_offset = tonumber(self:GetText())
    hunter.UpdateVisualsOnSettingsChange()
end

function hunter.YOffsetEditBoxOnEnter(self)
    settings.y_offset = tonumber(self:GetText())
    hunter.UpdateVisualsOnSettingsChange()
end

function hunter.CooldownColorPickerOnClick()
    local colorTable = settings
    local r = "cooldown_r"
    local g = "cooldown_g"
    local b = "cooldown_b"
    local a = "cooldown_a"
    local updateFunc = function()
        hunter.UpdateConfigPanelValues()
        hunter.UpdateVisualsOnSettingsChange()
    end

    config.setup_color_picker(colorTable, r, g, b, a, updateFunc)
end

function hunter.AutoShotCastColorPickerOnClick()
    local colorTable = settings
    local r = "auto_cast_r"
    local g = "auto_cast_g"
    local b = "auto_cast_b"
    local a = "auto_cast_a"
    local updateFunc = function()
        hunter.UpdateConfigPanelValues()
        hunter.UpdateVisualsOnSettingsChange()
    end

    config.setup_color_picker(colorTable, r, g, b, a, updateFunc)
end

function hunter.CombatAlphaOnValChange(self)
    settings.in_combat_alpha = tonumber(self:GetValue())
    hunter.UpdateVisualsOnSettingsChange()
end

function hunter.OOCAlphaOnValChange(self)
    settings.ooc_alpha = tonumber(self:GetValue())
    hunter.UpdateVisualsOnSettingsChange()
end

function hunter.ShowOnMeleeCheckBoxOnClick(self)
    settings.show_on_melee = self:GetChecked()
    hunter.UpdateVisualsOnSettingsChange()
end

--- Initializes the main setting panel including layout, alignment, and design
function hunter.CreateConfigPanel(parent_panel)
    hunter.config_frame = CreateFrame("Frame", addon_name .. "HunterConfigPanel", parent_panel)
    local panel = hunter.config_frame
    -- Title Text
    panel.title_text = config.TextFactory(panel, L"Shoot & Wand Bar Settings", 20)
    panel.title_text:SetPoint("TOPLEFT", 10 , -10)
    panel.title_text:SetTextColor(1, 0.82, 0, 1)

    -- Enabled Checkbox
    panel.enabled_checkbox = config.CheckBoxFactory(
        "HunterEnabledCheckBox",
        panel,
        L"Enable",
        L"Enables the Autoshot/Shoot bars.",
        hunter.EnabledCheckBoxOnClick)
    panel.enabled_checkbox:SetPoint("TOPLEFT", 10, -40)
    -- Show Border Checkbox
    panel.show_border_checkbox = config.CheckBoxFactory(
        "HunterShowBorderCheckBox",
        panel,
        L"Show Border",
        L"Enables the shot bar's border.",
        hunter.ShowBorderCheckBoxOnClick)
    panel.show_border_checkbox:SetPoint("TOPLEFT", 10, -60)
    -- One bar Checkbox
    panel.one_bar_checkbox = config.CheckBoxFactory(
        "HunterOneBarCheckBox",
        panel,
        L"YaHT / One Bar",
        L"Changes the Auto Shot bar to a single bar that fills from left to right",
        hunter.OneBarCheckBoxOnClick)
    panel.one_bar_checkbox:SetPoint("TOPLEFT", 10, -80)
    -- Show Autoshot delay timer Checkbox
    panel.show_autoshot_delay_checkbox = config.CheckBoxFactory(
        "HunterShowAutoShotDelayCheckBox",
        panel,
        L"Auto Shot Delay Timer",
        L"Shows a timer that represents when Auto shot is delayed.",
        hunter.ShowAutoShotDelayCheckBoxOnClick)
    panel.show_autoshot_delay_checkbox:SetPoint("TOPLEFT", 10, -100)
    -- Show Text Checkbox
    panel.show_text_checkbox = config.CheckBoxFactory(
        "HunterShowTextCheckBox",
        panel,
        L"Show Text",
        L"Enables the shot bar text.",
        hunter.ShowTextCheckBoxOnClick)
    panel.show_text_checkbox:SetPoint("TOPLEFT", 10, -120)
    -- Fade When Idle Checkbox
    panel.fade_when_idle_checkbox = config.CheckBoxFactory(
        "HunterFadeWhenIdleCheckBox",
        panel,
        L"Fade When Idle",
        L"Causes the bar the begin fading after 2 seconds of idle time.",
        hunter.FadeWhenIdleCheckBoxOnClick)
    panel.fade_when_idle_checkbox:SetPoint("TOPLEFT", 10, -140)
    -- Width EditBox
    panel.width_editbox = config.EditBoxFactory(
        "HunterWidthEditBox",
        panel,
        L"Bar Width",
        75,
        25,
        hunter.WidthEditBoxOnEnter)
    panel.width_editbox:SetPoint("TOPLEFT", 240, -60)
    -- Height EditBox
    panel.height_editbox = config.EditBoxFactory(
        "HunterHeightEditBox",
        panel,
        L"Bar Height",
        75,
        25,
        hunter.HeightEditBoxOnEnter)
    panel.height_editbox:SetPoint("TOPLEFT", 320, -60)
    -- Font Size EditBox
    panel.fontsize_editbox = config.EditBoxFactory(
        "FontSizeEditBox",
        panel,
        "Font Size",
        75,
        25,
        hunter.FontSizeEditBoxOnEnter)
    panel.fontsize_editbox:SetPoint("TOPLEFT", 160, -60)
    -- X Offset EditBox
    panel.x_offset_editbox = config.EditBoxFactory(
        "HunterXOffsetEditBox",
        panel,
        L"X Offset",
        75,
        25,
        hunter.XOffsetEditBoxOnEnter)
    panel.x_offset_editbox:SetPoint("TOPLEFT", 200, -110)
    -- Y Offset EditBox
    panel.y_offset_editbox = config.EditBoxFactory(
        "HunterYOffsetEditBox",
        panel,
        L"Y Offset",
        75,
        25,
        hunter.YOffsetEditBoxOnEnter)
    panel.y_offset_editbox:SetPoint("TOPLEFT", 280, -110)
    -- Cooldown color picker
    panel.cooldown_color_picker = config.color_picker_factory(
        "HunterCooldownColorPicker",
        panel,
        settings.cooldown_r, settings.cooldown_g, settings.cooldown_b, settings.cooldown_a,
        L"Auto Shot Cooldown Color",
        hunter.CooldownColorPickerOnClick)
    panel.cooldown_color_picker:SetPoint("TOPLEFT", 205, -150)
    -- Autoshot cast color picker
    panel.autoshot_cast_color_picker = config.color_picker_factory(
        "HunterAutoShotCastColorPicker",
        panel,
        settings.auto_cast_r, settings.auto_cast_g, settings.auto_cast_b, settings.auto_cast_a,
        L"Auto Shot Cast Color",
        hunter.AutoShotCastColorPickerOnClick)
    panel.autoshot_cast_color_picker:SetPoint("TOPLEFT", 205, -170)
    -- In Combat Alpha Slider
    panel.in_combat_alpha_slider = config.SliderFactory(
        "HunterInCombatAlphaSlider",
        panel,
        L"In Combat Alpha",
        0,
        1,
        0.05,
        hunter.CombatAlphaOnValChange)
    panel.in_combat_alpha_slider:SetPoint("TOPLEFT", 420, -60)
    -- Out Of Combat Alpha Slider
    panel.ooc_alpha_slider = config.SliderFactory(
        "HunterOOCAlphaSlider",
        panel,
        L"Out of Combat Alpha",
        0,
        1,
        0.05,
        hunter.OOCAlphaOnValChange)
    panel.ooc_alpha_slider:SetPoint("TOPLEFT", 420, -110)

    -- Show On Melee Checkbox
    panel.show_on_melee_checkbox = config.CheckBoxFactory(
        "ShootShowOnMeleeCheckBox",
        panel,
        L"Show on Melee classes",
        L"Show on Melee classes for non-auto shots.",
        hunter.ShowOnMeleeCheckBoxOnClick)
    panel.show_on_melee_checkbox:SetPoint("TOPLEFT", 10, -180)

    -- Add the explanation text
    panel.explanation_text = config.TextFactory(panel, L"Bar Explanation", 16)
    panel.explanation_text:SetPoint("TOPLEFT", 10 , -420)
    panel.explanation_text:SetTextColor(1, 0.9, 0, 1)

    -- Add the explanation
    panel.explanation = panel:CreateTexture(nil, "ARTWORK")
    -- Return the final panel
    hunter.UpdateConfigPanelValues()
    return panel
end