---@type "WildCHUD Swing Timer"
local addon_name = select(1, ...)
---@class addon_data
local addon_data = select(2, ...)
local L = addon_data.localization.get

--[[====================================================================================]]--
--[[================================== INITIALIZATION ==================================]]--
--[[====================================================================================]]--

--- define addon structure from the above local variable
local warrior               = {}
addon_data.warrior          = warrior

local queuing               = addon_data.queuing
local player                = addon_data.player

---@type Frame|StatusBar|Texture
local barSlamDelay
---@type Texture
local sparkSlamGCD

local settings              = {}
warrior.default_settings    = {
    -- bar coloring
    coloring_enabled = true,
    color_mh = true,
    color_oh = true,
    cleave = true,
    queued_mh_r = 0.9, queued_mh_g = 0.6, queued_mh_b = 0.1, queued_mh_a = 1.0,
    queued_mh_text_r = 1.0, queued_mh_text_g = 1.0, queued_mh_text_b = 1.0, queued_mh_text_a = 1.0,
    queued_oh_r = 0.9, queued_oh_g = 0.6, queued_oh_b = 0.1, queued_oh_a = 1.0,
    queued_oh_text_r = 1.0, queued_oh_text_g = 1.0, queued_oh_text_b = 1.0, queued_oh_text_a = 1.0,
    cleave_mh_r = 0.1, cleave_mh_g = 0.8, cleave_mh_b = 0.2, cleave_mh_a = 1.0,
    cleave_mh_text_r = 1.0, cleave_mh_text_g = 1.0, cleave_mh_text_b = 1.0, cleave_mh_text_a = 1.0,
    cleave_oh_r = 0.1, cleave_oh_g = 0.8, cleave_oh_b = 0.2, cleave_oh_a = 1.0,
    cleave_oh_text_r = 1.0, cleave_oh_text_g = 1.0, cleave_oh_text_b = 1.0, cleave_oh_text_a = 1.0,
    -- slam delay bar
    slam_delay_enabled = true,
    slam_delay_bar = true,
    slam_delay = 0.100,
    slam_delay_r = 0.9, slam_delay_g = 0.1, slam_delay_b = 0, slam_delay_a = 1.0,
    slam_delay_one_handing = false,
    slam_gcd_spark = true,
}

local IsSpellKnown          = addon_data.spells.IsSpellKnown

local SLAM_IDS              = addon_data.spells.GetSpellIDs(L"Slam")

function warrior.LoadSettings()
    settings = addon_data.settings.warrior
end

function warrior.RestoreDefaults()
    for setting, value in pairs(warrior.default_settings) do
        settings[setting] = value
    end
    warrior.UpdateVisualsOnSettingsChange()
    warrior.UpdateConfigPanelValues()
end

--[[=====================================================================================]]--
--[[================================== EVENT HANDLING ===================================]]--
--[[=====================================================================================]]--

function warrior.IsSlamKnown()
    for spellID, _ in pairs(SLAM_IDS) do
        if IsSpellKnown(spellID) then
            return true
        end
    end
    return false
end

warrior.isImpSlam = function() end

local function UpdateSlamDisplay()
    local frame = player.frame

    if warrior.IsSlamNotApplicable() then
        barSlamDelay:Hide()
        sparkSlamGCD:Hide()
        return
    end

    if player.hasTwoHand or settings.slam_delay_one_handing then
        barSlamDelay:SetShown(settings.slam_delay_enabled and settings.slam_delay > 0)
        sparkSlamGCD:SetShown(settings.slam_gcd_spark)
    else
        barSlamDelay:Hide()
        sparkSlamGCD:Hide()
    end
end
warrior.UpdateSlamDisplay = UpdateSlamDisplay

