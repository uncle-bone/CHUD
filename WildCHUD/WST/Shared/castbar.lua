---@type "WildCHUD Swing Timer"
local addon_name = select(1, ...)
---@class addon_data
local addon_data = select(2, ...)
local L = addon_data.localization.get

--[[==========================================================================================]]--
--[[===================================== INITIALIZATION =====================================]]--
--[[==========================================================================================]]--

local castbar               = {}
addon_data.castbar          = castbar

local GetSpellLines         = addon_data.spells.GetSpellLines
local GetSpellIDs           = addon_data.spells.GetSpellIDs
local SimpleRound           = addon_data.utils.SimpleRound

local SHOT_SPELL_IDS        = GetSpellLines(
    L"Shoot",
    L"Feign Death",
    L"Trueshot Aura",
    L"Multi-Shot",
    L"Aimed Shot"
)

local MULTI_SHOT_IDS        = GetSpellIDs(L"Multi-Shot")
local AIMED_SHOT_IDS        = GetSpellIDs(L"Aimed Shot")
local AUTO_SHOT_IDS         = GetSpellIDs(L"Auto Shot")
local SHOOT_IDS             = GetSpellIDs(L"Shoot")

local PLAYER_CLASS          = addon_data.player.class
local PLAYER_IS_RANGED      = addon_data.player.isRanged

local settings              = {}
castbar.default_settings    = {
    enabled = true,
    width = 300,
    height = 12,
    fontsize = 12,
    point = "CENTER",
    rel_point = "CENTER",
    x_offset = 0,
    y_offset = -300,
    in_combat_alpha = 1.0,
    --ooc_alpha = 0.5,
    show_aimedshot_cast_bar = true,
    show_multishot_cast_bar = true,
    show_border = true,
    show_latency_bars = false,
    show_cast_text = true,
    show_multishot_clip_bar = true,
    cast_r = 0.8, cast_g = 0.64, cast_b = 0.0, cast_a = 1,
    clip_r = 1.0, clip_g = 0.0, clip_b = 0.0, clip_a = 0.7,
    raptor_queuing = true,
    raptor_r = 0.67, raptor_g = 0.83, raptor_b = 0.45, raptor_a = 1.0,
    raptor_text_r = 1.0, raptor_text_g = 1.0, raptor_text_b = 1.0, raptor_text_a = 1.0,
}
--- Initializing variables for calculations and function calls

castbar.casting = false
castbar.casting_shot = false
castbar.cast_timer = 0.1
castbar.cast_time = 0.1
castbar.last_failed_time = GetTime()
castbar.cast_start_time = GetTime()
castbar.pushbackValue = 1
castbar.spellID = nil

function castbar.LoadSettings()
    settings = addon_data.settings.castbar
    -- only load castbar if hunter class, since it's only used for multi and aimed shot
    if settings.enabled == nil then
        settings.enabled = PLAYER_CLASS == "HUNTER"
    end
    -- One-time tooltip creation
    if not castbar.scan_tip then
        castbar.scan_tip = CreateFrame("GameTooltip", "WildCHUDSwingScanTip", nil, "GameTooltipTemplate")
        castbar.scan_tip:SetOwner(WorldFrame, "ANCHOR_NONE")
    end
end

function castbar.RestoreDefaults()
    for setting, value in pairs(castbar.default_settings) do
        settings[setting] = value
    end
    settings.enabled = PLAYER_IS_RANGED
    castbar.UpdateVisualsOnSettingsChange()
    castbar.UpdateConfigPanelValues()
end

--[[============================================================================================]]--
--[[====================================== LOGIC RELATED =======================================]]--
--[[============================================================================================]]--

--- Buffs and debuffs change casting speeds, which is multiplied by the cast time
--- -----------------------------------------------------------------------------
--- Anything that changes cast times should go here. Need to add other forms of debuffs
--- berserk haste is a simple calculation to derive the percent of berserking haste provided to the player from their health percent

function castbar.UpdateCastTimer(elapsed)
    if not castbar.spellID then return end

    local maxCastTime = SHOT_SPELL_IDS[castbar.spellID].castTime * addon_data.player.rangedSpeedScale

    castbar.cast_timer = castbar.cast_timer + elapsed
    if castbar.cast_timer > maxCastTime + 0.1 then
        castbar.OnUnitSpellCastFailed("player", 1)
    end
end

