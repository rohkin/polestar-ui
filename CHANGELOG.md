# Changelog

## Unreleased

- Polestar: UI's settings page moved from Setup to the Add-ons group in Polestar's settings, first beside Integrations, Community guides and Recorder (the classic settings layout, which has no Add-ons group, keeps it under Setup).
- Settings use the guide window's words: "Background" (was Background opacity), "Idle opacity" and "Combat opacity" (the HUD fade; the chat's was Faded chat opacity), "In combat" (was In fights), the damage meter's "Whole window opacity" and the loot feed's "Rows stay" (was Line time).
- HUD fade, as the guide window's opacity settings: the unit frames and action bars fade to 40% while nothing is going on (no fight, no target, no cast), and the minimap, experience bars, micro menu and bag bar fade to 40% in fights. Pointing at a piece brings it back, and Edit Mode shows everything. "Fade the HUD" and the two opacity sliders are on the HUD tab, and the switch is on the setup page too.
- Bags: the combined window is now a guide panel. It keeps the window's border, but has no starry band: the head is a plain row ("Bags" and your name) with gold buttons for search, Clean up and the menu, and the search opens over the title. Under it, toggles show your bag slots and the keyring (both off at first), and a thin gold line shows the space used ("63 of 76 used", "13 free"); the keyring's slots no longer count as free space. Group headings are gold with no counts. Free space reads as words ("13 bags", "14 reagent bag"), and you can still drop an item on them. The footer is a plain row with a "Clean up ›" link and your money. The one-window-per-bag look gets the same plain head and more room round its slots and between the windows.
- Bank: the same guide panel as the bags. The head is a plain row with the banks as tabs ("Bank", "Warband bank") and the banker beside them, and gold buttons for search, Clean up and the menu. Under it, a toggle shows the bank's bag slots (on at first; click one to buy the next), and a thin gold line shows the space used and free. The grid never scrolls: a big bank takes more columns, then smaller slots, to fit your screen. The footer is a plain row of links ("Deposit all ›", and at the Warband bank "Deposit money ›" and "Withdraw money ›") and your money; what the Warband bank holds sits beside the banker. With the bags sorted into categories, so is the bank: the same groups and gold headings (click one to fold it), and the free space as words ("35 slots"); "Sort into categories" is in the bank's menu too.
- Chat: in the guide window's look, as the damage meter. Its head is a plain row (no starlit band) with the guide's divider under the tabs, the side buttons are gold in their own column, and while you type the edit box is a footer row of the same panel. At rest it is just its messages on the world and the selected tab, faint: "Fade chat when idle" is now on by default (off in the Chat tab keeps it fully shown).
- The experience bar is redrawn as the guide window's progress line: a thin gold line with no box, rested shown as a fainter run ahead of it, and one line of text under it (your level; percent, what's left to the next level, rested).
- Polestar's guide-level mark on the experience bar is a short tick on the new line, its "Guide: 50" text at the end of the line's text row.
- Damage meter: Polestar: UI now draws its own meter from the game's combat data, in the guide window's look: a plain head (type, timer, session, settings, minimize) on one margin, each entry a row across the window as in the mock-up: rank, name, the amount short (412K) and its per second muted, over a thin progress line in its colour (or slim bars: the damage meter tab's "Rows"). Everything the game's meter does is there: up to three windows, damage/healing/actions types, current, overall and each past fight, lock, non-interactive, minimize, resize, a click on a row for its spell breakdown (shift-click keeps it open), a death's recap. Your own row is marked as the guide window marks its current step ("Mark your row"). The game's meter is switched off while ours is on and comes back when you switch ours off; your Edit Mode meter settings and windows carry over once and now live in /pui, Damage meter. In a fight the game hides the numbers from addons' arithmetic, so the percent and a player's breakdown show once the fight is over.
- Cast bars and the experience bar fill in your look's accent colour, as the guide window's progress line, so a cast and your experience read at a glance (with Polestar's "Class colour" on: your class colour).
- Unit frames: an enemy's or neutral creature's health is a deeper red or amber, so the name on it reads and the frame sits with the rest of the HUD; the line between health and power is the guide window's divider.
- Player frame: the stars on your health bar are now four-pointed stars, as on the Celestial look's arrow. The unit frames' new "Stars" setting picks them, the header band's constellation, or none.
- Windows: the "Menu scale" slider in each window's header is now a small size button beside the "..." menu, as on Polestar's guides window; its panel has the Menu scale and a Text size. Tabs fit at any text size (they drop their icons last).
- With Polestar hidden, our windows' dialogs, the size panel and Polestar's settings tooltip still show.
- Guild, Collections, Professions, Legacy and Group Finder: the side rail lights the page you're on and dims the others, as Polestar's rail does.
- Guild's roster, Friends and Collections (mounts, pets, toys) open with summary tiles: online, members and at the top level; online, friends and requests waiting; collected, usable here, species, learnt and favourites.
- Collections: the mount and pet card lists facts: a mount's type, source, faction, whether you can use it here (or why not) and favourite; a pet's owned count, tradable, unique and favourite.
- Settings: the note on blocked Bags and Bank is short, its reason in the tooltip.
- Item stack counts in the bags, bank, vendor and other item grids are outlined, so they read over bright icons.
- A setup page opens once on a new install: one switch per window and HUD part (Polestar's or the game's) and docking. Open it again any time with /pui setup or "Setup" at the top of the settings' Windows tab.
- With OpenMap installed, the map keys and quest log button open OpenMap's map, now in Polestar's look; OpenMap still moves and resizes it. With OpenMap, the map's buttons take Polestar's look: close and full screen, the quest log toggles, filter, pin, floor list, breadcrumbs and their menus.
- Bags can sort your items into categories (Recent, Quest items, Consumables, Weapons, Armor, Reagents, Trade goods, Keys, Junk...) from the window's menu, show item levels on gear and a coin on grey items, and Merchant can sell your greys when a vendor opens.
- Bags, categories view: small groups sit side by side, empty slots show as one "n free" tile per kind of bag, and you can make your own groups from a search, pin items to a group by dropping them on its heading, and fold, move and rename groups. The bags' search also understands #kind, q>rare, ilvl>50, ! (not), & (and) and | (or).
- Bags search and groups: binding words (boe, bop, bou, soulbound, account) and ( ) to group, as in "(boe | bop) & armor"; a group's heading can take a colour and be hidden (its items go to the next group, and the bags' menu shows hidden groups again), and you reorder groups by dragging a heading onto another. The bags have their own scale in the Layout tab.
- A loot feed: what you loot, your money (the moment it lands, a group split added once) and skill-ups slide in at the bottom right for a few seconds, an epic with a burst of light. Hover a row for the item's tooltip; move it with /pui move; choose what it shows, the lowest quality, how long and how many rows in the settings' HUD tab. The chat lines stay. With DaylightUI_QoL installed, the login dialog asks whose loot feed to keep.
- Tooltips: units and items show as cards. A unit gets its portrait, name (a player's in class colour), level, pills (reaction, type, rank, race, class), its health bar in its colour, its quest titles as headings and a 'Target:' footer. An item gets its icon, its name in its quality colour, and pills for item level, slot and type. Dividers separate the sections, and other addons' lines still show below. The border takes an item's quality colour or a unit's class or reaction colour, with Polestar's window shadow and accent rim, and the buff/debuff tooltip has the same look.
- Other addons doing the same job (for example DaylightUI, ElvUI, Bartender4, Details, Plater, Prat, AdiBags): at login one dialog lists the parts both draw, each named with the addon it clashes with, and lets you keep Polestar's or the other addon's for each. It asks once per addon; the other addon is never turned off, and /pui switches it later.
- When the game blocks something Polestar: UI tried ("Interface action failed because of an AddOn"), one chat line names it, once per session, so it can be reported.
- A gear set equipped in combat still goes on when the fight ends, now through a shared after-combat queue.
- Move frames (/pui move, the settings' new Layout tab, ; the game's Edit Mode does not open it): the bags, each bag's window, the loot window and the loot feed move there. Their places now follow the game's Edit Mode layout: each layout keeps its own, and a layout you use for the first time starts where you had them. The loot window and the loot feed have their own scale (50 to 200%) in the Layout tab. Your current places carry over, the loot window's from where you had the game's loot frame in Edit Mode.
- Chat can get out of the way: "Chat hides" (Never, In fights, In fights and when idle (the new default), Always) takes the background, tabs and buttons away in fights and the whole chat after "Hide after" seconds with no new message (loot, money, XP, reputation and skill lines don't count); the mouse over it, typing or a new message brings it back. Messages now stay 30 s ("Messages stay", 3 to 120 s), and the mouse over the chat shows faded ones again. With "Fade chat when idle", "Faded chat opacity" sets what stays, now 0 by default (it was 35%).
- Fixed: bags placed with Move frames or dragged while unlocked go back to their place when the bags are locked and unlocked again.
- Fixed: action bars: long key labels such as "s-Mouse Wheel Up" were cut to "s-M…"; a key now shrinks a little to fit, and mouse, num pad and other spelled-out keys show short ("s-WU", "c-M4", "a-N5").
- Fixed: Legacy: each talent tree's tab and heading show the points spent in that tree, not the total over all three.
- Move frames shows sample rows in the loot window and the loot feed, so you see what you are placing, and the Layout tab has a Bags scale.
- Unit frames move with /pui move (Move frames): the player, target, target of target, focus, focus target and pet frames each have a box, the party and the bosses one per group, and each Edit Mode layout keeps their own places. They start where you had the game's frames, at their Frame Size, in the same compact look. Each group has a scale, a width and a height (to make them bigger) and a "Placed by" choice in the settings' Unit frames tab: Edit Mode puts it back on the game's frame as before. Totems and the game's cast bars stay by the game's frames.
- Fixed: unit frames moved with Move frames left the game's status icons behind where the game's frames stand (the resting zZ, the target's skull, PvP icon and leader crown). Those are hidden now and drawn on our frames instead: resting and combat, leader or guide crown, PvP, raid marks, quest boss, ready check, a party member away (other group, summon, out of phase), the pet's happiness, and the party's debuffs (the game's own, next to each party frame). Party pets get small frames of ours under each party member. Switched off, the game's come back.
- Fixed: nameplates: a plate whose health bar comes back (after showing widgets only, or a frame last used for one) showed the game's name instead of ours; one name now shows, and a plate without a bar keeps the game's name.
- Bags: the window never has a scrollbar. When it would be taller than the screen it takes more columns, then smaller slots, to fit.
- Bags: your gold sits at the bottom right of the footer across from Clean up, and the bag slots sit left of the search on the same row, so the window is one row shorter.
- The class trainer's spell plan panel from Polestar now sits against the Trainer window instead of floating in the middle of the screen.
- Bags and Bank now show Polestar's quest mark, upgrade arrow, step glow and keep lock on items, and no junk coin on a grey item a quest still needs (needs Polestar 0.4.5 or later).
- Submenus in the World Map's filter menu (and other game menus we show) now open beside their row instead of replacing the menu (needs Polestar 0.5.0).
- The lock on locked tabs now uses the theme's icon colour, like Polestar's own icons.

## 0.3.2

- Auction House: long result lists scroll smoothly, and the window keeps up with the server's updates without lag.
- Auction House: a click on a category only picks it, as in the game's window; press Enter or Search to search it. The search box is always on the tab row beside the filters, and the level range is typed straight into the filter dropdown, which stays open while you tick filters.
- Auction House: click an auction to pick it, with a bid field, Bid and Buyout over the list and Cancel auction in the footer on Auctions. A greyed button says why in its tooltip, and Bid and Buyout still ask before spending. After a purchase the listings refresh in place.
- Auction House: buying a commodity shows the quantity, unit price, total and Buy together over the list, and highlights the listings that quantity buys from; the quantity takes up to eight digits.
- Auction House: column headers, the commodity panel and the Sell form stay put while the list scrolls. "Searching..." shows while results are on their way, Back returns to the results where you had scrolled, and a long list keeps loading after the server's throttle.
- Tooltips: on players and NPCs the guild shows as <Guild> in guild green, Horde and Alliance in their colours, the level coloured by difficulty (?? in red), a player's class in its class colour, Elite, Rare and Boss in gold, silver and red, and a recent ally's name in light blue.
- Bags: "Separate bags" in the window's menu opens each bag in its own small window. The bag keys and the bag bar open and close just that bag, B opens and closes them all, and "Combine bags" swaps back at once.
- Bags: the bags open stacked at the bottom right as the game's do, a closed bag leaves no gap, and they stay put. "Unlock bags" in the bags' menu (or "Dock bags" in the settings) lets you drag each where you like; "Lock bags" puts them back.
- Bags: click a bag's name for the game's bag settings: assign it to Equipment, Consumables, Profession Goods, Junk, Quest Items or Reagents, or leave it out of Clean up or Sell Junk. In the combined window, right-click a bag in the top row.
- Unit frames: a "Missing health colour" setting (any colour and opacity, right-click to reset) changes the colour of the empty part of the health bar, which is hard to see on some looks. The default is unchanged.
- Fixed: Talents: the trees no longer collapse into one row for some classes (seen on Priests), and every prerequisite line shows again, running between the icons as in the game's window.
- Fixed: icon borders no longer lose a side at some UI and Menu scales (talents, spells, gear slots, bags and other icons).
- Fixed: Chat: a window pulled out of the dock has its fold button on its header and no longer leaves an empty column beside the messages.
- Fixed: no more error at login about recent allies; a recent ally's name turns light blue once the game has loaded your recent allies (opening its Recent Allies list does).
- Fixed: an NPC window (Auction House, Bank, Mail, Merchant, Trainer) is no longer opened twice.

## 0.3.1
- Chat, damage meter and player frame: they now look like Polestar windows: the starry header band and accent rim over the chat tabs and the meter header, the rim on the player frame, and a window shadow round the chat. A chat window pulled off the dock gets its own header. All follow Polestar's Header band, Rim and Shadow settings; "Fade chat when idle" fades them too.
- Settings: Chat, Damage meter and Unit frames each have their own tab, where "Override Polestar's look" sets the starlit band, accent rim, border, shadow and background opacity for that element alone. Off (the default), they follow the Frames look as before. The unit frame and chat options moved there from the HUD tab.
- Bags, Bank: Clean up no longer stutters, and a cooldown timer no longer stays on the slot an item left.
- Polestar 0.4.3: windows follow Polestar's Menu scale the way its own settings window now does (a saved scale is no longer drawn about 9 % too large), and the header slider reads "Menu scale" again.
- Polestar 0.4.3: action and filter menus (the window's "..." menu, search and filter dropdowns, World Map filters) show every row instead of a scrolling list with a second filter box; choice lists still open on the current pick.
- Fixed: a four-part Polestar version older than 0.4.0 (such as 0.3.7.1) now counts as too old.

## 0.3.0
- Fixed: buying from a vendor now takes the vendor's batch (right-click buys one, the shift-click picker steps in batches) instead of a whole stack.
- Fixed: a Lua error (secret number, tainted by PolestarUI) when opening a second damage meter dropdown; the damage meter, chat and minimap menu looks are now drawn on a frame of ours instead of through the game menu's own textures.
- Experience bar: Polestar's "Completed quest XP" (the XP of quests ready to hand in, and "+1 level") now matches the bar: a see-through green band at the bar's full height with thin lines along its bottom and end instead of the game-style inset band and pip, the label in Polestar's font.
- Experience and reputation bars: the experience bar is now a solid Polestar-blue fill with the header's stars on a see-through black track, inside a clear outline, with clearer ticks; rested experience shows in Polestar's look (a see-through violet band past the fill, thin lines along its top and end) instead of the game's grey prediction and pip; renown factions are blue, friendships green, paragon factions by their standing; honor, artifact, azerite and house favour bars each wear their colour; a left-click on the reputation bar opens the Character window's Reputation page; Edit Mode, the second status bar, the maximum level, combat and switching off (`/pui statusbars off`) all keep working.
- Experience and reputation bars: the game's status bars now wear Polestar's HUD look in place (a dark track, the fill in the scheme's violet, blue while rested, a thin outline and shadow, thin ticks for the game's dividers, the text in Polestar's face), still placed and sized by Edit Mode, with the game's tooltips, text option and animations; `/pui statusbars` switches them off live. The reputation bar takes the watched faction's standing: red while hostile or unfriendly, yellow while neutral, green from friendly up; the other bars keep a plain colour for now.
- Action bars and bag bar: an empty slot (on the bag bar, a slot with no bag, in place of the game's empty-bag art) now shows Polestar's star faintly in its centre, in a lighter shade of the accent; to hide empty slots, untick the game's own "Always Show Buttons" for the bar in Edit Mode (they come back while you drag something onto the bars). Settings, Icons: the preview shows an empty slot too.
- Settings: the Icons look (action and bag buttons, the micro menu, buffs, the cooldown viewer) now has a tab of its own, Icons, with a live preview of an action button over its rows that follows every change.
- Chat: the chat window no longer fades back when the mouse leaves it: its background, outline, tabs and side buttons stay fully shown. Settings, HUD, Chat: "Fade chat when idle" brings the old fade back, live. Old messages still fade out as the game does them.
- Chat: the chat tabs now look like the Character window's tabs: the label centred, dim, the selected one bright over an accent underline across the whole tab; whisper tabs too.
- Unit frames: the power number (mana, rage, energy...) is now on by default, right-aligned at the same spot as the health value on the power bar of every frame, following the same Status Text options.

- Unit frames: health just gained (regeneration, heals) now shows in green ahead of the health bar for a moment, the bar then filling up to it, the mirror of the damage trail; on every health bar with the damage trail, and off with it.
- Fixed: a sliver of red no longer shows at the end of a health bar while health regenerates; the damage trail's red now ends just inside the bar's fill, so it shows only for real losses.
- Unit frames: damage, heals and misses now show over the player's and pet's portraits, always shown, as on the game's own frames.
- Quest log: with ForeverQuestTint, quests Forever added now show its marker beside the title, its objective colour and its teal wash on their details in our quest log, and its wash and logo on the quest dialog, and its teal gradient on the map's quest icons (the game's ! and ? pins and Questie's) on our World Map, following its settings.
- **The addon folder is now `PolestarUI` (was `Polestar_UI`).** Update, log in once with the old `Polestar_UI` folder still installed (your settings move across on their own), then delete `Interface\AddOns\Polestar_UI` and `/reload`. If the old folder is already gone, rename `Polestar_UI.lua` to `PolestarUI.lua` in your `WTF` SavedVariables folders (account and each character) to get your settings back.
- World Map: with Questie, its map icons (quest givers, turn-ins, objectives with their glow) now show on our map too, on zones, continents and Azeroth as on the game's map, and follow Questie's settings and changes at once. Hovering one shows Questie's tooltip (Shift for its long form) in Polestar's look; a click opens the icon's zone on our map, a modified click does what it does on the game's map (chat link, hide the quest, TomTom), a right-click goes out a map. Questie's patrol paths (the lines an NPC walks) are drawn too.
- World Map: map icons that other addons place through the HereBeDragons-Pins library (HandyNotes, TomTom and the like) now show on our map too, without tooltips or clicks yet. Not checked in game: none of these addons was installed when this was written. Addons that draw on the game's map with their own pins (GatherMate2, GatherPathForever, ForeverFishing) still show only on the game's map.
- Fixed a dark band inside the edges of the damage meter, the minimap and other HUD frames: the window shadow no longer reaches inside the frame.
- Removed the EllesmereUI integration: the Social friends list no longer shows EllesmereUI's friend groups (sections, colours, folding, moving, renaming, deleting, "Add to Group" in a friend's menu), our nameplates no longer start off beside EllesmereUI's nameplates, and Bags and Bank no longer stand down beside EllesmereUI's bags.
- `/pui` opens the settings page, which shows the version; `/pui help` lists the windows and commands.
- Character, Guild, Macros, Mail and Quest dialog: a side panel (the Stats drawer, member details, icon picker, open letter, quest portrait) and its window now read as one window at every border size: one outer border and one shadow round both, a thin divider between them instead of two borders at the seam; changing the border follows live.
- Micro menu and bag bar: the game's micro buttons and bag bar now wear Polestar's look in place (the game's icons kept, the open window and alerts in the accent, a latency dot in the game's latency colours; bag slots as the action buttons, lit while the bags are open), still placed by Edit Mode, with our window doors untouched; `/pui micromenu` and `/pui bagbar` switch them off live.
- HUD: unit frames, cast bars, buffs, cooldowns, the resource display, nameplates, the damage meter, action and bag buttons, the micro menu and the minimap now follow Polestar's Frames settings: their edges take the window border's colour (or the accent) and size, laid as on Polestar's windows (the first pixel on the element, a thicker border growing outward; 2 px at most on buttons, icons and nameplates), vanish with the border off (threat, focus and active edges stay), and Polestar's window shadow falls round them as round its windows; their ground follows Polestar's background opacity. Settings, HUD: Frames, Plates and Icons each can override Polestar's look (border, its size and colour, accent, hairlines, shadow and its strength, background opacity), so windows can keep a thick border while icons stay thin; an earlier HUD opacity of your own carries over.
- Nameplates: the cast bar is thinner (10 instead of the whole 16-high cast area) with no spell icon, as most plate addons draw it; Settings, HUD, Nameplate cast bars: "Cast bar icon" brings the icon back at the bar's left, "Cast bar height" sets 6 to 16. The game's red "targets you" and important-cast outlines no longer show round and through the bar: our border takes their colour instead.
- World Map: the map's filters (and what other addons add to them, such as Polestar's Nearby services and NPC services) are now part of the filter dropdown under the search, not a second game menu; a check keeps the dropdown open, a submenu opens in its place with Back.
- Immersion: with Immersion loaded, our Gossip and Quest dialog start off, so its dialogs no longer open beside ours. A saved choice wins (`/pui gossip off` and `/pui questdialog off`, then /reload, if you switched them on).
- Auction house addons: with Auctionator, AHledger, CraftProfit, TradeSkillMaster, Undying or Naowh Forever loaded, our Auction House starts off, so the game's window they build on still opens. A saved choice wins (`/pui auction off`, then /reload, if you switched it on).
- Bags and Bank stay off while Baganator or Bagnon is loaded (their own bags and bank take over); switching Bags off no longer brings back the stock bags beside them.
- Clique: our unit frames register with click-casting addons such as Clique, so their bindings work on them.
- Tooltips: the ground takes the colour scheme's background (a dark fallback where white text would not read on it) and follows a scheme change live.
- Fixed: a "stack overflow" error in the minimap with map pin addons that add thousands of pins.
- Fixed: clicking New or Change Name/Icon in Macros, with another window docked after it and no room left for the icon picker, no longer raises a Lua error.
- Opening a docked window's side panel (the Macros icon picker, the Character stats drawer, Guild member details, a Mail letter) no longer closes that window when room runs out: the dock closes the other window instead.
- Fixed: the trainer window no longer errors when the game hands over the trainer's name as a secret value; the subtitle then shows only what can be learnt.
- Fixed: more values the game can hand over as secret no longer raise errors: an inspected player's faction (Inspect), a target's name for Add friend and Block (they open the name dialog instead), the pet's family and level (Character, Pet tab), your GUID in the Auction House bid status, and the level in the Trainer's requirement check.
- Fixed: the Macros icon picker's "Click on an icon to set it as the macro's icon." hint wraps instead of being cut off.
- Guild: a member note's Edit icon opens the game's guild window, where you pick the member and edit the note (the game forbids addons to save notes, even through its own note popup; this ends the ADDON_ACTION_FORBIDDEN on saving one). Greyed in combat.
- Fixed: using a toy from the Collections window's Toy Box no longer raises ADDON_ACTION_FORBIDDEN; a secure button over the hovered toy uses it.

## 0.2.0

- Settings: a Polestar: UI page in Polestar's settings (each window and HUD part on or off, docking, the unit frame options, chat history; reset restores our defaults), "Settings…" in every window's menu, the Bags in Polestar's Move frames, coins in Polestar's localized symbols with gold in thousands; Polestar 0.4.0 or newer is now required.
- Polestar 0.4.0: live slider and colour ticks repaint only cheap parts (unit frames, auras, tooltip hairline); handlers that lay out take full changes alone; HUD bars and the damage trail snap under Reduce motion; tooltips use Polestar's solid tooltip ground.
- Nameplates: the game's enemy and friendly nameplates in Polestar's look: flat health bars in the theme's colours (hostile, neutral, friendly, threat, tapped), an accent outline round your target, the cast bar as Polestar's cast bars draw it, square aura icons and Polestar's face; every nameplate option stays the game's, and friendly plates in dungeons and raids keep the game's look. Off by default beside Plater, Platynator, KuiNameplates, Threat Plates or EllesmereUI's or ElvUI's nameplates (`/pui nameplates on|off`).
- Spellbook: with What's Training? loaded, a Training tab lists what your class trainer teaches now and later (available, missing requirements, coming soon, not yet available, pet abilities, missing talents) with level and cost, from its public API.
- Spellbook, Talents, Auction House, Collections, Legacy, Merchant, Social, Trainer and World Map: the search moves into the filter dropdown at the tab row's end (click the box to type, so movement keys never land in it; Enter keeps the search and closes it), leaving the tab row to the tabs; the filter button stays lit while a search runs. Merchant's filter is now Polestar's dropdown; the World Map's game filter menu opens from a row under the search.
- Unit frames, auras and minimap: hovering an aura under the target or focus frame, the party, pet or target of target frames, or the minimap's edges no longer shows the game's hidden parts' tooltips beside ours; the minimap's zone name shows the zone tooltip.
- Talents: with Talents Forever loaded, a footer button opens its planner and a pulsing gold edge marks your next planned talent point (following its "Show plan on the game's talents" setting).
- Fixed: Bags search dims the items that don't match again.
- Fixed: a dragged Bags window keeps its place, and docked windows stay docked when their header is dragged, with Polestar 0.4.0.
- Fixed: posting or updating a Group Finder listing no longer triggers a blocked-action error; Browse picks your listing's activities and waits for Refresh.

## 0.1.0

- Group Finder: a new Polestar window for the game's premade Group Finder, opened by its key, the Who key, the Group Finder button (shift-click: the game's window) and Who results. Listing (categories, activities with level ranges and lockouts, playstyle, voice chat, roles, Post and Update), Browse (sorted results with every member, whisper, invite, report) and Who (query, filters, invite, whisper). Unlisting and posting with a comment open the game's window. `/pui groupfinder on|off`.
- Collections: a new Polestar window for the game's Collections: Mounts (favorites, faction marks, model, source and lore, Mount/Dismount, filters, search, drag to bars), Toy Box (favorites, cooldowns, use on click out of combat, filters), Pet Journal (favorites, cooldowns, model, Summon/Dismiss, drag to bars) and Appearances (items by slot and weapon type, sets with variants, favorites, source tooltips, class filter, search). `/pui collections on|off`.
- Bags: a new Polestar window for your bags: every bag in one grid with the game's own slots (use, sell, split and enchant as in the game, in combat too), the equipped bags and money on the first row, free slots in the subtitle, search, Clean up and new items glowing until hovered. The bag keys, the bag bar and the game's own openers (vendors, trade, enchants) open it. `/pui bags on|off`.
- Baganator: a Polestar skin for Baganator's bags, bank and guild bank (Polestar's ground, hairlines and fonts, slots edged by quality, following Polestar's scheme and skin); its categories and settings stay Baganator's. With Baganator loaded our Bags window starts off. `/pui baganator on|off`.
- Unit frames: Polestar's own player, target, focus, target of target, pet, party and boss frames (slim bars, level chip in the game's difficulty colour, square 3D portraits), placed and sized with Edit Mode. Health fills in the header band's blue (class colour with Class colour on), party frames show role icons, and hovering shows health and power with the game's Status Text setting.
- Unit frames: a damage trail (the health just lost held red, then drained), clear incoming heals and shields, darkened heal absorbs, end glows past the bar for shields and heal absorbs, a soft threat glow, smooth bars, the cost of the spell being cast on the power bar, and Polestar's star constellation on the player bar. Power text follows the game's Status Text display.
- Unit frames hide with the game's own in cutscenes and spectator views, and names in Cyrillic, Korean or Chinese draw in the game's face for that script.
- Player names and notes in Group Finder, Social and Guild draw Cyrillic, Korean and Chinese in the client's own face, with no boxes and safe in combat.
- Buffs, debuffs, target and focus auras: square icons with a thin border in the debuff type's colour, in Polestar's numbers; a row under the target and focus frames, your own first and larger. Right-click, tooltips and Edit Mode work as before (`/pui auras off`).
- Cast bars: your, your target's and your focus's cast bars as thick flat bars with icon, name and time inside; grey when it can't be interrupted, red when interrupted or failed (`/pui castbars off`).
- Action bars: square buttons with a thin border, outlined keys and counts, and an accent wash while pressed or on, for every bar, the pet and stance bars and flyouts; Edit Mode settings untouched (`/pui actionbars off`).
- Minimap: square with a thin accent border and an N while it turns; the zone name and clock sit inside, the mail, calendar and tracking icons in the corners, addon buttons in a flyout from an addons icon; draggable to any screen edge in Edit Mode (`/pui minimap off`).
- Cooldown Viewer: essential, utility and tracked buff icons and bars in the HUD's look, with square icons, a hairline and a square sweep; Edit Mode settings stay the game's (`/pui cooldowns`).
- Personal Resource Display: the game's own bars in Polestar's look (flat fills, track, hairline, heal, absorb and cost segments); every Edit Mode setting stays the game's (`/pui resource`).
- Damage meter: the game's own meter in the HUD's look (ground at its Background Transparency, flat bars or class colours, Polestar's faces and glyphs, restyled menus), with the session letter on an accent chip; Edit Mode, extra windows and the breakdown stay the game's (`/pui damagemeter on|off`).
- Chat: a calmer look with a soft ground and no outline at rest, the full ground and side buttons fading in on mouse-over, tabs as plain labels with an accent underline, and the edit box ringed like Polestar's inputs; the social button opens Polestar's Social window.
- Chat: copy your chat as plain text (side strip button or a tab's menu); chat windows keep their last lines across /reload and logout.
- Windows are smaller on a compact grid with a slimmer header, and page navigation moves to top tabs or a slim icon rail: Character (700x540), Talents and Spellbook (780x650, 720x600), Professions and crafting (792x600), Legacy (760x600), Guild (740x520), Inspect (640x540), World Map (a bigger 900x600 map), Auction House (880x600), Gossip (520x400), Quest dialog (520x540), Mail, Bank, Social, Trainer, Merchant and Macros (560 to 640 wide).
- Guild: the guild window in Polestar's look (shift-click the guild button for the game's window): the roster with sortable columns, member details, message of the day, guild information, challenges, news, perks, rewards, the log, Invite member, Guild control, Guild chat and Leave guild. Every page keeps its tab row with status text.
- Macros: /macro and the game menu open Polestar's window: general and character macros with counts, Save and Cancel, a name and icon picker with the game's icon filter, drag to a bar, and shift-clicked links written as /cast, /use or /equip lines. Editing waits out combat.
- Inspect: inspecting a player opens Polestar's window with their gear, enchants and sockets, model, PvP rank and honorable kills, and guild.
- Character: the sections are top tabs with the game's own tab icons; the page's title is your name with your chosen title, and the subtitle your level and class in its colour.
- Switching windows swaps them in place: the Polestar button above a game window closes it and opens Polestar's, and "Use game window" does the reverse (an NPC or crafting window: Polestar's from its next opening, the game's after /reload).
- Spellbook: the search placeholder reads "Search", and opening a flyout (a warlock's Summon Demon) lists its spells.
- Talents: no more "talents open at level 10" on a second spec just bought; it waits for the game, then shows the tree.
- Fixed: Legacy reward text no longer shows a stray "|"; the unlearned profession card text matches the other cards; no trailing period in the Professions subtitle.
- Fixed: the Character Skills page no longer errors when a skill's bonus is secret; it shows the last bonus read.
- Fixed: Mail no longer errors after taking an attachment or opening a letter with fewer attachments, nor the Character flyout on a slot with fewer choices than the last one.
- Fixed: the Character flyout's Put in bags and wearing an item do nothing while a spell waits for its item, instead of a blocked-action error.
- Fixed: the Polestar button above the game's World Map now closes it and opens Polestar's map.
- Fixed: hiding Polestar no longer hides Polestar: UI's windows and their dialogs.
- Fixed: a hatched circle inside the square minimap near area quests.
- Fixed: floods of secret-value errors from unit frame segments, target and focus cast bars, and target and focus aura rows in combat and PvP.
- Fixed: the stock pet frame's red attack pulse and threat flash no longer show round the pet portrait, and the pet frame no longer jumps to the screen's top left.

## 0.0.6

- Character: pick your title; save, wear, rename and delete gear sets; gear slots show sockets, gems, counts, cooldowns and broken items, with Alt-hover choices for another item; reputation, currency and skill details; Honor's weekly cap, season progress and rewards; your pet's loyalty, happiness and stats.
- Social: friends, friend requests, recent allies, the ignore list and the raid in Polestar's look, with the game's tooltips and menus; drag players between raid groups, ready check, role counts, Raid info and party conversion.
- Bank: the Bank and Warband bank in one grid with bag slots, search, Clean up, Deposit all, money and a warning before a refundable item goes into the Warband bank.
- Mail: the mailbox and a send page in Polestar's look, with Open all, shift-click to take a letter whole, attachments, money and COD, and warnings before costly or refundable sends.
- Gossip: NPC conversations open Polestar's window, with the NPC's portrait, quests, options with their icons, and keys 1-9 to pick.
- Merchant: Buy and Buyback with every price and currency, the game's purchase warnings, Repair all, Sell junk, refunds and Restock.
- Trainer: categories, each spell's cost and needs, Train, and your money or pet training points.
- Quest dialog: quest givers open Polestar's window with the offer, progress and reward choice, and the best pick marked.
- Loot: the loot window in Polestar's look, with quest items marked and the master loot menu.
- Auction House: the auctioneer in Polestar's look, with the full stock feature set: search and filters, commodity and item buying, posting, your auctions and bids, and the WoW Token.
- World Map: filter and map pin buttons, and your coordinates and the cursor's at the bottom left.
- Quest log: right-click a quest to track, focus, share or abandon it; party members and money needed on quests, and a red count when the log is full.
- Spellbook: a Filter button, portals and other flyouts as one entry, the game's skill-line icons, and marks for spells on no action bar.
- Talents: Activate and Reset, the game's search options, drag learnt talents to your bars, and disabled buttons say why.
- Professions: favorite recipes, Track recipe, Link profession, item-level search, skill-up chance in the tooltip, View crafters, tool and gear slots, and Craft says why it is disabled.
- Legacy: status lines in place of instructions, and filters that show how many are on, with Clear filters.
- Chat: the selected tab is the only one that looks selected.
- Windows: each window's options are in its "..." menu.
- NPC windows stay open when a bag addon such as Baganator opens its bags.
- Quest dialog: closes itself when another addon accepts or turns in the quest.

## 0.0.5

- Chat: each chat window is one Polestar window, its tabs as the header and the input line as the footer. The side buttons, scroll bar, resize grip, minimised windows, the dock's overflow list, the chat's right-click menus and chat bubbles (outside instances) take Polestar's look too.
- Tooltips: the comparison tooltips' "Equipped" plate in Polestar's look; tooltips a little more see-through than the windows, following the Background opacity.
- World Map: Polestar draws its map features on our map, when the Polestar version installed supports it.
- Releases upload to CurseForge.

## 0.0.4

- World Map: the game's map in Polestar's look, opened from the map key. The sidebar lists the maps above, the zones, a zone's dungeons and caves, and a map's floors; zoom steps and full screen.
- Quest log: a flyout beside the map, from the quest log key and micro button (shift-click for the game's map). Headers that fold, search, each quest's level (elite marked +), difficulty colour and objectives, and the map's filter menu, kept in step with the game's map.
- Quest details: click a quest for its objectives, text and rewards (experience with its share of your level), with Track, Share and Abandon.
- Tooltips: the game's own tooltips in Polestar's look, with every line other addons add to them.
- Chat: the game's own chat windows, tabs and input line in Polestar's look, at your chat opacity.
- Switch a window between Polestar's and the game's at once: "Use game window" in its "..." menu, the Polestar button above the game's window, or `/pui <window> on|off` (crafting after `/reload`). `/pui tooltips` and `/pui chat` switch the same way.
- The windows dock from the top left as the game's own do (`/pui dock off` frees them) and follow Polestar's Menu scale, its slider in each header.
- Crafting: the window is titled by its profession.
- Known: map and quest links, the quest tracker and the game's other ways to the map still open the game's map.

## 0.0.3

- Legacy: Forever's Legacy System window in Polestar's look, opened from its key, the achievements key and the Legacy micro button (shift-click for the game's own). Rewards, Challenges and the Tree on a rail on the left.
- Reward Track: each reward at the legacy points it needs, the next one marked, with progress toward it.
- Challenges: categories that fold as the game's do, search, and the game's Completed/Incomplete filters; each challenge's legacy points and the date earned; click for its objectives, shift-click to link it in chat or track it.
- Legacy Tree: the Professions, Adventure and Progression trees; click to learn a rank, right-click to take one back, then Apply, Undo or Reset.
- Crafting: an enchant gets an item slot, listing what it can go on (worn items marked); long recipe names take a second line.
- Known: challenge links in chat still open the game's window.

## 0.0.2

- Professions: a card per profession with its rank, its spells (click to open, drag to your bars) and the game's card art; unlearn a primary profession from its card.
- Crafting: the game's crafting window in Polestar's look. Recipes by category, "Can make now" and "Recent" first, search and the game's own filters; the product, its reagents and what else it needs; Craft and Craft all with a quantity.
- Switch between professions from the rail on the left; both windows open in one shared place.
- A spell or item dragged from our windows now drops where you release it, and a fast drag takes the one you pressed.
- Spellbook cooldowns show in combat, and the micro buttons no longer cause blocked-action errors in combat.
- Known: casting by click from our windows (spells, professions) works out of combat; dragging works in combat. Other addons' panels in the game's crafting window (Auctionator, CraftProfit, CraftShuffle) do not show in ours yet: `/pui crafting off` and `/reload` give the game's window back.

## 0.0.1

- First version: the Character window (gear, stats, Reputation, Currency, Player vs. Player, Skills, Statistics), the Spellbook and Talents, in Polestar's look.
- `/pui` lists the modules; `/pui <module> off` and `/reload` gives back the game's own window.
