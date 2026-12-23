--@ title: Unit frames: pet, party and bosses
--@ roots: PolestarUIPlayerFrame, PolestarUIPetFrame, PolestarUIPartyFrame1, PolestarUIPartyFrame2, PolestarUIPartyFrame3, PolestarUIPartyFrame4, PolestarUIBossFrame1, PolestarUIBossFrame2, PolestarUIBossFrame3
--@ saved: PolestarUIDB = { hudFade = false, unitPlacement = { player = "editmode", target = "editmode", targettarget = "editmode", focus = "editmode", focustarget = "editmode", pet = "editmode", party = "editmode", boss = "editmode" } }
stub.cvars.statusText = "1"
stub.units.pet = { name = "Wolf", level = 23, health = 700, max = 900, power = 60, powerMax = 100, powerType = 3, reaction = 5 }
stub.units.party1 = { name = "Paxton", level = 25, class = "PRIEST", player = true, health = 1500, max = 1800, healAbsorbs = 300, power = 2000, powerMax = 3000, reaction = 5 }
stub.units.party2 = { name = "Aria", level = 24, class = "MAGE", player = true, health = 0, max = 1400, dead = true, reaction = 5 }
stub.units.party3 = { name = "Thorn", level = 26, class = "ROGUE", player = true, health = 1700, max = 1700, power = 80, powerMax = 100, powerType = 3, reaction = 5, offline = true }
stub.units.boss1 = { name = "Edwin VanCleef", level = -1, health = 30000, max = 40000, power = 0, powerMax = 0, reaction = 2, classification = "worldboss", threat = 3 }
stub.units.boss2 = { name = "Defias Blackguard", level = 21, health = 2000, max = 2000, reaction = 2, classification = "elite" }
stub.secure(function() PetFrame:Show() end)
stub.updateParty()
stub.updateBosses()
stub.fire("GROUP_ROSTER_UPDATE")
stub.unitWatch()
stub.advance(0.1)
local P1, P4, Pet, B1, B3 = PolestarUIPartyFrame1, PolestarUIPartyFrame4, PolestarUIPetFrame, PolestarUIBossFrame1, PolestarUIBossFrame3
assert(Pet:IsShown() and P1:IsShown() and PolestarUIPartyFrame3:IsShown() and not P4:IsShown(), "pet and party shown by unit")
assert(B1:IsShown() and PolestarUIBossFrame2:IsShown() and not B3:IsShown(), "bosses shown by unit")
-- Each sits centred on its stock frame at its own size: the pet's Edit Mode
-- box, the party member, the boss frame's body (inset 20, 16, 20, 18).
local function mid(l, w, ww) return l + (w - ww) / 2 end
local function midY(t, h, wh) return t - (h - wh) / 2 end
assert(select(4, Pet:GetPoint(1)) == mid(PetFrame.Selection:GetLeft(), PetFrame.Selection:GetWidth(), 110) and Pet:GetWidth() == 110 and Pet:GetHeight() == 18, "pet on its box")
local m1 = PartyFrame.MemberFrame1
assert(select(4, P1:GetPoint(1)) == mid(m1:GetLeft(), m1:GetWidth(), 140) and select(5, P1:GetPoint(1)) == midY(m1:GetTop(), m1:GetHeight(), 34)
	and P1:GetWidth() == 140 and P1:GetHeight() == 34, "party member 1 on its frame")
