-- ======================================================
-- WildCHUDCastbars :: Features
--  * Spark           bright moving edge on every castbar
--  * Latency zone    red end-zone = your ping (player bar)
--  * Cast target     "Spell > Target" on the player bar
--  * Interrupt feedback  bar flashes "Interrupted" / "Failed" and fades
--  * Success feedback    bar flashes "Success" when a cast finishes (optional)
--  * Pet castbar     optional bar for your pet's casts
-- Everything here sits on top of the existing bars (hooks, no rewrites),
-- and nothing runs while its feature is switched off.
-- ======================================================

local WildCHUDCastbars = _G.WildCHUDCastbars
local C = _G.WildCHUDCastbar_Compat
if not WildCHUDCastbars or not C then return end

local Features = {}
WildCHUDCastbars.Features = Features

local SPARK_TEX = "Interface\\CastingBar\\UI-CastingBar-Spark"
local WHITE = "Interface\\Buttons\\WHITE8X8"

local function Profile()
    return WildCHUDCastbars.db and WildCHUDCastbars.db.profile or nil
end
local function Feat()
    local p = Profile()
    return (p and p.features) or {}
end
local function Col(c, dr, dg, db, da)
    if type(c) ~= "table" then return dr, dg, db, da end
    if c.r then return c.r or dr, c.g or dg, c.b or db, c.a or da end
    return c[1] or dr, c[2] or dg, c[3] or db, c[4] or da
end

-- run fn after obj:method(...)
local function After(obj, method, fn)
    local orig = obj and obj[method]
    if type(orig) ~= "function" then return end
    obj[method] = function(...)
        local a, b, c, d = orig(...)
        fn(...)
        return a, b, c, d
    end
end

-- ------------------------------------------------------------
-- Spark
-- ------------------------------------------------------------
local function UpdateSpark(bar)
    if not bar or not bar.status then return end
    local sp = bar.pcbSpark
    if not sp then
        sp = bar.status:CreateTexture(nil, "OVERLAY", nil, 7)
        sp:SetTexture(SPARK_TEX)
        sp:SetBlendMode("ADD")
        bar.pcbSpark = sp
    end
    local tex = bar.status:GetStatusBarTexture()
    sp:ClearAllPoints()
    if tex then sp:SetPoint("CENTER", tex, "RIGHT", 0, 0) end
    local h = bar.status:GetHeight() or 16
    if h < 4 then h = 16 end
    sp:SetSize(12, h * 2.2)
    sp:SetShown(Feat().spark ~= false)
end
Features.UpdateSpark = UpdateSpark

-- ------------------------------------------------------------
-- Interrupt / fail feedback (overlay that flashes and fades)
-- ------------------------------------------------------------
local function FlashBar(bar, text, r, g, b, icon)
    if not bar then return end
    local fl = bar.pcbFlash
    if not fl then
        fl = CreateFrame("Frame", nil, UIParent)
        fl:SetFrameStrata(bar:GetFrameStrata())
        fl:SetFrameLevel((bar:GetFrameLevel() or 1) + 10)
        fl.bg = fl:CreateTexture(nil, "BACKGROUND")
        fl.bg:SetAllPoints()
        fl.bg:SetTexture(WHITE)
        fl.text = fl:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        fl.text:SetPoint("CENTER")
        -- spell icon (success flash): square on the left, text moves next to it
        fl.icon = fl:CreateTexture(nil, "ARTWORK")
        fl.icon:SetPoint("TOPLEFT", 1, -1)
        fl.icon:SetPoint("BOTTOMLEFT", 1, 1)
        fl.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        fl.icon:Hide()
        local font, size = GameFontHighlightSmall:GetFont()
        fl.text:SetFont(font, (size or 11) + 1, "OUTLINE")
        fl:SetScript("OnUpdate", function(self, el)
            self.t = self.t + el
            if self.t < 0.3 then return end
            local a = 1 - (self.t - 0.3) / 0.5
            if a <= 0 then self:Hide() return end
            self:SetAlpha(a)
        end)
        fl:Hide()
        bar.pcbFlash = fl
    end
    fl:ClearAllPoints()
    fl:SetAllPoints(bar)
    fl.bg:SetVertexColor(r, g, b, 0.85)
    fl.text:SetText(text)
    fl.text:ClearAllPoints()
    if icon ~= nil then
        local h = (bar:GetHeight() or 16) - 2
        fl.icon:SetWidth(math.max(8, h))
        fl.icon:SetTexture(icon)          -- also takes a hidden (secret) texture
        fl.icon:Show()
        fl.text:SetPoint("LEFT", fl.icon, "RIGHT", 6, 0)
    else
        fl.icon:Hide()
        fl.text:SetPoint("CENTER")
    end
    fl.t = 0
    fl:SetAlpha(1)
    fl:Show()
