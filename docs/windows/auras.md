#### Player buffs and debuffs (`BuffFrame`, `DebuffFrame`) — Risk: medium

The game's own aura buttons, restyled in place and never rebuilt
(`Modules/Auras.lua`), in the HUD's look (the unit frames': square, flat, a
thin border, outlined numbers).

**Why restyled, not replaced.** `BuffFrame` and `DebuffFrame` are Edit Mode
systems (`BaseAuraFrameTemplate` on `EditModeAuraFrameSystemTemplate`,
`Blizzard_BuffFrame/BuffFrame.xml`): CLIENT.md rule 17 decides it. Their
place, Icon Size, Icon Limit per row, Icon Padding, Icon Direction, Icon
Wrap, Orientation, Opacity and Visibility are the game's and the player's.
And cancelling a buff is the game's to do: `AuraButtonMixin:OnClick` calls
`CancelUnitBuff`, which addon code may not call in combat; a replacement
would need the secure aura header, which knows none of Edit Mode's settings.
Kept as they are, each button keeps its own handlers: right-click cancels,
hover shows the game's tooltip, a weapon enchant cancels through its own
closure, and the deadly-debuff warning and the private aura anchors (secure)
are untouched.

**Parts** (each aura button: `AuraButtonTemplate`, `BuffFrameTemplates.xml`;
the frames keep them in `auraFrames`):
| Stock part | Ours | How | Gotcha |
|---|---|---|---|
| `Icon` (30 x 30, the client's baked border) | square, cropped 8% | `SetTexCoord`, as `ns.GameIcon` | given back with `SetTexCoord(0, 1, 0, 1)` |
| `DebuffBorder` (an atlas per dispel type, `AuraUtil.SetAuraBorderAtlas`), `TempEnchantBorder` | faded | `SetAlpha(0)`: the game only swaps the atlas and shows or hides them, which keeps the alpha | Edit Mode's Show Dispel Type glyph sits on that border: faded with it (the colour says the type) |
| the border's meaning | a hairline of ours round the icon (Polestar's border size, 2 px at most) | `ns.Hairlines(button, Icon)` + `ns.PaintHairlines`, kept in a weak table | a buff: Polestar's window border (`H.PaintTint`; none with the border off); a debuff: its dispel type's colour, the game's own (`AuraUtil.GetDebuffDisplayInfoTable()`, as item quality keeps the game's meaning); a weapon enchant: the epic colour (the game's border is purple) |
| `Duration` (`GameFontNormalSmall`), `Count` (`NumberFontNormal`) | Polestar's `number` face, outlined, at the game's sizes and colours (gold, white under 90 s) | `H.Face` (Modules/HUD.lua) | never read (rule 3). In zhTW the game swaps the duration's font each frame for long buffs: there it stays the game's |
| The low-time flash (the button's alpha), `Symbol`, the collapse arrow, Consolidated Buffs, the deadly debuff warning, private auras | the game's | untouched | |

**What is read.** Only what kind of aura a button holds (`auraType`,
`isExample`, its frame's `exampleAuraType`: plain strings the game writes)
and a debuff's `buttonInfo.debuffType` through `ns.Clean`: while the client
keeps it secret (combat) the hairline is the plain debuff red.

**No hooks.** The game deals the auras over its buttons again on every change
(an aura gained or lost, the collapse arrow, Edit Mode's examples, which
also set the duration's font again), and rule 17 allows no hook on a system's
buttons: a frame of ours paints the shown buttons again ten times a second
(a few widget calls each; nothing is created after the first pass).

**Edit Mode.** Ours hangs on the buttons, so every setting follows by
itself; the hairlines are sized to one pixel at the button's scale on each
pass.

**Combat.** The buttons are not protected: every call (a texture's alpha,
colour and crop, a font) is allowed mid-fight.

**Switch:** `/pui auras on|off`, live (not in combat): off gives back the
borders, the icon's crop and the fonts at once. No window, so no "..." menu.
Off by default with the gamepad UI.

**Tests:** `tests/lua/stub_auras.lua` (both frames as guarded systems, the
buttons dealt as `AuraFrameMixin:UpdateAuraButtons` deals them, Edit Mode's
settings and examples, a debuff's type secret in combat). Scenes: `auras`
(colours by kind, the secret type, the game's cancel and tooltip, re-dealt
auras), `auras-editmode`, `auras-off`.

**Live checks (not in the preview):** that the icon's crop holds through the
game's own `SetTexture`; that the faded borders stay faded through a
dispel-type change; the look at every Edit Mode icon size; the duration's
size in the vertical orientation; whether a debuff's type is secret in
combat (then every debuff is red there).

##### Target and focus auras: the client's aura container, ours (`Modules/Auras.lua`)

Under our target and focus frames (`PolestarUITargetFrame`,
`PolestarUIFocusFrame`), square aura icons in the HUD's look; the game's
own aura container is veiled. Chosen by the user over keeping the game's
(which cannot be restyled: the stock auras are the client's secure
`Blizzard_AuraContainer`, its buttons intrinsic `AuraButton`s hidden from
addon code) and over showing both.

**Why the client's container (2026-12-19).** The first version was a row of
our own reading `C_UnitAuras`. While auras are secret (combat, an
encounter, a keystone, a PvP match) the client refuses every aura call and
the aura tooltip of a tainted caller ("Auras cannot be accessed when secret
while tainted", CLIENT.md rule 3), so that row hid and the veil lifted:
the player saw the game's target debuffs in every fight. The client offers
addons its own container for this: `CustomAuraContainerTemplate`
(`Blizzard_CustomAuraContainer.xml`, a `ScopedModifier
allowUntaintedCreation` template; its calls are secure delegates). The
client reads, filters, sorts, lays out and refreshes the auras itself
(`UNIT_AURA`, combat and faction changes), in combat too, and fills each
button's registered pieces with values our code never sees. So the veil
holds in combat now. Should the template be missing or refuse us, the old
row stands in (below, "Fallback").

**The container.** `CreateFrame("AuraContainer", "<frame>Auras", ourFrame,
"CustomAuraContainerTemplate")`, made out of combat once our frame exists,
anchored `TOPLEFT` to our frame's `BOTTOMLEFT` at (0, -3), `SetUnit(unit)`.
It sizes itself (`SetSize` through `secretwrap`) and gains the client's
`UntrustedLayoutScriptExecution` aspect once it has groups: nothing of ours
is anchored to it. Its line (`SetFlowLayoutMaximumLineSize`) is our frame's
width, a clean number of ours, set again on our frame's `OnSizeChanged`
(out of combat; in one, after it). Elements and lines 2 apart. It shows,
hides, scales and fades with our frame; a new target or focus is told to it
(`UpdateAllAuras` on `PLAYER_TARGET_CHANGED` / `PLAYER_FOCUS_CHANGED`, as
`TargetFrame.lua` does). Off (either module): `SetEnabled(false)` and
hidden; on: `SetEnabled(true)` and shown, out of combat.

**The groups** (`AddAuraGroup`, none overlapping; the client's filter
strings, `!PLAYER` = not cast by the player):

| Group | Filter | Size | Max | Candidate filters |
|---|---|---|---|---|
| `myDebuffs` | `HARMFUL\|PLAYER\|INCLUDE_NAME_PLATE_ONLY` | 26 | 16 | none |
| `debuffs` | `HARMFUL\|!PLAYER` | 22 | 16 | `{isFromPlayerOrPlayerPet = false}` while the hostile filter is on |
| `debuffsShown` | `HARMFUL\|!PLAYER` | 22 | 16 | `{isFromPlayerOrPlayerPet = true, nameplateShowAll = true}`; the group on only while the hostile filter is |
| `myBuffs` | `HELPFUL\|PLAYER` | 26 | 8 | none |
| `buffs` | `HELPFUL\|!PLAYER` | 22 | 24 | none |

The order (`layoutIndex`): a friend's buffs first, anyone else's debuffs
first, as the game's `RebuildLayoutGroups`. The hostile filter (the game's
`ShouldShowAuraAsDebuff`): on a unit that is not a friend, not a player and
not another player's pet, with `noBuffDebuffFilterOnTarget` off, another
player's debuffs are left out unless the game shows them on every nameplate.
Set again (`SetAuraGroupLayout`, `SetAuraGroupCandidateFilters`,
`SetAuraGroupEnabled`) on a target or focus change, `UNIT_FACTION` (the
unit's or the player's) and `CVAR_UPDATE` of that CVar, only when it
changed, from `UnitIsFriend`, `UnitIsPlayer`, `UnitIsOtherPlayersPet`
through `ns.Clean`: while one is secret the last setup stays. In `pcall`: a
call the client refuses in combat is done again as the fight ends
(`ns.AfterCombat`).

**A button** (the client's `CustomAuraButtonTemplate`, an `AuraButton`).
Once auras are secret the client denies addon code every touch of it
(`DenyTaintedAccessWhenAurasAreSecret`), so everything is built in the
group's `initializeFrame`, which the client calls once per button before
that restriction (buttons come in batches of 10, so possibly mid-fight):
its size, the HUD ground (`bg` at `H.GroundAlpha(H.ICONS)`), the icon
(cropped as `ns.GameIcon`) given to `SetIcon`, a `CooldownFrameTemplate`
inset 1 px (no edge, reversed, countdown numbers on, its countdown in the
`number` face, 11, outlined) given to `SetDurationCooldown`, the stack count
(the `number` face, outlined, bottom right) given to `SetApplicationCount`
(the client shows more than 1), and two hairline sets: the HUD's edge
(`H.PaintEdge`) round every aura, and over it four textures given to
`AddDispelTypeTexture` (style `PreserveAsset`, harmful only, with or without
a dispel type): on a debuff the client shows them in its dispel type's
colour (`AuraUtil.SetAuraBorderColor`, the game's colours; the game's plain
red without one), set even while secret; on a buff they hide. Texts take
their face through `H.SetFace` (CLIENT.md rule 22), never a Polestar
painter. Our pieces are kept in a weak table; no key is written on a
button. The tooltip (the game's aura tooltip, `ANCHOR_BOTTOMLEFT`) and
right-click are the button's own. A theme change repaints them only out of
combat while auras are not secret, each in `pcall`; else as the fight or
the secrecy ends (the dispel set: its thickness only; its colour and shown
state are the client's).

**The veil (CLIENT.md rule 16, the exception).** Out of combat, `SetAlpha(0)`
on `TargetFrame`'s and `FocusFrame`'s
`TargetFrameContent.TargetFrameContentContextual.Auras` and its own
`SetEnabled(false)`, nothing else. It is veiled while both `auras` and
`unitframes` are on and our frame exists, in combat and while auras are
secret too, and given back (alpha 1, enabled) when either is switched off.
A container that is forbidden or refuses the call is left alone, and then
ours stays off (never both). The game's container still lays its rows out,
so the stock cast bar still hangs under them.

**Approximated or missing:** the hostile filter needs a known reaction
(a secret answer keeps the last setup); the player's pet's debuffs count
as another player's on a hostile creature (`PLAYER` is the player's
casts: the game shows its pet's too); nameplate-only debuffs show only when
they are the player's; up to 16 debuffs of each kind and 32 buffs, wrapped
at the frame's width with no line cap (the stock: 16 debuffs, 32 buffs);
the stealable (purple) border on an enemy's buff; Buffs On Top (Edit Mode's
target setting: ours is always under the frame); private auras on the
target; the bosses' auras stay the game's. The countdown numbers follow the
game's own cooldown-numbers option.

**Fallback: a row of ours** (`paintLuaRow`, only without the template): a
plain frame under our frame, as wide as it, up to `LINES` (3) lines, its
icons from `C_UnitAuras` (`GetUnitAuraInstanceIDs` sorted by the client,
`GetAuraDataByAuraInstanceID`, `GetAuraDuration` into the Cooldown,
`GetAuraApplicationDisplayCount`, the tooltip by `SetUnitAuraByAuraInstanceID`),
the same order, sizes, filter and hairlines (the dispel type through
`ns.Clean`). While auras are secret it hides and the veil lifts (as combat
starts, `PLAYER_REGEN_DISABLED`, before the lockdown, and on
`ADDON_RESTRICTION_STATE_CHANGED`).

**Tests:** the container in `stub_auras.lua` (`CustomAuraContainerTemplate`
on `CreateFrame("AuraContainer", ...)`: groups, filter strings, candidate
filters, layout indices, the flow at the line size, the pieces each
`initializeFrame` registered filled from `stub.units[unit].auras`; every
call of ours on a button or its pieces errors while auras are secret, a key
written on a button always; `stub.refuseAuraSetup` refuses the group calls
in combat; `stub.noAuraContainer` takes the template away), the unit aura
API (every call errors while auras are secret), the stock container and its
guard in `stub_unitframes.lua`. Scene `auras-target`: the container under
our frame at its width, the veil, both orders, the hostile filter on a
creature and off on a friend, its CVar and a faction change, sizes,
colours, stacks, the tooltip, both switches, the veil and our auras held in
combat and while secret, a new aura mid-fight, a theme change mid-fight
repainted after it, a refused setup done after the fight, the wrap. Scene
`auras-target-fallback`: the row of ours without the template, the game's
in combat.

**Live checks (not in the preview):** that `CreateFrame("AuraContainer",
..., "CustomAuraContainerTemplate")` works from our code and the buttons
show in a fight with no "Auras cannot be accessed" errors and no blocked
action; whether `AddAuraGroup`, `SetAuraGroupLayout`,
`SetAuraGroupCandidateFilters`, `SetAuraGroupEnabled` and `UpdateAllAuras`
are accepted in combat (a target change mid-fight); whether `CreateFrame`
of a Cooldown and `CreateTexture` on the button inside `initializeFrame`
are accepted (the template's `ScopedModifier`), also for a batch made
mid-fight; that the `!PLAYER` filter string is valid on Forever; the
dispel colours (`PreserveAsset`) and that a buff's dispel set hides; the
countdown's face and size; an aura's sweep direction; the tooltip and its
anchor; that the game's container stays faded through a fight.

**No fold of ours** (tried and taken out, 2026-12-19): Forever has no
`consolidateBuffs` CVar, so the long buffs were folded at login from our
code (`BuffFrame:SetBuffsExpandedState(false)`, later the arrow's `Click()`).
Seen in a raid: that tainted the frame's state, and in a fight its own
timer (`BuffFrame.lua` 543-553, `hideUnlessExpanded`) errored on the secret
aura values "while execution tainted by 'PolestarUI'". Folding is the
game's arrow alone, clicked by the player; it opens again after a reload.

**The stack** (`PolestarUIBuffStack`, the player's pick, 2026-12-19: one
icon for the folded buffs, as the old Consolidated Buffs box): a tile of ours
on UIParent on the arrow's 15x30 spot shifted `STACK_GAP` (4) units right
(on it, it touched the first buff; the gap to the minimap takes it; its
clicks miss the arrow on those 4 units), the arrow's art (Normal, Pushed,
Highlight textures) faded with SetAlpha. Polestar's layers glyph and the
folded count (`numHideableBuffs`, through `ns.Clean`), the glyph dimmed and
the count gone while unfolded. Pointing at it lists the folded buffs with
their time left (`C_UnitAuras.GetAuraDataByIndex`), only while auras are not
secret; in a fight the count alone. Clicks never land on ours
(`SetMouseClickEnabled(false)`): they go to the arrow under it, the game's
code alone. The arrow's click sends no event, so while the pointer is on the
tile it listens for `GLOBAL_MOUSE_UP` and repaints the next frame. Shown while the arrow
is visible and Edit Mode is closed; painted in `flush` (aura, combat and
Edit Mode events), never polled. Scene: `auras-stack`.
