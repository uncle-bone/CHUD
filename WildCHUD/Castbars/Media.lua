-- ======================================================
-- WildCHUDCastbars :: Media
--
-- A profile stores each bar's texture and font twice: the SharedMedia NAME
-- ("Minimalist") and the FILE PATH it pointed to when it was picked. The bars
-- are drawn from the path. A path to a file that isn't there draws nothing:
-- the bar's fill is invisible (you only see its grey / black background) and
-- text in a missing font doesn't show at all - with no Lua error.
-- That happens when the media addon the texture came from is missing,
-- disabled, renamed or updated, and with profiles copied from another
-- computer / character.
--
-- This file keeps the paths honest:
--   * the path is always taken fresh from SharedMedia by NAME
--   * a name SharedMedia doesn't know (yet) -> Blizzard's default is used for
--     now; the name is kept, so the texture comes back by itself when its
--     media addon is there again
--   * done at load, at login, when SharedMedia gets new media, and whenever
--     the profile changes (switch / copy / reset / spec swap) - and the bars
--     are redrawn each time
-- ======================================================

local WildCHUDCastbars = _G.WildCHUDCastbars
if not WildCHUDCastbars then return end

local Media = {}
WildCHUDCastbars.Media = Media

local DEF_TEX = "Interface\\TargetingFrame\\UI-StatusBar"

local function LSM() return LibStub and LibStub("LibSharedMedia-3.0", true) end

-- a file inside an addon folder (the only kind that can go missing)
local function IsAddonPath(p)
    return type(p) == "string" and p:lower():gsub("/", "\\"):find("interface\\addons\\", 1, true) ~= nil
end

local function Valid(lsm, kind, name)
    if type(name) ~= "string" or name == "" then return false end
    local ok, v = pcall(lsm.IsValid, lsm, kind, name)
    return ok and v and true or false
end

local function Fetch(lsm, kind, name)
    local ok, path = pcall(lsm.Fetch, lsm, kind, name, true)
    return ok and path or nil
end

-- SharedMedia name that points at this file, or nil
local function NameOf(lsm, kind, path)
    if type(path) ~= "string" then return nil end
    local ok, tbl = pcall(lsm.HashTable, lsm, kind)
    if not ok or type(tbl) ~= "table" then return nil end
    local want = path:lower():gsub("/", "\\")
    for name, p in pairs(tbl) do
        if type(p) == "string" and p:lower():gsub("/", "\\") == want then return name end
    end
end

local function Set(cfg, key, value)
    if cfg[key] ~= value then cfg[key] = value; return true end
    return false
end

-- one bar's texture: returns true when something was changed
local function FixTexture(lsm, cfg)
    local name, path = cfg.textureName, cfg.texture
    local changed = false
    -- an older profile can hold a custom file under the default name:
    -- find the real name for it
    local loose = cfg.textureOld or ((name == nil or name == "Blizzard") and IsAddonPath(path) and path) or nil
    if loose then
        local real = NameOf(lsm, "statusbar", loose)
        if real then
            cfg.textureOld = nil
            cfg.textureName = real
            return Set(cfg, "texture", Fetch(lsm, "statusbar", real) or loose) or true
        end
        cfg.textureOld = loose           -- look again when more media is registered
        return Set(cfg, "texture", DEF_TEX)
    end
    if Valid(lsm, "statusbar", name) then
        local p = Fetch(lsm, "statusbar", name)
        if p then changed = Set(cfg, "texture", p) end
    elseif IsAddonPath(path) or path == nil or path == "" then
        -- its media addon isn't here (yet): default for now, the name stays
        changed = Set(cfg, "texture", DEF_TEX)
    end
    return changed
end

-- one bar's font: a missing font file makes the text invisible
local function FixFont(lsm, cfg)
    local name, path = cfg.fontName, cfg.font
    if name == nil and path == nil then return false end
    if Valid(lsm, "font", name) then
        local p = Fetch(lsm, "font", name)
        if p then return Set(cfg, "font", p) end
        return false
    end
    if IsAddonPath(path) then
        local real = (name == nil) and NameOf(lsm, "font", path) or nil
        if real then cfg.fontName = real; return true end
        -- unknown font file: let the bar use the game's font until it is back
        cfg.font = nil
        return true
    end
    return false
end

