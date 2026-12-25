# Testing

Scenes run the addon in Node under a client stub; `grep -n` here for a `stub.*` name before writing a scene.

## Running

- `npm test` (`node tools/test.js`, ~45 s): every test. Every scene must render byte-identical to its golden, with no text overflow. Scenes are split over several processes (`SHARDS=n`; default half the cores, 1 to 8), the other test files run in one more; only the failing tests are printed. A failing scene writes `<scene>.actual.svg` next to its golden (gitignored).
- `node tools/preview.js --check <scene>`: compare one scene only, exit 1 on a mismatch.
- `npm run preview` (every scene) / `node tools/preview.js <scene>...`: render into `tests/golden`, which blesses them; only for an intended change. Then check `git diff --stat tests/golden`.
- `node --test tests/docs.test.js`: the docs still match the files (`docs/MAP.md`, `docs/api.md`, links, `CLAUDE.md`'s size).
- Needs Node 24+, a Lua 5.1 (luajit works; `LUA=` overrides), and Polestar at `$POLESTAR_DIR`, else `../polestar` (kept at the current release, now 0.5.0); its game looks load with its Theme (`addon/Polestar/Theme/Looks/`).
- Scenes are `tests/scenes/<name>.lua`, one per rendered state; `tests/lua/stub_<key>.lua` is the client's stock frame for a window; `tools/preview/stub.lua` is the preview's extra stub. The shared stubs are Polestar's (`tests/lua/` in its checkout): grep them for a function, never read them whole.

## Test API (scene globals: `stub`, `PolestarUI`, `Polestar`, `assert`)

Generic (Polestar `wow_stub.lua`, `stub_ui.lua`; `stub_client.lua`)
- `stub.pressKey("F9")`: override binding's button click, else the game's binding (`stub.bindings[action]`, `stub.bindingRun[action]`).
- `stub.fire(event, ...)`: fire an event on every frame registered for it.
- `stub.advance(sec)`: step time (0.05 s) running timers and OnUpdates.
- `stub.RunScript(frame, "OnTextChanged", ...)`: run a frame's script and hooks (type text, click: `stub.RunScript(btn, "OnClick")`).
- `stub.inCombat = true`: `InCombatLockdown()` answers it. `stub.keys.shift = true`: `IsShiftKeyDown()`.
- `geterrorhandler()` records into `stub.errors` (it does not raise); every scene ends with `stub.assertNoErrors()`, so an error Polestar catches (a module's Enable, any event handler) fails it (`tests/errors.test.js`).
- `stub.cvars.<name> = "1"`; `stub.messages`: chat lines printed; `stub.frame(name)`; `stub.SECRET`: a secret value; `stub.fontFamilies[name]`: families made (`fam.members`).
- `stub.openMenu(owner, tag, labels)` / `stub.closeMenu()`, `stub.chatEvent`, `stub.activateChat`, `stub.makeChat`, `stub.undockChat(f, x, y)`, `stub.dockChat(f, after)`, `stub.chatBubble(name, text, x, y, forbidden)`, `stub.openOverflow()`, `stub.loadCombatLog()`, `stub.withShoppingTooltip()`: chat/tooltip scenes (`stub_chat.lua`, `wow_stub_local.lua`).
Per window (set before `Show`, read after)
- Crafting: `stub.openTradeSkill()` (TRADE_SKILL_SHOW then list update), `stub.enchanting = true`, results in `stub.crafted = {id, n}`, `stub.enchanted = {id, n, guid}`, `stub.closed`, `stub.unrouted[event]`.
- NPC (`stub_npc.lua`): `stub.interact(type)`, `stub.endInteraction(type)`, `stub.npcClosed[CloseFn]` counts (`CloseMerchant`, `CloseTrainer`, `CloseMail`, `C_Bank.CloseBankFrame`), `stub.bagsOpen`/`stub.bagsOpener`, `stub.money`, `stub.bag`, `stub.unrouted[event]`.
- Character: `stub.thenFrame(fn)` (runs `fn`, then at once the next-frame timers it set: a redraw is once a frame), `stub.secretStats`, `stub.targeting`, `stub.cursorFits[slot]`. Spellbook: `stub.pet`, `stub.linked`. Talents: `stub.dual`, `stub.noPoints`, `stub.finishCommit()`.
- Legacy: `stub.treePoints`, `stub.searched`, `stub.tracked`, `stub.modified`, `stub.finishLegacyCommit()`. World Map: `stub.watched`, `stub.abandoned`, `stub.shared`, `stub.inGroup`, `stub.xpMax`, `stub.maxLevel`, `stub.trivialOut`, `stub.caveListed`, `stub.chatOpen`. Professions: `stub.abandoned`.
- Bags (`stub_bags.lua`, after `stub_npc.lua`/`stub_auction.lua`): `stub.bags[bag][slot] = {icon, quality, count, locked, {quest, cooldown}}`, `stub.bagSlots`, `stub.newItems["bag:slot"]`, `stub.secretBags`, `stub.targeting`; results `stub.used` (UseContainerItem, errors with our code on the stack), `stub.picked`, `stub.sortedBags`, `stub.search`, `stub.stockShown[name]`, `stub.stockOpener()`; `stub.clickBackpack()` (shift: all bags), `stub.clickBagSlot(id)`, `stub.selectEnchant()` (opener `stub.dispatcher`). The slot template errors when our code writes a key its mixin reads, calls `SetBagID` or replaces one of its scripts, and takes left-ups only until `RegisterForClicks`; a slot's extra `name` puts the name in its link; a pickup puts `{"item", id}` on the cursor (`stub.bagCursor`, `GetCursorInfo`/`ClearCursor`).
- Move frames (`stub_movers.lua`): a `Polestar.Movers` stand-in set as Polestar loads (`stub.movers.specs[key]`, `.open`, `.unlocks`), Edit Mode's layouts (`stub.layouts`, `stub.activeLayout` nil until loaded, `stub.switchLayout(i)` fires `EDIT_MODE_LAYOUTS_UPDATED` and steps a frame), `stub.dragPlace(key, dx, dy)`, `stub.placeOf(frame)` -> point, x, y in UIParent's units; `stub.loadPolestar(addon, file)` runs a file of Polestar's checkout (from a function in `stub.polestarFiles`: as Polestar loads).
- Polestar's real Move frames (`stub_movers_real.lua`, after `stub_movers.lua`, whose `stub.movers` and `stub.dragPlace` it leaves unused): boxes, `Polestar.Movers.Rect`, `MoveTo`, `Reset`, `Revert`; `stub.boxClick(key, button?)` (the right button: the box's panel).
- Edit Mode's saved layouts applied (`stub_editmodepieces.lua`, after `stub_minimap`, `stub_actionbars`, `stub_micromenu`, `stub_movers`, `stub_layouts`): `C_EditMode.GetLayouts`/`SaveLayouts`/`SetActiveLayout` (places five systems, fires `EDIT_MODE_LAYOUTS_UPDATED`; an error in combat), `stub.editSaves`, `stub.editEntry(frame, i?)`, `stub.editSetting(frame, name, i?)`; `stub.placeMinimap(left, top)` (`stub_minimap.lua`).
- Game menu (`stub_gamemenu.lua`, after `stub_movers.lua`): `GameMenuFrame` with its button pool, `InitButtons` and `Layout` (guarded), Polestar's real button; `stub.menuOrder()`, `stub.menuSkin`.
- Unit frames (`stub_unitframes.lua`, loaded for every scene): `stub.units[unit] = {name, level, class, player, reaction, classification, health, max, power, powerMax, powerType, heals, absorbs, healAbsorbs, dead, ghost, offline, tapped, threat}` (values come back as `stub.secret(v)`; `stub.reveal(v)`), `stub.unitWatch()` (re-runs the unit watch and state drivers; visibility drivers also re-run every 0.2 s, as stock), `stub.vehicle`, `stub.inRaid`, `stub.raidStyleParty`, `stub.updateParty()`, `stub.updateBosses()`; Edit Mode: `stub.enterEditMode()`, `stub.exitEditMode()`, `stub.moveSystem(frame, x, y, scale?)`, `stub.applyLayout({[frame] = {x, y, scale}})`, `stub.showPartyInEditMode`. Rule 16 calls on a stock unit frame and protected calls in combat error; `f:IsProtected()` (a secure frame or a holder of one). Scenes placed by Edit Mode set `saved: PolestarUIDB = { unitPlacement = { <group> = "editmode" } }`. `f:GetRolesetNames()` (`stub_client.lua`: `SetRolesets` records `f.rolesets` and errors in combat on a protected frame); `UnitPowerPercent`. `stub.look(frame)` (everything a frame shows, secrets revealed), `stub.lookDiff(a, b)` (the first difference, nil when the same).
- Loot feed (`stub_lootfeed.lua`): `stub.lootLink(id)`, `stub.lootLine(text)`, `stub.moneyLine(text)`, `stub.skillLine(text)` (fire CHAT_MSG_LOOT/MONEY/SKILL), `stub.money` + `stub.gainMoney(c)` (PLAYER_MONEY); `stub_loot.lua` for LOOT_OPENED/CLOSED.
Scene file: leading `--@ key: value` lines (`title`, `roots` = frames drawn, `stubs` = files in `tests/lua`, `saved` = saved-variable Lua); the rest is Lua run after login. `--@ panel` starts another panel (own roots/stubs/saved header). Asserts fail the scene.
```lua
--@ title: Spellbook: search
--@ roots: PolestarUISpellbook
--@ stubs: stub_spellbook.lua
PolestarUI.Show("spellbook")
PolestarUISpellbook.Search:SetText("fire"); stub.RunScript(PolestarUISpellbook.Search, "OnTextChanged")
assert(PolestarUISpellbook:IsShown(), "closed")
```
