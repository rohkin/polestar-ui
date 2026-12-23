#### Action bars (`MainActionBar`, `MultiBar*`, pet, stance, possess) — Risk: high

The game's own action buttons, restyled in place and never rebuilt
(`Modules/ActionBars.lua`): every bar is an Edit Mode system and every button
a secure action button, so the bars' places, sizes, rows, icon size, padding,
visibility, paging and Hide Bar Art stay the game's and the player's
(CLIENT.md, rule 17), and keybinds, macros, drag and drop and Quick Keybind
mode are untouched. Only each button's art changes; no key is written on a
stock frame and nothing is moved, sized, shown or hidden.
- **Covered:** the buttons by the names the game gives them
  (`ActionBarMixin:ActionBar_OnLoad`): `ActionButton1-12`, the
  `MultiBarBottomLeft`, `BottomRight`, `Left`, `Right`, `5`, `6`, `7` bars'
  `...Button1-12`, `PetActionButton1-10`, `StanceButton1-10`,
  `PossessButton1-2`, the totem bar's `MultiCastActionButton1-12` and its
  summon and recall buttons (Forever loads `MultiCastActionBarFrame`), the
  vehicle bar's `OverrideActionBarButton1-6` (Blizzard_OverrideActionBar,
  loaded on demand), the spell flyout's `SpellFlyoutPopupButton`s and the
  zone ability's buttons (both made when first needed).
- **Button:** ActionButtonTemplate's `SlotArt`, `SlotBackground`, frame
  (`NormalTexture`), `PushedTexture` and `HighlightTexture` faded with
  `SetAlpha` (the game swaps the frame's and pushed atlases with Hide Bar Art,
  which keeps the alpha); the `CheckedTexture` emptied (the game writes its
  alpha for auto-attack), given back with its atlas. The icon unmasked
  (`RemoveMaskTexture(IconMask)`) and cropped 8% each side, as `ns.GameIcon`
  crops the client's border. Ours: the HUD ground (`bg` at `H.GroundAlpha`)
  under the icon, so an empty slot shown in the grid is a well; Polestar's window border (`H.Edge`: its colour, `windowBorder`, or the accent; its size, the first pixel inside, the rest outward, as Theme.Border lays a window's,
  2 px at most; none with it off, a checked edge still shows) round the
  button; Polestar's window shadow outside it (`H.Shadow`, 6 units); the hover wash.
- **Empty slots:** the game hides an empty slot's icon (`ActionButton.lua`
  `Update`, `PetActionBar.lua`), so a slot whose icon is hidden shows Polestar's emblem (`Media/UI/emblem`,
  white, tinted) of ours centred at 60% of the button (its ink about 45%), in
  the lighter accent (the accent half way to white: Polestar 0.4.0 has no
  lighter accent token; its own bright star `emblem-hot` is a fixed gold) at
  5%. It is repainted when the icon's shown state changes (a drop, a page or
  form swap: **Signals**), in combat too: only our texture's
  shown state and colour. Hiding empty slots is the game's own Edit Mode
  setting, per bar, **Always Show Buttons** (unticked: `ActionBarMixin:
  UpdateShownButtons` hides a button with no action unless its `showgrid`
  attribute is set, which `ACTIONBAR_SHOWGRID` does while an action is
  dragged); ours hangs on the button, so it hides and shows with it. No
  option of ours duplicates it: faded art over a secure button left shown
  would still take clicks and keep its space.
