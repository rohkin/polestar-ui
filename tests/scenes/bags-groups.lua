--@ title: Bags: the Bag groups window
--@ roots: PolestarUIBagGroups
--@ stubs: stub_bags.lua, stub_baggroups.lua
--@ saved: PolestarUIDB = { bags = { view = "categories" } }
-- The Bag groups window (docs/windows/bags.md, "The Bag groups window"): "New group..." in the bags' "..." menu opens it beside the bags on a new group of one's own, its name field taking the keys. Every group is listed on the left in the bags' order; the picked one's name, search and items list are saved when a field is left, another group is picked or the window closes. The items list: one item per line, a typed name matched by the item's name (case ignored, db.pinNames), an item link shift-clicked in (ChatFrameUtil.InsertLink with the box in focus) or a bare number by item ID (db.pins); listed items win over searches, and an item listed in one group and then another moves. An item dropped on a heading is listed in that group's box at once; an item the client has not cached shows as its number until GET_ITEM_INFO_RECEIVED gives its link. A built-in group: a rename (empty gives its own name back), no search; Recent lists nothing. A heading's "Edit group..." opens the window on that group; deleting a group of one's own (asked first) drops its list. Shown last: Gear with two listed items and its search.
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
local CLOTH = "|cffffffff|Hitem:103::::::::|h[Linen Cloth]|h|r"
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
-- A field left: the client's focus loss (the stub's ClearFocus runs no script).
local function leave(e)
	e:ClearFocus()
	stub.RunScript(e, "OnEditFocusLost")
end
local function type_(e, text)
	e:SetFocus()
	e:SetText(text)
	leave(e)
end
stub.fire("BAG_UPDATE_DELAYED")
stub.pressKey("B")
local bags = PolestarUIBags
local H = bags.psHeads
local db = PolestarUIDB.bags
local Cat = PolestarUI.BagCategories
local function catOf(slot) return Cat.Of(0, slot, C_Container.GetContainerItemInfo(0, slot)) end

-- "New group..." from the bags' menu: the window beside the bags, on a new group, its name in focus.
bags.psMenu:Click()
row("New group..."):Click()
local f = PolestarUIBagGroups
assert(f and f:IsShown(), "the Bag groups window did not open")
assert(f.points[1] and f.points[1].rel == bags, "not placed beside the bags")
assert(db.custom.c1 and db.custom.c1.name == "New group" and db.order[1] == "c1", "no new group, first: " .. tostring(db.custom.c1 and db.custom.c1.name) .. " " .. tostring(db.order and db.order[1]))
assert(f.Name:HasFocus() and f.Name:GetText() == "New group", "the new group's name not in focus")
assert(f.Match:IsShown() and f.ItemsWell:IsShown(), "a group of one's own without its search or items box")
local function rowOf(k)
	for _, r in ipairs(f.psRows) do if r:IsShown() and r.psKey == k then return r end end
end
assert(rowOf("c1") and rowOf("c1").Sel:IsShown() and rowOf("junk"), "the list lacks the groups, or the new one not picked")

-- Its name and search, saved as each field is left.
type_(f.Name, "Gear")
assert(db.custom.c1.name == "Gear" and rowOf("c1").Name:GetText() == "Gear" and f.Head:GetText() == "Gear", "the name not saved")
type_(f.Name, "")
assert(db.custom.c1.name == "Gear" and f.Name:GetText() == "Gear", "an empty name taken")
type_(f.Match, "#weapon")
assert(db.custom.c1.search == "#weapon" and well(3).psCat == "c1" and well(5).psCat == "c1", "the search not saved, or the swords not in Gear")
assert(H.c1 and H.c1:IsShown() and H.c1.Text:GetText() == "Gear", "no Gear heading in the bags")

