--@ title: Auction House: your auctions
--@ roots: PolestarUIAuction
--@ stubs: stub_npc.lua, stub_auction.lua
-- The Auctions tab asks for the player's auctions (QueryOwnedAuctions) and lists them: count, price, time left, or Sold. A click picks one (highlighted, no dialog); Cancel auction in the footer, as the stock Auctions tab's, asks in our dialog, naming the cancel fee when there is one, and CancelAuction runs from that click. It is off, saying why, with nothing picked or a sold one picked. AUCTION_CANCELED asks for the list again. Shown last: an auction picked.
local T = Enum.PlayerInteractionType
stub.interact(T.Auctioneer)
local f = PolestarUIAuction
f.tabButtons[3]:Click()
assert(tostring(f.Title:GetText()) == "Your auctions" and f.Subtitle:GetText() == "Auctioneer Beardo \194\183 3 auctions \194\183 1 sold", "not on Auctions: " .. tostring(f.Subtitle:GetText()))
local function rows()
	local r = {}
	for _, b in ipairs({ f.Body:GetChildren() }) do if b.psKey and b:IsShown() then r[#r + 1] = b end end
	table.sort(r, function(a, b) return a:GetTop() > b:GetTop() end)
	return r
end
local r = rows()
assert(#r == 3 and tostring(r[1].Name:GetText()) == "Wool Cloth" and tostring(r[1].Line:GetText()) == "\195\15120", "the auctions")
assert(tostring(r[3].Cells[1].Text:GetText()) == "Incoming" and tostring(r[2].Cells[3].Text:GetText()) == "Over 12 h", "time left and sold")
local cancel = f.footerButtons.right[1]
assert(cancel:IsShown() and not cancel:IsEnabled() and tostring(cancel.psReason):find("Pick one", 1, true), "Cancel auction on with nothing picked")

r[2]:Click()
assert(r[2].Sel:IsShown() and not (PolestarModal and PolestarModal:IsShown()) and cancel:IsEnabled(), "a click did not just pick it")
cancel:Click()
assert(PolestarModal:IsShown() and tostring(PolestarModal.Box.Text:GetText()):find("1g 25s 0c", 1, true), "the fee not named")
PolestarModal.Box.Action:Click()
assert(stub.cancelled[1] == 702, "not cancelled")
r[1]:Click()
cancel:Click()
assert(not tostring(PolestarModal.Box.Text:GetText()):find("costs"), "a fee named where there is none")
PolestarModal.Box.Cancel:Click()
assert(#stub.cancelled == 1, "cancel cancelled")
r[3]:Click()
assert(not cancel:IsEnabled() and tostring(cancel.psReason):find("sold", 1, true), "a sold auction could be cancelled")
table.remove(stub.owned, 2)
stub.fire("AUCTION_CANCELED", 702)
-- The client's answers repaint on the next frame.
stub.advance(0)
assert(#rows() == 2, "the list not asked for again")
-- The stock list's refresh button asks again.
table.insert(stub.owned, 1, { 704, 2244, 1, 30000000, 0, 1 })
f.footerButtons.left[1]:Click()
stub.advance(0)
assert(#rows() == 3, "Refresh did not ask again")
rows()[2]:Click()
