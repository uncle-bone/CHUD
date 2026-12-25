if not _G.WildCHUDCastbars then _G.WildCHUDCastbars = {} end
local WildCHUDCastbars = _G.WildCHUDCastbars
-- WildCHUDCastbarFocus Focus Cast Bar
local function GetConfig()
    local WildCHUDCastbars = _G.WildCHUDCastbars
    return (WildCHUDCastbars and WildCHUDCastbars.db and WildCHUDCastbars.db.profile and WildCHUDCastbars.db.profile.focus)
        or FocusSaves
        or {}
end

local WildCHUDCastbarFocus
local AceAddon = _G.LibStub and _G.LibStub("AceAddon-3.0", true)
if AceAddon then
    WildCHUDCastbarFocus = AceAddon:NewAddon("WildCHUDCastbarFocus")
else
    WildCHUDCastbarFocus = {}
end

local ADDON_NAME = ...

local function SaveConfig() end -- no-op: AceDB handles saving

function WildCHUDCastbarFocus:GetCastBar()
    if self.castBar then return self.castBar end
    local cfg = GetConfig()
    local anchor = UIParent
    local bar = CreateFrame("Frame", "WildCHUD_FocusCastBar", anchor, "BackdropTemplate")
    bar:SetFrameStrata("MEDIUM")
    bar:SetHeight(cfg.height)
    bar:SetWidth(cfg.width)
    bar:SetPoint(cfg.anchorPoint, anchor, cfg.anchorPoint, cfg.offsetX, cfg.offsetY)
    bar:SetBackdrop({
        edgeFile = "Interface\\Buttons\\WHITE8x8",
        edgeSize = 1,
        bgFile = nil,
        insets = { left = 0, right = 0, top = 0, bottom = 0 }
    })
    bar:SetBackdropBorderColor(0,0,0,1)
    bar.status = CreateFrame("StatusBar", nil, bar)
    bar.status:SetPoint("TOPLEFT", bar, "TOPLEFT", 1, -1)
    bar.status:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", -1, 1)
    bar.status:SetStatusBarTexture(cfg.texture)
    bar.bg = bar.status:CreateTexture(nil, "BACKGROUND")
    bar.bg:SetAllPoints()
    bar.bg:SetColorTexture(unpack(cfg.bgColor))
    bar.iconFrame = CreateFrame("Frame", nil, bar, "BackdropTemplate")
    bar.iconFrame:SetSize(cfg.iconSize, cfg.iconSize)
    local iconX = cfg.iconOffsetX or 0
    local iconY = cfg.iconOffsetY or 0
    bar.iconFrame:SetPoint("RIGHT", bar, "LEFT", -4 + iconX, iconY)
    bar.iconFrame:SetBackdrop({
        edgeFile = "Interface\\Buttons\\WHITE8x8",
        edgeSize = 1,
        bgFile = nil,
        insets = { left = 0, right = 0, top = 0, bottom = 0 }
    })
    bar.iconFrame:SetBackdropBorderColor(0,0,0,1)
    bar.icon = bar.iconFrame:CreateTexture(nil, "ARTWORK")
    bar.icon:SetAllPoints()
    bar.icon:SetTexCoord(0.06, 0.94, 0.06, 0.94)
    -- non-interruptible shield (shown/hidden by the interrupt colour code)
    bar.pcbShield = bar.iconFrame:CreateTexture(nil, "OVERLAY", nil, 7)
    if not (bar.pcbShield.SetAtlas and bar.pcbShield:SetAtlas("nameplates-InterruptShield")) then
        bar.pcbShield:SetTexture("Interface\\CastingBar\\UI-CastingBar-Small-Shield")
    end
    bar.pcbShield:SetSize(14, 16)
    bar.pcbShield:SetPoint("CENTER", bar.iconFrame, "BOTTOMLEFT", 2, 2)
    bar.pcbShield:SetAlpha(0)
    bar.spellName = bar.status:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    bar.spellName:SetJustifyH("LEFT")
    bar.spellName:SetPoint("LEFT", bar.status, "LEFT", 4, 0)
    bar.spellName:SetFont(GameFontHighlightSmall:GetFont(), cfg.textSize, "OUTLINE")
    bar.spellName:SetShadowOffset(0, 0)
    bar.timeText = bar.status:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    bar.timeText:SetJustifyH("RIGHT")
    bar.timeText:SetPoint("RIGHT", bar.status, "RIGHT", -4, 0)
    bar.timeText:SetFont(GameFontHighlightSmall:GetFont(), cfg.textSize, "OUTLINE")
    bar.timeText:SetShadowOffset(0, 0)


    bar:Hide()
    bar.empoweredStages = {}
    self.castBar = bar
    if _G.WildCHUD_RegisterCastbarFrame then _G.WildCHUD_RegisterCastbarFrame(bar) end
    return bar
