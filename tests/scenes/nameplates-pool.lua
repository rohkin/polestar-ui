--@ title: Nameplates: a pooled frame on another unit
--@ roots: NamePlate1, NamePlate2
--@ stubs: stub_nameplates.lua
-- The game hands a plate's UnitFrame back to its pool when the unit goes and to the next unit that comes: it already wears ours (made once per pooled frame, no second set), in the new unit's colour. A plate reused while its unit was casting shows the new unit's cast, under another unit's token or the same one.
local T = Polestar.Theme
stub.cvars.nameplateShowFriendlyNpcs = "1"
stub.addPlate("nameplate1", { name = "Defias Pillager", level = 18, reaction = 2, health = 620, max = 1000 })
stub.addPlate("nameplate2", { name = "Young Wolf", level = 3, reaction = 4, health = 40, max = 80 })
stub.advance(0.1)
local uf = NamePlate1.UnitFrame
local count = select("#", uf.healthBar:GetRegions()) + select("#", uf.healthBar:GetChildren())
stub.removePlate("nameplate1")
stub.advance(0.1)
local p = stub.addPlate("nameplate3", { name = "Stormwind Guard", level = 30, reaction = 5, health = 1000, max = 1000 })
stub.advance(0.1)
assert(p == NamePlate1 and p.UnitFrame == uf, "the pool did not hand the same frame on")
assert(select("#", uf.healthBar:GetRegions()) + select("#", uf.healthBar:GetChildren()) == count, "a second set of ours on a pooled frame")
local l = PolestarUI.modules.nameplates.look(uf)
local sr, sg, sb = PolestarUI.HUD.UnitColor("nameplate3")
local x, y, z = l.bar:GetStatusBarColor()
assert(x == sr and y == sg and z == sb, "the reused frame is not in the new unit's colour")
assert(l.name:GetText():find("30", 1, true) and l.name:GetText():find("Stormwind Guard", 1, true), "the reused frame's level and name are the old unit's: " .. tostring(l.name:GetText()))
assert(issecretvalue(l.bar:GetValue()) and stub.reveal(l.bar:GetValue()) == 1000, "the reused frame's health is the old unit's")
-- The frame handed on mid-cast to a unit that is casting too: the same flags, no cast event, and the same token the second time.
local box = uf.CastBarsContainer.castBar:GetChildren()
local function cast()
	local texts = {}
	for _, r in ipairs({ box:GetRegions() }) do if r.kind == "FontString" then texts[#texts + 1] = r end end
	return tostring(texts[2]:GetText()) .. " " .. tostring(texts[1]:GetText())
end
stub.plateCast("nameplate3", { name = "Heal", time = 3 })
stub.advance(0.1)
assert(cast() == "Heal 3.0", "the reused frame's cast: " .. cast())
for i, unit in ipairs({ "nameplate4", "nameplate4" }) do
	stub.removePlate(i == 1 and "nameplate3" or unit)
	stub.casts[unit] = { name = i == 1 and "Smite" or "Renew", time = 2 + i }
	p = stub.addPlate(unit, { name = "Acolyte", level = 20, reaction = 2, health = 500, max = 500 })
	assert(p.UnitFrame == uf and uf.CastBarsContainer.castBar:IsShown(), "the pool did not hand the casting frame on")
	stub.advance(0.01)
	assert(cast() == (i == 1 and "Smite 3.0" or "Renew 4.0"), "a plate reused mid-cast shows " .. cast())
end
-- Back to the plate this scene draws.
stub.plateCastEnd("nameplate4", "stop")
stub.removePlate("nameplate4")
stub.casts.nameplate3 = nil
stub.addPlate("nameplate3", { name = "Stormwind Guard", level = 30, reaction = 5, health = 1000, max = 1000 })