end
Features.FlashBar = FlashBar

local function BarFor(unit)
    if unit == "player" then return WildCHUDCastbars.castBar end
    if unit == "target" then return WildCHUDCastbars.targetCastBar end
    if unit == "focus" then return _G.WildCHUDCastbarFocus and _G.WildCHUDCastbarFocus.castBar end
    if unit == "pet" then return Features.petBar end
end

local flashFrames = {}
local function OnCastResult(_, event, unit)
    if Feat().interruptFeedback == false then return end
    local bar = BarFor(unit)
    if not (bar and bar:IsShown()) then return end
    local interrupted = (event == "UNIT_SPELLCAST_INTERRUPTED")
    if unit == "player" then
        -- FAILED also fires for a key pressed during another cast; only flash
        -- when the cast really ended.
        C_Timer.After(0.05, function()
            if UnitCastingInfo("player") or UnitChannelInfo("player") then return end
            if interrupted then
                FlashBar(bar, "Interrupted", 0.8, 0.1, 0.1)
            else
                FlashBar(bar, "Failed", 0.45, 0.45, 0.45)
            end
        end)
    elseif interrupted then
        FlashBar(bar, "Interrupted", 0.8, 0.1, 0.1)
    end
end
-- Success: only for real casts (with a cast time), never for instants or
-- the start of a channel. The player's cast is remembered when it starts;
-- other units count when their bar is still up as the cast completes.
local playerCast   -- { endTime } of the player's current cast with a cast time
Features.SUCCESS_COLOR = { 0.15, 0.75, 0.25 }
local function OnCastSuccess(unit)
    if Feat().successFeedback ~= true then return end
    local bar = BarFor(unit)
    if not bar then return end
    local c = Feat().successColor
    local r, g, b = Col(c, Features.SUCCESS_COLOR[1], Features.SUCCESS_COLOR[2], Features.SUCCESS_COLOR[3])
    if unit == "player" then
        local pc = playerCast
        playerCast = nil
        if not pc then return end                                  -- instant spell
        if UnitChannelInfo("player") then return end                -- a channel just started
        -- stale (pushback can move the end later: use the bar's current end too)
        if GetTime() > math.max(pc.endTime or 0, bar.endTime or 0) + 0.6 then return end
        FlashBar(bar, "Success", r, g, b, Feat().successIcon ~= false and pc.icon or nil)
    elseif bar:IsShown() then
        local icon = Feat().successIcon ~= false and bar.icon and bar.icon:GetTexture() or nil
        FlashBar(bar, "Success", r, g, b, icon)
    end
end

for _, unit in ipairs({ "player", "target", "focus", "pet" }) do
    local f = CreateFrame("Frame")
    C.RegisterUnitEvent(f, "UNIT_SPELLCAST_INTERRUPTED", unit)
    C.RegisterUnitEvent(f, "UNIT_SPELLCAST_SUCCEEDED", unit)
    if unit == "player" then C.RegisterUnitEvent(f, "UNIT_SPELLCAST_FAILED", unit) end
    f:SetScript("OnEvent", function(self, event, u, ...)
        if event == "UNIT_SPELLCAST_SUCCEEDED" then
            OnCastSuccess(unit)
            return
        end
        if unit == "player" then playerCast = nil end   -- interrupted / failed
        OnCastResult(self, event, unit, ...)
    end)
    flashFrames[unit] = f
end

-- ------------------------------------------------------------
-- Player: latency zone + cast target name
-- ------------------------------------------------------------
local sentAt, sentTarget

local sentFrame = CreateFrame("Frame")
C.RegisterUnitEvent(sentFrame, "UNIT_SPELLCAST_SENT", "player")
sentFrame:SetScript("OnEvent", function(_, _, unit, target)
    sentAt = GetTime()
    -- may be a secret string; it is only ever passed to SetFormattedText
    sentTarget = target
end)

local function PlaceLatency(bar, isChannel)
    if not bar or not bar.status then return end
    local ov = bar.pcbLatency
    if not ov then
        ov = bar.status:CreateTexture(nil, "ARTWORK", nil, 3)
        ov:SetTexture(WHITE)
        bar.pcbLatency = ov
        bar:HookScript("OnHide", function() ov:Hide() end)
    end
    if not bar:IsShown() then return end   -- channel start may retry; keep sentAt
    local f = Feat()
    if f.latency == false then ov:Hide(); sentAt = nil; return end
    -- your connection's own latency (ms -> s): always available
    local world
    if GetNetStats then
        local _, _, home, worldMS = GetNetStats()
        local ms = tonumber(worldMS) or tonumber(home)
        if ms and ms > 0 then world = ms / 1000 end
    end
    -- time between pressing the spell (SENT) and the server starting it.
    -- It's wrong when the spell was queued during the previous cast (then
    -- it includes the rest of that cast) or when SENT came from an instant
    -- spell earlier - fall back to the connection latency in those cases.
    local lag = sentAt and (GetTime() - sentAt) or nil
    sentAt = nil
    if not lag or lag <= 0 or lag > 0.6 or (world and lag > world * 3 + 0.1) then
        lag = world
    end
    if not lag or lag <= 0 then ov:Hide() return end
    local total = (bar.endTime or 0) - (bar.startTime or 0)
    local w = bar.status:GetWidth() or 0
    if total <= 0 or w <= 0 then ov:Hide() return end
    local px = w * lag / total
    if px > w * 0.9 then px = w * 0.9 end
    if px < 2 then px = 2 end
    ov:SetVertexColor(Col(f.latencyColor, 1, 0.1, 0.1, 0.55))
    ov:ClearAllPoints()
    if isChannel then
        ov:SetPoint("TOPLEFT", bar.status, "TOPLEFT", 0, 0)
        ov:SetPoint("BOTTOMLEFT", bar.status, "BOTTOMLEFT", 0, 0)
    else
        ov:SetPoint("TOPRIGHT", bar.status, "TOPRIGHT", 0, 0)
        ov:SetPoint("BOTTOMRIGHT", bar.status, "BOTTOMRIGHT", 0, 0)
    end
    ov:SetWidth(px)
    ov:Show()
