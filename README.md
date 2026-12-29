# NextInSlot

NextInSlot is a World of Warcraft gear upgrade browser and stat-weight evaluator with an interactive character sheet, slot-by-slot upgrade lists, dual-spec percentage scoring, personal Favorites/BiS marking, and optional AzerothCompendium tab integration.

## Features

* **Character Equipment View**: Inspect your character model and all 17 equipment slots in one window; click any slot to browse candidate upgrades.
* **Spec & Dual-Spec Scoring**: Automatically detects your active specialization and dual specialization, calculates stat-weight item scores, and displays exact `%` upgrades for both specs side by side.
* **Sortable Spec Switching**: Lists sort by your active specialization by default, with a one-click selector to switch to your dual spec or any other spec of your class.
* **Source Filtering**: Filter slot candidates by source (`Dungeon`, `Raid`, `Quest`, `World Drop`, `Crafted`, `Vendor / Reputation`, `PvP`), quality, usable gear, upgrades only, level range, search text, and saved Favorites / BiS.
* **Favorites & BiS Tracking**: Mark items as personal Favorites (star) or per-spec BiS targets (crown) and see those markers across the character view, upgrade list, and item tooltips.
* **Item Tooltip Upgrades**: Displays spec and dual-spec upgrade percentages directly on item tooltips, with configurable stat weights per spec.
* **Blizzard & Material Dark Themes**: Uses a Blizzard-style interface by default and supports live switching to Material Dark (as well as D4Lib's Modern and Material Light designs).
* **AzerothCompendium Integration**: Registers an optional NextInSlot tab inside AzerothCompendium when both addons are installed.

## Usage

* Left-click the minimap button to open NextInSlot.
* Right-click the minimap button to open Settings; Shift-right-click hides the minimap button.
* Click any equipment slot on the character panel to inspect and filter upgrades for that slot.
* Click the star icon on a row to toggle Favorite, or the crown icon to set/clear BiS for the active spec and slot.
* Ctrl-click an item to preview it on the 3D character model; Shift-click to link it in chat.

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

## License

See [LICENSE](LICENSE).
