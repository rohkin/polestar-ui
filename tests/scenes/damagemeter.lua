--@ title: Damage meter: our own, fed by the game's data
--@ roots: PolestarUIDamageMeter1
--@ stubs: stub_damagemeter.lua
-- Our meter (C_DamageMeter's sessions, sorted by the game): the head on the guide window's grid (the type's chevron and title, the session letter, settings and minimize glyphs, gold), its rule; each source a row: the spec icon over its class atlas, the rank muted, the name, the amount and its per second (Numbers: Compact), over the guide window's progress line in the class colour (Class colour); the local player kept in view in the last slot and marked as the guide window marks its step (Mark your row: the selected wash, an accent rule at its left edge). The game's meter is switched off by its own option while ours shows.
local M = PolestarUI.modules.damagemeter
stub.damage({
	{ name = "Thrall", class = "SHAMAN", amount = 412000, aps = 6866 },
	{ name = "Jaina", class = "MAGE", amount = 388000, aps = 6466 },
	{ name = "Water Elemental", creature = 510, amount = 254000, aps = 4233 },
	{ name = "Alleria", class = "HUNTER", amount = 201000, aps = 3350 },
	{ name = "Uther", class = "PALADIN", amount = 150000, aps = 2500 },
	{ name = "Anduin", class = "PRIEST", amount = 120000, aps = 2000 },
	{ name = "Gul'dan", class = "WARLOCK", amount = 99000, aps = 1650 },
	{ name = "Rohk", class = "MAGE", amount = 64000, aps = 1066, me = true },
})
stub.dmUpdate()
stub.advance(0.1)
local w = M.Window(1)
assert(w and w:IsShown(), "our meter does not show")
assert(stub.cvars.damageMeterEnabled == "0", "the game's meter is still on")
local rows = {}
for _, r in ipairs(w.list.rows) do if r:IsShown() then rows[#rows + 1] = r end end
assert(#rows >= 4, "rows: " .. #rows)
assert(rows[1].rank:GetText() == "1" and rows[1].who:GetText() == "Thrall", "the first row: " .. tostring(rows[1].who:GetText()))
assert(rows[1].amount:GetText() == "412K" and rows[1].aps:GetText() == "6.8K", "the amount: " .. tostring(rows[1].amount:GetText()) .. " " .. tostring(rows[1].aps:GetText()))
assert(rows[#rows].who:GetText() == "Rohk" and rows[#rows].rank:GetText() == "8", "the local player is not kept in view")
assert(rows[#rows].youMark:IsShown() and rows[#rows].you:IsShown() and not rows[1].youMark:IsShown(), "your row is not marked")
assert(w.typeBtn.label:GetText() == "Damage Done" and w.session.label:GetText() == "O", "the head: " .. tostring(w.typeBtn.label:GetText()))
