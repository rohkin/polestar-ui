--@ title: HUD fade: at rest, in a fight, pointed at, off
--@ roots: MainActionBar, PolestarUIPlayerFrame, MinimapCluster
--@ stubs: stub_actionbars.lua, stub_minimap.lua
-- The HUD fade (Modules/Fader.lua), as the guide window's opacity settings: at rest (no fight, no target, no cast) the unit frames and action bars at 40%; in a fight they come back and the minimap, experience bars, micro menu and bag bar go to 40%; pointing at a piece brings it back; Edit Mode shows it all; "Fade the HUD" off gives every alpha back. Drawn: at rest.
local Fader = PolestarUI.Fader
stub.units.player = { name = "Testchar", level = 24, class = "WARRIOR", player = true, health = 2400, max = 2400, power = 45, powerMax = 100, powerType = 1, reaction = 5 }
stub.fire("UNIT_HEALTH", "player")
stub.unitWatch()
stub.advance(1)
local P, bar, map = PolestarUIPlayerFrame, MainActionBar, MinimapCluster
local function near(a, b) return math.abs(a - b) < 0.01 end
assert(Fader.On(), "on by default")
assert(near(bar:GetAlpha(), 0.4) and near(P:GetAlpha(), 0.4), "combat pieces faded at rest: " .. bar:GetAlpha() .. " " .. P:GetAlpha())
assert(near(map:GetAlpha(), 1), "the minimap shown out of a fight")

-- A target: the combat pieces come back.
stub.units.target = { name = "Kurzen", level = 25, health = 100, max = 100, reaction = 2 }
stub.fire("PLAYER_TARGET_CHANGED")
stub.advance(1)
assert(near(bar:GetAlpha(), 1) and near(P:GetAlpha(), 1), "shown with a target")
stub.units.target = nil
stub.fire("PLAYER_TARGET_CHANGED")
stub.advance(1)
assert(near(bar:GetAlpha(), 0.4), "faded again")

-- A fight: the combat pieces shown, the info pieces faded.
stub.inCombat = true
stub.fire("PLAYER_REGEN_DISABLED")
stub.advance(1)
assert(near(bar:GetAlpha(), 1) and near(map:GetAlpha(), 0.4), "fight: bars shown, minimap faded")
stub.inCombat = false
stub.fire("PLAYER_REGEN_ENABLED")
stub.advance(1)
assert(near(map:GetAlpha(), 1) and near(bar:GetAlpha(), 0.4), "after the fight")

-- Pointed at: full; the cursor gone, faded again.
P.IsMouseOver = function() return true end
stub.RunScript(P, "OnEnter")
stub.advance(0.5)
assert(near(P:GetAlpha(), 1), "pointed at")
P.IsMouseOver = nil
stub.RunScript(P, "OnLeave")
stub.advance(1)
assert(near(P:GetAlpha(), 0.4), "left")

-- Edit Mode shows everything.
EventRegistry:TriggerEvent("EditMode.Enter")
assert(near(bar:GetAlpha(), 1), "Edit Mode")
EventRegistry:TriggerEvent("EditMode.Exit")
stub.advance(1)

-- The slider: 60%.
PolestarUIDB.fadeRest = 60
Fader.Update(true)
assert(near(bar:GetAlpha(), 0.6), "opacity at rest 60%")
-- Off: every alpha back to 1; on again.
PolestarUIDB.hudFade = false
Fader.Update(true)
assert(near(bar:GetAlpha(), 1) and near(P:GetAlpha(), 1), "off")
-- A module switched off gives its piece back.
PolestarUIDB.hudFade, PolestarUIDB.fadeRest = nil, nil
Fader.Update(true)
PolestarUI.Switch("actionbars", false, true)
assert(near(bar:GetAlpha(), 1) and near(P:GetAlpha(), 0.4), "action bars off: theirs at 1")
PolestarUI.Switch("actionbars", true, true)
assert(near(bar:GetAlpha(), 0.4), "back on")
stub.assertNoErrors()
