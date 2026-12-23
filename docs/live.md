# Live: Lua in the running game, answered without a reload

Dev tooling so Claude can open, measure and look at the real UI on its own. Nothing here ships (`.pkgmeta` ignores
`tools`). Output goes under `screenshots/game/live/` (gitignored). The scenes and goldens test logic in a stub; this
is the game itself.

| Want | Run |
| --- | --- |
| Lua in the game now | `npm run live eval "return GetBuildInfo()"`, or `npm run live run <file.lua> [args]` |
| Every window Polestar: UI opens on its own, cut to the window, text audited | `npm run live run tools/live/windows.lua [key\|all] timeout=180` |
| The same plus every widget's tooltip, the filter dropdowns and the "..." menus | `npm run live run tools/live/windows.lua all deep timeout=400` |
| Every HUD piece at once, no Move frames boxes (unit frames standing in, the loot samples, the meter, the fade lifted): one full-screen picture and every shown piece's rect, then all put back and checked | `npm run live run tools/live/hud.lua [all\|meter\|nometer] [keep\|off] timeout=60` (`keep` leaves it up, `off` puts it back) |
| Every action button state in our look at once on the main bar (cast, interrupt, proc, attack, ...), pictured, then put back | `npm run live run tools/live/states.lua [seconds] timeout=60` (20 s by default; out of combat) |
| Polestar's own windows to compare against: every settings page and tab, every guides section | `npm run live run tools/live/polestar.lua [settings\|guides\|all] [deep] timeout=600` |
| What each of our frames' OnUpdate and OnEvent costs, by the line that made the frame (their handlers wrapped meanwhile, then put back) | `npm run live run tools/live/profile.lua [seconds] [combat] timeout=60` (`combat`: waits up to 25 s for a fight) |
| A command for the next login while the game is shut | `npm run live boot <file.lua> [args] later`, then after the login `npm run live collect` |
| A changed `Live.lua` into the running game | `npm run live upgrade` |
| The same after a reload (changed code) | `npm run live boot <file.lua> [note="<text>"]`, then the user reloads once: the game shows a "Reload for Claude" button meanwhile |
| Ask for a reload by hand, or take the button away | `npm run live remind "<text>"`, `npm run live remind off` |

