---@type "WildCHUD Swing Timer"
local addon_name = select(1, ...)
---@class addon_data
local addon_data = select(2, ...)
local L = addon_data.localization.get

--[[============================================================================================]]--
--[[===================================== SETTINGS RELATED =====================================]]--
--[[============================================================================================]]--

local target                = {}
addon_data.target           = target

local SimpleRound           = addon_data.utils.SimpleRound
local IsQueuedSpell         = addon_data.spells.IsQueuedSpell

local settings              = {}
target.default_settings     = {
    enabled = true,
    width = 300,
    height = 12,
    fontsize = 10,
    point = "CENTER",
    rel_point = "CENTER",
    x_offset = 0,
    y_offset = -230,
    in_combat_alpha = 1.0,
    ooc_alpha = 0.25,
    is_locked = false,
    show_left_text = true,
    show_right_text = true,
    show_offhand = true,
    show_border = false,
    fill_empty = true,
    main_r = 0.8, main_g = 0.1, main_b = 0.1, main_a = 1.0,
    main_text_r = 1.0, main_text_g = 1.0, main_text_b = 1.0, main_text_a = 1.0,
    off_r = 0.8, off_g = 0.1, off_b = 0.1, off_a = 1.0,
    off_text_r = 1.0, off_text_g = 1.0, off_text_b = 1.0, off_text_a = 1.0
}

target.class = "WARRIOR"
target.guid = 0

target.mainSwingTimer = 0.00001
target.mainSpeedPrev = 2
target.mainSpeed = 2
target.main_weapon_id = GetInventoryItemID("target", 16)
target.mainSpeedChanged = false

target.offSwingTimer = 0.00001
target.offSpeedPrev = 2
target.offSpeed = 2
target.off_weapon_id = GetInventoryItemID("target", 17)
target.hasOffhand = false
target.offSpeedChanged = false
target.mainSpeedSecret = false
target.offSpeedSecret = false

local function IsSecret(v)
    return issecretvalue and issecretvalue(v) or false
end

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

function target.LoadSettings()
    settings = addon_data.settings.target
end

function target.RestoreDefaults()
    for setting, value in pairs(target.default_settings) do
        settings[setting] = value
    end
    target.UpdateVisualsOnSettingsChange()
    target.UpdateConfigPanelValues()
end

--[[============================================================================================]]--
--[[====================================== LOGIC RELATED =======================================]]--
--[[============================================================================================]]--
function target.OnPlayerTargetChanged()
    if UnitExists("target") then
        target.class = select(2, UnitClass("target"))
        target.guid = UnitGUID("target")
        target.ZeroizeSwingTimers()
        target.UpdateMainWeaponSpeed()
        target.UpdateOffWeaponSpeed()
    end
end

function target.OnInventoryChange()
    local new_main_guid = GetInventoryItemID("target", 16)
    local new_off_guid = GetInventoryItemID("target", 17)
    -- Check for a main hand weapon change
    if target.main_weapon_id ~= new_main_guid then
        target.UpdateMainWeaponSpeed()
        target.ResetMainSwingTimer()
    end
    target.main_weapon_id = new_main_guid
    -- Check for an off hand weapon change
    if target.off_weapon_id ~= new_off_guid then
        target.UpdateOffWeaponSpeed()
        target.ResetOffSwingTimer()
    end
    target.off_weapon_id = new_off_guid
end

function target.OnUpdate(elapsed)
    if settings.enabled and UnitExists("target") then
        target.UpdateMainSwingTimer(elapsed)
        target.UpdateOffSwingTimer(elapsed)

        target.UpdateVisualsOnUpdate()
    else
        local edit = _G.WildCHUDFrame and _G.WildCHUDFrame.edit and _G.WildCHUDFrame.edit.on
        if not (edit and settings.enabled) then target.frame:Hide() end
    end
end

function target.OnAttackSpeedChanged()
    if settings.enabled and UnitExists("target") then
        target.UpdateMainWeaponSpeed()
        target.UpdateOffWeaponSpeed()

        if target.mainSpeedChanged or target.offSpeedChanged then
            target.mainSwingTimer = target.mainSwingTimer *  target.mainSpeed / target.mainSpeedPrev
            if target.hasOffhand then
                target.offSwingTimer = target.offSwingTimer * target.offSpeed / target.offSpeedPrev
            end
        end
    end
