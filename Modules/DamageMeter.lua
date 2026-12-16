-- Damage meter (docs/windows/damagemeter.md): the game's own damage meter
-- (Blizzard_DamageMeter) in the HUD's look, restyled in place, never rebuilt.
-- DamageMeter is an Edit Mode system (docs/CLIENT.md, rule 17): window 1 is
-- anchored to it, so Edit Mode places and sizes it; windows 2 and up are the
-- player's (the game's drag, resize, lock and minimize). Only the game's
-- untainted code can read the session data in combat (rule 3), so every
-- row, number, menu, the breakdown and every setting stay the game's.
-- Nothing of the meter is moved, sized, shown, hidden or hooked; no key is
-- written on it and no ScrollBox, Menu or EventRegistry callback registered
-- on its objects (rule 15; its menus are restyled by tag, Menu.ModifyMenu,
-- as Chat.lua's). Ours: the header art and buttons' art faded under glyphs
-- of ours and Polestar's window head (band, rim), the window ground
-- (whose alpha the game writes: Background Transparency) emptied and our HUD
-- ground in its place at that alpha times the HUD's Background opacity, the
-- texts in Polestar's faces, and on each row a track and a flat fill whose
-- edge hangs on the game's fill (no value read), the accent or the class colour
-- with the meter's own Show Class Color. Textures of ours are made on the
-- stock frames (widget calls) and kept in weak tables.

local ADDON, ns = ...
local Theme = Polestar.Theme
local H = ns.HUD

local M = { noun = "damage meter" }
local KEY = "damagemeter"
local WINDOWS = 3 -- MAX_DAMAGE_METER_SESSION_WINDOWS (local to DamageMeter.lua)
local GROUND = "damagemeters-background" -- the window ground's atlas, given back when off
local FLYOUT_GROUND = 0.94 -- the breakdown's ground (the game's is opaque)
-- The rows' look (PolestarUIDB.damagemeter.rows, the damage meter tab's
-- "Rows"; the player's pick of mock-ups, 2026-12-16): "lines" (the default),
-- each entry's share as the guide window's progress line (LINE_H high under
-- the name and amount, LINE_GAP under them, the line and both texts ROW_PAD
-- in from the bar's sides, the track in the progress wash at LINE_TRACK, the
-- fill in the row's colour lit toward its end, LINE_LO to LINE_HI as the
-- experience bar's); or "bars", slim bars (ROW_INSET in from the game's
-- fill's top and bottom, with its Bar Spacing the gap between rows, the
-- colour mixed into the ground, FILL_LO at the start to FILL_HI at the
-- end, the track at TRACK, the texts on the bar ROW_TEXT in).
local DEFAULTS = { rows = "lines" }
M.ROWS = { { value = "lines", text = "Guide lines" }, { value = "bars", text = "Slim bars" } }
local LINE_H, LINE_GAP, LINE_TRACK, LINE_LO, LINE_HI, ROW_PAD = 3, 4, 0.18, 0.8, 0.3, 4
local ROW_INSET, TRACK, ROW_TEXT = 1, 0.08, 4

local windows = setmetatable({}, { __mode = "k" }) -- session window -> ours
local flyouts = setmetatable({}, { __mode = "k" }) -- breakdown (SourceWindow) -> ours
local rows = setmetatable({}, { __mode = "k" }) -- entry -> ours
local driver, started, on

function M.Option(k)
	local db = PolestarUIDB.damagemeter
	local v = db and db[k]
	if v == nil then return DEFAULTS[k] end
	return v
end

local function usable(f)
	return f and not (f.IsForbidden and f:IsForbidden()) and f or nil
end

local white = ns.HUD.Tex

local function showGround(g, shown)
	g.fill:SetShown(shown)
	for _, t in ipairs(g.edges) do t:SetShown(shown) end
	if not shown then
		for _, t in ipairs(g.glow) do t:Hide() end
		for _, t in ipairs(g.shadow) do t:Hide() end
	end
end

