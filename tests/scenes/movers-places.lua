--@ title: Move frames: places per Edit Mode layout
--@ roots: PolestarUIBags, PolestarUILootFeed
--@ stubs: stub_npc.lua, stub_bags.lua, stub_lootfeed.lua, stub_movers.lua
--@ saved: PolestarUIDB = { bagsFree = true }
-- Our pieces keep a place per Edit Mode layout (PolestarUIDB.places[layout], ns.Place; Edit Mode is only read). A layout seen for the first time starts as a copy of the one before; from then on each keeps its own, and a switch puts every piece where the new layout has it. A piece's scale (our settings' Layout tab) is per layout too. Drawn: back on Modern, the bags where they were moved there, the feed at 150%.
local ns = PolestarUI
stub.cvars.combinedBags = "1"
stub.switchLayout(1) -- Edit Mode has loaded its layouts: Modern
ns.Show("bags")
local B, F = PolestarUIBags, PolestarUILootFeed
local function rect(f) return select(2, stub.placeOf(f)) end
local function near(a, b) return math.abs(a - b) < 1e-6 end
assert(stub.movers.specs.PolestarUIBags and stub.movers.specs.PolestarUILootFeed, "no boxes")
-- Moved on Modern (from the default corner: the box's top-left).
stub.movers.specs.PolestarUIBags.set("TOPLEFT", "BOTTOMLEFT", 600, 700)
stub.dragPlace("PolestarUILootFeed", -500, 100)
local bl, bt = rect(B)
local fl, ft = rect(F)
assert(PolestarUIDB.places.Modern.PolestarUIBags and PolestarUIDB.places.Modern.PolestarUILootFeed, "not saved on Modern")
-- Raid, seen for the first time: a copy of Modern, nothing jumps.
stub.switchLayout(3)
local l, t = rect(B)
assert(near(l, bl) and near(t, bt), "the bags jumped on a new layout")
assert(PolestarUIDB.places.Raid.PolestarUIBags ~= PolestarUIDB.places.Modern.PolestarUIBags, "a shared table, not a copy")
-- Moved on Raid alone.
stub.dragPlace("PolestarUIBags", 120, -80)
l, t = rect(B)
assert(near(l, bl + 120) and near(t, bt - 80), "the drag on Raid")
ns.SetPlaceScale("PolestarUILootFeed", 0.8)
-- Back on Modern: its own places, its own scale.
stub.switchLayout(1)
l, t = rect(B)
assert(near(l, bl) and near(t, bt), "Modern's place lost after Raid's move")
assert(F:GetScale() == 1 and ns.PlaceScale("PolestarUILootFeed") == 1, "Raid's scale on Modern")
-- The feed's corner holds when it is scaled: its bottom right stays put.
local _, right, bottom = stub.placeOf(F)
ns.SetPlaceScale("PolestarUILootFeed", 1.5)
local _, r2, b2 = stub.placeOf(F)
assert(F:GetScale() == 1.5 and near(r2, right) and near(b2, bottom), "scaling moved the feed's corner")
-- A character layout is kept apart per character.
stub.switchLayout(4)
local keyed
for k in pairs(PolestarUIDB.places) do if k:find("^Mine %(") then keyed = true end end
assert(keyed, "a character layout not keyed by the character")
stub.switchLayout(1)
assert(PolestarUICharDB.placesLayout == "Modern" and PolestarUIDB.placesLayout == "Modern", "the last layout not kept")
stub.lootLine("You receive loot: " .. stub.lootLink(3307) .. ".")
