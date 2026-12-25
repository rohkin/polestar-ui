#### Unit frames (`PlayerFrame`, `TargetFrame`, `FocusFrame`, their `ToT`, `PetFrame`, `PartyFrame`, `Boss1TargetFrame`..`Boss5TargetFrame`) — Risk: high

The first HUD element. Phase 1: the player, target, target of target, focus
and focus's target; phases 2 and 3: the pet, the party (four members) and the
bosses (five), in Polestar's look: the B1 "pure" look (2026-12-19, the
user's pick of the mock-ups): a dark fill over a darker missing part, a
player's class colour in the name only (2026-12-20: the class stripe on the
outer side is gone, and the class tint on the missing part read blue on blue
on a mage's dark fill), an
NPC's reaction on its missing part, no portrait, a thin power line. Ours are secure unit
buttons of our own (`Modules/UnitFrames.lua`), built from the HUD kit
(`Modules/HUD.lua`); the stock frames stay, as the game's Edit Mode proxies
(docs/CLIENT.md, rule 16). Compact party and raid frames are restyled in
place (a later phase); the party members' pets stay the game's until then.

**Why replaced, not restyled.** Restyling in place (rule 15) cannot move or
resize anything, so the stock layout (round portraits, bars where the
stock art puts them) would stay. The user chose our own frames and gave
leave for rule 16: the stock frame is kept and only veiled.

