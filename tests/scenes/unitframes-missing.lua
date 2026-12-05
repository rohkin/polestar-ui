--@ title: Unit frames: a missing-health colour of its own (blue on the empty part), then the default look at the same health
--@ roots: PolestarUIPlayerFrame, PolestarUITargetFrame
stub.units.player = { name = "Testchar", level = 24, class = "WARRIOR", player = true, health = 1000, max = 2000, power = 40, powerMax = 100, powerType = 1, reaction = 5 }
stub.units.target = { name = "Kurzen", level = 25, health = 8000, max = 20000, power = 900, powerMax = 1200, powerType = 0, reaction = 2 }
stub.fire("PLAYER_TARGET_CHANGED")
stub.unitWatch()
assert(Polestar.GetDefault("polestarui.missingHealth") ~= nil, "the colour row has a default, or Polestar's page does not build it")
local f, t = PolestarUIPlayerFrame, PolestarUITargetFrame
local function track(fr) return fr.Health.Track:GetVertexColor() end
local r0, g0, b0, a0 = track(f)
Polestar.Set("polestarui.missingHealth", { 0.2, 0.4, 0.8, 0.9 }) -- what the colour picker writes
stub.fire("UNIT_HEALTH", "player"); stub.fire("UNIT_HEALTH", "target")
stub.advance(1)
for _, fr in ipairs({ f, t }) do
	local r, g, b, a = track(fr)
	assert(math.abs(r - 0.2) < 0.001 and math.abs(g - 0.4) < 0.001 and math.abs(b - 0.8) < 0.001 and math.abs(a - 0.9) < 0.001, "track takes the picked colour and opacity")
end
Polestar.Theme.Refresh()
assert(math.abs(select(1, track(f)) - 0.2) < 0.001, "kept over a repaint")
Polestar.Set("polestarui.missingHealth", nil) -- right-click: back to the default
local r2, g2, b2, a2 = track(f)
assert(r2 == r0 and g2 == g0 and b2 == b0 and a2 == a0, "reset: the ground's track again")
Polestar.Set("polestarui.missingHealth", { 0.2, 0.4, 0.8, 0.9 })
stub.fire("UNIT_HEALTH", "player")
--@ panel
--@ roots: PolestarUIPlayerFrame, PolestarUITargetFrame
stub.units.player = { name = "Testchar", level = 24, class = "WARRIOR", player = true, health = 1000, max = 2000, power = 40, powerMax = 100, powerType = 1, reaction = 5 }
stub.units.target = { name = "Kurzen", level = 25, health = 8000, max = 20000, power = 900, powerMax = 1200, powerType = 0, reaction = 2 }
stub.fire("PLAYER_TARGET_CHANGED")
stub.unitWatch()
stub.fire("UNIT_HEALTH", "player"); stub.fire("UNIT_HEALTH", "target")
stub.advance(1)
