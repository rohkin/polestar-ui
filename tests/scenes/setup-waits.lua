--@ title: Setup: waits for combat and Polestar's Welcome
--@ roots: PolestarUISetup
-- In combat when due: stays closed until the fight ends.
stub.inCombat = true
stub.advance(5)
assert(not (PolestarUISetup and PolestarUISetup:IsShown()), "opened in combat")
stub.inCombat = false
stub.fire("PLAYER_REGEN_ENABLED")
assert(PolestarUISetup and PolestarUISetup:IsShown(), "not opened after combat")
stub.assertNoErrors()
--@ panel
--@ roots: PolestarUISetup
-- Polestar's Welcome up (a stand-in Welcome.Busy): waits for WELCOME_CLOSED.
local busy = true
Polestar.UI = { Welcome = { Busy = function() return busy end } }
stub.advance(5)
assert(not (PolestarUISetup and PolestarUISetup:IsShown()), "opened over the Welcome")
busy = false
Polestar.Fire("WELCOME_CLOSED")
assert(PolestarUISetup and PolestarUISetup:IsShown(), "not opened after the Welcome")
Polestar.UI = nil
stub.assertNoErrors()
