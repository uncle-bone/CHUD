-- Cast icon size and place (shared by the player, target, focus and pet bars).
-- Width and height are separate (like the retail version); "Match bar height"
-- makes the icon exactly as tall as the bar so the borders line up. The icon
-- sits right against the bar, vertically centred, its border on the bar's.
function WildCHUDCastbar_IconSize(cfg)
    local base = cfg.iconSize or 18
    local w = cfg.iconWidth or base
    local h = cfg.iconHeight or base
    if cfg.iconMatchHeight then
        h = cfg.height or h
        if not cfg.iconWidth then w = h end
    end
    return w, h
end
function WildCHUDCastbar_LayoutIcon(bar, cfg, gap)
    local f = bar and bar.iconFrame
    if not f then return end
    local w, h = WildCHUDCastbar_IconSize(cfg)
    f:SetSize(w, h)
    -- crop the picture to the frame's shape (no stretched icons)
    if bar.icon then
        local l, r, t, b = 0.06, 0.94, 0.06, 0.94
        if w > h then
            local k = (1 - h / w) * 0.44
            t, b = 0.06 + k, 0.94 - k
        elseif h > w then
            local k = (1 - w / h) * 0.44
            l, r = 0.06 + k, 0.94 - k
        end
        bar.icon:SetTexCoord(l, r, t, b)
    end
    local x, y = cfg.iconOffsetX or 0, cfg.iconOffsetY or 0
    gap = gap or -1   -- -1: the two 1px borders overlap into one
    f:ClearAllPoints()
    if cfg.iconSide == "right" then
        f:SetPoint("LEFT", bar, "RIGHT", gap + x, y)
    else
        f:SetPoint("RIGHT", bar, "LEFT", -gap + x, y)
    end
end

-- ------------------------------------------------------------------
-- Essential / Utility cooldown rows: where the icons really are on screen.
-- Works with Blizzard's own Cooldown Manager layout and with addons that
-- re-lay it out (CCM), at any Icon Size %. Returns UIParent units:
-- left, right, bottom, top of the icons, or nil if the row isn't visible.
-- While Edit Mode is open (sample icons) the last measure is kept.
-- ------------------------------------------------------------------
local VIEWER_NAMES = { essential = "EssentialCooldownViewer", utility = "UtilityCooldownViewer" }
local _pcbRowCache = {}
local function WildCHUDCastbar_Num(v)
    if v == nil or (issecretvalue and issecretvalue(v)) or type(v) ~= "number" then return nil end
    return v
end
local function WildCHUDCastbar_InEditMode()
    return EditModeManagerFrame and EditModeManagerFrame.IsEditModeActive
        and EditModeManagerFrame:IsEditModeActive() or false
end
function WildCHUDCastbar_MeasureRow(which)
    local name = VIEWER_NAMES[which]
    local v = name and _G[name]
    if not v then return nil end
    if WildCHUDCastbar_InEditMode() or not v:IsVisible() then
        local c = _pcbRowCache[which]
        if c then return c[1], c[2], c[3], c[4] end
        return nil
    end
    local uiS = UIParent:GetEffectiveScale()
    local L, R, B, T
    local function add(c)
        if not c or c == v.Selection or not c:IsShown() then return end
        local ok, l, r, b, t, sc = pcall(function()
            return c:GetLeft(), c:GetRight(), c:GetBottom(), c:GetTop(), c:GetEffectiveScale()
        end)
        l, r, b, t, sc = WildCHUDCastbar_Num(l), WildCHUDCastbar_Num(r), WildCHUDCastbar_Num(b), WildCHUDCastbar_Num(t), WildCHUDCastbar_Num(sc)
        if not (ok and l and r and b and t and sc) then return end
        local k = sc / uiS
        l, r, b, t = l * k, r * k, b * k, t * k
        if not L or l < L then L = l end
        if not R or r > R then R = r end
        if not B or b < B then B = b end
        if not T or t > T then T = t end
    end
    local pool = v.itemFramePool
    if pool and pool.EnumerateActive then
        for c in pool:EnumerateActive() do add(c) end
    else
        local kids = { v:GetChildren() }
        for i = 1, #kids do
            local c = kids[i]
            if c.Icon or c.icon or c.Cooldown then add(c) end
        end
    end
    if not (L and R) or R - L <= 1 then
        local c = _pcbRowCache[which]
        if c then return c[1], c[2], c[3], c[4] end
        return nil
    end
    _pcbRowCache[which] = { L, R, B, T }
    return L, R, B, T
end

-- One re-layout per frame, however many times the rows change.
local _pcbRelayoutPending = false
local function WildCHUDCastbar_QueueRelayout()
    if _pcbRelayoutPending then return end
    _pcbRelayoutPending = true
    C_Timer.After(0, function()
        _pcbRelayoutPending = false
        local pcb = _G.WildCHUDCastbars
        local cfg = pcb and pcb.db and pcb.db.profile
        if not cfg then return end
        local sync = cfg.widthSyncMode or "set"
        local anch = cfg.anchorTo or "screen"
        if (sync ~= "set" or anch ~= "screen") and pcb.castBar and pcb.UpdateCastBarLayout then
            pcb:UpdateCastBarLayout()
        end
    end)
end
WildCHUDCastbar_QueueRelayoutForRows = WildCHUDCastbar_QueueRelayout

-- ------------------------------------------------------------------
-- Timer fill for target / focus / pet bars (WoW Forever 12.x): the bar fills
-- itself from the cast's duration object (StatusBar:SetTimerDuration) - no
-- per-frame math, and it works when the game hides the cast's times (secret).
-- The duration is re-applied at most 5x a second (pushback), and fresh when
-- the bar was hidden (a new cast). Older clients: plain SetValue.
-- ------------------------------------------------------------------
local TIMER_DIR = Enum and Enum.StatusBarTimerDirection
local TIMER_INTERP = Enum and Enum.StatusBarInterpolation
function WildCHUDCastbar_TimerFill(bar, status, dur, total, value)
    if status.SetTimerDuration and TIMER_DIR and TIMER_INTERP then
        if not bar._pcbTimerHooked then
            bar._pcbTimerHooked = true
            bar:HookScript("OnHide", function(b) b._timerDur, b._timerAt = nil, nil end)
        end
        local now = GetTime()
        if bar._timerDur == nil or bar._timerChan ~= bar.isChannel
            or (bar._timerDur ~= dur and now - (bar._timerAt or 0) > 0.2) then
            local dir = bar.isChannel and TIMER_DIR.RemainingTime or TIMER_DIR.ElapsedTime
            local ok = pcall(status.SetTimerDuration, status, dur, TIMER_INTERP.Immediate, dir)
            if ok then
                bar._timerDur, bar._timerAt, bar._timerChan = dur, now, bar.isChannel
                return
            end
        else
            return
        end
    end
    status:SetMinMaxValues(0, total)
    status:SetValue(value)
end

local function HookExternalCooldownViewers()
    -- hooksecurefunc only: hooking scripts on Blizzard's viewers can taint them.
    for _, name in pairs(VIEWER_NAMES) do
        local f = _G[name]
        if f and not f.__pcbWidthHooked then
            f.__pcbWidthHooked = true
            for _, m in ipairs({ "SetSize", "SetWidth", "SetHeight", "SetPoint", "Layout", "Show", "Hide" }) do
                if type(f[m]) == "function" then hooksecurefunc(f, m, WildCHUDCastbar_QueueRelayout) end
            end
        end
    end
end
do
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("PLAYER_ENTERING_WORLD")
    ev:RegisterEvent("PLAYER_REGEN_ENABLED")
    ev:SetScript("OnEvent", function()
        HookExternalCooldownViewers()
        WildCHUDCastbar_QueueRelayout()
        C_Timer.After(0.5, WildCHUDCastbar_QueueRelayout)
        C_Timer.After(1.5, WildCHUDCastbar_QueueRelayout)
    end)
    if EditModeManagerFrame and EditModeManagerFrame.ExitEditMode then
        hooksecurefunc(EditModeManagerFrame, "ExitEditMode", function() C_Timer.After(0.05, WildCHUDCastbar_QueueRelayout) end)
    end
end
HookExternalCooldownViewers()
local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function()
    HookExternalCooldownViewers()
end)
local function RegisterPlayerLoginUpdate()
    local f = CreateFrame("Frame")
    f:RegisterEvent("PLAYER_LOGIN")
    f:SetScript("OnEvent", function()
        if WildCHUDCastbars and WildCHUDCastbars.UpdateCastBarLayout then
            WildCHUDCastbars:UpdateCastBarLayout()
        end
    end)
end
RegisterPlayerLoginUpdate()
local AceAddon = _G.LibStub and _G.LibStub("AceAddon-3.0", true)
local AceDB = _G.LibStub and _G.LibStub("AceDB-3.0", true)
local WildCHUDCastbars
if AceAddon then
    WildCHUDCastbars = AceAddon:NewAddon("WildCHUDCastbars", "AceConsole-3.0")
else
    WildCHUDCastbars = {}
    print("WildCHUDCastbars AceAddon NOT loaded! Using table fallback.")
end
_G["WildCHUDCastbars"] = WildCHUDCastbars

-- local: a global "GetConfig" could clash with (or be replaced by) another addon
local function GetConfig()
    return WildCHUDCastbars and WildCHUDCastbars.db and WildCHUDCastbars.db.profile or {}
end

-- Preview Cast Bar Logic
function WildCHUDCastbars:ShowPreviewCastBar()
    if self.previewActive then return end
    self.previewActive = true
    local bar = self:GetCastBar()
    self:UpdateCastBarLayout()
    bar:Show()
    bar.spellName:SetText("Preview")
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
            WildCHUDCastbars:HidePreviewCastBar()
        end
    end)
end

function WildCHUDCastbars:HidePreviewCastBar()
    if not self.previewActive then return end
    self.previewActive = false
    local bar = self:GetCastBar()
    bar:SetScript("OnUpdate", nil)
    bar:Hide()
end

-- Utility: Safely unpack color tables for WoW API
local function SafeUnpackColor(color, default)
    if type(color) ~= "table" then
        return unpack(default or {1,1,1,1})
    end
    local r = tonumber(color[1]) or (default and default[1]) or 1
    local g = tonumber(color[2]) or (default and default[2]) or 1
    local b = tonumber(color[3]) or (default and default[3]) or 1
    local a = tonumber(color[4]) or (default and default[4]) or 1
    return r, g, b, a
end
local ADDON_NAME = ...

-- AceDB defaults

local defaults = {
    profile = {
            queueWindow = 0.4, 
            queueWindowColor = {1, 0, 1, 0.5}, 
        enabled = true,
        height = 18,
        width = 220,
        offsetX = 0,
        offsetY = 0,
        anchorPoint = "CENTER",
        texture = "Interface\\TargetingFrame\\UI-StatusBar",
        textureName = "Blizzard",
        bgColor = {0, 0, 0, 1},
        textSize = 12,
        iconSize = 18,
        iconOffsetX = 0,
        iconOffsetY = 0,
        blizzBarScale = 0.01,
        hideDefaultBar = true,
        -- Empower Cast stage/tick colors
        empowerStageColors = {
            {0, 1, 0, 0.8},    -- Stage 1 (Green)
            {1, 1, 0, 0.8},    -- Stage 2 (Yellow)
            {1, 0.5, 0, 0.8},  -- Stage 3 (Orange)
            {1, 0, 0, 0.8},    -- Stage 4 (Red)
            {1, 0, 1, 0.8},    -- Stage 5 (Magenta, example)
        },
        empowerSegColors = {
            {0, 1, 0, 0.25},   -- Segment 1
            {1, 1, 0, 0.25},   -- Segment 2
            {1, 0.5, 0, 0.25}, -- Segment 3
            {1, 0, 0, 0.25},   -- Segment 4
            {1, 0, 1, 0.25},   -- Segment 5 (Magenta, example)
        },
        empowerFillColors = {
            {0, 1, 0, 0.5},    -- Stage 1 Fill
            {1, 1, 0, 0.5},    -- Stage 2 Fill
            {1, 0.5, 0, 0.5},  -- Stage 3 Fill
            {1, 0, 0, 0.5},    -- Stage 4 Fill
        },
        ombre = false,
        colorMode = "class", -- "class", "ombre", "custom"
        customColor = {1, 1, 1, 1}, -- default white
        customColor2 = {1, 1, 1, 1}, -- default white for gradient end
        showCastIcon = true,
        showChannelTicks = true,
        castNameAlpha = 1,
        timeTextAlpha = 1,
        -- text / icon options (Forever menu)
        timerFormat = "both",      -- "both" (1.2/2.5), "remaining", "none"
        timerDecimals = 1,
        iconSide = "left",         -- "left" / "right"
        truncateName = false,
        -- extra features (Features.lua)
        features = {
            spark = true,
            latency = true,
            latencyColor = {1, 0.1, 0.1, 0.55},
            castTarget = false,
            interruptFeedback = true,
            shield = true,
            uiAlpha = 0.95,
        },
        pet = {
            enabled = false,
            height = 14,
            width = 180,
            offsetX = 0,
            offsetY = -140,
            anchorPoint = "CENTER",
            texture = "Interface\\TARGETINGFRAME\\UI-StatusBar",
            textureName = "Blizzard",
            bgColor = {0, 0, 0, 0.8},
            textSize = 11,
            iconSize = 14,
            showCastIcon = true,
            iconSide = "left",
            castBarColor = {0.4, 0.8, 1, 1},
            timerFormat = "remaining",
        },
        target = {
            enabled = true,
            height = 18,
            width = 220,
            offsetX = 0,
            offsetY = -50,
            anchorPoint = "CENTER",
            texture = "Interface\\TARGETINGFRAME\\UI-StatusBar",
            textureName = "Blizzard",
            bgColor = {0, 0, 0, 1},
            textSize = 12,
            iconSize = 18,
            iconOffsetX = 0,
            iconOffsetY = 0,
            blizzBarScale = 0.01,
            hideDefaultBar = true,
            castBarColor = {0, 1, 0, 1},
            castBarProtectedColor = {1, 0.5, 0, 1},
            castNameOffsetX = 0,
            castNameOffsetY = 0,
            showCastIcon = true,
            iconSide = "left",
            timerFormat = "remaining",
            truncateName = false,
            showCastTarget = true,
            showChannelTicks = true,
        },
        focus = {
            enabled = true,
            height = 18,
            width = 220,
            offsetX = 0,
            offsetY = -100,
            anchorPoint = "CENTER",
            texture = "Interface\\TARGETINGFRAME\\UI-StatusBar",
            textureName = "Blizzard",
            bgColor = {0, 0, 0, 1},
            textSize = 12,
            iconSize = 18,
            iconOffsetX = 0,
            iconOffsetY = 0,
            blizzBarScale = 0.01,
            hideDefaultBar = true,
            castBarColor = {0, 1, 0, 1},
            castBarProtectedColor = {1, 0.5, 0, 1},
            castNameOffsetX = 0,
            castNameOffsetY = 0,
            showCastIcon = true,
            iconSide = "left",
            timerFormat = "remaining",
            truncateName = false,
            showCastTarget = true,
            showChannelTicks = true,
        },
    }
}


function WildCHUDCastbars:OnInitialize()
    if AceDB then
        self.db = AceDB:New("WildCHUDCastbarsDB", defaults, true)
        local LibDualSpec = LibStub and LibStub("LibDualSpec-1.0", true)
        if LibDualSpec and self.db and not (WildCHUDCastbar_Compat and WildCHUDCastbar_Compat.IS_FOREVER) then
            pcall(LibDualSpec.EnhanceDatabase, LibDualSpec, self.db, ADDON_NAME)
        end
    else
        print("|cffff0000[WildCHUDCastbars]|r AceDB-3.0 not found! Saved variables will not be profile-based.")
        self.db = { profile = defaults.profile }
    end
end

local function GetConfig()
    return WildCHUDCastbars.db and WildCHUDCastbars.db.profile or defaults.profile
end

local function SaveConfig()
    -- No-op: AceDB handles saving
end