-- A row (a pooled ScrollBox entry, the pinned player row, a breakdown row).
local function row(e)
	local l = rows[e]
	if l then return l end
	local sb = rawget(e, "StatusBar")
	local fill = sb and sb:GetStatusBarTexture()
	if not fill then return end
	l = { sb = sb, icon = rawget(e, "Icon") }
	-- Under the game's texts (OVERLAY), over its fill (ARTWORK), which ours
	-- covers edge to edge: anchored to it, nothing of its size read (rule 3).
	-- The game's fill faded under ours (its colour comes by SetVertexColor(r,
	-- g, b), which keeps the alpha: seen in game).
	l.track = white(sb, "BACKGROUND", -8)
	l.fill = white(sb, "ARTWORK", 7)
	l.stockFill = fill -- ours laid on it (layRow): its edge follows the value, nothing read
	-- Lines: a bar of ours ROW_PAD in from the game's bar's sides (its fill
	-- cannot be inset in proportion by anchors), fed the entry's own value and
	-- maximum (syncLine; secret in combat: a StatusBar takes them).
	l.line = Polestar.CreateFrameUnder("StatusBar", nil, sb)
	l.line:SetStatusBarTexture(Theme.Media("white"))
	l.lineTrack = white(l.line, "BACKGROUND", -8)
	l.lineTrack:SetAllPoints(l.line)
	if l.icon then l.edges = ns.Hairlines(l.icon, l.icon, function() return white(l.icon, "OVERLAY", 7) end) end
	rows[e] = l
	return l
end

