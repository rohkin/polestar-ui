--@ title: Setup: the layout suggested for a Shadow priest (Caster DPS)
--@ roots: PolestarUISetup
--@ stubs: stub_movers.lua, stub_layouts.lua
-- Five role layouts: Tank, Physical DPS, Caster DPS, Healer, Minimal. The setup page marks the one for the
-- player's class and specialization (role, then primary stat); Caster DPS has a larger cast bar and no swing
-- timers, Healer's are hidden, Minimal's only for a class that swings; an old saved "dps" is Physical DPS.
local ns = PolestarUI
local class, spec = { "Priest", "PRIEST", 5 }, nil
UnitClass = function() return class[1], class[2], class[3] end
-- spec = { index, specID, role, primaryStat } or nil (no specialization); selectable per class.
local selectable = true
C_SpecializationInfo = C_SpecializationInfo or {}
C_SpecializationInfo.GetSpecialization = function() return spec and spec[1] or 0 end
C_SpecializationInfo.GetSpecializationInfo = function() return spec[2], "Spec", "", 0, spec[3], spec[4] end
C_SpecializationInfo.IsSpecSelectionEnabled = function() return selectable end
local STR, AGI, INT = 1, 2, 4
spec = { 3, 258, "DAMAGER", INT } -- Shadow
stub.switchLayout(3)
stub.advance(5)
local f = PolestarUISetup
assert(f and f:IsShown(), "setup not open")
local keys = {}
for i, p in ipairs(ns.LAYOUTS) do keys[i] = p.key end
assert(table.concat(keys, ",") == "tank,physical,caster,healer,minimal", "order: " .. table.concat(keys, ","))
assert(f.psSuggested == "caster" and f.psLayout.caster.psPrimary and not f.psLayout.healer.psPrimary, "shadow priest not pointed at Caster DPS")

-- The suggestion: the spec's role, then for damage its primary stat; else the class alone.
local function suggest(c, s, sel)
	class, spec, selectable = c, s, sel ~= false
	return ns.SuggestedLayout()
end
local PRIEST, MAGE, DRUID, SHAMAN = { "Priest", "PRIEST", 5 }, { "Mage", "MAGE", 8 }, { "Druid", "DRUID", 11 }, { "Shaman", "SHAMAN", 7 }
local PALADIN, WARRIOR, ROGUE = { "Paladin", "PALADIN", 2 }, { "Warrior", "WARRIOR", 1 }, { "Rogue", "ROGUE", 4 }
assert(suggest(PRIEST, { 2, 257, "HEALER", INT }) == "healer", "holy priest")
assert(suggest(MAGE, { 2, 63, "DAMAGER", INT }) == "caster", "fire mage")
assert(suggest(DRUID, { 1, 102, "DAMAGER", INT }) == "caster", "balance druid")
assert(suggest(DRUID, { 2, 103, "DAMAGER", AGI }) == "physical", "feral druid")
assert(suggest(DRUID, { 3, 104, "TANK", AGI }) == "tank", "guardian druid")
assert(suggest(DRUID, { 4, 105, "HEALER", INT }) == "healer", "restoration druid")
assert(suggest(SHAMAN, { 1, 262, "DAMAGER", INT }) == "caster", "elemental shaman")
assert(suggest(SHAMAN, { 2, 263, "DAMAGER", AGI }) == "physical", "enhancement shaman")
assert(suggest(PALADIN, { 2, 66, "TANK", STR }) == "tank", "protection paladin")
assert(suggest(PALADIN, { 3, 70, "DAMAGER", STR }) == "physical", "retribution paladin")
assert(suggest(WARRIOR, { 3, 73, "TANK", STR }) == "tank", "protection warrior")
-- No primary stat given: the spec's ID, then the class.
assert(suggest(SHAMAN, { 1, 262, "DAMAGER" }) == "caster" and suggest(SHAMAN, { 2, 263, "DAMAGER" }) == "physical", "shaman by spec ID")
assert(suggest(PRIEST, { 3, 258, "DAMAGER" }) == "caster", "shadow priest by class")
-- No specialization (none picked, or selection off for the class): the class alone.
assert(suggest(PRIEST, nil) == "healer" and suggest(MAGE, nil) == "caster" and suggest(DRUID, nil) == "physical", "class fallback")
assert(suggest(DRUID, { 1, 102, "DAMAGER", INT }, false) == "physical", "selection off: not the class alone")
assert(suggest(ROGUE, nil) == "physical", "rogue")
local api = C_SpecializationInfo
C_SpecializationInfo = nil
assert(suggest(MAGE, { 2, 63, "DAMAGER", INT }) == "caster" and suggest(SHAMAN, nil) == "physical", "no spec API")
C_SpecializationInfo = api

