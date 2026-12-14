# Move frames and places

`Movers.lua` (after `Core.lua` in the .toc). The design and the later phases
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
"polestarui"`). Edit Mode systems (action bars, the stock unit frames, the
minimap...) are not touched: they stay Edit Mode's (CLIENT.md rules 16, 17).

## Doors

- `/pui move` (`ns.MoveMode`), `/pui lock` (`ns.LockMoveMode`), both in
  `/pui help`; the settings' Layout tab has the button. In combat: "Not in
  combat." (Polestar's mode refuses too, and pauses a session a fight starts.)
- The game's Edit Mode and Move frames are not linked: opening or closing one
  never opens or closes the other. Nothing is registered with `EditModeManagerFrame`.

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
that layout (Reset in the box's menu reads it again). Before Edit Mode has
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
Menu scale) times the Menu scale; the feed's `{x, y}` off the bottom right as
is. The loot window followed the stock `LootFrame`'s Edit Mode place: with
`PolestarUIDB.lootSeed` that place is read once off it as ours first shows.
Other `pos` keys (Professions) are left alone.

## Scale

`ns.PlaceScale(key)` / `ns.SetPlaceScale(key, s)`, per layout: the loot window,
the loot feed and the Bags (`PolestarUIBags`; Layout tab, 50-200%); each unit
frame group (the Unit frames tab's "Unit frame places", greyed while placed
by Edit Mode).

## Samples while moving

`ns.OnMoveMode(fn)` (fn(on)) and `ns.Moving()`: pieces empty at rest show a
sample while the mode's boxes show, whichever door opened it (ours,
`/polestar unlock`, Polestar's settings). `Polestar.Movers` sends no signal,
so it follows the mode's root frame (`PolestarMovers`, built on the first
unlock): `HookScript` OnShow/OnHide on it, found by a post-hook on
`Movers.Unlock` hooked once `Polestar_Options` (loaded on demand, which puts
its own `Unlock` in place) has loaded (`ADDON_LOADED`, or at login if it
already is). A fight's pause hides the root, and the samples with it. After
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
`lootfeed-off`, `loot-moved`; the unit frames' `unitframes-move` (every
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
- A unit frame drag refused in combat; a scale set in combat lands after it.
