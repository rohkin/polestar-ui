#### Damage meter (`DamageMeter`, `DamageMeterSessionWindow1`..`3`) — Risk: medium

The game's own damage meter (Blizzard_DamageMeter, loaded on Forever),
restyled in place and never rebuilt (`Modules/DamageMeter.lua`), in the
HUD's look as the guide window (the player's pick, 2026-12-16: "this doesn't look like the guide window at all"): our HUD ground and hairline, a plain head (gold glyphs, a gold session letter, the guide's divider under it, no band or rim), plain text, each entry the guide's progress line (or slim bars), in the
theme's accent or class colours, Polestar's faces, outlined, the session
letter on an accent chip.

**Why restyled, not replaced.** `DamageMeter` is an Edit Mode system
(`EditModeDamageMeterSystemTemplate`) and window 1 is anchored to it
(`SetupSessionWindow`: `TOPLEFT`, `BOTTOMRIGHT`), so Edit Mode places and
sizes it (rule 17). The session data (`C_DamageMeter.GetCombatSession*`) is
`SecretWhenInCombat`: an addon may call it in combat (`SecretArguments =
"AllowedWhenUntainted"` only bars passing secrets in) and gets the sources in
the game's order with secret names and amounts, which it can show (text,
`StatusBar:SetValue`, `AbbreviateNumbers`; Details does, `UpdateBarApocalypseWow`)
but never sort, filter or sum (rule 3); checked in game 2026-12-16 (the call
works in combat, `maxAmount` secret). A meter of ours was offered and the
player kept the game's: every row, number, menu, the breakdown, the saved
windows and every setting stay the game's, laid out on our grid (below).

