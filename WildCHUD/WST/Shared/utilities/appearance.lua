---@type "WildCHUD Swing Timer"
local addon_name = select(1, ...)
---@class addon_data
local addon_data = select(2, ...)
local L = addon_data.localization.get

--[[====================================================================================]]--
--[[================================== INITIALIZATION ==================================]]--
--[[====================================================================================]]--

local appearance            = {}
addon_data.appearance       = appearance

local settings              = {}
appearance.default_settings = {
    barStyle = L"Classic",
    borderStyle = L"Cooldown Manager Bar",
    sparks = true,
    backdropAlpha = 0.5,
}

function appearance.LoadSettings()
    settings = addon_data.settings.appearance
end

function appearance.RestoreDefaults()
    for setting, value in pairs(appearance.default_settings) do
        settings[setting] = value
    end
    appearance.UpdateVisualsOnSettingsChange()
    appearance.UpdateConfigPanelValues()
end

--[[================================================================================]]--
--[[=================================== VISUALS ====================================]]--
--[[================================================================================]]--

local BAR_STYLES = {
    [L"Classic"] = "Interface/AddOns/WildCHUD/WST/images/Bar-Classic",
    [L"Plain"] = "Interface/AddOns/WildCHUD/WST/images/Bar-Plain",
    [L"Minimalist"] = "Interface/AddOns/WildCHUD/WST/images/Bar-Minimalist",
    [L"Cooldown Manager Bar"] = "Interface/AddOns/WildCHUD/WST/images/Bar-CooldownManager",
}

local ORDERED_BAR_STYLES = {
    L"Classic",
    L"Plain",
    L"Minimalist",
    L"Cooldown Manager Bar",
}

---Setups up `bar` according to bar and border style settings.
---@param bar Frame|StatusBar|Texture -- Bar to setup.
---@param borderShown? boolean -- Whether the bar should expect a border, defaults to `true`.
---@param ... string -- Args.
function appearance.SetupBar(bar, borderShown, ...)
    local args = {...}
    if borderShown ~= false and appearance.IsBorderRounded() then
        tinsert(args, 1, "Rounded")
    end

    local barTexture = BAR_STYLES[settings.barStyle]
    for _, arg in ipairs(args) do
        local newTexture = barTexture.."-"..arg
        if C_UIFileAsset.IsKnownFile(newTexture) then
            barTexture = newTexture
        end
    end
    bar:SetStatusBarTexture(barTexture)
end

local BORDER_STYLES = {
    [L"Classic Castbar"] = function(frame)
        frame.border:SetBackdrop({
            edgeFile = "Interface/AddOns/WildCHUD/WST/images/Border-ClassicCastbar",
            tile = true,
            tileSize = 16,
            edgeSize = 12,
        })
        frame.border:SetPoint("TOPLEFT", -9, 9)
        frame.border:SetPoint("BOTTOMRIGHT", 9, -8)

        frame.backdrop:SetColorTexture(0, 0, 0)
    end,
    [L"Classic Castbar (Gold)"] = function(frame)
        frame.border:SetBackdrop({
            edgeFile = "Interface/AddOns/WildCHUD/WST/images/Border-ClassicCastbar-Gold",
            tile = true,
            tileSize = 16,
            edgeSize = 12,
        })
        frame.border:SetPoint("TOPLEFT", -9, 9)
        frame.border:SetPoint("BOTTOMRIGHT", 9, -8)

        frame.backdrop:SetColorTexture(0, 0, 0)
    end,
    [L"Cooldown Manager Bar"] = function(frame)
        frame.border:SetBackdrop({
            edgeFile = "Interface/AddOns/WildCHUD/WST/images/Border-CooldownManager",
            tile = true,
            tileSize = 16,
            edgeSize = 12,
        })
        frame.border:SetPoint("TOPLEFT", -5, 4)
        frame.border:SetPoint("BOTTOMRIGHT", 4, -4)

        frame.backdrop:SetTexture("Interface/AddOns/WildCHUD/WST/images/Backdrop-CooldownManager")
        frame.backdrop:SetTextureSliceMargins(5, 5, 5, 5)
    end,
    [L"Cooldown Manager Bar (Grey)"] = function(frame)
        frame.border:SetBackdrop({
            edgeFile = "Interface/AddOns/WildCHUD/WST/images/Border-CooldownManager-Grey",
            tile = true,
            tileSize = 16,
            edgeSize = 12,
        })
        frame.border:SetPoint("TOPLEFT", -5, 4)
        frame.border:SetPoint("BOTTOMRIGHT", 4, -4)

        frame.backdrop:SetTexture("Interface/AddOns/WildCHUD/WST/images/Backdrop-CooldownManager")
        frame.backdrop:SetTextureSliceMargins(5, 5, 5, 5)
    end,
    [L"Blizzard Swing Timer"] = function(frame)
        frame.border:SetBackdrop({
            edgeFile = "Interface/AddOns/WildCHUD/WST/images/Border-BlizzardSwingTimer",
            tile = true,
            tileSize = 16,
            edgeSize = 12,
        })
        frame.border:SetPoint("TOPLEFT", -6, 6)
        frame.border:SetPoint("BOTTOMRIGHT", 6, -6)

        frame.border.artLeft:SetTexture("Interface/AddOns/WildCHUD/WST/images/Art-BlizzardSwingTimer-Diamond")
        frame.border.artLeft:SetTexCoord(2/16, 9/16, 0/16, 10/16)
        frame.border.artLeft:SetPoint("LEFT", 4, 0)
        frame.border.artLeft:SetSize(7.5, 11)
        frame.border.artLeft:Show()

        frame.border.artRight:SetTexture("Interface/AddOns/WildCHUD/WST/images/Art-BlizzardSwingTimer-Diamond")
        frame.border.artRight:SetTexCoord(0/16, 7/16, 0/16, 10/16)
        frame.border.artRight:SetPoint("RIGHT", -4, 0)
        frame.border.artRight:SetSize(7, 11)
        frame.border.artRight:Show()

        frame.backdrop:SetColorTexture(0, 0, 0)
    end,
    [L"Black Pixel Line"] = function(frame)
        frame.border:SetBackdrop({
            edgeFile = "Interface/AddOns/WildCHUD/WST/images/Border-BlackPixelLine",
            tile = true,
            tileSize = 4,
            edgeSize = 4,
        })
        frame.border:SetPoint("TOPLEFT", -3, 3)
        frame.border:SetPoint("BOTTOMRIGHT", 3, -3)

        frame.backdrop:SetColorTexture(0, 0, 0)
    end
}

