---@type "WildCHUD Swing Timer"
local addon_name = select(1, ...)
---@class addon_data
local addon_data = select(2, ...)
local L = addon_data.localization.get

--[[==========================================================================================]]--
--[[===================================== INITIALIZATION =====================================]]--
--[[==========================================================================================]]--

local config                = {}
addon_data.config           = config

function config.OnDefault()
    addon_data.core.RestoreAllDefaults()
    config.UpdateConfigValues()
end

function config.InitializeVisuals()
    -- WildCHUD 0.2.22: WildCHUD Swing Timer's settings now live inside WildCHUD.
    -- The old Blizzard Settings category is not registered. Instead these pages open in
    -- WildCHUD's own Swing Timer options window from the /chud menu or /chud swingconfig.
    config.config_parent_panel = CreateFrame("Frame", "WildCHUDSwingConfig", UIParent)
    local panel = config.config_parent_panel
    panel:SetSize(1, 1)
    panel:Hide()
    panel.global_panel = config.CreateConfigPanel(panel)
    panel.global_panel:SetPoint("TOPLEFT", 10, -10)
    panel.global_panel:SetSize(1, 1)

    panel.config_player_panel = CreateFrame("Frame", nil, panel)
    panel.config_player_panel:SetSize(1, 1)
    panel.config_player_panel.player_panel = addon_data.player.CreateConfigPanel(panel.config_player_panel)
    panel.config_player_panel.player_panel:SetPoint("TOPLEFT")
    panel.config_player_panel.player_panel:SetSize(1, 1)
    panel.config_player_panel.name = L"Player Settings"

    panel.config_target_panel = CreateFrame("Frame", nil, panel)
    panel.config_target_panel:SetSize(1, 1)
    panel.config_target_panel.target_panel = addon_data.target.CreateConfigPanel(panel.config_target_panel)
    panel.config_target_panel.target_panel:SetPoint("TOPLEFT")
    panel.config_target_panel.target_panel:SetSize(1, 1)
    panel.config_target_panel.name = L"Target Settings"

    panel.config_shoot_panel = CreateFrame("Frame", nil, panel)
    panel.config_shoot_panel:SetSize(1, 1)
    panel.config_shoot_panel.hunter_panel = addon_data.hunter.CreateConfigPanel(panel.config_shoot_panel)
    panel.config_shoot_panel.hunter_panel:SetPoint("TOPLEFT")
    panel.config_shoot_panel.hunter_panel:SetSize(1, 1)
    panel.config_shoot_panel.name = L"Shoot & Wand Settings"

    panel.config_warrior_panel = CreateFrame("Frame", nil, panel)
    panel.config_warrior_panel:SetSize(1, 1)
    panel.config_warrior_panel.warrior_panel = addon_data.warrior.CreateConfigPanel(panel.config_warrior_panel)
    panel.config_warrior_panel.warrior_panel:SetPoint("TOPLEFT")
    panel.config_warrior_panel.warrior_panel:SetSize(1, 1)
    panel.config_warrior_panel.name = L"Warrior Settings"

    panel.config_druid_panel = CreateFrame("Frame", nil, panel)
    panel.config_druid_panel:SetSize(1, 1)
    panel.config_druid_panel.druid_panel = addon_data.druid.CreateConfigPanel(panel.config_druid_panel)
    panel.config_druid_panel.druid_panel:SetPoint("TOPLEFT")
    panel.config_druid_panel.druid_panel:SetSize(1, 1)
    panel.config_druid_panel.name = L"Druid Settings"

    panel.config_paladin_panel = CreateFrame("Frame", nil, panel)
    panel.config_paladin_panel:SetSize(1, 1)
    panel.config_paladin_panel.paladin_panel = addon_data.paladin.CreateConfigPanel(panel.config_paladin_panel)
    panel.config_paladin_panel.paladin_panel:SetPoint("TOPLEFT")
    panel.config_paladin_panel.paladin_panel:SetSize(1, 1)
    panel.config_paladin_panel.name = L"Paladin Settings"

    panel.config_castbar_panel = CreateFrame("Frame", nil, panel)
    panel.config_castbar_panel:SetSize(1, 1)
    panel.config_castbar_panel.castbar_panel = addon_data.castbar.CreateConfigPanel(panel.config_castbar_panel)
    panel.config_castbar_panel.castbar_panel:SetPoint("TOPLEFT")
    panel.config_castbar_panel.castbar_panel:SetSize(1, 1)
    panel.config_castbar_panel.name = L"Hunter Settings"

    panel.config_appearance_panel = CreateFrame("Frame", nil, panel)
    panel.config_appearance_panel:SetSize(1, 1)
    panel.config_appearance_panel.appearance_panel = addon_data.appearance.CreateConfigPanel(panel.config_appearance_panel)
    panel.config_appearance_panel.appearance_panel:SetPoint("TOPLEFT")
    panel.config_appearance_panel.appearance_panel:SetSize(1, 1)
    panel.config_appearance_panel.name = L"Appearance"

    panel.config_profiles_panel = CreateFrame("Frame", nil, panel)
    panel.config_profiles_panel:SetSize(1, 1)
    panel.config_profiles_panel.profiles_panel = addon_data.profiles.CreateConfigPanel(panel.config_profiles_panel)
    panel.config_profiles_panel.profiles_panel:SetPoint("TOPLEFT")
    panel.config_profiles_panel.profiles_panel:SetSize(1, 1)
    panel.config_profiles_panel.name = L"Profiles"

    config.pages = {
        { name = L"Global",        panel = panel.global_panel },
        { name = L"Player",        panel = panel.config_player_panel.player_panel },
        { name = L"Target",        panel = panel.config_target_panel.target_panel },
        { name = L"Shoot & Wand",  panel = panel.config_shoot_panel.hunter_panel },
        { name = L"Warrior",       panel = panel.config_warrior_panel.warrior_panel },
        { name = L"Druid",         panel = panel.config_druid_panel.druid_panel },
        { name = L"Paladin",       panel = panel.config_paladin_panel.paladin_panel },
        { name = L"Castbar",       panel = panel.config_castbar_panel.castbar_panel },
        { name = L"Appearance",    panel = panel.config_appearance_panel.appearance_panel },
        { name = L"Profiles",      panel = panel.config_profiles_panel.profiles_panel },
    }
    config.BuildOptionsWindow()
