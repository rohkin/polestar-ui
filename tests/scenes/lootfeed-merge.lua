--@ title: Loot feed: merged rows, the limit, the filter and the timers
--@ roots: PolestarUILootFeed
--@ stubs: stub_lootfeed.lua
-- The same item again while its row shows adds to it (x3, its timer restarted); money sums on one row; a second skill-up of the same skill updates its row. Someone else's loot and an item under the lowest quality never show. Past six rows the oldest leaves. Each row leaves 5 s after its last loot; the mouse over a row holds them all, and they stay at least 1.5 s after it leaves. Drawn: Silk Cloth x3, the summed money, Blacksmithing at 97.
local F = PolestarUILootFeed
local M = PolestarUI.modules.lootfeed
local function shown()
	local out = {}
	for _, r in ipairs({ F:GetChildren() }) do if r:IsShown() then out[#out + 1] = r end end
	table.sort(out, function(a, b) return select(5, a:GetPoint(1)) > select(5, b:GetPoint(1)) end)
	return out
end
local function named(s)
	for _, r in ipairs(shown()) do if (r.Name:GetText() or ""):find(s, 1, true) then return r end end
end

-- Merges.
stub.lootLine("You receive loot: " .. stub.lootLink(4306) .. ".")
stub.advance(3)
stub.lootLine("You receive loot: " .. stub.lootLink(4306) .. "x2.")
assert(#shown() == 1 and named("Silk Cloth").Count:GetText() == "x3", "not merged")
stub.advance(3) -- 6 s after the first loot, 3 after the last: still shown
assert(named("Silk Cloth"), "the merge did not restart the timer")
stub.moneyLine("You loot 1 Silver, 24 Copper")
stub.moneyLine("Your share of the loot is 2 Silver, 1 Copper.")
assert(named("3s 25c"), "money not summed")
stub.skillLine("Your skill in Blacksmithing has increased to 96.")
stub.skillLine("Your skill in Blacksmithing has increased to 97.")
assert(#shown() == 3 and named("Blacksmithing").Count:GetText():find("^97"), "skill row not updated")
-- Ignored: another player's loot, a grey and a common item under the Uncommon filter.
stub.lootLine("Anduin receives loot: " .. stub.lootLink(873) .. ".")
M.SetOption("minQuality", 2)
stub.lootLine("You receive loot: " .. stub.lootLink(2934) .. ".")
stub.lootLine("You receive loot: " .. stub.lootLink(2589) .. ".")
assert(#shown() == 3, "a filtered line showed: " .. #shown())
-- An uncached item: shown from its link (quality from the link's colour).
stub.lootLine("You receive loot: " .. stub.lootLink(19019) .. ".")
assert(named("Thunderfury") and named("Thunderfury").data.quality == 5, "uncached item missing or its quality not read off the link")
M.SetOption("minQuality", nil)

-- The limit: seven more items, six rows at most, the oldest gone.
for _, id in ipairs({ 3307, 9887, 873, 2589, 2934, 3307 }) do stub.lootLine("You receive item: " .. stub.lootLink(id) .. ".") end
assert(#shown() == 6, "more than six rows: " .. #shown())
assert(not named("Silk Cloth"), "the oldest did not leave")

-- Everything leaves after its time.
stub.advance(5.1)
assert(#shown() == 0 and not F:IsShown(), "rows outlived their time")

-- Rows let go under the mouse run their OnLeave as they hide (the client's): no timer stays on a pooled row.
stub.lootLine("You receive loot: " .. stub.lootLink(4306) .. ".")
local old, over = named("Silk Cloth"), true
old:HookScript("OnHide", function(self) if over then stub.RunScript(self, "OnLeave") end end)
stub.RunScript(old, "OnEnter")
PolestarUI.Switch("lootfeed", false, true)
assert(not old:IsShown() and not old.timer, "a timer on a pooled row")
over = false
PolestarUI.Switch("lootfeed", true, true)

-- Hover holds every row; after the mouse leaves they stay at least 1.5 s.
stub.lootLine("You receive loot: " .. stub.lootLink(4306) .. "x3.")
stub.moneyLine("You loot 3 Silver, 25 Copper")
stub.skillLine("Your skill in Blacksmithing has increased to 97.")
local first = named("Silk Cloth")
stub.RunScript(first, "OnEnter")
stub.advance(8)
assert(#shown() == 3, "hover did not hold them")
stub.RunScript(first, "OnLeave")
stub.advance(1.4)
assert(#shown() == 3, "left before 1.5 s")
stub.advance(0.2)
assert(#shown() == 0, "still shown after the hold")

-- Drawn: a fresh set held under the mouse.
stub.lootLine("You receive loot: " .. stub.lootLink(4306) .. ".")
stub.lootLine("You receive loot: " .. stub.lootLink(4306) .. "x2.")
stub.moneyLine("You loot 1 Silver, 24 Copper")
stub.moneyLine("Your share of the loot is 2 Silver, 1 Copper.")
stub.skillLine("Your skill in Blacksmithing has increased to 96.")
stub.skillLine("Your skill in Blacksmithing has increased to 97.")
stub.assertNoErrors()
