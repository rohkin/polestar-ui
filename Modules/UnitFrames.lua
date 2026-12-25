-- Unit frames (docs/windows/unitframes.md): the player, target, target of
-- target, focus, focus's target, pet, party and boss frames in Polestar's
-- look, built from the HUD kit (Modules/HUD.lua). Ours are secure unit
-- buttons of our own; the stock frames stay where they are, as the game's
-- Edit Mode proxies.
--
-- The stock frames (docs/CLIENT.md, rule 16): PlayerFrame, TargetFrame,
-- FocusFrame, PetFrame, PartyFrame and BossTargetFrameContainer are Edit Mode
-- systems, whose Hide, SetShown, SetPoint, ClearAllPoints and SetScale Edit
-- Mode replaces with its own; they also carry the pet frame, totems, combo
-- points, the cast bars and the game's auras and status icons. So none of
-- them (nor a party member or boss frame in them) is hidden, moved, scaled or
-- reparented, and no event is unregistered. Out of combat we only switch off
-- a frame's mouse and veil its art and bars: hide the two plain child frames
-- that hold them (player, target, focus, bosses: its Container and its
-- Content's Main), or fade (SetAlpha 0) the pieces the game only shows and
-- hides (pet, party members; a party portrait, which the game re-alphas, is
-- hidden), or fade a frame that is no system (the targets of target). The
-- game's icons, auras, cast bars and happiness stay. Switched off, all of it
-- is given back at once.
--
-- Position, per group ("Placed by", PolestarUIDB.unitPlacement[group]):
-- by Polestar (the default), each frame (party and bosses: one box per group,
-- stacked by us) has its own place per Edit Mode layout (ns.Place,
-- Movers.lua), moved in Polestar's Move frames; its first place in a layout
-- is where the stock frame stands then (read once: an upgrade keeps what Edit
-- Mode had). By Edit Mode, ours read the stock frame's Edit Mode selection box
-- (its `Selection`), or the stock member frame inside a system, and fill it,
-- at its scale: on login, on every Edit Mode layout change
-- (EDIT_MODE_LAYOUTS_UPDATED), every frame while Edit Mode is open (the
-- player drags the stock box; ours follow), and as it closes. Read, never
-- anchored (CLIENT.md, rule 10); placed out of combat only (rule 4), queued
-- for PLAYER_REGEN_ENABLED otherwise. The stock frames stay where Edit Mode
-- puts them either way (rule 16), and so does what hangs off them (totems,
-- the cast bars).

local ADDON, ns = ...
local Theme, W = Polestar.Theme, Polestar.Widgets
local H = ns.HUD

local M = { noun = "unit frames" }
local KEY = "unitframes"
-- The look ("B1 Pure", 2026-12-19): no portraits, no power text, unless
-- chosen. `portrait` and `powerText` were options for every frame at once; a
-- save with one on still gives it to each group with no choice of its own (look).
local DEFAULTS = { ground = 0.6, portrait = false, powerText = false, smooth = true, trail = true, range = true }

-- The body of a frame on TargetFrameTemplate (the target's, focus's and
-- bosses'): where Edit Mode lays the target's and focus's Selection box
-- (EditModeUnitFrameSystemMixin:AnchorSelectionFrame); the pet's box.
local BODY = { 20, 16, 20, 18 }
local PET_BODY = { 4, 3, 4, 6 }

-- What the game only shows and hides on a pet frame and a party member:
-- faded; a party portrait, which the game re-alphas at low health
-- (PartyMemberFrameMixin:UpdateMemberHealth), hidden.
local PET_PARTS = { "PetPortrait", "PetFrameTexture", "PetName", "PetFrameHealthBar", "PetFrameManaBar" }
-- A texture's alpha is its vertex colour's, and the game writes that on these
-- (the threat flash, UnitFrame_UpdateThreatIndicator; the attack pulse,
-- PetFrameMixin:OnUpdate), so a fade would not hold: emptied instead, and
-- given back with the atlas they had (the game never sets it again).
local PET_EMPTIED = { "PetFrameFlash", "PetAttackModeTexture" }
local petAtlas = {}
local PARTY_PARTS = { "Texture", "VehicleTexture", "Flash", "Name", "HealthBarContainer", "ManaBar" }
-- The status icons, which stay where the stock frame is while ours are placed
-- elsewhere: faded, ours draw them (icons). The player's whole Contextual
-- frame (the game never writes its alpha; nothing else of the game's is in
-- it); a target's, focus's or boss's Contextual pieces but its Auras (the
-- aura row's, Modules/Auras.lua: rule 16's exception); a party member's
-- overlay icons, its ready check's art (ReadyCheck_* write the frame's alpha)
-- and its away icon (ignoreParentAlpha, its own mouse); the pet's happiness.
local CONTEXT = { "PvpBackgroundIcon", "HighLevelTexture", "LeaderIcon", "GuideIcon", "RaidTargetIcon", "BossIcon", "QuestIcon",
	"PvpIcon", "PrestigePortrait", "PrestigeBadge", "PingIconFrame", "NumericalThreat" }
local PARTY_ICONS = { "LeaderIcon", "GuideIcon", "PVPIcon", "Disconnect", "RoleIcon" }
-- A party member's pet (PartyMemberPetFrameTemplate): its art and bar faded
-- as a member's (the game only shows and hides them; its Name it hides itself).
local PARTYPET_PARTS = { "Portrait", "Texture", "Flash", "Name", "HealthBar" }
-- A member's and its pet's auras: the game's own (its filter, order, sweep,
-- tooltips, and in combat, where addon code may not read auras: rule 3), in
-- the plain AuraFrameContainer it lays them in, re-anchored onto ours (out of
-- combat; nothing of it is protected, nothing secure hangs on it, and the
-- game never anchors it again: only its XML does), given back to these
-- points (PartyFrameTemplates.xml).
local AURAS_HOME = { party = { "TOPLEFT", 48, -43 }, partypet = { "TOPLEFT", 24, -16 } }
local AURAS_OURS = { party = { "BOTTOMLEFT", "BOTTOMRIGHT", 4, 0 }, partypet = { "LEFT", "RIGHT", 4, 0 } }

local function member(i) return PartyFrame and rawget(PartyFrame, "MemberFrame" .. i) end
local function boss(i) return _G["Boss" .. i .. "TargetFrame"] end

-- Each frame: its unit; the stock frame it stands for; how that one is veiled
-- (system, fade, pet, party); what ours sits on (the system's Selection box,
-- the frame itself, or its body) and, for a frame inside a stacking system,
-- where it stands when the game has not placed it yet; when it shows (always,
-- the unit watch, a state driver); its group (one box, one "Placed by") and
-- default size (the compact look: the stock box's width, slimmer where it is
-- slim; the Unit frames tab's sliders change it per group); and its look: slim (the name and value on the health
-- bar), a block (party), a target of target's bar, or a party pet's bar; a
-- portrait, the health and power text, the portrait's side; `power`, the
-- power line's thickness (3 on the main frames, 2 on the small ones; none on
-- the targets of target and party pets); `gold`, the window border (target,
-- focus, bosses; the others the quieter divider tone), with the threat
-- underline; `aggro`, the edge in the threat colour while the unit holds
-- aggro (the pet, party members and their pets; the player's own: cues).
local SPECS = {
	{ unit = "player", name = "PolestarUIPlayerFrame", stock = function() return PlayerFrame end, veil = "system", on = "selection",
		show = "always", group = "player", w = 220, h = 32, slim = true, portrait = true, level = true, text = true, power = 3, side = "LEFT", vehicle = "vehicle", feedback = { "player", "vehicle" } },
	{ unit = "target", name = "PolestarUITargetFrame", stock = function() return TargetFrame end, veil = "system", on = "selection",
		show = "watch", group = "target", w = 220, h = 32, slim = true, portrait = true, level = true, rank = true, text = true, power = 3, gold = true, side = "RIGHT" },
	-- Smaller than the target's: one small row, the percent only (as the pet's).
	{ unit = "focus", name = "PolestarUIFocusFrame", stock = function() return FocusFrame end, veil = "system", on = "selection",
		show = "watch", group = "focus", w = 150, h = 22, slim = true, portrait = true, level = true, rank = true, text = true, compact = true, power = 2, gold = true, side = "RIGHT" },
	-- The stock target of target hides with no unit, and while the target
	-- is dead (TargetOfTargetMixin:Update).
	{ unit = "targettarget", name = "PolestarUITargetToT", stock = function() return TargetFrameToT end, veil = "fade", on = "frame",
		show = "[@targettarget,noexists][@target,dead] hide; show", group = "targettarget", w = 110, h = 18, tot = true, side = "LEFT" },
	{ unit = "focustarget", name = "PolestarUIFocusToT", stock = function() return FocusFrameToT end, veil = "fade", on = "frame",
		show = "[@focustarget,noexists][@focus,dead] hide; show", group = "focustarget", w = 110, h = 18, tot = true, side = "LEFT" },
	-- The pet frame shows the player while the player drives a vehicle, as
	-- the stock one does (its clicks follow through toggleForVehicle). Slim
	-- as the player's, smaller as the stock pet frame's box is: small text.
	{ unit = "pet", name = "PolestarUIPetFrame", stock = function() return PetFrame end, veil = "pet", on = "selection", inset = PET_BODY,
		show = "watch", group = "pet", w = 110, h = 18, slim = true, portrait = true, text = true, compact = true, power = 2, aggro = true, side = "LEFT", vehicle = "player", feedback = { "pet", "player" } },
}
for i = 1, 4 do
	-- The game hides the party frames in a raid (ShouldShowPartyFrames) and
	-- when Edit Mode's "Raid-Style Party Frames" is on (then the compact ones show).
	SPECS[#SPECS + 1] = { unit = "party" .. i, name = "PolestarUIPartyFrame" .. i, stock = function() return member(i) end, veil = "party", on = "frame",
		stack = { container = function() return PartyFrame end, index = i, height = 53, gap = function() return rawget(PartyFrame, "spacing") or 10 end },
		show = "[group:raid] hide; [@party" .. i .. ",exists] show; hide", group = "party", w = 140, h = 34, party = true, level = true, text = true, power = 2, aggro = true, side = "LEFT" }
end
for i = 1, 4 do
	-- A member's pet (the game's PartyMemberPetFrameTemplate under its member,
	-- shown with "showPartyPets"): a bar of ours under our member frame, its
	-- child (it follows the member's place, scale and alpha).
	SPECS[#SPECS + 1] = { unit = "partypet" .. i, name = "PolestarUIPartyPetFrame" .. i, owner = "party" .. i, veil = "partypet", on = "owner",
		stock = function() local m = member(i) return m and rawget(m, "PetFrame") end,
		show = "[group:raid] hide; [@partypet" .. i .. ",exists] show; hide", group = "partypet", w = 72, h = 16, bar = true, aggro = true, side = "LEFT" }
end
for i = 1, 5 do
	-- The stock boss frames have no portrait (BossTargetFrameMixin:OnLoad).
	-- One row as the target's: level and name left, the value right, the power line.
	SPECS[#SPECS + 1] = { unit = "boss" .. i, name = "PolestarUIBossFrame" .. i, stock = function() return boss(i) end, veil = "system", on = "body",
		stack = { container = function() return BossTargetFrameContainer end, index = i, height = 100, gap = function() return 10 end },
		show = "watch", group = "boss", w = 200, h = 30, boss = true, slim = true, level = true, rank = true, text = true, power = 3, gold = true, side = "RIGHT" }
end

local frames, byUnit = {}, {}
local pending, editing, moving, built = false, false, false, false
local driver
local lastRect = {} -- frame -> the rect it was last placed on (a stacked frame the game has not shown since)

local function opts()
	PolestarUIDB.unitframes = PolestarUIDB.unitframes or {}
	return PolestarUIDB.unitframes
end

local function opt(k)
	local v = opts()[k]
	if v == nil then return DEFAULTS[k] end
	return v
end

-- Each group's own look: PolestarUIDB.unitLooks[group] = { portrait = bool,
-- healthText, powerText = a TEXTS value }, for every layout, as the options
-- above. Unset: the old option for every frame; the health text as the
-- game's Status Text options say (a party member: what is missing); no
-- power text.
local TEXTS = {
	{ value = "game", text = "Game setting" },
	{ value = "value", text = "Value" },
	{ value = "max", text = "Value / max" },
	{ value = "percent", text = "Percent" },
	{ value = "both", text = "Value and percent" },
	{ value = "off", text = "Off" },
}
local PARTY_TEXTS = { { value = "missing", text = "Missing health" } }
for i = 2, #TEXTS do PARTY_TEXTS[i] = TEXTS[i] end

-- What a group can choose, from its spec.
local function hasLook(sp, key)
	if key == "portrait" then return sp.portrait == true end
	if key == "healthText" then return sp.text == true end
	return key == "powerText" and sp.text == true and sp.power ~= nil
end
local function textsOf(sp, key) return key == "healthText" and sp.party and PARTY_TEXTS or TEXTS end

local function defaultLook(sp, key)
	if key == "portrait" then return opt("portrait") and true or false end
	if key == "healthText" then return sp.party and "missing" or "game" end
	return opt("powerText") and not sp.party and "game" or "off" -- the party had none under the old option
end

local function ownLook(sp, key)
	local all = PolestarUIDB.unitLooks
	local own = all and all[sp.group]
	return own and own[key]
end
local function look(sp, key)
	if not hasLook(sp, key) then return nil end
	local v = ownLook(sp, key)
	if v == nil then return defaultLook(sp, key) end
	return v
end