function UpdateIndicators()
    local frame = player.frame

    local frameWidth = frame:GetWidth()
    local secondWidth = frameWidth / player.mainSpeed

    local attackSpeed = UnitAttackSpeed("player")
    barSlamDelay:SetMinMaxValues(0, attackSpeed)
    barSlamDelay:SetValue(settings.slam_delay)
    if addon_data.settings.player.fill_empty then
        barSlamDelay:SetReverseFill(true)
        sparkSlamGCD:ClearPoint("LEFT")
        sparkSlamGCD:SetPoint("RIGHT", -1.5 * secondWidth + 8, 0)
    else
        barSlamDelay:SetReverseFill(false)
        sparkSlamGCD:ClearPoint("RIGHT")
        sparkSlamGCD:SetPoint("LEFT", 1.5 * secondWidth - 8, 0)
    end
end

function warrior.OnAttackSpeedChanged()
    UpdateIndicators()
end

function warrior.OnBarChanged()
    UpdateIndicators()
end

function warrior.OnSpellsChanged()
    UpdateSlamDisplay()
end

function warrior.OnPlayerLogin()
    UpdateSlamDisplay()
    UpdateIndicators()
end

function warrior.OnInventoryChange()
    UpdateSlamDisplay()
end

--[[================================================================================]]--
--[[=================================== VISUALS ====================================]]--
--[[================================================================================]]--

local function UpdateColorPalettes()
    if not settings.coloring_enabled then
        queuing.UnregisterAllSpells()
    else
        local heroicStrikePalette = {
            MainHand = settings.color_mh and {
                bar = {
                    r = settings.queued_mh_r,
                    g = settings.queued_mh_g,
                    b = settings.queued_mh_b,
                    a = settings.queued_mh_a,
                },
                text = {
                    r = settings.queued_mh_text_r,
                    g = settings.queued_mh_text_g,
                    b = settings.queued_mh_text_b,
                    a = settings.queued_mh_text_a,
                }
            } or nil,
            OffHand = settings.color_oh and {
                bar = {
                    r = settings.queued_oh_r,
                    g = settings.queued_oh_g,
                    b = settings.queued_oh_b,
                    a = settings.queued_oh_a,
                },
                text = {
                    r = settings.queued_oh_text_r,
                    g = settings.queued_oh_text_g,
                    b = settings.queued_oh_text_b,
                    a = settings.queued_oh_text_a,
                }
            } or nil
        }
        local cleavePalette
        if settings.cleave then
            cleavePalette = {
                MainHand = settings.color_mh and {
                    bar = {
                        r = settings.cleave_mh_r,
                        g = settings.cleave_mh_g,
                        b = settings.cleave_mh_b,
                        a = settings.cleave_mh_a,
                    },
                    text = {
                        r = settings.cleave_mh_text_r,
                        g = settings.cleave_mh_text_g,
                        b = settings.cleave_mh_text_b,
                        a = settings.cleave_mh_text_a,
                    }
                } or nil,
                OffHand = settings.color_oh and {
                    bar = {
                        r = settings.cleave_oh_r,
                        g = settings.cleave_oh_g,
                        b = settings.cleave_oh_b,
                        a = settings.cleave_oh_a,
                    },
                    text = {
                        r = settings.cleave_oh_text_r,
                        g = settings.cleave_oh_text_g,
                        b = settings.cleave_oh_text_b,
                        a = settings.cleave_oh_text_a,
                    }
                } or nil
            }
        else
            cleavePalette = heroicStrikePalette
        end
        queuing.RegisterSpell(L"Heroic Strike", heroicStrikePalette)
        queuing.RegisterSpell(L"Cleave", cleavePalette)
    end
end

function warrior.UpdateVisualsOnSettingsChange()
    if player.class ~= "WARRIOR" then return end

    addon_data.appearance.SetupBar(barSlamDelay, addon_data.settings.player.show_border, "Right")
    barSlamDelay:SetStatusBarColor(settings.slam_delay_r, settings.slam_delay_g, settings.slam_delay_b, settings.slam_delay_a)
    sparkSlamGCD:SetVertexColor(settings.slam_delay_r, settings.slam_delay_g, settings.slam_delay_b, settings.slam_delay_a)
    UpdateColorPalettes()
    UpdateSlamDisplay()
    UpdateIndicators()
