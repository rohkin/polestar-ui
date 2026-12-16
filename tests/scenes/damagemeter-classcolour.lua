--@ title: Damage meter: the meter's own Show Class Color on
--@ roots: DamageMeter
--@ stubs: stub_damagemeter.lua
-- With the meter's Show Class Color (Edit Mode) each player's fill is in their class colour, from the row's own classFilename (never secret); a creature (no class) stays in the accent (each the guide line's fill: 80% of the colour lit toward white at its end).
local T = Polestar.Theme
stub.dmSetting("classColor", true)
stub.damage({
	{ name = "Garrosh", class = "WARRIOR", amount = 412000 },
	{ name = "Anduin", class = "PRIEST", amount = 318000 },
	{ name = "Water Elemental", amount = 254000 },
	{ name = "Alleria", class = "HUNTER", amount = 201000 },
	{ name = "Jaina", class = "MAGE", amount = 96000, me = true },
})
stub.advance(0.1)
local function fill(e)
	return (e.StatusBar:GetChildren()):GetStatusBarTexture() -- our guide line's fill
end
-- Every line a gradient of the colour: 80% of it at the start, lit 30% of the way to white at its end (as the experience bar's guide line).
local function is(e, r, g, b)
	local gr = fill(e).gradient
	local lo, hi = gr and gr.min, gr and gr.max
	local function lit(c) return c + (1 - c) * 0.3 end
	return gr and gr.orientation == "HORIZONTAL" and math.abs(lo[1] - r * 0.8) < 1e-6 and math.abs(lo[2] - g * 0.8) < 1e-6 and math.abs(lo[3] - b * 0.8) < 1e-6
		and math.abs(hi[1] - lit(r)) < 1e-6 and math.abs(hi[2] - lit(g)) < 1e-6 and math.abs(hi[3] - lit(b)) < 1e-6
end
local rows = { DamageMeterSessionWindow1.MinimizeContainer.ScrollBox.ScrollTarget:GetChildren() }
assert(is(rows[1], T.ClassColor("WARRIOR")), "the warrior is not in the warrior's colour")
assert(is(rows[2], T.ClassColor("PRIEST")), "the priest is not in the priest's colour")
assert(is(rows[3], T.Accent()), "a creature is not in the accent")
-- Show Class Color off again: the accent.
stub.dmSetting("classColor", false)
stub.advance(0.1)
assert(is(rows[1], T.Accent()), "Show Class Color off: not the accent")
stub.dmSetting("classColor", true)
stub.advance(0.1)
