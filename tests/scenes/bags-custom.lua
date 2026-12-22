--@ title: Bags: groups of your own
--@ roots: PolestarUIBags
--@ stubs: stub_bags.lua
--@ saved: PolestarUIDB = { bags = { view = "categories" } }
-- The categories the player shapes (docs/windows/bags.md, "Groups"): "New group..." in the "..." menu (and a heading's menu) makes a group of one's own in the Bag groups window, first in the order and before the built-in groups, filled by its search (the window's own scene: bags-groups); an item picked up and dropped on a heading is listed there (by item ID, before any search), the cursor cleared; a click folds a group to its heading (muted) and back; a heading's right-click menu moves it earlier or later, opens it in the Bag groups window ("Edit group...": a built-in one renamed, back to its own name when left empty), unpins its items, and deletes a group of one's own (asked first; its items go back). A pin made mid-fight waits for the fight's end. All of it saved in PolestarUIDB.bags. Shown last: "Gear" first, Consumables folded, the Bandage pinned to Trade goods, Junk renamed "Vendor".
stub.items = {
	[100] = { 0 }, [101] = { 4, "INVTYPE_CHEST", 58 }, [102] = { 2, "INVTYPE_WEAPON", 5 }, [103] = { 7 }, [104] = { 2, "INVTYPE_WEAPON", 60 }, [106] = { 0 }, [107] = { 15 },
}
stub.bags = {
	[0] = { { 134830, 1, 5, false, { id = 100, name = "Heavy Linen Bandage" } }, { 132627, 3, 1, false, { id = 101, name = "Runed Chestguard" } },
		{ 135274, 0, 1, false, { id = 102, name = "Worn Shortsword" } }, { 132889, 1, 20, false, { id = 103, name = "Linen Cloth" } },
		{ 135274, 2, 1, false, { id = 104, name = "Gleaming Sword" } }, { 134831, 1, 5, false, { id = 106, name = "Minor Healing Potion" } },
		{ 133784, 0, 3, false, { id = 107, name = "Broken Fang" } } },
	[1] = {}, [2] = {}, [3] = {}, [4] = {}, [5] = {}, [-2] = {},
}
stub.newItems = {}
local function well(slot)
	for i = 1, 200 do
		local w = _G["PolestarUIBagsItem" .. i]
		if not w then return end
		if w.psBag == 0 and w.psSlot == slot then return w end
	end
end
local function row(text)
	for _, r in ipairs(PolestarMenu.rows) do if r:IsShown() and r.psItem and r.psItem.text == text then return r end end
end
stub.fire("BAG_UPDATE_DELAYED")
stub.pressKey("B")
local f = PolestarUIBags
local H = f.psHeads
local db = PolestarUIDB.bags
local function leave(e)
	e:ClearFocus()
	stub.RunScript(e, "OnEditFocusLost") -- the client's focus loss (the stub's ClearFocus runs no script)
end
local function type_(e, text)
	e:SetFocus()
	e:SetText(text)
	leave(e)
end
local function top(fr) return -fr.points[1].y end
local function before(a, b) return top(a) < top(b) or (top(a) == top(b) and a.points[1].x < b.points[1].x) end
-- A new group from the "..." menu: the Bag groups window on it; a name and a search.
f.psMenu:Click()
row("New group..."):Click()
local ed = PolestarUIBagGroups
assert(ed and ed:IsShown() and ed.Name:HasFocus(), "no Bag groups window on the new group")
type_(ed.Name, "Gear")
type_(ed.Match, "#weapon | #armor")
assert(db.custom.c1 and db.custom.c1.name == "Gear" and db.order[1] == "c1", "the group not saved first")
assert(H.c1 and H.c1:IsShown() and H.c1.Text:GetText() == "Gear" and not H.c1.Count:IsShown(), "no Gear heading, or a count on it")
assert(well(2).psCat == "c1" and well(3).psCat == "c1" and well(5).psCat == "c1", "gear not in Gear")
assert(not H.weapon:IsShown() and not H.armor:IsShown() and H.junk:IsShown(), "the built-in groups kept gear (a grey sword in Junk)")
assert(before(H.c1, H.consumable), "Gear not first")
-- No name: refused, the name kept.
type_(ed.Name, "")
assert(db.custom.c1.name == "Gear" and ed.Name:GetText() == "Gear", "a group without a name")
ed:Hide()
-- A pin: the bandage picked up and dropped on Trade goods.
stub.mouseClick(well(1), {}, "LeftButton")
assert(GetCursorInfo() == "item", "the pickup put nothing on the cursor")
stub.RunScript(H.tradegoods, "OnMouseUp", "LeftButton")
assert(db.pins[100] == "tradegoods" and GetCursorInfo() == nil, "not pinned, or the cursor kept it")
assert(well(1).psCat == "tradegoods", "the bandage not in Trade goods")
-- Pinned mid-fight: grouped once the fight ends.
stub.inCombat = true
stub.mouseClick(well(6), {}, "LeftButton")
stub.RunScript(H.tradegoods, "OnMouseUp", "LeftButton")
assert(db.pins[106] == "tradegoods" and well(6).psCat == "consumable", "grouped again in combat")
stub.inCombat = false
stub.fire("PLAYER_REGEN_ENABLED")
assert(well(6).psCat == "tradegoods", "the pin not applied after the fight")
-- Unpin from the heading's menu: the potion goes back. Then pin it again.
stub.RunScript(H.tradegoods, "OnMouseUp", "RightButton")
row("Unpin 2 items"):Click()
assert(not db.pins[100] and not db.pins[106] and well(6).psCat == "consumable", "not unpinned")
stub.mouseClick(well(1), {}, "LeftButton")
stub.RunScript(H.tradegoods, "OnMouseUp", "LeftButton")
-- Fold and show.
stub.RunScript(H.consumable, "OnMouseUp", "LeftButton")
assert(db.collapsed.consumable and H.consumable:IsShown() and not well(6):IsShown(), "not folded")
assert(H.consumable.psCaret:IsShown() and H.consumable.psCaret.psFolded and H.consumable.psCaret:GetTexture():find("chevron%-right"), "no right caret on a folded group")
stub.RunScript(H.consumable, "OnMouseUp", "LeftButton")
assert(not db.collapsed.consumable and well(6):IsShown(), "not shown again")
assert(H.consumable.psCaret:IsShown() and not H.consumable.psCaret.psFolded and H.consumable.psCaret:GetTexture():find("chevron%-down"), "no down caret on an open group")
-- Move: Gear later, then back first.
stub.RunScript(H.c1, "OnMouseUp", "RightButton")
assert(row("Move earlier").psItem.disabled, "the first group can move earlier")
row("Move later"):Click()
assert(db.order[1] == "recent" and db.order[2] == "c1", "not moved later: " .. tostring(db.order[1]))
stub.RunScript(H.c1, "OnMouseUp", "RightButton")
row("Move earlier"):Click()
assert(db.order[1] == "c1", "not moved back")
-- Rename a built-in group, and back to its own name.
stub.RunScript(H.junk, "OnMouseUp", "RightButton")
row("Edit group..."):Click()
assert(ed:IsShown() and ed.Head:GetText() == "Junk" and ed.Match:GetText() == "#junk", "not on Junk, or not its own rule")
type_(ed.Name, "Bin")
assert(db.names.junk == "Bin", "the name not saved")
type_(ed.Name, "")
assert(db.names.junk == nil, "an empty name saved")
-- Delete a group of one's own: asked first; the gear goes back.
f.psMenu:Click()
row("New group..."):Click()
type_(ed.Name, "Swords")
type_(ed.Match, "sword")
assert(db.custom.c2 and db.order[1] == "c2" and well(5).psCat == "c2", "the second group: " .. tostring(well(5).psCat))
stub.RunScript(H.c2, "OnMouseUp", "RightButton")
row("Delete group"):Click()
assert(db.custom.c2 and PolestarModal:IsShown(), "deleted without asking")
PolestarModal.Box.Action:Click()
assert(not db.custom.c2 and not H.c2:IsShown() and well(5).psCat == "c1", "not deleted, or the sword not back in Gear")
-- Shown last: Consumables folded, Junk renamed.
stub.RunScript(H.consumable, "OnMouseUp", "LeftButton")
stub.RunScript(H.junk, "OnMouseUp", "RightButton")
row("Edit group..."):Click()
type_(ed.Name, "Vendor")
ed:Hide()
assert(H.junk.Text:GetText() == "Vendor" or not H.junk:IsShown(), "not renamed")
assert(db.names.junk == "Vendor", "the name not saved")
stub.assertNoErrors()
