--@ title: Unit frames: party members out of range
--@ roots: PolestarUIPartyFrame1, PolestarUIPartyFrame2
--@ saved: PolestarUIDB = { hudFade = false, unitPlacement = { party = "editmode" } }
stub.units.party1 = { name = "Paxton", level = 25, class = "PRIEST", player = true, health = 1500, max = 1800, power = 2000, powerMax = 3000, reaction = 5 }
stub.units.party2 = { name = "Aria", level = 24, class = "MAGE", player = true, health = 1400, max = 1400, reaction = 5, far = true }
stub.updateParty()
stub.fire("GROUP_ROSTER_UPDATE")
stub.unitWatch()
stub.advance(0.1)
local P1, P2 = PolestarUIPartyFrame1, PolestarUIPartyFrame2
assert(P1:GetAlpha() == 1, "in range: full alpha " .. P1:GetAlpha())
assert(P2:GetAlpha() == 0.45, "out of range: 45% alpha " .. P2:GetAlpha())
-- In a fight the flag is secret: SetAlphaFromBoolean takes it unread.
stub.inCombat = true
stub.units.party1.far = true
stub.fire("UNIT_IN_RANGE_UPDATE", "party1", stub.secret(false))
assert(P1.alphaFromBoolean and P1:GetAlpha() == 0.45, "secret range: 45% alpha " .. P1:GetAlpha())
stub.units.party2.far = nil
stub.fire("UNIT_IN_RANGE_UPDATE", "party2", stub.secret(true))
assert(P2:GetAlpha() == 1, "back in range: full alpha")
stub.inCombat = false
-- The setting off: every member at full alpha.
PolestarUI.modules.unitframes.SetOption("range", false)
assert(P1:GetAlpha() == 1, "setting off: full alpha")
PolestarUI.modules.unitframes.SetOption("range", true)
assert(P1:GetAlpha() == 0.45, "setting on again: faded")
stub.assertNoErrors()
