--@ title: Setup: the screen layouts to start from
--@ roots: PolestarUISetup
--@ stubs: stub_movers.lua, stub_layouts.lua
-- The setup's first step has a choice per layout; one asks first, then stores the step after it to carry on at
-- (PolestarUIDB.setupStep = 2) and writes an account layout "Polestar: UI" off Modern, our places and sizes under its key, UI scale 0.65, and asks for the reload.
local ns = PolestarUI
stub.switchLayout(3)
stub.advance(5)
local f = PolestarUISetup
assert(f and f:IsShown(), "setup not open")
for _, k in ipairs({ "tank", "physical", "caster", "healer", "minimal" }) do assert(f.psLayout[k], "no button for " .. k) end
-- Game settings: only the CVars the client has, set at once (no reload).
stub.cvars.lockActionBars, stub.cvars.ActionButtonUseKeyDown = "0", "0"
stub.RunScript(f.psGameSettings, "OnClick")
assert(stub.cvars.lockActionBars == "1" and stub.cvars.ActionButtonUseKeyDown == "1" and stub.cvars.whisperMode == nil, "game settings")
assert(f.psLootChat, "no chat step")
local asked
Polestar.Widgets.Modal = function(spec) asked = spec end
stub.RunScript(f.psLayout.tank, "OnClick")
assert(asked and asked.title == "Use the Tank layout?", "no question first: " .. tostring(asked and asked.title))
assert(not stub.savedLayouts, "written before the answer")
asked.onAccept()
local info = stub.savedLayouts
assert(info and stub.reloaded, "not written, or no reload")
assert(PolestarUIDB.setupStep == 2, "the next step not stored before the reload: " .. tostring(PolestarUIDB.setupStep))
-- After the last account layout, before the character's, as the game's MakeNewLayout (the client keeps them so).
assert(#info.layouts == 3 and info.layouts[1].layoutName == "Raid" and info.layouts[3].layoutName == "Mine", "not between the account's and the character's layouts")
local l = info.layouts[2]
assert(l.layoutName == "Polestar: UI" and l.layoutType == 1, "not an account layout: " .. tostring(l.layoutType))
-- Index after the 2 presets: Raid (1), ours (2), Mine (3).
assert(info.activeLayout == 4 and stub.activeLayout == 4, "not made active: " .. tostring(stub.activeLayout))
local function sys(system, index)
	for _, s in ipairs(l.systems) do if s.system == system and s.systemIndex == index then return s end end
end
local main = sys(Enum.EditModeSystem.ActionBar, 1)
assert(main.anchorInfo.point == "BOTTOM" and main.anchorInfo.offsetY == 20 and not main.isInDefaultPosition, "main bar not placed")
local party = sys(Enum.EditModeSystem.UnitFrame, 4)
local raidStyle
for _, e in ipairs(party.settings) do if e.setting == Enum.EditModeUnitFrameSetting.UseRaidStylePartyFrames then raidStyle = e.value end end
assert(raidStyle == 0, "tank party raid-style")
-- The minimap in from the corner to the right inset the loot window, bag bar and loot feed share (32: Modern's 28, moved 4).
local mm = sys(Enum.EditModeSystem.Minimap, nil)
assert(not mm.isInDefaultPosition and mm.anchorInfo.point == "TOPRIGHT" and mm.anchorInfo.offsetX == -4, "minimap not on the right inset")
local placed = PolestarUIDB.places["Polestar: UI"]
assert(placed.PolestarUIPlayerFrame[1] == "CENTER" and placed.PolestarUIPlayerFrame[4] == -135, "player place")
assert(PolestarUIDB.unitSizes["Polestar: UI"].player[1] == 250, "player size")
-- The meter only in fights, swapped with the loot window (else at the bottom right corner).
assert(ns.modules.damagemeter.Option("visibility") == ns.modules.damagemeter.SWAP, "meter not swapping")
assert(ns.modules.damagemeter.Option("rows") == "lines" and ns.modules.damagemeter.Option("barHeight") == 20, "meter not in guide lines")
local chatSys, h = sys(Enum.EditModeSystem.ChatFrame, nil), {}
for _, e in ipairs(chatSys.settings or {}) do h[e.setting] = e.value end
assert(h[Enum.EditModeChatFrameSetting.HeightHundreds] == 2 and h[Enum.EditModeChatFrameSetting.HeightTensAndOnes] == 60, "chat not 260 high")
assert(placed.PolestarUIDamageMeter1[1] == "BOTTOMRIGHT" and placed.PolestarUIDamageMeter1[3] == -32 and placed.PolestarUIDamageMeter1[4] == 64, "meter place")
assert(PolestarUIDB.placesLayout == "Polestar: UI" and PolestarUIDB.layoutPreset == "tank", "layout key or preset not kept")
assert(stub.cvars.uiScale == "0.65" and stub.cvars.useUiScale == "1", "scale")
stub.assertNoErrors()
--@ panel
--@ roots: PolestarUISetup
--@ stubs: stub_movers.lua, stub_layouts.lua
-- Five account layouts: the preset goes to a character layout, its places under the character's key; with that full too, nothing is written.
local ns = PolestarUI
stub.layouts = { { layoutName = "Modern", layoutType = 0 }, { layoutName = "Classic", layoutType = 0 } }
for i = 1, 5 do stub.layouts[#stub.layouts + 1] = { layoutName = "A" .. i, layoutType = 1 } end
stub.switchLayout(3)
assert(ns.ApplyLayout("minimal"), "refused")
local l = stub.savedLayouts.layouts[6]
assert(l.layoutName == "Polestar: UI" and l.layoutType == 2, "not a character layout")
local key = ns.LayoutKey("Polestar: UI", 2)
assert(key ~= "Polestar: UI" and PolestarUIDB.places[key].PolestarUIPlayerFrame, "places not under the character's key")
assert(PolestarUIDB.unitSizes[key].target[2] == 26, "slim target")
-- Applying again reuses the same layout (no new one).
stub.layouts[#stub.layouts + 1] = { layoutName = "Polestar: UI", layoutType = 2 }
stub.savedLayouts = nil
assert(ns.ApplyLayout("physical") and #stub.savedLayouts.layouts == 6, "made a second one")
for i = 1, 5 do stub.layouts[#stub.layouts + 1] = { layoutName = "C" .. i, layoutType = 2 } end
for i = #stub.layouts, 1, -1 do if stub.layouts[i].layoutName == "Polestar: UI" then table.remove(stub.layouts, i) end end
stub.savedLayouts = nil
assert(not ns.ApplyLayout("physical") and not stub.savedLayouts, "written with no room")
stub.inCombat = true
stub.layouts[#stub.layouts] = nil
assert(not ns.ApplyLayout("physical") and not stub.savedLayouts, "written in combat")
stub.inCombat = false
stub.assertNoErrors()
