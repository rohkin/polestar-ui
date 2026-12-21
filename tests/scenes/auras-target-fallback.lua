--@ title: Target and focus auras without the client's container: rows of ours, the game's in combat
--@ roots: PolestarUITargetFrame, PolestarUIFocusFrame
--@ stubs: stub_auras.lua
--@ saved: stub.noAuraContainer = true
-- Should the client's CustomAuraContainerTemplate be missing or refuse us, a row of our own reads C_UnitAuras instead: the same order, sizes and hairlines. While auras are secret the client refuses every aura call of ours: the row hides and the game's container shows (the veil lifts as combat starts).
local T, F = PolestarUITargetFrame, PolestarUIFocusFrame
local function row(f)
	local out = {}
	for _, c in ipairs({ f:GetChildren() }) do
		for _, b in ipairs({ c:GetChildren() }) do
			if b.id and b:IsShown() and c:IsShown() then out[#out + 1] = b end
		end
	end
	table.sort(out, function(a, b) return a.points[1].x < b.points[1].x end)
	return out
end
local function order(f)
	local s = {}
	for i, b in ipairs(row(f)) do s[i] = b.id end
	return table.concat(s, ",")
end
local function stockAuras(f) return f.TargetFrameContent.TargetFrameContentContextual.Auras end
stub.units.target = { name = "Kurzen", level = 25, health = 12400, max = 20000, power = 900, powerMax = 1200, reaction = 2, auras = {
	{ id = 2, harmful = true, fromPlayer = true, time = 30 }, { id = 3, harmful = true, dispel = "Poison", time = 90 },
	{ id = 1, harmful = true, mine = true, dispel = "Magic", time = 12, count = 3 }, { id = 4 }, { id = 5, harmful = true, mine = true, time = 5 },
} }
stub.units.focus = { name = "Paxton", level = 26, class = "PRIEST", player = true, health = 2000, max = 2000, power = 3000, powerMax = 4000, reaction = 5, auras = {
	{ id = 13, harmful = true, dispel = "Curse", time = 20 }, { id = 12 }, { id = 11, mine = true, time = 1800 },
} }
stub.fire("PLAYER_TARGET_CHANGED")
stub.fire("PLAYER_FOCUS_CHANGED")
stub.unitWatch()
stub.advance(0.2)
assert(PolestarUITargetFrameAuras == nil, "a container without the template")
assert(stockAuras(TargetFrame):GetAlpha() == 0 and not stockAuras(TargetFrame):IsEnabled(), "the game's auras are not veiled")
assert(order(T) == "1,5,3,4" and order(F) == "11,12,13", "the rows: " .. order(T) .. " / " .. order(F))
local t = row(T)
assert(t[1]:GetWidth() == 26 and t[3]:GetWidth() == 22 and t[1].count:GetText() == "3", "sizes and stacks")
local info = AuraUtil.GetDebuffDisplayInfoTable()
assert(t[1].edges[1]:GetVertexColor() == info.Magic.color.r, "a magic debuff's hairline")
stub.RunScript(t[3], "OnEnter")
assert(stub.auraTip == "target:3", "the tooltip: " .. tostring(stub.auraTip))
-- Combat: ours read nothing and hide, the game's container is given back as combat starts.
stub.fire("PLAYER_REGEN_DISABLED")
stub.inCombat = true
stub.fire("UNIT_AURA", "target")
stub.fire("PLAYER_TARGET_CHANGED")
stub.advance(0.2)
assert(order(T) == "" and stockAuras(TargetFrame):GetAlpha() == 1 and stockAuras(TargetFrame):IsEnabled(), "the game's auras are not back in combat")
stub.inCombat = false
stub.fire("PLAYER_REGEN_ENABLED")
stub.advance(0.2)
assert(stockAuras(TargetFrame):GetAlpha() == 0 and order(T) == "1,5,3,4", "not veiled again after combat: " .. order(T))
-- Out of combat but secret: the game's; no longer secret (the client's event): ours.
stub.aurasSecret = true
stub.fire("UNIT_AURA", "target")
stub.advance(0.2)
assert(stockAuras(TargetFrame):GetAlpha() == 1 and order(T) == "", "secret out of combat: " .. order(T))
stub.aurasSecret = false
stub.fire("ADDON_RESTRICTION_STATE_CHANGED")
stub.advance(0.05)
assert(stockAuras(TargetFrame):GetAlpha() == 0 and order(T) == "1,5,3,4", "not veiled again once no longer secret: " .. order(T))
