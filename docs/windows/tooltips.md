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
  none.
- **"Equipped" plate:** the comparison tooltips' header plate
  (`CompareHeader`, ShoppingTooltipTemplate) on the same ground and
  hairline, its stock atlas faded out, the label (the game's text, font
  object `GameTooltipText`) in `text` in place of gold.
- **Health bar:** the stock bar, flat (the white texture) on a shade track at
  60%; its colour stays the game's.
- **Type:** the tooltip font objects (`GameTooltipHeaderText`,
  `GameTooltipText`, `GameTooltipTextSmall`) in Polestar's face (heading, body
  and small weights) at the game's sizes. Line colours stay the game's
  (quality, red requirements).
- **Unit lines:** a `TooltipDataProcessor` post-call on `Unit` tooltips rewrites only clean lines (a secret one stays the game's): the guild as `<Guild>` in `ChatTypeInfo.GUILD`, Horde/Alliance in `PLAYER_FACTION_COLORS`, and on the level line the level by difficulty (`GetContentDifficultyCreatureForPlayer`, as TargetFrame; `??` red), a player's class in `RAID_CLASS_COLORS` (on the level line, or Forever's own line after it), Elite gold, Rare silver, Boss red. Names keep the game's colour, but a recent ally's (`C_RecentAllies.IsRecentAllyByGUID`) is light blue (a placeholder `FRIENDS_BNET_NAME_COLOR` until the overhead colour is captured).
- **Not changed:** the item tooltip's border (the stock one shows no quality
  colour), special styles' overlays (`TopOverlay`, `BottomOverlay`).
- **Switch:** `/pui tooltips on|off`, live: off gives back the stock pieces,
  bar texture and fonts at once. No window, so no "..." menu and no
  stock-side button.

