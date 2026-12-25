# Move frames and places

`Movers.lua` (after `Core/` in the .toc). The design and the later phases
are in the moving plan (section 7); this is what phases 1 and 2 built.

## What moves

Pieces of ours that no Edit Mode system places: the Bags window, each bag's
window and the keyring (`ns.Float`), the loot window (`PolestarUILoot`), the
loot feed (`PolestarUILootFeed`) and the unit frames placed by Polestar
(phase 2: the player, target, target of target, focus, focus target and pet
frames, and one box each for the party and the bosses, their holders
`PolestarUIPartyFrames` and `PolestarUIBossFrames`; [unitframes.md](windows/unitframes.md)).
They are moved in Polestar's Move
frames (`Polestar.Movers`, nothing of Polestar edited): each registers a
spec through `ns.Place` (get/set/reset over our saved place, `settings =
"polestarui"`). The game's own pieces (action bars, buffs, the minimap, ...)
have boxes there too, but stay Edit Mode's: "The game's own pieces" below.

## Doors

- `/pui move` (`ns.MoveMode`), `/pui lock` (`ns.LockMoveMode`), both in
  `/pui help`; the settings' Layout tab has the button, and so has the game
  menu (Escape; `Modules/GameMenu.lua`, [gamemenu.md](windows/gamemenu.md)). In combat: "Not in
  combat." (Polestar's mode refuses too, and pauses a session a fight starts.)
- The game's Edit Mode and Move frames are not linked: opening or closing one
  never opens or closes the other. Nothing is registered with `EditModeManagerFrame`
(its list of systems is only read).

## Saved places

```
PolestarUIDB.places[layout][key] = { point, relPoint, x, y, scale = s }
```

UIParent's units (the frame's own offsets are these over its scale relative
to UIParent, so a scale change keeps the anchored corner); `scale` absent at
1; an entry with only a scale keeps the default place. `layout` is Edit
Mode's active layout name (`EditModeManagerFrame:GetActiveLayoutInfo()`,
read only); a character layout gets " (Name-Realm)". At login the
character's last one is used first (`PolestarUICharDB.placesLayout`, else the
account's `PolestarUIDB.placesLayout`, else any saved layout, else "Default"),
then Edit Mode's own as soon as it says it (at once if it already has, else on
`EDIT_MODE_LAYOUTS_UPDATED`, read the next frame): a layout seen for the first
time starts as a copy of the last one's places; every piece is placed again, then `ns.OnPlaces`
callers run (Bags restacks).

Only a player's drag is kept as a place (`o.dragged`: a `TOPLEFT` off
UIParent's `BOTTOMLEFT` set on the frame, not one we set ourselves), so the
loot window's cursor point and Bags' stack are never saved. Places are
applied at login, again once Edit Mode says its layout, and never read off a
stock frame, but for a seed (below). A protected frame (`IsProtected`: a
secure unit button, or a holder of them) waits for the fight's end
(`ns.AfterCombat`, "place:<key>"): a drag, a scale, a layout switch.

