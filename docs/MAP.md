# Map

One row per file the game loads (`PolestarUI.toc`, plus what `WorldMap.xml` and the client load). Key: the `/pui` name (`ns.Module`). Stubs: `tests/lua/stub_<name>.lua`. Scenes: `tests/scenes/<key>*.lua`. A new file gets its row here (`tests/docs.test.js` checks).

Load order is the .toc's: `Core/`, `Movers.lua`, `Modules/`, `Addons/`, `Layouts.lua`, `LayoutPreview.lua`, `Settings.lua`, `Setup.lua`. A new window goes before Tooltips.

## Core

| File | Key | What | Doc | Stubs |
| --- | --- | --- | --- | --- |
| `Core/Modules.lua` | - | Module registry, login, after-combat, clashes, popups | `docs/api.md` | clash, daylight, loginerror |
| `Core/Shell.lua` | - | Window shell, tabs, rail, filters, game menus | `docs/api.md`, `docs/DESIGN.md` | - |
| `Core/Widgets.lua` | - | Wells, items, money, text, names, secret values | `docs/api.md` | - |
| `Core/NpcWidgets.lua` | - | NPC portrait, friendship bar, quest rewards | `docs/api.md` | npc |
| `Core/Restyle.lua` | - | Restyle kit for stock frames | `docs/api.md`, `docs/CLIENT.md` | - |
| `Core/Doors.lua` | - | Secure doors, bindings, interactions, NPC bags | `docs/api.md`, `docs/CLIENT.md` | npc |
| `Core/Dock.lua` | - | Docking, floating windows, flyout seam | `docs/api.md` | - |
| `Core/WindowMenu.lua` | - | Switching, "..." menu, `/pui` | `docs/api.md` | - |
| `Movers.lua` | - | Places of our pieces, Move frames | `docs/movers.md` | movers, movers_real |

## Windows

| File | Key | What | Doc | Stubs |
| --- | --- | --- | --- | --- |
| `Modules/CharacterPages.lua` | - | Character's other pages' lists | `docs/windows/character.md` | character |
| `Modules/Character.lua` | character | Character shell, gear, stats, pet | `docs/windows/character.md` | character |
| `Modules/CharacterGear.lua` | - | Gear manager, titles, enchanting | `docs/windows/character.md` | character |
| `Modules/CharacterDetails.lua` | - | Character detail flyouts | `docs/windows/character.md` | character |
| `Modules/Spellbook.lua` | spellbook | Spellbook | `docs/windows/spellbook.md` | spellbook |
| `Modules/Talents.lua` | talents | Talent trees | `docs/windows/talents.md` | talents |
| `Modules/Professions.lua` | professions | Professions book page | `docs/windows/professions.md` | professions |
| `Modules/Crafting.lua` | crafting | Trade skill (crafting) window | `docs/windows/crafting.md` | crafting |
| `Modules/Legacy.lua` | legacy | Renown, challenges, legacy tree | `docs/windows/legacy.md` | legacy |
| `Modules/WorldMap.xml` | - | Map canvas template; loads the two below | `docs/windows/worldmap.md` | - |
| `Modules/QuestLog.lua` | - | Quest log panel on the map | `docs/windows/worldmap.md` | worldmap |
| `Modules/WorldMap.lua` | map | World map window | `docs/windows/worldmap.md` | worldmap |
| `Modules/Bank.lua` | bank | Bank and Warband bank | `docs/windows/bank.md` | bank |
| `Modules/Mail.lua` | mail | Mailbox | `docs/windows/mail.md` | mail |
| `Modules/Gossip.lua` | gossip | NPC gossip | `docs/windows/gossip.md` | gossip |
| `Modules/Merchant.lua` | merchant | Vendor | `docs/windows/merchant.md` | merchant |
| `Modules/Trainer.lua` | trainer | Class and profession trainers | `docs/windows/trainer.md` | trainer |
| `Modules/QuestDialog.lua` | questdialog | Quest offer, progress, reward | `docs/windows/questdialog.md` | questdialog |
| `Modules/Social.lua` | social | Friends, allies, requests, raid | `docs/windows/social.md` | social |
| `Modules/Auction.lua` | auction | Auction house | `docs/windows/auction.md` | auction |
| `Modules/Guild.lua` | guild | Guild roster, news, benefits | `docs/windows/guild.md` | guild |
| `Modules/Macros.lua` | macros | Macro editor | `docs/windows/macros.md` | macros |
| `Modules/Inspect.lua` | inspect | Inspect another player | `docs/windows/inspect.md` | inspect |
| `Modules/Collections.lua` | collections | Mounts, toys, pets, appearances | `docs/windows/collections.md` | collections |
| `Modules/GroupFinder.lua` | groupfinder | Group Finder shell | `docs/windows/groupfinder.md` | groupfinder |
| `Modules/GroupFinderListing.lua` | - | Group Finder: Listing page | `docs/windows/groupfinder.md` | lfglisting |
| `Modules/GroupFinderBrowse.lua` | - | Group Finder: Browse page | `docs/windows/groupfinder.md` | lfgbrowse |
| `Modules/GroupFinderWho.lua` | - | Group Finder: Who page | `docs/windows/groupfinder.md` | who |