**Layout.** Each group has a size (the Unit frames tab's and the Move frames
panel's sliders, per Edit Mode layout as the scale is:
`PolestarUIDB.unitSizes[layout][group] = {w, h, share = s}`, `h` the whole
frame's height, `s` the power line's part of it (nil: automatic, below), unset
= the default; a layout seen for the first time copies the last one's). Width
60-400, height 16-300; a group with a power line also has "Power bar", 0-50%
of the height (`Power` / `SetPower`): the line is that share of the height, 1
unit at least, and health gets the rest, so it never changes the frame's size,
and a new height keeps the share; 0 hides line, divider and power text.
The defaults: player
and target 220 x 32, focus 150 x 22, targets of target 110 x 18, pet
110 x 18, a party member 140 x 34, a party pet 72 x 16, a boss 200 x 30
(at the bosses' scale, 0.75). Layouts.lua's presets build on them. The
layout works at any size in that range. Placed by Polestar it is the frame's
size, times its scale, and Move frames' box follows it; placed by Edit Mode
it is centred on the stock box (below) at its own size, and its first place
by Polestar is centred there too.

Every frame is one row: the health bar over a 1px divider (the guide
window's rule, `Theme.Wash("divider")`) and the power line under it: 3
units on the player, target and bosses, 2 on the focus, pet and party
(a 32-high frame: 26 health, 1 divider, 3 power, 1 in), none on a target of
target or a party pet (automatic: 6% of a taller frame). A frame whose health
is 43 units or more (25 for the focus and pet) takes two rows: level and name on top, the value bottom
right. On the bar, 5 in (3 on the small frames): the level (Small,
`textDim`; the rank a suffix: "25", "25+" elite, "25R" rare, "25R+" rare
elite, "??" for an unknown level), then the name (Label; Small on the focus,
pet, targets of target and party pets), and the value at the far end
(Number; Small on the small frames). The name ends where the value (or the
threat percent) starts, in an ellipsis in the client. There is no class stripe (removed 2026-12-20): bars start 1 px in, inside
the hairline, and the 3D portrait, when chosen, stands on the outer side.
No portrait at first
(a group's "Portrait" option brings the square back on the outer side, the
frame's height less the hairlines, half its width at most; the hit text rides
on it, so it shows only with portraits on).
- **Player:** level, name, value, power 3. **Target:** the same, its rank.
  **Focus:** level, name, the percent (narrow), power 2.
- **Target of target:** the name on an 18-unit bar; no power or value.
- **Party member:** level and name left, its deficit right ("-39K",
  ending 14 in, before the role icon), power 2. The group role top right, in
  the game's own icon (`roleicon-tiny-tank`, `-healer`, `-dps`, 12 units, 5
  in: exactly where the stock member frame has its `RoleIcon`, so the game's,
  under ours, never shows beside it), from `UnitGroupRolesAssigned` through
  `ns.Clean` (none with no role or while secret), on `GROUP_ROSTER_UPDATE`
  and `PLAYER_ROLES_ASSIGNED`. Its other icons: Status icons below. The
  player's own role icon: none (Forever's player frame never shows it:
  `PlayerFrame_ShowRoleIconInsideInstances` is false).
- **Pet:** the name and the percent (whatever `statusTextDisplay` asks),
  power 2.
- **Bosses:** one row, as the mock-up: level ("??" for a world boss, the
  stock skull's convention; "21+" an elite), name, the percent; power 3.
  Bosses have no portrait, as the stock ones have none.

All text is outlined with a hard shadow, as on the transparent guide window
(HUD rule).

**Text and portrait per group** (`PolestarUIDB.unitLooks[group] = {portrait,
healthText, powerText}`, for every layout; the module's `Look` / `SetLook`,
nil = none of its own). Health text and power text: `game` (as the game's
Status Text options, the paragraph below), `value`, `max` ("Value / max"),
`percent`, `both`, `off`; every one but `game` shows always, on the small
frames too (the name shortens). Defaults: health `game`, a party member
`missing` (its deficit; it has no `game`), power `off`, no portrait. A save
from before with "3D portraits" or "Power text" on
(`PolestarUIDB.unitframes.portrait` / `.powerText`, options for every frame at
once) keeps that look: a group with nothing of its own reads them (`game` for
the power; never the party's). Dead, Ghost and Offline show even with `off`.
A power format shows nothing on a unit known to have no power. A party
member's power text is made the first time it is asked for.
The power text stands in the middle of the power line, over its edges where the
line is thin, in Polestar's `text` token with the HUD outline and shadow; it
never changes a size, and goes with a hidden line.

**Value text** (`game`; Status Text: shown with the game's "statusText" on, else on
mouse-over, as before): "Both" is "84.2K · 78%", the percent and its dot in
`textMuted` (`Theme.Hex`, one `SetFormattedText` on the secret values);
"Percent" the percent; "Numeric" "84.2K / 108K". The focus, pet and bosses
show the percent whatever the mode. A party member shows its deficit, always
and only while hurt: `UnitHealthMissing(unit, true)` (secret, abbreviated
unread) in `danger` taken halfway to `textMuted`, on a holder frame whose
alpha is `UnitHealthPercent(unit, true, curve)` through a step curve
(`C_CurveUtil`: 1 under full health, 0 at it), so a full member shows no
"-0" and nothing is compared. A client without `UnitHealthMissing` or the
curves shows the percent. Dead, ghost and offline show the word.

**Colours** (from the player's Polestar theme, never fixed):
- Ground: the scheme's `bg` at the HUD's opacity (`H.GroundAlpha`:
  Polestar's Background opacity, or the unit frames' look's own: `H.UNITS`,
  their override on the Unit frames tab, else the Frames look's), with
  Polestar's window shadow round it (`H.Shadow`) while untinted.
- Edge: the target, focus and bosses wear Polestar's window border (`H.Edge`:
  `windowBorder`, gold in the house look; its size, the first pixel inside,
  the rest outward, as Theme.Border lays a window's). Every other frame a
  quiet hairline at that size in the divider's tone (`H.QuietEdge`:
  `Theme.Wash("divider")`, `g.quiet` on the ground), unless the unit frames'
  own look picks a border colour or the accent. Border off: none (a cue
  edge still shows).
- Health fill: dark, from the theme: `panelAlt` taken 30% toward `sky` at
  the bottom, 70% (and 5% toward `text`) at the top, each token composited
  over `bg` first (some looks give them an alpha), a vertical gradient on the
  fill texture (`SetGradient`), painted on build and every `Theme.OnChanged`,
  never per event. The same on every frame and unit. It must stand clear of
  the `shade` under a player's missing part: while the bottom stop is less
  than 15 lighter (CIELAB L*, `FILL_LIFT`, `M.Lightness`) than `shade`, both
  stops are taken toward `text` in 2% steps. Measured (stub, Background
  opacity 94%, bottom-top L*, the track's L*): Celestial (Dusk) 18.7-24.7
  over 0.5, unlifted; Graphite 20.8-26.4, unlifted; Night 9.0 lifted to
  15.4-20.9; Hearth 17.9 lifted to 19.6-24.4 over 3.7; Halo 5.0 lifted to
  15.6-18.0; Forever, Blizzard Style and Classic 2.7 (black `panelAlt`
  toward a brown sky) lifted to 15.8-25.9 over 0-0.3. A Legible mage name
  on the fill: contrast 5.4-7.5:1.
- Missing health (the bar's track, `H.SetTrack(b, a, tint)`): a player (or
  a pet, or a player whose class is secret) the look's `shade` at the
  ground's opacity (`H.GroundAlpha(H.UNITS)`), never a class tint (it met
  the dark fill blue on blue: a mage's at 35% was L* 35 over a fill of L* 19,
  lighter than the health it stood beside); a hostile NPC `danger` at 45%, a
  neutral one `warning` at 45%, a friendly NPC `success` at 30%; dead,
  offline or tapped `textMuted` at 25%. A tint lighter than 0.85 luminance
  at 55% of that.
- Class colour (no stripe): a player's name in their class colour lifted by
  `Theme.Legible` (`H.ClassColor`; a pet's or party pet's: its owner's),
  whatever state the player is in (dead, offline show `textMuted`). An NPC's
  name takes its reaction colour; while the client keeps the class secret
  (`H.ClassColor` is nil) the name is `text` and the missing part the plain
  shade, nothing secret compared. The "Missing health
  colour" row (a Polestar `kind = "color"` row with `alpha`, path
  `polestarui.missingHealth`: `{r, g, b, a}`) overrides it with one colour on
  every frame (`M.MissingTrack`); repainted on `SETTING_CHANGED` for the path
  and every `Theme.OnChanged`. The power bar's track keeps the ground.
- Name: a player (or a pet) in the class colour lifted for the ground
  (`Theme.Legible`), an enemy or neutral NPC in its reaction colour, a
  friendly NPC in `text`, dead, offline or tapped in `textMuted`.
- Level colour as stock's `TargetFrameMixin:CheckLevel` (TargetFrame.lua:283) on an attackable unit: the difficulty colour
  (`C_PlayerInfo.GetContentDifficultyCreatureForPlayer` through `GetDifficultyColor`: grey, green, yellow, orange, red);
  `QuestDifficultyColors.impossible` red on "??"; else (friendly, a secret level) `textDim`. Stock's colours are fixed, so they do not follow the scheme.
- Incoming heals continue the fill in `success` lightened (`H.HealColor`) at
  60%; shields (absorbs) after them in `text` at 45%; heal absorbs eat into
  the fill from its end in `danger` at 40%. End glows, as stock's
  (`OverAbsorbGlow`, `OverHealAbsorbGlow`): shields past the missing health
  light a 2-unit strip inside the health bar's right end in `text`, heal
  absorbs past the health one inside its left end in `danger` (stock's
  16-unit additive glow overhangs the bar's end; ours stay inside it). The
  client's secret "clamped" flags go straight into `SetAlphaFromBoolean`; a
  client without it shows none.
- No band, stars or rim: the player's frame was a window head (the header
  band's sky as its fill, four-pointed stars at the bar's end, the accent rim
  along its top) until the B1 look; the "Stars" setting
  (`PolestarUIDB.unitframes.sparkle`, dropped at login) and the unit frames'
  look's "Starlit band" and "Accent rim" rows went with them. The HUD kit
  keeps `H.Sparkle` and `H.Head` (Tooltips and others use the head).

**Cues** (`cues`, on `UNIT_THREAT_SITUATION_UPDATE`, `UNIT_THREAT_LIST_UPDATE`
for a frame with an underline, combat and unit changes; a status the client
keeps secret shows nothing, no glows anywhere):
- The player's edge in the game's threat colour (`GetThreatStatusColor`), 2
  px at full alpha, while the player holds aggro on anything
  (`UnitThreatSituation("player")` 2 or 3); merely in combat a quiet
  `danger` edge at 45% (`COMBAT_ALPHA`), at the border's size.
- A pet, party member or party pet: its edge in the threat colour, 2 px,
  while it holds aggro (status 2 or 3).
- Target, focus, bosses: a 2 px underline just under the frame in the
  player's status on that unit (`UnitThreatSituation("player", unit)`, from
  1), and the threat percent (`UnitDetailedThreatSituation`'s scaled, its
  third return) in that colour before the value while the client hands it
  over clean (`ns.Clean`; restricted values are secret, so often none in a
  fight). Emptied, never hidden, so the name can end at it.

**What an event repaints** (`PARTS`, `repaint`; since 2026-12-23): `paint` is
the full pass, made of parts, and the events that come many times a second
in a fight run only theirs:

| Event | Part |
|---|---|
| `UNIT_HEALTH`, `UNIT_MAXHEALTH` | `paintHealth`: health bar, trail, health text, and the prediction (the client clamps it to the health); on the party and its pets the alpha too (the game writes the stock member's) |
| `UNIT_HEAL_PREDICTION`, `UNIT_ABSORB_AMOUNT_CHANGED`, `UNIT_HEAL_ABSORB_AMOUNT_CHANGED` | `paintPrediction`: the three segments and the end glows |
| `UNIT_POWER_UPDATE`, `UNIT_POWER_FREQUENT`, `UNIT_MAXPOWER`, the player's casts | `paintPower`: power bar, cost, power text |
| any other unit event (`UNIT_DISPLAYPOWER` too: the colour) | the full pass; threat, range and the status icons have their own handlers |

A part runs only while the rest still holds: the same unit token in the
frame, and the same `standing` (online, ghost, dead or tapped, the player
fighting: clean values, so compared), else the full pass. So a death, a
release, a resurrection or a disconnect is drawn whole by whichever event
says it first. Nothing else may lean on a health event to be put right: a
new thing drawn in `paint` needs its own event. Those that did lean on it:
a member's away icon (`PARTY_MEMBER_ENABLE`, `PARTY_MEMBER_DISABLE`), a
member's new pet (its owner's `UNIT_PET`), every frame's level and reaction
colour when the player's own level or faction changes, and
`UNIT_TARGETABLE_CHANGED` (as the stock target frame). Both power events are
painted: the values are secret, so nothing says the second brings no newer
one. The targets of target have no events: full, five times a second.
Asserted in the `unitframes-group` scene (each event against a full pass).

**Motion and the rest:**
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
  hue, so the power line follows every scheme and sits calmly by the health fill:
  mana `npc` (a soft blue), rage `danger`,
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
| Status text: `statusText` (always or on mouse-over), `statusTextDisplay` (NUMERIC, PERCENT, BOTH, NONE) | the same CVars: NUMERIC "12.4K / 20.0K", PERCENT "62%", BOTH "12.4K · 62%" (the percent muted) (SetFormattedText, the pipe escaped); NONE (the game's default, with `statusText` 0) is NUMERIC on mouse-over, as stock; a party block shows its deficit. Each group can have a format of its own instead ("Text and portrait per group"). Power text (off by default) follows them too on "Game setting", centred on the power bar both ways, in its own unclipped frame above both bars (on a thin line it overhangs): PERCENT "65%", BOTH "2600 | 65%"\| 65%" (`UnitPowerPercent` on `CurveConstants.ScaleTo100`, secret-safe), else the value |
| Dead, Ghost, Offline | the health text says so; bar in textMuted |
| Name, level, `??` skull, elite/rare/boss dragon | name, level ("??" for the skull, in its red), the rank a suffix on the level; the stock skull is veiled |
| Portrait | off by default (the B1 look); the option per group (player, target, focus, pet) brings a square 3D model (2D game portrait while the unit is out of sight). The model loads only for another unit (its GUID; while that is secret, on the events that change the unit), its portrait camera set before `SetUnit` and again on `OnModelLoaded`, kept at alpha 0 until then (a quarter second at most), so the unframed model never shows |
| Hit text on the portrait (player, pet: `PlayerFrame...HitIndicator.HitText`, `PetHitIndicator`, `CombatFeedback_OnCombatEvent` on `UNIT_COMBAT`) | ours over the portrait's model, centred, in Polestar's number face, outlined: stock's words, colours (magic yellow, heals green, energize blue) and sizes (crit 1.5, glancing/absorb/block/resist 0.75, immune 0.5) on half the frame's height (120 and half its width at most), faded as stock's (0.2 in, 0.7 held, 0.3 out; an OnUpdate only while it shows). The units stock listens to (player and vehicle; pet and player), so a vehicle shows on its frame. Stock gates it on nothing and so does ours (always shown, as on the game's own frames), except with the portrait setting off. The amount is secret: `BreakUpLargeNumbers` into `SetFormattedText`, never compared (a secret amount under ABSORB, BLOCK or RESIST is taken as a full one: the word). The stock pet's text is veiled with its plain frame (rule 16); the player's goes with its hidden Main |
| Heal prediction, absorbs, heal absorbs | the client's calculator (`CreateUnitHealPredictionCalculator`, `UnitGetDetailedHealPrediction`): incoming heals up to the missing health, shields up to what is still missing after them, heal absorbs up to the health, netted against the heals (stock's maths, done by the client on secrets); the over-absorb and over-heal-absorb end glows from its clamped flags. Without the calculator: the plain totals |
| Mana cost prediction (player) | the cast's cost eating into the power fill (above) |
| Threat (glow), combat flash | the edge in the threat colour (player, pet, party), the underline and percent (target, focus, bosses); no glow (Cues above) |
| Status icons (the Contextual layer, a party member's overlay, the pet's happiness) | veiled on the stock frames (rule 16) and drawn on ours: see Status icons below; the bosses' auras stay the game's |
| Target and focus auras | the client's aura container for addons (`CustomAuraContainerTemplate`) under our target and focus frames, in combat too, the game's container veiled ([auras.md](auras.md); rule 16's exception) |
| Cast bars (target, focus, player) | the game's own, restyled in place where the game puts them ([castbars.md](castbars.md)) |
| Combo points, totems, pet frame, alternate power | the game's own (they hang off the stock frames, which stay) |
| Left click targets, right click opens the unit menu, click casting, pings | secure attributes (`target`, `togglemenu`), SecureUnitButtonTemplate, PingableUnitFrameTemplate; every button of ours is put in `ClickCastFrames` (Clique and the like bind ours, the veiled stock ones take no mouse) |
| Tooltip on hover | GameTooltip:SetUnit |
| Vehicle swap | the player frame shows the vehicle; clicks follow `toggleForVehicle` |
| Target of target: the `showTargetOfTarget` option; hidden with no unit or a dead target | the same CVar; a state driver `[@targettarget,noexists][@target,dead] hide; show` |
| Pet: shown with a pet, the player in a vehicle; happiness; attack mode; pet cast bar | unit watch on `pet`, `toggleForVehicle` (shows the player); the happiness icon on ours (the game's template), the stock one veiled; the pet cast bar (`PetCastingBarFrame`, its own frame) stays; attack mode's red pulse is veiled (our edge does not show it) |
| Party: shown in a group, not in a raid, not with Raid-Style Party Frames; offline, dead; out of phase or in another group (faded to 0.6); leader, guide, role, PvP, ready check, summon, phasing icons; auras; party pets | a state driver `[group:raid] hide; [@partyN,exists] show; hide`, standing down with Raid-Style Party Frames; the texts; the stock member's alpha copied; the icons on ours (Status icons); the game's auras and party pets stay |
| Boss: shown while the boss exists; level `??`, Boss rank; threat; cast bars | unit watch on `bossN`; one row (level, name, percent); the underline; the game's boss cast bars stay |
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
Veiled with no icon of ours (the game's state shows elsewhere or never on Forever): the target's skull (our level's "??"), numeric threat (our threat underline and percent), the ping icon (Blizzard_PingUI's template is forbidden to addon code; the ping still shows in the world), the player's PvP countdown (`PlayerPVPTimerText`: would need a ticker), raid group number (`GroupIndicator`), play time, portrait corner embellishment, a party member's offline plug (our "Offline" text) and role (ours); prestige art and the pet-battle badge (none on Forever).

**Gaps (to verify or build):** the stock target of target's debuff icons
are faded with it (ours shows none); the target of target still shows when
the target is the player (no macro condition says so); the pet's attack-mode
pulse; the party pets keep the stock look; a boss with no power shows "0"
under an empty power bar.

**Out of range** ("Fade out of range", on by default; `setAlpha`): a party
member or their pet out of range at 45% alpha (the B1 look's; the game's raid-style
frames fade them to 0.5, `CompactUnitFrame_GetRangeAlpha`); the game's
classic party frames, the ones ours replace, do not fade. The pick after a
look at the popular frame packs (2026-12-17: Unhalted, MSUF, Matt's Minimal
Frames, EllesmereUI and ElvUI all fade by range, 0.35 to 0.5). `UnitInRange`
answers for group members only, so the target, focus and pet keep their
alpha (a range check on them would need a spell check polled: not done).
The flag is secret in a fight: `SetAlphaFromBoolean(inRange, a, a * 0.45)`
takes it unread, `a` the alpha the frame has anyway (the stock frame's times
the HUD fade); out of a fight `checkedRange and not inRange`, as stock.
Asked again on `UNIT_IN_RANGE_UPDATE` (the alpha only), each paint and each
HUD fade step. Scene: `unitframes-range`.

**Settings** (`/pui unitframes`, a small page of ours,
`PolestarUIUnitFramesOptions`): Smooth bars, Fade out of range (on), Damage trail, saved in
`PolestarUIDB.unitframes`, and a button to our settings page. Its Unit frames
tab has them too; "Unit frame places": a Move frames button, then per group
"Placed by" (Polestar, Edit Mode) and its scale (50-200%, per layout); and a
section per group with its width, height and power bar (per layout), portrait, health
text and power text (what its spec has: `M.Rows(group)`, the same rows as its
box's panel in Move frames). Its "..." menu has "Use game window".

**Switch:** `/pui unitframes on|off`, live (refused in combat): off hides ours,
gives the stock frames their mouse, art and bars back at once.

**HUD kit** (`Modules/HUD.lua`, `ns.HUD`): `H.Bar(parent, trail?)` (secret-safe StatusBar on
a progress-wash track, with `trail` a damage trail under its fill fed by `H.SetTrail(b, v, snap, on, max)`, or `bg` at an alpha with `H.SetTrack`; skin-aware fill), `H.Segment` (a bar continuing
another's fill, or eating into it from its end; without a token the caller colours it), `H.SetValue(b, v, smooth)`
(the client's eased fill), `H.Sparkle`/`H.SizeSparkle`/`H.PaintSparkle(b, on, style)`/`H.SparkleShown`
(four-pointed stars or Polestar's band stars over a bar; no unit frame uses them since the B1 look), `H.Head(host, rel, opts)`/`H.PaintHead(h, on, k)` (a shell window's head on a HUD piece: the header band and haze, the accent rim and its light, textures of ours on `host` over `rel`, following `ui.band`, `ui.rim` (or `opts.look`'s own band and rim, `H.Band(look)`/`H.Rim(look)`), the skin; `k` fades it with a ground; chat headers, the damage meter), `H.Text` (outlined HUD text, SetFormattedText only),
`H.Ground`/`H.PaintGround(g, alpha, r, g, b, a, flat, thick)` (`g.look`: its look group; `g.quiet`: `H.QuietEdge`; `flat`: a tint with no glow; `thick`: its least size), `H.QuietEdge(look)` (the edge in the divider's tone unless the look picks a colour), `H.Edge(look)`/`H.PaintEdge(e, on, look)`/`H.PaintTint(e, on, look, r, g, b, a)` (the group's border on a HUD edge: Polestar's window border, or the group's override; colour, size as a window's, off), `H.ShadowColor(look)`/`H.Shadow(f, rel, out)`/`H.PaintShadow(s, on, ground, look)` (the window shadow round a piece, as the window painter's), `H.GroundAlpha(look)` (the group's ground opacity), `H.Own`/`H.Seed` (a group's override, its start from Polestar's look), `H.Portrait(parent, bare)`/`H.SetPortrait` (square 3D well, framed before it shows: `H.Framed`),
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
`unitframes-editmode`, `unitframes-combat` (the cues: the quiet combat edge, aggro, the underline, a secret percent or status; a secret class: no class colour), `unitframes-off`, `unitframes-head` (no band, stars or rim; the quiet edge and the target's border), `unitframes-classcolour` (the class colour in the name, the shade under every class, a boss's danger tint), `unitframes-roles` (roles, the deficit, a party aggro edge, the power line), `unitframes-range`,
`unitframes-icons` (the status icons: the stock ones faded and given back, ours from the unit API, the ready check's hold), `unitframes-partypets` (the party pets on ours, the spacing, the game's aura rows moved and given back),
`unitframes-options`, `unitframes-tot`, `unitframes-group`,
`unitframes-group-editmode`, `unitframes-pet` (the pet stays on its box
while the game unanchors its frame: dismissed, summoned, a vehicle),
`unitframes-looks` (each group's text formats and portrait, the power bar's share,
old saves read or converted), `unitframes-predict` (heals, a shield past the missing health, a heal
absorb and their colours, smooth bars, a cast's power cost), `unitframes-trail`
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

Every unit frame's ground, edge, shadow, bar tracks and portrait hairline are painted in the unit frames' look (`H.UNITS`, HUD.lua); its own tab on our settings page (`ns.ShowSettings("unitframes")`) holds "Unit frames look": off (the default), the Frames look (Polestar's Frames settings, or the Frames override); on (`PolestarUIDB.hudLook.unitframes.override`), its own border, shadow and ground (no band or rim rows: the frames have none), started from what it wore (`H.Seed`), changed live (`Theme.Refresh`). Scene: `settings-looks`. Their cast bars keep the shared Frames look. The per-event paint reads the look as before (two table lookups in `H.Own`), nothing more.