function castbar.OnUpdate(elapsed)
    if PLAYER_CLASS == "HUNTER" then
        castbar.UpdateCastTimer(elapsed)
        castbar.UpdateVisualsOnUpdate()
    end
end

function castbar.CastPushback()
    if castbar.casting_shot then
        castbar.pushbackValue = castbar.pushbackValue or 1
        castbar.cast_timer = max(castbar.cast_timer - castbar.pushbackValue, 0)
        castbar.pushbackValue = max(castbar.pushbackValue - 0.2, 0.2)
    end
end

-- Selection of starting a timer for casting multi and handling of stopping auto timer from starting
function castbar.StartCastingSpell(spellID)
    if (GetTime() - castbar.last_failed_time) > 0 then
        if not castbar.casting and UnitCanAttack("player", "target") then
            local spellInfo = C_Spell.GetSpellInfo(spellID)
            local name = spellInfo.name
            local castTime = spellInfo.castTime
            if castTime > 0 and
                not AUTO_SHOT_IDS[spellID] and
                not SHOOT_IDS[spellID] then
                castbar.casting = true
            end

            local spell_aimed_enabled = AIMED_SHOT_IDS[spellID] and settings.show_aimedshot_cast_bar
            local spell_multi_enabled = MULTI_SHOT_IDS[spellID] and settings.show_multishot_cast_bar
            if (not castbar.casting_shot) and (spell_aimed_enabled or spell_multi_enabled) then
                castbar.cast_start_time = GetTime()
                castbar.casting_shot = true
                castbar.spellID = spellID
                castbar.pushbackValue = 1

                castTime = SHOT_SPELL_IDS[spellID].castTime * addon_data.player.rangedSpeedScale
                castbar.cast_time = castTime
                castbar.cast_timer = 0
                castbar.frame.spell_bar:SetStatusBarColor(0.7, 0.4, 0, 1)
                castbar.frame.spell_bar:SetMinMaxValues(0, castTime)
                castbar.frame:SetAlpha(1)

                if settings.show_latency_bars then
                    local _, _, _, latency = GetNetStats()
                    castbar.cast_time = castbar.cast_time + (latency / 1000)
                end
                if settings.show_cast_text then
                    castbar.frame.spell_text_center:SetText(name)
                end
            end
        end
    end
end

--- upon spell cast succeeded, check if is auto shot and reset timer, adjust ranged speed based on haste. 
--- If not auto shot, set bar to green *commented out
function castbar.OnUnitSpellCastSucceeded(unit, spellID)
    if unit == "player" then
        castbar.casting = false

        if SHOT_SPELL_IDS[spellID] then
            castbar.casting_shot = false
            -- only show green bar overlay if setting is enabled
            local spell_aimed_enabled = AIMED_SHOT_IDS[spellID] and settings.show_aimedshot_cast_bar
            local spell_multi_enabled = MULTI_SHOT_IDS[spellID] and settings.show_multishot_cast_bar
            if (spell_aimed_enabled or spell_multi_enabled) then
                castbar.frame.spell_bar:SetValue(0)
                castbar.frame.spell_spark:Hide()
                castbar.frame.spell_bar_text:SetText("")
            end
        end
    end
end

function castbar.OnUnitSpellCastFailed(unit, spellID)
    local frame = castbar.frame
    -- only care about if multi fails to cast, so ignore others
    if unit == "player" and (MULTI_SHOT_IDS[spellID] or AIMED_SHOT_IDS[spellID]) then

        castbar.last_failed_time = GetTime()
        castbar.casting = false
        castbar.pushbackValue = 1

        local spell_aimed_enabled = AIMED_SHOT_IDS[spellID] and settings.show_aimedshot_cast_bar
        local spell_multi_enabled = MULTI_SHOT_IDS[spellID] and settings.show_multishot_cast_bar
        if spell_aimed_enabled or spell_multi_enabled then
            castbar.casting_shot = false
            castbar.frame.spell_bar:SetStatusBarColor(0.7, 0, 0, 1)
            if settings.show_cast_text then
                frame.spell_text_center:SetText(L"Failed")
            end
            frame.spell_bar:SetValue(100)
        end
    end
end

function castbar.OnUnitSpellCastFailedQuiet(unit, spellID)
    castbar.OnUnitSpellCastFailed(unit, spellID)
end