- **Pressed and checked:** pressed (a click or its key: the button's state is `PUSHED`)
  the accent wash at 30%; checked (a stance, auto-attack, a spell waiting for
  its target) the accent wash at 15% and the hairline in the accent.
- **States** (`Modules/ActionStates.lua`): what the game draws over a button, in
  our look. Its art: `SetAlpha(0)` on the state frame or texture (nothing
  else writes that alpha: the game's animations are on its children), or, where
  the game writes the alpha (`Border`: `SetVertexColor(0, 1, 0, .5)`;
  `SpellHighlightTexture`: `SpellHighlightAnim`), emptied and given its atlas
  back. No button is hooked; ours hang on one frame of ours on the button, so
  they fade with the bar.

  | State | The game's | Ours | Signal |
  | --- | --- | --- | --- |
  | Casting, channel, empowered | `SpellCastAnimFrame` | accent wash (22%) filling with the cast (a channel drains), a 3 px accent line along the bottom, accent edge; done: an accent flash | an empty frame of ours under it and under its `EndBurst` (a recast during the burst hides only that); the client moves our StatusBar (`SetTimerDuration` with `UnitCastingDuration`, `UnitChannelDuration`, `UnitEmpoweredChannelDuration`), taken again on `UNIT_SPELLCAST_DELAYED`, `_CHANNEL_UPDATE`, `_EMPOWER_UPDATE` |
  | Interrupted | `InterruptDisplay` | danger wash (35%) and 2 px danger edge, 1 s, then faded in 0.25 s | a frame of ours under it |
  | Placing a ground spell | `TargetReticleAnimFrame` | pulsing 2 px accent edge, accent wash (30%) | a frame of ours under it |
  | Proc | `SpellActivationAlert` (made when first needed, in combat too) | accent edge, a soft pulsing accent glow 9 px outside the button | post-hooks on `ActionButtonSpellAlertManager.ShowAlert`, `HideAlert` |
  | Auto-attack, auto-repeat | `Flash` (blinks each 0.4 s) | pulsing 2 px danger edge | the button's `flashing` flag, read on the checked state's signals |
  | Off cooldown | `CooldownFlash` | a flash in the text colour | a frame of ours under it (no Lua of the game's shows it on an action button) |
  | Equipped item | `Border` | thin success edge at 60% | its shown state, on the signals below |
  | Autocast | `AutoCastOverlay` | accent corner brackets: faint while available, pulsing while on | a frame of ours under it; `autoCastEnabled` on the signals |
  | New action | `NewActionTexture` | accent dot, top left | its shown state on the signals; gone on hover or use: post-hook on `ClearNewActionHighlight` |
  | Looked for (spellbook hover) | `SpellHighlightTexture` | edge and pulsing glow in the text colour | post-hook on `SharedActionButton_RefreshSpellHighlight` |
  | Locked by a level link | `LevelLinkLockIcon` | the ground (55%) over the icon the game greys, Polestar's lock | its shown state on the signals; `ACTION_USABLE_CHANGED` for a slot whose `C_LevelLink.IsActionLocked` turned |

  A button has one edge: the first of interrupted, attack, proc, placing,
  casting, checked, looked for, equipped. Washes add up; of two glows the
  proc's shows. The glow lies over the neighbours (frame level 400, under every
  key and count), clear at its end. Parts are made when a state first turns
  on. Pulses are animation groups; with Reduce motion all is steady.
  `npm run live run tools/live/states.lua` shows them all at once.
- **Signals:** no event says a key pressed a button, so a frame of ours reads
  `GetButtonState` of each button that shows, each frame; nothing else is read
  each frame, but the colour of a pet button's key said short (the pet bar
  checks its range in its own `OnUpdate`). Which buttons show comes from an
  empty frame of ours on each (`OnShow`/`OnHide`, with its bar's too). The rest
  (checked, empty, the icon's crop, the key) is looked at on the next
  `OnUpdate` after an event the stock code changes it on (`SIGNALS` in the
  module: every button, the checked state alone, or the pet bar's), after a
  press or its end, and as a button shows; `ACTIONBAR_SLOT_CHANGED` and
  `ACTION_RANGE_CHECK_UPDATE` look at their slot's button only. What the game
  writes in an `OnUpdate` of its own (`stateDirty`, a pet's events) or the
  client itself writes (`C_ActionBar.RegisterActionUIButton`: the action
  buttons' checked state, told by `ACTIONBAR_UPDATE_STATE`) is looked at for
  two frames. A new stock path needs its event there.
- **Type:** the key (`HotKey`) and count (`Count`) in Polestar's `number`
  face with `OUTLINE`, the macro name (`Name`) in `small`'s with the
  game's flags, at the game's sizes and colours (the key's grey, red out of
  range). The range dot the game writes in the key for an unbound action
  (`RANGE_INDICATOR`, "●", "•" in some locales) stays in the game's face:
  Fira Sans and Open Sans have no glyph for it (it drew as a box). The key's
  text is compared with it, as the game does, when the bindings change, and
  the face swapped when it turns. The game writes the key into a fixed box
  (`SetSize(width - 8, 10)`, sized for its narrow Arial) and spells some keys
  out ("s-Mouse Wheel Up", "c-Mouse Button 4"): in Polestar's wider face they
  were cut to "s-M…". The box and its text stay the game's (no `SetSize` or
  `SetText` on a stock region, rule 16). A key that does not fit shrinks (9 at
  least); one still too wide is faded (`SetAlpha`, which the game never writes
  on it) and a font string of ours over it says it short (the client's
  `KEY_MOUSEWHEELUP`, `KEY_BUTTONn`, `KEY_NUMPADn`, `KEY_SPACE`, page, insert
  and delete names as WU/WD, Mn, Nn, Sp, PU/PD, Ins, Del; the modifier's hyphen
  dropped too while still too wide), following the stock key's shown state
  and vertex colour (red out of range). The same text compare refits a
  rebound key. The count is never read
  (secret in combat).
- **Not changed:** cooldowns, charges and loss of control (their sweeps are
  inset 2 to 3 px from the icon, as the game's round corners need: our square
  icon keeps a bright rim round them. `SetSwipeTexture` draws inside the
  Cooldown's own box, so no art reaches the edge; only moving the Cooldown
  would, which rule 17 forbids), the flyout arrow, and the bars' own art (the main bar's end
  caps and dividers: Edit Mode's Hide Bar Art). The vehicle leave button
  (its art is its icon), the extra action button and the zone ability's
  frame art.
- **Edit Mode:** ours hangs on the buttons, so moving, scaling (Icon Size)
  and re-rowing follow by themselves; on `EDIT_MODE_LAYOUTS_UPDATED` and
  `EditMode.Exit` the buttons are repainted so the hairlines are one pixel at
  the new scale.
- **Combat:** repainting the look (a theme change) writes only colours and
  alphas on textures; a button the game makes mid-fight (a flyout first
  opened in combat) keeps the game's look until `PLAYER_REGEN_ENABLED`.
- **Shared look:** `ns.ButtonLook` (`paint(b, shown, lit?, isEmpty?)`: `isEmpty(b)` replaces the hidden-icon test and fades the icon while empty; `press(b)` each frame, `tick(b)` when anything else may have changed; `state` is the live demo's)
  hands this look to the bag bar ([bagbar.md](bagbar.md)), which has its own
  switch and driver, so it works with this module off. The micro menu has its
  own look ([micromenu.md](micromenu.md)).
- **Switch:** `/pui actionbars on|off`, live (not in combat): off gives back
  every faded piece, the masks, the checked glow and the fonts at once. No
  window, so no "..." menu. Off by default with the gamepad UI.
- **Live checks (not in the preview):** that `RemoveMaskTexture` and the
  crop hold through the game's own icon updates (a spell swapped by a talent,
  a macro's icon), the checked glow emptied with auto-attack on, the pressed
  wash with "cast on key down", and the bars at every Edit Mode icon size.
