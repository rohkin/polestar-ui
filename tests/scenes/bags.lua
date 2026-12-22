--@ title: Bags
--@ roots: PolestarUIBags
--@ stubs: stub_bags.lua
-- B opens ours and closes it, running no stock toggle (docs/CLIENT.md, rule 8). One grid of every bag (backpack and bags, then the reagent bag; the keyring while its toggle is on), each slot the stock ContainerFrameItemButtonTemplate made by us: its bag is its holder's ID (no bagID key written), so a right-click uses the item and a left-click picks it up through the template's own script. As the guide panel: the row's toggles (bag slots, keyring; off at first, gold when on) at its left, the equipped bags beside them only while theirs is on; the head plain (no band): "Bags" and the player's name, gold glyphs for the search (shown over the title while on), Clean up and the menu; "n of m used" and "n free" over the guide's progress line in the row under it; "Clean up ›" a gold link at the footer's left, the money at its right. A new item wears a pulsing accent edge; hover clears it, closing ours clears them all. Shown last: open again, a cooldown, a quest item and its bang, a locked stack.
local function well(bag, slot)
	for i = 1, 200 do
		local w = _G["PolestarUIBagsItem" .. i]
		if not w then return end
		if w.psBag == bag and w.psSlot == slot then return w end
	end
end
stub.pressKey("B")
local f = PolestarUIBags
assert(f and f:IsShown(), "B did not open ours")
assert(not stub.stockShown.ContainerFrameCombinedBags and not stub.stockOpener(), "a stock toggle ran")
stub.pressKey("B")
assert(not f:IsShown(), "B did not close ours")
stub.pressKey("B")
local w = well(0, 1)
assert(w.template == "ContainerFrameItemButtonTemplate" and w:GetParent():GetID() == 0 and w:GetID() == 1 and rawget(w, "bagID") == nil, "not the template, its bag from the parent")
assert(#w.points == 1 and w.points[1].point == "TOPLEFT", "the template's own anchor kept")
assert(well(5, 6) and well(4, 12), "a bag missing from the grid")
assert(not (well(-2, 1) and well(-2, 1):IsShown()) and not f.psStrip:IsShown(), "the keyring or the bag slots shown with their toggles off")
-- The toggles: the keyring joins the grid, the equipped bags the tab row; the glyphs turn gold (muted while off).
local function tone(b, token)
	local r, g, bl = b.Icon:GetVertexColor()
	local tr, tg, tb = Polestar.Theme.Color(token)
	return math.abs(r - tr) + math.abs(g - tg) + math.abs(bl - tb) < 1e-3
end
assert(tone(f.psKeys, "textMuted") and tone(f.psSlots, "textMuted"), "a toggle off not muted")
f.psKeys:Click()
assert(well(-2, 1) and well(-2, 1):IsShown() and f.psKeys.psActive and PolestarUIDB.bags.keys and tone(f.psKeys, "accent"), "the keyring toggle")
f.psSlots:Click()
assert(f.psStrip:IsShown() and f.psSlots.psActive, "the bag slots toggle")
-- The equipped bags move as the stock bag slots: a drag picks a bag up (greyed while on the cursor), a drop on another
-- slot puts it there (PutItemInBag: a swap), a click with an item puts it in; the backpack is never picked up, takes an
-- item into its contents (PutItemInBackpack); a plain click does nothing (the bag already shows here).
local strip = { f.psStrip:GetChildren() }
assert(#strip == 6 and strip[1].psBag == 0 and strip[2].psInv == 31 and strip[6].psInv == 35, "the strip's wells")
stub.RunScript(strip[1], "OnDragStart")
assert(not stub.bagCursor, "the backpack picked up")
stub.RunScript(strip[2], "OnDragStart")
assert(stub.bagCursor and stub.invLocked[31] and strip[2].Icon.desaturated, "the bag not picked up, or not greyed on the cursor")
stub.RunScript(strip[4], "OnReceiveDrag")
assert(stub.bagPuts[1] == 33 and not stub.bagCursor and not strip[2].Icon.desaturated, "the drop did not put the bag in slot 3, or it stayed grey")
stub.RunScript(strip[5], "OnDragStart") -- an empty slot: nothing to pick up
assert(not stub.bagCursor, "an empty bag slot picked something up")
stub.bagCursor = { "item", 2001 }
stub.RunScript(strip[1], "OnClick", "LeftButton")
assert(stub.bagPuts[2] == "backpack" and not stub.bagCursor, "a click with an item on the backpack did not put it in")
stub.RunScript(strip[3], "OnClick", "LeftButton")
assert(#stub.bagPuts == 2 and not stub.stockOpener(), "a plain click did something")
-- The template's script uses and picks up.
stub.mouseClick(w, {}, "RightButton")
assert(stub.used[1] and stub.used[1][1] == 0 and stub.used[1][2] == 1, "right-click did not use the item")
stub.mouseClick(well(1, 1), {}, "LeftButton")
assert(stub.picked and stub.picked[1] == 1 and stub.picked[2] == 1, "left-click did not pick up")
-- New items glow until hovered; closing clears them all (the first close did).
stub.newItems["0:2"], stub.newItems["1:5"] = true, true
stub.fire("BAG_NEW_ITEMS_UPDATED")
local new, other = well(0, 2), well(1, 5)
assert(new.psNew:IsShown() and other.psNew:IsShown(), "a new item does not glow")
stub.RunScript(new, "OnEnter")
assert(not new.psNew:IsShown() and not stub.newItems["0:2"], "hover left it new")
f:Hide()
assert(not stub.newItems["1:5"], "closing left it new")
-- The search dims misses; closing ours ends it.
stub.pressKey("B")
f.Search:SetText("x")
assert(stub.search == "x", "search not the client's")
-- The template's SetAlpha fades only its own parts: the well itself must dim.
assert(well(0, 1):GetAlpha() == 0.25, "a miss not dimmed")
f:Hide()
assert(stub.search == "", "search left on")
-- Clean up sorts.
stub.pressKey("B")
f.psClean:Click()
assert(stub.sortedBags == 1, "Clean up did not sort")
assert(f.Subtitle:GetText() == "Testchar", "subtitle: " .. tostring(f.Subtitle:GetText()))
assert(f.psUsed:GetText():match("13|r of 70 used$") and f.psFreeLine:GetText() == "57 free" and math.abs(f.psLine.psFrac - 13 / 70) < 1e-6, "space line: " .. tostring(f.psUsed:GetText()) .. " / " .. tostring(f.psFreeLine:GetText()))
assert(not other.psNew:IsShown(), "a cleared item glows again")
-- Layout (the stub has no layout: anchors): the guide panel. The head: the title and name, the search over them only while its glyph is on (or it holds text), the gold glyphs; the row under it: the toggles, the equipped bags, the space line right of them; the footer: Clean up at its left, the money at its right.
local function at(fr, side) for _, p in ipairs(fr.points) do if p.point == side then return p end end end
assert(f.Title:GetParent() == f.Header and f.Title:GetText() == "Bags" and f.Search:GetParent() == f.Header and not f.Search:IsShown(), "the head: title, or a search shown unasked")
f.psFind:Click()
assert(f.Search:IsShown() and not f.Title:IsShown(), "the search glyph does not show the search")
f.Search:SetText("")
stub.RunScript(f.Search, "OnEditFocusLost")
assert(not f.Search:IsShown() and f.Title:IsShown(), "an empty search stays over the title")
assert(f.psSort.psActive and f.psMenu.psActive and f.psFind.psActive, "the head's glyphs not gold")
local t, s, l = at(f.psSlots, "LEFT"), at(f.psStrip, "LEFT"), at(f.psLine, "LEFT")
assert(f.psStrip:GetParent() == f.TabRow and t.rel == f.TabRow and s.rel == f.psKeys and l.rel == f.psStrip, "the toggles, the bag slots and the space line are not in one row")
f.psSlots:Click()
assert(at(f.psLine, "LEFT").rel == f.psKeys, "the space line does not take the bag slots' room")
local m, c = at(f.psMoney, "RIGHT"), at(f.psClean, "LEFT")
assert(f.psMoney:GetParent() == f.Footer and m.rel == f.Footer and m.relPoint == "RIGHT" and m.x == -f.psPad and c.rel == f.Footer, "the money is not at the footer's bottom right beside Clean up")
