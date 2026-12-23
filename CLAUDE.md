# Polestar: UI

WoW (Forever client) addon: replaces stock Blizzard windows with Polestar's kit (`Polestar.Widgets`, `Polestar.Theme`). Lua 5.1, tested in Node under a client stub. Depends on the Polestar addon.

## Layout
- One row per file (module key, doc, stub): `docs/MAP.md`. `PolestarUI.toc` is the load order: `Core/`, `Movers.lua`, `Modules/`, `Addons/` (third-party, no-op without the addon), `Layouts.lua`, `Settings.lua`, `Setup.lua`.
- The addon folder is `PolestarUI`: Polestar claims every `Polestar_*` folder as its own suite; ours stands down while an old `Polestar_UI` copy loads.
- `.ref/wow-ui-source-forever`: stock Blizzard sources, grep only. Polestar itself: `$POLESTAR_DIR`, else `../polestar` (`addon/`, shared stubs in `tests/lua/`).

## Read before you…

| Doing | Read |
| --- | --- |
| any surface work | `docs/CLIENT.md` (taint, secret values, secure buttons, doors): MANDATORY |
| call or add an `ns.*` / `H.*` helper | `grep -n "ns.Name" docs/api.md` |
| write a scene or test | `docs/testing.md` |
| look at the running game | `docs/ingame.md`, the `check-in-game` skill |
| work on a window or HUD element | its `docs/windows/<key>.md` (`docs/MAP.md` names it), never all of them |
| plan a new window or reskin | the `stock-to-polestar` skill |
| change the shell, shared components | `docs/DESIGN.md` |
| change a HUD place, size or preset | the `hud-layout` skill, `docs/movers.md` |
| touch another addon's integration | `docs/addons.md` |
| touch the settings page or setup | `docs/settings.md` |

Large docs (`CLIENT.md`, `docs/windows/bags.md`, `docs/windows/collections.md`): `grep -n '^#'` first, read by section.

## Commands
- `npm test` (~45 s): every scene byte-identical to its golden, no text overflow.
- `node tools/preview.js --check <scene>`: compare one, blesses nothing.
- `npm run preview` / `node tools/preview.js <scene>...`: render and bless goldens (only for an intended change).
- `node tools/new-window.js <key> <StockFrame>`: scaffold a window (module, stub, scene, .toc line, `docs/MAP.md` row, stub doc); never overwrites.
- `node tools/release.js [version|patch|minor] [--push] [--dry-run]`: see the release skill.
- `npm run link` / `npm run unlink`: junction the repo into the WoW Forever AddOns folder (`$WOW_FOREVER_ADDONS` or autodetected); unlink removes only a junction.
- Game, Lua with no reload (dev only, `docs/live.md`): `npm run live eval "<lua>"`, `npm run live run <file.lua>`.
- Game, a bug the user marks with `/puisee` (`docs/see.md`): `npm run see`.
- Game, the screen (`docs/see.md`): `npm run look`, `npm run rec:start` / `rec:stop`.
- Game, screenshots of every window (`docs/ingame.md`): `/puishots`, `npm run shots`.
- Needs Node 24+, a Lua 5.1 (luajit works; `LUA=` overrides), Polestar at `../polestar`.

## Never read
- `tests/golden/*.svg` (up to 210 KB, huge lines). Use `--check` and `git diff --stat`.
- `LICENSE`; `.ref` except by grep; the Polestar stubs whole (`wow_stub.lua` is 1,300+ lines: grep for the function).

## A new window touches
Module (`Modules/<Key>.lua`), `tests/lua/stub_<key>.lua`, `tests/scenes/<key>*.lua` (+ blessed goldens), a `.toc` line, `docs/windows/<key>.md` with its row in the DESIGN.md index, a `docs/MAP.md` row, and `CHANGELOG.md`. The scaffold writes the module, stub, scene, `.toc` line, `docs/MAP.md` row and a stub doc; the rest is yours.

## Conventions
- Delegation: execute tasks through subagents (Agent tool); the main thread researches, plans, briefs, reviews the result and verifies (tests, the live bridge). Model and effort per task in each Agent call: `haiku`/`low` for lookups and mechanical edits (doc lines, renames, a `--check` run); `sonnet`/`medium` for ordinary module, test and doc work; `opus`/`high` for taint, secret values, secure frames, Edit Mode systems or work across modules (CLIENT.md rules). The `fable` model, or effort above `high` (`xhigh`, `max`), only after asking the user (AskUserQuestion). Independent tasks run in parallel. `npm run live` stays in the main thread (one command at a time, 40 per load).
- Performance over quick fixes: no polling (OnUpdate or ticker loops re-checking state) and no full rescans of a big list on a timer when an event, a callback or a post-hook (`hooksecurefunc` on the function that makes the change) can say what changed; update only what changed. If no change signal exists, say so and ask the user before polling; never ship it silently.
- Commits: one imperative sentence, subject line only (e.g. "Add a window scaffold script ..."). No body, no attribution trailer.
- A new `ns` export gets its line in `docs/api.md`, a new file its row in `docs/MAP.md` (`tests/docs.test.js` checks).
- Module skeleton (copy `Modules/Spellbook.lua`): `local ADDON, ns = ...; local W = Polestar.Widgets`; `build()` = `ns.Shell(NAME, {width, height})`, `ns.Dock(f)`, `ns.WindowMenu(f, key)`, `ns.Compact(f)`, `Polestar.CloseOnEscape(NAME)`; `refresh()` = `ns.TopNav` (or the slim `ns.GameRail`), `W.ShellTitle`, `ns.Footer`, `W.ShellBody`; `M.Show/Toggle`; `M.Enable()` calls `ns.Doors` and registers events; `M.stock()` returns the stock frame when shown; `ns.Module(key, M)`.
- Page nav = the stock window's tabs, on the compact grid (`ns.Compact`), no sidebar: stock text tabs (Talents, Spellbook, Character, Inspect, Social, Bank, Macros, Mail, Merchant, Trainer) are top tabs (`ns.TopNav`, the stock tab icon on a tab where it has one, search+filter on the tab row); stock icon side-tabs (Guild, Professions/Crafting, Legacy, Collections, GroupFinder) are a slim rail (`ns.GameRail(..., { slim = true })`, labels in tooltips). The subject (name, class, level, NPC) leads the subtitle, never a sidebar block. No `W.ShellNav` sidebar in a new window.
- Prefer the stock frame and its functionality: veil, follow and reuse it (the stock window closed or never opened, CLIENT.md rules 1, 8, 10; stock unit frames veiled as Edit Mode's proxies, rule 16). Hiding, re-anchoring, unregistering events or replacing a stock frame is allowed when needed: the code comment and `docs/windows/<key>.md` say why, no taint (no protected calls in combat, no Lua keys/methods on secure frames unless proven safe), nothing left broken for the player. No leave needed per case.
- Switching a module off that stopped stock routing (`reloadOff`) takes effect "after /reload"; say so in text and tests.
- Polestar 0.4.0 is the minimum (`ns.PolestarTooOld`: older, no module enables and one chat line says so); use its exports directly. Feature-detect only exports newer than 0.4.0 and ship without them until they exist, e.g. `local q = Polestar.QoL and Polestar.QoL.QuestXP` (0.4.1; StatusBars).
- Intended visual change: run `npm run preview`, check `git diff --stat tests/golden`, commit goldens with the change.
- A visual, HUD, window or settings change is not done until it has been seen in the running game through the live bridge (the `check-in-game` skill, `docs/live.md`): goldens prove logic, not looks. Changed code: `npm run live boot` and one reload by the user; never ask them for a screenshot first.