end

function WildCHUDCastbarFocus:UpdateCastBarLayout()
    local cfg = GetConfig()
    if self.castBar then
        self.castBar:SetWidth(cfg.width)
        self.castBar:SetHeight(cfg.height)
        WildCHUDCastbar_LayoutIcon(self.castBar, cfg, cfg.iconGap or 4)
        self.castBar.iconFrame:SetShown(cfg.showCastIcon ~= false)
        if self.castBar.spellName and self.castBar.timeText then
            self.castBar.spellName:ClearAllPoints()
            self.castBar.spellName:SetPoint("LEFT", self.castBar.status, "LEFT", 4 + (cfg.castNameOffsetX or 0), cfg.castNameOffsetY or 0)
            if cfg.truncateName then
                self.castBar.spellName:SetPoint("RIGHT", self.castBar.timeText, "LEFT", -4, 0)
                self.castBar.spellName:SetWordWrap(false)
            end
        end
        if cfg.texture then
            self.castBar.status:SetStatusBarTexture(cfg.texture)
        end
        self.castBar:ClearAllPoints()
        self.castBar:SetPoint(cfg.anchorPoint, UIParent, cfg.anchorPoint, cfg.offsetX, cfg.offsetY)
    end
end

-- Apply interruptible color and label to the focus cast bar
-- NEVER do Lua boolean test on notInterruptible — it is a secret value from UnitCastingInfo/UnitChannelInfo.
-- WildCHUDCastbar_Compat.Pick(secretBool, trueVal, falseVal) handles it in C safely.
-- "Important" casts (C_Spell.IsSpellImportant: e.g. lethal if not interrupted)
-- get their own colour while they CAN be interrupted. The answer may be a
-- hidden (secret) yes/no, so it only ever goes through WildCHUDCastbar_Compat.Pick.
local function IsImportantCast(spellID)
    if spellID == nil or not (C_Spell and C_Spell.IsSpellImportant) then return nil end
    local ok, imp = pcall(C_Spell.IsSpellImportant, spellID)
    if ok then return imp end
    return nil
end

local function ApplyFocusInterruptColor(bar, notInterruptible, spellID)
    local cfg = GetConfig()
    local castColor = cfg.castBarColor or {0, 1, 0, 1}
    local protColor = cfg.castBarProtectedColor or {1, 0.5, 0, 1}
    if spellID ~= nil then bar._pcbSpellID = spellID end
    local imp = nil
    if cfg.highlightImportant ~= false then imp = IsImportantCast(spellID or bar._pcbSpellID) end
    -- notInterruptible=true → protColor, notInterruptible=false → castColor
    local r = WildCHUDCastbar_Compat.Pick(notInterruptible, protColor[1], castColor[1])
    local g = WildCHUDCastbar_Compat.Pick(notInterruptible, protColor[2], castColor[2])
    local b = WildCHUDCastbar_Compat.Pick(notInterruptible, protColor[3], castColor[3])
    local a = WildCHUDCastbar_Compat.Pick(notInterruptible, protColor[4] or 1, castColor[4] or 1)
    if imp ~= nil then
        local impColor = cfg.castBarImportantColor or {1, 0.1, 0.9, 1}
        local ok, ir, ig, ib, ia = pcall(function()
            return WildCHUDCastbar_Compat.Pick(imp, WildCHUDCastbar_Compat.Pick(notInterruptible, protColor[1], impColor[1]), r),
                   WildCHUDCastbar_Compat.Pick(imp, WildCHUDCastbar_Compat.Pick(notInterruptible, protColor[2], impColor[2]), g),
                   WildCHUDCastbar_Compat.Pick(imp, WildCHUDCastbar_Compat.Pick(notInterruptible, protColor[3], impColor[3]), b),
                   WildCHUDCastbar_Compat.Pick(imp, WildCHUDCastbar_Compat.Pick(notInterruptible, protColor[4] or 1, impColor[4] or 1), a)
        end)
        if ok then r, g, b, a = ir, ig, ib, ia end
    end
    bar.status:SetStatusBarColor(r, g, b, a)
    -- shield on casts you cannot kick (alpha picked secret-safely)
    if bar.pcbShield then
        local feat = WildCHUDCastbars.db and WildCHUDCastbars.db.profile and WildCHUDCastbars.db.profile.features
        if feat and feat.shield == false then
            bar.pcbShield:Hide()
        else
            bar.pcbShield:Show()
            pcall(bar.pcbShield.SetAlpha, bar.pcbShield, WildCHUDCastbar_Compat.Pick(notInterruptible, 1, 0))
        end
    end