`o.seed` (the unit frames): a piece with no place in the active layout takes
the seed's (`point, relPoint, x, y, scale?`: where the stock frame's box
stands, at its Frame Size), saved; after that it is never read again for
that layout (Reset position in the box's panel reads it again). Before Edit Mode has
said its layout (login) the stock frames may not stand where it puts them
yet: such a seed is saved `early = true` and dropped, then read again, at
the first `EDIT_MODE_LAYOUTS_UPDATED` that names a layout. A drag drops the
flag. A layout seen before with no unit places (phase 1's) reads its own at
its first switch.

`o.scaled` may be a function: the piece's scale is applied only while it
answers true (the unit frames: only while placed by Polestar).

## Migration (once, `PolestarUIDB.placesVersion = 1`)

`PolestarUIDB.pos` (kept one more release) into the active layout: the bag
windows' `{x, y}` (their `TOPLEFT` off `BOTTOMLEFT`, in their own units, the
Menu scale) times the Menu scale (at Polestar's 0.92 base from 0.4.3; the setting itself before); the feed's `{x, y}` off the bottom right as
is. The loot window followed the stock `LootFrame`'s Edit Mode place: with
`PolestarUIDB.lootSeed` that place is read once off it as ours first shows.
Other `pos` keys (Professions) are left alone.

## Scale

`ns.PlaceScale(key)` / `ns.SetPlaceScale(key, s)`, per layout: the loot window,
the loot feed and the Bags (`PolestarUIBags`; Layout tab, 50-200%); each unit
frame group (the Unit frames tab's "Unit frame places", greyed while placed
by Edit Mode).

## The box's panel (size and scale)

A right-click on one of our boxes opens a panel of ours
(`PolestarUIMoverPanel`) in place of Polestar's box menu, as the game's Edit
Mode opens a system's settings: the piece's name, a row per thing it can
set, then "Reset size" (sizes and scale, not the look), "Reset position" (a second click
confirms), "Its settings" (`o.page`'s tab) and "Hide this box". Every other
press (a drag, Shift-right-click, the wheel) and the boxes of Polestar's own
pieces stay Polestar's. A piece kept somewhere else than our places describes
its panel with `ns.MoverPanel` (the game's own pieces, below).

| Piece | Rows |
| --- | --- |
| Unit frame groups | Width 60-400, Height 16-300 (the screen at most), Power bar 0-50% of the height (0: none), Scale, Portrait (player, target, focus, pet), Health text, Power text (each member's for party and bosses; `M.Rows`, `M.LIMITS`, the settings' too); the targets of target Width, Height, Scale |
| Damage meter windows | Width 180-800, Height 80-800 (the screen at most; only Width while minimized) |
| Loot window, loot feed | Scale |
| Bags, each bag's window | Scale, one for all of them (`scaleKey` `PolestarUIBags`) |

Scale is 50-200% in steps of 5.

A piece's own rows come from `o.rows` (sliders, `kind = "toggle"` or
`"dropdown"`): before the scale, the ones marked `look` after it. One that is
`look` or `inside` (the power bar) changes no size of the box, so its place is
left alone; a `default` that gives nil sets nil (the power bar: automatic). The other rows follow each step. A
dropdown's list opens over the panel; Escape closes the list first, then the
panel.

- **Top left kept.** Each step sets the size, then `Movers.MoveTo(key, left,
  top - height)`, which saves the place at the piece's own anchor point. The
  corner is remembered from the first step (`p.corner`), so a box the screen's
  edge pushed back returns as it shrinks; moved by anything else, it is read anew.
- **Light steps.** A slider's drag calls `resize.set` often: a unit frame group
  settles its own frames only, not `M.Apply`. The meter sits at its own place
  while sized, and `resize.done` (the panel closed) puts it back over the loot
  window if it covered that.
- **Revert and Discard.** The spec's `save`/`restore` hold place, size and
  scale (nil: the defaults), or what the piece's `o.keep` holds in place of the
  size (a unit frame group: size, power bar, portrait and texts); a shared scale is held by the first piece that
  registered it.
- **Boxes found without polling.** A post-hook on `Movers.Rect`, which runs each
  time a box is placed, wraps a new box's `OnMouseUp` once. A Polestar without
  `Box`, `Rect`, `MoveTo`... keeps its own menu.
- **It closes** with the mode, a fight's pause, its box, its close button or
  Escape (the panel takes that key before the mode's root; every other key goes
  on). It is placed once, beside the box, and stays there while the box changes.
  Its values follow `Movers.Revert`, `Movers.Refresh` and a layout switch.

## The game's own pieces (`Modules/EditModeMovers.lua`)

Every Edit Mode system that can appear has a box in Move frames. Nothing is
called on a system frame, and no key is written on one (CLIENT.md rule 17).
What changes is the system's entry in the player's active Edit Mode layout:

1. `C_EditMode.GetLayouts()`, the entry in the active layout changed
   (`ns.EditLayout.Active`, `Set`);
2. `C_EditMode.SaveLayouts` and `SetActiveLayout` on the same index
   (`ns.EditLayout.Save`): saving alone applies nothing;
3. the game fires `EDIT_MODE_LAYOUTS_UPDATED` and applies the layout itself,
   in its own secure code.

So a place set here and one set in Edit Mode are the same place. None of it is
kept in `PolestarUIDB`. No setting of ours: the boxes come with the mode.

**Which pieces.** Mover key `EditMode.<System>` or `EditMode.<System>.<Index>`
by the enums' names (`EditMode.Minimap`, `EditMode.ActionBar.MainBar`,
`EditMode.AuraFrame.BuffFrame`); the label is the game's name for it. `SYSTEMS`
has one row per system: our module's settings tab, a size to stand in, and
when it can appear. No box: a piece the layout hides, one this client leaves out of Edit
Mode (`settingsCheckButtons[...].shouldHide`), one another addon has parked
under a hidden frame, a bar switched off in the game's options, the stock unit
frame, loot window or damage meter while ours stands in for it, and
`GamepadMainActionBar`.

**The box** is what the player sees: Edit Mode's `Selection`, or the map itself
for the minimap. An empty or hidden piece that can appear gets its last or its
stand-in size where the game would put it; it is never shown for it. The
spec's `frame()` is nil, or Polestar would move the frame itself: the box
alone follows a drag, and the piece lands with the write.

**Writes.** One write applies the whole HUD again, so changes wait in `want`
(boxes and sliders show them at once) and go out together: at a slider's
release, else 0.3 s after the last change, and as the panel or the mode closes.
At most one more follows, when the game's measured result is off. In a fight
they wait for its end; a layout switch drops them. Refused with one chat line,
the box going back: on a preset layout (Modern, Classic: the game keeps no
changes to those, and we make no layout unasked) and while the game's Edit Mode
is open (our write would drop what is unsaved there).

**Anchors.** Moving a piece hangs it on UIParent at the exact spot: its own
point if it already hung there, else the nearest edge, corner or the centre. A
piece hung on another, in the bottom bar stack or in a managed column follows
those until it is moved itself; a moved cast bar has its "Lock to Player Frame"
switched off. Moving a bar out of the stack closes the stack up, as in Edit Mode.

**Sliders** are the system's own size settings (`SIZES`), with the names, ranges
and steps of the game's dialog (`EditModeSettingDisplayInfoManager`): a piece
with none has none. A size keeps the top left corner, or the anchor of a piece
that still hangs on something else. The tracker's height shows once it has been
moved (the game sizes it before that). The rest (rows, direction, visibility)
stays in the game's Edit Mode, as the panel says.

**Reset and Revert.** Resets go back to our preset's entry on the "Polestar: UI"
layout, else to the game's Modern; Reset position leaves the size. Reset all,
Revert and Discard are one write, and Revert puts the saved entry back exactly
(anchors, default flag, sizes).

## Samples while moving

`ns.OnMoveMode(fn)` (fn(on)) and `ns.Moving()`: pieces empty at rest show a
sample while the mode's boxes show, whichever door opened it (ours,
`/polestar unlock`, Polestar's settings). `Polestar.Movers` sends no signal,
so it follows the mode's root frame (`PolestarMovers`, built on the first
unlock): `HookScript` OnShow/OnHide on it, found by a post-hook on
`Movers.Unlock` hooked once `Polestar_Options` (loaded on demand, which puts
its own `Unlock` in place) has loaded (`ADDON_LOADED`, or at login if it
already is), and by post-hooks on `Unlock`, `Lock` and `Save` (with Polestar's layer hidden, the root's Show/Hide run no scripts). A fight's pause hides the root, and the samples with it (missed while the layer is hidden: no call to hook). After
the samples show, `Movers.Refresh()` fits the boxes to them. The loot window
(title and three rows, unless real loot is open; none with
`lootUnderMouse`), the loot feed (four still rows) and the unit frames
placed by Polestar (a frame with no unit stands in with the player, as in
Edit Mode; its unit attribute is protected, so a fight's pause gives the
units back after the fight) use it.

## Tests

`stub_movers.lua`; scenes `movers-places` (copy on first use, per-layout
moves and scales, a character's layout), `movers-reload` (saved places come
back from `PolestarUIDB` alone, the character's last layout first),
`movers-migrate` (0.3's `pos`), `movers-editmode` (Edit Mode opens and closes
it, a session of the player's own outlives it, the setting, combat, help),
`movers-samples` (the loot window's and the feed's samples: lock, real loot,
a fight's pause, `lootUnderMouse`), `settings-mover`, `bags-docked`,
`lootfeed-off`, `loot-moved`; with Polestar's real mode (`stub_movers_real.lua`)
`movers-panel` (the box's panel on the player frame, the meter and the bags:
each row, the kept corner, Reset size, Revert, Escape, Shift-right-click, a
fight) and `movers-editmode-pieces` (`stub_editmodepieces.lua`; the game's own
pieces: one save per moment, the right entries, Revert, resets, a preset layout,
Edit Mode open, a fight, the hidden raid's box); the unit frames' `unitframes-move` (every
group's box, stacking, per-layout places and scales, stock moves not
followed, a combat scale deferred), `unitframes-reload`,
`unitframes-migrate` (seeds, early seeds, a phase-1 layout),
`unitframes-placedby`, `unitframes-standins`. `stub_unitframes.lua` answers
`IsProtected` (a secure frame or a holder of one).

## In game

- Escape with both modes open (Polestar's mode and Edit Mode both take it).
- Polestar's top bar over Edit Mode's panel.
- Places across a layout switch and a `/reload`.
- Unit frames after an upgrade: where Edit Mode had them, the Frame Size
  kept; the early seed retaken once the layout loads (no jump a second later).
- The box's panel: Escape closes it and not the mode, the arrows still nudge; a
  slider's drag on each kind of piece; over the bar and in each look.
- A unit frame drag refused in combat; a scale set in combat lands after it.
- The game's own pieces: each box on its piece, a drag and a size landing where
  the box says, no taint error after many writes, a drag as a fight starts.

## Screen layouts (`Layouts.lua`)

Writes a whole layout to Edit Mode, only on the player's click (setup page,
Layout tab; `ns.AskLayout` asks first, `ns.ApplyLayout` writes, the modal
reloads). The only other writer is "The game's own pieces" above, entry by
entry, through the same `ns.EditLayout`. A preset (`ns.LAYOUTS`: Tank, Physical DPS, Caster DPS,
Healer, Minimal) is:

- Edit Mode entries over a copy of the Modern preset
  (`EditModePresetLayoutManager:GetCopyOfPresetLayouts()[1]`): each names its
  system, index and settings by enum name, looked up at apply time; a name
  the client lacks is skipped. Saved as the layout "Polestar: UI"
  (`C_EditMode.SaveLayouts`, `SetActiveLayout`; not protected, out of combat
  only): the existing one by that name, else a new account layout (after the
  last account one, before the character's, as the game's own: the active
  index would name another layout after the reload), else a new character
  layout (5 per type, `EditModeMaxLayoutsPerType`); both full: a
  chat line, nothing written.
- Our places for it (`places[ns.LayoutKey(name, type)]`: the unit frame
  pieces replaced whole, the damage meter and loot feed set, the rest kept),
  `unitSizes` for it replaced, `unitPlacement` cleared (ours placed by
  Polestar), `placesLayout` set to it so the reload does not copy another.
- UI scale 0.65 (`useUiScale`, `uiScale`): the offsets are UI units at that
  scale (UIParent 1182 high), centre and edge anchored so a wider screen only
  spreads the edges.

What every preset also sets: the main bar's art, end caps and page arrows off
(`HideBarArt`, `HideBarScrolling`, the end caps' `Hidden`); the personal
resource display down to the class resource (`HideHealth`, `HidePower`: the
player frame has both); the HUD tooltip on the right inset, 8 over the loot
window's header (64 + 260 + 32 + 8 = 364 up; written as a number: the loot
window is any chat window, or none, and Edit Mode anchors only to a frame that
exists); the micro menu at 75% under the chat and the bag bar at 75% under the
loot window, both on the bars' foot (20 up, as the main bar); the pet bar
centred 8 over bar 3 (169 up), the stance bar 10 left of it (anchored to
`PetActionBar`: some classes show both), the possess bar centred in their
place; side bars 4 and 5 as 6x2 blocks either side of bars 2 and 3 (437 off
the middle, 68 up), and under each a one-row strip of 12 half-size icons
(bars 6 and 7, `ExtraBar1`/`ExtraBar2`: Icon Size 50%, stored as its slider
step 0, padding 2, always shown, empty buttons too) 4 under its block,
anchored to it (bar 6 `TOPRIGHT` to `MultiBarRight`'s `BOTTOMRIGHT`, bar 7
`TOPLEFT` to `MultiBarLeft`'s `BOTTOMLEFT`: the player's own setup, read in
game), their feet ~42 up, over the bottom row's; Minimal hides all four; bar
8 (`ExtraBar3`) has no place and is hidden in every preset. The game's own
switches for bars 2 to 8 (Action Bars options; off: the bar shows in no
layout, on: it shows wherever the layout left it) are decided by every preset,
so it looks the same on every character: `ns.ApplyLayout` sets all seven
(`SetActionBarToggles`, one call, only when one changes; not
`Settings.SetValue("PROXY_SHOW_ACTIONBAR_N")`, whose callbacks would show and
hide the protected bars as our code; the reload shows them). A bar is on where
the preset names it and its last `VisibleSetting` is not `Hidden`, else off
(`ns.LayoutBarToggles(p)`): Tank, Physical, Caster and Healer bars 2 to 7 on
and 8 off; Minimal bars 2 and 3 on (shown in fights) and 4 to 8 off; the tracked buff bars (`CooldownViewer` `BuffBar`, growing up from
their foot) 10 left of the boss column, feet level, over every preset's focus
row; the buffs' top on the minimap's top
(anchored to `Minimap`), the debuffs under them; the swing timers placed in
every preset, in fights only for Tank and Physical DPS (melee and hunters:
the Ranged timer is the auto shot's), `Hidden` for Caster DPS and Healer, and
for Minimal picked as it is written (a setting value may be a function,
resolved in `ns.LayoutSystems`): hidden for a Mage, Warlock or Priest, in
fights for the rest; the damage meter set to swap with the loot window (with
none, at its place: the right inset, 64 up, over the bag bar), and the loot window
(if there is one) the chat's mirror (`Chat.lua` `M.PlaceLootWindow`); and
Polestar's guide window (top left, its top on the minimap's), arrow (top centre),
dungeon tracker (the guide window's corner) and instance tracker (under the
minimap) through `Polestar.Set("ui.pos")` / `("nav.arrowPos")` /
`("trackers.dungeon.pos")` / `("maps.trackerPos")` (its settings, live; not
Polestar's documented API: feature-detected).

One inset from each side edge, `EDGE` (32): on the left the chat (its floor:
Edit Mode keeps the chat's box, its tab column included, on screen, so it
shows ~32 in), the micro menu (29: its first plate stands 3 in at 75%), the
party and raid frames and the guide window; on the right the loot window (the
chat's mirror), the bag bar, the loot feed and the minimap (its cluster moved
4 in from the corner: Modern's map stands 28 in; the buffs follow it).

The unit frames are worked out from the player's and the target's centres and
the preset's sizes (`units()`; the frames' own sizes where it names none): a
place is a centre off UIParent's, so nothing of ours anchors to another frame
and the anchoring is done there. The target of target 10 right of the target,
tops level; the focus over the target, left edges level, with room for its
first aura line (the row hangs 3 under it and wraps downward, 26 high) and 10
more between; the focus target beside the focus as the target of target
beside the target; the pet 10 under the player, left edges level (Tank: 10
left of it, tops level: the resource and cooldowns are under it). The party
holder's left on `EDGE` (members 44 apart, 62 while their pets can show:
the "showPartyPets" option or the dev show-all mode, `UnitFrames.lua`
`partyGap`, restacked on `CVAR_UPDATE` and as show-all starts or stops, out of
combat); the boss column (5 x 30 + 4 x 10 high, 200 wide) 10 left of the loot
feed (300 wide on the right inset), level with it, its foot over every preset's
focus target. Sizes: Tank player and
target 250x36, target of target 140x22; Minimal player and target 170x26,
focus 130x20, targets of target and pet 100x16; the others the frames' own.

Game settings (`ns.GAME_CVARS`, `ns.ApplyGameSettings`; the setup page's
step, as ElvUI's installer's CVars page): ElvUI's CVars that suit us, each
only where the client has it (`GetCVar` not nil), live.

Caster DPS is Physical DPS without swing timers and with the cast bar at
Edit Mode's largest Bar Size (`EditModeCastBarSetting.BarSize`, 150%: stored
as its slider step, (150 - 100) / 10 = 5). The game scales the bar (ours is
its child, `Modules/CastBars.lua`, so it follows) and keeps the anchor's
offsets in UIParent's units: centred at -263, its top 9 under the Utility
cooldowns' foot (-246), where Physical's sits at -368 over the pet bar.

The middle column is stacked 8 or more apart from the heights measured in game
(UI units at 0.65): resource display 15, Essential 50, Utility 30, buff icons
40, swing timers 15 (18 apart), the cast bar 5.5 over its centre to 14.5 under
(times its Bar Size), the pet bar's top 392 under the middle (the cast bar's
foot 8 over it). Physical and Caster: buff icons -95, resource -140, Essential
-183, Utility -231. Tank: resource -170, Utility -202, Essential -250, swing
timers from -291, cast bar -368, its buff icons under the pet (top right at
-135, -143: the column under the player holds no more). Healer: buff icons -48,
resource -84 (over the party row and the raid block, both topped at -100), cast
bar -306, Utility and Essential side by side under it (tops at -329, Utility's
right edge 4 left of the middle, Essential's left 4 right of it: stacked,
Essential reached into the pet bar's place). The raid block is the game's
columns of 5 (Raid Group Display Type 0) at its least frame size, 72 x 36
(Edit Mode stores each as the step over its least: 0), anchored by its top at
the middle so the container, which shrinks to its groups, stays centred: 40
players 576 wide, between the player's and the target's frames, foot about
-292. "Use Horizontal Groups" is read for the party alone (the raid reads its
display type), so the raid entry does not set it. Its hidden swing timers at
x 420, under the target frame.
Minimal: buff icons -60 (over the focus row: between the slim frames it stood
3 from the focus), resource -131, Essential -206 and Utility -254 (8 under the
frames' feet: wider than the gap between them), swing timers from -285, cast
bar -342. `layouts-roles` checks every pair of these, the unit frames, the boss
column, the loot feed, the side blocks and Healer's raid block (8 x 72 by
12 + 5 x 36) for 8 apart (each side block with its
strip as one piece: the strip's 4 under it is the player's choice).

`ns.SuggestedLayout()`: the preset for the player's class and specialization,
marked on the setup's layout step ("Suggested for you" and the primary Use button) and the Layout
tab's start when none was applied. `C_SpecializationInfo.GetSpecializationInfo`'s
role (TANK, HEALER), then for a DAMAGER its primary stat (Intellect: Caster
DPS), else its spec ID (Balance, Elemental) or class; with no specialization
(none picked, `IsSpecSelectionEnabled` false, no API, no role) the class
alone: Priest Healer, Mage and Warlock Caster DPS, the rest Physical DPS.

`PolestarUIDB.layoutPreset` is the one last applied: the Layout tab's
dropdown starts on it, and "Use layout" on it puts it back as it started.
An older "dps" reads as Physical DPS (`ns.LayoutPreset`).
