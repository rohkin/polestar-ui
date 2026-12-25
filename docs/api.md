# API (`ns` = `PolestarUI`)

Do not read whole: `grep -n "ns.TopNav" docs/api.md` (or `"H.Bar("`) lands on the entry, under its source file's heading. A new export gets its line here (`tests/docs.test.js` checks `Core/`).

## Core/Modules.lua

- `ns.Module(key, m)`: registers `{Enable, Show, stock, reloadOff, Apply, noun, noStock, defaultOff, blockedBy, micro}` (`noStock`: no game counterpart, its switch says on/off (the loot feed); `defaultOff`: on only once chosen, Bags beside Baganator; `blockedBy`: another addon's name, set in `ns.AfterLogin`: off whatever was saved and cannot switch on, Bags/Bank beside Bagnon; `micro`: the micro button `ns.Doors` was given, set by it; `Repaint`: draws its open window again after a look or scheme switch, for parts its refresh colours from the palette: Core's one `Theme.OnChanged` listener (full refreshes, through `ns.AfterCombat`) calls it while `m.psFrame` shows); key is its `/pui` name.
- `ns.AfterLogin(fn)`: runs `fn` at PLAYER_LOGIN before modules enable (now if past); an `Addons/*` file wraps its body in it, to detect its addon late.
- `ns.AfterCombat(fn, key?)`: `fn()` now out of combat, else on PLAYER_REGEN_ENABLED in queued order; a `key` replaces its earlier queued call.
- `ns.CLASHES` (`{addon, keys...}`): other addons drawing what a module draws; at login one dialog (`ns.AskClashes`) asks whose to keep for the undecided pairs of a module that is on, kept in `PolestarUIDB.clashes["addon:key"]`; theirs switches ours off. Our blocked calls (ADDON_ACTION_BLOCKED/FORBIDDEN) print one line per function.
- `ns.Enabled(key)`: module on (saved choice, else on unless gamepad UI). `ns.Show(key, ...)`: calls `m.Show`.
- `ns.Say(msg)`: a chat line prefixed "Polestar: UI".
- `ns.TooltipHint(text)`: textMuted hint line ending the shown tooltip.
- `ns.modules` / `ns.order`: the registered modules by key, and their keys in registration order (both filled by `ns.Module`).
- `ns.PolestarTooOld(v)`: true for a plain release number below 0.4.0 (a dev or test build passes); `ns.tooOld`: that for the running Polestar, also set while an old `Polestar_UI` folder loads (no module starts; `ns.Show`/`ns.Switch` print `ns.NEEDS`, the chat line saying why).
- `ns.Blocked(key)`: true while another addon blocks the module (`blockedBy`), and says why in chat.
- `ns.fresh`: set at login, true with no PolestarUIDB yet (a first install).
- `ns.Clashes()`: the undecided `ns.CLASHES` pairs as rows `{keys, addons}`; `ns.clashBody`: the shown clash dialog's body.
- `ns.LiftPopups()`: Polestar's pop-ups (dialog, settings tooltip, size panels) onto UIParent while Polestar is hidden, back onto its layer when shown; runs by itself (login, `W.Modal`/`W.Tip`, POLESTAR_HIDDEN).

## Core/Shell.lua

