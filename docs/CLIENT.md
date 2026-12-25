# Client rules

What Forever's client does that the preview stub did not, each learnt from a
bug that reached the game. Read this before building a new surface; when a new
rule is learnt, add it here and, where it can be, to the preview
(`tests/lua/stub_client.lua` or a scene in `tools/preview.js`) so the tests
catch it next time.

The design side of replacing stock frames is in [DESIGN.md](DESIGN.md), "The
Replacement Contract".

**Stock frames: a preference, not a ban.** Prefer the stock frame and its
functionality: veil it, follow it, reuse it. Hiding, re-anchoring,
unregistering events on or replacing a stock frame is allowed when needed;
the code comment and `docs/windows/<key>.md` then say why. Two things still
hold: no taint (no protected call in combat; no Lua key, method or hook on a
secure frame unless proven safe) and nothing left broken for the player
(switched off, it is given back). The rules below are what the client does,
facts that stand; their "never" on a stock frame is the safe default. The
"Exception (the user's leave)" entries are documented cases of this; a new one
needs no leave, only the same write-up.

## 1. Never `HideUIPanel` from addon code

**What happened:** the Character window opened beside the stock one.
`HideUIPanel` hands managed panels to `FramePositionDelegate`, a forbidden
frame; from addon code the call silently does nothing.

**Rule:** close a stock panel with its own `Hide()`. The panel manager repairs a
panel hidden that way before it places the next one (`RepairUIPanelState` in
`UIParentPanelManager.lua`).

**Caught by:** nothing automatic (the stub has no panel manager); the live check
for every replaced window is "the stock one does not show, and other panels do
not move aside".

## 2. A font string needs a font before it takes text

**What happened:** the Character window stopped opening. A font string made
with a bare `CreateFontString()` was handed to a stock function that called
`SetText` on it; the client errors "Font not set".

**Rule:** make every font string with `W.Text` (it sets the font). Do not pass
our frames into stock functions to borrow a value when the stock code's own
inputs give it.

**Caught by:** `stub_client.lua` errors on `SetText` without a font, and its
`GetFont` returns nil when none is set, as the client does.

## 3. Secret values in combat

**What happened:** errors opening the Stats tab in combat, in three places:
stock stat maths on a secret number (`MovementSpeed_OnUpdate`), our compare of
a secret `numericValue`, and Polestar's text hook reading secret text a stock
function wrote into our string.

**Rule:** in combat many game values are secret, and any code our addon calls
(stock functions included) may not do maths, compare or read them. So in
combat:
- do not run stock computation from our code; show values read out of combat;
- read those values in the background while out of combat, so a window first
  opened mid-fight still has them, and read again on `PLAYER_REGEN_ENABLED`;
- guard anything that may still be secret with `issecretvalue` before
  comparing it;
- never let stock code write into our `W.Text` strings, in combat or out:
  Polestar's font hook reads the text, and values can be secret out of combat
  too (seen from a background stat read). Stock functions write into a hidden
  row on a game font (`runStock` in Character.lua); only what is not secret
  is copied over.

`pcall` is not enough: a stock function can succeed and leave secret values
behind, and an error inside a secure hook escapes it.

Text in other scripts: a font family (`ns.NameFont`), never a scan of the text.

