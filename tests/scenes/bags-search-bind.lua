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
local C = PolestarUI.BagCategories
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