-- Empowered Cast Stage Markers
function WildCHUDCastbars:InitializeEmpoweredStages(bar)
    if not bar or not bar.isEmpowered or not bar.numStages or bar.numStages <= 0 then
        return
    end
    -- Clean up existing stages
    if bar.empoweredStages then
        for _, stage in ipairs(bar.empoweredStages) do
            if stage then
                stage:Hide()
            end
        end
    else
        bar.empoweredStages = {}
    end
    local status = bar.status
    if not status then return end
    C_Timer.After(0, function()
        if not status:IsVisible() then
            C_Timer.After(0.05, function()
                WildCHUDCastbars:InitializeEmpoweredStages(bar)
            end)
            return
        end
        local cfg = GetConfig()
        local barHeight = cfg.height or 18
        local iconWidth = bar.iconFrame and bar.iconFrame:GetWidth() or barHeight
        local barOk, barW = pcall(function() return bar:GetWidth() end)
        if not barOk then
            C_Timer.After(0.05, function()
                WildCHUDCastbars:InitializeEmpoweredStages(bar)
            end)
            return
        end
        -- TODO: fix
        --local barWidth = (tonumber(barW) or 200) - iconWidth 
        local barWidth = (tonumber(barW) or 200)
        if barWidth < 0 then barWidth = 100 end

        local numSegments = bar.numStages + 1
        local temp_tickPositions = {}
        local unitToken = "player"
        local totalDuration = 0
        local stage1StartPercent = 0
        
        if UnitEmpoweredStagePercentages then
            local percentages = UnitEmpoweredStagePercentages(unitToken, true)  -- includeHoldAtMaxTime = true
            if percentages and #percentages > 0 then
                -- The first percentage is the initial blank period (stage 0)
                stage1StartPercent = percentages[1] or 0
                
                -- Convert cumulative percentages to positions, starting from stage 1
                local cumulative = stage1StartPercent
                for i = 1, math.min(#percentages - 2, bar.numStages) do
                    cumulative = cumulative + (percentages[i + 1] or 0) 
                    temp_tickPositions[i] = cumulative
                end
            end
        end

        -- The game has no stage list (yet, or any more: the empower already
        -- ended / turned into a channel). Try again a few times, then leave
        -- the stages hidden instead of erroring on a missing position.
        if #temp_tickPositions < (bar.numStages or 0) - 1 then
            bar._stageRetry = (bar._stageRetry or 0) + 1
            if bar._stageRetry <= 5 and bar:IsShown() and UnitChannelInfo("player") then
                C_Timer.After(0.05, function() WildCHUDCastbars:InitializeEmpoweredStages(bar) end)
            else
                bar._stageRetry = nil
                if bar.empoweredStages then for _, st in ipairs(bar.empoweredStages) do st:Hide() end end
                if bar.empoweredSegments then for _, sg in ipairs(bar.empoweredSegments) do sg:Hide() end end
            end
            return
        end
        bar._stageRetry = nil

        local tickPositions = {}
        tickPositions[0] = 0
        tickPositions[1] = stage1StartPercent
        for i = 1, #temp_tickPositions do
            tickPositions[i+1] = temp_tickPositions[i]
        end
        tickPositions[#temp_tickPositions+2] = 1

        local cfgColors = cfg.empowerStageColors or {}
        local tickColors = {}
        for i = 1, numSegments do
            tickColors[i] = cfgColors[i] or {1, 1, 1, 0.8}
        end
        -- Create/clear background segments
        if not bar.empoweredSegments then bar.empoweredSegments = {} end
        for i, seg in ipairs(bar.empoweredSegments) do seg:Hide() end
        local prevX = 0
        local segColors = cfg.empowerSegColors or {}
        for i = 1, numSegments do
            -- Remove 5th tick for all empower casts
            if i ~= numSegments then
                local stage = bar.empoweredStages[i]
                if not stage then
                    stage = status:CreateTexture(nil, "OVERLAY")
                    bar.empoweredStages[i] = stage
                end

                -- Adding the tick
                local color = tickColors[i] or {1, 1, 1, 0.8}
                stage:SetColorTexture(SafeUnpackColor(color, {1,1,1,0.8}))
                stage:SetWidth(2)
                local stageHeight = cfg.height or 18
                stage:SetHeight(stageHeight)
                local position = (tickPositions[i] or (i / numSegments)) * barWidth
                stage:ClearAllPoints()
                stage:SetPoint("LEFT", status, "LEFT", position - 1, 0)
                stage:SetPoint("TOP", status, "TOP", 0, 0)
                stage:SetPoint("BOTTOM", status, "BOTTOM", 0, 0)
                stage:Show()

                -- Fill for each segment background (between ticks)
                local seg = bar.empoweredSegments[i]
                if not seg then
                    seg = status:CreateTexture(nil, "BACKGROUND")
                    bar.empoweredSegments[i] = seg
                end
                local segColor = segColors[i-1] or {1, 1, 1, 0.25}
                seg:SetColorTexture(SafeUnpackColor(segColor, {1,0,0,0.25}))
                seg:ClearAllPoints()
                seg:SetPoint("TOPLEFT", status, "TOPLEFT", prevX, 0)
                seg:SetPoint("BOTTOMLEFT", status, "BOTTOMLEFT", prevX, 0)
                local position = (tickPositions[i] or (i / numSegments)) * barWidth
                seg:SetWidth((position - prevX))
                seg:SetHeight(cfg.height or 18)
                seg:Show()
                prevX = position
            end
        end
    end)
end

-- Utility

local function PixelSnap(value)
    return math.max(0, math.floor((value or 0) + 0.5))
end

local function GetGlobalFont()
    return GameFontHighlightSmall:GetFont()
end

-- Table of common channeled spells and their tick counts
--[[
local ChannelTicks = {
    -- [spellID] = number of ticks
    [5143]    = 5,   -- Arcane Missiles (Mage)
    [15407]   = 4,   -- Mind Flay (Priest)
    [47540]   = 3,   -- Penance (Priest, default 3, can be 4 with talent)
    [263165]  = 8,   -- Void Torrent (Priest, Shadowlands/BFA, can vary)
    [689]     = 6,   -- Drain Life (Warlock)
    [198590]  = 5,   -- Drain Soul (Warlock)
    [196447]  = 15,  -- Channel Demonfire (Warlock, 15 bolts)
    [257044]  = 7,   -- Rapid Fire (Hunter, 7 shots)
    [113656]  = 4,   -- Fists of Fury (Monk, 4 ticks)
    [115175]  = 8,   -- Soothing Mist (Monk, 8 ticks)
    [356995]  = 4,   -- Disintegrate (Evoker, 4 ticks)
    [48045]   = 5,   -- Mind Sear (Priest)
    [755]     = 10,  -- Health Funnel (Warlock)
    -- Add more or adjust as needed
    -- If you want to change a tick count, just update the value above.
}
--]]

local ChannelTicks = {
    -- [spellID] = number of ticks
    [62]    = 5,   -- Arcane Missiles (Mage) - Arcane
    [258]   = 4,   -- Mind Flay (Priest) - Shadow
    [256]   = 3,   -- Penance (Priest, default 3, can be 4 with talent) - Disc
    --[258]  = 8,   -- Void Torrent (Priest, Shadowlands/BFA, can vary) - Shadow
    [265]     = 6,   -- Drain Life (Warlock) - Affliction
    --[265]  = 5,   -- Drain Soul (Warlock) - Affliction
    [267]  = 15,  -- Channel Demonfire (Warlock, 15 bolts) - Destruction
    [254]  = 7,   -- Rapid Fire (Hunter, 7 shots) - MM
    [269]  = 4,   -- Fists of Fury (Monk, 4 ticks) - WW
    [270]  = 8,   -- Soothing Mist (Monk, 8 ticks) - Mist
    [1467]  = 4,   -- Disintegrate (Evoker, 4 ticks) - Dev
    --[258]   = 5,   -- Mind Sear (Priest) - Shadow
    [266]     = 10,  -- Health Funnel (Warlock) - Demo
}


-- ------------------------------------------------------------------
-- Channel ticks per SPELL (not per spec): the number is how many even parts
-- the bar is split into (lines = number - 1), i.e. the ticks after the
-- start of the channel. Counts from Twintop's Resource Bar's tick data
-- (MIT), turned into this addon's count. Disintegrate keeps its 4 (the
-- Mass Disintegrate / carried-tick logic below builds on it).
-- ------------------------------------------------------------------
local SpellTicks = {}
local function KnowsSpell(id)
    if C_SpellBook and C_SpellBook.IsSpellKnown then
        local ok, known = pcall(C_SpellBook.IsSpellKnown, id)
        if ok and known then return true end
    end
    if IsPlayerSpell then
        local ok, known = pcall(IsPlayerSpell, id)
        if ok and known then return true end
    end
    return false
end
-- base, then +bonus for each known talent: WithTalents(5, {123, 1})
-- forOther = true: someone else's channel (target / focus) - your talents
-- say nothing about theirs, so the base count is used
local function WithTalents(base, ...)
    local mods = { ... }
    return function(forOther)
        if forOther then return base end
        local n = base
        for _, m in ipairs(mods) do
            if KnowsSpell(m[1]) then n = n + m[2] end
        end
        return n
    end
end
local function Add(ids, value)
    for _, id in ipairs(ids) do SpellTicks[id] = value end
end
local WildCHUDCastbar_IS_FOREVER = (select(4, GetBuildInfo()) or 0) < 20000
if WildCHUDCastbar_IS_FOREVER then
    -- WoW Forever (every rank)
    Add({ 1510, 14294, 14295 }, 6)                                   -- Hunter: Volley
    Add({ 136, 3111, 3661, 3662, 13542, 13543, 13544 }, 5)           -- Hunter: Mend Pet
    Add({ 740, 8918, 9862, 9863 }, 5)                                -- Druid: Tranquility
    Add({ 16914, 17401, 17402 }, 10)                                 -- Druid: Hurricane
    Add({ 5143 }, 3)                                                 -- Mage: Arcane Missiles rank 1
    Add({ 5144 }, 4)                                                 --   rank 2
    Add({ 5145, 8416, 8417, 10211, 10212, 25345 }, 5)                --   rank 3+
    Add({ 10, 6141, 8427, 10185, 10186, 10187 }, 8)                  -- Mage: Blizzard
    Add({ 12051 }, 8)                                                -- Mage: Evocation
    Add({ 15407, 17311, 17312, 17313, 17314, 18807 }, 3)             -- Priest: Mind Flay
    Add({ 402174, 1240720, 1240721, 1316995, 402261, 1240734, 1240736, 1316994,
          402277, 1240732, 1240733, 1316992 }, 2)                    -- Priest: Penance (3 bolts, first at start)
    Add({ 10797, 19296, 19299, 19302, 19303, 19304, 19305 }, 6)      -- Priest: Starshards
    Add({ 689, 699, 709, 7651, 11699, 11700 }, 5)                    -- Warlock: Drain Life
    Add({ 5138, 6226, 11703, 11704 }, 5)                             -- Warlock: Drain Mana
    Add({ 1120, 8288, 8289, 11675 }, 5)                              -- Warlock: Drain Soul
    Add({ 755, 3698, 3699, 3700, 11693, 11694, 11695 }, 10)          -- Warlock: Health Funnel
    Add({ 1949, 11683, 11684 }, 15)                                  -- Warlock: Hellfire
    Add({ 5740, 6219, 11677, 11678 }, 4)                             -- Warlock: Rain of Fire
    Add({ 1316697 }, 6)                                              -- Warlock: Wrack
else
    -- Retail / Midnight
    Add({ 1231418 }, 10)                                             -- Recuperate (12.0+, 5% every second for 10 seconds)
    Add({ 5143 }, 5)                                                 -- Mage: Arcane Missiles (as before)
    Add({ 391528 }, WithTalents(16, { 393991, -4 }, { 391548, -4 }, { 393414, -4 }, { 393371, -4 }, { 429536, 4 })) -- Druid: Convoke the Spirits
    Add({ 740 }, 6)                                                  -- Druid: Tranquility
    Add({ 329042 }, 8)                                               -- Druid: Emerald Slumber
    Add({ 12051 }, 6)                                                -- Mage: Evocation
    Add({ 205021 }, 8)                                               -- Mage: Ray of Frost
    Add({ 198100 }, 8)                                               -- Mage: Kleptomania
    Add({ 353128 }, 4)                                               -- Mage: Arcanosphere
    Add({ 198013, 452497 }, 10)                                      -- Demon Hunter: Eye Beam / Abyssal Gaze
    Add({ 212084 }, 10)                                              -- Demon Hunter: Fel Devastation
    Add({ 205630 }, 5)                                               -- Demon Hunter: Illidan's Grasp
    Add({ 473728 }, 20)                                              -- Demon Hunter: Void Ray
    Add({ 356995 }, 4)                                               -- Evoker: Disintegrate (as before)
    Add({ 370960 }, 5)                                               -- Evoker: Emerald Communion
    Add({ 257044 }, WithTalents(6, { 459794, 3 }))                   -- Hunter: Rapid Fire (+3 Quick Draw)
    Add({ 212640 }, 6)                                               -- Hunter: Mending Bandage
    Add({ 1261193 }, 3)                                              -- Hunter: Boomstick
    Add({ 115175 }, function(forOther)                               -- Monk: Soothing Mist (12 for Mistweaver)
        if forOther then return 8 end
        return (WildCHUDCastbar_Compat and WildCHUDCastbar_Compat.GetSpecID and WildCHUDCastbar_Compat.GetSpecID() == 270) and 12 or 8
    end)
    Add({ 117952 }, 4)                                               -- Monk: Crackling Jade Lightning
    Add({ 101546, 322729 }, 3)                                       -- Monk: Spinning Crane Kick
    Add({ 113656 }, 4)                                               -- Monk: Fists of Fury
    Add({ 443028 }, 4)                                               -- Monk: Celestial Conduit
    Add({ 47757, 47758 }, WithTalents(2, { 193134, 1 }))             -- Priest: Penance (+1 Castigation)
    Add({ 421434 }, 24)                                              -- Priest: Ultimate Penitence
    Add({ 64843 }, 4)                                                -- Priest: Divine Hymn
    Add({ 15407 }, 6)                                                -- Priest: Mind Flay
    Add({ 391403 }, 4)                                               -- Priest: Mind Flay: Insanity
    Add({ 263165 }, 3)                                               -- Priest: Void Torrent
    Add({ 305485 }, 5)                                               -- Shaman: Lightning Lasso
    Add({ 755 }, 5)                                                  -- Warlock: Health Funnel
    Add({ 234153 }, 5)                                               -- Warlock: Drain Life
    Add({ 198590 }, 5)                                               -- Warlock: Drain Soul
    Add({ 1257052 }, 3)                                              -- Warlock: Dark Harvest
    Add({ 1261153 }, 4)                                              -- Warlock: Malefic Grasp
    Add({ 196447 }, WithTalents(15, { 387166, 2 }))                  -- Warlock: Channel Demonfire (+2 Raging Demonfire)
end
WildCHUDCastbars.ChannelSpellTicks = SpellTicks

-- Tick count for the channel being cast: by its spell ID. A hidden (secret)
-- spell ID, e.g. in arena, gets no ticks.
local function ChannelTicksFor(spellID)
    if spellID == nil or (issecretvalue and issecretvalue(spellID)) then return nil end
    local v = SpellTicks[spellID]
    if type(v) == "function" then
        local ok, n = pcall(v)
        v = ok and n or nil
    end
    return v
end

local function ResolveChannelSpellID(eventID, channelID, name)
    local function ReadID(id)
        if id and not (issecretvalue and issecretvalue(id)) then return id end
    end
    local eventSpellID, channelSpellID = ReadID(eventID), ReadID(channelID)
    if eventSpellID and SpellTicks[eventSpellID] then return eventSpellID end
    if channelSpellID and SpellTicks[channelSpellID] then return channelSpellID end
    if name and C_Spell and C_Spell.GetSpellInfo then
        local ok, info = pcall(C_Spell.GetSpellInfo, name)
        if ok and info then
            local sid = ReadID(info.spellID)
            if sid and SpellTicks[sid] then return sid end
        end
    end
    if name and GetSpellInfo then
        local ok, _, _, _, _, _, _, legacyID = pcall(GetSpellInfo, name)
        if ok then
            local sid = ReadID(legacyID)
            if sid and SpellTicks[sid] then return sid end
        end
    end
    return eventSpellID or channelSpellID
end

-- Target / focus: lines for another unit's channel. Secret-safe: a hidden
-- spell ID (arena, some PvP / instance casts) gives no lines and is never
-- used as a table key. Only spells in the list (all channels) get lines.
-- Settings key: showChannelTicks on the target / focus profile (default on).
function WildCHUDCastbars:HideOtherChannelTicks(bar)
    if bar and bar.pcbChanTicks then
        for _, t in ipairs(bar.pcbChanTicks) do t:Hide() end
    end
end
function WildCHUDCastbars:ShowOtherChannelTicks(bar, spellID, unitCfg)
    self:HideOtherChannelTicks(bar)
    if not (bar and bar.status) then return end
    if unitCfg and unitCfg.showChannelTicks == false then return end
    if spellID == nil or (issecretvalue and issecretvalue(spellID)) then return end
    local n = SpellTicks[spellID]
    if type(n) == "function" then
        local ok, v = pcall(n, true)
        n = ok and v or nil
    end
    if type(n) ~= "number" or n < 2 then return end
    local w = bar.status:GetWidth() or 0
    if w < 4 then return end
    bar.pcbChanTicks = bar.pcbChanTicks or {}
    for i = 1, n - 1 do
        local t = bar.pcbChanTicks[i]
        if not t then
            t = bar.status:CreateTexture(nil, "OVERLAY", nil, 6)
            bar.pcbChanTicks[i] = t
        end
        t:SetColorTexture(1, 1, 1, 0.7)
        t:SetWidth(2)
        t:ClearAllPoints()
        t:SetPoint("TOP", bar.status, "TOPLEFT", w * i / n, 0)
        t:SetPoint("BOTTOM", bar.status, "BOTTOMLEFT", w * i / n, 0)
        t:Show()
    end
end

-- Utility to get channel tick count for a spellID
local function ChannelTicksNum(specID)
    if not specID then
        return nil
    end
    return ChannelTicks[specID]
end

-- Draw channel ticks on the cast bar.
-- With duration + tickInterval (a channel we can time) the marks sit on an
-- END-ANCHORED grid: a tick lands at endTime - k * interval, which on the
-- draining bar is k * interval / duration from the left. A clipped
-- Disintegrate carries its unused ticks into the next channel (longer
-- channel, same cadence) - those carried marks are tinted yellow-orange.
-- Without timing info: evenly spaced, like before.
local TICK_NORMAL  = { 1, 1, 1, 0.7 }
local TICK_CARRIED = { 1, 0.75, 0.2, 0.9 }
function WildCHUDCastbars:ShowChannelTicks(bar, numTicks, duration, tickInterval)
    if not bar or not numTicks or numTicks < 2 then
        if bar and bar.channelTicks then
            for _, tick in ipairs(bar.channelTicks) do tick:Hide() end
        end
        return
    end
    if GetConfig().showChannelTicks == false then
        self:HideChannelTicks(bar)
        return
    end
    local status = bar.status
    if not bar.channelTicks then bar.channelTicks = {} end
    local cfg = GetConfig()
    local barWidth = status:GetWidth() or 0
    if barWidth < 10 then barWidth = (cfg.width or 200) - 2 end
    local function Tick(i)
        local tick = bar.channelTicks[i]
        if not tick then
            tick = status:CreateTexture(nil, "OVERLAY")
            bar.channelTicks[i] = tick
        end
        tick:SetWidth(2)
        tick:SetHeight(cfg.height or 18)
        tick:ClearAllPoints()
        return tick
    end
    local shown = 0
    if duration and tickInterval and duration > 0 and tickInterval > 0 then
        -- epsilon: the server rounds the channel length a little
        while (shown + 1) * tickInterval < duration - 0.02 and shown < 40 do
            shown = shown + 1
            local tick = Tick(shown)
            tick:SetColorTexture(unpack(shown > numTicks - 1 and TICK_CARRIED or TICK_NORMAL))
            tick:SetPoint("LEFT", status, "LEFT", (shown * tickInterval / duration) * barWidth, 0)
            tick:SetPoint("TOP", status, "TOP", 0, 0)
            tick:SetPoint("BOTTOM", status, "BOTTOM", 0, 0)
            tick:Show()
        end
    else
        for i = 1, numTicks - 1 do
            local tick = Tick(i)
            tick:SetColorTexture(unpack(TICK_NORMAL))
            tick:SetPoint("LEFT", status, "LEFT", (i / numTicks) * barWidth, 0)
            tick:SetPoint("TOP", status, "TOP", 0, 0)
            tick:SetPoint("BOTTOM", status, "BOTTOM", 0, 0)
            tick:Show()
        end
        shown = numTicks - 1
    end
    for i = shown + 1, #bar.channelTicks do
        if bar.channelTicks[i] then bar.channelTicks[i]:Hide() end
    end
end

-- ------------------------------------------------------------------
-- Evoker: Mass Disintegrate (Scalecommander) and Disintegrate re-fires.
-- Mass Disintegrate has no spell ID of its own (the channel is 356995 like
-- a normal Disintegrate) and its buff (436336) is secret in combat, so we
-- count the CAUSE: in Devastation every finished empower (Fire Breath,
-- Eternity Surge) grants one stack (max 2), the next Disintegrate uses it.
-- A stack counter, not a yes / no, so two chained Mass Disintegrates work.
-- Idea and research: Nexxy.
-- ------------------------------------------------------------------
local DISINTEGRATE   = 356995
local MASS_SPELL     = 436335
local FONT_OF_MAGIC  = 411212
local DEVASTATION    = 1467
local MASS_PENDING_TIMEOUT = 15
local MASS_MAX_STACKS      = 2
local massStacks, massExpires = 0, 0
local function MarkMassPending()
    massStacks  = math.min(massStacks + 1, MASS_MAX_STACKS)
    massExpires = GetTime() + MASS_PENDING_TIMEOUT
end
local function ConsumeMassPending()
    if massStacks <= 0 then return false end
    if GetTime() > massExpires then massStacks = 0 return false end
    massStacks = massStacks - 1
    return true
end
-- "auto": only when the game says you have Scalecommander's Mass
-- Disintegrate; "on": always (if the auto check can't see the talent);
-- "off": never
local function MassEnabled()
    local mode = GetConfig().massDisintegrate or "auto"
    if mode == "off" then return false end
    if mode == "on" then return true end
    if IsPlayerSpell and IsPlayerSpell(MASS_SPELL) then return true end
    local SB = C_SpellBook
    if SB and SB.IsSpellKnownOrInSpellBook then
        local ok, k = pcall(SB.IsSpellKnownOrInSpellBook, MASS_SPELL)
        if ok and k then return true end
    end
    if IsSpellKnown and IsSpellKnown(MASS_SPELL) then return true end
    return false
end
WildCHUDCastbar_MassDisintegrateEnabled = MassEnabled

-- everything a channel left on the bar, so nothing leaks into the next cast
function WildCHUDCastbars:ClearChannelState(bar)
    if not bar then return end
    bar.channelTickInterval, bar.channelSpellID, bar.isMassDisintegrate = nil, nil, nil
    bar._massFor, bar._colorFor = nil, nil
end

function WildCHUDCastbars:HideChannelTicks(bar)
    if bar and bar.channelTicks then
        for _, tick in ipairs(bar.channelTicks) do tick:Hide() end
    end
end

-- Cast Bar Creation
function WildCHUDCastbars:GetCastBar()
    if self.castBar then return self.castBar end
    local cfg = GetConfig()
    local anchor = UIParent
    local bar = CreateFrame("Frame", "WildCHUD_PlayerCastBar", anchor, "BackdropTemplate")
    bar:SetFrameStrata("HIGH")
    bar:HookScript("OnHide", function(b) WildCHUDCastbars:ClearChannelState(b) end)
    bar:SetHeight(cfg.height)
    bar:SetWidth(cfg.width)
    bar:SetPoint(cfg.anchorPoint, anchor, cfg.offsetX, cfg.offsetY)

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
    bar.bg:SetColorTexture(SafeUnpackColor(cfg.bgColor, {0,0,0,1}))

    bar.iconFrame = CreateFrame("Frame", nil, bar, "BackdropTemplate")
    bar.iconFrame:SetSize(30, 30)
    bar.iconFrame:SetPoint("RIGHT", bar, "LEFT", 1, 0)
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

    bar.spellName = bar.status:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    bar.spellName:SetJustifyH("LEFT")
    bar.spellName:SetPoint("LEFT", bar.status, "LEFT", 4, 0)
    local LSM = LibStub and LibStub("LibSharedMedia-3.0", true)
    local font = GetConfig().font or (LSM and LSM:Fetch("font", GetConfig().fontName or LSM:GetDefault("font"))) or GetGlobalFont()
    bar.spellName:SetFont(font, cfg.textSize, "OUTLINE")
    bar.spellName:SetShadowOffset(0, 0)
    bar.spellName:SetAlpha(cfg.castNameAlpha or 1)

    bar.timeText = bar.status:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    bar.timeText:SetJustifyH("RIGHT")
    bar.timeText:SetPoint("RIGHT", bar.status, "RIGHT", -4, 0)
    bar.timeText:SetFont(font, cfg.textSize, "OUTLINE")
    bar.timeText:SetShadowOffset(0, 0)
    -- pushback: how much the cast was pushed back by damage (+0.5)
    bar.delayText = bar.status:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    bar.delayText:SetPoint("RIGHT", bar.timeText, "LEFT", -3, 0)
    bar.delayText:SetFont(font, math.max(8, (cfg.textSize or 12) - 2), "OUTLINE")
    bar.delayText:SetTextColor(1, 0.3, 0.3, 1)
    bar.timeText:SetAlpha(cfg.timeTextAlpha or 1)

    -- Queue window overlay
    bar.queueWindowOverlay = bar.status:CreateTexture(nil, "ARTWORK")
    bar.queueWindowOverlay:Hide()

    bar:Hide()
    -- Add segment overlays for multi-color effect
    if not bar.segments then
        bar.segments = {}
        for i=1,3 do
            local tex = bar:CreateTexture(nil, "ARTWORK")
            tex:SetHeight(cfg.height-2)
            tex:SetPoint("TOPLEFT", bar, "TOPLEFT", 1, -1)
            tex:Hide()
            bar.segments[i] = tex
        end
    end
    bar.empoweredStages = {}
    self.castBar = bar
    if _G.WildCHUD_RegisterCastbarFrame then _G.WildCHUD_RegisterCastbarFrame(bar) end
    return bar
end

-- Place the player bar: on the screen (X / Y position), or hanging under /
-- over the Essential or Utility icons (separate from the width setting), with
-- bar + icon centred on the icons. It stays attached when the row moves.
function WildCHUDCastbars:PositionPlayerBar(cfg, width, iconW)
    local bar = self.castBar
    if not bar then return end
    local anch = cfg.anchorTo or "screen"
    local name = VIEWER_NAMES[anch]
    local viewer = name and _G[name]
    if viewer then
        local l, r, b, t = WildCHUDCastbar_MeasureRow(anch)
        local vl, vr, vb, vt = viewer:GetLeft(), viewer:GetRight(), viewer:GetBottom(), viewer:GetTop()
        local vs = viewer:GetEffectiveScale() / UIParent:GetEffectiveScale()
        vl, vr, vb, vt = WildCHUDCastbar_Num(vl), WildCHUDCastbar_Num(vr), WildCHUDCastbar_Num(vb), WildCHUDCastbar_Num(vt)
        if l and vl and vr and vb and vt then
            vl, vr, vb, vt = vl * vs, vr * vs, vb * vs, vt * vs
            -- centre of bar + icon on the icons' centre
            local cx = (l + r) / 2
            if cfg.showCastIcon ~= false and cfg.syncIncludeIcon ~= false then
                if cfg.iconSide == "right" then cx = cx - iconW / 2 else cx = cx + iconW / 2 end
            end
            local dx = cx - (vl + vr) / 2
            local gap = cfg.anchorGap or 2
            local nx = cfg.anchorNudgeX or 0
            bar:ClearAllPoints()
            if cfg.anchorSide == "above" then
                bar:SetPoint("BOTTOM", viewer, "TOP", dx + nx, (t - vt) + gap)
            else
                bar:SetPoint("TOP", viewer, "BOTTOM", dx + nx, (b - vb) - gap)
            end
            return
        end
    end
    bar:ClearAllPoints()
    bar:SetPoint(cfg.anchorPoint or "CENTER", UIParent, cfg.anchorPoint or "CENTER", cfg.offsetX or 0, cfg.offsetY or 0)
end

function WildCHUDCastbars:UpdateCastBarLayout()
    local cfg = GetConfig()

    -- Width: Custom, or the width of the Essential / Utility icons. The cast
    -- icon sits outside the bar, so by default it is counted in: bar + icon
    -- together are exactly as wide as the row.
    local width = cfg.width or 220
    local sync = cfg.widthSyncMode or "set"
    local iconW = 0
    if cfg.showCastIcon ~= false then iconW = (WildCHUDCastbar_IconSize(cfg)) - 1 end  -- borders overlap 1px
    if sync == "essential" or sync == "utility" then
        local l, r = WildCHUDCastbar_MeasureRow(sync)
        if l and r then
            width = r - l
            if cfg.syncIncludeIcon ~= false then width = width - iconW end
            if width < 20 then width = 20 end
        end
    end
    if self.castBar then
        -- Update queue window overlay position and color
        if self.castBar.queueWindowOverlay then
            local cfgQ = cfg.queueWindow or 0.4
            local c = cfg.queueWindowColor or {1, 0, 1, 0.5}
            local barWidth = self.castBar.status:GetWidth() or width or 200
            local total = (self.castBar.endTime or 0) - (self.castBar.startTime or 0)
            if total > 0 and cfgQ > 0 and cfgQ < total then
                local px = barWidth * (cfgQ / total)
                self.castBar.queueWindowOverlay:SetColorTexture(c[1], c[2], c[3], c[4])
                self.castBar.queueWindowOverlay:ClearAllPoints()
                self.castBar.queueWindowOverlay:SetPoint("TOPRIGHT", self.castBar.status, "TOPRIGHT", 0, 0)
                self.castBar.queueWindowOverlay:SetPoint("BOTTOMRIGHT", self.castBar.status, "BOTTOMRIGHT", 0, 0)
                self.castBar.queueWindowOverlay:SetWidth(px)
                self.castBar.queueWindowOverlay:Show()
            else
                self.castBar.queueWindowOverlay:Hide()
            end
        end
        self.castBar:SetWidth(width)
        self.castBar:SetHeight(cfg.height)
        WildCHUDCastbar_LayoutIcon(self.castBar, cfg)
        -- keep a spell / school texture of the cast in progress (Spell Colours)
        -- Only when it really changed: setting a statusbar texture wipes the
        -- bar's colour (back to plain white / grey), and this function also
        -- runs in the middle of a cast (the bar follows the Essential /
        -- Utility icons, which re-lay themselves out all the time in combat).
        local curTex = self.castBar._texPath or cfg.texture
        if curTex and self.castBar._texApplied ~= curTex then
            self.castBar._texApplied = curTex
            self.castBar.status:SetStatusBarTexture(curTex)
            -- colour the new texture again on the next frame of this cast
            self.castBar._colorFor, self.castBar._massFor, self.castBar._schoolFor = nil, nil, nil
        end
        self:PositionPlayerBar(cfg, width, iconW)
        -- Show/hide icon based on config
        if self.castBar.iconFrame then
            if cfg.showCastIcon == false then
                self.castBar.iconFrame:Hide()
            else
                self.castBar.iconFrame:Show()
            end
        end
        -- Always update background color safely
        if self.castBar.bg then
            local c = cfg.bgColor or {0,0,0,1}
            if c.r then
                self.castBar.bg:SetColorTexture(c.r or 0, c.g or 0, c.b or 0, c.a or 1)
            else
                self.castBar.bg:SetColorTexture(c[1] or 0, c[2] or 0, c[3] or 0, c[4] or 1)
            end
        end
        -- Update cast name position and alpha
        if self.castBar.spellName then
            local x = cfg.castNameOffsetX or 4
            local y = cfg.castNameOffsetY or 0
            self.castBar.spellName:ClearAllPoints()
            self.castBar.spellName:SetPoint("LEFT", self.castBar.status, "LEFT", x, y)
            if cfg.truncateName and self.castBar.timeText then
                -- stop long names at the timer instead of running over it
                self.castBar.spellName:SetPoint("RIGHT", self.castBar.timeText, "LEFT", -4, 0)
                self.castBar.spellName:SetWordWrap(false)
            end
            self.castBar.spellName:SetAlpha(cfg.castNameAlpha or 1)
        end
        -- Update timer text alpha
        if self.castBar.timeText then
            self.castBar.timeText:SetAlpha(cfg.timeTextAlpha or 1)
        end
    end
end

-- ------------------------------------------------------------------
-- Player bar OnUpdate (runs every frame while casting)
-- CPU: no tables, no CreateColor, no string.format unless the shown text
-- actually changes; solid colours are applied once per cast.
-- ------------------------------------------------------------------
local OMBRE_STOPS = {
    {0.10, 1,   0,   0  },
    {0.20, 1,   0.5, 0  },
    {0.30, 1,   1,   0  },
    {0.40, 0,   1,   0  },
    {0.60, 0,   0.5, 1  },
    {0.80, 0.5, 0,   1  },
    {1.00, 1,   1,   1  },   -- last stop = class colour (filled in below)
}
local _pcbClassR, _pcbClassG, _pcbClassB
local function ClassRGB()
    if not _pcbClassR then
        local _, class = UnitClass("player")
        local c = RAID_CLASS_COLORS and class and RAID_CLASS_COLORS[class]
        _pcbClassR, _pcbClassG, _pcbClassB = c and c.r or 1, c and c.g or 1, c and c.b or 1
        local last = OMBRE_STOPS[#OMBRE_STOPS]
        last[2], last[3], last[4] = _pcbClassR, _pcbClassG, _pcbClassB
    end
    return _pcbClassR, _pcbClassG, _pcbClassB
end

local function ColorVals(c, dr, dg, db, da)
    if type(c) ~= "table" then return dr, dg, db, da end
    if c.r then return c.r or dr, c.g or dg, c.b or db, c.a or da end
    return c[1] or dr, c[2] or dg, c[3] or db, c[4] or da
end

local function ApplySolidColor(self, cfg)
    local tex = self.status:GetStatusBarTexture()
    if cfg.colorMode == "custom" then
        local r1, g1, b1, a1 = ColorVals(cfg.customColor, 1, 1, 1, 1)
        local r2, g2, b2, a2 = ColorVals(cfg.customColor2, 1, 1, 1, 1)
        if tex and tex.SetGradient and CreateColor then
            tex:SetGradient("HORIZONTAL", CreateColor(r1, g1, b1, a1), CreateColor(r2, g2, b2, a2))
        else
            self.status:SetStatusBarColor(r1, g1, b1, a1)
        end
    else
        local r, g, b = ClassRGB()
        self.status:SetStatusBarColor(r, g, b, 1)
        if tex and tex.SetVertexColor then tex:SetVertexColor(r, g, b, 1) end
    end
end

local function CastBar_OnUpdate(self, elapsed)
    if not self.startTime or not self.endTime then return end
    local now = GetTime()
    if now >= self.endTime then
        -- For active channels, verify with UnitChannelInfo before hiding;
        -- endTime can be slightly imprecise causing a premature disappear
        if self.isChannel then
            local _, _, _, _, endTimeMS = UnitChannelInfo("player")
            if endTimeMS then
                self.endTime = endTimeMS / 1000
                return -- channel still active, end time refreshed
            end
        end
        if self.empoweredStages then
            for _, stage in ipairs(self.empoweredStages) do
                stage:Hide()
            end
        end
        self:Hide()
        self:SetScript("OnUpdate", nil)
        -- Bug #5 fix: clear state AFTER hiding so STOP event handlers that fire
        -- in the same or next frame still see valid isChannel/isEmpowered state.
        self.castGUID    = nil
        self.isChannel   = nil
        self.isEmpowered = nil
        self.numStages   = nil
        return
    end
    local status = self.status
    if not status then return end
    local duration = self.endTime - self.startTime
    if duration <= 0 then duration = 0.001 end
    local remaining = self.endTime - now
    local progress
    if self.isChannel then
        progress = remaining
    else
        progress = now - self.startTime
    end
    local minValue, maxValue = status:GetMinMaxValues()
    if minValue ~= 0 or maxValue ~= duration then
        self._mmDuration = duration
        status:SetMinMaxValues(0, duration)
    end
    status:SetValue(progress)

    local cfg = GetConfig()

    -- timer text: only rebuilt when the shown number changes
    if self.timeText then
        local fmt = cfg.timerFormat or "both"
        local dec = (cfg.timerDecimals == 0) and 0 or 1
        local mult = dec == 1 and 10 or 1
        local key = math.floor(remaining * mult)
        if fmt == "none" then
            if self._txtKey ~= -1 then self._txtKey = -1; self.timeText:SetText("") end
        elseif key ~= self._txtKey or self._txtFmt ~= fmt or self._txtDur ~= duration then
            self._txtKey, self._txtFmt, self._txtDur = key, fmt, duration
            if fmt == "remaining" then
                self.timeText:SetFormattedText(dec == 1 and "%.1f" or "%.0f", remaining)
            else
                self.timeText:SetFormattedText(dec == 1 and "%.1f/%.1f" or "%.0f/%.0f", remaining, duration)
            end
        end
    end

    -- colour: spell school / your spell colour first (Spell Colours page)
    if self._schoolFor ~= self.startTime then
        self._schoolFor = self.startTime
        self._sr, self._sg, self._sb = nil, nil, nil
        local api = _G.WildCHUDCastbar_SpellColors
        local texPath
        if api and (api.Enabled() or (api.TexEnabled and api.TexEnabled())) then
            local name, _, _, _, _, _, _, _, sid = UnitCastingInfo("player")
            if not name then
                local n2, _, _, _, _, _, _, sid2 = UnitChannelInfo("player")
                name, sid = n2, sid2
            end
            if issecretvalue and (issecretvalue(name) or issecretvalue(sid)) then name = nil end
            if name then
                self._sr, self._sg, self._sb = api.ColorFor(name, sid)
                if api.TextureFor then texPath = api.TextureFor(name, sid) end
            end
        end
        -- spell / school texture for this cast, else back to your normal one
        if texPath then
            if self._texPath ~= texPath then status:SetStatusBarTexture(texPath); self._texPath = texPath; self._texApplied = texPath end
        elseif self._texPath then
            self._texPath = nil
            self._texApplied = cfg.texture or "Interface\\TargetingFrame\\UI-StatusBar"
            status:SetStatusBarTexture(self._texApplied)
        end
        if self._sr then
            local tex = status:GetStatusBarTexture()
            status:SetStatusBarColor(self._sr, self._sg, self._sb, 1)
            if tex and tex.SetVertexColor then tex:SetVertexColor(self._sr, self._sg, self._sb, 1) end
        end
        self._colorFor = nil
    end
    if self.isMassDisintegrate then
        -- Mass Disintegrate: its own green, over school colour and ombre
        if self._massFor ~= self.startTime then
            self._massFor = self.startTime
            local mc = cfg.massDisintegrateColor or { 0.25, 0.9, 0.45 }
            local mr, mg, mb = mc[1] or mc.r or 0.25, mc[2] or mc.g or 0.9, mc[3] or mc.b or 0.45
            status:SetStatusBarColor(mr, mg, mb, 1)
            local tex = status:GetStatusBarTexture()
            if tex and tex.SetVertexColor then tex:SetVertexColor(mr, mg, mb, 1) end
        end
        self._colorFor = nil
    elseif self._sr then
        -- school colour stays for this cast
    elseif cfg.colorMode == "ombre" or (cfg.colorMode == "class" and cfg.ombre) then
        ClassRGB()
        local percent = progress / duration
        local r, g, b = 1, 0, 0
        for i = 2, #OMBRE_STOPS do
            local nx = OMBRE_STOPS[i]
            if percent <= nx[1] then
                local pv = OMBRE_STOPS[i - 1]
                local range = nx[1] - pv[1]
                local rel = (percent - pv[1]) / (range > 0 and range or 1)
                r = pv[2] + (nx[2] - pv[2]) * rel
                g = pv[3] + (nx[3] - pv[3]) * rel
                b = pv[4] + (nx[4] - pv[4]) * rel
                break
            end
        end
        local tex = status:GetStatusBarTexture()
        if tex and tex.SetVertexColor then tex:SetVertexColor(r, g, b, 1) else status:SetStatusBarColor(r, g, b, 1) end
        self._colorFor = nil
    elseif self._colorFor ~= self.startTime or self._colorMode ~= cfg.colorMode then
        self._colorFor, self._colorMode = self.startTime, cfg.colorMode
        ApplySolidColor(self, cfg)
    end
end

function WildCHUDCastbars:OnPlayerSpellcastStart(unit, castGUID, spellID)
    if self.castBar and self.castBar.delayText then self.castBar.delayText:SetText("") end
    local cfg = GetConfig()
    if not cfg.enabled or unit ~= "player" then return end
    if self.previewActive then self:HidePreviewCastBar() end
    local name, _, texture, startTimeMS, endTimeMS = UnitCastingInfo("player")
    if not name or not startTimeMS or not endTimeMS then
        -- Bug #1 fix: don't hide if a channel (e.g. Disintegrate) is still active;
        -- an instant/proc can fire UNIT_SPELLCAST_START mid-channel.
        if UnitChannelInfo("player") then return end
        if self.castBar then self.castBar:Hide() end
        return
    end
    local bar = self:GetCastBar()
    self:UpdateCastBarLayout()
    -- Always hide both channel ticks and empowered stages before showing relevant ones
    self:HideChannelTicks(bar)
    if bar.empoweredStages then
        for _, stage in ipairs(bar.empoweredStages) do stage:Hide() end
    end
    if bar.empoweredSegments then
        for _, seg in ipairs(bar.empoweredSegments) do seg:Hide() end
    end
    bar.isChannel = false
    bar.isEmpowered = false
    bar.castGUID  = castGUID
    bar.icon:SetTexture(texture)
    bar.spellName:SetText(name)
    bar.startTime = startTimeMS / 1000
    bar.endTime   = endTimeMS / 1000
    local _, class = UnitClass("player")
    
    local color = RAID_CLASS_COLORS and RAID_CLASS_COLORS[class] or {r=1, g=1, b=1}
    -- Show channel ticks for spells in ChannelTicks even if not a channel
    --[[
    local currentSpecId = (WildCHUDCastbar_Compat and WildCHUDCastbar_Compat.GetSpecID() or nil)
    if currentSpecId then
        local numTicks = ChannelTicksNum(currentSpecId)
        if numTicks then
            self:ShowChannelTicks(bar, numTicks)
        end
    end
    --]]
    bar:SetScript("OnUpdate", CastBar_OnUpdate)
    bar:Show()
end

function WildCHUDCastbars:OnPlayerSpellcastStop(unit, castGUID, spellID)
    if not self.castBar then return end
    if unit ~= "player" then return end
    -- WoW fires UNIT_SPELLCAST_STOP when transitioning into a channel;
    -- if the bar is already showing a channel, let CHANNEL_STOP handle hiding
    if self.castBar.isChannel then return end
    -- Only hide if not casting or channeling anymore
    local nameCast = UnitCastingInfo("player")
    local nameChannel = UnitChannelInfo("player")
    if nameCast or nameChannel then
        -- Still casting or channeling, do not hide
        return
    end
    self.castBar:Hide()
    self.castBar:SetScript("OnUpdate", nil)
end

-- Hide bar on channel stop event (for interrupted channels)
function WildCHUDCastbars:OnPlayerSpellcastChannelStop(unit, castGUID, spellID)
    if not self.castBar then return end
    if unit ~= "player" then return end
    -- Bug #4 fix: defer one frame so that when chain-casting (e.g. Disintegrate→
    -- Disintegrate) the CHANNEL_STOP for cast N doesn't fire before UnitChannelInfo
    -- has registered cast N+1, which would cause a false ~50ms disappear.
    C_Timer.After(0, function()
        if not self.castBar then return end
        if UnitChannelInfo("player") then return end
        if UnitCastingInfo("player") then return end
        self.castBar:Hide()
        self.castBar:SetScript("OnUpdate", nil)
    end)
end

-- Handle spell delayed (cast time changed after push-back)
function WildCHUDCastbars:OnPlayerSpellcastDelayed(unit, castGUID, spellID)
    if unit ~= "player" then return end
    if not self.castBar or not self.castBar:IsShown() then return end
    -- 12.0.5: UnitCastingInfo pos 7=castID, pos 8=notInterruptible
    local name, _, texture, startTimeMS, endTimeMS = UnitCastingInfo("player")
    if not name or not startTimeMS or not endTimeMS then return end
    local bar = self.castBar
    bar.startTime = startTimeMS / 1000
    bar.endTime   = endTimeMS / 1000
    -- 12.x: the 11th return is the total pushback in ms (never secret)
    if bar.delayText then
        local delayMs = select(11, UnitCastingInfo("player"))
        if GetConfig().showPushback ~= false and type(delayMs) == "number"
            and not (issecretvalue and issecretvalue(delayMs)) and delayMs > 0 then
            bar.delayText:SetFormattedText("+%.1f", delayMs / 1000)
        else
            bar.delayText:SetText("")
        end
    end
end

-- Re-check for active cast after zone change or UI reload
function WildCHUDCastbars:OnPlayerEnteringWorld()
    if not GetConfig().enabled then return end
    local name, _, texture, startTimeMS, endTimeMS = UnitCastingInfo("player")
    if name and startTimeMS and endTimeMS then
        self:OnPlayerSpellcastStart("player", nil, nil)
        return
    end
    name, _, texture, startTimeMS, endTimeMS = UnitChannelInfo("player")
    if name and startTimeMS and endTimeMS then
        self:OnPlayerSpellcastChannelStart("player", nil, nil)
        return
    end
    if self.castBar then self.castBar:Hide() end
end

function WildCHUDCastbars:OnPlayerSpellcastChannelStart(unit, castGUID, spellID, retryCount)
    if self.castBar and self.castBar.delayText then self.castBar.delayText:SetText("") end
    local cfg = GetConfig()
    if not cfg.enabled or unit ~= "player" then return end
    if self.previewActive then self:HidePreviewCastBar() end
    local name, _, texture, startTimeMS, endTimeMS, _, _, channelSpellID = UnitChannelInfo("player")
    if not name or not startTimeMS or not endTimeMS then
        -- Bug #3 fix: cap retries at 5 (~250 ms total) so a cancelled channel
        -- doesn't spin the timer forever.
        if (retryCount or 0) >= 5 then return end
        C_Timer.After(0.05, function()
            WildCHUDCastbars:OnPlayerSpellcastChannelStart(unit, castGUID, spellID, (retryCount or 0) + 1)
        end)
        return
    end
    local bar = self:GetCastBar()
    self:UpdateCastBarLayout()
    -- Always hide both channel ticks and empowered stages before showing relevant ones
    self:HideChannelTicks(bar)
    if bar.empoweredStages then
        for _, stage in ipairs(bar.empoweredStages) do stage:Hide() end
    end
    if bar.empoweredSegments then
        for _, seg in ipairs(bar.empoweredSegments) do seg:Hide() end
    end
    -- the channel before this one (still on the bar?)
    local newStart, newEnd = startTimeMS / 1000, endTimeMS / 1000
    local sid = ResolveChannelSpellID(spellID, channelSpellID, name)
    local wasShown = bar:IsShown() and bar.isChannel
    local oldSpell, oldStart, oldEnd = bar.channelSpellID, bar.startTime, bar.endTime
    local sameSpell = wasShown and sid ~= nil and oldSpell == sid
    -- Hover (and some other spells) fire CHANNEL_START again for the SAME
    -- channel: castGUID is nil for channels, and the start time drifts up to
    -- ~0.1 s, a real chained cast starts ~2 s later -> 0.5 s window
    local refire = sameSpell and oldStart and math.abs(newStart - oldStart) <= 0.5
    -- recast before the last tick (clip) or right after it (chain): the
    -- ticks keep their cadence
    local chained = sameSpell and not refire and oldEnd and newStart <= oldEnd + 0.3
    local keepInterval = (refire or chained) and bar.channelTickInterval or nil
    local keepMass = refire and bar.isMassDisintegrate or nil

    bar.isChannel = true
    bar.isEmpowered = false
    bar.castGUID  = castGUID
    bar.channelSpellID = sid
    bar.icon:SetTexture(texture)
    bar.spellName:SetText(name)
    bar.startTime = newStart
    bar.endTime   = newEnd
    -- Mass Disintegrate (Scalecommander)
    if sid == DISINTEGRATE then
        if refire then
            bar.isMassDisintegrate = keepMass
        else
            bar.isMassDisintegrate = MassEnabled() and ConsumeMassPending() or nil
        end
        if bar.isMassDisintegrate then
            local massName = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(MASS_SPELL)
            bar.spellName:SetText(massName or "Mass Disintegrate")
        end
    else
        bar.isMassDisintegrate = nil
    end
    bar._massFor = nil
    local _, class = UnitClass("player")
    local color = RAID_CLASS_COLORS and RAID_CLASS_COLORS[class] or {r=1, g=1, b=1}
    bar.status:SetStatusBarColor(color.r, color.g, color.b, 1)
    -- Show channel ticks if known (end-anchored grid when we know the timing)
    bar.channelSpellID = sid
    do
        local numTicks = ChannelTicksFor(sid)
        if numTicks then
            local duration = newEnd - newStart
            local interval = keepInterval or (duration > 0 and duration / numTicks) or nil
            bar.channelTickInterval = interval
            self:ShowChannelTicks(bar, numTicks, duration, interval)
        else
            bar.channelTickInterval = nil
            if self.HideChannelTicks then self:HideChannelTicks(bar) end
        end
    end
    bar:SetScript("OnUpdate", CastBar_OnUpdate)
    bar:Show()
end

function WildCHUDCastbars:OnPlayerSpellcastChannelUpdate(unit, castGUID, spellID)
    if unit ~= "player" then return end -- Bug #6 fix: filter non-player units
    if not self.castBar then return end
    -- Do not compare castGUID; protected value can cause errors
    local name, _, texture, startTimeMS, endTimeMS, _, _, channelSpellID = UnitChannelInfo("player")
    if not name or not startTimeMS or not endTimeMS then return end
    local bar = self.castBar
    bar.isChannel = true
    bar.castGUID  = castGUID
    bar.icon:SetTexture(texture)
    bar.spellName:SetText(name)
    bar.startTime = startTimeMS / 1000
    bar.endTime   = endTimeMS / 1000
    if bar.isMassDisintegrate then
        local massName = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(MASS_SPELL)
        bar.spellName:SetText(massName or "Mass Disintegrate")
    end
    local sid = ResolveChannelSpellID(spellID, channelSpellID, name) or bar.channelSpellID
    bar.channelSpellID = sid
    local numTicks = ChannelTicksFor(sid)
    if numTicks then
        local duration = bar.endTime - bar.startTime
        local interval = bar.channelTickInterval or (duration > 0 and duration / numTicks) or nil
        bar.channelTickInterval = interval
        self:ShowChannelTicks(bar, numTicks, duration, interval)
    else
        self:HideChannelTicks(bar)
    end
end

function WildCHUDCastbars:OnPlayerSpellcastEmpowerStart(unit, castGUID, spellID)
    local cfg = GetConfig()
    if not cfg.enabled or unit ~= "player" then return end
    if self.previewActive then self:HidePreviewCastBar() end
    -- Prevent Font of Magic (spellID 411212) from showing empower stages
    if spellID == 411212 then return end
    local bar = self:GetCastBar()
    bar.spellID = spellID
    self:UpdateCastBarLayout()

    -- Empowered casts use channel API in 12.0.5 (UNIT_SPELLCAST_EMPOWER_START fires with UnitChannelInfo data)
    -- UnitChannelInfo: pos 7=notInterruptible, pos 10=numStages
    local name, _, texture, startTimeMS, endTimeMS, _, _, _, _, numStages = UnitChannelInfo("player")
    -- Fallback: Try UnitCastingInfo if UnitChannelInfo fails
    if (not name or not startTimeMS or not endTimeMS) then
        name, _, texture, startTimeMS, endTimeMS = UnitCastingInfo("player")
    end

    -- Fallback: Try C_Spell.GetSpellInfo if available
    if (not name or not startTimeMS or not endTimeMS) and spellID and C_Spell and C_Spell.GetSpellInfo then
        local spellInfo = C_Spell.GetSpellInfo(spellID)
        if spellInfo then
            if not name then name = spellInfo.name end
            if not texture then texture = spellInfo.iconID or 136243 end
        end
    end

    -- Fallback: Try global GetSpellInfo if available
    if (not name or not startTimeMS or not endTimeMS) and spellID and GetSpellInfo then
        local gName, gTexture = GetSpellInfo(spellID)
        if not name and gName then name = gName end
        if not texture and gTexture then texture = gTexture end
    end

    -- Fallback: Use default name and icon
    if not name then name = "Empowered Cast" end
    if not texture then texture = 136243 end

    -- Fallback: Use UnitEmpoweredChannelDuration for timing if available
    if (not startTimeMS or not endTimeMS) then
        local now = GetTime()
        if UnitEmpoweredChannelDuration then
            local durationObj = UnitEmpoweredChannelDuration("player", true)
            if durationObj and durationObj.totalTimeMS then
                startTimeMS = now * 1000
                endTimeMS = startTimeMS + durationObj.totalTimeMS
            else
                startTimeMS = now * 1000
                endTimeMS = (now + 3) * 1000
            end
        else
            startTimeMS = now * 1000
            endTimeMS = (now + 3) * 1000
        end
    end

    -- Try to get numStages from C_Spell if available (overrides previous value)
    if spellID and C_Spell and C_Spell.GetSpellEmpowerInfo then
        local empowerInfo = C_Spell.GetSpellEmpowerInfo(spellID)
        if empowerInfo and empowerInfo.numStages and empowerInfo.numStages > 0 then
            numStages = empowerInfo.numStages
        end
    end

    bar.isEmpowered = true
    bar.numStages = numStages or 3
    -- Always hide both channel ticks and empowered stages before showing relevant ones
    self:HideChannelTicks(bar)
    if bar.empoweredStages then
        for _, stage in ipairs(bar.empoweredStages) do stage:Hide() end
    end
    if bar.empoweredSegments then
        for _, seg in ipairs(bar.empoweredSegments) do seg:Hide() end
    end
    bar.isChannel = false
    bar.isEmpowered = true
    bar.castGUID = castGUID
    bar.isChannel = false
    bar.spellName:SetText(name)
    -- Set icon using robust fallback logic
    if bar.icon then
        bar.icon:SetTexture(texture)
    end
    -- Set font and shadow for spell name and time text
    local LSM = LibStub and LibStub("LibSharedMedia-3.0", true)
    local font = GetConfig().font or (LSM and LSM:Fetch("font", GetConfig().fontName or LSM:GetDefault("font"))) or GetGlobalFont()
    bar.spellName:SetFont(font, cfg.textSize or 12, "OUTLINE")
    bar.spellName:SetShadowOffset(0, 0)
    if bar.timeText then
        bar.timeText:SetFont(font, cfg.textSize or 12, "OUTLINE")
        bar.timeText:SetShadowOffset(0, 0)
    end
    local now = GetTime()
    bar.startTime = startTimeMS / 1000
    bar.endTime = (endTimeMS / 1000) + 1.0 -- Add 1s for hold-at-max
    -- Clamp start time if very old
    if bar.startTime < now - 5 then
        local dur = (endTimeMS - startTimeMS) / 1000
        bar.startTime = now
        bar.endTime = now + dur + 1.0 -- Add 1s for hold-at-max
    end
    -- Draw empowered stage markers
    if bar.numStages and bar.numStages > 0 then
        C_Timer.After(0.01, function()
            if bar.isEmpowered and bar.numStages > 0 then
                WildCHUDCastbars:InitializeEmpoweredStages(bar)
            end
        end)
    end
    -- Empowered cast color curve: green, yellow, orange, red, red
    if not bar.empoweredColorCurve then
        local curve = C_CurveUtil.CreateColorCurve()
        curve:SetType(Enum.LuaCurveType.Step)
        curve:AddPoint(0.0, CreateColor(0, 1, 0, 1))      -- Green
        curve:AddPoint(0.25, CreateColor(1, 1, 0, 1))     -- Yellow
        curve:AddPoint(0.5, CreateColor(1, 0.5, 0, 1))    -- Orange
        -- Make red start after the 3rd tick (at 0.6, not 0.75)
        curve:AddPoint(0.6, CreateColor(1, 0, 0, 1))      -- Red
        curve:AddPoint(1.0, CreateColor(1, 0, 0, 1))      -- Red
        bar.empoweredColorCurve = curve
    end
    bar:SetScript("OnUpdate", function(self, elapsed)
        if not self.startTime or not self.endTime then return end
        local now = GetTime()
        if now >= self.endTime then
            if self.empoweredStages then
                for _, stage in ipairs(self.empoweredStages) do
                    stage:Hide()
                end
            end
            self:Hide()
            self:SetScript("OnUpdate", nil)
            self.castGUID    = nil
            self.isChannel   = nil
            self.isEmpowered = nil
            self.numStages   = nil
            return
        end
        local status = self.status
        if not status then return end
        local duration = self.endTime - self.startTime
        if duration <= 0 then duration = 0.001 end
        local progress = now - self.startTime
        status:SetMinMaxValues(0, duration)
        status:SetValue(progress)
        if self.timeText then
            local remaining = self.endTime - now
            self.timeText:SetText(string.format("%.1f/%.1f", remaining, duration))
        end
        -- Only apply color curve if empowered
        if self.isEmpowered and self.empoweredColorCurve then
            local percent = math.min(math.max(progress / duration, 0), 1)
            local color = self.empoweredColorCurve:Evaluate(percent)
                local r, g, b = color:GetRGB()
                status:GetStatusBarTexture():SetVertexColor(tonumber(r) or 1, tonumber(g) or 1, tonumber(b) or 1, 1)
        end
    end)
    bar:Show()
end

function WildCHUDCastbars:OnPlayerSpellcastEmpowerUpdate(unit, castGUID, spellID)
    if unit ~= "player" then return end -- Bug #6 fix: filter non-player units
    if not self.castBar then return end
        -- Do not compare castGUID; protected value can cause errors
    local bar = self.castBar
    local name, _, texture, startTimeMS, endTimeMS = UnitCastingInfo("player")
    if not name or not startTimeMS or not endTimeMS then return end
    bar.isChannel = false
    bar.castGUID  = castGUID
    bar.icon:SetTexture(texture)
    bar.spellName:SetText(name)
    bar.startTime = startTimeMS / 1000
    bar.endTime   = endTimeMS / 1000
    local _, class = UnitClass("player")
    local color = RAID_CLASS_COLORS and RAID_CLASS_COLORS[class] or {r=1, g=1, b=1}
        -- Do not override the gradient texture with a solid color
end

function WildCHUDCastbars:OnPlayerSpellcastEmpowerStop(unit, castGUID, spellID, complete)
    if unit ~= "player" then return end
    -- a finished Devastation empower (not Font of Magic) = one Mass Disintegrate
    if complete ~= false and spellID ~= FONT_OF_MAGIC
        and not (issecretvalue and issecretvalue(spellID))
        and WildCHUDCastbar_Compat and WildCHUDCastbar_Compat.GetSpecID and WildCHUDCastbar_Compat.GetSpecID() == DEVASTATION
        and MassEnabled() then
        MarkMassPending()
    end
    if not self.castBar then return end
    if castGUID and self.castBar.castGUID and castGUID ~= self.castBar.castGUID then return end
    local name, _, texture, startTimeMS, endTimeMS = UnitCastingInfo("player")
    if name and startTimeMS and endTimeMS then
        self.castBar.icon:SetTexture(texture)
        self.castBar.spellName:SetText(name)
        self.castBar.startTime = startTimeMS / 1000
        self.castBar.endTime = endTimeMS / 1000
        self.castBar.isEmpowered = false
        self.castBar.numStages = 0
        if self.castBar.empoweredStages then
            for _, stage in ipairs(self.castBar.empoweredStages) do
                stage:Hide()
            end
        end
        -- Hide empowered segments
        if self.castBar.empoweredSegments then
            for _, seg in ipairs(self.castBar.empoweredSegments) do
                seg:Hide()
            end
        end
        return
    end
    -- Bug #2 fix: if a channel (e.g. Disintegrate) took over immediately after the
    -- empower, don't hide the bar — hand off to the channel handler instead.
    local chanName, _, _, chanStartMS, chanEndMS = UnitChannelInfo("player")
    if chanName and chanStartMS and chanEndMS then
        self:OnPlayerSpellcastChannelStart(unit, castGUID, spellID)
        return
    end
    if self.castBar.empoweredStages then
        for _, stage in ipairs(self.castBar.empoweredStages) do
            stage:Hide()
        end
    end
    -- Hide empowered segments
    if self.castBar.empoweredSegments then
        for _, seg in ipairs(self.castBar.empoweredSegments) do
            seg:Hide()
        end
    end
    self.castBar:Hide()
    self.castBar:SetScript("OnUpdate", nil)
end


local function RobustlyHideBlizzardCastBar()
    local cfg = GetConfig()
    if cfg.hideDefaultBar == false then
        -- Restore Blizzard cast bar
        local frames = { _G["PlayerCastingBarFrame"], _G["CastingBarFrame"] }
        for _, f in ipairs(frames) do
            if f then
                if f.SetAlpha then f:SetAlpha(1) end
                if f.SetScale then f:SetScale(1) end
            end
        end
        return
    end
    -- Always use 0.01 scale when hiding — do NOT rely on blizzBarScale slider value
    -- (alpha alone can be reset by Blizzard's Show(); scale 0.01 makes the bar invisible regardless)
    local frames = { _G["PlayerCastingBarFrame"], _G["CastingBarFrame"] }
    for _, f in ipairs(frames) do
        if f then
            if f.SetAlpha then f:SetAlpha(0) end
            if f.SetScale then f:SetScale(0.01) end
        end
    end
end

local function HideBlizzardTargetCastBar()
    local cfg = WildCHUDCastbars.db and WildCHUDCastbars.db.profile and WildCHUDCastbars.db.profile.target
    if not cfg then return end
    local f = _G["TargetFrameSpellBar"]
    if not f then return end
    if cfg.hideDefaultBar == false then
        if f.SetAlpha then f:SetAlpha(1) end
        if f.SetScale then f:SetScale(1) end
    else
        if f.SetAlpha then f:SetAlpha(0) end
        if f.SetScale then f:SetScale(0.01) end
    end
end

local function HideBlizzardWildCHUDFocusCastBar()
    local cfg = WildCHUDCastbars.db and WildCHUDCastbars.db.profile and WildCHUDCastbars.db.profile.focus
    if not cfg then return end
    local f = _G["FocusFrameSpellBar"]
    if not f then return end
    if cfg.hideDefaultBar == false then
        if f.SetAlpha then f:SetAlpha(1) end
        if f.SetScale then f:SetScale(1) end
    else
        if f.SetAlpha then f:SetAlpha(0) end
        if f.SetScale then f:SetScale(0.01) end
    end
end

-- Register events on login — split into TWO frames so event frame setup
-- never runs in the same execution context as the Blizzard bar hide call.
-- If hiding PlayerCastingBarFrame (EditMode secure frame) causes any taint,
-- it stays isolated to the blizzHideFrame handler and cannot infect the
-- clean _eventFrame registration.
-- Used by the Forever menu after a "Hide Blizzard bar" toggle
function WildCHUDCastbars:RefreshBlizzardBars()
    RobustlyHideBlizzardCastBar()
    HideBlizzardTargetCastBar()
    HideBlizzardWildCHUDFocusCastBar()
end

local blizzHideFrame = CreateFrame("Frame")
blizzHideFrame:RegisterEvent("PLAYER_LOGIN")
blizzHideFrame:SetScript("OnEvent", function()
    RobustlyHideBlizzardCastBar()
    HideBlizzardTargetCastBar()
    HideBlizzardWildCHUDFocusCastBar()
    -- Hook Show() on Blizzard cast bar frames so hide re-applies on every cast,
    -- even if Blizzard's code resets alpha/scale when showing the bar.
    local blizzFrameNames = { "PlayerCastingBarFrame", "CastingBarFrame" }
    for _, name in ipairs(blizzFrameNames) do
        local f = _G[name]
        if f and not f._psbHooked then
            f._psbHooked = true
            hooksecurefunc(f, "Show", function(self)
                local cfg = GetConfig()
                if cfg.hideDefaultBar ~= false then
                    if self.SetAlpha then self:SetAlpha(0) end
                    if self.SetScale then self:SetScale(0.01) end
                end
            end)
        end
    end
    -- Hook Show() on target/focus Blizzard cast bar frames too
    local targetBar = _G["TargetFrameSpellBar"]
    if targetBar and not targetBar._psbHooked then
        targetBar._psbHooked = true
        hooksecurefunc(targetBar, "Show", function(self)
            local cfg = WildCHUDCastbars.db and WildCHUDCastbars.db.profile and WildCHUDCastbars.db.profile.target
            if cfg and cfg.hideDefaultBar ~= false then
                if self.SetAlpha then self:SetAlpha(0) end
                if self.SetScale then self:SetScale(0.01) end
            end
        end)
    end
    local focusBar = _G["FocusFrameSpellBar"]
    if focusBar and not focusBar._psbHooked then
        focusBar._psbHooked = true
        hooksecurefunc(focusBar, "Show", function(self)
            local cfg = WildCHUDCastbars.db and WildCHUDCastbars.db.profile and WildCHUDCastbars.db.profile.focus
            if cfg and cfg.hideDefaultBar ~= false then
                if self.SetAlpha then self:SetAlpha(0) end
                if self.SetScale then self:SetScale(0.01) end
            end
        end)
    end
end)

local eventSetupFrame = CreateFrame("Frame")
eventSetupFrame:RegisterEvent("PLAYER_LOGIN")
eventSetupFrame:SetScript("OnEvent", function()
    if not WildCHUDCastbars._eventFrame then
        local f = CreateFrame("Frame")
        -- CPU: player-only registration. RegisterEvent woke this handler for
        -- every unit casting anywhere (raid members, every nameplate).
        local C = WildCHUDCastbar_Compat
        for _, ev in ipairs({
            "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP",
            "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_UPDATE", "UNIT_SPELLCAST_CHANNEL_STOP",
            "UNIT_SPELLCAST_EMPOWER_START", "UNIT_SPELLCAST_EMPOWER_UPDATE", "UNIT_SPELLCAST_EMPOWER_STOP",
            "UNIT_SPELLCAST_INTERRUPTIBLE", "UNIT_SPELLCAST_NOT_INTERRUPTIBLE", "UNIT_SPELLCAST_DELAYED",
        }) do
            if C then C.RegisterUnitEvent(f, ev, "player") else pcall(f.RegisterUnitEvent, f, ev, "player") end
        end
        f:RegisterEvent("PLAYER_ENTERING_WORLD")
        f:SetScript("OnEvent", function(_, event, unit, castGUID, spellID, arg4)
            if event == "UNIT_SPELLCAST_START" then WildCHUDCastbars:OnPlayerSpellcastStart(unit, castGUID, spellID)
            elseif event == "UNIT_SPELLCAST_STOP" then WildCHUDCastbars:OnPlayerSpellcastStop(unit, castGUID, spellID)
            elseif event == "UNIT_SPELLCAST_CHANNEL_START" then WildCHUDCastbars:OnPlayerSpellcastChannelStart(unit, castGUID, spellID)
            elseif event == "UNIT_SPELLCAST_CHANNEL_UPDATE" then WildCHUDCastbars:OnPlayerSpellcastChannelUpdate(unit, castGUID, spellID)
            elseif event == "UNIT_SPELLCAST_CHANNEL_STOP" then WildCHUDCastbars:OnPlayerSpellcastChannelStop(unit, castGUID, spellID)
            elseif event == "UNIT_SPELLCAST_EMPOWER_START" then WildCHUDCastbars:OnPlayerSpellcastEmpowerStart(unit, castGUID, spellID)
            elseif event == "UNIT_SPELLCAST_EMPOWER_UPDATE" then WildCHUDCastbars:OnPlayerSpellcastEmpowerUpdate(unit, castGUID, spellID)
            elseif event == "UNIT_SPELLCAST_EMPOWER_STOP" then WildCHUDCastbars:OnPlayerSpellcastEmpowerStop(unit, castGUID, spellID, arg4)
            elseif event == "UNIT_SPELLCAST_DELAYED" then WildCHUDCastbars:OnPlayerSpellcastDelayed(unit, castGUID, spellID)
            elseif event == "PLAYER_ENTERING_WORLD" then WildCHUDCastbars:OnPlayerEnteringWorld()
            end
        end)
        WildCHUDCastbars._eventFrame = f
    end
end)

function WildCHUDCastbars.OpenLegacyOptions()
    -- WildCHUD 0.2.22: legacy options window, opened from the Castbar settings page.
    local AceConfig = LibStub("AceConfig-3.0")
    local AceConfigDialog = LibStub("AceConfigDialog-3.0")
    local AceDBOptions = LibStub("AceDBOptions-3.0")
    if not WildCHUDCastbars.optionsTable then
        local LSM = LibStub("LibSharedMedia-3.0")

        WildCHUDCastbars.optionsTable = {
            type = "group",
            name = "WildCHUDCastbars",
            args = {
                playercastbar = {
                    type = "group",
                    name = "Player Cast Bar",
                    order = 1,
                    args = {
                        previewbutton = {
                            type = "execute",
                            name = "Preview Cast Bar (click again to lock)",
                            order = 0.5,
                            width = "full",
                            func = function()
                                local bar = WildCHUDCastbars:GetCastBar()
                                if not WildCHUDCastbars.previewActive then
                                    WildCHUDCastbars:ShowPreviewCastBar()
                                    bar:EnableMouse(true)
                                    bar:SetMovable(true)
                                    bar:RegisterForDrag("LeftButton")
                                    bar:SetScript("OnDragStart", function(self) self:StartMoving() end)
                                    bar:SetScript("OnDragStop", function(self)
                                        self:StopMovingOrSizing()
                                        local point, _, _, x, y = self:GetPoint()
                                        local cfg = WildCHUDCastbars.db and WildCHUDCastbars.db.profile or {}
                                        cfg.anchorPoint = point
                                        cfg.offsetX = x
                                        cfg.offsetY = y
                                        cfg.anchorTo = "screen"   -- dragged: placed freely now
                                    end)
                                else
                                    WildCHUDCastbars:HidePreviewCastBar()
                                    bar:EnableMouse(false)
                                    bar:SetMovable(false)
                                    bar:RegisterForDrag()
                                    bar:SetScript("OnDragStart", nil)
                                    bar:SetScript("OnDragStop", nil)
                                end
                            end,
                        },
                        enabled = {
                            type = "toggle",
                            name = "Enable Cast Bar",
                            order = 1,
                            get = function() return GetConfig().enabled ~= false end,
                            set = function(_, val)
                                GetConfig().enabled = val
                                -- off: hide it now. On: it shows with your next cast
                                -- (showing it here gave an empty grey bar with no icon or text)
                                if WildCHUDCastbars.castBar and not val then
                                    WildCHUDCastbars.castBar:Hide()
                                end
                            end,
                        },
                        widthSyncMode = {
                            type = "select",
                            name = "Width Mode",
                            desc = "Choose how to set the bar width.",
                            order = 1.5,
                            values = {
                                set = "Set Width (Manual)",
                                essential = "Sync with Essential Cooldown Manager",
                                utility = "Sync with Utility Cooldown Manager",
                            },
                            get = function()
                                local cfg = GetConfig()
                                return cfg.widthSyncMode or "set"
                            end,
                            set = function(_, v)
                                local cfg = GetConfig()
                                cfg.widthSyncMode = v
                                if WildCHUDCastbars.castBar then
                                    WildCHUDCastbars:UpdateCastBarLayout()
                                end
                            end,
                        },
                        syncIncludeIcon = {
                            type = "toggle",
                            name = "Count the icon in the width",
                            desc = "Bar + spell icon together are as wide as the Essential / Utility icons.",
                            order = 1.6,
                            get = function() return GetConfig().syncIncludeIcon ~= false end,
                            set = function(_, v) GetConfig().syncIncludeIcon = v; if WildCHUDCastbars.castBar then WildCHUDCastbars:UpdateCastBarLayout() end end,
                            disabled = function() return (GetConfig().widthSyncMode or "set") == "set" end,
                        },
                        anchorTo = {
                            type = "select",
                            name = "Anchor To",
                            desc = "Where the bar is placed - separate from the width. Essential / Utility: the bar hangs under (or over) those icons, centred, and follows them.",
                            order = 1.7,
                            values = { screen = "Screen (X / Y position)", essential = "Essential icons", utility = "Utility icons" },
                            sorting = { "screen", "essential", "utility" },
                            get = function() return GetConfig().anchorTo or "screen" end,
                            set = function(_, v) GetConfig().anchorTo = v; HookExternalCooldownViewers(); if WildCHUDCastbars.castBar then WildCHUDCastbars:UpdateCastBarLayout() end end,
                        },
                        anchorSide = {
                            type = "select",
                            name = "Side",
                            order = 1.71,
                            values = { below = "Below", above = "Above" },
                            get = function() return GetConfig().anchorSide or "below" end,
                            set = function(_, v) GetConfig().anchorSide = v; if WildCHUDCastbars.castBar then WildCHUDCastbars:UpdateCastBarLayout() end end,
                            hidden = function() return (GetConfig().anchorTo or "screen") == "screen" end,
                        },
                        anchorGap = {
                            type = "range",
                            name = "Gap",
                            min = -50, max = 100, step = 1,
                            order = 1.72,
                            get = function() return GetConfig().anchorGap or 2 end,
                            set = function(_, v) GetConfig().anchorGap = v; if WildCHUDCastbars.castBar then WildCHUDCastbars:UpdateCastBarLayout() end end,
                            hidden = function() return (GetConfig().anchorTo or "screen") == "screen" end,
                        },
                        anchorNudgeX = {
                            type = "range",
                            name = "Nudge Left / Right",
                            min = -200, max = 200, step = 1,
                            order = 1.73,
                            get = function() return GetConfig().anchorNudgeX or 0 end,
                            set = function(_, v) GetConfig().anchorNudgeX = v; if WildCHUDCastbars.castBar then WildCHUDCastbars:UpdateCastBarLayout() end end,
                            hidden = function() return (GetConfig().anchorTo or "screen") == "screen" end,
                        },
                        width = {
                            type = "range",
                            name = "Width",
                            min = 100, max = 600, step = 1,
                            order = 2,
                            get = function()
                                local cfg = GetConfig()
                                return tonumber(cfg.width) or 220
                            end,
                            set = function(_, val)
                                local cfg = GetConfig()
                                cfg.width = val
                                if WildCHUDCastbars.castBar then WildCHUDCastbars:UpdateCastBarLayout() end
                            end,
                            disabled = function()
                                local cfg = GetConfig()
                                local mode = cfg and cfg.widthSyncMode or "set"
                                return mode ~= "set"
                            end,
                        },
                        height = {
                            type = "range",
                            name = "Height",
                            min = 10, max = 100, step = 1,
                            order = 3,
                            get = function()
                                local cfg = GetConfig()
                                return tonumber(cfg.height) or 24
                            end,
                            set = function(_, val)
                                local cfg = GetConfig()
                                cfg.height = val
                                if WildCHUDCastbars.castBar then WildCHUDCastbars:UpdateCastBarLayout() end
                            end,
                        },
                        iconOffsetY = {
                            type = "range",
                            name = "Icon Y (up / down)",
                            min = -100, max = 100, step = 1,
                            order = 4.2,
                            get = function() return GetConfig().iconOffsetY or 0 end,
                            set = function(_, val)
                                GetConfig().iconOffsetY = val
                                if WildCHUDCastbars.castBar then WildCHUDCastbars:UpdateCastBarLayout() end
                            end,
                        },
                        iconOffsetX = {
                            type = "range",
                            name = "Icon X (left / right)",
                            min = -100, max = 100, step = 1,
                            order = 4.21,
                            get = function() return GetConfig().iconOffsetX or 0 end,
                            set = function(_, val)
                                GetConfig().iconOffsetX = val
                                if WildCHUDCastbars.castBar then WildCHUDCastbars:UpdateCastBarLayout() end
                            end,
                        },
                        iconSize = {
                            type = "range",
                            name = "Icon Size",
                            min = 16, max = 64, step = 1,
                            order = 4.22,
                            desc = "Sets width and height together.",
                            get = function() return GetConfig().iconSize or 24 end,
                            set = function(_, val)
                                local c = GetConfig()
                                c.iconSize = val; c.iconWidth = nil; c.iconHeight = nil
                                if WildCHUDCastbars.castBar then WildCHUDCastbars:UpdateCastBarLayout() end
                            end,
                        },
                        iconWidth = {
                            type = "range", name = "Icon Width", min = 8, max = 80, step = 1, order = 4.23,
                            get = function() local w = WildCHUDCastbar_IconSize(GetConfig()); return w end,
                            set = function(_, val)
                                GetConfig().iconWidth = val
                                if WildCHUDCastbars.castBar then WildCHUDCastbars:UpdateCastBarLayout() end
                            end,
                        },
                        iconHeight = {
                            type = "range", name = "Icon Height", min = 8, max = 80, step = 1, order = 4.24,
                            disabled = function() return GetConfig().iconMatchHeight end,
                            get = function() local _, h = WildCHUDCastbar_IconSize(GetConfig()); return h end,
                            set = function(_, val)
                                GetConfig().iconHeight = val
                                if WildCHUDCastbars.castBar then WildCHUDCastbars:UpdateCastBarLayout() end
                            end,
                        },
                        iconMatchHeight = {
                            type = "toggle", name = "Icon: match bar height", order = 4.25,
                            desc = "The icon is always exactly as tall as the bar, so its border lines up with the bar's.",
                            get = function() return GetConfig().iconMatchHeight == true end,
                            set = function(_, val)
                                GetConfig().iconMatchHeight = val
                                if WildCHUDCastbars.castBar then WildCHUDCastbars:UpdateCastBarLayout() end
                            end,
                        },
                        bgColor = {
                            type = "color",
                            name = "Background Color",
                            order = 4.3,
                            hasAlpha = true,
                            get = function()
                                local c = GetConfig().bgColor or {0,0,0,1}
                                if c.r then return c.r, c.g, c.b, c.a end
                                return c[1] or 0, c[2] or 0, c[3] or 0, c[4] or 1
                            end,
                            set = function(_, r, g, b, a)
                                GetConfig().bgColor = {r, g, b, a}
                                if WildCHUDCastbars.castBar and WildCHUDCastbars.castBar.bg then
                                    WildCHUDCastbars.castBar.bg:SetColorTexture(r, g, b, a)
                                end
                            end,
                        },
                        bgAlpha = {
                            type = "range",
                            name = "Background Transparency",
                            min = 0, max = 1, step = 0.01,
                            order = 4.31,
                            get = function()
                                local c = GetConfig().bgColor or {0,0,0,1}
                                return c[4] or c.a or 1
                            end,
                            set = function(_, val)
                                local c = GetConfig().bgColor or {0,0,0,1}
                                c[4] = val
                                GetConfig().bgColor = c
                                if WildCHUDCastbars.castBar and WildCHUDCastbars.castBar.bg then
                                    local r, g, b = c[1] or 0, c[2] or 0, c[3] or 0
                                    WildCHUDCastbars.castBar.bg:SetColorTexture(r, g, b, val)
                                end
                            end,
                        },
                        showCastIcon = {
                            type = "toggle",
                            name = "Show Cast Icon",
                            order = 5,
                            get = function() return GetConfig().showCastIcon ~= false end,
                            set = function(_, val)
                                GetConfig().showCastIcon = val
                                if WildCHUDCastbars.castBar and WildCHUDCastbars.castBar.iconFrame then
                                    if val then
                                        WildCHUDCastbars.castBar.iconFrame:Show()
                                    else
                                        WildCHUDCastbars.castBar.iconFrame:Hide()
                                    end
                                end
                            end,
                        },
                        showChannelTicks = {
                            type = "toggle",
                            name = "Show Channel Ticks",
                            order = 5.1,
                            get = function() return GetConfig().showChannelTicks ~= false end,
                            set = function(_, val)
                                GetConfig().showChannelTicks = val
                                if not val and WildCHUDCastbars.castBar then
                                    WildCHUDCastbars:HideChannelTicks(WildCHUDCastbars.castBar)
                                elseif val and WildCHUDCastbars.castBar and WildCHUDCastbars.castBar.isChannel then
                                    WildCHUDCastbars:OnPlayerSpellcastChannelUpdate("player")
                                end
                            end,
                        },
                        fontName = LSM and {
                            type = "select",
                            dialogControl = "LSM30_Font",
                            name = "Font",
                            order = 5.9,
                            values = function() return LSM:HashTable("font") end,
                            get = function() return GetConfig().fontName or LSM:GetDefault("font") end,
                            set = function(_, val)
                                GetConfig().fontName = val
                                GetConfig().font = LSM:Fetch("font", val)
                                if WildCHUDCastbars.castBar and GetConfig().font then
                                    local size = GetConfig().textSize or 12
                                    WildCHUDCastbars.castBar.spellName:SetFont(GetConfig().font, size, "OUTLINE")
                                    WildCHUDCastbars.castBar.timeText:SetFont(GetConfig().font, size, "OUTLINE")
                                end
                            end,
                        } or nil,
                        textSize = {
                            type = "range",
                            name = "Text Size",
                            min = 8, max = 32, step = 1,
                            order = 6,
                            get = function() return GetConfig().textSize end,
                            set = function(_, val)
                                GetConfig().textSize = val
                                if WildCHUDCastbars.castBar then
                                    local font = GetConfig().font or (LSM and LSM:Fetch("font", GetConfig().fontName or LSM:GetDefault("font"))) or GetGlobalFont()
                                    WildCHUDCastbars.castBar.spellName:SetFont(font, val, "OUTLINE")
                                    WildCHUDCastbars.castBar.timeText:SetFont(font, val, "OUTLINE")
                                end
                            end,
                        },
                        castNameAlpha = {
                        type = "range",
                        name = "Cast Name Text Visibility",
                        desc = "Set to 0 to hide cast name text, 1 to show fully.",
                        min = 0, max = 1, step = 0.01,
                        order = 5.05,
                        get = function() return GetConfig().castNameAlpha or 1 end,
                        set = function(_, val)
                            if WildCHUDCastbars.db and WildCHUDCastbars.db.profile then
                                WildCHUDCastbars.db.profile.castNameAlpha = val
                            else
                                GetConfig().castNameAlpha = val
                            end
                            if WildCHUDCastbars.castBar and WildCHUDCastbars.castBar.spellName then
                                WildCHUDCastbars.castBar.spellName:SetAlpha(val)
                                WildCHUDCastbars:UpdateCastBarLayout()
                            end
                        end,
                        },
                        timeTextAlpha = {
                        type = "range",
                        name = "Timer Text Visibility",
                        desc = "Set to 0 to hide the timer text, 1 to show fully.",
                        min = 0, max = 1, step = 0.01,
                        order = 5.06,
                        get = function() return GetConfig().timeTextAlpha or 1 end,
                        set = function(_, val)
                            if WildCHUDCastbars.db and WildCHUDCastbars.db.profile then
                                WildCHUDCastbars.db.profile.timeTextAlpha = val
                            else
                                GetConfig().timeTextAlpha = val
                            end
                            if WildCHUDCastbars.castBar and WildCHUDCastbars.castBar.timeText then
                                WildCHUDCastbars.castBar.timeText:SetAlpha(val)
                                WildCHUDCastbars:UpdateCastBarLayout()
                            end
                        end,
},
                        queueWindow = {
                            type = "range",
                            name = "Queue Window (s)",
                            min = 0.1, max = 1.0, step = 0.01,
                            order = 6.3,
                            get = function() return GetConfig().queueWindow or 0.4 end,
                            set = function(_, val)
                                GetConfig().queueWindow = val
                                if WildCHUDCastbars.castBar then WildCHUDCastbars:UpdateCastBarLayout() end
                            end,
                        },
                        queueWindowColor = {
                            type = "color",
                            name = "Queue Window Color",
                            hasAlpha = true,
                            order = 6.4,
                            get = function()
                                local c = GetConfig().queueWindowColor or {1, 0, 1, 0.5}
                                return c[1], c[2], c[3], c[4]
                            end,
                            set = function(_, r, g, b, a)
                                GetConfig().queueWindowColor = {r, g, b, a}
                                if WildCHUDCastbars.castBar then WildCHUDCastbars:UpdateCastBarLayout() end
                            end,
                        },
                        castNameOffsetX = {
                            type = "range",
                            name = "Cast Name X Offset",
                            min = -200, max = 200, step = 1,
                            order = 6.1,
                            get = function() return GetConfig().castNameOffsetX or 4 end,
                            set = function(_, val)
                                GetConfig().castNameOffsetX = val
                                if WildCHUDCastbars.castBar then WildCHUDCastbars:UpdateCastBarLayout() end
                            end,
                        },
                        castNameOffsetY = {
                            type = "range",
                            name = "Cast Name Y Offset",
                            min = -100, max = 100, step = 1,
                            order = 6.2,
                            get = function() return GetConfig().castNameOffsetY or 0 end,
                            set = function(_, val)
                                GetConfig().castNameOffsetY = val
                                if WildCHUDCastbars.castBar then WildCHUDCastbars:UpdateCastBarLayout() end
                            end,
                        },
                        offsetX = {
                            type = "range",
                            name = "X Position",
                            min = -500, max = 500, step = 1,
                            order = 7,
                            get = function() return GetConfig().offsetX end,
                            set = function(_, val)
                                GetConfig().offsetX = val
                                if WildCHUDCastbars.castBar then WildCHUDCastbars:UpdateCastBarLayout() end
                            end,
                        },
                        offsetY = {
                            type = "range",
                            name = "Y Position",
                            min = -500, max = 500, step = 1,
                            order = 8,
                            get = function() return GetConfig().offsetY end,
                            set = function(_, val)
                                GetConfig().offsetY = val
                                if WildCHUDCastbars.castBar then WildCHUDCastbars:UpdateCastBarLayout() end
                            end,
                        },
                        hideDefaultBar = {
                            type = "toggle",
                            name = "Hide Default Cast Bar",
                            order = 8.5,
                            get = function() return GetConfig().hideDefaultBar ~= false end,
                            set = function(_, val)
                                GetConfig().hideDefaultBar = val
                                if type(RobustlyHideBlizzardCastBar) == "function" then RobustlyHideBlizzardCastBar() end
                            end,
                        },
                        blizzBarScale = {
                            type = "range",
                            name = "Blizzard Cast Bar Scale (for hiding)",
                            min = 0.01, max = 1, step = 0.01,
                            order = 9,
                            get = function() return GetConfig().blizzBarScale or 0.01 end,
                            set = function(_, val)
                                GetConfig().blizzBarScale = val
                                if type(RobustlyHideBlizzardCastBar) == "function" then RobustlyHideBlizzardCastBar() end
                            end,
                        },
                        textureName = {
                            type = "select",
                            dialogControl = "LSM30_Statusbar",
                            name = "Cast Bar Texture",
                            order = 10,
                            values = function() return LSM:HashTable("statusbar") end,
                            get = function() return GetConfig().textureName or "Blizzard" end,
                            set = function(_, val)
                                GetConfig().textureName = val
                                GetConfig().texture = LSM:Fetch("statusbar", val)
                                if WildCHUDCastbars.castBar and GetConfig().texture then
                                    WildCHUDCastbars.castBar.status:SetStatusBarTexture(GetConfig().texture)
                                end
                            end,
                        },
                        ombre = {
                            type = "toggle",
                            name = "Ombre (Rainbow) Cast Bar",
                            order = 11,
                            get = function() return GetConfig().ombre ~= false end,
                            set = function(_, val)
                                GetConfig().ombre = val
                            end,
                        },
                        colorMode = {
                            type = "select",
                            name = "Cast Bar Color Mode",
                            order = 12,
                            values = { class = "Class Color", ombre = "Ombre (Rainbow)", custom = "Custom Color" },
                            get = function() return GetConfig().colorMode or "class" end,
                            set = function(_, val)
                                GetConfig().colorMode = val
                                if WildCHUDCastbars.castBar then WildCHUDCastbars:UpdateCastBarLayout() end
                            end,
                        },
                        customColor = {
                            type = "color",
                            name = "Gradient Start Color",
                            order = 13,
                            hasAlpha = true,
                            get = function()
                                local c = GetConfig().customColor or {1,1,1,1}
                                if type(c) == "table" then
                                    if c.r then
                                        return tonumber(c.r) or 1, tonumber(c.g) or 1, tonumber(c.b) or 1, tonumber(c.a) or 1
                                    else
                                        return tonumber(c[1]) or 1, tonumber(c[2]) or 1, tonumber(c[3]) or 1, tonumber(c[4]) or 1
                                    end
                                end
                                return 1,1,1,1
                            end,
                            set = function(_, r, g, b, a)
                                GetConfig().customColor = {r=r, g=g, b=b, a=a}
                                if WildCHUDCastbars.castBar then WildCHUDCastbars:UpdateCastBarLayout() end
                            end,
                            hidden = function() return GetConfig().colorMode ~= "custom" end,
                        },
                        customColor2 = {
                            type = "color",
                            name = "Gradient End Color",
                            order = 14,
                            hasAlpha = true,
                            get = function()
                                local c = GetConfig().customColor2 or {1,1,1,1}
                                if type(c) == "table" then
                                    if c.r then
                                        return tonumber(c.r) or 1, tonumber(c.g) or 1, tonumber(c.b) or 1, tonumber(c.a) or 1
                                    else
                                        return tonumber(c[1]) or 1, tonumber(c[2]) or 1, tonumber(c[3]) or 1, tonumber(c[4]) or 1
                                    end
                                end
                                return 1,1,1,1
                            end,
                            set = function(_, r, g, b, a)
                                GetConfig().customColor2 = {r=r, g=g, b=b, a=a}
                                if WildCHUDCastbars.castBar then WildCHUDCastbars:UpdateCastBarLayout() end
                            end,
                            hidden = function() return GetConfig().colorMode ~= "custom" end,
                        },
                        empowerColors = {
                            type = "group",
                            name = "Empower Cast Colors",
                            hidden = function() return WildCHUDCastbar_Compat ~= nil and not WildCHUDCastbar_Compat.HAS_EMPOWER end,
                            inline = true,
                            order = 100,
                            args = (function()
                                local args = {
                                    header = {
                                        type = "header",
                                        name = "Empower Cast Colors",
                                        order = 1,
                                    },
                                }
                                for i = 1, 4 do
                                    for i = 1, 5 do
                                        args["stage"..i] = {
                                            type = "color",
                                            name = "Stage "..i.." Tick",
                                            hasAlpha = true,
                                            order = 10 + i,
                                            get = function()
                                                local cfg = GetConfig()
                                                local c = cfg and cfg.empowerStageColors and cfg.empowerStageColors[i] or {1,1,1,1}
                                                return c[1], c[2], c[3], c[4]
                                            end,
                                            set = function(_, r, g, b, a)
                                                local cfg = GetConfig()
                                                if cfg and cfg.empowerStageColors then cfg.empowerStageColors[i] = {r, g, b, a} end
                                                if WildCHUDCastbars.castBar then WildCHUDCastbars:UpdateCastBarLayout() end
                                            end,
                                        }
                                        args["seg"..i] = {
                                            type = "color",
                                            name = "Stage "..i.." Segment",
                                            hasAlpha = true,
                                            order = 20 + i,
                                            get = function()
                                                local cfg = GetConfig()
                                                local c = cfg and cfg.empowerSegColors and cfg.empowerSegColors[i] or {1,1,1,1}
                                                return c[1], c[2], c[3], c[4]
                                            end,
                                            set = function(_, r, g, b, a)
                                                local cfg = GetConfig()
                                                if cfg and cfg.empowerSegColors then cfg.empowerSegColors[i] = {r, g, b, a} end
                                                if WildCHUDCastbars.castBar then WildCHUDCastbars:UpdateCastBarLayout() end
                                            end,
                                        }
                                    end
                                end
                                return args
                            end)(),
                        },
                    },
                },
            },
        }
        -- Target Cast Bar options group
        WildCHUDCastbars.optionsTable.args.targetcastbar = {
            type = "group",
            name = "Target Cast Bar",
            order = 2,
            args = {
                previewbutton = {
                    type = "execute",
                    name = "Preview (click again to lock)",
                    order = 0.5,
                    width = "full",
                    func = function()
                        if not WildCHUDCastbars.targetPreviewActive then
                            WildCHUDCastbars:ShowTargetPreviewCastBar()
                            local bar = WildCHUDCastbars.targetCastBar
                            if bar then
                                bar:EnableMouse(true); bar:SetMovable(true); bar:RegisterForDrag("LeftButton")
                                bar:SetScript("OnDragStart", function(s) s:StartMoving() end)
                                bar:SetScript("OnDragStop", function(s)
                                    s:StopMovingOrSizing()
                                    local point, _, _, x, y = s:GetPoint()
                                    local cfg = WildCHUDCastbars.db.profile.target
                                    cfg.anchorPoint = point; cfg.offsetX = x; cfg.offsetY = y
                                end)
                            end
                        else
                            WildCHUDCastbars:HideTargetPreviewCastBar()
                            local bar = WildCHUDCastbars.targetCastBar
                            if bar then
                                bar:EnableMouse(false); bar:SetMovable(false); bar:RegisterForDrag()
                                bar:SetScript("OnDragStart", nil); bar:SetScript("OnDragStop", nil)
                            end
                        end
                    end,
                },
                enabled = {
                    type = "toggle", name = "Enable", order = 1,
                    get = function() return WildCHUDCastbars.db.profile.target.enabled ~= false end,
                    set = function(_, val)
                        WildCHUDCastbars.db.profile.target.enabled = val
                        if WildCHUDCastbars.targetCastBar then
                            if val then WildCHUDCastbars.targetCastBar:Show() else WildCHUDCastbars.targetCastBar:Hide() end
                        end
                    end,
                },
                interruptibleColor = {
                    type = "color", name = "Interruptible Color", order = 2, hasAlpha = true,
                    get = function()
                        local c = WildCHUDCastbars.db.profile.target.castBarColor or {0,1,0,1}
                        return c[1], c[2], c[3], c[4]
                    end,
                    set = function(_, r, g, b, a)
                        WildCHUDCastbars.db.profile.target.castBarColor = {r,g,b,a}
                    end,
                },
                protectedColor = {
                    type = "color", name = "Protected Color", order = 3, hasAlpha = true,
                    get = function()
                        local c = WildCHUDCastbars.db.profile.target.castBarProtectedColor or {1,0.5,0,1}
                        return c[1], c[2], c[3], c[4]
                    end,
                    set = function(_, r, g, b, a)
                        WildCHUDCastbars.db.profile.target.castBarProtectedColor = {r,g,b,a}
                    end,
                },
                textureName = {
                    type = "select", dialogControl = "LSM30_Statusbar", name = "Texture", order = 4,
                    values = function() local LSM = LibStub("LibSharedMedia-3.0", true); return LSM and LSM:HashTable("statusbar") or {} end,
                    get = function() return WildCHUDCastbars.db.profile.target.textureName or "Blizzard" end,
                    set = function(_, val)
                        local LSM = LibStub("LibSharedMedia-3.0", true)
                        WildCHUDCastbars.db.profile.target.textureName = val
                        if LSM then WildCHUDCastbars.db.profile.target.texture = LSM:Fetch("statusbar", val) end
                        if WildCHUDCastbars.targetCastBar and WildCHUDCastbars.db.profile.target.texture then
                            WildCHUDCastbars.targetCastBar.status:SetStatusBarTexture(WildCHUDCastbars.db.profile.target.texture)
                        end
                    end,
                },
                width = {
                    type = "range", name = "Width", order = 5, min = 100, max = 600, step = 1,
                    get = function() return WildCHUDCastbars.db.profile.target.width or 220 end,
                    set = function(_, val)
                        WildCHUDCastbars.db.profile.target.width = val
                        if WildCHUDCastbars.targetCastBar then WildCHUDCastbars.targetCastBar:SetWidth(val) end
                    end,
                },
                height = {
                    type = "range", name = "Height", order = 6, min = 10, max = 60, step = 1,
                    get = function() return WildCHUDCastbars.db.profile.target.height or 18 end,
                    set = function(_, val)
                        WildCHUDCastbars.db.profile.target.height = val
                        if WildCHUDCastbars.targetCastBar then WildCHUDCastbars.targetCastBar:SetHeight(val) end
                    end,
                },
                iconSize = {
                    type = "range", name = "Icon Size", order = 7, min = 10, max = 60, step = 1,
                    get = function() return WildCHUDCastbars.db.profile.target.iconSize or 18 end,
                    set = function(_, val)
                        local c = WildCHUDCastbars.db.profile.target; c.iconSize = val; c.iconWidth = nil; c.iconHeight = nil
                        if WildCHUDCastbars.targetCastBar then WildCHUDCastbars:UpdateTargetCastBarLayout() end
                    end,
                },
                iconWidth = {
                    type = "range", name = "Icon Width", order = 7.1, min = 8, max = 80, step = 1,
                    get = function() local w = WildCHUDCastbar_IconSize(WildCHUDCastbars.db.profile.target); return w end,
                    set = function(_, val) WildCHUDCastbars.db.profile.target.iconWidth = val; if WildCHUDCastbars.targetCastBar then WildCHUDCastbars:UpdateTargetCastBarLayout() end end,
                },
                iconHeight = {
                    type = "range", name = "Icon Height", order = 7.2, min = 8, max = 80, step = 1,
                    disabled = function() return WildCHUDCastbars.db.profile.target.iconMatchHeight end,
                    get = function() local _, h = WildCHUDCastbar_IconSize(WildCHUDCastbars.db.profile.target); return h end,
                    set = function(_, val) WildCHUDCastbars.db.profile.target.iconHeight = val; if WildCHUDCastbars.targetCastBar then WildCHUDCastbars:UpdateTargetCastBarLayout() end end,
                },
                iconMatchHeight = {
                    type = "toggle", name = "Icon: match bar height", order = 7.3,
                    desc = "The icon is always exactly as tall as the bar, so its border lines up with the bar's.",
                    get = function() return WildCHUDCastbars.db.profile.target.iconMatchHeight == true end,
                    set = function(_, val) WildCHUDCastbars.db.profile.target.iconMatchHeight = val; if WildCHUDCastbars.targetCastBar then WildCHUDCastbars:UpdateTargetCastBarLayout() end end,
                },
                iconOffsetX = {
                    type = "range", name = "Icon X (left / right)", order = 8, min = -100, max = 100, step = 1,
                    get = function() return WildCHUDCastbars.db.profile.target.iconOffsetX or 0 end,
                    set = function(_, val)
                        WildCHUDCastbars.db.profile.target.iconOffsetX = val
                        if WildCHUDCastbars.targetCastBar then WildCHUDCastbars:UpdateTargetCastBarLayout() end
                    end,
                },
                iconOffsetY = {
                    type = "range", name = "Icon Y (up / down)", order = 9, min = -100, max = 100, step = 1,
                    get = function() return WildCHUDCastbars.db.profile.target.iconOffsetY or 0 end,
                    set = function(_, val)
                        WildCHUDCastbars.db.profile.target.iconOffsetY = val
                        if WildCHUDCastbars.targetCastBar then WildCHUDCastbars:UpdateTargetCastBarLayout() end
                    end,
                },
                textSize = {
                    type = "range", name = "Text Size", order = 10, min = 8, max = 32, step = 1,
                    get = function() return WildCHUDCastbars.db.profile.target.textSize or 12 end,
                    set = function(_, val)
                        WildCHUDCastbars.db.profile.target.textSize = val
                        if WildCHUDCastbars.targetCastBar then
                            local LSM = LibStub("LibSharedMedia-3.0", true)
                            local font = WildCHUDCastbars.db.profile.target.font
                                or (LSM and LSM:Fetch("font", WildCHUDCastbars.db.profile.target.fontName or (LSM.GetDefault and LSM:GetDefault("font"))))
                                or GameFontHighlightSmall:GetFont()
                            WildCHUDCastbars.targetCastBar.spellName:SetFont(font, val, "OUTLINE")
                            WildCHUDCastbars.targetCastBar.timeText:SetFont(font, val, "OUTLINE")
                        end
                    end,
                },
                fontName = {
                    type = "select", dialogControl = "LSM30_Font", name = "Font", order = 11,
                    values = function() local LSM = LibStub("LibSharedMedia-3.0", true); return LSM and LSM:HashTable("font") or {} end,
                    get = function()
                        local LSM = LibStub("LibSharedMedia-3.0", true)
                        return WildCHUDCastbars.db.profile.target.fontName or (LSM and LSM.GetDefault and LSM:GetDefault("font")) or ""
                    end,
                    set = function(_, val)
                        local LSM = LibStub("LibSharedMedia-3.0", true)
                        WildCHUDCastbars.db.profile.target.fontName = val
                        if LSM then WildCHUDCastbars.db.profile.target.font = LSM:Fetch("font", val) end
                        if WildCHUDCastbars.targetCastBar and WildCHUDCastbars.db.profile.target.font then
                            local size = WildCHUDCastbars.db.profile.target.textSize or 12
                            WildCHUDCastbars.targetCastBar.spellName:SetFont(WildCHUDCastbars.db.profile.target.font, size, "OUTLINE")
                            WildCHUDCastbars.targetCastBar.timeText:SetFont(WildCHUDCastbars.db.profile.target.font, size, "OUTLINE")
                        end
                    end,
                },
                offsetX = {
                    type = "range", name = "X Position", order = 12, min = -1000, max = 1000, step = 1,
                    get = function() return WildCHUDCastbars.db.profile.target.offsetX or 0 end,
                    set = function(_, val)
                        WildCHUDCastbars.db.profile.target.offsetX = val
                        if WildCHUDCastbars.targetCastBar then
                            local cfg = WildCHUDCastbars.db.profile.target
                            WildCHUDCastbars.targetCastBar:ClearAllPoints()
                            WildCHUDCastbars.targetCastBar:SetPoint(cfg.anchorPoint or "CENTER", UIParent, cfg.anchorPoint or "CENTER", val, cfg.offsetY or 0)
                        end
                    end,
                },
                offsetY = {
                    type = "range", name = "Y Position", order = 13, min = -1000, max = 1000, step = 1,
                    get = function() return WildCHUDCastbars.db.profile.target.offsetY or 0 end,
                    set = function(_, val)
                        WildCHUDCastbars.db.profile.target.offsetY = val
                        if WildCHUDCastbars.targetCastBar then
                            local cfg = WildCHUDCastbars.db.profile.target
                            WildCHUDCastbars.targetCastBar:ClearAllPoints()
                            WildCHUDCastbars.targetCastBar:SetPoint(cfg.anchorPoint or "CENTER", UIParent, cfg.anchorPoint or "CENTER", cfg.offsetX or 0, val)
                        end
                    end,
                },
                castNameOffsetX = {
                    type = "range", name = "Cast Name X Offset", order = 14, min = -200, max = 200, step = 1,
                    get = function() return WildCHUDCastbars.db.profile.target.castNameOffsetX or 0 end,
                    set = function(_, val)
                        WildCHUDCastbars.db.profile.target.castNameOffsetX = val
                        if WildCHUDCastbars.targetCastBar and WildCHUDCastbars.targetCastBar.spellName then
                            local y = WildCHUDCastbars.db.profile.target.castNameOffsetY or 0
                            WildCHUDCastbars.targetCastBar.spellName:ClearAllPoints()
                            WildCHUDCastbars.targetCastBar.spellName:SetPoint("LEFT", WildCHUDCastbars.targetCastBar.status, "LEFT", 4 + val, y)
                        end
                    end,
                },
                castNameOffsetY = {
                    type = "range", name = "Cast Name Y Offset", order = 15, min = -100, max = 100, step = 1,
                    get = function() return WildCHUDCastbars.db.profile.target.castNameOffsetY or 0 end,
                    set = function(_, val)
                        WildCHUDCastbars.db.profile.target.castNameOffsetY = val
                        if WildCHUDCastbars.targetCastBar and WildCHUDCastbars.targetCastBar.spellName then
                            local x = WildCHUDCastbars.db.profile.target.castNameOffsetX or 0
                            WildCHUDCastbars.targetCastBar.spellName:ClearAllPoints()
                            WildCHUDCastbars.targetCastBar.spellName:SetPoint("LEFT", WildCHUDCastbars.targetCastBar.status, "LEFT", 4 + x, val)
                        end
                    end,
                },
                showCastIcon = {
                    type = "toggle", name = "Show Icon", order = 16,
                    get = function() return WildCHUDCastbars.db.profile.target.showCastIcon ~= false end,
                    set = function(_, val)
                        WildCHUDCastbars.db.profile.target.showCastIcon = val
                        if WildCHUDCastbars.targetCastBar and WildCHUDCastbars.targetCastBar.iconFrame then
                            WildCHUDCastbars.targetCastBar.iconFrame:SetShown(val)
                        end
                    end,
                },
                showChannelTicks = {
                    type = "toggle", name = "Show Channel Ticks", order = 16.1,
                    get = function() return WildCHUDCastbars.db.profile.target.showChannelTicks ~= false end,
                    set = function(_, val)
                        local cfg = WildCHUDCastbars.db.profile.target
                        cfg.showChannelTicks = val
                        local bar = WildCHUDCastbars.targetCastBar
                        if not bar then return end
                        if val then
                            local _, _, _, _, _, _, _, spellID = UnitChannelInfo("target")
                            WildCHUDCastbars:ShowOtherChannelTicks(bar, spellID, cfg)
                        else
                            WildCHUDCastbars:HideOtherChannelTicks(bar)
                        end
                    end,
                },
                hideDefaultBar = {
                    type = "toggle", name = "Hide Default Target Cast Bar", order = 17,
                    get = function() return WildCHUDCastbars.db.profile.target.hideDefaultBar ~= false end,
                    set = function(_, val)
                        WildCHUDCastbars.db.profile.target.hideDefaultBar = val
                        HideBlizzardTargetCastBar()
                    end,
                },
                blizzBarScale = {
                    type = "range", name = "Blizzard Bar Scale (hide = near 0)", order = 17, min = 0, max = 1, step = 0.01,
                    get = function() return WildCHUDCastbars.db.profile.target.blizzBarScale or 0.01 end,
                    set = function(_, val)
                        WildCHUDCastbars.db.profile.target.blizzBarScale = val
                        if WildCHUDCastbars.ApplyBlizzCastbarScale then WildCHUDCastbars:ApplyBlizzCastbarScale(val) end
                    end,
                },
                bgColor = {
                    type = "color", name = "Background Color", order = 18, hasAlpha = true,
                    get = function()
                        local c = WildCHUDCastbars.db.profile.target.bgColor or {0,0,0,1}
                        return c[1], c[2], c[3], c[4]
                    end,
                    set = function(_, r, g, b, a)
                        WildCHUDCastbars.db.profile.target.bgColor = {r,g,b,a}
                        if WildCHUDCastbars.targetCastBar and WildCHUDCastbars.targetCastBar.bg then
                            WildCHUDCastbars.targetCastBar.bg:SetColorTexture(r,g,b,a)
                        end
                    end,
                },
            },
        }
        -- Focus Cast Bar options group
        WildCHUDCastbars.optionsTable.args.focuscastbar = {
            type = "group",
            name = "Focus Cast Bar",
            order = 3,
            args = {
                previewbutton = {
                    type = "execute",
                    name = "Preview (click again to lock)",
                    order = 0.5,
                    width = "full",
                    func = function()
                        local FCB = _G.WildCHUDCastbarFocus
                        if not FCB then return end
                        if not FCB.focusPreviewActive then
                            FCB:ShowFocusPreviewCastBar()
                            local bar = FCB.castBar
                            if bar then
                                bar:EnableMouse(true); bar:SetMovable(true); bar:RegisterForDrag("LeftButton")
                                bar:SetScript("OnDragStart", function(s) s:StartMoving() end)
                                bar:SetScript("OnDragStop", function(s)
                                    s:StopMovingOrSizing()
                                    local point, _, _, x, y = s:GetPoint()
                                    local cfg = WildCHUDCastbars.db.profile.focus
                                    cfg.anchorPoint = point; cfg.offsetX = x; cfg.offsetY = y
                                end)
                            end
                        else
                            FCB:HideFocusPreviewCastBar()
                            local bar = FCB.castBar
                            if bar then
                                bar:EnableMouse(false); bar:SetMovable(false); bar:RegisterForDrag()
                                bar:SetScript("OnDragStart", nil); bar:SetScript("OnDragStop", nil)
                            end
                        end
                    end,
                },
                enabled = {
                    type = "toggle", name = "Enable", order = 1,
                    get = function() return WildCHUDCastbars.db.profile.focus.enabled ~= false end,
                    set = function(_, val)
                        WildCHUDCastbars.db.profile.focus.enabled = val
                        local FCB = _G.WildCHUDCastbarFocus
                        if FCB and FCB.castBar then
                            if val then FCB.castBar:Show() else FCB.castBar:Hide() end
                        end
                    end,
                },
                interruptibleColor = {
                    type = "color", name = "Interruptible Color", order = 2, hasAlpha = true,
                    get = function()
                        local c = WildCHUDCastbars.db.profile.focus.castBarColor or {0,1,0,1}
                        return c[1], c[2], c[3], c[4]
                    end,
                    set = function(_, r, g, b, a)
                        WildCHUDCastbars.db.profile.focus.castBarColor = {r,g,b,a}
                    end,
                },
                protectedColor = {
                    type = "color", name = "Protected Color", order = 3, hasAlpha = true,
                    get = function()
                        local c = WildCHUDCastbars.db.profile.focus.castBarProtectedColor or {1,0.5,0,1}
                        return c[1], c[2], c[3], c[4]
                    end,
                    set = function(_, r, g, b, a)
                        WildCHUDCastbars.db.profile.focus.castBarProtectedColor = {r,g,b,a}
                    end,
                },
                textureName = {
                    type = "select", dialogControl = "LSM30_Statusbar", name = "Texture", order = 4,
                    values = function() local LSM = LibStub("LibSharedMedia-3.0", true); return LSM and LSM:HashTable("statusbar") or {} end,
                    get = function() return WildCHUDCastbars.db.profile.focus.textureName or "Blizzard" end,
                    set = function(_, val)
                        local LSM = LibStub("LibSharedMedia-3.0", true)
                        WildCHUDCastbars.db.profile.focus.textureName = val
                        if LSM then WildCHUDCastbars.db.profile.focus.texture = LSM:Fetch("statusbar", val) end
                        local FCB = _G.WildCHUDCastbarFocus
                        if FCB and FCB.castBar and WildCHUDCastbars.db.profile.focus.texture then
                            FCB.castBar.status:SetStatusBarTexture(WildCHUDCastbars.db.profile.focus.texture)
                        end
                    end,
                },
                width = {
                    type = "range", name = "Width", order = 5, min = 100, max = 600, step = 1,
                    get = function() return WildCHUDCastbars.db.profile.focus.width or 220 end,
                    set = function(_, val)
                        WildCHUDCastbars.db.profile.focus.width = val
                        local FCB = _G.WildCHUDCastbarFocus
                        if FCB and FCB.castBar then FCB.castBar:SetWidth(val) end
                    end,
                },
                height = {
                    type = "range", name = "Height", order = 6, min = 10, max = 60, step = 1,
                    get = function() return WildCHUDCastbars.db.profile.focus.height or 18 end,
                    set = function(_, val)
                        WildCHUDCastbars.db.profile.focus.height = val
                        local FCB = _G.WildCHUDCastbarFocus
                        if FCB and FCB.castBar then FCB.castBar:SetHeight(val) end
                    end,
                },
                iconSize = {
                    type = "range", name = "Icon Size", order = 7, min = 10, max = 60, step = 1,
                    get = function() return WildCHUDCastbars.db.profile.focus.iconSize or 18 end,
                    set = function(_, val)
                        local c = WildCHUDCastbars.db.profile.focus; c.iconSize = val; c.iconWidth = nil; c.iconHeight = nil
                        local FCB = _G.WildCHUDCastbarFocus; if FCB and FCB.castBar and FCB.UpdateCastBarLayout then FCB:UpdateCastBarLayout() end
                    end,
                },
                iconWidth = {
                    type = "range", name = "Icon Width", order = 7.1, min = 8, max = 80, step = 1,
                    get = function() local w = WildCHUDCastbar_IconSize(WildCHUDCastbars.db.profile.focus); return w end,
                    set = function(_, val) WildCHUDCastbars.db.profile.focus.iconWidth = val; local FCB = _G.WildCHUDCastbarFocus; if FCB and FCB.castBar and FCB.UpdateCastBarLayout then FCB:UpdateCastBarLayout() end end,
                },
                iconHeight = {
                    type = "range", name = "Icon Height", order = 7.2, min = 8, max = 80, step = 1,
                    disabled = function() return WildCHUDCastbars.db.profile.focus.iconMatchHeight end,
                    get = function() local _, h = WildCHUDCastbar_IconSize(WildCHUDCastbars.db.profile.focus); return h end,
                    set = function(_, val) WildCHUDCastbars.db.profile.focus.iconHeight = val; local FCB = _G.WildCHUDCastbarFocus; if FCB and FCB.castBar and FCB.UpdateCastBarLayout then FCB:UpdateCastBarLayout() end end,
                },
                iconMatchHeight = {
                    type = "toggle", name = "Icon: match bar height", order = 7.3,
                    desc = "The icon is always exactly as tall as the bar, so its border lines up with the bar's.",
                    get = function() return WildCHUDCastbars.db.profile.focus.iconMatchHeight == true end,
                    set = function(_, val) WildCHUDCastbars.db.profile.focus.iconMatchHeight = val; local FCB = _G.WildCHUDCastbarFocus; if FCB and FCB.castBar and FCB.UpdateCastBarLayout then FCB:UpdateCastBarLayout() end end,
                },
                iconOffsetX = {
                    type = "range", name = "Icon X (left / right)", order = 8, min = -100, max = 100, step = 1,
                    get = function() return WildCHUDCastbars.db.profile.focus.iconOffsetX or 0 end,
                    set = function(_, val)
                        WildCHUDCastbars.db.profile.focus.iconOffsetX = val
                        local FCB = _G.WildCHUDCastbarFocus; if FCB and FCB.castBar and FCB.UpdateCastBarLayout then FCB:UpdateCastBarLayout() end
                    end,
                },
                iconOffsetY = {
                    type = "range", name = "Icon Y (up / down)", order = 9, min = -100, max = 100, step = 1,
                    get = function() return WildCHUDCastbars.db.profile.focus.iconOffsetY or 0 end,
                    set = function(_, val)
                        WildCHUDCastbars.db.profile.focus.iconOffsetY = val
                        local FCB = _G.WildCHUDCastbarFocus; if FCB and FCB.castBar and FCB.UpdateCastBarLayout then FCB:UpdateCastBarLayout() end
                    end,
                },
                textSize = {
                    type = "range", name = "Text Size", order = 10, min = 8, max = 32, step = 1,
                    get = function() return WildCHUDCastbars.db.profile.focus.textSize or 12 end,
                    set = function(_, val)
                        WildCHUDCastbars.db.profile.focus.textSize = val
                        local FCB = _G.WildCHUDCastbarFocus
                        if FCB and FCB.castBar then
                            local LSM = LibStub("LibSharedMedia-3.0", true)
                            local font = WildCHUDCastbars.db.profile.focus.font
                                or (LSM and LSM:Fetch("font", WildCHUDCastbars.db.profile.focus.fontName or (LSM.GetDefault and LSM:GetDefault("font"))))
                                or GameFontHighlightSmall:GetFont()
                            FCB.castBar.spellName:SetFont(font, val, "OUTLINE")
                            FCB.castBar.timeText:SetFont(font, val, "OUTLINE")
                        end
                    end,
                },
                fontName = {
                    type = "select", dialogControl = "LSM30_Font", name = "Font", order = 11,
                    values = function() local LSM = LibStub("LibSharedMedia-3.0", true); return LSM and LSM:HashTable("font") or {} end,
                    get = function()
                        local LSM = LibStub("LibSharedMedia-3.0", true)
                        return WildCHUDCastbars.db.profile.focus.fontName or (LSM and LSM.GetDefault and LSM:GetDefault("font")) or ""
                    end,
                    set = function(_, val)
                        local LSM = LibStub("LibSharedMedia-3.0", true)
                        WildCHUDCastbars.db.profile.focus.fontName = val
                        if LSM then WildCHUDCastbars.db.profile.focus.font = LSM:Fetch("font", val) end
                        local FCB = _G.WildCHUDCastbarFocus
                        if FCB and FCB.castBar and WildCHUDCastbars.db.profile.focus.font then
                            local size = WildCHUDCastbars.db.profile.focus.textSize or 12
                            FCB.castBar.spellName:SetFont(WildCHUDCastbars.db.profile.focus.font, size, "OUTLINE")
                            FCB.castBar.timeText:SetFont(WildCHUDCastbars.db.profile.focus.font, size, "OUTLINE")
                        end
                    end,
                },
                offsetX = {
                    type = "range", name = "X Position", order = 12, min = -1000, max = 1000, step = 1,
                    get = function() return WildCHUDCastbars.db.profile.focus.offsetX or 0 end,
                    set = function(_, val)
                        WildCHUDCastbars.db.profile.focus.offsetX = val
                        local FCB = _G.WildCHUDCastbarFocus
                        if FCB and FCB.castBar then
                            local cfg = WildCHUDCastbars.db.profile.focus
                            FCB.castBar:ClearAllPoints()
                            FCB.castBar:SetPoint(cfg.anchorPoint or "CENTER", UIParent, cfg.anchorPoint or "CENTER", val, cfg.offsetY or 0)
                        end
                    end,
                },
                offsetY = {
                    type = "range", name = "Y Position", order = 13, min = -1000, max = 1000, step = 1,
                    get = function() return WildCHUDCastbars.db.profile.focus.offsetY or 0 end,
                    set = function(_, val)
                        WildCHUDCastbars.db.profile.focus.offsetY = val
                        local FCB = _G.WildCHUDCastbarFocus
                        if FCB and FCB.castBar then
                            local cfg = WildCHUDCastbars.db.profile.focus
                            FCB.castBar:ClearAllPoints()
                            FCB.castBar:SetPoint(cfg.anchorPoint or "CENTER", UIParent, cfg.anchorPoint or "CENTER", cfg.offsetX or 0, val)
                        end
                    end,
                },
                castNameOffsetX = {
                    type = "range", name = "Cast Name X Offset", order = 14, min = -200, max = 200, step = 1,
                    get = function() return WildCHUDCastbars.db.profile.focus.castNameOffsetX or 0 end,
                    set = function(_, val)
                        WildCHUDCastbars.db.profile.focus.castNameOffsetX = val
                        local FCB = _G.WildCHUDCastbarFocus
                        if FCB and FCB.castBar and FCB.castBar.spellName then
                            local y = WildCHUDCastbars.db.profile.focus.castNameOffsetY or 0
                            FCB.castBar.spellName:ClearAllPoints()
                            FCB.castBar.spellName:SetPoint("LEFT", FCB.castBar.status, "LEFT", 4 + val, y)
                        end
                    end,
                },
                castNameOffsetY = {
                    type = "range", name = "Cast Name Y Offset", order = 15, min = -100, max = 100, step = 1,
                    get = function() return WildCHUDCastbars.db.profile.focus.castNameOffsetY or 0 end,
                    set = function(_, val)
                        WildCHUDCastbars.db.profile.focus.castNameOffsetY = val
                        local FCB = _G.WildCHUDCastbarFocus
                        if FCB and FCB.castBar and FCB.castBar.spellName then
                            local x = WildCHUDCastbars.db.profile.focus.castNameOffsetX or 0
                            FCB.castBar.spellName:ClearAllPoints()
                            FCB.castBar.spellName:SetPoint("LEFT", FCB.castBar.status, "LEFT", 4 + x, val)
                        end
                    end,
                },
                showCastIcon = {
                    type = "toggle", name = "Show Icon", order = 16,
                    get = function() return WildCHUDCastbars.db.profile.focus.showCastIcon ~= false end,
                    set = function(_, val)
                        WildCHUDCastbars.db.profile.focus.showCastIcon = val
                        local FCB = _G.WildCHUDCastbarFocus
                        if FCB and FCB.castBar and FCB.castBar.iconFrame then
                            FCB.castBar.iconFrame:SetShown(val)
                        end
                    end,
                },
                showChannelTicks = {
                    type = "toggle", name = "Show Channel Ticks", order = 16.1,
                    get = function() return WildCHUDCastbars.db.profile.focus.showChannelTicks ~= false end,
                    set = function(_, val)
                        local cfg = WildCHUDCastbars.db.profile.focus
                        cfg.showChannelTicks = val
                        local FCB = _G.WildCHUDCastbarFocus
                        local bar = FCB and FCB.castBar
                        if not bar then return end
                        if val then
                            local _, _, _, _, _, _, _, spellID = UnitChannelInfo("focus")
                            WildCHUDCastbars:ShowOtherChannelTicks(bar, spellID, cfg)
                        else
                            WildCHUDCastbars:HideOtherChannelTicks(bar)
                        end
                    end,
                },
                hideDefaultBar = {
                    type = "toggle", name = "Hide Default Focus Cast Bar", order = 17,
                    get = function() return WildCHUDCastbars.db.profile.focus.hideDefaultBar ~= false end,
                    set = function(_, val)
                        WildCHUDCastbars.db.profile.focus.hideDefaultBar = val
                        HideBlizzardWildCHUDFocusCastBar()
                    end,
                },
                blizzBarScale = {
                    type = "range", name = "Blizzard Bar Scale (hide = near 0)", order = 17, min = 0, max = 1, step = 0.01,
                    get = function() return WildCHUDCastbars.db.profile.focus.blizzBarScale or 0.01 end,
                    set = function(_, val)
                        WildCHUDCastbars.db.profile.focus.blizzBarScale = val
                        local FCB = _G.WildCHUDCastbarFocus
                        if FCB and FCB.ApplyBlizzCastbarScale then FCB:ApplyBlizzCastbarScale(val) end
                    end,
                },
                bgColor = {
                    type = "color", name = "Background Color", order = 18, hasAlpha = true,
                    get = function()
                        local c = WildCHUDCastbars.db.profile.focus.bgColor or {0,0,0,1}
                        return c[1], c[2], c[3], c[4]
                    end,
                    set = function(_, r, g, b, a)
                        WildCHUDCastbars.db.profile.focus.bgColor = {r,g,b,a}
                        local FCB = _G.WildCHUDCastbarFocus
                        if FCB and FCB.castBar and FCB.castBar.bg then
                            FCB.castBar.bg:SetColorTexture(r,g,b,a)
                        end
                    end,
                },
            },
        }
        WildCHUDCastbars.optionsTable.args.profiles = AceDBOptions:GetOptionsTable(WildCHUDCastbars.db)
WildCHUDCastbars.optionsTable.args.profiles.order = 100

-- Add LibDualSpec support for profile options
local LibDualSpec = LibStub and LibStub("LibDualSpec-1.0", true)
if LibDualSpec and not (WildCHUDCastbar_Compat and WildCHUDCastbar_Compat.IS_FOREVER) then
    pcall(LibDualSpec.EnhanceOptions, LibDualSpec, WildCHUDCastbars.optionsTable.args.profiles, WildCHUDCastbars.db)
end

AceConfig:RegisterOptionsTable("WildCHUDCastbars", WildCHUDCastbars.optionsTable)
    end
    AceConfigDialog:Open("WildCHUDCastbars")

end-- Use this function for Essential sync mode to match the Edit Mode selection box:
local function GetEssentialWidthEditModeBox()
    local selectionBox = _G["EssentialCooldownViewer.Selection"]
    if selectionBox and selectionBox:IsShown() then
        return selectionBox:GetWidth()
    end
    return nil
end

-- Replace your current Essential sync width logic with:
-- width = GetEssentialWidthEditModeBox() or fallbackWidth

-- Use this function for Utility sync mode to match the Edit Mode selection box:
local function GetUtilityWidthEditModeBox()
    local selectionBox = _G["UtilityCooldownViewer.Selection"]
    if selectionBox and selectionBox:IsShown() then
        return selectionBox:GetWidth()
    end
    return nil
end

-- Replace your current Utility sync width logic with:
-- width = GetUtilityWidthEditModeBox() or fallbackWidth