end

-- Focus bar OnUpdate progress driver.
-- Uses durationObject methods (UCB technique).
-- NEVER do Lua arithmetic or comparison on durationObject values — they are secret numbers.
-- Pass directly to C API (SetValue, SetMinMaxValues) which handles secret values in C.
-- Bar hiding is done via _pendingHide flag processed by the poll frame (clean context).
local function WildCHUDCastbarFocus_OnUpdate(self, elapsed)
    local dur = self.durationObject
    if not dur then return end
    local status = self.status
    if not status then return end
    local total     = dur:GetTotalDuration()
    local remaining = dur:GetRemainingDuration()
    local elapsed_t = dur:GetElapsedDuration()
    -- Use explicit if/else on the clean isChannel bool.
    -- The ternary 'self.isChannel and remaining or elapsed_t' would test 'remaining'
    -- for truthiness when isChannel=true — that crashes on a secret number.
    local value
    if self.isChannel then
        value = remaining
    else
        value = elapsed_t
    end
    WildCHUDCastbar_TimerFill(self, status, dur, total, value)
    if self.timeText then
        local fmt = GetConfig().timerFormat or "remaining"
        if fmt == "none" then
            self.timeText:SetText("")
        elseif fmt == "both" then
            self.timeText:SetFormattedText("%.1f/%.1f", remaining, total)
        else
            self.timeText:SetFormattedText("%.1f", remaining)
        end
    end
end

-- Direct event-driven handlers for focus unit
-- NOTE: UnitCastingInfo/UnitChannelInfo are NOT called here.
-- The poll frame below calls UnitCastingInfo from a clean OnUpdate context
-- to avoid taint from event dispatch when Blizzard frames process the same events
-- using secretwrap CastingBarType values.

function WildCHUDCastbarFocus:OnFocusSpellcastStop(unit, castGUID, spellID)
    if unit ~= "focus" then return end
    if not self.castBar then return end
    self.castBar._pendingHide  = true  -- poll frame hides from clean context
    self.castBar._pollCastID   = nil
    self.castBar.durationObject = nil
end

function WildCHUDCastbarFocus:OnFocusSpellcastFailed(unit, castGUID, spellID)
    if unit ~= "focus" then return end
    if not self.castBar then return end
    self.castBar._pendingHide  = true
    self.castBar._pollCastID   = nil
    self.castBar.durationObject = nil
end

function WildCHUDCastbarFocus:OnFocusSpellcastInterrupted(unit, castGUID, spellID)
    self:OnFocusSpellcastFailed(unit, castGUID, spellID)
end

function WildCHUDCastbarFocus:OnFocusSpellcastChannelStop(unit, castGUID, spellID)
    if unit ~= "focus" then return end
    if not self.castBar then return end
    self.castBar._pendingHide  = true
    self.castBar._pollCastID   = nil
    self.castBar.durationObject = nil
end

