--@ title: Bags: separate
--@ roots: PolestarUIBagsBackpack, PolestarUIBagsBag1, PolestarUIBagsBag2, PolestarUIBagsBag3, PolestarUIBagsBag4, PolestarUIBagsBag5, PolestarUIBagsKeyring
--@ stubs: stub_bags.lua
-- combinedBags 0: a window per bag, as small as the stock ContainerFrames (4 columns, a slim plain head with the bag's name over the guide's divider, its glyphs gold; docs/windows/bags.md). A bag key (TOGGLEBAG2 is bag 3, as the game's binding) opens only its bag and a second press closes it; B opens every bag (backpack, bags 1-4, reagent bag; not the keyring) and closes them all; the backpack's key closes every bag. The bag bar runs the stock toggles on the parked frames: a bag slot's click opens its window only, none shown. The windows stack up from the bottom right, in the order they opened (docking: bags-docked). Each window's bag icon opens the stock bag settings (assign to a filter, ignore for Clean up and junk selling), written to the client. The backpack's window holds the search, Clean up and the money, and its "..." menu's "Combine bags" swaps to the one window live, and back. Shown last: every bag and the keyring open, separate.
stub.cvars.combinedBags = "0"
local function f(bag) return _G[bag == 0 and "PolestarUIBagsBackpack" or bag == -2 and "PolestarUIBagsKeyring" or "PolestarUIBagsBag" .. bag] end
local function open(bag) return f(bag) and f(bag):IsShown() or false end
local function only(list, why)
	local want = {}
	for _, b in ipairs(list) do want[b] = true end
	for _, b in ipairs({ 0, 1, 2, 3, 4, 5, -2 }) do assert(open(b) == (want[b] or false), why .. ": bag " .. b .. (open(b) and " open" or " closed")) end
end
local function point(bag) local p = f(bag).points[1]; return p.point, p.rel, p.x, p.y end
-- A bag key: only its bag, then closed.
stub.pressKey("F10")
only({ 3 }, "TOGGLEBAG2")
assert(f(3).Title:GetText() == "Traveler's Backpack", "bag 3's title: " .. tostring(f(3).Title:GetText()))
assert(f(3):GetWidth() == 4 * 40 - 4 + 24 and f(3):GetHeight() == 24 + 10 + 4 * 40 - 4 + 12, "bag 3 not compact: " .. f(3):GetWidth() .. " x " .. f(3):GetHeight())
assert(not stub.stockShown.ContainerFrame4, "the stock frame showed")
stub.pressKey("F10")
only({}, "TOGGLEBAG2 again")
-- B: every bag, stacked in the order opened; again, all closed.
stub.pressKey("B")
only({ 0, 1, 2, 3, 4, 5 }, "B")
assert(not PolestarUIBags, "the combined window made")
local p, rel, x, y = point(0)
assert(p == "BOTTOMRIGHT" and rel == UIParent and x == -10 and y == 85, "the backpack not first in the stack")
p, rel, x, y = point(1)
assert(f(0).psGap >= 14 and p == "BOTTOMRIGHT" and x == -10 and math.abs(y - (85 + f(0):GetHeight() + f(0).psGap)) < 1e-6, "bag 1 not over the backpack: " .. x .. ", " .. y)
local bp = f(0)
assert(bp.Title:GetText() == "Backpack" and bp.Search and bp.psSort and bp.psMenu, "the backpack window lost the search, Clean up or its menu")
bp.psSort:Click()
assert(stub.sortedBags == 1, "Clean up did not sort")
bp.Search:SetText("x")
stub.RunScript(bp.Search, "OnTextChanged", true)
assert(stub.search == "x", "search not the client's")
stub.pressKey("B")
only({}, "B again")
assert(stub.search == "", "closing the backpack left the search on")
-- The backpack's key opens it alone; a bag then; the backpack's key closes all.
stub.pressKey("F12")
stub.pressKey("F10")
only({ 0, 3 }, "backpack, then bag 3")
stub.pressKey("F12")
only({}, "the backpack's key")
-- The bag bar: the stock toggles, parked frames, ours by the bag's id.
stub.clickBagSlot(2)
stub.advance(0.05)
only({ 2 }, "the bag bar's bag 2")
for i = 1, 7 do assert(not _G["ContainerFrame" .. i]:IsVisible(), "ContainerFrame" .. i .. " showed") end
stub.clickBagSlot(2)
stub.advance(0.05)
only({}, "the bag bar's bag 2 again")
stub.keys.shift = true
stub.clickBackpack()
stub.keys.shift = false
stub.advance(0.05)
only({ 0, 1, 2, 3, 4, 5 }, "shift-click on the backpack")
-- Bag settings, as the stock portrait's menu: assign to a filter, ignore for Clean up and selling junk, written to the client.
local function row(text)
	for _, r in ipairs(PolestarMenu.rows) do if r:IsShown() and r.psItem and r.psItem.text == text then return r end end
end
stub.RunScript(f(1).psPortrait, "OnEnter")
assert(GameTooltip:IsShown(), "no portrait tooltip")
f(1).psPortrait:Click()
assert(row("Assign to Bag:") and row("Equipment") and row("Reagents") and row("Ignore this bag") and row("Cleanup") and row("Sell Junk") and row("Convert to combined bag"), "bag 1's settings incomplete")
row("Junk"):Click()
assert(stub.bagFlags["1:" .. Enum.BagSlotFlags.ClassJunk], "Junk not assigned")
f(1).psPortrait:Click()
assert(row("Junk").psItem.checked, "Junk not checked")
row("Cleanup"):Click()
assert(stub.bagFlags["1:" .. Enum.BagSlotFlags.DisableAutoSort], "Cleanup not ignored")
f(0).psPortrait:Click()
assert(not row("Assign to Bag:") and row("Cleanup") and row("Convert to combined bag"), "the backpack's settings: no assign rows, as stock")
row("Sell Junk"):Click()
assert(stub.backpackFlags.junk, "the backpack's Sell Junk not ignored")
f(5).psPortrait:Click()
assert(not row("Assign to Bag:") and row("Cleanup") and not row("Convert to combined bag"), "the reagent bag's settings")
Polestar.Widgets.HideMenu()
-- The menu: combined, live, the open bags in the one window; and back.
bp.psMenu:Click()
assert(PolestarMenu.rows[1].psItem.text == "Combine bags", "menu: " .. tostring(PolestarMenu.rows[1].psItem.text))
PolestarMenu.rows[1]:Click()
assert(stub.cvars.combinedBags == "1", "the CVar not set")
only({}, "combined: a bag's window still shows")
assert(PolestarUIBags:IsShown() and PolestarUIBags.Title:GetText() == "Bags", "combined: not the one window")
PolestarUIBags.psMenu:Click()
assert(PolestarMenu.rows[1].psItem.text == "Separate bags", "menu: " .. tostring(PolestarMenu.rows[1].psItem.text))
PolestarMenu.rows[1]:Click()
only({ 0, 1, 2, 3, 4, 5 }, "separate again") -- the combined window's keyring toggle was off
stub.clickBagSlot(KEYRING_CONTAINER)
stub.advance(0.05)
only({ 0, 1, 2, 3, 4, 5, -2 }, "the bag bar's keyring")
assert(not PolestarUIBags:IsShown(), "separate: the one window still shows")
assert(bp.psGrid:GetHeight() == 5 * 40 - 4, "the backpack window not the backpack's alone")
stub.assertNoErrors()
