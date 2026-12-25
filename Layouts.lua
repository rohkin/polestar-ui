-- Screen layouts to start from (the setup page, the Layout tab): Tank,
-- Physical DPS, Caster DPS, Healer, Minimal (ns.SuggestedLayout: the one for
-- the player's class and specialization). One picked is written whole: an Edit Mode layout named
-- "Polestar: UI" (the game's own pieces: bars, chat, minimap, cast bar,
-- cooldowns, the stock unit frames' boxes), our pieces' places and the unit
-- frames' sizes in it (Movers.lua, UnitFrames.lua), and UI scale 0.65,
-- the scale every offset below was laid out at. A reload finishes it.
--
-- Edit Mode keeps at most 5 layouts per type (account, character): the
-- presets share one layout, an account one while there is room, else this
-- character's; with both full, nothing is written and a line says so.
-- C_EditMode.SaveLayouts / SetActiveLayout are not protected (out of combat).
-- The base is the game's Modern preset: what a preset does not name stays
-- as Modern has it. Every name is looked up in the client's enums at apply
-- time; a name the client lacks is skipped.
-- PolestarUIDB.layoutPreset: the preset last applied (the Layout tab's choice).

local ADDON, ns = ...
if ns.tooOld then return end

local NAME, SCALE = "Polestar: UI", 0.65
-- One inset from the screen's left and right edges (UI units at SCALE), shared by every piece that
-- stands on one: on the left the chat (its floor: Edit Mode keeps the chat's box, the tab column beside
-- it included, on screen, so it shows ~32 in, measured 33 in game, whatever its offset says), the micro
-- menu, the party and raid frames and the guide window; on the right their mirrors, the loot window,
-- the bag bar, the loot feed and the minimap.
local EDGE = 32
-- The main chat's box in the Modern layout (its ChatFrame1, UI units at SCALE), mirrored by the loot window.
local CHAT_W, CHAT_H, CHAT_X, CHAT_Y = 429, 260, EDGE, 64
-- Polestar's guide window (its top left, from the screen's top left) and arrow (its top, from the screen's top).
-- Its top on the minimap's (58 down), its left on the chat's.
local GUIDE_X, GUIDE_TOP, ARROW_TOP = EDGE, 58, 110
-- The Modern minimap's right inset (its cluster at the corner; moved EDGE - MINIMAP_RIGHT in below) and a top just under it.
local MINIMAP_RIGHT, TRACKER_TOP = 28, 270
-- The micro menu's first plate stands 4 in from its button's edge (MicroMenu.lua INSET), 3 at Size 75%.
local MICRO_PLATE = 3
-- Between neighbours.
local GAP = 10
-- The bottom row's foot (the main bar, the micro menu, the bag bar): one inset from the screen's bottom.
local BOTTOM = 20
-- Over the bars (the pet, stance and possess bars): bar 3's top (116 + 45 high) and 8.
local OVER_BARS = 116 + 45 + 8
-- The loot window's header over its top (Chat.lua HEADER; the chat's tab row stands there too) and
-- the HUD tooltip's foot 8 over it, on the right inset.
local LOOT_HEAD = 32
local TOOLTIP_Y = CHAT_Y + CHAT_H + LOOT_HEAD + 8
-- The loot feed (LootFeed.lua: 300 wide, 6 rows 200 high) on EDGE, its middle 60 over the screen's.
-- The boss column (5 x 30 + 4 x 10 = 190 high, 200 wide) GAP left of it, level with it: its foot
-- 35 under the middle, over every preset's focus target by 20 or more.
local FEED_W, FEED_Y, BOSS_W, BOSS_H = 300, 60, 200, 190
local BOSS = { "RIGHT", "RIGHT", -(EDGE + FEED_W + GAP), FEED_Y }
-- The party frames: a holder of 4 (4 x 34 + 3 x 10 = 166 high; 62 apart with pets shown,
-- UnitFrames.lua), its left on EDGE, its middle a little over the screen's.
local PARTY = { "LEFT", "LEFT", EDGE, 80 }

-- Edit Mode entries: { system, index|false, point, relativeTo, relativePoint, x, y, settings }.
-- Offsets in UI units at SCALE (UIParent 1182 high).
local function S(system, index, point, rel, relPoint, x, y, settings)
	return { system, index, point, rel, relPoint, x, y, settings }
end
local function C(system, index, x, y, settings) return S(system, index, "CENTER", "UIParent", "CENTER", x, y, settings) end
local function B(system, index, x, y, settings) return S(system, index, "BOTTOM", "UIParent", "BOTTOM", x, y, settings) end
-- Settings only: the system stays where the layout has it.
local function T(system, index, settings) return S(system, index, nil, nil, nil, nil, nil, settings) end
-- The three swing timers stacked down from (x, y). `vis`: when they show, an
-- EditModeSwingTimerVisibility name (default in fights only), or a function
-- naming one when the preset is written. Hidden ones still get a place
-- (Edit Mode shows them there, and a player who turns them on finds them sensible).
local function swings(t, x, y, vis)
	for i, idx in ipairs({ "MainHand", "OffHand", "Ranged" }) do
		t[#t + 1] = C("SwingTimer", idx, x, y - (i - 1) * 18, { Visibility = vis or "InCombat" })
	end
	return t
end
-- Minimal's swing timers: none for a class that never swings (the wand's
-- Ranged timer ticks for nothing), in fights for the others.
local NO_SWING = { MAGE = true, WARLOCK = true, PRIEST = true }
local function swingsForClass()
	local _, class = UnitClass("player")
	return NO_SWING[class] and "Hidden" or "InCombat"
end

-- Bars 6 and 7's strips: horizontal, one row of 12, Icon Size 50% (Edit Mode's least, stored as its
-- slider step: (50 - 50) / 10 = 0), padding 2 (the least), always shown, empty buttons too.
local STRIP = { Orientation = 0, NumRows = 1, NumIcons = 12, IconSize = 0, IconPadding = 2,
	VisibleSetting = "Always", AlwaysShowButtons = 1 }

-- What every preset starts from (Minimal hides some bars): the bars stacked at the bottom centre,
-- side bars 4 and 5 beside them (bars 6 and 7 under those), chat at the bottom left over the micro menu
-- and bags, the bottom right left free for the loot window and the damage
-- meter, experience along the top.
local function common(extra)
	local t = {
		-- The game's bar art (gryphons, end caps, the page arrows) off: ours dress the buttons.
		B("ActionBar", "MainBar", 0, BOTTOM, { VisibleSetting = "Always", HideBarArt = 1, HideBarScrolling = 1 }),
		T("MainActionBarEndCap", "EndCapLeft", { Hidden = 1 }),
		T("MainActionBarEndCap", "EndCapRight", { Hidden = 1 }),
		-- Under the character only the class resource (combo points, runes...): health and power are on the player frame.
		T("PersonalResourceDisplay", false, { HideHealth = 1, HidePower = 1 }),
		-- Tooltips over the loot window and its header, not on them, on the right inset. Not anchored to
		-- the loot window itself: it is any chat window (or none), and Edit Mode needs a frame that exists.
		S("HudTooltip", false, "BOTTOMRIGHT", "UIParent", "BOTTOMRIGHT", -EDGE, TOOLTIP_Y),
		B("ActionBar", "Bar2", 0, 68),
		B("ActionBar", "Bar3", 0, 116),
		-- The pet bar centred over the bars, the stance bar GAP left of it (both show for some classes),
		-- the possess bar centred in their place.
		B("ActionBar", "PetActionBar", 0, OVER_BARS),
		S("ActionBar", "StanceBar", "BOTTOMRIGHT", "PetActionBar", "BOTTOMLEFT", -GAP, 0),
		B("ActionBar", "PossessActionBar", 0, OVER_BARS),
		-- The tracked buff bars (they grow up from their foot) GAP left of the boss column, feet level:
		-- over every preset's focus row, clear of the centre's cooldowns.
		S("CooldownViewer", "BuffBar", "BOTTOMRIGHT", "UIParent", "RIGHT", BOSS[3] - BOSS_W - GAP, BOSS[4] - BOSS_H / 2),
		-- Side bars 4 and 5 as 6x2 blocks either side of bars 2 and 3 (the right edge stays free).
		B("ActionBar", "RightBar1", -437, 68, { Orientation = 0, NumRows = 2 }),
		B("ActionBar", "RightBar2", 437, 68, { Orientation = 0, NumRows = 2 }),
		-- Bars 6 and 7 as one-row strips of 12 half-size icons 4 under the side blocks (the player's own
		-- setup, read in game), anchored to them: bar 6 under bar 4 (MultiBarRight), right edges level,
		-- bar 7 under bar 5 (MultiBarLeft), left edges level; their feet ~42 up, over the bottom row's (20).
		-- The game's own switches for every bar are set as the preset is written (ns.ApplyLayout).
		S("ActionBar", "ExtraBar1", "TOPRIGHT", "MultiBarRight", "BOTTOMRIGHT", 0, -4, STRIP),
		S("ActionBar", "ExtraBar2", "TOPLEFT", "MultiBarLeft", "BOTTOMLEFT", 0, -4, STRIP),
		-- Bar 8 (MultiBar7) has no place: hidden, and its game switch off (ns.ApplyLayout).
		T("ActionBar", "ExtraBar3", { VisibleSetting = "Hidden" }),
		-- Taller than Modern's (169): the damage meter swaps in on the loot window, its mirror, and
		-- shows a group's worth of rows (Edit Mode keeps the height as hundreds and the rest).
		S("ChatFrame", false, "BOTTOMLEFT", "UIParent", "BOTTOMLEFT", 20, 64,
			{ HeightHundreds = math.floor(CHAT_H / 100), HeightTensAndOnes = CHAT_H % 100 }),
		-- The micro menu and bag bar small (75%: Size 1 of 70-150 in 5s; the bags' 0 of 75-...), each
		-- under its window on the chat's and the loot window's outer edges: side by side they are
		-- wider than the chat and ran into side bar 4.
		-- Both on EDGE, as the chat over the one and the loot window over the other.
		-- Their feet on the bars' (BOTTOM).
		S("MicroMenu", false, "BOTTOMLEFT", "UIParent", "BOTTOMLEFT", EDGE - MICRO_PLATE, BOTTOM, { Size = 1 }),
		S("Bags", false, "BOTTOMRIGHT", "UIParent", "BOTTOMRIGHT", -EDGE, BOTTOM, { Size = 0 }),
		-- The minimap in from the corner to EDGE (the buffs, anchored to it, follow).
		S("Minimap", false, "TOPRIGHT", "UIParent", "TOPRIGHT", -(EDGE - MINIMAP_RIGHT), 0),
		-- Experience and reputation along the top, the buffs and debuffs under both.
		S("StatusTrackingBar", "StatusTrackingBar1", "TOP", "UIParent", "TOP", 0, -2),
		S("StatusTrackingBar", "StatusTrackingBar2", "TOP", "UIParent", "TOP", 0, -22),
		-- The buffs' top on the minimap's top, the debuffs under them.
		S("AuraFrame", "BuffFrame", "TOPRIGHT", "Minimap", "TOPLEFT", -14, 0),
		S("AuraFrame", "DebuffFrame", "TOPRIGHT", "BuffFrame", "BOTTOMRIGHT", 0, -10),
		-- Under the guide window (top left, POLESTAR below), on the party frames' edge.
		S("UnitFrame", "Raid", "TOPLEFT", "UIParent", "TOPLEFT", EDGE, -420),
	}
	for _, e in ipairs(extra) do t[#t + 1] = e end
	return t
end

-- Our pieces (ns.Place keys): { point, relPoint, x, y } in UIParent's units.
-- The loot feed on EDGE, as the minimap over it and the bag bar under it.
local function places(t)
	t.PolestarUILootFeed = t.PolestarUILootFeed or { "RIGHT", "RIGHT", -EDGE, FEED_Y }
	return t
end

local function join(t, more)
	for _, e in ipairs(more) do t[#t + 1] = e end
	return t
end

-- The stock unit frame's box where ours stands (so "Placed by Edit Mode" keeps the preset).
local function unit(index, x, y, settings) return C("UnitFrame", index, x, y, settings) end

-- The unit frames' own sizes (UnitFrames.lua's specs: keep in step), for a group a preset does not size.
local UNIT_SIZE = { player = { 220, 32 }, target = { 220, 32 }, focus = { 150, 22 },
	targettarget = { 110, 18 }, focustarget = { 110, 18 }, pet = { 110, 18 } }
-- Room under the focus for its first aura line before the gap to the target: the aura row hangs 3
-- under the frame and wraps downward (Auras.lua), the player's own auras 26 high. A focus with more
-- than a line of auras (5 of the player's, 6 others', at 150 wide) runs them onto the target's top.
local FOCUS_AURAS = 3 + 26

-- A preset's unit frames from the player's and the target's centres (UIParent's centre, UI units)
-- and its sizes, so neighbours keep GAP whatever the sizes (a place is a centre off UIParent's,
-- Movers.lua: nothing of ours anchors to another frame, so the anchoring is done here):
-- - the target of target beside the target on its right, tops level;
-- - the focus over the target, left edges level, its first aura line (FOCUS_AURAS) and GAP between;
-- - the focus target beside the focus as the target of target beside the target;
-- - the pet under the player, left edges level (`pet` "under"), or beside it on its left, tops level ("left").
-- `party`: the stock party's Edit Mode entry, if not the default one on PARTY.
-- -> Edit Mode entries (the stock boxes, centred where ours are) and our places.
local function units(sizes, px, py, tx, ty, pet, party)
	local function size(g)
		local s = sizes[g] or UNIT_SIZE[g]
		return s[1], s[2]
	end
	-- The centre of a w2 x h2 frame GAP right of one w x h at (x, y), tops level.
	local function beside(x, y, w, h, w2, h2) return x + w / 2 + GAP + w2 / 2, y + h / 2 - h2 / 2 end
	local pw, ph = size("player")
	local tw, th = size("target")
	local fw, fh = size("focus")
	local ttx, tty = beside(tx, ty, tw, th, size("targettarget"))
	local fx, fy = tx - tw / 2 + fw / 2, ty + th / 2 + FOCUS_AURAS + GAP + fh / 2
	local ftx, fty = beside(fx, fy, fw, fh, size("focustarget"))
	local ew, eh = size("pet")
	local ex, ey
	if pet == "left" then
		ex, ey = px - pw / 2 - GAP - ew / 2, py + ph / 2 - eh / 2
	else
		ex, ey = px - pw / 2 + ew / 2, py - ph / 2 - GAP - eh / 2
	end
	local systems = {
		unit("Player", px, py), unit("Target", tx, ty), unit("Focus", fx, fy), unit("Pet", ex, ey),
		party or S("UnitFrame", "Party", PARTY[1], "UIParent", PARTY[2], PARTY[3], PARTY[4], { UseRaidStylePartyFrames = 0 }),
		S("UnitFrame", "Boss", BOSS[1], "UIParent", BOSS[2], BOSS[3], BOSS[4]),
	}
	local function at(x, y) return { "CENTER", "CENTER", x, y } end
	return systems, places({
		PolestarUIPlayerFrame = at(px, py), PolestarUITargetFrame = at(tx, ty), PolestarUITargetToT = at(ttx, tty),
		PolestarUIFocusFrame = at(fx, fy), PolestarUIFocusToT = at(ftx, fty), PolestarUIPetFrame = at(ex, ey),
		PolestarUIPartyFrames = { unpack(PARTY) }, PolestarUIBossFrames = { unpack(BOSS) },
	})
end

-- Tank: a larger frame of yours and the target's (and a larger target of target: whom the enemy hits),
-- the pet beside yours (the resource and cooldowns are under it).
local TANK_SIZES = { player = { 250, 36 }, target = { 250, 36 }, targettarget = { 140, 22 } }
local tankUnits, tankPlaces = units(TANK_SIZES, 0, -135, 380, -135, "left")
-- Physical and Caster DPS: the same screen but for the cast bar (and the swing timers).
local dpsUnits, dpsPlaces = units({}, -300, -200, 300, -200, "under")
local function dps(castBar)
	return common(join({
		castBar,
		C("PersonalResourceDisplay", false, 0, -140),
		C("CooldownViewer", "Essential", 0, -183),
		C("CooldownViewer", "Utility", 0, -231),
		C("CooldownViewer", "BuffIcon", 0, -95),
	}, dpsUnits))
end
-- Healer: the game's raid-style party in a row under the character (ours stand down while it is on).
local healerUnits, healerPlaces = units({}, -420, -150, 420, -150, "under",
	S("UnitFrame", "Party", "TOPLEFT", "UIParent", "CENTER", -250, -100, { UseRaidStylePartyFrames = 1, UseHorizontalGroups = 1 }))
-- Minimal: slim frames, in the default ones' proportions (focus and targets of target a step under the target).
local MINIMAL_SIZES = { player = { 170, 26 }, target = { 170, 26 }, focus = { 130, 20 },
	targettarget = { 100, 16 }, focustarget = { 100, 16 }, pet = { 100, 16 } }
local minimalUnits, minimalPlaces = units(MINIMAL_SIZES, -190, -160, 190, -160, "under")

-- Caster DPS's cast bar at Edit Mode's largest Bar Size (150%: stored as its
-- step, (150 - 100) / 10; the game scales the bar, ours a child of it, and keeps
-- the anchor's offsets in UIParent's units). Ours is 20 units from the stock
-- bar's top, the stock bar 11 high and placed by its centre: at 150% its top
-- is 8 over the centre and its foot 22 under. Under the Utility cooldowns
-- (30 high at -231, foot -246): top 9 under them, at -255, so the centre -263;
-- the hidden swing timers' places 12 under its foot (-285).
local CASTER_BAR_SIZE, CASTER_BAR_Y = 5, -263

-- The middle column, stacked 8 or more apart, from the heights measured in game (UI units at SCALE):
-- resource display 15, Essential cooldowns 50, Utility 30, buff icons 40, swing timers 15 (18 apart);
-- the cast bar (100%) 5.5 over its centre to 14.5 under (ours hangs 20 from the stock bar's top).
-- Its foot 8 or more over the pet bar's top (OVER_BARS + 30: 392 under the middle): centred at -368.
local CAST_Y = -368

local PRESETS = {
	{ key = "tank", label = "Tank",
		help = "A wide frame of yours in the middle with your debuffs over it and your defensives under it; the target and its target in a row beside it.",
		systems = swings(common(join({
			C("CastBar", false, 0, CAST_Y, { LockToPlayerFrame = 0 }),
			S("AuraFrame", "DebuffFrame", "TOP", "UIParent", "CENTER", 0, -72),
			C("PersonalResourceDisplay", false, 0, -170),
			C("CooldownViewer", "Utility", 0, -202),
			C("CooldownViewer", "Essential", 0, -250),
			-- Under the pet, right edges level (-135) and 8 under its foot (-135), clear of your frame
			-- (growing left from its top right): the column under yours holds no more with 8 between.
			S("CooldownViewer", "BuffIcon", "TOPRIGHT", "UIParent", "CENTER", -135, -143),
		}, tankUnits)), 0, -291),
		places = tankPlaces,
		sizes = TANK_SIZES },
	-- Melee and hunters (the Ranged swing timer is the auto shot's).
	{ key = "physical", label = "Physical DPS",
		help = "For melee and hunters: your frames and the target's either side under your character, cooldowns and resource between them, swing timers in fights, the cast bar over the bars.",
		systems = swings(dps(C("CastBar", false, 0, CAST_Y, { LockToPlayerFrame = 0 })), 0, -268),
		places = dpsPlaces,
		sizes = {} },
	{ key = "caster", label = "Caster DPS",
		help = "For spellcasters: your frames and the target's either side under your character, cooldowns and resource between them, a larger cast bar right under the cooldowns, no swing timers.",
		systems = swings(dps(C("CastBar", false, 0, CASTER_BAR_Y, { LockToPlayerFrame = 0, BarSize = CASTER_BAR_SIZE })), 0, -304, "Hidden"),
		places = dpsPlaces,
		sizes = {} },
	{ key = "healer", label = "Healer",
		help = "The game's raid-style party in a row under your character and the raid frames in a block there, your frame and the target's out to the sides.",
		systems = swings(common(join({
			-- Over the party row and the raid block (their tops 100 under the middle). The raid as
			-- the game's columns of 5 at its least frame size (72 x 36: Edit Mode stores each as the
			-- step over its least, 0), centred by its top (the container shrinks to its groups):
			-- 8 groups 576 wide, between your frame and the target's, foot 292 under the middle.
			-- ("Use Horizontal Groups" is the party's alone: the raid reads its display type.)
			-- Under it the cast bar (8 below), then Utility and Essential side by side, tops level
			-- 8 under our cast bar (20 high: stacked, Essential would reach into the pet bar's place).
			C("PersonalResourceDisplay", false, 0, -84),
			C("CooldownViewer", "BuffIcon", 0, -48),
			S("UnitFrame", "Raid", "TOP", "UIParent", "CENTER", 0, -100,
				{ RaidGroupDisplayType = 0, FrameWidth = 0, FrameHeight = 0 }),
			C("CastBar", false, 0, -306, { LockToPlayerFrame = 0 }),
			S("CooldownViewer", "Utility", "TOPRIGHT", "UIParent", "CENTER", -4, -329),
			S("CooldownViewer", "Essential", "TOPLEFT", "UIParent", "CENTER", 4, -329),
		-- No swing timers (beside the cast bar they read as one more bar to watch; a wand's ticks for nothing);
		-- their hidden place under the target frame, clear of Essential.
		}, healerUnits)), 420, -273, "Hidden"),
		places = healerPlaces,
		sizes = {} },
	{ key = "minimal", label = "Minimal",
		help = "One action bar (two more in fights, the side bars hidden), slim frames close to your character, nothing else in the middle.",
		systems = swings(common(join({
			B("ActionBar", "Bar2", 0, 68, { VisibleSetting = "InCombat" }),
			B("ActionBar", "Bar3", 0, 116, { VisibleSetting = "InCombat" }),
			B("ActionBar", "RightBar1", 0, 0, { VisibleSetting = "Hidden" }),
			B("ActionBar", "RightBar2", 0, 0, { VisibleSetting = "Hidden" }),
			-- Bars 6 and 7 hidden with the side blocks they hang under (bars 4 to 8's game switches off,
			-- bars 2 and 3's on: In combat needs them on).
			T("ActionBar", "ExtraBar1", { VisibleSetting = "Hidden" }),
			T("ActionBar", "ExtraBar2", { VisibleSetting = "Hidden" }),
			C("CastBar", false, 0, -342, { LockToPlayerFrame = 0 }),
			C("PersonalResourceDisplay", false, 0, -131),
			-- Over the focus row (its top 88 under the middle): between the slim frames it would stand 3 from the focus.
			C("CooldownViewer", "BuffIcon", 0, -60),
			-- 8 under the slim frames' feet (-173): the cooldowns are wider than the gap between them.
			C("CooldownViewer", "Essential", 0, -206),
			C("CooldownViewer", "Utility", 0, -254),
		}, minimalUnits)), 0, -285, swingsForClass),
		places = minimalPlaces,
		sizes = MINIMAL_SIZES },
}
ns.LAYOUTS = PRESETS
ns.LAYOUT_NAME, ns.LAYOUT_SCALE = NAME, SCALE
-- The measures above the wireframe (LayoutPreview.lua) draws the presets with, so it keeps in step:
-- the chat's box { w, h, x, y }, the minimap's right inset in its cluster and its top from the screen's,
-- the loot feed's, boss column's and party holder's sizes (the party frames 140 wide, UnitFrames.lua), the unit frames' own.
ns.LAYOUT_GEOMETRY = { EDGE = EDGE, CHAT = { CHAT_W, CHAT_H, CHAT_X, CHAT_Y }, MINIMAP_RIGHT = MINIMAP_RIGHT,
	MINIMAP_TOP = GUIDE_TOP, FEED = { FEED_W, 200 }, BOSS = { BOSS_W, BOSS_H }, PARTY = { 140, 4 * 34 + 3 * 10 },
	UNIT_SIZE = UNIT_SIZE }

-- Keys saved by earlier versions (PolestarUIDB.layoutPreset): "dps" is Physical DPS now.
local OLD_KEYS = { dps = "physical" }
local function preset(key)
	key = OLD_KEYS[key] or key
	for _, p in ipairs(PRESETS) do if p.key == key then return p end end
end
ns.LayoutPreset = preset

-- The preset for the player's class and specialization (the setup page marks
-- it): C_SpecializationInfo.GetSpecializationInfo's role (TANK, HEALER), then
-- for a damage dealer its primary stat (Intellect: a caster), else its spec ID
-- (Balance, Elemental) or class (Mage, Warlock, a Priest's damage is Shadow).
-- With no specialization to ask (none picked, selection off for the class, a
-- client without the API, or no role given), the class alone.
local INTELLECT = rawget(_G, "LE_UNIT_STAT_INTELLECT") or 4
local CASTER_SPECS = { [102] = true, [258] = true, [262] = true } -- Balance, Shadow, Elemental
local CASTER_CLASSES = { MAGE = true, WARLOCK = true, PRIEST = true }
local CLASS_LAYOUT = { MAGE = "caster", WARLOCK = "caster", PRIEST = "healer" }
function ns.SuggestedLayout()
	local _, class, classID = UnitClass("player")
	local S = rawget(_G, "C_SpecializationInfo")
	local spec = S and S.GetSpecialization and S.GetSpecializationInfo and S.GetSpecialization()
	local selectable = not (S and S.IsSpecSelectionEnabled and classID) or S.IsSpecSelectionEnabled(classID)
	if type(spec) == "number" and spec > 0 and selectable then
		local id, _, _, _, role, stat = S.GetSpecializationInfo(spec)
		local roleOf = rawget(_G, "GetSpecializationRole")
		if not role and roleOf then role = roleOf(spec) end
		if role == "TANK" then return "tank" end
		if role == "HEALER" then return "healer" end
		if role == "DAMAGER" then
			if stat then return stat == INTELLECT and "caster" or "physical" end
			return (CASTER_SPECS[id] or CASTER_CLASSES[class]) and "caster" or "physical"
		end
	end
	return CLASS_LAYOUT[class] or "physical"
end

local INDICES = { ActionBar = "EditModeActionBarSystemIndices", UnitFrame = "EditModeUnitFrameSystemIndices",
	AuraFrame = "EditModeAuraFrameSystemIndices", CooldownViewer = "EditModeCooldownViewerSystemIndices",
	StatusTrackingBar = "EditModeStatusTrackingBarSystemIndices", SwingTimer = "EditModeSwingTimerSystemIndices",
	MainActionBarEndCap = "EditModeMainActionBarEndCapSystemIndices", EncounterEvents = "EditModeEncounterEventsSystemIndices" }
local SETTINGS = { ActionBar = "EditModeActionBarSetting", UnitFrame = "EditModeUnitFrameSetting", CastBar = "EditModeCastBarSetting",
	SwingTimer = "EditModeSwingTimerSetting", MainActionBarEndCap = "EditModeMainActionBarEndCapSetting",
	PersonalResourceDisplay = "EditModePersonalResourceDisplaySetting", MicroMenu = "EditModeMicroMenuSetting", Bags = "EditModeBagsSetting",
	AuraFrame = "EditModeAuraFrameSetting", ChatFrame = "EditModeChatFrameSetting", Minimap = "EditModeMinimapSetting",
	ObjectiveTracker = "EditModeObjectiveTrackerSetting", StatusTrackingBar = "EditModeStatusTrackingBarSetting",
	DurabilityFrame = "EditModeDurabilityFrameSetting", TimerBars = "EditModeTimerBarsSetting",
	VehicleSeatIndicator = "EditModeVehicleSeatIndicatorSetting", ArchaeologyBar = "EditModeArchaeologyBarSetting",
	CooldownViewer = "EditModeCooldownViewerSetting", EncounterEvents = "EditModeEncounterEventsSetting",
	GroupFinder = "EditModeGroupFinderSetting", LossOfControl = "EditModeLossOfControlSetting", DamageMeter = "EditModeDamageMeterSetting" }
local VALUES = { VisibleSetting = "ActionBarVisibleSetting", Visibility = "EditModeSwingTimerVisibility" }

-- The game's own switches for bars 2 to 8 (Options, Action Bars, "Action Bar N"; GetActionBarToggles'
-- order, bar 2 first): a bar switched off there shows in no Edit Mode layout, and one switched on
-- shows wherever a layout left it. Every preset decides all seven, so it looks the same on every
-- character whatever was on before: a bar is on where the preset gives it an entry whose last
-- VisibleSetting is not Hidden (In combat counts as on), off where it is Hidden or the preset names
-- it not at all. Through SetActionBarToggles itself, not Settings.SetValue("PROXY_SHOW_ACTIONBAR_N"):
-- that runs the settings' callbacks (MultiActionBar_Update showing and hiding the protected bars) as
-- our code, tainted; the reload that follows shows them.
local TOGGLES = { Bar2 = 1, Bar3 = 2, RightBar1 = 3, RightBar2 = 4, ExtraBar1 = 5, ExtraBar2 = 6, ExtraBar3 = 7 }
-- -> { [1..7] = on } (bar i + 1).
function ns.LayoutBarToggles(p)
	local named, vis, on = {}, {}, {}
	for _, e in ipairs(p.systems) do
		local i = e[1] == "ActionBar" and TOGGLES[e[2]]
		if i then
			-- Settings pile up on the layout: the last VisibleSetting given stands.
			named[i] = true
			if e[8] and e[8].VisibleSetting ~= nil then vis[i] = e[8].VisibleSetting end
		end
	end
	for i = 1, 7 do on[i] = named[i] == true and vis[i] ~= "Hidden" end
	return on
end
-- Sets them (out of combat, as ns.ApplyLayout is); a call only when one changes.
local function setBars(p)
	local get, set = rawget(_G, "GetActionBarToggles"), rawget(_G, "SetActionBarToggles")
	if not (get and set) then return end
	local want, n, changed = ns.LayoutBarToggles(p), math.max(select("#", get()), 7), false
	local now = { get() }
	for i = 1, 7 do
		if not now[i] ~= not want[i] then changed = true end
	end
	for i = 8, n do want[i] = not not now[i] end -- a client with more: left as they are
	if changed then set(unpack(want, 1, n)) end
end

local function copy(t)
	local c = {}
	for k, v in pairs(t) do c[k] = type(v) == "table" and copy(v) or v end
	return c
end

local function findSystem(layout, system, index)
	for _, s in ipairs(layout.systems) do
		if s.system == system and (not index or s.systemIndex == index) then return s end
	end
end

local function setSetting(s, setting, value)
	s.settings = s.settings or {}
	for _, e in ipairs(s.settings) do
		if e.setting == setting then e.value = value; return end
	end
	s.settings[#s.settings + 1] = { setting = setting, value = value }
end

-- Edit Mode's saved layouts, for the ones who change them: ns.ApplyLayout here
-- and Modules/EditModeMovers.lua, nothing else. Out of combat, and not while Edit
-- Mode is open (its unsaved changes would go).
-- Active() -> info (C_EditMode.GetLayouts), the active layout in it (nil: a
-- preset, which cannot change), the presets (info.activeLayout counts them
-- first); nil while Edit Mode has none. Find(layout, system, index?) -> its
-- entry. Set(entry, setting, value): the value as saved. Save(info): saved and
-- made active; the game applies every system before it returns. INDICES,
-- SETTINGS: a system's name -> its enum of indices, of settings; TOGGLES: a bar's
-- index name -> its place in GetActionBarToggles.
local function activeLayout()
	local info = C_EditMode and C_EditMode.GetLayouts and C_EditMode.GetLayouts()
	local P = EditModePresetLayoutManager
	local presets = P and P.GetCopyOfPresetLayouts and P:GetCopyOfPresetLayouts()
	if not (info and info.activeLayout and presets) then return nil end
	return info, info.layouts[info.activeLayout - #presets], presets
end
local function saveLayouts(info)
	C_EditMode.SaveLayouts(info)
	C_EditMode.SetActiveLayout(info.activeLayout)
end
ns.EditLayout = { Active = activeLayout, Find = findSystem, Set = setSetting, Save = saveLayouts,
	INDICES = INDICES, SETTINGS = SETTINGS, TOGGLES = TOGGLES }

-- One entry onto the layout; false when the client lacks one of its names.
local function override(layout, e)
	local E = Enum
	local system = E.EditModeSystem and E.EditModeSystem[e[1]]
	if not system then return false end
	local index
	if e[2] then
		local idx = INDICES[e[1]] and E[INDICES[e[1]]]
		index = idx and idx[e[2]]
		if not index then return false end
	end
	local s = findSystem(layout, system, index)
	if not s then return false end
	if e[3] then
		s.anchorInfo = { point = e[3], relativeTo = e[4], relativePoint = e[5], offsetX = e[6], offsetY = e[7] }
		s.isInDefaultPosition = false
	end
	local names = SETTINGS[e[1]] and E[SETTINGS[e[1]]]
	for name, v in pairs(e[8] or {}) do
		local setting = names and names[name]
		if type(v) == "function" then v = v() end -- picked as the preset is written (Minimal's swing timers)
		if type(v) == "string" then v = VALUES[name] and E[VALUES[name]] and E[VALUES[name]][v] end
		if setting and v ~= nil then setSetting(s, setting, v) end
	end
	return true
end

-- The layout's systems: the Modern preset with the preset's entries on it.
function ns.LayoutSystems(p)
	local M = EditModePresetLayoutManager
	local base = M and M.GetCopyOfPresetLayouts and M:GetCopyOfPresetLayouts()
	base = base and base[1]
	if not base then return nil end
	local layout, skipped = copy(base), 0
	for _, e in ipairs(p.systems) do
		if not override(layout, e) then skipped = skipped + 1 end
	end
	return layout.systems, skipped
end

-- Where the preset goes in Edit Mode's list: the "Polestar: UI" layout if one
-- exists, else a new account layout, else a new character layout; nil when full.
-- -> index, type, new (to insert there). A new one goes after the last of its
-- type, as the game's (MakeNewLayout): the client keeps account layouts before
-- the character's, so one put behind those has another index after the reload.
local function slot(info)
	local T = Enum.EditModeLayoutType
	local max = Constants and Constants.EditModeConsts and Constants.EditModeConsts.EditModeMaxLayoutsPerType or 5
	local count, last = {}, {}
	for i, l in ipairs(info.layouts) do
		if l.layoutName == NAME then return i, l.layoutType end
		count[l.layoutType], last[l.layoutType] = (count[l.layoutType] or 0) + 1, i
	end
	if (count[T.Account] or 0) < max then return (last[T.Account] or 0) + 1, T.Account, true end
	if (count[T.Character] or 0) < max then return (last[T.Character] or last[T.Account] or 0) + 1, T.Character, true end
end

-- Writes preset `key` whole (Edit Mode layout, our places and sizes, UI scale)
-- and makes it the active layout. -> true (the caller reloads), or false and a chat line.
function ns.ApplyLayout(key)
	local p = preset(key)
	if not p then return false end
	if InCombatLockdown() then ns.Say("Not in combat."); return false end
	local info = C_EditMode and C_EditMode.GetLayouts and C_EditMode.GetLayouts()
	local systems = info and ns.LayoutSystems(p)
	if not systems then ns.Say("Edit Mode is not ready; try again in a moment."); return false end
	local i, layoutType, new = slot(info)
	if not i then
		ns.Say("Edit Mode has no room for another layout (5 per account and 5 per character): delete one in Edit Mode, then pick again.")
		return false
	end
	local layout = { layoutName = NAME, layoutType = layoutType, systems = systems }
	if new then table.insert(info.layouts, i, layout) else info.layouts[i] = layout end
	local presets = EditModePresetLayoutManager:GetCopyOfPresetLayouts()
	info.activeLayout = #presets + i
	saveLayouts(info)
	setBars(p)
	-- Our side, under the key Movers.lua reads this layout by.
	local k = ns.LayoutKey(NAME, layoutType)
	PolestarUIDB.places = PolestarUIDB.places or {}
	local placed = PolestarUIDB.places[k] or {}
	for _, piece in ipairs(ns.modules.unitframes.PIECES or {}) do placed[piece.key] = nil end
	for name, v in pairs(p.places) do placed[name] = { v[1], v[2], v[3], v[4] } end
	-- The loot window (Chat.lua) mirrors the main chat at the bottom right: the chat's size in the
	-- Modern layout (CHAT_W x CHAT_H), as far in from the right as the chat from the left.
	local chat = ns.modules.chat
	if chat and chat.LootWindow and chat.LootWindow() then chat.PlaceLootWindow(nil, CHAT_W, CHAT_H, CHAT_X, CHAT_Y) end
	-- Polestar's own pieces (its settings, Polestar.Set; live): the guide window at the top left,
	-- the arrow at the top centre under the experience line.
	if Polestar.Set and Polestar.Get then
		if not Polestar.Get("ui.growUp") then Polestar.Set("ui.pos", { GUIDE_X, 768 / SCALE - GUIDE_TOP }) end
		Polestar.Set("nav.arrowPos", { "TOP", "TOP", 0, -ARROW_TOP })
		-- The dungeon tracker in the guide window's corner (the guide steps aside in a dungeon),
		-- the instance tracker under the minimap, on its right edge.
		Polestar.Set("trackers.dungeon.pos", { "TOPLEFT", GUIDE_X, -GUIDE_TOP })
		Polestar.Set("maps.trackerPos", { "TOPRIGHT", -EDGE, -TRACKER_TOP })
	end
	-- The damage meter only in fights, over the loot window where there is one (Chat.lua), else where
	-- the loot window would be (the right inset, the chat's foot: over the bag bar).
	placed.PolestarUIDamageMeter1 = { "BOTTOMRIGHT", "BOTTOMRIGHT", -EDGE, CHAT_Y }
	local dm = ns.modules.damagemeter
	if dm and dm.SWAP and dm.SetOption then
		dm.SetOption("visibility", dm.SWAP)
		-- In the guide window's look (guide lines, class icons), rows a little slimmer
		-- than the default so a group fits the loot window's box (8 rows at CHAT_H).
		dm.SetOption("rows", "lines")
		dm.SetOption("icons", true)
		dm.SetOption("barHeight", 20)
	end
	PolestarUIDB.places[k] = placed
	PolestarUIDB.unitSizes = PolestarUIDB.unitSizes or {}
	local sizes = {}
	for g, v in pairs(p.sizes) do sizes[g] = { v[1], v[2] } end
	PolestarUIDB.unitSizes[k] = sizes
	-- Ours placed by Polestar, as the preset lays them out.
	PolestarUIDB.unitPlacement = {}
	PolestarUIDB.placesLayout, PolestarUICharDB.placesLayout = k, k
	PolestarUIDB.layoutPreset = p.key
	SetCVar("useUiScale", "1")
	SetCVar("uiScale", tostring(SCALE))
	return true
end

-- The modal before it: what it replaces, then the reload; `applied()` runs
-- just before the reload (the setup stores its step to carry on at).
function ns.AskLayout(key, applied)
	local p = preset(key)
	if not p then return end
	Polestar.Widgets.Modal({ title = "Use the " .. p.label .. " layout?",
		text = p.help .. "\n\nIt goes into an Edit Mode layout named \"" .. NAME .. "\" (made over if it exists; your other layouts stay, switch back in Edit Mode), sets UI scale to "
			.. SCALE .. " and reloads.",
		action = "Use it and reload",
		onAccept = function()
			if not ns.ApplyLayout(key) then return end
			if applied then applied() end
			ReloadUI()
		end })
end

---------------------------------------------------------------------------
-- Game settings (the setup page's step, as ElvUI's installer sets CVars):
-- each only where this client has the CVar. Live, no reload.
---------------------------------------------------------------------------

ns.GAME_CVARS = {
	{ "lockActionBars", "1", "Action bars locked (no dragging spells off by accident)" },
	{ "ActionButtonUseKeyDown", "1", "Abilities fire when the key goes down" },
	{ "countdownForCooldowns", "1", "Cooldown numbers on buttons" },
	{ "UberTooltips", "1", "Full spell and item tooltips" },
	{ "threatWarning", "3", "Threat warnings always" },
	{ "instantQuestText", "1", "Quest text shown at once" },
	{ "showTutorials", "0", "No tutorial pop-ups" },
	{ "showNPETutorials", "0", nil },
	{ "screenshotQuality", "10", "Best screenshot quality" },
	{ "cameraDistanceMaxZoomFactor", "2.6", "The camera zooms out further" },
	{ "chatMouseScroll", "1", "Chat scrolls with the mouse wheel" },
	{ "whisperMode", "inline", "Whispers in the chat, no new tabs" },
	{ "wholeChatWindowClickable", "0", nil },
}

-- -> how many were set. Not in combat (some are protected then).
function ns.ApplyGameSettings()
	if InCombatLockdown() then ns.Say("Not in combat."); return 0 end
	local n = 0
	for _, c in ipairs(ns.GAME_CVARS) do
		if GetCVar(c[1]) ~= nil then SetCVar(c[1], c[2]); n = n + 1 end
	end
	PolestarUIDB.gameSettings = true
	ns.Say(("%d game settings set."):format(n))
	return n
end