end

function target.UpdateMainWeaponSpeed()
    if not UnitExists("target") then return end
    local speed = UnitAttackSpeed("target")
    if IsSecret(speed) then
        target.mainSpeedSecret = true
        target.mainSpeedChanged = false
        return
    end
    target.mainSpeedSecret = false
    if not speed or speed == 0 then
        target.mainSpeedChanged = false
        return
    end
    if target.mainSpeed then
        target.mainSpeedPrev = target.mainSpeed
    else
        target.mainSpeedPrev = speed
    end
    target.mainSpeed = speed
    target.mainSpeedChanged = target.mainSpeed ~= target.mainSpeedPrev
    main_bar:SetMinMaxValues(0, target.mainSpeed)
end

function target.UpdateOffWeaponSpeed()
    if not UnitExists("target") then return end
    local _, speed = UnitAttackSpeed("target")
    if IsSecret(speed) then
        target.offSpeedSecret = true
        target.offSpeedChanged = false
        return
    end
    target.offSpeedSecret = false
    if not speed or speed == 0 then
        target.hasOffhand = false
        target.offSpeedChanged = false
        return
    end
    if target.offSpeed then
        target.offSpeedPrev = target.offSpeed
    else
        target.offSpeedPrev = speed
    end
    target.offSpeed = speed
    target.hasOffhand = true
    target.offSpeedChanged = target.offSpeed ~= target.offSpeedPrev
    off_bar:SetMinMaxValues(0, target.offSpeed)
end

local function swingHandler(isOffHand)
    if isOffHand then
        target.ResetOffSwingTimer()
    else
        target.ResetMainSwingTimer()
    end
end

local function spellHandler(spellID)
    if IsQueuedSpell(spellID, target.class) then
        swingHandler(false)
    end
end

function target.OnCombatLogUnfiltered(combatInfo)
    local sourceGUID = combatInfo[4]
    local destGUID = combatInfo[8]
    if sourceGUID == target.guid then
        local subevent = combatInfo[2]

        if subevent == "SWING_DAMAGE" then
            local isOffHand = combatInfo[21]
            swingHandler(isOffHand)

        elseif subevent == "SWING_MISSED" then
            local isOffHand = combatInfo[13]
            swingHandler(isOffHand)

        elseif subevent == "SPELL_DAMAGE" or subevent == "SPELL_MISSED" then
            local spellID = combatInfo[12]
            spellHandler(spellID)

        end
    elseif destGUID == target.guid then
        local subevent = combatInfo[2]

        local missType
        if subevent == "SWING_MISSED" then
            missType = combatInfo[12]
        elseif subevent == "SPELL_MISSED" then
            missType = combatInfo[15]
        end

        if missType == "PARRY" then
            -- parry haste calculations:
            -- if swing is below 20%, do nothing.
            -- if swing is above 20%, reduce by 40% of main_weapon_speed
            -- if new swing is below 20%, set to 20% (parry cannot reduce swing timer below 20%)
            local maxParryHaste = target.mainSpeed * 0.8

            if target.mainSwingTimer < maxParryHaste then
                target.mainSwingTimer = min(target.mainSwingTimer + target.mainSpeed * 0.4, maxParryHaste)
            end
        end
    end
end

function target.ResetMainSwingTimer()
    target.mainSwingTimer = 0
end

function target.ResetOffSwingTimer()
    target.offSwingTimer = 0
end

function target.ZeroizeSwingTimers()
    target.mainSwingTimer = target.mainSpeed
    target.offSwingTimer = target.offSpeed
end

function target.UpdateMainSparkDisplay()
    if target.mainSpeedSecret then
        main_spark:Hide()
    else
        if addon_data.settings.appearance.sparks and target.mainSwingTimer < target.mainSpeed then
            main_spark:Show()
            local bar_size = min(target.mainSwingTimer * settings.width / target.mainSpeed, settings.width)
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

function target.UpdateOffSparkDisplay()
    if target.hasOffHand then
        if target.offSpeedSecret then
            off_spark:Hide()
        else
            if settings.show_offhand and (settings.combined_bar or addon_data.settings.appearance.sparks and target.offSwingTimer < target.offSpeed) then
                off_spark:Show()
                local bar_size = min(target.offSwingTimer * settings.width / target.offSpeed, settings.width)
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

