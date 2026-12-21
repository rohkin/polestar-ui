--@ title: Bags: docked and unlocked
--@ roots: PolestarUIBagsBackpack, PolestarUIBagsBag1, PolestarUIBagsBag2, PolestarUIBagsBag3, PolestarUIBagsBag4, PolestarUIBagsBag5
--@ stubs: stub_bags.lua
-- The bags dock on their own (ns.BagsDocked, PolestarUIDB.bagsFree; docs/windows/bags.md): docked (the default), the separate windows stack as the game's, a closed one leaves no gap, a drag does nothing and a saved place is ignored but kept; Move frames shows no box. "Unlock bags" in the backpack's "..." menu (or /pui bagdock off): a window with a saved place goes there (its place in the Edit Mode layout, ns.Place), and a drag keeps the window where it was dropped. "Lock bags" snaps it back to the stack, its place kept for the next unlock. The combined window docks at the stock combined frame's place and its shell does not drag. Shown last: docked again, bag 2 closed, the rest stacked without a gap.
stub.cvars.combinedBags = "0"
local function f(bag) return _G[bag == 0 and "PolestarUIBagsBackpack" or "PolestarUIBagsBag" .. bag] end
local function point(bag) local p = f(bag).points[1]; return p.point, p.rel, p.x, p.y end
local function stacked(bag, below, why)
	local p, rel, x, y = point(bag)
	local gap = f(below or bag).psGap
	assert(gap and gap >= 14, "the stack's gap: " .. tostring(gap))
	local want = below and (select(4, point(below)) + f(below):GetHeight() + gap) or 85
	assert(p == "BOTTOMRIGHT" and rel == UIParent and x == -10 and math.abs(y - want) < 1e-6, why .. ": bag " .. bag .. " at " .. tostring(p) .. " " .. tostring(x) .. ", " .. tostring(y) .. " (want 85+ " .. want .. ")")
end
local function k(bag) return f(bag):GetEffectiveScale() / UIParent:GetEffectiveScale() end
local function saved(bag) return { PolestarUI.Placed(f(bag):GetName()) } end
local function drag(bag, x, y)
	local bar = f(bag).psDragBar
	stub.RunScript(bar, "OnDragStart")
	f(bag).x, f(bag).y = x, y - f(bag):GetHeight() -- where the mouse left it (stub frames: x, y the bottom left)
	stub.RunScript(bar, "OnDragStop")
end
assert(PolestarUI.BagsDocked(), "not docked by default")
stub.pressKey("B")
stacked(0, nil, "docked")
stacked(1, 0, "docked")
stacked(2, 1, "docked")
stacked(3, 2, "docked")
-- A closed bag leaves no gap.
f(2):Hide()
stacked(3, 1, "bag 2 closed")
-- A drag does nothing; a saved place is ignored, and kept.
PolestarUI.SetPlace("PolestarUIBagsBag1", "TOPLEFT", "BOTTOMLEFT", 500 * k(1), 600 * k(1))
drag(1, 300, 400)
assert(not f(1).moving, "a docked window moves")
stacked(1, 0, "dragged while docked")
assert(math.abs(saved(1)[3] - 500 * k(1)) < 1e-6, "the saved place lost")
f(3):Hide(); f(3):Show()
stacked(1, 0, "restacked while docked")
-- Unlocked from the backpack's menu: a drag keeps its place.
f(0).psMenu:Click()
assert(PolestarMenu.rows[2].psItem.text == "Unlock bags", "menu: " .. tostring(PolestarMenu.rows[2].psItem.text))
PolestarMenu.rows[2]:Click()
assert(not PolestarUI.BagsDocked() and PolestarUIDB.bagsFree, "not unlocked")
local p0, _, x0, y0 = point(1)
assert(p0 == "TOPLEFT" and math.abs(x0 - 500) < 1e-6 and math.abs(y0 - 600) < 1e-6, "unlocked: not at its saved place: " .. tostring(p0) .. " " .. tostring(x0))
drag(1, 300, 400)
local p, rel, x, y = point(1)
assert(p == "TOPLEFT" and rel == UIParent and x == 300 and y == 400, "the drop not kept: " .. tostring(p) .. " " .. tostring(x) .. ", " .. tostring(y))
assert(math.abs(saved(1)[3] - 300 * k(1)) < 1e-6 and math.abs(saved(1)[4] - 400 * k(1)) < 1e-6, "the drop not saved")
f(3):Hide(); f(3):Show()
assert(math.abs(select(3, point(1)) - 300) < 1e-6, "a dragged window restacked while unlocked")
-- Locked again (/pui bagdock on): back in the stack, the place kept.
SlashCmdList.POLESTARUI("bagdock on")
assert(PolestarUI.BagsDocked(), "/pui bagdock on did not lock")
stacked(1, 0, "locked again")
assert(math.abs(saved(1)[3] - 300 * k(1)) < 1e-6, "locking lost the place")
f(0).psMenu:Click()
assert(PolestarMenu.rows[2].psItem.text == "Unlock bags", "menu after locking: " .. tostring(PolestarMenu.rows[2].psItem.text))
Polestar.Widgets.HideMenu()
-- The combined window: the stock combined frame's place, its shell not draggable while docked.
for _, b in ipairs({ 0, 1, 2, 3, 4, 5 }) do f(b):Hide() end
stub.cvars.combinedBags = "1"
stub.pressKey("B")
stub.RunScript(PolestarUIBags.Header, "OnDragStart")
assert(PolestarUIBags:IsShown() and not PolestarUIBags.psDragging, "the docked combined window drags")
local cp, crel, cx, cy = PolestarUIBags.points[1].point, PolestarUIBags.points[1].rel, PolestarUIBags.points[1].x, PolestarUIBags.points[1].y
assert(cp == "BOTTOMRIGHT" and crel == UIParent and cx == -10 and cy == 85, "the combined window not at the stock place: " .. tostring(cp) .. " " .. tostring(crel and crel:GetName()) .. " " .. tostring(cx) .. ", " .. tostring(cy) .. " n=" .. #PolestarUIBags.points)
PolestarUI.SetBagsDocked(false)
assert(PolestarUIBags:IsMovable(), "the unlocked combined window does not drag")
PolestarUI.SetBagsDocked(true)
stub.pressKey("B")
-- Shown last: separate again, docked, bag 2 closed.
stub.cvars.combinedBags = "0"
stub.pressKey("B")
f(2):Hide()
stacked(3, 1, "last")
stub.assertNoErrors()
