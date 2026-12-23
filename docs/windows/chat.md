#### Chat (`ChatFrame1`..`ChatFrameN`, the whisper windows) — Risk: medium

The game's own chat windows, restyled in place and never replaced: addons
write into them (`AddMessage`, message event filters, chat mods), and the
edit box runs secure slash commands and macros, so frames, text, fonts,
positions and sizes all stay the game's (`Modules/Chat.lua`). Covered: every
window in `CHAT_FRAMES` (the whisper windows as they open), its button frame,
tab, edit box, scroll bar and buttons, minimised windows, the side buttons,
the dock's overflow list, the combat log's filter strip, the chat's own
menus and chat bubbles.
- **Calm and warm:** the player's pick (2026-12-17, "A, resting as B"):
  in use the guide panel below, at rest the guide window's Transparent look.
  "Fade chat when idle" (Settings, Chat; `PolestarUIDB.chatFade`: nil or
  true, the default since then; false, always warm; account-wide, read by the
  driver each frame, so live) keeps it quiet at rest: ground, outline,
  divider and shadow at "Idle opacity" (`PolestarUIDB.chatRest`, 0 to
  100%, default 0: all of it gone; the shadow's own +0.1 faded out below
  35%), no footer, the side strip's icons gone, the selected tab's label at
  `TAB_FAINT` (0.55) and the others gone at 0, rising to `TAB_REST`
  (0.85/0.7) at 35% and up, a whisper tab's conversation icon with the
  others. The
  messages stay. It turns warm while the game fades it in (the mouse over it, read from
  the window's `hasBeenFaded`), while the mouse is on a tab (any docked tab
  warms the docked windows), on its shown edit box or on the social button,
  or while its edit box is typed in: the full ground and its hairline, the
  side icons back. Ours eases in over 0.15 s
  (the game's fade-in) and out over 1 s. What stays the game's either way:
  the tabs' own frame alpha (0.4/0.2 at rest: the glow and hover wash follow
  it; the alert glow on a tab with a new whisper shows whatever ours does),
  an undocked window's button frame and the scroll bar's fade.
  The edit box's focus and hover are read through `ns.Clean`: `HasFocus`
  came back secret in dungeon fights (rule 3); then the game's own pick,
  `ChatFrameUtil.GetActiveWindow()`. Not done: the minimise, resize and
  scroll-to-bottom glyphs do not follow the rest opacity (only "Chat hides").
- **Chat hides:** "Chat hides" (`PolestarUIDB.chatHides`: `never`, `combat`
  "In combat", `idle` "In combat and when idle", the default, `always`).
  In a fight (`PLAYER_REGEN_DISABLED` to `_ENABLED`) or under Always only
  the chrome goes (ground, hairlines, head, shadow, tab labels and
  underline, conversation icons, side, social, copy and window button
  glyphs: all ours, times one eased factor), the lines float with their own
  time. Idle (out of a fight, no new line in a shown window for "Hide after"
  seconds, `PolestarUIDB.chatIdle`, 3 to 120, default 10) the whole chat
  goes: the chrome and every chat window's own alpha (`SetAlpha` on
  `ChatFrameN`, which the game never writes; the edit box and button strip,
  its children, with it; given back at 1 when switched off). A new line is a
  talk or system message (say, yell, emotes, whispers, BN whispers, party,
  raid, raid warning, instance, guild, officer, channels, system, NPC
  speech) that a shown window takes (`IsEventRegistered`; a docked window
  only while selected), a channel's only where that window lists the
  channel (`ContainsChannel`, the name read through `ns.Clean`); loot,
  money, currency, skill, XP and reputation lines are not listened to. The
  mouse over the chat (the game's fade-in, a tab, the edit box, the social
  or copy button) and typing bring it back in every mode, a new line while
  idle; cooled, the idle clock starts again. The clock is a `C_Timer`
  restarted by each of those, the fight two events; no polling of ours (the
  driver that already eases the warmth eases this too: out over 0.6 s, back
  over 0.35 s, at once under Reduce motion). A minimised window and chat
  bubbles are not hidden. Scene: `chat-fade` (the `chat` and `chat-head`
  scenes pin `chatRest = 0.35` and `chatHides = "never"`, their old look).
