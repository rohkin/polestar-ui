-- The damage meter's data as the client hands it out (C_DamageMeter,
-- DamageMeterDocumentation.lua; seen in game 2026-12-16): sessions per meter
-- type, sorted by the game, their sources and each source's spells; in
-- combat every name, amount, GUID, spec icon and display type is secret
-- (classFilename, isLocalPlayer, deathRecapID, classification never are), a
-- spell's creatureName, unitName, isPet and isMob too (SecretWhenInCombat),
-- GetSessionDurationSeconds and the session list stay clean, and a secret
-- GUID handed to GetCombatSessionSourceFrom* by addon code errors. The
-- game's own meter (Blizzard_DamageMeter): its frame DamageMeter holding
-- Edit Mode's values (read once to seed ours), its saved windows, and its
-- switch, the damageMeterEnabled CVar.
--
--   stub.damage({ { name, class, amount, aps, me, guid, creature, death, deathTime, spec, classification, display, faction,
--                   spells = { { id, amount, aps, creature, unit, unitClass } } }, ... }, type?)   the sources (sorted)
--   stub.dmSessions   the fights (GetAvailableCombatSessions): { { sessionID, name, durationSeconds } }
--   stub.dmDuration   GetSessionDurationSeconds   stub.dmReset   ResetAllCombatSessions was called
--   stub.dmUpdate(type?)   fires DAMAGE_METER_COMBAT_SESSION_UPDATED (overall, then current)
--   stub.playerMeterCVar(v)   the player ticks Options' Enable Damage Meter (CVAR_UPDATE)
--   stub.deathRecap   OpenDeathRecapUI's id   stub.spellTip   GameTooltip:SetSpellByID's id

Enum.DamageMeterType = { DamageDone = 0, Dps = 1, HealingDone = 2, Hps = 3, Absorbs = 4, Interrupts = 5, Dispels = 6,
	DamageTaken = 7, AvoidableDamageTaken = 8, Deaths = 9, EnemyDamageTaken = 10 }
Enum.DamageMeterSessionType = { Overall = 0, Current = 1, Expired = 2 }
Enum.DamageMeterNumbers = { Minimal = 0, Compact = 1, Complete = 2 }
Enum.DamageMeterVisibility = { Always = 0, InCombat = 1, Hidden = 2, InGroup = 3 }
Enum.DamageMeterSourceDisplayType = { Default = 0, Ally = 1, Enemy = 2 }
local TYPE = Enum.DamageMeterType

-- The game's strings (GlobalStrings, read in game).
local STRINGS = {
	DAMAGE_METER_AVOIDABLE_DAMAGE_NOT_ACTIVE = "No avoidable damage has been dealt. Avoidable damage tracking may not be available in all content.",
	DAMAGE_METER_CATEGORY_ACTIONS = "Actions", DAMAGE_METER_CATEGORY_DAMAGE = "Damage", DAMAGE_METER_CATEGORY_HEALING = "Healing",
	DAMAGE_METER_COMBAT_NUMBER = "Combat %d", DAMAGE_METER_CURRENT_SESSION = "Current Segment", DAMAGE_METER_CURRENT_SESSION_SHORT = "C",
	DAMAGE_METER_ENTRY_FORMAT_COMPACT = "%s (%s)", DAMAGE_METER_ENTRY_FORMAT_COMPLETE = "%s (%s) %d%%",
	DAMAGE_METER_ENTRY_FORMAT_COMPLETE_NO_PARENTHESIS = "%s %d%%", DAMAGE_METER_ENTRY_FORMAT_MINIMAL = "%s",
	DAMAGE_METER_HIDE_WINDOW = "Delete Window", DAMAGE_METER_LOCK_WINDOW = "Lock Window", DAMAGE_METER_UNLOCK_WINDOW = "Unlock Window",
	DAMAGE_METER_MAKE_INTERACTABLE = "Make Interactive", DAMAGE_METER_MAKE_UNINTERACTABLE = "Make Noninteractive",
	DAMAGE_METER_OPEN_SETTINGS = "Settings", DAMAGE_METER_OVERALL_SESSION = "Overall", DAMAGE_METER_OVERALL_SESSION_SHORT = "O",
	DAMAGE_METER_RESET_ALL_SESSIONS = "Reset Data", DAMAGE_METER_SHOW_NEW_WINDOW = "Create New Window",
	DAMAGE_METER_SPELL_ENTRY_CREATURE = "%s (%s)", DAMAGE_METER_SPELL_ENTRY_UNIT = "%s - %s",
	DAMAGE_METER_TYPE_ABSORBS = "Absorbs", DAMAGE_METER_TYPE_AVOIDABLE_DAMAGE_TAKEN = "Avoidable Damage Taken",
	DAMAGE_METER_TYPE_DAMAGE_DONE = "Damage Done", DAMAGE_METER_TYPE_DAMAGE_TAKEN = "Damage Taken", DAMAGE_METER_TYPE_DEATHS = "Deaths",
	DAMAGE_METER_TYPE_DISPELS = "Dispels", DAMAGE_METER_TYPE_DPS = "DPS", DAMAGE_METER_TYPE_ENEMY_DAMAGE_TAKEN = "Enemy Damage Taken",
	DAMAGE_METER_TYPE_HEALING_DONE = "Healing Done", DAMAGE_METER_TYPE_HPS = "HPS", DAMAGE_METER_TYPE_INTERRUPTS = "Interrupts",
	CLOSE = "Close",
}
for k, v in pairs(STRINGS) do _G[k] = _G[k] or v end