local function InitializeFocusEmpoweredStages(bar)
    if not bar or not bar.isEmpowered or not bar.numStages or bar.numStages <= 0 then return end
    bar.empoweredSegments = bar.empoweredSegments or {}
    local status = bar.status
    if not status then return end
    C_Timer.After(0, function()
        if not status:IsVisible() then
            C_Timer.After(0.05, function() InitializeFocusEmpoweredStages(bar) end)
            return
        end
        local num = bar.numStages
        local width = status:GetWidth() or 1
        for i = 1, num - 1 do
            local seg = bar.empoweredSegments[i]
            if not seg then
                seg = status:CreateTexture(nil, "OVERLAY")
                seg:SetWidth(2)
                seg:SetColorTexture(1, 1, 1, 0.6)
                seg:SetPoint("TOP",    status, "TOP")
                seg:SetPoint("BOTTOM", status, "BOTTOM")
                bar.empoweredSegments[i] = seg
            end
            local x = (status:GetWidth() or width) * (i / num)
            seg:ClearAllPoints()
            seg:SetPoint("LEFT", status, "LEFT", x, 0)
            seg:Show()
        end
        for i = num, #bar.empoweredSegments do
            if bar.empoweredSegments[i] then bar.empoweredSegments[i]:Hide() end
        end
    end)
end

function WildCHUDCastbarFocus:OnFocusSpellcastEmpowerStart(unit, castGUID, spellID)
    local cfg = GetConfig()
    if not cfg.enabled or unit ~= "focus" then return end
    local bar = self:GetCastBar()
    bar._pendingHide = nil  -- cancel any pending hide from a prior stop event
    self:UpdateCastBarLayout()
    local name, _, texture, _, _, _, empowerNotInterruptible, _, _, numStages = UnitChannelInfo("focus")
    if spellID and C_Spell and C_Spell.GetSpellEmpowerInfo then
        local empowerInfo = C_Spell.GetSpellEmpowerInfo(spellID)
        if empowerInfo and empowerInfo.numStages and empowerInfo.numStages > 0 then
            numStages = empowerInfo.numStages
        end
    end
    if not name and spellID and C_Spell and C_Spell.GetSpellInfo then
        local spellInfo = C_Spell.GetSpellInfo(spellID)
        if spellInfo then
            name    = spellInfo.name
            texture = spellInfo.iconID or 136243
        end
    end
    if not name    then name    = "Empowered Cast" end
    if not texture then texture = 136243 end
    local durationObject = WildCHUDCastbar_Compat.EmpoweredChannelDuration("focus")
    if bar.empoweredStages   then for _, s in ipairs(bar.empoweredStages)   do s:Hide() end end
    if bar.empoweredSegments then for _, s in ipairs(bar.empoweredSegments) do s:Hide() end end
    bar.isEmpowered    = true
    bar.numStages      = numStages or 3
    bar.castGUID       = castGUID
    bar.isChannel      = false
    WildCHUDCastbars:HideOtherChannelTicks(bar)
    bar._pollCastID    = castGUID or "empower"
    bar.durationObject = durationObject
    bar.icon:SetTexture(texture)
    bar.spellName:SetText(name)
    local font = GameFontHighlightSmall:GetFont()
    bar.spellName:SetFont(font, cfg.textSize or 12, "OUTLINE")
    bar.spellName:SetShadowOffset(0, 0)
    if bar.timeText then
        bar.timeText:SetFont(font, cfg.textSize or 12, "OUTLINE")
        bar.timeText:SetShadowOffset(0, 0)
    end
    ApplyFocusInterruptColor(bar, empowerNotInterruptible)
    C_Timer.After(0.01, function()
        if bar.isEmpowered and bar.numStages > 0 then
            InitializeFocusEmpoweredStages(bar)
        end
    end)
    bar:SetScript("OnUpdate", WildCHUDCastbarFocus_OnUpdate)
    bar:Show()
end

function WildCHUDCastbarFocus:OnFocusSpellcastEmpowerUpdate(unit, castGUID, spellID)
    if not self.castBar then return end
    if self.castBar.castGUID and castGUID and castGUID ~= self.castBar.castGUID then return end
    local bar = self.castBar
    local durationObject = WildCHUDCastbar_Compat.EmpoweredChannelDuration("focus")
    if durationObject then bar.durationObject = durationObject end
    local _, _, _, _, _, _, _, _, _, numStages = UnitChannelInfo("focus")
    if spellID and C_Spell and C_Spell.GetSpellEmpowerInfo then
        local empowerInfo = C_Spell.GetSpellEmpowerInfo(spellID)
        if empowerInfo and empowerInfo.numStages and empowerInfo.numStages > 0 then
            numStages = empowerInfo.numStages
        end
    end
    if numStages and numStages ~= bar.numStages then
        bar.numStages = numStages
        InitializeFocusEmpoweredStages(bar)
    end
