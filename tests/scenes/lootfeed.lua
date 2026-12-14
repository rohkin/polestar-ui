--@ title: Loot feed: an item, a stack, an epic, money and a skill-up
--@ roots: PolestarUILootFeed
--@ stubs: stub_lootfeed.lua
-- What the player loots slides in at the bottom right, newest at the bottom, in the Frames look: the item's icon in a well edged in its quality colour (from uncommon up), its name in that colour, x2 after a stack; money as coins in gold on the coin icon; a skill-up with its new rank and the skill's cap muted. The chat lines stay the game's (the feed only listens).
local F = PolestarUILootFeed
assert(not F:IsShown(), "shown with nothing looted")
stub.lootLine("You receive loot: " .. stub.lootLink(3307) .. ".")
stub.lootLine("You receive loot: " .. stub.lootLink(2589) .. "x2.")
stub.lootLine("You receive item: " .. stub.lootLink(873) .. ".")
stub.moneyLine("You loot 1 Silver, 24 Copper")
stub.skillLine("Your skill in Blacksmithing has increased to 96.")
assert(F:IsShown(), "not shown")
local rows = {}
for _, r in ipairs({ F:GetChildren() }) do if r:IsShown() then rows[#rows + 1] = r end end
assert(#rows == 5, "rows: " .. #rows)
local function y(r) return select(5, r:GetPoint(1)) end
table.sort(rows, function(a, b) return y(a) > y(b) end) -- top first: oldest
local function text(r) return r.Name:GetText() or "" end
assert(text(rows[1]):find("Barbaric Iron Gloves", 1, true) and text(rows[1]):find("|cff", 1, true), "uncommon not coloured: " .. text(rows[1]))
assert(rows[1].Count:GetText() == "", "a count on one item")
assert(text(rows[2]):find("Linen Cloth", 1, true) and rows[2].Count:GetText() == "x2", "stack: " .. tostring(rows[2].Count:GetText()))
assert(text(rows[3]):find("Staff of Jordan", 1, true), "epic")
assert(text(rows[4]):find("1s 24c", 1, true) or text(rows[4]):find("+ 1", 1, true), "money: " .. text(rows[4]))
assert(text(rows[5]) == "Blacksmithing" and rows[5].Count:GetText():find("^96 .*/ 150"), "skill: " .. tostring(rows[5].Count:GetText()))
assert(rows[5].Well.Icon:GetTexture() == 136241, "skill icon not the profession's")
assert(rows[4].Well.Icon:GetTexture() == 133786, "coin icon")
-- Right-aligned on the holder; the newest at its bottom.
local point, rel, relPoint, x, by = rows[5]:GetPoint(1)
assert(point == "BOTTOMRIGHT" and rel == F and relPoint == "BOTTOMRIGHT" and x == 0 and by == 0, "newest not at the bottom right")
assert(y(rows[4]) == 34, "rows not 30 high, 4 apart: " .. y(rows[4]))
-- Hover: the item's tooltip; clicks pass through.
stub.RunScript(rows[3], "OnEnter")
assert(GameTooltip.link == stub.lootLink(873), "no item tooltip")
stub.RunScript(rows[3], "OnLeave")
stub.assertNoErrors()
