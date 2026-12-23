--@ title: Damage meter: in combat, every value secret
--@ roots: PolestarUIDamageMeter1, PolestarUIDamageMeter1Breakdown
--@ stubs: stub_damagemeter.lua
-- In combat the game's data is secret (names, amounts, per second, the session's maximum and total, GUIDs): ours hands them on (SetFormattedText, AbbreviateLargeNumbers, a StatusBar's values) and computes nothing, so Numbers: Complete leaves its share out; the timer runs (GetSessionDurationSeconds stays clean, a tick a second); a player's breakdown waits for the fight's end (a secret GUID only the game's code may hand back) and fills once it is over. No error.
local M = PolestarUI.modules.damagemeter
M.SetOption("numbers", Enum.DamageMeterNumbers.Complete)
stub.inCombat = true
stub.fire("PLAYER_REGEN_DISABLED")
stub.dmDuration = 75
stub.damage({
	{ name = "Thrall", class = "SHAMAN", amount = 412000, aps = 6866, spells = { { id = 6603, amount = 300000 }, { id = 2136, amount = 112000 } } },
	{ name = "Jaina", class = "MAGE", amount = 388000, aps = 6466, me = true, spells = { { id = 133, amount = 288000 }, { id = 116, amount = 100000 } } },
})
stub.dmUpdate()
stub.advance(1.2)
local w = M.Window(1)
local r = w.list.rows[1]
assert(r.who:GetText() == "Thrall" and r.amount:GetText() == "412K" and r.aps:GetText() == "6.8K", "the secret values do not show: " .. tostring(r.amount:GetText()))
assert(w.timer:GetText() == "[1:15] ", "the timer: " .. tostring(w.timer:GetText()))
stub.dmDuration = 76
stub.advance(1)
assert(w.timer:GetText() == "[1:16] ", "the timer does not tick: " .. tostring(w.timer:GetText()))
-- A row's click: the breakdown, waiting for the fight's end.
w.list.rows[2]:GetScript("OnClick")(w.list.rows[2], "LeftButton")
local f = w.fly
assert(f and f:IsShown() and f.note:IsShown() and not f.list.rows[1], "the breakdown does not wait for the fight's end")
stub.inCombat = false
stub.fire("PLAYER_REGEN_ENABLED")
stub.dmUpdate()
stub.advance(0.1)
assert(not f.note:IsShown() and f.list.rows[1] and f.list.rows[1].who:GetText() == "Fireball", "the breakdown does not fill after the fight")
assert(w.timer:GetText() == "", "the timer stays after the fight")
-- Pinned out of combat (a clean GUID), a new fight: its data is secret now, so it waits as well, and fills again after.
local list = {
	{ name = "Thrall", class = "SHAMAN", amount = 412000, aps = 6866, spells = { { id = 6603, amount = 300000 }, { id = 2136, amount = 112000 } } },
	{ name = "Jaina", class = "MAGE", amount = 388000, aps = 6466, me = true, spells = { { id = 133, amount = 288000 }, { id = 116, amount = 100000 } } },
}
local function fight(on, order)
	stub.inCombat = on
	stub.damage(order)
	stub.fire(on and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")
	stub.dmUpdate()
	stub.advance(0.1)
end
local function first() local r = f.list.rows[1] return r:IsShown() and r.who:GetText() end
local function click(i) w.list.rows[i]:GetScript("OnClick")(w.list.rows[i], "LeftButton") end
fight(true, list)
assert(f:IsShown() and f.note:IsShown() and not first(), "a breakdown pinned before the fight reads secret data in it")
stub.assertNoErrors()
fight(false, list)
assert(not f.note:IsShown() and first() == "Fireball", "the pinned breakdown does not fill after the fight")
-- Opened in a fight, the order changed after it: yours stays yours; another's row says whose it is now.
fight(true, list)
click(2)
fight(false, { list[2], list[1] })
assert(f.title:GetText() == "Jaina" and first() == "Fireball", "your breakdown shows another's: " .. tostring(f.title:GetText()) .. ", " .. tostring(first()))
fight(true, list)
click(1)
fight(false, { list[2], list[1] })
local cr, cg, cb = Polestar.Theme.ClassColor("MAGE")
local tr, tg, tb = f.title:GetTextColor()
assert(f.title:GetText() == "Jaina" and first() == "Fireball" and tr == cr and tg == cg and tb == cb, "the breakdown's title is not its source's: " .. tostring(f.title:GetText()))
fight(false, list)
click(2)