- `ns.Shell(name, opts)`: `W.Shell` for our windows, on the Menu scale (`ui.menuScale` at `W.SETTINGS_SCALE_BASE`, as Polestar draws its settings window; its header slider labelled "Menu scale"); every window is made with it.
- `ns.WindowTitle(f, text)`: `f.psTitle`, the name a game-art look (GameSkins: Forever, Blizzard, Classic) writes in its title bar (else "Polestar"); repaints the window when it changes. A window of ours not made through `ns.WindowMenu`/`ns.Float` sets `f.psTitle` before its first `Theme.Skin` (Bank, Loot, chat copy) or calls this (Setup).
- `ns.Plain(f, left?)`: a shell made with `sidebar = 0` loses its sidebar and Polestar's emblem; `f.Main` hangs off the window, `left` past its edge (a rail's width).
- `ns.Footer(f, left, right)`: `W.ShellFooter` with every reused footer button back on at full alpha; use it, never `W.ShellFooter`, then grey your own with `ns.SetEnabled`.
- `ns.Compact(f)` (after `ns.WindowMenu`): the compact grid: 60 band (Display title, one-line subtitle), 36 tabs (skin's if less), 44 footer, pad `f.psPad` (24; skin's pad less 8: lay content out by it, not `W.SHELL.pad`); band art re-cropped; post-hooks on `W.ShellTabs/ShellFooter/ShellBody` keep `f.BodyWidth`, `f.psViewH` and the tabs/footer on it.
- `ns.SearchInFilter(f, menu?)` / `ns.FilterMenu(f, items, opts?)`: `f.Search` lives in `f.psFilter`'s dropdown (made unless the window has one); `menu(button)` opens it through `ns.FilterMenu` (the filter rows under the box; default the search alone); call before `ns.TopNav`; light the button with `or query ~= ""`.
- `ns.FilterLook(b)`: the tab row's filter button as a bare glyph in the tab labels' colour, accent while `W.SetIconState(b, true)` or its menu is open; applied by `ns.SearchInFilter`/`ns.TopNav`, call it on a filter button a window makes itself (never `Theme.Skin(b, "editbox")`).
- `ns.GameMenu(owner, generator, show)`: a game menu (Blizzard_Menu generator, its tag's `Menu.ModifyMenu` entries too) read into Polestar menu rows; titles headings, checks checked rows, a submenu a "…" row flying out beside it (Polestar 0.5.0 `item.flyout`; one level: deeper, a click on the row, or before 0.5.0, opened in place with Back first); a click `Pick`s the entry and follows its `MenuResponse` (a check in a flyout shows it again); `show(items, depth)` shows a level (`ns.FilterMenu` or `W.ShowMenu`) and returns the menu.
- `ns.TopNav(f, items, active, onSelect)`: page nav as top tabs, no sidebar (`ns.Plain`); items `{key, label, icon (game texture), glyph (Polestar glyph, `glyphColor`), count, dot, locked, tip}` (locked: receding, click ignored, `tip` in its tooltip); `f.Search` and `f.psFilter` (make it on `f.TabRow` before) at the tab row's right end; `active` nil marks none.
- `ns.GameRail(win, items, active, onSelect, opts?)`: `W.ShellRail` with each item's game icon (`icon`, 24px, untinted, cropped), then `ns.Plain` off the rail when the sidebar is hidden (Professions, Character); `opts.slim`: a 48px icon-only rail, labels in tooltips.
- `ns.Flyout(f, name, width)`: window-skinned panel flush on `f`'s right edge; caller hides it and calls `ns.DockFlyout`.
- `ns.StatStrip(parent)`: a summary strip of count tiles, as Polestar's Characters page; `strip.Paint(values, width)`, `values = {{number, caption, colorToken?}, ...}`; `ns.STRIP_H` (58) tall, lay what follows `ns.STRIP_H + ns.STRIP_GAP` (8) under its top.

## Core/Widgets.lua

- `ns.GameIcon(parent, layer)`: texture cropped of the client's icon border.
- `ns.Crisp(...)`: each texture (or list: a `Theme.Border` / `ns.Hairlines` set) off the pixel grid (`SetSnapToPixelGrid(false)`, `SetTexelSnappingBias(0)`); returns the first. Every 1-pixel edge of ours, once when made (CLIENT.md rule 21): `ns.ItemWell`, `ns.Hairlines`, `ns.Crisp(Theme.Border(...))`, `ns.Crisp(W.Divider(...))`.
- `ns.ItemWell(parent, size, kind?, template?, name?)`: inset icon well; returns `well, icon` (`well.Icon`).
- `ns.WellBorder(w, r?, g?, b?, a?, layer?)`: a well's border, kept and laid again after every paint of it (its `psAfterPaint`: a look switch's inset painter hides or redraws `Theme.Border`); `r` nil the border wash, a string a palette colour (`a` its alpha, else 1), else r, g, b, a. Every border on a well goes through it, never `Theme.Border` directly.
- `ns.PaintItem(w, it)`: `it = {icon, quality, count, desat, unusable}` (nil empties); quality border from uncommon up.
- `ns.ItemGrid(parent, cols, size, gap)`: frame; `grid.Layout(n)` shows n wells, returns them, fits height; `grid.Shape(cols, size)`: another shape for the next Layout.
- `ns.Rule(f, rel, top?)`: the guide window's 1px divider across `f` at `rel`'s foot (or top), repainted with the theme (the Bags' and Bank's plain heads, rows, footers).
- `ns.QualityRGB(q)`: item quality as r,g,b or nil.
- `ns.SubjectBlock(f)`: sidebar head replacing Polestar's lockup; returns `{icon, name, line}` (no window uses it now: only the core-npc scene).
- `ns.Coins(copper)`: coins as plain text ("1,234g 2s 3c", `Polestar.CoinSymbols`, `Polestar.Thousands`) for labels and dialogs.
- `ns.Money(parent)` / `ns.SetMoney(m, copper, colorToken?)`: coin line as `GetMoneyString` writes it.
- `ns.TextField(parent, w, letters?)`: one-line edit box (Enter and Escape leave it).
- `ns.SetEnabled(button, on, why?)`: enable and fade to 45% as Polestar does; `why`, the reason a disabled one shows in its tooltip. A `W.Switch` too (through `W.SetDisabledWhen`; `why` is its tooltip while off). A disabled primary button wears the secondary look (`psDimPrimary`) until enabled again.
- `ns.Pickup(fn, ...)`: `fn(...)` unless a spell waits for its item (`SpellIsTargeting`); every bag, bank or window-slot pickup goes through it. No combat block.
- `ns.MoneyInput(parent, onChange(copper))`: g/s/c fields; `m.Set(copper)`.
- `ns.Stepper(parent, {get, set, max})`: -, count, +, Max; `set(n)` runs on each typed digit too (kept within 1 and `max()`, the typed text left alone), so it must be cheap; caller calls `s.Paint()` after its own changes.
- `ns.ModalWith(spec, body)`: `W.Modal(spec)` with our frame (stepper, input) under its text. `ns.CloseModal(spec)`: closes Polestar's dialog while it still shows `spec` (a window's own dialog, from its OnHide).
- `ns.MenuScale()`: Polestar's Menu scale as our windows wear it (its 0.4.3 `W.ScaleSetting` and `W.SETTINGS_SCALE_BASE`, else the setting itself).
- `ns.NameFont(fs)`: puts a string on the font family of its Polestar font (Latin Polestar's, Cyrillic/Hangul/Chinese the client's; the engine picks per glyph, no text read); follows every Polestar repaint (post-hook on `SetFont`); false without font families. `ns.NameText(fs, role, text)`: a player name through it, else the old scan. `ns.FontFamily(path, size, flags)`: the cached family.
- `ns.PlayerText(fn)`: the player's name (`UnitName`, `UnitPVPName`) as last read out of combat.
- `ns.UnitNameText(unit)`: format and args for `SetFormattedText`: the name with Forever's surname (`UnitName`'s second value, joined by `CHARACTERNAME_SURNAME_SEPARATOR`; the player's dropped while `C_PlayerInfo.ShouldDisplaySurname()` is false); takes secrets.
- `ns.UnitFullName(unit)`: the same as one string (`ns.PlayerText(ns.UnitFullName)` for the player); a secret part gives a secret value back.
- `ns.ClassText(token, text)`: `text` in its class colour (`RAID_CLASS_COLORS[token]`) lifted by `Theme.Legible`, as a `|cff..|r` string; plain for no or a secret token.
- `ns.Clean(v)`: nil if secret (combat). `ns.Num(v)`: 0 if secret. `ns.GridCell(list)`: smallest grid step of positions (sorts the list).