-- The unit a frame shows now: Edit Mode's stand-in (the player), the
-- vehicle swap, or its own.
local function shown(f)
	if f.psPreview then return f.psPreview end
	if f.spec.vehicle and ns.Clean(UnitHasVehicleUI("player")) then return f.spec.vehicle end
	return f.spec.unit
end

---------------------------------------------------------------------------
-- Text
---------------------------------------------------------------------------

-- The health text as the game's own statusTextDisplay asks (NUMERIC, PERCENT,
-- BOTH; NONE, the game's default, is the numbers), shown always with
-- statusText on, else on mouse-over, as the stock bars do
-- (TextStatusBarMixin:UpdateTextStringWithValues). Values go straight from
-- the client into SetFormattedText (they are secret); BOTH is "84.2K · 78%",
-- the percent in textMuted by an inline colour code (so the secret still
-- passes unread).
--
-- A party block shows what is missing instead, "-39K" in a muted danger,
-- only while the member is hurt: UnitHealthMissing (the client's max - health,
-- secret) into the text, and the text's holder faded at full health by the
-- client's own curve (UnitHealthPercent through a step curve: 1 below 100%,
-- 0 at it; SetAlpha takes the secret). A client without either shows the
-- percent, as before.
--
-- A format the player picks for a group (look) shows always, whatever those
-- options say, on the small frames too.
local HURT -- the step curve (built on first use; nil without C_CurveUtil)
local function hurtCurve()
	if HURT == nil then
		HURT = false
		local C = rawget(_G, "C_CurveUtil")
		if C and C.CreateCurve and Enum.LuaCurveType then
			HURT = C.CreateCurve()
			HURT:SetType(Enum.LuaCurveType.Step)
			HURT:AddPoint(0, 1)
			HURT:AddPoint(1, 0)
		end
	end
	return HURT or nil
end

local function hex(r, g, b) return ("ff%02x%02x%02x"):format(r * 255 + 0.5, g * 255 + 0.5, b * 255 + 0.5) end
-- The deficit's colour: danger taken halfway to textMuted.
local function deficitHex()
	local r, g, b = Theme.Color("danger")
	local mr, mg, mb = Theme.Color("textMuted")
	return hex((r + mr) / 2, (g + mg) / 2, (b + mb) / 2)
end

local function partyText(f, unit, fs)
	local hold = f.healthHold
	local missing = UnitHealthMissing and UnitHealthMissing(unit, true)
	local curve = missing ~= nil and hurtCurve()
	if not curve then
		hold:SetAlpha(1)
		local pct = UnitHealthPercent and CurveConstants and UnitHealthPercent(unit, true, CurveConstants.ScaleTo100)
		if pct then return fs:SetFormattedText("%.0f%%", pct) end
		return fs:SetText("")
	end
	fs:SetFormattedText("|c%s-%s|r", deficitHex(), AbbreviateNumbers(missing))
	hold:SetAlpha(UnitHealthPercent(unit, true, curve))
end

-- A value in one of TEXTS' formats: `now` and `most` read it (secret, so
-- straight into the string), `pct` the client's own percent of it (nil: a
-- client without one shows the value).
local function writeText(fs, how, unit, now, most, pct)
	if how == "percent" and pct then
		fs:SetFormattedText("%.0f%%", pct)
	elseif how == "both" and pct then
		fs:SetFormattedText("%s |c%s\194\183 %.0f%%|r", AbbreviateNumbers(now(unit)), Theme.Hex("textMuted"), pct)
	elseif how == "max" then
		fs:SetFormattedText("%s / %s", AbbreviateNumbers(now(unit)), AbbreviateNumbers(most(unit)))
	else
		fs:SetFormattedText("%s", AbbreviateNumbers(now(unit)))
	end
end

local function healthText(f, unit)
	local fs, spec = f.healthText, f.spec
	if not fs then return end
	if f.healthHold then f.healthHold:SetAlpha(1) end
	if ns.Clean(UnitIsConnected(unit)) == false then return fs:SetFormattedText("%s", PLAYER_OFFLINE or "Offline") end
	if ns.Clean(UnitIsGhost(unit)) then return fs:SetFormattedText("%s", GHOST or "Ghost") end
	if ns.Clean(UnitIsDead(unit)) then return fs:SetFormattedText("%s", DEAD or "Dead") end
	local how = look(spec, "healthText")
	if how == "off" then return fs:SetText("") end
	if how == "missing" then return partyText(f, unit, fs) end
	local pct = UnitHealthPercent and CurveConstants and UnitHealthPercent(unit, true, CurveConstants.ScaleTo100)
	if how == "game" then
		local mode = GetCVar("statusTextDisplay")
		if not (GetCVar("statusText") == "1" or f.psHover) then return fs:SetText("") end
		-- The pet's and focus's narrow bars, and a boss's one row, keep their name:
		-- the percent, whatever the mode.
		if (mode == "PERCENT" or spec.compact or spec.boss) and pct then
			how = "percent"
		else
			how = mode == "BOTH" and pct and "both" or "max"
		end
	end
	writeText(fs, how, unit, UnitHealth, UnitHealthMax, pct)
end

-- The power's string, in the middle of the power line, over a thin one's
-- edges: in an unclipped frame of its own above both bars, so neither the bar's
-- clipping nor the health bar hides it. A party member's is made once it is
-- asked for.
local function makePowerText(f)
	local over = CreateFrame("Frame", nil, f)
	over:SetAllPoints(f.Power)
	over:SetFrameLevel(math.max(f.Health:GetFrameLevel(), f.Power:GetFrameLevel()) + 5)
	f.powerText = H.Text(over, "small", "text") -- outlined and shadowed: legible over either bar and the world
	f.powerText:SetJustifyH("CENTER")
	f.powerText:SetPoint("CENTER", f.Power, "CENTER", 0, 0)
	f.powerText:SetShown(f.Power:IsShown())
	return f.powerText
end

-- The power: as the same statusTextDisplay asks (PERCENT and BOTH add the
-- client's own percent, UnitPowerPercent on the 0-100 curve, secret-safe;
-- otherwise the value), or in the group's own format, which says nothing on a
-- unit known to have no power.
local function powerText(f, unit)
	local fs, how = f.powerText, look(f.spec, "powerText")
	if how == nil or how == "off" then return fs and fs:SetText("") end
	fs = fs or makePowerText(f)
	if how == "game" then
		if not (GetCVar("statusText") == "1" or f.psHover) then return fs:SetText("") end
		local mode = GetCVar("statusTextDisplay")
		how = mode == "PERCENT" and "percent" or mode == "BOTH" and "both" or "value"
	elseif ns.Clean(UnitPowerMax(unit)) == 0 then
		return fs:SetText("")
	end
	local pct = (how == "percent" or how == "both") and UnitPowerPercent and CurveConstants
		and UnitPowerPercent(unit, nil, true, CurveConstants.ScaleTo100)
	writeText(fs, how, unit, UnitPower, UnitPowerMax, pct)
end

-- The rank is a chip on the level ("25+", "25R", "25R+"), so the
-- name keeps its room. A world boss's level is "??" (-1), the stock skull's
-- convention: no letter of its own.
local CHIPS = { rareelite = "R+", elite = "+", rare = "R" }

-- The level's colour as stock's TargetFrameMixin:CheckLevel paints it on an
-- attackable unit: the difficulty colour, the skull's red (impossible) on
-- "??". Anyone else (stock's gold on a friend), or while secret or unknown:
-- nil, the muted textDim, small at the row's left.
local function levelColor(unit, level)
	if not level then return end
	local c
	if level < 1 then
		c = QuestDifficultyColors and QuestDifficultyColors.impossible
	elseif ns.Clean(UnitCanAttack("player", unit)) then
		local d = C_PlayerInfo and C_PlayerInfo.GetContentDifficultyCreatureForPlayer and ns.Clean(C_PlayerInfo.GetContentDifficultyCreatureForPlayer(unit))
		c = d and GetDifficultyColor and GetDifficultyColor(d)
	end
	if c then return c.r, c.g, c.b end
end

-- Who a frame stands for, by colour (the B1 look, docs/windows/unitframes.md
-- "Colours"): a player's class colour (a pet's: its owner's), else the
-- reaction: an enemy `danger`, a neutral creature `warning`, a friendly NPC
-- `success`; a player whose class the client keeps secret the light `npc`
-- blue; gone, offline or tapped by another `textMuted`.
-- `gone`: standing's. -> r, g, b, kind ("class", "reaction", "friend", "muted", "secret")
local function identity(f, unit, gone)
	if gone then
		local r, g, b = Theme.Color("textMuted")
		return r, g, b, "muted"
	end
	local r, g, b = H.ClassColor(unit)
	if not r and (unit == "pet" or f.spec.owner) then r, g, b = H.ClassColor(unit == "pet" and "player" or f.spec.owner) end
	if r then return r, g, b, "class" end
	if ns.Clean(UnitIsPlayer(unit)) ~= false then
		r, g, b = Theme.Color("npc")
		return r, g, b, "secret"
	end
	local reaction = ns.Clean(UnitReaction(unit, "player"))
	if reaction and reaction <= 3 then r, g, b = Theme.Color("danger") return r, g, b, "reaction" end
	if reaction == 4 then r, g, b = Theme.Color("warning") return r, g, b, "reaction" end
	r, g, b = Theme.Color("success")
	return r, g, b, "friend"
end

-- The missing part: an NPC's reaction tinted (the reaction stronger, a
-- friend fainter), a gone, offline or tapped unit's muted, at these alphas (a
-- near-white colour lower: it shouted). A player's (or pet's) is no colour
-- but the look's `shade` at the ground's opacity: a class tint there met the
-- dark fill blue on blue (a mage's, 2026-12-20); their class colour is the
-- name's. -> alpha, tint
local TRACK = { friend = 0.3, reaction = 0.45, muted = 0.25 }
local function track(kind, r, g, b)
	local a = TRACK[kind]
	if not a then return H.GroundAlpha(H.UNITS), { Theme.Color("shade") } end
	if 0.299 * r + 0.587 * g + 0.114 * b > 0.85 then a = a * 0.55 end
	return a, { r, g, b }
end

-- The level (small, muted, its difficulty colour on an enemy) and the name:
-- a player's (or pet's) in the class colour, lifted for the ground
-- (Theme.Legible), an enemy's or neutral creature's in its reaction colour,
-- anyone else's (a friendly NPC, a secret class) in `text`, a gone or tapped
-- unit's in `textMuted`. `r, g, b, kind`: identity.
local function nameLine(f, unit, r, g, b, kind)
	if f.levelText then
		local level = ns.Clean(UnitEffectiveLevel and UnitEffectiveLevel(unit) or UnitLevel(unit))
		local lr, lg, lb = levelColor(unit, level)
		if lr then
			W.Uncolor(f.levelText)
			f.levelText:SetTextColor(lr, lg, lb, 1)
		else
			W.Color(f.levelText, "textDim")
		end
		local lv = level and (level < 1 and "??" or tostring(level)) or ""
		local class = ns.Clean(UnitClassification(unit)) or ""
		if f.spec.rank then lv = lv .. (CHIPS[class] or "") end
		f.levelText:SetFormattedText("%s", lv)
	end
	if kind == "class" or kind == "reaction" then
		if kind == "class" and Theme.Legible then r, g, b = Theme.Legible(r, g, b) end
		W.Uncolor(f.Name)
		f.Name:SetTextColor(r, g, b, 1)
	else
		W.Color(f.Name, kind == "muted" and "textMuted" or "text")
	end
	f.Name:SetFormattedText(ns.UnitNameText(unit))
end

---------------------------------------------------------------------------
-- Painting
---------------------------------------------------------------------------