function target.UpdateMainSwingTimer(elapsed)
    if settings.enabled and UnitExists("target") and not IsSecret(target.mainSpeed) and not IsSecret(target.mainSwingTimer) then
        local mainSpeed = target.mainSpeed

        target.mainSwingTimer = min(target.mainSwingTimer + elapsed, target.mainSpeed)

        if settings.fill_empty then
            main_bar:SetValue(target.mainSwingTimer)
        else
            main_bar:SetValue(mainSpeed - target.mainSwingTimer)
        end
        main_right_text:SetText(SimpleRound(target.mainSpeed - target.mainSwingTimer, 0.1))

        target.UpdateMainSparkDisplay()
    end
end

function target.UpdateOffSwingTimer(elapsed)
    if settings.enabled and UnitExists("target") and target.hasOffhand and not IsSecret(target.offSpeed) and not IsSecret(target.offSwingTimer) then
        local offSpeed = target.offSpeed

        target.offSwingTimer = min(target.offSwingTimer + elapsed, target.offSpeed)

        if settings.fill_empty then
            off_bar:SetValue(target.offSwingTimer)
        else
            off_bar:SetValue(offSpeed - target.offSwingTimer)
        end
        off_right_text:SetText(SimpleRound(target.offSpeed - target.offSwingTimer, 0.1))

        target.UpdateOffSparkDisplay()
    end
end

--[[============================================================================================]]--
--[[===================================== VISUALS RELATED ======================================]]--
--[[============================================================================================]]--
function target.UpdateVisualsOnUpdate()
    local frame = target.frame
    if settings.enabled and UnitExists("target") and not IsSecret(target.mainSpeed) and not IsSecret(target.mainSwingTimer) then
        if not frame:IsShown() then
            target.UpdateVisualsOnSettingsChange()
        end

        frame:Show()
        local main_speed = target.mainSpeed
        local main_timer = target.mainSwingTimer

        -- Update the main bars width
        local main_width = math.min(settings.width - (settings.width * (main_timer / main_speed)), settings.width)
        if not settings.fill_empty then
            main_width = settings.width - main_width + 0.001
        end
        if settings.fill_empty then
            main_bar:SetValue(main_timer)
            main_spark:SetPoint("LEFT", main_timer * settings.width / main_speed - 8, 0)
        else
            main_bar:SetValue(main_speed - main_timer)
        end
        main_spark:SetShown(addon_data.settings.appearance.sparks and main_timer > 0 and main_timer < main_speed)
        main_right_text:SetText(tostring(SimpleRound(main_timer, 0.1)))
        -- Update the off hand bar
        if target.hasOffhand and settings.show_offhand then
            off_bar:Show()
            off_left_text:SetShown(settings.show_left_text)
            off_right_text:SetShown(settings.show_right_text)
            local off_speed = target.offSpeed
            local off_timer = target.offSwingTimer

            -- Update the off-hand bar's width
            local off_width = math.min(settings.width - (settings.width * (off_timer / off_speed)), settings.width)
            if not settings.fill_empty then
                off_width = settings.width - off_width + 0.001
            end
            off_bar:SetWidth(off_width)
            off_spark:SetPoint("BOTTOMLEFT", off_width - 8, 0)
            off_spark:SetShown(addon_data.settings.appearance.sparks and off_timer > 0 and off_timer < off_speed)
            -- Update the off-hand bar's text
            off_right_text:SetText(tostring(SimpleRound(off_timer, 0.1)))
        else
            off_bar:Hide()
            off_left_text:Hide()
            off_right_text:Hide()
        end
        -- Update the frame's appearance based on settings
        if target.hasOffhand and settings.show_offhand then
            frame:SetHeight((settings.height * 2) + 2)
        else
            frame:SetHeight(settings.height)
        end
        -- Update the alpha
        if addon_data.player.inCombat then
            frame:SetAlpha(settings.in_combat_alpha)
        else
            frame:SetAlpha(settings.ooc_alpha)
        end
    else
        local edit = _G.WildCHUDFrame and _G.WildCHUDFrame.edit and _G.WildCHUDFrame.edit.on
        if not (edit and settings.enabled) then frame:Hide() end
    end
