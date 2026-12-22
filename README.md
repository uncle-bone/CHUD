# CHUD

> **[Download CHUD 0.1.15 - Latest Stable](https://github.com/uncle-bone/CHUD/releases/download/v0.1.15/CHUD-0.1.15.zip)** ([release notes](https://github.com/uncle-bone/CHUD/releases/tag/v0.1.15))

**Latest stable release: 0.1.15 for World of Warcraft Forever (interface 16001).** The package contains one install folder, `CHUD`.

CHUD is a class HUD addon for WoW Forever. One movable display follows your spec: health and power bars, your spec's moves, your damage over time on the target, the procs your talents give, a utility row you can switch on, timers that keep running in combat, your class's buff reminders, and SpellActivationOverlay proc alerts built in. Supported classes: Priest, Hunter, Mage, Paladin, Warrior, Rogue, Shaman, Warlock and Druid.

## Downloads

Install the `CHUD` folder from the ZIP into your `Interface/AddOns` folder. Do not install the ZIP file itself.

- [CHUD 0.1.15](https://github.com/uncle-bone/CHUD/releases/download/v0.1.15/CHUD-0.1.15.zip)

This is the stable release of CHUD. If you used the old name, remove the old `ClassHUD` folder and the standalone `SpellActivationOverlay` folder before you install CHUD.

Open the menu with `/chud` or `/classhud`. The old `/classhud` commands still work.

## What's new in 0.1.15

- Fixed a load error in 0.1.14: `CHUD.lua` used `hud` before it was created. The addon loads again.

## What's new in 0.1.14

- Added four palette themes: **Crimson**, **Azure**, **Emerald** and **Violet**. Each tints the icon frames and glow.
- Added the **Flat** theme: a clean, low-glow version of Smooth.
- Added combo point styles: **Bar** (default), **Circles**, **Diamonds** and **Squares**. Pick one in the menu under **Combo points**, or use `/chud combo bar|circles|diamonds|squares`. The style also changes the floating combo points on the target nameplate.
- Added floating combo points for Rogues, on the target nameplate.
- The proc and debuff bar now also shows Clearcasting-style buffs and cast procs such as Nature's Grace. In combat, Blizzard's aura mirrors draw over fixed slot placeholders so procs stay visible when auras cannot be read.
- The proc and debuff bar icons now use the active theme frame and glow.
- Audit fixes: the Shaman totem weapon cache no longer shares a table with the totem icon cache; side bar icons sit under Blizzard's aura mirrors.
- Kept all earlier features: CHUD naming, click-to-cast, keybinds, spellbook and macro drag-drop, edit mode reorder and remove, green health bar, Warlock support and bundled SpellActivationOverlay 3.2.4.

## Themes and combo styles

- Themes: `/chud theme radiant|plain|smooth|forged|flat|crimson|azure|emerald|violet` (Druids also have `wildshape`).
- Combo styles: `/chud combo bar|circles|diamonds|squares`.
- The menu has the same lists in the **Theme** and **Combo points** dropdowns.

## Proc and debuff bar

The movable proc and debuff bar works for all nine classes. It shows short proc buffs (`stacks` slots), passive target debuffs gated by talents (for example Demonic Brand, Fire Vulnerability, Winter's Chill and Shadow Weaving), Clearcasting-style buffs and cast procs such as Nature's Grace. It does not show normal damage over time spells such as Corruption.

Open `/chud`, then click **Edit**. The proc and debuff bar has its own blue box in edit mode. Drag the box to move the bar. Click **Proc bar: horizontal** or **Proc bar: vertical** on the edit bar to turn it. Use the **Hide** box beside the bar to hide it, or the **Proc and debuff bar** option in the menu.

Drag a spell or macro from the spellbook or action bar onto a HUD row to add it. Drag an icon off every row to remove it. Click an icon in edit mode to hide or show it, and Shift+drag to move it along a row.

Use **Bind keys** beside **Edit**, or `/chud bind`, to set click-to-cast keys. Hover an icon and press a key to bind that spot. Press Delete to clear a bound key, and Escape to close keybind mode.

## Commands

- `/chud` - open or close the menu
- `/chud edit` - open or close edit mode
- `/chud bind on|off` - keybind mode
- `/chud side on|off|horizontal|vertical` - turn the proc and debuff bar or change its direction
- `/chud theme <name>` - change the theme
- `/chud combo bar|circles|diamonds|squares` - change the combo point style
- `/chud click on|off` - click-to-cast
- `/chud test` - light every tracker for 15 seconds
- `/chud reset` - reset the addon settings
- `/chud debug` - debug readout

## Notes

- CHUD runs on WoW Forever. Check the TOC file for the current interface versions.
- Lua 5.1 syntax checks passed for CHUD.lua and all class files. Live in-game behavior of the newest changes was not tested.
- Original addon by LimJahey1337. Bundled SpellActivationOverlay is MIT licensed. See `CHUD/NOTICE.txt` and the license files in `CHUD/SAO` for details.