local ROUNDED_BORDERS = {
    [L"Cooldown Manager Bar"] = true,
    [L"Cooldown Manager Bar (Grey)"] = true,
    [L"Blizzard Swing Timer"] = true,
}

function appearance.IsBorderRounded()
    return ROUNDED_BORDERS[settings.borderStyle] or false
end

local ORDERED_BORDER_STYLES = {
    L"Classic Castbar",
    L"Classic Castbar (Gold)",
    L"Cooldown Manager Bar",
    L"Cooldown Manager Bar (Grey)",
    L"Blizzard Swing Timer",
    L"Black Pixel Line",
}

---Setups up the border and backdrop for a given `frame` according to set border style.
---@param frame table|Frame -- Frame to setup.
---@param borderShown? boolean -- Whether the border will be shown, defaults to `true`.
function appearance.SetupFrame(frame, borderShown)
    if not frame.backdrop then
        frame.backdrop = frame:CreateTexture(nil, "BACKGROUND")
        frame.backdrop:SetAllPoints()
    end
    if not frame.border then
        frame.border = CreateFrame("Frame", nil, frame, "BackdropTemplate")
        frame.border:SetFrameLevel(5)
    end
    if not frame.border.artLeft or not frame.border.artRight then
        frame.border.artLeft = frame.border:CreateTexture(nil, "OVERLAY")
        frame.border.artRight = frame.border:CreateTexture(nil, "OVERLAY")
    end

    if borderShown ~= false then
        frame.border.artLeft:Hide()
        frame.border.artRight:Hide()
        BORDER_STYLES[settings.borderStyle](frame)
        frame.border:Show()
    else
        frame.border:Hide()
        frame.backdrop:SetColorTexture(0, 0, 0)
    end
    frame.backdrop:SetAlpha(settings.backdropAlpha)
end

function appearance.UpdateVisualsOnSettingsChange()
    addon_data.player.UpdateVisualsOnSettingsChange()
    addon_data.warrior.UpdateVisualsOnSettingsChange()
    addon_data.target.UpdateVisualsOnSettingsChange()
    addon_data.hunter.UpdateVisualsOnSettingsChange()
    addon_data.castbar.UpdateVisualsOnSettingsChange()

    appearance.UpdateExampleFrameSettings()
end

--[[====================================================================================]]--
--[[================================== CONFIG WINDOW ===================================]]--
--[[====================================================================================]]--

local config = addon_data.config

function appearance.UpdateConfigPanelValues()
    local panel = appearance.config_frame

    UIDropDownMenu_SetText(panel.drpBarStyle, settings.barStyle)
    UIDropDownMenu_SetText(panel.drpBorderStyle, settings.borderStyle)
    panel.chkSparks:SetChecked(settings.sparks)
    panel.sldBackdropAlpha:SetValue(settings.backdropAlpha)
    panel.sldBackdropAlpha.editbox:SetCursorPosition(0)
end

function appearance.SetBarStyle(barStyle)
    settings.barStyle = barStyle
    UIDropDownMenu_SetText(appearance.config_frame.drpBarStyle, settings.barStyle)
    appearance.UpdateVisualsOnSettingsChange()
end

function appearance.SetBorderStyle(borderStyle)
    settings.borderStyle = borderStyle
    UIDropDownMenu_SetText(appearance.config_frame.drpBorderStyle, settings.borderStyle)
    appearance.UpdateVisualsOnSettingsChange()
end

function appearance.SparksCheckBoxOnClick(self)
    settings.sparks = self:GetChecked()
    appearance.UpdateVisualsOnSettingsChange()
end

function appearance.BackdropAlphaOnValChange(self)
    settings.backdropAlpha = tonumber(self:GetValue())
    appearance.UpdateVisualsOnSettingsChange()
end