end

function target.UpdateVisualsOnSettingsChange()
    local frame = target.frame
    if settings.enabled then
        frame:Show()
        frame:ClearAllPoints()
        frame:SetPoint(settings.point, UIParent, settings.rel_point, settings.x_offset, settings.y_offset)
        frame:SetWidth(settings.width)

        addon_data.appearance.SetupFrame(frame, settings.show_border)

        addon_data.appearance.SetupBar(main_bar, settings.show_border)
        addon_data.appearance.SetupBar(off_bar, settings.show_border)

        main_bar:SetStatusBarColor(settings.main_r, settings.main_g, settings.main_b, settings.main_a)
        off_bar:SetStatusBarColor(settings.off_r, settings.off_g, settings.off_b, settings.off_a)

        main_bar:SetHeight(settings.height)
        off_bar:SetHeight(settings.height)

        if settings.fill_empty then
            main_bar:SetValue(target.mainSwingTimer)
            if target.hasOffhand then
                off_bar:SetValue(target.offSwingTimer)
            end
        else
            main_bar:SetValue(target.mainSpeed - target.mainSwingTimer)
            if target.hasOffhand then
                off_bar:SetValue(target.offSpeed - target.offSwingTimer)
            end
        end

        main_spark:SetSize(16, settings.height)
        off_spark:SetSize(16, settings.height)

        target.UpdateMainSparkDisplay()
        target.UpdateOffSparkDisplay()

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

        off_left_text:SetShown(settings.show_left_text)
        off_right_text:SetShown(settings.show_right_text)

        if settings.show_offhand and target.hasOffhand then
            off_bar:Show()
            off_left_text:SetShown(settings.show_left_text)
            off_right_text:SetShown(settings.show_right_text)
        else
            off_bar:Hide()
            off_left_text:Hide()
            off_right_text:Hide()
        end
    else
        frame:Hide()
    end
end

function target.OnFrameDragStart()
    if not settings.is_locked then
        target.frame:StartMoving()
    end
end

function target.OnFrameDragStop()
    local frame = target.frame
    frame:StopMovingOrSizing()
    local point, _, rel_point, x_offset, y_offset = frame:GetPoint()
    if x_offset < 20 and x_offset > -20 then
        x_offset = 0
    end
    settings.point = point
    settings.rel_point = rel_point
    settings.x_offset = SimpleRound(x_offset, 1)
    settings.y_offset = SimpleRound(y_offset, 1)
    target.UpdateVisualsOnSettingsChange()
    target.UpdateConfigPanelValues()
end

