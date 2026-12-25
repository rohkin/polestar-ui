--@ title: Setup: carried on after a reload (the game settings step)
--@ roots: PolestarUISetup
--@ saved: PolestarUIDB = { modules = {}, setupSeen = 2, setupStep = 2, layoutPreset = "caster" }
-- A layout picked in the setup reloads with PolestarUIDB.setupStep = 2: the next login opens it there (4 s on,
-- as a first run), the layout step checked, the step taken (closed now, it does not come back unasked).
-- The game settings step: one line per option this client has, and Apply.
for _, k in ipairs({ "lockActionBars", "ActionButtonUseKeyDown", "countdownForCooldowns", "UberTooltips", "instantQuestText", "chatMouseScroll" }) do
	stub.cvars[k] = "0"
end
stub.advance(3)
assert(not (PolestarUISetup and PolestarUISetup:IsShown()), "opened before its delay")
stub.advance(2)
local f = PolestarUISetup
assert(f and f:IsShown() and f.psStep == 2 and f.Title:GetText() == "Game settings", "not carried on at step 2")
assert(PolestarUIDB.setupStep == nil, "the step not taken")
assert(f.tabButtons[1].psNavIcon:IsShown() and not f.tabButtons[2].psNavIcon:IsShown(), "layout step not checked")
stub.RunScript(f.psGameSettings, "OnClick")
assert(stub.cvars.lockActionBars == "1" and f.tabButtons[2].psNavIcon:IsShown(), "Apply did not set, or not checked")
stub.assertNoErrors()
--@ panel
--@ roots: PolestarUISetup
--@ stubs: stub_chat.lua
--@ saved: PolestarUIDB = { modules = {}, setupSeen = 2 }
-- The chat step: Polestar's chat and loot feed, and the loot window offer. Making it asks first, then stores
-- the step after Chat (4, Windows) before the reload.
local ns = PolestarUI
stub.advance(6)
assert(not (PolestarUISetup and PolestarUISetup:IsShown()), "opened on a finished setup")
ns.ShowSetup(3)
local f = PolestarUISetup
local pg = f.psPages[3]
assert(f.psStep == 3 and f.psSwitch.chat:GetParent() == pg and f.psSwitch.lootfeed:GetParent() == pg and f.psSwitch.unitframes:GetParent() ~= pg, "chat step switches")
local asked, modal = nil, Polestar.Widgets.Modal
Polestar.Widgets.Modal = function(spec) asked = spec end
stub.RunScript(f.psLootChat, "OnClick")
Polestar.Widgets.Modal = modal
assert(asked and asked.title == "Make a loot window?" and not stub.reloaded, "no question first")
asked.onAccept()
assert(stub.reloaded and PolestarUIDB.setupStep == 4, "not stored before the reload: " .. tostring(PolestarUIDB.setupStep))
stub.assertNoErrors()
--@ panel
--@ roots: PolestarUISetup
--@ saved: PolestarUIDB = { modules = {}, setupSeen = 2, setupStep = 4 }
-- After the loot window's reload: the Windows step, the three before it checked.
stub.advance(5)
local f = PolestarUISetup
assert(f and f:IsShown() and f.psStep == 4 and f.Title:GetText() == "Windows", "not carried on at Windows")
for i = 1, 3 do assert(f.tabButtons[i].psNavIcon:IsShown(), "step " .. i .. " not checked") end
assert(f.psSwitch.spellbook:GetParent() == f.psPages[4] and f.psSwitch.chat:GetParent() ~= f.psPages[4], "windows step switches")
stub.assertNoErrors()
