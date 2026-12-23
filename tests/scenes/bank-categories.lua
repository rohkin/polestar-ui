--@ title: Bank: categories
--@ roots: PolestarUIBank
--@ stubs: stub_npc.lua, stub_bags.lua, stub_bank.lua
--@ saved: PolestarUIDB = { bags = { view = "categories" } }
-- With the bags sorted into categories, so is the bank (the bags' setting and groups): a plain heading per group in the guide window's gold, no count, the groups packed side by side; the empty slots one free entry ("35 slots", over the first empty slot's unseen well, which still takes a drop), the rest hidden. A heading's click folds its group. An item taken out leaves an empty well where it was; one put in the free entry lays the bank out again, the item in its group. The "..." menu's "Sort into categories" switches the bank (and the bags) back to the grid. Shown last: the categories, Armor folded.
stub.items = { [2001] = { 2, "INVTYPE_WEAPON", 60 }, [2002] = { 4, "INVTYPE_FINGER", 50 }, [2003] = { 4, "INVTYPE_CLOAK", 40 },
	[2005] = { 7 }, [2006] = { 6 }, [2014] = { 0 } }
stub.interact(Enum.PlayerInteractionType.Banker)
local f = PolestarUIBank
assert(f:IsShown(), "the banker did not open ours")
local function well(bag, slot)
	for _, w in ipairs({ f.psGrid:GetChildren() }) do if w.psBag == bag and w.psSlot == slot then return w end end
end
local heads = {}
for _, r in ipairs({ f.psGrid:GetChildren() }) do if r.psKey and r:IsShown() then heads[r.psKey] = r end end
assert(well(6, 1).psCat == "weapon" and well(6, 2).psCat == "armor" and well(6, 14).psCat == "junk", "slots not grouped")
assert(heads.weapon and heads.armor and heads.empty and tostring(heads.weapon.Text:GetText()) == "Weapons", "no headings")
local tile = well(6, 4)
assert(tile.psFreeShown and tile:IsShown() and tostring(tile.psFreeN:GetText()) == "35" and tile:GetAlpha() == 0, "no free entry")
assert(not well(6, 7):IsShown() and not well(7, 2):IsShown(), "other empty slots shown")
assert(tostring(f.psFreeLine:GetText()) == "35 free", "the space line")
-- Taken out: an empty well where it was, nothing laid out again.
local laid = f.psLaidOut
stub.bankTabs[0][1].items[1] = nil
stub.fire("BAG_UPDATE", 6)
stub.advance(0.05)
assert(f.psLaidOut == laid and well(6, 1):IsShown() and well(6, 1).psCat == "weapon" and tostring(tile.psFreeN:GetText()) == "36", "the taken item's slot moved")
-- Put in the free entry: laid out again, the item in its group.
stub.bankTabs[0][1].items[4] = { 135274, 2, 1, false, "Sword" }
stub.items[2004] = { 2, "INVTYPE_WEAPON", 60 }
stub.fire("BAG_UPDATE", 6)
stub.advance(0.05)
assert(f.psLaidOut == laid + 1 and well(6, 4).psCat == "weapon" and not well(6, 4).psFreeShown and well(6, 4):GetAlpha() == 1, "the item put in was not grouped")
assert(well(6, 1).psFreeShown, "the free entry not on the first empty slot")
-- Clean up: a slot it empties leaves no gap.
local sword = stub.bankTabs[0][1].items[4]
GetCVarBool = (function(o) return function(n) if n == "bankConfirmTabCleanUp" then return false end return o(n) end end)(GetCVarBool)
f.psSort:Click()
stub.bankTabs[0][1].items[4] = nil
stub.fire("BAG_UPDATE", 6)
stub.advance(0.05)
assert(well(6, 4).psCat == "empty", "Clean up left a gap in the bank")
stub.advance(1.2)
stub.bankTabs[0][1].items[4] = sword
stub.fire("BAG_UPDATE", 6)
stub.advance(0.05)
-- The setting (the menu's "Sort into categories", the bags' too) switches the bank back to the grid, and again.
f.psMenu:Click() -- the menu opens with its item
Polestar.Widgets.HideMenu()
PolestarUIDB.bags.view = "grid"
PolestarUI.BagsRefresh()
assert(not heads.weapon:IsShown() and well(6, 7):IsShown() and well(6, 1):GetAlpha() == 1, "the grid did not come back")
PolestarUIDB.bags.view = "categories"
PolestarUI.BagsRefresh()
assert(heads.weapon:IsShown(), "categories did not come back")
-- The free entry's tooltip stays its own under the secure overlay.
local entry
for _, w in ipairs({ f.psGrid:GetChildren() }) do if w.psFreeShown then entry = w end end
stub.RunScript(entry, "OnEnter")
stub.RunScript(PolestarUIBankSlot, "OnEnter")
assert(GameTooltip.lines and GameTooltip.lines[1] == entry.psFreeCount .. " free", "the empty slot's tooltip over the free entry's")
stub.RunScript(PolestarUIBankSlot, "OnLeave")
stub.RunScript(entry, "OnLeave")
-- The free entry in the second bag, then that bag gone and the first full: its words go too.
local tabs, first = stub.bankTabs[0], stub.bankTabs[0][1].items
local full = {}
for i = 1, 28 do full[i] = first[i] or { 134400, 1, 20, false, "Linen Cloth" } end
tabs[1].items = full
stub.fire("BAG_CONTAINER_UPDATE")
for _, w in ipairs({ f.psGrid:GetChildren() }) do if w.psFreeShown then entry = w end end
assert(entry.psBag == 7 and entry.psFreeText:IsShown(), "no free entry in the second bag")
local second = table.remove(tabs, 2)
stub.fire("BAG_CONTAINER_UPDATE")
assert(not entry.psFreeText:IsShown() and not entry.psFreeShown, "the free words outlived their slot")
tabs[1].items, tabs[2] = first, second
stub.fire("BAG_CONTAINER_UPDATE")
-- A heading's click folds its group.
stub.RunScript(heads.armor, "OnMouseUp", "LeftButton")
assert(PolestarUIDB.bags.collapsed.armor and not well(6, 2):IsShown() and heads.armor:IsShown(), "Armor not folded")
assert(heads.armor.psCaret.psFolded and heads.armor.psCaret:GetTexture():find("chevron%-right"), "no right caret on a folded group")
assert(not heads.weapon.psCaret.psFolded and heads.weapon.psCaret:GetTexture():find("chevron%-down"), "no down caret on an open group")
