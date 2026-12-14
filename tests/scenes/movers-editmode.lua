--@ title: Move frames: with the game's Edit Mode, /pui move, and not in combat
--@ roots: PolestarUILootFeed
--@ stubs: stub_lootfeed.lua, stub_movers.lua
-- The game's Edit Mode neither opens nor closes Move frames. In combat /pui move says no and nothing waits for a deferred place.
local ns, mv = PolestarUI, stub.movers
-- Edit Mode and Move frames are not linked: neither opens or closes the other.
stub.enterEditMode()
assert(not mv.open and mv.unlocks == 0, "Edit Mode opened Move frames")
SlashCmdList.POLESTARUI("move")
assert(mv.open and mv.unlocks == 1, "/pui move")
stub.exitEditMode()
assert(mv.open, "Edit Mode's close locked Move frames")
SlashCmdList.POLESTARUI("lock")
assert(not mv.open, "/pui lock")
-- In combat: refused, said once.
local lines, print0 = {}, print
print = function(m) lines[#lines + 1] = tostring(m) end
stub.inCombat = true
SlashCmdList.POLESTARUI("move")
assert(not mv.open and #lines == 1 and lines[1]:find("Not in combat", 1, true), "/pui move in combat")
stub.inCombat = false
SlashCmdList.POLESTARUI("help")
local listed
for _, l in ipairs(lines) do if l:find("/pui move", 1, true) then listed = true end end
print = print0
assert(listed, "/pui help does not list /pui move")
stub.lootLine("You receive loot: " .. stub.lootLink(3307) .. ".")
