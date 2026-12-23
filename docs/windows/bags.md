#### Bags (`ContainerFrameCombinedBags`, `ContainerFrame1`..`N`) — Risk: high
**Stage 1 built** (`Modules/Bags.lua`), plus the separate look (a window per
bag); the rest of stages 2-4 below is still the plan.
Made with the `stock-to-polestar` skill.

## As built (stage 1)
- **Window, the guide panel (the player's pick, 2026-12-17: "A", after the
  damage meter's and the chat's pass; the window's border kept):**
  `PolestarUIBags`, no `W.Shell` but a plain frame of ours as the separate
  bags' (`plainWindow`: `Theme.Skin(f, "window")`, its ground and edge, the
  skin's border; the ground opaque whatever `ui.bgOpacity`, `psBgAlpha = 1`
  as `W.Shell` makes every window: below it text behind read through, UI
  review 2026-12-17; the Menu scale), 11 columns of 36 wells plus `MAIN_PAD`
  (12) each side: 460. `ns.Float` (never docked; first at the stock bags'
  place, bottom right clear of the right bars; dragged by its head while
  unlocked, kept per Edit Mode layout in `PolestarUIDB.places`, `ns.Place`;
  [movers.md](../movers.md)). Height fits every slot, never a scrollbar: on
  a screen too short it takes more columns, then smaller wells (see Fit).
  No starlit band, haze or rim.
