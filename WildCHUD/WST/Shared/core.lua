---@type "WildCHUD Swing Timer"
local addon_name = select(1, ...)
---@class addon_data
local addon_data = select(2, ...)
local L = addon_data.localization.get

--[[==========================================================================================]]--
--[[===================================== INITIALIZATION =====================================]]--
--[[==========================================================================================]]--

local core                  = {}
addon_data.core             = core

local appearance            = addon_data.appearance
local castbar               = addon_data.castbar
local config                = addon_data.config
local druid                 = addon_data.druid
local hunter                = addon_data.hunter
local paladin               = addon_data.paladin
local player                = addon_data.player
local profiles              = addon_data.profiles
local queuing               = addon_data.queuing
local target                = addon_data.target
local utils                 = addon_data.utils
local warrior               = addon_data.warrior

local frame                 = CreateFrame("Frame", addon_name .. "CoreFrame", UIParent)
core.core_frame             = frame

local VERSION               = C_AddOns.GetAddOnMetadata(addon_name, "Version")
local LOAD_MESSAGE          = L"Thank you for installing WildCHUD Swing Timer Version" .. " " .. VERSION .. 
                              " " .. L"by Skad! Use |cFFFFC300/chud swingconfig|r for more options."

---@type ClassFile
local PLAYER_CLASS          = player.class

local settings              = {}
core.default_settings       = {
    one_frame = false,
    welcome_message = true
}

function core.LoadSettings()
    settings = addon_data.settings.core
end

function core.RestoreDefaults()
    for setting, value in pairs(core.default_settings) do
        settings[setting] = value
    end
end

--[[============================================================================================]]--
--[[====================================== LOGIC RELATED =======================================]]--
--[[============================================================================================]]--

frame:RegisterEvent("ADDON_LOADED")

-- WildCHUD 0.2.25: the combat log event is protected during the load screen and in combat.
-- Register it after login, and again when combat ends if needed.
local combatlog_loader = CreateFrame("Frame")
combatlog_loader:RegisterEvent("PLAYER_ENTERING_WORLD")
combatlog_loader:RegisterEvent("PLAYER_REGEN_ENABLED")
combatlog_loader:SetScript("OnEvent", function()
    if core.RegisterCombatLog then core.RegisterCombatLog() end
end)

core.events = {
    "PLAYER_IN_COMBAT_CHANGED",
    "PLAYER_ENTER_COMBAT",
    "PLAYER_LEAVE_COMBAT",
    "PLAYER_LOGIN",
    "PLAYER_STARTED_MOVING",
    "PLAYER_STOPPED_MOVING",
    "PLAYER_TARGET_CHANGED",
    "SPELL_UPDATE_COOLDOWN",
    "SPELLS_CHANGED",
    "START_AUTOREPEAT_SPELL",
    "STOP_AUTOREPEAT_SPELL",
    "UI_ERROR_MESSAGE",
    "UNIT_ATTACK_SPEED",
    "UNIT_INVENTORY_CHANGED",
    "UNIT_SPELLCAST_INTERRUPTED",
    "UNIT_SPELLCAST_FAILED",
    "UNIT_SPELLCAST_FAILED_QUIET",
    "UNIT_SPELLCAST_SENT",
    "UNIT_SPELLCAST_SUCCEEDED",
}

function core.LoadAllSettings()
    profiles.LoadSettings()

    core.LoadSettings()
    player.LoadSettings()
    target.LoadSettings()
    warrior.LoadSettings()
    druid.LoadSettings()
    paladin.LoadSettings()
    hunter.LoadSettings()
    castbar.LoadSettings()
    appearance.LoadSettings()
end

function core.RestoreAllDefaults()
    core.RestoreDefaults()
    player.RestoreDefaults()
    target.RestoreDefaults()
    warrior.RestoreDefaults()
    druid.RestoreDefaults()
    paladin.RestoreDefaults()
    hunter.RestoreDefaults()
    castbar.RestoreDefaults()
    profiles.RestoreDefaults()
    appearance.RestoreDefaults()
end

function core.InitializeAllVisuals()
    player.InitializeVisuals()
    target.InitializeVisuals()
    hunter.InitializeVisuals()
    if PLAYER_CLASS == "WARRIOR" then
        warrior.InitializeVisuals()
    elseif PLAYER_CLASS == "DRUID" then
        druid.InitializeVisuals()
    elseif PLAYER_CLASS == "PALADIN" then
        paladin.InitializeVisuals()
    elseif PLAYER_CLASS == "HUNTER" then
        castbar.InitializeVisuals()
    end
    config.InitializeVisuals()
end