**Rows** (`PolestarUIDB.damagemeter.rows`, the damage meter tab's "Rows";
`M.Option`/`M.SetOption`): "lines" (the default, the player's pick):
each entry's name and amount plain 4 in from the bar's ends (`ROW_PAD`),
3.5 above its middle, over the guide window's progress line along the bar's
foot, 4 in from its sides (3 high, `LINE_H`; the track in the progress wash at 18%, the fill in the row's
colour at 80% lit 30% of the way to white at its end, as the experience
bar's line). The line is a StatusBar of ours under the game's bar (the
game's fill cannot be inset in proportion by anchors), fed the entry's own
`GetMaxStatusValue`/`GetStatusValue` (what the game's `UpdateStatusBar`
passes; secret in combat, which a StatusBar takes) each frame by the driver.
"bars": the slim bars below, the texts 4 in on the bar (`ROW_TEXT`), so on
the same 9-in column. With the game's default Bar Height (20) the line sits 4 under the texts;
a taller Bar Height in Edit Mode gives the rows more room.

**Layout takeover** (the player's pick, 2026-12-16: the meter "looks like a
mess, scraped together"; measured in game: the template hangs the header
buttons 3 to 5 under the top, the timer 1 in from the edge, the list 5 in on
the left and 1 on the right). No frame of the meter moves (rule 17): the
buttons keep their click boxes where the template puts them. What moves are
its font strings (regions) and our own textures, onto one grid: the header's
middle line (16 under its top) for every text and glyph; left, the timer
`HEAD_PAD` (9) in (in line with the rows' names: the bar 5 in, the name 4 more), the type chevron centred 12.5 right of the timer's end (the
dropdown's 25-wide box hangs there), the title 4 after it; right, the
session letter, the settings and minimize glyphs 8 apart, the last ending 9 in (the rows' values),
each offset (`dx`, `dy`) from its button's centre by constants from the
template's anchors; each hover a square 4 round its glyph. Rows: the bars
stay where the game lays them (5 in from each side); the name 4 in from the
bar's left and the value 4 in from its right, so names line up under the timer
and values under the minimize glyph. The game
lays a row's texts again only in `UpdateStyle` (from `SetStyle`,
`SetShowBarIcons`, `SetSuppressIcon`): the row's `style`, `showBarIcons` and
`suppressIcon` (read) say when to lay ours again; the Thin style (name over a
thin bar) keeps the game's layout. Off: every anchor back as the template and
the Default style set it. Slim bars (the player's pick of three mock-ups):
the bar 1 in from the game's fill's top and bottom (`ROW_INSET`; with the
game's Bar Spacing, the gap between rows), the game's fill faded (its colour
comes by `SetVertexColor(r, g, b)`, which keeps the alpha: checked in game),
a faint track in the progress wash (`TRACK`, 8%).

**How.** Nothing else of the meter is moved, sized, shown, hidden or hooked, and no
key is written on it; no ScrollBox, Menu or EventRegistry callback is
registered on its objects (its menus are reached by tag, `Menu.ModifyMenu`, as
the chat's; `ScrollUtil.AddAcquiredFrameCallback` would run our
code inside the stock code that handles the secret data). A driver of ours
(`OnUpdate`, doing nothing while `DamageMeter` is hidden) finds the windows by
name each frame and dresses what it meets: windows 2+ appear when the player
opens them and rows as sources appear (pooled: a row is dressed once, its art
faded again each frame). Our art is textures made on the stock frames
(widget calls), kept in weak tables.

**Parts:**
| Stock part | Ours | How | Gotcha |
|---|---|---|---|
| `Header` (atlas) | faded; a rule under the header strip in the guide window's divider (`Theme.Wash("divider")`); no window head (band, rim) whatever Polestar's settings: the guide window has none, its head a plain row of gold glyphs | `SetAlpha(0)` (the game never writes its alpha) | the shadow is the ground's (`H.Ground`) |
| `MinimizeContainer.Background` (alpha written by the game: Background Transparency) | emptied; our HUD ground (`H.Ground`) on the container at that alpha times the HUD's Background opacity (`H.GroundAlpha`) | `SetTexture(nil)` (given back with `SetAtlas("damagemeters-background")`); its `GetAlpha()` read each frame | rule 15's chat lesson: never faded, so its alpha stays live. On the container, as the game's: minimized, it hides with it and only the header's texts stay |
| `SessionTimer`, `SessionName` (the session letter: "C", "O", a number), `TypeName`, `NotActive` | Polestar's faces, plain (no outline, as the guide window's text on its ground: `H.Face(..., true)`), at the game's size, in theme colours: the type label a title (`heading`, `text`, one size up: with the game's face, a single weight, `heading` and `label` are the same font, so only size marks it), the timer `number` in `textDim`, the session letter a gold label (`label`, `accent`, as the guide's nav labels), `NotActive` `label` in `textMuted` (the game's colour kept and put back when off); face, size and colour checked each frame and set again if anything changed them | `H.Face`, `SetTextColor`; each frame the font is checked against ours and set again if anything changed it | never read (the timer is secret-derived). Nothing in the source sets their font again (the session dropdown's template restyles its own `Text`, not `SessionName`); the check is a guard |
| `MinimizeButton` (normal, pushed, highlight atlases; `SetMinimized` swaps them) | faded; our `chevron-up` glyph (`chevron-down` while minimized, read from the container's `IsShown`), a hover wash | `SetAlpha(0)` on the three textures; ours on the button: a glyph (`ARTWORK` 7, `icon` token) and a `HIGHLIGHT`-layer wash, which the client shows on mouse-over (no script) | `SetAtlas` keeps the alpha, so faded once |
| `SettingsDropdown` (its `Icon` atlas per state) | faded; our `gear` glyph, a hover wash | as above | |
| `SessionDropdown` (`WowStyle2DropdownTemplate`: `Background` per state, the hover `Arrow`) | faded (its template has no other texture: `Text`, unused here, and a hidden `ResetButton`); the letter alone, a gold label (the chip's pill went with the guide look), no hover wash. The letter is the game's `GetDamageMeterSessionShortName`: "C" (Current), "O" (Overall) or a past fight's session number; never read | as above | |
| `DamageMeterTypeDropdown` (`WowStyle1ArrowDropdownTemplate`: `Arrow` per state) | faded; our `chevron-down` glyph on the arrow's centre, a hover wash | as above | |
| Their menus (Blizzard_Menu, tags `MENU_DAMAGE_METER_WINDOW_TRACKED_TYPE` with its category submenus, `MENU_DAMAGE_METER_SESSIONS`, `MENU_DAMAGE_METER_WINDOW_SETTINGS`) | the style's ground faded; Polestar's window ground (`Theme.GroundAlpha`) and a hairline | `Menu.ModifyMenu(tag)`, then the root's `AddMenuAcquiredCallback`; ours on a frame of our own on the menu (`ns.MenuLook`), hidden with it; the fade reset by the pool when it closes (rule 15, as Chat.lua's menus) | the type and settings menus are MenuStyle1 (items 8 from the top, 15 from the foot: ours ends 7 above it); the session menu MenuStyle2 (even). A callback cannot be removed: switched off, it does nothing |
| Their items: radios and checkboxes (`leftTexture1`, `leftTexture2` when selected), submenu arrows (`arrow`), the hover (`highlight`), dividers | radio: our `skin-ring` in `textMuted`, the `accent` `circle` dot when selected; checkbox: a muted box, the `accent` `check` when ticked; submenu: our `chevron-right` in `icon`; hover: our wash; divider: a `border` hairline | in the same `ModifyMenu` callback, `AddInitializer(itemLook)` on every element description (submenus too): it runs after the game's initializers built the item; the game's pieces faded (`SetAlpha(0)`), ours pieces of the menu's frame (`ns.MenuPiece`, under the items, anchored to the game's pieces; never the item's `AttachTexture`, rule 15); the highlight, whose alpha the game writes on enter (1, or 0.4 disabled), recoloured in place (`SetColorTexture` with the wash, `BLEND`) | on close the compositor sets every attachment to its defaults (`SetToDefaults`) and frees it, so a pooled item another menu gets is the game's. Only pieces the item's description says were made are touched (`IsRadio`, `IsCheckbox`, `CanOpenSubmenu`; a non-button item's one texture is its divider), read by index (the compositor's table for this use). The items' text stays the game's font |
| `ScrollBar` | the game's | untouched | optional, left: its thumb and arrows swap many atlases by state and the game animates its alpha |
| `ResizeButton` (alpha 0 till the game fades it in on mouse-over) | its three textures faded; our `resize` grip in the container's corner, no wash | as the buttons | |
| Entry `StatusBar` fill (tinted by the game each update) | faded; a slim bar of ours over it (1 in from its top and bottom), white with a horizontal gradient (lit toward its end) | a texture on the `StatusBar` (`ARTWORK` 7, under the game's `OVERLAY` texts) anchored to the game's fill texture's corners | no value or geometry read (rule 3) |
| Entry `Background`, `BackgroundEdge` (atlas set again by `UpdateStyle`, alpha 1 by `UpdateBackground` on every acquire) | faded each frame; a track of ours (progress wash at 8%, the bar's inset) | `SetAlpha(0)` | a newly acquired row may show the game's art for one frame |
| `Name`, `Value` | `label`, `number` faces, outlined; Text Size (`SetTextScale`) still applies; on the bar's grid (above) | `H.Face`; `SetPoint` on the font strings | never read (secret in combat) |
| `Icon.Icon` (spec icon, secret; or a class atlas) | the game's, with a 1px `border` hairline | four textures on the `Icon` frame | the icon is 24 high in a row of Bar Height: below 24 the row clips it, hairline too (as stock) |
| `LocalPlayerEntry` (the pinned player row) | dressed as any row | | decision 2: no mark of its own |
| `SourceWindow` (the breakdown, HIGH strata) | its `Background` (a plain atlas) faded; our ground at 0.94; its spell rows dressed | `SetAlpha(0)` | |

**Colours.** The fill is the theme's accent; with the meter's own Show
Class Color (each row's `isClassColorDesired`, written by the game), a
player's class colour from the row's `classFilename` (NeverSecret in
`DamageMeterDocumentation.lua`; guarded with `ns.Clean` all the same). A
creature has no class: the accent. Either is mixed into the scheme's
`bg`, 35% at the bar's start to 70% at its end (`FILL_LO`, `FILL_HI`: lit
toward its end, as the guide line's fill), so the white names read on a light colour (the priest's
white, a gold accent); mixed, not faded, as ours must stay opaque over the
game's fill under it. The game's ally and enemy tints are not kept.

**Edit Mode.** Window 1 hangs on the system: position, Frame Width and
Height, Bar Height, Padding, Style (every style gets our flat bars on the
game's geometry: Thin, Bordered), Numbers, Show Spec Icon, Text Size,
Visibility and Transparency (the windows' alpha, inherited) are the game's,
and ours follows by anchors and the per-frame driver. Background Transparency
is copied (times the HUD's Background opacity). Windows 2+ are the player's:
the game's drag, resize, lock and minimize; ours never moves them.

**Combat.** Nothing is protected; rows acquired mid-fight are dressed (plain
frames). Never called: `C_DamageMeter.*`. Never read: a row's `value`,
`sourceName`, `specIconID` or any text.

**Switch:** `/pui damagemeter on|off`, live (not in combat): off gives back
the header art, the ground's atlas (at the alpha the game wrote), the rows'
art and the game's faces and buttons' art, and hides ours; menus opened after are the game's. No window, so no "..." menu. Off by
default with the gamepad UI.

**Not covered yet:** the scroll bar; the menu items' text (the game's font).

**One centre line.** The game's header pieces are not centred alike
(`DamageMeterSessionWindow.xml`, under the 32-high header's top): the
minimize button 14.5, the settings button 16.5, the session button 13.5,
the timer from 9 down. They stay where the game puts them (rule 17); the
texts are laid on the header's middle (16) and our glyphs offset onto it by
constants from the template's anchors (`dx`, `dy` in `BUTTONS`; the layout
takeover above). Checked in game: see the in-game check list.

**An empty list (seen in the client).** One player's meter showed its header
and a live timer but no rows, while `GetCombatSessionFromType(1, 0)` held a
source. From the stock source: the timer is on the window itself, while the
rows, ground and `NotActive` live in `MinimizeContainer`, which
`SetMinimized` hides; the rows' ScrollBox runs from 34 under the window's top
to 6 above its foot, so a window under about 60 high has no room for one; a
row is Bar Height high (`SetElementExtent`, `SetHeight`), and Edit Mode's
`GetSettingValue` answers 0 before the system is initialized and the raw
stored value when a setting has no display value (the preset stores Bar
Height 1, Frame Height 20, Text Size 5, each meaning 16, 140 and 100%). Ours
cannot cause it (nothing of ours sizes, shows or feeds the list) and cannot
mend it without moving the game's rows; the in-game check is in the
module's report.

**Tests:** `tests/lua/stub_damagemeter.lua` (the system, window 1 on it and
player windows on UIParent, the header, dropdowns, container, ScrollBox of
pooled rows, the pinned row, the breakdown; rows laid out per Style with the
game's atlases and alphas set again on each acquire; Edit Mode's settings and
sample session; secret data in combat), every frame and region guarded.
Scenes: `damagemeter-head` (the guide head: no band or rim whatever Polestar's settings, the divider rule, gold glyphs, the plain gold session letter, off), `damagemeter`, `damagemeter-classcolour`, `damagemeter-combat`,
`damagemeter-editmode`, `damagemeter-styles` (Thin, Bordered),
`damagemeter-window2` (a player's window, a breakdown, window 1 minimized:
the expand glyph), `damagemeter-menus` (the type menu, MenuStyle1, then
another menu on the pooled frame is the game's; the session menu,
MenuStyle2), `damagemeter-off` (buttons and menus back).

**Live checks (not in the preview):** that a dropdown's faded art stays faded
through hover, press and an open menu (the game only calls `SetAtlas`); the
hover wash on each button; the type menu's category submenus restyled too;
that our ground on the container draws
under the header's texts and buttons (the container is `useParentLevel`);
the one-frame flash of a newly acquired row's art; the icon hairline at Bar
Height under 24; the breakdown's ground; that a Bordered row's art (a frame
round the bar, offset 6 and 7) is fully covered by fading it. The session letter on the header's middle (offset from its button by the header grid's dx, dy) and a session number ("12") clear of the gear; the lines' and slim bars' colours on the in-game accent and class colours.

## Its own look

The windows' grounds, edges, heads and shadows, the header seam, the row tracks, the row icons' hairlines (`H.METER_ICONS`: 2 px at most while following) and the breakdown's ground are painted in the meter's look (`H.METER`, HUD.lua); its own tab on our settings page (`ns.ShowSettings("damagemeter")`) holds "Damage meter look": off (the default), the Frames look (Polestar's Frames settings, or the Frames override); on (`PolestarUIDB.hudLook.damagemeter.override`), its own border, shadow and ground (no band or rim rows: the meter has no head), started from what it wore (`H.Seed`), changed live (`Theme.Refresh`). Scene: `settings-looks`. The meter's menus keep the shared Frames look (`ns.MenuLook`).
