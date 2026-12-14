--@ title: Bags: search syntax
--@ roots: PolestarUIBags
--@ stubs: stub_bags.lua
--@ saved: PolestarUIDB = { bags = { view = "categories" } }
-- The bags' search box takes our syntax (docs/windows/bags.md, "Search"): words search the item's name and kind, #word the kind and our keywords only (junk, quest, new, set, gear, weapon, armor, consumable...), q>rare compares the quality, ilvl>50 and ilvl20-30 the item level, ! negates, & (or a space) joins, | or ; is or. Our syntax dims with our own test and clears the client's search; plain words stay the client's search. Closing the window ends it. Shown last: "#gear & q>common" (the rare chest and the uncommon sword lit).
stub.items = {
	[100] = { 0 }, [101] = { 4, "INVTYPE_CHEST", 58 }, [102] = { 2, "INVTYPE_WEAPON", 5 }, [103] = { 7 }, [104] = { 2, "INVTYPE_WEAPON", 60 }, [105] = { 12 },
}
stub.bags = {
	[0] = { { 134830, 1, 5, false, { id = 100, name = "Heavy Linen Bandage" } }, { 132627, 3, 1, false, { id = 101, name = "Runed Chestguard" } },
		{ 135274, 0, 1, false, { id = 102, name = "Worn Shortsword" } }, { 132889, 1, 20, false, { id = 103, name = "Linen Cloth", match = true } },
		{ 135274, 2, 1, false, { id = 104, name = "Gleaming Sword" } }, { 134939, 1, 1, false, { id = 105, name = "Sealed Letter", quest = { isQuestItem = true } } } },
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
-- Lit slots (alpha 1) for a query, as a string of slot numbers.
local function lit()
	local out = {}
	for slot = 1, 6 do if well(slot):GetAlpha() == 1 then out[#out + 1] = slot end end
	return table.concat(out, ",")
end
local cases = {
	{ "q>common", "2,5" },
	{ "q:poor", "3" },
	{ "#weapon | #armor", "2,3,5" },
	{ "#gears", "2,3,5" },
	{ "ilvl50-59", "2" },
	{ "ilvl>=58", "2,5" },
	{ "sword & !#junk", "5" },
	{ "linen;letter", "1,4,6" },
	{ "#quest", "6" },
	{ "!#weapon & #consumable", "1" },
	{ "q>common sword", "5" },
}
for _, c in ipairs(cases) do
	search(c[1])
	assert(stub.search == "", c[1] .. ": the client's search left on")
	assert(lit() == c[2], ("%s: lit %s, not %s"):format(c[1], lit(), c[2]))
end
-- Plain words: the client's search (its isFiltered).
search("linen")
assert(stub.search == "linen" and lit() == "4", "plain words not the client's: " .. tostring(stub.search) .. " lit " .. lit())
-- Closing ends ours.
search("q>rare")
f:Hide()
assert(f.Search:GetText() == "", "the search kept past a close")
stub.pressKey("B")
assert(lit() == "1,2,3,4,5,6", "a close left slots dimmed: " .. lit())
search("#gear & q>common")
assert(lit() == "2,5", "gear above common: " .. lit())
stub.assertNoErrors()