-- The items list: a typed name, then a link shift-clicked in with the box in focus.
f.Items:SetFocus()
f.Items:SetText("Minor Healing Potion\n")
ChatFrameUtil.InsertLink(CLOTH)
assert(f.Items:GetText() == "Minor Healing Potion\n" .. CLOTH .. "\n", "the link not put in on its own line: " .. f.Items:GetText())
leave(f.Items)
assert(db.pinNames["minor healing potion"] == "c1" and db.pins[103] == "c1", "the list not saved by name and by ID")
assert(catOf(6) == "c1" and catOf(4) == "c1" and well(6).psCat == "c1" and well(4).psCat == "c1", "the listed items not in Gear")
assert(rowOf("c1").Count:GetText() == "2", "the row's count")
-- Not into the box out of focus.
ChatFrameUtil.InsertLink("|cffffffff|Hitem:107::::::::|h[Broken Fang]|h|r")
assert(not db.pins[107] and not (f.Items:GetText() or ""):find("Broken Fang", 1, true), "a link went into a box out of focus")
-- Read back: the cloth by its number until the client has its link, then the link.
assert(f.Items:GetText() == "103\nminor healing potion" and stub.itemAsked[103], "the box not filled back, or the item not asked for: " .. f.Items:GetText())
stub.itemLinks[103] = CLOTH
stub.fire("GET_ITEM_INFO_RECEIVED", 103, true)
assert(f.Items:GetText() == CLOTH .. "\nminor healing potion", "the link not filled in when it came")

-- Listed items win over searches: the shortsword listed in Junk leaves Gear.
stub.RunScript(rowOf("junk"), "OnClick", "LeftButton")
assert(f.Head:GetText() == "Junk" and f.Match:IsShown() and f.Match:GetText() == "#junk", "Junk not picked, or without its own rule")
type_(f.Items, "Worn Shortsword")
assert(db.pinNames["worn shortsword"] == "junk" and well(3).psCat == "junk" and well(5).psCat == "c1", "a listed item lost to a search")
-- A rename: empty gives its own name back.
type_(f.Name, "Vendor")
assert(db.names.junk == "Vendor" and H.junk.Text:GetText() == "Vendor", "not renamed")
type_(f.Name, "")
assert(db.names.junk == nil and f.Name:GetText() == "Junk", "an empty name kept")

-- A built-in group's rule: rewritten, it decides where items go; Reset (or its own text) puts it back; empty catches only its list.
stub.RunScript(rowOf("consumable"), "OnClick", "LeftButton")
assert(f.Match:GetText() == "#consumable" and f.Reset:IsShown() and not f.Reset:IsEnabled(), "Consumables' own rule, or Reset on with nothing to reset")
assert(well(1).psCat == "consumable", "the bandage not in Consumables")
type_(f.Match, "potion")
assert(db.rules.consumable == "potion" and catOf(1) == "other" and well(1).psCat == "other" and f.Reset:IsEnabled(), "the rule not applied: " .. tostring(well(1).psCat))
f.Reset:Click()
assert(db.rules.consumable == nil and f.Match:GetText() == "#consumable" and well(1).psCat == "consumable" and not f.Reset:IsEnabled(), "Reset did not put the rule back")
type_(f.Match, "")
assert(db.rules.consumable == "" and well(1).psCat == "other", "an empty rule still catches the bandage")
type_(f.Match, "#Consumable")
assert(db.rules.consumable == nil and well(1).psCat == "consumable", "its own rule typed in kept as a change")
-- Other and Empty: no rule, no delete (greyed, with the reason).
stub.RunScript(rowOf("other"), "OnClick", "LeftButton")
assert(not f.Match:IsShown() and f.ItemsWell:IsShown() and not f.footerButtons.left[1]:IsEnabled(), "Other has a rule, no list, or can be deleted")
assert(f.footerButtons.left[1].psReason == "Other catches every item no group takes.", "no reason on Other's Delete")
stub.RunScript(rowOf("empty"), "OnClick", "LeftButton")
assert(not f.Match:IsShown() and not f.ItemsWell:IsShown() and f.footerButtons.left[1].psReason == "Empty shows your free slots.", "Empty")

