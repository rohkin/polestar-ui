---
name: check-in-game
description: See a change working in the running WoW Forever client through the live bridge (npm run live) before calling it done. Use at the end of any visual, HUD, window or settings change, when the user says "check it in game", "look in game", "validate", "does it work in game", or before asking the user for a screenshot. Goldens prove logic, not looks.
---

# Check in game

The user's rule (2026-12-14): the SVG goldens "look nothing like it looks ingame". Check visual work in the real
client yourself; never make the user the test driver (reload, screenshot, describe). A reload by the user is fine;
nothing may be sent to the game as input by a program. Full reference: `docs/live.md`. A HUD layout's screenshot also gets the `hud-layout` skill's review (a fresh agent).

## Steps

1. **Is the game there?** `npm run live eval "out(UnitName('player'), InCombatLockdown())"`. No answer: say the
   game must be running (not minimised) and stop; or queue with `boot <file> later` and `collect` after the login.
2. **Changed Lua needs a reload.** Code already loaded is not replaced. Write the check as a file in the scratchpad
   and run `npm run live boot <file.lua> note="<what it checks>"` in the background (it waits up to 900 s; the game
   shows a "Reload for Claude" button whose click reloads). Tell the user one reload is waiting, then wait for the
   background task. No code change (only looking): `npm run live run <file.lua>` or `eval` answers at once.
3. **Write the check** (globals: `ns`, `out`, `check`, `shot`, `tree`, `audit`, `probe`, `menu`, `wait`, `keep`,
   `box`, `json`):
   - `check(ok, msg)` for every claim the change makes; `out(...)` for the numbers you will report.
   - `shot(label, frame, ...)` cut to the frame(s); one picture a second (`wait(1.2)` between shots); `shot(label)`
     alone is the whole screen at half size (~690 tokens).
   - Small HUD pieces: shoot several together (`shot("pt", PlayerFrame, TargetFrame)`) rather than rescaling them
     (a frame rescaled for a shot came back 0x0).
   - Drive a state the player is not in through our own handlers, never protected calls: e.g. a module's event
     frame from `GetFramesRegisteredForEvent(event)` and `f:GetScript("OnEvent")(f, "PLAYER_REGEN_DISABLED")`.
     Change a saved setting only to look, and put it back in the same command.
4. **Read the report**: failed checks, client errors (BugGrabber) and blocked actions fail the run (exit 1). Open
   the pictures (`screenshots/game/live/latest/*.png`) and look at them; say what you saw.
5. **A failed check is a question, not a verdict**: find out whether the code or the check is wrong (see the traps)
   before fixing either.
6. **Report** what was seen in the game, with the picture, and what could not be checked there (and why).

## Traps (learnt the hard way)
- A `boot` waits 900 s at most: queue it only when the user is about to reload, and say so; after it expires the
  button is gone and their reload runs nothing. Never run another `live` command while a boot waits (one channel:
  it ends the wait). `ReloadUI()` from a live command is blocked (ADDON_ACTION_BLOCKED): to apply something and see
  it after a reload, `live run` the change first, then `boot` the check, and the user clicks the button once.

- `tree(frame)` errors on a frame holding secret values (a unit frame's health text): use `out` and `box` instead.
- `npm run look` films the screen, not the game: it only shows the game while the game has focus. Use `shot`.
- 40 commands per UI load; the report says how many are left.
- Our own state the user set changes what you see: an idle chat (`chatHides` "idle") sits at alpha 0 by design, the
  HUD fade (`ns.Fader`) dims frames at rest. Read the setting before calling a 0 alpha a bug.
- What only a group, an NPC or a fight shows (range fade, NPC windows, real combat secrets) cannot be forced: say
  so and leave it for the user, or for the tests.
- Before turning off something of the user's (a window, a setting), look at what they have: e.g. they already had
  a "Loot / Rep" chat window the feature had to reuse.
- Another Claude thread may be working in the same checkout: never `git stash` or reset; touch only your files.