end

-- Poll frame: detects focus casts in clean OnUpdate context.
-- UnitCastingInfo/UnitChannelInfo must be called from here, never from event handlers,
-- because Blizzard frames process the same events with secretwrap CastingBarType
-- values which taints the event dispatch.
local focusPollFrame = CreateFrame("Frame")
focusPollFrame._timer = 0
focusPollFrame:SetScript("OnUpdate", function(self, elapsed)
    self._timer = self._timer + elapsed
    if self._timer < 0.05 then return end  -- poll at ~20 Hz
    self._timer = 0

    local cfg = GetConfig()
    if cfg.showChannelTicks == false and WildCHUDCastbarFocus.castBar then
        WildCHUDCastbars:HideOtherChannelTicks(WildCHUDCastbarFocus.castBar)
    end
    -- CPU: nothing to watch -> stop polling until an event wakes us
    if not UnitExists("focus") and not (WildCHUDCastbarFocus.castBar and WildCHUDCastbarFocus.castBar:IsShown()) then
        self:Hide()
        return
    end
    if not cfg or not cfg.enabled then
        local bar = WildCHUDCastbarFocus.castBar
        if bar and bar:IsShown() then
            bar:SetScript("OnUpdate", nil)
            bar:Hide()
            bar._pollCastID    = nil
            bar.durationObject = nil
        end
        return
    end

    -- Don't interfere while the options preview is running
    if WildCHUDCastbarFocus.focusPreviewActive then return end

    -- Process pending hide (set by event handlers which may run in tainted context).
    -- Calling Hide/SetScript from here (clean poll-frame OnUpdate) keeps the bar un-tainted.
    local bar0 = WildCHUDCastbarFocus.castBar
    if bar0 and bar0._pendingHide then
        bar0._pendingHide = nil
        bar0:SetScript("OnUpdate", nil)
        bar0:Hide()
        -- Fall through to detect new cast immediately
    end

    -- Check regular cast.
    -- castID from UnitCastingInfo is a SECRET STRING in WoW 12.0.5 — never store or compare it.
    -- Use UnitCastingDuration (UCB technique): never do Lua arithmetic on startTimeMS/endTimeMS.
    -- Detect new cast by bar state (not shown, or was showing a channel) same as channel detection.
    local name, _, texture, _, _, _, _, notInterruptible, castSpellID = UnitCastingInfo("focus")
    if name then
        local durationObject = WildCHUDCastbar_Compat.CastingDuration("focus")
        if durationObject then
            local bar = WildCHUDCastbarFocus:GetCastBar()
            -- New cast when bar isn't already showing a regular cast
            if not bar:IsShown() or bar.isChannel then
                WildCHUDCastbarFocus:UpdateCastBarLayout()
                if bar.empoweredStages   then for _, s in ipairs(bar.empoweredStages)   do s:Hide() end end
                if bar.empoweredSegments then for _, s in ipairs(bar.empoweredSegments) do s:Hide() end end
                bar.isChannel      = false
                bar.isEmpowered    = false
                bar.durationObject = durationObject
                bar.icon:SetTexture(texture)
                WildCHUDCastbar_Compat.SetCastName(bar, name, "focus", (WildCHUDCastbars.db.profile.focus.showCastTarget ~= false))
                ApplyFocusInterruptColor(bar, notInterruptible, castSpellID)
                WildCHUDCastbars:HideOtherChannelTicks(bar)
                bar:SetScript("OnUpdate", WildCHUDCastbarFocus_OnUpdate)
                bar:Show()
            else
                bar.durationObject = durationObject  -- refresh each frame
                WildCHUDCastbar_Compat.RefreshCastTarget(bar, "focus", (WildCHUDCastbars.db.profile.focus.showCastTarget ~= false))
            end
            return
        end
    end

    -- Check channel.
    -- IMPORTANT: UnitChannelInfo position 7 is notInterruptible (secret boolean), NOT a castID.
    -- Never store or compare it. Detect new channels by bar visibility instead.
    local chanName, _, chanTexture, _, _, _, chanNotInt, chanSpellID = UnitChannelInfo("focus")
    if chanName then
        local durationObject = WildCHUDCastbar_Compat.ChannelDuration("focus")
        if durationObject then
            local bar = WildCHUDCastbarFocus:GetCastBar()
            -- Empowered casts are reported by UnitChannelInfo too.  If we're already
            -- tracking one, just refresh the durationObject and leave isChannel/isEmpowered
            -- alone — overwriting them would switch the bar to drain mode and hide stages.
            if bar:IsShown() and bar.isEmpowered then
                local empDur = WildCHUDCastbar_Compat.EmpoweredChannelDuration("focus") or durationObject
                bar.durationObject = empDur
                return
            end
            -- New channel when bar isn't showing as a channel (STOP event sets _pendingHide)
            if not bar:IsShown() or not bar.isChannel then
                WildCHUDCastbarFocus:UpdateCastBarLayout()
                if bar.empoweredStages   then for _, s in ipairs(bar.empoweredStages)   do s:Hide() end end
                if bar.empoweredSegments then for _, s in ipairs(bar.empoweredSegments) do s:Hide() end end
                bar.isChannel      = true
                bar.isEmpowered    = false
                bar._pollCastID    = "channel"  -- clean string marker
                bar.durationObject = durationObject
                bar.icon:SetTexture(chanTexture)
                WildCHUDCastbar_Compat.SetCastName(bar, chanName, "focus", (WildCHUDCastbars.db.profile.focus.showCastTarget ~= false))
                ApplyFocusInterruptColor(bar, chanNotInt, chanSpellID)
                WildCHUDCastbars:ShowOtherChannelTicks(bar, chanSpellID, WildCHUDCastbars.db.profile.focus)
                bar:SetScript("OnUpdate", WildCHUDCastbarFocus_OnUpdate)
                bar:Show()
            else
                bar.durationObject = durationObject  -- refresh each frame
                WildCHUDCastbar_Compat.RefreshCastTarget(bar, "focus", (WildCHUDCastbars.db.profile.focus.showCastTarget ~= false))
            end
            return
        end
    end

    -- Not casting — hide bar
    local bar = WildCHUDCastbarFocus.castBar
    if bar and bar:IsShown() then
        bar:SetScript("OnUpdate", nil)
        bar:Hide()
        bar._pollCastID    = nil
        bar.durationObject = nil
    end
    -- CPU: go to sleep until the next focus cast / focus change wakes the poll
    self:Hide()
end)

