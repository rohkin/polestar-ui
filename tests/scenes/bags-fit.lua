--@ title: Bags: fit a small screen
--@ roots: PolestarUIBags
--@ stubs: stub_bags.lua
-- The combined window never scrolls: on a screen too short for its rows at the chosen columns it takes more columns (the screen's width allowing), then smaller wells, and goes back when the room is there again (docs/windows/bags.md).
stub.cvars.combinedBags = "1"
UIParent.height = 500
stub.pressKey("B")
local f = PolestarUIBags
assert(f:IsShown(), "B did not open ours")
local function wide() return f:GetWidth() end
local function chromeOk()
	assert(not f.Scroll.Bar:IsShown(), "a scrollbar shows")
	assert(f.Scroll.psContent <= f.Scroll.psView + 1e-6, "the body scrolls: content " .. tostring(f.Scroll.psContent) .. " over " .. tostring(f.Scroll.psView))
end
chromeOk()
local normal = 11 * 40 - 4 + 2 * 24 + 2
assert(wide() > normal + 1, "no columns added: width " .. wide())
local k = UIParent:GetEffectiveScale() / f:GetEffectiveScale()
assert(f:GetHeight() <= UIParent:GetHeight() * k, "taller than the screen")
-- The room is there again: the chosen columns.
UIParent.height = 1080
PolestarUI.BagsRefresh()
assert(math.abs(wide() - normal) < 1e-6, "columns not back: width " .. wide())
chromeOk()
-- Tiny screen: smaller wells (and the widest window), still no scrollbar.
UIParent.height = 300
PolestarUI.BagsRefresh()
assert(PolestarUIBagsItem1:GetWidth() < 36, "the wells did not shrink")
chromeOk()
UIParent.height = 500
PolestarUI.BagsRefresh()
-- The search keeps a usable width beside the bag slots at every well size.
assert(f.Search:GetWidth() >= 120, "the search is squeezed: " .. f.Search:GetWidth())