-- The presets' systems (Modern with the preset on it), read per system and index.
local E = Enum
local function systems(key)
	local list = ns.LayoutSystems(ns.LayoutPreset(key))
	return function(system, index)
		for _, s in ipairs(list) do if s.system == system and s.systemIndex == index then return s end end
	end
end
local function setting(s, id)
	for _, e in ipairs(s.settings or {}) do if e.setting == id then return e.value end end
end
local VIS, HIDDEN, IN_COMBAT = E.EditModeSwingTimerSetting.Visibility, E.EditModeSwingTimerVisibility.Hidden, E.EditModeSwingTimerVisibility.InCombat
local function swingVis(key)
	local sys, out = systems(key), {}
	for _, idx in ipairs({ "MainHand", "OffHand", "Ranged" }) do
		local s = sys(E.EditModeSystem.SwingTimer, E.EditModeSwingTimerSystemIndices[idx])
		assert(s and not s.isInDefaultPosition, key .. ": " .. idx .. " swing timer not placed")
		out[#out + 1] = setting(s, VIS)
	end
	return out
end
local function all(t, v) for _, x in ipairs(t) do if x ~= v then return false end end return true end
assert(all(swingVis("physical"), IN_COMBAT) and all(swingVis("tank"), IN_COMBAT), "physical/tank swing timers not in fights")
assert(all(swingVis("caster"), HIDDEN), "caster has swing timers")
assert(all(swingVis("healer"), HIDDEN), "healer swing timers not hidden")
-- Caster DPS: the cast bar at the largest Bar Size (150%, stored as step 5), closer under the cooldowns than Physical's.
local cast = systems("caster")(E.EditModeSystem.CastBar, nil)
assert(setting(cast, E.EditModeCastBarSetting.BarSize) == 5 and setting(cast, E.EditModeCastBarSetting.LockToPlayerFrame) == 0, "caster cast bar size")
local phys = systems("physical")(E.EditModeSystem.CastBar, nil)
assert(cast.anchorInfo.offsetY == -263 and phys.anchorInfo.offsetY == -368 and setting(phys, E.EditModeCastBarSetting.BarSize) == 0, "cast bar places")
-- Minimal: decided by the class as it is written.
class = MAGE
assert(all(swingVis("minimal"), HIDDEN), "minimal shows a mage's swing timers")
class = WARRIOR
assert(all(swingVis("minimal"), IN_COMBAT), "minimal hides a warrior's swing timers")

-- Every preset: the focus over the target (left edges level, room for its first aura line and a gap
-- between), each target of target beside its frame (tops level, 10 apart), clear of the boss column's
-- foot; the party, micro menu and loot feed on the shared insets.
local SIZE = { player = { 220, 32 }, target = { 220, 32 }, focus = { 150, 22 }, targettarget = { 110, 18 }, focustarget = { 110, 18 }, pet = { 110, 18 } }
for _, p in ipairs(ns.LAYOUTS) do
	local function rect(key, group)
		local v, s = p.places[key], p.sizes[group] or SIZE[group]
		return v[3] - s[1] / 2, v[4] + s[2] / 2, v[3] + s[1] / 2, v[4] - s[2] / 2 -- left, top, right, bottom
	end
	local tl, tt, tr = rect("PolestarUITargetFrame", "target")
	local fl, ft, fr, fb = rect("PolestarUIFocusFrame", "focus")
	local xl, xt = rect("PolestarUITargetToT", "targettarget")
	local yl, yt, yr = rect("PolestarUIFocusToT", "focustarget")
	assert(fl == tl and fb - tt == 3 + 26 + 10, p.key .. ": focus not over the target")
	assert(xl - tr == 10 and xt == tt and yl - fr == 10 and yt == ft, p.key .. ": a target of target not beside its frame")
	assert(yt < 60 - 95, p.key .. ": focus target under the boss column")
	assert(p.places.PolestarUIPartyFrames[3] == 32 and p.places.PolestarUILootFeed[3] == -32, p.key .. ": party or loot feed off the insets")
	local sys = systems(p.key)
	assert(sys(E.EditModeSystem.MicroMenu, nil).anchorInfo.offsetX == 29 and sys(E.EditModeSystem.Bags, nil).anchorInfo.offsetX == -32, p.key .. ": micro menu or bag bar off the insets")
	-- The bottom row on one foot: the main bar, the micro menu, the bag bar.
	local AB = E.EditModeActionBarSystemIndices
	assert(sys(E.EditModeSystem.ActionBar, AB.MainBar).anchorInfo.offsetY == 20 and sys(E.EditModeSystem.MicroMenu, nil).anchorInfo.offsetY == 20
		and sys(E.EditModeSystem.Bags, nil).anchorInfo.offsetY == 20, p.key .. ": bottom row not on one foot")
	-- The pet bar centred 8 over bar 3 (116 + 45), the stance bar 10 left of it.
	local pet, stance = sys(E.EditModeSystem.ActionBar, AB.PetActionBar).anchorInfo, sys(E.EditModeSystem.ActionBar, AB.StanceBar).anchorInfo
	assert(pet.point == "BOTTOM" and pet.relativePoint == "BOTTOM" and pet.offsetX == 0 and pet.offsetY == 116 + 45 + 8, p.key .. ": pet bar not centred over the bars")
	assert(stance.point == "BOTTOMRIGHT" and stance.relativeTo == "PetActionBar" and stance.relativePoint == "BOTTOMLEFT" and stance.offsetX == -10, p.key .. ": stance bar not beside the pet bar")
	-- The boss column 10 left of the loot feed (300 wide), level with it.
	local boss, feed = p.places.PolestarUIBossFrames, p.places.PolestarUILootFeed
	assert(boss[1] == "RIGHT" and boss[3] == feed[3] - 300 - 10 and boss[4] == feed[4], p.key .. ": boss column not beside the loot feed")
end

-- Bars 6 and 7: one-row strips of 12 at Icon Size 50% (stored as step 0), padding 2, empty buttons shown,
-- 4 under the side blocks (bar 6 under bar 4, MultiBarRight, right edges level; bar 7 under bar 5, MultiBarLeft,
-- left edges level), as the player set them up in game. Every preset with the side blocks shows them; Minimal hides
-- them with the blocks. Bar 8 has no place: hidden in every preset. Every preset decides the game's switch of every
-- bar 2 to 8 (GetActionBarToggles' order): Minimal bars 2 and 3 (shown in fights), the others bars 2 to 7.
local BARS = { default = { true, true, true, true, true, true, false }, minimal = { true, true, false, false, false, false, false } }
local AS, AV = E.EditModeActionBarSetting, E.ActionBarVisibleSetting
for _, p in ipairs(ns.LAYOUTS) do
	local sys, AB = systems(p.key), E.EditModeActionBarSystemIndices
	local hidden = setting(sys(E.EditModeSystem.ActionBar, AB.RightBar1), AS.VisibleSetting) == AV.Hidden
	assert(hidden == (p.key == "minimal") and hidden == (setting(sys(E.EditModeSystem.ActionBar, AB.RightBar2), AS.VisibleSetting) == AV.Hidden),
		p.key .. ": side blocks shown or hidden unlike the preset")
	for _, b in ipairs({ { "ExtraBar1", "TOPRIGHT", "MultiBarRight", "BOTTOMRIGHT" }, { "ExtraBar2", "TOPLEFT", "MultiBarLeft", "BOTTOMLEFT" } }) do
		local s = sys(E.EditModeSystem.ActionBar, AB[b[1]])
		local a = s.anchorInfo
		assert(not s.isInDefaultPosition and a.point == b[2] and a.relativeTo == b[3] and a.relativePoint == b[4] and a.offsetX == 0 and a.offsetY == -4,
			p.key .. ": " .. b[1] .. " not 4 under its side block")
		assert(setting(s, AS.Orientation) == 0 and setting(s, AS.NumRows) == 1 and setting(s, AS.NumIcons) == 12 and setting(s, AS.IconSize) == 0
			and setting(s, AS.IconPadding) == 2 and setting(s, AS.AlwaysShowButtons) == 1, p.key .. ": " .. b[1] .. " not a strip of 12 small icons")
		assert(setting(s, AS.VisibleSetting) == (hidden and AV.Hidden or AV.Always), p.key .. ": " .. b[1] .. " visibility")
	end
	assert(setting(sys(E.EditModeSystem.ActionBar, AB.ExtraBar3), AS.VisibleSetting) == AV.Hidden, p.key .. ": bar 8 not hidden")
	local on, want = ns.LayoutBarToggles(p), BARS[p.key] or BARS.default
	for i = 1, 7 do assert(on[i] == want[i], ("%s: bar %d switched %s"):format(p.key, i + 1, tostring(on[i]))) end
end

-- Pieces the client lacks in the stub (CooldownViewer, HudTooltip, PersonalResourceDisplay) read off the preset's entries:
-- { system, index, point, relativeTo, relativePoint, x, y, settings }, the last one for a system and index.
local function entry(p, system, index)
	local found
	for _, e in ipairs(p.systems) do if e[1] == system and (e[2] or nil) == index then found = e end end
	return found
end
-- No two pieces of the middle and right of the screen closer than 8 (both ways), from the sizes measured in game
-- (UI units, UIParent 2101 x 1182): resource 200x15, Essential 290x50, Utility 198x30, buff icons 204x40, buff
-- bars 330x63, swing timers 213x15, the pet bar 318x30, the cast bar 208 wide from 5.5 over its centre to 14.5
-- under (times its Bar Size), the boss column 200x190, the loot feed 300x200, the unit frames at their sizes.
local W2, H2 = 2101 / 2, 1182 / 2
local SIGN = { CENTER = { 0, 0 }, TOP = { 0, 1 }, TOPLEFT = { -1, 1 }, TOPRIGHT = { 1, 1 }, BOTTOMRIGHT = { 1, -1 }, BOTTOM = { 0, -1 }, RIGHT = { 1, 0 }, LEFT = { -1, 0 } }
local DIM = { PersonalResourceDisplay = { 200, 15 }, Essential = { 290, 50 }, Utility = { 198, 30 }, BuffIcon = { 204, 40 },
	BuffBar = { 330, 63 }, MainHand = { 213, 15 }, OffHand = { 213, 15 }, Ranged = { 213, 15 }, PetActionBar = { 318, 30 } }
-- -> left, bottom, right, top off the screen's centre.
local function box(point, relPoint, x, y, w, h)
	local a, b = SIGN[point], SIGN[relPoint]
	local cx, cy = b[1] * W2 + x - a[1] * w / 2, b[2] * H2 + y - a[2] * h / 2
	return { cx - w / 2, cy - h / 2, cx + w / 2, cy + h / 2 }
end
for _, p in ipairs(ns.LAYOUTS) do
	local rects = {}
	local function add(name, r) rects[#rects + 1] = { name, r } end
	for _, k in ipairs({ { "PersonalResourceDisplay" }, { "CooldownViewer", "Essential" }, { "CooldownViewer", "Utility" }, { "CooldownViewer", "BuffIcon" },
		{ "CooldownViewer", "BuffBar" }, { "SwingTimer", "MainHand" }, { "SwingTimer", "OffHand" }, { "SwingTimer", "Ranged" }, { "ActionBar", "PetActionBar" } }) do
		local e = entry(p, k[1], k[2])
		local d = DIM[k[2] or k[1]]
		assert(e and e[4] == "UIParent", p.key .. ": " .. (k[2] or k[1]) .. " not placed on the screen")
		add(k[2] or k[1], box(e[3], e[5], e[6], e[7], d[1], d[2]))
	end
	local c = entry(p, "CastBar")
	local k = 1 + ((c[8] or {}).BarSize or 0) / 10
	add("CastBar", { -104 * k, c[7] + 5.5 * k - 20 * k, 104 * k, c[7] + 5.5 * k })
	add("boss", box("RIGHT", "RIGHT", p.places.PolestarUIBossFrames[3], p.places.PolestarUIBossFrames[4], 200, 190))
	add("feed", box("RIGHT", "RIGHT", p.places.PolestarUILootFeed[3], p.places.PolestarUILootFeed[4], 300, 200))
	for key, group in pairs({ PolestarUIPlayerFrame = "player", PolestarUITargetFrame = "target", PolestarUITargetToT = "targettarget",
		PolestarUIFocusFrame = "focus", PolestarUIFocusToT = "focustarget", PolestarUIPetFrame = "pet" }) do
		local v, sz = p.places[key], p.sizes[group] or SIZE[group]
		add(group, box("CENTER", "CENTER", v[3], v[4], sz[1], sz[2]))
	end
	-- Side bars 4 and 5 (6x2 blocks, 280x92) each with its strip (bars 6 and 7, 281x23, measured in game) as one
	-- piece: the strip hangs 4 under its block on purpose (the player's own setup), so a block and its strip are
	-- one group here. Bar 6 off its block's bottom right, bar 7 off its bottom left; their feet over the bottom
	-- row's (20 up). Minimal hides all four.
	if p.key ~= "minimal" then
		for _, b in ipairs({ { "RightBar1", "ExtraBar1", true }, { "RightBar2", "ExtraBar2", false } }) do
			local e, s = entry(p, "ActionBar", b[1]), entry(p, "ActionBar", b[2])
			local r = box(e[3], e[5], e[6], e[7], 280, 92)
			local x, top = (b[3] and r[3] - 281 or r[1]) + s[6], r[2] + s[7]
			assert(top - 23 + H2 >= 20, ("%s: %s's foot under the bottom row's (%.1f up)"):format(p.key, b[2], top - 23 + H2))
			add(b[1] .. "+" .. b[2], { math.min(r[1], x), top - 23, math.max(r[3], x + 281), r[4] })
		end
	end
	-- Last (the checks below read the others by index): Healer's raid block under the character: 8 columns of 5 at the least frame size (72 x 36, stored
	-- as 0), a group title (~12) over each, centred by its top.
	if p.key == "healer" then
		local r = entry(p, "UnitFrame", "Raid")
		assert(r[3] == "TOP" and r[8].RaidGroupDisplayType == 0 and r[8].FrameWidth == 0 and r[8].FrameHeight == 0, "healer: raid block settings")
		add("raid", box(r[3], r[5], r[6], r[7], 8 * 72, 12 + 5 * 36))
	end
	-- The three swing timers are one piece (3 apart, Modern's).
	local SWING = { MainHand = true, OffHand = true, Ranged = true }
	for i = 1, #rects do
		for j = i + 1, #rects do
			local a, b = rects[i][2], rects[j][2]
			if SWING[rects[i][1]] and SWING[rects[j][1]] then a = nil end
			local h, v = a and math.max(b[1] - a[3], a[1] - b[3]) or 8, a and math.max(b[2] - a[4], a[2] - b[4]) or 8
			assert(h >= 8 or v >= 8, ("%s: %s and %s closer than 8 (%.1f across, %.1f up)"):format(p.key, rects[i][1], rects[j][1], h, v))
		end
	end
	-- The HUD tooltip on the right inset, 8 over the loot window's header (the chat's mirror: 64 up, 260 high, a 32 header).
	local tip = entry(p, "HudTooltip")
	assert(tip[3] == "BOTTOMRIGHT" and tip[5] == "BOTTOMRIGHT" and tip[6] == -32 and tip[7] == 64 + 260 + 32 + 8, p.key .. ": tooltip place")
	-- The buff bars over the focus row, 10 left of the boss column, feet level.
	local bar, focus = rects[5][2], p.places.PolestarUIFocusFrame
	local fh = (p.sizes.focus or SIZE.focus)[2]
	assert(bar[2] >= focus[4] + fh / 2 + 8 and bar[2] == rects[11][2][2] and rects[11][2][1] - bar[3] == 10, p.key .. ": buff bars not beside the boss column")
end

-- An old saved "dps" is Physical DPS: looked up, applied, and saved under its new key.
assert(ns.LayoutPreset("dps") == ns.LayoutPreset("physical"), "dps not physical")
assert(ns.ApplyLayout("dps") and PolestarUIDB.layoutPreset == "physical", "dps not applied as physical")
-- Applying a preset sets every bar's game switch as it says, whatever was on before (all off at first), and
-- calls only when one changes.
local function bars(want)
	for i = 1, 7 do if stub.barToggles[i] ~= want[i] then return false end end
	return true
end
assert(bars(BARS.default) and stub.barTogglesSet == 1, "physical: bar switches")
assert(ns.ApplyLayout("healer") and bars(BARS.default) and stub.barTogglesSet == 1, "healer: switches set again")
stub.barToggles = { true, true, true, true, true, true, true } -- bar 8 on from before
assert(ns.ApplyLayout("tank") and bars(BARS.default) and stub.barTogglesSet == 2, "tank left bar 8 on")
assert(ns.ApplyLayout("minimal") and bars(BARS.minimal) and stub.barTogglesSet == 3, "minimal: bar switches")
assert(ns.ApplyLayout("caster") and bars(BARS.default) and stub.barTogglesSet == 4, "caster: bar switches")
stub.assertNoErrors()