## Core/NpcWidgets.lua

- `ns.QuestRewards(parent, {x, width, tip, click, selected?})`: pooled text and reward tiles shared by Quest dialog and quest log; `c.Begin(y)`, `c.text/head/pair/tile`, `c.money(label, copper, color?)` (coins, `ns.Money`), `c.Rewards(id, d)` (`d.chooseItems`: "Choose your reward:" on the complete step), `c.End()`, `c.y`.
- `ns.NpcPortrait(f)`: the NPC portrait well and title in a shell band; returns `paint(unit)`. Shared by Gossip and Quest dialog.
- `ns.FriendshipBar(parent)`: friendship NPC standing (icon, rank, Skill Bar, tooltip); `b.Paint()` shows or hides it. Shared by Gossip and Quest dialog.

## Core/Restyle.lua

- `ns.FadeNine(holder, a)`: the NineSlice pieces keyed on `holder` at alpha `a`.
- `ns.Hairlines(f, rel, make?)`: four hairline textures on `f` round `rel` (top, bottom, left, right; `make()` supplies them); `ns.PaintHairlines(e, on, r, g, b, a, n?)` shows, colours and sizes them to n pixels (default 1), the first pixel inside, the rest outward, as Theme.Border lays a window's (the sides between the top and the bottom; hairlines not made by `ns.Hairlines` are sized only).
- `ns.ModelShade(holder, layer?)`: the Model Well backdrop (Character, Collections): `glow` texture in `shade` at 60% over `holder`, no border.
- `ns.PaintGround(fill, on, k?)`: `bg` at the Frames look's ground (`H.GroundAlpha(H.FRAMES)`) times `k` (0.85 = the tooltip look). Tooltips', Chat's and menus' edges are the Frames look's too (`H.PaintEdge(e, on, H.FRAMES)`), repainted on `Theme.OnChanged`.
- `ns.MenuLook(menu, foot?)`: a game menu (Blizzard_Menu) in our look, from a tag's `AddMenuAcquiredCallback` (Chat, Minimap): its style's ground faded, ours on a frame of ours on the menu, hidden with it, ground and edge in the Frames look; `ns.MenuPiece(menu)`: a texture on it. Never the menu's or an item's `AttachTexture` (taints the menu, CLIENT.md rule 15).

