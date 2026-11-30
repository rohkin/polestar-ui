--@ title: Auction House: buying a commodity
--@ roots: PolestarUIAuction, PolestarModal
--@ stubs: stub_npc.lua, stub_auction.lua
-- A commodity opens its price list (the player's own units counted out), how many are up, and over it the stock buy panel, fixed as the list scrolls: a quantity stepper (eight digits, as the stock box), the unit price, the total and Buy together. The rows the quantity buys from are highlighted; a listing clicked picks every unit up to its price, and Refresh asks for the list again. Buy asks the auction house for a quote (StartCommoditiesPurchase from the click) and shows it in our dialog; its Buy confirms (ConfirmCommoditiesPurchase from that click), Cancel drops the quote. The quote's last ten seconds count down in the dialog's title, and at none left it closes and the quote is dropped, as the stock buy dialog. A quote too far over the listed price, or none to be had, is dropped and said; a smaller rise is named in the dialog (shown last). Buy is off, saying why, over the player's money. The restricted calls error outside a click.
local T = Enum.PlayerInteractionType
assert(not pcall(C_AuctionHouse.StartCommoditiesPurchase, 2589, 1, 1), "the stub's hardware check let a call through")
stub.interact(T.Auctioneer)
local f = PolestarUIAuction
f.Search:SetText("linen")
stub.RunScript(f.Search, "OnTextChanged", true)
stub.RunScript(f.Search, "OnEnterPressed")
local first
for _, r in ipairs({ f.Body:GetChildren() }) do if r.psKey and r:IsShown() then first = r end end
first:Click()
assert(tostring(f.Title:GetText()) == "Linen Cloth" and f.psBuy:IsShown() and f.psBuy:GetParent() == f.psFixed, "the commodity not opened, or its panel not over the list")
local rows = {}
for _, r in ipairs({ f.Body:GetChildren() }) do if r.psKey and r:IsShown() then rows[#rows + 1] = r end end
table.sort(rows, function(a, b) return a:GetTop() > b:GetTop() end)
assert(#rows == 3 and tostring(rows[3].Cells[2].Text:GetText()) == "50" and tostring(rows[3].Line:GetText()) == "2 sellers (20 yours)", "the price list")
local function lit()
	local out = {}
	for i, r in ipairs(rows) do out[i] = r.Sel:IsShown() and "x" or "." end
	return table.concat(out)
end
local function coins(m)
	local out = {}
	for _, p in ipairs(m.psParts) do if p.text:IsShown() then out[#out + 1] = tostring(p.text:GetText()) end end
	return table.concat(out, " ")
end
local box = f.psBuy.Stepper.Box
assert(tostring(f.Subtitle:GetText()) == "Auctioneer Beardo \194\183 350 available", "how many are up")
assert(lit() == "x..", "one buys from the first row only: " .. lit())
-- A listing clicked: every unit up to its price, the rows it reaches lit.
rows[2]:Click()
assert(tostring(box:GetText()) == "300" and lit() == "xx.", "the listing's price not picked: " .. tostring(box:GetText()) .. " " .. lit())
-- Refresh.
f.footerButtons.left[2]:Click()
assert(stub.refreshed == 2589, "not refreshed")
-- How many: Max is every unit not the player's own; the total adds the tiers up; more than 999 typed.
assert(box:GetMaxLetters() == 8, "the quantity box takes fewer than eight digits")
f.psBuy.Stepper.Max:Click()
local buy = f.psBuy.Buy
assert(tostring(box:GetText()) == "330" and coins(f.psBuy.Total) == "4 7" and lit() == "xxx", "the total: " .. coins(f.psBuy.Total))
-- Over 999 typed: the stock box takes eight digits.
local list = stub.commodity[2589]
stub.commodity[2589] = { { 120, 5000, 0 } }
f.footerButtons.left[2]:Click()
stub.advance(0)
box:SetText("1500")
stub.RunScript(box, "OnEditFocusLost")
assert(tostring(box:GetText()) == "1500" and coins(f.psBuy.Total) == "18", "1500 not taken: " .. tostring(box:GetText()))
stub.commodity[2589] = list
f.footerButtons.left[2]:Click()
stub.advance(0)
f.psBuy.Stepper.Max:Click()
local pb

-- The quote at the listed price: asked, then bought from the dialog's click.
buy:Click()
assert(stub.started[1] == 2589 and stub.started[2] == 330 and stub.started[3] == 124, "the quote not asked")
pb = PolestarModal.Box
assert(PolestarModal:IsShown() and tostring(pb.Title:GetText()) == "Buy 330 Linen Cloth?", "the quote not shown")
assert(not tostring(pb.Text:GetText()):find("went up"), "a rise named at the listed price")
pb.Action:Click()
assert(stub.bought[1] == 2589 and stub.bought[2] == 330, "not bought")
-- Back to one after a purchase, as the stock buy display.
assert(tostring(box:GetText()) == "1", "not back to one")
f.psBuy.Stepper.Max:Click()

-- The countdown: its last ten seconds in the title; at none left, closed and dropped.
buy:Click()
stub.quoteLeft = 8
stub.advance(0.1)
assert(tostring(pb.Title:GetText()) == "Buy 330 Linen Cloth?  8", "the countdown: " .. tostring(pb.Title:GetText()))
stub.quoteLeft = 0
stub.advance(0.1)
assert(not PolestarModal:IsShown() and stub.quoteCancelled == 1 and stub.bought[2] == 330, "the quote not dropped at none left")
stub.quoteLeft = 60
stub.quoteCancelled = 0
-- Too far over: dropped and said.
stub.bought = nil
stub.quoteUnit = 200
buy:Click()
assert(tostring(pb.Title:GetText()) == "Not bought" and stub.quoteCancelled == 1, "a dear quote not dropped")
pb.Action:Click()
-- None to be had.
stub.quoteUnit = false
buy:Click()
assert(tostring(pb.Title:GetText()) == "Not bought" and stub.quoteCancelled == 2, "no quote not dropped")
pb.Action:Click()
-- The player cancels.
stub.quoteUnit = nil
buy:Click()
pb.Cancel:Click()
assert(stub.quoteCancelled == 3 and stub.bought == nil, "cancel bought")
-- Over the player's money: Buy off, saying why.
local money = stub.money
stub.money = 100
stub.fire("PLAYER_MONEY")
stub.advance(0)
assert(not buy:IsEnabled() and buy.psReason, "Buy on over the player's money")
stub.money = money
stub.fire("PLAYER_MONEY")
stub.advance(0)
assert(buy:IsEnabled(), "Buy still off")
-- A small rise: named, left open.
stub.quoteUnit = 128
buy:Click()
assert(PolestarModal:IsShown() and tostring(pb.Text:GetText()):find("went up by 15s 40c", 1, true), "the rise not named")
