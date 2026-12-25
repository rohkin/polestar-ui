-- The game's own HUD pieces in Move frames (docs/movers.md): a box to drag and
-- size sliders in its panel for every Edit Mode system that can appear (action
-- bars, buffs, cooldowns, chat, the minimap, ...). Nothing is ever called on a
-- system frame (docs/CLIENT.md, rule 17): its entry in the player's saved Edit
-- Mode layout is changed and saved through C_EditMode (ns.EditLayout,
-- Layouts.lua), and the game applies it itself. That layout is the one place it
-- is kept: our places hold nothing of it. Frames, tables and settings of the
-- game are only read (GetSystemName writes on some frames: never called).
--
-- A write applies the whole HUD again, so what is asked for (`want`) shows on
-- the boxes and sliders at once and is written once for all of them: at a
-- slider's release, else a moment after the last change, and as the panel or
-- the mode closes. A piece hung on another keeps following it until it is moved
-- itself: then it gets a point of its own on UIParent, at the same spot.

local ADDON, ns = ...
if ns.tooOld then return end

local QUIET = 0.3 -- s after the last change (arrow keys, the wheel) until it is written
local NOTE = "Its other options are in the game's Edit Mode."

local floor, max, min, abs = math.floor, math.max, math.min, math.abs

local pieces, byFrame = {}, {} -- our keys -> { key, frame, system, index, name, indexName, row }; a system frame -> its piece
local now -- the active layout as saved (state); nil: read it again
local want = {} -- key -> asked for, not written yet: { left, top, moved, raws }, or { saved = an entry as kept }
local wantLayout -- the layout `want` was asked for in
local timer, held, writing, queued
local said = {} -- a refusal's chat line -> when it was last said

local function near(a, b, d) return abs(a - b) < (d or 0.01) end

local function copy(t)
	if type(t) ~= "table" then return t end
	local c = {}
	for k, v in pairs(t) do c[k] = copy(v) end
	return c
end

local function on(module) return ns.Enabled(module) end

---------------------------------------------------------------------------
-- The systems. page = our module's settings tab; w, h = its box while the
-- game has given it no size; shows(piece, entry) false: it cannot appear.
-- Missing here: no box (GamepadMainActionBar).
---------------------------------------------------------------------------

local function cvar(name) return function() return GetCVar(name) == nil or GetCVarBool(name) end end

-- A stock unit frame ours do not place: "Placed by Edit Mode" (ours fill it),
-- our module off, the raid-style party, the raid.
local function unitShows(p)
	local group = p.indexName:lower()
	local M = ns.modules.unitframes
	if group == "raid" or not on("unitframes") or M.Placement(group) == "editmode" then return true end
	return group == "party" and EditModeManagerFrame.UseRaidStylePartyFrames and EditModeManagerFrame:UseRaidStylePartyFrames() and true or false
end

local function barShows(p)
	if p.indexName == "StanceBar" then return (GetNumShapeshiftForms and GetNumShapeshiftForms() or 0) > 0 end
	-- The game's own switch for bars 2 to 8.
	local i = ns.EditLayout.TOGGLES[p.indexName]
	return not (i and GetActionBarToggles) or (select(i, GetActionBarToggles())) and true or false
end

local function trackerShows()
	local QoL = Polestar.QoL -- its "hide the game's quest tracker"
	return not (QoL and QoL.On and QoL.On("hideQuestTracker") and not Polestar.GamepadUI())
end

-- The map where the game keeps it and shown (another addon can take it out).
local function mapShows()
	local box = rawget(MinimapCluster, "MinimapContainer")
	return box ~= nil and Minimap:GetParent() == box and Minimap:IsVisible()
end