-- Event frame: handles stop/fail/interrupt events (no UnitCastingInfo calls here)
local focusCastEventFrame = CreateFrame("Frame")
-- CPU: only this unit's casts wake the handler (was: every unit in the game).
-- START / CHANNEL_START etc. only wake the sleeping poll frame; UnitCastingInfo
-- is still read from the poll frame's clean OnUpdate, never from the event.
for _, ev in ipairs({
    "UNIT_SPELLCAST_STOP",
    "UNIT_SPELLCAST_FAILED",
    "UNIT_SPELLCAST_INTERRUPTED",
    "UNIT_SPELLCAST_CHANNEL_STOP",
    "UNIT_SPELLCAST_EMPOWER_START",
    "UNIT_SPELLCAST_EMPOWER_UPDATE",
    "UNIT_SPELLCAST_EMPOWER_STOP",
    "UNIT_SPELLCAST_INTERRUPTIBLE",
    "UNIT_SPELLCAST_NOT_INTERRUPTIBLE",
    "UNIT_SPELLCAST_START",
    "UNIT_SPELLCAST_CHANNEL_START",
    "UNIT_SPELLCAST_CHANNEL_UPDATE",
    "UNIT_SPELLCAST_DELAYED",
}) do WildCHUDCastbar_Compat.RegisterUnitEvent(focusCastEventFrame, ev, "focus") end
focusCastEventFrame:RegisterEvent("PLAYER_FOCUS_CHANGED")
focusCastEventFrame:SetScript("OnEvent", function(self, event, unit, castGUID, spellID)
    focusPollFrame:Show()   -- wake the poll frame (it sleeps while idle)
    if event == "UNIT_SPELLCAST_START" or event == "UNIT_SPELLCAST_CHANNEL_START"
        or event == "UNIT_SPELLCAST_CHANNEL_UPDATE" or event == "UNIT_SPELLCAST_DELAYED" then
        return
    end
    if event == "PLAYER_FOCUS_CHANGED" then
        if WildCHUDCastbarFocus.castBar then
            WildCHUDCastbarFocus.castBar._pendingHide  = true
            WildCHUDCastbarFocus.castBar._pollCastID   = nil
            WildCHUDCastbarFocus.castBar.durationObject = nil
        end
    elseif event == "UNIT_SPELLCAST_INTERRUPTIBLE" or event == "UNIT_SPELLCAST_NOT_INTERRUPTIBLE" then
        if unit ~= "focus" then return end
        if not WildCHUDCastbarFocus.castBar or not WildCHUDCastbarFocus.castBar:IsShown() then return end
        ApplyFocusInterruptColor(WildCHUDCastbarFocus.castBar, event == "UNIT_SPELLCAST_NOT_INTERRUPTIBLE")
    elseif event == "UNIT_SPELLCAST_STOP"         then WildCHUDCastbarFocus:OnFocusSpellcastStop(unit, castGUID, spellID)
    elseif event == "UNIT_SPELLCAST_FAILED"       then WildCHUDCastbarFocus:OnFocusSpellcastFailed(unit, castGUID, spellID)
    elseif event == "UNIT_SPELLCAST_INTERRUPTED"  then WildCHUDCastbarFocus:OnFocusSpellcastInterrupted(unit, castGUID, spellID)
    elseif event == "UNIT_SPELLCAST_CHANNEL_STOP" then WildCHUDCastbarFocus:OnFocusSpellcastChannelStop(unit, castGUID, spellID)
    elseif event == "UNIT_SPELLCAST_EMPOWER_START"  then WildCHUDCastbarFocus:OnFocusSpellcastEmpowerStart(unit, castGUID, spellID)
    elseif event == "UNIT_SPELLCAST_EMPOWER_UPDATE" then WildCHUDCastbarFocus:OnFocusSpellcastEmpowerUpdate(unit, castGUID, spellID)
    elseif event == "UNIT_SPELLCAST_EMPOWER_STOP"   then WildCHUDCastbarFocus:OnFocusSpellcastStop(unit, castGUID, spellID)
    end
end)