## Core/Doors.lua

- `ns.Doors(module, Name, {BINDING = fn}, microButton, onMicro)`: override-binding clicks plus a secure button over the micro button (shift-click = stock window).
- `ns.Interaction(key, types, o)`: NPC window takes the interaction; `o = {frame, close, internal = {events}, bags, events = {show, hide}}` (events: fallback open/close on game events, once even if both fire); call from Enable; does nothing without the interaction manager (preview scenes without NPC stubs).
- `ns.OpenBags(f)` / `ns.CloseBags(f)`: the bags an NPC window opens and closes with it (`o.bags`), `f` the opener: Polestar's Bags while on, else `OpenAllBags`/`CloseAllBags`.
- `ns.Overlay(name, o)`: one secure button over a hovered target; `o = {enter, pickup, attrs, stale?, setup?}`; returns `place(t)`.
- `ns.BindKeys()`: sets the doors' override bindings again for the modules that are on (after a fight if in one); `ns.Switch` calls it.

## Core/Dock.lua

- `ns.Dock(f)`: lays the window out as the stock panel manager does (the default); `ns.Docked()`, `ns.SetDocked(on)`, `ns.Relayout()`.
- `ns.Float(f, label?, enabled?, scaleKey?)`: a window that is no UI panel (Bags): never docked, first where the stock bags open, draggable, its place through `ns.Place` (dragged), `label` its title unless set, `scaleKey` the place scale its box's panel sets; returns `place()`.
- `ns.DockFlyout(f, fly)`: a flyout outside a docked window's right edge counts in its width; with the window one window: one outer border and shadow, a 1 px divider at the seam.
- `ns.BagsDocked()` / `ns.SetBagsDocked(on)`: the bag windows stacked where the game's open (the default; `PolestarUIDB.bagsFree` off), or free and draggable; `/pui bagdock on|off`.
- `ns.OffLayer(f)`: moves a shell of ours off Polestar's layer onto UIParent, so hiding Polestar keeps it; for a window neither docked nor floating (`ns.Dock`/`ns.Float` do it themselves).

## Core/WindowMenu.lua

