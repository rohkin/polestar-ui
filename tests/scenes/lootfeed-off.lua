--@ title: Loot feed: off and on again, live
--@ roots: PolestarUILootFeed
--@ stubs: stub_lootfeed.lua
--@ saved: Polestar.Movers = { Register = function(s) stub.lootMover = s; return true end }
-- Switched off (/pui lootfeed off), the shown rows go and loot is only in chat; switched on again it shows the next loot at once, no /reload. Its place is Polestar's Move frames': the feed's box there, saved per Edit Mode layout (PolestarUIDB.places, ns.Place) as a point off the screen's bottom right. Drawn: on again, growing down on the left side (options), two rows.
-- Polestar's movers (absent in the preview): a stand-in, set before login, records the registration.
local F = PolestarUILootFeed
local spec = stub.lootMover
assert(spec and spec.key == "PolestarUILootFeed" and spec.label == "Loot feed" and spec.frame() == F, "no mover")
assert(spec.enabled() and select(2, spec.size()) == 6 * 34 - 4, "mover box")
local point, relPoint, x, y = spec.get()
assert(point == "BOTTOMRIGHT" and relPoint == "BOTTOMRIGHT" and x == -40 and y == 200, "default place")
spec.set("BOTTOMRIGHT", "BOTTOMRIGHT", -300, 420)
local _, _, px, py = PolestarUI.Placed("PolestarUILootFeed")
assert(px == -300 and py == 420 and select(4, F:GetPoint(1)) == -300, "set not saved or applied")
spec.reset()
assert(PolestarUI.Placed("PolestarUILootFeed") == nil and select(4, F:GetPoint(1)) == -40, "reset")
stub.lootLine("You receive loot: " .. stub.lootLink(3307) .. ".")
assert(F:IsShown(), "not shown")
PolestarUI.Switch("lootfeed", false)
assert(not F:IsShown() and not spec.enabled(), "still shown off, or its mover box")
stub.lootLine("You receive loot: " .. stub.lootLink(873) .. ".")
stub.moneyLine("You loot 3 Copper")
assert(not F:IsShown(), "listening while off")
PolestarUI.Switch("lootfeed", true)
stub.lootLine("You receive loot: " .. stub.lootLink(9887) .. ".")
assert(F:IsShown(), "not back on")
local n = 0
for _, r in ipairs({ F:GetChildren() }) do if r:IsShown() then n = n + 1 end end
assert(n == 1, "rows: " .. n)
-- Grow down, on the left: the newest at the top left, older below.
local M = PolestarUI.modules.lootfeed
M.SetOption("growDown", true)
M.SetOption("left", true)
stub.lootLine("You receive loot: " .. stub.lootLink(2589) .. "x4.")
local newest, older
for _, r in ipairs({ F:GetChildren() }) do
	if r:IsShown() then if r.data.name == "Linen Cloth" then newest = r else older = r end end
end
local a, rel, b, _, ny = newest:GetPoint(1)
assert(a == "TOPLEFT" and rel == F and b == "TOPLEFT" and ny == 0 and select(5, older:GetPoint(1)) == -34, "not grown down on the left")
