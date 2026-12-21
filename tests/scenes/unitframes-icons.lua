--@ title: Unit frames: status icons (rest, combat, leader, PvP, raid mark, quest boss, ready check, away), the stock ones veiled
--@ roots: PolestarUIPlayerFrame, PolestarUITargetFrame, PolestarUIPartyFrame1, PolestarUIPartyFrame2, PolestarUIPetFrame
stub.cvars.statusText = "1"
stub.resting = true
stub.units.player = { name = "Testchar", level = 24, class = "WARRIOR", player = true, health = 1830, max = 2400, power = 45, powerMax = 100, powerType = 1, reaction = 5,
	leader = true, pvp = true, faction = "Horde", mark = 8, ready = "ready" }
stub.units.target = { name = "Hogger", level = -1, health = 30000, max = 40000, reaction = 2, classification = "worldboss", pvp = true, faction = "Alliance", mark = 1, questBoss = true }
stub.units.party1 = { name = "Paxton", level = 25, class = "PRIEST", player = true, health = 1500, max = 1800, power = 2000, powerMax = 3000, reaction = 5, ready = "waiting", mark = 4 }
stub.units.party2 = { name = "Aria", level = 24, class = "MAGE", player = true, health = 1400, max = 1400, reaction = 5, phase = 1 }
stub.units.pet = { name = "Wolf", level = 23, health = 700, max = 900, power = 60, powerMax = 100, powerType = 3, reaction = 5 }
stub.secure(function()
	PetFrame:Show()
	-- What the game shows on its frames, where they still stand.
	local ctx = TargetFrame.TargetFrameContent.TargetFrameContentContextual
	ctx.HighLevelTexture:Show(); ctx.PvpBackgroundIcon:Show(); ctx.RaidTargetIcon:Show(); ctx.QuestIcon:Show()
	PlayerFrame.PlayerFrameContent.PlayerFrameContentContextual.PlayerRestLoop:Show()
end)
stub.updateParty()
stub.fire("PLAYER_TARGET_CHANGED")
stub.fire("GROUP_ROSTER_UPDATE")
stub.fire("READY_CHECK")
stub.unitWatch()
stub.advance(0.3)
local P, T, M1, M2 = PolestarUIPlayerFrame, PolestarUITargetFrame, PolestarUIPartyFrame1, PolestarUIPartyFrame2
local pc, tc = PlayerFrame.PlayerFrameContent.PlayerFrameContentContextual, TargetFrame.TargetFrameContent.TargetFrameContentContextual
local m1 = PartyFrame.MemberFrame1

local function veiled(a)
	return pc:GetAlpha() == a and tc.HighLevelTexture:GetAlpha() == a and tc.PvpBackgroundIcon:GetAlpha() == a and tc.LeaderIcon:GetAlpha() == a
		and tc.RaidTargetIcon:GetAlpha() == a and tc.QuestIcon:GetAlpha() == a and tc.Auras:GetAlpha() == 1
		and m1.PartyMemberOverlay.LeaderIcon:GetAlpha() == a and m1.PartyMemberOverlay.PVPIcon:GetAlpha() == a and m1.PartyMemberOverlay.RoleIcon:GetAlpha() == a
		and m1.ReadyCheck.Texture:GetAlpha() == a and m1.NotPresentIcon:GetAlpha() == a and PetFrameHappiness:GetAlpha() == a
end
-- The stock icons faded where the stock frames stand (the target's auras are the aura row's), their mouse off.
assert(veiled(0), "stock status icons faded")
assert(not m1.NotPresentIcon:IsMouseEnabled() and not PetFrameHappiness:IsMouseEnabled(), "faded icons still take the mouse")
assert(PlayerFrame:IsShown() and pc:IsShown(), "stock frames kept")

