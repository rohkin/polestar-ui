--@ title: Unit frames: an upgrade keeps where Edit Mode had them
--@ roots: PolestarUIPlayerFrame, PolestarUITargetFrame, PolestarUIFocusFrame, PlayerFrameSelection, TargetFrameSelection, FocusFrameSelection
--@ stubs: stub_movers.lua
--@ saved: PolestarUIDB = { placesVersion = 1, placesLayout = "Modern", places = { Modern = { PolestarUIBags = { "TOPLEFT", "BOTTOMLEFT", 100, 700 } }, Raid = {} } }
-- Upgrading from 0.3 (unit frames followed the stock boxes then): with no place of their own in the layout, ours take where the stock frame's box stands (centred in it, at its Frame Size), and keep it. At login Edit Mode has not placed its frames yet, so that first read is taken again once it says its layout. Another layout with no unit places (seen before, for the bags) reads them as it comes on. Drawn: on Modern, ours on the boxes Edit Mode had (the target at 120%).
local ns = PolestarUI
stub.cvars.statusText = "1"
stub.units.target = { name = "Kurzen", level = 25, health = 12400, max = 20000, power = 900, powerMax = 1200, powerType = 0, reaction = 2 }
stub.units.focus = { name = "Paxton", level = 26, class = "PRIEST", player = true, health = 2000, max = 2000, power = 3000, powerMax = 4000, reaction = 5 }
stub.fire("PLAYER_TARGET_CHANGED")
stub.fire("PLAYER_FOCUS_CHANGED")
stub.unitWatch()
local P, T = PolestarUIPlayerFrame, PolestarUITargetFrame
local function near(a, b) return math.abs(a - b) < 1e-6 end
local function on(f, stock)
	local _, x, y = stub.placeOf(f)
	local s = stock.Selection
	local k = s:GetEffectiveScale() / UIParent:GetEffectiveScale()
	local w, h = PolestarUI.modules.unitframes.Size(f.spec.group) -- centred in the box at its own size
	return near(x, (s:GetLeft() + (s:GetWidth() - w) / 2) * k) and near(y, (s:GetTop() - (s:GetHeight() - h) / 2) * k) and near(f:GetScale(), k) and f:GetWidth() == w and f:GetHeight() == h
end
assert(PolestarUIDB.places.Modern.PolestarUIPlayerFrame.early, "the login read not marked early")
-- Edit Mode applies the player's layout, then says it: read again, for good.
stub.moveSystem(PlayerFrame, 300, 650)
stub.moveSystem(TargetFrame, 620, 650, 1.2)
stub.switchLayout(1)
assert(on(P, PlayerFrame) and on(T, TargetFrame), "not on the boxes Edit Mode had")
assert(not PolestarUIDB.places.Modern.PolestarUIPlayerFrame.early and ns.PlaceScale("PolestarUITargetFrame") == 1.2, "not kept, or the Frame Size lost")
-- Kept: Edit Mode moving the stock frame later moves only the proxy.
stub.applyLayout({ [PlayerFrame] = { 100, 100 } })
stub.advance(0.1)
assert(not on(P, PlayerFrame), "ours followed the stock frame after the first read")
-- Raid (seen before, no unit places): its own Edit Mode places read as it comes on.
stub.moveSystem(TargetFrame, 700, 500)
stub.switchLayout(3)
assert(on(T, TargetFrame) and PolestarUIDB.places.Raid.PolestarUITargetFrame, "Raid's unit places not read")
stub.applyLayout({ [PlayerFrame] = { 300, 650 }, [TargetFrame] = { 620, 650, 1.2 } })
stub.switchLayout(1)
stub.assertNoErrors()
