--@ title: Move frames: places survive a reload
--@ roots: PolestarUIBags, PolestarUILootFeed
--@ stubs: stub_npc.lua, stub_bags.lua, stub_lootfeed.lua, stub_movers.lua
--@ saved: PolestarUIDB = { bagsFree = true, placesVersion = 1, placesLayout = "Modern", places = { Modern = { PolestarUIBags = { "TOPLEFT", "BOTTOMLEFT", 100, 700 }, PolestarUILootFeed = { "BOTTOMRIGHT", "BOTTOMRIGHT", -200, 300, scale = 1.25 } }, Raid = { PolestarUIBags = { "TOPLEFT", "BOTTOMLEFT", 400, 500 } } } }; PolestarUICharDB = { placesLayout = "Raid" }
-- After a /reload the pieces come back from PolestarUIDB.places alone (never from a stock frame): at login, before Edit Mode has said which layout is on, the one this character had last (Raid); once it says (Modern), Modern's. Drawn: on Modern, the bags at 100, 700 and the feed at 125%.
local ns = PolestarUI
stub.cvars.combinedBags = "1"
ns.Show("bags")
local B, F = PolestarUIBags, PolestarUILootFeed
local function near(a, b) return math.abs(a - b) < 1e-6 end
local function topLeft(f) return select(2, stub.placeOf(f)) end
local l, t = topLeft(B)
assert(near(l, 400) and near(t, 500), ("not at the character's last layout's place: %s, %s"):format(l, t))
assert(F:GetScale() == 1, "Raid has no feed scale")
stub.switchLayout(1)
l, t = topLeft(B)
assert(near(l, 100) and near(t, 700), ("not at Modern's place: %s, %s"):format(l, t))
local fp, fx, fy = stub.placeOf(F)
assert(F:GetScale() == 1.25 and fp == "BOTTOMRIGHT" and near(fx, -200) and near(fy, 300), "the feed's place or scale")
assert(PolestarUICharDB.placesLayout == "Modern", "the last layout not kept for the next reload")
stub.lootLine("You receive loot: " .. stub.lootLink(3307) .. ".")
