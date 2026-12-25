--@ title: Unit frames: each group's own portrait, texts and power bar; then an old save's global switches, then 2026-12-25's sizes converted
--@ roots: PolestarUIPlayerFrame, PolestarUITargetFrame, PolestarUIPetFrame, PolestarUIPartyFrame1, PolestarUIBossFrame1
--@ stubs: stub_movers.lua
-- unitLooks[group] = { portrait, healthText, powerText } for every layout; unitSizes[layout][group] = { w, h, share }. Drawn: the player tall with a portrait and a 25% power bar with its number, the target's value and percent, the pet's percent.
local ns = PolestarUI
local uf = ns.modules.unitframes
-- Status Text off: a format of a group's own shows all the same.
stub.cvars.statusText, stub.cvars.statusTextDisplay = "0", "NUMERIC"
stub.fire("CVAR_UPDATE", "statusText")
local U = stub.units
U.player = { name = "Testchar", level = 24, class = "WARRIOR", player = true, health = 1800, max = 2400, power = 45, powerMax = 100, powerType = 1, reaction = 5 }
U.target = { name = "Kurzen", level = 25, health = 12400, max = 20000, power = 900, powerMax = 1200, powerType = 0, reaction = 2 }
U.pet = { name = "Wolf", level = 23, health = 700, max = 900, power = 60, powerMax = 100, powerType = 3, reaction = 5 }
U.party1 = { name = "Paxton", level = 25, class = "PRIEST", player = true, health = 1500, max = 1800, power = 2000, powerMax = 3000, reaction = 5 }
U.boss1 = { name = "Edwin VanCleef", level = -1, health = 30000, max = 40000, power = 50, powerMax = 200, reaction = 2, classification = "worldboss" }
stub.secure(function() PetFrame:Show() end)
stub.updateParty()
stub.updateBosses()
stub.fire("PLAYER_TARGET_CHANGED")
stub.fire("GROUP_ROSTER_UPDATE")
stub.unitWatch()
stub.switchLayout(1)
stub.advance(0.3)
local P, T, Pet, P1, B1 = PolestarUIPlayerFrame, PolestarUITargetFrame, PolestarUIPetFrame, PolestarUIPartyFrame1, PolestarUIBossFrame1

-- What a group can choose.
assert(uf.Look("player", "healthText") == "game" and uf.Look("party", "healthText") == "missing", "the health text defaults")
assert(uf.Look("player", "powerText") == "off" and uf.Look("party", "powerText") == "off" and uf.Look("player", "portrait") == false, "power text or portrait on by default")
assert(uf.Look("party", "portrait") == nil and uf.Look("boss", "portrait") == nil and uf.Look("targettarget", "healthText") == nil and uf.Look("partypet", "powerText") == nil, "a choice for a group that has no such thing")
assert(not uf.SetLook("party", "portrait", true) and not uf.SetLook("player", "healthText", "missing") and not uf.SetLook("party", "healthText", "game")
	and not uf.SetLook("targettarget", "powerText", "value"), "a choice it cannot have was taken")
