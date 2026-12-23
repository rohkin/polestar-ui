#### Auction House (`AuctionHouseFrame`) — Risk: medium
Forever loads the mainline auction house (`C_AuctionHouse`, commodities and
items), demand-loaded, with Camelot's category data. Opened by the
interaction manager (Auctioneer) and by `GameEvent`
(`AUCTION_HOUSE_SHOW`/`CLOSED`): both are taken (`ns.Interaction`,
`C_AuctionHouse.CloseAuctionHouse`); the stock addon is never loaded while
ours is on.
- **Shell:** the compact grid (`ns.Compact`), 880×600 (was 960×680). The
  sidebar (200) stays as the category column, content as Crafting's recipe
  list: Polestar's lockup and version line parked, its rows from the top.
  The pages are top tabs (`ns.TopNav`, the stock bottom text tabs, no
  icons): Buy, Sell, Auctions, Bids (the stock Auctions tab's two sub-tabs as
  tabs of their own). The tab row's right end, as the stock search bar: the
  player's money, the search box (always shown; its width fitted to what
  the row leaves, 200 at most), the filters (sliders) and the Search button.
  The auctioneer
  (`UnitName("npc")`) leads the band's one-line subtitle, then a count: the
  results, how many of the item are in the bags, the auctions and how many
  sold, an item's listings, the bids and how many are outbid; what a click
  does is in each row's tooltip.
