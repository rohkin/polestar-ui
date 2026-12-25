--@ title: Move frames: a box's panel (size, scale and look)
--@ roots: PolestarUIPlayerFrame, PolestarUIMoverPanel
--@ stubs: stub_npc.lua, stub_bags.lua, stub_damagemeter.lua, stub_movers.lua, stub_movers_real.lua
--@ saved: PolestarUIDB = { bagsFree = true }
-- A right-click on one of our boxes in Polestar's Move frames (the real one here, stub_movers_real.lua) opens our panel: a row per thing the piece can set. A size or a scale keeps the box's top left corner, whatever point its place hangs by; the power bar and the look change no box. Reset size leaves the look; Revert puts back size, power share, look, scale and place; Escape and a fight close the panel and an open list with it; Shift-right-click stays Polestar's (hides the box). Drawn: the player frame, set anew.
local ns, Mv, W = PolestarUI, Polestar.Movers, Polestar.Widgets
local uf = ns.modules.unitframes
local PLAYER, METER, BAGS = "PolestarUIPlayerFrame", "PolestarUIDamageMeter1", "PolestarUIBags"
stub.cvars.statusText, stub.cvars.combinedBags = "1", "1"
stub.switchLayout(3) -- Raid
ns.SetPlace(PLAYER, "CENTER", "CENTER", -300, 100)
ns.SetPlace(METER, "TOPLEFT", "BOTTOMLEFT", 100, 700)
uf.SetPower("player", 0.4) -- the player's own before the session
uf.SetLook("player", "healthText", "percent")
ns.Show("bags")
SlashCmdList.POLESTARUI("move")
assert(ns.Moving() and Mv.IsUnlocked() and not PolestarUIMoverPanel, "not moving, or a panel before the first right-click")

local function near(a, b) return math.abs(a - b) < 0.01 end
local function open(key)
	stub.boxClick(key)
	local P = PolestarUIMoverPanel
	assert(P:IsShown() and P.psPiece.key == key and Mv.Selected() == key, key .. ": no panel, or its box not selected")
	return P