- **Loot window** (the player's pick, 2026-12-17, after ElvUI's installer,
  which opens a "Loot / Trade" window on the right): "Make loot window" on
  the Chat tab (a confirm, then a reload) makes a game chat window of the
  player's (`FCF_OpenNewWindow(LOOT, true)`: no default channels) or takes
  the one made before (`PolestarUIDB.lootChat`, its id) or one of the
  player's own (any window but the first taking LOOT, a floating one first:
  the player's "Loot / Rep" window seen in game 2026-12-17; found without the
  button too, so the swap works with it as it is; kept where they put it),
  gives it what it lacks of the LOOT,
  MONEY, CURRENCY, SKILL, COMBAT_XP_GAIN, COMBAT_HONOR_GAIN and
  COMBAT_FACTION_CHANGE groups and takes them from every other window
  (`AddMessageGroup`, `RemoveMessageGroup`), undocks it
  (`FCF_UnDockFrame`) and mirrors it on `ChatFrame1` at the bottom right,
  its size (`FCF_SetTabPosition`, `FCF_SavePositionAndDimensions`), when it
  is new or was docked. Nothing to change: a chat line says so, no reload. All of
  it is the client's own chat settings, kept by the client: the window stays
  the player's, closed or changed in the game's tab menu; it is ours only
  while it still takes loot lines (`M.LootWindow`). Refused in combat. The
  reload is part of it: those calls write the chat frames' tables and the
  game's last active edit box from addon code, and the edit box runs secure
  commands; the reload builds them again from the saved settings, untainted.
  The damage meter's "Swap with the loot window" covers it in fights
  (`ns.ChatCover(on)`: its alpha 0, kept through the idle hide's alpha
  writes, its tab's label at 0). Handed back, the chat wakes (the idle clock
  starts again): an idle chat kept the window, its lines and its tab hidden
  after the swap. Docked, closed or floating again while covered, the meter
  follows at once (`ns.LootChatChanged`, from the driver). Its box for the
  meter (`ns.LootChat`): our ground's sides and foot up to our header's top
  (with Chat off, the stock ground's up to the stock tab's top). Its lines are
  loot, money and the rest, so they do not wake an idle chat (Chat hides).
  Scenes: `damagemeter-swap`.
