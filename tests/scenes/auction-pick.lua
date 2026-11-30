--@ title: Auction House: an auction picked in a long list
--@ roots: PolestarUIAuction
--@ stubs: stub_npc.lua, stub_auction.lua
-- The auction picked is kept by its auctionID, not by the pooled row that showed it: scrolled away, the row refilled with another auction is not highlighted; scrolled back, the picked one is again, and the bid bar still acts on it. A new list (another sort) picks nothing. Shown last: the picked auction highlighted, back in view.
local T = Enum.PlayerInteractionType
stub.money = 50000000
local list = {}
for i = 1, 40 do list[i] = { 1000 + i, 1800000 + i * 100, 1500000, 3 } end
stub.itemList[6975] = list
stub.interact(T.Auctioneer)
local f = PolestarUIAuction
f.Search:SetText("axe")
stub.RunScript(f.Search, "OnTextChanged", true)
stub.RunScript(f.Search, "OnEnterPressed")
local function shown()
	local out = {}
	for _, r in ipairs({ f.Body:GetChildren() }) do if rawget(r, "Cells") and r:IsShown() then out[#out + 1] = r end end
	table.sort(out, function(a, b) return a.psIndex < b.psIndex end)
	return out
end
local function scrollTo(y)
	f.Scroll:SetVerticalScroll(y)
	stub.RunScript(f.Scroll, "OnVerticalScroll", y)
end
local function lit()
	local out = {}
	for _, r in ipairs(shown()) do if r.Sel:IsShown() then out[#out + 1] = r.psIndex end end
	return table.concat(out, ",")
end
shown()[1]:Click()
local r = shown()
local picked = r[2]
picked:Click("LeftButton")
assert(lit() == "2", "the second not picked: " .. lit())
-- Scrolled away: its pooled row now shows another auction, unlit.
scrollTo(20 * 48)
assert(lit() == "" and shown()[1].psIndex == 21, "a recycled row kept the highlight: " .. lit())
-- Scrolled back: lit again; Buyout buys the picked one.
scrollTo(0)
assert(lit() == "2", "the pick lost on scrolling: " .. lit())
f.psBidBar.Buyout:Click()
PolestarModal.Box.Action:Click()
assert(stub.bids[1][1] == 1002, "Buyout not on the picked auction")
-- Another sort: a new list, nothing picked.
for _, h in ipairs({ f.psFixed:GetChildren() }) do
	if rawget(h, "Arrow") and h:IsShown() and tostring(h.Text:GetText()) == "Buyout" then h:Click() end
end
assert(lit() == "" and not f.psBidBar.Buyout:IsEnabled(), "a new list kept the pick")
shown()[2]:Click("LeftButton")
