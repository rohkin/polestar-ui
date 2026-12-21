--@ title: Move frames: the loot window and the loot feed show samples while moving
--@ roots: PolestarUILoot, PolestarUILootFeed
--@ stubs: stub_loot.lua, stub_lootfeed.lua, stub_movers.lua
-- Empty at rest, both would be blank boxes in Move frames: while the mode's boxes show (any door: /pui move, Polestar's own, Edit Mode), the loot window shows a sample (title, a coin row and two items) at its place, and the loot feed four still rows (an epic, a stack, money, a skill-up) at its size and place, with no timer and no animation. Locked, both go; the sample never closes the loot. Real loot opening meanwhile takes the window's place and stays after the lock. With "at the cursor" (lootUnderMouse) the loot window has no box, so no sample. A fight hides the mode's boxes, and the samples with them. Drawn: moving.
local ns, mv = PolestarUI, stub.movers
local L, F = PolestarUILoot, PolestarUILootFeed
local function rows(frame)
	local n = 0
	for _, r in ipairs({ frame:GetChildren() }) do if r:IsShown() and r.data then n = n + 1 end end
	return n
end
assert(not L:IsShown() and not F:IsShown(), "shown at rest")
-- Opened, then locked: gone, the loot never closed.
SlashCmdList.POLESTARUI("move")
assert(ns.Moving() and mv.refreshes == 1, "the mode's boxes not followed or not refitted")
assert(L:IsShown() and L.Title:GetText() == "Loot" and L.psRows[3]:IsShown() and not L.psRows[4], "no loot sample")
assert(L.psRows[2].Name:GetText() == "Worn Shortsword", "sample row")
assert(F:IsShown() and rows(F) == 4, "feed samples: " .. rows(F))
stub.advance(10)
assert(rows(F) == 4, "samples timed out")
SlashCmdList.POLESTARUI("lock")
assert(not ns.Moving() and not L:IsShown() and not F:IsShown(), "samples left after the lock")
assert(stub.lootClosed == 0, "the sample closed the loot")
-- Real loot opening while moving takes the window and stays after the lock; real loot in the feed too.
SlashCmdList.POLESTARUI("move")
stub.openLoot()
assert(L.psRows[4]:IsShown() and L.psRows[4].Name:GetText() == "Cloak of the Fallen", "real loot not shown over the sample")
stub.lootLine("You receive loot: " .. stub.lootLink(3307) .. ".")
assert(rows(F) == 5, "real loot row")
SlashCmdList.POLESTARUI("lock")
assert(L:IsShown() and rows(F) == 1, "the lock hid real loot")
stub.advance(10)
-- The game closes the loot while moving: the sample comes back.
SlashCmdList.POLESTARUI("move")
stub.fire("LOOT_CLOSED")
assert(L:IsShown() and not L.psRows[4]:IsShown() and stub.lootClosed == 0, "no sample after the real loot closed")
-- A fight pauses the mode (its root hides): the samples go, and come back after.
PolestarMovers:Hide()
assert(not L:IsShown() and not F:IsShown(), "samples in the fight")
PolestarMovers:Show()
assert(L:IsShown() and rows(F) == 4, "samples not back after the fight")
SlashCmdList.POLESTARUI("lock")
-- At the cursor: no box, no sample.
stub.cvars.lootUnderMouse = "1"
SlashCmdList.POLESTARUI("move")
assert(not L:IsShown() and rows(F) == 4, "a loot sample at the cursor")
SlashCmdList.POLESTARUI("lock")
stub.cvars.lootUnderMouse = nil
-- Polestar's layer hidden: the root's Show/Hide run no scripts, so the unlock and the lock say it themselves.
PolestarUIParent:Hide()
SlashCmdList.POLESTARUI("move")
assert(ns.Moving() and L:IsShown(), "no samples under a hidden layer")
SlashCmdList.POLESTARUI("lock")
assert(not ns.Moving() and not L:IsShown() and not F:IsShown(), "samples left after a lock under a hidden layer")
PolestarUIParent:Show()
SlashCmdList.POLESTARUI("move")
assert(L:IsShown() and rows(F) == 4 and stub.lootClosed == 0, "drawn state")
stub.assertNoErrors()
