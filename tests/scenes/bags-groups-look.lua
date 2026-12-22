--@ title: Bags: group colours, hiding, drag and scale
--@ roots: PolestarUIBags
--@ stubs: stub_bags.lua
--@ saved: PolestarUIDB = { bags = { view = "categories" } }
-- A heading's menu colours it from a small palette of Theme tokens ("Colour": Accent, Green, Orange, Red, Purple, Cyan, or Default) and deletes a built-in group (not Other or Empty; asked first, kept as PolestarUIDB.bags.hidden): its items fall to the next group that fits (a deleted Armor leaves the chest in Other), and the "..." menu lists "Deleted groups" with a "Restore" row each. A heading dragged onto another takes its place (its drop's mouse-up does not fold it); a drag with an item on the cursor does nothing. The window is the Menu scale times the "Bags scale" place scale (ns.PlaceScale("PolestarUIBags")). All of it saved in PolestarUIDB.bags. Shown last: Armor coloured red and moved before Consumables, Consumables deleted.
stub.items = {
	[100] = { 0 }, [101] = { 4, "INVTYPE_CHEST", 58 }, [102] = { 2, "INVTYPE_WEAPON", 5 }, [103] = { 7 },
}
stub.bags = {
	[0] = { { 134830, 1, 5, false, { id = 100, name = "Heavy Linen Bandage" } }, { 132627, 3, 1, false, { id = 101, name = "Runed Chestguard" } },
		{ 135274, 2, 1, false, { id = 102, name = "Gleaming Sword" } }, { 132889, 1, 20, false, { id = 103, name = "Linen Cloth" } } },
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
-- Colour.
stub.RunScript(H.armor, "OnMouseUp", "RightButton")
row("Colour"):Click()
row("Red"):Click()
assert(db.colors.armor == "danger", "the colour not saved: " .. tostring(db.colors.armor))
stub.RunScript(H.armor, "OnMouseUp", "RightButton")
row("Colour"):Click()
assert(row("Red").psItem.checked, "the colour not checked")
row("Default"):Click()
assert(db.colors.armor == nil, "Default kept a colour")
stub.RunScript(H.armor, "OnMouseUp", "RightButton")
row("Colour"):Click()
row("Red"):Click()
-- Delete: asked first; Armor's chest goes to Other; Other and Empty cannot be deleted.
stub.RunScript(H.armor, "OnMouseUp", "RightButton")
row("Delete group"):Click()
assert(not db.hidden.armor and PolestarModal:IsShown(), "deleted without asking")
PolestarModal.Box.Action:Click()
assert(db.hidden.armor and not H.armor:IsShown() and well(2).psCat == "other", "armor not deleted: " .. tostring(well(2).psCat))
stub.RunScript(H.other, "OnMouseUp", "RightButton")
assert(not row("Delete group"), "Other can be deleted")
PolestarMenu:Hide()
f.psMenu:Click()
assert(row("Deleted groups") and row("Restore Armor"), "no Deleted groups entry")
row("Restore Armor"):Click()
assert(not db.hidden.armor and H.armor:IsShown() and well(2).psCat == "armor", "armor not restored")
-- Drag: Armor onto Consumables' place.
local order = PolestarUI.BagCategories.Order()
assert(order[3] == "consumable" and order[5] == "armor", "default order")
stub.RunScript(H.armor, "OnDragStart")
assert(H.armor:GetAlpha() == 0.5, "the dragged heading not dimmed")
stub.mouseOver = H.consumable
stub.RunScript(H.armor, "OnDragStop")
stub.mouseOver = nil
stub.RunScript(H.armor, "OnMouseUp", "LeftButton")
assert(db.order[3] == "armor" and db.order[4] == "consumable" and H.armor:GetAlpha() == 1, "not moved: " .. tostring(db.order[3]))
assert(not db.collapsed.armor, "the drop folded the group")
-- A drop on itself or on nothing changes nothing.
stub.RunScript(H.armor, "OnDragStart")
stub.RunScript(H.armor, "OnDragStop")
assert(db.order[3] == "armor" and db.order[4] == "consumable", "a drop on nothing moved it")
-- Scale: the Menu scale times the place scale.
local base = f.psBase
assert(base and f:GetScale() == base, "scale not the base: " .. tostring(f:GetScale()))
PolestarUI.SetPlaceScale("PolestarUIBags", 1.5)
assert(math.abs(f:GetScale() - base * 1.5) < 1e-6, "scale not 1.5 times: " .. f:GetScale())
f:SetScale(2) -- the shell setting its own scale (the Menu scale changed)
assert(math.abs(f:GetScale() - 3) < 1e-6 and f.psBase == 2, "the Menu scale lost the place scale: " .. f:GetScale())
f:SetScale(base)
PolestarUI.SetPlaceScale("PolestarUIBags", 1)
assert(f:GetScale() == base, "scale not back")
-- Shown last: Consumables deleted.
stub.RunScript(H.consumable, "OnMouseUp", "RightButton")
row("Delete group"):Click()
PolestarModal.Box.Action:Click()
assert(db.hidden.consumable and well(1).psCat ~= "consumable", "consumables not deleted")
stub.assertNoErrors()