end

function config.BuildOptionsWindow()
    if config.window then return end
    local w = CreateFrame("Frame", "WildCHUDSwingOptions", UIParent, "BasicFrameTemplateWithInset")
    config.window = w
    w:SetSize(860, 620)
    w:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
    w:SetFrameStrata("DIALOG")
    w:SetMovable(true)
    w:EnableMouse(true)
    w:SetClampedToScreen(true)
    w:RegisterForDrag("LeftButton")
    w:SetScript("OnDragStart", w.StartMoving)
    w:SetScript("OnDragStop", w.StopMovingOrSizing)
    w.title = w:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
    w.title:SetPoint("TOP", w, "TOP", 0, -5)
    w.title:SetText("WildCHUD - Swing Timer")
    if w.TitleText then w.TitleText:SetText("") end
    if UISpecialFrames then table.insert(UISpecialFrames, "WildCHUDSwingOptions") end
    local close = CreateFrame("Button", nil, w, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", w, "TOPRIGHT", 2, 2)

    local scroll = CreateFrame("ScrollFrame", "WildCHUDSwingOptionsScroll", w, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", w, "TOPLEFT", 156, -38)
    scroll:SetPoint("BOTTOMRIGHT", w, "BOTTOMRIGHT", -34, 48)
    local child = CreateFrame("Frame", nil, scroll)
    child:SetSize(660, 1200)
    scroll:SetScrollChild(child)
    w.scroll = scroll
    w.child = child

    local pages = config.pages or {}
    local buttons = {}
    local function selectPage(i)
        local page = pages[i]
        if not page then return end
        for j, p in ipairs(pages) do
            if p.panel then
                if j == i then p.panel:Show() else p.panel:Hide() end
            end
        end
        w.selected = i
        for j, b in ipairs(buttons) do
            if j == i then b:LockHighlight() else b:UnlockHighlight() end
        end
        scroll:SetVerticalScroll(0)
        local core = addon_data.core
        if core and core.UpdateAllConfigPanelValues then core.UpdateAllConfigPanelValues() end
    end
    for i, page in ipairs(pages) do
        if page.panel then
            page.panel:SetParent(child)
            page.panel:ClearAllPoints()
            page.panel:SetPoint("TOPLEFT", child, "TOPLEFT", 6, -4)
            page.panel:SetSize(1, 1)
            page.panel:Hide()
        end
        local b = CreateFrame("Button", nil, w, "UIPanelButtonTemplate")
        b:SetSize(126, 26)
        b:SetPoint("TOPLEFT", w, "TOPLEFT", 18, -44 - (i - 1) * 30)
        b:SetText(page.name)
        b:SetScript("OnClick", function() selectPage(i) end)
        buttons[i] = b
    end
    local defaults = CreateFrame("Button", nil, w, "UIPanelButtonTemplate")
    defaults:SetSize(126, 26)
    defaults:SetPoint("BOTTOMLEFT", w, "BOTTOMLEFT", 18, 20)
    defaults:SetText(L"Defaults")
    defaults:SetScript("OnClick", function()
        config.OnDefault()
        selectPage(w.selected or 1)
    end)
    w.selectPage = selectPage
    w:SetScript("OnShow", function() selectPage(w.selected or 1) end)
    config.OpenOptions = function(pageIndex)
        w:Show()
        local idx = pageIndex
        if type(idx) == "string" then
            local map = { global = 1, player = 2, target = 3, shoot = 4, hunter = 4, warrior = 5, druid = 6, paladin = 7, castbar = 8, appearance = 9, profiles = 10 }
            idx = map[string.lower(idx)] or 1
        end
        selectPage(type(idx) == "number" and idx or 1)
    end
end

function config.TextFactory(parent, text, size)
    local text_obj = parent:CreateFontString(nil, "ARTWORK")
    text_obj:SetFont(addon_data.utils.GetFont(), size)
    text_obj:SetJustifyV("MIDDLE")
    text_obj:SetJustifyH("CENTER")
    text_obj:SetText(text)
    return text_obj
end

function config.CheckBoxFactory(g_name, parent, checkbtn_text, tooltip_text, on_click_func, scale)
    local checkbox = CreateFrame("CheckButton", addon_name .. g_name, parent, "ChatConfigCheckButtonTemplate")
    checkbox.Text:SetPointsOffset(0, 1)
    checkbox.Text:SetText(checkbtn_text)
    checkbox.tooltip = tooltip_text
    checkbox:SetScript("OnClick", function(self)
        on_click_func(self)
    end)
    checkbox:SetScale(scale or 1.1)
    return checkbox
end

function config.EditBoxFactory(g_name, parent, title, w, h, enter_func)
    local edit_box_obj = CreateFrame("EditBox", addon_name .. g_name, parent, "BackdropTemplate")
    edit_box_obj.title_text = config.TextFactory(edit_box_obj, title, 12)
    edit_box_obj.title_text:SetPoint("TOP", 0, 12)
    edit_box_obj:SetBackdrop({
        bgFile = "Interface/Tooltips/UI-Tooltip-Background",
        edgeFile = "Interface/Tooltips/UI-Tooltip-Border",
        tile = true,
        tileSize = 26,
        edgeSize = 16,
        insets = { left = 4, right = 4, top = 4, bottom = 4 }
    })
    edit_box_obj:SetBackdropColor(0, 0, 0, 1)
    edit_box_obj:SetSize(w, h)
    edit_box_obj:SetMultiLine(false)
    edit_box_obj:SetAutoFocus(false)
    edit_box_obj:SetMaxLetters(4)
    edit_box_obj:SetJustifyH("CENTER")
    edit_box_obj:SetJustifyV("MIDDLE")
    edit_box_obj:SetFontObject(GameFontNormal)
    edit_box_obj:SetScript("OnEnterPressed", function(self)
        enter_func(self)
        self:ClearFocus()
    end)
    edit_box_obj:SetScript("OnTextChanged", function(self)
        if self:GetText() ~= "" then
            enter_func(self)
        end
    end)
    edit_box_obj:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
    end)
    return edit_box_obj
end

function config.SliderFactory(g_name, parent, title, min_val, max_val, val_step, func)
    local slider = CreateFrame("Slider", addon_name .. g_name, parent, "MinimalSliderTemplate")
    local editbox = CreateFrame("EditBox", "$parentEditBox", slider, "InputBoxTemplate")
    slider:SetMinMaxValues(min_val, max_val)
    slider:SetValueStep(val_step)
    slider:SetObeyStepOnDrag(true)
    slider:SetWidth(150)

    slider.TopText = config.TextFactory(slider, title, 12)
    slider.TopText:ClearAllPoints()
    slider.TopText:SetPoint("BOTTOM", slider, "TOP", 0, 0)
    slider.TopText:Show()

    slider.LeftText = config.TextFactory(slider, tostring(min_val), 12)
    slider.LeftText:ClearAllPoints()
    slider.LeftText:SetPoint("RIGHT", slider, "LEFT", -2, 0)
    slider.LeftText:Show()

    slider.RightText = config.TextFactory(slider, tostring(max_val), 12)
    slider.RightText:ClearAllPoints()
    slider.RightText:SetPoint("LEFT", slider, "RIGHT", 2, 0)
    slider.RightText:Show()

    editbox:SetSize(45, 30)
    editbox:ClearAllPoints()
    editbox:SetPoint("LEFT", slider, "RIGHT", 30, 1)
    editbox:SetText(tostring(slider:GetValue()))
    editbox:SetAutoFocus(false)
    slider:SetScript("OnValueChanged", function(self)
        editbox:SetText(tostring(addon_data.utils.SimpleRound(self:GetValue(), val_step)))
        func(self)
    end)
    editbox:SetScript("OnTextChanged", function(self)
        local val = self:GetText()
        if tonumber(val) then
            self:GetParent():SetValue(val)
        end
    end)
    editbox:SetScript("OnEnterPressed", function(self)
        local val = self:GetText()
        if tonumber(val) then
            self:GetParent():SetValue(val)
            self:ClearFocus()
        end
    end)
    slider.editbox = editbox
    return slider
end

function config.setup_color_picker(colorTable, r, g, b, a, updateFunc)
    local info = {}
    info.r = colorTable[r]
    info.g = colorTable[g]
    info.b = colorTable[b]
    info.hasOpacity = true
    info.opacity = colorTable[a]
    info.swatchFunc = function()
        colorTable[r], colorTable[g], colorTable[b] = ColorPickerFrame:GetColorRGB()
        updateFunc()
    end
    info.opacityFunc = function()
        colorTable[a] = ColorPickerFrame:GetColorAlpha()
        updateFunc()
    end
    info.cancelFunc = function()
        colorTable[r], colorTable[g], colorTable[b], colorTable[a] = ColorPickerFrame:GetPreviousValues()
        updateFunc()
    end

    ColorPickerFrame:SetupColorPickerAndShow(info)
end

function config.color_picker_factory(g_name, parent, r, g, b, a, text, on_click_func)
    local color_picker = CreateFrame("Button", addon_name .. g_name, parent)
    color_picker:SetSize(15, 15)
    color_picker.normal = color_picker:CreateTexture(nil, "BACKGROUND")
    color_picker.normal:SetColorTexture(1, 1, 1, 1)
    color_picker.normal:SetPoint("TOPLEFT", -1, 1)
    color_picker.normal:SetPoint("BOTTOMRIGHT", 1, -1)
    color_picker.foreground = color_picker:CreateTexture(nil, "ARTWORK")
    color_picker.foreground:SetColorTexture(r, g, b, a)
    color_picker.foreground:SetAllPoints()
    color_picker:SetNormalTexture(color_picker.foreground)
    color_picker:SetScript("OnClick", on_click_func)
    color_picker.text = config.TextFactory(color_picker, text, 12)
    color_picker.text:SetPoint("LEFT", 25, 0)
    return color_picker
end

function config.UpdateConfigValues()
    local panel = config.config_frame

    panel.is_locked_checkbox:SetChecked(addon_data.settings.player.is_locked)
    panel.welcome_checkbox:SetChecked(addon_data.settings.core.welcome_message)
end

function config.IsLockedCheckBoxOnClick(self)
    addon_data.settings.player.is_locked = self:GetChecked()
    addon_data.settings.target.is_locked = self:GetChecked()
    addon_data.settings.hunter.is_locked = self:GetChecked()
    addon_data.settings.castbar.is_locked = self:GetChecked()
    addon_data.player.frame:EnableMouse(not addon_data.settings.target.is_locked)
    addon_data.target.frame:EnableMouse(not addon_data.settings.target.is_locked)
    if addon_data.player.class == "HUNTER" then
        addon_data.hunter.frame:EnableMouse(not addon_data.settings.target.is_locked)
        addon_data.castbar.frame:EnableMouse(not addon_data.settings.target.is_locked)
    end
    addon_data.core.UpdateAllVisualsOnSettingsChange()
end

function config.WelcomeCheckBoxOnClick(self)
    addon_data.settings.core.welcome_message = self:GetChecked()
    addon_data.core.UpdateAllVisualsOnSettingsChange()
end

function config.CreateConfigPanel(parent_panel)
    config.config_frame = CreateFrame("Frame", addon_name .. "GlobalConfigPanel", parent_panel)
    local panel = config.config_frame
    -- Title Text
    panel.title_text = config.TextFactory(panel, L"Global Bar Settings", 20)
    panel.title_text:SetPoint("TOPLEFT", 0, 0)
    panel.title_text:SetTextColor(1, 0.9, 0, 1)

    -- Is Locked Checkbox
    panel.is_locked_checkbox = config.CheckBoxFactory(
        "IsLockedCheckBox",
        panel,
        L" Lock All Bars",
        L"Locks all of the swing bar frames, preventing them from being dragged.",
        config.IsLockedCheckBoxOnClick)
    panel.is_locked_checkbox:SetPoint("TOPLEFT", 0, -30)
    -- Is Locked Checkbox
    panel.welcome_checkbox = config.CheckBoxFactory(
        "WelcomeCheckBox",
        panel,
        L" Welcome Message",
        L"Displays the welcome message upon login/reload. Uncheck to disable.",
        config.WelcomeCheckBoxOnClick)
    panel.welcome_checkbox:SetPoint("TOPLEFT", 0, -80)

    -- Return the final panel
    config.UpdateConfigValues()
    return panel
end
