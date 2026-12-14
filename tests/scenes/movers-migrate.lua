--@ title: Move frames: 0.3's places carried over
--@ roots: PolestarUIBagsBackpack, PolestarUILootFeed
--@ stubs: stub_npc.lua, stub_bags.lua, stub_lootfeed.lua, stub_movers.lua
--@ saved: PolestarUIDB = { bagsFree = true, pos = { PolestarUIBagsBackpack = { 300, 600 }, PolestarUILootFeed = { -150, 250 }, professions = { 10, 20 } } }
-- Upgrading: the places 0.3 kept in PolestarUIDB.pos (the bag windows' in their own units, the Menu scale; the feed's off the screen's bottom right) move once into the active layout's places, in UIParent's units, so nothing jumps; pos itself stays one more release. The first Edit Mode layout seen copies them.
local ns = PolestarUI
stub.cvars.combinedBags = "0"
assert(PolestarUIDB.placesVersion == 1 and PolestarUIDB.pos.professions, "not migrated, or another window's place touched")
stub.switchLayout(1)
local m = PolestarUIDB.places.Modern
assert(m and m.PolestarUIBagsBackpack and m.PolestarUILootFeed and not m.professions, "Modern not copied from the carried places")
stub.pressKey("B")
local f = PolestarUIBagsBackpack
local p = f.points[1]
assert(p.point == "TOPLEFT" and math.abs(p.x - 300) < 1e-6 and math.abs(p.y - 600) < 1e-6, ("the backpack moved: %s %s, %s"):format(p.point, p.x, p.y))
local _, _, _, x, y = PolestarUILootFeed:GetPoint(1)
assert(x == -150 and y == 250, "the feed moved")
stub.lootLine("You receive loot: " .. stub.lootLink(3307) .. ".")
