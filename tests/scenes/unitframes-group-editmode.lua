--@ title: Unit frames: Edit Mode with no party, pet or boss (ours stand in, as the game's do)
--@ roots: PolestarUIPetFrame, PolestarUIPartyFrame1, PolestarUIPartyFrame2, PolestarUIPartyFrame3, PolestarUIPartyFrame4, PolestarUIBossFrame1, PolestarUIBossFrame2, PolestarUIBossFrame3, PolestarUIBossFrame4, PolestarUIBossFrame5, PetFrameSelection, PartyFrameSelection, BossTargetFrameContainerSelection
--@ saved: PolestarUIDB = { unitPlacement = { player = "editmode", target = "editmode", targettarget = "editmode", focus = "editmode", focustarget = "editmode", pet = "editmode", party = "editmode", boss = "editmode" } }
stub.cvars.statusText = "1"
stub.showPartyInEditMode = true
assert(not PolestarUIPartyFrame1:IsShown() and not PolestarUIBossFrame1:IsShown() and not PolestarUIPetFrame:IsShown(), "nothing to show")
stub.enterEditMode()
stub.advance(0.1)
for i = 1, 4 do assert(_G["PolestarUIPartyFrame" .. i]:IsShown() and _G["PolestarUIPartyFrame" .. i]:GetAttribute("unit") == "player", "party " .. i .. " stands in") end
for i = 1, 5 do assert(_G["PolestarUIBossFrame" .. i]:IsShown(), "boss " .. i .. " stands in") end
assert(PolestarUIPetFrame:IsShown(), "pet stands in")
-- The player drags the party box: ours follow.
stub.moveSystem(PartyFrame, 60, 280)
stub.advance(0.1)
local m1 = PartyFrame.MemberFrame1
assert(select(5, PolestarUIPartyFrame1:GetPoint(1)) == m1:GetTop() - (m1:GetHeight() - 34) / 2, "party follows the drag")
-- Another layout picked in Edit Mode: ours still stand in; one with Raid-Style Party Frames: the party stands down, and back.
stub.applyLayout({})
stub.advance(0.1)
for i = 1, 4 do assert(_G["PolestarUIPartyFrame" .. i]:IsShown(), "party " .. i .. " gone after a layout switch in Edit Mode") end
stub.raidStyleParty = true
stub.applyLayout({})
stub.advance(0.1)
assert(not PolestarUIPartyFrame1:IsShown() and PolestarUIPartyFrame1:GetAttribute("unit") == "party1", "the party stands in beside the raid-style frames")
stub.raidStyleParty = false
stub.applyLayout({})
stub.advance(0.1)
assert(PolestarUIPartyFrame1:IsShown() and PolestarUIPartyFrame1:GetAttribute("unit") == "player", "the party does not stand in again")
-- Closed by a fight: the units come back after it.
stub.inCombat = true
stub.fire("PLAYER_REGEN_DISABLED")
stub.exitEditMode()
stub.advance(0.1)
stub.inCombat = false
stub.fire("PLAYER_REGEN_ENABLED")
assert(not PolestarUIPartyFrame1:IsShown() and PolestarUIPartyFrame1:GetAttribute("unit") == "party1" and PolestarUIBossFrame1:GetAttribute("unit") == "boss1",
	"still the player's stand-ins after a fight that closed Edit Mode")
stub.enterEditMode()
stub.advance(0.1)
-- Closed: back to their units (none: hidden).
stub.exitEditMode()
stub.advance(0.1)
assert(not PolestarUIPartyFrame1:IsShown() and PolestarUIPartyFrame1:GetAttribute("unit") == "party1", "party back to its unit")
assert(not PolestarUIBossFrame1:IsShown() and not PolestarUIPetFrame:IsShown(), "bosses and pet hidden again")
-- Open again for the picture.
stub.enterEditMode()
stub.advance(0.1)