- `ns.Switch(key, on, quiet?)`: window Polestar's or the game's, live (not in combat); `reloadOff` modules wait for /reload; `quiet`: no chat line. `ns.SetModule(key, v, quiet?)` (Settings.lua): as a settings toggle (nil: back to the default); `ns.ModuleHelp(key)`, `ns.ModuleTab(key)` ("Windows"/"HUD"): a module switch's help and tab, shared by Settings.lua and Setup.lua.
- `ns.WindowMenu(f, key, options?)`: the "..." menu left of Close: `options` (menu items, or `function(button)` returning them) first, "Settings…" (`ns.ShowSettings`, our page in Polestar's settings), a divider, then "Use game window"; sets `m.psFrame`, `f.psMenu`, and the title (`ns.WindowTitle`: `ns.LABELS[key]`, "World map", "Quest"). A window has no other Options button.
- Slash: `/pui` opens settings (the page subtitle shows the version), `/pui setup` the setup page, `/pui help` lists windows and commands, `/pui <key> [on|off]`, `/pui dock on|off`, `/pui move`, `/pui lock`.
- `ns.WatchStock()`: lists the windows whose module is off and watches them for the "Polestar" button over a shown stock window (out of combat only; nothing runs when none is off); login and `ns.Switch` call it, so must anything else that changes `ns.Enabled` for a window; returns the watcher frame.

## Movers.lua

- `ns.Place(key, frame, o)`: a piece of ours placed per Edit Mode layout (`PolestarUIDB.places[layout][key] = {point, relPoint, x, y, scale?}`, UIParent's units; the layout only read; a new layout copies the last one's) and moved in Polestar's Move frames (spec registered); `o = {label, default = fn -> point, relPoint, x, y, size, fixedSize, enabled, anchor, scaled (true, or fn: scaled only while true), seed (fn -> point, relPoint, x, y, scale?: the first place in a layout with none, saved; `early` before Edit Mode says its layout), dragged, scaleKey (the key its scale is kept under; its own while `scaled`), page (the module key whose settings tab its panel opens), resize}`; `resize = {get = fn -> w, h, set = fn(w, h) (light: each step of a slider), w, h (the default), minW, maxW, minH, maxH, fixedH = fn (true: no height now), help, done = fn}`, `rows = fn -> more rows` (as `ns.MoverPanel`'s `sliders`; before the scale, `look` ones after it; `inside = true`: it changes no size of the box), `keep = {save = fn -> value, restore = fn(value or nil)}` (kept for Revert in place of the size): a right-click on its box opens a panel with a slider for the width, height (`resize`) and scale (`scaleKey`) and those rows, docs/movers.md; Revert and Discard put back place, size (or `keep`) and scale; a protected frame (or holder) is placed after a fight; returns `place()`. `ns.Placed(key)`, `ns.SetPlace(key, point, rel, x, y)`, `ns.PlaceScale(key)`/`ns.SetPlaceScale(key, s)`, `ns.OnPlaces(fn)` (after a layout switch re-placed them).
- `ns.MoverPanel(key, o)`: our panel on a right-click of a Move frames box whose piece `ns.Place` does not keep (register its spec with `Polestar.Movers` yourself); `o = {label, page (nil: no "Its settings"), note (a dim line under the sliders), done = fn (the panel closed), loose = fn (true: a size keeps no corner), sliders = fn -> { {key, label, help?, min, max, step, format, get, set, default = fn (nil: `set(nil)`), shown = fn?, hold = fn(on)? (the slider held, let go)} }}`; a row may be `kind = "toggle"` or `"dropdown"` (`choices` = `{ {value, text} }` or a function), and `look = true` (Reset size leaves it).
- `ns.OnMoveMode(fn)` / `ns.Moving()`: `fn(on)` as Polestar's Move frames open (true) or close (false) (script hooks on its `PolestarMovers` frame, set after Polestar_Options loads) / whether it is open now.
- `ns.MoveMode()` / `ns.LockMoveMode()` (`/pui move`, `/pui lock`, the Layout tab's and unit frames tab's buttons, the game menu's "Move frames" button in `Modules/GameMenu.lua`); the game's Edit Mode neither opens nor closes it.
- `ns.ShowAll(on)` / `ns.ShowingAll()`: dev only (`tools/live/hud.lua`): every HUD sample and stand-in without the mode's boxes; false in combat.

## Layouts.lua

- `ns.LAYOUTS` (Layouts.lua): the screen layouts (Tank, Physical DPS, Caster DPS, Healer, Minimal; `ns.LayoutPreset(key)`, an old "dps" read as "physical"); `ns.SuggestedLayout()` (the key for the player's class and spec: role, then primary stat; the setup page marks it); `ns.AskLayout(key, applied?)` (modal, then `applied()` and reload), `ns.ApplyLayout(key)` (writes the Edit Mode layout "Polestar: UI", our places/sizes under `ns.LayoutKey(name, type)` (Movers.lua), UI scale 0.65; false in combat or with no layout slot), `PolestarUIDB.layoutPreset`; `docs/movers.md`. Tests: `stub_layouts.lua` (after `stub_movers.lua`; `stub.savedLayouts`).
- `ns.LAYOUT_GEOMETRY` (Layouts.lua): the measures the presets are laid out with, for the wireframe: `EDGE`, `CHAT` (`{w, h, x, y}`), `MINIMAP_RIGHT`, `MINIMAP_TOP`, `FEED`, `BOSS`, `PARTY` (`{w, h}`), `UNIT_SIZE` (group -> `{w, h}`).
- `ns.EditLayout` (Layouts.lua): the one way to write to Edit Mode's saved layouts (CLIENT.md rule 17; out of combat): `Active()` -> `info, layout (nil on a preset), presets`, `Find`, `Set(entry, setting, value)`, `Save(info)` (saved and applied), `INDICES` / `SETTINGS` (system name -> its index and setting enums' names), `TOGGLES` (action bar -> its place in `GetActionBarToggles`).

## LayoutPreview.lua

- `ns.LayoutWireframe(parent, w, h)` (LayoutPreview.lua): a frame drawing a preset's wireframe (a 16:9 screen, a box per piece toned by group, fitted and centred in the frame's size); `f:SetPreset(key)` draws `key`'s (`f.psKey`, `f.psPieces`), `f:Redraw()` again at its size now; theme changes repaint it. The setup's layout cards and the settings' Layout tab preview.
- `ns.LayoutPieces(key)` (LayoutPreview.lua): preset `key`'s pieces from its own data (`systems`, `places`, `sizes`): `{ x, y, w, h, tone, dim, label?, id }` in UI units at the layouts' scale on a 16:9 screen (768 / 0.65 high), bottom-left origin, in drawing order; hidden pieces left out, in-combat and hover-only ones `dim`. nil for an unknown key.