-- The row on our grid (the layout takeover, the player's pick, 2026-12-16):
-- the bar where the game lays it (5 in from the window's sides); lines: the
-- name at its left and the amount at its right, ROW_PAD in, both
-- (LINE_H + LINE_GAP) / 2 above its middle, our line along its foot ROW_PAD
-- in; bars: the slim bar, the texts ROW_TEXT in on its middle. Font strings,
-- our textures and our line's frame only (rule 17 keeps the stock frames
-- where the game puts them). The
-- game lays its texts again in UpdateStyle, which only SetStyle,
-- SetShowBarIcons and SetSuppressIcon call: the row's style, icon and
-- suppress flags (read, never written) say when to lay ours again. The Thin
-- style (name over a thin bar) keeps the game's texts. Off: the Default
-- style's anchors again (DamageMeterEntry.lua).
local THIN = Enum and Enum.DamageMeterStyle and Enum.DamageMeterStyle.Thin

local function layRow(e, l)
	local style, icons, sup = rawget(e, "style"), rawget(e, "showBarIcons"), rawget(e, "suppressIcon")
	local mode = M.Option("rows")
	local key = tostring(style) .. ":" .. tostring(icons) .. ":" .. tostring(sup) .. ":" .. tostring(on) .. ":" .. mode
	if l.laid == key then return end
	l.laid = key
	if l.edges then H.PaintEdge(l.edges, on and icons == true, H.METER_ICONS) end
	local sb, fill = l.sb, l.stockFill
	local track, bar = l.track, l.fill
	track:ClearAllPoints()
	bar:ClearAllPoints()
	local line = l.line
	line:ClearAllPoints()
	line:SetPoint("BOTTOMLEFT", sb, "BOTTOMLEFT", ROW_PAD, 0)
	line:SetPoint("BOTTOMRIGHT", sb, "BOTTOMRIGHT", -ROW_PAD, 0)
	line:SetHeight(LINE_H)
	line:SetShown(on and mode == "lines")
	track:SetShown(on and mode == "bars")
	bar:SetShown(on and mode == "bars")
	if mode == "bars" then
		track:SetPoint("TOPLEFT", sb, "TOPLEFT", 0, -ROW_INSET)
		track:SetPoint("BOTTOMRIGHT", sb, "BOTTOMRIGHT", 0, ROW_INSET)
		bar:SetPoint("TOPLEFT", fill, "TOPLEFT", 0, -ROW_INSET)
		bar:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT", 0, ROW_INSET)
	end
	local name, value = rawget(sb, "Name"), rawget(sb, "Value")
	if not (name and value) or style == THIN then return end
	name:ClearAllPoints()
	value:ClearAllPoints()
	if on then
		local x, y = ROW_PAD, (LINE_H + LINE_GAP) / 2
		if mode == "bars" then x, y = ROW_TEXT, 0 end
		name:SetPoint("LEFT", sb, "LEFT", x, y)
		name:SetPoint("RIGHT", value, "LEFT", -8, 0)
		value:SetPoint("RIGHT", sb, "RIGHT", -x, y)
	else
		name:SetPoint("LEFT", sb, "LEFT", 2, 0)
		name:SetPoint("RIGHT", value, "LEFT", -25, 0)
		value:SetPoint("RIGHT", sb, "RIGHT", -3, 0)
	end
end

local function dressRow(e, l)
	local sb = l.sb
	for _, k in ipairs({ "Background", "BackgroundEdge" }) do
		local t = rawget(sb, k)
		if t then t:SetAlpha(on and 0 or 1) end -- the game sets it to 1 again (UpdateBackground): faded each frame
	end
	H.Face(rawget(sb, "Name"), "label", on, true) -- plain, as the guide window's text on its ground
	H.Face(rawget(sb, "Value"), "number", on, true)
	l.fill:SetTexture(Theme.Media("white"))
	l.stockFill:SetAlpha(on and 0 or 1)
	-- The icon's hairline (in layRow) only while the row shows its bar icon:
	-- with Edit Mode's icons off the live client keeps the Icon frame shown
	-- (empty) over the bar's start.
	l.laid = nil
	layRow(e, l)
	l.color = nil
end

-- The accent, or with the meter's Show Class Color (the row's own flag) a
-- player's class colour. Lines: as the experience bar's guide line, LINE_LO
-- of it at the start to LINE_HI of the way to white at the end. Bars: mixed
-- into the ground colour, so the white names read on a light one (the
-- priest's white, a gold accent), FILL_LO at the start to FILL_HI at the end;
-- mixed, not faded: the window's ground must not show through the fill.
-- `classFilename` is never secret (DamageMeterDocumentation); guarded all
-- the same. A creature has none: the accent.
local FILL_LO, FILL_HI = 0.35, 0.7
local function rowColor(e)
	local file = ns.Clean(rawget(e, "classFilename"))
	if ns.Clean(rawget(e, "isClassColorDesired")) and type(file) == "string" and file ~= "" then
		local r, g, b = Theme.ClassColor(file)
		if r then return r, g, b end
	end
	return Theme.Accent()
end

-- The line's value and maximum: the entry's own (a breakdown row's death
-- recap reads 1 of 1), as the game passes them to its bar (UpdateStatusBar);
-- set each frame with the rest of the row (secret in combat: never compared).
local function status(e, key, method)
	local fn = rawget(e, method)
	if type(fn) == "function" then return fn(e) end
	return rawget(e, key) or 0
end

local function syncLine(e, l)
	local line = l.line
	if not line:IsShown() then return end
	line:SetMinMaxValues(0, status(e, "maxValue", "GetMaxStatusValue"))
	line:SetValue(status(e, "value", "GetStatusValue"))
end

local function paintRow(e)
	local l = row(e)
	if not l then return end
	if not l.dressed then
		l.dressed = true
		dressRow(e, l)
	end
	local sb = l.sb
	for _, k in ipairs({ "Background", "BackgroundEdge" }) do
		local t = rawget(sb, k)
		if t then t:SetAlpha(0) end
	end
	l.stockFill:SetAlpha(0)
	layRow(e, l)
	syncLine(e, l)
	local r, g, b = rowColor(e)
	local mode = M.Option("rows")
	local c = l.color
	if not (c and c[1] == r and c[2] == g and c[3] == b and c[4] == mode) then
		l.color = { r, g, b, mode }
		l.fill:SetVertexColor(1, 1, 1, 1)
		local wr, wg, wb = Theme.Wash("progress")
		if mode == "bars" then
			local br, bg, bb = Theme.Color("bg")
			local lo, hi = FILL_LO, FILL_HI
			l.fill:SetGradient("HORIZONTAL", CreateColor(r * lo + br * (1 - lo), g * lo + bg * (1 - lo), b * lo + bb * (1 - lo), 1),
				CreateColor(r * hi + br * (1 - hi), g * hi + bg * (1 - hi), b * hi + bb * (1 - hi), 1))
			l.track:SetVertexColor(wr, wg, wb, TRACK)
		else
			local k = LINE_HI
			l.line:GetStatusBarTexture():SetGradient("HORIZONTAL", CreateColor(r * LINE_LO, g * LINE_LO, b * LINE_LO, 1),
				CreateColor(r + (1 - r) * k, g + (1 - g) * k, b + (1 - b) * k, 1))
			l.lineTrack:SetVertexColor(wr, wg, wb, LINE_TRACK)
		end
	end
end

-- Every row frame under a ScrollBox (pooled: hidden ones too, so a row is
-- ready before the game shows it).
local function paintRows(box)
	local target = box and rawget(box, "ScrollTarget")
	if not target then return end
	for _, e in ipairs({ target:GetChildren() }) do paintRow(e) end
end

-- A session window: its ground on the minimize container (where the game's
-- is, so it hides with it when minimized) and a rule under the header strip
-- in the guide window's divider. No window head (band, rim): the guide
-- window has none (its head is a plain row of gold glyphs). Its shadow is
-- the ground's.
local function window(w)
	local l = windows[w]
	if l then return l end
	local c = rawget(w, "MinimizeContainer")
	local bg = c and rawget(c, "Background")
	local header = rawget(w, "Header")
	if not (bg and header) then return end
	l = { c = c, bg = bg, header = header, ground = H.Ground(c) }
	l.ground.look = H.METER -- the meter's own look (its override, else the Frames look)
	l.line = ns.Crisp(white(c, "BORDER", 7))
	l.line:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, 0)
	l.line:SetPoint("TOPRIGHT", header, "BOTTOMRIGHT", 0, 0)
	-- Till the head's own frame has a rect: the window's width (window 1 fills the meter), the header bar's 32 (DamageMeterSessionWindow.xml).
	windows[w] = l
	return l
