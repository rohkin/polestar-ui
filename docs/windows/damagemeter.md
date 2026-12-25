#### Damage meter (`PolestarUIDamageMeter1`..`3`, the game's `DamageMeter` switched off) — Risk: medium

Our own meter (`Modules/DamageMeter.lua`), built on the game's data
(`C_DamageMeter`) and drawn in the guide window's look. The player's pick
(2026-12-16): the restyled stock meter "looks like a mess, scraped
together", and the stock layout could not be lined up without moving its
frames (rule 17). "Aight make it happen": the meter is built, the data is the
game's, nothing extra is counted.

**The game's meter is off while ours is on.** The `damageMeterEnabled` CVar
(the game's own Options switch) goes to "0" out of combat
(`gameMeter`, through `ns.AfterCombat`, key `damagemeter-cvar`); the client
keeps counting the sessions with it off (Details does the same). We remember
whether it was on (`PolestarUIDB.damagemeter.gameMeter`) and put it back when
the module switches off. The player turning it on again (CVAR_UPDATE "1", not
from our own `SetCVar`) means "show me a meter": ours shows (visibility
Always if it was Hidden), one chat line says ours draws it and where its
settings are, and the game's goes off again. Edit Mode still lists the game's
meter as a system (its preview frame); placing ours goes through our Move
frames.

**Data and secrets** (probed in game 2026-12-16, CLIENT.md "The damage meter
is not restyled"). Out of combat everything is clean but `specIconID` (always
secret). In combat the source names, GUIDs, amounts, per-second values,
`sourceDisplayType` and the session's max, total and duration are secret;
`classFilename`, `isLocalPlayer`, `deathRecapID`, `classification`, the
source count, `GetSessionDurationSeconds` and `GetAvailableCombatSessions` stay
clean. So, in combat:
- rows show in the game's order (out of combat too: the game sorts them); names and amounts go through
  `SetFormattedText` and `AbbreviateLargeNumbers` (both take secrets); bars
  take secret `SetMinMaxValues`/`SetValue`;
- no percent (Numbers: Complete shows it out of combat; it needs division), no Ally/Enemy colouring (with class
  colour off, an enemy is drawn in `danger` only out of combat);
- the timer reads the clean session duration, `SecondsToClock` only on a
  clean number (it errors on a secret);
- the breakdown of a source waits for the fight's end ("The breakdown shows
  once the fight is over.": `GetCombatSessionSourceFrom*` errors on a secret
  GUID, and what it returns is secret in combat, a spell's `creatureName`,
  `unitName` and `isMob` too, so one opened before the fight waits as well).
  After it yours is found by `isLocalPlayer`, another's by its row's index:
  the order may have changed, so the title is painted from the row it shows.
The local player's row is pinned into the first or last visible slot when it
is scrolled out of view (`isLocalPlayer`, clean).