-- An item dropped on a heading shows in that group's list at once.
stub.RunScript(rowOf("tradegoods"), "OnClick", "LeftButton")
stub.mouseClick(well(1), {}, "LeftButton")
stub.RunScript(H.tradegoods, "OnMouseUp", "LeftButton")
assert(db.pins[100] == "tradegoods" and f.Items:GetText() == "100", "the drop not in Trade goods' list: " .. f.Items:GetText())
-- Listed again in Gear (a bare number): it moves.
stub.RunScript(rowOf("c1"), "OnClick", "LeftButton")
f.Items:SetFocus()
f.Items:SetText(f.Items:GetText() .. "\n100")
leave(f.Items)
assert(db.pins[100] == "c1" and well(1).psCat == "c1", "not moved to Gear")
stub.RunScript(rowOf("tradegoods"), "OnClick", "LeftButton")
assert(f.Items:GetText() == "" and Cat.Pins("tradegoods") == 0, "still in Trade goods")
-- Dropped on the box itself: listed in the picked group.
stub.mouseClick(well(7), {}, "LeftButton")
stub.RunScript(f.ItemsWell, "OnReceiveDrag")
assert(db.pins[107] == "tradegoods" and GetCursorInfo() == nil and f.Items:GetText() == "107", "the drop on the box not listed")

-- Recent and Empty list nothing.
stub.RunScript(rowOf("recent"), "OnClick", "LeftButton")
assert(not f.ItemsWell:IsShown() and f.NoItems:IsShown() and f.Match:GetText() == "#recent", "Recent has an items box, or not its rule")

-- A heading's "Edit group..." opens it on that group.
f:Hide()
stub.RunScript(H.armor, "OnMouseUp", "RightButton")
row("Edit group..."):Click()
assert(f:IsShown() and f.Head:GetText() == "Armor", "Edit group... did not open Armor")

-- Delete a built-in group: asked first; it leaves the list and the bags, kept as it was for a restore from the window's menu.
type_(f.Name, "Plate")
f.footerButtons.left[1]:Click()
assert(not db.hidden.armor and PolestarModal:IsShown(), "deleted without asking")
PolestarModal.Box.Action:Click()
assert(db.hidden.armor and not rowOf("armor") and well(2).psCat == "other" and f.Head:GetText() ~= "Plate", "Armor not deleted: " .. tostring(well(2).psCat))
f.psMenu:Click()
assert(row("Restore built-in groups") and row("Restore Plate") and not row("Restore all"), "no restore rows")
row("Restore Plate"):Click()
assert(not db.hidden.armor and rowOf("armor") and f.Head:GetText() == "Plate" and well(2).psCat == "armor", "Armor not restored as it was")
-- Remove built-in groups: only one's own, Other and Empty left; then all restored.
f.psMenu:Click()
row("Remove built-in groups"):Click()
assert(PolestarModal:IsShown(), "removed without asking")
PolestarModal.Box.Action:Click()
local left = table.concat(Cat.Visible(), ",")
assert(left == "c1,other,empty", "not only Gear, Other and Empty: " .. left)
assert(rowOf("c1") and rowOf("other") and rowOf("empty") and not rowOf("junk") and well(2).psCat == "other", "the list or the bags kept a built-in group")
f.psMenu:Click()
assert(not row("Remove built-in groups") and row("Restore all"), "the menu after removing")
row("Restore all"):Click()
assert(#Cat.Visible() == #Cat.Order() and rowOf("junk") and well(2).psCat == "armor", "not all restored")
stub.RunScript(rowOf("armor"), "OnClick", "LeftButton")
type_(f.Name, "")

-- Delete a group of one's own: asked first; its list dropped.
f.footerButtons.right[1]:Click()
local k = db.order[1]
assert(k == "c2" and db.custom.c2 and db.custom.c2.name == "New group", "New group did not add one")
type_(f.Items, "Broken Fang")
assert(db.pinNames["broken fang"] == "c2", "not listed")
f.footerButtons.left[1]:Click()
assert(db.custom.c2 and PolestarModal:IsShown(), "deleted without asking")
PolestarModal.Box.Action:Click()
assert(not db.custom.c2 and not db.pinNames["broken fang"] and not rowOf("c2"), "not deleted, or its list kept")

-- Shown last: Gear.
stub.RunScript(rowOf("c1"), "OnClick", "LeftButton")
assert(f.Head:GetText() == "Gear" and f.Match:GetText() == "#weapon", "Gear not shown")
stub.assertNoErrors()