end

-- pcall + drop secrets: returns nil when the client hides the answer
local function SafeVal(fn, ...)
    if not fn then return nil end
    local ok, a, b = pcall(fn, ...)
    if not ok or C.IsSecret(a) then return nil end
    return a, b
end

local function HexForUnit(unit)
    return C.UnitHex(unit)
end

-- find which unit token the sent target name belongs to
-- the sent name may carry a realm ("Name-Realm" / "Name Realm"), so match
-- on the bare name as well as the full one
local function BaseName(n)
    return n and n:match("^[^%s%-]+") or n
end

local function UnitForName(name)
    local base = BaseName(name)
    local function match(u)
        local n = SafeVal(UnitName, u)
        if n == nil then return false end
        if n == name or n == base then return true end
        local full = GetUnitName and SafeVal(GetUnitName, u, true)
        return full ~= nil and full == name
    end
    for _, u in ipairs({ "player", "target", "mouseover", "focus", "pet" }) do
        if match(u) then return u end
    end
    if IsInRaid and IsInRaid() then
        for i = 1, (GetNumGroupMembers and GetNumGroupMembers() or 0) do
            if match("raid" .. i) then return "raid" .. i end
        end
    else
        for i = 1, 4 do
            if match("party" .. i) then return "party" .. i end
        end
    end
    return nil
end

local function AddCastTarget(bar)
    if Feat().castTarget ~= true or not bar or not bar:IsShown() then return end
    local t = sentTarget
    -- secret check first: comparing a secret (even to nil) errors
    local secretT = C.IsSecret(t)
    if not secretT and (t == nil or t == "") then return end
    local unit
    if secretT then
        -- name is hidden: best guess is your current target
        if SafeVal(UnitExists, "target") then unit = "target" end
    else
        unit = UnitForName(t)
    end
    local hex = HexForUnit(unit)
    -- casting on yourself reads "You", same as the target/focus bars
    if unit == "player" then t = "You" end
    pcall(function()
        local name = bar.spellName:GetText()
        if not C.IsSecret(name) then
            if name == nil or name:find(" > ", 1, true) then return end
        end
        -- SetFormattedText accepts secret strings; concatenation would not
        bar.spellName:SetFormattedText("%s |cff%s> %s|r", name, hex, t)
    end)
end

After(WildCHUDCastbars, "OnPlayerSpellcastStart", function()
    local bar = WildCHUDCastbars.castBar
    playerCast = bar and bar.endTime and { endTime = bar.endTime, icon = bar.icon and bar.icon:GetTexture() } or nil
    PlaceLatency(bar, false)
    AddCastTarget(bar)
    UpdateSpark(bar)
end)
After(WildCHUDCastbars, "OnPlayerSpellcastChannelStart", function()
    local bar = WildCHUDCastbars.castBar
    if bar and bar:IsShown() and bar.isChannel then
        PlaceLatency(bar, true)
        AddCastTarget(bar)
    end
    UpdateSpark(bar)
end)
After(WildCHUDCastbars, "OnPlayerSpellcastEmpowerStart", function()
    local bar = WildCHUDCastbars.castBar
    if bar and bar.pcbLatency then bar.pcbLatency:Hide() end
end)

