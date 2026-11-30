--@ title: Auction House: results on their way
--@ roots: PolestarUIAuction
--@ stubs: stub_npc.lua, stub_auction.lua
-- While a search's results are on their way (none listed and more to come, the stock list's ResultsPending), the list says "Searching…" in place of stale rows or "Nothing found.", and the band leaves the count out; the results replace it as they come in. An item's listings the same. Shown last: a search on its way.
local T = Enum.PlayerInteractionType
stub.interact(T.Auctioneer)
local f = PolestarUIAuction
local function rows()
	local n = 0
	for _, r in ipairs({ f.Body:GetChildren() }) do if r.psKey and r:IsShown() then n = n + 1 end end
	return n
end
local function search(text)
	f.Search:SetText(text)
	stub.RunScript(f.Search, "OnTextChanged", true)
	stub.RunScript(f.Search, "OnEnterPressed")
end
search("cloth")
assert(rows() == 2, "the first results")

-- The next search: on its way, no stale rows.
stub.ahDefer = true
search("axe")
assert(rows() == 0 and f.psEmpty:IsShown() and tostring(f.psEmpty:GetText()) == "Searching\226\128\166", "not searching: " .. tostring(f.psEmpty:GetText()))
assert(not tostring(f.Subtitle:GetText()):find("result", 1, true), "a count while searching")
stub.ahFlush()
stub.advance(0)
assert(rows() == 1 and not f.psEmpty:IsShown() and tostring(f.Subtitle:GetText()):find("1 result", 1, true), "the results did not replace it")

-- An item's listings: the same.
for _, r in ipairs({ f.Body:GetChildren() }) do if r.psKey and r:IsShown() then r:Click() end end
assert(rows() == 0 and tostring(f.psEmpty:GetText()) == "Searching\226\128\166", "an item's listings not searching")
stub.ahFlush()
stub.advance(0)
assert(rows() == 3 and not f.psEmpty:IsShown(), "the listings did not come in")
f.footerButtons.left[1]:Click()
search("wool")
