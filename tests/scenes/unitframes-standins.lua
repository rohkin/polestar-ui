--@ title: Unit frames: stand-ins while Move frames is up
--@ roots: PolestarUIPlayerFrame, PolestarUITargetFrame, PolestarUITargetToT, PolestarUIFocusFrame, PolestarUIFocusToT, PolestarUIPetFrame, PolestarUIPartyFrames, PolestarUIBossFrames
--@ stubs: stub_movers.lua
-- With no target, focus, pet, party or boss, their boxes in Move frames would be empty: while the mode's boxes show (any door), each frame placed by Polestar with no unit stands in with the player, as the game's do in Edit Mode, and goes back to its unit as the mode closes. A frame placed by Edit Mode has no box, so no stand-in. A fight pausing the mode gives the units back only after it (a unit attribute is protected). Drawn: moving.
local ns = PolestarUI
local uf = ns.modules.unitframes
stub.cvars.statusText = "1"
stub.switchLayout(1)
local ABSENT = { "PolestarUITargetFrame", "PolestarUITargetToT", "PolestarUIFocusFrame", "PolestarUIFocusToT", "PolestarUIPetFrame" }
for i = 1, 4 do ABSENT[#ABSENT + 1] = "PolestarUIPartyFrame" .. i end
for i = 1, 5 do ABSENT[#ABSENT + 1] = "PolestarUIBossFrame" .. i end
local function standing(name) local f = _G[name] return f:IsShown() and f:GetAttribute("unit") == "player" end
for _, n in ipairs(ABSENT) do assert(not _G[n]:IsShown(), n .. " shown at rest") end
SlashCmdList.POLESTARUI("move")
assert(ns.Moving(), "not moving")
for _, n in ipairs(ABSENT) do assert(standing(n), n .. " does not stand in") end
assert(PolestarUIPlayerFrame:GetAttribute("unit") == "player", "the player")
-- Locked: back to their units (none: hidden).
SlashCmdList.POLESTARUI("lock")
for _, n in ipairs(ABSENT) do assert(not _G[n]:IsShown() and _G[n]:GetAttribute("unit") ~= "player", n .. " still stands in") end
-- Party placed by Edit Mode: no box, no stand-in.
uf.SetPlacement("party", "editmode")
SlashCmdList.POLESTARUI("move")
assert(not PolestarUIPartyFrame1:IsShown() and standing("PolestarUIBossFrame1"), "the party stood in while placed by Edit Mode")
SlashCmdList.POLESTARUI("lock")
-- Show-all (ns.ShowAll, the live bridge's tools/live/hud.lua): every frame stands in with the mode closed, the
-- party too while placed by Edit Mode and raid-style; off gives every unit back.
stub.raidStyleParty = true
assert(ns.ShowAll(true) and ns.ShowingAll() and not ns.Moving(), "show-all did not start")
for _, n in ipairs(ABSENT) do assert(standing(n), n .. " does not stand in for show-all") end
assert(standing("PolestarUIPartyPetFrame1"), "the party pet does not stand in for show-all")
assert(ns.ShowAll(false) and not ns.ShowingAll(), "show-all did not stop")
for _, n in ipairs(ABSENT) do assert(not _G[n]:IsShown() and _G[n]:GetAttribute("unit") ~= "player", n .. " still stands in after show-all") end
stub.raidStyleParty = false
stub.inCombat = true
assert(not ns.ShowAll(true) and not ns.ShowingAll(), "show-all started in combat")
stub.inCombat = false
uf.SetPlacement("party", nil)
-- A fight pauses the mode: the units come back after it.
SlashCmdList.POLESTARUI("move")
stub.inCombat = true
stub.fire("PLAYER_REGEN_DISABLED")
PolestarMovers:Hide()
assert(standing("PolestarUITargetFrame"), "the unit changed in combat")
stub.inCombat = false
stub.fire("PLAYER_REGEN_ENABLED")
assert(not PolestarUITargetFrame:IsShown() and PolestarUITargetFrame:GetAttribute("unit") == "target", "not given back after the fight")
PolestarMovers:Show()
assert(standing("PolestarUITargetFrame") and standing("PolestarUIPartyFrame4"), "drawn state")
stub.assertNoErrors()
