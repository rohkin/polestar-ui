--@ title: Core: calls queued until the fight ends
--@ roots: PolestarUI
-- ns.AfterCombat: runs now out of combat; in combat queued, a key replacing its earlier call in place, run in order on PLAYER_REGEN_ENABLED, once.
local ns, ran = PolestarUI, {}
ns.AfterCombat(function() ran[#ran + 1] = "now" end)
assert(ran[1] == "now", "not run at once out of combat")
ran = {}
stub.inCombat = true
ns.AfterCombat(function() ran[#ran + 1] = "a1" end, "a")
ns.AfterCombat(function() ran[#ran + 1] = "plain" end)
ns.AfterCombat(function() ran[#ran + 1] = "a2" end, "a")
ns.AfterCombat(function() error("boom") end)
ns.AfterCombat(function() ran[#ran + 1] = "last" end)
assert(#ran == 0, "ran in combat")
stub.inCombat = false
stub.fire("PLAYER_REGEN_ENABLED")
assert(table.concat(ran, ",") == "a2,plain,last", "wrong order or replace: " .. table.concat(ran, ","))
assert(#stub.errors == 1, "an error stopped the queue or was swallowed")
stub.errors = {}
stub.fire("PLAYER_REGEN_ENABLED")
assert(#ran == 3, "ran twice")
stub.assertNoErrors()