function core.UpdateAllConfigPanelValues()
    profiles.UpdateConfigPanelValues()
    player.UpdateConfigPanelValues()
    target.UpdateConfigPanelValues()
    warrior.UpdateConfigPanelValues()
    druid.UpdateConfigPanelValues()
    paladin.UpdateConfigPanelValues()
    hunter.UpdateConfigPanelValues()
    castbar.UpdateConfigPanelValues()
    appearance.UpdateConfigPanelValues()
end

function core.UpdateAllVisualsOnSettingsChange()
    player.UpdateVisualsOnSettingsChange()
    target.UpdateVisualsOnSettingsChange()
    warrior.UpdateVisualsOnSettingsChange()
    druid.UpdateVisualsOnSettingsChange()
    paladin.UpdateVisualsOnSettingsChange()
    hunter.UpdateVisualsOnSettingsChange()
    castbar.UpdateVisualsOnSettingsChange()
    appearance.UpdateVisualsOnSettingsChange()
end

local CoreFrame_OnUpdate
if PLAYER_CLASS == "HUNTER" then
    CoreFrame_OnUpdate = function(self, elapsed)
        player.OnUpdate(elapsed)
        target.OnUpdate(elapsed)
        hunter.OnUpdate(elapsed)
        castbar.OnUpdate(elapsed)
    end
else
    CoreFrame_OnUpdate = function(self, elapsed)
        player.OnUpdate(elapsed)
        target.OnUpdate(elapsed)
        hunter.OnUpdate(elapsed)
    end
end

function core.RegisterEvents()
    for _, event in ipairs(core.events) do
        if event ~= "COMBAT_LOG_EVENT_UNFILTERED" then
            frame:RegisterEvent(event)
        end
    end
end

local function inCombat()
    if InCombatLockdown and InCombatLockdown() then return true end
    if UnitAffectingCombat and UnitAffectingCombat("player") then return true end
    return false
end

function core.RegisterCombatLog()
    if core.combatlog_registered then return end
    if inCombat() then return end
    local function try()
        return pcall(frame.RegisterEvent, frame, "COMBAT_LOG_EVENT_UNFILTERED")
    end
    if try() then
        core.combatlog_registered = true
        return
    end
    if not core.combatlog_ticker then
        core.combatlog_tries = 0
        core.combatlog_ticker = C_Timer.NewTicker(1, function()
            if core.combatlog_registered or inCombat() then return end
            core.combatlog_tries = (core.combatlog_tries or 0) + 1
            if try() then
                core.combatlog_registered = true
                core.combatlog_ticker:Cancel(); core.combatlog_ticker = nil
            elseif core.combatlog_tries >= 15 then
                core.combatlog_ticker:Cancel(); core.combatlog_ticker = nil
            end
        end)
    end
end

function frame:OnAddonLoaded()
    --WildCHUDSwingDebug = true
    --C_AddOns.LoadAddOn("Blizzard_EventTrace")

    self:UnregisterEvent("ADDON_LOADED")
    self:SetScript("OnUpdate", CoreFrame_OnUpdate)
    core.RegisterEvents()
    C_Timer.After(1, function() core.RegisterCombatLog() end)

    profiles.LoadProfiles()
    core.LoadAllSettings()
    core.InitializeAllVisuals()

    if settings.welcome_message then
        utils.PrintMsg(LOAD_MESSAGE)
    end
end

function frame:ADDON_LOADED(name)
    if name ~= addon_name then return end
    self:OnAddonLoaded()
end

function frame:UNIT_INVENTORY_CHANGED(unitTarget)
    if unitTarget == "player" then
        player.OnInventoryChange()
        if PLAYER_CLASS == "WARRIOR" then
            warrior.OnInventoryChange()
        end
    elseif unitTarget == "target" then
        target.OnInventoryChange()
    end
end

if PLAYER_CLASS == "HUNTER" then
    function frame:UNIT_SPELLCAST_INTERRUPTED(unitTarget, _, spellID)
        if unitTarget == "player" then
            player.OnUnitSpellCastInterrupted(unitTarget, spellID)
            queuing.OnUnitSpellCastInterrupted(unitTarget, spellID)
            hunter.OnUnitSpellCastInterrupted(spellID)
            castbar.OnUnitSpellCastInterrupted(unitTarget, spellID)
        end
    end

    function frame:UNIT_SPELLCAST_SUCCEEDED(unitTarget, _, spellID)
        if unitTarget == "player" then
            player.OnUnitSpellCastSucceeded(unitTarget, spellID)
            queuing.OnUnitSpellCastSucceeded(unitTarget, spellID)
            hunter.OnUnitSpellCastSucceeded(spellID)
            castbar.OnUnitSpellCastSucceeded(unitTarget, spellID)
        end
    end

    function frame:UNIT_SPELLCAST_FAILED(unitTarget, _, spellID)
        if unitTarget == "player" then
            player.OnUnitSpellCastFailed(unitTarget, spellID)
            queuing.OnUnitSpellCastFailed(unitTarget, spellID)
            hunter.OnUnitSpellCastFailed(spellID)
            castbar.OnUnitSpellCastFailed(unitTarget, spellID)
        end
    end

    function frame:UNIT_SPELLCAST_FAILED_QUIET(unitTarget, _, spellID)
        if unitTarget == "player" then
            player.OnUnitSpellCastFailedQuiet(unitTarget, spellID)
            queuing.OnUnitSpellCastFailedQuiet(unitTarget, spellID)
            hunter.OnUnitSpellCastFailedQuiet(spellID)
            castbar.OnUnitSpellCastFailedQuiet(unitTarget, spellID)
        end
    end
