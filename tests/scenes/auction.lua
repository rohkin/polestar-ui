--@ title: Auction House
--@ roots: PolestarUIAuction
--@ stubs: stub_npc.lua, stub_auction.lua
-- The auctioneer opens ours, never the stock window, and the stock addon is never loaded: Forever's AUCTION_HOUSE_SHOW route is stopped and the interaction taken, and ours opens and closes on either route alone or both at once; the bags open with it; closing ours ends the auction house once, the game ending it closes ours without ending it again. On the compact grid (880x600): Buy, Sell, Auctions and Bids are top tabs, the player's money, the search box (always shown, as the stock search bar), the filters and the Search button on the tab row, the auctioneer leading the subtitle, the categories a column beside the page; Enter in the search browses (by text and category), each result a row with its lowest price and how many are up, under a header row fixed over the scrolling list; a price over the player's money is red.
local T = Enum.PlayerInteractionType
local ns = PolestarUI
assert(ns.modules.auction.reloadOff, "switching off does not wait for /reload")
assert(stub.unrouted.AUCTION_HOUSE_SHOW and stub.unrouted.AUCTION_HOUSE_CLOSED, "the GameEvent routes still open the stock window")
-- Only the event: it opens ours, never the stock window; closing ours ends the auction house, the game's close event closes ours without ending it again.
stub.fire("AUCTION_HOUSE_SHOW")
local f = PolestarUIAuction
assert(f and f:IsShown() and not AuctionHouseFrame:IsShown() and not stub.stockLoaded, "the event did not open ours")
assert(stub.bagsOpen and stub.bagsOpener == "PolestarUIAuction", "the event opened no bags")
f:Hide()
assert(stub.npcClosed.CloseAuctionHouse == 1 and not stub.bagsOpen, "closing ours did not end the auction house")
stub.fire("AUCTION_HOUSE_SHOW")
stub.fire("AUCTION_HOUSE_CLOSED")
assert(not f:IsShown() and stub.npcClosed.CloseAuctionHouse == 1, "the close event did not close ours, or ended it again")
-- Both routes: opened once, closed once.
stub.interact(T.Auctioneer)
stub.fire("AUCTION_HOUSE_SHOW")
assert(f:IsShown() and not stub.stockLoaded, "both routes")
stub.endInteraction(T.Auctioneer)
stub.fire("AUCTION_HOUSE_CLOSED")
assert(not f:IsShown() and stub.npcClosed.CloseAuctionHouse == 1 and not stub.bagsOpen, "both closes ended it again")
stub.npcClosed.CloseAuctionHouse = 0

-- Only the interaction.
stub.interact(T.Auctioneer)
assert(f:IsShown() and not AuctionHouseFrame:IsShown() and not stub.stockLoaded, "the auctioneer did not open ours")
assert(stub.bagsOpen and stub.bagsOpener == "PolestarUIAuction", "bags not opened by ours")
f:Hide()
assert(stub.npcClosed.CloseAuctionHouse == 1 and not stub.bagsOpen, "closing ours did not end the auction house once")
stub.interact(T.Auctioneer)
stub.endInteraction(T.Auctioneer)
assert(not f:IsShown() and stub.npcClosed.CloseAuctionHouse == 1, "the game's end was ended again")