Geometry can be secret too (5,440 errors from `H.Segment`): a frame anchored
to a StatusBar's fill texture moves with the bar's secret value, so in combat
its `OnSizeChanged` and `GetWidth` give secret numbers. Never feed them to
`SetWidth` or any other Set* call; size such a frame from clean layout numbers
(the unit frames' `layout`). A stock frame's own size can be secret as well:
`TargetFrameSpellBar:GetHeight()` in combat (900 errors from one `~=` in
CastBars.lua; the bar hangs off the unit frame and the secure aura
container). Read no geometry of a stock HUD frame from code that runs in
combat: hang ours on it by anchors and give it constants.

Cooldown times are secret in combat, and `Cooldown:SetCooldown` refuses them
from addon code. Draw a spell's sweep from its duration object
(`C_SpellBook.GetSpellBookItemCooldownDuration` into
`SetCooldownFromDurationObject`), which carries them without our code
reading them (`paintCooldown` in Spellbook.lua).

Auras are not handed over secret: while they are secret (combat, an
encounter, a keystone, a PvP match: `C_Secrets.ShouldAurasBeSecret()`) every
`C_UnitAuras` call of a tainted caller (`GetUnitAuraInstanceIDs`,
`GetAuraDataByAuraInstanceID`, `GetAuraDuration`, ...: the
`RequiresUnitAuraAccess` precondition) and `GameTooltip:SetUnitAuraBy...`
from our code errors outright (3,937 "Auras cannot be accessed when secret
while tainted" from Auras.lua). No addon code may read them then. The way to
show a unit's auras in combat is the client's own container made for addons,
`CustomAuraContainerTemplate` (`Blizzard_AuraContainer`; Modules/Auras.lua,
the target's and focus's): `CreateFrame("AuraContainer", name, parent,
"CustomAuraContainerTemplate")`, groups by filter string and candidate
filters (`AddAuraGroup`), and the client reads, lays out and fills the
buttons itself. Its buttons are denied to addon code while auras are secret
(`DenyTaintedAccessWhenAurasAreSecret`): everything of a button (size,
textures, the Cooldown, fonts, the pieces registered with `SetIcon`,
`SetDurationCooldown`, `SetApplicationCount`, `AddDispelTypeTexture`) is
set up in the group's `initializeFrame`, which the client calls before that
restriction; a later repaint only out of combat while auras are not secret,
in `pcall`. Anchor the container to a frame of ours, never ours to it (it
sizes itself through `secretwrap`). Without the template: show the game's
auras then, and read none (`secret()` in Auras.lua).

The player's own name (`UnitName("player")`, `UnitPVPName`) is secret in
combat too: `GameTooltip:SetText` refuses it. Read it through `ns.PlayerText`,
which keeps the last name read out of combat.
On Forever `UnitName`'s second value is the character's surname, not a
realm: a name is read through `ns.UnitNameText` (into `SetFormattedText`) or
`ns.UnitFullName` (`ns.PlayerText(ns.UnitFullName)`), which join it without
comparing a secret part.

An NPC's name (`UnitName("npc")`, `"pet"`, `"questnpc"`) can come secret too
(Trainer, s448): every NPC window reads it through `ns.Clean` and leaves the
name out when it is nil.

Defense's gear bonus (`UnitDefenseSkill`) was secret in a background read
out of combat: a page painted only out of combat still errored comparing it.
Skill bonuses go through `ns.SkillModifier` (CharacterPages.lua).

**Caught by:** the `character-stats-secret` scene (stats turn secret out of
combat; the rows keep what they read) and the `character-stats-combat` scene (a stub stat that errors in
combat; the tab is first opened mid-fight and must show every stat).

## 4. Protected calls in combat are blocked, and `pcall` does not stop that

**What happened:** `ADDON_ACTION_BLOCKED` from Polestar_Mob_Markers:
`SetPassThroughButtons` on a map marker made mid-fight.

**Rule:** before any call the client protects in combat (frame mouse and
passthrough setup on frames near secure ones, `SetAttribute`, showing or moving
secure frames, `C_SpellBook.PickupSpellBookItem` for a spell dragged out of
our book), check `InCombatLockdown()` and queue it for
`PLAYER_REGEN_ENABLED`. The block is an event, not a Lua error.

Some calls are not blocked but forbidden outright from addon code, in or out
of combat: `PickupInventoryItem` while a spell waits for its item (an enchant,
a sharpening stone, an armor kit) is applying that spell, and
`UseInventoryItem` (right-click use) is protected, and `UseToy` is forbidden
(`ADDON_ACTION_FORBIDDEN`, even out of combat: the Toy Box uses its toys through
the `toy` type, `overToy` in Collections.lua). Hand those to the client's
secure code (a `SecureActionButtonTemplate` button: `*target-slot*` for the
targeting, which the game gates on `SpellCanTargetItem`, and the `item` type for
use), on a button kept off our windows: a window with secure children cannot be
hidden in combat. Place it out of combat over the hovered slot, hand its other
clicks and drags back to the slot, and hide it on `PLAYER_REGEN_DISABLED`
(`overSlot` in Character.lua). Give it a strata above the window's: in the same
strata, a level higher, the game still handed the mouse to the slot under it.

`C_GuildInfo.SetNote` (a guild member's public or officer note) is forbidden
too, even from the player's click (`ADDON_ACTION_FORBIDDEN` from Guild.lua), and
so is the stock popup when our code shows it:
`StaticPopup_Show("SET_GUILD_COMMUNITIY_NOTE", ...)` from addon code leaves the
dialog's `which`/`data` ours, its OnAccept runs tainted and SetNote is refused
(BugGrabber, from `GameDialogDefs.lua` OnAccept). No route of ours reaches it
untainted: `/run` in a secure button's `macrotext` runs insecure (`RunScript`),
the stock note frames take `OnMouseUp` (out of a secure `type=click`'s reach),
and opening the stock roster from our code taints its member info (rule 8). Show
notes read-only; Edit is a secure `type=click` on `GuildMicroButton` (`overNote`
in Guild.lua) that opens the game's window, where the player picks the member.
Caught by: the `guild-member` scene (no popup, Edit greyed with its reason; the
stub's `SetNote` errors on any call).

Calls restricted to a hardware event (`C_LFGList.Search`, `CreateListing`,
`UpdateListing`, `UnitSetRole`, `SendWho`) run only inside a click or key, and
one per event: Group Finder's Post called `CreateListing` then `Search` in the
same click and the Search was blocked (`ADDON_ACTION_BLOCKED`). Make the second
call wait for its own click (Post leaves Browse picked, for Refresh). Stock code
may chain them from events: it is secure, we are not.

**Caught by:** BugGrabber in game; the `spellbook` scene (the stub blocks a
spell pickup in combat, and a row dragged mid-fight picks up nothing). The
`character-enchant` scene checks the secure button lands on the hovered slot, with use only on
a filled one.

## 5. Stock scenes are tuned for stock frames

**What happened:** the character model clipped (a troll) and could not zoom out.

**Rule:** reuse the stock setup (`ModelSceneUtil.SetUpCharacterSheetScene` on
our own `PanningModelSceneMixinTemplate` frame) so every race and form is
framed by the game, then adjust only what our frame's shape changes (the zoom
distances in `showModel`).

**Caught by:** nothing automatic (the preview draws no 3D models); check a tall
race in game.

## 6. Not every client list says when it changes

**What happened:** folding a Currency group did nothing until something else
redrew the page. `C_CurrencyInfo.ExpandCurrencyList` sends no event, unlike
the reputation and skill lists (`UPDATE_FACTION`, `SKILL_LINES_CHANGED`).

**Rule:** after any change we make through the client (fold, watch, select),
redraw at once (`fold` in CharacterPages.lua); never rely on an event to
come back. And a click area covers everything that looks clickable: a glyph in
the gutter sits outside its heading's frame.

**Caught by:** the `character-currency-folded` scene (its stub folds without an
event; the scene clicks the chevron's click area).

## 7. The game opens stock frames for its own reasons, through toggles

**What happened:** starting an enchant from the bags closed the Character
window. The game opens the sheet for a spell waiting on an item
(`ShowCharacterFrameIfMatchesContext`); it checks the stock frame, finds it
hidden (ours replaced it), and calls `ToggleCharacter`, which our hook took as
"close".

**Rule:** a replacement's toggle hook must tell the player's toggle from the
game's "show it". Where the game calls the toggle to show, treat it as
`onlyShow` (the hook in Character.lua reads `debugstack` for that caller).

**Caught by:** the `character-enchant-open` scene.

## 8. Hiding a stock window runs its OnHide as ours

**What happened:** `ADDON_ACTION_BLOCKED` on `MultiBarBottomLeft:SetFrameStrata()`
opening talents in combat, blamed on Polestar_UI, and a talent window that
would not close. The Spellbook and Talents doors closed `PlayerSpellsFrame`
with `Hide()` out of combat; its `OnHide` then ran as our code and wrote the
action bars' grid state (`MultiActionBar_HideAllGrids`: `showAllButtons` on
every bar and button). In combat the stock window's own `OnShow` read those
values, its execution was tainted, and the action bar call was blocked.

**Rule:** never show or hide a stock window whose show/hide scripts touch
secure frames (`PlayerSpellsFrame` does: action bars, micro buttons). Open
ours from doors that run no stock code (`ns.Doors` in Core/Doors.lua): its keys as
override bindings to a button of ours (set out of combat), and a secure button
of ours over its micro button, whose shift-click clicks the micro button from
secure code for the stock window. Opening the stock window from our own code
(a menu entry calling `PlayerSpellsUtil`) taints it the same way: point the
player to the shift-click instead. Doors that only the stock code knows (a
spell or talent link, a new-spell toast) stay the game's.

**Caught by:** the `spellbook` and `talents` scenes: the stub's
`PlayerSpellsFrame:Hide()` errors when addon code calls it, the keys go
through override bindings (refused in combat), and the micro overlay is
checked.

## 9. Hiding a drag's source ends the drag

**What happened:** a spell dragged from our Spellbook stayed on the cursor
when released over an action bar; it took a click on the slot to place it.
The secure button over the hovered row hid itself on `OnLeave`, which fires as
soon as the drag leaves the row, and a hidden source ends the drag before the
release reaches the bar.

**Rule:** a frame a drag can start from stays shown until `OnDragStop`; hide
it then if the mouse has left.

A drag starts a few pixels after the press, often already over the next
row. A button that moves between rows on hover must stay on the pressed row
from `OnMouseDown` until release, and drag the pressed row's spell. Otherwise
a fast drag takes the next row's spell, or nothing.

Both live in `ns.Overlay` (Core/Doors.lua), which the Spellbook rows and the
Character gear slots share: build any new hover button with it.

**Caught by:** nothing automatic (the stub has no drag and drop); drag a spell
or a worn item and release it in game.

## 10. Anchoring a secure frame to a frame protects that frame

**What happened:** `ADDON_ACTION_BLOCKED` on `ProfessionMicroButton:Enable()`
in combat, blamed on another addon (OpenMap) whose map toggle ran the game's
`UpdateMicroButtons`. Our secure overlay was anchored to the micro button
(`SetAllPoints`), which made the micro button protected, so the game's own
`Enable()` of it was blocked whenever tainted code led there.

**Rule:** never anchor a secure frame of ours to a Blizzard frame. Place it
by position, relative to `UIParent`, out of combat (`ns.Doors` in Core/Doors.lua
copies the micro buttons' rects when a few reads each frame show a change, and
after a fight).

**Caught by:** the `talents` scene checks the overlay is not anchored to the
micro button and still covers it.

## 11. Hiding the stock crafting window ends the trade skill

**What the source says:** `ProfessionsFrame`'s `OnHide` calls
`C_TradeSkillUI.CloseTradeSkill()` (`Blizzard_ProfessionsFrame.lua`). Closed
under ours the way the other windows are, it would end the trade skill ours
shows, and every recipe read after would come back empty.

**Rule:** a stock window whose hiding ends what it shows is never opened at
all: stop its open where the game routes it
(`GameEvent.UnregisterInternalEvent("TRADE_SKILL_SHOW")` in Crafting.lua) and
open ours on the same event. Ours then closes what the stock window would
(`CloseTradeSkill` as it hides), and closes itself on the game's
`TRADE_SKILL_CLOSE` without closing it again.

**Caught by:** the `crafting` scene (the routing stub records the unregister)
and the `crafting-cooldown` scene (closing ours closes the trade skill once;
the game's close does not close it twice).

## 12. A frame 0 wide has no rect

**What happened:** the Professions window showed its ground and the profession
tabs, nothing else. Its sidebar was set 0 wide (`W.Shell` with `sidebar = 0`)
and hidden; the shell hangs the main column (band, body, footer) off the
sidebar's right edge, and the client gives a frame of no width no rect, so
nothing anchored to it was placed or drawn. The stub placed it anyway.

**Rule:** never anchor anything to a frame of size 0. To drop a shell's
sidebar, anchor `f.Main` to the window itself, past the rail when there is
one (`ns.Plain` in Core/Shell.lua).

**Caught by:** the `professions` scene checks the main column is anchored to
the window.

## 13. A trait node's `canPurchaseRank` ignores its cost

**What happened:** twice (Talents, then the Legacy tree), every open talent
showed in full colour with no point to spend. The client's
`canPurchaseRank` says whether a rank could go in, not whether the player
can pay for it; the stock button also checks the cost against the points on
hand (`TalentButtonSpendMixin:CanPurchaseRank`).

**Rule:** a talent can take a point now only when `canPurchaseRank`, its
prerequisites (`meetsEdgeRequirements`) and its cost
(`C_Traits.GetNodeCost` against `GetTreeCurrencyInfo`'s quantities) all
allow it. Colour, the click and the tooltip hint all follow that
(`lit` in Talents.lua, `canTake` in Legacy.lua).

**Caught by:** the stubs' `canPurchaseRank` ignores points as the client's
does; the `talents-spend` and `legacy-tree` scenes check that with no point
left an unlearnt talent is greyed and a click spends nothing.

## 14. Never hide the stock world map after the game opened it

**What the source says:** the game opens `WorldMapFrame` through doors only
its own code knows: quest tracker clicks and "Show on map", world quest and
bonus objective clicks, map, event and world quest links, `/mappin`, the
minimap's zone text, NPC map interactions (`WORLD_MAP_OPEN`, registered on
`WorldMapFrame` itself) and the spirit healer. None goes through `GameEvent`,
and a link handler cannot be registered twice (`LinkUtil`'s `assertsafe`).
The only way to take them is a post-hook that hides the stock map, which runs
`WorldMapMixin:OnHide` as our code: `MapCanvasMixin.OnHide` and every data
provider's `OnHide`, `QuestMapFrame_OnHide`, `OnUIClose`,
`C_Map.CloseWorldMapInteraction` and `UpdateMicroButtons`
(`Blizzard_WorldMap.lua`). That leaves tainted canvas, provider and quest log
state behind, which the stock map's own `OnShow` and pin setup
(`SetPassThroughButtons`) read when the game opens it in combat;
`MaximizeUIPanel` and `RestoreUIPanelArea` do nothing from tainted code; and
the open and close sounds play and the read emote flickers.

**Rule:** take only the doors that run no stock code (keys and the micro
button, `ns.Doors`). Every door only the game's code knows stays the game's,
and opens the stock map; never hide it after the game opened it from our code.
The player's click on a secure button of ours that clicks its own close button
(`WorldMapFrame.BorderFrame.CloseButton`; `WorldMapFrame.CloseButton` is set
only for the gamepad) runs that as the game's code: the switch button does
(Core/WindowMenu.lua).

**Exception, the map's head beside OpenMap** (`Addons/OpenMap.lua`,
docs/addons.md "OpenMap"): on the stock map OpenMap shows, ours writes four
anchors, nothing else of its geometry: the title spacer's bottom-right (67 ->
96, in a post-hook on the spacer's `SetPoint`, inside the game's own
`UpdateSpacerFrameAnchoring`, before its canvas fit), the nav bar's top-left
and bottom-right (again after `Minimize`/`Maximize`), the quest log's
top-right; all given back when switched off. Never in combat (the scroll
container holds protected pins, rule 10), never in a battleground or arena
(given back on the way in), never the canvas (`ScrollContainer`) or
`WorldMapFrame`'s place, size or scale. Why: OpenMap #472 found that the
map's anchors and scale written by addon code left its clicks tainted in a
battleground (Report AFK from a group member's dot blocked) and stands down
there itself; the spacer's anchor is one OpenMap already writes from its own
code and the game writes again securely on every opening.

**Caught by:** the map scenes' stub `WorldMapFrame` is only ever shown by the
game's own bindings; only `worldmap-switch` hides it, by its close button.
`stub_openmap.lua` errors on any place, size or scale of the map's frames
from our code but those four anchors out of combat.

## 15. A stock frame other code writes into is restyled, never replaced

**What the source says:** `GameTooltip` is filled by secure code (action
buttons, spell flyouts, the world map) and by every addon that adds a line.
A tooltip of ours in its place loses their lines; a stock function or method
replaced, or a key written on the tooltip or its NineSlice, taints what the
secure code reads next.

**Rule:** restyle such a frame only through widget calls that write no Lua
value on it: fade its art's pieces (`SetAlpha` on the NineSlice's pieces),
add textures of our own to it (kept in a weak table keyed by the frame, never
as a key on it), set a status bar's texture or a font object's face. Re-apply
in a post-hook on what resets the style (`hooksecurefunc`
on `SharedTooltip_SetBackdropStyle`, which every hide runs), never by
replacing it. Read no line or value of the tooltip: in combat they can be
secret (rule 3).

Art the game itself fades (the chat windows' ground and border, whose
alpha `FCF_SetWindowAlpha` and the mouse-over fades write) cannot be faded
with `SetAlpha`: the next fade writes over it. Hide the pieces the game only
fades while shown, empty a piece whose alpha must stay live
(`SetTexture(nil)` on the chat ground), and draw our own ground instead:
Polestar's, soft at rest and full while the game fades the window in (read
from `hasBeenFaded`, from a frame of our own; `Modules/Chat.lua`). A frame
other code types into (the chat edit box: slash commands, macros) gets no
script hook; read its state (`HasFocus`) from our own frame. Docked chat tabs
are children of `GeneralDockManager` (LOW strata) below `ChatFrame1`
(frameLevel 5), so anything of ours drawn on the window above its ground
covers the tabs: header art goes on the dock.

The game's menus (Blizzard_Menu) are pooled frames every menu shares, and a
menu frame refuses `CreateTexture`. Restyle one only by its tag
(`Menu.ModifyMenu`, then the root's `AddMenuAcquiredCallback`), with art
on a frame of our own on the menu (`ns.MenuLook`, `ns.MenuPiece`), hidden
with it, so no other menu inherits it; what was faded is reset by the pool
when the menu closes. Never call the menu's or an item's `AttachTexture`
from our code: it writes the compositor's lists and the shared texture
pool tainted, and the menu code that walks them next runs as ours (s526:
opening a second damage meter menu closed the first and ran the session
menu's generator tainted, "numeric conversion on a secret number" on its
durations). Read an item's pieces by index (`item.leftTexture1`): the
compositor keeps them in its own table, where `rawget` finds none. Chat
bubbles come only from `C_ChatBubbles.GetAllChatBubbles()`, which leaves out
the forbidden ones (every bubble in an instance); never touch a frame whose
`IsForbidden()` is true.

`ScrollingMessageFrameSecureMixin`'s `SetFading`, `SetTimeVisible`, `SetFadeDuration` and `ResetAllFadeTimes` (Blizzard_SharedXML/ScrollingMessageFrame.lua) are secure elevation barriers: called from tainted code they run as if untainted, so they are ours to call on any chat window, `ChatFrame1` included and in combat too (Chat's "Messages stay", `lines`/`reveal` in Chat.lua). Never write the game's chat fade globals (`CHAT_TAB_*_ALPHA`, `CHAT_FRAME_FADE_*`): the chat code reads them tainted. A chat window's own alpha (`ChatFrameN:SetAlpha`) is never written by the game; Chat's idle hide uses it and gives back 1 when switched off.

Colour regions of ours under a stock frame with `Theme.Color`/`Theme.Wash`, never `W.Color`/`W.Text`'s colour: Polestar's full repaint defers a hidden region's colour by `HookScript("OnShow")` on its nearest hidden ancestor, which can be the stock frame (Widgets.lua `defer`/`hider`; `Addons/OpenMap.lua`).

**Exception (the user's leave):** `QuestFrame:UnregisterEvent(...)`,
`LootFrame:UnregisterEvent(...)` and `InspectFrame:UnregisterEvent(...)`,
only on those three frames and only for their own open events
(`QUEST_GREETING`, `QUEST_DETAIL`, `QUEST_PROGRESS`, `QUEST_COMPLETE`;
`LOOT_OPENED`; `INSPECT_READY`), so the game's frame never opens beside ours
(the inspect frame's `OnHide` would also clear the data ours shows,
`ClearInspectPlayer`).
It is a widget call that writes no Lua value on the frame. Nothing else on
these frames is touched: no hook, no hide, no key written.

**Exception (the user's leave), the Who list:** from
`Modules/GroupFinderWho.lua` only, `LFGWhoListFrame:UnregisterEvent("WHO_LIST_UPDATE")`
while the Group Finder module is on (at login, and on `ADDON_LOADED` of
`Blizzard_GroupFinder_VanillaStyle` when the frame comes later), and
`RegisterEvent("WHO_LIST_UPDATE")` again when it is switched off (live). The
stock list's handler (`LFGWhoListMixin:UpdateWhoList`) shows `LFGParentFrame`
on every Who result sent to the UI, so the game's window would open beside
ours on each of our searches; ours opens on its Who page on that event
instead (a long `/who` typed in chat too). Same kind of call as above, on that
one frame and that one event only.

**Exception (the user's leave), the tooltip card:** from
`Modules/Tooltips.lua` only, on a tooltip with our look (a `NineSlice`, not
forbidden, not embedded: no `IsEmbedded`), from the all-types
`TooltipDataProcessor` post-call of a Unit or Item fill (before the game's
`Show`), with clean values only. Allowed there, and nothing more:
- `SetAlpha(0)` on the tooltip's own line font strings
  (`<tooltip>TextLeft<i>`, `TextRight<i>`) of its head (a unit: the lines before the first quest line of that fill's `TooltipData` lines; an item: its name line and the lines after it of a head type (`ItemBinding`, `ItemQuality`, `ItemLevel`, `ItemUpgradeLevel`), or every line down to its slot line (`EquipSlot`) when that comes within its first six lines and before any section) and of a quest title or party member line (line type `QuestTitle`, `QuestPlayer`), with
  `SetAlpha(1)` on the same strings at the start of every fill, on every
  hide (the style-reset post-hook while hidden) and when switched off. The
  card never changes a faded line's text, hides, moves or re-anchors it, or
  changes its font object (but the quest lines below): the game lays it out and sizes the tooltip by it,
  and an addon that reads a line (the unit's name on line 1) still finds it.
- `SetFontObject` on a faded quest title or party member line
  (`QuestTitle`, `QuestPlayer`): a font object of ours, the body face 6 px
  taller, so the game lays the line out taller and ours, drawn on its bottom,
  has room above it (the game keeps every line 2 px from the next, which left
  a party's quest block cramped); its own font object given back with its
  alpha (every fill, hide, switch-off). Past the "prefer stock" rule by
  choice: the text stays the game's, nothing is moved or hooked, and the
  game's next fill sets its own fonts anyway. Objective lines are not touched.
- `SetPadding(right, bottom, left, top)`: the game's own right, bottom and
  left kept (read through `ns.Clean` from `GetPadding`), a top of ours
  computed once per fill from clean numbers (font sizes, the head's rows),
  so the head drawn over the faded lines has room; set again after the game's own padding pass (a post-hook on the global `GameTooltip_CalculatePadding`, which `GameTooltip_OnShow` runs after the post-calls and which clears or sets all four sides), given back with `ClearPadding()` on the next fill, hide or switch-off (the game clears it
  on every hide too, `GameTooltip_OnHide`, `SharedTooltip_OnHide`).
- `SetMinimumWidth(w)`: the head's width, measured on our own strings, never
  below the minimum read before (clean); that minimum given back the same way.
- `SetAlpha(0)` on the tooltip's health bar (`tip.StatusBar`), `SetAlpha(1)`
  the same way. Ours is a frame of ours on it (`SetIgnoreParentAlpha(true)`,
  so it shows and hides with the game's), in the card's head; its fill's
  right edge is the game's fill texture's, carried by anchors (rule 3:
  nothing read).

Everything the card shows is ours (font strings and textures on a frame of
ours on the `NineSlice`), its text from the unit and item APIs (`UnitName`,
`UnitEffectiveLevel`, `UnitReaction`, `UnitCreatureType`, `UnitRace`,
`UnitClass`, `GetGuildInfo`, `C_Item.GetItemInfo`,
`C_Item.GetDetailedItemLevelInfo`) and the fill's `TooltipData` (a head
line's, a quest title's or a party member's `leftText`, `leftColor`, `type`), each through
`ns.Clean`: nothing secret is compared or shown, and a unit whose name is
secret gets no card (the game's lines as they are). Still forbidden on the
tooltip: any hook but the post-call and the `SharedTooltip_SetBackdropStyle` and `GameTooltip_CalculatePadding` post-hooks, a replaced method, a Lua key on it, its lines or its bar;
`Hide`, `SetPoint` or `SetParent` on a line or the bar; touching a line
another addon adds (every line past the fill's `TooltipData` lines keeps its
alpha and text) or a frame another addon puts on the tooltip; a forbidden
tooltip; the card on an embedded one. Why it is safe: an alpha, the padding
and the minimum width are widget properties, not Lua keys, written with
clean numbers (the client's `SecretArgumentsAddAspect` on `SetPadding` and
`SetMinimumWidth` marks only secret ones); the game never writes or reads a
tooltip line's alpha or the health bar's (no `SetAlpha` on them in the
source), writes padding only for an embedded item or bottom text
(`GameTooltip_CalculatePadding`) or a style's padding, and clears it on
every hide, so ours never outlives the fill it was set for.

**Caught by:** the `groupfinder-who-door` scene (the stub's Who list shows
the game's window on the event; on, late load, off and on again). The `tooltips` scene: another addon's hook adds its line, the
look holds through a style reset (embedded and back), and switched off, the
stock art and fonts are back. The `tooltips-unit`, `tooltips-quests` (a party's quest block: the roomy lines' pitch, given back on a hide) and `tooltips-item`
scenes (the card: the head lines faded with their text kept, the padding,
another addon's line after ours unfaded, all given back on a hide). The `chat` scene: a filtered message and
another addon's `AddMessage` line show, a new whisper window is restyled,
our ground is soft at rest and full while the game fades the window in, and switched off, the stock art is back;
beside it, the tab menu is restyled and the next menu on the same pooled
frame is the game's, and a forbidden bubble is never touched.

## 16. The stock unit frames stay, as Edit Mode's proxies

**What the source says:** `PlayerFrame`, `TargetFrame`, `FocusFrame` and
`PetFrame` are secure unit buttons and Edit Mode systems; `PartyFrame` and
`BossTargetFrameContainer` are systems holding secure unit buttons (the
pooled party members, `Boss1TargetFrame`..`Boss5TargetFrame`). `EditModeSystemMixin:OnSystemLoad`
(`Blizzard_EditMode`, `EditModeSystemTemplates.lua`) replaces their
`SetPoint`, `ClearAllPoints`, `SetScale`, `Hide` and `SetShown` with its own
(the Hide override breaks snapped frames, writing into other systems); Edit
Mode places them from the layout (`ApplySystemAnchor`), scales them (Frame
Size), sets their alpha (Opacity) and draws its selection box on them (their
`Selection` child, `AnchorSelectionFrame`). They also carry other frames: the
pet frame and totems hang off `PlayerFrame`, combo points
(`ComboFrame`) and the target of target off `TargetFrame`, and the game's
target auras, status and raid icons sit in their `Content.Contextual` layer.
Hiding, moving, scaling or reparenting one, or unregistering its events,
would taint Edit Mode's state, end what hangs off it, and leave Edit Mode
nothing to show the player.

**Rule (Modules/UnitFrames.lua; the preferred veil):** the stock unit
frames we replace stay shown, where Edit Mode puts them, with their events.
Out of combat, from our code, only:
- `EnableMouse(false)` on the frame (its clicks are ours now);
- `Hide()` on the two plain child frames that hold its art and bars:
  `PlayerFrameContainer` and `PlayerFrameContent.PlayerFrameContentMain`
  (the target's and focus's `TargetFrame...` alike);
- `SetAlpha(0)` on the status icons in its `Contextual` layer, which stay
  where the stock frame is while ours are placed elsewhere (they leaked: the
  zZ, the target's skull, PvP circle and crown floated over nothing): the
  player's whole `PlayerFrameContentContextual` (a plain frame; the game
  never writes its alpha); on a target, focus or boss the
  `TargetFrameContentContextual` pieces but its `Auras` (`PvpBackgroundIcon`,
  `HighLevelTexture`, `LeaderIcon`, `GuideIcon`, `RaidTargetIcon`,
  `BossIcon`, `QuestIcon`, `PvpIcon`, `PrestigePortrait`, `PrestigeBadge`,
  `PingIconFrame`, `NumericalThreat`: the game only shows and hides them);
  ours draw them from the unit API;
- the targets of target (`TargetFrameToT`, `FocusFrameToT`: no system, but
  children of one) faded with `SetAlpha(0)` and their mouse off;
- the pet frame's and a party member's pieces, which the game only shows
  and hides, faded with `SetAlpha(0)` (`PetPortrait`, `PetFrameTexture`,
  `PetName`, `PetFrameHealthBar`, `PetFrameManaBar`; `PetFrameFlash` and
  `PetAttackModeTexture`, whose vertex alpha the game writes (a texture's
  alpha is that one value, so a fade would not hold: the attack pulse showed
  round our pet), emptied with `SetTexture(nil)` and given back with their
  atlas, which the game never sets again; a member's `Texture`, `VehicleTexture`, `Flash`, `Name`,
  `HealthBarContainer`, `ManaBar`, `PartyMemberOverlay.Status`), and a
  member's `Portrait`, which the game re-alphas at low health, hidden;
  the plain frame holding `PetHitIndicator` and `PetName`
  (`PetHitIndicator:GetParent()`, whose alpha the game never writes; the
  string's own it writes every frame) faded too: ours shows the hit text.
  The status icons too: a member's `PartyMemberOverlay` `LeaderIcon`,
  `GuideIcon`, `PVPIcon`, `Disconnect`, `RoleIcon`, its `ReadyCheck.Texture`
  (the `ReadyCheck` frame's alpha `ReadyCheck_*` writes, its texture's never),
  and its `NotPresentIcon` with `EnableMouse(false)` (ignoreParentAlpha, its
  own tooltip); `PetFrameHappiness` with `EnableMouse(false)`, set again the
  next frame after `UNIT_HAPPINESS` and the player's `UNIT_PET` (its
  `UpdateHappiness` sets its tooltip scripts again). Ours draw them (the
  pet's happiness is a `PetFrameHappinessTemplate` of our own). The party's
  auras: their plain `AuraFrameContainer` (a member's and its pet's: the
  game's pooled aura buttons) `ClearAllPoints`/`SetPoint` onto our frame and
  back to its XML point (nothing of it is protected or anchors anything
  secure; the game only lays its buttons out in it and sizes it). A member's
  pet (`PetFrame`, a secure unit button) as a member: mouse off, its
  `Portrait`, `Texture`, `Flash`, `Name`, `HealthBar` faded, the bar's hover
  off. A boss frame is veiled as the target's;
- `SetMouseMotionEnabled(false)` on the faded bars (TextStatusBar,
  `enableMouseMotion`: its `OnEnter` shows the unit's tooltip): the targets
  of target's `HealthBar` and `ManaBar`, `PetFrameHealthBar`,
  `PetFrameManaBar`, a member's `HealthBarContainer.HealthBar` and `ManaBar`.
  Alpha never stops the mouse: anything faded that takes it still shows the
  game's tooltip over ours, so every faded veil drops its mouse too.

**Exception (the user's leave), the target's and focus's auras:** from
`Modules/Auras.lua` only, out of combat (the change; the veil holds through
combat and secrecy while ours is the client's aura container, rule 3; with
the fallback row of ours, read while auras are not secret, it is given back
on `PLAYER_REGEN_DISABLED`, before the lockdown),
`SetAlpha(0)` (and `SetAlpha(1)` to
give it back) on `TargetFrame`'s and `FocusFrame`'s
`TargetFrameContent.TargetFrameContentContextual.Auras`, the client's secure
aura container, and with it its own public `SetEnabled(false)` (`true` to
give it back; `AuraContainerSharedMixin`, a secure delegate): faded, its
buttons still took the mouse and showed the game's `AuraButtonTooltip`
beside ours; off, it parses no aura and drops them. Nothing else of it: no
`Hide`, no mouse call, no anchor, no key, nothing on its buttons (they are
out of addon code's reach). Why: a
container of ours under our own target and focus frames shows those auras
in the HUD's look (the client's `CustomAuraContainerTemplate`, rule 3; or
a row of ours, every `C_UnitAuras` value handed over unread), and the game's
container, which cannot be restyled, would show each a second time. Why it
is safe: an alpha is a widget property, the game never writes or reads that
container's alpha (`TargetFrame.lua`, `TargetFrameAuraContainer.lua`), its
layout still runs (the stock cast bar hangs off its rows), and switched off
(either module) the alpha is 1 again. A container that refuses the call
(`pcall`) or is forbidden is left alone and ours does not show. The bosses'
containers are not touched.

`Hide`, `Show`, `SetShown`, `SetPoint`, `ClearAllPoints`, `SetScale`,
`SetSize`, `SetParent`, `SetScript` or `UnregisterEvent` on the frame itself
taint Edit Mode (above) and are protected in combat: none is used; one would
need a proven-safe case written up here. Switched off, the same calls give
everything back.

Ours never anchor to a stock frame (rule 10). By default they are placed by
Polestar: UI's mover mode, from `PolestarUIDB.places` (per Edit Mode layout,
read only; `ns.Place`, docs/movers.md), out of combat; a group's first place
in a layout is read once off the stock frame's `Selection` box, so an
upgrade keeps Edit Mode's. The stock frames stay where Edit Mode puts them,
and what the game hangs off them (totems, combo points, the status icons,
the cast bars) stays there. With "Placed by: Edit Mode"
(`PolestarUIDB.unitPlacement[group] = "editmode"`) each is placed on the
system's `Selection` box (GetLeft, GetTop, size and effective scale) and
fills it, which Edit Mode lays where the stock frame's body is, so the box
the player drags in Edit Mode is where ours are. A party member or boss sits on its own
stock frame (a boss on its body); one the game has not shown yet, where its
system will stack it. While Edit Mode shows the party, boss or pet frames
with no unit, ours stand in with the player, as the game's do. They are
placed on login, on
`EDIT_MODE_LAYOUTS_UPDATED` (the next frame: a layout switch, a reset), every
frame while Edit Mode is open (`EventRegistry` "EditMode.Enter" to
"EditMode.Exit": a drag, a Frame Size change), and as it closes; they copy the
system's alpha (Opacity). Placing a secure frame is protected (rule 4): in
combat it waits for `PLAYER_REGEN_ENABLED`. Every other Edit Mode system
frame (minimap, action bars) keeps rule 17.

**Caught by:** the stub's aura container (`psStockAuras`) errors on every
guarded call but `SetAlpha` out of combat, and on `SetEnabled` in combat (the `auras-target` scene veils
it and switches it off, gives it back with either module off, holds it in combat and while auras
are secret; `auras-target-fallback` gives it back as combat starts and while secret;
`stub_auras.lua` errors on every aura call while they are, and its stand-in for the client's
aura container on every touch of ours on a button while they are).
`tests/lua/stub_unitframes.lua` errors on any of those calls
on a stock unit frame from addon code, and on any move, size, show or
attribute change of a protected frame in combat; the `unitframes-editmode`
scene drags and resizes the stock boxes and switches layouts, the
`unitframes-combat` scene applies a layout mid-fight, `unitframes-group`
veils the pet, party and boss frames and places ours on them,
`unitframes-group-editmode` has ours stand in and follow a drag,
`unitframes-off` checks everything comes back, `unitframes-icons` fades
the stock status icons and gives them back, `unitframes-partypets` moves
the party's aura rows onto ours and back (the stub refuses Blizzard_PingUI's
forbidden `UnitPingIconFrameTemplate`, as the client does: "Cannot create a
forbidden frame from a tainted context"), and `unitframes-move`
places a secure frame's holder only after a fight.

## 17. Edit Mode system frames: never Hide/SetPoint/SetScale/reparent; fade art with SetAlpha; follow settings through the stock frame

**What the source says:** every Edit Mode system (`MinimapCluster`,
`MainActionBar`, the `MultiBar*` bars, `StanceBar`, `PetActionBar`,
`BagsBar`, `MicroMenuContainer`, `QueueStatusButton`,
`MainMenuBarVehicleLeaveButton` and the others built on
`EditModeSystemTemplate`) has `EditModeSystemMixin:OnSystemLoad` write
`SetScale`, `SetPoint`, `ClearAllPoints`, `Hide` and `SetShown` as Lua
keys on it (`Blizzard_EditMode/Shared/EditModeSystemTemplates.lua`). A call
of ours runs the override as our code: `SetPointOverride` re-snaps the frame
(`SetSnappedToFrame`, `EditModeManagerFrame:OnEditModeSystemAnchorChanged`),
`HideOverride` runs `BreakSnappedFrames`, which writes into every other
system snapped to it, and `SetScaleOverride` moves the frame and runs
`ManageFramePositions`. All of that is then tainted, the action bars and their
secure buttons with it, and the player's layout is no longer the one Edit
Mode saved. The bars' buttons are secure (`SecureActionButtonTemplate`):
their place, size, parent and attributes are the game's.

**Rule:** a HUD piece Edit Mode places is restyled in place, never hidden,
moved, scaled or rebuilt. On a system frame, its children and the secure
buttons in it: no `Hide`/`Show`/`SetShown`, `SetPoint`/`ClearAllPoints`,
`SetScale`/`SetSize`, `SetParent`, `SetAttribute`, `EnableMouse`, no
`hooksecurefunc` on their methods and no Lua key. Only, as rule 15: fade an
art region with `SetAlpha` (art the game swaps with `SetAtlas` keeps it),
empty one whose alpha the game writes (`SetTexture(nil)`, given back with
its atlas), add textures and font strings of ours (`CreateTexture`, kept in a
weak table), set a font string's face (`Theme.SetFace`), swap a mask
(`Minimap:SetMaskTexture`, `RemoveMaskTexture`), and put frames of ours
under the frame (`Polestar.CreateFrameUnder`). Edit Mode's settings are
read from the stock frame (`GetSettingValueBool`), and what ours draws
follows them by hanging on the stock frame and repainting on
`EDIT_MODE_LAYOUTS_UPDATED` and `EditMode.Exit`, never by moving the
stock frame. A secure button the game makes later (a spell flyout's) is
restyled out of combat. `SetAlpha(0)` is allowed on an action button's own
state frames and textures whose alpha the game never writes (cast, interrupt,
reticle, cooldown flash, autocast, proc alert): `Modules/ActionStates.lua`.

**The way to move or size one:** change its entry in the player's saved layout
and let the game apply it: `C_EditMode.GetLayouts`, `SaveLayouts`, then
`SetActiveLayout` with the same index (saving alone applies nothing). None of
these is protected; we call them out of combat only, never on a preset and never
while Edit Mode is open. Seen in game (2026-12-25): the game applies it at once
through `EDIT_MODE_LAYOUTS_UPDATED`, and `EditModeManagerFrame.layoutInfo` and the
systems' `systemInfo` stay secure (`issecurevariable`). Only through
`ns.EditLayout`: `Layouts.lua` and `Modules/EditModeMovers.lua`
(`docs/movers.md`).

**Exception (the user's leave), the minimap's screen clamp:** from
`Modules/Minimap.lua` only, `MinimapCluster:SetClampRectInsets(...)` to
the visible map square's edges inside the cluster's box, re-set by
`hooksecurefunc(MinimapCluster, "UpdateClampOffsets" | "UpdateSystemSetting",
...)` on the instance (so it follows Edit Mode's own insets and every
setting that moves the map), and given back as the game's (the Selection's
edges) when switched off. Edit Mode clamps the cluster by its box, which
holds the stock header strip and ring margin, so our square could never
reach the screen's edge. Why it is safe: `MinimapCluster` is not protected
(no secure template; nothing secure is anchored to it); the clamp rect is a
widget property, not a Lua key; Edit Mode only writes it
(`UpdateClampOffsets`) and never reads it back; `hooksecurefunc` runs after
the game's code with no taint, and the cluster's place, size and saved
layout stay Edit Mode's. Nothing else on the cluster is relaxed.

**Exception, the minimap header's hover:** from `Modules/Minimap.lua` only,
`SetMouseMotionEnabled(false)` on the header buttons it fades while our map
shows (`MinimapCluster.ZoneTextButton`, `Tracking.Button`, `GameTimeFrame`,
`IndicatorFrame.MailFrame`, `AddonCompartmentFrame`), `true` otherwise:
faded, they showed the game's tooltips over nothing. Their clicks stay the
game's (the zone's opens the map, rule 14). None is protected, and the game
never sets their mouse (`Blizzard_Minimap`); ours stand in (the corner
icons, the zone name's tooltip).

**The damage meter is not restyled:** ours is built (`Modules/DamageMeter.lua`,
the player's pick, 2026-12-16), fed by `C_DamageMeter`, and the game's
meter is switched off by its own option (`damageMeterEnabled`, as Details
does), never hidden or moved. What its data allows addon code (seen in game,
2026-12-16): out of combat every field is clean except `specIconID`
(always secret: hand it to `SetTexture`, never compare it to 0); in combat
names, amounts, per second, GUIDs, `sourceDisplayType`, a session's
`maxAmount`, `totalAmount` and `durationSeconds` are secret
(`classFilename`, `isLocalPlayer`, `deathRecapID`, `classification` never
are); `GetSessionDurationSeconds` and `GetAvailableCombatSessions` stay
clean; `AbbreviateLargeNumbers` takes a secret and gives one back;
`GetCombatSessionSourceFromType`/`FromID` refuse a secret GUID from addon
code (a player's breakdown waits for the fight's end).

**Exception (the user's leave, approved), the cooldown viewers' square sweep:**
from `Modules/CooldownViewer.lua` only, `Cooldown:SetSwipeTexture(...)` on
the `Cooldown` child of the items in `EssentialCooldownViewer`,
`UtilityCooldownViewer` and `BuffIconCooldownViewer` (PolestarUI's `Media/cooldown-swipe-<size>`, white with a 2-texel clear margin, while
our square icons show; given back as the templates' own
`Interface\HUD\UI-HUD-CoolDownManager-Icon-Swipe` when switched off). The
game's rounded sweep on our square icon would leave its corners uncovered.
Why it is safe: the swipe texture is a widget property, not a Lua key; the
game sets it only in the item templates' XML and never again (it writes
`SetSwipeColor` and `SetDrawSwipe` on every refresh, and those stay its own);
nothing on these items is protected. No other call on the items is relaxed.

**Exception (the user's leave), the HUD fade:** from `Modules/Fader.lua`
only, `SetAlpha(k)` on the system frame itself of `MainActionBar`, the
`MultiBar*` bars, `StanceBar`, `PetActionBar`, `PossessActionBar`,
`MinimapCluster`, the two status tracking bar containers,
`MicroMenuContainer` and `BagsBar`, in combat too (`SetAlpha` is no
protected call), and `HookScript("OnEnter")` on the frame and its children
two deep that already have an OnEnter or mouse motion (a new OnEnter would
give a container mouse motion). Why it is safe: an alpha is a widget
property, not a Lua key, and the game writes none of these frames' own alpha
(their art and buttons' alphas, which it does write, are not touched); the
systems that have an Opacity setting (buffs and debuffs, the cooldown
viewers, the resource display, the unit frames) are left out, so Edit Mode's
Opacity is never overwritten. Switched off (the setting, or the piece's
module), the alpha is 1 again.

The one exception is rule 16's veil on the stock unit frames we replace
(`PlayerFrame`, `TargetFrame`, `FocusFrame`, `PetFrame`, the party members,
`Boss1TargetFrame`..`Boss5TargetFrame`): exactly the calls rule 16 lists
(`EnableMouse(false)` on the frame, `SetMouseMotionEnabled(false)` on its
faded bars, `Hide()` on its two art and bar children, `SetAlpha(0)` on the targets of target and the pet's and party's
art regions and the stock status icons, `EnableMouse(false)` on the party's away icon and the pet's happiness, `ClearAllPoints`/`SetPoint` on the party's aura containers, `SetTexture(nil)` on the pet's two flashes), out of combat, from `Modules/UnitFrames.lua`. Nothing else
of this rule is relaxed for them.

**Caught by:** `tests/lua/stub_editmode.lua`: the minimap and action bar
stubs guard every system frame, container, secure button and art region,
and a call above or a key written from Polestar: UI's files errors, the
minimap clamp exception aside (`stub.hookAllowed`; the cluster's guard
lets `SetClampRectInsets` through, every other system frame's does not;
`SetAlpha` from `Modules/Fader.lua` passes, the `hud-fade` scene) (the
`minimap-editmode` and `actionbars-editmode` scenes change Edit Mode's
settings; `actionbars-combat` restyles a new flyout only after combat).
The aura and cast bar stubs (`stub_auras.lua`, `stub_castbars.lua`) guard
their frames, buttons and regions the same way (the `auras*` and
`castbars*` scenes), and `stub_cooldowns.lua` the four cooldown viewers,
their pooled items and regions (the sweep exception aside: `SetSwipeTexture`
is not guarded; the counts' `GetText` is; the `cooldowns*` scenes).
The stock unit frames are guarded by `tests/lua/stub_unitframes.lua`
instead (rule 16), which lets through only the veil's calls.

## 18. A stock item button template made by addon code: register its clicks, place it yourself

**What happened (live check, Bags):** a button made from addon code with
`CreateFrame("ItemButton", name, holder, "ContainerFrameItemButtonTemplate")`
(holder `SetID(bag)`, button `SetID(slot)`) picked up on a left-click and
showed its tooltip, but a right-click did nothing, in or out of combat, and
nothing was blocked. The template's `OnLoad` registers
`"LeftButtonUp", "RightButtonUp"`, yet that did not take on our button;
after `b:RegisterForClicks("AnyUp")` from our code, right-click used the
item out of combat and in combat with no `ADDON_ACTION_BLOCKED`. The
template also anchors itself `BOTTOMRIGHT` of its parent (`<Anchors>` in
`ContainerFrame.xml`): it sat under the micro menu.

**Rule:** after making a stock item button from a template, call
`RegisterForClicks` yourself, and `ClearAllPoints` before placing it. The
click itself stays the template's: never `SetScript` one of its scripts,
never write a key its mixin reads (`bagID` through `SetBagID`, `SplitStack`,
...); extra behaviour by `HookScript` only (`makeWell` in Bags.lua).

**Caught by:** `tests/lua/stub_bags.lua`: its template takes left-ups only
until `RegisterForClicks`, starts on the `BOTTOMRIGHT` anchor, and errors on
a mixin key written, `SetBagID` or a script replaced from our code; its
`UseContainerItem` errors with our code on the stack. The `bags` scene
right-clicks a slot and checks its one anchor.

## 19. A stock frame the game keeps opening is parked under a hidden frame, never hidden

**What happened:** the Bags hooks closed every stock bag frame the game
opened with its own `Hide()`. Its `OnHide` then ran as ours
(`ContainerFrameSettingsManager:MarkBagsShownDirty` writes a key), the next
stock open read it, and the stock item buttons' `SetBagID` ran tainted: their
in-combat use would be blocked, so switching Bags off had to wait for
`/reload`.

**Rule:** where the game's own code opens a stock frame ours replaces (the
toggles, `OpenAllBags` from trade or an enchant, `CloseAllBags`), reparent
that frame to a hidden frame of ours while ours is on, as a bag addon's
"UI hider" does. The client runs a frame's `OnShow`/`OnHide` only when its
visibility changes, so under a hidden parent the game's `Show()`/`Hide()`
change only its shown flag: the stock code keeps its state (`IsBagOpen`
says what it says), nothing of it shows, no script of it runs, and no Lua key
is written from our code. Ours follows the game's calls with post-hooks.
Constraints:
- Reparent only a frame that is hidden (`not IsShown()`): moving a shown one
  in or out changes its visibility and runs its script as ours. One shown
  when ours switches on is parked once it closes.
- Given back (switched off): `Hide()` it first while still parked (no script
  runs), then its own parent: given back shown, it would show and run its
  `OnShow` as ours.
- Keep its strata and level across `SetParent` (as
  `FrameUtil.SetParentMaintainRenderLayering`), and give the hidden frame
  `SetAllPoints(UIParent)` if the stock code anchors to its parent's corner.
- Not for an Edit Mode system frame (rule 17) or a protected frame, and not
  for a window whose script must run (an NPC window whose `OnHide` ends the
  interaction): those keep rules 8, 11 and 17.

So the switch is live both ways (`park`/`unpark`, `M.Apply` in Bags.lua).

**Caught by:** `tests/lua/stub_bags.lua`: its stock frames run `OnShow`/
`OnHide` only on a visibility change (`SetParent` included) and report one
run with Polestar: UI code on the stack. `bags-off` switches on with the
stock bags open, off with them parked open, and on again;
`bags-barclick` checks the bag bar's clicks never show a stock frame.

## 20. A nameplate's frames are pooled: hook the mixin table or a global, never the instance

**What the source says:** the client makes the base plates (`NamePlate1`..)
and reuses them; `NamePlateDriverFrame` hands each a `UnitFrame` from a pool
(`NamePlateUnitFrameTemplate`, `Blizzard_NamePlates.lua`), sets its unit,
and on `NAME_PLATE_UNIT_REMOVED` clears it and puts it back for the next
unit. The template's mixin (`NamePlateUnitFrameMixin`) is copied into a
frame when the frame is made. Friendly plates in instances come from a pool
of forbidden frames addon code never gets.

**Rule:** restyle plates as rule 15 says, per pooled frame (our art in a weak
table keyed by the `UnitFrame`, made once, kept across units), and hook no
plate frame, the driver or a `UnitFrame` instance. Follow the game with events
(`NAME_PLATE_UNIT_ADDED`: the driver's handler runs first, so the plate
already has its `UnitFrame`; on `NAME_PLATE_UNIT_REMOVED` it is already
gone) and with post-hooks on globals the game calls by name
(`CompactUnitFrame_UpdateHealthColor`, filtered to our frames). A fade with
`SetAlpha` survives the game's re-layout (`UpdateAnchors` swaps atlases,
which keeps alpha). If a reset no event covers turns up, post-hook the mixin
table at load: it reaches every frame the pool makes after it, and plates are
made after login. Never touch a frame whose `IsForbidden()` is true, and call
nothing that sizes or places plates (`C_NamePlate.SetNamePlateSize`, hit-test
and stacking calls): those are the game's.

**Why not per instance:** FlareUI hooks each `UnitFrame`
(`hooksecurefunc(unitFrame, "UpdateAnchors", ...)`), which works on this
client: `hooksecurefunc` keeps the game's call secure. But it writes a method
key on a frame the pool hands to the game's code and to every other plate
addon (rule 15: no key on a stock frame), and each pooled frame needs it once
(a tracking table). The global and the mixin reach the same calls with
nothing written on a plate.

**Caught by:** `tests/lua/stub_nameplates.lua`: its pool copies the mixin in
when a frame is made, so a hook on the mixin set later misses older frames;
a hook, a key, a move, size, show, hide, reparent or script on any plate frame
or region from Polestar: UI errors, textures take only `SetAlpha`, and a
forbidden plate errors on any use.

## 21. A 1-pixel edge of ours does not snap to the pixel grid

Every edge texture we make one physical pixel thick (a border's four edges,
`Theme.Border` on a frame of ours, `ns.Hairlines`, a divider, a rim, a tick)
goes through `ns.Crisp`: `SetSnapToPixelGrid(false)` and
`SetTexelSnappingBias(0)`, once, when it is made.

**Why:** snapped, the client rounds an edge's two sides to the pixel grid on
their own. At a fractional scale (the Menu scale times the UI scale) an edge
exactly one pixel thick lost whole sides: the talent icons' top and bottom
borders were gone row by row, though each edge measured one pixel
(`Theme.Pixel`) and drew above the icon. Off the grid the same edges drew
in game at once. Polestar does the same for its capsules and map pins.

**Not** on stock textures (rule 15), and not on fills or icons (unsnapped,
their edges blur).

**Caught by:** the stub records `snapToPixelGrid` and `texelSnappingBias`;
`talents-stray` (each talent's border and its rank chip's) and `castbars`
(the bars' hairlines) assert every edge is off the grid.

## 22. A string that may hold a secret takes its face through `H.SetFace`, never `Theme.SetFace`

Polestar's `Theme.SetFace` queues a string whose addon face (path, size,
flags) it has not drawn yet, and a frame later sets its text again
(`Fonts.again`: on a fresh client start some first strings drew blank).
That reads the text and compares it (`text ~= ""`), which errors on a
secret: "attempt to compare local 'text' (a secret string value, while
execution tainted by 'Polestar')". The error stops it before it marks the
face drawn, so every later string in that face queues it again: caught in
game 2026-12-17 at 124 a session, the game's buff timers and counts (re-faced
by `H.Face` on each aura update) holding their secret durations in combat,
and the portrait's hit numbers (a new size per hit). So any string that can
hold a secret (a stock aura's Duration or Count, a cooldown's countdown, the
portrait's feedback, the damage meter's texts) takes its face through
`H.SetFace` (HUD.lua): the same font, set directly, no retry. `H.Face` uses
it. Polestar's own strings (`W.Text`) are its business; a window's
`Theme.RetextLater` only reads strings made with `Theme.Font`.

## Reading errors from the game

With !BugGrabber installed, every Lua error and blocked action is saved, with
its stack, on `/reload` or logout to:

`D:\Battle.net\World of Warcraft\_forever_\WTF\Account\JAMESWHAT1\SavedVariables\!BugGrabber.lua`

Each entry carries a `session` number; only the newest session's entries are
new.
