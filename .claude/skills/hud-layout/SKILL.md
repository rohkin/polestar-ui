---
name: hud-layout
description: Design and review the in-game HUD layout of Polestar: UI (the screen layouts in Layouts.lua: unit frames, action bars, chat and loot window, damage meter, minimap, buffs, cooldowns, cast bar, micro menu, Polestar's guide window and arrow). Use before changing a preset or a HUD piece's place or size, and to review every in-game screenshot of a layout before reporting it (run the review as a fresh agent). Triggers: "layout", "preset", "where should X go", "it overlaps", "not lined up", "review the screenshot".
---

# HUD layout: design rules and screenshot review

Salvaged (2026-12-18, in our words) from public game-UI skills: the priority tiers, visibility rules and
visual budget of Claude-Code-Game-Studios' ux-design/ux-review (MIT), and the screenshot review procedure
of amramos' game-ui. Left out: their studio workflow and GDD files, and amramos' ban on dark shapes with
gold borders or text (Polestar's style is gold on dark, by the user's choice). Added: what this project
learnt in game. Placing code and its traps: `Layouts.lua`, `docs/movers.md`; seeing the game: the
`check-in-game` skill.

## 1. Design rules

**Priority tiers.** Sort every piece before placing it:
- Must see in a fight: own health and power (player frame), target, cast bar, the main action bar, cooldowns,
  the class resource. Centre-low, near the character, eyes travel least.
- Should see: target of target, focus, party/raid, boss frames, swing timers, debuffs. Second ring.
- Glance: minimap, buffs, experience/reputation, the quest tracker, Polestar's guide window and arrow,
  the damage meter. Corners and edges.
- On demand only: micro menu, bag bar, loot window out of a fight. Hidden or faded until pointed at
  or needed (`Fader.lua`: rest, fight, hover).

**Visibility rules.** Every piece has a rule for when it shows; nothing covers the centre (the character
and the space round it) without one. Combat-only pieces (swing timers, extra bars in Minimal, the meter
swap) hide out of a fight; info pieces fade in fights.

**One of each.** No piece duplicates another: health and power live on the player frame, so the personal
resource display keeps only the class resource. One damage meter place (it swaps with the loot window).
The game's bar art (gryphons, end caps, page arrows) is off: ours dress the buttons.

**Alignment.** Pieces that sit side by side share an edge: the buffs' top on the minimap's top, the debuffs
under the buffs, the loot window the chat's mirror (same size, same height, same inset from its edge),
the side bars level with the bars beside them. Anchor to the neighbour (relativeTo a frame name) rather
than repeating a number, so a change follows. Equal gaps (8 to 12 UI units) between neighbours.

**Edges and safe zones.** Corner pieces anchor to their corner; centre pieces to the centre; a wider
screen then only spreads the edges. Keep 16 to 20 units from the screen's edge. Mind the top: the
experience/reputation line and its text row take the top ~40 units.

**Budget.** Count what shows in a fight; each preset says what it gives up for its role (Minimal: one bar,
slim frames; Healer: raid frames centre). The middle third of the screen holds only must-see pieces.

**Every place is written.** A preset that leaves a piece at Modern's default has decided nothing about
it: every piece on screen (including tooltips, swing timers, Polestar's guide window and arrow, the
loot window) gets a place per preset.

## 2. What went wrong before (check these first)

From the user's screenshots, 2026-12-18:
- Blizzard bar art came back (the preset left `HideBarArt` and the end caps at Modern's).
- Minimap and buffs not lined up.
- Tooltips drawn over the loot window and meter (the HUD tooltip's default corner).
- Damage meter rows blank in a fight (an error elsewhere stopped its refresh: check BugGrabber first).
- Swing timers on the action bars; Modern's places for pieces a preset did not name.
- The reputation bar in the game's old style next to our experience line.
- The loot window bigger than the chat.
- Micro menu and bags overlapping the bars; the meter on top of the loot window.
- A health/mana display under the character duplicating the player frame.

## 3. Screenshot review (a fresh agent, every round)

Spawn a general-purpose agent with: this skill's path, the screenshot path(s) (full screen, native size),
the preset's intent (role, what it gives up) and the frame rects the check printed. Not your conclusions.
It reports; you fix. Steps:

1. **Native size first.** Judge the whole screen at its real size; crops are for reading small text,
   never for approving.
2. **Name every piece** on screen and why it is there; anything with no reason, or shown twice, is a finding.
3. **Squint test.** Look at it as if greyscale and blurred: the must-see tier should stand out first,
   the glance tier recede. Anything loud in the glance tier is a finding.
4. **Walk the rules** in section 1 and the list in section 2: overlaps (including a piece's text and
   tooltip), alignment of neighbours, equal gaps, edge margins, visibility in and out of a fight,
   duplicates, game art showing.
5. **Worst state.** Ask for or note what was not shown: combat, a group, a long buff list, a boss fight,
   a vehicle. Name what still needs seeing rather than passing it.
6. **Report at most ten findings**, worst first, one line each:
   `[F<n>] <piece>: <what is wrong> -> <smallest fix>` (with the frame rects where useful). Then one
   line on what was not checkable.