## HUD

| File | Key | What | Doc | Stubs |
| --- | --- | --- | --- | --- |
| `Modules/HUD.lua` | - | HUD kit (`ns.HUD`) | `docs/api.md`, `docs/DESIGN.md` | - |
| `Modules/Fader.lua` | - | HUD fade | `docs/fade.md` | - |
| `Modules/UnitFrames.lua` | unitframes | Unit, party and boss frames | `docs/windows/unitframes.md` | unitframes, clique |
| `Modules/Minimap.lua` | minimap | Minimap restyle | `docs/windows/minimap.md` | minimap, minimapaddon, editmode |
| `Modules/EditModeMovers.lua` | - | The game's own HUD pieces in Move frames, through the saved Edit Mode layout | `docs/movers.md` | editmodepieces |
| `Modules/ActionStates.lua` | - | Action button states (cast, proc, attack, ...) | `docs/windows/actionbars.md` | actionbars |
| `Modules/ActionBars.lua` | actionbars | Action bar restyle | `docs/windows/actionbars.md` | actionbars, editmode |
| `Modules/MicroMenu.lua` | micromenu | Micro menu restyle | `docs/windows/micromenu.md` | micromenu |
| `Modules/GameMenu.lua` | - | "Move frames" button in the game menu | `docs/windows/gamemenu.md` | gamemenu |
| `Modules/Auras.lua` | auras | Buffs and debuffs | `docs/windows/auras.md` | auras |
| `Modules/CastBars.lua` | castbars | Cast bars | `docs/windows/castbars.md` | castbars |
| `Modules/StatusBars.lua` | statusbars | Experience and reputation bars | `docs/windows/statusbars.md` | statusbars, questxp, xpmark |
| `Modules/CooldownViewer.lua` | cooldowns | Cooldown Manager viewers | `docs/windows/cooldowns.md` | cooldowns |
| `Modules/ResourceDisplay.lua` | resource | Personal Resource Display | `docs/windows/resource.md` | resource |
| `Modules/Nameplates.lua` | nameplates | Nameplates | `docs/windows/nameplates.md` | nameplates |
| `Modules/DamageMeter.lua` | damagemeter | Our damage meter | `docs/windows/damagemeter.md` | damagemeter |

## Bags and loot

| File | Key | What | Doc | Stubs |
| --- | --- | --- | --- | --- |
| `Modules/BagCategories.lua` | - | Which category a bag item goes in | `docs/windows/bags.md` | bags |
| `Modules/Bags.lua` | bags | Bags windows | `docs/windows/bags.md` | bags |
| `Modules/BagGroups.lua` | - | Bag groups window | `docs/windows/bags.md` | baggroups |
| `Modules/BagBar.lua` | bagbar | Stock bag bar restyle | `docs/windows/bagbar.md` | bagbar |
| `Modules/Loot.lua` | loot | Loot window | `docs/windows/loot.md` | loot |
| `Modules/LootFeed.lua` | lootfeed | Loot, money and skill-up rows | `docs/windows/lootfeed.md` | lootfeed |

## Chat and tooltips

| File | Key | What | Doc | Stubs |
| --- | --- | --- | --- | --- |
| `Modules/Tooltips.lua` | tooltips | Stock tooltips restyle | `docs/windows/tooltips.md` | tooltips |
| `Modules/Chat.lua` | chat | Stock chat restyle | `docs/windows/chat.md` | chat |

## Other addons