## Settings.lua

- `Settings.lua` (`docs/settings.md`): our page in Polestar's settings (`Polestar.RegisterOptions`, key `polestarui`), every control get/set over PolestarUIDB; `ns.ShowSettings(key?)` opens it on that module's tab (chat, damagemeter, unitframes: their own tab).

## Setup.lua

- `ns.ShowSetup(step?)` (Setup.lua): the first-run setup, six steps as top tabs (Layout, Game settings, Chat, Windows, HUD, Finish; Back/Next/Finish), resumed after its own reloads (`PolestarUIDB.setupStep`, stored before a layout or loot window reload, opened at login after the first-run waits); opens at login, 4 s on, while due (`PolestarUIDB.setupSeen` below `ns.SETUP_VERSION`, or a stored `setupStep`), waiting out combat, Polestar's Welcome/What's new and the clash prompt; Finish or closing it (not opening) sets `setupSeen` to the version; `/pui setup`.
- `ns.SETUP_VERSION` (Setup.lua): the setup's version; bump it in a release whose setup changed, and every account gets it again once at the next login.

## Modules/CharacterPages.lua

- `ns.SkillModifier(d)` (`Modules/CharacterPages.lua`): a skill line's bonus, Defense's with its gear bonus; none or the last clean one while secret.

## Modules/Professions.lua

- `ns.LinkPlace(win)` (Professions.lua): windows sharing a `psDockGroup` swap in place.

## Modules/HUD.lua

HUD kit (`ns.HUD`, `H` below; takes secret values, follows every scheme and skin).

