--@ title: Game menu: the Move frames button
--@ roots: GameMenuFrame
--@ stubs: stub_movers.lua, stub_gamemenu.lua
-- Our one button in the game menu (Escape), right under Polestar's own in its section, in the look of the menu's buttons: it closes the menu and opens Move frames. In a fight the menu closes and the chat says no. PolestarUIDB.menuMoveFrames = false takes it out from the next opening, true puts it back. With Polestar's button off it opens a section of its own after Shop. The menu and its buttons are only read (guarded). Drawn: the menu.
local mv, menu = stub.movers, GameMenuFrame
local function open() menu:Hide() menu:Show() end
local function click() PolestarUIGameMenuButton:Click() end
assert(not PolestarUIGameMenuButton, "built before the menu opened")
open()
local B = PolestarUIGameMenuButton
local ALL = "Options, Shop, | Polestar, Move frames, | AddOns, Edit Mode, Support, Macros, | Log Out, Exit Game, | Return to Game"
assert(stub.menuOrder() == ALL, "its place: " .. stub.menuOrder())
assert(B:GetParent() == menu and B:GetWidth() == PolestarGameMenuButton:GetWidth() and B:GetHeight() == 36 and B.Center:GetAlpha() == 1, "its look")
-- The click: the menu closes, the mode opens; hidden with Polestar, its layer comes back first.
click()
assert(not menu:IsShown() and mv.open and mv.unlocks == 1, "the click")
PolestarUI.LockMoveMode()
Polestar.SetHidden(true)
open()
click()
assert(not Polestar.Hidden() and mv.open, "the boxes under a hidden layer")
PolestarUI.LockMoveMode()
-- In a fight: the menu closes, one chat line, no mode, a hidden Polestar left hidden.
Polestar.SetHidden(true)
open()
stub.inCombat = true
local lines, print0 = {}, print
print = function(m) lines[#lines + 1] = tostring(m) end
click()
print = print0
assert(not menu:IsShown() and not mv.open and Polestar.Hidden(), "the click in a fight")
assert(#lines == 1 and lines[1]:find("Not in combat", 1, true), "its chat line")
stub.inCombat = false
Polestar.SetHidden(false)
-- The setting: from the next opening, gone and back.
PolestarUIDB.menuMoveFrames = false
open()
assert(not B:IsShown() and stub.menuOrder() == ALL:gsub(" Move frames,", ""), "switched off: " .. stub.menuOrder())
PolestarUIDB.menuMoveFrames = true
open()
assert(B:IsShown() and stub.menuOrder() == ALL, "switched on again")
-- Polestar's button off: a section of its own after Shop.
Polestar.Set("ui.gameMenuButton", false)
open()
assert(stub.menuOrder() == ALL:gsub("| Polestar, ", "| "), "without Polestar's: " .. stub.menuOrder())
Polestar.Set("ui.gameMenuButton", true)
-- Beside ElvUI Polestar's is hung by hand, its room kept by a spacer: ours under it, with a spacer of its own.
local elv = CreateFrame("Button", "ElvUI_GameMenuButton", menu)
open()
local _, rel = B:GetPoint(1)
assert(rel == PolestarGameMenuButton and not B.layoutIndex and stub.menuOrder():find("Macros, -, -, | Log Out", 1, true), "beside ElvUI: " .. stub.menuOrder())
elv:Hide()
-- A skin (the buttons' art faded, their size its own, laid out again): ours follows, on a flat ground.
stub.menuSkin = true
open()
assert(stub.menuOrder() == ALL and B:GetWidth() == 180 and B:GetHeight() == 28 and B.Left:GetAlpha() == 0 and B.Center:GetAlpha() == 0, "in a skinned menu")
stub.menuSkin = nil
for b in menu.buttonPool:EnumerateActive() do
	b:SetSize(200, 36)
	for _, k in ipairs({ "Left", "Center", "Right" }) do b[k]:SetAlpha(1) end
end
open()
assert(B:GetHeight() == 36 and B.Center:GetAlpha() == 1, "the game's look again")
stub.assertNoErrors()