stub.cvars.damageMeterEnabled = stub.cvars.damageMeterEnabled or "1"

local function wrap(v) if stub.inCombat and v ~= nil then return stub.secret(v) end return v end

-- AbbreviateLargeNumbers as the client writes it (30137 -> "30,137", 2399584 -> "2399 K"); a secret in, a secret out.
local function commas(n)
	local s = tostring(math.floor(n + 0.5))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end
local function large(v)
	if v >= 1e6 then return math.floor(v / 1e3) .. " K" end
	if v >= 1000 then return commas(v) end
	if v ~= math.floor(v) then return string.format("%.1f", v) end
	return tostring(v)
end
function AbbreviateLargeNumbers(v)
	if issecretvalue(v) then return stub.secret(large(stub.reveal(v))) end
	return large(v)
end
-- AbbreviateNumbers as the client writes it (checked in game: 607 -> "607",
-- 5123 -> "5.1K", 29137 -> "29K", 412345 -> "412K", 1234567 -> "1.2M"); a
-- secret in, a secret out. (The meter's scenes only: the unit frames' stub
-- keeps its own.)
local function short(v)
	local function one(x, u)
		local t = string.format("%.1f", x)
		return (t:gsub("%.0$", "")) .. u
	end
	if v >= 1e7 then return math.floor(v / 1e6) .. "M" end
	if v >= 1e6 then return one(math.floor(v / 1e5) / 10, "M") end
	if v >= 1e4 then return math.floor(v / 1e3) .. "K" end
	if v >= 1e3 then return one(math.floor(v / 1e2) / 10, "K") end
	return tostring(math.floor(v))
end
function AbbreviateNumbers(v)
	if issecretvalue(v) then return stub.secret(short(stub.reveal(v))) end
	return short(v)
end
-- SecondsToClock: m:ss (errors on a secret, as maths does from addon code).
function SecondsToClock(s)
	s = math.floor(s)
	return string.format("%d:%02d", math.floor(s / 60), s % 60)
end
function GetClassAtlas(file) return "classicon-" .. file:lower() end
function CreateAtlasMarkup(atlas) return "|A:" .. atlas .. ":0:0|a" end
C_Spell = C_Spell or {}
local SPELLS = { [133] = { "Fireball", 135812 }, [116] = { "Frostbolt", 135846 }, [2136] = { "Fire Blast", 135807 }, [6603] = { "Auto Attack", 135274 } }
local spellName, spellTexture = C_Spell.GetSpellName, C_Spell.GetSpellTexture
function C_Spell.GetSpellName(id) if SPELLS[id] then return SPELLS[id][1] end return spellName and spellName(id) end
function C_Spell.GetSpellTexture(id) if SPELLS[id] then return SPELLS[id][2] end return spellTexture and spellTexture(id) end
function OpenDeathRecapUI(id) stub.deathRecap = id end
GameTooltip.SetSpellByID = function(_, id) stub.spellTip = id end
local combat = UnitAffectingCombat
function UnitAffectingCombat(unit)
	if unit == "player" then return stub.inCombat and true or false end
	return combat and combat(unit) or false
end

---------------------------------------------------------------------------
-- The data (C_DamageMeter)
---------------------------------------------------------------------------

local sources = {} -- type -> the sources given (clean)
stub.dmSessions = {}
stub.dmDuration = 0

function stub.damage(list, t)
	sources[t or TYPE.DamageDone] = list
end

