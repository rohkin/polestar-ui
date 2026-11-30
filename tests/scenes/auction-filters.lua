--@ title: Auction House: search options
--@ roots: PolestarUIAuction, PolestarMenu
--@ stubs: stub_npc.lua, stub_auction.lua
-- The stock filter dropdown on the sliders button beside the search box: the level range as two boxes in the dropdown itself, and the client's filter groups (C_AuctionHouse.GetFilterGroups) under their headings, every rarity on by default; a toggle keeps the menu open, as the stock dropdown. They go with the next search (SendBrowseQuery's filters and level range), and an item's auctions keep to the level range (SendSearchQuery). The glyph is lit while an option differs from the default, kept per character, and its tooltip counts them; Clear filters puts them back. Another menu on the shared menu frame leaves the level boxes out. Shown last: the menu with Usable only on, Poor off and a level range typed.
local T = Enum.PlayerInteractionType
stub.interact(T.Auctioneer)
local f = PolestarUIAuction
assert(f.psFilter and not f.psFilter.psActive, "the options button, lit with nothing set")
local function row(text)
	for _, r in ipairs(PolestarMenu.rows) do
		if r:IsShown() and tostring(r.Text:GetText()):find(text, 1, true) then return r end
	end
end
local function search(text)
	f.Search:SetText(text)
	stub.RunScript(f.Search, "OnTextChanged", true)
	stub.RunScript(f.Search, "OnEnterPressed")
end
local function levels()
	for _, c in ipairs({ PolestarMenu:GetChildren() }) do if rawget(c, "Min") then return c end end
end
local function typeIn(e, text)
	e:SetText(text)
	stub.RunScript(e, "OnTextChanged", true)
end

-- The defaults go with a search: every rarity, nothing else, any level.
search("axe")
local q = stub.browseQuery
assert(#q.filters == 6 and q.filters[1] == 6 and q.minLevel == 0 and q.maxLevel == 0, "the default filters")

-- The menu: the level range's boxes, the groups under their headings; no search in it (the box is on the tab row).
f.psFilter:Click()
local lv = levels()
assert(PolestarMenu:IsShown() and row("Level range") and lv and lv:IsShown() and row("Equipment") and row("Rarity"), "the menu")
assert(f.Search:GetParent() == f.TabRow and f.Search:IsShown(), "the search box moved into the menu")
assert(row("Usable only") and not row("Usable only").Check:IsShown() and row("Poor").Check:IsShown(), "the defaults ticked")
-- A toggle keeps the menu open.
row("Usable only"):Click()
assert(PolestarMenu:IsShown() and row("Usable only").Check:IsShown() and levels():IsShown(), "Usable only, the menu not open")
row("Poor"):Click()
assert(PolestarMenu:IsShown() and f.psFilter.psActive, "the menu closed, or the glyph not lit")
-- The level range, typed in the dropdown.
lv = levels()
typeIn(lv.Min, "10")
typeIn(lv.Max, "20")
search("axe")
q = stub.browseQuery
assert(q.minLevel == 10 and q.maxLevel == 20 and q.filters[1] == 2 and #q.filters == 6, "the options not searched")
local first
for _, r in ipairs({ f.Body:GetChildren() }) do if r.psKey and r:IsShown() then first = r end end
first:Click()
assert(stub.searchQuery.minLevel == 10 and stub.searchQuery.maxLevel == 20, "the item's auctions not kept to the level range")

-- Kept per character, counted in the tooltip (the level range, Usable only,
-- Poor); Clear filters puts the defaults back.
assert(PolestarUICharDB.auctionFilters.minLevel == 10, "not kept")
assert(f.psFilter.psTip == "Filters (3 on)", "the count: " .. tostring(f.psFilter.psTip))
f.psFilter:Click()
assert(tostring(levels().Min:GetText()) == "10", "the level box not filled from what is kept")
row("Clear filters"):Click()
assert(not f.psFilter.psActive and f.psFilter.psTip == "Filters" and PolestarUICharDB.auctionFilters.minLevel == 0 and not next(PolestarUICharDB.auctionFilters.filters), "not cleared")
-- Another menu on the shared frame: no level boxes on it.
Polestar.Widgets.ShowMenu(f.psFilter, { { text = "Other" } })
assert(not levels():IsShown(), "the level boxes on another menu")
Polestar.Widgets.HideMenu()
f.footerButtons.left[1]:Click()
f.psFilter:Click()
row("Usable only"):Click()
row("Poor"):Click()
typeIn(levels().Min, "10")
typeIn(levels().Max, "20")
