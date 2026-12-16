#### Unit frames (`PlayerFrame`, `TargetFrame`, `FocusFrame`, their `ToT`, `PetFrame`, `PartyFrame`, `Boss1TargetFrame`..`Boss5TargetFrame`) — Risk: high

The first HUD element. Phase 1: the player, target, target of target, focus
and focus's target; phases 2 and 3: the pet, the party (four members) and the
bosses (five), in Polestar's look, (flat bars, a
square portrait, the name over the bars). Ours are secure unit buttons of our
own (`Modules/UnitFrames.lua`), built from the HUD kit (`Modules/HUD.lua`);
the stock frames stay, as the game's Edit Mode proxies (docs/CLIENT.md,
rule 16). Compact party and raid frames are restyled in place (a later
phase); the party members' pets stay the game's until then.

**Why replaced, not restyled.** Restyling in place (rule 15) cannot move or
resize anything, so the stock layout (round portraits, bars where the
stock art puts them) would stay. The user chose our own frames and gave
leave for rule 16: the stock frame is kept and only veiled.

**Layout.** Each group has a size (the Unit frames tab's width and height
sliders, 60-400 x 16-120, per Edit Mode layout as the scale is:
`PolestarUIDB.unitSizes[layout][group] = {w, h}`, unset = the default; a
layout seen for the first time copies the last one's). The defaults are the
compact look: player, target, focus 192 x 40, pet 112 x 24, targets of
target 120 x 20, a party member 120 x 53, a boss 192 x 66 (its stock body).
The layout works at any size in that range. Placed by Polestar it is the
frame's size, times its scale, and Move frames' box follows it; placed by
Edit Mode it is centred on the stock box (below), and its first place by
Polestar is centred there too. The power strip is 4 units (a party's 6),
a tenth of a taller frame.
- **Player, target, focus (slim):** 192 x 40. 1 in (inside the hairline):
  the portrait square (the
  frame's height less the hairlines, no hairline of its own) on the outer
  side (left for the player, right for target and focus, mirroring the
  stock), 1 apart from the health bar, which fills the rest over the
  power strip under a 1px `border` hairline. On the health bar (one row; two
  when the frame is made 44 units or more over the strip: the level and name
  on top, the value bottom right, each with the bar's width): the name
  (Label, text) 4 in from its left, for target and focus after a level chip
  (Small, textDim; the player shows none): the level with the rank as a
  suffix, "25", "25+" elite, "25R" rare, "25R+" rare elite, "??" for an
  unknown level (a world boss shows only "??", the stock skull's
  convention, no letter), and the value at the far end (Number, text). The name ends
  where the value starts.
- **Target of target:** one 20-unit bar (the stock one's width, 120), its
  name on it (Label); no portrait, power or value.
- **Party member (block):** its stock frame's 120 x 53, no portrait: the
  health fill full height over the power strip (the hairline between;
  every member's, as
  the stock party frame shows every member's mana bar),
  the name top left (Small, text, 3 in), the percent bottom right (Small,
  textDim). The group role top right, in the game's own icon
  (`roleicon-tiny-tank`, `-healer`, `-dps`, 12 units, 5 in: exactly where
  the stock member frame has its `RoleIcon`, so the game's, under ours, never
  shows beside it), from `UnitGroupRolesAssigned` through `ns.Clean` (none
  with no role or while secret), on `GROUP_ROSTER_UPDATE` and
  `PLAYER_ROLES_ASSIGNED`; the name ends before it (the game's, veiled). The fill is the member's
  class colour whatever Polestar's "Class colour" says
  (`H.UnitColor(unit, true)`; the default fill while the class is secret).
  Its other icons: Status icons below. The player's own role icon: none
  (Forever's player frame never shows it: `PlayerFrame_ShowRoleIconInsideInstances` is false).
- **Pet (slim, smaller):** the player's slim look (bare portrait 1 in, the
  name and value on the health bar, the power strip under a hairline,
  the same ground, edge and threat glow) at 112 x 24 (the pet's box width):
  its portrait 22, about 0.6 of the player's. Name and value Small, on one
  row (two from 26 units over the strip). The value is
  the percent whatever `statusTextDisplay` asks.
- **Bosses (unchanged):** a boss its stock
  frame's body (192 x 66 at the bosses' small scale, 0.75): 2 in, a line with
  level, rank and name, the health bar with its
  text, a power bar with its value centred. Bosses have no portrait, as the
  stock ones have none.

All text is outlined with a hard shadow, as on the transparent guide window
(HUD rule). At 192 wide, with the value showing (Status Text always on,
"Both": "12.4K | 62%") and a level chip, a target's name has about 45
units (Label): "Hogger" or "Kurzen" fit, "Defias Thug" does not and ends in
an ellipsis in the client. With the value on mouse-over (the game's
default) the name has the bar. The bosses' line keeps the rank
words.

**Colours** (from the player's Polestar theme, never fixed):
- Ground: the scheme's `bg` at the HUD's opacity (`H.GroundAlpha`: Polestar's
  Background opacity, or the unit frames' look's own: `H.UNITS`, their override on the Unit frames tab, else the Frames look's), edged by Polestar's window border (`H.Edge`: its colour or
  the accent, `windowBorder`; its size 1-4 px, the first pixel inside, the rest outward, as Theme.Border lays a window's; none with the
  border off, a tint still shows). Untinted, Polestar's window shadow round
  it as the window painter lays it (`H.Shadow`: 16 out, dropped 4, at the
  shadow token's alpha times the ground's + 0.1; `H.ShadowColor`: on in its look). The bars' tracks are `bg` at the same opacity over it,
  so missing health reads dark. The hairline turns `danger` round the player's frame in
  combat, and takes the game's threat colours (`GetThreatStatusColor`) round
  a unit the player has threat on, with a glow: four gradient strips and four rounded corners (`H.GLOW` = 8 px, 0.455 alpha at the
  frame, the hairline 0.65 (`H.GLOW_PEAK` 0.7 x `H.THREAT_ALPHA` 0.65), clear at the far edge) drawn outside the frame as textures, so the frame's size and Edit Mode
  rect do not change; each corner is a quarter disc of 8 one-pixel rows (horizontal gradients, no overlap). The player's own combat edge has no glow.
- Level chip colour as stock's `TargetFrameMixin:CheckLevel` (TargetFrame.lua:283): on an attackable unit the difficulty colour
  (`C_PlayerInfo.GetContentDifficultyCreatureForPlayer` through `GetDifficultyColor`: grey, green, yellow, orange, red), gold
  (1, 0.82, 0) on a friendly one, `QuestDifficultyColors.impossible` red on "??" (stock shows an untinted skull); a secret level
  keeps `textDim`. Stock's colours are fixed, so they do not follow the scheme.
- Health: the `sky` token (the header band's blue, under its stars; follows every scheme); with Polestar's "Class colour" on (`ui.classAccent`,
  Theme.FollowsClassAccent), a player in their class colour. An enemy in
  `danger`, a neutral creature in `warning`, each taken `H.DEEP` (0.45) of the
  way to the ground `bg` (`H.UnitColor(unit, classed, true)`): the guide
  window, the HUD's model, keeps its strong colours to accents, and a full
  `danger` fill shouted over the night ground and washed out the outlined
  name on it (nameplates and tooltips keep the full colours). A dead, offline or tapped unit
  in `textMuted`. The 1px seam between health and power is the guide window's
  rule between its parts (`Theme.Wash("divider")`). Incoming heals continue the fill in its own colour, 45%
  toward white at 70%; shields (absorbs) after them in `text` at 55%; heal
  absorbs eat into the fill from its end in `shade` at 55% (the fill
  darkened). End glows, as stock's (`OverAbsorbGlow`,
  `OverHealAbsorbGlow`): shields past the missing health light a 2-unit
  strip inside the health bar's right end in `text`, heal absorbs past the
  health one inside its left end in `danger` (stock's 16-unit additive glow
  overhangs the bar's end; ours stay inside it). The client's secret
  "clamped" flags go straight into `SetAlphaFromBoolean`; a client without it
  shows none.
- The player's frame as a window head: its health fill is the header band's sky and the sparkle its stars, so the stars go with Polestar's Header band off (`H.Band(H.UNITS)`: `Theme.ShowsBand`, or the unit frames' own "Starlit band"), and the accent rim with its thrown light runs along the frame's top over the bars (`H.Head` with `band = false`, on a frame of ours above the health bar, never on the secure button's own regions; Polestar's Rim setting or the unit frames' own "Accent rim", the house style only). A band of its own under the fill would make missing health read as health, so it has none. The rim is painted on a theme change and a new layout only, never with a health or power event. Scene: `unitframes-head`.
- Stars (the "Stars" setting, `PolestarUIDB.unitframes.sparkle`: "stars", the default; "band"; "none"; a save from when it was a switch: true is the default, false "none"; `M.Sparkle()`), on the player frame only, in the `star` token with its alpha, static, with Polestar's band (`H.Band(H.UNITS)`):
  - "stars": five four-pointed stars at the health bar's right end, added (`SetBlendMode("ADD")`), each placed and sized in bar heights (`H.STARS`: x left of the end, y off the middle, size, alpha; tried on the player frame in game) and shown only where it fits on the bar. The art is `Media/star4.tga`: a white copy (alpha kept, each pixel's brightest channel as grey) of the Celestial look's arrow twinkle (Polestar_Skins, `Celestial/Media/Chrome/arrow-particle.tga`), so every look has it and the `star` token tints it.
  - "band": Polestar's night-sky stars
  (`Theme.Media("band-stars")`): the whole constellation (band x 655-945, y 12-76) at the bar's right end, filling its full height, unstretched (cropped from its left if the bar is narrower), its left quarter a second texture fading to clear (`SetGradient`); none on a bar under 24 high (Halo and Hearth have none on their band, so
  none here).
- Missing health (the "Missing health colour" row, a Polestar `kind = "color"` row with `alpha`, path `polestarui.missingHealth`: `{r, g, b, a}`, unset = default): the health track in that colour and opacity via `H.SetTrack(b, a, tint)` (`M.MissingTrack`); repainted on `SETTING_CHANGED` for the path and every `Theme.OnChanged`. Unset: the ground at the frames' alpha, as before. The power bar keeps the ground.
- Reduce motion (Polestar's `ui.reduceMotion`): bars snap, no glide, and the trail follows at once, no hold (`HUD.lua`).
- Smooth bars (the "Smooth bars" setting, on): health and power glide to a
  new value (`SetValue(v, Enum.StatusBarInterpolation.ExponentialEaseOut)`,
  the client's own easing, which takes secrets); a new unit in a frame
  (target, focus, roster, pet, vehicle changes) and the targets of target
  snap. Everything hanging off a fill rides along.
- Damage trail (the "Damage trail" setting, on): health just lost stays in
  `danger` for a moment, then drains to the new value. A second StatusBar
  (`bar.trail`, under the health bar) is given the same secret health 0.4 s
  later and eased (`ExponentialEaseOut`; no interpolation: it jumps). It is
  drawn only past the new health: a clip frame anchored to the fill edge of an
  unseen bar (`trail.psAim`, holding the track) that takes the health at once,
  one maximum for all three (`H.SetTrail(..., max)`). On a loss the fill drops
  and the trail shows the lost chunk; on a gain its end is below the new
  health, so no red shows ahead of a fill easing up (Smooth bars: before the
  clip, a heal right after a hit showed a red sliver at the bar's right end
  until the fill caught up). No value is compared or subtracted, so it
  works in combat the same as out. A new unit in a frame snaps it. Stock's
  `AnimatedHealthLossMixin` (player frame) does the maths on health, which
  addon code cannot in combat.
- Gain (with the damage trail, its mirror): health just gained shows in
  `success` from the trail's end to the fill's end, over the fill, until the
  trail catches up (0.4 s hold, then eased). A texture with no value of its
  own: a frame from the bar's left to the fill's end, clipped from the trail
  fill's end (`trail.psGain`); on a loss the trail ends past the fill, so it is
  empty. Incoming heals hang off the fill's end, so the two never overlap.
- Power cost (the player's frame): while the player casts, the spell's cost
  in the bar's power (`C_Spell.GetSpellPowerCost` on `UNIT_SPELLCAST_START`)
  eats into the power fill from its end in `shade` at 55% (darkened: the
  power colours are light), cleared when the
  cast stops, fails, is interrupted or succeeds unless another cast still
  runs (`UnitCastingInfo`), as stock's `UnitFrameManaCostPredictionBars_Update`.
- Power (`H.PowerColor`): a Polestar token per power type, near the game's
  hue, so the strip follows every scheme and sits calmly by the health fill:
  mana `npc` (a soft blue, clear of the health's `sky`), rage `danger`,
  energy `warning`, focus `place` (warm), runic power and maelstrom `spell`
  (ice), insanity and fury `dungeon` (violet), lunar power `item`, pain
  `achievement`. Any other type (or a token the scheme lacks) wears the
  game's own colour (`PowerBarColor`) mixed halfway to `textMuted`.
- Skins: the game skins (Hearth, WoW Forever, Blizzard, Classic) wear the
  game's bar fill (`UI-StatusBar`), the house skins a flat one; grounds,
  hairlines, wells and text follow each skin's palette.

**Placement** ("Placed by", per group: player, target, target of target,
focus, focus target, pet, party, bosses; `PolestarUIDB.unitPlacement[group]`,
the Unit frames tab's "Unit frame places", with a scale slider per group).

*Polestar* (the default; [movers.md](../movers.md)): each group has one box
in Polestar's Move frames (`/pui move`) and a
place per Edit Mode layout (`ns.Place`, `PolestarUIDB.places`). The party and
the bosses hang in holders of ours (`PolestarUIPartyFrames`,
`PolestarUIBossFrames`: plain frames, never hidden, their box the group's),
stacked by us 10 apart, member 1 at the top. A group's first place in a layout
is centred where the stock box stands then (party member 1, boss 1), at its Frame
Size (`o.seed`; at login retaken once Edit Mode has said its layout), so an
upgrade keeps Edit Mode's places; after that the stock frames are never read
for it, and Edit Mode's unit frame boxes move only the proxies and what
hangs off them (totems, combo points, the status icons, the cast bars; the
player's cast bar while "Lock to Player Frame" is on stays by the stock
frame: unlock it to move it in Edit Mode). A secure frame (or holder) is
placed and scaled out of combat; a change in a fight lands after it. While
Move frames is up, a frame with no unit (target, focus, their targets, pet,
party, bosses) stands in with the player; a fight's pause gives the units
back after the fight (a unit attribute is protected).

*Edit Mode* (the escape hatch; before 0.4 the only way): no box of ours, the
scale slider greyed. Ours sit centred, at their size, on the stock frame's `Selection` box: read (GetLeft, GetTop, size,
effective scale), never anchored (rule 10). Placed on login, on
`EDIT_MODE_LAYOUTS_UPDATED` (a layout switched or reset, next frame), every
frame while Edit Mode is open (the player drags the stock box; ours move with
it, the box drawn over ours), as Edit Mode closes, and the next frame after
the player's `UNIT_PET` or vehicle swap (the game lays the pet frame out in
its managed container). A stock frame with no points (the pet frame before
its first pet, or between that container's `ClearAllPoints` and `Layout`)
is never read: it would read as its parent's corner, the screen's top left,
so ours stay where they were. Frame Size is the stock
frame's scale and Opacity its alpha: ours copy both. Per-layout positions are
Edit Mode's own. While open, Edit Mode's "Target and Focus" option targets
and focuses the player, so ours show there too. In combat a move waits for
`PLAYER_REGEN_ENABLED` (protected). The targets of target follow the stock
ones, which hang off the target and focus frames. A party member or boss sits
on its own stock frame, which the game lays out in its system (`PartyFrame`,
a VerticalLayoutFrame, `spacing` 10 or 26 with party pets;
`BossTargetFrameContainer`, 10 apart); one the game has not shown yet stands
where the system will stack it (its top left, index by index), and keeps the
last rect it was shown at. While Edit Mode is open with no unit there, the
game shows the pet frame, the bosses (`isInEditMode`) and the party (its
"Party Frames" option, `ArePartyFramesForcedShown`) with stand-ins: ours
stand in with the player too, and go back to their units as it closes.

**Stock parity.**
| Stock | Ours |
|---|---|
| Health and power bars, values | ours, from the client's secret values (StatusBar, SetFormattedText, AbbreviateNumbers, UnitHealthPercent) |
| Status text: `statusText` (always or on mouse-over), `statusTextDisplay` (NUMERIC, PERCENT, BOTH, NONE) | the same CVars: NUMERIC "12.4K / 20.0K", PERCENT "62%", BOTH "12.4K \| 62%" (SetFormattedText, the pipe escaped); NONE (the game's default, with `statusText` 0) is NUMERIC on mouse-over, as stock; a party block always shows its percent. Power text follows them too, on by default (the "Power text" setting), right-aligned at the health value's x (centred on the power bar on every frame, in its own unclipped frame above both bars; on a slim frame's 4 px strip it overhangs): PERCENT "65%", BOTH "2600 | 65%"\| 65%" (`UnitPowerPercent` on `CurveConstants.ScaleTo100`, secret-safe), else the value |
| Dead, Ghost, Offline | the health text says so; bar in textMuted |
| Name, level, `??` skull, elite/rare/boss dragon | name, level ("??" for the skull, in its red), rank word; the stock skull is veiled |
| Portrait | square 3D model (2D game portrait while the unit is out of sight); the setting turns it off. The model loads only for another unit (its GUID; while that is secret, on the events that change the unit), its portrait camera set before `SetUnit` and again on `OnModelLoaded`, kept at alpha 0 until then (a quarter second at most), so the unframed model never shows |
| Hit text on the portrait (player, pet: `PlayerFrame...HitIndicator.HitText`, `PetHitIndicator`, `CombatFeedback_OnCombatEvent` on `UNIT_COMBAT`) | ours over the portrait's model, centred, in Polestar's number face, outlined: stock's words, colours (magic yellow, heals green, energize blue) and sizes (crit 1.5, glancing/absorb/block/resist 0.75, immune 0.5) on half the frame's height, faded as stock's (0.2 in, 0.7 held, 0.3 out; an OnUpdate only while it shows). The units stock listens to (player and vehicle; pet and player), so a vehicle shows on its frame. Stock gates it on nothing and so does ours (always shown, as on the game's own frames), except with the portrait setting off. The amount is secret: `BreakUpLargeNumbers` into `SetFormattedText`, never compared (a secret amount under ABSORB, BLOCK or RESIST is taken as a full one: the word). The stock pet's text is veiled with its plain frame (rule 16); the player's goes with its hidden Main |
| Heal prediction, absorbs, heal absorbs | the client's calculator (`CreateUnitHealPredictionCalculator`, `UnitGetDetailedHealPrediction`): incoming heals up to the missing health, shields up to what is still missing after them, heal absorbs up to the health, netted against the heals (stock's maths, done by the client on secrets); the over-absorb and over-heal-absorb end glows from its clamped flags. Without the calculator: the plain totals |
| Mana cost prediction (player) | the cast's cost eating into the power fill (above) |
| Threat (glow), combat flash | the hairline's colour; the threat glow is gradient strips outside the frame |
| Status icons (the Contextual layer, a party member's overlay, the pet's happiness) | veiled on the stock frames (rule 16) and drawn on ours: see Status icons below; the bosses' auras stay the game's |
| Target and focus auras | a row of ours under our target and focus frames, the game's container veiled ([auras.md](auras.md); rule 16's exception) |
| Cast bars (target, focus, player) | the game's own, restyled in place where the game puts them ([castbars.md](castbars.md)) |
| Combo points, totems, pet frame, alternate power | the game's own (they hang off the stock frames, which stay) |
| Left click targets, right click opens the unit menu, click casting, pings | secure attributes (`target`, `togglemenu`), SecureUnitButtonTemplate, PingableUnitFrameTemplate; every button of ours is put in `ClickCastFrames` (Clique and the like bind ours, the veiled stock ones take no mouse) |
| Tooltip on hover | GameTooltip:SetUnit |
| Vehicle swap | the player frame shows the vehicle; clicks follow `toggleForVehicle` |
| Target of target: the `showTargetOfTarget` option; hidden with no unit or a dead target | the same CVar; a state driver `[@targettarget,noexists][@target,dead] hide; show` |
| Pet: shown with a pet, the player in a vehicle; happiness; attack mode; pet cast bar | unit watch on `pet`, `toggleForVehicle` (shows the player); the happiness icon on ours (the game's template), the stock one veiled; the pet cast bar (`PetCastingBarFrame`, its own frame) stays; attack mode's red pulse is veiled (our edge does not show it) |
| Party: shown in a group, not in a raid, not with Raid-Style Party Frames; offline, dead; out of phase or in another group (faded to 0.6); leader, guide, role, PvP, ready check, summon, phasing icons; auras; party pets | a state driver `[group:raid] hide; [@partyN,exists] show; hide`, standing down with Raid-Style Party Frames; the texts; the stock member's alpha copied; the icons on ours (Status icons); the game's auras and party pets stay |
| Boss: shown while the boss exists; level `??`, Boss rank; threat; cast bars | unit watch on `bossN`; the level line; the edge; the game's boss cast bars stay |
| Edit Mode: position, layouts, Frame Size, Opacity | Opacity followed; position and size per layout in Move frames (placed by Polestar, first read off Edit Mode's), or followed (placed by Edit Mode) (above) |
| UI modes (cutscene, pet battle, spectator: `C_Roleset`, Blizzard_UIModes) hide the `unitFrames` roleset | every frame of ours is tagged `unitFrames` (`SetRolesets`, as `PlayerFrame.xml`, `TargetFrame.xml`, `PartyFrame.xml` tag the stock ones; boss frames too, as oUF does): protected, so set once out of combat (`M.Apply`), never in combat. What hangs off ours (the aura rows) goes with them |

**Status icons** (`icons`, `placeIcons`): the stock frames stay where Edit
Mode puts them while ours are placed elsewhere, so the icons the game shows
on them (rest, the target's skull, PvP circle and crown) floated over
nothing. They are veiled there (docs/CLIENT.md, rule 16: `SetAlpha(0)`, the
two with a tooltip their mouse off) and drawn on ours, from the unit API,
in the game's own art, on a frame of ours over the bars:
- Raid mark (all but the targets of target and the pet): `GetRaidTargetIndex`, `SetRaidTargetIconTexture`, on `RAID_TARGET_UPDATE`; the top edge's middle.
- Leader or guide crown (player, target, focus, party): `UnitIsGroupLeader` (`UnitLeadsAnyGroup` for others' groups), the guide's with `HasLFGRestrictions`, on `PARTY_LEADER_CHANGED`; along the top edge beside the portrait's corner.
- PvP (player, target, focus, party): the client's own `UnitFrameUtil.UpdateUnitPvPIndicator` (secret-safe, Forever's faction circles `UI-HUD-UnitFrame-SmallCircle-*`, the FFA icon), on `UNIT_FACTION` and `PLAYER_FLAGS_CHANGED`; the bottom corner on the portrait's side.
- Rest and combat (player): the crossed swords (`UI-HUD-UnitFrame-Player-CombatIcon`) in combat, else resting the zZ flipbook (`UI-HUD-UnitFrame-Player-Rest-Flipbook`, PlayerFrame.xml's 7 x 6, 1.5 s loop as an animation of ours, played only while it shows), as `PlayerFrame_UpdateStatus`; the portrait's top corner. Stock's attack-icon state also counts auto-attack (`PLAYER_ENTER_COMBAT`); ours is `UnitAffectingCombat`.
- Quest boss (target, focus, bosses): `UnitIsQuestBoss`; the bottom edge beside the PvP corner. Forever shows no rare star (`ShouldShowStar` is false).
- Ready check (player, party): `GetReadyCheckStatus` on `READY_CHECK`, `READY_CHECK_CONFIRM`; on `READY_CHECK_FINISHED` each held `DEFAULT_READY_CHECK_STAY_TIME` (a member still waiting as afk), then gone, as `ReadyCheck_Finish` (no fade); over the portrait (the frame's own side square without one).
- Away (party, `PartyMemberFrameMixin:UpdateNotPresentIcon`): in another group (the group finder eye), a summon pending, accepted or declined, out of phase (`UnitPhaseReason`, the phasing icon), with stock's tooltip; just past the frame's far edge.
- Party auras: the game's own (PartyMemberAuraMixin: up to four debuffs, only the dispellable ones with "showDispelDebuffs" on a unit you can help, its order, sweep, borders and tooltips, in combat too, where addon code may not read auras), in the stock member's and its pet's plain `AuraFrameContainer`, re-anchored onto ours out of combat: a member's past its frame's bottom right corner, a pet's past its bar's right end; given back to their XML points when switched off. They keep the game's look and the stock member's scale.
- Party pets ("showPartyPets"): a 72 x 16 bar of ours per member (`PolestarUIPartyPetFrame1`..`4`, a secure unit button on `partypetN`, a child of our member frame: its place, scale, alpha and visibility follow it), the name on the health fill, 8 in and 4 under the member; the party stacks 26 apart while pets show (PartyFrame's spacing), 10 otherwise. Shown by a state driver `[group:raid] hide; [@partypetN,exists] show; hide`, hidden with the option off (CVAR_UPDATE). The stock pet (`MemberFrameN.PetFrame`, a secure unit button) is veiled: its `Portrait`, `Texture`, `Flash`, `Name`, `HealthBar` faded, its mouse and its bar's hover off.
- Pet happiness: the game's `PetFrameHappinessTemplate` on ours (its events, art and tooltip), just past the far edge.
Sized to the frame's height (12-18), mostly outside its edges, so they work at any size the sliders give. All values through `ns.Clean` (an icon hides while its value is secret), but PvP's, which the client's delegate takes secret.
Veiled with no icon of ours (the game's state shows elsewhere or never on Forever): the target's skull (our level's "??"), numeric threat (our threat edge), the ping icon (Blizzard_PingUI's template is forbidden to addon code; the ping still shows in the world), the player's PvP countdown (`PlayerPVPTimerText`: would need a ticker), raid group number (`GroupIndicator`), play time, portrait corner embellishment, a party member's offline plug (our "Offline" text) and role (ours); prestige art and the pet-battle badge (none on Forever).

**Gaps (to verify or build):** the stock target of target's debuff icons
are faded with it (ours shows none); the target of target still shows when
the target is the player (no macro condition says so); the pet's attack-mode
pulse; the party pets keep the stock look; a boss with no power shows "0"
under an empty power bar; range fading is none on the stock ones either.

**Settings** (`/pui unitframes`, a small page of ours,
`PolestarUIUnitFramesOptions`): 3D portraits, Power text (on), Stars (a dropdown), Smooth bars, Damage trail, saved in
`PolestarUIDB.unitframes`. Our settings page's Unit frames tab has them too,
and "Unit frame places": a Move frames button, then per group "Placed by"
(Polestar, Edit Mode), its scale (50-200%, per layout) and its width and
height (per layout). Its "..." menu has "Use game window".

**Switch:** `/pui unitframes on|off`, live (refused in combat): off hides ours,
gives the stock frames their mouse, art and bars back at once.

**HUD kit** (`Modules/HUD.lua`, `ns.HUD`): `H.Bar(parent, trail?)` (secret-safe StatusBar on
a progress-wash track, with `trail` a damage trail under its fill fed by `H.SetTrail(b, v, snap, on, max)`, or `bg` at an alpha with `H.SetTrack`; skin-aware fill), `H.Segment` (a bar continuing
another's fill, or eating into it from its end; without a token the caller colours it), `H.SetValue(b, v, smooth)`
(the client's eased fill), `H.Sparkle`/`H.SizeSparkle`/`H.PaintSparkle(b, on, style)`/`H.SparkleShown`
(four-pointed stars or Polestar's band stars over a bar), `H.Head(host, rel, opts)`/`H.PaintHead(h, on, k)` (a shell window's head on a HUD piece: the header band and haze, the accent rim and its light, textures of ours on `host` over `rel`, following `ui.band`, `ui.rim` (or `opts.look`'s own band and rim, `H.Band(look)`/`H.Rim(look)`), the skin; `k` fades it with a ground; chat headers, the damage meter, the player's frame), `H.Text` (outlined HUD text, SetFormattedText only),
`H.Ground`/`H.PaintGround` (`g.look`: its look group), `H.Edge(look)`/`H.PaintEdge(e, on, look)`/`H.PaintTint(e, on, look, r, g, b, a)` (the group's border on a HUD edge: Polestar's window border, or the group's override; colour, size as a window's, off), `H.ShadowColor(look)`/`H.Shadow(f, rel, out)`/`H.PaintShadow(s, on, ground, look)` (the window shadow round a piece, as the window painter's), `H.GroundAlpha(look)` (the group's ground opacity), `H.Own`/`H.Seed` (a group's override, its start from Polestar's look), `H.Portrait(parent, bare)`/`H.SetPortrait` (square 3D well, framed before it shows: `H.Framed`),
`H.ClassColor` (secret-safe), `H.UnitColor`, `H.PowerColor`.

**Polestar asks** (built here for now; for Polestar when it takes them):
- `Theme.ClassColor(file)` errors on a secret `file` (it indexes
  `RAID_CLASS_COLORS`): return nil for a secret, as `H.ClassColor` does.
- `W.Text`'s font hook (`Theme.Font`) reads the string's text, so a string
  that takes secret values cannot use it: a HUD text widget that sets the face
  without the hook (`H.Text`).
- `W.ProgressLine`/`W.SetProgress` do maths on the value: a StatusBar-based
  bar for secret values (`H.Bar`), and a `hud` skin kind for the ground.
- A square portrait well with a 3D model (`H.Portrait`).

**Unverified in the client:** the calculator's
clamp modes and that its "clamped" flags are taken by `SetAlphaFromBoolean`
in combat; the feel of `ExponentialEaseOut` (its time is the client's);
the damage trail's hold (0.4 s) and drain feel, and that a StatusBar a level
under another draws under its fill; whether the player's `spellID` on `UNIT_SPELLCAST_START` and the cost
table's `type` are clean in combat (a secret type is taken as the bar's);
model framing per race in the square well
(rule 5); that the model no longer rises into the well on a target change
(the camera set before `SetUnit`, alpha 0 until `OnModelLoaded` or a
quarter second), and that `OnModelLoaded` fires for `SetUnit`;
`"||"` drawn as one pipe by `SetFormattedText`; `UnitHealthPercent` with `CurveConstants.ScaleTo100` formatting
through `%.0f`; that hiding the two child frames leaves nothing of the stock
art drawn (the threat glow and the frame flash are in the hidden pieces); that
stock code never shows them again (none in the source); and that Edit Mode
draws its box at the same rect our frame reads; that the party and boss
stacking fallback matches where the game first shows a member or boss (its
`spacing`, the boss scale); the pet frame's unit watch and vehicle swap
(whether `pet` exists while the vehicle hides it); that an unanchored
`PetFrame` (no pet since login, or between its managed container's
`ClearAllPoints` and `Layout`) is what read as the screen's top left; and that the faded pet and
party pieces stay faded (the source never sets their alpha; the party
portrait's is, so it is hidden instead).

**Tests:** `tests/lua/stub_unitframes.lua` (loaded for every scene): the unit
API with secret values (`stub.secret`, `stub.units`), the unit watch, the
stock frames as Edit Mode systems with their Selection boxes and rule 16's
checks, Edit Mode (`stub.enterEditMode`, `stub.exitEditMode`,
`stub.moveSystem`, `stub.applyLayout`, `stub.showPartyInEditMode`), the pet,
party (`stub.updateParty`, `stub.inRaid`, `stub.raidStyleParty`) and boss
frames (`stub.updateBosses`), and state drivers. `stub_editmode.lua` (minimap and action bar scenes) chains its `stub.exitEditMode` onto this one, so leaving Edit Mode there runs the unit frames' handling too. Scenes: `unitframes`,
`unitframes-editmode`, `unitframes-combat`, `unitframes-off`,
`unitframes-icons` (the status icons: the stock ones faded and given back, ours from the unit API, the ready check's hold), `unitframes-partypets` (the party pets on ours, the spacing, the game's aura rows moved and given back),
`unitframes-options`, `unitframes-tot`, `unitframes-group`,
`unitframes-group-editmode`, `unitframes-pet` (the pet stays on its box
while the game unanchors its frame: dismissed, summoned, a vehicle),
`unitframes-predict` (heals, a shield past the missing health, a heal
absorb, smooth bars, the sparkle, a cast's power cost), `unitframes-trail`
(the damage trail: a loss held then drained, a heal snapping past it, no red
past the new health on a heal with and without Smooth bars, a maximum change in
step, a new target snapping, the setting off), `unitframes-gain` (the gain
mid-heal in combat, gone after the trail eases, reduce motion, the setting off), `unitframes-glows` (the end glows, the
power percent, every frame's roleset, none set again in combat).
The stub's heal calculator (`CreateUnitHealPredictionCalculator`), the
eased `SetValue` (`bar.interpolation`), `SetAlphaFromBoolean`, `UnitPowerPercent`, `SetRolesets`/`GetRolesetNames`
(`stub_client.lua`: refused in combat on a protected frame), and a cast
(`stub.casting`, `stub.spellCosts`). Placement (`stub_movers.lua`):
`unitframes-move`, `unitframes-reload`, `unitframes-migrate`,
`unitframes-placedby`, `unitframes-standins`; the Edit Mode scenes
(`unitframes-editmode`, `-group`, `-group-editmode`, `-pet`, `-combat`) run
placed by Edit Mode (`saved`).

## Their own look

Every unit frame's ground, edge, shadow, bar tracks and portrait hairline, the player's rim and its stars are painted in the unit frames' look (`H.UNITS`, HUD.lua); its own tab on our settings page (`ns.ShowSettings("unitframes")`) holds "Unit frames look": off (the default), the Frames look (Polestar's Frames settings, or the Frames override); on (`PolestarUIDB.hudLook.unitframes.override`), its own band, rim, border, shadow and ground, started from what it wore (`H.Seed`), changed live (`Theme.Refresh`). Scene: `settings-looks`. Their cast bars keep the shared Frames look. The per-event paint reads the look as before (two table lookups in `H.Own`), nothing more.
