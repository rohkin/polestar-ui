--@ title: Unit frames: their settings (/pui unitframes), and their look with a portrait on a faint ground
--@ roots: PolestarUIUnitFramesOptions
--@ saved: PolestarUIDB = { hudFade = false }
PolestarUI.Show("unitframes")
assert(PolestarUIUnitFramesOptions:IsShown(), "settings open")
assert(rawget(PolestarUIUnitFramesOptions, "sparkle") == nil and PolestarUIUnitFramesOptions.smooth, "no sparkle row; a smooth bars toggle")
assert(rawget(PolestarUIUnitFramesOptions, "portrait") == nil and rawget(PolestarUIUnitFramesOptions, "powerText") == nil, "a switch for every frame at once is back")
-- Each frame's portrait, sizes and texts are on our settings' page: the button goes there.
local asked
local show = PolestarUI.ShowSettings
PolestarUI.ShowSettings = function(k) asked = k end
PolestarUIUnitFramesOptions.each:Click()
PolestarUI.ShowSettings = show
assert(asked == "unitframes", "the button did not open the unit frames' tab: " .. tostring(asked))
--@ panel
--@ roots: PolestarUIPlayerFrame
--@ saved: PolestarUIDB = { hudFade = false, modules = {}, unitframes = { ground = 0.2, portrait = true, sparkle = false, smooth = false } }
stub.cvars.statusText = "1"
stub.fire("CVAR_UPDATE", "statusText")
stub.advance(0.3)
assert(PolestarUIPlayerFrame.portrait:IsShown(), "the portrait chosen")
assert(PolestarUIDB.unitframes.sparkle == nil, "the old sparkle choice not dropped")
stub.fire("UNIT_HEALTH", "player")
assert(PolestarUIPlayerFrame.Health.interpolation == Enum.StatusBarInterpolation.Immediate, "smooth bars off")