- **Messages:** each line stays "Messages stay" (`PolestarUIDB.chatLineTime`,
  3 to 120 s, default 30; the game's 120) on every chat window, a whisper
  window as it opens too, then fades over the game's 3 s. While a window is
  warm its faded lines come back (`SetFading(false)`); cooled, fading is on
  again and every line stays its time once more (`ResetAllFadeTimes`): the
  game's own gamepad focus pattern, left to the game while a window has
  gamepad focus. `SetTimeVisible`, `SetFading` and `ResetAllFadeTimes` are
  `ScrollingMessageFrameSecureMixin`'s secure elevation barriers (rule 15):
  ours to call, in combat too, on `ChatFrame1` as well. Switched off: 120 s
  and fading on again. The game's fade globals (`CHAT_TAB_*_ALPHA`,
  `CHAT_FRAME_FADE_*`) are never written. Lines fade only while the window
  is scrolled to the bottom (the game's).
- **Ground:** one flat Polestar surface per chat window: one ground (`bg` at
  the Background opacity setting) round the message area, the button strip
  on its side (left or right, as the game puts it; re-placed when it moves)
  and a 32px tab header (the tab's whole height, as clickable) above both, no divider. The header's ground and
  hairline are on `GeneralDockManager`, under the docked tabs (its
  children, LOW strata): the chat window (frame level 5) draws above the
  docked tabs, so nothing of ours on a docked window may reach above its ground,
  or it covers them. A window pulled off the dock gets the same header on
  itself (`float`, made the first time it floats; its tab, MEDIUM strata,
  sits above it), hidden again when it is docked (`FCFDock_UpdateTabs`,
  the driver below). Its tab's label, wash and underline are moved onto that header as a
  dynamic docked tab's are (in game the tab sat some 2px above the ground).
  The first window never floats (the dock's header is its own). On a side with no strip the
  ground reaches past the text as a floating window's does (`PAD`, 6 past the stock ground: 8
  from the text on the left; on the right 10, the scroll bar's 8 inside it), docked too: the
  ground grows outward, the window is never sized. Its foot is the stock ground's, 6 under the
  text.
  Its fold (minimise) button sits on that header's right end, not at its
  stock place atop the button strip (inside our ground): the one stock frame
  moved (`SetPoint`; the game never anchors it again, only shows it
  undocked), back at its XML anchor when switched off. Its resize grip stays
  the game's: hidden by the game while the window is locked or
  uninteractable (`FCF_UpdateResizeButton`).
  With the fold button gone from it, a floating window's strip holds
  nothing, so its ground keeps no room for it: the window's own ground plus
  6px each side (the scroll bar, 8 past the window, inside on the right);
  re-placed as it docks or floats. A docked window keeps the strip (the
  first window's holds the side buttons).
- **Links and the edit box stay the game's:** no frame of ours takes the
  mouse over a window, its strip or the dock (textures only), nothing of
  ours calls `SetHyperlinksEnabled` or anchors an edit box. "Make
  uninteractable" turns a window's links off (`FCF_SetUninteractable`), and
  on a docked window every docked window's (`FCF_SetExpandedUninteractable`),
  kept when one is dragged out. In the IM chat style the edit box hangs from
  the last window whose tab was clicked (`FCF_Tab_OnClick`, a drag out of
  the dock too) or, with `wholeChatWindowClickable`, whose area was
  (`ChatFrameUtil.ChooseBoxForSend`); classic style always uses the first
  window's. Ours never picks it: writing that pick would taint the box's
  secure slash commands. Scene: `chat-head`.
- **Its own look (`H.CHAT`, HUD.lua):** every edge, ground, head and shadow
  of the chat (windows, headers, the edit box, the channel list, bubbles) is
  painted in the chat's look; its own tab on our settings page (`ns.ShowSettings("chat")`) holds "Chat look": off (the default), the Frames look (Polestar's Frames settings, or the Frames override); on (`PolestarUIDB.hudLook.chat.override`), its own border, shadow and ground (no band or rim rows: its head is the guide window's plain row), started from what it wore (`H.Seed`), changed live (`Theme.Refresh`). Scene: `settings-looks`.
  The chat's menus keep the shared Frames look (`ns.MenuLook`).
- **Head and shadow:** each header is the guide window's plain head row (the
  player's pick, 2026-12-17, as the damage meter's): the header's ground
  with the guide's divider along its foot (`rule`, `Theme.Wash("divider")`,
  one pixel, BORDER 6 under the hairlines' 7), the selected tab's underline
  on it; no starlit band and no rim, whatever Polestar's Header band and Rim
  say. The docked window's side strip has the same divider along its inner
  edge (`seam`, on the window; none on a floating window, whose strip keeps
  no room). Round header and window
  together, Polestar's window shadow (`H.Shadow` on one hidden texture of
  ours spanning both; cut at the edge, so it never darkens the translucent
  ground; Polestar's Shadow setting, or the chat look's own). Textures of
  ours on the dock or the floating window, no key written; one frame of ours
  on the header's rect (`sizer`) is the floating tabs' foot.
  Divider and shadow rest and warm with the ground (`paintWarm`), so "Fade chat
  when idle" fades them too; switched off, all hidden. At rest the ground is
  "Idle opacity" of Polestar's (`chatRest`, default 0), warm all of it;
  its 1px `border` hairline likewise. The
  player's chat opacity no longer scales it. All of it our textures on the
  window, anchored to the stock grounds (window and button frame), whose
  pieces are hidden and grounds emptied: no stock frame is moved or sized.
  The game still writes the player's opacity and fades into its own
  (emptied) ground; the player's window colour is kept for when it is
  switched off.
- **Tabs:** as the Character window's top tabs (Polestar's shell tab, house
  look): plain text on that header, no box, no ground, the label centred in
  the tab in Polestar's face (`label`'s) at the game's size (the game sizes a
  tab to its text once, and an undocked or whisper tab to the width it read
  then: a larger size would cut the name), `textDim`, the selected one `text`
  over a 2px accent underline across the tab's whole foot (the band's). A
  game look's tab art (Polestar_Looks' `Theme.KitTab`) is not drawn: it
  writes keys on the tab. A docked tab that is not static (a
  window the player made, a whisper's) lies in the dock's scroll frame
  (`FCFDock_UpdateTabs`), a few px above the dock's foot, stretched to 90
  (`FCFDock_CalculateTabSize`) with its label centred: its label, wash and
  underline are moved by the tab's foot
  to the dock's (measured by our driver; the tab itself is the dock's and
  never moved). Switched off, the label's own anchor is back. A whisper tab
  made later (`FCF_OpenTemporaryWindow`, post-hooked) is dressed the same. Label and underline are out of the tab's
  fade (`SetIgnoreParentAlpha`; the game's 0.2 left a label unreadable over
  the world): ours fades them, 0.85 selected and 0.7 the others at rest
  (`TAB_REST`, scaled down below a 35% faded opacity), full with the window's warmth (the header's, docked) or
  hovered, times the alpha above the tab (its parent's). A hovered tab: its
  label unchanged (as a shell tab's) on the hover wash, which lies under the label (BACKGROUND, shown by our driver); in the
  HIGHLIGHT layer it drew over the label and washed it out. Which
  tab is selected is the dock's answer (undocked, or
  `FCFDock_GetSelectedWindow`), never the stock Active art, which shows on
  the combat log's tab until the dock first colours it. A tab the game
  colours (a whisper's) keeps its label colour; its conversation icon is
  desaturated and drawn in Polestar's `icon` colour. The tabs' own fade (0.4
  selected, 0.2 others at rest; 1 and 0.6 on mouse-over; it still fades the
  icon, hover wash and the alerting tab) and the new-message glow stay the
  game's, the glow in the accent.
- **Edit box:** only while typing, the window's footer row, 24px under its
  ground, as the guide panel's footer (the player's pick, 2026-12-17): the
  window's ground carried on under it, the guide's divider on its top, the
  window's edge round the rest, and the window's own foot edge open over it
  (`typing`, set by `paintFocus`, so the two read as one panel). Not typing
  there is no footer, whether the game hides the box (classic chat style) or
  leaves it shown at 0.35 (IM style, the default). Its letter limit stays
  the game's (`visibleBytes` 255); nothing of ours sets one.
- **Combat log:** its filter strip's black band faded, a divider under it.
- **Buttons:** the side buttons (chat menu, channels, voice, speech) and each
  window's minimise, resize and scroll-to-bottom buttons as Polestar's icon
  buttons: the stock plate faded, the hover wash, a Polestar glyph where one
  matches (chat menu `icon-talk`, minimise `chevron-down`, restore
  `chevron-up`, grip `resize`, scroll to bottom `chevron-down`, dock overflow
  `chevron-right`), else the stock icon (channels, the voice states, speech)
  desaturated and drawn in Polestar's `icon` colour; the side strip's
  (chat menu, channels, voice, speech, our social and copy buttons) in the
  accent, as the damage meter's glyphs (2026-12-17). The side strip's icons
  show only while a shown window is warm. Pressed, the glyph nudges 1px;
  disabled, it dims to 35%. The alerts (the channel button's flash, the
  overflow pulse) stay the game's. Scroll to bottom's flash (a stock ADD arrow
  the game plays while the window is scrolled up) is hidden by its vertex colour (the game writes its alpha: `StartFlash` 0, `StopFlash` 1); our glyph takes
  the accent while it plays (post-hooks on `ChatFrameUtil.StartFlash`/`StopFlash`).
- **Social button:** the Quick Join button (`QuickJoinToastButton`) shown at
  the foot of the side strip, just above the chat menu button (2px apart, a
  voice button's 27x26, a 15px friend icon `groupfinder-icon-friend` flat in
  `icon`, the online count copied from the stock count in `textMuted`,
  none at 0), with the strip. Anchored on the menu button, which the game
  keeps at the strip's bottom, it stays inside the strip whether the voice
  buttons show or not; in a voice channel on a window at its minimum height
  (120) the strip is too short for all five and it meets the mute button.
  The stock button cannot move (ChatAlertFrame places it as an alert
  subsystem), so ours is a copy: an icon frame on the strip and a secure
  button of ours over it, placed out of combat by position (rule 10). A
  click opens Polestar's Social window while that module is on (PostClick,
  as our doors), shift-click the stock button; with the module off, or while
  a Quick Join toast shows (its click opens that group), a click is the stock
  button's own (`type1` `click`, its OnClick untainted). The route is set
  out of combat. Its tooltip is the stock one's (Social and its key, the
  shift-click hint on ours, or the disabled reason). The stock button's
  icon, count and highlight are faded; its toasts and queue icon (alpha the
  game animates) and its click area at its old place stay.
