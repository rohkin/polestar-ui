--@ title: Loot feed: money at once from the loot window, never counted twice
--@ roots: PolestarUILootFeed
--@ stubs: stub_loot.lua, stub_lootfeed.lua
-- With the loot window open (and for 2 s after it closes) money shows the moment it lands (PLAYER_MONEY); the chat line that follows adds only what that missed (a group split), in either order. Money that comes outside the loot window (a vendor, the mail) shows only from its chat line, which those never send. Drawn: 5s 30c, the coins looted and the split's remainder.
local F = PolestarUILootFeed
local function money()
	for _, r in ipairs({ F:GetChildren() }) do
		if r:IsShown() and r.data and r.data.kind == "money" then return r.data.copper end
	end
end
-- Outside the loot window: nothing.
stub.gainMoney(5000)
assert(money() == nil, "a vendor sale showed")
-- Looting: at once, then the chat line is matched.
stub.fire("LOOT_OPENED")
stub.gainMoney(124)
assert(money() == 124, "money not shown at once")
stub.moneyLine("You loot 1 Silver, 24 Copper")
assert(money() == 124, "counted twice: " .. tostring(money()))
-- A split line bigger than the gain: only the rest is added.
stub.gainMoney(200)
stub.moneyLine("Your share of the loot is 4 Silver, 6 Copper.")
assert(money() == 530, "split: " .. tostring(money()))
stub.fire("LOOT_CLOSED")
stub.advance(6)
assert(money() == nil, "row outlived its time")
-- Chat first, then the money; and money just after the window closed.
stub.fire("LOOT_OPENED")
stub.moneyLine("You loot 5 Copper")
stub.gainMoney(5)
assert(money() == 5, "chat-first counted twice: " .. tostring(money()))
stub.fire("LOOT_CLOSED")
stub.advance(1)
stub.gainMoney(7)
assert(money() == 12, "money just after the close: " .. tostring(money()))
stub.advance(6)
-- Under combat too (nothing protected); drawn: the first case again.
stub.inCombat = true
stub.fire("LOOT_OPENED")
stub.gainMoney(124)
stub.moneyLine("You loot 1 Silver, 24 Copper")
stub.gainMoney(200)
stub.moneyLine("Your share of the loot is 4 Silver, 6 Copper.")
assert(money() == 530, "in combat: " .. tostring(money()))
stub.inCombat = false
stub.assertNoErrors()
