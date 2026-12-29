# NextInSlot

NextInSlot is a World of Warcraft gear upgrade browser, target-character planner, and stat-weight evaluator with an interactive character sheet, slot-by-slot upgrade lists, a Where-to-Go run planner, dual-spec percentage scoring, item overlays, Group Loot enhancements, and optional AzerothCompendium tab integration.

## Features

* **Character Equipment & Target Planner**: Inspect your 3D character model and all 17 equipment slots. Click any item in the upgrade list to equip it as a persistent per-spec target preview on the character sheet and 3D model, with automatic `BAGS`, `BANK`, or source badges (`DNG`, `RAID`, `QST`, `CRF`, `REP`, `VND`, `PVP`, `WLD`) until you actually equip the item.
* **Where to Go Tab**: Ranks dungeons, raids, vendors, quests, crafting professions, and PvP sources by **Most Items**, **Total Upgrade %**, **Best Upgrade %**, or **BiS / Target count**, with combinable **Target**, **BiS**, and **Fav** filters so you immediately see which run gives the most needed gear.
* **Spec & Dual-Spec Scoring**: Automatically detects your active specialization and dual specialization, calculates Level-60 rating-calibrated stat-weight scores, and displays exact `%` upgrades for both specs side by side.
* **Sortable Spec Switching**: Lists sort by your active specialization by default, with a one-click selector to switch to your dual spec or any other spec of your class.
* **Source Filtering**: Filter items by source (`Dungeon`, `Raid`, `Quest`, `World Drop`, `Crafted`, `Vendor / Reputation`, `PvP` — including currency vendors such as Pix Xizzix), usable gear, upgrades only, level range, search text, and Favorites / BiS.
* **Favorites & BiS Overlays**: Mark items as personal Favorites (star) or per-spec BiS targets (crown) and see those icons across the NextInSlot window, item tooltips, **Group Loot rolls**, **Vendor frames**, **Quest rewards / Quest log**, **Bags**, and **Bank**.
* **Group Loot Themes & Live Roll Vote Counters**: Optionally skin Blizzard Group Loot frames in **Default (Blizzard)**, **Modern**, **Material Dark**, or **Material Light**, and display live **Need**, **Greed**, **Pass**, and **Not voted** counts directly on the roll buttons (plus a built-in Group Loot preview in Settings).
* **Customizable Stat Weights**: Edit stat weights per specialization in Settings with one-click reset for the selected spec or all specs.
* **Themes & AzerothCompendium Integration**: Uses a Blizzard-style interface by default with live switching to Material Dark, Modern, and Material Light, and registers an optional **NextInSlot** side tab inside AzerothCompendium when both addons are installed.

## Usage

* Left-click the minimap button to open NextInSlot.
* Right-click the minimap button to open Settings; Shift-right-click hides the minimap button.
* Switch between **Gear & Slots** and **Where to Go** at the top of the window.
* Click any equipment slot on the character panel to inspect and filter upgrades for that slot.
* Left-click an item in the list to place/remove it in your persistent target character preview (and 3D model); Shift-click to link it in chat.
* Right-click a previewed slot (or click **Reset Slot**) to restore your equipped item, or click **Reset** on the 3D view to clear all target slots for the current spec.
* In **Where to Go**, click a location on the left to inspect all matching drops on the right; left-click an item to toggle it as a target slot or right-click to jump straight to that slot in **Gear & Slots**.
* Click the star icon on a row to toggle Favorite, or the crown icon to set/clear BiS for the active spec and slot.

### Slash Commands

| Command | Action |
| --- | --- |
| `/nis` or `/nextinslot` | Toggle the NextInSlot window |
| `/nis settings` | Open NextInSlot settings |
| `/nis reset` | Reset window position and size |

## Data

The addon ships with a static item and source database and does not record loot while playing.

* Item base metadata and stats are sourced from Blizzard client DB2 tables and hydrated live in-game via the Blizzard item API (`C_Item.GetItemStats`).
* Dungeon, raid, quest, reputation, PvP, and profession sources are based on [AzerothCompendium](https://www.curseforge.com/wow/addons/azerothcompendium) and [TrainerSpells](https://www.curseforge.com/wow/addons/trainerspells) data, as well as publicly available Classic and World of Warcraft: Forever data.
* Stat weights are original per-specialization defaults and can be customized or reset in the settings window.

## Supported Clients

* World of Warcraft: Forever / Camelot (Interface `16001`)
* Planned: Classic Era, Burning Crusade Classic, Wrath of the Lich King Classic

## Installation

Place the `NextInSlot` folder in your World of Warcraft `Interface\AddOns` directory and restart the game.

## Support & Community

* Discord: https://discord.gg/RQbeDS5svP

## License

See [LICENSE](LICENSE).
