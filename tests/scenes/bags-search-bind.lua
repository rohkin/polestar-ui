--@ title: Bags: search binding and groups
--@ roots: PolestarUIBags
--@ stubs: stub_bags.lua
--@ saved: PolestarUIDB = { bags = { view = "categories" } }
-- The bags' search takes binding words (boe, bop, bou, soulbound, boa/account) read from the client's item info (bindType) and the slot's isBound, and ( ) to group: "(boe | bop) & armor". The old syntax reads as before (and binds tighter than or, a space is and); an unclosed ( closes at the end, a stray ) is dropped. In combat a secret item (ID, link) is left as it was. Shown last: "(boe | bop) & #armor" (the BoE chest and the bound BoP helm lit).
stub.items = {
	[200] = { 4, "INVTYPE_CHEST", 40, 2 },  -- armor, binds when equipped, not yet bound
	[201] = { 4, "INVTYPE_HEAD", 41, 1 },   -- armor, binds when picked up (so bound)
	[202] = { 4, "INVTYPE_HAND", 42, 2 },   -- binds when equipped, equipped once: bound
	[203] = { 4, "INVTYPE_LEGS", 43, 7 },   -- account bound
	[204] = { 2, "INVTYPE_WEAPON", 44, 2 }, -- a weapon, binds when equipped
	[205] = { 7 },                          -- cloth, no binding
}
stub.bags = {
	[0] = { { 132627, 3, 1, false, { id = 200, name = "Chest" } }, { 132628, 3, 1, false, { id = 201, name = "Helm", bound = true } },
		{ 132629, 3, 1, false, { id = 202, name = "Gloves", bound = true } }, { 132630, 3, 1, false, { id = 203, name = "Legs", bound = true } },
		{ 135274, 3, 1, false, { id = 204, name = "Sword" } }, { 132889, 1, 20, false, { id = 205, name = "Linen Cloth" } } },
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
stub.fire("BAG_UPDATE_DELAYED")
stub.pressKey("B")
local f = PolestarUIBags
-- A binding rule asks for an item not loaded yet, once; loaded, its bag is grouped again.
local C, cold, asks = PolestarUI.BagCategories, true, 0
local info = C_Item.GetItemInfo
C_Item.GetItemInfo = function(item, ...) if item == 206 and cold then return end return info(item, ...) end
C_Item.IsItemDataCachedByID = function(id) return id ~= 206 or not cold end
C_Item.RequestLoadItemDataByID = function() asks = asks + 1 end
stub.items[206] = { 4, "INVTYPE_WAIST", 45, 2 }
stub.bags[1][1] = { 132492, 3, 1, false, { id = 206, name = "Belt" } }
local boe = C.Add("BoE", "boe")
PolestarUI.BagsRethink()
local belt
for i = 1, 200 do local w = _G["PolestarUIBagsItem" .. i]; if w and w.psBag == 1 and w.psSlot == 1 then belt = w end end
assert(belt.psCat == "armor" and asks == 1, "an item not loaded: " .. tostring(belt.psCat) .. ", asked " .. asks)
PolestarUI.BagsRethink()
assert(asks == 1, "asked again")
cold = false
stub.fire("ITEM_DATA_LOAD_RESULT", 206, true)
stub.advance(0.05)
assert(belt.psCat == boe, "loaded, yet not grouped again: " .. tostring(belt.psCat))
C.Remove(boe)
stub.items[206], stub.bags[1][1] = nil, nil
f:Hide()
PolestarUI.BagsRethink()
stub.pressKey("B")
-- The groups changed mid-fight, then bag events: after it a recent item is grouped again too.
stub.items[120] = { 15 }
stub.bags[0][7] = { 133784, 1, 1, false, { id = 120, name = "Fang" } }
stub.newItems["0:7"] = true
stub.fire("BAG_UPDATE", 0)
stub.fire("BAG_UPDATE_DELAYED")
assert(well(7).psCat == "recent", "not recent: " .. tostring(well(7).psCat))
stub.inCombat = true
local k = C.Add("Fangs", "fang")
PolestarUI.BagsRethink()
stub.fire("BAG_UPDATE_DELAYED")
stub.inCombat = false
stub.fire("PLAYER_REGEN_ENABLED")
assert(well(7).psCat == k, "a bag event dropped the groups' change: " .. tostring(well(7).psCat))
C.Remove(k)
stub.bags[0][7], stub.newItems["0:7"] = nil, nil
stub.fire("BAG_UPDATE", 0)
stub.fire("BAG_UPDATE_DELAYED")
f:Hide()
stub.pressKey("B")
-- A bank bag's change is the Bank's: never read here.
local slots, bank = C_Container.GetContainerNumSlots, 0
C_Container.GetContainerNumSlots = function(bag) if bag > 5 then bank = bank + 1 end return slots(bag) end
stub.fire("BAG_UPDATE", 6)
stub.fire("BAG_UPDATE_DELAYED")
C_Container.GetContainerNumSlots = slots
assert(bank == 0, "a bank bag grouped with the player's")
local function search(text)
	f.Search:SetText(text)
	stub.RunScript(f.Search, "OnTextChanged", true)
end
local function lit()
	local out = {}
	for slot = 1, 6 do if well(slot):GetAlpha() == 1 then out[#out + 1] = slot end end
	return table.concat(out, ",")
end
local cases = {
	{ "boe", "1,5" },
	{ "bop", "2" },
	{ "soulbound", "2,3" },
	{ "account", "4" },
	{ "boa", "4" },
	{ "!boe & #armor", "2,3,4" },
	{ "boe armor", "1" },
	{ "boe | bop", "1,2,5" },
	{ "(boe | bop) & #armor", "1,2" },
	{ "!(boe | bop) & #armor", "3,4" },
	{ "boe & (#weapon | #armor)", "1,5" },
	{ "#armor & (boe", "1" },        -- an unclosed ( closes at the end
	{ "boe) | bop", "1,2,5" },       -- a stray ) is dropped
	{ "((boe))", "1,5" },
	{ "#armor | boe & sword", "1,2,3,4,5" }, -- and binds tighter than or
}
for _, c in ipairs(cases) do
	search(c[1])
	assert(stub.search == "", c[1] .. ": the client's search left on")
	assert(lit() == c[2], ("%s: lit %s, not %s"):format(c[1], lit(), c[2]))
end
-- The parser alone, on made facts.
local function m(q, facts) return C.Compile(q)(facts) end
assert(C.Compile("") == nil and C.Compile("()") == nil and C.Compile("& |") == nil, "an empty query compiled")
assert(m("a|b&c", { name = "a", kind = "" }) == true and m("(a|b)&c", { name = "a", kind = "" }) == false, "grouping")
assert(m("!(a|b)", { name = "c", kind = "" }) == true and m("!!a", { name = "a", kind = "" }) == true, "negation")
assert(C.IsQuery("boe") and C.IsQuery("(x)") and not C.IsQuery("linen"), "which texts are ours")
-- Combat: a secret item is left as it was (its facts are secret: nothing to test).
local before = lit()
stub.inCombat, stub.secretItems = true, true
stub.fire("BAG_UPDATE_DELAYED")
search("boe")
assert(lit() == before, "a secret item re-judged in combat: " .. lit())
stub.inCombat, stub.secretItems = false, false
search("(boe | bop) & #armor")
assert(lit() == "1,2", "BoE or BoP armor: " .. lit())
stub.assertNoErrors()