- **Copy:** a copy button (Polestar's `compact` glyph, a voice button's
  size, 2px apart) in the side strip just above the social button, faded
  with the strip, and "Copy chat text" at the foot of a tab's right-click
  menu (`MENU_FCF_TAB`, `Menu.ModifyMenu`), open Polestar's copy window
  (`PolestarUIChatCopy`, 560x440, the window skin, movable, Escape closes):
  the strip's button copies the selected docked window, the tab menu that
  tab's window. Every line the window holds (the game keeps 128), oldest
  first, as plain text: colour codes, textures and Battle.net tokens
  stripped, a link its visible text (an item stays `[Name]`). A read-only
  copy box (Polestar's `W.CopyBox`) in a scrolled well, scrolled to the
  newest, all of it selected and focused as it opens, so Ctrl+C copies it;
  a click or drag selects a part (one line). A line the game keeps secret
  (in combat, in instances; rule 3) cannot be read: it shows as "(hidden:
  the game keeps this line secret)" and the hint above says how many.
- **History:** at logout and `/reload` (`PLAYER_LOGOUT`) each permanent
  window's lines (`ChatFrame1`..`NUM_CHAT_WINDOWS`, by index; not the
  combat log, `ChatFrame2`; not the whisper windows, whose index changes)
  are saved per character in `PolestarUICharDB.chat` (`{ at = time,
  [index] = { { text, r, g, b }, ... } }`), at most 500 a window (the game
  keeps 128; a mod that raises it is cut to the newest 500, some 75 KB a
  window). At login they are put back above the new session's lines, their
  colour faded toward grey (`c * 0.6 + 0.2`), under a divider "- previous
  session, 14 Nov 22:13 -" in `textMuted`. Saved again at the next logout,
  a put-back line is stored once at its own colour and the divider is left
  out, so the history rolls on without doubles. Secret lines are never
  stored. A Battle.net name is a token good for one session: its link is
  made plain text and the name "Battle.net friend". The switch "Keep chat
  across sessions" in the copy window turns it off
  (`PolestarUICharDB.chatNoHistory`: nothing is saved, the history is
  forgotten at logout); "Clear history" forgets it now and takes the put-back
  lines out of the windows. Whispers are kept too, only on this computer, in
  the addon's saved variables beside the game's own (`WTF`).
