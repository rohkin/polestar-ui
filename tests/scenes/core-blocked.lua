--@ title: Core: a blocked call reported once
--@ roots: PolestarUI
-- ADDON_ACTION_BLOCKED / FORBIDDEN naming us: one chat line naming the function, once per function a session; another addon's: none.
local said = {}
print = function(m) said[#said + 1] = m end
stub.fire("ADDON_ACTION_BLOCKED", "PolestarUI", "SetPassThroughButtons()")
stub.fire("ADDON_ACTION_FORBIDDEN", "PolestarUI", "SetPassThroughButtons()")
stub.fire("ADDON_ACTION_FORBIDDEN", "PolestarUI", "UseToy()")
stub.fire("ADDON_ACTION_BLOCKED", "OtherAddon", "CastSpellByName()")
assert(#said == 2, "not one line per function: " .. #said)
assert(said[1]:find("SetPassThroughButtons%(%)") and said[2]:find("UseToy%(%)"), "the line does not name the function")
stub.assertNoErrors()
