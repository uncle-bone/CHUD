# CHUD

> **[Download CHUD 0.1.13 - Latest Stable](https://github.com/uncle-bone/CHUD/releases/download/v0.1.13/CHUD-0.1.13.zip)** ([release notes](https://github.com/uncle-bone/CHUD/releases/tag/v0.1.13))

**Latest stable release: 0.1.13 for World of Warcraft Forever (interface 16001).** The package contains one install folder, `CHUD`.

CHUD is a class HUD addon for WoW Forever. One movable display follows your spec: health and power bars, your spec's moves, your damage over time on the target, the procs your talents give, a utility row you can switch on, timers that keep running in combat, your class's buff reminders, and SpellActivationOverlay proc alerts built in. Supported classes: Priest, Hunter, Mage, Paladin, Warrior, Rogue, Shaman, Warlock and Druid.

## Downloads

Install the `CHUD` folder from the ZIP into your `Interface/AddOns` folder. Do not install the ZIP file itself.

- [CHUD 0.1.13](https://github.com/uncle-bone/CHUD/releases/download/v0.1.13/CHUD-0.1.13.zip)

This is the stable release of CHUD. If you used the old name, remove the old `ClassHUD` folder and the standalone `SpellActivationOverlay` folder before you install CHUD.

Open the menu with `/chud` or `/classhud`. The old `/classhud` commands still work.

## What's new in 0.1.13

- Renamed the addon to CHUD and added `/chud`.
- Added click-to-cast on HUD icons, out of combat.
- Added spell, item and spell-macro drops from the spellbook or action bars onto a HUD row.
- Added keybind mode: hover an icon and press a key to bind that spot. Use **Bind keys** in the menu or `/chud bind`.
- Added custom tracked icons, the green health bar option and Warlock support for all three specs.
- Added a movable proc and passive-debuff bar. It can be horizontal or vertical, can be moved in edit mode, and tracks procs and passive target debuffs such as Demonic Brand, Decimation and Nightfall. It does not track normal damage over time spells such as Corruption.
- Icons dragged off the HUD rows are now removed. Old off-screen floating icons are cleared on load.
- Bundled SpellActivationOverlay 3.2.4 with the addon.

## Edit mode and the proc bar

Open `/chud`, then click **Edit**. The proc and debuff bar has its own blue box in edit mode. Drag the box to move the bar. Click **Proc bar: horizontal** or **Proc bar: vertical** on the edit bar to turn it. Use the **Hide** box beside the bar to hide it, or the **Proc and debuff bar** option in the menu.

Drag a spell or macro from the spellbook or action bar onto a HUD row to add it. Drag an icon off every row to remove it. Click an icon in edit mode to hide or show it, and Shift+drag to move it along a row.

Use **Bind keys** beside **Edit**, or `/chud bind`, to set click-to-cast keys. Hover an icon and press a key to bind that spot. Press Delete to clear a bound key, and Escape to close keybind mode.

## Commands

- `/chud` - open or close the menu
- `/chud edit` - open or close edit mode
- `/chud bind on|off` - keybind mode
- `/chud side on|off|horizontal|vertical` - turn the proc and debuff bar or change its direction
- `/chud click on|off` - click-to-cast
- `/chud test` - light every tracker for 15 seconds
- `/chud reset` - reset the addon settings
- `/chud debug` - debug readout

## Notes

- CHUD runs on WoW Forever. Check the TOC file for the current interface versions.
- Package checks passed. Live in-game behavior of the newest changes was not tested.
- Original addon by LimJahey1337. Bundled SpellActivationOverlay is MIT licensed. See `CHUD/NOTICE.txt` and the license files in `CHUD/SAO` for details.