end

local function texts(w, l)
	if l.texts then return l.texts end
	local session, kind = rawget(w, "SessionDropdown"), rawget(w, "DamageMeterTypeDropdown")
	-- { font string, role, colour }: the type label as a window title, the
	-- session letter in the accent (as the guide window's nav labels), the timer secondary.
	l.texts = {
		{ rawget(w, "SessionTimer"), "number", "textDim" },
		{ session and rawget(session, "SessionName"), "label", "accent" }, -- the session letter ("C", "O", a number)
		{ kind and rawget(kind, "TypeName"), "heading", "text", 1 }, -- +1: with the game's face (one weight) the heading reads only by size
		{ rawget(l.c, "NotActive"), "label", "textMuted" },
	}
	l.faced, l.colors = {}, {}
	return l.texts
end

-- The header's texts in Polestar's faces and theme colours (the game writes
-- only their text; their colour is kept and put back when off). Font (face
-- and size) and colour are checked each frame, so either set again by anyone
-- is followed.
local function faceKey(fs)
	local path, size = fs:GetFont()
	return tostring(path) .. ":" .. tostring(size)
end

local function faceTexts(w, l, force)
	for _, t in ipairs(texts(w, l)) do
		local fs, role = t[1], t[2]
		if fs and not on then
			H.Face(fs, role, false, true)
			local c = l.colors[fs]
			if c then fs:SetTextColor(c[1], c[2], c[3], c[4]) end
			l.colors[fs], l.faced[fs] = nil, nil
		elseif fs then
			if force or faceKey(fs) ~= l.faced[fs] then
				H.Face(fs, role, true, true) -- plain, as the guide window's text
				if t[4] then
					local path, size, flags = fs:GetFont()
					Theme.SetFace(fs, path, size + t[4], flags)
				end
				l.faced[fs] = faceKey(fs)
				l.colors[fs] = l.colors[fs] or { fs:GetTextColor() }
			end
			local r, g, b = Theme.Color(t[3])
			local cr, cg, cb = fs:GetTextColor()
			if cr ~= r or cg ~= g or cb ~= b then fs:SetTextColor(r, g, b) end
		end
	end
end

-- The header's buttons (the game's clicks, menus and states): their art
-- faded (the game swaps it with SetAtlas on hover, press and open, which
-- keeps the alpha), ours over it: a glyph in the accent (the guide window's glyphs are gold), a hover wash
-- in a HIGHLIGHT layer (the client shows it on mouse-over: no script); the
-- session button its letter alone, in the accent. `art(b)`: the regions faded.
-- The header's grid (the layout takeover, the player's pick, 2026-12-16; it
-- "looked scraped together": the template hangs the buttons 3 to 5 under the
-- top, the timer 1 in from the edge, the title off a text of secret width):
-- everything on the header's middle line (16 under the top); left, the timer
-- HEAD_PAD in (in line with the rows' names: the bar 5 in, its name
-- ROW_PAD (lines) or ROW_TEXT (bars) more), the type chevron, the title; right, the session chip,
-- settings and minimize glyphs 8 apart, the last ending HEAD_PAD in (in line
-- with the rows' values). The game's buttons stay where the template puts
-- them (rule 17: their click boxes, 18 to 27 wide, hold ours); our glyphs
-- and the session letter are offset by `dx`, `dy` (UI units, up positive)
-- from each button's centre, from the template's anchors (minimize: top
-- right -3, -5, 18 x 19; settings: left of it -2, -2, 27 x 27; session:
-- left of that -2, +3, 18 high): constants, no stock geometry read (rule 3).
-- The type chevron hangs on the timer, as the game's dropdown does (TOPLEFT
-- on its TOPRIGHT, 25 x 25): starting at the timer's end, inside that box,
-- so with no timer text (out of a fight) it starts on the names' column. A
-- glyph's hover wash is a square HOVER_OUT round it, not the button's box.
local HEAD_PAD, HOVER_OUT = 9, 4
local BUTTONS = {
	{ key = "MinimizeButton", icon = "chevron-up", size = 12, dx = -3, dy = -1.5,
		art = function(b) return { b:GetNormalTexture(), b:GetPushedTexture(), b:GetHighlightTexture() } end },
	{ key = "SettingsDropdown", icon = "gear", size = 14, dx = 0.5, dy = 0.5, art = function(b) return { rawget(b, "Icon") } end },
	{ key = "SessionDropdown", nohover = true, dx = 2, dy = -2.5, art = function(b) return { rawget(b, "Background"), rawget(b, "Arrow") } end },
	{ key = "DamageMeterTypeDropdown", icon = "chevron-down", size = 10, timer = true, art = function(b) return { rawget(b, "Arrow") } end },
	-- The resize handle (alpha 0 till the game fades it in on mouse-over): our grip in the container's corner, no wash.
	{ key = "ResizeButton", parent = "MinimizeContainer", icon = "resize", size = 12, corner = true, nohover = true,
		art = function(b) return { b:GetNormalTexture(), b:GetPushedTexture(), b:GetHighlightTexture() } end },
}
local buttons = setmetatable({}, { __mode = "k" }) -- stock button -> ours