- **How (rules 15 and 17):** neither writes into a chat window's code: no
  hook on `AddMessage` (`ChatFrame1` is an Edit Mode system, rule 17, and a
  `hooksecurefunc` on a frame's method writes a key on it, rule 15), no
  message filter. Lines are read from the window's own buffer
  (`GetNumMessages`, `GetMessageInfo`), so every addon's filters and hooks
  have had their say and there is nothing to keep in step; they are put back
  with the window's own `BackFillMessage` (the call addons write chat with,
  as `AddMessage`) with a mark of ours in the line's extra data (after the
  game's id, access id and line id, which stay nil), and cleared with its
  `RemoveMessagesByPredicate`. Lines lost to a crash or disconnect (no
  logout) are not saved: the game writes saved variables only then.
- **Clipping:** the message frame clips a line that sticks out at its top or
  bottom (a large chat font): half a line under the tabs, a cut descender at
  the foot. That is the game's frame, not ours, and stays: the lines are laid
  from the bottom and clipped by the frame's own `FontStringContainer`
  (`ScrollingMessageFrame.lua`), and the header's ground lies under the
  window, so nothing of ours can cover the cut line without moving or
  sizing the window (an Edit Mode system, rule 17), and a cover of ours
  over the text would darken a band of the translucent ground.