assert(#uf.Rows("targettarget") == 0 and #uf.Rows("partypet") == 0, "rows on a frame with nothing to choose")

-- Every format on every group with a text.
local muted = "|c" .. Polestar.Theme.Hex("textMuted") .. "\194\183 "
local function formats(now, max, pct)
	return { value = now, max = now .. " / " .. max, percent = pct .. "%", both = now .. " " .. muted .. pct .. "%|r", off = "" }
end
local FRAMES = {
	{ "player", P, formats("1800", "2400", 75), formats("45", "100", 45) },
	{ "target", T, formats("12.4K", "20.0K", 62), formats("900", "1200", 75) },
	{ "pet", Pet, formats("700", "900", 78), formats("60", "100", 60) },
	{ "party", P1, formats("1500", "1800", 83), formats("2000", "3000", 67) },
	{ "boss", B1, formats("30.0K", "40.0K", 75), formats("50", "200", 25) },
}
assert(T.healthText:GetText() == "" and issecretvalue(UnitHealth("target")), "the game's setting not followed, or health not secret")
for _, row in ipairs(FRAMES) do
	local g, f, health, power = unpack(row)
	for _, how in ipairs({ "value", "max", "percent", "both", "off" }) do
		assert(uf.SetLook(g, "healthText", how), g .. " refused " .. how)
		assert(f.healthText:GetText() == health[how], g .. " health " .. how .. ": " .. tostring(f.healthText:GetText()))
		assert(uf.SetLook(g, "powerText", how), g .. " refused power " .. how)
		-- A party member's string is made once asked for.
		local text = f.powerText and f.powerText:GetText() or ""
		assert(text == power[how], g .. " power " .. how .. ": " .. tostring(text))
	end
	uf.SetLook(g, "powerText", "game")
	assert(f.powerText:GetText() == "", g .. " power on game with Status Text off")
	stub.cvars.statusText = "1"
	stub.fire("CVAR_UPDATE", "statusText")
	assert(f.powerText:GetText() == power.value, g .. " power on game: " .. tostring(f.powerText:GetText()))
	stub.cvars.statusText = "0"
	stub.fire("CVAR_UPDATE", "statusText")
end
-- "missing", the party's own: what a hurt member lacks.
uf.SetLook("party", "healthText", "missing")
assert(P1.healthText:GetText():find("-300", 1, true) and PolestarUIDB.unitLooks.party.healthText == nil, "party's missing health: " .. tostring(P1.healthText:GetText()))
-- A unit with no power says nothing.
uf.SetLook("boss", "powerText", "value")
local powerMax = UnitPowerMax
UnitPowerMax = function() return 0 end -- known: no secret
stub.fire("UNIT_MAXPOWER", "boss1")
assert(B1.powerText:GetText() == "", "a number on a unit with no power: " .. tostring(B1.powerText:GetText()))
UnitPowerMax = powerMax
stub.fire("UNIT_MAXPOWER", "boss1")
-- "off" keeps the words.
for _, row in ipairs(FRAMES) do
	local g, f = row[1], row[2]
	local unit = g == "party" and "party1" or g == "boss" and "boss1" or g
	uf.SetLook(g, "healthText", "off")
	for _, s in ipairs({ { "dead", "Dead" }, { "ghost", "Ghost" }, { "offline", "Offline" } }) do
		U[unit][s[1]] = true
		stub.fire("UNIT_HEALTH", unit)
		assert(f.healthText:GetText() == s[2], g .. " off, " .. s[1] .. ": " .. tostring(f.healthText:GetText()))
		U[unit][s[1]] = nil
		stub.fire("UNIT_HEALTH", unit)
	end
	assert(f.healthText:GetText() == "", g .. " text back after " .. tostring(f.healthText:GetText()))
	uf.SetLook(g, "healthText", nil)
	uf.SetLook(g, "powerText", nil)
end
assert(next(PolestarUIDB.unitLooks) == nil, "defaults kept as choices of their own")

-- A portrait is one group's alone.
uf.SetLook("target", "portrait", true)
assert(T.portrait:IsShown() and not P.portrait:IsShown() and not Pet.portrait:IsShown(), "the target's portrait, or another's with it")
uf.SetLook("pet", "portrait", true)
assert(Pet.portrait:IsShown() and not P.portrait:IsShown(), "the pet's portrait")
uf.SetLook("target", "portrait", nil)
uf.SetLook("pet", "portrait", nil)
assert(not T.portrait:IsShown() and not Pet.portrait:IsShown(), "portraits not reset")

-- The power bar: a share of the height, never changing it.
local px = Polestar.Theme.Pixel(P)
local function near(a, b) return math.abs(a - b) < 1e-6 end
local function bar(h, p, why)
	assert(P:GetHeight() == h and P:GetWidth() == 220, why .. ": the frame's size changed, " .. P:GetHeight())
	assert(P.Power:IsShown() == (p > 0) and P.Sep:IsShown() == (p > 0) and (p == 0 or near(P.Power:GetHeight(), p)), why .. ": bar " .. P.Power:GetHeight())
	assert(near(select(5, P.Health:GetPoint(2)), p > 0 and p + px + 1 or px), why .. ": health does not get the rest")
end
uf.SetLook("player", "powerText", "value")
for _, c in ipairs({ { 32, 3, 8, 16 }, { 250, 15, 63, 125 } }) do
	local h, auto, quarter, half = unpack(c)
	uf.SetSize("player", nil, h)
	local share, p, own = uf.Power("player")
	assert(not own and p == auto and near(share, auto / h), "automatic at " .. h .. ": " .. p)
	bar(h, auto, "automatic at " .. h)
	uf.SetPower("player", 0.25)
	bar(h, quarter, "25% at " .. h)
	assert(P.powerText:IsShown() and P.powerText:GetText() == "45", "the power text at " .. h)
	uf.SetPower("player", 0.5)
	bar(h, half, "50% at " .. h)
	uf.SetPower("player", 0.9)
	assert(uf.Power("player") == 0.5, "more than half")
	uf.SetPower("player", 0)
	bar(h, 0, "0% at " .. h)
	assert(not P.powerText:IsShown(), "the power text stays without its bar")
	uf.SetPower("player", nil)
	bar(h, auto, "reset at " .. h)
end
-- The text never sizes anything.
uf.SetSize("player", nil, false)
uf.SetLook("player", "powerText", nil)
local w, h, bh = P:GetWidth(), P:GetHeight(), P.Power:GetHeight()
uf.SetLook("player", "powerText", "both")
assert(P:GetWidth() == w and P:GetHeight() == h and P.Power:GetHeight() == bh, "the power text changed a size")
-- The share stays with a new height.
uf.SetPower("player", 0.25)
uf.SetSize("player", nil, 100)
local share, p, own = uf.Power("player")
assert(own and share == 0.25 and p == 25, "the share after a new height: " .. tostring(share))
bar(100, 25, "25% at 100")
-- Reset: nothing of its own left.
uf.SetPower("player", false)
uf.SetSize("player", false, false)
assert(PolestarUIDB.unitSizes.Modern.player == nil and not select(3, uf.Power("player")), "not reset")
bar(32, 3, "reset")
-- A new layout copies the share; then each has its own.
uf.SetPower("player", 0.25)
stub.switchLayout(4)
assert(uf.Power("player") == 0.25 and PolestarUIDB.unitSizes[PolestarUIDB.placesLayout].player.share == 0.25, "the share not copied to a new layout")
bar(32, 8, "the copy")
uf.SetPower("player", 0.5)
stub.switchLayout(1)
assert(uf.Power("player") == 0.25, "the copy wrote the first layout's share")
bar(32, 8, "back")
uf.SetPower("player", nil)

-- In a fight a size waits for its end (secure frames); a look does not.
stub.inCombat = true
stub.fire("PLAYER_REGEN_DISABLED")
uf.SetSize("player", nil, 80)
uf.SetPower("player", 0.5)
assert(P:GetHeight() == 32 and near(P.Power:GetHeight(), 3), "sized in combat")
uf.SetLook("player", "healthText", "percent")
assert(P.healthText:GetText() == "75%", "a look in combat")
stub.inCombat = false
stub.fire("PLAYER_REGEN_ENABLED")
bar(80, 40, "after the fight")

-- Shown.
uf.SetSize("player", nil, 64)
uf.SetPower("player", 0.25)
uf.SetLook("player", "portrait", true)
uf.SetLook("player", "healthText", nil)
uf.SetLook("player", "powerText", "value")
uf.SetLook("target", "healthText", "both")
uf.SetLook("pet", "healthText", "percent")
stub.cvars.statusText = "1"
stub.fire("CVAR_UPDATE", "statusText")
stub.dragPlace("PolestarUIPetFrame", 0, -20)
stub.advance(0.3)
assert(P.portrait:IsShown() and P.powerText:GetText() == "45" and T.healthText:GetText() == "12.4K " .. muted .. "62%|r" and Pet.healthText:GetText() == "78%", "the final state")
bar(64, 16, "drawn")
stub.assertNoErrors()

--@ panel
--@ roots: PolestarUIPlayerFrame, PolestarUIPartyFrame1
--@ saved: PolestarUIDB = { hudFade = false, unitframes = { portrait = true, powerText = true } }
-- A save from when "3D portraits" and "Power text" were for every frame: each group with no choice of its own reads them.
local uf = PolestarUI.modules.unitframes
stub.cvars.statusText = "1"
stub.units.player = { name = "Testchar", level = 24, class = "WARRIOR", player = true, health = 1800, max = 2400, power = 45, powerMax = 100, powerType = 1, reaction = 5 }
stub.units.party1 = { name = "Paxton", level = 25, class = "PRIEST", player = true, health = 1500, max = 1800, power = 2000, powerMax = 3000, reaction = 5 }
stub.updateParty()
stub.fire("GROUP_ROSTER_UPDATE")
stub.unitWatch()
stub.advance(0.3)
local P, P1 = PolestarUIPlayerFrame, PolestarUIPartyFrame1
for _, g in ipairs({ "player", "target", "focus", "pet" }) do
	assert(uf.Look(g, "portrait") == true and uf.Look(g, "powerText") == "game", g .. ": the old switches not read")
end
assert(uf.Look("party", "powerText") == "off" and uf.Look("boss", "powerText") == "game", "the party had no power text, the bosses had")
assert(P.portrait:IsShown() and P.powerText:GetText() == "45" and (not P1.powerText or P1.powerText:GetText() == ""), "not shown as before")
uf.SetLook("player", "portrait", false)
assert(not P.portrait:IsShown() and PolestarUIDB.unitLooks.player.portrait == false and uf.Look("target", "portrait") == true, "a group's own does not win")
uf.SetLook("player", "portrait", nil)
assert(P.portrait:IsShown() and PolestarUIDB.unitLooks.player == nil, "back to the old switch")
stub.assertNoErrors()

--@ panel
--@ roots: PolestarUIPlayerFrame, PolestarUITargetFrame
--@ saved: PolestarUIDB = { hudFade = false, unitSizes = { Default = { player = { 200, 40, power = 10 }, target = { 220, 45, power = 12, was = 3, auto = true }, focus = { 150, 30, power = 7, auto = true }, pet = { 110, 30, power = 28 }, boss = { 260, 44, power = 12, auto = true } } } }
-- 2026-12-25's saves held the line's own height: one the player set becomes its share (half at most); one grown for its text (auto) gives the height back.
local uf = PolestarUI.modules.unitframes
stub.units.player = { name = "Testchar", level = 24, class = "WARRIOR", player = true, health = 1800, max = 2400, power = 45, powerMax = 100, powerType = 1, reaction = 5 }
stub.units.target = { name = "Kurzen", level = 25, health = 12400, max = 20000, power = 900, powerMax = 1200, powerType = 0, reaction = 2 }
stub.fire("PLAYER_TARGET_CHANGED")
stub.unitWatch()
stub.advance(0.3)
local function is(g, w, h, share)
	local gw, gh = uf.Size(g)
	local s, _, own = uf.Power(g)
	assert(gw == w and gh == h and own == (share ~= nil) and (not share or s == share), g .. ": " .. gw .. " x " .. gh .. ", " .. tostring(own and s))
end
is("player", 200, 40, 0.25)
is("target", 220, 36)
is("focus", 150, 22)
is("pet", 110, 30, 0.5)
is("boss", 260, 31)
local saved = PolestarUIDB.unitSizes[PolestarUIDB.placesLayout or "Default"]
assert(saved.focus == nil, "a default size kept")
for g, v in pairs(saved) do assert(v.power == nil and v.was == nil and v.auto == nil, g .. " still in the old form") end
assert(PolestarUIPlayerFrame:GetHeight() == 40 and PolestarUIPlayerFrame.Power:GetHeight() == 10 and PolestarUITargetFrame:GetHeight() == 36, "not drawn at the converted sizes")
stub.assertNoErrors()
