#### Tooltips (`GameTooltip` and the stock tooltips) — Risk: low

Built first of the HUD. The game's own tooltips, restyled in place and never
replaced: other addons add their lines to them (`AddLine`,
`TooltipDataProcessor`), so their text, lines and layout stay the game's.
Covered: `GameTooltip`, `ItemRefTooltip`, `ShoppingTooltip1/2`,
`ItemRefShoppingTooltip1/2`, `EmbeddedItemTooltip`, `GameNoHeaderTooltip`
and `GameSmallHeaderTooltip` (`Modules/Tooltips.lua`).
- **Ground:** the scheme's `bg`, solid (no Background opacity), live with the scheme; where white text would not read on it (a light look) the fixed dark `Theme.TIP_GROUND`. A 1px border hairline, square, in
  place of the stock border (its NineSlice's pieces faded out). Ours lies on
  the NineSlice, so an embedded tooltip, whose art the game hides, shows
  none. The ground stays solid rather than `ns.PaintGround`'s translucent
  tooltip look (k 0.85): the game's line colours assume a dark ground, a
  light look's `bg` would wash them out, and a tooltip floats over the busy
  world, where see-through text reads worst.
- **Shadow and rim:** Polestar's window shadow (`H.Shadow`/`H.PaintShadow`,
  at full ground) round the tooltip and the accent rim on its top edge
  (`H.Head` with `band = false`, the Frames look's rim setting), both on the
  NineSlice (an embedded tooltip shows neither), repainted on
  `Theme.OnChanged`.
- **Border colour:** an item from uncommon up in its quality colour
  (`C_Item.GetItemQualityByID` on the Item data's `id`, `ns.QualityRGB`); a
  unit in a player's class colour (`H.ClassColor`), else `H.UnitColor`
  (danger hostile, warning neutral, sky friendly, grey dead or tapped). Shown
  with the border setting off too (`H.PaintTint`). Set from one all-types
  `TooltipDataProcessor` post-call (every fill, before the game's `Show`, so
  a refill repaints the same colour and draws nothing in between; another
  type on a shown tooltip goes back to the Frames edge); cleared by the
  style-reset hook only while the tooltip is hidden (every hide), so a
  fill's own backdrop style, laid after its post-calls, keeps it. The
  comparison's "Equipped" plate takes its tooltip's border.
- **Coverage:** a tooltip the module never named (another addon's
  `GameTooltipTemplate`, any with a `NineSlice`), not forbidden, takes the
  look on its first fill (that post-call; `M.Add`), and is given back with
  the rest when switched off.
- **Aura tooltip:** the aura buttons' tooltip (`AuraButtonTooltip`) is the
  client's, out of addon reach; our ground and edge go to it as a backdrop
  through the client's own `AuraContainerInbound.SetTooltipBackdrop` (a
  secure delegate, feature-detected), repainted on `Theme.OnChanged`;
  switched off, `ResetTooltipStyle` gives the game's back.
- **"Equipped" plate:** the comparison tooltips' header plate
  (`CompareHeader`, ShoppingTooltipTemplate) on the same ground and
  hairline, its stock atlas faded out, the label (the game's text, font
  object `GameTooltipText`) in `text` in place of gold.
- **Health bar:** the stock bar flat (the white texture), under a bar of
  ours: a frame of ours on the stock bar (`SetIgnoreParentAlpha`, so it shows
  and hides with it), a shade track at 60% and a fill in the unit's colour
  (the border's) whose right edge is the stock fill's, carried by anchors
  (an `edge` frame: our bar's top-left to the stock fill's right): it follows
  every value the game sets (`UnitPercentHealthFromGUID`, secret in combat)
  with nothing read, polled or hooked. On a card it lies in the head, as wide
  as the stock bar (2 px in from the tooltip's sides, so the shares match),
  and the stock bar under the tooltip is faded (`SetAlpha(0)`); without a
  card it lies on the stock bar.
- **Type:** the tooltip font objects (`GameTooltipHeaderText`,
  `GameTooltipText`, `GameTooltipTextSmall`) in Polestar's face (heading, body
  and small weights) at the game's sizes. Line colours stay the game's
  (quality, red requirements).
- **Card** (`docs/CLIENT.md` rule 15's tooltip card exception; the
  reference is DaylightUI's): a Unit or Item fill on a tooltip with our look
  (named, not embedded) is drawn as a card, from the all-types post-call.
  The game's head lines are faded (`SetAlpha(0)`, their text and layout
  kept: addons read them) and ours is drawn over them on a frame of ours on
  the NineSlice, cut at the tooltip's 10 px inset: the icon (32 px), the
  name in the header font, the level at the right, Polestar pills under the
  name (`W.Chip`'s capsule: `disc-32` caps and a white middle, the label in
  the small font, its colour washed at 16%; rounded, since Polestar has no
  slanted pill; not `W.Chip` itself, whose painter would hook the tooltip),
  the head's other lines as rows, and the health bar. The tooltip's top
  padding (`SetPadding`, the game's other sides kept) makes the room the
  faded lines leave short, worked out from clean numbers (font sizes, the
  game's 2 px between lines), with a 12 px gap between the head (its bar)
  and the first line after it; its minimum width fits the head. A divider
  (the `divider` wash, 1 px, cut at the card's edges) lies in the middle of
  that gap and above each new section of the game's lines
  (TooltipData line types: a quest, an item's equip/use/proc effects, its
  flavour text, its price). Each fill starts with the card down (lines
  unfaded, padding and minimum width given back, the stock bar unfaded);
  every hide and the switch take it down too.
  - **Unit:** the head is every line before the first quest line
    (`QuestTitle`/`QuestPlayer`/`QuestObjective`). The portrait
    (`SetPortraitTexture`); the name (`UnitName`) in `text`, an NPC's in its
    reaction colour (the border's: danger, warning, sky; grey dead or tapped), a player's in
    the class colour, a recent ally's light blue
    (`C_RecentAllies.IsRecentAllyByGUID`; a placeholder
    `FRIENDS_BNET_NAME_COLOR` until the overhead colour is captured); the
    level by difficulty (`GetContentDifficultyCreatureForPlayer`, as
    TargetFrame; `??` red); pills, every label in the game's own casing (never upper-cased): a
    player's race (`UnitRace`) and class (its class colour), an NPC's type
    (`UnitCreatureType`, sky), Rare silver, Elite gold, Boss red, a dead
    unit's `DEAD` muted (the game's `CORPSE` line folded into it); no reaction
    pill (the name, bar and border carry it); rows: the
    head's other TooltipData lines but the level line and Forever's class
    line and an NPC's own creature type line (all pills now), the guild as `<Guild>` in `ChatTypeInfo.GUILD`,
    the faction in `PLAYER_FACTION_COLORS`, any other (an NPC's title, PvP)
    in its own colour. Below, each quest's title (`QuestTitle`) faded under
    a small-caps heading of ours in the accent (small font); in a party each
    member's name (`QuestPlayer`) faded under ours in its own colour. Title
    and name lines go on a font object of ours 6 px taller (`ROOM`; CLIENT.md
    rule 15's card exception, past "prefer stock": the game keeps lines 2 px
    apart, which left a party's block cramped), ours drawn on their bottom, so
    each section and each name has room above it; a divider above each quest
    only, in that room. Its objectives
    the game's lines (with the game's check icon). A unit whose name or
    TooltipData is not clean gets no card: its lines are coloured in place
    as before (the next item).
  - **Item:** the head is the name line: the icon
    (`C_Item.GetItemIconByID`), the name (`C_Item.GetItemInfo`) in its
    quality's colour (`ITEM_QUALITY_COLORS`), pills: item level
    (`C_Item.GetDetailedItemLevelInfo`, `ITEM_LEVEL_ABBR`, the accent), the
    slot (`_G[equipLoc]`) and the subtype, in the game's casing. An item not yet cached gets no
    card. The game's lines below stay as they are (so the item level line
    shows twice: nothing of the game's text is parsed to leave it out).
  - **Footer:** when the unit has a target, a blank double line of ours with
    a divider through it and a "Target:" footer (`TARGET`, `textMuted`)
    with the target's name in its colour, "You" (`YOU`) for the player
    (clean `UnitExists`/`UnitIsUnit`/`UnitName` only). Other addons' lines
    added after ours come under it, as the game draws them.
- **Unit lines without a card** (no look: no NineSlice; or no clean name or
  TooltipData): only clean lines are rewritten (a secret one stays the
  game's): a player's name in `RAID_CLASS_COLORS`, a recent ally's light
  blue; the guild as `<Guild>` in guild green; Horde/Alliance in the
  faction's colour; on the level line the level by difficulty, Elite gold,
  Rare silver, Boss red; a player's class in its class colour (on the level
  line, or Forever's own line after it).
- **Not built:** the objectives' "Complete" at the right (a right-aligned
  string of ours needs the tooltip's right edge and the line's row at once,
  which no anchor gives without reading geometry); slanted pills (no
  Polestar art); the card when the game pads the tooltip itself after our
  post-call (an embedded item's reward tooltip, a style with padding: its
  padding replaces ours and the head would cover the first lines; Unit and
  Item fills do not do this in the source).
- **Not changed:** special styles' overlays (`TopOverlay`, `BottomOverlay`),
  the tooltip's place and anchor, the comparison's layout.
- **Switch:** `/pui tooltips on|off`, live: off gives back the stock pieces,
  bar texture and fonts at once. No window, so no "..." menu and no
  stock-side button.

