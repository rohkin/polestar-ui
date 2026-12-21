--@ title: Unit frames, Class colour on: death knight, priest, rogue, pet, paladin, mage, warlock, druid
--@ roots: PolestarUIPlayerFrame, PolestarUITargetFrame, PolestarUITargetToT, PolestarUIFocusFrame, PolestarUIPetFrame, PolestarUIPartyFrame1, PolestarUIPartyFrame2, PolestarUIPartyFrame3, PolestarUIPartyFrame4, PolestarUIBossFrame1
--@ saved: PolestarDB = { schema = 1, settings = { ui = { classAccent = true } } }
stub.cvars.statusText = "1"
stub.units.player = { name = "Arthas", level = 80, class = "DEATHKNIGHT", player = true, health = 1830, max = 2400, absorbs = 300, power = 45, powerMax = 100, powerType = 1, reaction = 5 }
stub.units.target = { name = "Paxton", level = 80, class = "PRIEST", player = true, health = 12400, max = 20000, absorbs = 2000, power = 900, powerMax = 1200, reaction = 5 }
stub.units.targettarget = stub.units.player
stub.units.focus = { name = "Valeera", level = 80, class = "ROGUE", player = true, health = 2000, max = 2000, power = 80, powerMax = 100, powerType = 3, reaction = 5 }
stub.units.pet = { name = "Wolf", level = 79, health = 700, max = 900, power = 60, powerMax = 100, powerType = 3, reaction = 5 }
stub.units.party1 = { name = "Uther", level = 80, class = "PALADIN", player = true, health = 1500, max = 1800, healAbsorbs = 300, power = 2000, powerMax = 3000, reaction = 5 }
stub.units.party2 = { name = "Jaina", level = 80, class = "MAGE", player = true, health = 1100, max = 1400, absorbs = 200, reaction = 5 }
stub.units.party3 = { name = "Gul'dan", level = 80, class = "WARLOCK", player = true, health = 1700, max = 1700, reaction = 5 }
stub.units.party4 = { name = "Malfurion", level = 80, class = "DRUID", player = true, health = 900, max = 1700, reaction = 5 }
stub.units.boss1 = { name = "Edwin VanCleef", level = -1, health = 30000, max = 40000, reaction = 2, classification = "worldboss" }
stub.secure(function() PetFrame:Show() end)
stub.updateParty()
stub.updateBosses()
stub.fire("GROUP_ROSTER_UPDATE")
stub.fire("PLAYER_TARGET_CHANGED")
stub.fire("PLAYER_FOCUS_CHANGED")
stub.unitWatch()
for i = 1, 4 do stub.fire("UNIT_HEALTH", "party" .. i) end
stub.fire("UNIT_PET", "player")
stub.advance(0.3)
-- The class colour is the name's (lifted by Theme.Legible; a pet's: its owner's), never the missing part, which
-- keeps the shade under every class; the fill stays dark. A boss (an NPC) has no class colour, its missing part danger.
local T = Polestar.Theme
local function nameColor(f) local r, g, b = f.Name:GetTextColor() return r, g, b end
local sr, sg, sb = T.Color("shade")
for _, c in ipairs({ { PolestarUITargetFrame, "PRIEST" }, { PolestarUIPartyFrame2, "MAGE" }, { PolestarUIPetFrame, "DEATHKNIGHT" }, { PolestarUIFocusFrame, "ROGUE" } }) do
	local f, r, g, b = c[1], T.ClassColor(c[2])
	r, g, b = T.Legible(r, g, b)
	local x, y, z = nameColor(f)
	assert(x == r and y == g and z == b, f:GetName() .. "'s name is not in the " .. c[2] .. " colour (a pet: its owner's)")
	x, y, z = f.Health.Track:GetVertexColor()
	assert(x == sr and y == sg and z == sb, f:GetName() .. "'s missing part is class tinted")
end
assert(rawget(PolestarUITargetFrame, "ClassStripe") == nil, "a class stripe is back")
local x, y, z = PolestarUIBossFrame1.Health.Track:GetVertexColor()
local r, g, b = T.Color("danger")
assert(x == r and y == g and z == b, "the boss's missing health is not danger")
--@ panel
--@ title: Unit frames, Class colour on: hunter, shaman, paladin
--@ roots: PolestarUIPlayerFrame, PolestarUITargetFrame, PolestarUIFocusFrame
--@ saved: PolestarDB = { schema = 1, settings = { ui = { classAccent = true } } }
stub.units.player = { name = "Rexxar", level = 80, class = "HUNTER", player = true, health = 1830, max = 2400, power = 45, powerMax = 100, powerType = 1, reaction = 5 }
stub.units.target = { name = "Thrall", level = 80, class = "SHAMAN", player = true, health = 12400, max = 20000, power = 900, powerMax = 1200, reaction = 5 }
stub.units.focus = { name = "Tirion", level = 80, class = "PALADIN", player = true, health = 2000, max = 2000, power = 3000, powerMax = 4000, reaction = 5 }
stub.fire("PLAYER_TARGET_CHANGED")
stub.fire("PLAYER_FOCUS_CHANGED")
stub.unitWatch()
stub.advance(0.3)