local SYSTEMS = {
	ActionBar = { page = "actionbars", w = 500, h = 45, shows = barShows },
	TotemActionBar = { page = "actionbars", w = 230, h = 38, shows = function() return select(2, UnitClass("player")) == "SHAMAN" end },
	CastBar = { page = "castbars", w = 208, h = 24 },
	AuraFrame = { page = "auras", w = 300, h = 60,
		shows = function(p) return p.indexName ~= "ExternalDefensivesFrame" or cvar("externalDefensivesEnabled")() end },
	CooldownViewer = { page = "cooldowns", w = 200, h = 40, shows = cvar("cooldownViewerEnabled") },
	PersonalResourceDisplay = { page = "resource", w = 200, h = 40, shows = function()
		local R = C_GameRules
		return not (R and R.IsPersonalResourceDisplayEnabled) or R.IsPersonalResourceDisplayEnabled()
	end },
	SwingTimer = { w = 213, h = 15, shows = cvar("showSwingTimer") },
	ChatFrame = { page = "chat", w = 430, h = 170 },
	MicroMenu = { page = "micromenu", w = 260, h = 32 },
	Bags = { page = "bagbar", w = 200, h = 45 },
	StatusTrackingBar = { page = "statusbars", w = 570, h = 17 },
	Minimap = { page = "minimap", w = 198, h = 198, shows = mapShows, seen = function() return Minimap end }, -- the map, not its header strip
	ObjectiveTracker = { w = 260, h = 400, shows = trackerShows },
	HudTooltip = { page = "tooltips", w = 250, h = 150 },
	EncounterBar = { w = 256, h = 64 },
	EncounterEvents = { w = 300, h = 60 },
	ExtraAbilities = { w = 128, h = 64 },
	TalkingHeadFrame = { w = 570, h = 155 },
	VehicleLeaveButton = { w = 32, h = 32 },
	VehicleSeatIndicator = { w = 128, h = 128 },
	DurabilityFrame = { w = 60, h = 75 },
	TimerBars = { w = 206, h = 26 },
	ArchaeologyBar = { w = 240, h = 24 },
	RaidWarning = { w = 800, h = 80 },
	LossOfControl = { w = 256, h = 58, shows = cvar("lossOfControl") },
	GroupFinder = { w = 45, h = 45 },
	UnitFrame = { page = "unitframes", w = 230, h = 60, shows = unitShows },
	LootFrame = { page = "loot", w = 220, h = 270, shows = function() return not on("loot") end },
	DamageMeter = { page = "damagemeter", w = 300, h = 200, shows = function() return not on("damagemeter") and GetCVarBool("damageMeterEnabled") end },
	MainActionBarEndCap = { page = "actionbars", w = 90, h = 90, shows = function(p) return p.frame:IsVisible() end },
}

-- Where a system keeps "Hidden": its setting and that setting's values.
local HIDDEN = {
	ActionBar = { "VisibleSetting", "ActionBarVisibleSetting" }, AuraFrame = { "VisibleSetting", "AuraFrameVisibleSetting" },
	CooldownViewer = { "VisibleSetting", "CooldownViewerVisibleSetting" }, SwingTimer = { "Visibility", "EditModeSwingTimerVisibility" },
	PersonalResourceDisplay = { "VisibleSetting", "PersonalResourceDisplayVisibleSetting" }, DamageMeter = { "Visibility", "DamageMeterVisibility" },
}

-- The settings that are a size -> what it changes (all: the whole piece in
-- proportion) and whether it reads as a percent.
local SIZES = {
	Size = { "all", true }, IconSize = { "all", true }, BarSize = { "all", true }, FrameSize = { "all", true }, Scale = { "all", true },
	OverallSize = { "all", true }, BarWidth = { "w", true }, BarWidthScale = { "w", true },
	Width = { "w" }, FrameWidth = { "w" }, Height = { "h" }, FrameHeight = { "h" },
}

---------------------------------------------------------------------------
-- What Edit Mode has saved
---------------------------------------------------------------------------

local function id(system, index) return tostring(system) .. ":" .. tostring(index or "-") end

local function mapOf(systems)
	local t = {}
	for _, s in ipairs(systems or {}) do t[id(s.system, s.systemIndex)] = s end
	return t
end

-- { layout = its key, name, own = not a preset (those cannot change), entries
-- = id -> the system's entry, base = as entries, of what the resets go back to
-- }, or nil without Edit Mode. Kept until the layout changes: the boxes ask all
-- the time, and the game copies every layout for each answer.
local function state()
	if now then return now end
	if not ns.EditLayout then return nil end
	local info, layout, presets = ns.EditLayout.Active()
	local from = info and (layout or presets[info.activeLayout])
	if not from then return nil end
	-- The layout the player started from: our preset, else the game's Modern.
	local p = from.layoutName == ns.LAYOUT_NAME and ns.LayoutPreset(PolestarUIDB.layoutPreset)
	now = { layout = tostring(from.layoutType) .. ":" .. tostring(from.layoutName), name = from.layoutName, own = layout ~= nil,
		entries = mapOf(from.systems), base = mapOf(p and ns.LayoutSystems(p) or presets[1] and presets[1].systems) }
	return now