-- Ours, on our frames.
local p, t, i1, i2 = P.icons, T.icons, M1.icons, M2.icons
assert(p.rest:IsShown() and not p.status:IsShown() and p.rest:GetAtlas() == "UI-HUD-UnitFrame-Player-Rest-Flipbook" and (p.loop.plays or 0) > 0, "resting zZ")
assert(p.leader:IsShown() and p.leader:GetAtlas() == "UI-HUD-UnitFrame-Player-Group-LeaderIcon", "leader crown")
assert(p.pvp:IsShown() and p.pvp:GetAtlas() == "UI-HUD-UnitFrame-SmallCircle-Horde", "player PvP")
assert(p.raid:IsShown() and p.raid.raidIndex == 8, "player raid mark")
assert(p.ready:IsShown() and p.ready:GetAtlas() == "UI-LFG-ReadyMark", "player ready")
assert(t.pvp:IsShown() and t.pvp:GetAtlas() == "UI-HUD-UnitFrame-SmallCircle-Alliance" and t.raid.raidIndex == 1 and t.quest:IsShown(), "target icons")
assert(not t.leader:IsShown(), "no crown on a creature")
assert(T.levelText:GetText() == "??", "the skull is the level's ??")
assert(i1.ready:IsShown() and i1.ready:GetAtlas() == "UI-LFG-PendingMark" and i1.raid.raidIndex == 4 and not i1.away:IsShown(), "party 1 icons")
assert(i2.away:IsShown() and i2.away.tex:GetTexture() == "Interface\\TargetingFrame\\UI-PhasingIcon" and not i2.ready:IsShown(), "party 2 out of phase")
assert(PolestarUIPetFrame.icons.happiness, "the pet's happiness is the game's template on ours")
-- Placed by Polestar: ours stand apart from the stock frames.
assert(P:GetLeft() ~= nil and p.status:GetPoint(1) == "CENTER" and select(2, p.status:GetPoint(1)) == P, "icons hang on our frame")

-- Combat: the swords replace the zZ; the loop stops (two textures, so the flipbook crop never reaches the swords).
stub.inCombat = true
stub.fire("PLAYER_REGEN_DISABLED")
assert(p.status:IsShown() and not p.rest:IsShown() and p.status:GetAtlas() == "UI-HUD-UnitFrame-Player-CombatIcon", "combat swords")
stub.inCombat = false
stub.fire("PLAYER_REGEN_ENABLED")
assert(p.rest:IsShown() and not p.status:IsShown() and p.rest:GetAtlas() == "UI-HUD-UnitFrame-Player-Rest-Flipbook", "back to resting")
stub.resting = false
stub.fire("PLAYER_UPDATE_RESTING")
assert(not p.rest:IsShown() and not p.status:IsShown(), "no zZ out of an inn")
stub.resting = true
stub.fire("PLAYER_UPDATE_RESTING")

-- Raid marks and leadership change by event.
stub.units.target.mark = nil
stub.fire("RAID_TARGET_UPDATE")
assert(not t.raid:IsShown(), "target mark cleared")
stub.units.target.mark = 1
stub.fire("RAID_TARGET_UPDATE")

-- The ready check ends: a waiting member turns afk, held, then gone.
stub.fire("READY_CHECK_FINISHED")
stub.units.party1.ready = nil -- the client forgets the check; ours hold what it was
stub.units.player.ready = nil
stub.fire("UNIT_HEALTH", "party1")
assert(p.ready:IsShown() and i1.ready:IsShown() and i1.ready:GetAtlas() == "UI-LFG-DeclineMark", "afk after the check")
stub.advance(10.1)
assert(not p.ready:IsShown() and not i1.ready:IsShown(), "ready check icons gone after the hold")
stub.units.party1.ready = "waiting"
stub.units.player.ready = "ready"
stub.fire("READY_CHECK")

-- Switched off: the game's icons are back; on again: veiled again.
PolestarUI.Switch("unitframes", false)
assert(veiled(1), "stock status icons given back")
assert(m1.NotPresentIcon:IsMouseEnabled() and PetFrameHappiness:IsMouseEnabled(), "stock icons' mouse given back")
PolestarUI.Switch("unitframes", true)
stub.unitWatch()
stub.advance(0.3)
assert(veiled(0), "veiled again")
assert(p.rest:IsShown() and p.ready:IsShown(), "ours again")