| File | Key | What | Doc | Stubs |
| --- | --- | --- | --- | --- |
| `Addons/AuctionHouse.lua` | - | Auction starts off beside AH addons | `docs/addons.md` | auctionator |
| `Addons/Baganator.lua` | baganator | Baganator skin | `docs/addons.md` | baganator |
| `Addons/Bagnon.lua` | - | Bags and Bank off beside Bagnon | `docs/addons.md` | bagnon |
| `Addons/HereBeDragons.lua` | - | Other addons' pins on our map | `docs/addons.md` | hbd |
| `Addons/Immersion.lua` | - | Gossip, quest dialog off beside Immersion | `docs/addons.md` | immersion |
| `Addons/OpenMap.lua` | - | Our look on OpenMap's map | `docs/addons.md` | openmap |
| `Addons/Questie.lua` | - | Questie icons on our map | `docs/addons.md` | questie |
| `Addons/ForeverQuestTintData.lua` | - | Generated Classic quest IDs | `docs/addons.md` | foreverquesttint |
| `Addons/ForeverQuestTint.lua` | - | Forever quest marks in our log | `docs/addons.md` | foreverquesttint |
| `Addons/TalentsForever.lua` | - | Talents Forever button and ring | `docs/addons.md` | talentsforever |
| `Addons/WhatsTraining.lua` | - | What's Training? Spellbook tab | `docs/addons.md` | whatstraining |

## Setup and settings

| File | Key | What | Doc | Stubs |
| --- | --- | --- | --- | --- |
| `Layouts.lua` | - | Screen layout presets | `docs/movers.md` | layouts, layoutknown |
| `LayoutPreview.lua` | - | A layout preset's wireframe (setup cards, the Layout tab's preview) | `docs/settings.md` | - |
| `Settings.lua` | - | Our page in Polestar's settings | `docs/settings.md` | - |
| `Setup.lua` | - | First-run setup window | `docs/settings.md` | layouts |
| `Bindings.xml` | - | Key bindings (damage meter toggle), not in .toc | - | - |

Shared stubs: `stub_client`, `wow_stub_local`, `stub_ui_local` (ours, over Polestar's). `live_harness.lua` runs the live addon.

## tools/

| Path | What |
| --- | --- |
| `tools/test.js` | `npm test`: scenes sharded over processes |
| `tools/preview.js`, `tools/preview/` | Render scenes to SVG, compare with goldens |
| `tools/new-window.js` | Scaffold a window |
| `tools/release.js` | Cut a release (release skill) |
| `tools/link.js` | Junction into the game's AddOns folder |
| `tools/live.js`, `tools/live/` | Lua in the running game (`docs/live.md`) |
| `tools/see.js`, `tools/see/` | Marks and errors from the game (`docs/see.md`) |
| `tools/look.js` | Screen grabs and recordings (`docs/see.md`) |
| `tools/shots.js`, `tools/shots/` | Collect `/puishots` screenshots (`docs/ingame.md`) |
| `tools/sync-fqt.js` | `npm run sync:fqt`: ForeverQuestTint's quest list |
| `tools/lib/lua.js` | Finds a Lua 5.1 |

## tests/

| Path | What |
| --- | --- |
| `tests/preview.test.js` | Every scene against its golden, no overflow |
| `tests/scenes/`, `tests/golden/` | Scenes and their renders (never read goldens) |
| `tests/lua/` | Stubs |
| `tests/helpers/lua.js` | Runs the addon under Lua in Node |
| `tests/docs.test.js` | Docs match the files |
| `tests/errors.test.js`, `tests/oldfolder.test.js` | Caught errors fail a scene; old folder stands down |
| `tests/live.test.js`, `tests/see.test.js` | The live bridge and see tools |

## docs/

| Path | What |
| --- | --- |
| `docs/CLIENT.md` | Client rules learnt from bugs: before any surface work |
| `docs/DESIGN.md` | Shared design sections, window index |
| `docs/windows/` | One file per window or HUD element (`gamemenu.md`: the menu's restyle is dropped, our button in it is built) |
| `docs/api.md` | `ns.*` and `H.*` helpers |
| `docs/testing.md` | Running tests, scene and stub API |
| `docs/ingame.md`, `docs/live.md`, `docs/see.md` | Seeing the running game |
| `docs/addons.md` | Third-party addon integrations |
| `docs/movers.md`, `docs/fade.md`, `docs/settings.md` | Places and layouts, HUD fade, settings page |
| `docs/curseforge.md`, `docs/curseforge/` | Project page |
| `docs/plans/` | Plans |

## .claude/skills/

| Skill | When |
| --- | --- |
| `stock-to-polestar` | Planning a new window or reskin |
| `check-in-game` | Seeing a change in the game before calling it done |
| `hud-layout` | HUD places, sizes, layout reviews |
| `bug-hunt` | The in-game error log |
| `release` | Cutting a release |