end

function warrior.InitializeVisuals()
    local frame = player.frame
    frame.slamIndicators = CreateFrame("Frame", nil, frame)
    frame.slamIndicators:SetAllPoints()

    frame.slamIndicators.barSlamDelay = CreateFrame("StatusBar", nil, frame.slamIndicators)
    barSlamDelay = frame.slamIndicators.barSlamDelay
    barSlamDelay:SetAllPoints()

    frame.slamIndicators.sparkSlamGCD = frame.slamIndicators:CreateTexture(nil, "OVERLAY")
    sparkSlamGCD = frame.slamIndicators.sparkSlamGCD
    sparkSlamGCD:SetPoint("TOP")
    sparkSlamGCD:SetPoint("BOTTOM")
    sparkSlamGCD:SetWidth(16)
    sparkSlamGCD:SetTexture("Interface/AddOns/WildCHUD/WST/images/Spark")

    warrior.UpdateVisualsOnSettingsChange()
end

--[[====================================================================================]]--
--[[================================== CONFIG WINDOW ===================================]]--
--[[====================================================================================]]--

local config = addon_data.config

local function displayCleave(enabled)
    local panel = warrior.config_frame

    if enabled then
        panel.cleave_mh_color_picker:Show()
        panel.cleave_mh_text_color_picker:Show()
        panel.cleave_oh_color_picker:Show()
        panel.cleave_oh_text_color_picker:Show()

        panel.queued_mh_color_picker.text:SetText(L"Heroic Strike Main-Hand Bar Color")
        panel.queued_mh_text_color_picker.text:SetText(L"Heroic Strike Main-Hand Bar Text Color")
        panel.queued_oh_color_picker.text:SetText(L"Heroic Strike Off-Hand Bar Color")
        panel.queued_oh_text_color_picker.text:SetText(L"Heroic Strike Off-Hand Bar Text Color")
    else
        panel.cleave_mh_color_picker:Hide()
        panel.cleave_mh_text_color_picker:Hide()
        panel.cleave_oh_color_picker:Hide()
        panel.cleave_oh_text_color_picker:Hide()

        panel.queued_mh_color_picker.text:SetText(L"Queued Main-Hand Bar Color")
        panel.queued_mh_text_color_picker.text:SetText(L"Queued Main-Hand Bar Text Color")
        panel.queued_oh_color_picker.text:SetText(L"Queued Off-Hand Bar Color")
        panel.queued_oh_text_color_picker.text:SetText(L"Queued Off-Hand Bar Text Color")
    end
end

function warrior.UpdateConfigPanelValues()
    local panel = warrior.config_frame

    panel.enabled_checkbox:SetChecked(settings.coloring_enabled)
    panel.color_mh_checkbox:SetChecked(settings.color_mh)
    panel.color_oh_checkbox:SetChecked(settings.color_oh)
    panel.cleave_checkbox:SetChecked(settings.cleave)

    panel.queued_mh_color_picker.foreground:SetColorTexture(
        settings.queued_mh_r, settings.queued_mh_g, settings.queued_mh_b, settings.queued_mh_a)
    panel.queued_mh_text_color_picker.foreground:SetColorTexture(
        settings.queued_mh_text_r, settings.queued_mh_text_g, settings.queued_mh_text_b, settings.queued_mh_text_a)
    panel.queued_oh_color_picker.foreground:SetColorTexture(
        settings.queued_oh_r, settings.queued_oh_g, settings.queued_oh_b, settings.queued_oh_a)
    panel.queued_oh_text_color_picker.foreground:SetColorTexture(
        settings.queued_oh_text_r, settings.queued_oh_text_g, settings.queued_oh_text_b, settings.queued_oh_text_a)

    panel.cleave_mh_color_picker.foreground:SetColorTexture(
        settings.cleave_mh_r, settings.cleave_mh_g, settings.cleave_mh_b, settings.cleave_mh_a)
    panel.cleave_mh_text_color_picker.foreground:SetColorTexture(
        settings.cleave_mh_text_r, settings.cleave_mh_text_g, settings.cleave_mh_text_b, settings.cleave_mh_text_a)
    panel.cleave_oh_color_picker.foreground:SetColorTexture(
        settings.cleave_oh_r, settings.cleave_oh_g, settings.cleave_oh_b, settings.cleave_oh_a)
    panel.cleave_oh_text_color_picker.foreground:SetColorTexture(
        settings.cleave_oh_text_r, settings.cleave_oh_text_g, settings.cleave_oh_text_b, settings.cleave_oh_text_a)

    displayCleave(settings.cleave)

    panel.enable_slam_delay:SetChecked(settings.slam_delay_enabled)
    panel.enable_slam_delay_one_handing:SetChecked(settings.slam_delay_one_handing)
    panel.enable_slam_gcd_spark:SetChecked(settings.slam_gcd_spark)
    panel.slam_delay_color_picker.foreground:SetColorTexture(
        settings.slam_delay_r, settings.slam_delay_g, settings.slam_delay_b, settings.slam_delay_a)
    panel.slam_delay_slider:SetValue(settings.slam_delay)
    panel.slam_delay_slider.editbox:SetCursorPosition(0)