function target.InitializeVisuals()
    -- Create the frame
    target.frame = CreateFrame("Frame", addon_name .. "TargetFrame", UIParent)
    local frame = target.frame
    frame:SetMovable(true)
    frame:EnableMouse(not settings.is_locked)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", target.OnFrameDragStart)
    frame:SetScript("OnDragStop", target.OnFrameDragStop)

    -- Create the main hand bar
    frame.main_bar = CreateFrame("StatusBar", nil, frame)
    main_bar = frame.main_bar
    main_bar:SetPoint("TOP")
    main_bar:SetPoint("LEFT")
    main_bar:SetPoint("RIGHT")
    main_bar:SetMinMaxValues(0, target.mainSpeed)

    -- Create the main spark
    frame.main_spark = frame:CreateTexture(nil,"OVERLAY")
    main_spark = frame.main_spark
    main_spark:SetPoint("TOP")
    main_spark:SetTexture('Interface/AddOns/WildCHUD/WST/images/Spark')

    main_bar.textFrame = CreateFrame("Frame", nil, main_bar)
    main_bar.textFrame:SetFrameLevel(5)
    main_bar.textFrame:SetAllPoints()
    -- Create the main hand bar left text
    main_bar.left_text = main_bar.textFrame:CreateFontString(nil, "OVERLAY")
    main_left_text = main_bar.left_text
    main_left_text:SetFont(addon_data.utils.GetFont(), settings.fontsize)
    main_left_text:SetText(L"Main-Hand")
    main_left_text:SetJustifyV("MIDDLE")
    main_left_text:SetJustifyH("LEFT")
    -- Create the main hand bar right text
    main_bar.right_text = main_bar.textFrame:CreateFontString(nil, "OVERLAY")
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
    off_bar:SetMinMaxValues(0, target.offSpeed)
    -- Create the off spark
    frame.off_spark = frame:CreateTexture(nil,"OVERLAY")
    off_spark = frame.off_spark
    off_spark:SetPoint("BOTTOM")
    off_spark:SetTexture('Interface/AddOns/WildCHUD/WST/images/Spark')

    off_bar.textFrame = CreateFrame("Frame", nil, off_bar)
    off_bar.textFrame:SetFrameLevel(5)
    off_bar.textFrame:SetAllPoints()
    -- Create the off hand bar left text
    off_bar.left_text = off_bar.textFrame:CreateFontString(nil, "OVERLAY")
    off_left_text = off_bar.left_text
    off_left_text:SetFont(addon_data.utils.GetFont(), settings.fontsize)
    off_left_text:SetText(L"Off-Hand")
    off_left_text:SetJustifyV("MIDDLE")
    off_left_text:SetJustifyH("LEFT")
    -- Create the off hand bar right text
    off_bar.right_text = off_bar.textFrame:CreateFontString(nil, "OVERLAY")
    off_right_text = off_bar.right_text
    off_right_text:SetFont(addon_data.utils.GetFont(), settings.fontsize)
    off_right_text:SetJustifyV("MIDDLE")
    off_right_text:SetJustifyH("RIGHT")

    target.UpdateVisualsOnSettingsChange()
    target.UpdateVisualsOnUpdate()
    frame:Show()
end

--[[============================================================================================]]--
--[[================================== CONFIG WINDOW RELATED ===================================]]--
--[[============================================================================================]]--

local config = addon_data.config

function target.UpdateConfigPanelValues()
    local panel = target.config_frame
    panel.enabled_checkbox:SetChecked(settings.enabled)
    panel.show_offhand_checkbox:SetChecked(settings.show_offhand)
    panel.show_border_checkbox:SetChecked(settings.show_border)
    panel.fill_empty_checkbox:SetChecked(settings.fill_empty)
    panel.show_left_text_checkbox:SetChecked(settings.show_left_text)
    panel.show_right_text_checkbox:SetChecked(settings.show_right_text)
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
end

function target.EnabledCheckBoxOnClick(self)
    settings.enabled = self:GetChecked()
    target.UpdateVisualsOnSettingsChange()
end

function target.ShowOffHandCheckBoxOnClick(self)
    settings.show_offhand = self:GetChecked()
    target.UpdateVisualsOnSettingsChange()
end

function target.ShowBorderCheckBoxOnClick(self)
    settings.show_border = self:GetChecked()
    target.UpdateVisualsOnSettingsChange()
end

function target.FillEmptyCheckBoxOnClick(self)
    settings.fill_empty = self:GetChecked()
    target.UpdateVisualsOnSettingsChange()
end

function target.ShowLeftTextCheckBoxOnClick(self)
    settings.show_left_text = self:GetChecked()
    target.UpdateVisualsOnSettingsChange()
end

function target.ShowRightTextCheckBoxOnClick(self)
    settings.show_right_text = self:GetChecked()
    target.UpdateVisualsOnSettingsChange()
end

function target.WidthEditBoxOnEnter(self)
    settings.width = tonumber(self:GetText())
    target.UpdateVisualsOnSettingsChange()
end

function target.HeightEditBoxOnEnter(self)
    settings.height = tonumber(self:GetText())
    target.UpdateVisualsOnSettingsChange()
end

function target.FontSizeEditBoxOnEnter(self)
    settings.fontsize = tonumber(self:GetText())
    target.UpdateVisualsOnSettingsChange()
end

function target.XOffsetEditBoxOnEnter(self)
    settings.x_offset = tonumber(self:GetText())
    target.UpdateVisualsOnSettingsChange()
end

function target.YOffsetEditBoxOnEnter(self)
    settings.y_offset = tonumber(self:GetText())
    target.UpdateVisualsOnSettingsChange()
end

