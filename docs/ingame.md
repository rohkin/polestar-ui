# Seeing the running game

Dev tooling for looking at the real client; nothing here ships (`.pkgmeta` ignores `tools`), output goes under `screenshots/game/` (gitignored). The process for checking a change: the `check-in-game` skill. Look at the game with these before asking the user for a screenshot. Goldens prove logic, not looks.

| Want | Tool | Detail |
| --- | --- | --- |
| Run Lua, open and picture the UI, no reload | `npm run live` | [live.md](live.md) |
| The state at a bug the user points at, the session's errors | `/puisee <note>`, then `npm run see` | [see.md](see.md) |
| The screen now, or over time | `npm run look`, `npm run rec:start` | [see.md](see.md) |
| Every window and page as the client's own screenshots | `/puishots`, `npm run shots` | below |

## Live: Lua in the running game

[live.md](live.md) has the commands, the one-time `npm run live setup`, what a command sees (`ns`, `out`, `check`, `shot`, `tree`, `audit`, `probe`, `menu`, `wait`, `keep`) and the limits. Keep in mind: 40 commands per UI load; changed code needs `npm run live boot <file.lua> [note="<text>"]` and one reload by the user; `npm run live` stays in the main thread, one command at a time.

Scripts in `tools/live/`:

- `windows.lua [key|all] [deep]`: every self-opening window as a picture cut to the window plus a text audit; `deep`: also each widget's tooltip, the filter dropdowns and "..." menus.
- `polestar.lua [settings|guides] [deep]`: Polestar's own settings pages/tabs and guides sections, the reference to compare ours against.
- `hud.lua [keep|off]`: every HUD piece at once without Move frames' boxes (`ns.ShowAll`: unit frame stand-ins, loot samples) in one full-screen picture plus each piece's rect, then put back.

## See and record

[see.md](see.md): `/puisee` marks (addon: `npm run link:see`; `npm run see:watch`, read `screenshots/game/digest.md` first and open a mark's crop only if needed), `npm run look`, `npm run rec:start` / `rec:stop` / `rec:sheet`, `npm run crop`, and what each costs in tokens.

## Screenshots (`/puishots`)

Dev addon `tools/shots/PolestarUI_Shots`, never shipped (`.pkgmeta` ignores `tools`). `npm run link:shots` (junction, as `link`; `unlink:shots`). In game, `/puishots` or left-click its button on the minimap's left edge: every window and page Polestar: UI opens on its own, then the plain HUD (NPC windows skipped); `/puishots <key>`, `/puishots hud` (right-click). At the end a modal offers Reload, which writes the list. `npm run shots [-- --dry-run]` copies the last run into `screenshots/game/<run>/<key>-<page>.png` and `screenshots/game/latest/` (gitignored); `npm run shots:watch` does each new run once as its list lands and prints `SHOTS <n> files -> screenshots/game/<run>/` (tail it, then read `latest/`).