**Windows** (up to 3, as stock). `PolestarUIDB.damagemeter.windows[i] =
{type, sessionType, shown, locked, nonInteractive, minimized, w, h}`
(a fight picked in the session menu is not kept: it names a recent fight);
seeded once (`d.seeded`) from the game's: the Edit Mode fields on
`DamageMeter` (bar height, spacing, text scale, icons, class colour, number
format, visibility), its size, and `DamageMeterPerCharacterSettings
.windowDataList` (each window's type and session); the CVar at "0" seeds
visibility Hidden. Each window: a head row 32 high (`HEAD`), 9 in
(`HEAD_PAD`): the type (chevron and name; its menu), then at the right the
timer, the session letter (C current, O overall, a fight's number; its menu),
the settings gear and minimize; the guide's divider under it; the list
under that, a thumb when it scrolls, a resize grip (min 180x80). Head drag
moves it (not while locked or non-interactive); `ns.Place(NAME..i, …)` keeps
its place per Edit Mode layout (window 1 seeded from where the game's meter
stood), placed on its first show; its Move frames box is the window's own size, and a right-click on it sets width and height ([movers.md](../movers.md)). Visibility (Always, In combat, In a group,
Swap with the loot window, Hidden) and Opacity are per meter.

**Swap with the loot window** (the player's pick, 2026-12-17: ElvUI's
right-hand Loot / Trade chat with the meter over it in fights, as
AddOnSkins' embed does; `SWAP`, a value of ours, no game counterpart): the
meter shows from `PLAYER_REGEN_DISABLED` until `SWAP_DELAY` (4 s) after
`PLAYER_REGEN_ENABLED` (a new fight inside the delay keeps it; AddOnSkins'
`EmbedOoCDelay`). Meanwhile the first window sits on the loot window's box
(`ns.LootChat`, Chat.lua: anchored to our ground's sides and foot, lifted
to our floating header's top, so exactly its rect and no jump; with Chat
off, the stock ground's, up to the stock tab's top; minimised: the head
only), a frame level over its tab, not dragged or resized (`w.covering`),
and the loot window hides (`ns.ChatCover`: its own alpha 0 and its tab's
label). After it, the window goes back to its own place (`w.place`) and the
chat wakes from its idle hide, so the loot window shows at once. Without a loot window (none made, closed or docked) it is
In combat at its own place. The loot window is made in Chat (docs/windows/chat.md).
Scene: `damagemeter-swap`.

**The toggle** (`M.Toggle`, also `M.Show`; the player's ask, 2026-12-19: "a
way to toggle the damage meters"): the first window shown or hidden whatever
Visibility says (`forced`), until the next fight starts or ends; then
Visibility again. Hidden through a fight, it is not back for the swap's
delay after. With Swap it comes in over the loot window as in a fight. Ways
in: the key binding (`Bindings.xml`, Key Bindings > AddOns > Polestar: UI,
"Show or hide the damage meter"), `/pui meter` (`/pui damagemeter`), a gold
bolt glyph at the right end of the loot window's header (the stock tab's
right with Chat off; on the loot window, so gone while the meter covers it),
and a layers glyph on the meter's head while it covers the loot window
(left of the gear: back to the loot window). In a raid (`raiding`, `IsInRaid` on the
group events; the player's ask, 2026-12-19) Swap keeps the meter in out of fights
too, and a toggle holds through fights until toggled again or the raid is left.
Scene: `damagemeter-swap`.

**Empty:** a window with no rows says so in one muted line under its head
("No damage yet", "No healing yet", "No interrupts yet" ... in its type's
words; Avoidable Damage Taken keeps the game's "not active" line), set by the
same refresh that fills the rows (the list's length is clean in combat).
Scene: `damagemeter-menus` (after Reset Data).

Text over the bar: a row's rank, name, amount and your-row mark sit on a
frame one level over its bar (a child frame draws over its parent's
regions: slim bars' fill hid the names).

**Rows** (`PolestarUIDB.damagemeter.rows`, the damage meter tab's "Rows"):
"lines" (the default), drawn to the mock-up the player picked (2026-12-17: "I
want the bars to look like the bars in the example"): rows edge to edge across
the window (1 in from its sides, 1 under the head's rule, no spacing between
them), Bar height + 10 high (`LINE_EXTRA`; 34 at the default 24), everything
9 in from the row's ends (`LINE_PAD`). On one text line: the rank as a plain
muted number, 6 before the name (`RANK_GAP`); at the right the amount short
(`AbbreviateNumbers`, as the game writes "412K"; it takes a secret) and, 4
after it, the per second muted (and the share with Numbers: Complete, out of
combat), no brackets. Under it, 5 lower (`LINE_GAP`), the guide window's
progress line, 3 high, 7 over the row's foot (`LINE_FOOT`): track in the
progress wash at 12%, fill from 60% of the row colour to 25% of the way to
white. "bars": a slim bar per row (track 8%, fill gradient 35% to 70%) with the
texts on it in the game's formats ("412,000 (6,866)"), the rank "1.", 5 in
from the window, Bar spacing between rows. Text size from the settings; the
class icon (spec icon out of combat) on a hairlined well with "Spec icons"
(guide lines: a square from the line's foot to 6 under the row's top, before
the text). Colour: class colour, else the accent. Your own row
(`isLocalPlayer`, clean in combat) is marked as the mock-up marks it after the
guide window's step, with "Mark your row" (on by default): the accent at 6%
over the row, a 2 px accent rule down its whole left edge.

**Breakdown** (`PolestarUIDamageMeteriBreakdown`): click a row: a flyout
beside the window (on the side away from the screen edge), FLYOUT_W 300, the
source's name in its colour, its spells as rows (amount, per second, percent
of the source, always shown), a scroll thumb; shift-click pins it (Close
shows; a click elsewhere hides an unpinned one, GLOBAL_MOUSE_DOWN). A death row ("Deaths")
opens the game's death recap (`OpenDeathRecapUI`). Spell rows show the
spell's tooltip.

**Menus** (`W.ShowMenu`, Polestar's): the type menu (Damage, Healing,
Actions, each a flyout of the stock types), the session menu (each fight
with its duration, Current, Overall; a filter box over a long list), the
settings menu: Settings, Move frames, Lock/Unlock Window, Make
Noninteractive/Interactive, Reset Data (`ResetAllCombatSessions`), Delete
Window (not window 1), Create New Window (up to 3).

**Updates**: DAMAGE_METER_COMBAT_SESSION_UPDATED, _CURRENT_SESSION_UPDATED,
_RESET, PLAYER_REGEN_*, GROUP_ROSTER_UPDATE, PLAYER_LEVEL_CHANGED mark the
windows dirty and one `C_Timer.After(0)` redraws them (several events in a
frame: one redraw). The only timer is the head's clock: a 1 s ticker while in
combat with a Current or Overall window shown, the client sending no event
per second.

## Its own look

The windows' and the breakdown's grounds, edges and shadows are painted in
the meter's look (`H.METER`, HUD.lua); its own tab on our settings page
(`ns.ShowSettings("damagemeter")`) holds "Damage meter look": off (the
default), the Frames look; on (`PolestarUIDB.hudLook.damagemeter.override`),
its own border, shadow and ground (no band or rim rows: the meter has no
band), started from what it wore (`H.Seed`), changed live. Repainted on
`Theme.OnChanged`. Scene: `settings-looks`.

## Parity gaps

- In combat: no percent, no Ally/Enemy colouring, breakdown after the fight
  (secret values, above).
- Settings live on our tab, not in Edit Mode; Edit Mode still shows the
  game's meter as a system.

## Scenes

`damagemeter` (lines, out of combat), `damagemeter-classcolour`,
`damagemeter-combat` (secret values), `damagemeter-menus` (type, session,
settings, the empty line), `damagemeter-window2`, `damagemeter-off` (switch
off: the CVar back, the game's meter shown), `damagemeter-swap` (the swap,
its box, the toggle, handed back to an idle chat).