-- The cues (docs/windows/unitframes.md, "Threat"), from the game's threat
-- status (UnitThreatSituation: 1 more threat than the tank, 2 tanking but
-- insecure, 3 tanking securely; GetThreatStatusColor's yellow, orange, red).
-- A status the client keeps secret (or none) shows nothing: colours come from
-- a clean value only.
-- - The player's frame: its edge in the threat colour, 2 px, while the player
--   holds aggro on anything (status 2 or 3); merely in combat, a quieter
--   `danger` edge (COMBAT_ALPHA); else its divider-tone hairline.
-- - A pet, party member or party pet: its edge in the threat colour, 2 px,
--   while it holds aggro.
-- - Target, focus, bosses: their window border, and a 2 px underline just
--   under the frame in the player's status on that unit (from 1), with the
--   threat percent (UnitDetailedThreatSituation's scaled) in that colour
--   before the health text while the client hands it over clean.
local COMBAT_ALPHA = 0.45
local function threatRGB(status)
	if status and status > 0 and GetThreatStatusColor then return GetThreatStatusColor(status) end
end

local function cues(f, unit)
	local a, spec = H.GroundAlpha(H.UNITS), f.spec
	local aggro = spec.unit == "player" and "player" or (spec.aggro and unit)
	local status = aggro and ns.Clean(UnitThreatSituation(aggro))
	if status and status >= 2 then
		local r, g, b = threatRGB(status)
		H.PaintGround(f.Ground, a, r, g, b, 1, true, 2)
	elseif spec.unit == "player" and ns.Clean(UnitAffectingCombat("player")) then
		local r, g, b = Theme.Color("danger")
		H.PaintGround(f.Ground, a, r, g, b, COMBAT_ALPHA, true)
	else
		H.PaintGround(f.Ground, a)
	end
	local line = f.underline
	if not line then return end
	local r, g, b = threatRGB(ns.Clean(UnitThreatSituation("player", unit)))
	line:SetShown(r ~= nil)
	local pct = r and UnitDetailedThreatSituation and ns.Clean(select(3, UnitDetailedThreatSituation("player", unit)))
	-- Emptied, never hidden: the name ends at its left (layout).
	if not pct then f.threatText:SetText("") end
	if not r then return end
	line:SetVertexColor(r, g, b, 1)
	line:SetHeight(2 * Theme.Pixel(f))
	if pct then
		f.threatText:SetTextColor(r, g, b, 1)
		f.threatText:SetFormattedText("%.0f%%", pct)
	end
end

-- The stock frame's alpha, which the game and Edit Mode set: its Opacity
-- setting (the system frame), a party member out of the group's phase or in
-- another group (0.6, PartyMemberFrameMixin:UpdateNotPresentIcon).
local function stockAlpha(f)
	local s = f.spec.stock()
	if not s or f.spec.tot then return 1 end
	if f.spec.party then return s:GetAlpha() * PartyFrame:GetAlpha() end
	if f.spec.boss then return BossTargetFrameContainer:GetAlpha() end
	return s:GetAlpha()
end

-- A party member or their pet out of range at 45% alpha, about as the game's
-- raid-style frames fade them (CompactUnitFrame_GetRangeAlpha, 0.5; its
-- classic party frames do not; 0.45 the B1 look's). The flag is secret in a fight: handed to
-- SetAlphaFromBoolean unread. The game checks range only for group members,
-- so the target, focus and pet keep their alpha. `a` is the frame's alpha
-- in range (the stock frame's times the HUD fade).
local RANGE_ALPHA = 0.45
local function setAlpha(f, a)
	local unit = (f.spec.party or f.spec.owner) and opt("range") and UnitInRange and shown(f)
	if not unit then return f:SetAlpha(a) end
	local inRange, checked = UnitInRange(unit)
	if issecretvalue and issecretvalue(inRange) then
		return f:SetAlphaFromBoolean(inRange, a, a * RANGE_ALPHA)
	end
	f:SetAlpha((checked and not inRange) and a * RANGE_ALPHA or a)
end

-- Stock's end glows (UnitFrameHealPredictionBars_Update): shields past the
-- missing health light the health bar's right end, heal absorbs past the
-- health its left end. The flag is secret: SetAlphaFromBoolean takes it
-- unread; a client without it shows none.
local function glow(t, on, token)
	t:SetVertexColor(Theme.Color(token))
	if t.SetAlphaFromBoolean then t:SetAlphaFromBoolean(on, 1, 0) else t:SetAlpha(0) end
end

-- `snap`: another unit now (a new target): its bars jump, never slide.
local ROLE_ICONS = { TANK = "roleicon-tiny-tank", HEALER = "roleicon-tiny-healer", DAMAGER = "roleicon-tiny-dps" }

---------------------------------------------------------------------------
-- Status icons: what the stock frames' Contextual layer (and a party
-- member's overlay) shows, veiled there (veil) and drawn here from the same
-- unit API, in the game's own art, on the frame's corners and edges.
---------------------------------------------------------------------------

-- Which each group draws (as its stock frame: the pet's happiness is the game's own template on ours).
local ICONS = {
	player = { status = true, leader = true, pvp = true, raid = true, ready = true },
	target = { leader = true, pvp = true, raid = true, quest = true },
	focus = { leader = true, pvp = true, raid = true, quest = true },
	party = { leader = true, pvp = true, raid = true, ready = true, away = true },
	boss = { raid = true, quest = true },
	pet = { happiness = true },
}
local READY = { waiting = "UI-LFG-PendingMark", ready = "UI-LFG-ReadyMark", notready = "UI-LFG-DeclineMark", afk = "UI-LFG-DeclineMark" } -- ReadyCheck.lua
local SUMMON = { "Raid-Icon-SummonPending", "Raid-Icon-SummonAccepted", "Raid-Icon-SummonDeclined" }

-- A party member not here (PartyMemberFrameMixin:UpdateNotPresentIcon): in
-- another group, a summon coming, out of phase -> atlas or file, its tooltip.
local function away(unit)
	if UnitInOtherParty and ns.Clean(UnitInOtherParty(unit)) then return "groupfinder-eye-single", nil, PARTY_IN_PUBLIC_GROUP_MESSAGE end
	if C_IncomingSummon and ns.Clean(C_IncomingSummon.HasIncomingSummon(unit)) then
		local s, E = ns.Clean(C_IncomingSummon.IncomingSummonStatus(unit)), Enum.SummonStatus or {}
		local i = s == E.Pending and 1 or s == E.Accepted and 2 or s == E.Declined and 3
		if i then return SUMMON[i], nil, rawget(_G, ({ "INCOMING_SUMMON_TOOLTIP_SUMMON_PENDING", "INCOMING_SUMMON_TOOLTIP_SUMMON_ACCEPTED", "INCOMING_SUMMON_TOOLTIP_SUMMON_DECLINED" })[i]) end
	end
	local reason = ns.Clean(UnitIsConnected(unit)) and UnitPhaseReason and ns.Clean(UnitPhaseReason(unit))
	if reason then return nil, "Interface\\TargetingFrame\\UI-PhasingIcon", PartyUtil and PartyUtil.GetPhasedReasonString(reason, unit) end
end

local function icons(f, unit)
	local i = f.icons
	if not i then return end
	if i.raid then
		local index = ns.Clean(GetRaidTargetIndex(unit))
		if index then SetRaidTargetIconTexture(i.raid, index) end
		i.raid:SetShown(index ~= nil)
	end
	if i.leader then
		local leads = ns.Clean(UnitIsGroupLeader(unit)) or (UnitLeadsAnyGroup and ns.Clean(UnitLeadsAnyGroup(unit)))
		i.leader:SetAtlas(HasLFGRestrictions() and "UI-HUD-UnitFrame-Player-Group-GuideIcon" or "UI-HUD-UnitFrame-Player-Group-LeaderIcon")
		i.leader:SetShown(leads and true or false)
	end
	if i.pvp then
		-- The client's own secret-safe delegate (Forever's faction circles); a client without it shows none.
		local U = rawget(_G, "UnitFrameUtil")
		if U and U.UpdateUnitPvPIndicator then U.UpdateUnitPvPIndicator({ pvpIcon = i.pvp }, unit, nil, nil, false) else i.pvp:Hide() end
	end
	if i.quest then i.quest:SetShown(ns.Clean(UnitIsQuestBoss(unit)) and true or false) end
	if i.status then
		-- PlayerFrame_UpdateStatus: in combat the crossed swords, else resting the zZ loop.
		local combat, rest = ns.Clean(UnitAffectingCombat("player")), not ns.Clean(UnitAffectingCombat("player")) and IsResting()
		i.status:SetShown(combat and true or false)
		i.rest:SetShown(rest and true or false)
		-- Play only when stopped: a restart on every health event would keep the flipbook on its first frame.
		if not rest then i.loop:Stop() elseif not i.loop:IsPlaying() then i.loop:Play() end
	end
	if i.ready then
		local st = f.psReady
		if st == nil then st = ns.Clean(UnitName(unit)) and ns.Clean(UnitIsConnected(unit)) and ns.Clean(GetReadyCheckStatus(unit)) end
		if st then i.ready:SetAtlas(READY[st] or READY.waiting) end
		i.ready:SetShown(st and true or false)
	end
	if i.away then
		local atlas, file, tip = away(unit)
		if atlas then i.away.tex:SetAtlas(atlas) elseif file then i.away.tex:SetTexture(file) end
		i.away.tex:SetTexCoord(file and 0.15625 or 0, file and 0.84375 or 1, file and 0.15625 or 0, file and 0.84375 or 1)
		i.away.tip = tip
		i.away:SetShown((atlas or file) and true or false)
	end
	if i.happiness and i.happiness.UpdateHappiness then i.happiness:UpdateHappiness() end
end

-- READY_CHECK_FINISHED: each status stays DEFAULT_READY_CHECK_STAY_TIME (a
-- member still waiting turns afk), then goes, as ReadyCheck_Finish does.
local readyRound = 0
local function readyFinished(list)
	readyRound = readyRound + 1
	local round = readyRound
	for _, f in ipairs(list) do
		if f.icons and f.icons.ready then
			local unit = shown(f)
			local st = ns.Clean(GetReadyCheckStatus(unit))
			f.psReady = st == "waiting" and "afk" or st or false
		end
	end
	C_Timer.After(DEFAULT_READY_CHECK_STAY_TIME or 10, function()
		if round ~= readyRound then return end
		for _, f in ipairs(list) do f.psReady = nil end
		for _, f in ipairs(list) do if f.icons and f.icons.ready then icons(f, shown(f)) end end
	end)
end

-- The health fill is dark ("B1 Pure"): the scheme's panelAlt toward its
-- header sky, a touch lighter at the top (Celestial: #1a2236 under #222b43),
-- each token laid over the ground by its own alpha first (a see-through
-- look's panelAlt is white at 6%), so every scheme gets its own. A player's
-- missing part (the track behind the fill) is the look's `shade` (track), so
-- the fill must stand clear of it: a look whose fill comes out too close
-- (the game looks' black panelAlt, Halo's white at 6%) has both stops taken
-- toward `text` until the bottom one is FILL_LIFT lighter (CIELAB L*) than
-- `shade`. Celestial's clears it as it is.
-- A gradient on the fill texture: set on a theme change and when built,
-- never with a health event (no SetStatusBarColor on it ever, which would
-- flatten it).
local FILL_LIFT = 15
local function lin(c) return c <= 0.04045 and c / 12.92 or ((c + 0.055) / 1.055) ^ 2.4 end
local function lightness(r, g, b)
	local y = 0.2126 * lin(r) + 0.7152 * lin(g) + 0.0722 * lin(b)
	return y > 0.008856 and 116 * y ^ (1 / 3) - 16 or 903.3 * y
end
M.Lightness = lightness
local function solid(token)
	local br, bg, bb = Theme.Color("bg")
	local r, g, b, a = Theme.Color(token)
	a = a or 1
	return br + (r - br) * a, bg + (g - bg) * a, bb + (b - bb) * a
end
local function mixed(r1, g1, b1, r2, g2, b2, k) return r1 + (r2 - r1) * k, g1 + (g2 - g1) * k, b1 + (b2 - b1) * k end
local function fillColors()
	local pr, pg, pb = solid("panelAlt")
	local sr, sg, sb = solid("sky")
	local tr, tg, tb = Theme.Color("text")
	local r1, g1, b1 = mixed(pr, pg, pb, sr, sg, sb, 0.3)
	local r2, g2, b2 = mixed(pr, pg, pb, sr, sg, sb, 0.7)
	r2, g2, b2 = mixed(r2, g2, b2, tr, tg, tb, 0.05)
	local floor, k = lightness(Theme.Color("shade")) + FILL_LIFT, 0
	while k < 1 and lightness(mixed(r1, g1, b1, tr, tg, tb, k)) < floor do k = k + 0.02 end
	if k > 0 then
		r1, g1, b1 = mixed(r1, g1, b1, tr, tg, tb, k)
		r2, g2, b2 = mixed(r2, g2, b2, tr, tg, tb, k)
	end
	return CreateColor(r1, g1, b1, 1), CreateColor(r2, g2, b2, 1)
end
local function paintFill(f, low, high)
	if not low then low, high = fillColors() end
	f.Health:GetStatusBarTexture():SetGradient("VERTICAL", low, high)
end

-- What the full pass (paint) shows of a unit that a health event can change
-- (it dies, is released, raised, drops out, comes back) or that a fight does
-- on the player's frame; clean values only, so they may be compared.
-- -> online, ghost, gone (no colours: dead, a ghost, offline, tapped by another), fighting
local function standing(f, unit)
	local online, ghost = ns.Clean(UnitIsConnected(unit)), ns.Clean(UnitIsGhost(unit))
	local gone = ns.Clean(UnitIsDeadOrGhost(unit)) or online == false or ns.Clean(UnitIsTapDenied(unit))
	return online, ghost, gone and true or false, f.spec.unit == "player" and ns.Clean(UnitAffectingCombat("player"))
end

-- The parts of a paint: (f, unit, smooth, snap). A health, prediction or
-- power event runs its own only (PARTS), the full pass all of them.
local function paintPrediction(f, unit)
	-- Incoming heals: `success`, lighter, continuing the fill over the missing part.
	local heals, absorbs, over, healAbsorbs, overHeal = H.Prediction(unit)
	local hr, hg, hb = Theme.Color("success")
	f.Heal:SetStatusBarColor(H.HealColor(hr, hg, hb, 0.6))
	f.Heal:SetValue(heals)
	f.Absorb:SetValue(absorbs)
	f.HealAbsorb:SetValue(healAbsorbs)
	glow(f.OverAbsorb, over, "text")
	glow(f.OverHealAbsorb, overHeal, "danger")
end

-- The prediction too: the client clamps it to the health and what is missing.
local function paintHealth(f, unit, smooth, snap)
	local max, health = UnitHealthMax(unit), UnitHealth(unit)
	f.Health:SetMinMaxValues(0, max)
	H.SetValue(f.Health, health, smooth)
	H.SetTrail(f.Health, health, snap, opt("trail"), max)
	f.Heal:SetMinMaxValues(0, max)
	f.Absorb:SetMinMaxValues(0, max)
	f.HealAbsorb:SetMinMaxValues(0, max)
	paintPrediction(f, unit)
	healthText(f, unit)
end

local function paintPower(f, unit, smooth)
	local max = UnitPowerMax(unit)
	f.Power:SetMinMaxValues(0, max)
	H.SetValue(f.Power, UnitPower(unit), smooth)
	if f.cost then
		-- The power the spell being cast will take (the player's own only).
		f.cost:SetMinMaxValues(0, max)
		f.cost:SetValue(unit == "player" and f.psCost or 0)
	end
	powerText(f, unit)
end

local function paint(f, snap)
	if not f:IsVisible() then return end
	local unit = shown(f)
	if not ns.Clean(UnitExists(unit)) then return end
	setAlpha(f, stockAlpha(f) * ns.Fader.K(f)) -- the HUD fade (Modules/Fader.lua) on top, then the range
	local smooth = opt("smooth") and not snap and not f.spec.tot
	f.psUnit, f.psOnline, f.psGhost, f.psGone, f.psFight = unit, standing(f, unit)
	-- Who it is (class, reaction): the name wears it, an NPC's missing part too.
	local r, g, b, kind = identity(f, unit, f.psGone)
	paintHealth(f, unit, smooth, snap)
	H.SetBarColor(f.Power, H.PowerColor(unit))
	-- The missing part: the "Missing health colour" while one is picked, else
	-- an NPC's reaction, a player's shade (track).
	local ma, tint = M.MissingTrack()
	if not ma then ma, tint = track(kind, r, g, b) end
	H.SetTrack(f.Health, ma, tint)
	H.SetTrack(f.Power, H.GroundAlpha(H.UNITS))
	-- The seam between health and power: the guide window's rule between its parts.
	f.Sep:SetVertexColor(Theme.Wash("divider"))
	paintPower(f, unit, smooth)
	if f.role then
		-- The group role, in the game's own icon (PartyMemberFrameMixin:UpdateAssignedRoles);
		-- none while it has none or the client keeps it secret.
		local atlas = ROLE_ICONS[ns.Clean(UnitGroupRolesAssigned and UnitGroupRolesAssigned(unit)) or ""]
		if atlas then f.role:SetAtlas(atlas) end
		f.role:SetShown(atlas ~= nil)
	end
	icons(f, unit)
	nameLine(f, unit, r, g, b, kind)
	cues(f, unit)
	if f.portrait then
		local on = look(f.spec, "portrait")
		f.portrait:SetShown(on)
		-- The model loads again only for another unit (its GUID; while that is
		-- secret, false: then the events that change the unit clear it).
		local guid = ns.Clean(UnitGUID(unit))
		if on and (f.psPortraitOf == nil or (guid and guid ~= f.psPortraitOf)) then
			f.psPortraitOf = guid or false
			H.SetPortrait(f.portrait, unit)
		end
	end
end

-- One part of a frame's paint, while the rest of it still holds; else the
-- full pass: another unit in the frame, or one that died, came back, went
-- offline (standing). A target of target has no change event: always full.
local function repaint(f, part)
	if not f:IsVisible() then return end
	local unit = shown(f)
	if f.spec.tot or unit ~= f.psUnit then return paint(f) end
	if not ns.Clean(UnitExists(unit)) then return end
	local online, ghost, gone, fight = standing(f, unit)
	if online ~= f.psOnline or ghost ~= f.psGhost or gone ~= f.psGone or fight ~= f.psFight then return paint(f) end
	-- The game writes a stock member's alpha (stockAlpha) on the same events we hear, before or after us: copied again here.
	if part == paintHealth and (f.spec.party or f.spec.owner) then setAlpha(f, stockAlpha(f) * ns.Fader.K(f)) end
	part(f, unit, opt("smooth"))
end

local function paintAll(snap)
	for _, f in ipairs(frames) do paint(f, snap) end
end

-- Every frame's dark fill (paintFill): when built and on a theme change only.
local function paintFills()
	local low, high = fillColors()
	for _, f in ipairs(frames) do paintFill(f, low, high) end
end

-- Only the threat cues (UNIT_THREAT_SITUATION_UPDATE, UNIT_THREAT_LIST_UPDATE):
-- the frames showing `unit` (all of them for the player's own status, which
-- the target's, focus's and bosses' underlines read too; nil, a secret token: all).
local function paintCues(unit)
	for _, f in ipairs(frames) do
		local u = shown(f)
		if f:IsVisible() and (unit == nil or unit == "player" or u == unit) and ns.Clean(UnitExists(u)) then cues(f, u) end
	end
end

---------------------------------------------------------------------------
-- Building
---------------------------------------------------------------------------

-- What hangs off the fills, sized from the layout's own numbers: the bars'
-- width (their geometry is secret, rule 3).
local function sized(f, w)
	for _, s in ipairs({ f.Heal, f.Absorb, f.HealAbsorb, f.cost }) do s:SetWidth(w) end
end

-- The status icons on the frame's corners and edges, mostly outside it (the
-- bars and text stay clear), sized to its height (any size the sliders give):
-- the raid mark on the top edge's middle; on the portrait's side the status
-- (zZ, swords) on the top corner, the leader crown beside it along the top,
-- the PvP circle on the bottom corner, the quest mark beside it; the ready
-- check over the portrait (that side's square); a party member's
-- away icon and the pet's happiness just past the far edge, as stock's.
local function placeIcons(f, h)
	local i = f.icons
	if not i then return end
	local s = math.max(12, math.min(18, math.floor(h * 0.4 + 0.5)))
	local side, dir = f.spec.side, f.spec.side == "LEFT" and 1 or -1
	local far, out = f.spec.side == "LEFT" and "RIGHT" or "LEFT", s * 0.3
	local function at(t, size, point, rel, x, y)
		if not t then return end
		t:ClearAllPoints()
		t:SetSize(size, size)
		t:SetPoint(point, f, rel, x, y)
	end
	at(i.raid, s, "CENTER", "TOP", 0, out)
	at(i.status, s * 1.25, "CENTER", "TOP" .. side, -dir * out, out)
	at(i.rest, s * 1.25, "CENTER", "TOP" .. side, -dir * out, out)
	at(i.leader, s, "CENTER", "TOP" .. side, dir * s * 1.25, out)
	at(i.pvp, s, "CENTER", "BOTTOM" .. side, -dir * out, -out)
	at(i.quest, s, "CENTER", "BOTTOM" .. side, dir * s * 1.25, -out)
	local sq = math.min(h - 4, s * 1.6)
	at(i.ready, sq, "CENTER", side, dir * math.min(h, f:GetWidth() / 2) / 2, 0) -- the portrait's middle
	at(i.away, s + 4, side, far, dir * 2, 0)
	at(i.happiness, math.min(40, math.max(s, h - 4)), side, far, dir * 2, 0)
end

-- The power line's height on a frame `h` tall: the player's share of it (0: no
-- line), else automatic; and what a line `p` tall takes of the frame: itself
-- and the divider over it.
local function lineOf(sp, h, share)
	if not sp.power or share == 0 then return 0 end
	if share then return math.max(1, math.floor(h * share + 0.5)) end
	return math.max(sp.power, math.floor(h * 0.06 + 0.5))
end
local function powerPart(p) return p > 0 and p + 1 or 0 end

-- Our frame's own layout, on the size it is given (any size the sliders
-- give): 1 px in (inside the hairline) the portrait square on its side (when
-- chosen; half the width at most), 1 apart from the health bar, which fills the rest over
-- the power line (the player's share of the height, f.psShare, 0 for none; else
-- spec.power: 3 on the main frames, 2 on the small ones, more on a taller
-- frame; none on a target of target or party pet), flush at the
-- bottom under a 1-unit divider (Sep). On the health bar one row: the level
-- (small, muted) and the name on the left, the value at the right end (a
-- party member's deficit before its role icon); on a frame 43 units tall over
-- the line and divider (25 compact), two: level and name on top, the value bottom right.
local function layout(f)
	local w, h = f:GetWidth(), f:GetHeight()
	if w <= 0 or h <= 0 then return end
	placeIcons(f, h)
	local spec = f.spec
	local left = spec.side == "LEFT"
	-- Every inset is one physical pixel (px): in units (1 is ~0.9 px at 0.65
	-- on 1080p) an edge landed a pixel off.
	local px = Theme.Pixel(f)
	local sl, sr = px, px
	local port = (f.portrait and look(spec, "portrait")) and math.min(h - 2 * px, w / 2) or 0
	if f.portrait then
		f.portrait:ClearAllPoints()
		f.portrait:SetSize(port, port)
		f.portrait:SetPoint(left and "TOPLEFT" or "TOPRIGHT", f, left and "TOPLEFT" or "TOPRIGHT", left and sl or -sr, -px)
	end
	local gap = port > 0 and port + 1 or 0
	local x0, x1 = sl + (left and gap or 0), sr + (left and 0 or gap)
	local powerH = lineOf(spec, h, f.psShare)
	f.Health:ClearAllPoints()
	f.Health:SetPoint("TOPLEFT", f, "TOPLEFT", x0, -px)
	f.Health:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -x1, powerH > 0 and powerH + px + 1 or px)
	f.Power:ClearAllPoints()
	f.Power:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", x0, px)
	f.Power:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -x1, px)
	f.Power:SetHeight(math.max(powerH, 1))
	f.Power:SetShown(powerH > 0)
	f.Sep:SetShown(powerH > 0)
	if f.powerText then f.powerText:SetShown(powerH > 0) end
	local inset = (spec.compact or spec.tot or spec.bar) and 3 or 5 -- the small frames' small text
	local tall = spec.slim and f.healthText and h - powerPart(powerH) >= (spec.compact and 25 or 43)
	if f.levelText then f.levelText:ClearAllPoints() end
	f.Name:ClearAllPoints()
	if f.healthText then f.healthText:ClearAllPoints() end
	if tall then
		if f.levelText then f.levelText:SetPoint("TOPLEFT", f.Health, "TOPLEFT", inset, -inset) end
		f.Name:SetPoint("TOPLEFT", f.levelText or f.Health, f.levelText and "TOPRIGHT" or "TOPLEFT", f.levelText and 3 or inset, f.levelText and 0 or -inset)
		f.Name:SetPoint("TOPRIGHT", f.Health, "TOPRIGHT", -inset, -inset)
		f.healthText:SetPoint("BOTTOMRIGHT", f.Health, "BOTTOMRIGHT", -inset, inset)
		if f.threatText then
			f.threatText:ClearAllPoints()
			f.threatText:SetPoint("RIGHT", f.healthText, "LEFT", -4, 0)
		end
	else
		if f.levelText then f.levelText:SetPoint("LEFT", f.Health, "LEFT", inset, 0) end
		f.Name:SetPoint("LEFT", f.levelText or f.Health, f.levelText and "RIGHT" or "LEFT", f.levelText and 3 or inset, 0)
		-- Before the health text, the threat percent (empty while none).
		if f.threatText then
			f.threatText:ClearAllPoints()
			f.threatText:SetPoint("RIGHT", f.healthText, "LEFT", -4, 0)
		end
		local after = f.threatText or f.healthText
		f.Name:SetPoint("RIGHT", after or f.Health, after and "LEFT" or "RIGHT", after and -4 or -inset, 0)
		if f.healthText and f.role then
			-- A party member's deficit ends before its role icon (top right).
			f.healthText:SetPoint("RIGHT", f.Health, "RIGHT", -inset - 14, 0)
		elseif f.healthText then
			f.healthText:SetPoint("RIGHT", f.Health, "RIGHT", -inset, 0)
		end
	end
	sized(f, w - x0 - x1)
end

local function onEnter(self)
	self.psHover = true
	GameTooltip_SetDefaultAnchor(GameTooltip, self)
	GameTooltip:SetUnit(shown(self))
	GameTooltip:Show()
	paint(self)
end

local function onLeave(self)
	self.psHover = nil
	GameTooltip:Hide()
	paint(self)
end

---------------------------------------------------------------------------
-- Combat feedback: the damage, heal and miss text the stock player and pet
-- frames show over their portraits (CombatFeedback.lua, PlayerFrame.lua and
-- PetFrame.lua on UNIT_COMBAT), on ours.
---------------------------------------------------------------------------

local FADE_IN, HOLD, FADE_OUT = 0.2, 0.7, 0.3 -- COMBATFEEDBACK_FADEINTIME, _HOLDTIME, _FADEOUTTIME

local function word(k) return (rawget(_G, "CombatFeedbackText") or {})[k] or rawget(_G, k) end

-- The holder's alpha (a string's alpha is its colour's, which a repaint sets),
-- run only while it shows.
local function feedbackFade(h)
	local t = GetTime() - h.start
	if t >= FADE_IN + HOLD + FADE_OUT then return h:Hide() end
	h:SetAlpha(t < FADE_IN and t / FADE_IN or t < FADE_IN + HOLD and 1 or 1 - (t - FADE_IN - HOLD) / FADE_OUT)
end

-- CombatFeedback_OnCombatEvent's text, size and colour. The amount is secret
-- in combat: never compared, handed through BreakUpLargeNumbers into
-- SetFormattedText.
local function feedback(h, _, unit, event, flags, amount, school)
	local f = h.owner
	if unit ~= shown(f) or not ns.Enabled(KEY) or not look(f.spec, "portrait") then return end
	local size, r, g, b, text, number = 1, 1, 1, 1, nil, false
	local crit = flags == "CRITICAL"
	if event == "WOUND" then
		local clean = ns.Clean(amount)
		-- shortcut: a secret amount counts as 0 only under ABSORB, BLOCK or RESIST (stock compares it), until the client shows a partial one there.
		local zero = clean == 0 or (clean == nil and (flags == "ABSORB" or flags == "BLOCK" or flags == "RESIST"))
		if not zero then
			number = true
			size = (crit or flags == "CRUSHING") and 1.5 or flags == "GLANCING" and 0.75 or 1
			if ns.Clean(school) ~= ((Enum.Damageclass or {}).MaskPhysical or 1) then b = 0 end
		elseif flags == "ABSORB" or flags == "BLOCK" or flags == "RESIST" then
			size, text = 0.75, word(flags)
		else
			text = word("MISS")
		end
	elseif event == "HEAL" or event == "ENERGIZE" then
		number, size = true, crit and 1.5 or 1
		if event == "HEAL" then r, b = 0, 0 else r, g, b = 0.41, 0.8, 0.94 end
	else
		size = event == "IMMUNE" and 0.5 or event == "BLOCK" and 0.75 or 1
		text = word(event)
	end
	if not number and not text then return end
	local fs = h.text
	H.SetFace(fs, (Theme.FontSpec("number")), math.floor(math.min(f:GetHeight(), f:GetWidth() / 2, 120) / 2 * size + 0.5), "OUTLINE") -- a secret amount: never Polestar's retry (HUD.lua)
	if number then
		fs:SetFormattedText(flags == "BLOCK_REDUCED" and rawget(_G, "COMBAT_TEXT_BLOCK_REDUCED") or "%s", BreakUpLargeNumbers(amount))
	else
		fs:SetFormattedText("%s", text)
	end
	fs:SetTextColor(r, g, b)
	h.start = GetTime()
	h:SetAlpha(0)
	h:Show()
end

-- Over the portrait's model, centred; the units its stock frame listens to.
local function feedbackText(f)
	local h = CreateFrame("Frame", nil, f.portrait)
	h:SetAllPoints(f.portrait)
	h:SetFrameLevel(f.portrait.Model:GetFrameLevel() + 2)
	h:Hide()
	h.owner = f
	h.text = H.Text(h, "number", "text")
	h.text:SetPoint("CENTER", h, "CENTER", 0, 0)
	h:SetScript("OnUpdate", feedbackFade)
	h:SetScript("OnEvent", feedback)
	h:RegisterUnitEvent("UNIT_COMBAT", f.spec.feedback[1], f.spec.feedback[2])
	f.feedback = h
end

local function build(spec, parent)
	-- A secure unit button of our own: left-click targets, right-click opens
	-- the game's unit menu from secure code (togglemenu: Set Focus and the
	-- rest stay usable), click bindings run through SecureUnitButton_OnClick,
	-- and the ping system takes it as a unit frame.
	local f = CreateFrame("Button", spec.name, parent or UIParent, "SecureUnitButtonTemplate,PingableUnitFrameTemplate")
	f.spec = spec
	f:SetFrameStrata("LOW")
	f:SetFrameLevel(100)
	f:SetSize(spec.w, spec.h)
	f:RegisterForClicks("AnyUp")
	f:SetAttribute("unit", spec.unit)
	f:SetAttribute("*type1", "target")
	f:SetAttribute("*type2", "togglemenu")
	if spec.vehicle then f:SetAttribute("toggleForVehicle", true) end
	ClickCastFrames = ClickCastFrames or {} -- click-casting addons (Clique): the standard registry, either load order
	ClickCastFrames[f] = true
	f.Ground = H.Ground(f)
	f.Ground.look = H.UNITS -- the unit frames' own look (their override, else the Frames look)
	-- The window border (gold in Celestial) on target, focus and bosses only;
	-- the others the guide window's divider tone (H.QuietEdge).
	f.Ground.quiet = not spec.gold
	if spec.portrait then f.portrait = H.Portrait(f, spec.slim, H.UNITS) end
	if spec.feedback then feedbackText(f) end
	-- A target of target has no events of its own (UNIT_TARGET only says it
	-- changed): redrawn five times a second while it shows, as the stock ones
	-- are (TargetFrame's OnUpdate); a child of ours, so hidden with it.
	if spec.tot then
		local tick, wait = CreateFrame("Frame", nil, f), 0
		tick:SetScript("OnUpdate", function(_, dt)
			wait = wait + dt
			if wait < 0.2 then return end
			wait = 0
			paint(f)
		end)
	end
	f.Health = H.Bar(f, true)
	f.Health:SetClipsChildren(true) -- the heal and absorb segments end at the bar's ends
	f.Heal = H.Segment(f.Health) -- coloured in paint
	-- Over the coloured missing part: shields a light segment, heal absorbs a
	-- red eating into the dark fill (health that heals must fill first).
	f.Absorb = H.Segment(f.Heal, "text", 0.45)
	f.HealAbsorb = H.Segment(f.Health, "danger", 0.4, true)
	-- The end glows (paint), over the segments: in Polestar's look a 2-unit
	-- strip inside the bar's end, where stock's 16-unit glow overhangs it.
	local glows = CreateFrame("Frame", nil, f.Health)
	glows:SetAllPoints(f.Health)
	glows:SetFrameLevel(f.Absorb:GetFrameLevel() + 1)
	for _, g in ipairs({ { "OverAbsorb", "RIGHT" }, { "OverHealAbsorb", "LEFT" } }) do
		local key, side = g[1], g[2]
		local t = glows:CreateTexture(nil, "OVERLAY")
		t:SetTexture(Theme.Media("white"))
		t:SetWidth(2)
		t:SetPoint("TOP" .. side, f.Health, "TOP" .. side, 0, 0)
		t:SetPoint("BOTTOM" .. side, f.Health, "BOTTOM" .. side, 0, 0)
		t:SetAlpha(0)
		f[key] = t
	end
	f.Power = H.Bar(f)
	if spec.unit == "player" then
		f.Power:SetClipsChildren(true) -- a cost past the power ends at the bar's start
		f.cost = H.Segment(f.Power, "shade", 0.55, true) -- darkened: the power colours are light
	end
	-- The hairline between the health bar and the power strip.
	f.Sep = f:CreateTexture(nil, "BORDER", nil, 7)
	f.Sep:SetTexture(Theme.Media("white"))
	f.Sep:SetPoint("TOPLEFT", f.Health, "BOTTOMLEFT", 0, 0)
	f.Sep:SetPoint("BOTTOMRIGHT", f.Power, "TOPRIGHT", 0, 0)
	local small = spec.compact or spec.tot or spec.bar
	f.Name = H.Text(f.Health, small and "small" or "label", "text")
	ns.NameFont(f.Name) -- a name in any script (Cyrillic, Hangul, Chinese), never read: it is secret in combat
	if spec.level then f.levelText = H.Text(f.Health, "small", "textDim") end
	if spec.text then
		-- A party member's deficit in a holder of its own, faded at full health
		-- (partyText): a string's alpha is its colour's, which a repaint sets.
		local host = f.Health
		if spec.party then
			f.healthHold = CreateFrame("Frame", nil, f.Health)
			f.healthHold:SetAllPoints(f.Health)
			host = f.healthHold
		end
		f.healthText = H.Text(host, small and "small" or "number", "text")
		f.healthText:SetJustifyH("RIGHT")
		if not spec.party then makePowerText(f) end
	end
	if spec.party then
		-- The role icon where the game's own is (12 units, 5 in from the top
		-- right of the member frame); the deficit ends before it (layout).
		f.role = f.Health:CreateTexture(nil, "OVERLAY")
		f.role:SetSize(12, 12)
		f.role:SetPoint("TOPRIGHT", f, "TOPRIGHT", -5, -5)
		f.role:Hide()
	end -- the texts' places: layout()
	if spec.gold then
		-- The threat underline (cues): 2 px just under the frame, in the player's
		-- threat status colour on the unit; the percent before the health text,
		-- inside the frame (the name ends at its left: layout).
		f.underline = ns.Crisp(f:CreateTexture(nil, "OVERLAY"))
		f.underline:SetTexture(Theme.Media("white"))
		f.underline:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 0, 0)
		f.underline:SetPoint("TOPRIGHT", f, "BOTTOMRIGHT", 0, 0)
		f.underline:SetHeight(2)
		f.underline:Hide()
		f.threatText = H.Text(f.Health, "small", "text")
		W.Uncolor(f.threatText) -- in the threat colour (cues)
		f.threatText:SetJustifyH("RIGHT")
		f.threatText:SetText("")
	end
	local want = ICONS[spec.group]
	if want then
		-- The status icons (icons, placeIcons), on a frame of ours over the bars.
		local over = CreateFrame("Frame", nil, f)
		over:SetAllPoints(f)
		over:SetFrameLevel(f.Health:GetFrameLevel() + 8)
		local i = {}
		for _, k in ipairs({ "raid", "status", "leader", "pvp", "quest", "ready" }) do
			if want[k] then
				i[k] = over:CreateTexture(nil, "OVERLAY")
				i[k]:Hide()
			end
		end
		if i.raid then i.raid:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcons") end
		if i.quest then i.quest:SetAtlas("UI-HUD-UnitFrame-Target-PortraitOn-Boss-Quest") end
		if i.status then
			-- The swords and the zZ flipbook are two textures, as PlayerFrame.xml's AttackIcon and
			-- PlayerRestLoop: one texture would keep the flipbook's cell crop under the swords.
			i.status:SetAtlas("UI-HUD-UnitFrame-Player-CombatIcon")
			i.rest = over:CreateTexture(nil, "OVERLAY")
			i.rest:SetAtlas("UI-HUD-UnitFrame-Player-Rest-Flipbook")
			i.rest:Hide()
			i.loop = i.rest:CreateAnimationGroup()
			i.loop:SetLooping("REPEAT")
			local fb = i.loop:CreateAnimation("FlipBook")
			fb:SetDuration(1.5)
			fb:SetFlipBookRows(7)
			fb:SetFlipBookColumns(6)
			fb:SetFlipBookFrames(42)
		end
		if want.away then
			-- Its tooltip says why (the stock icon's OnEnter).
			i.away = CreateFrame("Frame", nil, over)
			i.away.tex = i.away:CreateTexture(nil, "ARTWORK")
			i.away.tex:SetAllPoints(i.away)
			i.away:SetScript("OnEnter", function(self)
				if not self.tip then return end
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				GameTooltip:SetText(self.tip, nil, nil, nil, nil, true)
				GameTooltip:Show()
			end)
			i.away:SetScript("OnLeave", function() GameTooltip:Hide() end)
			i.away:Hide()
		end
		-- The game's own happiness indicator (PetFrameHappinessTemplate, a plain
		-- FrameXML template: its events, art and tooltip). Optional: a client
		-- that refuses it leaves the pet without one, never the module unbuilt.
		-- (No ping icon of ours: Blizzard_PingUI's UnitPingIconFrameTemplate is
		-- forbidden, "Cannot create a forbidden frame from a tainted context".)
		if want.happiness then
			local ok, h = pcall(CreateFrame, "Frame", nil, over, "PetFrameHappinessTemplate")
			i.happiness = ok and h or nil
		end
		f.icons = i
	end
	f:HookScript("OnEnter", onEnter)
	f:HookScript("OnLeave", onLeave)
	f:HookScript("OnSizeChanged", layout)
	f:HookScript("OnShow", function(self) self.psPortraitOf = nil; paint(self, true) end)
	layout(f)
	paintFill(f)
	frames[#frames + 1] = f
	byUnit[spec.unit] = f
	return f
end

---------------------------------------------------------------------------
-- The stock frames (rule 16) and placement
---------------------------------------------------------------------------

-- The faded bars (TextStatusBar, enableMouseMotion) still took the mouse,
-- showing the game's unit tooltip over ours: their hover off while veiled.
local function hover(bar, on)
	if bar and bar.SetMouseMotionEnabled then bar:SetMouseMotionEnabled(not on) end
end

-- Veil (on) or give back (off) one stock frame. Out of combat only.
local function veil(f, on)
	local stock = f.spec.stock()
	if not stock then return end
	stock:EnableMouse(not on)
	local kind = f.spec.veil
	if kind == "fade" or kind == "party" then
		local c = rawget(stock, "HealthBarContainer")
		hover(c and rawget(c, "HealthBar") or rawget(stock, "HealthBar"), on)
		hover(rawget(stock, "ManaBar"), on)
	elseif kind == "partypet" then
		hover(rawget(stock, "HealthBar"), on)
	elseif kind == "pet" then
		hover(rawget(_G, "PetFrameHealthBar"), on)
		hover(rawget(_G, "PetFrameManaBar"), on)
	end
	if kind == "system" then
		local c = rawget(stock, "PlayerFrameContainer") or rawget(stock, "TargetFrameContainer")
		local content = rawget(stock, "PlayerFrameContent") or rawget(stock, "TargetFrameContent")
		local main = content and (rawget(content, "PlayerFrameContentMain") or rawget(content, "TargetFrameContentMain"))
		if c then c:SetShown(not on) end
		if main then main:SetShown(not on) end
		local ctx = content and (rawget(content, "PlayerFrameContentContextual") or rawget(content, "TargetFrameContentContextual"))
		if ctx and rawget(content, "PlayerFrameContentContextual") then
			ctx:SetAlpha(on and 0 or 1)
		elseif ctx then
			for _, k in ipairs(CONTEXT) do
				local r = rawget(ctx, k)
				if r then r:SetAlpha(on and 0 or 1) end
			end
		end
	elseif kind == "fade" then
		stock:SetAlpha(on and 0 or 1)
	elseif kind == "pet" then
		-- The plain frame holding only PetHitIndicator and PetName: ours shows the hit text.
		local hit = rawget(_G, "PetHitIndicator")
		if hit then hit:GetParent():SetAlpha(on and 0 or 1) end
		local happy = rawget(_G, "PetFrameHappiness")
		if happy then
			happy:SetAlpha(on and 0 or 1)
			happy:EnableMouse(not on) -- its tooltip, over nothing
		end
		for _, n in ipairs(PET_PARTS) do
			local r = _G[n]
			if r then r:SetAlpha(on and 0 or 1) end
		end
		for _, n in ipairs(PET_EMPTIED) do
			local r = _G[n]
			if r then
				petAtlas[n] = petAtlas[n] or { r:GetAtlas(), r:GetTexture() }
				if on then
					r:SetTexture(nil)
				elseif petAtlas[n][1] then
					r:SetAtlas(petAtlas[n][1], true)
				else
					r:SetTexture(petAtlas[n][2])
				end
			end
		end
	elseif kind == "party" then
		for _, k in ipairs(PARTY_PARTS) do
			local r = rawget(stock, k)
			if r then r:SetAlpha(on and 0 or 1) end
		end
		local overlay = rawget(stock, "PartyMemberOverlay")
		local status = overlay and rawget(overlay, "Status")
		if status then status:SetAlpha(on and 0 or 1) end
		for _, k in ipairs(PARTY_ICONS) do
			local r = overlay and rawget(overlay, k)
			if r then r:SetAlpha(on and 0 or 1) end
		end
		local ready = rawget(stock, "ReadyCheck")
		if ready and rawget(ready, "Texture") then ready.Texture:SetAlpha(on and 0 or 1) end
		local away = rawget(stock, "NotPresentIcon")
		if away then
			away:SetAlpha(on and 0 or 1)
			away:EnableMouse(not on)
		end
		local portrait = rawget(stock, "Portrait")
		if portrait then portrait:SetShown(not on) end
	elseif kind == "partypet" then
		for _, k in ipairs(PARTYPET_PARTS) do
			local r = rawget(stock, k)
			if r then r:SetAlpha(on and 0 or 1) end
		end
	end
	local auras = AURAS_HOME[kind] and rawget(stock, "AuraFrameContainer")
	if auras then
		local home, ours = AURAS_HOME[kind], AURAS_OURS[kind]
		auras:ClearAllPoints()
		if on then
			auras:SetPoint(ours[1], f, ours[2], ours[3], ours[4])
		else
			auras:SetPoint(home[1], stock, home[1], home[2], home[3])
		end
	end
end

-- The client's UI modes (a cutscene, a pet battle, a spectator view) hide
-- frames by roleset (C_Roleset, Blizzard_UIModes): ours take the stock unit
-- frames' "unitFrames" (PlayerFrame.xml, TargetFrame.xml, PartyFrame.xml), as
-- oUF tags its own. Protected (rule 4): set out of combat, once; what hangs
-- off ours (the aura rows) goes with them.
local function roleset(f)
	if f.psRoleset or not f.SetRolesets or InCombatLockdown() then return end
	f:SetRolesets("unitFrames")
	f.psRoleset = true
end

local function inset(l, t, w, h, i)
	return l + i[1], t - i[2], w - i[1] - i[3], h - i[2] - i[4]
end

-- What our frame sits on, -> left, top, width, height in that region's
-- units, and its effective scale; nil when there is nothing to read.
local function rectOf(f)
	local spec, stock = f.spec, f.spec.stock()
	-- A stock frame with no points reads as at its parent's corner, not where
	-- it shows: the pet frame before its first pet, and between its managed
	-- container's ClearAllPoints and Layout (ManagedFrameContainerMixin:
	-- UpdateFrame). Never read then: ours stay where they were.
	local anchored = stock and stock:GetNumPoints() > 0
	if spec.on == "selection" and stock then
		if not anchored then return nil end
		local r = rawget(stock, "Selection")
		if r and r:GetLeft() and r:GetWidth() > 0 then return r:GetLeft(), r:GetTop(), r:GetWidth(), r:GetHeight(), r:GetEffectiveScale() end
		if stock:GetLeft() then
			local l, t, w, h = inset(stock:GetLeft(), stock:GetTop(), stock:GetWidth(), stock:GetHeight(), spec.inset or BODY)
			return l, t, w, h, stock:GetEffectiveScale()
		end
		return nil
	end
	-- A frame the game shows and lays out (a party member, a boss, a target
	-- of target): its own rect while it has one.
	if anchored and stock:IsShown() and stock:GetLeft() then
		local l, t, w, h = stock:GetLeft(), stock:GetTop(), stock:GetWidth(), stock:GetHeight()
		if spec.on == "body" then l, t, w, h = inset(l, t, w, h, BODY) end
		lastRect[f] = { l, t, w, h, stock:GetEffectiveScale() }
		return unpack(lastRect[f])
	end
	if lastRect[f] then return unpack(lastRect[f]) end
	-- Never shown yet: where the stacking system will put it, below its top
	-- left corner (the party's VerticalLayoutFrame, the bosses' container).
	local st = spec.stack
	local c = st and st.container()
	if c and c:GetLeft() then
		local s = stock and stock:GetScale() or 1
		local h = (stock and stock:GetHeight() > 0 and stock:GetHeight() or st.height)
		local w = stock and stock:GetWidth() or 0
		local l = c:GetLeft() / s
		local t = c:GetTop() / s - (st.index - 1) * (h + st.gap() / s)
		if spec.on == "body" then l, t, w, h = inset(l, t, w, h, BODY) end
		return l, t, w, h, c:GetEffectiveScale() * s
	end
	if anchored and stock:GetLeft() then
		return stock:GetLeft(), stock:GetTop(), stock:GetWidth(), stock:GetHeight(), stock:GetEffectiveScale()
	end
	return nil
end

-- "Placed by" (Settings' Unit frames tab): Polestar (nil, the default) or
-- "editmode" (ours fill the stock frame's box, as before 0.4).
local function placement() PolestarUIDB.unitPlacement = PolestarUIDB.unitPlacement or {}; return PolestarUIDB.unitPlacement end
local function byEditMode(group) return placement()[group] == "editmode" end

-- Each group's size (the Unit frames tab's and Move frames' sliders), per Edit
-- Mode layout as the scale is: PolestarUIDB.unitSizes[layout][group] = { w, h,
-- share = s }, h the whole frame's height, s the power line's part of it (0 to
-- 0.5; 0: no line; nil: automatic, lineOf); a layout with none starts as a copy
-- of the last one's; unset: the spec's.
M.LIMITS = { width = { 60, 400 }, height = { 16, 300 }, power = { 0, 0.5 } }

local function specOf(group) for _, sp in ipairs(SPECS) do if sp.group == group then return sp end end end

-- Kept, unless it is the default again.
local function keepSize(t, group, w, h, share)
	local sp = specOf(group)
	t[group] = not (w == sp.w and h == sp.h and share == nil) and { w, h, share = share } or nil
end

-- shortcut: a save of 2026-12-25's builds (never released) holds the line's own
-- height (`power`), grown for its text with `was` before that (`auto`: none was
-- set). Delete this and its call once 0.5 is out.
local function convert(t)
	for group, v in pairs(t) do
		if v.power then
			if v.auto then
				keepSize(t, group, v[1], v[2] - powerPart(v.power) + powerPart(v.was or 0))
			else
				keepSize(t, group, v[1], v[2], math.min(v.power / v[2], M.LIMITS.power[2]))
			end
		end
	end
end

local function copyTable(t)
	local c = {}
	for k, v in pairs(t) do c[k] = v end
	return c
end

local sizesOf -- the layout key last read
local function sizes()
	PolestarUIDB.unitSizes = PolestarUIDB.unitSizes or {}
	local all, key = PolestarUIDB.unitSizes, PolestarUIDB.placesLayout or "Default"
	if not all[key] then
		local from = sizesOf and all[sizesOf]
		all[key] = {}
		for g, v in pairs(from or {}) do all[key][g] = copyTable(v) end
	end
	sizesOf = key
	convert(all[key])
	return all[key]
end
function M.Size(group)
	local v, sp = sizes()[group], specOf(group)
	return v and v[1] or sp.w, v and v[2] or sp.h
end
-- The power line's share the player set; nil: none (automatic).
local function shareOf(group)
	local v = sizes()[group]
	return v and v.share
end

-- Placed by Edit Mode: each centred on its stock box, at its size.
local function place()
	if InCombatLockdown() then
		pending = true
		return
	end
	pending = false
	for _, f in ipairs(frames) do
		local l, t, w, h, s
		if byEditMode(f.spec.group) then l, t, w, h, s = rectOf(f) end
		if l and w > 0 then
			local ww, wh = M.Size(f.spec.group)
			l, t, w, h = l + (w - ww) / 2, t - (h - wh) / 2, ww, wh
			-- Ours sit at the region's effective scale, so its units are ours:
			-- the box's left and top are our offsets off UIParent's corner.
			f:SetScale(s / f:GetParent():GetEffectiveScale())
			f:ClearAllPoints()
			f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", l, t)
			f.psShare = shareOf(f.spec.group)
			f:SetSize(w, h)
			layout(f)
		end
	end
end
M.Place = place

-- Placed by Polestar: one piece per group (ns.Place, Movers.lua). Party and
-- bosses hang in a holder of ours (a plain frame, never hidden), stacked
-- GAP apart: its box is the group's.
local GAP = 10
local PIECES = {
	{ group = "player", key = "PolestarUIPlayerFrame", label = "Player frame", default = { "CENTER", "CENTER", -300, -250 } },
	{ group = "target", key = "PolestarUITargetFrame", label = "Target frame", default = { "CENTER", "CENTER", 300, -250 } },
	{ group = "targettarget", key = "PolestarUITargetToT", label = "Target of target", default = { "CENTER", "CENTER", 470, -300 } },
	{ group = "focus", key = "PolestarUIFocusFrame", label = "Focus frame", default = { "CENTER", "CENTER", -500, 100 } },
	{ group = "focustarget", key = "PolestarUIFocusToT", label = "Focus target", default = { "CENTER", "CENTER", -330, 50 } },
	{ group = "pet", key = "PolestarUIPetFrame", label = "Pet frame", default = { "CENTER", "CENTER", -340, -320 } },
	{ group = "party", label = "Party frames", key = "PolestarUIPartyFrames", holder = true, n = 4, default = { "LEFT", "LEFT", 20, 100 } },
	{ group = "boss", label = "Boss frames", key = "PolestarUIBossFrames", holder = true, n = 5, default = { "RIGHT", "RIGHT", -200, 100 } },
}
M.PIECES = PIECES
local holders, placers, firstOf = {}, {}, {}

-- The party's gap: GAP, or while its pets can show (the "showPartyPets"
-- option, or the dev show-all mode, which stands them in without it) room
-- for a pet (hung 4 under its member) and 8 under it.
local settledGap
local function partyGap()
	if not (GetCVarBool("showPartyPets") or ns.ShowingAll()) then return GAP end
	local _, ph = M.Size("partypet")
	return 4 + ph + 8
end

-- Our own size and stack, placed by Polestar (out of combat): a holder
-- takes its members' stack, so Move frames' box follows.
local function settle(f)
	local spec = f.spec
	local w, h = M.Size(spec.group)
	local gap = GAP
	if spec.party then gap = partyGap(); settledGap = gap end
	if spec.stack then
		f:SetScale(1)
		f:ClearAllPoints()
		f:SetPoint("TOPLEFT", f:GetParent(), "TOPLEFT", 0, -(spec.stack.index - 1) * (h + gap))
		local n = spec.boss and 5 or 4
		f:GetParent():SetSize(w, n * h + (n - 1) * gap)
	elseif spec.owner then
		-- Under its member, where the stock pet hangs under the stock member.
		f:ClearAllPoints()
		f:SetPoint("TOPLEFT", f:GetParent(), "BOTTOMLEFT", 8, -4)
	end
	f.psShare = shareOf(spec.group)
	f:SetSize(w, h)
	layout(f)
end
local function settleAll()
	for _, f in ipairs(frames) do if not byEditMode(f.spec.group) then settle(f) end end
end

-- Move frames' boxes (and its open panel) follow what changed.
local function refreshBoxes()
	local Movers = Polestar.Movers
	if Movers and Movers.Refresh then Movers.Refresh() end
end

-- A group's own frames settled on its size, nothing else: a slider's drag
-- runs this at each step. In combat after the fight.
local function settleGroup(group)
	if not ns.Enabled(KEY) then return end
	if InCombatLockdown() then
		pending = true
		return
	end
	if byEditMode(group) then return place() end
	for _, f in ipairs(frames) do
		-- The party's gap makes room for its pets.
		if f.spec.group == group or group == "partypet" and f.spec.party then settle(f) end
	end
end

-- A group's width, height and power share (nil: automatic).
local function resize(group, w, h, share)
	keepSize(sizes(), group, w, h, share)
	settleGroup(group)
end

-- The power line's share alone: the frame keeps its size, the health gets the rest.
local function setShare(group, share)
	if not specOf(group).power then return end
	local w, h = M.Size(group)
	resize(group, w, h, share and math.max(M.LIMITS.power[1], math.min(M.LIMITS.power[2], share)) or nil)
end

-- A group's look (unitLooks) changed: its frames laid out and painted, all
-- children of ours, so in a fight too.
-- `portrait`: it came or went (its model loads again, its unit may have changed since).
local function relook(group, portrait)
	if not ns.Enabled(KEY) then return end
	for _, f in ipairs(frames) do
		if f.spec.group == group then
			if portrait then f.psPortraitOf = nil end
			layout(f)
			paint(f)
		end
	end
end

-- Runs change() on a group's look, and shows it.
local function changeLook(group, change)
	local sp = specOf(group)
	local portrait = look(sp, "portrait")
	PolestarUIDB.unitLooks = PolestarUIDB.unitLooks or {}
	change(PolestarUIDB.unitLooks)
	relook(group, look(sp, "portrait") ~= portrait)
end

-- One choice of a group's look; nil, or what it would be anyway: none of its own. -> false for one it cannot have.
local function setLook(group, key, v)
	local sp = specOf(group)
	if not (sp and hasLook(sp, key)) then return false end
	if v ~= nil and key == "portrait" then
		v = v and true or false
	elseif v ~= nil then
		local known = false
		for _, c in ipairs(textsOf(sp, key)) do known = known or c.value == v end
		if not known then return false end
	end
	if v == defaultLook(sp, key) then v = nil end
	changeLook(group, function(all)
		local own = all[group] or {}
		own[key] = v
		all[group] = next(own) ~= nil and own or nil
	end)
	return true
end

-- For Move frames' Revert: the group's size in this layout and its look.
local function saveGroup(group)
	local size, own = sizes()[group], (PolestarUIDB.unitLooks or {})[group]
	return { size = size and copyTable(size), look = own and copyTable(own) }
end
local function restoreGroup(group, v)
	v = v or {}
	changeLook(group, function(all) all[group] = v.look end)
	sizes()[group] = v.size
	settleGroup(group)
end

-- What a group can set besides its width, height and scale, for Move frames'
-- panel and the settings' tab alike (ns.Place's `rows`): what its spec has.
-- set(nil): the default.
-- `boxes`: Move frames' boxes and panel follow a change (the settings).
function M.Rows(group, boxes)
	local sp, rows = specOf(group), {}
	local each = holders[group] and " Each frame's, not the whole group's." or ""
	local function add(r)
		local set = r.set
		if boxes then r.set = function(v) set(v) refreshBoxes() end end
		rows[#rows + 1] = r
	end
	if sp.power then
		add({ key = "power", label = "Power bar", inside = true, min = M.LIMITS.power[1] * 100, max = M.LIMITS.power[2] * 100, step = 1, format = "%d%%",
			help = "The bar for mana, rage, energy and the like: its part of the frame's height. Health gets the rest. 0 hides it, and its text." .. each,
			get = function() return math.floor(M.Power(group) * 100 + 0.5) end,
			set = function(v) setShare(group, v and v / 100) end,
			default = function() end }) -- automatic
	end
	local function choice(kind, key, label, help)
		if not hasLook(sp, key) then return end
		add({ kind = kind, key = key, label = label, help = help, look = true,
			choices = kind == "dropdown" and textsOf(sp, key) or nil,
			get = function() return look(sp, key) end,
			set = function(v) setLook(group, key, v) end,
			default = function() return defaultLook(sp, key) end })
	end
	choice("toggle", "portrait", "Portrait", "The unit's 3D model in a square beside the bars.")
	choice("dropdown", "healthText", "Health text", sp.party
		and "Missing health: what a hurt member lacks, nothing at full health. Dead, Ghost and Offline show whatever you pick."
		or "Game setting: as its Status Text options say (always, or on mouse-over)" .. ((sp.compact or sp.boss) and ", here the percent" or "")
			.. ". Any other choice always shows. Dead, Ghost and Offline show whatever you pick.")
	choice("dropdown", "powerText", "Power text",
		"Mana, rage, energy and the like as a number, in the middle of the power bar (none while that is hidden). Game setting: as its Status Text options say; any other choice always shows.")
	return rows
end

local function register(piece)
	local group, f = piece.group, firstOf[piece.group]
	local frame = holders[group] or f
	local function ours() return ns.Enabled(KEY) and not byEditMode(group) end
	local sp, wide, high = specOf(group), M.LIMITS.width, M.LIMITS.height
	placers[group] = ns.Place(piece.key, frame, { label = piece.label, scaled = ours, enabled = ours,
		default = function() return unpack(piece.default) end,
		page = KEY,
		resize = { w = sp.w, h = sp.h, minW = wide[1], maxW = wide[2], minH = high[1], maxH = high[2],
			help = piece.holder and "Each frame's, not the whole group's." or nil,
			get = function() return M.Size(group) end,
			set = function(w, h) resize(group, w, h, shareOf(group)) end },
		rows = function() return M.Rows(group) end,
		keep = { save = function() return saveGroup(group) end, restore = function(v) restoreGroup(group, v) end },
		-- Its first place in a layout: where the stock frame stands (its box,
		-- party member 1, boss 1), so an upgrade keeps Edit Mode's.
		-- Centred on it, as placed by Edit Mode.
		seed = function()
			local l, t, w, h, s = rectOf(f)
			if not l then return end
			local ww, wh = M.Size(group)
			l, t = l + (w - ww) / 2, t - (h - wh) / 2
			local k = s / UIParent:GetEffectiveScale()
			return "TOPLEFT", "BOTTOMLEFT", l * k, t * k, k
		end })
end

-- When ours show: always (the player), while the unit exists (the unit
-- watch), or by a state driver (party, targets of target). Party frames
-- stand down while Edit Mode's "Raid-Style Party Frames" is on, the targets
-- of target while the game's "Target of Target" option is off
-- (showTargetOfTarget). Out of combat only.
local function partyStandsDown()
	return EditModeManagerFrame and EditModeManagerFrame.UseRaidStylePartyFrames and EditModeManagerFrame:UseRaidStylePartyFrames()
end

local function watch(f, on)
	local spec = f.spec
	UnregisterUnitWatch(f)
	UnregisterStateDriver(f, "visibility")
	if on and spec.tot and GetCVar("showTargetOfTarget") == "0" then on = false end
	if on and (spec.party or spec.owner) and partyStandsDown() then on = false end
	if on and spec.owner and not GetCVarBool("showPartyPets") then on = false end
	if not on then return f:Hide() end
	if spec.show == "always" then
		f:Show()
	elseif spec.show == "watch" then
		RegisterUnitWatch(f)
	else
		RegisterStateDriver(f, "visibility", spec.show)
	end
end

-- Edit Mode shows the party and boss frames (its "Party Frames" option, the
-- boss container) and the pet frame with no unit there: ours stand in with
-- the player, as the game's do, until it closes.
-- While Move frames shows our boxes (ns.OnMoveMode), a frame placed by
-- Polestar with no unit stands in the same way, so its box has a frame.
local function standIn(f)
	local spec = f.spec
	local all = ns.ShowingAll() -- dev only (ns.ShowAll, Movers.lua): every frame, whatever the options
	if moving and ns.Enabled(KEY) and (all or not byEditMode(spec.group)) and spec.show ~= "always" and not ns.Clean(UnitExists(spec.unit)) then
		if all then return true end
		if spec.owner and not GetCVarBool("showPartyPets") then return false end
		return not ((spec.party or spec.owner) and partyStandsDown())
	end
	if not editing then return false end
	if spec.party then return EditModeManagerFrame.ArePartyFramesForcedShown and EditModeManagerFrame:ArePartyFramesForcedShown() and not partyStandsDown() end
	if spec.boss then return BossTargetFrameContainer and rawget(BossTargetFrameContainer, "isInEditMode") end
	if spec.unit == "pet" then return PetFrame and rawget(PetFrame, "isInEditMode") and not UnitExists("pet") end
	return false
end

local function preview(f)
	local want = standIn(f) and "player" or nil
	if want == f.psPreview then return end
	f.psPreview = want
	if want then
		UnregisterUnitWatch(f)
		UnregisterStateDriver(f, "visibility")
		f:SetAttribute("unit", "player")
		f:Show()
	else
		f:SetAttribute("unit", f.spec.unit)
		watch(f, ns.Enabled(KEY))
	end
	f.psPortraitOf = nil
	paint(f)
end

-- `snap`: other units may show now (paint).
function M.Apply(snap)
	if InCombatLockdown() then
		pending = true
		return
	end
	local on = ns.Enabled(KEY)
	for _, f in ipairs(frames) do
		roleset(f)
		veil(f, on)
		f.psPreview = nil
		f:SetAttribute("unit", f.spec.unit)
		watch(f, on)
		if moving then preview(f) end
	end
	if on then
		settleAll()
		for _, fn in pairs(placers) do fn() end
		place()
		paintAll(snap)
	end
end

-- "Placed by" for a group: "polestar" (nil) or "editmode"; applied now, or after the fight.
function M.Placement(group) return byEditMode(group) and "editmode" or "polestar" end
function M.SetPlacement(group, v)
	placement()[group] = v == "editmode" and "editmode" or nil
	if ns.Enabled(KEY) then M.Apply() end
	refreshBoxes() -- its box comes or goes while the mode is up
end

-- A group's size: nil keeps a side, false gives it its default; the power line
-- keeps its share. Live, in combat after the fight.
function M.SetSize(group, w, h)
	local sp, cw, ch = specOf(group), M.Size(group)
	if w == false then w = sp.w end
	if h == false then h = sp.h end
	resize(group, w or cw, h or ch, shareOf(group))
	refreshBoxes()
end

-- A group's power line: its share of the frame's height (0 to 0.5; 0: none),
-- its height, whether the player set it. SetPower(nil or false): automatic.
function M.Power(group)
	local _, h = M.Size(group)
	local share = shareOf(group)
	local p = lineOf(specOf(group), h, share)
	return share or p / h, p, share ~= nil
end
function M.SetPower(group, share)
	setShare(group, share)
	refreshBoxes()
end

-- A group's look: key "portrait" (true/false), "healthText", "powerText" (a
-- TEXTS value; a party's health "missing"); nil: it has no such thing.
function M.Look(group, key) return look(specOf(group), key) end
function M.SetLook(group, key, v)
	local ok = setLook(group, key, v)
	refreshBoxes()
	return ok
end

-- Stand-ins while Move frames is up; their unit (an attribute) waits out a fight.
-- Show-all (it calls this too) stands the party's pets in: the party restacks for them.
local function onMoveMode(on)
	moving = on
	if not ns.Enabled(KEY) then return end
	local function apply()
		for _, f in ipairs(frames) do preview(f) end
		if settledGap and partyGap() ~= settledGap then settleAll() end
	end
	if InCombatLockdown() then return ns.AfterCombat(apply, "unitframes:standin") end
	apply()
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------

local UNIT_EVENTS = {
	"UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_POWER_UPDATE", "UNIT_POWER_FREQUENT", "UNIT_MAXPOWER", "UNIT_DISPLAYPOWER",
	"UNIT_NAME_UPDATE", "UNIT_LEVEL", "UNIT_FACTION", "UNIT_CLASSIFICATION_CHANGED", "UNIT_PORTRAIT_UPDATE",
	"UNIT_MODEL_CHANGED", "UNIT_HEAL_PREDICTION", "UNIT_ABSORB_AMOUNT_CHANGED", "UNIT_HEAL_ABSORB_AMOUNT_CHANGED",
	"UNIT_THREAT_SITUATION_UPDATE", "UNIT_CONNECTION", "UNIT_FLAGS", "UNIT_PHASE", "UNIT_ENTERED_VEHICLE",
	"UNIT_EXITED_VEHICLE", "UNIT_TARGET", "UNIT_PET", "PLAYER_FLAGS_CHANGED", "INCOMING_SUMMON_CHANGED", "UNIT_OTHER_PARTY_CHANGED", "UNIT_HAPPINESS",
	"UNIT_IN_RANGE_UPDATE", "UNIT_THREAT_LIST_UPDATE", "PARTY_MEMBER_ENABLE", "PARTY_MEMBER_DISABLE",
	"UNIT_TARGETABLE_CHANGED",
}
local ALL_EVENTS = {
	"PLAYER_TARGET_CHANGED", "PLAYER_FOCUS_CHANGED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
	"PLAYER_ENTERING_WORLD", "EDIT_MODE_LAYOUTS_UPDATED", "UI_SCALE_CHANGED", "DISPLAY_SIZE_CHANGED", "CVAR_UPDATE",
	"GROUP_ROSTER_UPDATE", "INSTANCE_ENCOUNTER_ENGAGE_UNIT", "PLAYER_ROLES_ASSIGNED",
	"PLAYER_UPDATE_RESTING", "RAID_TARGET_UPDATE", "PARTY_LEADER_CHANGED", "READY_CHECK", "READY_CHECK_CONFIRM", "READY_CHECK_FINISHED",
}
-- The CVars read here (healthText, powerText, watch, partyGap), lower case: CVAR_UPDATE says the name as it was set.
local CVARS = { statustext = true, statustextdisplay = true, showpartypets = true, showtargetoftarget = true }
-- The unit tokens a frame of ours can show (shown), and the events that name one.
local TOKENS, UNIT_EVENT = {}, {}
for _, spec in ipairs(SPECS) do
	TOKENS[spec.unit] = true
	if spec.vehicle then TOKENS[spec.vehicle] = true end
end
for _, e in ipairs(UNIT_EVENTS) do UNIT_EVENT[e] = true end
-- What changes only a part of a frame (repaint), many times a second in a
-- fight. UNIT_POWER_UPDATE and _FREQUENT both come for most changes: both
-- are painted, as nothing clean says the second brings no newer value.
local PARTS = {
	UNIT_HEALTH = paintHealth, UNIT_MAXHEALTH = paintHealth,
	UNIT_HEAL_PREDICTION = paintPrediction, UNIT_ABSORB_AMOUNT_CHANGED = paintPrediction, UNIT_HEAL_ABSORB_AMOUNT_CHANGED = paintPrediction,
	UNIT_POWER_UPDATE = paintPower, UNIT_POWER_FREQUENT = paintPower, UNIT_MAXPOWER = paintPower,
}
-- What changes only the status icons: those repainted, not the bars.
local ICON_EVENTS = { PLAYER_UPDATE_RESTING = true, RAID_TARGET_UPDATE = true, PARTY_LEADER_CHANGED = true, READY_CHECK = true,
	READY_CHECK_CONFIRM = true, READY_CHECK_FINISHED = true }

-- The power cost of the player's cast, as the stock player frame predicts it
-- (UnitFrameManaCostPredictionBars_Update): the spell's cost in the power the
-- bar shows, from its start till it ends, kept while another cast still runs.
-- The cost may be secret: handed to the bar unread. A power type the client
-- keeps secret is taken to be the bar's.
local CAST_END = { UNIT_SPELLCAST_STOP = true, UNIT_SPELLCAST_FAILED = true, UNIT_SPELLCAST_INTERRUPTED = true, UNIT_SPELLCAST_SUCCEEDED = true }
local function castCost(event, spellID)
	local f = byUnit.player
	if not (f and f.cost) then return end
	if event == "UNIT_SPELLCAST_START" then
		local cost, power = 0, ns.Clean(UnitPowerType("player"))
		for _, c in ipairs(C_Spell and C_Spell.GetSpellPowerCost and C_Spell.GetSpellPowerCost(spellID) or {}) do
			local kind = ns.Clean(c.type)
			if kind == nil or kind == power then
				cost = c.cost
				break
			end
		end
		f.psCost = cost
	elseif not (UnitCastingInfo and ns.Clean(select(9, UnitCastingInfo("player")))) then
		f.psCost = nil
	end
	repaint(f, paintPower)
end

-- What brings another unit into a frame: its bars snap to it.
local UNIT_CHANGE = { PLAYER_TARGET_CHANGED = true, PLAYER_FOCUS_CHANGED = true, GROUP_ROSTER_UPDATE = true, UNIT_PET = true,
	UNIT_ENTERED_VEHICLE = true, UNIT_EXITED_VEHICLE = true, UNIT_TARGET = true, INSTANCE_ENCOUNTER_ENGAGE_UNIT = true }

local function onEvent(_, event, unit, _, spellID)
	if not ns.Enabled(KEY) then return end
	if event == "UNIT_SPELLCAST_START" or CAST_END[event] then
		if unit == "player" then castCost(event, spellID) end
		return
	end
	-- A unit no frame of ours shows (a nameplate, a raid member): nothing here. A secret token could be ours.
	local token = ns.Clean(unit)
	if token and UNIT_EVENT[event] and not TOKENS[token] then return end
	local part = PARTS[event]
	if part then
		for _, f in ipairs(frames) do
			if token == nil or shown(f) == token then repaint(f, part) end
		end
		return
	end
	unit = token -- compared below: never a secret
	if ICON_EVENTS[event] then
		if event == "READY_CHECK" then
			readyRound = readyRound + 1 -- a new check ends the last one's hold
			for _, f in ipairs(frames) do f.psReady = nil end
		elseif event == "READY_CHECK_FINISHED" then
			readyFinished(frames)
		end
		for _, f in ipairs(frames) do
			if f:IsVisible() and ns.Clean(UnitExists(shown(f))) then icons(f, shown(f)) end
		end
		return
	end
	if event == "UNIT_THREAT_SITUATION_UPDATE" or event == "UNIT_THREAT_LIST_UPDATE" then
		-- Only the threat cues. A threat list fires for every unit with one (the
		-- nameplates' too): only a frame with an underline showing it cares.
		if event == "UNIT_THREAT_LIST_UPDATE" and not (byUnit[unit] and byUnit[unit].underline) then return end
		return paintCues(unit)
	end
	if event == "UNIT_IN_RANGE_UPDATE" then
		-- Only the alpha: the range fade (its payload is secret; asked again).
		for _, f in ipairs(frames) do
			if f:IsVisible() and (token == nil or shown(f) == token) then setAlpha(f, stockAlpha(f) * ns.Fader.K(f)) end
		end
		return
	end
	if event == "UNIT_HAPPINESS" or (event == "UNIT_PET" and unit == "player") then
		-- The game's happiness icon sets its tooltip scripts again (PetHappinessIndicatorMixin:UpdateHappiness): its mouse stays off.
		C_Timer.After(0, function()
			local h = rawget(_G, "PetFrameHappiness")
			if h and ns.Enabled(KEY) then h:EnableMouse(false) end
		end)
		if event == "UNIT_HAPPINESS" then return end
	end
	local snap = UNIT_CHANGE[event]
	if snap and event ~= "UNIT_TARGET" and event ~= "INSTANCE_ENCOUNTER_ENGAGE_UNIT" then
		-- A unit may have changed under a secret GUID: its model again.
		for _, f in ipairs(frames) do if f.psPortraitOf == false then f.psPortraitOf = nil end end
	end
	if unit == "player" and (event == "UNIT_PET" or event == "UNIT_ENTERED_VEHICLE" or event == "UNIT_EXITED_VEHICLE") then
		-- The pet frame the game shows (a pet summoned, a vehicle) is laid out
		-- by the player's managed container: ours placed on it next frame.
		C_Timer.After(0, function() if InCombatLockdown() then pending = true else place() end end)
	end
	if event == "PLAYER_REGEN_ENABLED" then
		if pending then return M.Apply() end
		return paintAll()
	elseif event == "EDIT_MODE_LAYOUTS_UPDATED" or event == "UI_SCALE_CHANGED" or event == "DISPLAY_SIZE_CHANGED" or event == "PLAYER_ENTERING_WORLD" then
		-- Next frame: Edit Mode applies the new layout in its own handler of
		-- this event. A layout may switch Raid-Style Party Frames: shown again.
		C_Timer.After(0, function()
			if InCombatLockdown() then pending = true return end
			for _, f in ipairs(frames) do
				if f.spec.party or f.spec.owner then
					if not f.psPreview then watch(f, true) end -- a stand-in stays, while it still should (Edit Mode, Move frames)
					preview(f)
				end
			end
			place()
			paintAll()
		end)
		return
	elseif event == "CVAR_UPDATE" or event == "GROUP_ROSTER_UPDATE" then
		-- New party members get the game's frames from its pool: veiled too,
		-- and placed on them.
		if event == "CVAR_UPDATE" and not CVARS[(unit or ""):lower()] then return end
		if not InCombatLockdown() then return M.Apply(snap) end
		pending = true
		return paintAll(snap)
	end
	if event == "PLAYER_TARGET_CHANGED" or event == "PLAYER_FOCUS_CHANGED" or event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_ROLES_ASSIGNED"
		or event == "INSTANCE_ENCOUNTER_ENGAGE_UNIT"
		or event == "UNIT_ENTERED_VEHICLE" or event == "UNIT_EXITED_VEHICLE" then
		return paintAll(snap)
	end
	-- The player's level and faction colour every other unit's level and name (levelColor, identity).
	if unit == "player" and (event == "UNIT_LEVEL" or event == "UNIT_FACTION") then return paintAll() end
	if event == "UNIT_PET" then
		if byUnit.pet then paint(byUnit.pet, true) end
		for _, f in ipairs(frames) do if f.spec.owner and f.spec.owner == unit then paint(f, true) end end -- a member's new pet
	end
	for _, f in ipairs(frames) do
		if unit == nil or shown(f) == unit then
			if event == "UNIT_PORTRAIT_UPDATE" or event == "UNIT_MODEL_CHANGED" then f.psPortraitOf = nil end
			paint(f)
		end
	end
	if event == "UNIT_TARGET" then
		if unit == "target" and byUnit.targettarget then paint(byUnit.targettarget, true) end
		if unit == "focus" and byUnit.focustarget then paint(byUnit.focustarget, true) end
	end
end

-- While Edit Mode is open (the driver's OnUpdate, set only then), ours
-- follow the stock boxes the player drags, and stand in for the frames Edit
-- Mode shows with no unit.
local function onUpdate()
	if editing and not InCombatLockdown() then
		for _, f in ipairs(frames) do preview(f) end
		place()
	end
end

function M.Enable()
	if not built then
		built = true
		-- The stars are gone (the B1 look): a saved Stars choice is dropped.
		if PolestarUIDB.unitframes then PolestarUIDB.unitframes.sparkle = nil end
		for _, piece in ipairs(PIECES) do
			if piece.holder then
				local spec = specOf(piece.group)
				local h = CreateFrame("Frame", piece.key, UIParent)
				h:SetSize(spec.w, piece.n * spec.h + (piece.n - 1) * GAP)
				holders[piece.group] = h
			end
		end
		for _, spec in ipairs(SPECS) do
			local f = build(spec, holders[spec.group] or (spec.owner and byUnit[spec.owner]))
			firstOf[spec.group] = firstOf[spec.group] or f
		end
		for _, piece in ipairs(PIECES) do register(piece) end
		-- The HUD fade at rest (Modules/Fader.lua); a frame hanging off another (the target's target) fades with it.
		-- Not the party frames: they show only in a group, where the group's health is wanted at a glance.
		for _, f in ipairs(frames) do
			if not f.spec.owner and not f.spec.party then
				ns.Fader.Add(f, KEY, "rest", function(k) if f:IsVisible() then setAlpha(f, stockAlpha(f) * k) end end)
			end
		end
		ns.OnMoveMode(onMoveMode)
		-- Another layout: its sizes (and places, Movers.lua).
		ns.OnPlaces(function()
			if not ns.Enabled(KEY) then return end
			if InCombatLockdown() then pending = true else settleAll() place() end
		end)
		driver = CreateFrame("Frame")
		for _, e in ipairs(UNIT_EVENTS) do driver:RegisterEvent(e) end
		for _, e in ipairs(ALL_EVENTS) do driver:RegisterEvent(e) end
		for _, e in ipairs({ "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_SUCCEEDED" }) do
			driver:RegisterUnitEvent(e, "player")
		end
		driver:SetScript("OnEvent", onEvent)
		EventRegistry:RegisterCallback("EditMode.Enter", function()
			editing = ns.Enabled(KEY)
			driver:SetScript("OnUpdate", editing and onUpdate or nil)
			onUpdate()
		end, M)
		EventRegistry:RegisterCallback("EditMode.Exit", function()
			editing = false
			driver:SetScript("OnUpdate", nil)
			if not ns.Enabled(KEY) then return end
			if InCombatLockdown() then pending = true return end -- the stand-ins go back after the fight (M.Apply)
			for _, f in ipairs(frames) do preview(f) end
			place()
			paintAll()
		end, M)
		Theme.OnChanged(function()
			paintFills() -- the dark fill is a texture of ours: whatever the switch
			if not ns.Enabled(KEY) then return end
			paintAll()
		end)
		Polestar.On("SETTING_CHANGED", function(path)
			if (path == M.MISSING or path == "") and ns.Enabled(KEY) then paintAll() end
		end)
	end
	M.Apply()
end

---------------------------------------------------------------------------
-- Settings (/pui unitframes): a small page of our own
---------------------------------------------------------------------------

local OPTIONS = "PolestarUIUnitFramesOptions"
local page

local function setOpt(k, v)
	if v == nil then v = DEFAULTS[k] end
	opts()[k] = v
	for _, f in ipairs(frames) do layout(f) end
	paintAll()
end

M.Option, M.SetOption = opt, setOpt

-- The missing-health colour (a Polestar colour setting with an opacity,
-- { r, g, b, a }): alpha, tint for H.SetTrack, over every frame's own
-- track; unset: nil (an NPC's reaction tint, a player's shade: track).
M.MISSING = "polestarui.missingHealth"
-- Polestar's options page drops a row whose key has no default (Options.lua `available`): false = unset.
if Polestar.RegisterDefaults then Polestar.RegisterDefaults("polestarui", { missingHealth = false }) end
function M.MissingTrack()
	local c = Polestar.Get(M.MISSING)
	if type(c) ~= "table" or type(c[1]) ~= "number" then return nil end
	return c[4] or 1, { c[1], c[2], c[3] }
end

local function buildOptions()
	local f = ns.Shell(OPTIONS, { sidebar = 0, width = 520, height = 360 })
	-- Off Polestar's layer (as the setup), so it shows while Polestar is hidden;
	-- before CloseOnEscape, which skips a window under the hidden layer.
	ns.OffLayer(f)
	ns.Plain(f)
	ns.WindowMenu(f, KEY)
	Polestar.CloseOnEscape(OPTIONS)
	W.ShellTitle(f, "Unit frames", "Move them with /pui move")
	W.ShellTabs(f, nil)
	local body = f.Content
	local y = 0
	local function row(r)
		r:SetPoint("TOPLEFT", body, "TOPLEFT", 0, -y)
		r:SetPoint("TOPRIGHT", body, "TOPRIGHT", 0, -y)
		y = y + (r:GetHeight() > 0 and r:GetHeight() or W.RowH())
		return r
	end
	f.smooth = row(W.Toggle(body, "Smooth bars", nil, "Health and power glide to a new value instead of jumping.", nil,
		{ get = function() return opt("smooth") end, set = function(v) setOpt("smooth", v) end }))
	f.range = row(W.Toggle(body, "Fade out of range", nil, "Party members and their pets out of range at 45% opacity, as the game's raid-style frames show them.", nil,
		{ get = function() return opt("range") end, set = function(v) setOpt("range", v) end }))
	f.trail = row(W.Toggle(body, "Damage trail", nil, "Health just lost stays red for a moment, then drains away.", nil,
		{ get = function() return opt("trail") end, set = function(v) setOpt("trail", v) end }))
	-- Portraits, sizes and texts are each group's own: on the settings' tab, and a right-click in Move frames.
	f.each = W.Button(body, "Portrait, sizes and text of each frame", function() ns.ShowSettings(KEY) end, { width = 300, height = 28 })
	f.each:SetPoint("TOPLEFT", body, "TOPLEFT", 12, -(y + 12))
	W.ShellBody(f, y + 52)
	return f
end

function M.Show()
	page = page or buildOptions()
	page:Show()
	for _, k in ipairs({ "smooth", "trail", "range" }) do
		if page[k].Refresh then page[k]:Refresh() end
	end
end

ns.Module(KEY, M)