Exit 1 when the command raised, a `check` failed, the client logged an error or a blocked action meanwhile, or no
answer came. The report is printed (`out`, failed checks, notes, client errors, each picture's path, size and token cost)
and kept as `screenshots/game/live/<id>/report.json`; pictures also land in `screenshots/game/live/latest/`.

## Setup, once

`npm run live setup` writes 40 command slots (`tools/live/slots`, gitignored) and links them and
`tools/live/PolestarUI_Live` into the game's AddOns folder (`npm run live unlink` removes the links). The game finds
new addon folders only at start: quit it fully once, start it, keep "Polestar: UI Live" enabled.

## How it works

Nothing is typed, clicked or sent into the game, and no game memory is read.

- In: a command is Lua source in a file. Each slot is a load on demand addon (`PolestarUI_Live_NN`), and the client
  reads such an addon's files from disk when it is loaded, not at login. The tool writes the command into every
  slot; the addon loads the next unused one. A slot loads once per UI load: 40 commands, then a reload gives them
  back (the report says how many are left).
- The signal to load it: the tool makes the game window 16 px narrower and puts it back (`SetWindowPos`, as a
  window manager would); the addon hears `DISPLAY_SIZE_CHANGED` and pulls half a second after the last change.
  `/puilive` in game does the same by hand (`nosignal`).
- Out: the only thing an addon can put on disk before a reload is a screenshot. The report is JSON (deflated when
  the client has `C_EncodingUtil`) drawn as a grid of 4 px cells, 3 bits a cell, in a black band across the top of
  the screen for one frame (8 rows of cells at most, 32 px; the rest of the screen stays visible); the tool reads it
  back with a checksum. A band holds 1,260 bytes at 1920 px wide (7 payload rows of 480 cells; a report too long
  for one takes several frames, one a second: most reports are 0.2 to 2 KB deflated, one or two frames). A report
  that would take more than 8 bands (about 10 KB deflated at 1920x1080) is drawn over the whole screen instead,
  30,000 bytes a frame, as before: the black screen then flashes once a frame. The tool reads the cells row by row
  from the header either way (no band height in the header, protocol version 1 unchanged). A picture carries a
  224 px strip in the top-left corner naming it. The
  tool deletes its own screenshots from the game's folder (`keep` leaves them); anyone else's are left alone.
- A command is run once (its id) and only while fresh (`ttl`, 120 s; boot: as long as the tool waits, 900 s at least): a stale file does nothing.
- `Boot.lua` (gitignored, written by `boot`) holds one command the addon runs 3 s after the next login or reload,
  once per id (kept in `PolestarUILiveDB.bootRan`, so a queued `later` command does not run again each reload).
- Options are `timeout=`, `ttl=`, `exe=`, `note=`, `keep`, `nosignal` and `later`; any other `word=` is Lua or an argument.
- While `boot` waits (with no game running it says so and waits for the login), the running game shows the reload button (`PolestarUILive.NeedReload(text)`): a pulsing
  "Reload for Claude" button with the note under it, the player's indicator that a check waits. Its click is the
  player's own hardware click, so `ReloadUI()` is allowed (the addon never reloads by itself); dragged anywhere, its
  place kept in `PolestarUILiveDB.reloadAt`; right-click hides it; a reload starts with it hidden.
  `later` writes `screenshots/game/live/pending.json`; `collect` reads that command's report from the screenshots
  taken since, then clears both.

A reload itself cannot be started from here: `C_UI.Reload` does nothing from addon code in this client and a
keypress sent by a program is input automation. Reloading stays the user's one action.

## What a command sees

Its own globals stay in the command; the game's are read as usual (write one as `_G.name = v`).

- `ns` (PolestarUI), `keep` (a table that lasts the UI load), `wait(sec)`.
- `out(...)` / `print(...)`: lines of the report; what the chunk returns is added (tables as JSON).
- `check(ok, msg)`: a failed check fails the run.
- `shot(label, frame?, ...)`: a picture, cut to the box round the frame, its docked flyouts and the other frames
  given (a tooltip, a menu); no frame: the screen at half size. The client takes 0.9 s to write one: one a second.
- `tree(frame, depth?)`: the visible regions under a frame, one line each: kind, name, box in pixels, a font
  string's text (`TRUNCATED` when it does not fit), a texture's atlas or file.
- `probe(label, frame)`: every widget's `OnEnter` in turn, each tooltip audited, the first pictured with the frame;
  returns hovered, tooltips. `menu(label, frame, button, what)`: the button's `OnClick`, the `PolestarMenu` it
  opens pictured and audited, then shut.
- `audit(frame, tag?, slack?)`: text that can be seen (not scrolled or clipped away) and lies outside the window
  and its flyouts is a failed check; text that ends in an ellipsis is a note (some is meant to).
- A tooltip: run the widget's own handler, `w:GetScript("OnEnter")(w)`, then `shot(label, window, GameTooltip)`.
  A dropdown: the button's `OnClick`, then `PolestarMenu`. Never a protected frame's.
- `PolestarUILive.lib.name = fn` adds a helper for later commands.
- `box(frame)`: x, y, w, h in physical pixels from the top-left. `json(v)`.
- `...`: the words after the file name.

Client errors come from BugGrabber as they happen (message and the top of the stack), with blocked and forbidden
actions and Lua warnings; the report lists those logged during the command.

## Limits

- Code already loaded is not replaced: a changed module needs a reload (then `boot`, or `run` again). The bridge's
  own `Live.lua` is the exception (`upgrade`: the running copy hands over its counters and steps down).
- What an addon cannot do, a command cannot do: no protected call in combat, no NPC opened, no click that needs
  the player.
- The window must not be minimised (behind other windows is fine).

Tested without the game by `tests/live.test.js` (the addon under `tests/lua/live_harness.lua`), and in the client on
2026-12-14 (1920x1080, borderless): a command answers in about 2.5 s, the 36 self-opening pages in about 70 s
(then over a black screen; since 2026-12-20 a band: each 1,260 bytes past the first band adds about 1 s).