stub.interact(T.Auctioneer)
assert(tostring(f.psMoney.psParts[1].text:GetText()) == "123", "the player's money")
assert(f:GetWidth() == 880 and f:GetHeight() == 600 and f.psCompact and f.Sidebar:IsShown() and f.tabButtons[4]:IsShown() and f.psMoney:GetParent() == f.TabRow, "not the compact grid")
local function rows()
	local out = {}
	for _, r in ipairs({ f.Body:GetChildren() }) do if r.psKey and r:IsShown() then out[#out + 1] = r end end
	table.sort(out, function(a, b) return a:GetTop() > b:GetTop() end)
	return out
end
assert(#rows() == 0, "results before any search")

-- A search by text, typed in the search box always shown on the tab row (the stock search bar): Enter sends it, its results are rows.
assert(f.Search:IsShown() and f.Search:GetParent() == f.TabRow and f.psSearchGo:IsShown(), "the search box not on the tab row")
assert(select(2, f.Search:GetPoint(1)) == f.psFilter and select(2, f.psFilter:GetPoint(1)) == f.psSearchGo and select(2, f.psMoney:GetPoint(1)) == f.Search, "the tab row's order: money, search box, filters, Search")
f.Search:SetText("cloth")
stub.RunScript(f.Search, "OnTextChanged", true)
stub.RunScript(f.Search, "OnEnterPressed")
assert(not f.psFilter.psActive, "the filter glyph lit by a search")
assert(stub.browseQuery.searchString == "cloth" and #stub.browseQuery.itemClassFilters == 0, "the search not sent")
local r = rows()
assert(#r == 2 and tostring(r[1].Name:GetText()) == "Linen Cloth" and tostring(r[1].Cells[1].Text:GetText()) == "350", "the cloth results")
assert(tostring(r[2].Cells[2].Money.psParts[2].text:GetText()) == "4", "the lowest price")
-- The band counts the results; a one-line row has its name in the row's middle.
assert(f.Subtitle:GetText() == "Auctioneer Beardo \194\183 2 results", "subtitle: " .. tostring(f.Subtitle:GetText()))
assert(r[1].Line:GetText() == "" and select(3, r[1].Name:GetPoint(1)) == "RIGHT", "a one-line row not centred")

-- A category click only picks it, as the stock list's (OnFilterClicked): no query until Enter or Search;
-- then it narrows by its item classes; All lifts it.
f.Search:SetText("")
stub.RunScript(f.Search, "OnTextChanged", true)
local weapons
for _, b in ipairs(f.navButtons) do if b:IsShown() and tostring(b.Label:GetText()) == "Weapons" then weapons = b end end
local sent = stub.browseQuery
weapons:Click()
assert(stub.browseQuery == sent and tostring(f.Title:GetText()) == "Weapons" and #rows() == 2, "a category click searched, or not picked")
f.psSearchGo:Click()
assert(stub.browseQuery ~= sent and stub.browseQuery.itemClassFilters[1].classID == 2 and tostring(f.Title:GetText()) == "Weapons", "the category not searched")
r = rows()
assert(#r == 2 and tostring(r[2].Name:GetText()) == "Krol Blade" and tostring(r[2].Cells[1].Text:GetText()) == "40", "the weapons, their required level in the column")
f.navButtons[1]:Click()
-- With no level column, equipment shows its required level after its name.
local axe
for _, x in ipairs(rows()) do if tostring(x.Name:GetText()):find("Whirlwind", 1, true) then axe = x end end
assert(tostring(axe.Name:GetText()) == "Whirlwind Axe (42)", "the level after the name")
stub.money = 100
stub.fire("PLAYER_MONEY")
f.navButtons[1]:Click()
f.psSearchGo:Click()
assert(#stub.browseQuery.itemClassFilters == 0 and #rows() == 4, "All")

-- Sortable headers: a click sorts by that column first and asks again; a second click turns it; kept for the account.
local function header(label)
	for _, h in ipairs({ f.psFixed:GetChildren() }) do
		if h.Arrow and h:IsShown() and tostring(h.Text:GetText()) == label then return h end
	end
end
local S = Enum.AuctionHouseSortOrder
assert(header("Price").Arrow:IsShown() and not header("Available"):IsMouseEnabled(), "the default sort, the unsortable column")
header("Price"):Click()
assert(stub.browseQuery.sorts[1].sortOrder == S.Price and stub.browseQuery.sorts[1].reverseSort, "Price not turned")
header("Name"):Click()
local q = stub.browseQuery.sorts
assert(#q == 2 and q[1].sortOrder == S.Name and not q[1].reverseSort and q[2].sortOrder == S.Price, "Name not first")
assert(PolestarUIDB.auctionSorts.browse[1].sortOrder == S.Name and header("Name").Arrow:IsShown() and not header("Price").Arrow:IsShown(), "not kept")
header("Name"):Click()
header("Name"):Click()

-- The stock Search button: the same as Enter.
f.Search:SetText("wool")
stub.RunScript(f.Search, "OnTextChanged", true)
f.psSearchGo:Click()
assert(stub.browseQuery.searchString == "wool" and #rows() == 1, "the Search button did not search")
f.Search:SetText("")
stub.RunScript(f.Search, "OnTextChanged", true)
f.psSearchGo:Click()