local function button(b, spec)
	local l = buttons[b]
	if l then return l end
	l = { spec = spec }
	local dx, dy = spec.dx or 0, spec.dy or 0
	if spec.icon then
		l.glyph = b:CreateTexture(nil, "ARTWORK", nil, 7)
		l.glyph:SetSize(spec.size, spec.size)
		local timer = spec.timer and rawget(b:GetParent(), "SessionTimer")
		if spec.corner then
			l.glyph:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -11, 10) -- the button hangs 9 right, 8 below the container's corner
		elseif timer then
			l.glyph:SetPoint("LEFT", timer, "RIGHT", 0, 0)
		else
			l.glyph:SetPoint("CENTER", b, "CENTER", dx, dy)
		end
	end
	if not spec.nohover then
		l.hover = white(b, "HIGHLIGHT")
		l.hover:SetPoint("TOPLEFT", l.glyph, "TOPLEFT", -HOVER_OUT, HOVER_OUT)
		l.hover:SetPoint("BOTTOMRIGHT", l.glyph, "BOTTOMRIGHT", HOVER_OUT, -HOVER_OUT)
	end
	buttons[b] = l
	return l
end

local function dressButton(b, l)
	for _, t in pairs(l.spec.art(b)) do t:SetAlpha(on and 0 or 1) end
	if l.hover then
		l.hover:SetVertexColor(Theme.Wash("hover"))
		l.hover:SetShown(on)
	end
	l.icon = nil -- the minimize glyph's state, set again by the driver
	if l.glyph then
		l.glyph:SetTexture(Theme.Media(Theme.Icon(l.spec.icon)))
		l.glyph:SetVertexColor(Theme.Accent()) -- gold, as the guide window's glyphs
		l.glyph:SetShown(on)
	end
