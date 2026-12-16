--@ title: Damage meter: a second window with a sticky breakdown, the first minimized
--@ roots: PolestarUIDamageMeter1, PolestarUIDamageMeter2, PolestarUIDamageMeter2Breakdown
--@ stubs: stub_damagemeter.lua
-- Create New Window opens a second window (Overall, Damage Done), placed off the first; each window keeps its own type, session and state. A row's click opens its breakdown beside the window (each spell: its name, the amount, its per second and its share), on the side away from the screen's edge; a click elsewhere closes it, unless it was opened with shift (sticky: a close glyph). A death opens the game's death recap. The first window minimized: its head alone.
local M = PolestarUI.modules.damagemeter
stub.damage({
	{ name = "Thrall", class = "SHAMAN", amount = 412000, aps = 6866, spells = { { id = 6603, amount = 300000, aps = 5000 }, { id = 2136, amount = 112000, aps = 1866 } } },
	{ name = "Jaina", class = "MAGE", amount = 388000, aps = 6466, me = true, spells = { { id = 133, amount = 288000, aps = 4800 }, { id = 116, amount = 100000, aps = 1666 } } },
	{ name = "Uther", class = "PALADIN", amount = 0, death = 42, deathTime = 202 },
})
stub.dmUpdate()
stub.advance(0.1)
local one = M.Window(1)
local two = M.ShowWindow()
stub.advance(0.1)
assert(two and two:IsShown() and two.index == 2 and two.data.shown, "no second window")
local function click(r, shift)
	stub.keys.shift = shift
	r:GetScript("OnClick")(r, "LeftButton")
	stub.keys.shift = nil
end
-- A death row: the game's recap.
assert(two.list.rows[3].who:GetText() == "Uther" and two.list.rows[3].rank:GetText() == "" and two.list.rows[3].amount:GetText() == "3m 22s", "the death row")
click(two.list.rows[3])
assert(stub.deathRecap == 42, "a death did not open its recap")
-- Not sticky: closed by a click elsewhere.
click(two.list.rows[1])
local f = two.fly
assert(f:IsShown() and not f.close:IsShown(), "the breakdown did not open")
stub.fire("GLOBAL_MOUSE_DOWN", "LeftButton")
assert(not f:IsShown(), "a click elsewhere left it open")
click(two.list.rows[2], true)
assert(f:IsShown() and f.close:IsShown(), "shift: not sticky")
stub.fire("GLOBAL_MOUSE_DOWN", "LeftButton")
assert(f:IsShown(), "sticky: closed by a click elsewhere")
local r = f.list.rows[1]
assert(r.who:GetText() == "Fireball" and r.amount:GetText() == "288K" and r.aps:GetText() == "4.8K  74%", "the spell row: " .. tostring(r.who:GetText()) .. " " .. tostring(r.aps:GetText()))
-- Delete Window: never the first.
M.HideWindow(one)
assert(one:IsShown(), "the first window was deleted")
-- The first minimized: its head alone.
one.minimize:Click()
assert(not one.body:IsShown() and one.data.minimized, "not minimized")
