#### Loot feed (none: new) — Risk: low

What the player loots, their looted money and their skill-ups as rows that
slide in at the bottom right and leave after a few seconds
(`Modules/LootFeed.lua`, key `lootfeed`, holder `PolestarUILootFeed`), in
the HUD's Frames look. New: the game has no such feed. Its `LootAlertSystem`
(`AlertFrames.lua`) toasts only special loot (`SHOW_LOOT_TOAST*`: personal
loot, bonus rolls, legendaries, upgrades) and stays the game's. On by
default; a HUD switch (`/pui lootfeed`). The user asked for it directly
(an exception to "don't rebuild other addons' features"); beside
DaylightUI_QoL, whose own loot feed draws the same, the clash prompt asks
which to keep (`ns.CLASHES`).

**Sources.** It listens on its own frame; no chat frame is touched. Every
chat line stays but in the loot window (below).
- `CHAT_MSG_LOOT`: the player's own lines only, matched against the client's
  own strings turned into anchored patterns, the multiple-count form first
  (`LOOT_ITEM_SELF_MULTIPLE`, `LOOT_ITEM_SELF`, `LOOT_ITEM_PUSHED_SELF*`,
  `LOOT_ITEM_CREATED_SELF*`: looted, pushed by a quest, vendor or mail,
  crafted). Positional markers (`%1$s`) are allowed; the link and the count
  are told apart by what they hold, so a language that puts the count first
  works. Anyone else's loot never matches.
- `CHAT_MSG_MONEY` (`YOU_LOOT_MONEY`, `LOOT_MONEY_SPLIT`), the coins read
  through `GOLD_AMOUNT`, `SILVER_AMOUNT`, `COPPER_AMOUNT`.
- `PLAYER_MONEY` between `LOOT_OPENED` and 2 s after `LOOT_CLOSED`: the gain
  shows at once. Each money path takes off what the other has shown in the
  last 2 s, in either order, so no copper counts twice (a group split adds
  only its remainder). Money outside the loot window (a vendor, the mail)
  sends no loot line and shows nothing.
- `CHAT_MSG_SKILL` (`SKILL_RANK_UP`, `ERR_SKILL_UP_SI`): the skill and its
  new rank; only the cap is read from the skill list (`C_SkillInfo`,
  through `ns.Clean`: none while secret). A `SKILL_LINES_CHANGED` diff would
  miss skills under a folded header, and weapon ranks change in combat,
  where they come back secret (CLIENT.md, rule 3).
- Every message is skipped if secret: `CHAT_MSG_SKILL` is secret in chat
  lockdown (encounters, instanced PvP); the others are guarded anyway.

**A row.**
| Kind | Icon | Text |
|---|---|---|
| Item | `ns.ItemWell` + `ns.PaintItem` (quality edge from uncommon up); icon from `C_Item.GetItemInfo`, else `GetItemInfoInstant` | the name in its quality colour (`Theme.Legible`), cut at 220 px; `x3` when more than one. Quality from item info, else the link's `|cnIQn:` or its colour (an item not cached yet) |
| Money | `C_CurrencyInfo.GetCoinIcon` | `+ 3s 25c` (`ns.Coins`) in gold |
| Skill-up | the worn weapon of that kind, the shield for Defense, the profession's spell, else a book | the name, then `97 / 150` (the cap muted) |

Ground, edge and shadow: `H.Ground` + `H.PaintGround` in the Frames look
(`H.FRAMES`), repainted on `Theme.OnChanged`. Text: `H.Text` (outlined),
colours as inline codes so the font painter's colour never overwrites them.
Hover shows the item's tooltip (`SetHyperlink`); `SetMouseClickEnabled(false)`
lets clicks through to the world.

**Merging and stacking.** Key: `itemID:name` (random suffixes stay apart),
`money`, `skill:<name>`. A live row with the key merges (count added, copper
summed, rank replaced) and its timer restarts. Otherwise a new row, newest at
the bottom (Grow down: at the top), right-aligned (Left side: left); past
Max shown (6) the oldest leaves at once. Rows 30 high, 4 apart.

**Timing.** One `C_Timer.NewTimer` per row (Rows stay, 5 s after its last
loot); no ticker or OnUpdate. The mouse over a row cancels every timer; as
it leaves, each row gets what it had left, at least 1.5 s.

**Motion** (animation groups; none of it under Polestar's Reduce motion,
`Theme.ReduceMotion()`: rows appear and leave at once).
- In: fades in and glides 48 px from its side (an instant offset and its way
  back, so the row ends on its anchor); a light sweep in its quality colour
  crosses it (clipped to the row).
- Merge: the row bumps (scale 1.04), the count fades up from dim (no
  scaling: a scaled font string stuck enlarged in game), the sweep again.
- Epic and up: a glow burst from the icon and the well flashing, in the
  quality colour.
- Out: fades while drifting 24 px outward; the rows that move glide to their
  new place.
Left out (the user's choice): Daylight's log style, slanted ends, the
rank count-up, and font, size and colour options.

**Place.** Our own frame on `UIParent` (strata MEDIUM), `BOTTOMRIGHT -40, 200`
by default; Edit Mode has no system for a feed, so it has a place of its own
per Edit Mode layout (`ns.Place`, [movers.md](../movers.md)), moved in Move
frames (`/pui move`, label "Loot feed") as a point off UIParent's bottom
right, and a scale (Layout tab, 50-200%; the corner holds). Its box is the
size of Max shown rows, times the scale. While Move frames' boxes show
(`ns.OnMoveMode`) it shows four sample rows (an epic, a stack, money, a
skill-up: `SAMPLES`, through `add`) without timer or animation, at its real
place and size; they go on the lock or a fight's pause, real loot meanwhile
shows as usual.

**Options** (`PolestarUIDB.lootfeed`, the module's `Option`/`SetOption`,
live): `items` (on), `minQuality` (0 Poor .. 4 Epic), `money` (on), `skills`
(on), `time` (2-20 s, 5), `max` (1-10, 6), `growDown` (off), `left` (off).

**Combat.** Nothing protected: frames of ours, no attributes, no stock frame
touched; the feed runs in combat.

**Tests.** `lootfeed` (every kind, order, colours, the cap, tooltip),
`lootfeed-merge` (merges, filter, others' loot, an uncached item, the limit,
timers, the hover hold), `lootfeed-money` (money at once, never twice, in
either order, after the close, in combat), `lootfeed-secret` (secret lines,
the animations and Reduce motion, combat), `lootfeed-off` (the mover, off
and on live, grow down on the left), `movers-samples` (samples while moving). Stub: `tests/lua/stub_lootfeed.lua`.

**In game.** Loot a mob (an item, a stack, money in a group for a split),
craft something, raise a skill; hover a row in a fight; move it with
`/polestar unlock`; switch Reduce motion on and loot again.
