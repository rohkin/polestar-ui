--@ title: Bags: categories in combat
--@ roots: PolestarUIBags
--@ stubs: stub_bags.lua
--@ saved: PolestarUIDB = { bags = { view = "categories" } }
-- In combat the categories are never worked out again (docs/windows/bags.md): an item that comes in mid-fight, its ID, link and quality secret, is painted where its slot already sits (the free tile, its count hidden; no other empty slot takes the tile's place) with no error, and a right-click still uses it; once the fight ends its bag is grouped again and the item joins its group. A window first opened mid-fight shows the groups worked out before it. Shown last: after the fight.
stub.items = { [100] = { 0 }, [105] = { 2, "INVTYPE_WEAPON", 60 } }
stub.bags = { [0] = { { 134830, 1, 5, false, { id = 100 } } }, [1] = {}, [2] = {}, [3] = {}, [4] = {}, [5] = {}, [-2] = {} }
stub.newItems = {}
local function well(bag, slot)
	for i = 1, 200 do
		local w = _G["PolestarUIBagsItem" .. i]
		if not w then return end
		if w.psBag == bag and w.psSlot == slot then return w end
	end
end
stub.fire("BAG_UPDATE_DELAYED")
stub.inCombat = true
stub.pressKey("B")
local f = PolestarUIBags
assert(f:IsShown() and well(0, 1).psCat == "consumable" and well(0, 2).psCat == "empty", "opened mid-fight without the groups")
local x, y = well(0, 2).points[1].x, well(0, 2).points[1].y
stub.secretItems = true
stub.bags[0][2] = { 135274, 2, 1, false, { id = 105 } }
stub.fire("BAG_UPDATE", 0)
stub.fire("BAG_UPDATE_DELAYED")
assert(well(0, 2).psCat == "empty" and well(0, 2).points[1].x == x and well(0, 2).points[1].y == y, "grouped again in combat")
assert(well(0, 2).Icon:GetTexture() == 135274, "the new item not painted in place")
-- It landed on the free tile: the tile shows the item, no other empty slot takes its place mid-fight.
assert(not well(0, 2).psFreeText:IsShown() and not well(0, 3):IsShown(), "the free tile changed in combat")
stub.mouseClick(well(0, 2), {}, "RightButton")
assert(stub.used[1] and stub.used[1][2] == 2, "no use in combat")
-- The fight ends: its bag grouped again.
stub.inCombat = false
stub.secretItems = false
stub.fire("PLAYER_REGEN_ENABLED")
assert(well(0, 2).psCat == "weapon" and f.psHeads.weapon:IsShown(), "not grouped after the fight")
stub.assertNoErrors()