-- sparks on every bar, re-anchored after each layout (texture may change)
After(WildCHUDCastbars, "GetCastBar", function() UpdateSpark(WildCHUDCastbars.castBar) end)
After(WildCHUDCastbars, "UpdateCastBarLayout", function() UpdateSpark(WildCHUDCastbars.castBar) end)
After(WildCHUDCastbars, "GetTargetCastBar", function() UpdateSpark(WildCHUDCastbars.targetCastBar) end)
After(WildCHUDCastbars, "UpdateTargetCastBarLayout", function() UpdateSpark(WildCHUDCastbars.targetCastBar) end)
if _G.WildCHUDCastbarFocus then
    After(_G.WildCHUDCastbarFocus, "GetCastBar", function() UpdateSpark(_G.WildCHUDCastbarFocus.castBar) end)
    After(_G.WildCHUDCastbarFocus, "UpdateCastBarLayout", function() UpdateSpark(_G.WildCHUDCastbarFocus.castBar) end)
end

-- ------------------------------------------------------------
-- Pet castbar
-- ------------------------------------------------------------
local function PetCfg()
    local p = Profile()
    return (p and p.pet) or { enabled = false }
end

local function PetBarOnUpdate(self)
    local dur = self.durationObject
    if not dur then return end
    local total = dur:GetTotalDuration()
    local remaining = dur:GetRemainingDuration()
    local value
    if self.isChannel then value = remaining else value = dur:GetElapsedDuration() end
    WildCHUDCastbar_TimerFill(self, self.status, dur, total, value)
    local fmt = PetCfg().timerFormat or "remaining"
    if fmt == "none" then
        self.timeText:SetText("")
    elseif fmt == "both" then
        self.timeText:SetFormattedText("%.1f/%.1f", remaining, total)
    else
        self.timeText:SetFormattedText("%.1f", remaining)
    end
end

local function GetPetBar()
    if Features.petBar then return Features.petBar end
    local bar = CreateFrame("Frame", "WildCHUD_PetCastBar", UIParent, "BackdropTemplate")
    bar:SetFrameStrata("MEDIUM")
    bar:SetBackdrop({ edgeFile = WHITE, edgeSize = 1 })
    bar:SetBackdropBorderColor(0, 0, 0, 1)
    bar.status = CreateFrame("StatusBar", nil, bar)
    bar.status:SetPoint("TOPLEFT", 1, -1)
    bar.status:SetPoint("BOTTOMRIGHT", -1, 1)
    bar.bg = bar.status:CreateTexture(nil, "BACKGROUND")
    bar.bg:SetAllPoints()
    bar.iconFrame = CreateFrame("Frame", nil, bar, "BackdropTemplate")
    bar.iconFrame:SetBackdrop({ edgeFile = WHITE, edgeSize = 1 })
    bar.iconFrame:SetBackdropBorderColor(0, 0, 0, 1)
    bar.icon = bar.iconFrame:CreateTexture(nil, "ARTWORK")
    bar.icon:SetAllPoints()
    bar.icon:SetTexCoord(0.06, 0.94, 0.06, 0.94)
    bar.spellName = bar.status:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    bar.spellName:SetJustifyH("LEFT")
    bar.timeText = bar.status:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    bar.timeText:SetJustifyH("RIGHT")
    bar.timeText:SetPoint("RIGHT", bar.status, "RIGHT", -4, 0)
    bar:Hide()
    Features.petBar = bar
    if _G.WildCHUD_RegisterCastbarFrame then _G.WildCHUD_RegisterCastbarFrame(bar) end
    return bar
end

