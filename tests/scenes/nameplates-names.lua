--@ title: Nameplates: one name when the bar comes back
--@ roots: NamePlate1, NamePlate2
--@ stubs: stub_nameplates.lua
-- The game hides a plate's health bar (widgets-only, a name-only friendly player, a game object) and shows it again, and in some paths it names the plate before the bar shows (UpdateWidgetsOnlyMode: the name and level first, SetWidgetsOnlyMode after; a pooled frame's SetUnit last). Our name is decided again after the bar's shown state changes (a post-hook on NamePlateHealthBarMixin.UpdateShownState), so exactly one name shows at every step: ours over our bar, none on a widgets-only plate.
local NP = PolestarUI.modules.nameplates
stub.cascadeVisibility = true
local p = stub.addPlate("nameplate1", { name = "Crimsonguard Flonion", level = 9, reaction = 2, widgetsOnly = true, health = 500, max = 1000 })
stub.addPlate("nameplate2", { name = "Scarlet Zealot", level = 8, reaction = 2, health = 900, max = 1000 })
stub.advance(0.1)
local uf = p.UnitFrame
local l = NP.look(uf)
local function names()
	local n = {}
	if l.name:IsVisible() then n[#n + 1] = "ours" end
	if uf.name:IsVisible() and uf.name:GetAlpha() > 0 then n[#n + 1] = "the game's" end
	return n
end
local function said(n) return #n == 0 and "no name" or table.concat(n, " and ") end
assert(#names() == 0, "a widgets-only plate shows " .. said(names()))
-- The bar comes back after the game named the plate: ours, the game's faded.
stub.updatePlate("nameplate1", { widgetsOnly = false })
stub.advance(0.1)
local n = names()
assert(#n == 1 and n[1] == "ours", "the plate back from widgets-only shows " .. said(n))
assert(l.name:GetText():find("Crimsonguard Flonion", 1, true), "our name is not the unit's: " .. tostring(l.name:GetText()))
-- Widgets-only again: no name, and once more a plate: one name.
stub.updatePlate("nameplate1", { widgetsOnly = true })
stub.advance(0.1)
assert(#names() == 0, "widgets-only again shows " .. said(names()))
stub.updatePlate("nameplate1", { widgetsOnly = false })
stub.advance(0.1)
n = names()
assert(#n == 1 and n[1] == "ours", "the plate back a second time shows " .. said(n))
-- A pooled frame last on a widgets-only unit, handed to a plate with a bar: one name.
stub.updatePlate("nameplate1", { widgetsOnly = true })
stub.removePlate("nameplate1")
stub.advance(0.1)
local q = stub.addPlate("nameplate3", { name = "Crimsonguard Flonion", level = 9, reaction = 2, health = 700, max = 1000 })
stub.advance(0.1)
assert(q.UnitFrame == uf, "the pool did not hand the same frame on")
n = names()
assert(#n == 1 and n[1] == "ours", "the reused frame shows " .. said(n))
