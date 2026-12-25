-- Damage meter (docs/windows/damagemeter.md): a meter of our own, fed by the
-- game's combat data (C_DamageMeter), in the guide window's look. The game's
-- meter (Blizzard_DamageMeter, an Edit Mode system: rule 17) is switched off
-- by its own option (the damageMeterEnabled CVar, as Details does) while
-- ours is on, and back on when ours is switched off. The game keeps
-- counting either way; ours reads its sessions on its events
-- (DAMAGE_METER_*), sorted as the game sorts them. In combat the names and
-- amounts are secret (rule 3): handed on (SetFormattedText, a StatusBar's
-- values, AbbreviateLargeNumbers), never compared or computed; so in combat
-- the percent of Numbers: Complete is left out, ally and enemy share the
-- accent, and a player's breakdown waits for the fight's end (the game
-- takes a secret GUID only from its own code).
-- Stock parity: up to three windows (the first always there), each with its
-- meter type (Damage, Healing, Actions), its session (Current, Overall, each
-- fight), lock, non-interactive, minimize, resize, delete and create; the
-- local player pinned when scrolled out of view; a click (shift: sticky) on
-- a row opens its breakdown (spells), a death its recap. Edit Mode's meter
-- settings are ours (the damage meter tab), seeded once from the game's;
-- windows are placed in our Move frames and dragged while unlocked.

local ADDON, ns = ...
local W = Polestar.Widgets
local Theme = Polestar.Theme
local H = ns.HUD

local M = { noun = "damage meter" }
local KEY = "damagemeter"
local NAME = "PolestarUIDamageMeter"
local CVAR = "damageMeterEnabled"
local WINDOWS = 3 -- MAX_DAMAGE_METER_SESSION_WINDOWS
local HEAD, HEAD_PAD, LIST_X, LIST_TOP, LIST_FOOT = 32, 9, 5, 4, 6
local MIN_W, MIN_H = 180, 80
local DEF_W, DEF_H = 300, 200
local MAX_W, MAX_H = 800, 800 -- Move frames' sliders (its own grip has no limit)
local FLYOUT_W, FLYOUT_GROUND = 300, 0.94

-- The rows' look ("Rows", the player's pick of mock-ups, 2026-12-16): "lines"
-- (the default), as the mock-up the player asked for again (2026-12-17: "I
-- want the bars to look like the bars in the example"): rows edge to edge
-- across the window (no spacing, LINES_X in from its sides), each LINE_PAD
-- in on both sides, LINE_TOP of room over the text and LINE_EXTRA rows taller
-- than Bar height; the entry's share as the guide window's progress line
-- (LINE_H high, LINE_FOOT over the row's foot, LINE_GAP under the text; the
-- track in the progress wash at LINE_TRACK, the fill in the row's colour
-- from LINE_LO of it to LINE_HI of the way to white); the rank a plain
-- number RANK_GAP before the name, the amount short (AbbreviateNumbers) and
-- the per second muted after it; or "bars", slim bars (ROW_INSET in from the row's top and foot,
-- the colour mixed into the ground FILL_LO at the start to FILL_HI at the
-- end, the track at TRACK, the texts ROW_PAD in on its middle).
M.ROWS = { { value = "lines", text = "Guide lines" }, { value = "bars", text = "Slim bars" } }
local LINE_H, LINE_GAP, LINE_FOOT, LINE_PAD, LINE_TRACK, LINE_LO, LINE_HI = 3, 5, 7, 9, 0.12, 0.6, 0.25
local LINE_EXTRA, LINES_X, RANK_GAP, AMOUNT_GAP, YOU_WASH, ROW_PAD = 10, 1, 6, 4, 0.06, 4
local ROW_INSET, TRACK, FILL_LO, FILL_HI = 1, 0.08, 0.35, 0.7

local T = Enum.DamageMeterType or {}
-- The game's values where its Enum lacks them (a client without the meter).
local function enum(e, default)
	local t = {}
	for k, v in pairs(default) do t[k] = (e and e[k]) or v end
	return t
end
local S = enum(Enum.DamageMeterSessionType, { Overall = 0, Current = 1, Expired = 2 })
local N = enum(Enum.DamageMeterNumbers, { Minimal = 0, Compact = 1, Complete = 2 })
local V = enum(Enum.DamageMeterVisibility, { Always = 0, InCombat = 1, Hidden = 2, InGroup = 3 })
local D = Enum.DamageMeterSourceDisplayType or {}

-- The game's tables (DamageMeterSessionWindow.lua).
local CATEGORIES = {
	{ name = DAMAGE_METER_CATEGORY_DAMAGE, types = { T.DamageDone, T.Dps, T.DamageTaken, T.AvoidableDamageTaken, T.EnemyDamageTaken } },
	{ name = DAMAGE_METER_CATEGORY_HEALING, types = { T.HealingDone, T.Hps } },
	{ name = DAMAGE_METER_CATEGORY_ACTIONS, types = { T.Interrupts, T.Dispels, T.Deaths } },
}
local VPS_PRIMARY = { [T.Dps or -1] = true, [T.Hps or -1] = true }
local ALWAYS_LOCAL = {}
for _, k in ipairs({ "DamageDone", "Dps", "HealingDone", "Hps", "Absorbs", "Interrupts", "Dispels", "DamageTaken", "AvoidableDamageTaken" }) do
	if T[k] then ALWAYS_LOCAL[T[k]] = true end
end
local SUPPRESS_ICON = { [T.EnemyDamageTaken or -1] = true }
local SUPPRESS_VPS = { [T.Interrupts or -1] = true, [T.Dispels or -1] = true }
local TYPE_NAMES = {
	[T.DamageDone or -1] = DAMAGE_METER_TYPE_DAMAGE_DONE, [T.Dps or -1] = DAMAGE_METER_TYPE_DPS,
	[T.HealingDone or -1] = DAMAGE_METER_TYPE_HEALING_DONE, [T.Hps or -1] = DAMAGE_METER_TYPE_HPS,
	[T.Absorbs or -1] = DAMAGE_METER_TYPE_ABSORBS, [T.Interrupts or -1] = DAMAGE_METER_TYPE_INTERRUPTS,
	[T.Dispels or -1] = DAMAGE_METER_TYPE_DISPELS, [T.DamageTaken or -1] = DAMAGE_METER_TYPE_DAMAGE_TAKEN,
	[T.AvoidableDamageTaken or -1] = DAMAGE_METER_TYPE_AVOIDABLE_DAMAGE_TAKEN, [T.Deaths or -1] = DAMAGE_METER_TYPE_DEATHS,
	[T.EnemyDamageTaken or -1] = DAMAGE_METER_TYPE_ENEMY_DAMAGE_TAKEN,
}
local function typeName(t) return TYPE_NAMES[t] or "?" end
-- A window with no rows says so in one muted line (refresh), in its type's words.
local EMPTY = {
	[T.DamageDone or -1] = "No damage yet", [T.Dps or -1] = "No damage yet", [T.DamageTaken or -1] = "No damage taken yet",
	[T.EnemyDamageTaken or -1] = "No damage yet", [T.HealingDone or -1] = "No healing yet", [T.Hps or -1] = "No healing yet",
	[T.Absorbs or -1] = "No absorbs yet", [T.Interrupts or -1] = "No interrupts yet", [T.Dispels or -1] = "No dispels yet",
	[T.Deaths or -1] = "No deaths yet",
	-- The game's own line: avoidable damage is counted only where it is active.
	[T.AvoidableDamageTaken or -1] = DAMAGE_METER_AVOIDABLE_DAMAGE_NOT_ACTIVE,
}
local SHORT = { [S.Overall] = DAMAGE_METER_OVERALL_SESSION_SHORT, [S.Current] = DAMAGE_METER_CURRENT_SESSION_SHORT }

M.NUMBERS = { { value = N.Minimal, text = "Minimal" }, { value = N.Compact, text = "Compact" }, { value = N.Complete, text = "Complete" } }
-- "Swap with the loot window" (SWAP, ours: no game value): shown in fights
-- and SWAP_DELAY seconds after, the first window over the loot window
-- (Chat.lua, ns.LootChat), which hides meanwhile; without a loot window,
-- as In combat at its own place. AddOnSkins' embed on ElvUI's right chat, the player's pick (2026-12-17).
local SWAP, SWAP_DELAY = "swap", 4
M.SWAP = SWAP
M.VISIBILITY = { { value = V.Always, text = "Always" }, { value = V.InCombat, text = "In combat" }, { value = V.InGroup, text = "In a group" },
	{ value = SWAP, text = "Swap with the loot window" }, { value = V.Hidden, text = "Hidden" } }

-- Our settings (PolestarUIDB.damagemeter; the damage meter tab), seeded once
-- from the game's Edit Mode values (seed()).
local DEFAULTS = { rows = "lines", barHeight = 24, spacing = 4, textScale = 1, icons = true, classColor = true, markYou = true,
	numbers = N.Compact, visibility = V.Always, alpha = 1 }

local wins = {} -- index -> our window
local started, on, dirty, timerTicker
local swapping, swapTimer = false, nil -- Swap with the loot window: a fight, then SWAP_DELAY seconds
-- The player's toggle (M.Toggle: key binding, /pui meter, the loot window's
-- glyph, the meter's own): true shown, false hidden, whatever Visibility
-- says, until the next fight starts or ends (in a raid: until toggled again
-- or the raid is left); nil follows Visibility.
local forced
local raiding -- in a raid group: Swap keeps the meter in (the player's ask, 2026-12-19)
-- Its key binding (Bindings.xml), in the game's Key Bindings under AddOns.
BINDING_HEADER_POLESTARUI = "Polestar: UI"
BINDING_NAME_POLESTARUI_DAMAGEMETER = "Show or hide the damage meter"

local function db()
	PolestarUIDB.damagemeter = PolestarUIDB.damagemeter or {}
	return PolestarUIDB.damagemeter
end

function M.Option(k)
	local v = PolestarUIDB.damagemeter and PolestarUIDB.damagemeter[k]
	if v == nil then return DEFAULTS[k] end
	return v
end
local opt = M.Option

local clean = ns.Clean
local function inCombat() return UnitAffectingCombat("player") and true or false end

-- Each window's state (type, session, shown, lock, interaction, minimized,
-- size): PolestarUIDB.damagemeter.windows[i], account-wide (the game keeps
-- it per character); sessionID is not kept (it names a recent fight).
local function data(i)
	local d = db()
	d.windows = d.windows or {}
	local w = d.windows[i]
	if not w then
		w = { type = T.DamageDone, sessionType = S.Overall, shown = i == 1 }
		d.windows[i] = w
	end
	return w
end

-- Once: the game's settings and windows as they were (Edit Mode's values on
-- the stock frame; its saved windows), so the switch keeps the player's meter.
local function seed()
	local d = db()
	if d.seeded then return end
	d.seeded = true
	local dm = rawget(_G, "DamageMeter")
	if dm then
		local function take(k, v) if d[k] == nil and v ~= nil then d[k] = v end end
		take("barHeight", rawget(dm, "barHeight"))
		take("spacing", rawget(dm, "barSpacing"))
		take("textScale", rawget(dm, "textScale"))
		take("icons", rawget(dm, "showBarIcons"))
		take("classColor", rawget(dm, "useClassColor"))
		take("numbers", rawget(dm, "numberDisplayType"))
		take("visibility", rawget(dm, "visibility"))
		take("alpha", rawget(dm, "windowAlpha"))
		local w, h = dm:GetSize()
		if w and w > 0 then
			local one = data(1)
			one.w, one.h = one.w or w, one.h or h
		end
	end
	-- The game's meter off by the player (Options, Enable Damage Meter): ours hidden alike.
	if GetCVarBool and not GetCVarBool(CVAR) and d.visibility == nil then d.visibility = V.Hidden end
	local saved = rawget(_G, "DamageMeterPerCharacterSettings")
	local list = type(saved) == "table" and saved.windowDataList
	if type(list) == "table" then
		for i = 1, WINDOWS do
			local s = list[i]
			if type(s) == "table" and type(s.damageMeterType) == "number" then
				local w = data(i)
				w.type = s.damageMeterType
				w.sessionType = type(s.sessionType) == "number" and s.sessionType or S.Overall
				w.shown = i == 1 or s.shown == true
				w.locked, w.nonInteractive, w.minimized = s.locked, s.nonInteractive, s.minimized
			end
		end
	end