function appearance.CreateConfigPanel(parent_panel)
    appearance.config_frame = CreateFrame("Frame", addon_name .. "ConfigPanel", parent_panel)
    local panel = appearance.config_frame

    panel.txtTitle = config.TextFactory(panel, L"Appearance Settings", 20)
    panel.txtTitle:SetPoint("TOPLEFT", 10, -10)
    panel.txtTitle:SetTextColor(1, 0.82, 0, 1)


    panel.txtBarStyle = config.TextFactory(panel, L"Bar Style", 14)
    panel.txtBarStyle:SetPoint("TOPLEFT", 15, -50)
    panel.txtBarStyle:SetTextColor(1, 1, 1, 1)

    panel.drpBarStyle = CreateFrame("Frame", addon_name .. "BarStyleDropDown", panel, "UIDropDownMenuTemplate")
    panel.drpBarStyle:SetPoint("TOPLEFT", 0, -70)
    UIDropDownMenu_SetWidth(panel.drpBarStyle, 200)
    UIDropDownMenu_SetText(panel.drpBarStyle, settings.barStyle)
    UIDropDownMenu_Initialize(panel.drpBarStyle, function(self, level, menuList)
        local info = UIDropDownMenu_CreateInfo()
        for _, barStyle in ipairs(ORDERED_BAR_STYLES) do
            info.text    = barStyle
            info.arg1    = barStyle
            info.checked = barStyle == settings.barStyle
            info.func    = self.SetValue
            UIDropDownMenu_AddButton(info)
        end
    end)
    function panel.drpBarStyle:SetValue(barStyle)
        appearance.SetBarStyle(barStyle)
        CloseDropDownMenus()
    end


    panel.txtBorderStyle = config.TextFactory(panel, L"Border Style", 14)
    panel.txtBorderStyle:SetPoint("TOPLEFT", 15, -110)
    panel.txtBorderStyle:SetTextColor(1, 1, 1, 1)

    panel.drpBorderStyle = CreateFrame("Frame", addon_name .. "BorderStyleDropDown", panel, "UIDropDownMenuTemplate")
    panel.drpBorderStyle:SetPoint("TOPLEFT", 0, -130)
    UIDropDownMenu_SetWidth(panel.drpBorderStyle, 200)
    UIDropDownMenu_SetText(panel.drpBorderStyle, settings.borderStyle)
    UIDropDownMenu_Initialize(panel.drpBorderStyle, function(self, level, menuList)
        local info = UIDropDownMenu_CreateInfo()
        for _, borderStyle in ipairs(ORDERED_BORDER_STYLES) do
            info.text    = borderStyle
            info.arg1    = borderStyle
            info.checked = borderStyle == settings.borderStyle
            info.func    = self.SetValue
            UIDropDownMenu_AddButton(info)
        end
    end)
    function panel.drpBorderStyle:SetValue(borderStyle)
        appearance.SetBorderStyle(borderStyle)
        CloseDropDownMenus()
    end

    panel.txtBorderDisclaimer = config.TextFactory(panel, L"Enable/Disable borders in individual settings pages.", 8)
    panel.txtBorderDisclaimer:SetPoint("TOPLEFT", 18, -158)
    panel.txtBorderDisclaimer:SetTextColor(1, 1, 1, 1)


    panel.chkSparks = config.CheckBoxFactory(
        "SparksCheckBox",
        panel,
        L"Sparks",
        L"Enables sparks at the edge of bars.",
        appearance.SparksCheckBoxOnClick)
    panel.chkSparks:SetPoint("TOPLEFT", 10, -160)

    panel.sldBackdropAlpha = config.SliderFactory(
        "PlayerBackdropAlphaSlider",
        panel,
        L"Backdrop Alpha",
        0,
        1,
        0.05,
        appearance.BackdropAlphaOnValChange)
    panel.sldBackdropAlpha:SetPoint("TOPLEFT", 20, -230)

    appearance.CreateExampleFrame()

    appearance.UpdateConfigPanelValues()
    return panel
end

--[[====================================================================================]]--
--[[================================== EXAMPLE FRAMES ==================================]]--
--[[====================================================================================]]--

local EXAMPLE_WIDTH = 300
local EXAMPLE_HEIGHT = 20

local playerMainhandSpeed = 2.6
local playerOffhandSpeed = 1.8
local playerMainhandTimer = playerMainhandSpeed
local playerOffhandTimer = playerOffhandSpeed

local targetMainhandSpeed = 2
local targetOffhandSpeed = 1.5
local targetMainhandTimer = targetMainhandSpeed
local targetOffhandTimer = targetOffhandSpeed

local rangedSpeed = 2
local multiSpeed = 1
local autoSpeed = 0.5
local shootShotTimer = rangedSpeed + autoSpeed

local isShooting = false

local castSpeed = 3
local castTimer = castSpeed

local SimpleRound = addon_data.utils.SimpleRound

local exampleFrame

local function ExampleFrames_OnUpdate(self, elapsed)
    local frame

    frame = exampleFrame.playerFrame
    playerMainhandTimer = playerMainhandTimer + elapsed
    if playerMainhandTimer >= playerMainhandSpeed then
        playerMainhandTimer = playerMainhandTimer - playerMainhandSpeed
    end
    frame.mainBar:SetValue(playerMainhandTimer)
    frame.mainSpark:SetPoint("LEFT", playerMainhandTimer * addon_data.settings.player.width / playerMainhandSpeed - 8, 0)
    frame.mainRightText:SetText(SimpleRound(playerMainhandSpeed - playerMainhandTimer, 0.1))

    playerOffhandTimer = playerOffhandTimer + elapsed
    if playerOffhandTimer >= playerOffhandSpeed then
        playerOffhandTimer = playerOffhandTimer - playerOffhandSpeed
    end
    frame.offBar:SetValue(playerOffhandTimer)
    frame.offSpark:SetPoint("LEFT", playerOffhandTimer * addon_data.settings.player.width / playerOffhandSpeed - 8, 0)
    frame.offRightText:SetText(SimpleRound(playerOffhandSpeed - playerOffhandTimer, 0.1))

    frame = exampleFrame.targetFrame
    targetMainhandTimer = targetMainhandTimer + elapsed
    if targetMainhandTimer > targetMainhandSpeed then
        targetMainhandTimer = targetMainhandTimer - targetMainhandSpeed
    end
    frame.mainBar:SetValue(targetMainhandTimer)
    frame.mainSpark:SetPoint("LEFT", targetMainhandTimer * addon_data.settings.target.width / targetMainhandSpeed - 8, 0)
    frame.mainRightText:SetText(SimpleRound(targetMainhandSpeed - targetMainhandTimer, 0.1))

    targetOffhandTimer = targetOffhandTimer + elapsed
    if targetOffhandTimer > targetOffhandSpeed then
        targetOffhandTimer = targetOffhandTimer - targetOffhandSpeed
    end
    frame.offBar:SetValue(targetOffhandTimer)
    frame.offSpark:SetPoint("LEFT", targetOffhandTimer * addon_data.settings.target.width / targetOffhandSpeed - 8, 0)
    frame.offRightText:SetText(SimpleRound(targetOffhandSpeed - targetOffhandTimer, 0.1))

    frame = exampleFrame.autoFrame
    if addon_data.settings.hunter.one_bar then
        shootShotTimer = shootShotTimer + elapsed
        if shootShotTimer > (rangedSpeed + autoSpeed) then
            shootShotTimer = 0
        end
        frame.shotBar:SetValue(shootShotTimer)
        frame.rightSpark:SetPoint("LEFT", shootShotTimer * addon_data.settings.hunter.width / (rangedSpeed + autoSpeed) - 8, 0)
    else
        if isShooting then
            shootShotTimer = shootShotTimer + elapsed
            if shootShotTimer >= autoSpeed then
                isShooting = false
                shootShotTimer = rangedSpeed - (shootShotTimer - autoSpeed)
                frame.shotBar:SetMinMaxValues(0, rangedSpeed)
                frame.shotBar:SetStatusBarColor(
                    addon_data.settings.hunter.cooldown_r,
                    addon_data.settings.hunter.cooldown_g,
                    addon_data.settings.hunter.cooldown_b,
                    addon_data.settings.hunter.cooldown_a
                )
                if not addon_data.utils.IsForeverWow() then
                    frame.clipBar:Show()
                end
            end
        else
            shootShotTimer = shootShotTimer - elapsed
            if shootShotTimer <= 0 then
                isShooting = true
                shootShotTimer = -shootShotTimer
                frame.shotBar:SetMinMaxValues(0, autoSpeed)
                frame.shotBar:SetStatusBarColor(
                    addon_data.settings.hunter.auto_cast_r,
                    addon_data.settings.hunter.auto_cast_g,
                    addon_data.settings.hunter.auto_cast_b,
                    addon_data.settings.hunter.auto_cast_a
                )
                if not addon_data.utils.IsForeverWow() then
                    frame.clipBar:Hide()
                end
            end
        end
        frame.leftSpark:SetPoint("LEFT", frame, "CENTER", -shootShotTimer / 2 * addon_data.settings.hunter.width / (isShooting and autoSpeed or rangedSpeed) - 8, 0)
        frame.rightSpark:SetPoint("LEFT", frame, "CENTER", shootShotTimer / 2 * addon_data.settings.hunter.width / (isShooting and autoSpeed or rangedSpeed) - 8, 0)
    end
    frame.shotBar:SetValue(shootShotTimer)
    frame.shotText:SetText(SimpleRound(shootShotTimer, 0.1))

    frame = exampleFrame.castFrame
    castTimer = castTimer + elapsed
    if castTimer >= castSpeed then
        castTimer = castTimer - castSpeed
    end
    frame.castBar:SetValue(castTimer)
    frame.castSpark:SetPoint("LEFT", castTimer * addon_data.settings.castbar.width / castSpeed - 8, 0)