end

local function eachButton(w, fn)
	for _, spec in ipairs(BUTTONS) do
		local holder = spec.parent and rawget(w, spec.parent) or w
		local b = holder and usable(rawget(holder, spec.key))
		if b then fn(b, button(b, spec)) end
	end
end

-- The header's texts on its grid (font strings, regions: the game never lays
-- them again after its XML); off, the template's anchors again.
local function layHeader(w, l)
	local timer = rawget(w, "SessionTimer")
	local kind, session = rawget(w, "DamageMeterTypeDropdown"), rawget(w, "SessionDropdown")
	local name, letter = kind and rawget(kind, "TypeName"), session and rawget(session, "SessionName")
	local chevron = kind and buttons[kind] and buttons[kind].glyph
	if timer then
		timer:ClearAllPoints()
		if on then timer:SetPoint("LEFT", l.header, "LEFT", HEAD_PAD, 0) else timer:SetPoint("TOPLEFT", l.header, "TOPLEFT", 1, -9) end
	end
	if name and session and chevron then
		name:ClearAllPoints()
		if on then
			name:SetPoint("LEFT", chevron, "RIGHT", 4, 0)
			name:SetPoint("RIGHT", session, "LEFT", -2, -2.5) -- 8 short of the session letter (dx 2 off the button's centre, about 1 to its left edge)
		else
			name:SetPoint("LEFT", rawget(kind, "Arrow") or kind, "RIGHT", 0, 3)
			name:SetPoint("RIGHT", session, "LEFT", -5, 0)
		end
	end
	if letter then
		letter:ClearAllPoints()
		if on then
			letter:SetPoint("TOPLEFT", session, "TOPLEFT", 2, -2.5)
			letter:SetPoint("BOTTOMRIGHT", session, "BOTTOMRIGHT", 2, -2.5)
		else
			letter:SetAllPoints(session)
		end
	end
end

local function dressWindow(w, l)
	eachButton(w, dressButton)
	layHeader(w, l)
	l.header:SetAlpha(on and 0 or 1)
	-- The game writes this texture's alpha (Background Transparency): emptied,
	-- never faded, so its alpha stays live for ours to copy.
	if on then l.bg:SetTexture(nil) elseif not l.bg:GetAtlas() then l.bg:SetAtlas(GROUND) end
	faceTexts(w, l, true)
	showGround(l.ground, on)
	l.line:SetShown(on)
	l.alpha = nil
end

local function paintWindow(w)
	local l = window(w)
	if not l then return end
	if not l.dressed then
		l.dressed = true
		dressWindow(w, l)
	end
	local a = l.bg:GetAlpha() * H.GroundAlpha(H.METER)
	if a ~= l.alpha then
		l.alpha = a
		H.PaintGround(l.ground, a)
		ns.PaintHairlines({ l.line }, true, Theme.Wash("divider")) -- the guide window's rule
	end
	faceTexts(w, l)
	-- The minimize button's glyph: collapse while the container shows, expand while minimized.
	local min = usable(rawget(w, "MinimizeButton"))
	local mb = min and buttons[min]
	if mb and mb.glyph then
		local icon = l.c:IsShown() and "chevron-up" or "chevron-down"
		if mb.icon ~= icon then
			mb.icon = icon
			mb.glyph:SetTexture(Theme.Media(Theme.Icon(icon)))
		end
	end
	paintRows(rawget(l.c, "ScrollBox"))
	local own = rawget(l.c, "LocalPlayerEntry")
	if own then paintRow(own) end
	-- The breakdown flyout (HIGH strata, a child of the container): its
	-- ground is the game's plain atlas, faded; ours under it.
	local sw = usable(rawget(l.c, "SourceWindow"))
	if sw and sw:IsVisible() then
		local fl = flyouts[sw]
		local fbg = rawget(sw, "Background")
		if not fl and fbg then
			fl = { bg = fbg, ground = H.Ground(sw) }
			fl.ground.look = H.METER
			flyouts[sw] = fl
		end
		if fl then
			if not fl.dressed then
				fl.dressed = true
				fl.bg:SetAlpha(on and 0 or 1)
				showGround(fl.ground, on)
				if on then H.PaintGround(fl.ground, FLYOUT_GROUND) end
			end
			paintRows(rawget(sw, "ScrollBox"))
		end
	end
end

local function update()
	local dm = usable(rawget(_G, "DamageMeter"))
	if not (dm and dm:IsVisible()) then return end
	for i = 1, WINDOWS do
		local w = usable(rawget(_G, "DamageMeterSessionWindow" .. i))
		if w and w:IsVisible() then paintWindow(w) end
	end
end

-- A rows look from the settings ("lines", "bars"; nil: the default): every row laid and painted again.
function M.SetOption(k, v)
	PolestarUIDB.damagemeter = PolestarUIDB.damagemeter or {}
	PolestarUIDB.damagemeter[k] = v
	M.Apply()
end

function M.Apply()
	if not started then return end
	on = ns.Enabled(KEY)
	-- Everything dressed so far, again (on, or given back); new frames are
	-- dressed by the driver as it meets them.
	for w, l in pairs(windows) do l.dressed = true; dressWindow(w, l) end
	for e, l in pairs(rows) do l.dressed = true; dressRow(e, l) end
	for _, fl in pairs(flyouts) do
		fl.dressed = true
		fl.bg:SetAlpha(on and 0 or 1)
		showGround(fl.ground, on)
		if on then H.PaintGround(fl.ground, FLYOUT_GROUND) end
	end
	driver:SetShown(on)
	if on then update() end
end

-- The meter's menus (Blizzard_Menu, by their tags, as Chat.lua's): the
-- menu look of ns.MenuLook (Core.lua, rule 15). The value: how far above
-- the menu's foot ours ends (MenuStyle1 pads its items 8 at the top, 15 at
-- the foot; the session menu's MenuStyle2 is even).
local MENUS = { MENU_DAMAGE_METER_WINDOW_TRACKED_TYPE = 7, MENU_DAMAGE_METER_WINDOW_SETTINGS = 7, MENU_DAMAGE_METER_SESSIONS = 0 }