function target.MainColorPickerOnClick()
    local colorTable = settings
    local r = "main_r"
    local g = "main_g"
    local b = "main_b"
    local a = "main_a"
    local updateFunc = function()
        target.UpdateConfigPanelValues()
        target.UpdateVisualsOnSettingsChange()
    end

    config.setup_color_picker(colorTable, r, g, b, a, updateFunc)
end

function target.MainTextColorPickerOnClick()
    local colorTable = settings
    local r = "main_text_r"
    local g = "main_text_g"
    local b = "main_text_b"
    local a = "main_text_a"
    local updateFunc = function()
        target.UpdateConfigPanelValues()
        target.UpdateVisualsOnSettingsChange()
    end

    config.setup_color_picker(colorTable, r, g, b, a, updateFunc)
end

function target.OffColorPickerOnClick()
    local colorTable = settings
    local r = "off_r"
    local g = "off_g"
    local b = "off_b"
    local a = "off_a"
    local updateFunc = function()
        target.UpdateConfigPanelValues()
        target.UpdateVisualsOnSettingsChange()
    end

    config.setup_color_picker(colorTable, r, g, b, a, updateFunc)
end

function target.OffTextColorPickerOnClick()
    local colorTable = settings
    local r = "off_text_r"
    local g = "off_text_g"
    local b = "off_text_b"
    local a = "off_text_a"
    local updateFunc = function()
        target.UpdateConfigPanelValues()
        target.UpdateVisualsOnSettingsChange()
    end

    config.setup_color_picker(colorTable, r, g, b, a, updateFunc)
end

function target.CombatAlphaOnValChange(self)
    settings.in_combat_alpha = tonumber(self:GetValue())
    target.UpdateVisualsOnSettingsChange()
end

function target.OOCAlphaOnValChange(self)
    settings.ooc_alpha = tonumber(self:GetValue())
    target.UpdateVisualsOnSettingsChange()
end

