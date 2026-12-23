# HUD fade

`Modules/Fader.lua`, as the guide window's opacity settings (its "Opacity when
not pointed at" and "Combat opacity"): the HUD steps back when it is not needed.

| Group | Pieces | Fades | Shown |
|---|---|---|---|
| Combat (`rest`) | our unit frames (not the party frames: a group keeps them at full), the action bars (main, the `MultiBar*` bars, stance, pet, possess) | at rest: out of a fight, no target, no cast | in a fight, with a target, while casting |
| Info (`fight`) | the minimap, the experience bars, the micro menu, the bag bar | in a fight | out of a fight |

Every piece is shown while the cursor is on it, while Edit Mode or our Move
frames are open, and while its module is off. Each fades only while its module
is on.

Settings (HUD tab, "Fading": "Fade the HUD", "Idle opacity", "Combat opacity", the guide window's words; the setup page's "Fade the HUD"):
`PolestarUIDB.hudFade` (false: off; on by default), `fadeRest` and `fadeFight`
(percent, 10-100; 40 by default).

Not health: `UnitHealth("player")` is secret even out of a fight in the open
world (checked in game, 2026-12-17), so "full health" cannot be compared; rest
is no fight, no target and no cast. Not the buffs, cooldown viewers or the
resource display: their alpha is Edit Mode's Opacity (CLIENT.md rule 17's HUD
fade exception says why the others are safe).

How: a stock piece's own alpha (`SetAlpha`, no protected call); our unit
frames multiply the fade (`ns.Fader.K(f)`) into the alpha they copy from the
stock frame. Moves ease (0.2 s in, 0.6 s out; snaps under Reduce motion) on an
OnUpdate that runs only while a piece is on its way. Hover: post-hooks on
OnEnter of the piece and its mouse-taking children two deep; leaving is
checked every 0.1 s only while the cursor is on a piece (the guide window does
the same; a piece's gaps take no mouse and give no leave).

API: `ns.Fader.Add(frame, key, group, apply?)` (a piece of ours; `apply(k)`
instead of `frame:SetAlpha(k)`), `ns.Fader.K(frame)`, `ns.Fader.On()`,
`ns.Fader.Alpha(group)`, `ns.Fader.Update(snap?)` (after a setting changes).

Tests: `tests/scenes/hud-fade.lua`. Scenes that review a HUD piece's look save
`hudFade = false`, so their goldens draw it at full.

## On hover only (the micro menu and bag bar)

`PolestarUIDB.hoverBars` (nil: on; "Micro menu and bag bar on hover only",
the HUD tab's Fading section and the setup page): the two pieces marked
`hover` in `STOCK` go to alpha 0 whatever the fade, and come back while the
cursor is on them (the same OnEnter hooks and leave watcher). Our secure doors
over the micro buttons (Core/Doors.lua `ns.Doors`) take those buttons' mouse, so
each is linked to the micro menu's piece (`F.Link(frame, key)`). Edit Mode and
Move frames show them. ElvUI keeps its micro bar off by default; Bartender4
and Dominos show both always (looked up 2026-12-18): hidden until pointed at is
the middle way, nothing taken away.
