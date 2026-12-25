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
--@ saved: PolestarUIDB = { modules = {}, setupSeen = 1 }
-- Polestar's Welcome up (a stand-in Welcome.Busy): waits for WELCOME_CLOSED. An account that saw an older
-- version of the setup is due again; left open (a reload before a close or Finish), it stays due.
local busy = true
Polestar.UI = { Welcome = { Busy = function() return busy end } }
stub.advance(5)
assert(not (PolestarUISetup and PolestarUISetup:IsShown()), "opened over the Welcome")
busy = false
Polestar.Fire("WELCOME_CLOSED")
assert(PolestarUISetup and PolestarUISetup:IsShown(), "not opened after the Welcome")
assert(PolestarUIDB.setupSeen == 1, "opening alone marked it, so a reload would lose it")
Polestar.UI = nil
stub.assertNoErrors()
--@ panel
--@ roots: PolestarUISetup
--@ saved: PolestarUIDB = { modules = {}, setupSeen = 2, setupStep = 5 }
-- A setup a reload interrupted waits the same way: in combat it carries on once the fight ends, at its step.
stub.inCombat = true
stub.advance(5)
assert(not (PolestarUISetup and PolestarUISetup:IsShown()), "carried on in combat")
stub.inCombat = false
stub.fire("PLAYER_REGEN_ENABLED")
assert(PolestarUISetup and PolestarUISetup:IsShown() and PolestarUISetup.psStep == 5, "not carried on at step 5 after combat")
stub.assertNoErrors()
