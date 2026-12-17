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
-- The party stacks 26 apart with pets shown, as PartyFrame's spacing.
assert(select(5, M2:GetPoint(1)) == -(53 + 26), "party spaced for its pets: " .. tostring(select(5, M2:GetPoint(1))))
-- The stock pet veiled: its art faded, its mouse off, the frame kept.
assert(pet:IsShown() and pet.Portrait:GetAlpha() == 0 and pet.HealthBar:GetAlpha() == 0 and not pet:IsMouseEnabled()
	and not pet.HealthBar:IsMouseMotionEnabled(), "stock party pet veiled")
-- The game's own aura rows hang on ours.
assert(select(2, m1.AuraFrameContainer:GetPoint(1)) == M1 and m1.AuraFrameContainer:GetPoint(1) == "BOTTOMLEFT", "member auras on ours")
assert(select(2, pet.AuraFrameContainer:GetPoint(1)) == P1, "pet auras on ours")

-- The option off: ours hide, the party closes up.
stub.cvars.showPartyPets = "0"
stub.fire("CVAR_UPDATE", "showPartyPets")
assert(not P1:IsShown() and select(5, M2:GetPoint(1)) == -(53 + 10), "pets off")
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
