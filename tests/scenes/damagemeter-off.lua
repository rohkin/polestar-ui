--@ title: Damage meter: off, the game's meter back
--@ roots: PolestarUIDamageMeter1
--@ stubs: stub_damagemeter.lua
-- On, the game's meter is switched off by its own option (damageMeterEnabled, as Details does); switched off, live, ours hides and the game's option is set back as it was. On again: off again. The player ticking the game's Enable Damage Meter while ours is on gets ours (shown, if its Visibility hid it), the game's off again, and one chat line. In combat the option waits for the fight's end. The seed took Edit Mode's values once (bar height, spacing, icons, numbers).
local M = PolestarUI.modules.damagemeter
stub.damage({ { name = "Thrall", class = "SHAMAN", amount = 412000 } })
stub.advance(0.1)
local w = M.Window(1)
assert(w:IsShown() and stub.cvars.damageMeterEnabled == "0", "on: the game's meter is not off")
assert(M.Option("barHeight") == 24 and M.Option("spacing") == 4 and M.Option("numbers") == Enum.DamageMeterNumbers.Compact, "the seed did not take Edit Mode's values")
PolestarUI.Switch("damagemeter", false)
assert(not w:IsShown() and stub.cvars.damageMeterEnabled == "1", "off: ours shows, or the game's is not back")
PolestarUI.Switch("damagemeter", true)
assert(w:IsShown() and stub.cvars.damageMeterEnabled == "0", "on again: not ours")
-- Visibility: Hidden, then the player ticks the game's option.
M.SetOption("visibility", Enum.DamageMeterVisibility.Hidden)
assert(not w:IsShown(), "Hidden: ours shows")
local said = false
local say = PolestarUI.Say
PolestarUI.Say = function(m) if m:find("draws the damage meter") then said = true end end
stub.playerMeterCVar("1")
PolestarUI.Say = say
assert(w:IsShown() and stub.cvars.damageMeterEnabled == "0" and M.Option("visibility") == Enum.DamageMeterVisibility.Always, "the game's option did not give ours")
assert(said, "no chat line")
-- Visibility: In combat.
M.SetOption("visibility", Enum.DamageMeterVisibility.InCombat)
assert(not w:IsShown(), "In combat: shown out of combat")
stub.inCombat = true
stub.fire("PLAYER_REGEN_DISABLED")
assert(w:IsShown(), "In combat: hidden in combat")
stub.inCombat = false
stub.fire("PLAYER_REGEN_ENABLED")
M.SetOption("visibility", nil)
assert(w:IsShown(), "Always: hidden")
