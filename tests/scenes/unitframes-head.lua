--@ title: Unit frames: the player's frame plain (no band, stars or rim), a quiet hairline; the target's gold window border
--@ roots: PolestarUIPlayerFrame, PolestarUITargetFrame
--@ saved: PolestarUIDB = { hudFade = false }
-- The player's frame is no window head any more: a dark fill, no band or stars
-- over its bars, no accent rim, and Polestar's Header band and Rim settings do
-- not reach it. Its edge is a hairline in the divider's tone; the target's is
-- the gold window border.
stub.units.player = { name = "Testchar", level = 24, class = "WARRIOR", player = true, health = 1830, max = 2400, power = 45, powerMax = 100, powerType = 1, reaction = 5 }
stub.units.target = { name = "Kurzen", level = 25, health = 12400, max = 20000, power = 900, powerMax = 1200, powerType = 0, reaction = 2 }
stub.fire("PLAYER_TARGET_CHANGED")
stub.unitWatch()
stub.advance(0.3)
local P, Tg = PolestarUIPlayerFrame, PolestarUITargetFrame
local Theme = Polestar.Theme
local function noArt(f)
	for _, r in ipairs({ f:GetRegions() }) do
		local tex = r.GetTexture and r:GetTexture()
		if type(tex) == "string" and (tex:find("star4", 1, true) or tex:find("band%-stars")) then return false end
	end
	return true
end
assert(rawget(P, "head") == nil and rawget(P.Health, "Sparkle") == nil and noArt(P) and noArt(P.Health), "a head, band or stars on the player's frame")
-- The quiet edge: the divider's wash; the target's the window border.
local function edge(f) local e = f.Ground.edges[1]; return e:IsShown(), e:GetVertexColor() end
local dr, dg, db = Theme.Wash("divider")
local on, r, g, b = edge(P)
assert(on and r == dr and g == dg and b == db, "the player's edge not the divider's tone")
local _, wr, wg, wb = PolestarUI.HUD.Edge()
on, r, g, b = edge(Tg)
assert(on and r == wr and g == wg and b == wb, "the target's edge not the window border")
-- Polestar's Header band and Rim switch nothing on the frame.
Polestar.Set("ui.band", false)
Polestar.Set("ui.rim", false)
stub.advance(0.3)
assert(noArt(P) and edge(P), "the band or rim settings changed the frame")
Polestar.Set("ui.band", nil)
Polestar.Set("ui.rim", nil)
stub.advance(0.3)
-- In combat: painted all the same, nothing protected called.
stub.inCombat = true
stub.fire("PLAYER_REGEN_DISABLED")
stub.fire("UNIT_HEALTH", "player")
stub.inCombat = false
stub.fire("PLAYER_REGEN_ENABLED")
-- Switched off: gone; on again: back.
PolestarUI.Switch("unitframes", false)
assert(not P:IsShown(), "the frame still shows with the unit frames off")
PolestarUI.Switch("unitframes", true)
assert(P:IsShown(), "not back when on again")
stub.assertNoErrors()
