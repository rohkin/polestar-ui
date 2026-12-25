#### Game menu (`GameMenuFrame`) — Risk: high — dropped
Dropped: not built. Escape runs the game's own handlers first, other addons
add buttons to it, and Logout and Quit are protected. A restyle may come later
with the HUD.

Not replaced. Escape runs `ToggleGameMenu`, which walks the game's Escape
handlers in `securecallfunction` (closing windows, stopping a cast, clearing
the target) before it shows the menu: taking the key would take all of that.
Other addons add buttons on `EventRegistry` "GameMenuFrame.Shown", and the
buttons are rebuilt from a pool on every show; Logout and Quit are
protected. If anything, it is restyled in place (rule 15: our ground and
hairlines, the pooled buttons repainted from "GameMenuFrame.Shown"), with
the HUD restyles, after the user decides.

##### The "Move frames" button (built)

`Modules/GameMenu.lua`: `PolestarUIGameMenuButton`, a child of the menu under
Polestar's `PolestarGameMenuButton`, opens our move mode (`ns.MoveMode`). The
menu itself stays the game's, its Edit Mode entry too.

- **Place:** a post-hook on the menu's `InitButtons`, set in `ns.AfterLogin`
  and so after Polestar's (the same `Polestar.OnLogin` queue, joined later).
  `layoutIndex` halfway between Polestar's and the next button's, no
  `topPadding`: one section. Polestar's button off or not placed: a section of
  its own after Shop, else Options, at three quarters of the way, since two
  equal indexes make the layout raise an error. Polestar's anchored by hand
  (EllesmereUI, ElvUI): ours hangs under it, a spacer of ours after its spacer.
- **Close:** `Hide()`, not the `HideUIPanel` Polestar's button uses (CLIENT.md
  rule 1; in combat that one is refused). In combat the menu closes and the
  chat says "Not in combat."; out of combat a hidden Polestar is shown again
  first, as the boxes hang on its layer.
- **Look:** the menu's own button template, then the size, font and colour of
  Polestar's button (or the one it follows), read again after each layout and
  opening. In a skinned menu: the skin's state textures if the button has any,
  else a flat ground in its backdrop's colours or a dark default. Not
  covered: EllesmereUI's own button colours and border, ElvUI's hover, and
  room for those addons' buttons while Polestar's button is off.
- **Never** with the gamepad interface, or without `Polestar.Movers.Unlock`.
- **Setting:** `PolestarUIDB.menuMoveFrames` (Layout tab, on by default), from
  the next opening of the menu.
- **Tests:** `stub_gamemenu.lua` (the menu's pool and layout, guarded;
  Polestar's real button); scene `gamemenu` (its place, the click, a hidden
  Polestar, a fight, the setting, without Polestar's button, beside ElvUI, a
  skinned menu).
