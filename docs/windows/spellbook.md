#### Spellbook (`PlayerSpellsFrame`, its spellbook tab) — Risk: high
Opened and closed by its keys (`TOGGLESPELLBOOK`; `TOGGLEPETBOOK` at Pet, with
no pet on the first tab) and
`SpellbookMicroButton` through `ns.Doors`, never touching the stock window
(CLIENT.md, rule 8); shift-click on the micro button opens the stock one.
Spell links and new-spell toasts stay the game's. Its talents tab is the
Talents window's.
- **Shell:** 720×600 on the compact grid (`ns.Compact`), no sidebar.
- **Tabs:** the stock (Camelot) book's category tabs on top (`ns.TopNav`),
  in its order: each shown skill line (General, the class's), then Pet when
  the pet has a spellbook. The stock tabs are icons with the name in their
  tooltip; ours wear the same icon (the Two Families Rule: 16px, untinted,
  its border cropped; the class's skill line icon for General,
  `GetClassSkillLineInfo`, the skill line's own, the pet's, `GetPetIcon`)
  before the name. The stock book's Transmog tab (outfits) is not built: its
  shift-click on the micro button opens it. Only the filter sits at the
  tab row's right end (the tabs, What's Training?'s too, need the room).
- **Filter:** a 30px square on the search field's well, the `sliders` glyph,
  as Crafting's; in the accent while a search runs or a setting is off its
  default ("Search and filter"). Its dropdown holds the search at its top
  (focused on open; Enter keeps it and closes the dropdown, its clear button
  empties it; `ns.SearchInFilter`, shared with nine windows): every category
  at once, titled "Search" with the count, no tab lit. Under it, the
  stock book's settings menu, on the same CVars: "Hide passives"
  (`spellBookHidePassives`), "Use flyouts" (`spellBookHideFlyouts` off) and
  "Show all ranks" (`ShowAllSpellRanks`; not for a Rogue or Warrior, as
  stock), then "Clear filters" (back to the defaults) while one is off. A
  search ignores them, as the stock book's does, so they are disabled while
  one runs. The menu opens again after each
  pick.
- **Main column:** title "Spellbook", subtitle the character, then the count
  ("Level 24 Mage · 12 spells", no closing stop; the class name in its class colour, `ns.ClassText`).
  What a click does is in each row's tooltip. In the "..." menu: what other addons add to it (as What's
  Training?'s tab) and, when that addon is loaded, "What's Training?" (its
  own window).
- **Rows:** two columns, book order down the left, then the right; a 36px
  game icon on an inset well (`ns.ItemWell`), the name in Label, under it in
  Note (12) textDim: rank, cost, cast time ("Rank 3 · 195 Mana · Instant"),
  "Passive", or for a spell not learned yet "Learn at level 26" with the name
  in textMuted and the icon desaturated. With no second line the name sits on
  the well's middle. Lower ranks and flyouts follow the stock settings.
- **Not on a bar:** a spell on none of the action bars (as the stock book
  reads it, `ActionButtonUtil`'s status; never a passive, a future spell or
  an auto attack) has an 8px dot in the accent on its well's top-right
  corner, in place of the stock book's highlight, and the stock tooltip line
  (`TALENT_BUTTON_TOOLTIP_NOT_ON_ACTION_BAR`, light blue). Read out of combat
  (stock code reads the bars); in combat the last answer stays. Redrawn on
  `ACTIONBAR_SLOT_CHANGED`, once a frame.
- **Assisted combat:** where the client has an assisted combat spell
  (`AssistedCombatManager`'s action spell, which the stock book shows above
  its pages), it is the first row under General.
- **Flyouts** (portals, for example): with "Use flyouts", as the stock book,
  a flyout is one entry ("2 spells" under its name: the ones known) and its loose spells are
  left out; a click lists its known spells (`GetFlyoutSlotInfo`, found in
  the book with `FindSpellBookSlotForSpell(id, true, false)`: a flyout's spells
  are hidden from the book, and by default the search returns the flyout
  holding them instead) right after it, indented 24px, each a spell row of its own (cast,
  drag, link); a second click hides them. The flyout itself drags to a bar
  and links. Without "Use flyouts", its loose spells instead. A search looks
  at the loose spells. The count in the subtitle leaves an opened flyout's
  spells out.
- **Click** casts (out of combat: a secure button over the hovered row, as the
  gear slots', hidden once its row holds another spell); **drag** puts it on a bar; **shift-click** links it. In combat
  the rows still link, but do not drag: the client blocks a spell pickup from
  addon code then (CLIENT.md, rule 4).
- **Cooldown:** the game's sweep over the icon (`CooldownFrameTemplate`), as
  the stock book.
- **Pet autocast:** "Autocast on" or "off" first on the line, the well's
  hairline in the accent while on; right-click toggles it (the secure button
  runs the game's `/petautocasttoggle`). Pet commands (Attack, Follow) only
  drag: cast by name they would be the player's own.
- **Training** (What's Training? loaded, `WT_API` with `GetSpells` and
  `Status`; without it no tab): a last top tab, "Training" (the addon's book
  icon), title "Training", subtitle the character and "3 spells to train
  now.". Its spells (`WT_API.GetSpells`) in its own groups and order under
  section headers with a count: Available now, Missing requirements, Coming
  soon, Not yet available, Pet abilities, Missing talents (weapon skills
  folded into their level's group; known and ignored left out). One column of
  rows (level, then name): icon well, name, "Rank 3 · Level 26 · Quest", the
  cost on the right (danger past your money); the tooltip is the spell's link.
  Redrawn on its Ready, SpellsChanged, LevelChanged and IgnoredChanged
  callbacks. Code in `Addons/WhatsTraining.lua` (docs/addons.md). The search stays the book's. Its professions page is not built:
  `WT_API` has no professions data (only the addon's private namespace).