local function menuLook(menu, foot)
	if ns.Enabled(KEY) then ns.MenuLook(menu, foot) end
end

-- A menu item, after the game's initializers built it (AddInitializer: the
-- menu system's own per-item hook, on these menus' descriptions only). The
-- game's pieces are the item's compositor attachments, made fresh for this
-- item (MenuVariants.CreateRadio/CreateCheckbox: leftTexture1, and
-- leftTexture2 when selected; CreateSubmenuArrow: arrow; CreateHighlight:
-- highlight), its keys in the compositor's table for this use only (read
-- by index: rawget finds none in game); faded, they are set back to their
-- defaults when the menu closes. Ours are pieces of the menu's look
-- (ns.MenuPiece, under the items), hidden with the menu.
local function itemLook(item, desc, menu)
	if not ns.Enabled(KEY) then return end
	local function piece(icon, size, token, a)
		local t = ns.MenuPiece(menu)
		if not t then return end
		t:SetTexture(Theme.Media(icon))
		t:SetSize(size, size)
		t:SetDrawLayer("ARTWORK", 7)
		local r, g, b = Theme.Color(token)
		t:SetVertexColor(r, g, b, a or 1)
		return t
	end
	if item:GetObjectType() ~= "Button" then
		-- A divider (MenuVariants.CreateDivider, its one texture): a hairline instead.
		for _, t in ipairs({ item:GetRegions() }) do
			if t:GetObjectType() == "Texture" and t:IsShown() then
				local line = ns.MenuPiece(menu)
				if not line then return end
				t:SetAlpha(0)
				line:SetTexture(Theme.Media("white"))
				line:SetSize(0, 0)
				line:SetPoint("LEFT", t, "LEFT", 0, 0)
				line:SetPoint("RIGHT", t, "RIGHT", 0, 0)
				line:SetHeight(Theme.Pixel(item))
				line:SetVertexColor(Theme.Color("border"))
				return
			end
		end
		return
	end
	local radio, check = desc:IsRadio(), desc:IsCheckbox()
	local slot = (radio or check) and item.leftTexture1
	if slot then
		local on2 = item.leftTexture2
		slot:SetAlpha(0)
		if on2 then on2:SetAlpha(0) end
		-- A ring or a box in the border token; selected, the accent dot or tick.
		local back = piece(radio and "skin-ring" or "white", radio and 12 or 11, "textMuted", radio and 1 or 0.35)
		back:SetPoint("CENTER", slot, "CENTER", 0, 0)
		if on2 then
			local mark = piece(radio and "circle" or "check", radio and 6 or 12, "accent")
			mark:SetPoint("CENTER", back, "CENTER", 0, 0)
		end
	end
	local arrow = desc:CanOpenSubmenu() and item.arrow
	if arrow then
		arrow:SetAlpha(0)
		piece(Theme.Icon("chevron-right"), 10, "icon"):SetPoint("CENTER", arrow, "CENTER", 0, 0)
	end
	-- The hover: the game shows it and writes its alpha (1, or 0.4 when
	-- disabled), so it is recoloured in place, its colour carrying ours.
	local hl = item.highlight
	if hl then
		local r, g, b, a = Theme.Wash("hover")
		hl:SetColorTexture(r, g, b, a)
		hl:SetBlendMode("BLEND")
	end
end

-- Every item of a menu description, submenus too.
local function addItemLook(desc)
	for _, d in desc:EnumerateElementDescriptions() do
		d:AddInitializer(itemLook)
		addItemLook(d)
	end
end

function M.Enable()
	started = true
	if Menu and Menu.ModifyMenu then
		for tag, foot in pairs(MENUS) do
			Menu.ModifyMenu(tag, function(_, root)
				root:AddMenuAcquiredCallback(function(menu) menuLook(menu, foot) end)
				if root.EnumerateElementDescriptions then addItemLook(root) end
			end)
		end
	end
	-- Each frame while the meter shows (under it, rule 17: so only then):
	-- windows 2+ and rows are made as the player opens them and as sources
	-- appear, and the game sets the rows' art and the ground's alpha again on
	-- its own changes (its ScrollBox, tickers and mouse-over: no event, and no
	-- callback of ours may sit on its objects, rule 15).
	driver = Polestar.CreateFrameUnder("Frame", nil, usable(rawget(_G, "DamageMeter")) or UIParent)
	driver:SetScript("OnUpdate", update)
	Theme.OnChanged(function() if ns.Enabled(KEY) then M.Apply() end end, true)
	M.Apply()
end

ns.Module(KEY, M)