function target.CreateConfigPanel(parent_panel)
    target.config_frame = CreateFrame("Frame", addon_name .. "TargetConfigPanel", parent_panel)
    local panel = target.config_frame
    -- Title Text
    panel.title_text = config.TextFactory(panel, L"Target Swing Bar Settings", 20)
    panel.title_text:SetPoint("TOPLEFT", 10, -10)
    panel.title_text:SetTextColor(1, 0.82, 0, 1)

    -- Enabled Checkbox
    panel.enabled_checkbox = config.CheckBoxFactory(
        "TargetEnabledCheckBox",
        panel,
        L"Enable",
        L"Enables the target's swing bars.",
        target.EnabledCheckBoxOnClick)
    panel.enabled_checkbox:SetPoint("TOPLEFT", 10, -40)
    -- Show Off-Hand Checkbox
    panel.show_offhand_checkbox = config.CheckBoxFactory(
        "TargetShowOffHandCheckBox",
        panel,
        L"Show Off-Hand",
        L"Enables the target's off-hand swing bar.",
        target.ShowOffHandCheckBoxOnClick)
    panel.show_offhand_checkbox:SetPoint("TOPLEFT", 10, -60)
    -- Show Border Checkbox
    panel.show_border_checkbox = config.CheckBoxFactory(
        "TargetShowBorderCheckBox",
        panel,
        L"Show Border",
        L"Enables the target bar's border.",
        target.ShowBorderCheckBoxOnClick)
    panel.show_border_checkbox:SetPoint("TOPLEFT", 10, -80)
    -- Fill/Empty Checkbox
    panel.fill_empty_checkbox = config.CheckBoxFactory(
        "TargetFillEmptyCheckBox",
        panel,
        L"Fill / Empty",
        L"Determines if the bar is full or empty when a swing is ready.",
        target.FillEmptyCheckBoxOnClick)
    panel.fill_empty_checkbox:SetPoint("TOPLEFT", 10, -100)
    -- Show Left Text Checkbox
    panel.show_left_text_checkbox = config.CheckBoxFactory(
        "TargetShowLeftTextCheckBox",
        panel,
        L"Show Left Text",
        L"Enables the target's left side text.",
        target.ShowLeftTextCheckBoxOnClick)
    panel.show_left_text_checkbox:SetPoint("TOPLEFT", 10, -120)
    -- Show Right Text Checkbox
    panel.show_right_text_checkbox = config.CheckBoxFactory(
        "TargetShowRightTextCheckBox",
        panel,
        L"Show Right Text",
        L"Enables the target's right side text.",
        target.ShowRightTextCheckBoxOnClick)
    panel.show_right_text_checkbox:SetPoint("TOPLEFT", 10, -140)

    -- Width EditBox
    panel.width_editbox = config.EditBoxFactory(
        "TargetWidthEditBox",
        panel,
        L"Bar Width",
        75,
        25,
        target.WidthEditBoxOnEnter)
    panel.width_editbox:SetPoint("TOPLEFT", 240, -60)
    -- Height EditBox
    panel.height_editbox = config.EditBoxFactory(
        "TargetHeightEditBox",
        panel,
        L"Bar Height",
        75,
        25,
        target.HeightEditBoxOnEnter)
    panel.height_editbox:SetPoint("TOPLEFT", 320, -60)
    -- Font Size EditBox
    panel.fontsize_editbox = config.EditBoxFactory(
        "FontSizeEditBox",
        panel,
        "Font Size",
        75,
        25,
        target.FontSizeEditBoxOnEnter)
    panel.fontsize_editbox:SetPoint("TOPLEFT", 160, -60)
    -- X Offset EditBox
    panel.x_offset_editbox = config.EditBoxFactory(
        "TargetXOffsetEditBox",
        panel,
        L"X Offset",
        75,
        25,
        target.XOffsetEditBoxOnEnter)
    panel.x_offset_editbox:SetPoint("TOPLEFT", 200, -110)
    -- Y Offset EditBox
    panel.y_offset_editbox = config.EditBoxFactory(
        "TargetYOffsetEditBox",
        panel,
        L"Y Offset",
        75,
        25,
        target.YOffsetEditBoxOnEnter)
    panel.y_offset_editbox:SetPoint("TOPLEFT", 280, -110)

    -- Main-hand color picker
    panel.main_color_picker = config.color_picker_factory(
        "TargetMainColorPicker",
        panel,
        settings.main_r, settings.main_g, settings.main_b, settings.main_a,
        L"Main-hand Bar Color",
        target.MainColorPickerOnClick)
    panel.main_color_picker:SetPoint("TOPLEFT", 205, -150)
    -- Main-hand color text picker
    panel.main_text_color_picker = config.color_picker_factory(
        "TargetMainTextColorPicker",
        panel,
        settings.main_text_r, settings.main_text_g, settings.main_text_b, settings.main_text_a,
        L"Main-hand Bar Text Color",
        target.MainTextColorPickerOnClick)
    panel.main_text_color_picker:SetPoint("TOPLEFT", 205, -170)
    -- Off-hand color picker
    panel.off_color_picker = config.color_picker_factory(
        "TargetOffColorPicker",
        panel,
        settings.off_r, settings.off_g, settings.off_b, settings.off_a,
        L"Off-hand Bar Color",
        target.OffColorPickerOnClick)
    panel.off_color_picker:SetPoint("TOPLEFT", 205, -200)
    -- Off-hand color text picker
    panel.off_text_color_picker = config.color_picker_factory(
        "TargetOffTextColorPicker",
        panel,
        settings.off_text_r, settings.off_text_g, settings.off_text_b, settings.off_text_a,
        L"Off-hand Bar Text Color",
        target.OffTextColorPickerOnClick)
    panel.off_text_color_picker:SetPoint("TOPLEFT", 205, -220)

    -- In Combat Alpha Slider
    panel.in_combat_alpha_slider = config.SliderFactory(
        "TargetInCombatAlphaSlider",
        panel,
        L"In Combat Alpha",
        0,
        1,
        0.05,
        target.CombatAlphaOnValChange)
    panel.in_combat_alpha_slider:SetPoint("TOPLEFT", 420, -60)
    -- Out Of Combat Alpha Slider
    panel.ooc_alpha_slider = config.SliderFactory(
        "TargetOOCAlphaSlider",
        panel,
        L"Out of Combat Alpha",
        0,
        1,
        0.05,
        target.OOCAlphaOnValChange)
    panel.ooc_alpha_slider:SetPoint("TOPLEFT", 420, -110)

    -- Return the final panel
    target.UpdateConfigPanelValues()
    return panel
end