function castbar.OnUnitSpellCastInterrupted(unit, spellID)
    local frame = castbar.frame
    if unit == "player" and (MULTI_SHOT_IDS[spellID] or AIMED_SHOT_IDS[spellID]) then
        castbar.casting = false
        castbar.pushbackValue = 1

        local spell_aimed_enabled = AIMED_SHOT_IDS[spellID] and settings.show_aimedshot_cast_bar
        local spell_multi_enabled = MULTI_SHOT_IDS[spellID] and settings.show_multishot_cast_bar
        if spell_aimed_enabled or spell_multi_enabled then
            castbar.casting_shot = false
            frame.spell_bar:SetStatusBarColor(0.7, 0, 0, 1)
            if settings.show_cast_text then
                frame.spell_text_center:SetText(L"Interrupted")
            end
            frame.spell_bar:SetValue(100)
        end
    end
end

--- Updating and initializing visuals
--- ---------------------------------
function castbar.UpdateVisualsOnUpdate()
    local frame = castbar.frame

    if addon_data.player.inCombat or castbar.casting_shot then
        if castbar.casting_shot then
            frame.spell_bar:SetStatusBarColor(settings.cast_r, settings.cast_g, settings.cast_b, settings.cast_a)
            frame.spell_bar:SetValue(castbar.cast_timer)
            frame.spell_bar_text:SetText(max(SimpleRound(castbar.cast_time - castbar.cast_timer, 0.1), 0))
            frame.spell_spark:SetPoint("TOPLEFT", settings.width * castbar.cast_timer / castbar.cast_time - 8, 0)
            frame.spell_spark:SetShown(addon_data.settings.appearance.sparks and castbar.cast_timer < castbar.cast_time)
        else
             local new_alpha = 0

            if new_alpha <= 0 then
                new_alpha = 0
                frame:SetSize(settings.width, settings.height)
                frame.spell_text_center:SetText("")
                frame.spell_bar_text:SetText("")
            end
            frame:SetAlpha(new_alpha)
            frame.spell_spark:Hide()
        end
        if settings.show_latency_bars then
            if castbar.casting_shot then
                frame.cast_latency:Show()
                local _, _, _, latency = GetNetStats()
                local lag_width = settings.width * ((latency / 1000) / castbar.cast_time)
                frame.cast_latency:SetWidth(lag_width)
            else
                frame.cast_latency:Hide()
            end
        end
    else
        frame.spell_bar:SetStatusBarColor(0.2, 0.2, 0.2, 1)
        frame:SetSize(settings.width, settings.height)
        if not (settings.is_locked) then
            frame.spell_text_center:SetText(L"Spell Bar Unlocked")
            frame:SetAlpha(1)
        else
            frame:SetAlpha(0)
        end
    end
end

local function UpdateColorPalettes()
    if not settings.raptor_queuing then
        addon_data.queuing.UnregisterSpell(L"Raptor Strike")
    else
        local raptorPalette = {
            MainHand = {
                bar = {
                    r = settings.raptor_r,
                    g = settings.raptor_g,
                    b = settings.raptor_b,
                    a = settings.raptor_a,
                },
                text = {
                    r = settings.raptor_text_r,
                    g = settings.raptor_text_g,
                    b = settings.raptor_text_b,
                    a = settings.raptor_text_a,
                }
            },
        }
        addon_data.queuing.RegisterSpell(L"Raptor Strike", raptorPalette)
    end
end

function castbar.UpdateVisualsOnSettingsChange()
    if addon_data.player.class ~= "HUNTER" then return end

    local frame = castbar.frame
    if (settings.show_multishot_cast_bar or settings.show_aimedshot_cast_bar) and (PLAYER_CLASS == "HUNTER") then
        frame:Show()
        frame:ClearAllPoints()
        frame:SetPoint(settings.point, UIParent, settings.rel_point, settings.x_offset, settings.y_offset)

        addon_data.appearance.SetupFrame(frame, settings.show_border)
        addon_data.appearance.SetupBar(frame.spell_bar, settings.show_border)

        frame.spell_bar:SetPoint("TOPLEFT", 0, 0)
        frame.spell_bar:SetHeight(settings.height)

        frame.spell_bar_text:SetPoint("TOPRIGHT", -5, -(settings.height / 2) + (settings.fontsize / 2))
        frame.spell_bar_text:SetTextColor(1.0, 1.0, 1.0, 1.0)
        frame.spell_bar_text:SetFont(addon_data.utils.GetFont(), settings.fontsize)

        frame.spell_spark:SetSize(16, settings.height)
        frame.spell_text_center:SetPoint("TOP", 2, -(settings.height / 2) + (settings.fontsize / 2))
        frame.spell_text_center:SetFont(addon_data.utils.GetFont(), settings.fontsize)

        frame.cast_latency:SetHeight(settings.height)
        frame.cast_latency:SetPoint("TOPLEFT", 0, 0)
        frame.cast_latency:SetColorTexture(1, 0, 0, 0.75)

        frame.cast_latency:SetShown(settings.show_latency_bars)
        frame.spell_text_center:SetShown(settings.show_cast_text)
        frame.spell_bar_text:SetShown(settings.show_cast_text)
    else
        frame:Hide()
    end

    UpdateColorPalettes()