end

function warrior.EnabledCheckBoxOnClick(self)
    settings.coloring_enabled = self:GetChecked()
    warrior.UpdateVisualsOnSettingsChange()
end

function warrior.ColorMainHandCheckBoxOnClick(self)
    settings.color_mh = self:GetChecked()
    warrior.UpdateVisualsOnSettingsChange()
end

function warrior.ColorOffHandCheckBoxOnClick(self)
    settings.color_oh = self:GetChecked()
    warrior.UpdateVisualsOnSettingsChange()
end

function warrior.CleaveCheckBoxOnClick(self)
    local checked = self:GetChecked()
    settings.cleave = checked
    displayCleave(checked)
end

function warrior.QueuedMainHandColorPickerOnClick()
    local colorTable = settings
    local r = "queued_mh_r"
    local g = "queued_mh_g"
    local b = "queued_mh_b"
    local a = "queued_mh_a"
    local updateFunc = function()
        warrior.UpdateConfigPanelValues()
        warrior.UpdateVisualsOnSettingsChange()
    end

    config.setup_color_picker(colorTable, r, g, b, a, updateFunc)
end

function warrior.QueuedMainHandTextColorPickerOnClick()
    local colorTable = settings
    local r = "queued_mh_text_r"
    local g = "queued_mh_text_g"
    local b = "queued_mh_text_b"
    local a = "queued_mh_text_a"
    local updateFunc = function()
        warrior.UpdateConfigPanelValues()
        warrior.UpdateVisualsOnSettingsChange()
    end

    config.setup_color_picker(colorTable, r, g, b, a, updateFunc)
end

function warrior.QueuedOffHandColorPickerOnClick()
    local colorTable = settings
    local r = "queued_oh_r"
    local g = "queued_oh_g"
    local b = "queued_oh_b"
    local a = "queued_oh_a"
    local updateFunc = function()
        warrior.UpdateConfigPanelValues()
        warrior.UpdateVisualsOnSettingsChange()
    end

    config.setup_color_picker(colorTable, r, g, b, a, updateFunc)
end

function warrior.QueuedOffHandTextColorPickerOnClick()
    local colorTable = settings
    local r = "queued_oh_text_r"
    local g = "queued_oh_text_g"
    local b = "queued_oh_text_b"
    local a = "queued_oh_text_a"
    local updateFunc = function()
        warrior.UpdateConfigPanelValues()
        warrior.UpdateVisualsOnSettingsChange()
    end

    config.setup_color_picker(colorTable, r, g, b, a, updateFunc)
end

