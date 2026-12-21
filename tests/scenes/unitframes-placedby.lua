--@ title: Unit frames: "Placed by: Edit Mode" for one group
--@ roots: PolestarUIPlayerFrame, PolestarUITargetFrame, TargetFrameSelection
--@ stubs: stub_movers.lua
-- The Unit frames tab's "Placed by" per group: Polestar (the default: Move frames, a place per layout) or Edit Mode, where ours sit centred on the stock frame's box and follow it as before (the escape hatch). Placed by Edit Mode the group has no box in Move frames and its scale slider is greyed (Frame Size is Edit Mode's); back on Polestar it returns to its own place. Changing it in combat waits for the fight's end. Drawn: the target placed by Edit Mode, on its moved box at 1.2.
local ns, mv = PolestarUI, stub.movers
local uf = ns.modules.unitframes
local controls = {}
Polestar.Widgets.OnOptionsRegistered(function(spec)
	if spec.key == "polestarui" and spec.section == "Unit frame places" then
		assert(spec.tab == "Unit frames", "not on the Unit frames tab")
		for _, c in ipairs(spec.controls) do controls[c.label] = c end
	end
end)
stub.cvars.statusText = "1"
stub.units.target = { name = "Kurzen", level = 25, health = 12400, max = 20000, power = 900, powerMax = 1200, powerType = 0, reaction = 2 }
stub.fire("PLAYER_TARGET_CHANGED")
stub.unitWatch()
stub.switchLayout(1)
local T = PolestarUITargetFrame
local function near(a, b) return math.abs(a - b) < 1e-6 end
local by, scale = controls["Target frame: placed by"], controls["Target frame scale"]
assert(by and scale and controls["Party frames: placed by"] and controls["Boss frames scale"] and controls["Move the unit frames"], "the places rows")
assert(by.get() == "polestar" and not scale.disabled(), "Polestar not the default")
stub.dragPlace("PolestarUITargetFrame", 150, 0)
local _, x, y = stub.placeOf(T)
-- Edit Mode: on the stock box, filling it, following it; no box of ours.
by.set("editmode")
assert(PolestarUIDB.unitPlacement.target == "editmode" and uf.Placement("target") == "editmode" and scale.disabled(), "not saved, or the slider not greyed")
assert(not mv.specs.PolestarUITargetFrame.enabled() and mv.specs.PolestarUIPlayerFrame.enabled(), "boxes")
local function onBox()
	local s = TargetFrame.Selection
	return select(4, T:GetPoint(1)) == s:GetLeft() + (s:GetWidth() - 220) / 2 and select(5, T:GetPoint(1)) == s:GetTop() - (s:GetHeight() - 32) / 2 and T:GetWidth() == 220 and T:GetHeight() == 32
		and near(T:GetScale(), s:GetEffectiveScale() / UIParent:GetEffectiveScale())
end
assert(onBox(), "not on the stock box")
stub.applyLayout({ [TargetFrame] = { 650, 700, 1.2 } })
stub.advance(0.1)
assert(onBox() and near(T:GetScale(), 1.2), "not following the stock box")
-- A scale set meanwhile does nothing to it.
ns.SetPlaceScale("PolestarUITargetFrame", 1.5)
assert(near(T:GetScale(), 1.2), "our scale over Edit Mode's")
ns.SetPlaceScale("PolestarUITargetFrame", 1)
-- Back on Polestar: its own place, our size.
by.set("polestar")
local _, x2, y2 = stub.placeOf(T)
assert(near(x2, x) and near(y2, y) and T:GetHeight() == 32 and T:GetScale() == 1 and PolestarUIDB.unitPlacement.target == nil, "not back at its place")
-- In combat: waits for the fight's end.
stub.inCombat = true
stub.fire("PLAYER_REGEN_DISABLED")
by.set("editmode")
assert(near(select(2, stub.placeOf(T)), x), "moved in combat")
stub.inCombat = false
stub.fire("PLAYER_REGEN_ENABLED")
assert(onBox(), "not placed after the fight")
stub.enterEditMode()
stub.assertNoErrors()