local function sourceOf(src)
	return {
		name = wrap(src.name), sourceGUID = src.creature == nil and wrap(src.guid or ("Player-" .. src.name)) or nil,
		sourceCreatureID = src.creature, classFilename = src.class or "", specIconID = stub.secret(src.spec or (src.class and 135932 or 0)),
		totalAmount = wrap(src.amount or 0), amountPerSecond = wrap(src.aps or (src.amount or 0) / 60),
		isLocalPlayer = src.me or false, deathRecapID = src.death or 0, deathTimeSeconds = wrap(src.deathTime or 0),
		classification = src.classification or "", sourceDisplayType = wrap(src.display or 0), factionGroup = src.faction,
	}
end

local function session(t)
	local list = sources[t] or (t ~= TYPE.Deaths and sources[TYPE.DamageDone]) or {}
	local out, max, total = {}, 0, 0
	for i, src in ipairs(list) do
		out[i] = sourceOf(src)
		max = math.max(max, src.amount or 0)
		total = total + (src.amount or 0)
	end
	return { combatSources = out, maxAmount = wrap(max), totalAmount = wrap(total), durationSeconds = wrap(stub.dmDuration) }
end

C_DamageMeter = {}
function C_DamageMeter.IsDamageMeterAvailable() return true, "" end
function C_DamageMeter.GetCombatSessionFromType(_, t) return session(t) end
function C_DamageMeter.GetCombatSessionFromID(_, t) return session(t) end
function C_DamageMeter.GetSessionDurationSeconds() return stub.dmDuration end
function C_DamageMeter.GetAvailableCombatSessions() return stub.dmSessions end
function C_DamageMeter.ResetAllCombatSessions()
	stub.dmReset = true
	for k in pairs(sources) do sources[k] = nil end
	stub.fire("DAMAGE_METER_RESET")
end

local function sourceSpells(t, guid, creature)
	if issecretvalue(guid) then
		error("bad argument #3 to 'GetCombatSessionSourceFromType' (Secret values are only allowed during untainted execution)", 3)
	end
	for _, src in ipairs(sources[t] or sources[TYPE.DamageDone] or {}) do
		local g = src.creature == nil and (src.guid or ("Player-" .. src.name)) or nil
		if (guid and g == guid) or (creature and src.creature == creature) then
			local out, max, total = {}, 0, 0
			for i, sp in ipairs(src.spells or {}) do
				out[i] = { spellID = wrap(sp.id), totalAmount = wrap(sp.amount), amountPerSecond = wrap(sp.aps or sp.amount / 60),
					creatureName = wrap(sp.creature or ""), overkillAmount = wrap(0), isAvoidable = wrap(false), isDeadly = wrap(false),
					combatSpellDetails = { unitName = wrap(sp.unit or ""), unitClassFilename = sp.unitClass or "", classification = "",
						isPet = wrap(false), isMob = wrap(false), amount = wrap(sp.amount), specIconID = stub.secret(0) } }
				max = math.max(max, sp.amount)
				total = total + sp.amount
			end
			return { combatSpells = out, maxAmount = wrap(max), totalAmount = wrap(total) }
		end
	end
	return { combatSpells = {}, maxAmount = 0, totalAmount = 0 }
end
function C_DamageMeter.GetCombatSessionSourceFromType(_, t, guid, creature) return sourceSpells(t, guid, creature) end
function C_DamageMeter.GetCombatSessionSourceFromID(_, t, guid, creature) return sourceSpells(t, guid, creature) end

-- A fight's update: the overall session (id 0), then the current one.
function stub.dmUpdate(t)
	stub.fire("DAMAGE_METER_COMBAT_SESSION_UPDATED", t or TYPE.DamageDone, 0)
	stub.fire("DAMAGE_METER_COMBAT_SESSION_UPDATED", t or TYPE.DamageDone, 7)
end

function stub.playerMeterCVar(v)
	stub.cvars.damageMeterEnabled = v
	stub.fire("CVAR_UPDATE", "damageMeterEnabled", v)
end

---------------------------------------------------------------------------
-- The game's meter (hidden while ours is on): Edit Mode's values on its frame
---------------------------------------------------------------------------

local dm = CreateFrame("Frame", "DamageMeter", UIParent)
dm:SetSize(320, 190)
dm:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 30, -60)
dm.barHeight, dm.barSpacing, dm.textScale = 24, 4, 1
dm.showBarIcons, dm.useClassColor = true, true
dm.numberDisplayType, dm.visibility = Enum.DamageMeterNumbers.Compact, Enum.DamageMeterVisibility.Always
dm:Hide()