end

function appearance.UpdateExampleFrameSettings()
    if not exampleFrame then return end

    local width, height
    local scale

    local frame = exampleFrame.border
    appearance.SetupFrame(frame)
    frame.backdrop:Hide()


    frame = exampleFrame.playerFrame
    appearance.SetupFrame(frame, addon_data.settings.player.show_border)

    width = addon_data.settings.player.width
    height = addon_data.settings.player.height
    scale = EXAMPLE_WIDTH / width
    frame:SetWidth(width)
    if not addon_data.player.hasOffHand or not addon_data.settings.player.show_offhand or addon_data.settings.player.combined_bar then
        frame:SetHeight(height)
    else
        frame:SetHeight(height * 2 + 2)
    end
    frame:SetScale(scale)
    frame:SetPointsOffset(30 / scale, -40 / scale)
    playerMainhandSpeed = addon_data.player.mainSpeed or playerMainhandSpeed
    playerOffhandSpeed = addon_data.player.offSpeed or playerOffhandSpeed

    local attackSpeed, offhandAttackSpeed = UnitAttackSpeed("player")
    frame.mainBar:SetMinMaxValues(0, attackSpeed or playerMainhandSpeed)
    appearance.SetupBar(frame.mainBar, addon_data.settings.player.show_border)
    frame.mainBar:SetWidth(width)
    frame.mainBar:SetHeight(height)
    frame.mainBar:SetStatusBarColor(
        addon_data.settings.player.main_r,
        addon_data.settings.player.main_g,
        addon_data.settings.player.main_b,
        addon_data.settings.player.main_a
    )
    frame.mainSpark:SetHeight(height)
    frame.mainSpark:SetShown(settings.sparks)
    frame.mainLeftText:SetPoint("LEFT", frame, "TOPLEFT", 5, -addon_data.settings.player.height / 2)
    frame.mainLeftText:SetFontHeight(addon_data.settings.player.fontsize)
    frame.mainLeftText:SetShown(addon_data.settings.player.show_left_text)
    frame.mainRightText:SetPoint("RIGHT", frame, "TOPRIGHT", -5, -addon_data.settings.player.height / 2)
    frame.mainRightText:SetFontHeight(addon_data.settings.player.fontsize)
    frame.mainRightText:SetShown(addon_data.settings.player.show_right_text)

    frame.offBar:SetMinMaxValues(0, offhandAttackSpeed or playerOffhandSpeed)
    appearance.SetupBar(frame.offBar, addon_data.settings.player.show_border)
    frame.offBar:SetWidth(width)
    frame.offBar:SetHeight(height)
    frame.offBar:SetStatusBarColor(
        addon_data.settings.player.off_r,
        addon_data.settings.player.off_g,
        addon_data.settings.player.off_b,
        addon_data.settings.player.off_a
    )
    frame.offBar:SetShown(addon_data.player.hasOffHand and addon_data.settings.player.show_offhand and not addon_data.settings.player.combined_bar)
    frame.offSpark:SetHeight(height)
    frame.offSpark:SetShown(addon_data.player.hasOffHand and addon_data.settings.player.show_offhand and (settings.sparks or addon_data.settings.player.combined_bar))
    frame.offLeftText:SetPoint("LEFT", frame, "BOTTOMLEFT", 5, addon_data.settings.player.height / 2)
    frame.offLeftText:SetFontHeight(addon_data.settings.player.fontsize)
    frame.offLeftText:SetShown(addon_data.player.hasOffHand and addon_data.settings.player.show_offhand and addon_data.settings.player.show_left_text and not addon_data.settings.player.combined_bar)
    frame.offRightText:SetPoint("RIGHT", frame, "BOTTOMRIGHT", -5, addon_data.settings.player.height / 2)
    frame.offRightText:SetFontHeight(addon_data.settings.player.fontsize)
    frame.offRightText:SetShown(addon_data.player.hasOffHand and addon_data.settings.player.show_offhand and addon_data.settings.player.show_right_text and not addon_data.settings.player.combined_bar)


    frame = exampleFrame.targetFrame
    appearance.SetupFrame(frame, addon_data.settings.target.show_border)

    width = addon_data.settings.target.width
    height = addon_data.settings.target.height
    scale = EXAMPLE_WIDTH / width
    frame:SetWidth(width)
    frame:SetHeight(height * 2 + 2)
    frame:SetScale(scale)
    frame:SetPointsOffset(0, -40 / scale)

    frame.mainBar:SetMinMaxValues(0, targetMainhandSpeed)
    appearance.SetupBar(frame.mainBar, addon_data.settings.target.show_border)
    frame.mainBar:SetWidth(width)
    frame.mainBar:SetHeight(height)
    frame.mainBar:SetStatusBarColor(
        addon_data.settings.target.main_r,
        addon_data.settings.target.main_g,
        addon_data.settings.target.main_b,
        addon_data.settings.target.main_a
    )
    frame.mainSpark:SetHeight(height)
    frame.mainSpark:SetShown(settings.sparks)
    frame.mainLeftText:SetPoint("LEFT", frame, "TOPLEFT", 5, -addon_data.settings.target.height / 2)
    frame.mainLeftText:SetFontHeight(addon_data.settings.target.fontsize)
    frame.mainLeftText:SetShown(addon_data.settings.target.show_left_text)
    frame.mainRightText:SetPoint("RIGHT", frame, "TOPRIGHT", -5, -addon_data.settings.target.height / 2)
    frame.mainRightText:SetFontHeight(addon_data.settings.target.fontsize)
    frame.mainRightText:SetShown(addon_data.settings.target.show_right_text)

    frame.offBar:SetMinMaxValues(0, targetOffhandSpeed)
    appearance.SetupBar(frame.offBar, addon_data.settings.target.show_border)
    frame.offBar:SetWidth(width)
    frame.offBar:SetHeight(height)
    frame.offBar:SetStatusBarColor(
        addon_data.settings.target.off_r,
        addon_data.settings.target.off_g,
        addon_data.settings.target.off_b,
        addon_data.settings.target.off_a
    )
    frame.offSpark:SetHeight(height)
    frame.offSpark:SetShown(settings.sparks)
    frame.offLeftText:SetPoint("LEFT", frame, "BOTTOMLEFT", 5, addon_data.settings.target.height / 2)
    frame.offLeftText:SetFontHeight(addon_data.settings.target.fontsize)
    frame.offLeftText:SetShown(addon_data.settings.target.show_left_text)
    frame.offRightText:SetPoint("RIGHT", frame, "BOTTOMRIGHT", -5, addon_data.settings.target.height / 2)
    frame.offRightText:SetFontHeight(addon_data.settings.target.fontsize)
    frame.offRightText:SetShown(addon_data.settings.target.show_right_text)


    frame = exampleFrame.autoFrame
    appearance.SetupFrame(frame, addon_data.settings.hunter.show_border)

    width = addon_data.settings.hunter.width
    height = addon_data.settings.hunter.height
    scale = EXAMPLE_WIDTH / width
    frame:SetWidth(width)
    frame:SetHeight(height)
    frame:SetScale(scale)
    frame:SetPointsOffset(0, -40 / scale)

    frame.shotBar:SetWidth(width)
    frame.shotBar:SetHeight(height)
    frame.shotBar:SetStatusBarColor(
        addon_data.settings.hunter.cooldown_r,
        addon_data.settings.hunter.cooldown_g,
        addon_data.settings.hunter.cooldown_b,
        addon_data.settings.hunter.cooldown_a
    )
    frame.shotBar:Show()
    frame.leftSpark:SetHeight(height)
    frame.rightSpark:SetHeight(height)
    frame.shotText:SetFontHeight(addon_data.settings.hunter.fontsize)
    frame.shotText:SetShown(addon_data.settings.hunter.show_text)

    if not addon_data.utils.IsForeverWow() then
        frame.clipBar:SetWidth(width)
        frame.clipBar:SetHeight(height)
        frame.clipBar:SetShown(addon_data.settings.castbar.show_multishot_clip_bar)
        frame.clipBar:SetStatusBarColor(
            addon_data.settings.castbar.clip_r,
            addon_data.settings.castbar.clip_g,
            addon_data.settings.castbar.clip_b,
            addon_data.settings.castbar.clip_a
        )
    end

    frame.castBar:SetMinMaxValues(0, rangedSpeed)
    frame.castBar:SetWidth(width)
    frame.castBar:SetHeight(height)
    frame.castBar:SetStatusBarColor(
        addon_data.settings.hunter.auto_cast_r,
        addon_data.settings.hunter.auto_cast_g,
        addon_data.settings.hunter.auto_cast_b,
        addon_data.settings.hunter.auto_cast_a
    )

    if addon_data.settings.hunter.one_bar then
        appearance.SetupBar(frame.castBar, addon_data.settings.hunter.show_border)
        appearance.SetupBar(frame.shotBar, addon_data.settings.hunter.show_border)

        frame.shotBar:SetMinMaxValues(0, rangedSpeed + autoSpeed)
        frame.castBar:SetMinMaxValues(0, rangedSpeed + autoSpeed)

        frame.shotBar:SetFillStyle(Enum.StatusBarFillStyle.Standard)
        frame.castBar:SetFillStyle(Enum.StatusBarFillStyle.Reverse)

        frame.castBar:SetValue(autoSpeed)
        frame.castBar:Show()
        frame.leftSpark:Hide()
        frame.rightSpark:SetShown(settings.sparks)

        if not addon_data.utils.IsForeverWow() then
            appearance.SetupBar(frame.clipBar, addon_data.settings.hunter.show_border)
            frame.clipBar:SetMinMaxValues(0, rangedSpeed + autoSpeed)
            frame.clipBar:SetFillStyle(Enum.StatusBarFillStyle.Reverse)
            frame.clipBar:SetValue(2 * autoSpeed)
        end
    else
        appearance.SetupBar(frame.castBar, addon_data.settings.hunter.show_border, "Bidirectional")
        appearance.SetupBar(frame.shotBar, addon_data.settings.hunter.show_border, "Bidirectional")

        frame.shotBar:SetMinMaxValues(0, rangedSpeed)
        frame.castBar:SetMinMaxValues(0, autoSpeed)

        frame.shotBar:SetFillStyle(Enum.StatusBarFillStyle.Center)
        frame.castBar:SetFillStyle(Enum.StatusBarFillStyle.Center)

        frame.castBar:Hide()
        frame.leftSpark:SetShown(settings.sparks)
        frame.rightSpark:SetShown(settings.sparks)

        if not addon_data.utils.IsForeverWow() then
            appearance.SetupBar(frame.clipBar, addon_data.settings.hunter.show_border, "Bidirectional")
            frame.clipBar:SetMinMaxValues(0, rangedSpeed)
            frame.clipBar:SetFillStyle(Enum.StatusBarFillStyle.Center)
            frame.clipBar:SetValue(multiSpeed)
        end
    end


    frame = appearance.config_frame.exampleFrame.castFrame
    appearance.SetupFrame(frame, addon_data.settings.castbar.show_border)

    width = addon_data.settings.castbar.width
    height = addon_data.settings.castbar.height
    scale = EXAMPLE_WIDTH / width
    frame:SetWidth(width)
    frame:SetHeight(height)
    frame:SetScale(scale)
    frame:SetPointsOffset(0, -40 / scale)

    frame.castBar:SetMinMaxValues(0, castSpeed)
    appearance.SetupBar(frame.castBar, addon_data.settings.castbar.show_border)
    frame.castBar:SetWidth(width)
    frame.castBar:SetHeight(height)
    frame.castBar:SetStatusBarColor(
        addon_data.settings.castbar.cast_r,
        addon_data.settings.castbar.cast_g,
        addon_data.settings.castbar.cast_b,
        addon_data.settings.castbar.cast_a
    )
    frame.castSpark:SetHeight(height)
    frame.castSpark:SetShown(settings.sparks)
    frame.castText:SetFontHeight(addon_data.settings.castbar.fontsize)
    frame.castText:SetShown(addon_data.settings.castbar.show_cast_text)
