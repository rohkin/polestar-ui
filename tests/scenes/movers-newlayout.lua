--@ title: Move frames: a layout first seen at login
--@ roots: PolestarUIBags
--@ stubs: stub_npc.lua, stub_bags.lua, stub_movers.lua, stub_layoutknown.lua
--@ saved: PolestarUIDB = { placesVersion = 1, placesLayout = "Raid", places = { Raid = { PolestarUIBags = { "TOPLEFT", "BOTTOMLEFT", 400, 500 } } } }
-- Edit Mode says a layout with no places yet (Classic) before our login runs: it starts as a copy of the last one's (Raid), and the login goes on to enable the modules.
assert(PolestarUI.modules.bags.psStarted, "the modules never enabled")
local c = PolestarUIDB.places.Classic
assert(c and c.PolestarUIBags and c.PolestarUIBags[3] == 400 and c.PolestarUIBags[4] == 500, "Classic did not copy Raid's places")
assert(c ~= PolestarUIDB.places.Raid and PolestarUICharDB.placesLayout == "Classic", "the new layout not its own or not kept")