- **Head (`MAIN_HEAD` 32, the guide's divider along its foot):** "Bags"
  (`heading`) and the player's name muted (`f.Subtitle`, `ns.PlayerText`);
  at the right gold glyphs (`W.SetIconState`): search (`f.psFind`), Clean
  up (`layers`, `f.psSort`), the "..." menu (`menuButton`: the window's
  items, Settings..., Use game window; `ns.WindowMenu` needs a shell), then
  close. The search (`W.SearchBox`, "Search the bags",
  `C_Container.SetItemSearch`; closing ours clears it only if ours set it)
  shows over the title while its glyph is on or it holds text; empty and
  left, the title comes back; every open starts with the title.
- **Row under the head (`ROW_H` 40, a divider under it):** two toggles at
  the left (`W.IconButton`, 24, glyphs `icon-collect` "Bag slots" and `key`
  "Keyring"; gold while on, `textMuted` while off (`paintToggle`: the
  `icon` colour `W.SetIconState` gives off is gold in some schemes, so on and
  off looked alike); `PolestarUIDB.bags.slots` / `.keys`, both off
  at first, as other bag addons keep them): the equipped bags (backpack,
  bags 1-4, reagent bag; 28px wells, icon and `SetInventoryItem` tooltip
  only) show right of them only while "Bag slots" is on; "Keyring" puts the
  keyring in the grid (greyed while the game has no keyring for you). Then
  the space line to the row's right end: the guide window's progress line
  (`W.ProgressLine`, 3 high, accent fill), "n of m used" (the count in
  `text`, the rest muted) over its left end and "n free" over its right
  (`f.psUsed`, `f.psFreeLine`, `f.psLine`; its fill from clean layout
  numbers): free and total over the backpack and bags 1-4, counted from
  empty slots, so no secret free count is read; the reagent bag and the
  keyring are not in it. In categories "n free" is left out: the Empty
  group says what is free (bags and reagent bag), so it shows once.
- **Grid:** `MAIN_GAP` (12) under the row's divider.
- **Footer row (`FOOT_H` 32, the divider on its top):** "Clean up ›" at
  its left, a gold `W.Link` as the guide window's links (`f.psClean`), the
  money (`ns.Money`) at its right. `f.psLaidOut` counts the window's
  layouts (bags-sort).
- **Grid (combined, `combinedBags` 1):** one grid: backpack and bags 1-4,
  then the reagent bag on a new row, then the keyring (while
  `C_ActionBar.ShouldShowKeyring()`, `showKeyring` and its toggle) on a new row
  (deviation: stock gives the reagent bag and keyring frames of their own in
  this look too).
- **Separate (`combinedBags` 0), a window per bag as stock's
  `ContainerFrameN`, as small** (user feedback: the shell's band, tab row and
  footer per bag were far too big): not a `W.Shell` but a plain frame of
  ours, `Theme.Skin(f, "window")`, on the Menu scale (`ui.menuScale` x
  `W.SETTINGS_SCALE_BASE`, followed on `SETTING_CHANGED`): a 24 head (the
  guide window's plain head since 2026-12-17: no band or rim, the guide's
  divider along its foot, `f.psRule`, `Theme.Wash("divider")`, BORDER 6,
  repainted on `Theme.OnChanged`; the "..." menu and Clean up glyphs gold; the
  grid 10 under it, 12 in from the sides (`BAG_PAD`, the player asked for
  room, 2026-12-17; 184 wide); the
  bag's name, `C_Container.GetBagName`, in `label`, on a button doing the
  stock portrait's job (below); a 20 close; while unlocked dragged by the
  head or the name with `StartMoving`, dropped as `TOPLEFT` off UIParent's
  `BOTTOMLEFT` so `ns.Float` keeps it), then the grid at 4 columns (stock's),
  8 padding. Wells are the combined window's (36, 4 apart). Size: 172 wide
  (stock 178), a 12-slot bag 152 high (stock about 170). The backpack's
  window (`PolestarUIBagsBackpack`) adds a 22 row with the search
  (`W.SearchBox`) and Clean up (a "layers" icon button), the money under the
  grid, and the "..." menu (Combine bags, Use game window); no strip (the
  game's bag bar is on screen) and no free count, as stock. Bags 1-4 and the
  reagent bag are `PolestarUIBagsBag<n>`, the keyring
  `PolestarUIBagsKeyring`. Each is `ns.Float`ed (its own place per layout
  and Move frames label: "Backpack", "Bag 1".."Bag 4", "Reagent bag",
  "Keyring"); the shown ones stack as `UpdateContainerFrameAnchors`: in open
  order, up from the bottom right (`-(right bars + 10)`, 85), apart by
  `stackGap`: about 10 pixels on screen clear of an ornate skin's corners
  (which reach 3 past the edge), never under 14 (stock 8; the player asked
  for room, 2026-12-17; at 8 the corners met), `f.psGap`; a new column the
  same gap (at least 11) to the left when the next window would pass the
  screen's top, as stock; a closed one leaves no gap. A bag's holder frame is moved to
  the grid of the window showing it (one set of wells per bag, whatever the
  look). Each slot is the stock
  `ContainerFrameItemButtonTemplate`, named `PolestarUIBagsItem<n>`, on a
  holder frame per bag (`holder:SetID(bag)`), `SetID(slot)`,
  `RegisterForClicks("AnyUp")` (live check 5: the template's own does not
  take; docs/CLIENT.md rule 18), `ClearAllPoints` before placing (the
  template's BOTTOMRIGHT anchor). Template art emptied (normal, pushed,
  highlight, `IconBorder` alpha 0, `BattlepayItemTexture` hidden); our well
  skin and icon (`ns.ItemWell` with the template), `W.Hover`, `ns.PaintItem`
  (quality, count, locked desaturated), search miss at alpha 0.25, the
  template's own `UpdateQuestItem`, `CooldownFrame_Set` on its `Cooldown`
  with clean values only (dimmed while `enable` is 0). New items: a 2px
  accent edge on a child frame, pulsing, from `C_NewItems` (kept past a
  stock close, which clears the flags); hover clears it (hooked `OnEnter`), closing ours
  clears every flag (`RemoveNewItem`, as `UpdateNewItemList`).
- **Docking (`ns.BagsDocked`, `PolestarUIDB.bagsFree`; default docked),
  as the windows' dock but its own:** docked, every shown bag window (and
  the combined one, at the stock combined frame's place, the stack's first)
  is placed by the stack, none drags (the head's drag and the shell's
  `IsMovable` refuse), Move frames shows no box (`ns.Float(f, label,
  enabled)`, the mover spec's `enabled`), and a saved place is ignored but
  kept. Unlocked: each drags (head; the shell's header for the combined
  one) and Move frames places it; one with a place in the active layout
  goes there on every restack (also after locking and unlocking, and on a
  layout switch through `ns.OnPlaces`); one never placed still stacks. Locking again snaps them all
  back (`M.Restack`). Switched by "Unlock bags" / "Lock bags" in the
  "..." menu (combined window and separate backpack), `/pui bagdock on|off`,
  and "Dock bags" under Docking on our settings page.
- **Bag settings (the stock portrait's menu, `ContainerFrame_OnLoad`):** a
  separate window's name is a button: hover shows the stock portrait's
  tooltip (the bag's name in its quality colour, its key, "Assigned to: ...",
  "Click for Bag Settings"), a click opens the menu: "Assign to Bag:"
  Equipment, Consumables, Profession Goods, Junk, Quest Items, Reagents
  (bags 1-4 only, not a profession bag: `ContainerFrame_CanContainerUseFilterMenu`),
  "Ignore this bag": Cleanup, Sell Junk (the backpack's through
  `C_Container.Get/SetBackpackAutosortDisabled` / `...SellJunkDisabled`,
  a bag's through `DisableAutoSort` / `ExcludeJunkSell`), then "Convert to
  combined bag" (backpack and bags 1-4). No menu on the keyring. Each row
  writes `C_Container.SetBagSlotFlag` directly, never the stock
  `ContainerFrameSettingsManager` (our write would taint it). Combined, a
  right-click on a strip bag opens that bag's menu (stock's combined
  portrait lists every bag as a submenu); the strip's tooltip lists its
  filters too. The strip's wells are the stock bag slots' (2026-12-22): a
  bag dragged off its well is picked up (`PickupBagFromSlot(inv)` through
  `ns.Pickup`; never the backpack), and a drop, or a left-click with an item
  on the cursor, puts it in (`PutItemInBag(inv)`, the backpack's
  `PutItemInBackpack()`: a bag equips or swaps, an item goes in the bag). A
  plain left-click does nothing: stock toggles that bag's own window, but
  here the bag's items already show in this window and our toggle hook
  would close it. A locked bag (picked up, mid-swap) is drawn desaturated
  (`IsInventoryItemLocked`), redrawn on `ITEM_LOCK_CHANGED` with no slot
  (an equipped bag's) while the strip shows. The tooltip ends with a hint:
  drag to move or take off, drop a bag to equip or an item to put in (the
  backpack: drop an item), right-click for bag settings. The wells are
  plain buttons of ours (`ns.ItemWell`), not secure: CLIENT.md's secure
  button rules do not apply, and the calls are not protected. Not built: the stock portrait's filter icon.
- **Clean up:** `UI_BAG_SORTING_01`, `C_Container.SortBags`.
- **"..." menu:** "Combine bags" / "Separate bags" (`combinedBags`), on the
  combined window and the separate backpack's, then "Use game window" (live: ours closes, the game's keys
  and bag bar show the stock bags at once). Switching is live, as
  `OnCombinedBagSettingChanged`: every bag closes, the CVar changes, and the
  bags that were open open again in the new look. `CVAR_UPDATE` for
  `combinedBags` (the game's own setting) does the same.
- **Doors:** `ns.Doors` keys `OPENALLBAGS` (stock `ToggleAllBags`: the open
  bags close; unless all were open, the backpack and bags 1-5 open, not the
  keyring), `TOGGLEBACKPACK` and `TOGGLEBAG1`..`4` (bags 4..1, as
  `Bindings_Camelot.xml`), `TOGGLEREAGENTBAG1` (bag 5): stock `ToggleBag`,
  that bag's window only; an open backpack closes every bag. Combined, each
  toggles the one window. Checked against `ContainerFrame_AllowedToOpenBags`.
  Post-hooks (only while on): toggles `ToggleAllBags`, `ToggleBackpack`,
  `ToggleBag`; opens `OpenBag`, `OpenBackpack`, `OpenAllBags(frame)`,
  `OpenAllBagsMatchingContext(frame)`; close `CloseAllBags(frame)`; each
  records its bag id. Settled at the frame's end, outermost first:
  `ToggleAllBags`, `ToggleBackpack`, `ToggleBag(id)`s, `OpenAllBags`, the
  `OpenBag(id)`s (a context open naming none: the backpack), a close. The
  stock frames (`ContainerFrameCombinedBags`,
  `ContainerFrame1`..`NUM_CONTAINER_FRAMES`) are parked under a hidden frame
  of ours while on (docs/CLIENT.md rule 19): the game's calls open and close
  them there, unseen, no stock `OnShow`/`OnHide` running; each hook parks any
  that closed since (one shown at switch-on), and the intent is settled at the
  frame's end from ours' state at its first hook. `CloseBag`/`CloseBackpack` are not hooked (deviation):
  `CloseAllBags` calls them past the stock opener check, which can differ
  from ours. Ours plays the open and close sounds (the parked frames play
  none: that is their `OnShow`/`OnHide`).
- **Opener:** `ns.OpenBags(f)` / `ns.CloseBags(f)` (Core): `ns.Interaction`'s
  `o.bags` (Merchant, Bank, Mail, Auction) opens every bag (unless one is
  open) with `f` as opener, and closes them all only if `f` opened them; a hook's `OpenAllBags(frame)` and
  `OpenAllBagsMatchingContext(frame)` record the opener only when ours was
  closed.
- **Enchants:** Forever opens the bags for an enchant through
  `GameEvent.HandleEnchantSpellSelected` ->
  `OpenAllBagsMatchingContext(dispatcher)` (the `CURRENT_SPELL_CAST_CHANGED`
  route is the gamepad combined frame's only): `bags-targeting` follows that.
- **Off:** live both ways (`M.Apply`; refused in combat by `ns.Switch`, as
  every window). Off: ours closes, each frame still parked is hidden there,
  then given back to its own parent closed (one another addon re-parked
  since stays theirs); the hooks
  and keys do nothing. Beside Baganator or Bagnon
  ours is blocked (`blockedBy`): off whatever was saved, `/pui bags on`,
  the stock window's switch button and the settings toggle refused or greyed
  (`Addons/Baganator.lua`, `Addons/Bagnon.lua`; `baganator`, `bags-bagnon`). On: the hidden stock frames are parked; one shown stays until the
  game closes it (the bag bar's next click closes it and opens ours; the
  "Polestar" button over it clicks its close button). Other code calling
  `IsBagOpen`/`IsAnyBagOpen` gets the parked frames' state, which can differ
  from ours (ours also opens and closes on its own: keys, close, NPC
  windows). The bank's stock bag frames are parked too (as before, they
  never showed while Bags is on). The bag bar's open-bag highlight no longer
  lights (it was the stock `OnShow`'s); with the Bag bar module on, every
  bag bar slot wears the accent while ours shows instead
  ([bagbar.md](bagbar.md)).
- **Categories (Baganator-style, phase 1; `Modules/BagCategories.lua`):**
  the combined window has two views, `PolestarUIDB.bags.view`: `"grid"`
  (by bag, as above; the default) and `"categories"`, switched by "Sort into
  categories" (a checked row) in its "..." menu (combined look only; the
  separate look stays a window per bag). `ns.BagsDB()` fills the defaults
  (`view = "grid"`, `columns = 11`, `ilvl = true`, `sellJunk = false`);
  `ns.BagsRefresh()` lays the shown windows out again after a setting
  changes. Groups, in the window's order (`Cat.GROUPS`): Recent, Quest
  items, Consumables, Weapons, Armor, Reagents, Trade goods, Keys, Other,
  Junk, Empty. `Cat.Of(bag, slot, info, recent)` picks the first test of
  `Cat.PRIORITY` (recent, quest, junk, key, consumable, weapon, armor,
  reagent, trade goods; else Other) from `C_Item.GetItemInfoInstant`'s class
  (no item loading), the slot's quest info and
  `C_Container.GetContainerItemEquipmentSetInfo`: a grey quest or
  equipment-set item is never Junk; Recent is our `C_NewItems` set. Before
  the built-in tests (phase 2): a listed item (a pin: by item ID, then by
  name; "The Bag groups window" below), then the custom groups' searches
  in the window's order. Each group: a plain `W.SectionHeader` (name and
  count, 30 high), its slots in bag order under it. Groups pack side by
  side (phase 2), in `Cat.Order()`: each as wide as its wells, or its
  heading's text if wider, 12 apart; one that does not fit the row starts
  the next row, 8 under the tallest group of the row; one wider than the
  grid takes its own rows. The wells are the same stock template wells
  (rule 18), only placed elsewhere; a well not placed is hidden after the
  pass (one shown again in the same pass never runs its `OnHide`).
- **Free entries (phase 2; words since 2026-12-17):** the Empty group shows
  one entry per kind of bag (bags 0-4, the reagent bag; the keyring has
  none), each the first empty slot of its kind (a real template well: an
  item dropped or clicked on it goes in that slot) drawn as words on one
  line, 12 apart: the count in `text`, then the words muted, "28 free in
  bags · 4 in the reagent bag" (an entry after another has a dot in the gap
  and leaves "free" out: `psFreeAfter`, `psFreeDot`; alone, "free in the
  reagent bag") (`psFreeN`, `psFreeWord`, on a frame of ours on the holder). The well
  stays under the words, alpha 0 (`psFreeShown`; `paintSearch` keeps it
  so) and sized to them (20 high, on the wells' middle); the other empty
  slots are hidden. Tooltip: "n free", which bag; the word lights on hover.
  Repainted in place (`BAG_UPDATE_DELAYED`), only the counts change; in
  combat an item landing on the entry shows there as a well again (the
  words hidden) and no other slot takes its place until the next grouping.
  Slots emptied while the window shows stay gaps in their group (as phase 1).
- **Headings (2026-12-17):** in the accent, as the guide window's section
  heads (a group's own colour if set, muted while folded; Empty in `text`),
  with no count. Every foldable heading carries a caret left of its text
  (`Cat.Caret`, BagCategories.lua: Polestar's `chevron-right` folded,
  `chevron-down` open, 10 px, the text 14 px over, in the heading's own tone),
  so a folded group reads as folded; the keyring's heading has none.
- **The keyring in categories:** shown only with its toggle, no category's:
  its keys under a plain "Keyring" heading of their own, last (`keyHead`,
  no menu; with no keys on it, one muted line "No keys on your keyring" in
  its place, not a bare heading), its empty slots
  hidden and counted nowhere. The bag bar's
  keyring button (combined) is that toggle: it shows the keys and opens the
  window, or hides them if they show; switching to combined with the
  keyring's window open turns the toggle on.
- **Groups the player shapes (phase 2, `PolestarUIDB.bags`: `custom`
  {key = {name, search}}, `pins` {itemID = key}, `pinNames` {lowercased
  item name = key}, `names` {key = name},
  `collapsed` {key = true}, `order` {keys}; `ns.BagsDB()` makes the
  tables):** a heading takes the mouse: a click folds the group to its
  heading (text muted; the count stays) and back; an item on the cursor
  (picked up from a well) dropped or clicked on a heading is listed in that
  group (its items list, by item ID; not Recent or Empty) and put back
  (`ClearCursor`); a right-click opens its menu: Fold/Show, Move earlier,
  Move later, Edit group... (the Bag groups window on it), Colour, Unpin n
  items (both pin tables), Delete group (any group but Other and Empty:
  `Cat.CanDelete`; asked first, `ns.AskDeleteGroup`), New group.... The
  window's "..." menu has "Manage
  groups..." and "New group..." (categories view only); "New group..."
  opens the Bag groups window on a new group of one's own ("New group",
  then "New group 2"...: `Cat.Add`, first in the order) with its name field
  taking the keys. The old name and search dialog (`PolestarUIBagsGroupEditor`)
  is gone. Any change to groups or pins regroups every bag, recent
  items too (`regroup(true)`), through `ns.AfterCombat(.., "bagsRegroup")`:
  in combat it waits for the fight's end. Also (phase 3; `colors` {key =
  token}, `hidden` {key = true}): the heading menu's "Colour" (a second menu
  of Default and the `Cat.COLORS` Theme tokens: accent, success, warning,
  danger, manual, skipped; the heading text follows the scheme through
  `W.Color`, muted while folded). **Deleting a group** (2026-12-22; the
  heading menu's or the Bag groups window's Delete group, asked first: "Its
  items go to the next group that fits, or Other. Restore it from the
  window's menu."): a group of one's own is removed with its list
  (`Cat.Remove`, for good); a built-in one is only marked deleted
  (`db.hidden[k]`, `Cat.Delete`), keeping its name, colour, rule and list
  for a restore; it leaves every list (`Cat.Visible()`), and `Cat.Of` skips
  its rule and its pins, so its items fall to the next match or Other.
  Other (catches every item no group takes) and Empty (your free slots)
  cannot be deleted; the delete is greyed with that reason. The bags' "..."
  menu lists a "Deleted groups" heading with a "Restore <name>" row each
  (`Cat.Restore`); the Bag groups window's own menu does too. The old "Hide
  group" and the Shown switch are gone: no one has to keep our groups.
  A heading dragged onto another (`RegisterForDrag`, our frame, dimmed
  while dragged; on drop the heading under the mouse by `IsMouseOver`)
  takes its place (`Cat.MoveTo`); the drop's own mouse-up is ignored
  (`psDragEnd`). Not built: import/export.
- **The Bag groups window (2026-12-22, `Modules/BagGroups.lua`,
  `PolestarUIBagGroups`; no module, no stock counterpart):** opened by
  `ns.ShowBagGroups(key?, new?)`: the bags' "..." menu ("Manage groups...",
  "New group..."), a heading's "Edit group..." and "New group...", and the
  "Bag groups" Manage button in the settings' Docking section. A compact
  shell (`ns.Shell` 720 x 640, `sidebar = 0`, `ns.Plain`, `ns.Compact`, no
  tab row, `ns.OffLayer` as the bags, `Polestar.CloseOnEscape`), title "Bag
  groups", a "..." menu left of Close (below), footer Delete group (greyed
  with the reason on Other and Empty, asked first) and New group (primary). It opens with its bottom right 12 left of the combined window's
  bottom left when the bags show (else centred); dragged, it stays until it
  closes, and opens beside the bags again (no saved place: it is a tool
  window, not a HUD piece). Left (232 wide, its own scroll): every group in
  `Cat.Visible()` (deleted ones left out), a 32 px row each: the heading's
  colour as a dot, the name, the count of listed items; the picked
  row has the selection wash and accent bar (as Mail's); a click picks, a
  row dragged onto another takes its place (`Cat.MoveTo`), an item dropped
  on a row is listed in its group. Right (the rest, 24 past a divider): the
  group's name as a heading with "Built-in group" or "A group of your own"
  under it and Move earlier/later (chevrons); Name (a built-in group's
  rename: empty gives its own name back; a custom group's name cannot be
  emptied); Colour (a button opening the heading palette's menu); Items:
  one multi-line box, one item per line, with a hint over it; at the foot,
  "Items matching" with the syntax help, for a group of one's own (its
  search) and for every built-in group with a rule (all but Other and
  Empty; Recent's is `#recent`). Recent and Empty show a muted line instead
  of the box (`Cat.CanList`).
  **Built-in rules (2026-12-22):** a built-in group's field shows its rule:
  its own `#key` (`Cat.DefaultRule`, the group's keyword in the search
  syntax) until changed. An edited rule is kept in `db.rules[k]`
  (`Cat.SetRule`; text equal to the default, case and spaces ignored, drops
  the override) and compiled with the search syntax (`Cat.Compile`); with
  none set the group's own test (`TESTS[k]`) runs, so an untouched group
  sorts exactly as before. An empty rule matches nothing: the group then
  holds only its listed items. The built-in groups keep their order of
  tests (`Cat.PRIORITY`: Quest before Junk, so a grey quest item stays a
  quest item) whatever their rules. A ghost "Reset" button right of the
  "Items matching" label, enabled while the rule differs
  (`Cat.RuleChanged`), puts the default back (`Cat.ResetRule`; the field is
  set before the regroup, whose refresh saves the field again). Other and
  Empty have no rule (Other takes what nothing else does; Empty is the free
  slots).
  **The "..." menu:** "Remove built-in groups" (asked first: every built-in
  group but Other and Empty is deleted as above, so only one's own groups
  and Other/Empty sort the bags), then, with any deleted, a "Restore
  built-in groups" heading with a "Restore <name>" row each and "Restore
  all" when more than one is deleted.
  **The items list (pins):** every group but Recent and Empty has one list,
  its pins. `db.pins` {itemID = key} (unchanged, so older saves keep theirs)
  holds the items listed by ID (a shift-clicked link, an item dropped on a
  heading, a row or the box, a line that is a bare number); `db.pinNames`
  {lowercased name = key} the ones typed by name (matched against the slot
  link's name, case ignored, so an item not in the client's cache works).
  `Cat.Of` checks the ID, then the name, then the custom searches, then the
  built-in rules (a pin to a deleted group or a group gone is skipped). An
  item listed in one group and then another moves (one table key: last write
  wins). The box shows a group's IDs as item links (`C_Item.GetItemInfo`;
  one not cached shows as its number and is asked for with
  `C_Item.RequestLoadItemDataByID`, and the box is filled again on its
  `GET_ITEM_INFO_RECEIVED`, registered only while some ID waits), then its
  names (lowercased). Parsing (`Cat.ParseItems`): a line with `item:<id>` or
  a bare number is an ID, any other text (a link's [name], brackets and
  colour codes dropped) a lowercased name; the group's pins are replaced by
  the parsed ones (`Cat.SetItems`). `Cat.Listed`, `Cat.Pins`, `Cat.Unpin`
  and `Cat.Remove` cover both tables.
  **Saving:** no Save button. A field is saved when it loses the keys (Enter
  leaves the name and search fields; Escape leaves any, the items box
  included), when another group is picked or made, before any change the
  window makes (move, colour, reset, delete, a drop) and when the window
  hides; each field only if its text changed, into the group it was filled
  for (`f.psFor`, never one picked since). Items or search changed: the bags
  group again (`ns.BagsRethink`, Bags.lua's regroup, after a fight in one);
  a name: laid out again (`ns.BagsRefresh`). Changes made elsewhere (a
  heading's menu, a drop on a heading) draw the window again through
  `ns.BagGroupsRefresh` (called from `rethink` and `ns.BagsRefresh`), what
  was typed saved first.
  **Shift-click:** a post-hook on `ChatFrameUtil.InsertLink` (as Macros'
  and Auction's): while the items box has the keys and no chat line is open,
  an item link goes in at the cursor on a line of its own (a newline before
  it unless at a line's start, one after it). The bags' slots are the stock
  template, whose modified click calls the game's `HandleModifiedItemClick`
  and so `InsertLink`. Known: the game's insert returns false then (it has no
  chat line), so shift-clicking a stack also opens the game's stack split,
  as it does for the Auction window's search.
- **Search (phase 2, `BagCategories.lua`):** both looks' search boxes. Text
  with our syntax (`Cat.IsQuery`: `& | ; ! #`, `q<op>`, `ilvl`) is ours: the
  client's search is cleared and each well dims by our test of its facts
  (`Cat.Facts`: name from the link, the instant info's class, subclass and
  slot names, quality, quest, set, new; never an item load); an item whose
  facts are secret keeps its dimming. Plain words stay the client's search
  (it also reads tooltips). Syntax: a word matches the name or the kind
  (and our keywords: junk, quest, new/recent, set, gear, weapon, armor,
  consumable, reagent, trade/tradegoods, key, container/bag, gem, recipe,
  ammo, quiver, misc; a trailing s allowed), `#word` the kind and keywords
  only, `q>rare` (`> >= < <= = :`, a quality name or number), `ilvl>50`,
  `ilvl20-30`, `!` not, `&` or a space and, `|` or `;` or, `( )` group (a
  small recursive parser: or, and, not, term; an unclosed `(` closes at the
  end, a stray `)` is dropped, an empty term is nothing). Binding words
  (`bop`, `boe`, `bou`, `soulbound`, `boa`/`account`/`warbound`/
  `accountbound`): the client's bindType (`C_Item.GetItemInfo`'s 14th value,
  `Enum.ItemBind`; kept by item ID once known, an item not loaded answers
  nothing: a term that needs it, or an `ilvl` one, asks for it once,
  `C_Item.RequestLoadItemDataByID`, and `ITEM_DATA_LOAD_RESULT` groups only
  the bags holding it again, `Cat.OnLoaded`) with the slot's `isBound` (clean only): boe = bind on equip and
  not yet bound, bop = bind on pickup, bou likewise not yet bound, soulbound
  = bound and not an account bind, boa = bindType 7-9.
  Custom groups use the same test. Not built: "done". Columns:
  `PolestarUIDB.bags.columns` (11-20, both views; narrower would cut the band's subtitle), the window's width
  follows.
  Grouping: out of combat only, per changed bag: `BAG_UPDATE(bag)` marks it
  (the player's bags only, never the bank's),
  `BAG_UPDATE_DELAYED` groups the marked bags (`ns.AfterCombat(fn,
  "bagsRegroup")`: in combat, once it ends), open or closed, so a window
  first opened mid-fight shows the groups worked out before it; an open
  window is laid out again only if a slot changed group. In combat a slot
  is repainted where it sits (secret values through `ns.Clean`; an item
  whose ID is secret keeps its group). While the window shows, a slot
  emptied stays in its group (a gap: nothing slides under the cursor while
  selling) and a recent item stays Recent; closing ends both.
  A Clean up ends both at once and shows its result as it goes
  (`ns.SortWindow`, the bank's too): the client has no "sort done" event, so
  it lasts until a one-shot timer, restarted by each bag event, runs out 1 s
  after the last (after the fight if one is on), or the window closes.
- **Place scale (phase 3):** every bag window's scale is its own (the
  shell's or `buildBag`'s Menu scale) times `ns.PlaceScale("PolestarUIBags")`
  (Settings' "Bags scale" slider; one key for the combined window and all
  the separate ones). `userScale` hooks each window's `SetScale` (`psBase`:
  what the shell set) and multiplies; Bags.lua wraps `ns.SetPlaceScale` to
  rescale and restack when that key is set, and `ns.OnPlaces` rescales on
  a layout switch. The windows are not `scaled` in `ns.Place`: that sets the
  scale to the place scale alone and would drop the Menu scale. Move
  frames' box exists only while unlocked (`ns.Float`'s `enabled`); a box
  while docked needs the stack itself to be a placed piece (not built).
- **Marks (ours, never the template's keys):** the item level on weapons
  and armor (`C_Item.GetDetailedItemLevelInfo` on the clean link, kept by
  link, none under 2; top left, `number` font; `PolestarUIDB.bags.ilvl`),
  and a coin (`bags-junkcoin`, 14, top right) on a grey item unless a quest
  needs it (the slot's quest info, or `Polestar.API.IsItemNeeded`) or it
  sells for nothing (shown always, not only at a vendor as the stock
  `UpdateJunkItem`).
- **Polestar's marks (`Polestar.API.PaintBagButton`, Polestar 0.4.5,
  feature-detected):** its quest mark (top right), upgrade arrow (top left),
  step glow and keep lock (bottom left), as on the stock bags: textures it
  makes on the well, no key written into the template's table (so rule-safe
  on `ContainerFrameItemButtonTemplate`). `paintSlot` hands a well over only
  when its item changed (`w.psMarked`, the link last handed; "" empty); a
  secret link (combat) keeps the marks, as Polestar would read the slot,
  secret too, and clear them. Polestar repaints the handed wells on screen
  itself when a mark changes (quest log, guide step, gear), so we listen to
  nothing more. Its own hooks paint only the stock `ContainerFrame`s, never
  ours: no double paint. Known overlap: its 20 px upgrade arrow (OVERLAY 3)
  sits over our item level text (top left); its glow and leftover rings are
  sized to the well when first made (the combined window's shrink to 32/28
  is not followed).
- **Sell junk on open (`Modules/Merchant.lua`, `PolestarUIDB.bags.sellJunk`,
  default off):** the vendor's open runs the client's
  `C_MerchantFrame.SellAllJunkItems` (the footer's Sell junk, without
  asking) when there is junk; skipped while Polestar's own "Sell grey items"
  (`Polestar.QoL.On("sellJunk")`, on by default) is on.
- **Not built yet** (stage 2/3 below): the reagent bag and keyring as their
  own windows in the combined look, the strip's equip/pick-up/hover light/filter menu, the backpack's
  locked extra slots, currencies, junk coin, crafting quality and warbound
  overlays. The split is
  the template's stock `StackSplitFrame` (decided); no search sync with the
  Bank (decided).
- **Updates:** each event repaints only what it changed, as the stock
  ContainerFrame (a sort used to lay the whole window out on every one):
  `ITEM_LOCK_CHANGED(bag, slot)` its one well; `BAG_UPDATE_DELAYED`,
  `BAG_NEW_ITEMS_UPDATED`, `QUEST_ACCEPTED`, `UNIT_QUEST_LOG_CHANGED`
  (player) and `PLAYER_REGEN_ENABLED` the contents (`repaint`: every slot
  where it is, the equipped bags, the free count); `BAG_UPDATE_COOLDOWN` the
  cooldowns, `INVENTORY_SEARCH_UPDATE` the dimming, `PLAYER_MONEY` the money.
  The layout, window height and footer (`relayout`) only on open, on
  `BAG_CONTAINER_UPDATE`, from the menu, and when a repaint finds a bag's
  slot count is no longer its wells'.
- **Scenes:** `bags`, `bags-docked` (the stack without a gap, drag refused while docked, unlock, a drop kept, `/pui bagdock on` snapping back, the combined window's place and drag), `bags-separate` (keys, bag bar, B, the backpack's search and sort, sizes, the stack, bag settings, a
  dragged window, the menu's swap both ways), `bags-barclick`, `bags-combat`, `bags-npc`,
  `bags-targeting`, `bags-off`, `bags-sort` (the events of a sort, by item
  reads counted), and the second `auction-bags` panel; `bags-categories` (groups, priority over Junk, headings packed side by side, free tiles, gaps while open, the menu switch, columns), `bags-categories-combat` (an item landing on the free tile mid-fight), `bags-search-syntax`, `bags-search-bind` (binding words, parentheses and the parser, a secret item in combat), `bags-groups-look` (colour, a built-in group deleted from its heading (asked) and restored from "Deleted groups", heading drag, the place scale), `bags-custom` (a new group through the Bag groups window, a refused empty name, pins in and out of combat, unpin, fold, move, rename, delete), `bags-groups` (the Bag groups window: beside the bags, a new group's name in focus, name and search saved on leaving, a typed name and a shift-clicked link listed by name and by ID, a link filled in on GET_ITEM_INFO_RECEIVED, a listed item over a search, a built-in rename, a drop on a heading shown in the list and moved by a bare number, a drop on the box, Recent without a box (`#recent`), "Edit group...", built-in rules (Junk's `#junk`, a changed Consumable rule moving an item to Other, Reset, an empty rule keeping only listed items, the default typed back dropping the override), Other and Empty with no rule and their delete reasons, a built-in deleted and restored with its rename, "Remove built-in groups" and "Restore all", a custom delete; stub `stub_baggroups.lua`), `bags-ilvl` (with a stand-in Polestar quest mark through `PaintBagButton`), and `merchant-junk` (Merchant).

## Plan: the player's bags -> Polestar

Stock: Forever loads mainline's `Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua`
and `.xml` (Camelot's `ContainerFrame.lua` only stubs
`ContainerFrame_UpdatePortraitPosition` and `ShouldUseBagIconForEmptySlot`).
Two looks, picked by the `combinedBags` CVar
(`ContainerFrameSettingsManager:IsUsingCombinedBags`): one
`ContainerFrameCombinedBags` for the backpack and bags 1-4, or one
`ContainerFrameN` per bag. The reagent bag (bag 5,
`NUM_REAGENTBAG_FRAMES`) and the keyring (`KEYRING_CONTAINER`, only while
`C_ActionBar.ShouldShowKeyring()` and the `showKeyring` CVar) are always
frames of their own. The bag bar (`BagsBar`, `MainMenuBarBackpackButton`,
`CharacterBag0Slot`..`3`, `CharacterReagentBag0Slot`, `KeyRingButton`;
`Blizzard_MainMenuBarBagButtons`) is an Edit Mode system and stays the
game's (CLIENT.md rule 17).

### Strategy
**Replace.** Checklist: nothing secure or other addons write lines into the
bag frames (Polestar decorates their item buttons, see Parts); they are not
pooled UI-wide; not a protected dialog; their OnShow/OnHide touch no secure
frame (sounds, their own events, `C_NewItems`, `UpdateContainerFrameAnchors`
on themselves, the bag bar's `SlotHighlightTexture` through the
`ContainerFrame.OpenBag`/`CloseBag` callbacks, `HelpTip`); hiding them ends
nothing. So "otherwise": ours replaces them, and the stock frame a game door
shows is closed with its own `Hide()` in a post-hook (Contract step 2). Not
an NPC window: no interaction. `reloadOff = true` (see Taint).

Ours is one window, `PolestarUIBags`, whatever `combinedBags` says: in the
combined look one grid; in the separate look a section per bag. It holds
"open sections" as the stock UI holds open frames: backpack+bags (one key
when combined, one per bag when not), reagent bag, keyring. It hides when
none is open.

### Layout
- **Shell:** `ns.Shell(NAME, { width = 484, searchPlaceholder = "Search the bags", onSearch })`,
  `ns.WindowMenu(f, "bags", options)`, `ns.Plain(f)`, `ns.Compact(f)`,
  `Polestar.CloseOnEscape(NAME)`. The grid is Bank's (11 columns, 36px wells,
  4 apart), so as wide as the grid needs: 484 = 436 + 2 × 24 pad + 2 edge (computed from COLS, SIZE, GAP; no scrollbar gutter, it sits in the pad). Height fits every row: the window never scrolls and shows no scrollbar.
  Fit (`fitMain`, run by `relayout`: a bag change, a setting, `ns.BagsRefresh`, a scale change): the room is UIParent's height in the window's own scale
  less 60. Too tall at the chosen columns, it widens to the fewest columns that fit (binary search, up to the screen's width less 60), then repeats at
  well sizes 32 and 28; past that it keeps the smallest wells at the widest width and overflows the bottom, clamped to the screen. The chosen columns
  (`PolestarUIDB.bags.columns`) are the normal width and return once the room is there. Separate bag windows are 4 columns and never scroll.
  Scene `bags-fit`.
- **Not docked.** The stock bags are no UI panel (no `UIPanelLayout`); ours
  opened beside Merchant or Bank must not push them or be closed by the dock
  as "oldest". New Core helper `ns.Float(f)`: the dock's `offLayer` (parent
  UIParent, keep strata) and the stock bags' first place
  (`UpdateContainerFrameAnchors`: BOTTOMRIGHT of UIParent, x
  `-(EditModeUtil:GetRightActionBarWidth() + 10)`, y `85`), draggable, kept in
  `PolestarUIDB.pos[NAME]` as a free window.
- **Band:** title "Bags"; subtitle the subject first: "Thrall · 23 of 98
  free." (`C_Container.GetContainerNumFreeSlots` over the open bags). The
  name is secret in combat (rule 3): lift Character's `playerText` into Core
  (`ns.PlayerText(fn)`), Character then uses it.
- **Tab row:** no tabs (`ns.TopNav(f, {}, nil, ...)`): only the search at its
  right end.
- **Body, first row:** a strip of the equipped bags (28px wells: backpack,
  bags 1-4, reagent bag, keyring when shown) at the left, the player's money
  (`ns.Money`) at the right end, as Bank's first row.
- **Body:** the grid (combined), or a `W.SectionHeader` per open bag (bag
  name `bagNames`/`C_Container.GetBagName`, "7 free") over its grid
  (separate; reagent bag and keyring always so). The not-secured backpack's
  four extra slots (`ContainerFrame_GetContainerNumSlots`: max = current + 4
  while `not IsAccountSecured()`) are faded plain wells
  (`ns.ItemWell`), tooltip `BACKPACK_AUTHENTICATOR_INCREASE_SIZE`.
- **Body, last row:** the watched currencies (`C_CurrencyInfo.GetBackpackCurrencyInfo(i)`,
  as `BackpackTokenFrameMixin:Update`): icon and count, tooltip
  `GameTooltip:SetCurrencyByID`, a click opens the Currency page
  (`ns.Show("character", ...)`, as `TokenFrame` is where you watch them).
- **Footer:** "Clean up" (`PlaySound(SOUNDKIT.UI_BAG_SORTING_01)`,
  `C_Container.SortBags()`, as `BagItemAutoSortButton`; no confirm, stock asks
  none for bags).
- **"..." menu:** "Combine bags" / "Separate bags" (`SetCVar("combinedBags")`,
  `AddButtons_BagModeToggle`), divider, "Use game window" (after /reload).

### Parts
| Stock part (template / S/ pointer) | Polestar element | API + example call site | Risk / gotcha |
|---|---|---|---|
| Frame `PortraitFrameFlatTemplate` (`ContainerFrame.xml`, `ContainerFrameCombinedBags`) | `W.Shell` + `ns.Compact`, floating | `ns.Float` (new, Core/Dock.lua); `build` in `Bank.lua` | Never `ns.Dock` (above) |
| Portrait, title, free count `CountContainer` | band: `W.ShellTitle(f, "Bags", sub)` | `paint` in `Bank.lua` | name via `ns.PlayerText` |
| Close `UIPanelCloseButton`, `CloseAllWindows` | shell close, `Polestar.CloseOnEscape` | every module | `CloseAllWindows` also calls `CloseAllBags()`: hooked, closes ours |
| `BagItemSearchBox` (`BagSearchBoxTemplate`) | shell search on the tab row, `C_Container.SetItemSearch` | `build` in `Bank.lua` | One client search shared with the bank; ours clears it on hide as Bank does |
| Item slots `ContainerFrameItemButtonTemplate` (`ContainerFrame.xml`, `ContainerFrameItemButtonMixin`) | **the stock template itself**, made by us, restyled (Taint, below) | new local `bagGrid` in `Bags.lua` (per-bag holder frames, not `ns.ItemGrid`: the template's `GetBagID` is the parent's `GetID`) | Never write a key the mixin reads (`bagID`, `OnClick`, `SplitStack`, ...). Name each button (`PolestarUIBagsItem<n>`): the template's `$parentCooldown` child |
| Slot art (NormalTexture, IconBorder, PushedTexture, Highlight, the icon) | inset well look: `Theme.Skin(w, "inset")`, `Theme.Border`, our `ns.GameIcon` icon, `W.Hover`, count; template art emptied (`ClearNormalTexture`, `SetPushedTexture(nil)`, `IconBorder:SetAlpha(0)`) | `ns.ItemWell` + `ns.PaintItem` (copy their skin calls; or give `ns.ItemWell` an optional template arg) | `ns.PaintItem` writes `w.Icon`/`w.psCount` (keys the mixin never reads: fine; the template's own icon is `w.icon`) |
| Quest border/bang `IconQuestTexture` | the template's, via its own `w:UpdateQuestItem(isQuestItem, questID, isActive)` | `C_Container.GetContainerItemQuestInfo` (as `paintSlot` in `Bank.lua`) | — |
| Cooldown `Cooldown` child | the template's, `CooldownFrame_Set` only with clean values | `paintSlot` in `Bank.lua` (`ns.Clean`) | Rule 3. `ContainerFrameItemButtonMixin:UpdateCooldown` is not called (it would feed secret times). Dim when `enable == 0` |
| New-item glow `NewItemTexture`, `flash`, `BattlepayItemTexture` | ours: an accent edge, pulsing (`W.Painter`, an AnimationGroup) | `C_NewItems.IsNewItem` | Kept in our own set (Doors: the stock hide clears the flags); hover clears it (the template's `OnUpdate` calls `RemoveNewItem`), and closing ours clears all as `UpdateNewItemList` |
| Junk coin `JunkIcon` | the template's texture, shown by us | quality Poor, `not info.hasNoValue`, and our Merchant (`PolestarUIMerchant`) or the stock one shown | Stock shows it only with `MerchantFrame` (merchant.md's gap): ours fixes it for our Merchant |
| Locked, search miss | desaturated (`ns.PaintItem` desat), alpha 0.25 on `isFiltered` | `paintSlot` in `Bank.lua` | — |
| Item context dim `ItemContextOverlay` (socketing, scrapper) | the template's own (ItemButton updates it on its context events) | — | Check it shows in the stub; restyle not needed |
| Crafting quality pips, warbound overlay `IconOverlay` | the template's, through `SetItemButtonQuality(w, quality, link)` | ItemButton mixin | Then fade `IconBorder` again (that call shows it) |
| Upgrade arrow `UpgradeIcon` | Polestar's own arrow, step glow, keep lock and quest mark on our well | `Polestar.API.PaintBagButton(w, bag, slot, link)` (0.4.5), feature-detected | Built (Marks, above): Polestar paints and repaints them; we hand a well over when its item changes. Never edit Polestar |
| Split `StackSplitFrame` (opened by the template's `OnModifiedClick`) | **left stock** (a shared dialog, as StaticPopup) | — | Bank uses a Polestar stepper; ours cannot without taking the template's click (Taint) |
| Bag bar slots (`BaseBagSlotButtonMixin`: click puts the cursor item in, else toggles; drag picks the bag up; tooltip with filters) | the first-row strip: wells with the bag's icon | `C_Container.ContainerIDToInventoryID`, `GameTooltip:SetInventoryItem`; `PutItemInBag(inv)`/`PutItemInBackpack()`, `PickupBagFromSlot(inv)` through `ns.Pickup`; `wireBag` in `Bank.lua` | Hover lights that bag's wells (the stock `BagSlot.OnEnter` highlight, Bank's `glow`). Click in the separate look toggles the bag's section. Check 6 (not protected) |
| Bag menu (`PortraitButton` dropdown: Assign to, Ignore clean up, Exclude from junk sell) | right-click a strip well: `W.ShowMenu` with `checked` items | `C_Container.Get/SetBagSlotFlag`, `Get/SetBackpackAutosortDisabled`, `Get/SetBackpackSellJunkDisabled` (`ContainerFrame_AddButtons_BagFilters`, `_BagCleanup`) | Flat, no submenus: one menu per bag fits. Backpack, profession and reagent bags take no filter (`ContainerFrame_CanContainerUseFilterMenu`). Redraw after (rule 6) |
| `MoneyFrame` (`ContainerMoneyFrameTemplate`) | `ns.Money` on the first row | `ns.SetMoney(money, GetMoney())` | Coin pickup (classic money frames) only if live shows the stock one does it |
| `BackpackTokenFrame` | last body row | `C_CurrencyInfo.GetBackpackCurrencyInfo` | Max watched: check 9 |
| Sort `BagItemAutoSortButton` | footer "Clean up" | `cleanUp` shape in `Bank.lua` | — |

### Item use: the stock template, no secure overlay
Use, sell, attach, socket and enchant-apply from the bags are protected
(`C_Container.UseContainerItem`; applying a waiting spell). Bank answers that
with an `ns.Overlay` secure button over the hovered slot, which is out of
combat only and hides on `PLAYER_REGEN_DISABLED`. For the bags that would
mean no potion, food or quest item from our bags in combat: not acceptable.
And secure buttons in the window would stop it opening and closing in combat
(rule 4).

So every well **is** a `ContainerFrameItemButtonTemplate` button we create.
The template is not secure (stock bags open, close and use items in
combat); its scripts (`OnClick`, `OnEnter`, `OnDragStart`,
`OnReceiveDrag`, ...) are Blizzard's. A hardware click therefore starts in
Blizzard's code, and `ContainerFrameItemButton_OnClick` calls
`UseContainerItem` untainted, as long as nothing it reads was written by us:
- **Bag ID from the parent:** the mixin's `GetBagID` is
  `self.bagID or self:GetParent():GetID()`. Never call `SetBagID` (it goes
  through `SetAttribute("bagid")` and `OnAttributeChanged` writes
  `self.bagID` from our code). Each bag's wells hang off a holder frame of
  ours with `holder:SetID(bag)`; the button's `SetID(slot)`. `GetID` comes
  from the client, carrying no taint.
- **No key the mixin reads:** we write only `ps*` keys, `w.Icon` and the
  skin's keys. The stub guards the rest (Tests).
- **No script replaced:** extra behaviour by `HookScript` only (the hover
  edge, our tooltip hint if any). `W.Hover` adds a texture, no script.
- What the template does on its own, for free and untainted: right-click use
  (food, potions, quest starters, open containers, equip), selling at a
  merchant (the client sells while the interaction is open), attaching at the
  mailbox (Mail sets `SetSendMailShowing`), the stock Trade window,
  shift-click link and the rest of `HandleModifiedItemClick` (ctrl-click
  dress-up), alt-click autoloot of lootable items, `EXPANDITEM` socketing
  (`SocketContainerItem`), split (`StackSplitFrame`), left-click and drag
  pick up and place, and a left-click applying a waiting enchant or stone
  (`SpellCanTargetItem`) securely. Its `OnEnter` fires
  `ContainerFrameItemButton.EnterButton`, so Auction's sell overlay
  (`bagDoor` in `Auction.lua`) lands on our wells unchanged, and Polestar's
  `HandleModifiedItemClick` post-hook still sees bag clicks.
- What reads stock frames and so stays wrong (gaps the doc and the UI say
  nothing new about; they exist today with our Merchant and Bank): the
  buyback-tab guard and the refund prompt on a right-click sell
  (`MerchantFrame.selectedTab`, `ContainerFrame_GetExtendedPriceString`:
  merchant.md), the sell cursor (`CanSellItems`), the bank deposit type
  (`BankFrame:GetActiveBankType()`: bank.md).
- `ns.Pickup` is still the rule for our own pickups (the strip); the wells'
  pickups are the template's, which already apply a waiting spell instead.

**If check 5 fails** (a right-click from a button made by addon code is
blocked), fall back to Bank's shape: plain wells plus an `ns.Overlay` secure
`item` button over the hovered well, out of combat only. Then in combat ours
shows the bags but cannot use from them; the plan goes back to the user
before building, since that loses combat use.

### Doors
| Stock door | Ours | Rule |
|---|---|---|
| Keys `OPENALLBAGS` (B; `ToggleAllBags`), `TOGGLEBACKPACK` (`ToggleBackpack`), `TOGGLEBAG1`..`4` (`ToggleBag(n)`), `TOGGLEREAGENTBAG1` (`ToggleBag(5)`) (`Bindings_Camelot.xml`) | `ns.Doors("bags", "Bags", { OPENALLBAGS = ..., TOGGLEBACKPACK = ..., TOGGLEBAG1 = ..., ... })`: override bindings to our buttons, no stock code runs, ours plays `IG_BACKPACK_OPEN`/`CLOSE` | rule 8 (no stock execution); bindings set out of combat, our show/hide works in combat (no secure child) |
| Bag bar clicks: backpack and bag slots (`BagSlotOnClick` -> `ToggleBag`, shift `OPENALLBAGS` modified click -> `ToggleAllBags`, `BackpackButton_OnModifiedClick`), keyring (`KeyRingMixin:BagSlotOnClick` -> `ToggleBag(KEYRING_CONTAINER)`) | post-hooks (below) | Contract step 2. No overlay on the bag bar: it would have to take the drag and drop of bags too (rule 17's system). Check: one open sound, no close sound; if the close sound plays, stage 4 puts `ns.Doors`-style secure overlays on these buttons |
| Game and other windows: `OpenAllBags(frame)`, `CloseAllBags(frame)`, `OpenBag(id)` (also on `BAG_OPEN`), `OpenBackpack`, `CloseBag`, `CloseBackpack`, `OpenAllBagsMatchingContext(frame)`: stock `TradeFrame`, scrapper, item interaction, `ContainerFrame_OnEvent`'s `CURRENT_SPELL_CAST_CHANGED` (an enchant waiting for its item opens all bags with `ContainerFrame1` as opener), alerts, tutorials, `CloseAllWindows` | post-hooks (below) | Contract step 2 |
| Our NPC windows (`ns.Interaction(..., { bags = true })`: Merchant, Bank, Mail, Auction, Trainer) | Core routes `o.bags` to ours when the module is on (`ns.OpenBags(f)` / `ns.CloseBags(f)`, else the stock calls): no stock frame shown and hidden at every NPC | — |
| Micro button, slash | none exist | — |

**The post-hooks** (`hooksecurefunc` on each global above, only while
`ns.Enabled("bags")`):
1. Every stock bag frame shown is closed at once with its own `Hide()`
   (`ContainerFrameCombinedBags`, `ContainerFrameContainer.ContainerFrames`,
   `ContainerFrame1`..`N`; never `HideUIPanel`, rule 1). Before that, ours
   copies `C_NewItems.IsNewItem` for those bags into its new-item set: the
   stock `OnHide` (`UpdateNewItemList`) clears the flags.
2. The intent is recorded, and decided once at the end of the frame
   (`C_Timer.After(0)`), from ours' state at the first hook of that frame:
   the stock toggles open everything from the inside (`ToggleAllBags` ->
   `OpenAllBagsInternal` -> `OpenBackpack` -> `OpenBag`), and since the stock
   frames are always closed, a toggle always "opens" there. Any toggle with
   ours shown at the start closes ours (that section, for `ToggleBag`);
   otherwise the sections asked for open. Opens are idempotent.
3. Opener as the stock `FRAME_THAT_OPENED_BAGS`: `OpenAllBags(frame)` /
   `OpenAllBagsMatchingContext(frame)` record `frame:GetName()` only when ours
   was closed; `CloseAllBags(frame)` closes ours only when it names the
   opener (or no frame is given); a close clears it.
4. Nothing opens unless `ContainerFrame_AllowedToOpenBags()` (the
   `BagsUIDisabled` game rule, `CanOpenPanels`); the keys check it too.

Other code calling `IsBagOpen`/`IsAnyBagOpen` now gets false (the stock frames
are shut): say so in the entry.

### Taint and combat
- No protected call from our code: item use is the template's own click
  (above). Our calls: `C_Container.PickupContainerItem` is not ours to make
  (the template does), `PickupBagFromSlot`/`PutItemInBag`/`PutItemInBackpack`
  (check 6), `C_Container.SortBags`, `SetBagSlotFlag`, `SetCVar`: none
  protected.
- The window has no secure child, so B opens and closes it in combat. Layout
  in combat (a bag changes size) is plain `SetPoint` on non-secure buttons.
- As built, the stock frames are never hidden or shown from our code: they
  are parked under a hidden frame (docs/CLIENT.md rule 19), so off is live.
  (Stage 1 first hid them from the post-hooks: their `OnHide` ran as ours,
  `ContainerFrameSettingsManager:MarkBagsShownDirty` wrote a key, the next
  stock open read it and the stock item buttons' `SetBagID` ran tainted, so
  off waited for `/reload`.) The hooks do nothing while off.
- Rule 17: no call on `BagsBar` or its buttons, no overlay anchored to them.
  The parked frames' `OnShow`/`OnHide` never run, so their
  `UpdateBagButtonHighlight` on the bag bar does not either.
- Secret values (rule 3): free counts, `GetContainerItemInfo` and
  `GetContainerItemCooldown` are read through `ns.Clean`/`ns.Num` (checks 7,
  8); a secret cooldown keeps the sweep set before combat. The player's name
  via `ns.PlayerText`. Stock code never writes into our `W.Text`.
- Fonts via `W.Text` (rule 2). Redraw at once after our own client changes:
  bag flags, `combinedBags` (rule 6). No frame 0 wide as an anchor: holder
  frames and the grid are sized from layout numbers, never 0 (rule 12).
- Gamepad UI on: off by default (Contract step 4; the stock bags are the
  smart navigation's).

### Tests
- `tests/lua/stub_bags.lua`: `C_Container` bags 0-5 and the keyring (slots,
  items, quest info, cooldowns, free slots, bag flags, search), `C_NewItems`,
  `GetCVar("combinedBags")`, `Constants.InventoryConstants`,
  `C_ActionBar.ShouldShowKeyring`, `GetKeyRingSize`, `IsAccountSecured`,
  `C_CurrencyInfo.GetBackpackCurrencyInfo`, `PickupBagFromSlot`/`PutItemInBag`;
  the stock toggles in their real shape (show `ContainerFrameCombinedBags` /
  `ContainerFrameN`, the stock `OnHide` clearing `C_NewItems`, the internal
  `OpenBackpack`/`OpenBag` calls of `ToggleAllBags`, `FRAME_THAT_OPENED_BAGS`);
  a `ContainerFrameItemButtonTemplate` for `CreateFrame("ItemButton", ...)`:
  the mixin's `GetBagID` (`bagID or parent:GetID()`), an `OnClick` that calls
  a stub `UseContainerItem` (recorded in `stub.used`), picks up, applies
  while targeting, links on shift, and fires `ContainerFrameItemButton.EnterButton`
  on enter; it errors when addon code writes a key the mixin reads (`bagID`,
  `OnClick`, `GetBagID`, `SplitStack`, `hasStackSplit`) or replaces one of its
  scripts with `SetScript` (a new CLIENT.md check if a live bug teaches it).
  Coordinate with `stub_npc.lua`'s `OpenAllBags`/`CloseAllBags` and Polestar's
  `stub_gear.lua` (its own `ContainerFrameCombinedBags`): one shape, loaded once.
- Scenes:
  - `bags`: combined; the strip, money, currencies, subtitle "Name · n of m
    free."; wells are the template, `GetParent():GetID()` is their bag, no
    `bagID` key; B (`stub.pressKey`) opens and closes ours with no stock
    toggle run; a right-click calls `UseContainerItem(bag, slot)`; a new item
    glows, hover clears it, closing clears all; the strip: six wells (inv
    31..35), the backpack never picked up, a bag dragged off picked up,
    locked and drawn grey, dropped on another well put in (`stub.bagPuts`)
    and coloured again, an empty slot picks nothing, a click with an item on
    the backpack puts it there, a plain click does nothing (stub recorders
    `stub.invLocked`, `stub.bagPuts`, `PickupBagFromSlot`).
  - `bags-barclick`: the backpack button's stock `ToggleBackpack` and the
    shift `ToggleAllBags`: ours opens, the stock frame is hidden the same
    frame, its new items still glow in ours; a second click closes ours.
  - `bags-separate`: `combinedBags` 0; `TOGGLEBAG2` opens that section only,
    a second closes it and, last, the window; reagent bag and keyring
    sections.
  - `bags-combat`: `stub.inCombat`: B opens and closes ours; a right-click
    still uses; no secure frame shown or moved; a secret cooldown and count
    leave no error.
  - `bags-npc`: our Merchant opens ours through `ns.OpenBags` (no stock
    frame shown); the junk coin shows; `CloseAllBags(otherFrame)` leaves ours,
    closing the Merchant closes it.
  - `bags-targeting`: `CURRENT_SPELL_CAST_CHANGED` opens with
    `ContainerFrame1` as opener; a left-click applies; the end closes ours only
    if that opened it.
  - `bags-strip`: a strip right-click menu sets a bag flag (redrawn), hover
    lights the bag's wells, a click with a bag on the cursor puts it in.
  - `bags-off`: off at login, the game's toggles show the stock frame;
    switching says "after /reload".
  - `auction-bags` gains a panel: the overlay lands on our well.
- Bless each (`node tools/preview.js <scene>`), `npm test`.

### Live checks (in game, before building)
Each is one line to paste; note what it prints.
1. Combined or separate bags:
   `/run print(GetCVar("combinedBags"), ContainerFrameSettingsManager:IsUsingCombinedBags())`
2. Bag slots and the reagent bag:
   `/run local c=Constants.InventoryConstants print(c.NumBagSlots, c.NumReagentBagSlots, C_Container.GetContainerNumSlots(5))`
3. Keyring:
   `/run print(C_ActionBar.ShouldShowKeyring(), GetCVar("showKeyring"), KEYRING_CONTAINER, GetKeyRingSize and GetKeyRingSize())`
4. Slots per bag, account secured:
   `/run local t={} for b=0,5 do t[#t+1]=C_Container.GetContainerNumSlots(b) end print(table.concat(t," "), IsAccountSecured())`
5. **The item-use strategy.** Put a food or potion in the backpack's first
   slot, then make a template button from addon-like code:
   `/run local p=CreateFrame("Frame",nil,UIParent)p:SetID(0)p:SetAllPoints()local b=CreateFrame("ItemButton","PUIT",p,"ContainerFrameItemButtonTemplate")b:SetID(1)b:SetPoint("CENTER")b:Show()`
   Right-click the square at screen centre out of combat, then again in
   combat (a target dummy); shift-click and a left-click too. Pass: the item
   is used both times, and BugGrabber has no ADDON_ACTION_BLOCKED/FORBIDDEN.
   `/reload` after.
6. Bag pickup is not protected (then `/run ClearCursor()`):
   `/run PickupBagFromSlot(C_Container.ContainerIDToInventoryID(1)) print(CursorHasItem())`
7. Item cooldowns secret in combat (enter combat within 5 s, an item on
   cooldown in backpack slot 1):
   `/run C_Timer.After(5,function() local s=C_Container.GetContainerItemCooldown(0,1) print(issecretvalue and issecretvalue(s)) end)`
8. Bag contents secret in combat (same way):
   `/run C_Timer.After(5,function() local i=C_Container.GetContainerItemInfo(0,1) print(i and issecretvalue and issecretvalue(i.stackCount)) end)`
9. Watched currencies:
   `/run print(BackpackTokenFrame and BackpackTokenFrame:GetMaxTokensWatched(), C_CurrencyInfo.GetBackpackCurrencyInfo(1) ~= nil)`

**Results so far (live):**
- 1: `combinedBags` "1", `IsUsingCombinedBags()` true.
- 4: slots for bags 0-5: 20 12 12 14 12 6 (reagent bag 6). `IsAccountSecured()`
  true, so the backpack has no locked extra slots on this account.
- 3: keyring shown, true.
- 5 (first try): `CreateFrame("ItemButton", ..., "ContainerFrameItemButtonTemplate")`
  from /run returns a button. With its icon set and moved to screen centre,
  a right-click did not use the item, out of combat or in combat, and nothing
  was blocked. So this is no taint block: the click never reached the
  template's use path. The template's own BOTTOMRIGHT anchor put it under the
  micro menu first. Source read (grep only): nothing in Forever overrides
  `ContainerFrameItemButtonMixin:OnClick`, `GetBagID` is
  `self.bagID or self:GetParent():GetID()` (0 here), and the right-click path
  ends in `UseContainerItem` with no attribute or `type` involved (the
  template is not secure). Suspect: `OnLoad` failed before its
  `RegisterForClicks("LeftButtonUp", "RightButtonUp")` (a button then takes
  left-ups only, and a right-click does nothing, silently), or the click
  never landed on the button. Retest with explicit `RegisterForClicks` and a
  click print (coordinator's lines). Ask too: did a left-click pick the item
  up, and did the tooltip show?
- 5 (retest): **passed.** Holder `SetID(0)`, button `SetID(1)`: right-click
  used the item out of combat and in combat, no ADDON_ACTION_BLOCKED, the
  tooltip showed on hover, left-click picked up. Right-click worked only
  after `b:RegisterForClicks("AnyUp")` from our code (the template's own
  registration does not take on an addon's button), and the template's
  default BOTTOMRIGHT anchor must be cleared (docs/CLIENT.md rule 18).
- Open questions settled: the look follows `combinedBags`; the stock
  `StackSplitFrame` stays; no search sync between Bags and Bank for now.
- 2, 6-9: pending.

After stage 1, in game: the backpack button plays one sound and no stock
frame flickers; nothing on the bag bar in BugGrabber.

### Build split
Stage 0 is the user's live checks. Each stage is atomic commits, goldens with
their change.
1. **Shell, wells and doors** (Opus: secure item use, doors, taint). Core:
   `ns.Float`, `ns.OpenBags`/`ns.CloseBags` and their use in
   `ns.Interaction`, `ns.PlayerText` (Character switched to it). `node tools/new-window.js bags ContainerFrameCombinedBags`,
   then `Modules/Bags.lua`: combined grid of template wells (skin, count,
   quality, locked, quest, cooldown, new glow, search), money, subtitle,
   Clean up, `ns.Doors` keys, the post-hooks, `reloadOff`. `stub_bags.lua`;
   scenes `bags`, `bags-barclick`, `bags-combat`, `bags-npc`,
   `bags-targeting`, `bags-off`, the `auction-bags` panel. Row in
   `docs/DESIGN.md` (index and the size list), `.toc` line before Tooltips,
   CHANGELOG, this entry rewritten as built.
2. **Sections and the strip** (Sonnet): the separate look and its keys,
   reagent bag and keyring sections, the bag strip (equip, pick up, hover
   light, filter menu), the backpack's locked extra slots, currencies, the
   "..." menu's combine switch. Scenes `bags-separate`, `bags-strip`.
3. **Marks** (Sonnet): junk coin with our Merchant, crafting quality and
   warbound overlays, and Polestar's upgrade arrow, step glow and quest mark
   (feature-detected). Goldens.
4. **Only if the live pass needs it** (Opus): secure overlays on the bag bar
   buttons (a close sound or flicker on a bar click).

### Open questions
- Check 5 decides the item-use strategy; a failure goes back to the user
  (combat use is lost on the fallback).
- Split: the stock `StackSplitFrame` (ours keeps the template's click intact)
  differs from Bank's Polestar stepper. Accept, or move Bank to the template
  too for one look (not in this plan)?
- The bank, opened beside ours, still deposits a right-clicked item into the
  stock bank's active type (bank.md); it stays a gap.
- Separate look: settled, a window per bag, as stock (the user's choice),
  not sections in one window.
- Bags and Bank share one client search: should either window's box show the
  other's text while both are open?