local function Bars(p)
    local list = { p }
    for _, k in ipairs({ "target", "focus", "pet" }) do
        if type(p[k]) == "table" then list[#list + 1] = p[k] end
    end
    return list
end

function Media.Repair()
    local lsm = LSM()
    local p = WildCHUDCastbars.db and WildCHUDCastbars.db.profile
    if not (lsm and type(p) == "table") then return false end
    local changed = false
    for _, cfg in ipairs(Bars(p)) do
        local ok, c1 = pcall(FixTexture, lsm, cfg)
        if ok and c1 then changed = true end
        local ok2, c2 = pcall(FixFont, lsm, cfg)
        if ok2 and c2 then changed = true end
    end
    return changed
end

function Media.Redraw()
    if WildCHUDCastbars.castBar then
        WildCHUDCastbars.castBar._texApplied = nil      -- set the texture again, even if the path text is the same
        if WildCHUDCastbars.UpdateCastBarLayout then pcall(WildCHUDCastbars.UpdateCastBarLayout, WildCHUDCastbars) end
    end
    if WildCHUDCastbars.targetCastBar and WildCHUDCastbars.UpdateTargetCastBarLayout then pcall(WildCHUDCastbars.UpdateTargetCastBarLayout, WildCHUDCastbars) end
    local FB = _G.WildCHUDCastbarFocus
    if FB and FB.castBar and FB.UpdateCastBarLayout then pcall(FB.UpdateCastBarLayout, FB) end
    if WildCHUDCastbars.Features and WildCHUDCastbars.Features.Apply then pcall(WildCHUDCastbars.Features.Apply) end
    -- the Forever menu's own "apply everything" also puts the fonts back
    if type(WildCHUDCastbars.Menu) == "table" and WildCHUDCastbars.Menu.ApplyAll then pcall(WildCHUDCastbars.Menu.ApplyAll) end
end

local queued = false
local function Later(always)
    if queued then return end
    queued = true
    C_Timer.After(0.2, function()
        queued = false
        if Media.Repair() or always then Media.Redraw() end
    end)
end

local hooked = false
function Media.Setup()
    Media.Repair()
    if hooked then return end
    hooked = true
    -- profile switched / copied / reset (also LibDualSpec's swap on a spec change)
    local db = WildCHUDCastbars.db
    if db and db.RegisterCallback then
        local function OnProfile()
            Media.Repair()
            Media.Redraw()
            C_Timer.After(0.3, Media.Redraw)
        end
        pcall(db.RegisterCallback, Media, "OnProfileChanged", OnProfile)
        pcall(db.RegisterCallback, Media, "OnProfileCopied", OnProfile)
        pcall(db.RegisterCallback, Media, "OnProfileReset", OnProfile)
    end
    -- a media addon that loads after us registers its textures / fonts later
    local lsm = LSM()
    if lsm and lsm.RegisterCallback then
        pcall(lsm.RegisterCallback, Media, "LibSharedMedia_Registered", function(_, kind)
            if kind == "statusbar" or kind == "font" then Later(false) end
        end)
    end
end

-- right after the saved settings are loaded, before any bar is built
if type(WildCHUDCastbars.OnInitialize) == "function" then
    local orig = WildCHUDCastbars.OnInitialize
    WildCHUDCastbars.OnInitialize = function(self, ...)
        orig(self, ...)
        pcall(Media.Setup)
    end
end

-- and once more when every addon has loaded
local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:RegisterEvent("PLAYER_ENTERING_WORLD")
f:SetScript("OnEvent", function(self, event)
    pcall(Media.Setup)
    Later(true)
    if event == "PLAYER_ENTERING_WORLD" then self:UnregisterEvent(event) end
end)

-- /chud castconfig : say what each bar uses and whether SharedMedia knows it
function Media.Report()
    local lsm = LSM()
    local p = WildCHUDCastbars.db and WildCHUDCastbars.db.profile
    if not (lsm and p) then print("|cffffd100WildCHUDCastbars|r: no SharedMedia / no profile") return end
    local names = { "player", "target", "focus", "pet" }
    for i, cfg in ipairs(Bars(p)) do
        local n = cfg.textureName or "?"
        local state = Valid(lsm, "statusbar", n) and "|cff55ff55ok|r"
            or "|cffff5555not installed - using Blizzard's until it is back|r"
        print(("|cffffd100WildCHUDCastbars|r %s: texture \"%s\" %s"):format(names[i] or "?", tostring(n), state))
    end
end
function Media.ReportCommand()
    Media.Repair()
    Media.Redraw()
    Media.Report()
end