else
    function frame:UNIT_SPELLCAST_INTERRUPTED(unitTarget, _, spellID)
        if unitTarget == "player" then
            player.OnUnitSpellCastInterrupted(unitTarget, spellID)
            queuing.OnUnitSpellCastInterrupted(unitTarget, spellID)
            hunter.OnUnitSpellCastInterrupted(spellID)
        end
    end

    function frame:UNIT_SPELLCAST_SUCCEEDED(unitTarget, _, spellID)
        if unitTarget == "player" then
            player.OnUnitSpellCastSucceeded(unitTarget, spellID)
            queuing.OnUnitSpellCastSucceeded(unitTarget, spellID)
            hunter.OnUnitSpellCastSucceeded(spellID)
        end
    end

    function frame:UNIT_SPELLCAST_FAILED(unitTarget, _, spellID)
        if unitTarget == "player" then
            player.OnUnitSpellCastFailed(unitTarget, spellID)
            queuing.OnUnitSpellCastFailed(unitTarget, spellID)
            hunter.OnUnitSpellCastFailed(spellID)
        end
    end

    function frame:UNIT_SPELLCAST_FAILED_QUIET(unitTarget, _, spellID)
        if unitTarget == "player" then
            player.OnUnitSpellCastFailedQuiet(unitTarget, spellID)
            queuing.OnUnitSpellCastFailedQuiet(unitTarget, spellID)
            hunter.OnUnitSpellCastFailedQuiet(spellID)
        end
    end
end

function frame:PLAYER_LOGIN()
    player.OnPlayerLogin()
    if PLAYER_CLASS == "WARRIOR" then
        warrior.OnPlayerLogin()
    elseif PLAYER_CLASS == "PALADIN" then
        paladin.OnPlayerLogin()
    end
end

function frame:PLAYER_IN_COMBAT_CHANGED(inCombat)
    player.OnInCombatChanged(inCombat)
end

function frame:PLAYER_ENTER_COMBAT()
    player.isAttacking = true
end

function frame:PLAYER_LEAVE_COMBAT()
    player.isAttacking = false
end

function frame:PLAYER_STARTED_MOVING()
    player.isMoving = true
end

function frame:PLAYER_STOPPED_MOVING()
    player.isMoving = false
end

function frame:SPELLS_CHANGED()
    if PLAYER_CLASS == "WARRIOR" then
        warrior.OnSpellsChanged()
    end
end

function frame:START_AUTOREPEAT_SPELL()
    hunter.isShooting = true
end

function frame:STOP_AUTOREPEAT_SPELL()
    hunter.isShooting = false
end

function frame:SPELL_UPDATE_COOLDOWN(spellID)
    player.OnSpellUpdateCooldown(spellID)
end

local SWING_ERROR_MESSAGES = {
    [ERR_BADATTACKFACING] = true,
    [ERR_BADATTACKPOS] = true,
}

function frame:UI_ERROR_MESSAGE(_, message)
    if SWING_ERROR_MESSAGES[message] then
        player.OnUiErrorMessage()
    end
end

function frame:UNIT_ATTACK_SPEED(unitTarget)
    if unitTarget == "player" then
        player.OnAttackSpeedChanged()
        if PLAYER_CLASS == "WARRIOR" then
            warrior.OnAttackSpeedChanged()
        elseif PLAYER_CLASS == "PALADIN" then
            paladin.OnAttackSpeedChanged()
        end
    elseif unitTarget == "target" then
        target.OnAttackSpeedChanged()
    end
end

frame:SetScript("OnEvent", function(self, event, ...)
    local handler = self[event]
    if handler then
        handler(self, ...)
    end
end)

WildCHUD_SwingOptionsClick = function()
    if config.OpenOptions then config.OpenOptions(1) end
end