end

function castbar.OnFrameDragStart()
    if not settings.is_locked then
        castbar.frame:StartMoving()
    end
end

function castbar.OnFrameDragStop()
    local frame = castbar.frame
    frame:StopMovingOrSizing()
    local point, _, rel_point, x_offset, y_offset = frame:GetPoint()
    if x_offset < 20 and x_offset > -20 then
        x_offset = 0
    end
    settings.point = point
    settings.rel_point = rel_point
    settings.x_offset = SimpleRound(x_offset, 1)
    settings.y_offset = SimpleRound(y_offset, 1)
    castbar.UpdateVisualsOnSettingsChange()
    castbar.UpdateConfigPanelValues()
end

function castbar.InitializeVisuals()
    -- Create the frame
    castbar.frame = CreateFrame("Frame", addon_name .. "HunterCastbarFrame", UIParent)
    local frame = castbar.frame

    frame:SetMovable(true)
    frame:EnableMouse(not settings.is_locked)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", castbar.OnFrameDragStart)
    frame:SetScript("OnDragStop", castbar.OnFrameDragStop)

    -- Create the range spell shot bar
    frame.spell_bar = CreateFrame("StatusBar", nil, frame)
    frame.spell_bar:SetAllPoints()

    frame.spell_bar.textFrame = CreateFrame("Frame", nil, frame.spell_bar)
    frame.spell_bar.textFrame:SetAllPoints()

    -- Create the spell bar text
    frame.spell_bar_text = frame.spell_bar.textFrame:CreateFontString(nil,"OVERLAY")
    frame.spell_bar_text:SetFont(addon_data.utils.GetFont(), settings.fontsize)
    frame.spell_bar_text:SetJustifyV("MIDDLE")
    frame.spell_bar_text:SetJustifyH("CENTER")

    -- Create the spell spark
    frame.spell_spark = frame:CreateTexture(nil,"OVERLAY")
    frame.spell_spark:SetTexture('Interface/AddOns/WildCHUD/WST/images/Spark')

    -- Create the range spell shot bar center text
    frame.spell_text_center = frame.spell_bar.textFrame:CreateFontString(nil,"OVERLAY")
    frame.spell_text_center:SetFont(addon_data.utils.GetFont(), settings.fontsize)
    frame.spell_text_center:SetTextColor(1, 1, 1, 1)
    frame.spell_text_center:SetJustifyV("MIDDLE")
    frame.spell_text_center:SetJustifyH("LEFT")

    -- Create the latency bar
    frame.cast_latency = frame:CreateTexture(nil,"OVERLAY")

    -- Show it off
    castbar.UpdateVisualsOnSettingsChange()
    castbar.UpdateVisualsOnUpdate()
    frame:Show()
end

--[[====================================================================================]]--
--[[================================== CONFIG WINDOW ===================================]]--
--[[====================================================================================]]--

local config = addon_data.config

