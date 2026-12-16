--@ title: Damage meter: Class colour off, slim bars, Numbers: Complete
--@ roots: PolestarUIDamageMeter1
--@ stubs: stub_damagemeter.lua
-- With Class colour (the damage meter tab) each player's line is in their class colour, from the source's classFilename (never secret), a creature's in the accent; off, every line is the accent and an enemy's the danger colour (sourceDisplayType). Each line a gradient of its colour: 60% at the start, lit 25% of the way to white at its end, as the mock-up's. Shown: Class colour off, Rows: Slim bars (the colour mixed into the ground, 35% to 70%, the texts on the bar) and Numbers: Complete (the share of the session's total).
local T = Polestar.Theme
local M = PolestarUI.modules.damagemeter
stub.damage({
	{ name = "Garrosh", class = "WARRIOR", amount = 412000, aps = 6866 },
	{ name = "Anduin", class = "PRIEST", amount = 318000, aps = 5300 },
	{ name = "Water Elemental", creature = 510, amount = 254000, aps = 4233 },
	{ name = "Sylvanas", class = "HUNTER", amount = 201000, aps = 3350, display = 2 },
	{ name = "Jaina", class = "MAGE", amount = 96000, aps = 1600, me = true },
})
stub.dmUpdate()
stub.advance(0.1)
local w = M.Window(1)
-- Tall enough for all five rows (guide lines are 34 high).
w.data.h = 220
w:SetHeight(220)
M.SetOption("classColor", true)
stub.advance(0.1)
local rows = w.list.rows
local function is(r, cr, cg, cb)
	local gr = r.bar:GetStatusBarTexture().gradient
	local lo, hi = gr and gr.min, gr and gr.max
	local function lit(c) return c + (1 - c) * 0.25 end
	return gr and gr.orientation == "HORIZONTAL" and math.abs(lo[1] - cr * 0.6) < 1e-6 and math.abs(lo[2] - cg * 0.6) < 1e-6 and math.abs(lo[3] - cb * 0.6) < 1e-6
		and math.abs(hi[1] - lit(cr)) < 1e-6 and math.abs(hi[2] - lit(cg)) < 1e-6 and math.abs(hi[3] - lit(cb)) < 1e-6
end
assert(is(rows[1], T.ClassColor("WARRIOR")), "the warrior is not in the warrior's colour")
assert(is(rows[2], T.ClassColor("PRIEST")), "the priest is not in the priest's colour")
assert(is(rows[3], T.Accent()), "a creature is not in the accent")
M.SetOption("classColor", false)
stub.advance(0.1)
assert(is(rows[1], T.Accent()), "Class colour off: not the accent")
assert(is(rows[4], T.Color("danger")), "Class colour off: an enemy is not in the danger colour")
-- Numbers: Complete: the share of the total (1,281,000).
M.SetOption("numbers", Enum.DamageMeterNumbers.Complete)
stub.advance(0.1)
assert(rows[1].amount:GetText() == "412K" and rows[1].aps:GetText() == "6.8K  32%", "Complete: " .. tostring(rows[1].aps:GetText()))
M.SetOption("numbers", Enum.DamageMeterNumbers.Minimal)
stub.advance(0.1)
assert(rows[1].amount:GetText() == "412K" and rows[1].aps:GetText() == "", "Minimal: " .. tostring(rows[1].aps:GetText()))
M.SetOption("numbers", Enum.DamageMeterNumbers.Complete)
-- Slim bars: the bar the row's height less 1 at top and foot, the texts on its middle.
M.SetOption("rows", "bars")
stub.advance(0.1)
local r = rows[1]
local p = r.bar.points
assert(p[1].point == "TOPLEFT" and p[1].y == -1 and p[2].point == "BOTTOMRIGHT" and p[2].y == 1, "slim bars: not the slim bar")
assert(r.who.points[1] and r.rank.points[1].y == 0 and r.aps.points[1].y == 0, "slim bars: the texts are not on the bar's middle")
local br = T.Color("bg")
local ar = T.Accent()
assert(math.abs(r.bar:GetStatusBarTexture().gradient.min[1] - (ar * 0.35 + br * 0.65)) < 1e-6, "slim bars: the colour is not mixed into the ground")
