--@ title: Bags: categories
--@ roots: PolestarUIBags
--@ stubs: stub_bags.lua
--@ saved: PolestarUIDB = { bags = { view = "categories" } }
-- The combined window sorted into categories (docs/windows/bags.md): a plain heading per group in the guide window's gold, no count, in order (Recent, Quest items, Consumables, Weapons, Armor, Reagents, Trade goods, Keys, Other, Junk, Empty), each group's slots in bag order; small groups pack side by side on a row, each as wide as its wells or its heading. Empty slots show as one free entry per kind (bags, reagent bag: "59 free in bags · 6 in the reagent bag", words over the slot's unseen well, which still takes a dropped item), the other empty slots hidden. The keyring shows only with its toggle, under a Keyring heading of its own, last: its keys only, its empty slots neither shown nor counted. Each slot stays the stock template (a right-click still uses it). Quest and equipment-set greys never land in Junk. While the window shows, an item sold leaves a gap where it was (nothing slides under the cursor) and an item looted lands in its group; closing it ends the gaps and Recent. The "..." menu's "Sort into categories" switches back to the bags' grid and again; the columns setting (11 to 20) widens the window. Shown last: the categories at 14 columns, the keyring shown.
stub.items = {
	[100] = { 0 }, [101] = { 4, "INVTYPE_CHEST", 58 }, [102] = { 15 }, [103] = { 4, "INVTYPE_FEET", 12 }, [104] = { 15 },
	[105] = { 2, "INVTYPE_WEAPON", 60 }, [106] = { 5 }, [107] = { 7 }, [108] = { 13 }, [109] = { 15 }, [110] = { 7 }, [111] = { 13 },
}
stub.bags = {
	[0] = { { 134830, 1, 5, false, { id = 100 } }, { 132627, 3, 1, false, { id = 101 } }, { 134939, 0, 1, false, { id = 102, quest = { isQuestItem = true } } },
		{ 132539, 0, 1, false, { id = 103, set = true } }, { 133784, 0, 3, false, { id = 104 } }, { 135274, 2, 1, false, { id = 105 } },
		{ 133940, 1, 20, false, { id = 106 } }, { 132889, 1, 20, false, { id = 107 } }, { 134235, 1, 1, false, { id = 108 } }, { 134400, 1, 1, false, { id = 109 } } },
	[1] = { [3] = { 132889, 1, 10, false, { id = 110 } } },
	[2] = {}, [3] = {}, [4] = {}, [5] = {}, [-2] = { { 134237, 1, 1, false, { id = 111 } } },
}
stub.newItems = { ["0:2"] = true }
local function well(bag, slot)
	for i = 1, 200 do
		local w = _G["PolestarUIBagsItem" .. i]
		if not w then return end
		if w.psBag == bag and w.psSlot == slot then return w end
	end
end
stub.fire("BAG_UPDATE_DELAYED") -- grouped in the background at login, before any open
stub.pressKey("B")
local f = PolestarUIBags
assert(f:IsShown(), "B did not open ours")
local want = { [1] = "consumable", [2] = "recent", [3] = "quest", [4] = "armor", [5] = "junk", [6] = "weapon", [7] = "reagent", [8] = "tradegoods", [9] = "key", [10] = "other", [11] = "empty" }
for slot, c in pairs(want) do assert(well(0, slot).psCat == c, ("slot %d in %s, not %s"):format(slot, tostring(well(0, slot).psCat), c)) end
assert(well(1, 3).psCat == "tradegoods", "another bag's slots")
assert(not (well(-2, 1) and well(-2, 1):IsShown()) and not (f.psKeyHead and f.psKeyHead:IsShown()), "the keyring shown with its toggle off")
-- Headings in order, each with its count, its wells under it.
local H = f.psHeads
assert(H.recent:IsShown() and H.junk:IsShown() and H.empty:IsShown(), "a group without its heading")
assert(H.tradegoods.Text:GetText() == "Trade goods" and not H.tradegoods.Count:IsShown(), "trade goods: a count shown")
local function top(fr) return -fr.points[1].y end
-- Small groups pack side by side: in reading order, a row at a time.
local function before(a, b) return top(a) < top(b) or (top(a) == top(b) and a.points[1].x < b.points[1].x) end
assert(before(H.recent, H.quest) and before(H.quest, H.consumable) and before(H.other, H.junk) and before(H.junk, H.empty), "groups out of order")
assert(top(H.recent) == top(H.quest) and top(H.quest) == top(H.consumable), "small groups not side by side")
local function under(w, h) return top(w) > top(h) and w.points[1].x >= h.points[1].x and w.points[1].x < h.points[1].x + h:GetWidth() end
assert(under(well(0, 5), H.junk), "the junk well not under Junk")
-- Empty slots: one free entry per kind (bags, reagent bag), the rest hidden: words, the slot's well under them unseen.
local t = well(0, 11)
assert(t:IsShown() and t.psFree == 1 and t.psFreeN:GetText() == "59" and t.psFreeWord:GetText() == "free in bags" and not t.psFreeDot:IsShown() and t.psFreeText:IsShown(), "the bags' free entry: " .. tostring(t.psFreeN and t.psFreeN:GetText()))
assert(t:GetAlpha() == 0 and t:GetHeight() == 20, "the free entry's well not unseen under its words: " .. t:GetAlpha() .. " " .. t:GetHeight())
assert(not well(0, 12):IsShown() and not well(1, 1):IsShown(), "another empty slot shown")
assert(well(5, 1):IsShown() and well(5, 1).psFree == 2 and well(5, 1).psFreeWord:GetText() == "in the reagent bag" and well(5, 1).psFreeDot:IsShown(), "the reagent bag's entry")
-- Free space said once: the Empty group's words, not the space line's "n free" too.
assert(f.psUsed:IsShown() and not f.psFreeLine:IsShown(), "free space shown twice in categories")
assert(not H.empty.Count:IsShown(), "Empty's count shown")
-- Still the template: a right-click uses the item where it now sits.
stub.mouseClick(well(0, 6), {}, "RightButton")
assert(stub.used[1] and stub.used[1][1] == 0 and stub.used[1][2] == 6, "right-click did not use the item")
-- Sold while open: a gap, nothing moves. Looted: into its group.
local x, y = well(0, 6).points[1].x, top(well(0, 6))
local nextX = well(0, 7).points[1].x
stub.bags[0][6] = nil
stub.bags[2][1] = { 133784, 0, 1, false, { id = 104 } }
stub.fire("BAG_UPDATE", 0)
stub.fire("BAG_UPDATE", 2)
stub.fire("BAG_UPDATE_DELAYED")
assert(well(0, 6).psCat == "weapon" and well(0, 6).points[1].x == x and top(well(0, 6)) == y, "the sold weapon's slot moved")
assert(well(0, 7).points[1].x == nextX, "a well slid into the gap")
assert(well(2, 1).psCat == "junk" and under(well(2, 1), H.junk), "the looted grey not in Junk")
-- Closed: the gap is an empty slot, the recent item in its own group.
f:Hide()
stub.pressKey("B")
assert(well(0, 6).psCat == "empty" and not H.weapon:IsShown(), "the gap kept past a close")
assert(well(0, 2).psCat == "armor" and not H.recent:IsShown(), "still recent after a close")
-- Clean up shows its result as it goes: the items it moves leave no gap, over several passes, until a second after the last bag event.
local function copy(t) local c = {}; for k, v in pairs(t) do c[k] = v end; return c end
local had = { [0] = copy(stub.bags[0]), [1] = copy(stub.bags[1]) }
local function move(from, slot, to, into)
	stub.bags[to][into], stub.bags[from][slot] = stub.bags[from][slot], nil
	stub.fire("BAG_UPDATE", from)
	stub.fire("BAG_UPDATE", to)
	stub.fire("BAG_UPDATE_DELAYED")
end
local sorted = stub.sortedBags
f.psSort:Click()
assert(stub.sortedBags == sorted + 1, "Clean up did not sort")
move(0, 7, 0, 6)
stub.advance(0.8)
assert(well(0, 6).psCat == "reagent" and well(0, 7).psCat == "empty", "the sort left a gap")
move(1, 3, 0, 7)
stub.advance(0.8)
assert(well(0, 7).psCat == "tradegoods" and well(1, 3).psCat == "empty" and not well(1, 3):IsShown(), "the sort's second pass left a gap")
-- Over: a slot emptied by hand is a gap again.
stub.advance(1.2)
move(0, 7, 1, 3)
move(0, 6, 0, 7)
assert(well(0, 6).psCat == "reagent" and well(0, 6):IsShown(), "no gap after the sort ended")
stub.bags[0], stub.bags[1] = had[0], had[1]
stub.fire("BAG_UPDATE", 0)
stub.fire("BAG_UPDATE", 1)
stub.fire("BAG_UPDATE_DELAYED")
f:Hide()
stub.pressKey("B")
-- The menu switches to the bags' grid and back.
local function row(text)
	for _, r in ipairs(PolestarMenu.rows) do if r:IsShown() and r.psItem and r.psItem.text == text then return r end end
end
f.psMenu:Click()
assert(row("Sort into categories").psItem.checked, "the menu's Categories not checked")
row("Sort into categories"):Click()
assert(PolestarUIDB.bags.view == "grid" and not H.junk:IsShown(), "grid: headings still shown")
assert(well(0, 1).points[1].x == 0 and well(0, 2).points[1].x == 40, "grid: not the bags' order")
f.psMenu:Click()
row("Sort into categories"):Click()
assert(PolestarUIDB.bags.view == "categories" and H.junk:IsShown(), "categories again")
-- Empty folded: a repaint in place leaves the free words hidden.
local entry
for slot = 1, 20 do if well(0, slot) and well(0, slot).psFreeShown then entry = well(0, slot) end end
PolestarUIDB.bags.collapsed.empty = true
PolestarUI.BagsRefresh()
stub.fire("BAG_UPDATE_DELAYED")
assert(entry and not entry:IsShown() and not entry.psFreeText:IsShown(), "the free words back over a folded Empty")
PolestarUIDB.bags.collapsed.empty = nil
PolestarUI.BagsRefresh()
assert(entry.psFreeText:IsShown(), "no free words once unfolded")
-- Columns: the window follows.
local wide = f:GetWidth()
PolestarUIDB.bags.columns = 14
PolestarUI.BagsRefresh()
assert(f:GetWidth() == wide + 3 * 40, "14 columns: width " .. f:GetWidth())
PolestarUIDB.bags.columns = 4
PolestarUI.BagsRefresh()
assert(f:GetWidth() == wide, "under 11 columns: width " .. f:GetWidth())
PolestarUIDB.bags.columns = 14
PolestarUI.BagsRefresh()
-- The keyring's toggle: its keys under their own heading, last; its empty slots neither shown nor counted.
local freeBags = well(0, 11).psFreeN:GetText()
f.psKeys:Click()
assert(f.psKeyHead:IsShown() and f.psKeyHead.Text:GetText() == "Keyring" and well(-2, 1):IsShown() and well(-2, 1).psCat == "keyring", "the keyring's keys")
assert(not (well(-2, 2) and well(-2, 2):IsShown()) and top(f.psKeyHead) >= top(H.empty), "the keyring's empty slots shown, or it is not last")
assert(well(0, 11).psFreeN:GetText() == freeBags and not well(-2, 2).psFree and well(5, 1).psFreeN:GetText() == "6", "the keyring counted in Empty")
stub.assertNoErrors()