-- _focusStopFrame is now redundant (focusCastEventFrame handles stop/fail and sets _pendingHide)
local _focusStopFrame_UNUSED = nil

-- Expose API (focus bar config now lives in WildCHUDCastbars.db.profile.focus via /chud castconfig)
_G["WildCHUDCastbarFocus"] = WildCHUDCastbarFocus
_G[ADDON_NAME .. "_FocusCastBar"] = WildCHUDCastbarFocus

-- Preview Focus Cast Bar Logic
function WildCHUDCastbarFocus:ShowFocusPreviewCastBar()
    if self.focusPreviewActive then return end
    self.focusPreviewActive = true
    local bar = self:GetCastBar()
    self:UpdateCastBarLayout()
    bar:Show()
    bar.spellName:SetText("Focus Preview")
    bar.status:SetMinMaxValues(0, 60)
    bar.status:SetValue(0)
    bar.timeText:SetText("60.0")
    bar.icon:SetTexture(134400) -- Generic spell icon
    bar.previewTimer = 0
    bar:SetScript("OnUpdate", function(self, elapsed)
        self.previewTimer = (self.previewTimer or 0) + elapsed
        self.status:SetValue(self.previewTimer)
        self.timeText:SetText(string.format("%.1f", 60 - self.previewTimer))
        if self.previewTimer >= 60 then
            WildCHUDCastbarFocus:HideFocusPreviewCastBar()
        end
    end)
end

function WildCHUDCastbarFocus:HideFocusPreviewCastBar()
    if not self.focusPreviewActive then return end
    self.focusPreviewActive = false
    local bar = self:GetCastBar()
    bar:SetScript("OnUpdate", nil)
    bar:Hide()
end
