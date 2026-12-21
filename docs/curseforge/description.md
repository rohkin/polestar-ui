# The whole game screen, in Polestar's look.

**Polestar: UI is a free, open-source companion to Polestar for World of Warcraft: Forever.** It remakes the game's own windows and its HUD in Polestar's look, drawn with Polestar's own widgets, so everything follows your scheme, accent and font. Pick a screen layout for your role, and every window and piece of the HUD is placed for you.

**Needs [Polestar](https://www.curseforge.com/wow/addons/polestar).** Install both with the CurseForge app, restart the game completely, and a setup page opens on its own.

## Five screen layouts, one setup

Start from a layout built for your role: **Tank**, **Physical DPS**, **Caster DPS**, **Healer** or **Minimal**. The setup marks the one that fits your class and specialization. A layout places the action bars, chat, loot window and loot feed, micro menu and bag bar, cast bar, cooldowns, resource bar, unit frames, damage meter, tooltips and Polestar's own guide window and arrow, switches the action bars you use on, and sets the UI scale. It lives in an Edit Mode layout named "Polestar: UI", so your other layouts stay as they are, and "Use layout" puts the one you used back.

![The setup page: the five layouts to pick from, with the one for your class and specialization marked](https://raw.githubusercontent.com/rohkin/polestar-ui/main/docs/curseforge/media/setup.jpg)

The setup opens once on a new install, in six steps along the top: Layout, Game settings (locked action bars, abilities on key down, cooldown numbers, full tooltips and more), Chat, Windows (one switch per window, Polestar's or the game's), HUD and Finish. Open it again any time with `/pui setup`.

## A HUD in one look

Unit frames, action bars, the minimap, buffs and debuffs, cast bars, experience and reputation bars, the cooldown viewer, the personal resource display and nameplates, all in the same quiet look as Polestar's guide window.

- **Unit frames:** player, target, target of target, focus, pet, party and bosses, with a damage trail on the health, threat on the target and your own frame, and party members fading when out of range.
- **Action bars, bag bar and micro menu:** the game's own buttons in Polestar's look, with short key names that fit.
- **Cast bars, buffs and debuffs:** yours, your target's and your focus's, with a debuff's edge still showing its dispel type.
- **Experience and reputation:** a thin gold progress line with one line of text under it.
- **Loot feed:** what you loot, your money and skill-ups slide in at the bottom right; hover a row for the item's tooltip.
- **Chat:** tabs, edit box and windows restyled, with every line other addons add, and a Chat hides setting for fights and idle time.
- **HUD fade:** the unit frames and action bars fade while nothing is going on, the minimap, experience bars, micro menu and bag bar in fights; point at one and it comes back.

## Our own damage meter

Drawn from the game's combat data in the guide window's look: up to three windows, damage, healing and actions, current, overall and past fights, a spell breakdown on a click and a recap of a death. Show or hide it with a key binding or `/pui meter`.

## Character

Gear around the model, a foldable stats drawer, gear sets and titles, and the Reputation, Currency, Player vs. Player, Skills and Statistics pages as tabs along the top.

![The Character window: gear around the model with the stats drawer open](https://raw.githubusercontent.com/rohkin/polestar-ui/main/docs/curseforge/media/character.jpg)

## Spellbook

Every tab, search, cooldowns and pet autocast. Click to cast, or drag a spell to your bars.

![The Spellbook with its tabs, search and cooldowns](https://raw.githubusercontent.com/rohkin/polestar-ui/main/docs/curseforge/media/spellbook.jpg)

## Talents

The trees on the class's art, with search, and points staged until you press Apply.

![The talent trees on the class's art with staged points and an Apply button](https://raw.githubusercontent.com/rohkin/polestar-ui/main/docs/curseforge/media/talents.jpg)

## Bags and bank

All your bags in one grid, a guide panel with search, Clean up and a thin line for the space used. Bags can sort your items into categories (Recent, Quest items, Consumables, Weapons, Armor, Reagents, Trade goods, Junk and more) from the menu; make your own groups from a search, pin items to a heading, fold, rename, colour and reorder groups by dragging. The search understands `#kind`, `q>rare`, `ilvl>50`, `boe`, `bop`, `soulbound`, `!`, `&`, `|` and brackets. Prefer a window per bag? "Separate bags" is in the menu.

![The combined bags sorted into categories, with the search box and the space line](https://raw.githubusercontent.com/rohkin/polestar-ui/main/docs/curseforge/media/bags.jpg)

The bank and the Warband bank are the same panel, as head tabs beside the banker, in the same categories while the bags are, with a footer of links such as Deposit all.

## World Map and quest log

The game's own map with zones in a sidebar, zoom steps and full screen, and the quest log beside it.

## Collections

Mounts, toys, pets and appearances, each page counting what you have ("7 of 120 mounts collected"), with cards that list their facts.

![Collections on the Appearances page, a grid of what you have collected](https://raw.githubusercontent.com/rohkin/polestar-ui/main/docs/curseforge/media/collections.jpg)

## Every other window too

| Window | What it does |
|---|---|
| **Professions and Crafting** | A card per profession with its rank and spells; recipes by category with Can make now, search, the game's filters, reagents, and Craft or Craft all. |
| **Legacy** | The reward track, the challenges by category with search and objectives, and the legacy tree with points staged until you Apply. |
| **Social, Guild** | Friends, ignore list and raid; the guild roster, news, perks and log. |
| **Macros, Inspect** | The macro editor; other players' gear. |
| **Group Finder** | List your group, browse listings and search Who. |
| **Mail** | The mailbox and a send page, with Open all, attachments, money and COD, and warnings before a costly send. |
| **Auction House** | The full auctioneer: browse, bid and buyout, commodities with their quantity and total, and a Sell form. |
| **NPC windows** | Gossip, quest dialogs, merchant, trainer and the loot window, in the same look. The merchant can sell your greys when it opens. |
| **Tooltips** | Units and items as cards, with a portrait, name, pills and a health bar, and every line other addons add. |
| **Move frames** | Move any piece of the HUD with `/pui move`; each Edit Mode layout keeps its own places and `/pui lock` finishes. |

## Your game, your choice

- **Switch anything back.** Open a window's "..." menu and pick **Use game window**, or type `/pui <window> off` (`on` returns). One window, one piece of the HUD at a time; nothing is all or nothing.
- **Other addons.** If another addon draws the same part (a bar or unit frame addon, a chat or damage meter addon, a bag addon), one dialog at login asks whose to keep, once per addon. The other addon is never turned off by us.
- **Settings.** `/pui` opens our page in Polestar's settings, one tab per area.

## Getting started

1. **Install** Polestar and Polestar: UI with the CurseForge app, then restart the game completely.
2. **Pick a layout** on the setup page that opens on a new install, and finish the steps.
3. **Move what you like** with `/pui move`.

Installing by hand: unzip into `World of Warcraft/_forever_/Interface/AddOns/` so the `PolestarUI` folder sits directly inside it, and restart the game.

## FAQ

**Which commands are there?**  
`/pui` opens the settings, `/pui help` lists every window and its state, `/pui setup` opens the setup, `/pui move` and `/pui lock` move the HUD, and `/pui dock off` lets you drag windows anywhere instead of docking them from the top left.

**Can I change a window in combat?**  
No: the game does not allow it. Switching a window waits until the fight is over; crafting changes after `/reload`.

**Does it work with the gamepad UI?**  
With Forever's gamepad UI on, everything starts off and `/pui` is not available.

**Some links still open the game's own window.**  
Map and quest links in chat, the quest tracker and challenge links in chat still open the game's own map and Legacy window.

**I found a bug or want a window done.**  
Open an [issue on GitHub](https://github.com/rohkin/polestar-ui/issues).

***

## Links

- **Polestar:** [the guide addon this needs](https://www.curseforge.com/wow/addons/polestar)
- **Source code:** [github.com/rohkin/polestar-ui](https://github.com/rohkin/polestar-ui)
- **Issues:** [report a bug or ask for a window](https://github.com/rohkin/polestar-ui/issues)
- **Changelog:** [what changed in each version](https://github.com/rohkin/polestar-ui/blob/main/CHANGELOG.md)

## Licence

Free and open source under the [GNU GPL, version 3 or later](https://github.com/rohkin/polestar-ui/blob/main/LICENSE). No game art ships with Polestar: UI; the pictures show the game (© Blizzard Entertainment).

_World of Warcraft is a trademark of Blizzard Entertainment. Polestar: UI is a community project, not affiliated with or endorsed by Blizzard._