function castbar.UpdateConfigPanelValues()
    local panel = castbar.config_frame
    panel.show_aimedshot_cast_bar_checkbox:SetChecked(settings.show_aimedshot_cast_bar)
    panel.show_multishot_cast_bar_checkbox:SetChecked(settings.show_multishot_cast_bar)
    panel.show_border_checkbox:SetChecked(settings.show_border)
    panel.show_latency_bar_checkbox:SetChecked(settings.show_latency_bars)
    panel.show_casttext_checkbox:SetChecked(settings.show_cast_text)
    panel.show_multishot_clip_bar_checkbox:SetChecked(settings.show_multishot_clip_bar)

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

    panel.multi_clip_color_picker.foreground:SetColorTexture(
        settings.clip_r, settings.clip_g, settings.clip_b, settings.clip_a)
    panel.castbar_color_picker.foreground:SetColorTexture(
        settings.cast_r, settings.cast_g, settings.cast_b, settings.cast_a)

    panel.in_combat_alpha_slider:SetValue(settings.in_combat_alpha)
    panel.in_combat_alpha_slider.editbox:SetCursorPosition(0)

    panel.raptor_checkbox:SetChecked(settings.raptor_queuing)

    panel.raptor_color_picker.foreground:SetColorTexture(
        settings.raptor_r, settings.raptor_g, settings.raptor_b, settings.raptor_a)
    panel.raptor_text_color_picker.foreground:SetColorTexture(
        settings.raptor_text_r, settings.raptor_text_g, settings.raptor_text_b, settings.raptor_text_a)

    if addon_data.utils.IsForeverWow() then
        panel.show_multishot_clip_bar_checkbox:Hide()
        panel.multi_clip_color_picker:Hide()
    end
end

function castbar.ShowMultiShotClipBarCheckBoxOnClick(self)
    settings.show_multishot_clip_bar = self:GetChecked()
    addon_data.hunter.UpdateVisualsOnSettingsChange()
end

function castbar.CastBarColorPickerOnClick()
    local colorTable = settings
    local r = "cast_r"
    local g = "cast_g"
    local b = "cast_b"
    local a = "cast_a"
    local updateFunc = function()
        castbar.UpdateConfigPanelValues()
        castbar.UpdateVisualsOnSettingsChange()
    end

    config.setup_color_picker(colorTable, r, g, b, a, updateFunc)
end

function castbar.MultiClipColorPickerOnClick()
    local colorTable = settings
    local r = "clip_r"
    local g = "clip_g"
    local b = "clip_b"
    local a = "clip_a"
    local updateFunc = function()
        castbar.UpdateConfigPanelValues()
        castbar.UpdateVisualsOnSettingsChange()
    end

    config.setup_color_picker(colorTable, r, g, b, a, updateFunc)
end

function castbar.ShowAimedShotCastBarCheckBoxOnClick(self)
    settings.show_aimedshot_cast_bar = self:GetChecked()
    castbar.UpdateVisualsOnSettingsChange()
end

function castbar.ShowMultiShotCastBarCheckBoxOnClick(self)
    settings.show_multishot_cast_bar = self:GetChecked()
    castbar.UpdateVisualsOnSettingsChange()
end

function castbar.ShowBorderCheckBoxOnClick(self)
    settings.show_border = self:GetChecked()
    castbar.UpdateVisualsOnSettingsChange()
end

function castbar.ShowLatencyBarsCheckBoxOnClick(self)
    settings.show_latency_bars = self:GetChecked()
    castbar.UpdateVisualsOnSettingsChange()
end

function castbar.ShowCastTextCheckBoxOnClick(self)
    settings.show_cast_text = self:GetChecked()
    castbar.UpdateVisualsOnSettingsChange()
end

function castbar.WidthEditBoxOnEnter(self)
    settings.width = tonumber(self:GetText())
    castbar.UpdateVisualsOnSettingsChange()
end

function castbar.HeightEditBoxOnEnter(self)
    settings.height = tonumber(self:GetText())
    castbar.UpdateVisualsOnSettingsChange()
end

function castbar.FontSizeEditBoxOnEnter(self)
    settings.fontsize = tonumber(self:GetText())
    castbar.UpdateVisualsOnSettingsChange()
end

function castbar.XOffsetEditBoxOnEnter(self)
    settings.x_offset = tonumber(self:GetText())
    castbar.UpdateVisualsOnSettingsChange()
end

function castbar.YOffsetEditBoxOnEnter(self)
    settings.y_offset = tonumber(self:GetText())
    castbar.UpdateVisualsOnSettingsChange()
end

function castbar.CombatAlphaOnValChange(self)
    settings.in_combat_alpha = tonumber(self:GetValue())
    castbar.UpdateVisualsOnSettingsChange()
end

function castbar.EnabledCheckBoxOnClick(self)
    settings.raptor_queuing = self:GetChecked()
    castbar.UpdateVisualsOnSettingsChange()
end

