# WildCHUD

> **[Download WildCHUD 0.2.36 - Latest Stable](https://github.com/uncle-bone/CHUD/releases/download/v0.2.36/WildCHUD-0.2.36.zip)** ([release notes](https://github.com/uncle-bone/CHUD/releases/tag/v0.2.36))

**Latest stable release: WildCHUD 0.2.36 for World of Warcraft Forever (interface 16001).** The package contains one install folder: `WildCHUD`. The swing timer and cast bars are native WildCHUD features now; they are not separate add-ons and they have no separate settings windows.

WildCHUD is a class HUD addon for WoW Forever. One movable display follows your spec: health and power bars, your spec's moves, your damage over time on the target, the procs your talents give, a utility row you can switch on, timers that keep running in combat, a native swing timer, native cast bars, a movable stance / aura bar, your class's buff reminders, and SpellActivationOverlay proc alerts built in. Supported classes: Priest, Hunter, Mage, Paladin, Warrior, Rogue, Shaman, Warlock and Druid.

## Downloads

Install the `WildCHUD` folder from the ZIP into your `Interface/AddOns` folder. Do not install the ZIP file itself. Remove or disable any old separate `WeaponSwingTimer` or `PlayersCastbars` add-on folders, or you will get two timers and two cast bars.

- [WildCHUD 0.2.36](https://github.com/uncle-bone/CHUD/releases/download/v0.2.36/WildCHUD-0.2.36.zip)
- [WildCHUD 0.2.33](https://github.com/uncle-bone/CHUD/releases/download/v0.2.33/WildCHUD-0.2.33.zip)

## What's new in 0.2.36

- Fixed the 0.2.35 load error `StatusBar:CreateTexture(): Sublevel must be between -8 and 7` (WildSwingTimer.lua:224). The Shaman Windfury ICD bar and the Rogue / Druid energy tick bar now use a valid texture level.
- The Windfury ICD strip and the energy tick strip now draw under the swing spark, so they no longer cover it.
- Shield Block and Slice & Dice bars now show out of combat too, and wake up as soon as the buff is applied, not only when a swing starts.
- Fixed the version text inside the addon: the menu title, `/chud status` and the load message now say 0.2.36 instead of 0.2.29.
- Live in-game test is still needed.

## What's new in 0.2.35

- Hunter shot bar timing on WoW Forever: `PLAYER_SWING` is now the only Auto Shot reset, and the Auto Shot cast event no longer resets the timer. The swing duration is the cycle and the wind-up uses your ranged haste (`0.5 s / (1 + haste)`). A melee swing also restarts the shot countdown. The Auto Shot on/off state is asked again after a loading screen.
- Wand users (Mage, Priest, Warlock) now get the shot bar on the Ranged row for wand Shoot: one-bar mode, shot text, Shoot delay timer, stand-still zone with the moving amber warning, and the shot colors. New **Wand shot bar** settings section.
- New class helper bars, from SuperSwingTimer:
  - Warrior: **Shield Block bar** under the swing bars with the time left and its own color.
  - Rogue: **Slice & Dice bar** (flashes in the last 4 seconds) and **Energy tick bar**.
  - Druid: **Energy tick bar** in Cat Form. Energy tick bars are off on Forever, where energy regenerates continuously.
  - Hunter: **Cast clip bar** for Steady Shot, Aimed Shot and Multi-Shot. It turns green when the cast fits before the next Auto Shot, red when it delays the shot, and blue when there is no verdict yet. New **Cast color** button.
  - Shaman: **Weave assist**: a safe-cast marker on the main-hand bar, a cast spark that turns red when the cast clips the swing, and a **Windfury ICD bar** (red, orange, then green when ready).
- All new settings are class gated, have hover tooltips and sit on the Swing timer tab.
- Live in-game test is still needed.

## What's new in 0.2.34

- Bear Form now tracks Clearcasting: added the Bear Form Clearcasting slot and buff ID 135700.
- Queued attack colors now match by spell ID and class only: Maul (Druid), Raptor Strike (Hunter), Heroic Strike and Cleave (Warrior). Turning a queued attack off clears its color.
- Fixed click-to-cast buttons that stayed dead after Edit mode closed.
- Every menu setting, Edit mode control and track-a-spell control now has a hover tooltip.
- Class-specific swing timer settings: Warrior markers and Cleave colors, Paladin markers, Maul queuing (Druid), Raptor Strike queuing and the Hunter shot bar.
- Hunter shot bar: two-bar and one-bar modes, wind-up cast color, cooldown color, GCD gold, Auto Shot delay timer, Aimed Shot / Feign Death / Shoot / Multi-Shot / Steady Shot handling, and the ShotWindow stand-still zone with the amber warning while moving.
- Live in-game test is still needed.

## What's new in 0.2.33

- Fixed the cast bar settings page: removed the duplicate **Icon side** dropdown, removed the old **Icon size** slider, and kept one **Icon width** / **Icon height** pair.
- Fixed the swing timer settings page: removed the duplicate Labels / Timers boxes. **Left text** and **Right text** now control the two text sides.
- Fixed the cast bar queue window to use seconds (0 to 1 second), as PlayersCastbars does, not a percent of the cast.
- Fixed menu defaults so the **Show cast target** and **Flash success** boxes match what the cast bar does.
- Added **Rainbow** bar color and **Change texture by school** with seven school texture choices to cast bars.
- Fixed **Swing error pushback** so it reads the game error message and pushes the live swing back.
- Added queued color clearing from `UNIT_SPELLCAST_FAILED_QUIET`, so turning off Heroic Strike, Cleave, Maul or Raptor Strike clears the queued color.
- Added independent target swing bar settings: width, height, text size and opacity.
- Renamed the Paladin marker slider to **Paladin marker offset** to match what it does.
- Live in-game test is still needed.

## What's new in 0.2.32

- Fixed the cast bar error `StatusBar:CreateTexture(): Sublevel must be between -8 and 7` from `/chud castbar on`.
- Added a wider `/chud` settings window (448 px) with three tabs: **General**, **Swing timer**, and **Cast bars**. Cast bar and swing timer settings no longer sit in one long page.
- Cast bars now include the missing PlayersCastbars features: font choice, icon side / width / height / offset / match bar height, in-combat opacity, queue window and color, latency zone and color, cast target text, hide timer while channeling, pushback text, interrupted / failed flash, success flash + color + icon, important-cast highlight, focus color, and seven spell school colors.
- Swing timer now includes the missing WeaponSwingTimer features: combined main/off bar with off-hand spark, partial off-hand timer, queued colors for Heroic Strike, Cleave, Maul and Raptor Strike with text colors, Paladin twist and GCD markers with color and marker offset, one-hand / dual-wield / two-hand switches, advanced speed scaling, swing error pushback, in-combat and out-of-combat opacity, fade when idle, separate left and right text switches, main/off/target text colors, and font choice.
- Edit mode now always draws the screen grid while editing, with brighter lines and brighter center lines. The grid stays visible when Snap is off.
- Live in-game test is still needed.

## What's new in 0.2.31

- Reworked Edit mode snapping. Every element now snaps to the visible grid and to every other element: HUD pieces, bottom/top/utility rows, warning line, swing timer bars, cast bars, stance / aura bar and proc / debuff bar.
- Middle-to-middle alignment now wins first, so elements line up evenly in the middle. Edge alignment and stacking work after it. The old overlap rejection that blocked snaps is removed.
- Enlarged the snap pull range so elements catch the grid and each other from farther away.
- Restored the snap grid on screen. The grid is drawn across the screen in Edit mode when Snap is on, with brighter center lines. Old saved Snap-off data is turned back on once after this update.
- Fixed cast bar and swing timer bars missing from the snap targets.
- Added Warrior swing timer markers from WeaponSwingTimer: Slam delay window at the end of the main-hand swing, Slam GCD spark 1.5 seconds before the swing, one-hand option, delay slider, marker color, and on/off switches. Find them in the /chud menu under **Warrior swing markers**.
- Added cast bar channel tick markers from PlayersCastbars: tick lines for channeled spells, on/off switch and tick color. Find them in the /chud menu under **Cast markers**.
- Changed "colour" to "color" in all menus, messages, comments and README text.
- Live in-game test is still needed.

## What's new in 0.2.30

- Fixed Edit mode snapping for every element: HUD pieces, the warning line, swing timer bars, cast bars, the stance / aura bar and the proc / debuff bar now all snap to each other. The HUD-top coordinate origin was reversed, so native bars snapped to the wrong place, and the warning line now has a real snap box that matches its text width.
- Fixed **Hide Blizzard bars** for the player cast bar. The add-on now hides `PlayerCastingBarFrame` and `CastingBarFrame` as well as the target and focus cast bars, hooks their show events, and restores them when the setting is turned off.
- Fixed clickable buttons turning off after settings or Edit mode opened. The menu now re-arms click-to-cast buttons when it opens and closes, and leaving Edit mode re-arms them again, so they work without `/reload`.
- Fixed dragging an icon off every row. The icon is now removed from the bar for this form instead of staying greyed in place. Right-click uses the same removal. Reset or Reset all brings removed spec icons back.
- Live in-game test is still needed.

## What's new in 0.2.29

- Fixed the load error `FontString:SetText(): Font not set` in the swing timer labels. The font is now set before any bar label or time text is written.
- Added the same font guard to the cast bar text and the Edit mode labels.
- Live in-game test is still needed.

## What's new in 0.2.28

- Swing timer and cast bars now use the original WeaponSwingTimer and PlayersCastbars looks, not WildCHUD theme colors or textures.
- Swing timer settings now include width, height, gap, text size, opacity, background opacity, bar texture, border and border style, main/off/ranged/target colors, text color, labels, timers, sparks, fill from empty, and target off hand.
- Cast bar settings now include width, height, text size, icon size, icon side, opacity, background color, class color or custom color, target/focus color, can't-interrupt color, pet color, text color, bar texture, timer format, tenths, truncate name, spark, shield, hide Blizzard bars, and per-unit switches. Pet cast bar is off by default, as in PlayersCastbars.
- Swing timer and cast bars now preview live below the HUD while the `/chud` menu is open. The preview updates as you change each setting.
- Disabled bars and disabled features no longer show in Edit mode or in the menu preview.
- Click buttons are protected from errors in the swing timer and cast bar modules, so a module error cannot stop click-to-cast from arming.
- Added the original WeaponSwingTimer bar, border and spark textures under `WildCHUD/media/wst/` with permission.
- Live in-game test is still needed.

## What's new in 0.2.27

- Fixed the load error at `WildCHUD.lua:4878` caused by missing empty tables for the native swing timer and cast bars. WildCHUD now loads normally.
- Live in-game test is still needed.

## What's new in 0.2.26

- Removed the embedded WeaponSwingTimer and PlayersCastbars add-on code, Ace libraries and separate settings windows. WildCHUD no longer loads those frameworks and no longer opens another add-on's settings.
- Added a native WildCHUD swing timer in `WildSwingTimer.lua`. It shows Main Hand, Off Hand and Ranged bars, plus an optional target swing bar. It uses the same WildCHUD HUD container, Edit mode boxes and snapping.
- Added native WildCHUD cast bars in `WildCastbar.lua` for you, your target, your focus and your pet. They use the same WildCHUD HUD container, Edit mode boxes and snapping.
- All swing timer and cast bar controls are now directly in the normal `/chud` menu: on/off boxes for each bar, width, height, text size, opacity and cast bar icon. The menu uses WildCHUD's own language setting.
- Removed the old `WildCHUDSwingProfiles`, `WildCHUDSwingCharacter` and `WildCHUDCastbarsDB` saved variables. Existing HUD settings stay in `WildCHUDDB`.
- Live in-game test is still needed.

## What's new in 0.2.25

- Fixed the combat log event registration error. The swing timer now registers that event after the world loads, or after combat ends.
- Fixed the target swing timer errors in combat. It now detects secret attack-speed values and keeps the last known speed instead of comparing secret numbers.
- Live in-game test is still needed.

## What's new in 0.2.24

- Fixed the error when the built-in swing timer loads during combat. The swing timer now finishes loading, and its combat log event registers after combat.
- Fixed the Focus cast bar name. It no longer replaces its frame with the add-on table.
- Swing timer bars and cast bars now show in Edit mode with blue boxes, drag buttons and snapping. They also show sample bars while you edit.
- Fixed the Swing Timer settings window page error on the Appearance page.
- Live in-game test is still needed.

## What's new in 0.2.23

- Removed WildCHUD's own custom cast bar.
- PlayersCastbars is now integrated directly into WildCHUD. There is no separate PlayersCastbars add-on folder.
- Its player, target, focus and pet cast bars use WildCHUD frame names, saved settings, options, messages and commands. Old `/pcb`, `/tcb`, `/fcb` and `/pcbmedia` commands are replaced by `/chud castconfig`.
- All cast bars sit inside the green HUD area. Edit mode moves them with blue boxes and drag buttons, and they snap to the HUD bars, the swing timer bars and each other.
- All cast bar settings are now in WildCHUD's normal settings: open `/chud`, then click **Cast bar settings...**, or run `/chud castconfig`.
- `/chud castbar on|off` and the `/chud` **Cast bar** box turn the player cast bar on or off.
- Live in-game test is still needed.

## What's new in 0.2.22

- WeaponSwingTimer is now integrated directly into WildCHUD. There is no separate WeaponSwingTimer add-on folder.
- Its frames, saved settings, options, messages and commands are renamed to WildCHUD. Old `/wst` commands are replaced by `/chud swingconfig`.
- All swing timer bars, including the player bar, shot bar and target bar, sit inside the green HUD area. Edit mode moves them with blue boxes and drag buttons, and they snap to the HUD bars and to each other.
- All swing timer settings are now in WildCHUD's normal settings: open `/chud`, then click **Swing timer settings...**, or run `/chud swingconfig`.
- The settings window has pages for Global, Player, Target, Shoot & Wand, Warrior, Druid, Paladin, Castbar, Appearance and Profiles, plus a **Defaults** button.
- Live in-game test is still needed.

If you used the old name, remove the old `CHUD` or `ClassHUD` folder before you install WildCHUD. Do not run CHUD and WildCHUD together; both include SpellActivationOverlay and can conflict. WildCHUD also includes SpellActivationOverlay, so disable the standalone `SpellActivationOverlay` add-on if it is installed.

Open the menu with `/chud`, `/wildchud`, `/wchud`, or a left click on the new minimap button.

## What's new in 0.2.21

- The Snap box shows the grid lines again. Snap off now stays off. The grid lines show while Snap is on.
- Fixed bar snapping: bars now snap to the visible edges of other bars, rows and the warning line. A snap no longer puts one bar on top of another.
- Removed WildCHUD's own swing timer. The swing timer now uses WeaponSwingTimer, which is bundled in the ZIP and used with the author's permission.
- WeaponSwingTimer's player swing bar and shot bar are placed in the green HUD box. Edit mode drags them with blue boxes and a drag button, and they snap to the other bars.
- `/chud swing on|off` and the `/chud` Swing timer box now turn WeaponSwingTimer's swing bars on or off. `/wst` opens WeaponSwingTimer's own options.
- Live in-game test is still needed.

## What's new in 0.2.20

- Fixed the load error in the swing timer and cast bar font setup. The text now uses the Tiny font correctly.
- Live in-game test is still needed.

## What's new in 0.2.19

- Fixed the Edit mode error in the proc bar mover.
- Cast bar, swing timer and stance bar now sit inside the green HUD box by default, right under the HUD. The green box grows to fit them.
- The cast bar and swing timer bars now match the HUD bars: same width as your HUD bars, with the HUD bar heights (14 and 11) and the Tiny font.
- Fixed swing timer rows turning off one by one: the Main Hand, Off Hand and Ranged boxes now stay off when you untick them.
- Live in-game test is still needed.

## What's new in 0.2.18

- Added a movable cast bar:
  - It shows the spell you are casting or channeling, with the spell name and time left.
  - It shows in Edit mode as a sample bar with a blue **Cast bar** box, a **Hide** box and a drag button.
  - It follows the HUD's scale and theme. Drag it near another bar to line it up.
  - Turn it on or off in `/chud` with the **Cast bar** box, or with `/chud castbar on|off`.
- Swing timer rows now switch on or off one by one: Main Hand, Off Hand and Ranged can all show together or separately. Use the new boxes in `/chud`, or `/chud swing main|off|ranged on|off`.
- Live in-game test is still needed.

## What's new in 0.2.17

- Edit mode moves every bar freely:
  - A dragged bar or section, including the warning line, stays where you let it go. It no longer jumps back into the stack.
  - The grid snap is gone. Bars and sections line up with another bar only when you drag them near it.
  - The **Snap** box now turns this near-bar snap on or off. It is on by default.
  - Each bar and section has a solid square button beside **Hide**. Click and hold that button to drag the bar, even when the bar is hard to click.
- Live in-game test is still needed.

## What's new in 0.2.16

- Added a movable stance / aura bar:
  - It shows clickable icons for your class's stances, forms and auras: Warrior stances, Druid forms, Paladin auras and Hunter aspects. Any other class with shapeshift forms from the game's stance bar also gets it.
  - The active stance, form, aura or aspect has a colored ring. Forms you cannot use now are grey.
  - Click an icon to switch. The buttons are secure, so clicking works in combat.
  - In Edit mode a blue **Stance / aura bar** box drags it. The **Hide** box next to it turns it off.
  - Turn it on or off with `/chud stance on|off` or the **Stance / aura bar** box in `/chud` (shown for classes that use it).
  - The bar follows the HUD's scale and theme.
- Live in-game test is still needed.

## What's new in 0.2.15

- Added a movable swing timer:
  - It shows a bar for your Main Hand, plus Off Hand and Ranged bars when those weapons can swing.
  - It uses WoW Forever's own swing event, so haste, swing resets and extra attacks show correctly. The bar fills to your next swing and shows the time left in tenths of a second.
  - It shows in combat. In Edit mode it shows a sample bar with a blue **Swing timer** box; drag that box to move it. The position is saved inside the HUD container.
  - Turn it on or off in `/chud` with the **Swing timer** box, or with `/chud swing on|off`.
  - The bars use the current theme.
- Live in-game test is still needed.

## What's new in 0.2.14

- Lowered per-update work that can cause stutters:
  - Bag counts for consumable slots are cached and refreshed when bags, gear or spells change. The HUD no longer asks the client for every healthstone and potion ID on each update.
  - Aura list scans are shared once per unit and filter per frame. The hidden-aura check is also kept for one frame.
  - The mirror update runs only when a wanted aura changed.
  - Key and click buttons skip secure attribute and mouse writes when nothing changed.
  - The idle-fade tick checks QuietHUD twice a second instead of every frame, and reads the target state from the target event.
  - The mana regen spark draws at 30 frames a second and skips unchanged widget writes.
  - The cast timer tidy step returns early when there are no timers.
- No settings change. Live in-game test is still needed.

## What's new in 0.2.13

- Fixed a Lua error in the Shaman and Warlock HUDs when they read weapon imbues. The HUD crashed with `table index is nil` in `readImbue` because those imbue slots have no hand name. The cache now uses the key `any` for that case.
- Live in-game test is still needed.

## What's new in 0.2.12

- Removed WildCHUD's own Clearcasting overlay for every class. The brackets for Druid Omen of Clarity and Shaman Elemental Focus no longer show.
- The bundled SpellActivationOverlay now shows all proc overlays for every class, including Druid and Shaman Clearcasting. The 0.2.11 suppression is removed.
- WildCHUD still keeps the game's own spell alerts off while its bundled SpellActivationOverlay alerts are on.
- The Plain theme Clearcasting icon and `/chud overlay on|off` HUD tracking still work.
- Live in-game test is still needed.

## What's new in 0.2.11

- Fixed the second proc overlay on Druids. WildCHUD's own Clearcasting brackets and the bundled SpellActivationOverlay both drew Clearcasting. Now the bundled SpellActivationOverlay skips its Clearcasting overlay while WildCHUD's Clearcasting display is on. The same fix applies to Shamans and Elemental Focus.
- `/chud overlay on|off` switches between WildCHUD's Clearcasting display and the bundled SpellActivationOverlay Clearcasting overlay.
- WildCHUD now keeps the game's own spell alerts off while its alert display is on, including after a game setting change. Turn off WildCHUD's SpellActivationOverlay alerts before you turn the game's alerts on.
- Live in-game test is still needed.

## What's new in 0.2.10

- Added one on/off option for clickable buttons on each icon row: **Top row**, **Utility row** and **Bottom row**. Find them under **Clickable buttons** in the `/chud` menu.
- Added `/chud click top|bottom|util on|off` to change one row from chat. `/chud click on|off` still turns all click-to-cast buttons on or off.
- Keybind buttons keep working when clickable buttons are off for a row.
- Live in-game test is still needed.

## What's new in 0.2.9

- WildCHUD now turns off the game's own spell activation alerts when its built-in SpellActivationOverlay alerts are on. This stops the extra game alerts for Druid Clearcasting and Rogue Riposte. Only WildCHUD's SpellActivationOverlay alerts show.
- WildCHUD's own Clearcasting vines and brackets stay on while the game's spell alerts are off.
- To use the game's spell alerts instead, turn them back on in the game options and turn off WildCHUD's SpellActivationOverlay alerts. Live in-game test is still needed.

## What's new in 0.2.8

- Lower per-frame cost and less memory churn. High-frequency events (power, cooldowns, auras, health) now share one redraw, at most about 12 times per second. The 0.5 s ticker still refreshes the HUD.
- Range checks now run only when the target or a slot changes.
- Cached repeated reads: Clearcasting cost checks, weapon imbues, side-bar candidates, bar values and text, and warning text. The HUD writes a value or text only when it changes.
- The built-in SpellActivationOverlay now skips all event work when another provider is loaded and the built-in copy is off.
- Fewer temporary tables and closures in each update.
- Live dungeon test for 0.2.8 is still needed. Check the per-frame cost and StutterAlert during dungeon combat.

## What's new in 0.2.7

- Fixed double SpellActivationOverlay alerts. If another add-on also loads SpellActivationOverlay (standalone SpellActivationOverlay, CHUD, ClassHUD, or the class's own HUD), WildCHUD's built-in copy now turns off and leaves one overlay display.
- `/chud check` now names the other SpellActivationOverlay provider and tells you that WildCHUD's built-in copy is off.
- To use WildCHUD's built-in SpellActivationOverlay and its saved options, disable the standalone `SpellActivationOverlay` add-on and reload the UI.

## What's new in 0.2.6

- Added a draggable minimap button to open the `/chud` menu. Turn it on or off with `/chud minimap on|off` or the menu box.
- The `/chud` menu now scrolls. It stays inside the screen on small displays and high UI scale.
- Added **Backup settings** and **Restore settings** in the Share section. The backup saves all WildCHUD settings for every class, plus SpellActivationOverlay options. Layout codes still work as before.
- Added `/chud check` (self-check). It checks loaded files, saved settings, icons, SpellActivationOverlay, click-to-cast support, and addon conflicts.
- Added a warning in chat when CHUD or ClassHUD loads at the same time as WildCHUD.
- Reduced background work: update and range timers pause while the HUD is hidden or idle, the mana spark stops when it is not needed, and the idle fade checks less often when off.

## What's new in 0.2.5

- Added the new WildCHUD icon to the addon list and the `/chud` menu header.
- The icon uses TGA format for reliable loading in the game client.

## What's new in 0.2.4

- Fixed the proc and debuff bar handle in edit mode. The green container was over the handle and blocked clicks. You can drag the blue proc bar box again.

## What's new in 0.2.3

- Fixed the 0.2.2 load error: `hud.copyTable` is now created after the `hud` frame exists.

## What's new in 0.2.2

- One-time copy of settings from CHUD to WildCHUD. It copies all specs, every Druid form layout, hidden icons, and SpellActivationOverlay options.
- The copy runs once on the first login when CHUD's saved settings are loaded. `/chud importchud` copies again and asks you to reload (`/reload`).
- If CHUD is not installed, copy `WTF/Account/<Account>/SavedVariables/CHUD.lua` to `WildCHUD.lua` in the same folder, then log in or run `/chud importchud`.

## What's new in 0.2.1

- The proc and debuff bar now docks inside the HUD container. It moves and scales with the HUD, and the green edit area covers it.
- `/chud` is now the main command to open settings. `/wildchud` and `/wchud` still work.
- `/chuddebug` opens the debug readout. `/wchuddebug` and `/wildchuddebug` still work.

## Features from WildCHUD 0.2.0

- New default theme **Wild**: deep forest green with a soft green glow.
- Extra themes **Amber** and **Midnight**: twelve looks in total.
- New **Stars** combo point style, with matching floating combo points on the target nameplate: five styles in total.
- WildCHUD has its own saved settings (`WildCHUDDB` and `WildCHUDSADB`) and its own frame names.
- All CHUD 0.1.15 features: all nine classes, combo styles, proc and debuff bar, click-to-cast, keybinds, spellbook and macro drag-drop, edit mode reorder and remove, green health bar, floating combo points, Wildshape for Druids and bundled SpellActivationOverlay 3.2.4.

## Themes and combo styles

- Themes: `/chud theme wild|radiant|plain|smooth|forged|flat|crimson|azure|emerald|violet|amber|midnight` (Druids also have `wildshape`).
- Combo styles: `/chud combo bar|circles|diamonds|squares|stars`.
- The menu has the same lists in the **Theme** and **Combo points** dropdowns.

## Proc and debuff bar

The movable proc and debuff bar works for all nine classes. It shows short proc buffs, passive target debuffs gated by talents, Clearcasting-style buffs and cast procs such as Nature's Grace. It does not show normal damage over time spells such as Corruption.

Open `/chud`, then click **Edit**. The proc and debuff bar is inside the green HUD area. Drag the blue proc bar box to move it, or drag green to move the whole HUD. Click **Proc bar: horizontal** or **Proc bar: vertical** on the edit bar to turn it.

## Commands

- `/chud` - open or close the menu
- `/chud edit` - open or close edit mode
- `/chud bind on|off` - keybind mode
- `/chud side on|off|horizontal|vertical` - turn the proc and debuff bar or change its direction
- `/chud swing on|off` - turn the native swing timer on or off
- `/chud swing main|off|ranged|target on|off` - turn one swing timer bar on or off
- `/chud swingconfig` - open the `/chud` menu (swing timer controls are in the menu)
- `/chud castbar on|off` - turn the native cast bars on or off
- `/chud castbar target|focus|pet on|off` - turn one cast bar type on or off
- `/chud castconfig` - open the `/chud` menu (cast bar controls are in the menu)
- `/chud stance on|off` - turn the stance / aura bar on or off
- `/chud theme <name>` - change the theme
- `/chud combo bar|circles|diamonds|squares|stars` - change the combo point style
- `/chud click on|off` - click-to-cast for all rows
- `/chud click top|bottom|util on|off` - click-to-cast buttons for one row
- `/chud test` - light every tracker for 15 seconds
- `/chud minimap on|off` - show or hide the minimap button
- `/chud check` - run the built-in self-check
- `/chud importchud` - copy CHUD settings to WildCHUD once, then reload (`/reload`)
- `/chud reset` - reset the addon settings
- `/chud debug` or `/chuddebug` - debug readout

## Backup and restore

Open `/chud`, go to **Share**, then click **Backup settings**. Copy the code and keep it safe. **Restore settings** accepts that code and replaces all WildCHUD settings for every class. Layout **Export** and **Import** still save only the layout.

## Notes

- Lua 5.1 syntax checks passed for `WildCHUD.lua`, `WildCHUD_Debug.lua`, all class files, Wildshape files and SAO files.
- Live in-game behavior of the newest changes was not tested.
- Bundled SpellActivationOverlay is MIT licensed. See `WildCHUD/NOTICE.txt` and the license files in `WildCHUD/SAO`.
- Built-in WeaponSwingTimer code is used with the author's permission. Built-in PlayersCastbars code is used with the authors' permission. See `WildCHUD/NOTICE.txt`.