function Features.LayoutPetBar()
    local cfg = PetCfg()
    local bar = GetPetBar()
    bar:SetSize(cfg.width or 180, cfg.height or 14)
    bar:ClearAllPoints()
    bar:SetPoint(cfg.anchorPoint or "CENTER", UIParent, cfg.anchorPoint or "CENTER", cfg.offsetX or 0, cfg.offsetY or -140)
    bar.status:SetStatusBarTexture(cfg.texture or "Interface\\TARGETINGFRAME\\UI-StatusBar")
    bar.status:SetStatusBarColor(Col(cfg.castBarColor, 0.4, 0.8, 1, 1))
    bar.bg:SetColorTexture(Col(cfg.bgColor, 0, 0, 0, 0.8))
    if not cfg.iconSize then cfg.iconSize = 14 end
    WildCHUDCastbar_LayoutIcon(bar, cfg, cfg.iconGap or 4)
    bar.iconFrame:SetShown(cfg.showCastIcon ~= false)
    local p = Profile() or {}
    local font = p.font or GameFontHighlightSmall:GetFont()
    bar.spellName:SetFont(font, cfg.textSize or 11, "OUTLINE")
    bar.timeText:SetFont(font, cfg.textSize or 11, "OUTLINE")
    bar.spellName:ClearAllPoints()
    bar.spellName:SetPoint("LEFT", bar.status, "LEFT", 4, 0)
    bar.spellName:SetPoint("RIGHT", bar.timeText, "LEFT", -4, 0)
    bar.spellName:SetWordWrap(false)
    UpdateSpark(bar)
end

-- Same pattern as target/focus: events only wake a poll frame, which reads
-- UnitCastingInfo from a clean OnUpdate and sleeps again when the pet is idle.
local petPoll = CreateFrame("Frame")
petPoll._t = 0
petPoll:Hide()
petPoll:SetScript("OnUpdate", function(self, el)
    self._t = self._t + el
    if self._t < 0.05 then return end
    self._t = 0
    local cfg = PetCfg()
    local bar = Features.petBar
    if Features.petPreview then return end
    if not cfg.enabled or not UnitExists("pet") then
        if bar and bar:IsShown() then bar:SetScript("OnUpdate", nil); bar:Hide() end
        self:Hide()
        return
    end
    local name, _, texture = UnitCastingInfo("pet")
    local isChannel = false
    local dur
    if name then
        dur = C.CastingDuration("pet")
    else
        name, _, texture = UnitChannelInfo("pet")
        if name then
            isChannel = true
            dur = C.ChannelDuration("pet")
        end
    end
    if name and dur then
        bar = GetPetBar()
        if not bar:IsShown() or bar.isChannel ~= isChannel then
            Features.LayoutPetBar()
            bar.isChannel = isChannel
            bar.icon:SetTexture(texture)
            bar.spellName:SetText(name)
            bar:SetScript("OnUpdate", PetBarOnUpdate)
            bar:Show()
        end
        bar.durationObject = dur
        return
    end
    if bar and bar:IsShown() then bar:SetScript("OnUpdate", nil); bar:Hide() end
    self:Hide()
end)

local petEvents = CreateFrame("Frame")
local function RegisterPetEvents(on)
    petEvents:UnregisterAllEvents()
    if not on then return end
    for _, ev in ipairs({
        "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED",
        "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_UPDATE", "UNIT_SPELLCAST_CHANNEL_STOP",
        "UNIT_SPELLCAST_DELAYED",
    }) do
        C.RegisterUnitEvent(petEvents, ev, "pet")
    end
    C.RegisterUnitEvent(petEvents, "UNIT_PET", "player")
end
petEvents:SetScript("OnEvent", function() petPoll:Show() end)

function Features.ShowPetPreview(on)
    Features.petPreview = on and true or nil
    local bar = GetPetBar()
    if on then
        Features.LayoutPetBar()
        bar.isChannel = false
        bar.icon:SetTexture(136243)
        bar.spellName:SetText("Pet Preview")
        bar.status:SetMinMaxValues(0, 1)
        bar.status:SetValue(0.6)
        bar.timeText:SetText("1.2")
        bar:SetScript("OnUpdate", nil)
        bar:Show()
    else
        bar:Hide()
        petPoll:Show()
    end
    return bar
end

-- ------------------------------------------------------------
-- Apply (called by the menu after any change, and at login)
-- ------------------------------------------------------------
function Features.Apply()
    UpdateSpark(WildCHUDCastbars.castBar)
    UpdateSpark(WildCHUDCastbars.targetCastBar)
    UpdateSpark(_G.WildCHUDCastbarFocus and _G.WildCHUDCastbarFocus.castBar)
    local pet = PetCfg()
    RegisterPetEvents(pet.enabled)
    if pet.enabled then
        Features.LayoutPetBar()
        petPoll:Show()
    elseif Features.petBar and not Features.petPreview then
        Features.petBar:Hide()
    end
end

local boot = CreateFrame("Frame")
boot:RegisterEvent("PLAYER_LOGIN")
boot:SetScript("OnEvent", function()
    C_Timer.After(0.5, function() pcall(Features.Apply) end)
end)