function warrior.CleaveMainHandColorPickerOnClick()
    local colorTable = settings
    local r = "cleave_mh_r"
    local g = "cleave_mh_g"
    local b = "cleave_mh_b"
    local a = "cleave_mh_a"
    local updateFunc = function()
        warrior.UpdateConfigPanelValues()
        warrior.UpdateVisualsOnSettingsChange()
    end

    config.setup_color_picker(colorTable, r, g, b, a, updateFunc)
end

function warrior.CleaveMainHandTextColorPickerOnClick()
    local colorTable = settings
    local r = "cleave_mh_text_r"
    local g = "cleave_mh_text_g"
    local b = "cleave_mh_text_b"
    local a = "cleave_mh_text_a"
    local updateFunc = function()
        warrior.UpdateConfigPanelValues()
        warrior.UpdateVisualsOnSettingsChange()
    end

    config.setup_color_picker(colorTable, r, g, b, a, updateFunc)
end

function warrior.CleaveOffHandColorPickerOnClick()
    local colorTable = settings
    local r = "cleave_oh_r"
    local g = "cleave_oh_g"
    local b = "cleave_oh_b"
    local a = "cleave_oh_a"
    local updateFunc = function()
        warrior.UpdateConfigPanelValues()
        warrior.UpdateVisualsOnSettingsChange()
    end

    config.setup_color_picker(colorTable, r, g, b, a, updateFunc)
end

function warrior.CleaveOffHandTextColorPickerOnClick()
    local colorTable = settings
    local r = "cleave_oh_text_r"
    local g = "cleave_oh_text_g"
    local b = "cleave_oh_text_b"
    local a = "cleave_oh_text_a"
    local updateFunc = function()
        warrior.UpdateConfigPanelValues()
        warrior.UpdateVisualsOnSettingsChange()
    end

    config.setup_color_picker(colorTable, r, g, b, a, updateFunc)
end

function warrior.EnableSlamDelayCheckBoxOnClick(self)
    settings.slam_delay_enabled = self:GetChecked()
    warrior.UpdateVisualsOnSettingsChange()
end

function warrior.EnableSlamDelayDuelWieldingCheckBoxOnClick(self)
    settings.slam_delay_one_handing = self:GetChecked()
    warrior.UpdateVisualsOnSettingsChange()
end

function warrior.EnableSlamGcdSparkCheckBoxOnClick(self)
    settings.slam_gcd_spark = self:GetChecked()
    warrior.UpdateVisualsOnSettingsChange()
end

function warrior.SlamDelayColorPickerOnClick()
    local colorTable = settings
    local r = "slam_delay_r"
    local g = "slam_delay_g"
    local b = "slam_delay_b"
    local a = "slam_delay_a"
    local updateFunc = function()
        warrior.UpdateConfigPanelValues()
        warrior.UpdateVisualsOnSettingsChange()
    end

    config.setup_color_picker(colorTable, r, g, b, a, updateFunc)
end

function warrior.SlamDelayOnValChange(self)
    settings.slam_delay = tonumber(self:GetValue())
    warrior.UpdateVisualsOnSettingsChange()
end

