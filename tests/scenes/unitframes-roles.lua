--@ title: Unit frames: the party's roles, class colours, deficits, aggro edge and power line
--@ roots: PolestarUIPartyFrame1, PolestarUIPartyFrame2, PolestarUIPartyFrame3, PolestarUIPartyFrame4
--@ saved: PolestarUIDB = { hudFade = false }
-- A party of a tank, a healer, a damage dealer and a member with no role: each block wears the game's own role icon top right (where the stock member frame has it; none without a role), the member's class colour on a stripe down its left edge whatever Polestar's "Class colour" says, its deficit ("-500") only while hurt, and a power line 2 units thick under a hairline, in the power's colour. The tank has aggro: its edge in the threat colour.
stub.cvars.statusText = "1"
stub.units.party1 = { name = "Brakk", level = 25, class = "WARRIOR", player = true, health = 2100, max = 2600, power = 40, powerMax = 100, powerType = 1, reaction = 5, role = "TANK", aggro = 3 }
stub.units.party2 = { name = "Paxton", level = 25, class = "PRIEST", player = true, health = 1500, max = 1800, power = 2000, powerMax = 3000, reaction = 5, role = "HEALER" }
stub.units.party3 = { name = "Thorn", level = 26, class = "ROGUE", player = true, health = 1700, max = 1700, power = 80, powerMax = 100, powerType = 3, reaction = 5, role = "DAMAGER" }
stub.units.party4 = { name = "Aria", level = 24, class = "MAGE", player = true, health = 900, max = 1400, power = 1200, powerMax = 2400, reaction = 5 }
stub.updateParty()
stub.fire("GROUP_ROSTER_UPDATE")
stub.unitWatch()
stub.advance(0.1)
local P = { PolestarUIPartyFrame1, PolestarUIPartyFrame2, PolestarUIPartyFrame3, PolestarUIPartyFrame4 }
assert(P[1].role:IsShown() and P[1].role:GetAtlas() == "roleicon-tiny-tank", "the tank's icon")
assert(P[2].role:GetAtlas() == "roleicon-tiny-healer" and P[3].role:GetAtlas() == "roleicon-tiny-dps", "the healer's and the damage dealer's icons")
assert(not P[4].role:IsShown(), "a member with no role shows an icon")
-- Where the game's own is: 12 units, 5 in from the member frame's top right; the name ends before it.
local point, rel, _, x, y = P[1].role:GetPoint(1)
assert(point == "TOPRIGHT" and rel == P[1] and x == -5 and y == -5 and P[1].role:GetWidth() == 12, "the icon is not where the game's is")
local _, _, _, hx = P[1].healthText:GetPoint(1)
assert(select(2, P[1].Name:GetPoint(2)) == P[1].healthText and hx == -5 - 14, "the name or the deficit runs under the icon")
-- The deficit, only while hurt: the client's missing health, its alpha from a step curve on the percent (secrets allowed).
local Theme = Polestar.Theme
local r0, g0, b0 = Theme.Color("danger")
local r1, g1, b1 = Theme.Color("textMuted")
local hex = ("ff%02x%02x%02x"):format((r0 + r1) / 2 * 255 + 0.5, (g0 + g1) / 2 * 255 + 0.5, (b0 + b1) / 2 * 255 + 0.5)
assert(P[1].healthText:GetText() == "|c" .. hex .. "-500|r" and P[1].healthHold:GetAlpha() == 1, "the tank's deficit: " .. tostring(P[1].healthText:GetText()))
assert(P[3].healthHold:GetAlpha() == 0, "a member at full health shows a deficit")
-- Aggro: the tank's edge in the threat colour, 2 px; the others quiet.
local er, eg, eb, ea = P[1].Ground.edges[1]:GetVertexColor()
assert(er == 1 and eg == 0 and eb == 0 and ea == 1 and P[1].Ground.edges[1]:GetHeight() == 2 * Theme.Pixel(P[1]), "the tank's aggro edge")
local dr, dg, db = Theme.Wash("divider")
er, eg, eb = P[2].Ground.edges[1]:GetVertexColor()
assert(er == dr and eg == dg and eb == db, "the healer's edge not quiet")
-- Class colours in the name, with Polestar's "Class colour" off; the fill stays dark, the missing part the shade.
assert(not Polestar.Theme.FollowsClassAccent(), "the scene needs Class colour off")
local sr, sg, sb = Theme.Color("shade")
for i, class in ipairs({ "WARRIOR", "PRIEST", "ROGUE", "MAGE" }) do
	local r, g, b = Polestar.Theme.ClassColor(class)
	r, g, b = Polestar.Theme.Legible(r, g, b)
	local cr, cg, cb = P[i].Name:GetTextColor()
	assert(cr == r and cg == g and cb == b and not P[i].Health.barColor, class .. " is not in its class colour")
	cr, cg, cb = P[i].Health.Track:GetVertexColor()
	assert(cr == sr and cg == sg and cb == sb, class .. "'s missing part is tinted")
end
-- The power line: 2 thick under its hairline, the block's size its own (140 x 34).
assert(P[2].Power:GetHeight() == 2 and P[2].Sep:IsShown() and P[2]:GetHeight() == 34 and P[2]:GetWidth() == 140, "the power line")
-- A role changed (PLAYER_ROLES_ASSIGNED), and one the client keeps secret: no icon, no error.
stub.units.party4.role = "HEALER"
stub.units.party3.role = stub.secret("DAMAGER")
stub.fire("PLAYER_ROLES_ASSIGNED")
assert(P[4].role:IsShown() and P[4].role:GetAtlas() == "roleicon-tiny-healer" and not P[3].role:IsShown(), "roles assigned")
stub.units.party4.role, stub.units.party3.role = nil, "DAMAGER"
stub.fire("PLAYER_ROLES_ASSIGNED")
--@ panel
--@ title: Edit Mode's sample party
--@ roots: PolestarUIPartyFrame1, PolestarUIPartyFrame2, PolestarUIPartyFrame3, PolestarUIPartyFrame4
--@ saved: PolestarUIDB = { hudFade = false }
-- Edit Mode's "Party Frames" with no party: ours stand in with the player, as the game's do, each with the player's class colour and role.
stub.units.player = { name = "Testchar", level = 24, class = "WARRIOR", player = true, health = 1830, max = 2400, power = 45, powerMax = 100, powerType = 1, reaction = 5, role = "TANK" }
stub.showPartyInEditMode = true
stub.enterEditMode()
stub.advance(0.1)
local r, g, b = Polestar.Theme.ClassColor("WARRIOR")
local lr, _, lb = Polestar.Theme.Legible(r, g, b)
for i = 1, 4 do
	local f = _G["PolestarUIPartyFrame" .. i]
	assert(f:IsShown() and f.role:IsShown() and f.role:GetAtlas() == "roleicon-tiny-tank", "the sample party member " .. i .. " has no role icon")
	local cr, _, cb = f.Name:GetTextColor()
	assert(cr == lr and cb == lb, "the sample party is not in the player's class colour")
end
