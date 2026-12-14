--@ title: Unit frames: places survive a reload
--@ roots: PolestarUIPlayerFrame, PolestarUITargetFrame, PolestarUIPartyFrames
--@ stubs: stub_movers.lua
--@ saved: PolestarUIDB = { placesVersion = 1, placesLayout = "Modern", places = { Modern = { PolestarUIPlayerFrame = { "TOPLEFT", "BOTTOMLEFT", 500, 400 }, PolestarUITargetFrame = { "TOPLEFT", "BOTTOMLEFT", 800, 400, scale = 1.25 }, PolestarUIPartyFrames = { "LEFT", "LEFT", 30, 0 } } } }
-- After a /reload ours come back from PolestarUIDB.places alone: at login, before Edit Mode has said its layout, the last one's (Modern), and again once it says it; the stock frames, wherever Edit Mode has them, are not read for a piece that has a place. Drawn: on Modern, the player at 500, 400 and the target at 125%.
stub.cvars.statusText = "1"
stub.units.target = { name = "Kurzen", level = 25, health = 12400, max = 20000, power = 900, powerMax = 1200, powerType = 0, reaction = 2 }
stub.units.party1 = { name = "Paxton", level = 25, class = "PRIEST", player = true, health = 1500, max = 1800, power = 2000, powerMax = 3000, reaction = 5 }
stub.updateParty()
stub.fire("PLAYER_TARGET_CHANGED")
stub.fire("GROUP_ROSTER_UPDATE")
stub.unitWatch()
local P, T = PolestarUIPlayerFrame, PolestarUITargetFrame
local function near(a, b) return math.abs(a - b) < 1e-6 end
local function check(why)
	local p, x, y = stub.placeOf(P)
	assert(p == "TOPLEFT" and near(x, 500) and near(y, 400), why .. ": the player at " .. x .. ", " .. y)
	local _, tx, ty = stub.placeOf(T)
	assert(T:GetScale() == 1.25 and near(tx, 800) and near(ty, 400), why .. ": the target's place or scale")
	local pp, px = stub.placeOf(PolestarUIPartyFrames)
	assert(pp == "LEFT" and near(px, 30), why .. ": the party")
end
check("at login")
-- Edit Mode loads its layouts, the stock frames where it has them.
stub.moveSystem(PlayerFrame, 100, 100)
stub.switchLayout(1)
check("once Edit Mode said its layout")
stub.assertNoErrors()