function warrior.CreateConfigPanel(parent_panel)
    warrior.config_frame = CreateFrame("Frame", addon_name .. "WarriorConfigPanel", parent_panel)
    local panel = warrior.config_frame

    -- Title Text
    panel.title_text = config.TextFactory(panel, L"Warrior Queuing Settings", 20)
    panel.title_text:SetPoint("TOPLEFT", 10, -10)
    panel.title_text:SetTextColor(1, 0.82, 0, 1)

    -- Enabled Checkbox
    panel.enabled_checkbox = config.CheckBoxFactory(
        "WarriorEnabledCheckBox",
        panel,
        L"Enable",
        L"Enables queued bar coloring.",
        warrior.EnabledCheckBoxOnClick)
    panel.enabled_checkbox:SetPoint("TOPLEFT", 10, -40)

    -- Color Main-Hand Checkbox
    panel.color_mh_checkbox = config.CheckBoxFactory(
        "WarriorShowMainHandCheckBox",
        panel,
        L"Color Main-Hand Bar",
        L"Enables coloring of the main-hand swing bar.",
        warrior.ColorMainHandCheckBoxOnClick)
    panel.color_mh_checkbox:SetPoint("TOPLEFT", 10, -60)

    -- Color Off-Hand Checkbox
    panel.color_oh_checkbox = config.CheckBoxFactory(
        "WarriorShowOffHandCheckBox",
        panel,
        L"Color Off-Hand Bar",
        L"Enables coloring of the off-hand swing bar.",
        warrior.ColorOffHandCheckBoxOnClick)
    panel.color_oh_checkbox:SetPoint("TOPLEFT", 10, -80)

    -- Cleave coloring checkbox
    panel.cleave_checkbox = config.CheckBoxFactory(
        "WarriorCleaveCheckBox",
        panel,
        L"Cleave Coloring",
        L"Enables unique coloring of heroic strikes and cleaves.",
        warrior.CleaveCheckBoxOnClick)
    panel.cleave_checkbox:SetPoint("TOPLEFT", 10, -140)

    -- Queued main-hand color picker
    panel.queued_mh_color_picker = config.color_picker_factory(
        "WarriorQueuedMainHandColorPicker",
        panel,
        settings.queued_mh_r, settings.queued_mh_g, settings.queued_mh_b, settings.queued_mh_a,
        L"Queued Main-Hand Bar Color",
        warrior.QueuedMainHandColorPickerOnClick)
    panel.queued_mh_color_picker:SetPoint("TOPLEFT", 205, -50)

    -- Queued main-hand color text picker
    panel.queued_mh_text_color_picker = config.color_picker_factory(
        "WarriorQueuedMainHandTextColorPicker",
        panel,
        settings.queued_mh_text_r, settings.queued_mh_text_g, settings.queued_mh_text_b, settings.queued_mh_text_a,
        L"Queued Main-Hand Bar Text Color",
        warrior.QueuedMainHandTextColorPickerOnClick)
    panel.queued_mh_text_color_picker:SetPoint("TOPLEFT", 205, -70)

    -- Queued off-hand color picker
    panel.queued_oh_color_picker = config.color_picker_factory(
        "WarriorQueuedOffHandColorPicker",
        panel,
        settings.queued_oh_r, settings.queued_oh_g, settings.queued_oh_b, settings.queued_oh_a,
        L"Queued Off-Hand Bar Color",
        warrior.QueuedOffHandColorPickerOnClick)
    panel.queued_oh_color_picker:SetPoint("TOPLEFT", 205, -100)

    -- Queued off-hand color text picker
    panel.queued_oh_text_color_picker = config.color_picker_factory(
        "WarriorQueuedOffHandTextColorPicker",
        panel,
        settings.queued_oh_text_r, settings.queued_oh_text_g, settings.queued_oh_text_b, settings.queued_oh_text_a,
        L"Queued Off-Hand Bar Text Color",
        warrior.QueuedOffHandTextColorPickerOnClick)
    panel.queued_oh_text_color_picker:SetPoint("TOPLEFT", 205, -120)

    -- Cleave main-hand color picker
    panel.cleave_mh_color_picker = config.color_picker_factory(
        "WarriorCleaveMainHandColorPicker",
        panel,
        settings.cleave_mh_r, settings.cleave_mh_g, settings.cleave_mh_b, settings.cleave_mh_a,
        L"Cleave Main-Hand Bar Color",
        warrior.CleaveMainHandColorPickerOnClick)
    panel.cleave_mh_color_picker:SetPoint("TOPLEFT", 205, -160)

    -- Cleave main-hand color text picker
    panel.cleave_mh_text_color_picker = config.color_picker_factory(
        "WarriorCleaveMainHandTextColorPicker",
        panel,
        settings.cleave_mh_text_r, settings.cleave_mh_text_g, settings.cleave_mh_text_b, settings.cleave_mh_text_a,
        L"Cleave Main-Hand Bar Text Color",
        warrior.CleaveMainHandTextColorPickerOnClick)
    panel.cleave_mh_text_color_picker:SetPoint("TOPLEFT", 205, -180)

    -- Cleave off-hand color picker
    panel.cleave_oh_color_picker = config.color_picker_factory(
        "WarriorCleaveOffHandColorPicker",
        panel,
        settings.cleave_oh_r, settings.cleave_oh_g, settings.cleave_oh_b, settings.cleave_oh_a,
        L"Cleave Off-Hand Bar Color",
        warrior.CleaveOffHandColorPickerOnClick)
    panel.cleave_oh_color_picker:SetPoint("TOPLEFT", 205, -210)

    -- Cleave off-hand color text picker
    panel.cleave_oh_text_color_picker = config.color_picker_factory(
        "WarriorCleaveOffHandTextColorPicker",
        panel,
        settings.cleave_oh_text_r, settings.cleave_oh_text_g, settings.cleave_oh_text_b, settings.cleave_oh_text_a,
        L"Cleave Off-Hand Bar Text Color",
        warrior.CleaveOffHandTextColorPickerOnClick)
    panel.cleave_oh_text_color_picker:SetPoint("TOPLEFT", 205, -230)

    -- Slam Title Text
    panel.title_text = config.TextFactory(panel, L"Warrior Slam Settings", 20)
    panel.title_text:SetPoint("TOPLEFT", 10, -260)
    panel.title_text:SetTextColor(1, 0.82, 0, 1)

    -- Enable Slam Delay Checkbox
    panel.enable_slam_delay = config.CheckBoxFactory(
        "WarriorEnableSlamDelayCheckBox",
        panel,
        L"Enable Slam Delay",
        L"Enables an indicator at the end of the bar for pre-casting Slam.",
        warrior.EnableSlamDelayCheckBoxOnClick)
    panel.enable_slam_delay:SetPoint("TOPLEFT", 10, -260)

    -- Enable Slam Delay Dual Wielding Checkbox
    panel.enable_slam_delay_one_handing = config.CheckBoxFactory(
        "WarriorEnableSlamDelayDualWieldingCheckBox",
        panel,
        L"Show Slam Delay While One-Handing",
        nil,
        warrior.EnableSlamDelayDuelWieldingCheckBoxOnClick)
    panel.enable_slam_delay_one_handing:SetPoint("TOPLEFT", 10, -280)

    -- Enable Slam Delay Checkbox
    panel.enable_slam_gcd_spark = config.CheckBoxFactory(
        "WarriorEnableSlamGcdSparkCheckBox",
        panel,
        L"Enable Slam GCD Spark",
        L"Displays a spark 1.5s before the Slam Delay Bar.",
        warrior.EnableSlamGcdSparkCheckBoxOnClick)
    panel.enable_slam_gcd_spark:SetPoint("TOPLEFT", 10, -300)

    -- Slam delay color picker
    panel.slam_delay_color_picker = config.color_picker_factory(
        "WarriorSlamDelayColorPicker",
        panel,
        settings.slam_delay_r, settings.slam_delay_g, settings.slam_delay_b, settings.slam_delay_a,
        L"Slam Delay Bar Color",
        warrior.SlamDelayColorPickerOnClick)
    panel.slam_delay_color_picker:SetPoint("TOPLEFT", 205, -290)

    -- Slam delay Slider
    panel.slam_delay_slider = config.SliderFactory(
        "WarriorSlamDelaySlider",
        panel,
        L"Slam Delay",
        0,
        0.500,
        0.010,
        warrior.SlamDelayOnValChange)
    panel.slam_delay_slider:SetPoint("TOPLEFT", 405, -290)

    panel.slam_required_text = config.TextFactory(panel, L"Slam indicators are not displayed if slam is not learned", 10)
    panel.slam_required_text:SetPoint("TOPLEFT", 20, -360)
    panel.slam_required_text:SetTextColor(1, 1, 1, 1)

    -- Return the final panel
    warrior.UpdateConfigPanelValues()
    return panel
end