--@ title: Unit frames: party pets and the party's auras on ours (the game's aura rows moved, the stock pets veiled)
--@ roots: PolestarUIPartyFrames, PartyFrame
--@ saved: PolestarUIDB = { hudFade = false }
stub.cvars.statusText = "1"
stub.cvars.showPartyPets = "1"
stub.units.party1 = { name = "Paxton", level = 25, class = "HUNTER", player = true, health = 1500, max = 1800, power = 2000, powerMax = 3000, reaction = 5 }
stub.units.partypet1 = { name = "Wolf", level = 24, health = 600, max = 900, reaction = 5 }
stub.units.party2 = { name = "Aria", level = 24, class = "MAGE", player = true, health = 1400, max = 1400, reaction = 5 }
stub.updateParty()
stub.secure(function() PartyFrame.MemberFrame1.PetFrame:Show() end)
stub.fire("GROUP_ROSTER_UPDATE")
stub.unitWatch()
stub.advance(0.3)
local M1, M2, P1, P2 = PolestarUIPartyFrame1, PolestarUIPartyFrame2, PolestarUIPartyPetFrame1, PolestarUIPartyPetFrame2
local m1 = PartyFrame.MemberFrame1
local pet = m1.PetFrame

-- Ours: a bar under its member, its child; none for a member without a pet.
assert(P1:IsShown() and P1:GetParent() == M1 and select(2, P1:GetPoint(1)) == M1, "party pet under its member")
assert(P1:GetAttribute("unit") == "partypet1" and P1:GetAttribute("*type1") == "target", "a secure button on partypet1")
assert(P1.Name:GetText() == "Wolf" and not P2:IsShown(), "pet bar: " .. tostring(P1.Name:GetText()))
-- The party stacks 62 apart with pets shown: a pet hangs 4 under its member, 16 high, and 8 under it to the next.
assert(select(5, M2:GetPoint(1)) == -(34 + 4 + 16 + 8), "party spaced for its pets: " .. tostring(select(5, M2:GetPoint(1))))
assert(select(5, P1:GetPoint(1)) == -4 and P1:GetHeight() == 16, "pet not 4 under its member")
-- Another pet with no gap between: painted on its owner's UNIT_PET.
stub.units.partypet1.name = "Bear"
stub.fire("UNIT_PET", "party1")
assert(P1.Name:GetText() == "Bear", "a member's new pet under the old name")
stub.units.partypet1.name = "Wolf"
stub.fire("UNIT_PET", "party1")
-- The stock pet veiled: its art faded, its mouse off, the frame kept.
assert(pet:IsShown() and pet.Portrait:GetAlpha() == 0 and pet.HealthBar:GetAlpha() == 0 and not pet:IsMouseEnabled()
	and not pet.HealthBar:IsMouseMotionEnabled(), "stock party pet veiled")
-- The game's own aura rows hang on ours.
assert(select(2, m1.AuraFrameContainer:GetPoint(1)) == M1 and m1.AuraFrameContainer:GetPoint(1) == "BOTTOMLEFT", "member auras on ours")
assert(select(2, pet.AuraFrameContainer:GetPoint(1)) == P1, "pet auras on ours")

-- The option off: ours hide, the party closes up.
stub.cvars.showPartyPets = "0"
stub.fire("CVAR_UPDATE", "showPartyPets")
assert(not P1:IsShown() and select(5, M2:GetPoint(1)) == -(34 + 10), "pets off")
-- Show-all (dev, the live bridge) stands the pets in without the option: the party makes room for them, and closes up after.
assert(PolestarUI.ShowAll(true) and select(5, M2:GetPoint(1)) == -(34 + 4 + 16 + 8), "show-all: party not spaced for its pets")
assert(PolestarUI.ShowAll(false) and select(5, M2:GetPoint(1)) == -(34 + 10), "show-all off: party not closed up")
stub.cvars.showPartyPets = "1"
stub.fire("CVAR_UPDATE", "showPartyPets")
stub.unitWatch()
assert(P1:IsShown(), "pets back")

-- Switched off: the stock pet and aura rows are the game's again.
PolestarUI.Switch("unitframes", false)
assert(pet.Portrait:GetAlpha() == 1 and pet:IsMouseEnabled() and select(2, m1.AuraFrameContainer:GetPoint(1)) == m1
	and select(4, m1.AuraFrameContainer:GetPoint(1)) == 48 and select(2, pet.AuraFrameContainer:GetPoint(1)) == pet, "given back")
PolestarUI.Switch("unitframes", true)
stub.unitWatch()
stub.advance(0.3)
assert(select(2, m1.AuraFrameContainer:GetPoint(1)) == M1, "on ours again")
