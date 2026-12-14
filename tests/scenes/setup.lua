--@ title: Setup: the first-run page
--@ roots: PolestarUISetup
-- A first install (no saved data): the setup page opens once, 4 s after login.
local ns = PolestarUI
assert(PolestarUIDB.setupSeen == 0, "a fresh install not due")
stub.advance(3)
assert(not (PolestarUISetup and PolestarUISetup:IsShown()), "opened before its delay")
stub.advance(2)
assert(PolestarUISetup and PolestarUISetup:IsShown(), "not opened on a fresh install")
assert(PolestarUIDB.setupSeen == 1, "opening did not mark it seen")
assert(PolestarUISetup.footerButtons.right[1].Label:GetText() == "Done", "footer not Done")
stub.assertNoErrors()
--@ panel
--@ roots: PolestarUISetup
-- A switch saves the choice with no chat line; switching off a reloadOff window that started (Merchant) turns Done into Reload; closing keeps it seen.
local ns = PolestarUI
local said = {}
print = function(m) said[#said + 1] = m end
stub.advance(5)
local f = PolestarUISetup
stub.RunScript(f.psSwitch.spellbook, "OnClick")
assert(PolestarUIDB.modules.spellbook == false and not ns.Enabled("spellbook"), "spellbook not saved off")
assert(#said == 0, "a chat line: " .. tostring(said[1]))
assert(f.footerButtons.right[1].Label:GetText() == "Done", "Reload for a live switch")
stub.RunScript(f.psSwitch.merchant, "OnClick")
assert(PolestarUIDB.modules.merchant == false and #said == 0, "merchant not off, or said so")
assert(f.footerButtons.right[1].Label:GetText() == "Reload", "footer not Reload")
f:Hide()
assert(PolestarUIDB.setupSeen == 1, "closing lost seen")
f:Show()
stub.assertNoErrors()
--@ panel
--@ roots: PolestarUISetup
--@ saved: PolestarUIDB = { modules = {} }
-- An account from before the setup page: never opened unasked; /pui setup opens it.
stub.advance(6)
assert(PolestarUIDB.setupSeen == 1, "an old account due")
assert(not (PolestarUISetup and PolestarUISetup:IsShown()), "opened on an old account")
SlashCmdList.POLESTARUI("setup")
assert(PolestarUISetup:IsShown(), "/pui setup did not open it")
stub.assertNoErrors()
