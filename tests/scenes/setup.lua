--@ title: Setup: the first-run steps (the layout step)
--@ roots: PolestarUISetup
-- A first install (no saved data): the setup opens 4 s after login, at its first step. Six steps as top
-- tabs; Next and Back walk them, a step left with Next is checked. The layout step: each layout a choice with
-- its wireframe, its name and a Use button, what it gives in its tooltip; the one for the class and specialization marked.
local ns = PolestarUI
assert(PolestarUIDB.setupSeen == 0, "a fresh install not due")
-- Polestar hidden (/polestar hide hides its layer, W.Shell's parent): the setup, opened by the addon, still shows.
Polestar.SetHidden(true)
stub.advance(3)
assert(not (PolestarUISetup and PolestarUISetup:IsShown()), "opened before its delay")
stub.advance(2)
local f = PolestarUISetup
assert(f and f:IsShown(), "not opened on a fresh install")
assert(PolestarUIDB.setupSeen == 0, "opening marked it seen")
-- A retry event while it is open leaves it as it is.
local shows = 0
f:HookScript("OnShow", function() shows = shows + 1 end)
local title = f.Title
stub.fire("PLAYER_REGEN_ENABLED")
assert(shows == 0 and f:IsShown() and title:GetText() == "Screen layout", "reopened while open")
assert(f:IsVisible() and f:GetParent() == UIParent, "not visible while Polestar is hidden")
assert(f:GetFrameStrata() == "HIGH", "lost its strata: " .. tostring(f:GetFrameStrata()))
local listed = false
for _, n in ipairs(UISpecialFrames) do listed = listed or n == "PolestarUISetup" end
assert(listed, "Escape does not close it while Polestar is hidden")
Polestar.SetHidden(false)
assert(f:IsVisible(), "hid as Polestar showed again")
local labels = {}
for i, t in ipairs(f.tabButtons) do if t:IsShown() then labels[#labels + 1] = t.Label:GetText() end end
assert(table.concat(labels, ",") == "1 Layout,2 Game settings,3 Chat,4 Windows,5 HUD,6 Finish", "tabs: " .. table.concat(labels, ","))
assert(f.psStep == 1 and f.Title:GetText() == "Screen layout", "not on the layout step")
assert(f.footerButtons.right[1].Label:GetText() == "Next" and not f.psBack, "first step: Next, no Back")
for _, l in ipairs(ns.LAYOUTS) do
	local c = f.psChoice[l.key]
	assert(c and c.name:GetText() == l.label and (c.tip or "") ~= "", "no choice or description for " .. l.key)
	-- Its thumbnail: the layout's own wireframe, the player's frame and the chat in it.
	local ids = {}
	for _, pc in ipairs(c.thumb.psPieces) do ids[pc.id] = true end
	assert(c.thumb.psKey == l.key and ids.PolestarUIPlayerFrame and ids["ChatFrame:"], "no wireframe for " .. l.key)
	assert((c.tag ~= nil) == (l.key == f.psSuggested) and c.button.psPrimary == (l.key == f.psSuggested), "suggested mark on " .. l.key)
end
assert(f.psKeepLayout, "no keep-my-layout choice")
-- Next: the game settings step, the layout step checked; Back returns.
stub.RunScript(f.psNext, "OnClick")
assert(f.psStep == 2 and f.Title:GetText() == "Game settings", "Next did not step on")
assert(f.tabButtons[1].psNavIcon:IsShown() and not f.tabButtons[2].psNavIcon:IsShown(), "layout step not checked")
assert(f.psBack and f.psBack.Label:GetText() == "Back", "no Back")
stub.RunScript(f.psBack, "OnClick")
assert(f.psStep == 1, "Back did not step back")
-- A tab jumps to its step; "Keep mine" goes on from the layout step.
stub.RunScript(f.tabButtons[5], "OnClick")
assert(f.psStep == 5 and f.Title:GetText() == "HUD", "tab did not jump")
stub.RunScript(f.tabButtons[1], "OnClick")
stub.RunScript(f.psKeepLayout, "OnClick")
assert(f.psStep == 2, "keep mine did not go on")
stub.RunScript(f.tabButtons[1], "OnClick")
stub.assertNoErrors()
--@ panel
--@ roots: PolestarUISetup
-- The last step: docking and a summary. A switch saves the choice with no chat line; switching off a reloadOff
-- window that started (Merchant) turns Finish into Finish and reload; Finish clears where to carry on.
local ns = PolestarUI
local said = {}
print = function(m) said[#said + 1] = m end
stub.advance(5)
local f = PolestarUISetup
stub.RunScript(f.tabButtons[4], "OnClick")
stub.RunScript(f.psSwitch.spellbook, "OnClick")
assert(PolestarUIDB.modules.spellbook == false and not ns.Enabled("spellbook"), "spellbook not saved off")
assert(#said == 0, "a chat line: " .. tostring(said[1]))
stub.RunScript(f.tabButtons[6], "OnClick")
assert(f.footerButtons.right[1].Label:GetText() == "Finish", "Finish for a live switch")
assert(not f.psReloadNote:IsShown(), "reload note with nothing to reload")
stub.RunScript(f.tabButtons[4], "OnClick")
stub.RunScript(f.psSwitch.merchant, "OnClick")
assert(PolestarUIDB.modules.merchant == false and #said == 0, "merchant not off, or said so")
stub.RunScript(f.psNext, "OnClick")
stub.RunScript(f.psNext, "OnClick")
assert(f.psStep == 6 and f.footerButtons.right[1].Label:GetText() == "Finish and reload", "footer not Finish and reload")
assert(f.psReloadNote:IsShown(), "no reload note")
assert(f.psSummary[1]:GetText() == "Screen layout: your own", "summary: " .. tostring(f.psSummary[1]:GetText()))
f:Hide()
assert(PolestarUIDB.setupSeen == ns.SETUP_VERSION, "closing did not mark it seen")
f:Show()
PolestarUIDB.setupSeen, PolestarUIDB.setupStep = 0, 3
assert(PolestarUIDB.setupSeen == 0, "marked before a close or Finish")
stub.RunScript(f.psNext, "OnClick")
assert(stub.reloaded and PolestarUIDB.setupStep == nil and PolestarUIDB.setupSeen == ns.SETUP_VERSION, "Finish did not reload, kept the step, or did not mark it")
stub.assertNoErrors()
--@ panel
--@ roots: PolestarUISetup
--@ saved: PolestarUIDB = { modules = {} }
-- An account from before the setup page: due once, as a fresh one. Closed, it counts as seen.
stub.advance(6)
assert(PolestarUISetup and PolestarUISetup:IsShown(), "not opened on an old account")
assert(PolestarUIDB.setupSeen == nil, "opening marked it seen")
PolestarUISetup:Hide()
assert(PolestarUIDB.setupSeen == PolestarUI.SETUP_VERSION, "closing did not mark it seen")
stub.fire("PLAYER_REGEN_ENABLED")
assert(not PolestarUISetup:IsShown(), "came back after closing")
SlashCmdList.POLESTARUI("setup")
assert(PolestarUISetup:IsShown() and PolestarUISetup.psStep == 1, "/pui setup did not open it at step 1")
-- Closed half way, /pui setup carries on there.
stub.RunScript(PolestarUISetup.psNext, "OnClick")
PolestarUISetup:Hide()
SlashCmdList.POLESTARUI("setup")
assert(PolestarUISetup.psStep == 2, "/pui setup did not carry on")
stub.RunScript(PolestarUISetup.psBack, "OnClick")
stub.assertNoErrors()