end
local function row(id) for _, r in ipairs(PolestarUIMoverPanel.psRows) do if r.psKey == id and r:IsShown() then return r end end end
local function rows()
	local t = {}
	for _, r in ipairs(PolestarUIMoverPanel.psRows) do if r:IsShown() then t[#t + 1] = r.psKey end end
	return table.concat(t, " ")
end
local function box(key) local l, b, w, h = Mv.Rect(key) return { l, b + h, w, h } end -- left, top, w, h
local function same(a, b) for i = 1, 4 do if not near(a[i], b[i]) then return false end end return true end
local function is(key, at, w, h, what)
	local now, b = box(key), Mv.Box(key)
	assert(near(now[1], at[1]) and near(now[2], at[2]), what .. ": the corner moved")
	assert(near(now[3], w) and near(now[4], h), ("%s: the box is %sx%s"):format(what, now[3], now[4]))
	assert(near(b:GetWidth(), w) and near(b.psBottom + b.psH, at[2]), what .. ": the drawn box is behind")
end
local function click(b) stub.RunScript(b, "OnClick") end

-- The player: each row sets its own; the sizes keep the corner (its place hangs by the centre).
local P, F = open(PLAYER), PolestarUIPlayerFrame
assert(P.Title:GetText() == "Player frame" and rows() == "w h power scale portrait healthText powerText", "the player's rows: " .. rows())
local at = box(PLAYER)
row("w").psSet(300)
is(PLAYER, at, 300, 32, "width")
row("h").psSet(80)
is(PLAYER, at, 300, 80, "height")
assert(F:GetWidth() == 300 and F:GetHeight() == 80 and PolestarUIDB.places.Raid[PLAYER][1] == "CENTER", "the frame, or its place's point")
row("power").psSet(25)
is(PLAYER, at, 300, 80, "power bar")
assert(near(uf.Power("player"), 0.25) and near(F.Power:GetHeight(), 20), "the power bar's share")
row("scale").psSet(1.2)
is(PLAYER, at, 360, 96, "scale")
row("portrait").psSet(true)
row("healthText").psSet("both")
row("powerText").psSet("max")
is(PLAYER, at, 360, 96, "look")
assert(uf.Look("player", "portrait") == true and uf.Look("player", "healthText") == "both" and uf.Look("player", "powerText") == "max", "the look")
-- Reset size: the sizes, the power bar and the scale; the look stays.
click(P.Size)
is(PLAYER, at, 220, 32, "Reset size")
assert(PolestarUIDB.unitSizes.Raid.player == nil and ns.PlaceScale(PLAYER) == 1 and row("w").psGet() == 220, "Reset size left a size")
assert(uf.Look("player", "portrait") == true and uf.Look("player", "powerText") == "max", "Reset size took the look")
-- Grown past the screen's edge the box is pushed back; as it shrinks it returns to its corner.
Mv.MoveTo(PLAYER, 1650, 500)
at = box(PLAYER)
row("w").psSet(400)
assert(near(box(PLAYER)[1], 1520), "not held on screen")
row("w").psSet(220)
is(PLAYER, at, 220, 32, "back from the screen's edge")
-- Reset position asks for a second click, which another box's panel forgets.
click(P.Place)
open(METER)
assert(P.Place.Label:GetText() == "Reset position", "still armed for the other box")

-- The meter: its sizes alone; minimized no height.
assert(P.Title:GetText() == "Damage meter" and rows() == "w h", "the meter's rows: " .. rows())
local M = ns.modules.damagemeter
local meter = box(METER)
row("w").psSet(400)
row("h").psSet(260)
is(METER, meter, 400, 260, "the meter")
M.Window(1).data.minimized = true
Mv.Refresh()
assert(rows() == "w", "a height while minimized")
M.Window(1).data.minimized = nil
Mv.Refresh()
assert(rows() == "w h", "no height again")

-- The bags: a scale alone, no size to it.
open(BAGS)
assert(rows() == "scale" and P.Size:IsShown(), "the bags' rows: " .. rows())
local bags = box(BAGS)
row("scale").psSet(0.8)
is(BAGS, bags, bags[3] * 0.8, bags[4] * 0.8, "the bags")
assert(near(ns.PlaceScale(BAGS), 0.8), "the bags' scale")

-- Revert: everything of each as the session began, the panel still up.
assert(Mv.Changed() == 3, "changed: " .. Mv.Changed())
Mv.Revert()
assert(Mv.Changed() == 0 and same(box(BAGS), bags) and same(box(METER), meter) and P:IsShown() and row("scale").psGet() == 1, "Revert: the bags or the meter")
local l, _, w, h = Mv.Rect(PLAYER)
assert(near(l + w / 2, 960 - 300) and w == 220 and h == 32 and F:GetWidth() == 220 and ns.PlaceScale(PLAYER) == 1, "Revert: the player's place or size")
assert(not uf.Look("player", "portrait") and uf.Look("player", "healthText") == "percent" and near(uf.Power("player"), 0.4), "Revert: the player's look or share")

-- Escape: an open list first, then the panel alone; other keys do nothing to it.
open(PLAYER)
click(row("healthText").Button)
assert(W.MenuShown(row("healthText").Button), "the list did not open")
stub.RunScript(P, "OnKeyDown", "ESCAPE")
assert(not W.MenuShown() and P:IsShown(), "Escape did not close the list alone")
stub.RunScript(P, "OnKeyDown", "UP")
assert(P:IsShown(), "an arrow closed the panel")
stub.RunScript(P, "OnKeyDown", "ESCAPE")
assert(not P:IsShown() and Mv.IsUnlocked(), "Escape did not close the panel alone")
-- However it closes, its open list goes too.
open(PLAYER)
click(row("powerText").Button)
click(P.Close)
assert(not P:IsShown() and not W.MenuShown(), "the list outlived the panel")
-- Shift-right-click is Polestar's: the box hidden, no panel; its box gone, an open panel goes.
open(PLAYER)
stub.keys.shift = true
stub.boxClick(PLAYER)
stub.keys.shift = nil
assert(not Mv.Box(PLAYER):IsShown() and Mv.HiddenCount() == 1 and not P:IsShown(), "Shift-right-click")
Mv.ShowHidden()
-- A fight pauses the mode: the panel goes and does not come back with it.
open(PLAYER)
stub.inCombat = true
stub.fire("PLAYER_REGEN_DISABLED")
assert(not P:IsShown() and not ns.Moving(), "the panel in a fight")
stub.inCombat = false
stub.fire("PLAYER_REGEN_ENABLED")
assert(ns.Moving() and not P:IsShown(), "the panel back by itself")

open(PLAYER)
row("w").psSet(280)
row("h").psSet(60)
row("power").psSet(30)
row("portrait").psSet(true)
row("powerText").psSet("both")
click(P.Close)
open(PLAYER) -- beside the box as it is now: it never moves while a slider does
stub.assertNoErrors()