- `H.Bar(parent, trail?)` (StatusBar on a progress track; `trail`: a damage trail under the fill, `b.trail`; `H.SetBarColor(b, r, g, b)`), `H.SetTrail(b, v, snap, on, max)` (the value after a 0.4 s hold, then eased, drawn only past the value; `snap` sets it at once), `H.Segment(bar, token, alpha, back?)` (continues a fill, or eats into it from its end), `H.Text(parent, role, color)` (outlined; set values with SetFormattedText only), `H.Ground(f)`/`H.PaintGround(g, alpha, r?, g?, b?, a?, flat?, thick?)` (a tint: `flat` no glow, `thick` its least px; `g.quiet`: the edge through `H.QuietEdge(look)`, the divider's tone unless the look picks a colour), `H.Portrait(parent)`/`H.SetPortrait(p, unit)` (square 3D well).
- The look, per group (`look` = `H.FRAMES`, `H.PLATES`, `H.ICONS`: `{group, cap}`): Polestar's Frames settings, or the group's own while `PolestarUIDB.hudLook[group].override` (Settings.lua, `H.Own(look)`, seeded by `H.Seed(group)`; the cap off). `H.Edge(look?)` -> shown, r, g, b, a, n (the window border: `windowBorder` colour, `ui.borderSize` px, at most `look.cap` while following), `H.PaintEdge(e, on, look?)` (hidden with the border off), `H.PaintTint(e, on, look, r?, g?, b?, a?)` (a tint shows with the border off; nil r: `H.PaintEdge`), `H.ShadowColor(look?)`, `H.Shadow(f, rel?, out?)`/`H.PaintShadow(s, on, ground?, look?)` (the window painter's shadow round `rel`: `out` (16) units, dropped out/4, alpha times ground + 0.1; cut at `rel`'s edge, so safe on a see-through frame: any frame of ours with a translucent ground or over content takes this, never Polestar's window shadow, whose inner part darkens what shows through; `H.Ground(f, out?)` has one, `g.look` its group, hidden under a tint), `H.GroundAlpha(look?)`. Element looks layered over Frames: `H.CHAT`, `H.METER`, `H.UNITS` (`{group, base = "frames"}`): the element's own override (`PolestarUIDB.hudLook[chat/damagemeter/unitframes]`, its settings tab), else the Frames override, else Polestar's. `H.Band(look)` / `H.Rim(look)`: an element override's band and rim, else `Theme.ShowsBand` / `ShowsRim`. `H.Head(host, rel, {look})` reads them; `H.Portrait(parent, bare?, look?)`.
- `H.SetValue(b, v, smooth?)` (a bar's value; `smooth` eases the fill through StatusBarInterpolation, takes secrets, segments and sparkle ride along; snaps under Reduce motion), `H.SetTrack(b, a)` (the track in `bg` at alpha `a`), `H.FillColor(unit, classed?)` (default fill: the band's `sky`, or the unit's class colour with "Class colour" or `classed`; `sky` while the class is secret), `H.ProgressColor(unit)` (a progress fill, casts and experience: the accent as the guide window's progress line, or the class colour with "Class colour").
- `H.Sparkle(b)` (stars on a bar's fill, `b.Sparkle`: four-pointed `Media/star4` stars, `b.Sparkle.stars`, or the header band's constellation), `H.SizeSparkle(b, w, h)` (from clean layout numbers; the band skipped under 24 high), `H.PaintSparkle(b, on, style)` (`"stars"` or `"band"`), `H.SparkleShown(b, visible?)`; `H.Framed(m)` (a portrait model's camera: zoom and distance 1).
- `H.Prediction(unit)` -> heals, absorbs, over, healAbsorbs, overHeal: heal prediction from the client's calculator (all secret; `over`: past the bar's end, for `SetAlphaFromBoolean`). `H.Sized(fs, role, size)`: an outlined HUD text at our own size, repainted with the theme.
- `H.Head(host, rel?, opts?)` / `H.PaintHead(h, on, k?)`: a shell window's head on a HUD piece: the header band (sky, stars, haze; cropped 1:1) and the accent rim with its light over `rel`, textures of ours on `host` (band BACKGROUND -7..-5, rim OVERLAY) plus one frame under it for size; follows `H.Band(look)`/`H.Rim(look)` and the skin (never `Theme.Band`/`W.Rim` themselves: they cannot be faded or switched off, and W.Painter hooks a hidden ancestor); `opts = {band = false, rim = false, look, size = function() -> w, h}`; `k` fades it with a ground; repaint on `Theme.OnChanged` (chat headers).
- `H.GROUPS` (`frames`, `plates`, `icons`), `H.COLORS` (named swatches `white`, `black`, `gold`, `silver`), `H.GLOW` (8 px a tinted edge's glow reaches), `H.THREAT_ALPHA` (0.65, the threat edge's alpha).
- `H.Tex(f, layer, sub, file?)`: a white texture (`file`: another Theme.Media name); `H.Fade(a, ...)`: alpha on each region given; `H.HealColor(r, g, b, a)`: the fill lightened for incoming heals (returns a last: pass it to `SetVertexColor`).
- `H.SetFace(fs, path, size, flags)`: `Theme.SetFace` without Polestar's next-frame retry, which compares the text and errors on a secret (CLIENT.md rule 22): every string that can hold a secret takes its face through it.
- `H.Face(fontString, role, on, plain?)` (a stock font string in Polestar's face, outlined (`plain`: not, as the guide window's text), at the game's size; off gives it back), `H.FillTexture()`.
- `H.ClassColor(unit)` (nil while secret), `H.UnitColor(unit, classed?)` (theme accent, class colour with Polestar's "Class colour", danger/warning by reaction), `H.PowerColor(unit)`.
- Frames of ours on UIParent take the stock equivalent's roleset (`SetRolesets`, out of combat, once; unit frames 'unitFrames').
- `H.STAR4` (the `Media/star4` texture path), `H.STARS` (each sparkle star as `{x, y, size, alpha}` in bar heights), `H.GLOW_PEAK` (0.7, a tinted edge's glow alpha at the frame).

## Modules/ActionBars.lua

- `ns.ButtonLook` (`Modules/ActionBars.lua`): `{paint(b, shown, lit?, isEmpty?), press(b), tick(b)}`, the action button look for other stock item buttons (the bag bar), whatever the module's switch; the caller's driver calls `press` each frame (the pressed state has no event) and `tick` when anything else may have changed. Dev only (`tools/live/states.lua`): `state(b, name, on, sec?)` shows or hides our picture of a state (`casting` for `sec`, `interrupted`, `placing`, `proc`, `attack`, `success`, `ready`, `equipped`, `auto`, `autoOn`, `new`, `find`, `locked`) on a dressed button; false when it is not.
- `ns.ButtonStates` (`Modules/ActionStates.lua`): the states the game draws over an action button, for `Modules/ActionBars.lua` alone: `Dress(b, look, on, mark)`, `Read(b, look)` and `Flags(b, look)` (on its signals), `Edge(look, force?)` (the button's one edge), `Watch(looks, mark)` (the post-hooks), `Retime()`, `LockTurned(slot)`, `Force(...)` (`ns.ButtonLook.state`).

## Modules/Bags.lua

- `ns.BagsDB()` (Modules/Bags.lua): PolestarUIDB.bags with defaults filled {view, columns, ilvl, sellJunk, slots, keys, bankSlots}; `ns.BagsRefresh()`: lays the open bag windows out again after a setting changes; `ns.BagCategories` (Modules/BagCategories.lua): GROUPS, PRIORITY, Of(bag, slot, info, recent).

## Modules/CastBars.lua

- `ns.CastLook` (`Modules/CastBars.lua`): the cast bar look on another stock CastingBarMixin bar: `.dress(bar, o?)`, `.paint(bar, spec)` each frame it shows (full only after a change; spec, one kept table: `{unit, shield?, before?(bar, l, unit)}`), `.touch(bar)` (full paint next frame: on each of `.EVENTS` for its unit), `.fail(bar, word)`, `.undress(bar)`; dress fades BorderShield, Spark, Icon, Text (not ImportantCastIndicator/CastTargetIndicator).

## Modules/Fader.lua

- `ns.Fader` (`Modules/Fader.lua`, `docs/fade.md`): the HUD fade; `Add(frame, key, group ("rest"/"fight"), apply?)`, `K(frame)` (ours multiply it into their alpha), `On()`, `Alpha(group)`, `Update(snap?)`; a look scene saves `hudFade = false`.