- **Lists:** every list is the stock table: a header row, the sortable
  columns a click away (the last clicked first, a second click turns it, two
  sorts at most, kept for the account per list as the stock
  `g_auctionHouseSortsBySearchContext`); each row the item's well and name
  (equipment with its required level after it, unless a column shows it), a
  line under it (sellers, bid status; a row with none has its name in the
  middle), then the columns from the right. The
  row tooltip is the stock one: the item's link, a listing's sellers and time
  left, the player's bid status, the high bidder or buyer of the player's own
  (`RequestOwnedAuctionBidderInfo`). Ctrl-click dresses up, shift-click links
  in chat. Long lists (Buy's, Sell's listings, one item of yours) ask for their next page within 30 rows of the end
  (`RequestMore*Results`), once per page; a request the client dropped
  under its throttle is asked again on `AUCTION_HOUSE_THROTTLED_SYSTEM_READY`.
  The header row (and the commodity panel, the bid bar, the Sell form over
  it) stays put as the rows scroll: it lies in the shell's preview slot
  (`W.ShellPreview`, `f.psFixed`), the scroll frame under it (`f.psListH`,
  the list's own view height). A click on an auction picks it, as the stock
  lists' selection: highlighted (the selected wash, `r.Sel`), kept by its
  auctionID so the highlight follows it through the pooled rows; a new
  list (search, sort, item, tab) picks nothing. While a query's results are
  on their way (none listed and not full: the stock ResultsPending) the
  list says "Searching…" instead of stale rows or "Nothing found.", and the
  band leaves the count out.
- **Performance:** every list is virtual: a pool of rows as many as the view
  holds (and one more), placed at their results' places in a scroll child as
  tall as the whole list, filled again only when a scroll changes the first
  row shown (browse results read once per page paint, listings by index). A
  row is anchored once per column set (each list's set made once,
  `makeCols`) and writes a cell only when its value changed. The tabs,
  sidebar and filter glyph repaint on a change of page, tab or category
  (`paint`); the footer and header rebuild only when their key changes.
  Events go to what they change: `ITEM_KEY_ITEM_INFO_RECEIVED` and
  `EXTRA_BROWSE_INFO_RECEIVED` refill only that item's rows; results,
  listings, owned auctions and bids repaint the page (or the sidebar too) at
  most once a frame (`later`, `C_Timer.After(0)`); the throttle events only
  Sell's Post; `PLAYER_MONEY` the money line, Sell's Post at once and the
  prices' colours. Sell's fields repaint only the deposit, total, reason and
  Post (`sellState`). A new search, sort, page or item starts the list at its
  top; rows added keep the place.
- **Buy:** the category column is the stock category tree, built as Camelot's
  `Blizzard_AuctionData.lua` builds it (names from the client): a category
  picked opens its subcategories under it, a subcategory its own, indented;
  a click on one on the picked path closes it. A click only picks it, as the
  stock `OnFilterClicked`; the search (Enter, or the Search button) goes with
  its item class filters. All, Favorites (dimmed with none), and the WoW Token where
  the client shows it (`C_WowTokenUI.ShouldDisplayInAuctionHouse`). The
  search sends on Enter; a link shift-clicked with no chat line open
  fills it. The sliders button holds the stock filter dropdown: the level
  range as two boxes in the dropdown itself (laid over a blank row of the
  shared menu while ours shows), the client's filter groups
  (`GetFilterGroups`: usable, upgrades, the rarities; a toggle shows the
  menu again at once, open), kept per character, the glyph lit while one
  is set, its tooltip counting them ("Filters (2 on)"), and Clear filters. Results:
  name, the category's column (required level, slots, skill), available,
  lowest price (red over the player's money), a favorite star; a right-click
  is the stock favorite menu. The window opens on the favorites when there
  are any.
  - A commodity: its listings (unit price, quantity, sellers), how many are
    up, and over them the stock buy panel: a quantity stepper (eight digits,
    `ns.Stepper`'s `digits`), the unit price, the total and Buy; the rows
    that quantity buys from are highlighted; a listing clicked picks every
    unit up to its price. Buy is `StartCommoditiesPurchase` then
    `ConfirmCommoditiesPurchase` on the quote in `W.Modal` (Buy off, saying
    why, when the total is over the player's money), its last ten
    seconds counting down in the title (`GetQuoteDurationRemaining`), closed
    and dropped at none left; a quote over 5% dearer is refused.
  - An item: its auctions (current or least bid, buyout, quantity, time
    left; the player's bid green, outbid red). A click picks one; over the
    list the stock bid and buyout frames: a bid field set to the picked
    one's least bid, Bid, the buyout and Buyout, each off with its reason
    (nothing picked, the player's own, the highest bidder, bids or buyout
    only, too low, over the player's money). Both ask in `W.Modal`, as the
    stock `BID_AUCTION`/`BUYOUT_AUCTION`; a bid at the buyout buys out. The
    footer: Back (to the results where they were scrolled; the Buy tab
    too), Refresh, Set/Remove favorite.
  - WoW Token: the market price and Buy (`C_WowTokenPublic.BuyToken`), which
    the game's token dialog confirms; none for sale holds Buy a minute.
    The body says what a token is for (redeemed for game time).
- **Sell:** drop an item on the well, or right-click it in the bags (the
  well's tooltip: the item, or how to put one there). The form is fixed over
  the listings, three columns: the item, quantity (only when more than one
  could go; a commodity starts at its stack) and Buyout only; the price
  (Unit price, or Buyout), an item's starting price while Buyout only is
  off (a buyout at or under it refused); the duration (kept in the stock
  `auctionHouseDurationDropdown` CVar), the deposit, the total.
  The price starts at the stock default, then the best listing (an item's
  cheapest buyout at its level) until the player types one. Post
  (`PostItem`/`PostCommodity`) is disabled with the stock reason under the
  form and in its tooltip (no price, the deposit, the throttle); every
  disabled button says why (`ns.SetEnabled`), the favorite star too; a post the client wants
  confirmed asks (`AUCTION_HOUSE_POST_WARNING`), one it refuses says so
  (`AUCTION_HOUSE_POST_ERROR`). Several items post one by one, their progress
  shown (`AUCTION_MULTISELL_*`), stopped as the window closes (`CancelSell`).
  Under the form, the item's current listings, scrolling under their
  header: a click takes a price, a silver under shows the stock undercut
  tip; they stay after a post.
- **Right-click from the bags:** the game's bag code sells to the stock
  window by name (`AuctionHouseFrame:SetPostItem`), never loaded now. A
  button of ours lies over the hovered bag slot while ours is open
  (`ContainerFrameItemButton.EnterButton`, `ns.Overlay`, out of combat and
  never while a spell waits for an item, whose click is the slot's own), for
  an item the auction house takes or any while selling: its right-click puts
  the item on Sell, its left-click and drag pick it up, a modified click is
  the bag button's own `OnModifiedClick`.
- **Auctions:** the player's auctions (`QueryOwnedAuctions`): bid (green
  once someone bid; Incoming when sold), buyout, time left; a click picks
  one, Cancel auction in the footer cancels it (`CancelAuction`, `W.Modal`
  naming the fee), off with its reason (nothing picked, not the player's,
  sold, refused by the client). The column is the stock summary list: all,
  then each item among them (`GetOwnedAuctionType`); an item picked shows
  all its listings, the player's own to cancel, others to bid on or buy
  from the bid bar. Refresh asks again.
- **Bids:** the auctions the player bid on, asked for by the IDs kept per
  character as the stock `g_activeBidAuctionIDs` (`QueryBids`, also as the
  window opens for the outbid marks); outbid ones in red; a click picks one
  for the bid bar over the list. The column lists
  each item bid on (`GetBidType`). `AUCTION_HOUSE_NEW_BID_RECEIVED` asks again.
- **Left to the game's window:** selling a WoW Token: the stock post calls
  `C_WowTokenUI.StartTokenSell`, whose argument the client accepts only from
  untainted code (`SecretArguments = "AllowedWhenUntainted"`); a token put
  on our well says so. Not carried over, as Forever has no such items: the
  Shadowlands unique-crafted purchase warning (`PURCHASE_AUCTION_UNIQUE`,
  limit category 481) and battle pet links.
- **Taint:** purchases, bids, posts and cancels need a hardware event: only
  from our buttons' clicks, never from a timer or an event.
- **Tests:** `stub_auction.lua` (`C_AuctionHouse` browse, favorites,
  commodity and item listings, a quote with its countdown, owned auctions and
  bids by item, posts and multisells, filters, bag slots, the token; both
  open routes; results held back with `stub.ahDefer`/`stub.ahFlush()`, a
  dropped page request with `stub.dropMore`); scenes `auction` (both
  routes, the search box, sort headers), `auction-loading` ("Searching…"
  until the results come), `auction-pick` (a pick kept through the pooled
  rows' recycling),
  `auction-categories`, `auction-filters`, `auction-favorites`,
  `auction-commodity`, `auction-item`, `auction-sell`, `auction-sell-list`,
  `auction-bags`, `auction-owned`, `auction-owned-item`, `auction-bids`,
  `auction-links`, `auction-scroll` (500 results: the pool, a scroll's
  refill, an item's info repainting only its rows, the next page keeping the
  place, a dropped page asked again, Back to the place), `auction-token`, `auction-game-looks` (Forever's looks:
  the skin's tab row and pad, the tab row's parts, no lockup). They also check the band's counts,
  the one-line row, the filter count and Clear filters, Post's reason in its
  tooltip, the well's hint and no bag button while targeting.

- **Auction house addons:** with Auctionator, AHledger, CraftProfit, TradeSkillMaster, Undying or NaowhForever loaded this module starts off (`Addons/AuctionHouse.lua`; a saved choice wins), as they build on the game's AuctionHouseFrame.
