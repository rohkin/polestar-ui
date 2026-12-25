# Settings

Polestar: UI's page in Polestar's settings window (Polestar 0.4.0's options
registry, `Polestar.RegisterOptions`), made by `Settings.lua` at login, after
the modules have enabled.

Where it sits: the sidebar's Add-ons group, first (the grouped layout,
Polestar's default). `spec.group` names only Guiding, Look, Setup or About, so
`Settings.lua` (`intoAddons`) adds our key to that group's pages in
`Polestar.UI.Options.Grouped.TREE` and calls `G.Invalidate()`, once
Polestar_Options has loaded (`ADDON_LOADED`); the classic layout keeps it
under Setup (`spec.group = "setup"`, order 66). Polestar's files are not
touched.

Opened by bare `/pui`. Its subtitle (the registry's `spec.subtitle`, set on the first
section) reads "Version x.y.z" from `C_AddOns.GetAddOnMetadata(ADDON, "Version")`;
`/pui help` prints the window listing.

## Where the state lives

In our own saved data, never in PolestarDB: every control has `get`/`set` and
no `key`, so the page only reads and writes what `/pui` and the windows' menus
already do. A reset (the page's or a section's) calls `set(nil)`: our default.

| Control | Saved in | Through |
| --- | --- | --- |
| A toggle per module | `PolestarUIDB.modules[key]` (nil: on, unless the gamepad UI or `defaultOff`; always off with `blockedBy`: the toggle greyed, its help the reason; blocked toggles lead the Windows list, side by side from the left column, under one dimmed wide row with a disabled "Blocked" button saying so, since the options API has no text row: "Bags and Bank are off while X is loaded: ...", or a row after each when their blockers differ) | `ns.Enabled`, `ns.Switch` (refused in combat; a `reloadOff` module goes off after /reload, and its help says so) |
| Dock windows | `PolestarUIDB.free` | `ns.Docked`, `ns.SetDocked` |
| Set Polestar: UI up again (a button row, first on the Windows tab) | `PolestarUIDB.setupSeen` (the setup version last finished or closed; 0 or nil: never), `setupStep` (the step to carry on at after the setup's reload) | `ns.ShowSetup` (Setup.lua) |
| Sort bags into categories, Bag columns (11-20), Item level on gear, Sell junk at vendors (under Docking) | `PolestarUIDB.bags` (`view` "grid"/"categories", `columns`, `ilvl`, `sellJunk`) | `ns.BagsDB()` (defaults filled), `ns.BagsRefresh()` |
| Dock bags | `PolestarUIDB.bagsFree` (nil: docked) | `ns.BagsDocked`, `ns.SetBagsDocked` (restacks the shown bags; also `/pui bagdock on|off` and the bags' "Unlock bags"/"Lock bags" menu item) |
| Frames look, Plates look, Icons look: Override Polestar's look; Window border, Border (1-4 px), Border colour (the scheme's, class colour, white, black, gold, silver, Polestar's own colour when seeded with one), Accent border (a colour and the accent turn each other off, as in Polestar), Hairlines (0-300%), Window shadow, Shadow strength (0-200%), Background (greyed while following, showing Polestar's) | `PolestarUIDB.hudLook[frames/plates/icons]` (`override`, `border`, `borderSize`, `borderColor`, `ownColor`, `borderAccent`, `hairline`, `shadow`, `shadowStrength`, `ground`); turning the override on first seeds them from Polestar's look (`ns.HUD.Seed`, the small pieces' size at their 2 px cap); a row's reset: Polestar's value now; the toggle's: follow (the values kept) | `ns.HUD.Edge`/`ShadowColor`/`GroundAlpha` read them; every change runs `Theme.Refresh` and refreshes the look rows (Polestar's page re-checks `disabled` only on a SETTING_CHANGED; Settings.lua hooks `W.SetDisabledWhen` to find them). A save with the old `hudOwnGround` becomes an override of every group at Polestar's look and `unitframes.ground`, once, at login |
| Chat look, Damage meter look, Unit frames look (each on its element's tab): Override Polestar's look, then the Frames look's rows (no Starlit band or Accent rim rows: the chat's and the meter's heads are the guide window's plain row, and the unit frames have no band, stars or rim since the B1 look) | `PolestarUIDB.hudLook[chat/damagemeter/unitframes]` (the group keys above; an older save's `band`, `rim` are no longer read); absent or `override` nil (every older save): the element wears the Frames look, that is Polestar's settings or `hudLook.frames` while it overrides, exactly as before. Turning an element's override on seeds it from what it wears then (the Frames override's values while that is on, else Polestar's; Polestar's band and rim), so nothing changes until a row does; a row's reset: that same value now; the toggle's: follow again (the values kept) | `ns.HUD.CHAT`/`METER`/`METER_ICONS`/`UNITS` (`{ group, base = "frames" }`): `H.Own` answers the element's override, else the base's; `H.Band(look)`/`H.Rim(look)` its band and rim, else `Theme.ShowsBand`/`ShowsRim`. Applied live as the group looks are (`Theme.Refresh`) |
| Unit frames: smooth bars, damage trail, fade out of range, Missing health colour (Polestar's colour row with opacity: picker, hex, recents; right-click resets) | `PolestarUIDB.unitframes` (an old `sparkle` is dropped at login: no stars any more; an old `portrait` or `powerText` is still read by every group with no choice of its own); the colour is Polestar's setting `polestarui.missingHealth` in `PolestarDB.settings` (`{r,g,b,a}`, one colour on every frame; nil = the unit's identity tint: class, reaction, muted), as a `kind = "color"` row takes only a Polestar path | the unit frames module's `Option(k)` / `SetOption(k, v)` when it exports them; until then the defaults are copied in `Settings.lua` and a change applies after /reload |
| Nameplate cast bars: Cast bar icon (off), Cast bar height (6-16, 10) | `PolestarUIDB.nameplates` (`castIcon`, `castHeight`; nil: the default) | the nameplates module's `Option(k)` / `SetOption(k, v)`, applied live to every plate |
| Loot feed: Items, Lowest quality (Poor-Epic), Money, Skill-ups, Rows stay (2-20 s), Rows shown (1-10), Grow down, Left side | `PolestarUIDB.lootfeed` (`items`, `minQuality`, `money`, `skills`, `time`, `max`, `growDown`, `left`) | the loot feed module's `Option(k)` / `SetOption(k, v)`, live |
| Keep chat across sessions | `PolestarUICharDB.chatNoHistory` | read by Chat at logout and login |
| Fade chat when idle (on) | `PolestarUIDB.chatFade` (nil or true: on; false: off) | read by Chat's driver each frame (live) |
| Fading (HUD tab): Fade the HUD (on), Idle opacity, Combat opacity (10-100%, 40%) | `PolestarUIDB.hudFade` (false: off), `fadeRest`, `fadeFight` (percent; nil: 40) | `ns.Fader.Update(true)`, live (`docs/fade.md`); the setup page has the same switch |
| Idle opacity (0%; greyed while Fade chat when idle is off) | `PolestarUIDB.chatRest` (0..1; nil: 0) | `ns.modules.chat.SetOption`, live |
| Chat hides (In fights and when idle) | `PolestarUIDB.chatHides` (`never`, `combat`, `idle`, `always`; nil: `idle`) | `ns.modules.chat.SetOption`, live |
| Hide after (10 s; greyed unless Chat hides is In fights and when idle) | `PolestarUIDB.chatIdle` (3..120; nil: 10) | `ns.modules.chat.SetOption`, live (restarts the idle clock) |
| Messages stay (30 s) | `PolestarUIDB.chatLineTime` (3..120; nil: 30; off: the game's 120) | `SetTimeVisible` on every chat window, live |
| Layout tab, Move frames: "Move frames" (a button row), Loot window scale, Loot feed scale and Bags scale (50-200%, per Edit Mode layout; Bags: key `PolestarUIBags`) | the scales in `PolestarUIDB.places[layout][key].scale` (nil: 100%) | `ns.MoveMode` (as `/pui move`), `ns.PlaceScale`/`ns.SetPlaceScale` (live); see [movers.md](movers.md) |
| Layout tab, Move frames: Move frames button in the game menu (on) | `PolestarUIDB.menuMoveFrames` (nil or true: on; false: off) | read by `Modules/GameMenu.lua` each time the game menu opens; see [gamemenu.md](windows/gamemenu.md) |
| Layout tab, Screen layout: "Layout" (Tank, Physical DPS, Caster DPS, Healer, Minimal; starts on the suggested one when none was applied) and "Use layout" (a button row), with the picked layout's wireframe as the tab's pinned preview | the dropdown only picks (starts on `PolestarUIDB.layoutPreset`); the preview draws the pick again at once | `ns.AskLayout` -> `ns.ApplyLayout` and a reload; see [movers.md](movers.md) |
| Unit frames tab, Unit frame places: "Move the unit frames" (a button row), then per group (player, target, target of target, focus, focus target, pet, party, bosses) "Placed by" (Polestar, Edit Mode), its scale (50-200%, per Edit Mode layout, greyed while placed by Edit Mode); then a section per group with its width (60-400), height (16-300) and, but for the targets of target, power bar (0-50% of the height, 0 hides it) | `PolestarUIDB.unitPlacement[group]` (`"editmode"`; nil: Polestar); the scales in `PolestarUIDB.places[layout][key].scale` (keys: the frame names, `PolestarUIPartyFrames`, `PolestarUIBossFrames`); the sizes in `PolestarUIDB.unitSizes[layout][group] = {w, h, share?}` (`h` the whole height, `share` the power line's part of it, 0 to 0.5, nil: automatic; per layout as the scale, a new layout copying the last one's; nil: the compact default; a reset gives that side its default) | the unit frames module's `PIECES`, `Placement(group)` / `SetPlacement(group, v)`, `Size(group)` / `SetSize(group, w, h)`, (nil keeps a side, false its default), `Power(group)` / `SetPower(group, share)` (nil: automatic) (live; in combat after the fight), `ns.PlaceScale`/`ns.SetPlaceScale`; see [unitframes.md](windows/unitframes.md) |
| Unit frames tab, each group's section: Portrait (player, target, focus, pet; off), Health text (Game setting; Value, Value / max, Percent, Value and percent, Off; the party's default Missing health), Power text (the same choices; off) | `PolestarUIDB.unitLooks[group]` (`portrait`, `healthText`, `powerText`: `game`, `value`, `max`, `percent`, `both`, `off`, `missing`; nil: the default; for every layout) | the unit frames module's `Rows(group, true)` (the panel's rows in Move frames too), `Look(group, key)` / `SetLook(group, key, v)`, live |
| Places of the bags, each bag's window, the loot window, the loot feed and the unit frames placed by Polestar | `PolestarUIDB.places[layout][key]` = `{ point, relPoint, x, y, scale? }` (UIParent's units), `PolestarUIDB.placesLayout` / `PolestarUICharDB.placesLayout` (the last layout seen), `placesVersion` (1 once 0.3's `pos` is carried over), `lootSeed` | Movers.lua (`ns.Place`); no settings control but the scales |
| Auction house list sorts | `PolestarUIDB.auctionSorts[context]` (two `{sortOrder, reverseSort}` at most, the last clicked first; nil: the stock defaults) | Auction.lua `sorts(ctx)`, written by the column clicks; no settings control |
| World map: side panel page, full screen | `PolestarUIDB.mapQuests` (`"quests"`, `"legend"`, or nil), `PolestarUIDB.mapFull` (true or nil) | WorldMap.lua `setPanel`/`setFull`, restored at login; no settings control |
| Recently crafted recipes (newest first, per character) | `PolestarUICharDB.recentRecipes` | Crafting.lua `recent()`/`remember(id)`; no settings control |
| Character: folded stat categories | `PolestarUIDB.statsFolded[name]` (true: folded; every character) | Character.lua `folded()`, written by a category head's click; no settings control |
| Character: stats and details drawer put away | `PolestarUIDB.hideStats` (true or nil: shown; every character) | Character.lua `statsShown()`, written by the window menu's "Show stats"/"Show details"; cleared when a row is chosen for the details (CharacterPages.lua `choose`); no settings control |
| Group Finder: last page | `PolestarUIDB.groupFinderPage` (a page key; nil: `"listing"`) | GroupFinder.lua `M.Show`, the page opened when none is asked for; no settings control |
| Collections: last page | `PolestarUIDB.collectionsPage` (a page key; nil: `"mounts"`, or the first page the client lets show) | Collections.lua `pick(key)`, written by `M.Show`; no settings control |

## Layout

Page "Polestar: UI" (key `polestarui`, group `setup`, icon `window`):

- Windows tab: Windows (one toggle per window module, the Baganator skin
  included), Docking.
- HUD tab: HUD (one toggle per module with a `noun`: unit frames, chat,
  tooltips, minimap, bars...), Frames look, Plates look, Nameplate cast bars, Loot feed (Frames: cast bars, the minimap, tooltips, menus, and the unit frames, chat and the damage meter unless they override it on their own tabs; Plates: nameplates and their cast bars).
- Layout tab: Move frames (the button, the game menu button's switch, the loot window's, loot feed's and bags' scale), Screen layout (the preset and its button), with a pinned preview (`spec.preview` on Screen layout, the tab's only one): the picked layout's wireframe (`ns.LayoutWireframe`, LayoutPreview.lua; a plain frame with `:Layout(width)` that sets its own height, as Polestar's page sizes only its width and a frame with no height has no rect (CLIENT.md rule 12); 16:9 across the width up to 480, the layout's name as its caption line; its boxes' frame levels set again on every show, as the grouped page moves the host into its Preview panel after laying it out), drawn again when the dropdown picks another and at each layout of the preview. See "Layout wireframe" below.
- Unit frames tab: Unit frames (their options), Unit frame places, a section per group (its sizes, portrait and texts; labels carry the group, as a search shows only the tab), Unit frames look. Chat tab: Chat (fade, history), Chat look. Damage meter tab: Damage meter look. Their module toggles stay on the HUD tab. Only `toggle`, `slider` and `dropdown` rows: nothing newer than Polestar 0.4.0's options.
- Icons tab: Icons look (action and bag buttons, the micro menu, buffs, the
  cooldown viewer), with a pinned live preview (`spec.preview`): Polestar's
  band (`Polestar.UI.Preview.Band`, there once Polestar_Options draws the
  page; without it a plain frame with `:Layout`) holding two plain Buttons of
  ours (no action, no events, never secure) at their real size, a filled one
  and an empty one (its icon hidden: the empty slot's emblem), painted by the
  action bars' own `ns.ButtonLook.paint` (Modules/ActionBars.lua), so it
  cannot drift from the bars. Every look change runs `Theme.Refresh`, and the
  band's ground is a Polestar painter: it lays the button out and paints it
  again then, and on Polestar's own theme and skin changes.
  Polestar 0.4.0's colour control is keyed to a PolestarDB setting only (no get/set), so the border colour is a dropdown.

The unit frames' own small page (`/pui unitframes`) stays; both write the same
keys.

## Doors

- Each window's "..." menu has "Settings…" (`ns.ShowSettings(key)`) before the
  divider: our page, on the tab holding that module's toggle (`chat`, `damagemeter` and `unitframes`: their own tab). Polestar's
  `JumpTo` finds rows by setting key, and ours have none, so it lands on the
  tab, not the row.
- The floating Bags register with Polestar's Move frames (`Polestar.Movers`)
  when first built (`ns.Float(f, label)`): get and set convert between
  UIParent's units and the window's, and write `PolestarUIDB.pos[name]`, the
  same place our own drag saves.

## Version

Polestar 0.4.0 is the minimum. `ns.PolestarTooOld(Polestar.version)` checks a
plain release number ("0.3.7"; a dev or test build passes): too old, no module
enables, the page is not registered, and login, `/pui <key> on|off` and
opening a window print "Polestar: UI needs Polestar 0.4.0 or newer; update
Polestar."

## Tests

`tests/scenes/settings.lua` (registration, every control's get/set round trip
and reset, each HUD look group following Polestar's or overriding it, the Icons tab's preview built on a stand-in band (`stub.preview`, tests/lua/stub_client.lua) and laid out again on a look change, the Layout tab's wireframe following the dropdown (Minimal's hidden side bars, its in-combat bars fainter), the reload note, the menu item), `settings-looks.lua` (the three element tabs: each override starting from what the element wears, changing that element's textures alone, reset, `ns.ShowSettings(key)` on its tab; a second panel: an old save with only `hudLook.frames.override` worn by all three as before, an element's override seeded from it), `settings-mover.lua` (the Bags
mover's get/set/reset over `PolestarUIDB.pos`), `settings-old.lua` (the
version guard). The preview loads only Polestar's Core and Theme, so
`Polestar.UI` and `Polestar.Movers` are stand-ins there.

## Layout wireframe

`LayoutPreview.lua`: `ns.LayoutWireframe(parent, w, h)` draws a preset as a sketch of the screen (the setup's cards, the Layout tab's preview). It is drawn from the preset's own data (`ns.LayoutPieces(key)`: its Edit Mode `systems` piled up as Edit Mode keeps them, the last place given standing and settings adding up; its `places`; its `sizes`, else `UNIT_SIZE`), so it shows what "Use" writes. Assumed: a 16:9 screen at the layouts' scale (768 / 0.65 = 1182 high, 2101 wide); sizes from `ns.LAYOUT_GEOMETRY` (Layouts.lua) where Layouts.lua lays them out, else a table in the file (action bars from their settings: 45 per button at 100%, padding 2, rows and icon size; cast bar 208 x 20 scaled by Bar Size, hanging 5.5 over its centre; minimap 198, its top `MINIMAP_TOP` down; resource 160 x 15; Essential 360 x 50, Utility 240 x 30, buff icons 300 x 40; swing timers 200 x 15; buffs 340 x 72, debuffs 340 x 40; experience bars 900 x 10; micro menu 250 x 28, bag bar 170 x 28; the raid-style party a row of 5, 500 x 50; the raid 576 x 192). The chat stands on its box (`CHAT`), the loot window mirrors it at the bottom right. Relative anchors resolve to pieces already placed (`MultiBarRight`/`MultiBarLeft`: side bars 4 and 5, `Minimap`, `BuffFrame`); an entry with settings only keeps no place and is not drawn. `VisibleSetting`/`Visibility` "Hidden": left out; "InCombat", the micro menu and bag bar while "on hover only" is on, and the pieces shown only in a group or with something to show (party, boss column, raid, loot feed, the second experience bar): fainter. Left out on purpose: the pet, stance and possess bars (some classes only), the tracked buff bars (empty until set up), the tooltip's place, Polestar's guide window and trackers, and the raid frames outside a preset whose party is raid-style (Healer; elsewhere they stand where the party does, which they replace). Tones (palette names): `accent` you and your target, `link` the other unit frames and the group's, `textMuted` the bars, `skipped` chat and loot, `success` the minimap and auras, `manual` the middle column (cooldowns, cast bar, resource, swing timers); a box is a 30% fill and a 1-pixel edge (`ns.Crisp`), its label ("Chat", "Loot", "Map", "Bars", "You", "Target", "Focus") only where it fits. Pure arithmetic, no OnUpdate: drawn once per `SetPreset`, its boxes kept for the next; a theme change draws it again (`W.Painter`).

## Setup page

`Setup.lua`: `PolestarUISetup`, a stepped setup on the compact grid (`ns.Compact`; no sidebar, not docked, no "..." menu) centred, 660 wide. Its steps are top tabs (`ns.TopNav`, labels "1 Layout" to "6 Finish", a `success` check glyph on each step done: left with Next, its action taken, or passed before a reload), any one clickable; the footer: "All settings…" on the left, Back and Next (primary) on the right, Finish on the last step ("Finish and reload" once a `reloadOff` module that had started is off; Finish clears `setupStep`, marks it seen and reloads or closes). 1 Layout: a card per `ns.LAYOUTS` preset, three to a row and the last two centred under them: its wireframe (`ns.LayoutWireframe`, 16:9, as wide as three fit across the body, cut down to fit the step's room rather than scroll), under it its name and a Use button (`ns.AskLayout(key, applied)`), the short line of what it gives (`PICK`) in the card's tooltip; the `ns.SuggestedLayout()` one tagged "Suggested for you" under its name, with the primary button; then "Keep my current layout" (a row, goes on). Test hooks: `f.psLayout[key]` (the Use button), `f.psChoice[key]` (`{button, name, tag, thumb, tip, card}`), `f.psSuggested`, `f.psKeepLayout`. 2 Game settings: one line per `ns.GAME_CVARS` entry the client has, Apply (`ns.ApplyGameSettings`, live). 3 Chat: the Chat and Loot feed switches and the loot window offer (a modal, `MakeLootWindow`, a reload). 4 Windows and 5 HUD: one `W.Switch` per module (`ns.ModuleTab`; chat and lootfeed on step 3) with its label (`ns.LABELS`) and help (`ns.ModuleHelp`), blocked modules greyed; the HUD step adds Fading (Fade the HUD, hover-only bars). 6 Finish: Dock windows, then a summary (layout, game settings, loot window, how many windows and HUD parts are Polestar's, a reload note) and where to change it later (/pui, /pui setup). Switches go through `ns.SetModule(key, v, true)` (no chat line); a switch waiting for a reload is not reloaded per step: Finish offers it, or a layout or loot window reload applies it. Resume: before a reload the setup asks for, `PolestarUIDB.setupStep` is stored (a layout: 2; the loot window: 4); at login a stored step opens the setup there after the same waits as a first run, the steps before it checked; opening takes it (a setup closed half way does not come back unasked; `/pui setup` carries on at the step it was closed on in that session, else step 1). It is due while `setupSeen` is below `ns.SETUP_VERSION` (a fresh install, which starts at 0; an account from before the setup, with none; a release that bumped the version) or a `setupStep` is stored, and opens 4 s after login unless in combat, Polestar's Welcome is busy, What's new or the clash prompt shows (it retries on `PLAYER_REGEN_ENABLED`, `WELCOME_CLOSED`, `WHATSNEW_CLOSED`, the clash body's OnHide); never under the gamepad UI. Finish, and closing it (the close button, Escape, "All settings…"; not a hidden parent, as Alt+Z), set `setupSeen` to the version; opening does not, so a setup a reload or logout cut off before either is due again. Scenes: `setup` (fresh, the tabs, Next/Back, the layout cards and each one's wireframe, the last step's summary and Finish and reload, an old account, an older version due, the current one not, and `/pui setup`), `setup-resume` (carried on at Game settings after a layout, the chat step's loot window storing step 4, carried on at Windows), `setup-waits` (combat, the Welcome, a resume in combat), `setup-layouts` (a layout from the setup, step 2 stored).