function castbar.RaptorColorPickerOnClick()
    local colorTable = settings
    local r = "raptor_r"
    local g = "raptor_g"
    local b = "raptor_b"
    local a = "raptor_a"
    local updateFunc = function()
        castbar.UpdateConfigPanelValues()
        castbar.UpdateVisualsOnSettingsChange()
    end

    config.setup_color_picker(colorTable, r, g, b, a, updateFunc)
end

function castbar.RaptorTextColorPickerOnClick()
    local colorTable = settings
    local r = "raptor_text_r"
    local g = "raptor_text_g"
    local b = "raptor_text_b"
    local a = "raptor_text_a"
    local updateFunc = function()
        castbar.UpdateConfigPanelValues()
        castbar.UpdateVisualsOnSettingsChange()
    end

    config.setup_color_picker(colorTable, r, g, b, a, updateFunc)
end

--- Initializes the main setting panel including layout, alignment, and design
function castbar.CreateConfigPanel(parent_panel)
    castbar.config_frame = CreateFrame("Frame", addon_name .. "CastbarConfigPanel", parent_panel)
    local panel = castbar.config_frame

    -- Title Text
    panel.title_text = config.TextFactory(panel, L"Hunter Settings", 20)
    panel.title_text:SetPoint("TOPLEFT", 10, -10)
    panel.title_text:SetTextColor(1, 0.82, 0, 1)

    -- Castbar Spells Text
    panel.title_text = config.TextFactory(panel, L"Castbar Spells", 13)
    panel.title_text:SetPoint("TOPLEFT", 10, -50)

    -- Show Aimed Shot Cast Bar Checkbox
    panel.show_aimedshot_cast_bar_checkbox = config.CheckBoxFactory(
        "HunterShowAimedShotCastBarCheckBox",
        panel,
        L"Aimed Shot",
        L"Allows the cast bar to show Aimed Shot casts.",
        castbar.ShowAimedShotCastBarCheckBoxOnClick)
    panel.show_aimedshot_cast_bar_checkbox:SetPoint("TOPLEFT", 20, -60)
    -- Show Multi Shot Cast Bar Checkbox
    panel.show_multishot_cast_bar_checkbox = config.CheckBoxFactory(
        "HunterShowMultiShotCastBarCheckBox",
        panel,
        L"Multi-Shot",
        L"Allows the cast bar to show Multi-Shot casts.",
        castbar.ShowMultiShotCastBarCheckBoxOnClick)
    panel.show_multishot_cast_bar_checkbox:SetPoint("TOPLEFT", 20, -80)
    -- Show Border Checkbox
    panel.show_border_checkbox = config.CheckBoxFactory(
        "CastbarShowBorderCheckBox",
        panel,
        L"Show Cast Border",
        L"Enables the cast bar's border.",
        castbar.ShowBorderCheckBoxOnClick)
    panel.show_border_checkbox:SetPoint("TOPLEFT", 10, -100)
    -- Show Latency Bar Checkbox
    panel.show_latency_bar_checkbox = config.CheckBoxFactory(
        "HunterShowLatencyBarCheckBox",
        panel,
        L"Show Latency Bar",
        L"Shows a bar that represents latency on cast bar.",
        castbar.ShowLatencyBarsCheckBoxOnClick)
    panel.show_latency_bar_checkbox:SetPoint("TOPLEFT", 10, -120)
    -- Show Text Checkbox
    panel.show_casttext_checkbox = config.CheckBoxFactory(
        "CastBarShowCastTextCheckBox",
        panel,
        L"Show Cast Text",
        L"Enables the cast bar text.",
        castbar.ShowCastTextCheckBoxOnClick)
    panel.show_casttext_checkbox:SetPoint("TOPLEFT", 10, -140)
    -- Show Multi-Shot Clip Bar Checkbox
    panel.show_multishot_clip_bar_checkbox = config.CheckBoxFactory(
        "HunterShowMultiShotClipBarCheckBox",
        panel,
        L"Multi-Shot Clip Bar",
        L"Shows a bar that represents when a Multi-Shot would clip an Auto Shot.",
        castbar.ShowMultiShotClipBarCheckBoxOnClick)
    panel.show_multishot_clip_bar_checkbox:SetPoint("TOPLEFT", 10, -160)

    -- Font Size EditBox
    panel.fontsize_editbox = config.EditBoxFactory(
        "FontSizeEditBox",
        panel,
        "Font Size",
        75,
        25,
        castbar.FontSizeEditBoxOnEnter)
    panel.fontsize_editbox:SetPoint("TOPLEFT", 160, -60)
    -- Width EditBox
    panel.width_editbox = config.EditBoxFactory(
        "CastBarWidthEditBox",
        panel,
        L"Bar Width",
        75,
        25,
        castbar.WidthEditBoxOnEnter)
    panel.width_editbox:SetPoint("TOPLEFT", 240, -60)
    -- Height EditBox
    panel.height_editbox = config.EditBoxFactory(
        "CastBarHeightEditBox",
        panel,
        L"Bar Height",
        75,
        25,
        castbar.HeightEditBoxOnEnter)
    panel.height_editbox:SetPoint("TOPLEFT", 320, -60)
    -- X Offset EditBox
    panel.x_offset_editbox = config.EditBoxFactory(
        "CastBarXOffsetEditBox",
        panel,
        L"X Offset",
        75,
        25,
        castbar.XOffsetEditBoxOnEnter)
    panel.x_offset_editbox:SetPoint("TOPLEFT", 200, -110)
    -- Y Offset EditBox
    panel.y_offset_editbox = config.EditBoxFactory(
        "CastBarYOffsetEditBox",
        panel,
        L"Y Offset",
        75,
        25,
        castbar.YOffsetEditBoxOnEnter)
    panel.y_offset_editbox:SetPoint("TOPLEFT", 280, -110)

    -- Castbar color picker
    panel.castbar_color_picker = config.color_picker_factory(
        "HunterCastbarColorPicker",
        panel,
        settings.cast_r, settings.cast_g, settings.cast_b, settings.cast_a,
        L"Castbar Color",
        castbar.CastBarColorPickerOnClick)
    panel.castbar_color_picker:SetPoint("TOPLEFT", 205, -150)
    -- Multi-shot clip color picker
    panel.multi_clip_color_picker = config.color_picker_factory(
        "HunterMultiClipColorPicker",
        panel,
        settings.clip_r, settings.clip_g, settings.clip_b, settings.clip_a,
        L"Multi-Shot Clip Color",
        castbar.MultiClipColorPickerOnClick)
    panel.multi_clip_color_picker:SetPoint("TOPLEFT", 205, -170)

    -- In Combat Alpha Slider
    panel.in_combat_alpha_slider = config.SliderFactory(
        "CastBarInCombatAlphaSlider",
        panel,
        L"In Combat Alpha",
        0,
        1,
        0.05,
        castbar.CombatAlphaOnValChange)
    panel.in_combat_alpha_slider:SetPoint("TOPLEFT", 420, -60)

    -- Raptor Strike Text
    panel.title_text = config.TextFactory(panel, L"Raptor Strike Queuing", 20)
    panel.title_text:SetPoint("TOPLEFT", 10, -220)
    panel.title_text:SetTextColor(1, 0.82, 0, 1)

    -- Enabled Checkbox
    panel.raptor_checkbox = config.CheckBoxFactory(
        "HunterRaptorStrikeCheckBox",
        panel,
        L"Raptor Strike coloring",
        L"Enables Raptor Strike bar coloring.",
        castbar.RaptorCheckBoxOnClick)
    panel.raptor_checkbox:SetPoint("TOPLEFT", 10, -230)

    -- Queued main-hand color picker
    panel.raptor_color_picker = config.color_picker_factory(
        "HunterRaptorStrikeColorPicker",
        panel,
        settings.raptor_r, settings.raptor_g, settings.raptor_b, settings.raptor_a,
        L"Raptor Strike Bar Color",
        castbar.RaptorColorPickerOnClick)
    panel.raptor_color_picker:SetPoint("TOPLEFT", 205, -260)

    -- Queued main-hand color text picker
    panel.raptor_text_color_picker = config.color_picker_factory(
        "HunterRaptorStrikeTextColorPicker",
        panel,
        settings.raptor_text_r, settings.raptor_text_g, settings.raptor_text_b, settings.raptor_text_a,
        L"Raptor Strike Bar Text Color",
        castbar.RaptorTextColorPickerOnClick)
    panel.raptor_text_color_picker:SetPoint("TOPLEFT", 205, -280)

    -- Return the final panel
    castbar.UpdateConfigPanelValues()
    return panel
end