end

---------------------------------------------------------------------------
-- Pieces
---------------------------------------------------------------------------

local white = H.Tex

-- A text of ours in Polestar's face, plain (the guide window's text), at the
-- meter's text size. Rows take secrets: values go in by SetFormattedText.
local function text(parent, role, color, justify)
	local fs = parent:CreateFontString(nil, "OVERLAY")
	W.Painter(fs, function(s)
		local path, size = Theme.FontSpec(role)
		H.SetFace(s, path, size, "") -- secret in combat: never Polestar's retry (HUD.lua)
	end)
	W.Color(fs, color or "text")
	fs:SetJustifyH(justify or "LEFT")
	fs:SetJustifyV("MIDDLE")
	fs:SetWordWrap(false)
	return fs
end

-- A gold glyph (the guide window's glyphs) with a hover wash round it.
local function glyph(parent, icon, size, tip, onClick)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(size + 8, size + 8)
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetSize(size, size)
	b.icon:SetPoint("CENTER")
	b.hover = white(b, "HIGHLIGHT")
	b.hover:SetAllPoints(b)
	b.psIcon = icon
	if onClick then b:SetScript("OnClick", onClick) end
	if tip then
		b:SetScript("OnEnter", function(self) W.Tooltip(self, "ANCHOR_TOP", tip) end)
		b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end
	return b
end

local function paintGlyph(b)
	b.icon:SetTexture(Theme.Media(Theme.Icon(b.psIcon)))
	b.icon:SetVertexColor(Theme.Accent())
	b.hover:SetVertexColor(Theme.Wash("hover"))
end

-- The row's colour: the accent, or with Class colour a player's class colour
-- (classFilename is never secret); a creature the accent; with Class colour
-- off an enemy in the danger colour (sourceDisplayType: secret in combat,
-- then the accent).
local function rowColor(src, classColor)
	local file = src.classFilename or src.unitClassFilename
	if classColor then
		if type(file) == "string" and file ~= "" and not src.isCreature then
			local r, g, b = Theme.ClassColor(file)
			if r then return r, g, b end
		end
	elseif D.Enemy and clean(src.sourceDisplayType) == D.Enemy then
		return Theme.Color("danger")
	end
	return Theme.Accent()
end

local function classificationMarkup(c)
	local atlas
	if c == "elite" or c == "worldboss" then atlas = "nameplates-icon-elite-gold"
	elseif c == "rare" then atlas = "UI-HUD-UnitFrame-Target-PortraitOn-Boss-Rare-Star"
	elseif c == "rareelite" then atlas = "nameplates-icon-elite-silver" end
	return atlas and CreateAtlasMarkup and CreateAtlasMarkup(atlas) or nil
end

-- A row: a button (click: the breakdown), the icon (the class's atlas under
-- the spec's icon: the spec's id is always secret, so whether it is 0 cannot
-- be read; a 0 draws nothing and the class shows), rank, name and amount,
-- and our bar (its value and maximum handed on as the game's).
local function newRow(parent)
	local r = CreateFrame("Button", nil, parent)
	r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	r.base = r:CreateTexture(nil, "ARTWORK", nil, 1)
	r.spec = r:CreateTexture(nil, "ARTWORK", nil, 2)
	r.spec:SetAllPoints(r.base)
	r.edges = ns.Hairlines(r, r.base, function() return ns.Crisp(white(r, "ARTWORK", 3)) end)
	r.bar = CreateFrame("StatusBar", nil, r)
	r.bar:SetStatusBarTexture(Theme.Media("white"))
	r.track = white(r.bar, "BACKGROUND", -8)
	r.track:SetAllPoints(r.bar)
	-- The texts on a frame over the bar: on the row itself the bar (a child
	-- frame) draws over them, and a slim bar's fill hid the names.
	local over = CreateFrame("Frame", nil, r)
	over:SetAllPoints(r)
	over:SetFrameLevel(r.bar:GetFrameLevel() + 1)
	r.rank = text(over, "label", "textMuted")
	r.who = text(over, "label", "text")
	r.amount = text(over, "number", "text", "RIGHT")
	r.aps = text(over, "label", "textMuted", "RIGHT")
	r.hover = white(r, "HIGHLIGHT")
	r.hover:SetAllPoints(r)
	r.hover:SetVertexColor(Theme.Wash("hover"))
	-- Your row (Mark your row), as the mock-up marks it after the guide
	-- window's step: the accent at YOU_WASH over the row, a 2 px accent rule
	-- down its left edge.
	r.you = white(r, "BACKGROUND", -6)
	r.you:SetAllPoints(r)
	W.Painter(r.you, function(t)
		local cr, cg, cb = Theme.Color("accent")
		t:SetVertexColor(cr, cg, cb, YOU_WASH)
	end)
	r.youMark = white(over, "OVERLAY", 2)
	r.youMark:SetWidth(2)
	r.youMark:SetPoint("TOPLEFT", r, "TOPLEFT", 0, 0)
	r.youMark:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", 0, 0)
	W.Painter(r.youMark, function(t) t:SetVertexColor(Theme.Color("accent")) end)
	return r
end

-- The row on our grid: lines, the texts ROW_PAD in, (LINE_H + LINE_GAP) / 2
-- above the middle, the line along the foot ROW_PAD in; bars, the slim bar
-- the row's width, the texts ROW_PAD in on its middle. The icon (Spec icons)
-- a square at the start, the rest after it.
local function rowHeight(o) return o.rows == "lines" and o.barHeight + LINE_EXTRA or o.barHeight end
local function rowStep(o) return o.rows == "lines" and rowHeight(o) or o.barHeight + o.spacing end
local function layRow(r, h, mode, icon)
	local key = h .. mode .. tostring(icon)
	if r.laid == key then return end
	r.laid = key
	r.psGap = nil
	r:SetHeight(h)
	r.base:ClearAllPoints()
	r.bar:ClearAllPoints()
	r.rank:ClearAllPoints()
	r.amount:ClearAllPoints()
	r.aps:ClearAllPoints()
	local x = 0
	if mode == "lines" then
		-- Text over the line: its foot LINE_FOOT + LINE_H + LINE_GAP over the row's.
		local y = LINE_FOOT + LINE_H + LINE_GAP
		x = LINE_PAD
		if icon then
			local size = math.max(8, h - LINE_FOOT - 6) -- the text and the line, 6 under the row's top
			r.base:SetSize(size, size)
			r.base:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", LINE_PAD, LINE_FOOT)
			x = LINE_PAD + size + RANK_GAP
		end
		r.bar:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", x, LINE_FOOT)
		r.bar:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", -LINE_PAD, LINE_FOOT)
		r.bar:SetHeight(LINE_H)
		r.rank:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", x, y)
		r.aps:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", -LINE_PAD, y)
		r.amount:SetPoint("BOTTOMRIGHT", r.aps, "BOTTOMLEFT", -AMOUNT_GAP, 0)
	else
		if icon then
			r.base:SetSize(h, h)
			r.base:SetPoint("LEFT", r, "LEFT", 0, 0)
			x = h + 4
		end
		r.bar:SetPoint("TOPLEFT", r, "TOPLEFT", x, -ROW_INSET)
		r.bar:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", 0, ROW_INSET)
		r.rank:SetPoint("LEFT", r, "LEFT", x + ROW_PAD, 0)
		r.aps:SetPoint("RIGHT", r, "RIGHT", -ROW_PAD, 0)
		r.amount:SetPoint("RIGHT", r.aps, "LEFT", 0, 0)
	end
	r.base:SetShown(icon)
	r.spec:SetShown(icon)
	ns.PaintHairlines(r.edges, icon, Theme.Color("border"))
end

-- The name after the rank: RANK_GAP after a rank (guide lines), none
-- without one (a death, a spell, slim bars' "1. ").
local function placeWho(r, mode)
	local gap = (mode == "lines" and r.rank:GetText() ~= "") and RANK_GAP or 0
	if r.psGap == gap then return end
	r.psGap = gap
	r.who:ClearAllPoints()
	r.who:SetPoint("BOTTOMLEFT", r.rank, "BOTTOMRIGHT", gap, 0)
	r.who:SetPoint("RIGHT", r.amount, "LEFT", -8, 0)
end

local function paintBar(r, mode, cr, cg, cb)
	local c = r.psColor
	if c and c[1] == cr and c[2] == cg and c[3] == cb and c[4] == mode then return end
	r.psColor = { cr, cg, cb, mode }
	local fill = r.bar:GetStatusBarTexture()
	fill:SetVertexColor(1, 1, 1, 1)
	local wr, wg, wb = Theme.Wash("progress")
	if mode == "bars" then
		local br, bg, bb = Theme.Color("bg")
		local lo, hi = FILL_LO, FILL_HI
		fill:SetGradient("HORIZONTAL", CreateColor(cr * lo + br * (1 - lo), cg * lo + bg * (1 - lo), cb * lo + bb * (1 - lo), 1),
			CreateColor(cr * hi + br * (1 - hi), cg * hi + bg * (1 - hi), cb * hi + bb * (1 - hi), 1))
		r.track:SetVertexColor(wr, wg, wb, TRACK)
	else
		local k = LINE_HI
		fill:SetGradient("HORIZONTAL", CreateColor(cr * LINE_LO, cg * LINE_LO, cb * LINE_LO, 1),
			CreateColor(cr + (1 - cr) * k, cg + (1 - cg) * k, cb + (1 - cb) * k, 1))
		r.track:SetVertexColor(wr, wg, wb, LINE_TRACK)
	end
end

-- "3m 22s" (the game's death time: SecondsFormatter, one-letter units, two at most).
local function deathTime(s)
	s = clean(s)
	if not s or s == -1 then return "" end
	s = math.floor(s)
	local m = math.floor(s / 60)
	if m >= 60 then return string.format("%dh %dm", math.floor(m / 60), m % 60) end
	if m > 0 then return string.format("%dm %ds", m, s % 60) end
	return string.format("%ds", s)
end

-- The amount as the game writes it (Numbers: Minimal, Compact, Complete;
-- DamageMeterEntry.lua): the main value (per second for DPS and HPS), the
-- other in brackets, the share of the session's total. The share is maths:
-- only on clean values.
-- Short numbers as the mock-up's (29K, 5.1K: AbbreviateNumbers, which takes
-- a secret), else the game's. Its own breakpoints leave a number under 1,000
-- as it is (607.0208...), so ours: the game's K, M and B (one decimal under
-- ten of them) and a whole number under 1,000 (checked in game 2026-12-17).
local function breakpoint(b, a, s, f) return { breakpoint = b, abbreviation = a, significandDivisor = s, fractionDivisor = f, abbreviationIsGlobal = false } end
local SHORT_OPTIONS = { breakpointData = {
	breakpoint(1e10, "B", 1e9, 1), breakpoint(1e9, "B", 1e8, 10), breakpoint(1e7, "M", 1e6, 1), breakpoint(1e6, "M", 1e5, 10),
	breakpoint(1e4, "K", 1e3, 1), breakpoint(1e3, "K", 1e2, 10), breakpoint(0, "", 1, 1),
} }
local function short(v)
	if AbbreviateNumbers then
		local ok, t = pcall(AbbreviateNumbers, v, SHORT_OPTIONS)
		if ok and t then return t end
	end
	return (AbbreviateLargeNumbers or tostring)(v)
end
-- An entry's amount, by Numbers (Minimal: the amount; Compact: and its per
-- second; Complete: and its share, out of combat). Guide lines: the amount
-- short on r.amount, the rest muted on r.aps; slim bars: the game's formats
-- on r.amount.
local function setValue(r, e, numbers, mode)
	local abbr = AbbreviateLargeNumbers or AbbreviateNumbers
	local main = (e.vpsPrimary and e.aps) or e.value or 0
	local paren
	if numbers ~= N.Minimal then
		if e.vpsPrimary then paren = e.value
		elseif not e.suppressVps then paren = e.aps or 0 end
	end
	local pct
	if numbers == N.Complete then
		local v, t = clean(e.value), clean(e.total)
		if v and t and t > 0 then pct = math.floor(v / t * 100 + 0.5) end
	end
	local fs = r.amount
	if mode == "lines" then
		fs:SetFormattedText("%s", short(main))
		if paren and pct then r.aps:SetFormattedText("%s  %d%%", short(paren), pct)
		elseif pct then r.aps:SetFormattedText("%d%%", pct)
		elseif paren then r.aps:SetFormattedText("%s", short(paren))
		else r.aps:SetText("") end
		return
	end
	r.aps:SetText("")
	if paren and pct then
		fs:SetFormattedText(DAMAGE_METER_ENTRY_FORMAT_COMPLETE, abbr(main), abbr(paren), pct)
	elseif pct then
		fs:SetFormattedText(DAMAGE_METER_ENTRY_FORMAT_COMPLETE_NO_PARENTHESIS, abbr(main), pct)
	elseif paren then
		fs:SetFormattedText(DAMAGE_METER_ENTRY_FORMAT_COMPACT, abbr(main), abbr(paren))
	else
		fs:SetFormattedText(DAMAGE_METER_ENTRY_FORMAT_MINIMAL, abbr(main))
	end
end

-- One source row (a window's list): e = { src, index, max, total, ... }.
local function fillSource(r, e, o)
	local src = e.src
	local death = (clean(src.deathRecapID) or 0) ~= 0
	layRow(r, rowHeight(o), o.rows, o.icons and not e.suppressIcon)
	if death then
		r.rank:SetText("")
		r.who:SetFormattedText("%s", src.name)
		r.amount:SetText(deathTime(src.deathTimeSeconds))
		r.aps:SetText("")
		r.bar:SetMinMaxValues(0, 1)
		r.bar:SetValue(1)
	else
		r.rank:SetFormattedText(o.rows == "lines" and "%d" or "%d. ", e.index)
		local mark = classificationMarkup(src.classification)
		if not mark and o.classColor and D.Enemy and clean(src.sourceDisplayType) == D.Enemy then
			local f = src.factionGroup
			if f == "Horde" or f == "Alliance" then mark = CreateAtlasMarkup and CreateAtlasMarkup(f == "Horde" and "HordeSymbol" or "AllianceSymbol") end
		end
		if mark then r.who:SetFormattedText("%s %s", mark, src.name) else r.who:SetFormattedText("%s", src.name) end
		setValue(r, { value = src.totalAmount, aps = src.amountPerSecond, total = e.total,
			vpsPrimary = e.vpsPrimary, suppressVps = e.suppressVps }, o.numbers, o.rows)
		r.bar:SetMinMaxValues(0, e.max or 0)
		r.bar:SetValue(src.totalAmount or 0)
	end
	local file = src.classFilename
	if type(file) == "string" and file ~= "" and GetClassAtlas then r.base:SetAtlas(GetClassAtlas(file)) else r.base:SetTexture(nil) end
	r.spec:SetTexture(src.specIconID)
	placeWho(r, o.rows)
	local you = o.markYou and src.isLocalPlayer and true or false
	r.you:SetShown(you)
	r.youMark:SetShown(you)
	paintBar(r, o.rows, rowColor({ classFilename = file, isCreature = src.sourceCreatureID ~= nil and file == "", sourceDisplayType = src.sourceDisplayType }, o.classColor))
end

-- One spell row (a breakdown): the game's spell entry (DamageMeterSpellEntryMixin).
local function fillSpell(r, sp, max, total, o)
	layRow(r, rowHeight(o), o.rows, o.icons)
	local d = sp.combatSpellDetails or {}
	local id = sp.spellID
	local spell = id and C_Spell.GetSpellName(id) or ""
	r.rank:SetText("")
	local unit = d.unitName
	if sp.creatureName and sp.creatureName ~= "" then
		r.who:SetFormattedText(DAMAGE_METER_SPELL_ENTRY_CREATURE, spell, sp.creatureName)
	elseif unit and unit ~= "" then
		local who = unit
		if d.unitClassFilename and d.unitClassFilename ~= "" then who = ns.ClassText(d.unitClassFilename, unit) end
		local mark = classificationMarkup(d.classification)
		if mark then who = mark .. " " .. who end
		if spell ~= "" then r.who:SetFormattedText(DAMAGE_METER_SPELL_ENTRY_UNIT, spell, who) else r.who:SetText(who) end
	else
		r.who:SetText(spell)
	end
	setValue(r, { value = sp.totalAmount, aps = sp.amountPerSecond, total = total }, N.Complete, o.rows)
	placeWho(r, o.rows)
	r.bar:SetMinMaxValues(0, max or 0)
	r.bar:SetValue(sp.totalAmount or 0)
	local file = d.unitClassFilename
	if type(file) == "string" and file ~= "" and GetClassAtlas then r.base:SetAtlas(GetClassAtlas(file))
	else r.base:SetTexture(id and C_Spell.GetSpellTexture(id) or nil) end
	r.spec:SetTexture(d.specIconID)
	r.spellID = id
	r.you:Hide()
	r.youMark:Hide()
	paintBar(r, o.rows, rowColor({ classFilename = o.class, unitClassFilename = file, isCreature = d.isMob and not d.isPet }, o.classColor))
end

local function options()
	return { barHeight = opt("barHeight"), spacing = opt("spacing"), rows = opt("rows"), icons = opt("icons"),
		classColor = opt("classColor"), numbers = opt("numbers"), markYou = opt("markYou") }
end

---------------------------------------------------------------------------
-- Lists (a window's sources, a breakdown's spells)
---------------------------------------------------------------------------

-- A list of pooled rows over a clipping frame, scrolled by the wheel a row
-- at a time; a thin thumb at its right edge while it scrolls.
local function newList(parent)
	local l = CreateFrame("Frame", nil, parent)
	l:SetClipsChildren(true)
	l:EnableMouseWheel(true)
	l.rows, l.offset = {}, 0
	l.thumb = white(l, "OVERLAY", 6)
	l.thumb:SetWidth(2)
	return l
end

local function listRow(l, i)
	local r = l.rows[i]
	if not r then
		r = newRow(l)
		l.rows[i] = r
		r.rank:SetTextScale(opt("textScale"))
		r.who:SetTextScale(opt("textScale"))
		r.amount:SetTextScale(opt("textScale"))
		r.aps:SetTextScale(opt("textScale"))
		if l.onRow then l.onRow(r) end
	end
	return r
end

-- How many rows fit (the list's height: our own layout numbers).
local function fits(l, o)
	local h = l.psHeight or 0
	local gap = rowStep(o) - rowHeight(o)
	return math.max(1, math.floor((h + gap) / rowStep(o)))
end

local function placeRows(l, n, o)
	for i = 1, n do
		local r = listRow(l, i)
		r:ClearAllPoints()
		r:SetPoint("TOPLEFT", l, "TOPLEFT", 0, -(i - 1) * rowStep(o))
		r:SetPoint("RIGHT", l, "RIGHT", o.rows == "lines" and 0 or -4, 0)
		r:Show()
	end
	for i = n + 1, #l.rows do l.rows[i]:Hide() end
end

local function paintThumb(l, count, shown)
	local over = count > shown
	l.thumb:SetShown(over)
	if not over then return end
	local h = l.psHeight or 0
	local th = math.max(12, h * shown / count)
	l.thumb:ClearAllPoints()
	l.thumb:SetHeight(th)
	l.thumb:SetPoint("TOPRIGHT", l, "TOPRIGHT", 0, -(h - th) * l.offset / (count - shown))
	local r, g, b = Theme.Wash("progress")
	l.thumb:SetVertexColor(r, g, b, 0.6)
end

-- The list's height, from our own numbers (the window's or flyout's height
-- less the head and pads), so no rect is read.
local function sizeList(l, h)
	l.psHeight = math.max(0, h)
end
-- A list on its window: guide lines edge to edge (LINES_X in, 1 under the
-- rule), slim bars LIST_X in and LIST_TOP under it. top0: the rule's depth
-- on rel; foot: the room left under the list. -> the list's top inset.
local function anchorList(l, rel, top0, foot, mode)
	local x, t = LIST_X, LIST_TOP
	if mode == "lines" then x, t = LINES_X, 1 end
	if l.psMode ~= mode then
		l.psMode = mode
		l:ClearAllPoints()
		l:SetPoint("TOPLEFT", rel, "TOPLEFT", x, -(top0 + t))
		l:SetPoint("BOTTOMRIGHT", rel, "BOTTOMRIGHT", -x, foot)
	end
	return t
end

---------------------------------------------------------------------------
-- The breakdown (DamageMeterSourceWindow): a flyout beside its window
---------------------------------------------------------------------------

local function hideFlyout(w)
	if w.fly then w.fly:Hide() end
end

local refreshFlyout

local function flyout(w)
	if w.fly then return w.fly end
	local f = CreateFrame("Frame", NAME .. w.index .. "Breakdown", w)
	f:SetFrameStrata("HIGH")
	f:EnableMouse(true)
	f:SetResizable(true)
	f:SetResizeBounds(MIN_W, MIN_H)
	f:Hide()
	f.ground = H.Ground(f)
	f.ground.look = H.METER
	f.title = text(f, "heading", "text")
	f.title:SetPoint("LEFT", f, "TOPLEFT", HEAD_PAD, -HEAD / 2)
	f.title:SetPoint("RIGHT", f, "TOPRIGHT", -30, -HEAD / 2)
	f.close = glyph(f, "close", 10, CLOSE, function() f:Hide() end)
	f.close:SetPoint("RIGHT", f, "TOPRIGHT", -(HEAD_PAD - 4), -HEAD / 2)
	f.rule = ns.Crisp(white(f, "BORDER", 7))
	f.rule:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -HEAD)
	f.rule:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, -HEAD)
	f.note = text(f, "label", "textMuted", "CENTER")
	f.note:SetWordWrap(true)
	f.list = newList(f)
	anchorList(f.list, f, HEAD, LIST_FOOT + 8, opt("rows"))
	f.note:SetPoint("TOPLEFT", f.list, "TOPLEFT", 12, -8)
	f.note:SetPoint("TOPRIGHT", f.list, "TOPRIGHT", -12, -8)
	f.list.onRow = function(r)
		r:SetScript("OnEnter", function(self)
			local id = clean(self.spellID)
			if not id then return end
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetSpellByID(id, false)
			GameTooltip:Show()
		end)
		r:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end
	f.list:SetScript("OnMouseWheel", function(l, delta)
		l.offset = l.offset - delta
		refreshFlyout(w)
	end)
	f.grip = glyph(f, "resize", 10)
	f.grip:SetScript("OnMouseDown", function(_, button)
		if button ~= "LeftButton" then return end
		f.psSizing = true
		f:StartSizing(f.right and "BOTTOMRIGHT" or "BOTTOMLEFT")
	end)
	f.grip:SetScript("OnMouseUp", function()
		if not f.psSizing then return end
		f.psSizing = nil
		f:StopMovingOrSizing()
		if f.SetUserPlaced then f:SetUserPlaced(false) end
		db().flyW, db().flyH = f:GetSize()
		refreshFlyout(w)
	end)
	f:SetScript("OnHide", function(self)
		self.source, self.sticky = nil, nil
		self:UnregisterEvent("GLOBAL_MOUSE_DOWN")
	end)
	f:SetScript("OnShow", function(self) self:RegisterEvent("GLOBAL_MOUSE_DOWN") end)
	-- A click outside closes it unless it is sticky (shift-click; the game's GLOBAL_MOUSE_DOWN).
	f:SetScript("OnEvent", function(self)
		if self.sticky then return end
		for _, focus in ipairs(GetMouseFoci and GetMouseFoci() or {}) do
			local p = focus
			while p do
				if p == self then return end
				p = p.GetParent and p:GetParent()
			end
		end
		self:Hide()
	end)
	w.fly = f
	H.PaintGround(f.ground, FLYOUT_GROUND)
	ns.PaintHairlines({ f.rule }, true, Theme.Wash("divider"))
	paintGlyph(f.close)
	paintGlyph(f.grip)
	return f
end

-- Its place: beside the window, on the side away from the screen's edge
-- (the game's AnchorToSessionWindow), the window's height unless resized.
local function placeFlyout(w, f)
	local cx = w:GetCenter()
	local ux = UIParent:GetCenter()
	f.right = (cx or 0) < (ux or 0)
	f:ClearAllPoints()
	local d = db()
	local fw, fh = d.flyW or FLYOUT_W, d.flyH or (w.data.h or DEF_H)
	f:SetSize(fw, fh)
	f.grip:ClearAllPoints()
	if f.right then
		f:SetPoint("TOPLEFT", w, "TOPRIGHT", 4, 0)
		f.grip:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
		f.grip.icon:SetTexCoord(0, 1, 0, 1)
	else
		f:SetPoint("TOPRIGHT", w, "TOPLEFT", -4, 0)
		f.grip:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
		f.grip.icon:SetTexCoord(1, 0, 0, 1)
	end
	sizeList(f.list, fh - HEAD - anchorList(f.list, f, HEAD, LIST_FOOT + 8, opt("rows")) - LIST_FOOT - 8)
end

function refreshFlyout(w)
	local f = w.fly
	if not (f and f:IsShown() and f.source) then return end
	local s = f.source
	local o = options()
	o.class = s.classFilename
	if f.psSizing == nil then
		local _, fh = f:GetSize()
		sizeList(f.list, fh - HEAD - anchorList(f.list, f, HEAD, LIST_FOOT + 8, o.rows) - LIST_FOOT - 8)
	end
	local guid, creature = s.sourceGUID, s.sourceCreatureID
	local session
	-- In combat every field of it is secret (names and flags fillSpell reads),
	-- one opened before the fight too, and a secret GUID is taken only from
	-- the game's own code: it waits for the fight's end (refreshed then, its
	-- row giving the GUID again).
	if not inCombat() and not ((guid ~= nil and not clean(guid)) or (creature ~= nil and not clean(creature))) then
		local d = w.data
		if d.sessionType then session = C_DamageMeter.GetCombatSessionSourceFromType(d.sessionType, d.type, guid, creature)
		elseif d.sessionID then session = C_DamageMeter.GetCombatSessionSourceFromID(d.sessionID, d.type, guid, creature) end
	end
	if session and session.maxAmount ~= nil and not clean(session.maxAmount) then session = nil end -- still secret
	local spells = session and session.combatSpells or {}
	f.note:SetShown(not session)
	f.note:SetText(not session and "The breakdown shows once the fight is over." or "")
	local l = f.list
	local shown = fits(l, o)
	local count = #spells
	l.offset = math.max(0, math.min(l.offset, count - shown))
	local n = math.min(shown, count)
	placeRows(l, n, o)
	for i = 1, n do fillSpell(l.rows[i], spells[l.offset + i], session.maxAmount, session.totalAmount, o) end
	paintThumb(l, count, shown)
end

local function flyoutTitle(f, src)
	f.title:SetFormattedText("%s", src.name)
	local file = src.classFilename
	if type(file) == "string" and file ~= "" then f.title:SetTextColor(Theme.ClassColor(file)) else f.title:SetTextColor(Theme.Color("text")) end
end

local function showFlyout(w, src, index, sticky)
	-- A death: the game's death recap (as its meter does).
	local recap = clean(src.deathRecapID)
	if recap and recap ~= 0 then
		if OpenDeathRecapUI then OpenDeathRecapUI(recap) end
		return
	end
	local f = flyout(w)
	f.source, f.index, f.sticky = src, index, sticky and true or false
	f.close:SetShown(f.sticky)
	flyoutTitle(f, src)
	f.list.offset = 0
	placeFlyout(w, f)
	f:Show()
	refreshFlyout(w)
end

---------------------------------------------------------------------------
-- Windows (DamageMeterSessionWindow)
---------------------------------------------------------------------------

local refresh, apply, showWindow, hideWindow, menuType, menuSession, menuSettings, swap

local function canMove(w) return not w.data.locked and not w.data.nonInteractive and not w.covering end

-- Dropped: TOPLEFT off UIParent's BOTTOMLEFT, kept by ns.Place (dragged).
local function dropped(w)
	w:StopMovingOrSizing()
	if w.SetUserPlaced then w:SetUserPlaced(false) end
	local x, y = w:GetLeft(), w:GetTop()
	w:ClearAllPoints()
	w:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, y)
end

local function window(i)
	if wins[i] then return wins[i] end
	local w = CreateFrame("Frame", NAME .. i, UIParent)
	w.index, w.data = i, data(i)
	w:SetFrameStrata("MEDIUM")
	w:SetFrameLevel(10 + i * 10) -- each newer window over the earlier ones
	w:SetClampedToScreen(true)
	w:SetMovable(true)
	w:SetResizable(true)
	w:SetResizeBounds(MIN_W, MIN_H)
	w:SetSize(w.data.w or DEF_W, w.data.h or DEF_H)
	w:Hide()
	w.ground = H.Ground(w)
	w.ground.look = H.METER
	-- The head: a strip of HEAD, the guide window's rule under it.
	local head = CreateFrame("Frame", nil, w)
	head:SetPoint("TOPLEFT", w, "TOPLEFT", 0, 0)
	head:SetPoint("TOPRIGHT", w, "TOPRIGHT", 0, 0)
	head:SetHeight(HEAD)
	head:EnableMouse(true)
	head:RegisterForDrag("LeftButton")
	head:SetScript("OnDragStart", function() if canMove(w) then w.dragging = true; w:StartMoving() end end)
	head:SetScript("OnDragStop", function()
		if not w.dragging then return end
		w.dragging = nil
		dropped(w)
	end)
	w.head = head
	w.rule = ns.Crisp(white(w, "BORDER", 7))
	w.rule:SetPoint("TOPLEFT", head, "BOTTOMLEFT", 0, 0)
	w.rule:SetPoint("TOPRIGHT", head, "BOTTOMRIGHT", 0, 0)
	-- Left: the timer, the type (chevron and title: its menu); right: the
	-- session letter (its menu), settings and minimize glyphs, the last
	-- HEAD_PAD in; all on the head's middle line.
	w.timer = text(head, "number", "textDim")
	w.timer:SetPoint("LEFT", head, "LEFT", HEAD_PAD, 0)
	w.minimize = glyph(head, "chevron-up", 12, nil, function()
		w.data.minimized = not w.data.minimized
		apply(w)
	end)
	w.minimize:SetPoint("RIGHT", head, "RIGHT", -(HEAD_PAD - 4), 0)
	w.gear = glyph(head, "gear", 14, DAMAGE_METER_OPEN_SETTINGS, function(self) menuSettings(w, self) end)
	w.gear:SetPoint("RIGHT", w.minimize, "LEFT", 0, 0)
	-- Over the loot window: back to it (M.Toggle), left of the gear.
	w.loot = glyph(head, "layers", 14, "Show the loot window", function() M.Toggle() end)
	w.loot:SetPoint("RIGHT", w.gear, "LEFT", 0, 0)
	w.loot:Hide()
	w.session = CreateFrame("Button", nil, head)
	w.session:SetSize(22, 22)
	w.session:SetPoint("RIGHT", w.gear, "LEFT", 0, 0)
	w.session.label = text(w.session, "label", "accent", "CENTER")
	w.session.label:SetPoint("CENTER")
	w.session.hover = white(w.session, "HIGHLIGHT")
	w.session.hover:SetAllPoints(w.session)
	w.session:SetScript("OnClick", function(self) menuSession(w, self) end)
	w.typeBtn = CreateFrame("Button", nil, head)
	w.typeBtn:SetPoint("LEFT", w.timer, "RIGHT", 0, 0)
	w.typeBtn:SetPoint("RIGHT", w.session, "LEFT", -4, 0)
	w.typeBtn:SetHeight(22)
	w.typeBtn.chev = w.typeBtn:CreateTexture(nil, "ARTWORK")
	w.typeBtn.chev:SetSize(10, 10)
	w.typeBtn.chev:SetPoint("LEFT", w.typeBtn, "LEFT", 0, 0)
	w.typeBtn.label = text(w.typeBtn, "heading", "text")
	w.typeBtn.label:SetPoint("LEFT", w.typeBtn.chev, "RIGHT", 4, 0)
	w.typeBtn.label:SetPoint("RIGHT", w.typeBtn, "RIGHT", 0, 0)
	w.typeBtn:SetScript("OnClick", function(self) menuType(w, self) end)
	-- The body (hidden while minimized): the list, the not-active line, the resize grip.
	local body = CreateFrame("Frame", nil, w)
	body:SetPoint("TOPLEFT", head, "BOTTOMLEFT", 0, 0)
	body:SetPoint("BOTTOMRIGHT", w, "BOTTOMRIGHT", 0, 0)
	w.body = body
	w.list = newList(body)
	anchorList(w.list, body, 0, LIST_FOOT, opt("rows"))
	w.list:SetScript("OnMouseWheel", function(l, delta)
		l.offset = l.offset - delta
		refresh(w)
	end)
	w.list.onRow = function(r)
		r:SetScript("OnClick", function(self)
			if self.src then showFlyout(w, self.src, self.srcIndex, IsShiftKeyDown()) end
		end)
	end
	w.notActive = text(body, "label", "textMuted", "CENTER")
	w.notActive:SetWordWrap(true)
	w.notActive:SetPoint("TOPLEFT", body, "TOPLEFT", 20, -12)
	w.notActive:SetPoint("TOPRIGHT", body, "TOPRIGHT", -20, -12)
	w.grip = glyph(body, "resize", 10)
	w.grip:SetPoint("BOTTOMRIGHT", body, "BOTTOMRIGHT", 0, 0)
	w.grip:SetScript("OnMouseDown", function(_, button)
		if button ~= "LeftButton" or not canMove(w) then return end
		w.psSizing = true
		w:StartSizing("BOTTOMRIGHT")
	end)
	w.grip:SetScript("OnMouseUp", function()
		if not w.psSizing then return end
		w.psSizing = nil
		dropped(w)
		w.data.w, w.data.h = w:GetSize()
		apply(w)
	end)
	w:SetScript("OnHide", function() hideFlyout(w) end)
	wins[i] = w
	-- Its place: our Move frames, dragged by its head while unlocked. The
	-- first window starts where the game's meter was (Edit Mode's place).
	local label = i == 1 and "Damage meter" or ("Damage meter " .. i)
	-- Its box is its own size, not the loot window's while it covers that.
	local function height() return w.data.minimized and HEAD or w.data.h or DEF_H end
	w.place = ns.Place(NAME .. i, w, { label = label, dragged = true, fixedSize = true,
		size = function()
			local k = w:GetEffectiveScale() / UIParent:GetEffectiveScale()
			return (w.data.w or DEF_W) * k, height() * k
		end,
		page = "damagemeter",
		resize = { w = DEF_W, h = DEF_H, minW = MIN_W, maxW = MAX_W, minH = MIN_H, maxH = MAX_H,
			get = function() return w.data.w or DEF_W, w.data.h or DEF_H end,
			fixedH = function() return w.data.minimized end, -- only its head shows
			set = function(nw, nh)
				w.data.w, w.data.h = nw, nh
				w.covering = nil -- at its own place while sized; done (apply) puts it back over the loot window
				w:SetSize(nw, height())
				refresh(w)
			end,
			done = function() apply(w) end },
		enabled = function() return on and (i == 1 or w.data.shown) and true or false end,
		anchor = function() return "TOPLEFT", "BOTTOMLEFT" end,
		seed = i == 1 and function()
			local dm = rawget(_G, "DamageMeter")
			local x, y = dm and dm:GetLeft(), dm and dm:GetTop()
			if not (x and y) then return end
			local k = dm:GetEffectiveScale() / UIParent:GetEffectiveScale()
			return "TOPLEFT", "BOTTOMLEFT", x * k, y * k
		end or nil,
		default = function()
			local k = i - 1
			return "TOPLEFT", "BOTTOMLEFT", 40 + k * 40, UIParent:GetHeight() * 0.55 - k * 40
		end })
	return w