end

function appearance.CreateExampleFrame()
    appearance.config_frame.exampleFrame = CreateFrame("Frame", nil, appearance.config_frame)
    exampleFrame = appearance.config_frame.exampleFrame

    local playerUpdate = addon_data.player.UpdateVisualsOnSettingsChange
    local targetUpdate = addon_data.target.UpdateVisualsOnSettingsChange
    local hunterUpdate = addon_data.hunter.UpdateVisualsOnSettingsChange
    local castbarUpdate = addon_data.castbar.UpdateVisualsOnSettingsChange
    addon_data.player.UpdateVisualsOnSettingsChange = function()
        playerUpdate()
        appearance.UpdateExampleFrameSettings()
    end

    addon_data.target.UpdateVisualsOnSettingsChange = function()
        targetUpdate()
        appearance.UpdateExampleFrameSettings()
    end

    addon_data.hunter.UpdateVisualsOnSettingsChange = function()
        hunterUpdate()
        appearance.UpdateExampleFrameSettings()
    end

    addon_data.castbar.UpdateVisualsOnSettingsChange = function()
        castbarUpdate()
        appearance.UpdateExampleFrameSettings()
    end

    exampleFrame:SetScript("OnShow", function()
        exampleFrame:SetScript("OnUpdate", ExampleFrames_OnUpdate)
    end)

    exampleFrame:SetPoint("TOPLEFT", 270, -50)
    exampleFrame:SetPoint("BOTTOM", SettingsPanel.Container.SettingsCanvas, 0, 50)
    exampleFrame:SetWidth(EXAMPLE_WIDTH + 60)

    exampleFrame.txtTitle = config.TextFactory(exampleFrame, L"Current Bar Settings (Scaled)", 14)
    exampleFrame.txtTitle:SetPoint("BOTTOMLEFT", exampleFrame, "TOPLEFT", 10, 10)


    exampleFrame.playerFrame = CreateFrame("Frame", nil, exampleFrame)
    exampleFrame.playerFrame:SetPoint("TOPLEFT", 30, -40)
    exampleFrame.playerFrame:SetSize(EXAMPLE_WIDTH, 2 * EXAMPLE_HEIGHT + 2)

    exampleFrame.txtPlayerFrame = config.TextFactory(exampleFrame, L"Player Bars", 14)
    exampleFrame.txtPlayerFrame:SetPoint("TOPLEFT", exampleFrame.playerFrame, 10, 20)

    exampleFrame.playerFrame.mainBar = CreateFrame("StatusBar", nil, exampleFrame.playerFrame)
    exampleFrame.playerFrame.mainBar:SetPoint("TOPLEFT")
    exampleFrame.playerFrame.mainBar:SetSize(EXAMPLE_WIDTH, EXAMPLE_HEIGHT)

    exampleFrame.playerFrame.mainSpark = exampleFrame.playerFrame.mainBar:CreateTexture(nil, "OVERLAY")
    exampleFrame.playerFrame.mainSpark:SetTexture("Interface/AddOns/WildCHUD/WST/images/Spark")
    exampleFrame.playerFrame.mainSpark:SetSize(16, EXAMPLE_HEIGHT)

    exampleFrame.playerFrame.offBar = CreateFrame("StatusBar", nil, exampleFrame.playerFrame)
    exampleFrame.playerFrame.offBar:SetPoint("BOTTOMLEFT")
    exampleFrame.playerFrame.offBar:SetSize(EXAMPLE_WIDTH, EXAMPLE_HEIGHT)

    exampleFrame.playerFrame.offSpark = exampleFrame.playerFrame.offBar:CreateTexture(nil, "OVERLAY")
    exampleFrame.playerFrame.offSpark:SetTexture("Interface/AddOns/WildCHUD/WST/images/Spark")
    exampleFrame.playerFrame.offSpark:SetSize(16, EXAMPLE_HEIGHT)

    exampleFrame.playerFrame.textFrame = CreateFrame("Frame", nil, exampleFrame.playerFrame)
    exampleFrame.playerFrame.textFrame:SetAllPoints()

    exampleFrame.playerFrame.mainLeftText = exampleFrame.playerFrame.textFrame:CreateFontString(nil, "OVERLAY")
    exampleFrame.playerFrame.mainLeftText:SetPoint("LEFT", 5, 6)
    exampleFrame.playerFrame.mainLeftText:SetFont(addon_data.utils.GetFont(), 12)
    exampleFrame.playerFrame.mainLeftText:SetText(L"Main-Hand")

    exampleFrame.playerFrame.mainRightText = exampleFrame.playerFrame.textFrame:CreateFontString(nil, "OVERLAY")
    exampleFrame.playerFrame.mainRightText:SetPoint("RIGHT", 5, 6)
    exampleFrame.playerFrame.mainRightText:SetFont(addon_data.utils.GetFont(), 12)
    exampleFrame.playerFrame.mainRightText:SetText("1.5")

    exampleFrame.playerFrame.offLeftText = exampleFrame.playerFrame.textFrame:CreateFontString(nil, "OVERLAY")
    exampleFrame.playerFrame.offLeftText:SetPoint("LEFT", 5, -6)
    exampleFrame.playerFrame.offLeftText:SetFont(addon_data.utils.GetFont(), 12)
    exampleFrame.playerFrame.offLeftText:SetText(L"Off-Hand")

    exampleFrame.playerFrame.offRightText = exampleFrame.playerFrame.textFrame:CreateFontString(nil, "OVERLAY")
    exampleFrame.playerFrame.offRightText:SetPoint("RIGHT", 5, -6)
    exampleFrame.playerFrame.offRightText:SetFont(addon_data.utils.GetFont(), 12)
    exampleFrame.playerFrame.offRightText:SetText("1.2")


    exampleFrame.targetFrame = CreateFrame("Frame", nil, exampleFrame)
    exampleFrame.targetFrame:SetPoint("TOPLEFT", exampleFrame.playerFrame, "BOTTOMLEFT", 0, -20)
    exampleFrame.targetFrame:SetSize(EXAMPLE_WIDTH, 2 * EXAMPLE_HEIGHT + 2)

    exampleFrame.txtTargetFrame = config.TextFactory(exampleFrame, L"Target Bars", 14)
    exampleFrame.txtTargetFrame:SetPoint("TOPLEFT", exampleFrame.targetFrame, 10, 20)

    exampleFrame.targetFrame.mainBar = CreateFrame("StatusBar", nil, exampleFrame.targetFrame)
    exampleFrame.targetFrame.mainBar:SetPoint("TOPLEFT")
    exampleFrame.targetFrame.mainBar:SetSize(EXAMPLE_WIDTH, EXAMPLE_HEIGHT)

    exampleFrame.targetFrame.mainSpark = exampleFrame.targetFrame.mainBar:CreateTexture(nil, "OVERLAY")
    exampleFrame.targetFrame.mainSpark:SetTexture("Interface/AddOns/WildCHUD/WST/images/Spark")
    exampleFrame.targetFrame.mainSpark:SetSize(16, EXAMPLE_HEIGHT)

    exampleFrame.targetFrame.offBar = CreateFrame("StatusBar", nil, exampleFrame.targetFrame)
    exampleFrame.targetFrame.offBar:SetPoint("BOTTOMLEFT")
    exampleFrame.targetFrame.offBar:SetSize(EXAMPLE_WIDTH, EXAMPLE_HEIGHT)

    exampleFrame.targetFrame.offSpark = exampleFrame.targetFrame.offBar:CreateTexture(nil, "OVERLAY")
    exampleFrame.targetFrame.offSpark:SetTexture("Interface/AddOns/WildCHUD/WST/images/Spark")
    exampleFrame.targetFrame.offSpark:SetSize(16, EXAMPLE_HEIGHT)

    exampleFrame.targetFrame.textFrame = CreateFrame("Frame", nil, exampleFrame.targetFrame)
    exampleFrame.targetFrame.textFrame:SetAllPoints()

    exampleFrame.targetFrame.mainLeftText = exampleFrame.targetFrame.textFrame:CreateFontString(nil, "OVERLAY")
    exampleFrame.targetFrame.mainLeftText:SetPoint("LEFT", 5, 6)
    exampleFrame.targetFrame.mainLeftText:SetFont(addon_data.utils.GetFont(), 12)
    exampleFrame.targetFrame.mainLeftText:SetText(L"Main-Hand")

    exampleFrame.targetFrame.mainRightText = exampleFrame.targetFrame.textFrame:CreateFontString(nil, "OVERLAY")
    exampleFrame.targetFrame.mainRightText:SetPoint("RIGHT", 5, 6)
    exampleFrame.targetFrame.mainRightText:SetFont(addon_data.utils.GetFont(), 12)
    exampleFrame.targetFrame.mainRightText:SetText("1.5")

    exampleFrame.targetFrame.offLeftText = exampleFrame.targetFrame.textFrame:CreateFontString(nil, "OVERLAY")
    exampleFrame.targetFrame.offLeftText:SetPoint("LEFT", 5, -6)
    exampleFrame.targetFrame.offLeftText:SetFont(addon_data.utils.GetFont(), 12)
    exampleFrame.targetFrame.offLeftText:SetText(L"Off-Hand")

    exampleFrame.targetFrame.offRightText = exampleFrame.targetFrame.textFrame:CreateFontString(nil, "OVERLAY")
    exampleFrame.targetFrame.offRightText:SetPoint("RIGHT", 5, -6)
    exampleFrame.targetFrame.offRightText:SetFont(addon_data.utils.GetFont(), 12)
    exampleFrame.targetFrame.offRightText:SetText("1.2")


    exampleFrame.autoFrame = CreateFrame("Frame", nil, exampleFrame)
    exampleFrame.autoFrame:SetPoint("TOPLEFT", exampleFrame.targetFrame, "BOTTOMLEFT", 0, -200)
    exampleFrame.autoFrame:SetSize(EXAMPLE_WIDTH, EXAMPLE_HEIGHT)

    exampleFrame.txtAutoFrame = config.TextFactory(exampleFrame, L"Auto Shot Bar", 14)
    exampleFrame.txtAutoFrame:SetPoint("TOPLEFT", exampleFrame.autoFrame, 10, 20)

    exampleFrame.autoFrame.castBar = CreateFrame("StatusBar", nil, exampleFrame.autoFrame)
    exampleFrame.autoFrame.castBar:SetPoint("TOP")
    exampleFrame.autoFrame.castBar:SetSize(EXAMPLE_WIDTH, EXAMPLE_HEIGHT)
    exampleFrame.autoFrame.castBar:Hide()

    exampleFrame.autoFrame.shotBar = CreateFrame("StatusBar", nil, exampleFrame.autoFrame)
    exampleFrame.autoFrame.shotBar:SetPoint("TOP")
    exampleFrame.autoFrame.shotBar:SetSize(EXAMPLE_WIDTH, EXAMPLE_HEIGHT)

    exampleFrame.autoFrame.leftSpark = exampleFrame.autoFrame.shotBar:CreateTexture(nil, "OVERLAY")
    exampleFrame.autoFrame.leftSpark:SetTexture("Interface/AddOns/WildCHUD/WST/images/Spark")
    exampleFrame.autoFrame.leftSpark:SetSize(16, EXAMPLE_HEIGHT)

    exampleFrame.autoFrame.rightSpark = exampleFrame.autoFrame.shotBar:CreateTexture(nil, "OVERLAY")
    exampleFrame.autoFrame.rightSpark:SetTexture("Interface/AddOns/WildCHUD/WST/images/Spark")
    exampleFrame.autoFrame.rightSpark:SetSize(16, EXAMPLE_HEIGHT)

    exampleFrame.autoFrame.clipBar = CreateFrame("StatusBar", nil, exampleFrame.autoFrame)
    exampleFrame.autoFrame.clipBar:SetPoint("TOP")
    exampleFrame.autoFrame.clipBar:SetSize(EXAMPLE_WIDTH, EXAMPLE_HEIGHT)

    exampleFrame.autoFrame.textFrame = CreateFrame("Frame", nil, exampleFrame.autoFrame)
    exampleFrame.autoFrame.textFrame:SetAllPoints()

    exampleFrame.autoFrame.shotText = exampleFrame.autoFrame.textFrame:CreateFontString(nil, "OVERLAY")
    exampleFrame.autoFrame.shotText:SetPoint("RIGHT", -5, 0)
    exampleFrame.autoFrame.shotText:SetFont(addon_data.utils.GetFont(), 12)
    exampleFrame.autoFrame.shotText:SetText("0.5")




    exampleFrame.castFrame = CreateFrame("Frame", nil, exampleFrame)
    exampleFrame.castFrame:SetPoint("TOPLEFT", exampleFrame.autoFrame, "BOTTOMLEFT", 0, -200)
    exampleFrame.castFrame:SetSize(EXAMPLE_WIDTH, EXAMPLE_HEIGHT)

    exampleFrame.txtCastFrame = config.TextFactory(exampleFrame, L"Hunter Cast Bar", 14)
    exampleFrame.txtCastFrame:SetPoint("TOPLEFT", exampleFrame.castFrame, 10, 20)

    exampleFrame.castFrame.castBar = CreateFrame("StatusBar", nil, exampleFrame.castFrame)
    exampleFrame.castFrame.castBar:SetPoint("TOPLEFT")
    exampleFrame.castFrame.castBar:SetSize(EXAMPLE_WIDTH, EXAMPLE_HEIGHT)

    exampleFrame.castFrame.castSpark = exampleFrame.castFrame.castBar:CreateTexture(nil, "OVERLAY")
    exampleFrame.castFrame.castSpark:SetTexture("Interface/AddOns/WildCHUD/WST/images/Spark")
    exampleFrame.castFrame.castSpark:SetSize(16, EXAMPLE_HEIGHT)

    exampleFrame.castFrame.textFrame = CreateFrame("Frame", nil, exampleFrame.castFrame)
    exampleFrame.castFrame.textFrame:SetAllPoints()

    exampleFrame.castFrame.castText = exampleFrame.castFrame.textFrame:CreateFontString(nil, "OVERLAY")
    exampleFrame.castFrame.castText:SetPoint("CENTER")
    exampleFrame.castFrame.castText:SetFont(addon_data.utils.GetFont(), 12)
    exampleFrame.castFrame.castText:SetText(L"Aimed Shot")

    exampleFrame.border = CreateFrame("Frame", nil, exampleFrame)
    exampleFrame.border:SetPoint("TOP")
    exampleFrame.border:SetPoint("LEFT")
    exampleFrame.border:SetPoint("RIGHT")
    exampleFrame.border:SetPoint("BOTTOM", exampleFrame.castFrame, 0, -40)
end