local m2 = PartyFrame.MemberFrame2
assert(select(5, PolestarUIPartyFrame2:GetPoint(1)) == midY(m2:GetTop(), m2:GetHeight(), 34), "party member 2 under it")
local bl, bw = Boss1TargetFrame:GetLeft() + 20, Boss1TargetFrame:GetWidth() - 40
assert(select(4, B1:GetPoint(1)) == mid(bl, bw, 200) and B1:GetWidth() == 200 and B1:GetHeight() == 30 and B1:GetScale() == 0.75, "boss on its frame's body, at its scale")
-- A boss the game has not shown yet stands where its container will put it.
local b3h = Boss3TargetFrame:GetHeight() - 16 - 18
assert(select(5, B3:GetPoint(1)) == midY(Boss3TargetFrame:GetTop() - 16, b3h, 30), "boss 3 placed before it shows: " .. tostring(select(5, B3:GetPoint(1))) .. " " .. Boss3TargetFrame:GetTop())
-- The stock pieces veiled (happiness too: ours draws it); the frames themselves kept.
assert(PetPortrait:GetAlpha() == 0 and PetFrameHealthBar:GetAlpha() == 0 and PetFrameHappiness:GetAlpha() == 0 and PetFrame:IsShown(), "pet veiled")
assert(not PetFrameHealthBar:IsMouseMotionEnabled() and not PetFrameManaBar:IsMouseMotionEnabled(), "the pet's faded bars still take the mouse")
-- The game writes the threat flash's and attack pulse's vertex alpha (which is
-- their alpha): emptied, not faded, they stay unseen.
stub.secure(function() PetFrameFlash:SetVertexColor(1, 0, 0); PetAttackModeTexture:SetVertexColor(1, 0, 0, 1) end)
assert(PetFrameFlash:GetAtlas() == nil and PetAttackModeTexture:GetAtlas() == nil and PetAttackModeTexture:GetTexture() == nil,"pet flash and attack pulse emptied")
assert(not m1.Portrait:IsShown() and m1.HealthBarContainer:GetAlpha() == 0 and m1.PartyMemberOverlay.LeaderIcon:GetAlpha() == 0 and not m1:IsMouseEnabled(), "party member veiled")
assert(not m1.HealthBarContainer.HealthBar:IsMouseMotionEnabled() and not m1.ManaBar:IsMouseMotionEnabled(), "a party member's faded bars still take the mouse")
assert(Boss1TargetFrame.TargetFrameContainer:IsShown() == false, "boss veiled")
-- Texts: a dead member, an offline one, a boss's ?? level.
assert(PolestarUIPartyFrame2.healthText:GetText() == "Dead" and PolestarUIPartyFrame3.healthText:GetText() == "Offline", "dead and offline")
assert(B1.levelText:GetText() == "??", "boss level: " .. tostring(B1.levelText:GetText()))
-- One row: level, name, health text; the rank a chip, no second line.
assert(PolestarUIBossFrame2.levelText:GetText() == "21+" and select(2, B1.Name:GetPoint(1)) == B1.levelText, "boss on one row, rank a chip on the level: " .. tostring(PolestarUIBossFrame2.levelText:GetText()))
assert(issecretvalue(P1.HealAbsorb:GetValue()), "heal absorb handed over")
-- A party member in another group: the game fades its frame; ours follow.
stub.secure(function() PartyFrame.MemberFrame3:SetAlpha(0.6) end)
stub.fire("UNIT_PHASE", "party3")
assert(PolestarUIPartyFrame3:GetAlpha() == 0.6, "faded as the game's")
-- In a raid the party frames step aside (the raid frames show).
stub.inRaid = true
stub.unitWatch()
assert(not P1:IsShown(), "no party frames in a raid")
stub.inRaid = false
stub.unitWatch()
-- Edit Mode's Raid-Style Party Frames: ours stand down, and come back.
stub.raidStyleParty = true
stub.fire("EDIT_MODE_LAYOUTS_UPDATED")
stub.advance(0.1)
assert(not P1:IsShown(), "raid-style party: ours stand down")
stub.raidStyleParty = false
stub.fire("EDIT_MODE_LAYOUTS_UPDATED")
stub.advance(0.1)
assert(P1:IsShown(), "back")
-- A health, prediction or power event repaints its own part only: the frame then looks as after a
-- full paint (PLAYER_ROLES_ASSIGNED), and no name, icon, colour or portrait is asked for again.
local U = stub.units
U.player = { name = "Testchar", level = 24, class = "WARRIOR", player = true, health = 900, max = 1000, power = 40, powerMax = 100, powerType = 1, reaction = 5 }
U.target = { name = "Hogger", level = 11, health = 800, max = 1200, power = 50, powerMax = 100, reaction = 2, classification = "elite", threat = 2 }
stub.fire("PLAYER_TARGET_CHANGED")
stub.unitWatch()
PolestarUI.modules.unitframes.SetOption("portrait", true)
PolestarUI.modules.unitframes.SetOption("powerText", true)
local calls = {}
local restore = {}
for _, name in ipairs({ "UnitName", "UnitClass", "UnitClassification", "UnitGUID", "UnitReaction", "GetRaidTargetIndex", "UnitIsGroupLeader", "UnitThreatSituation", "UnitGroupRolesAssigned", "UnitPowerType" }) do
	local fn = _G[name]
	restore[name] = fn
	_G[name] = function(...) calls[#calls + 1] = name return fn(...) end
end
local function full() stub.fire("PLAYER_ROLES_ASSIGNED") end
-- `set` (fields for the unit), then the event; `life`: the unit died, came back, ...: the full paint is due.
local function step(f, unit, event, set, life)
	local before = stub.look(f)
	for k, v in pairs(set) do U[unit][k] = v end
	calls = {}
	stub.fire(event, unit)
	local what = unit .. " " .. event .. (stub.inCombat and " in combat" or "")
	assert(life or #calls == 0, what .. " asked for " .. tostring(calls[1]))
	local after = stub.look(f)
	assert(stub.lookDiff(before, after), what .. " changed nothing")
	full()
	local diff = stub.lookDiff(after, stub.look(f))
	assert(not diff, what .. " is not the full paint: " .. tostring(diff))
end
local T, P = PolestarUITargetFrame, PolestarUIPlayerFrame
for _, fight in ipairs({ false, true }) do
	stub.inCombat = fight
	stub.fire(fight and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")
	full()
	for unit, f in pairs({ player = P, target = T, party1 = P1, pet = Pet, boss1 = B1 }) do
		U[unit].health, U[unit].max, U[unit].heals, U[unit].absorbs, U[unit].healAbsorbs, U[unit].power, U[unit].powerMax = 700, 1200, 0, 0, 0, 40, 100
		full()
		step(f, unit, "UNIT_HEALTH", { health = 500 })
		step(f, unit, "UNIT_MAXHEALTH", { max = 900 })
		step(f, unit, "UNIT_HEAL_PREDICTION", { heals = 100 })
		step(f, unit, "UNIT_ABSORB_AMOUNT_CHANGED", { absorbs = 5000 })
		assert(f.OverAbsorb:GetAlpha() == 1, "no glow for shields past the end")
		step(f, unit, "UNIT_HEAL_ABSORB_AMOUNT_CHANGED", { healAbsorbs = 5000 })
		assert(f.OverHealAbsorb:GetAlpha() == 1, "no glow for heal absorbs past the health")
		step(f, unit, "UNIT_HEALTH", { health = 900 }) -- the prediction is clamped to the health
		assert(not f.healthText or f.spec.party or f.healthText:GetText():find("900", 1, true) or f.healthText:GetText() == "100%", "the health text behind: " .. tostring(f.healthText:GetText()))
		step(f, unit, "UNIT_POWER_UPDATE", { power = 55 })
		assert(not f.powerText or f.powerText:GetText() == "55", "the power text behind: " .. tostring(f.powerText and f.powerText:GetText()))
		step(f, unit, "UNIT_POWER_FREQUENT", { power = 65 })
		step(f, unit, "UNIT_MAXPOWER", { powerMax = 200 })
		step(f, unit, "UNIT_DISPLAYPOWER", { powerType = U[unit].powerType == 1 and 3 or 1 }, true)
		step(f, unit, "UNIT_HEALTH", { health = 0, dead = true }, true)
		assert(f.Name:GetTextColor() == Polestar.Theme.Color("textMuted"), "dead, its name still coloured")
		step(f, unit, "UNIT_HEALTH", { health = 1, dead = false, ghost = true }, true)
		step(f, unit, "UNIT_HEALTH", { health = 450, ghost = false }, true)
		step(f, unit, "UNIT_HEALTH", { offline = true }, true)
		step(f, unit, "UNIT_POWER_UPDATE", { offline = false }, true) -- whichever event comes first
		step(f, unit, "UNIT_HEAL_PREDICTION", { tapped = true }, true)
		U[unit].tapped = nil
	end
end
-- The stock member's alpha, written by the game after we painted: taken with the next health event.
full()
stub.secure(function() PartyFrame.MemberFrame1:SetAlpha(0.6) end)
step(P1, "party1", "UNIT_HEALTH", { health = 440 })
assert(P1:GetAlpha() == 0.6, "party 1 not faded as the game's")
stub.secure(function() PartyFrame.MemberFrame1:SetAlpha(1) end)
-- A secret token may be any frame's: all take it.
U.target.health, U.party1.health = 333, 222
stub.fire("UNIT_HEALTH", stub.secret("target"))
assert(stub.reveal(T.Health:GetValue()) == 333 and stub.reveal(P1.Health:GetValue()) == 222, "a secret token's event is lost")
U.target.name = "Gnoll"
stub.fire("UNIT_NAME_UPDATE", stub.secret("target"))
assert(T.Name:GetText() == "Gnoll", "a secret token's name is lost")
-- What a health event used to repair has its own event: a member out of phase, the player's level (the target's level colour).
U.party1.phase = 1
stub.fire("PARTY_MEMBER_DISABLE", "party1")
assert(P1.icons.away:IsShown(), "no phasing icon on PARTY_MEMBER_DISABLE")
U.party1.phase = nil
stub.fire("PARTY_MEMBER_ENABLE", "party1")
assert(not P1.icons.away:IsShown(), "the phasing icon stays")
U.player.level = 11
stub.fire("UNIT_LEVEL", "player")
assert(T.levelText:GetTextColor() == QuestDifficultyColors.difficult.r, "the target's level colour not the new level's")
-- As it was, for the picture.
for name, fn in pairs(restore) do _G[name] = fn end
stub.inCombat = false
U.player, U.target = nil, nil
U.pet = { name = "Wolf", level = 23, health = 700, max = 900, power = 60, powerMax = 100, powerType = 3, reaction = 5 }
U.party1 = { name = "Paxton", level = 25, class = "PRIEST", player = true, health = 1500, max = 1800, healAbsorbs = 300, power = 2000, powerMax = 3000, reaction = 5 }
U.boss1 = { name = "Edwin VanCleef", level = -1, health = 30000, max = 40000, power = 0, powerMax = 0, reaction = 2, classification = "worldboss", threat = 3 }
PolestarUI.modules.unitframes.SetOption("portrait", false)
PolestarUI.modules.unitframes.SetOption("powerText", false)
stub.fire("PLAYER_TARGET_CHANGED")
stub.unitWatch()
stub.fire("PLAYER_REGEN_ENABLED")