end

-- The window's look (its ground, rule, glyphs and texts), on Theme.OnChanged.
local function paintWindow(w)
	H.PaintGround(w.ground, H.GroundAlpha(H.METER))
	ns.PaintHairlines({ w.rule }, true, Theme.Wash("divider"))
	paintGlyph(w.minimize)
	paintGlyph(w.gear)
	paintGlyph(w.loot)
	paintGlyph(w.grip)
	w.session.hover:SetVertexColor(Theme.Wash("hover"))
	w.typeBtn.chev:SetTexture(Theme.Media(Theme.Icon("chevron-down")))
	w.typeBtn.chev:SetVertexColor(Theme.Accent())
	if w.fly then
		H.PaintGround(w.fly.ground, FLYOUT_GROUND)
		ns.PaintHairlines({ w.fly.rule }, true, Theme.Wash("divider"))
		paintGlyph(w.fly.close)
		paintGlyph(w.fly.grip)
	end
	for _, l in ipairs({ w.list, w.fly and w.fly.list or nil }) do
		for _, r in ipairs(l.rows) do
			r.psColor, r.laid = nil, nil
			r.hover:SetVertexColor(Theme.Wash("hover"))
		end
	end
end

local function combatSession(w)
	local d = w.data
	if d.sessionType then return C_DamageMeter.GetCombatSessionFromType(d.sessionType, d.type) end
	if d.sessionID then return C_DamageMeter.GetCombatSessionFromID(d.sessionID, d.type) end