- **Scroll bar:** its track and thumb art faded; a 2px `textMuted` thumb,
  4px `iconHover` under the cursor; the steppers as chevrons.
- **Minimised windows:** as a tab (panel ground, hairline, hover wash); the
  new-message glow stays the game's.
- **Overflow list:** its tooltip border faded under Polestar's ground and
  hairline.
- **Menus:** the tab menu, a channel name's menu and the chat menu button's
  (submenus too), by their tags (`MENU_FCF_TAB`, `MENU_CHAT_FRAME_CHANNEL`,
  `MENU_CHAT_SHORTCUTS`): the style's ground faded, Polestar's ground and
  hairline on a frame of ours on the menu (`ns.MenuLook`), hidden as the
  menu closes (never its `AttachTexture`: CLIENT.md rule 15). Rows, text and highlights stay the game's;
  every other menu (they share pooled frames) stays the game's.
- **Bubbles:** outside instances, chat bubbles in the tooltip look (the
  ground a touch more see-through, the hairline), border and tail faded. In
  instances the game forbids addons to touch them: they stay the game's.
- **Not changed:** the messages' font, size and colours (the chat font size is
  the player's; Polestar's face on the lines read poorly in game); timestamps and channel names (the timestamp is the player's
  `showTimestamps` format, uncoloured, and the channel prefix is built inside
  the message handler: neither can change without rewriting every addon's
  messages or the player's setting); the social (Quick Join) button (plate
  and icon are one atlas the game cross-fades); the chat's popups
  (`StaticPopup`, shared with secure dialogs) and the chat settings window
  (`ChatConfigFrame`).
- **Driver** (`pass`, `changed` in `Modules/Chat.lua`): the full pass runs
  only while something eases, is warm or is pressed, and `LINGER` (0.3 s)
  after a signal; every path that changes what it draws must call `touch()`.
  Signals: `FCF_FadeInChatFrame`/`FCF_FadeOutChatFrame` (the only writers of
  `hasBeenFaded`), `FCFDock_UpdateTabs` (select, dock, undock),
  `FCF_SetTabPosition`, `FCFTab_UpdateColors`, the edit boxes'
  `ChatFrame.OnEditBox*` callbacks, the fight and scale events, the idle
  clock, our own setters, and an eye (an empty frame of ours) under each
  window and tab, the social button and the chat menu button for their
  showing and hiding. At rest one cheap look a frame (`changed`) at what no
  signal tells: the mouse on a tab, an edit box, the social or copy button;
  the mouse button (a pressed glyph); "Fade chat when idle"; the alpha
  above the tabs; the steppers of a scroll bar that shows; the social
  button's place, toast and friend count. Scene: `chat-fade` counts it.
- **Switch:** `/pui chat on|off`, live: off gives back every stock piece at
  once (the tabs' own fade too),
  hides the copy button and its menu item, and leaves the saved history
  as it is (neither saved nor put back while off).

