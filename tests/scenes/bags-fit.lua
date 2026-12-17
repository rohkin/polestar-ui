--@ title: Bags: fit a small screen
--@ roots: PolestarUIBags
--@ stubs: stub_bags.lua
-- The combined window never scrolls: on a screen too short for its rows at the chosen columns it takes more columns (the screen's width allowing), then smaller wells, and goes back when the room is there again (docs/windows/bags.md).
stub.cvars.combinedBags = "1"
UIParent.height = 400
stub.pressKey("B")
local f = PolestarUIBags
assert(f:IsShown(), "B did not open ours")
local function wide() return f:GetWidth() end
-- No scroll frame at all: the window is the head, the row, the grid and the footer.
local function chromeOk()
	assert(rawget(f, "Scroll") == nil, "a scroll frame")
	assert(math.abs(f:GetHeight() - (32 + 40 + 12 + f.psGrid:GetHeight() + 12 + 32)) < 1e-6, "the window is not its grid's height: " .. f:GetHeight())
end
chromeOk()
local normal = 11 * 40 - 4 + 2 * 12
assert(wide() > normal + 1, "no columns added: width " .. wide())
local k = UIParent:GetEffectiveScale() / f:GetEffectiveScale()
assert(f:GetHeight() <= UIParent:GetHeight() * k, "taller than the screen")
-- The room is there again: the chosen columns.
UIParent.height = 1080
PolestarUI.BagsRefresh()
assert(math.abs(wide() - normal) < 1e-6, "columns not back: width " .. wide())
chromeOk()
-- Tiny screen: smaller wells (and the widest window), still no scrollbar.
UIParent.height = 200
PolestarUI.BagsRefresh()
assert(PolestarUIBagsItem1:GetWidth() < 36, "the wells did not shrink")
chromeOk()
UIParent.height = 400
PolestarUI.BagsRefresh()
-- The search lives in the head, its width whatever the head leaves.
assert(f.Search:GetParent() == f.Header, "the search is not in the head")