end

local function entry(p, base)
	local st = state()
	return st and st[base and "base" or "entries"][p.id]
end

local function rawOf(e, setting)
	for _, s in ipairs(e and e.settings or {}) do
		if s.setting == setting then return s.value end
	end
end

local function settingOf(p, name)
	local names = Enum[ns.EditLayout.SETTINGS[p.name] or ""]
	return names and names[name]
end

-- What is asked for `p`, while the layout it was asked for is still the active one.
local function waiting(p)
	if next(want) and (state() or {}).layout ~= wantLayout then want = {} end
	return want[p.key]
end

-- A setting's value as saved, or as asked for.
local function rawNow(p, setting)
	local w = waiting(p)
	local v = w and w.raws and w.raws[setting]
	if v ~= nil then return v end
	return rawOf(w and w.saved or entry(p), setting)
end

-- The cast bar hangs on the player frame while "Lock to Player Frame" is on.
local function lockOf(p) return p.name == "CastBar" and settingOf(p, "LockToPlayerFrame") or nil end
local function locked(p, e)
	local lock = lockOf(p)
	return lock ~= nil and rawOf(e, lock) == 1
end

---------------------------------------------------------------------------
-- A system's size settings, off the game's own list of them (its ranges,
-- steps and conversion, the chat's hundreds and tens)
---------------------------------------------------------------------------

local function sizesOf(p)
	if p.sizes then return p.sizes end
	p.sizes = {}
	local D = rawget(_G, "EditModeSettingDisplayInfoManager")
	local list = D and D.systemSettingDisplayInfo and D.systemSettingDisplayInfo[p.system] or {}
	local names = {}
	for name, v in pairs(Enum[ns.EditLayout.SETTINGS[p.name] or ""] or {}) do names[v] = name end
	for name, v in pairs(p.name == "ChatFrame" and Enum.EditModeChatFrameDisplayOnlySetting or {}) do names[v] = name end
	for _, info in ipairs(list) do
		local name = names[info.setting]
		local kind = SIZES[name or ""]
		if kind and info.minValue and info.maxValue then
			local s = { name = name, info = info, what = kind[1], percent = kind[2] }
			-- "Size" of a status bar is its width alone.
			if p.name == "StatusTrackingBar" then s.what = "w" end
			if info.isCompositeNumberSetting then s.hundreds, s.ones = info.compositeNumberHundredsSetting, info.compositeNumberTensAndOnesSetting end
			p.sizes[#p.sizes + 1] = s
		end
	end
	return p.sizes
end

-- Its value as the game shows it, from raw(setting); nil: the piece has none.
local function shownValue(s, raw)
	if s.hundreds then
		local a, b = raw(s.hundreds), raw(s.ones)
		return a and b and a * 100 + b
	end
	local v = raw(s.info.setting)
	return v and s.info:ConvertValue(v, true)
end

local function sizeNow(p, s) return shownValue(s, function(setting) return rawNow(p, setting) end) end
local function sizeSaved(p, s, base)
	local e = entry(p, base)
	return shownValue(s, function(setting) return rawOf(e, setting) end)
end

-- As the game's dialog shows them (ShouldShowSetting).
local function sizeShown(p, s)
	if sizeNow(p, s) == nil then return false end
	if p.name == "ObjectiveTracker" then return not entry(p).isInDefaultPosition end -- the game sizes it until it is moved
	if p.name ~= "UnitFrame" then return true end
	if s.name == "FrameSize" then
		local larger = rawNow(p, settingOf(p, "UseLargerFrame"))
		return larger == nil or larger == 1
	end
	return p.indexName ~= "Party" or rawNow(p, settingOf(p, "UseRaidStylePartyFrames")) == 1
end

-- How much of its saved size the asked for one is: the whole, the width, the height.
local function growth(p)
	local all, w, h = 1, 1, 1
	local q = waiting(p)
	if not (q and q.raws) then return all, w, h end
	for _, s in ipairs(sizesOf(p)) do
		local a, b = sizeNow(p, s), sizeSaved(p, s)
		if a and b and b > 0 and a ~= b then
			local r = a / b
			if s.what == "all" then all = all * r elseif s.what == "w" then w = w * r else h = h * r end
		end
	end
	return all, w, h
end

---------------------------------------------------------------------------
-- Where a piece is: left, top, w, h in UIParent's units
---------------------------------------------------------------------------

-- nil: not laid out, or a place the client keeps secret (a cast bar's).
local function rect(f)
	local l, t, w, h = ns.Clean(f:GetLeft()), ns.Clean(f:GetTop()), ns.Clean(f:GetWidth()), ns.Clean(f:GetHeight())
	if not (l and t and w and h) then return nil end
	local k = f:GetEffectiveScale() / UIParent:GetEffectiveScale()
	return l * k, t * k, w * k, h * k
end

-- How far a point is into a box: from its left, from its bottom (0 to 1).
local function part(point)
	return point:find("LEFT") and 0 or point:find("RIGHT") and 1 or 0.5, point:find("TOP") and 1 or point:find("BOTTOM") and 0 or 0.5
end

local function stacked(p)
	local U = EditModeUtil
	return U and U.IsBottomAnchoredActionBar and U:IsBottomAnchoredActionBar(p.frame)
		or U and U.IsRightAnchoredActionBar and U:IsRightAnchoredActionBar(p.frame) or false
end

-- In its default position the game places it itself: a bar in the stack at the
-- bottom, a frame in one of the managed columns.
local function managed(p, e) return e.isInDefaultPosition and (p.frame.isManagedFrame or stacked(p)) and true or false end

-- It moves with something else: what places it, or the piece it hangs on.
local function hung(p)
	local e = entry(p)
	if not e then return false end
	local rel = e.anchorInfo.relativeTo
	return managed(p, e) or locked(p, e) or not (rel == "UIParent" or rel == UIParent)
end

-- Where the game would put a hidden piece it places itself (hidden, it has no
-- place, or the screen's corner): on the stack, or at the end of its column.
local function guess(p, e, w, h)
	local f, sw = p.frame, UIParent:GetWidth()
	if e.isInDefaultPosition and stacked(p) then
		local left, top
		for _, q in pairs(pieces) do
			local qe = q.name == "ActionBar" and q ~= p and entry(q)
			if qe and qe.isInDefaultPosition and q.frame:IsShown() and stacked(q) then
				local l, t = rect(q.frame)
				if l then left, top = min(left or l, l), max(top or t, t) end
			end
		end
		return left or (sw - w) / 2, (top or 0) + 4 + h, w, h
	end
	if managed(p, e) then
		local right = f.isRightManagedFrame
		local get = right and GetRightManagedFrameContainer or f.isBottomManagedFrame and GetBottomManagedFrameContainer
		local box = get and get()
		local l, t, bw, bh
		if box then l, t, bw, bh = rect(box) end
		if l and right then return l + bw - w, t - bh, w, h end
		if l then return l + bw / 2 - w / 2, t + h, w, h end
	end
	local a = e.anchorInfo
	local rel = type(a.relativeTo) == "string" and _G[a.relativeTo] or a.relativeTo
	local l, t, rw, rh = 0, UIParent:GetHeight(), sw, UIParent:GetHeight()
	if type(rel) == "table" and rel ~= UIParent and rel.GetLeft then
		local x, y, a1, a2 = rect(rel)
		if x then l, t, rw, rh = x, y, a1, a2 end
	end
	local rx, ry = part(a.relativePoint)
	local px, py = part(a.point)
	return l + rx * rw + a.offsetX - px * w, t - (1 - ry) * rh + a.offsetY + (1 - py) * h, w, h
end

-- The frame's box, then the box the player sees (Edit Mode's own selection
-- box: without the frame's padding), at the size saved. `real`: both read off the frame.
local function where(p)
	local e, f, row = entry(p), p.frame, p.row
	local l, t, w, h
	-- The raid's container, hidden since the login, has a size and place of no
	-- use until the game first fills it (seen in game: at the screen's top).
	local unfilled = p.name == "UnitFrame" and p.indexName == "Raid" and not f:IsVisible()
	if not (unfilled or managed(p, e) and not f:IsShown()) then l, t, w, h = rect(f) end
	local real = l ~= nil
	if not real then
		local k = f:GetEffectiveScale() / UIParent:GetEffectiveScale()
		w, h = (ns.Clean(f:GetWidth()) or 0) * k, (ns.Clean(f:GetHeight()) or 0) * k
		if unfilled or w < 8 or h < 8 then w, h = row.w, row.h end
		l, t, w, h = guess(p, e, w, h)
	end
	local vl, vt, vw, vh = l, t, w, h
	local seen = real and (row.seen and row.seen() or rawget(f, "Selection"))
	if seen then
		local a, b, c, d = rect(seen)
		if a and c >= 1 and d >= 1 then vl, vt, vw, vh = a, b, c, d end
	end
	-- Empty now: the size it has with something in it, round the point it hangs by.
	if vw < 8 or vh < 8 then
		real = false
		local px, py = part(e.anchorInfo.point)
		local nw, nh = vw < 8 and row.w or vw, vh < 8 and row.h or vh
		vl, vt = vl + (vw - nw) * px, vt + (nh - vh) * (1 - py)
		vw, vh = nw, nh
	end
	return l, t, w, h, vl, vt, vw, vh, real
end

-- Its box: where it stands, or is asked to.
local function spot(p)
	local _, _, _, _, l, t, w, h = where(p)
	local q = waiting(p)
	if not q or q.saved then return l, t, w, h end
	local all, gw, gh = growth(p)
	local nw, nh = w * all * gw, h * all * gh
	if q.moved then return q.left, q.top, nw, nh end
	if hung(p) then -- it grows from the point it hangs by
		local px, py = part(entry(p).anchorInfo.point)
		return l + (w - nw) * px, t + (nh - h) * (1 - py), nw, nh
	end
	return l, t, nw, nh
end

-- The nearest of the screen's edges and centre lines, so it holds its place on
-- another screen size.
local function pointFor(p, l, t, w, h)
	if p.frame.alwaysUseTopLeftAnchor then return "TOPLEFT" end -- these grow from there
	if p.frame.alwaysUseTopRightAnchor then return "TOPRIGHT" end
	local sw, sh = UIParent:GetWidth(), UIParent:GetHeight()
	local function side(low, high, a, b)
		local mid = abs(low - high) / 2
		return low <= high and low <= mid and a or high < low and high <= mid and b or ""
	end
	local v, x = side(sh - t, t - h, "TOP", "BOTTOM"), side(l, sw - l - w, "LEFT", "RIGHT")
	return (v .. x ~= "") and v .. x or "CENTER"
end

-- The entry's anchor on UIParent that puts the box the player sees at (left,
-- top) once it has grown as asked: the frame as it stands round that box now,
-- held where its screen clamp would hold it.
local function anchorAt(p, left, top, grown)
	local f, e = p.frame, entry(p)
	local l, t, w, h, vl, vt, vw, vh = where(p)
	local all, gw, gh = 1, 1, 1
	if grown then all, gw, gh = growth(p) end
	local ml, mt = (vl - l) * all, (t - vt) * all
	local nw, nh = (w - vw) * all + vw * all * gw, (h - vh) * all + vh * all * gh
	left, top = left - ml, top + mt
	local sw, sh = UIParent:GetWidth(), UIParent:GetHeight()
	if f:IsClampedToScreen() then
		local k = f:GetEffectiveScale() / UIParent:GetEffectiveScale() * all
		local a, b, c, d = f:GetClampRectInsets()
		left = max(-a * k, min(sw - b * k - nw, left))
		top = min(sh - c * k, max(nh - d * k, top))
	end
	local old, free = e.anchorInfo, managed(p, e) or locked(p, e)
	local point, rel
	if not free and (old.relativeTo == "UIParent" or old.relativeTo == UIParent) then
		point, rel = old.point, old.relativePoint
	else
		point = pointFor(p, left, top, nw, nh)
		rel = point
	end
	-- Saved in its parent's units at scale 1; the game puts a piece it managed on UIParent.
	local unit = free and 1 or UIParent:GetEffectiveScale() * f:GetScale() / f:GetEffectiveScale()
	local px, py = part(point)
	local rx, ry = part(rel)
	return { point = point, relativeTo = "UIParent", relativePoint = rel,
		offsetX = (left + px * nw - rx * sw) * unit, offsetY = (top - (1 - py) * nh - ry * sh) * unit }
end

---------------------------------------------------------------------------
-- Writing it
---------------------------------------------------------------------------

local function stopTimer()
	if timer then timer:Cancel() end
	timer = nil
end

-- Why nothing can be written now, in chat (a drag of a slider says it once).
local function refused()
	local E, st, why = EditModeManagerFrame, state(), nil
	if E and E:IsShown() then
		why = "The game's Edit Mode is open: close it first, then move or resize the game's own pieces here (a change now would drop the ones you have not saved there)."
	elseif not st then
		why = "Edit Mode is not ready; try again in a moment."
	elseif not st.own then
		why = ("The game's own pieces can't be moved or resized in its layout \"%s\": make or pick a layout of your own in Edit Mode, then try again."):format(tostring(st.name))
	end
	if not why then return false end
	if not said[why] or GetTime() - said[why] > 5 then
		said[why] = GetTime()
		ns.Say(why)
	end
	want = {}
	stopTimer()
	return true
end

local function sameAnchor(a, b)
	if not (a and b) then return a == b end
	return a.point == b.point and a.relativeTo == b.relativeTo and a.relativePoint == b.relativePoint
		and near(a.offsetX, b.offsetX) and near(a.offsetY, b.offsetY)
end

-- What of an entry is ours to change and to put back.
local function kept(p, e)
	local settings = {}
	local function keep(setting)
		local v = setting and rawOf(e, setting)
		if v ~= nil then settings[#settings + 1] = { setting = setting, value = v } end
	end
	for _, s in ipairs(sizesOf(p)) do
		keep(s.hundreds or s.info.setting)
		keep(s.ones)
	end
	keep(lockOf(p))
	return { anchorInfo = e.anchorInfo, anchorInfo2 = e.anchorInfo2, isInDefaultPosition = e.isInDefaultPosition and true or false, settings = settings }
end

-- edits: key -> fn(entry). Saved in one go and made active again (saving alone
-- applies nothing); the game applies it before this returns.
local function put(edits)
	if not next(edits) then return end
	local info, layout = ns.EditLayout.Active()
	local all = mapOf(layout and layout.systems)
	for key, edit in pairs(edits) do
		local e = all[pieces[key].id]
		if e then edit(e) end
	end
	writing = true
	ns.EditLayout.Save(info)
	writing, now = false, nil
end

local function placeEdit(p, anchor, raws)
	return function(e)
		if anchor then
			e.anchorInfo, e.anchorInfo2, e.isInDefaultPosition = anchor, nil, false
			local lock = lockOf(p)
			if lock then ns.EditLayout.Set(e, lock, 0) end
		end
		for setting, v in pairs(raws or {}) do ns.EditLayout.Set(e, setting, v) end
	end
end

local function restoreEdit(p, v)
	local e = entry(p)
	local is = kept(p, e)
	local same = sameAnchor(v.anchorInfo, is.anchorInfo) and sameAnchor(v.anchorInfo2, is.anchorInfo2) and v.isInDefaultPosition == is.isInDefaultPosition
	for _, s in ipairs(v.settings) do same = same and rawOf(e, s.setting) == s.value end
	if same then return nil end
	return function(to)
		to.anchorInfo, to.anchorInfo2, to.isInDefaultPosition = copy(v.anchorInfo), copy(v.anchorInfo2), v.isInDefaultPosition
		for _, s in ipairs(v.settings) do ns.EditLayout.Set(to, s.setting, s.value) end
	end
end

local function land()
	local edits, check = {}, {}
	for key, q in pairs(want) do
		local p = pieces[key]
		local e = entry(p)
		if e and q.saved then
			edits[key] = restoreEdit(p, q.saved)
		elseif e then
			local anchor
			if q.moved or q.raws and not hung(p) then
				local left, top = spot(p)
				anchor = anchorAt(p, left, top, true)
				check[key] = { left, top, live = select(9, where(p)) }
			end
			if anchor or q.raws then edits[key] = placeEdit(p, anchor, q.raws) end
		end
	end
	want = {}
	put(edits)
	-- A size changed (or a parent, a scale) the frame round the box too: measured
	-- as the game has it now, and set right once.
	local again = {}
	for key, at in pairs(check) do
		local p = pieces[key]
		if at.live and entry(p) and select(9, where(p)) then
			local a, is = anchorAt(p, at[1], at[2]), entry(p).anchorInfo
			if not (near(a.offsetX, is.offsetX, 0.05) and near(a.offsetY, is.offsetY, 0.05)) then again[key] = placeEdit(p, a) end
		end
	end
	put(again)
end

local function refresh()
	local Movers = Polestar.Movers
	if ns.Moving() and Movers.Refresh then Movers.Refresh() end
end

local function flush()
	queued = nil
	stopTimer()
	if (state() or {}).layout ~= wantLayout then want = {} end
	if next(want) then
		if InCombatLockdown() then return ns.AfterCombat(flush, "editmodemovers") end
		if not refused() then land() end
	end
	refresh()
end

-- Next frame, once for all that asked in this one (Revert, Reset all): a fight
-- that closes the mode has not locked the client yet, and its write must wait
-- for the end.
local function soon()
	held = nil
	if queued then return end
	queued = true
	C_Timer.After(0, flush)
end

local function ask(p)
	local st = state()
	if st.layout ~= wantLayout then want, wantLayout = {}, st.layout end
	local q = want[p.key]
	if not q or q.saved then
		q = {}
		want[p.key] = q
	end
	stopTimer()
	if not held then timer = C_Timer.NewTimer(QUIET, flush) end
	return q
end

local function askSaved(p, v)
	ask(p)
	want[p.key] = { saved = v }
	stopTimer()
	soon()
end

---------------------------------------------------------------------------
-- The boxes and their panels
---------------------------------------------------------------------------

-- What the game's own Edit Mode leaves out on this client (its options for
-- them hidden): Forever's archaeology, encounter bar, talking head, ...
-- The totem bar's flag is the shared default there, not Forever's word.
local function gameHas(p)
	local A = rawget(EditModeManagerFrame, "AccountSettings")
	local list = A and rawget(A, "settingsCheckButtons")
	local b = list and list[p.name]
	return p.name == "TotemActionBar" or not (type(b) == "table" and b.shouldHide)
end

-- Its frame parked under a hidden one: another addon has its place.
local function parked(p)
	local f = p.frame
	if f.isManagedFrame then return false end
	local parent = f:GetParent()
	return parent ~= nil and parent ~= UIParent and not parent:IsVisible()
end

local function enabled(p)
	local e = entry(p)
	if not (e and e.anchorInfo) or not gameHas(p) or parked(p) then return false end
	local hide = HIDDEN[p.name]
	local values = hide and Enum[hide[2]]
	local v = values and rawOf(e, settingOf(p, hide[1]))
	if v ~= nil and v == values.Hidden then return false end
	if p.name == "MainActionBarEndCap" and rawOf(e, settingOf(p, "Hidden")) == 1 then return false end
	return not p.row.shows or p.row.shows(p) and true or false
end

local function reset(p)
	local base, e = entry(p, true), entry(p)
	-- Reset all asks every piece: one with no box is not the player's to lose.
	if not (base and e and enabled(p)) or refused() then return end
	-- Its sizes stay (Reset size is the other button), as every piece's here.
	local settings = {}
	for _, s in ipairs(kept(p, e).settings) do
		local v = rawNow(p, s.setting)
		if s.setting == lockOf(p) then v = rawOf(base, s.setting) or 0 end
		settings[#settings + 1] = { setting = s.setting, value = v }
	end
	askSaved(p, { anchorInfo = base.anchorInfo, anchorInfo2 = base.anchorInfo2, isInDefaultPosition = base.isInDefaultPosition and true or false,
		settings = settings })
end

local function specOf(p)
	return { key = p.key, label = p.label, settings = "polestarui", fixedSize = true,
		enabled = function() return enabled(p) end,
		-- None: Polestar would move the frame itself along with a drag (rule 17).
		-- The box alone moves; the piece lands with the write.
		frame = function() return nil end,
		size = function()
			if not entry(p) then return p.row.w, p.row.h end
			local _, _, w, h = spot(p)
			return w, h
		end,
		anchor = function() return "TOPLEFT", "BOTTOMLEFT" end,
		get = function()
			if not entry(p) then return "CENTER", "CENTER", 0, 0 end
			local left, top = spot(p)
			return "TOPLEFT", "BOTTOMLEFT", left, top
		end,
		set = function(_, _, x, y) -- at anchor()'s points: the box's left and top
			if not entry(p) then return end
			local left, top = spot(p)
			if near(x, left) and near(y, top) or refused() then return end
			local q = ask(p)
			q.left, q.top, q.moved = x, y, true
		end,
		reset = function() reset(p) end,
		-- For Revert and Discard: the entry as saved, and what is still to be written.
		save = function()
			local e = entry(p)
			if not e then return {} end
			local w = waiting(p)
			local v = kept(p, w and w.saved or e)
			v.layout, v.want = state().layout, w and not w.saved and w or nil
			return v
		end,
		restore = function(v)
			if not v then return reset(p) end
			want[p.key] = nil
			-- Another layout is active since: its pieces are its own.
			if not v.layout or (state() or {}).layout ~= v.layout or refused() then return end
			askSaved(p, v)
		end }
end

local function slidersOf(p)
	local t = {}
	for i, s in ipairs(sizesOf(p)) do
		local info = s.info
		t[i] = { key = s.name, label = info.name or s.name, min = info.minValue, max = info.maxValue, step = info.stepSize or 1,
			format = s.percent and "%d%%" or "%d", help = "The game's own setting, in the Edit Mode layout you are on.",
			shown = function() return entry(p) ~= nil and sizeShown(p, s) end,
			get = function() return entry(p) and sizeNow(p, s) or info.minValue end,
			set = function(v)
				if not entry(p) or v == sizeNow(p, s) or refused() then return end
				local q = ask(p)
				q.raws = q.raws or {}
				if s.hundreds then
					q.raws[s.hundreds], q.raws[s.ones] = floor(v / 100), floor(v % 100)
				else
					q.raws[info.setting] = floor(info:ConvertValue(v) + 0.5)
				end
			end,
			default = function() return entry(p, true) and sizeSaved(p, s, true) or sizeNow(p, s) end,
			hold = function(down)
				if not down then return soon() end
				held = true
				stopTimer()
			end }
	end
	return t
end

-- Each system frame the game has registered, once; one it loads later at the next look.
local function find()
	local E, Movers = EditModeManagerFrame, Polestar.Movers
	local frames = E and rawget(E, "registeredSystemFrames")
	if not (Movers and frames and ns.EditLayout and Enum.EditModeSystem) then return end
	local names = {}
	for name, system in pairs(Enum.EditModeSystem) do names[system] = name end
	for _, f in ipairs(frames) do
		local name = names[f.system or ""]
		local row = SYSTEMS[name or ""]
		if row and not byFrame[f] then
			local index = f.systemIndex
			local p = { frame = f, system = f.system, index = index, name = name, row = row, id = id(f.system, index), indexName = "" }
			for k, v in pairs(index and Enum[ns.EditLayout.INDICES[name] or ""] or {}) do
				if v == index then p.indexName = k end
			end
			p.key = "EditMode." .. name .. (p.indexName ~= "" and "." .. p.indexName or index and "." .. index or "")
			-- As its GetSystemName, which can write on the frame.
			local label = f.systemNameString
			p.label = type(label) ~= "string" and (p.indexName ~= "" and p.indexName or name)
				or f.addSystemIndexToName and index and label:format(index) or label
			byFrame[f], pieces[p.key] = p, p
			ns.MoverPanel(p.key, { label = p.label, page = row.page, note = NOTE, done = soon,
				sliders = function() return slidersOf(p) end,
				loose = function() return hung(p) and not (waiting(p) or {}).moved end })
			Movers.Register(specOf(p))
		end
	end
end

ns.AfterLogin(function()
	find()
	-- The layout changed, or was saved, by anything but us. The boxes next
	-- frame, once the game has applied it.
	local function changed()
		now = nil
		if writing then return end
		find()
		if ns.Moving() then C_Timer.After(0, refresh) end
	end
	Polestar.RegisterEvent("EDIT_MODE_LAYOUTS_UPDATED", changed)
	Polestar.RegisterEvent("PLAYER_SPECIALIZATION_CHANGED", changed) -- a layout per specialization: the game reads it then, with no event of its own
	EventRegistry:RegisterCallback("EditMode.SavedLayouts", changed, pieces)
	EventRegistry:RegisterCallback("EditMode.Exit", changed, pieces)
	ns.OnMoveMode(function(open)
		if open then
			said = {}
			find()
		else
			soon()
		end
	end)
end)