end

-- The session timer (the game's ShouldDisplaySessionTimer): a past fight
-- its length; Current and Overall the session's running length while in
-- combat (GetSessionDurationSeconds: clean in combat, seen in game), else none.
local function durationOf(w)
	local d = w.data
	if not d.sessionType or d.sessionType == S.Expired then
		for _, a in ipairs(C_DamageMeter.GetAvailableCombatSessions()) do
			if a.sessionID == d.sessionID then return clean(a.durationSeconds) end
		end
		return nil
	end
	if inCombat() then return clean(C_DamageMeter.GetSessionDurationSeconds(d.sessionType)) end
end

local function paintTimer(w)
	local s = durationOf(w)
	if s and s ~= 0 then w.timer:SetFormattedText("[%s] ", SecondsToClock(s)) else w.timer:SetText("") end
end

function refresh(w)
	if not w:IsShown() then return end
	local d = w.data
	local o = options()
	w.typeBtn.label:SetText(typeName(d.type))
	w.session.label:SetText(d.sessionType and (SHORT[d.sessionType] or "?") or tostring(d.sessionID or "?"))
	paintTimer(w)
	if d.minimized then return end
	local session = combatSession(w)
	local sources = session and session.combatSources or {}
	local count = #sources
	local l = w.list
	local h = w.covering and w.coverH or d.h or DEF_H
	sizeList(l, h - HEAD - anchorList(l, w.body, 0, LIST_FOOT, o.rows) - LIST_FOOT)
	local shown = fits(l, o)
	l.offset = math.max(0, math.min(l.offset, count - shown))
	-- The local player kept in view (the game's pinned LocalPlayerEntry):
	-- scrolled out above, in the first slot; below, in the last.
	local me
	if ALWAYS_LOCAL[d.type] then
		for i, s in ipairs(sources) do if s.isLocalPlayer then me = i break end end
	end
	local n = math.min(shown, count)
	placeRows(l, n, o)
	local ctx = { max = session and session.maxAmount, total = session and session.totalAmount, vpsPrimary = VPS_PRIMARY[d.type],
		suppressIcon = SUPPRESS_ICON[d.type], suppressVps = SUPPRESS_VPS[d.type] }
	for slot = 1, n do
		local i = l.offset + slot
		if me and me <= l.offset and slot == 1 then i = me
		elseif me and me > l.offset + n and slot == n then i = me end
		local r = l.rows[slot]
		ctx.src, ctx.index = sources[i], i
		r.src, r.srcIndex = sources[i], i
		fillSource(r, ctx, o)
		r:EnableMouse(not d.nonInteractive)
	end
	paintThumb(l, count, shown)
	-- No rows: one muted line (the count is the list's length, clean in combat).
	w.notActive:SetText(count == 0 and (EMPTY[d.type] or "Nothing yet") or "")
	-- The breakdown follows its source: once clean, its row gives the GUID again
	-- (yours by its flag; another's by its index, now maybe another player's: the title says whose).
	local f = w.fly
	if f and f:IsShown() and f.source and f.index then
		if f.source.sourceGUID ~= nil and not clean(f.source.sourceGUID) then
			local i = f.index
			if f.source.isLocalPlayer then
				i = nil
				for k, s in ipairs(sources) do if s.isLocalPlayer then i = k break end end
			end
			local s = i and sources[i]
			if s and clean(s.sourceGUID) ~= nil then
				f.source, f.index = s, i
				flyoutTitle(f, s)
			end
		end
		refreshFlyout(w)
	end
end

-- Shown: ours on, the meter available, its Visibility.
local function visible()
	if not on then return false end
	if C_DamageMeter.IsDamageMeterAvailable and not C_DamageMeter.IsDamageMeterAvailable() then return false end
	if forced ~= nil then return forced end
	local v = opt("visibility")
	if v == V.Hidden then return false end
	if v == V.InCombat then return inCombat() end
	if v == SWAP then return swapping or raiding end
	if v == V.InGroup then return IsInGroup() and true or false end
	return true
end

-- A window as its state says: shown, minimized, interactive, alpha, text size.
function apply(w)
	local d = w.data
	local show = visible() and (w.index == 1 or d.shown) and true or false
	w:SetShown(show)
	if not show then
		if w.covering then w.covering = nil; w.place() end -- swapped out: back at its own place
		return
	end
	-- Placed once shown (ns.Place places only an enabled piece; ours was off when made).
	if not w.placed then
		w.placed = true
		w.place()
	end
	w:SetAlpha(opt("alpha"))
	w.body:SetShown(not d.minimized)
	if d.minimized then hideFlyout(w) end
	w:SetSize(d.w or DEF_W, d.minimized and HEAD or (d.h or DEF_H))
	-- Swapped in: the first window on the loot window's box (header to
	-- ground), above its floating tab; back at its own place after.
	local chat, top, foot = nil, nil, nil
	if w.index == 1 and opt("visibility") == SWAP and ns.LootChat then chat, top, foot = ns.LootChat() end
	if chat then
		w.covering = true
		-- The box: the ground's sides and foot (`foot`), up to the header's top
		-- (`top`; our header is as wide as our ground, the stock tab narrower), so
		-- the swap does not jump. Its height there (clean chat rects, each in its
		-- own scale) for the rows that fit; its own d.h stays for its own place.
		local ws = w:GetEffectiveScale()
		local t, ft, b = top:GetTop(), foot:GetTop(), foot:GetBottom()
		local ts, fs = top:GetEffectiveScale(), foot:GetEffectiveScale()
		local lift = t and ft and (t * ts - ft * fs) / ws or 0
		w.coverH = t and b and (t * ts - b * fs) / ws or nil
		w:ClearAllPoints()
		w:SetPoint("TOPLEFT", foot, "TOPLEFT", 0, lift)
		w:SetPoint("TOPRIGHT", foot, "TOPRIGHT", 0, lift)
		if not d.minimized then w:SetPoint("BOTTOM", foot, "BOTTOM", 0, 0) end
		local tab = _G[chat:GetName() .. "Tab"]
		if tab then w:SetFrameLevel(math.max(w:GetFrameLevel(), tab:GetFrameLevel() + 5)) end
	elseif w.covering then
		w.covering = nil
		w.place()
	end
	w.loot:SetShown(w.covering and true or false)
	w.session:SetPoint("RIGHT", w.covering and w.loot or w.gear, "LEFT", 0, 0)
	w.minimize.psIcon = d.minimized and "chevron-down" or "chevron-up"
	paintGlyph(w.minimize)
	local mouse = not d.nonInteractive
	w.head:EnableMouse(mouse)
	w.typeBtn:EnableMouse(mouse)
	w.session:EnableMouse(mouse)
	w.grip:EnableMouse(mouse)
	w.grip:SetShown(canMove(w))
	w.list:EnableMouseWheel(mouse)
	local scale = opt("textScale")
	for _, fs in ipairs({ w.timer, w.typeBtn.label, w.session.label }) do fs:SetTextScale(scale) end
	for _, l in ipairs({ w.list, w.fly and w.fly.list or nil }) do
		for _, r in ipairs(l.rows) do
			for _, fs in ipairs({ r.rank, r.who, r.amount, r.aps }) do fs:SetTextScale(scale) end
		end
	end
	refresh(w)
end

local function applyAll()
	for i = 1, WINDOWS do
		if i == 1 or data(i).shown or wins[i] then apply(window(i)) end
	end
end

-- Refreshes wait for the frame's end: a fight fires the meter's events in
-- bursts (one per type and session), each window read once.
local function flush()
	dirty = nil
	for _, w in pairs(wins) do
		if w.dirty then
			w.dirty = nil
			refresh(w)
		end
	end
end

local function mark(w)
	w.dirty = true
	if dirty then return end
	dirty = true
	C_Timer.After(0, flush)
end

-- The timer ticks each second while a shown window's timer runs (in combat,
-- Current or Overall): a clock, no state to wait on (the game's ticks every frame).
local function tickTimer()
	local need = false
	if inCombat() then
		for _, w in pairs(wins) do
			if w:IsShown() and w.data.sessionType and w.data.sessionType ~= S.Expired then need = true end
		end
	end
	if need and not timerTicker then
		timerTicker = C_Timer.NewTicker(1, function()
			for _, w in pairs(wins) do if w:IsShown() then paintTimer(w) end end
		end)
	elseif not need and timerTicker then
		timerTicker:Cancel()
		timerTicker = nil
	end
end

---------------------------------------------------------------------------
-- Menus (the game's, in Polestar's menu)
---------------------------------------------------------------------------

local function setType(w, t)
	w.data.type = t
	hideFlyout(w)
	w.list.offset = 0
	refresh(w)
end

function menuType(w, anchor)
	local items = {}
	for _, c in ipairs(CATEGORIES) do
		items[#items + 1] = { text = c.name, flyout = function()
			local out = {}
			for _, t in ipairs(c.types) do
				out[#out + 1] = { text = typeName(t), checked = w.data.type == t, onClick = function() setType(w, t) end }
			end
			return out
		end }
	end
	W.ShowMenu(anchor, items, { point = "TOPLEFT", relPoint = "BOTTOMLEFT", short = true })
end

local function setSession(w, st, id)
	w.data.sessionType, w.data.sessionID = st, id
	hideFlyout(w)
	w.list.offset = 0
	refresh(w)
	tickTimer()
end

function menuSession(w, anchor)
	local d, items = w.data, {}
	for _, a in ipairs(C_DamageMeter.GetAvailableCombatSessions()) do
		local name = clean(a.name)
		if not name or name == "" then name = DAMAGE_METER_COMBAT_NUMBER:format(a.sessionID) end
		local dur = clean(a.durationSeconds)
		if dur then name = ("%s [%s]"):format(name, SecondsToClock(dur)) end
		local id = a.sessionID
		items[#items + 1] = { text = name, checked = not d.sessionType and d.sessionID == id, onClick = function() setSession(w, nil, id) end }
	end
	if #items > 0 then items[#items + 1] = { separator = true } end
	items[#items + 1] = { text = DAMAGE_METER_CURRENT_SESSION, checked = d.sessionType == S.Current, onClick = function() setSession(w, S.Current) end }
	items[#items + 1] = { text = DAMAGE_METER_OVERALL_SESSION, checked = d.sessionType == S.Overall, onClick = function() setSession(w, S.Overall) end }
	W.ShowMenu(anchor, items, { current = true })
end

local function shownCount()
	local n = 0
	for i = 1, WINDOWS do if i == 1 or data(i).shown then n = n + 1 end end
	return n
end

function showWindow()
	for i = 2, WINDOWS do
		local d = data(i)
		if not d.shown then
			d.shown = true
			local w = window(i)
			paintWindow(w)
			w.list.offset = 0
			apply(w)
			tickTimer()
			return w
		end
	end
end

function hideWindow(w)
	if w.index == 1 then return end
	w.data.shown = false
	apply(w)
end

function menuSettings(w, anchor)
	local d = w.data
	local items = {
		{ text = DAMAGE_METER_OPEN_SETTINGS, onClick = function() ns.ShowSettings(KEY) end },
		{ text = "Move frames", onClick = function() ns.MoveMode() end },
		{ separator = true },
		{ text = d.locked and DAMAGE_METER_UNLOCK_WINDOW or DAMAGE_METER_LOCK_WINDOW, onClick = function()
			d.locked = not d.locked or nil
			apply(w)
		end },
		{ text = d.nonInteractive and DAMAGE_METER_MAKE_INTERACTABLE or DAMAGE_METER_MAKE_UNINTERACTABLE, onClick = function()
			d.nonInteractive = not d.nonInteractive or nil
			apply(w)
		end },
		{ text = DAMAGE_METER_RESET_ALL_SESSIONS, onClick = function() C_DamageMeter.ResetAllCombatSessions() end },
		{ text = DAMAGE_METER_HIDE_WINDOW, disabled = w.index == 1, onClick = function() hideWindow(w) end },
		{ separator = true },
		{ text = DAMAGE_METER_SHOW_NEW_WINDOW, disabled = shownCount() >= WINDOWS, onClick = function() showWindow() end },
	}
	W.ShowMenu(anchor, items, { short = true })
end

-- For scenes and the live bridge.
M.ShowWindow, M.HideWindow = showWindow, hideWindow
function M.Window(i) return wins[i] end
function M.MenuType(w, a) menuType(w, a or w.typeBtn) end
function M.MenuSession(w, a) menuSession(w, a or w.session) end
function M.MenuSettings(w, a) menuSettings(w, a or w.gear) end

---------------------------------------------------------------------------
-- The game's meter, switched off while ours is on (its own option)
---------------------------------------------------------------------------

local setting -- our own SetCVar runs: not the player's

local function gameMeter(want)
	ns.AfterCombat(function()
		local d = db()
		local now = GetCVarBool(CVAR)
		setting = true
		if want then
			if d.gameMeter and not now then SetCVar(CVAR, "1") end
			d.gameMeter = nil
		elseif now then
			d.gameMeter = true -- it was on: on again when ours goes
			SetCVar(CVAR, "0")
		end
		setting = nil
	end, "damagemeter-cvar")
end

-- The player ticks the game's Enable Damage Meter while ours is on: ours is
-- that meter; shown (if Visibility hid it), and the game's off again.
local function cvarChanged(name, value)
	if setting or name ~= CVAR or not on then return end
	if value == "1" then
		if opt("visibility") == V.Hidden then db().visibility = V.Always end
		ns.Say("draws the damage meter; its settings: /pui, Damage meter.")
		gameMeter(false)
		applyAll()
	end
end

---------------------------------------------------------------------------
-- Module
---------------------------------------------------------------------------

-- The loot window's glyph (the meter's toggle) at its header's right end
-- (the stock tab's right with the chat module off); made once the loot
-- window exists, shown while ours is on. On the loot window: gone with it
-- while the meter covers it (the meter's own glyph swaps back).
local loot
local function lootGlyph()
	local f, top = nil, nil
	if on and ns.LootChat then f, top = ns.LootChat() end
	if not f then
		if loot then loot:Hide() end
		return
	end
	if not loot then
		loot = glyph(f, "bolt", 14, "Show the damage meter", function() M.Toggle() end)
		paintGlyph(loot)
	end
	if loot.psTop ~= top then
		loot.psTop = top
		loot:SetParent(f)
		loot:ClearAllPoints()
		-- Our header (Chat on): left of the window's fold button, which Chat puts at its right end.
		local fold = f.buttonFrame and f.buttonFrame.minimizeButton
		if top:GetObjectType() == "Texture" then
			if fold then loot:SetPoint("RIGHT", fold, "LEFT", -2, 0) else loot:SetPoint("RIGHT", top, "RIGHT", -4, 0) end
		else loot:SetPoint("LEFT", top, "RIGHT", 2, 0) end
		local tab = _G[f:GetName() .. "Tab"]
		if tab then
			loot:SetFrameStrata(tab:GetFrameStrata())
			loot:SetFrameLevel(tab:GetFrameLevel() + 2)
		end
	end
	loot:Show()
end

-- Swap with the loot window: in at a fight's start, out SWAP_DELAY seconds
-- after its end unless another began; the loot window hidden meanwhile.
local function cover()
	local on = visible() and opt("visibility") == SWAP and wins[1] and wins[1].covering or false
	if ns.ChatCover then ns.ChatCover(on) end
	lootGlyph()
end
function swap(fight)
	if swapTimer then swapTimer:Cancel() swapTimer = nil end
	if fight or opt("visibility") ~= SWAP then
		swapping = fight and true or false
		return
	end
	swapTimer = C_Timer.NewTimer(SWAP_DELAY, function()
		swapTimer = nil
		if inCombat() then return end
		swapping = false
		applyAll()
		cover()
	end)
end

local function onEvent(_, event, ...)
	if event == "DAMAGE_METER_COMBAT_SESSION_UPDATED" then
		local t, id = ...
		for _, w in pairs(wins) do
			local d = w.data
			if w:IsShown() and d.type == t and (d.sessionID == id or (id == 0 and d.sessionType ~= nil)) then mark(w) end
		end
	elseif event == "DAMAGE_METER_CURRENT_SESSION_UPDATED" then
		for _, w in pairs(wins) do if w:IsShown() and w.data.sessionType == S.Current then w.list.offset = 0; mark(w) end end
	elseif event == "DAMAGE_METER_RESET" then
		for _, w in pairs(wins) do w.list.offset = 0; hideFlyout(w); mark(w) end
	elseif event == "CVAR_UPDATE" then
		cvarChanged(...)
	else -- combat, level, group: shown and timer
		if event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_REGEN_ENABLED" then
			local fight, hid = event == "PLAYER_REGEN_DISABLED", forced == false
			if not raiding then forced = nil end
			swap(fight)
			-- Hidden by the player through the fight: not back for the swap's delay after it.
			if hid and not fight then
				if swapTimer then swapTimer:Cancel() swapTimer = nil end
				swapping = false
			end
		end
		local raid = (IsInRaid and IsInRaid()) and true or false
		if raid ~= raiding then raiding, forced = raid, nil end
		for _, w in pairs(wins) do apply(w) end
		cover()
		tickTimer()
	end
end

local driver
local EVENTS = { "DAMAGE_METER_COMBAT_SESSION_UPDATED", "DAMAGE_METER_CURRENT_SESSION_UPDATED", "DAMAGE_METER_RESET",
	"PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_LEVEL_CHANGED", "GROUP_ROSTER_UPDATE", "CVAR_UPDATE" }

-- The meter shown or hidden by the player, whatever Visibility says, until
-- the next fight starts or ends (forced); with Swap, over the loot window.
function M.Toggle()
	if not started or not ns.Enabled(KEY) then ns.Say("The damage meter is off (/pui damagemeter on).") return end
	local w = wins[1]
	forced = not (w and w:IsShown())
	if forced and swapTimer then swapTimer:Cancel() swapTimer = nil end
	applyAll()
	cover()
	tickTimer()
end
M.Show = M.Toggle

-- The loot window's box changed (Chat.lua made its header after ours swapped
-- in on the stock tab): on the new box.
function ns.LootChatChanged()
	if not started then return end
	applyAll()
	cover()
end

function M.Apply()
	if not started then return end
	on = ns.Enabled(KEY)
	for _, e in ipairs(EVENTS) do
		if on then driver:RegisterEvent(e) else driver:UnregisterEvent(e) end
	end
	gameMeter(not on)
	swapping = on and inCombat()
	raiding = (IsInRaid and IsInRaid()) and true or false
	applyAll()
	cover()
	tickTimer()
end

-- A setting from the damage meter tab (nil: the default); applied live.
function M.SetOption(k, v)
	db()[k] = v
	for _, w in pairs(wins) do
		for _, l in ipairs({ w.list, w.fly and w.fly.list or nil }) do
			for _, r in ipairs(l.rows) do r.laid, r.psColor = nil, nil end
		end
	end
	M.Apply()
end

function M.Enable()
	if not C_DamageMeter then return end -- a client without the meter
	started = true
	seed()
	driver = CreateFrame("Frame")
	driver:SetScript("OnEvent", onEvent)
	for i = 1, WINDOWS do
		if i == 1 or data(i).shown then window(i) end
	end
	Theme.OnChanged(function()
		for _, w in pairs(wins) do
			paintWindow(w)
			if w:IsShown() then refresh(w) end
		end
		if loot then paintGlyph(loot) end
	end, true)
	for _, w in pairs(wins) do paintWindow(w) end
	M.Apply()
end

ns.Module(KEY, M)
