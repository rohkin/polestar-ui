--@ title: Auction House: buying an item
--@ roots: PolestarUIAuction
--@ stubs: stub_npc.lua, stub_auction.lua
-- An item (not a commodity) opens its auctions: each with its buyout, its next bid and the time left. A click picks one, as the stock list's selection (highlighted, no dialog); over the list the stock bid and buyout frames, fixed as it scrolls: a bid field set to the picked one's least bid, Bid and Buyout, each off with its reason (nothing picked, the player's own, bids only, too low, over the player's money). Buyout and Bid ask in our dialog, as the stock BUYOUT_AUCTION and BID_AUCTION dialogs, and PlaceBid runs from its button's click; a bid at the buyout or over buys out. Back returns to the results where they were scrolled to. Shown last: the first auction picked.
local T = Enum.PlayerInteractionType
stub.money = 50000000
stub.interact(T.Auctioneer)
local f = PolestarUIAuction
f.Search:SetText("axe")
stub.RunScript(f.Search, "OnTextChanged", true)
stub.RunScript(f.Search, "OnEnterPressed")
local function rows()
	local out = {}
	for _, r in ipairs({ f.Body:GetChildren() }) do if r.psKey and r:IsShown() then out[#out + 1] = r end end
	table.sort(out, function(a, b) return a:GetTop() > b:GetTop() end)
	return out
end
rows()[1]:Click()
assert(tostring(f.Title:GetText()) == "Whirlwind Axe" and not f.psBuy:IsShown(), "the item not opened")
local r = rows()
assert(#r == 3, "an auction per row")
local function cell(r, i) return tostring(r.Cells[i].Text:GetText()) end
assert(tostring(r[1].Line:GetText()) == "Seller901" and cell(r[1], 4) == "Over 12 h" and r[1].Cells[2].Money:IsShown(), "buyout, seller and time left")
assert(tostring(r[2].Line:GetText()) == "Seller902, bid only" and tostring(r[3].Line:GetText()) == "You", "bid only, and yours")
local bar = f.psBidBar
assert(bar:IsShown() and bar:GetParent() == f.psFixed, "no bid bar over the list")
local function why(b) return b:IsEnabled() and "on" or tostring(b.psReason) end
assert(why(bar.Bid):find("Pick an auction", 1, true) and why(bar.Buyout):find("Pick an auction", 1, true), "Bid and Buyout on with nothing picked")
local box = function() return PolestarModal.Box end
local gold = ({ bar.Input:GetChildren() })[1]
local function bid(g)
	gold:SetText(g)
	stub.RunScript(gold, "OnTextChanged", true)
end

-- A click picks it: highlighted, no dialog, the bid field at its least bid.
r[1]:Click("LeftButton")
assert(r[1].Sel:IsShown() and not r[2].Sel:IsShown() and not (PolestarModal and PolestarModal:IsShown()), "a click did not just pick it")
assert(tostring(gold:GetText()) == "150" and bar.Bid:IsEnabled() and bar.Buyout:IsEnabled(), "the bid field or the buttons for the picked one")
-- Buyout: asked, then bought from the dialog's click.
bar.Buyout:Click()
assert(#stub.bids == 0 and PolestarModal:IsShown() and tostring(box().Title:GetText()) == "Buy out Whirlwind Axe?", "bought out without asking")
box().Action:Click()
assert(stub.bids[1][1] == 901 and stub.bids[1][2] == 1800000, "not bought out")
-- A bid at the least amount: asked, then placed.
bar.Bid:Click()
assert(tostring(box().Title:GetText()) == "Bid on Whirlwind Axe?", "the bid not asked")
box().Action:Click()
assert(stub.bids[2][1] == 901 and stub.bids[2][2] == 1500000, "the least bid not placed")
-- Under the least: Bid off, saying so; at the buyout or over: it buys out.
bid("100")
assert(why(bar.Bid) == "Your bid is too low.", "a bid under the least allowed: " .. why(bar.Bid))
bid("200")
bar.Bid:Click()
assert(tostring(box().Title:GetText()) == "Buy out Whirlwind Axe?", "a bid over the buyout did not buy out")
box().Cancel:Click()
-- Over the player's money: off.
bid("9000")
assert(why(bar.Bid):find("enough money", 1, true), "a bid over the player's money allowed: " .. why(bar.Bid))

-- No buyout: Buyout off; Bid on.
r[2]:Click("LeftButton")
assert(r[2].Sel:IsShown() and not r[1].Sel:IsShown() and why(bar.Buyout):find("no buyout", 1, true) and bar.Bid:IsEnabled(), "the bid-only auction")
-- The player's own: both off, saying so.
r[3]:Click("LeftButton")
assert(why(bar.Bid):find("yours", 1, true) and why(bar.Buyout):find("yours", 1, true), "the player's own auction could be bought")
-- Back to the results, then the item again for the picture.
f.footerButtons.left[1]:Click()
assert(tostring(f.Title:GetText()) == "Browse" and #rows() == 1 and not bar:IsShown(), "Back")
rows()[1]:Click()
rows()[1]:Click("LeftButton")
