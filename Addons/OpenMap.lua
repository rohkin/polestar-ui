-- OpenMap (OpenMapAPI 6) stitches the world into one map on the game's own
-- WorldMapFrame, which it places and sizes itself (its title bar moves it,
-- its corner grips size it). Ours could not show it (a second canvas), so
-- beside OpenMap our map module takes none of its doors (M, L and the micro
-- button are the game's, so OpenMap's) and lays Polestar's look over that
-- map instead (docs/addons.md, "OpenMap"), as rule 15 allows a stock frame
-- (docs/CLIENT.md): the stock art faded with SetAlpha (alphas kept in a weak
-- table, given back when switched off); under the map, a frame of ours with
-- Polestar's ground, edge, shadow and head (band, rim, title) and a hairline
-- round the canvas. The map's buttons (close, full screen, the quest log
-- toggles, the filter and its reset badge, the pin, the floor dropdown, the
-- breadcrumbs and their arrows), the quest log panel beside it (its search
-- and count, gear, scroll bars, zone headings, the quest page's buttons) and
-- OpenMap's own pieces (its place search and results, its corner grips, its
-- rail tab) keep their clicks, menus and tooltips: their art is faded and
-- textures of ours drawn on them (rule 15; kept in weak tables), the hover
-- in their HIGHLIGHT layer, which the client shows by itself, so no script
-- or hook of ours is on any of them (DaylightUI's notes: a script on a piece
-- inside the map runs within the game's own opening of it and tainted the
-- quest pins). Their menus take the menu look by tag (ns.MenuLook). Ours
-- takes no mouse: OpenMap's title bar and grips work as they do. Never a
-- show, hide, place, scale, parent or script of WorldMapFrame or its parts,
-- no key written on them, no secure frame of ours on them (rules 8, 10, 14).
-- Polestar's info bar on the map (its strip at the canvas's foot) gets an
-- opaque ground of ours, and OpenMap's coordinates are faded while Polestar's
-- show (they doubled them).
-- Out of combat only: at login, on OpenMap's callbacks (opened, stitched),
-- on a breadcrumb change (post-hooks on NavBar_AddButton, NavBar_CheckLength)
-- and on the quest list's rebuild (post-hook on QuestLogQuests_Update, which
-- hands out the pooled zone headings and quest rows), queued in combat.
-- The compact head (our windows' grid: a 60 band, a 36 tab row): the one
-- exception to "never place" above, a few anchors of the map's head written
-- out of combat, outside battlegrounds and arenas and OpenMap's controller
-- view (docs/addons.md, "OpenMap"; CLIENT.md rule 14's exception): the title
-- spacer's height (67 -> 96, in a post-hook on its SetPoint, inside the
-- game's own UpdateSpacerFrameAnchoring), the nav bar's two corners (again
-- after Minimize/Maximize, which write its top-left), the quest log's
-- top-right corner (lowered under its own head row: a full-height flyout
-- column beside the map's) and OpenMap's own place search box. Never the canvas
-- (ScrollContainer) nor WorldMapFrame itself. Wherever the game's 67 head is
-- live (opened in combat, a battleground), ours draws a short band over the
-- same tab row instead; every anchor is given back when switched off.
-- Not done (docs/addons.md says why): the quest page's parchment (the
-- game's dark quest text is drawn on it), OpenMap's favourite tabs.
local ADDON, ns = ...

ns.AfterLogin(function()
	local api, map, WM = OpenMapAPI, ns.modules.map, WorldMapFrame
	if not (map and type(api) == "table" and (tonumber(api.version) or 0) >= 6 and api.RegisterCallback
		and WM and WM.BorderFrame and WM.ScrollContainer) then return end

	local W, H, Theme = Polestar.Widgets, ns.HUD, Polestar.Theme
	local B = WM.BorderFrame
	local weak = { __mode = "k" }
	local alpha = setmetatable({}, weak) -- a stock region -> its own alpha
	local emptied = setmetatable({}, weak) -- a stock texture whose alpha the game writes -> { atlas, file }
	local marks = setmetatable({}, weak) -- a stock quest check we dressed -> its own r, g, b, a
	local deaf = setmetatable({}, weak) -- a stock button whose mouse we took
	local mine = setmetatable({}, weak) -- our textures on stock buttons (never faded as theirs)
	local tinted = setmetatable({}, weak) -- our texture or string -> its palette name ("wash:<name>": a wash)
	local parts = setmetatable({}, weak) -- a stock frame -> our textures on it
	local texts = setmetatable({}, weak) -- a stock string we recolour -> its own r, g, b, a and our colour
	local faces = setmetatable({}, weak) -- our font string -> its Polestar role
	local rules = setmetatable({}, weak) -- our 1-pixel rules (their height set again on paint)
	local greyed = setmetatable({}, weak) -- an OpenMap icon we desaturate and tint
	local soft = setmetatable({}, weak) -- hairlines of ours in the divider wash (the quest rows'), not the box wash
	local calm = setmetatable({}, weak) -- our texture -> the share of its palette alpha it is drawn at (the quest rows' ground)
	local back, pending, dressed

	-- The compact grid (ns.Compact, Core/Shell.lua): a 60 band over a 36 tab row, text
	-- PAD in from the window's edge. The game's head (TitleCanvasSpacerFrame,
	-- Blizzard_WorldMap.lua) is 67 tall; ours makes it 96 (BAND + TABS).
	local BAND, TABS = 60, 36
	local TALL, STOCK = BAND + TABS, 67
	-- The quest log as a full-height flyout column: its own head row (TABS
	-- high, on the title's line) at the window's top, the panel HEAD_Q under it.
	local HEAD_Q = 44
	-- The tab row's right end: OpenMap's place search's edit box BOX_PAD in from
	-- the canvas's right (its rim 5 further left), the filter's box (FILTER_IN in
	-- from its frame) GAP left of that rim; the game hangs the filter 10 right of
	-- the nav bar's right end (Camelot's AdjustOverlayFrames).
	local BOX_PAD, RIM, GAP, FILTER_IN, FILTER_X = 8, 5, 6, 5, 10
	local PAD = ((W.SHELL and W.SHELL.pad) or 32) - 8
	local NAV_X = PAD - 22 -- the spacer sits 2 in, a crumb's text 20 into it: crumbs' text under the title's
	local NAV_RIGHT = (WorldMapConstants and WorldMapConstants.NAVBAR_X_OFFSET) or -50
	local spacer = rawget(WM, "TitleCanvasSpacerFrame")
	local liveHead = STOCK -- the head the spacer has now (96: ours, 67: the game's), read in its post-hook
	local geoOn = false -- our anchors on the nav bar, quest log and place search are in place
	local started, padView, pendingRestore = false, false, false
	local box, boxSaved, boxBusy, spacerBusy -- OpenMap's place search box, its own last SetPoint, guards

	local function usable(f)
		return type(f) == "table" and f.GetObjectType and not (f.IsForbidden and f:IsForbidden())
	end
	local function fade(r)
		if type(r) ~= "table" or mine[r] then return end
		if alpha[r] == nil then alpha[r] = r:GetAlpha() end
		r:SetAlpha(0)
	end
	local STATES = { "GetNormalTexture", "GetPushedTexture", "GetHighlightTexture", "GetDisabledTexture" }
	local function fadeAll(f)
		if type(f) ~= "table" then return end
		for _, r in ipairs({ f:GetRegions() }) do fade(r) end
		for _, get in ipairs(STATES) do
			if f[get] then fade(f[get](f)) end
		end
	end
	-- Every texture of a frame faded (its strings kept), its state art too.
	local function fadeArt(f)
		if not usable(f) then return end
		for _, r in ipairs({ f:GetRegions() }) do
			if r:GetObjectType() == "Texture" then fade(r) end
		end
		for _, get in ipairs(STATES) do
			if f[get] then fade(f[get](f)) end
		end
	end
	-- A texture whose alpha (or vertex colour, which is the same alpha) the game
	-- writes: emptied, its atlas or file kept to give back.
	local function empty(t)
		if type(t) ~= "table" or emptied[t] then return end
		emptied[t] = { t.GetAtlas and t:GetAtlas() or nil, t:GetTexture() or false }
		t:SetTexture(nil)
	end

	-- Colours of ours are set from the palette here, never through W.Color: a
	-- full repaint while the map is closed would hook the hidden map's OnShow.
	local function tint(t, name)
		if name then tinted[t] = name else name = tinted[t] end
		local wash = name:match("^wash:(.+)")
		local r, g, b, a
		if wash then r, g, b, a = Theme.Wash(wash) else r, g, b, a = Theme.Color(name) end
		if t:GetObjectType() == "FontString" then t:SetTextColor(r, g, b, a) else t:SetVertexColor(r, g, b, (a or 1) * (calm[t] or 1)) end
	end
	local function tex(parent, layer, media, name, sub)
		local t = parent:CreateTexture(nil, layer, nil, sub)
		t:SetTexture(Theme.Media(media or "white"))
		mine[t] = true
		tint(t, name)
		return t
	end
	-- A string of ours on a stock frame, in a Polestar face set directly
	-- (H.SetFace; Theme.Font would queue it on the hidden map's OnShow too).
	local function label(parent, role, name)
		local fs = parent:CreateFontString(nil, "OVERLAY")
		H.SetFace(fs, Theme.FontSpec(role))
		fs:SetJustifyH("LEFT")
		fs:SetWordWrap(false)
		mine[fs], faces[fs] = true, role
		tint(fs, name)
		return fs
	end
	-- A 1-pixel rule of ours in the divider wash (rule 21: off the pixel grid).
	local function rule(parent)
		local t = ns.Crisp(tex(parent, "BORDER", "white", "wash:divider", 6))
		t:SetHeight(Theme.Pixel(parent))
		rules[t] = true
		return t
	end
	-- A stock string in Polestar's face (its size the game's) and our colour,
	-- the game's colour kept to give back.
	local function recolor(fs, name, role, plain)
		if not (fs and fs.GetTextColor) then return end
		local c = texts[fs]
		if not c then
			c = { fs:GetTextColor() }
			texts[fs] = c
		end
		c.color = name
		H.Face(fs, role, true, plain)
		fs:SetTextColor(Theme.Color(name))
	end
	local function edges(p)
		local r, g, b, a = Theme.Wash(soft[p.edges] and "divider" or "box")
		ns.PaintHairlines(p.edges, true, r, g, b, soft[p.edges] and (a or 1) * 0.5 or a)
	end
	-- One faded region given its own alpha back (out of combat).
	local function unfade(r)
		if type(r) == "table" and alpha[r] ~= nil then
			r:SetAlpha(alpha[r])
			alpha[r] = nil
		end
	end
	local function show(p)
		for _, t in pairs(p) do if t.Show then t:Show() end end
		if p.edges then for _, e in ipairs(p.edges) do e:Show() end end
	end

	-- A stock button (or box) in Polestar's look: its art faded (o.keep: regions
	-- left the game's; font strings are always kept), and on it, once: o.box, a
	-- control's ground and edge (o.inset in from its edges, or over o.over =
	-- { topLeftRegion, bottomRightRegion }); the glyph `icon` (o.size, o.color;
	-- o.right: at its right end, a dropdown's chevron; o.at: centred on that
	-- region); in its HIGHLIGHT layer a hover wash and the glyph lit, but on
	-- o.plain (an edit box or a frame, no button); o.lit: the glyph only in the
	-- HIGHLIGHT layer (shown under the cursor alone). o.insetY: the box and wash
	-- that much more in from the top and bottom; o.dy: ours drawn that much
	-- higher (negative: lower) than the button; o.host: the glyph drawn on that
	-- frame instead (it shows and hides with it), never lit.
	local function dress(b, icon, o)
		if not usable(b) then return end
		o = o or {}
		local keep = o.keep or {}
		for _, r in ipairs({ b:GetRegions() }) do
			if r:GetObjectType() == "Texture" and not keep[r] then fade(r) end
		end
		for _, get in ipairs(STATES) do
			local t = b[get] and b[get](b)
			if t and not keep[t] then fade(t) end
		end
		local p = parts[b]
		if not p then
			p = {}
			local n, iy, dy = o.inset or 0, o.insetY or 0, o.dy or 0
			local a, z = b, b
			if o.over then a, z = o.over[1] or b, o.over[2] or b end
			local function inset(t)
				t:SetPoint("TOPLEFT", a, "TOPLEFT", n, -n - iy + dy)
				t:SetPoint("BOTTOMRIGHT", z, "BOTTOMRIGHT", -n, n + iy + dy)
				return t
			end
			if o.box then
				p.ground = inset(tex(b, "BACKGROUND", "white", "control"))
				p.edges = ns.Hairlines(b, p.ground, function()
					local t = tex(b, "BORDER", "white", "wash:box", 7)
					return t
				end)
				edges(p)
			end
			if not o.plain then p.wash = inset(tex(b, "HIGHLIGHT", "white", "wash:hover")) end
			if icon then
				local size = o.size or 16
				local layers = (o.plain or o.host) and { "ARTWORK" } or o.lit and { "HIGHLIGHT" } or { "ARTWORK", "HIGHLIGHT" }
				for _, layer in ipairs(layers) do
					local g = tex(o.host or b, layer, Theme.Icon(icon), layer == "ARTWORK" and (o.color or "icon") or "iconHover", 7)
					g:SetSize(size, size)
					if o.at then g:SetPoint("CENTER", o.at, "CENTER", 0, dy)
					elseif o.right then g:SetPoint("RIGHT", b, "RIGHT", -8, dy)
					else g:SetPoint("CENTER", b, "CENTER", 0, dy) end
					p[#p + 1] = g
				end
			end
			parts[b] = p
		end
		show(p)
	end

	-- A search box (SearchBoxTemplate): its rim a control box over the rim's
	-- own span (Left to Right), its magnifier a glyph of ours (the game's
	-- emptied: it writes its vertex colour on focus), its hint in Polestar's
	-- face, dim; its clear button a small cross (its icon emptied: the game
	-- writes that alpha on hover). insetY: the box that much in from the
	-- rim's top and bottom (negative: out, -1 makes the 20 high rim a 22 box);
	-- `right`: the box runs on to GAP short of that region's left (the quest
	-- log's gear, centred on the same line as the rim), art only: the edit
	-- box keeps the game's width. Laid again on each call (searchBox), so a
	-- box can change its inset (OpenMap's, in the tab row or the title bar).
	local function searchBox(e, insetY, right)
		local p, l, r = parts[e], rawget(e, "Left"), rawget(e, "Right")
		if not (p and p.ground and l and r) then return end
		local iy = insetY or 0
		p.ground:ClearAllPoints()
		p.ground:SetPoint("TOPLEFT", l, "TOPLEFT", 0, -iy)
		if usable(right) then
			p.ground:SetPoint("BOTTOMRIGHT", right, "LEFT", -GAP, iy - (l:GetHeight() or 20) / 2)
		else
			p.ground:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", 0, iy)
		end
	end
	local function search(e, insetY, right)
		if not usable(e) then return end
		local icon = rawget(e, "searchIcon")
		empty(icon)
		dress(e, icon and "search" or nil, { box = true, plain = true, over = { rawget(e, "Left"), rawget(e, "Right") }, at = icon, size = 10, insetY = insetY })
		searchBox(e, insetY, right)
		recolor(rawget(e, "Instructions"), "textDim", "small", true)
		local clear = rawget(e, "clearButton")
		if usable(clear) then
			empty(rawget(clear, "Icon"))
			dress(clear, "close", { size = 8 })
		end
	end

	-- A minimal scroll bar (MinimalScrollBar: track, thumb, two steppers):
	-- its art faded; a thin track line in the divider wash, the thumb as
	-- Polestar's (2 px in the thumb wash, 4 px under the cursor), the steppers
	-- chevrons. The line and the chevrons are drawn on the thumb (anchored to
	-- the track and the steppers): the game shows the thumb only while the
	-- list scrolls (ScrollBarMixin:Update), so the bar goes while it fits, as
	-- Polestar's own does. No hook. A stepper's hover is its wash alone.
	local function scrollbar(sb)
		if not usable(sb) then return end
		local track = rawget(sb, "Track")
		local thumb = usable(track) and rawget(track, "Thumb")
		local host = usable(thumb) and thumb or nil
		if usable(track) then
			for _, k in ipairs({ "Begin", "Middle", "End" }) do fade(rawget(track, k)) end
			local p = parts[track]
			if not p then
				p = { line = tex(host or track, "ARTWORK", "white", "wash:divider") }
				p.line:SetPoint("TOP", track, "TOP", 0, 0)
				p.line:SetPoint("BOTTOM", track, "BOTTOM", 0, 0)
				p.line:SetWidth(2)
				parts[track] = p
			end
			show(p)
			if host then
				for _, k in ipairs({ "Begin", "Middle", "End" }) do fade(rawget(thumb, k)) end
				local q = parts[thumb]
				if not q then
					q = { bar = tex(thumb, "ARTWORK", "white", "wash:thumb", 7), lit = tex(thumb, "HIGHLIGHT", "white", "wash:thumb", 7) }
					for k, w in pairs({ bar = 2, lit = 4 }) do
						q[k]:SetPoint("TOP", thumb, "TOP", 0, 0)
						q[k]:SetPoint("BOTTOM", thumb, "BOTTOM", 0, 0)
						q[k]:SetWidth(w)
					end
					parts[thumb] = q
				end
				show(q)
			end
		end
		dress(rawget(sb, "Back"), "chevron-up", { size = 8, host = host })
		dress(rawget(sb, "Forward"), "chevron-down", { size = 8, host = host })
	end

	-- A divider of the game's (the quest list's separator, the story heading's)
	-- faded, a rule of ours along its middle.
	local function divider(f, d)
		if not (usable(f) and d) then return end
		fade(d)
		local p = parts[d]
		if not p then
			p = { rule = rule(f) }
			p.rule:SetPoint("LEFT", d, "LEFT", 0, 0)
			p.rule:SetPoint("RIGHT", d, "RIGHT", 0, 0)
			parts[d] = p
		end
		show(p)
	end

	-- Where a crumb's middle sits above the canvas's top: half the tab row with
	-- our nav bar anchors (its top TABS - 9, its foot 9 over the canvas), else
	-- the game's (its top 25 under the window's, its foot 9 over the canvas).
	local function crumbMid()
		if geoOn then return TABS / 2 end
		return (liveHead - 34) / 2 + 9
	end
	-- The crumb tab's accent underline (as a top tab's, Theme's "tab" skin: 2
	-- high, the accent) under its text, on the tab row's foot; only the last
	-- crumb's (where the map is) shows. Ours alone: also in combat.
	local function crumbLine(b, last)
		local p = parts[b]
		if not (p and p.ul) then return end
		local fs, c = rawget(b, "text"), crumbMid()
		p.ul:ClearAllPoints()
		p.ul:SetPoint("BOTTOMLEFT", fs or b, "LEFT", fs and -4 or 0, -c)
		p.ul:SetPoint("BOTTOMRIGHT", fs or b, "RIGHT", fs and 4 or 0, -c)
		p.ul:SetShown(last and dressed and true or false)
	end
	local function lines()
		local nav = rawget(WM, "NavBar")
		if not nav then return end
		local list = rawget(nav, "navList") or {}
		for i, b in ipairs(list) do crumbLine(b, i == #list) end
		crumbLine(rawget(nav, "overflowButton"), false)
	end
	-- A breadcrumb as a top tab: its art faded (state art, separator arrows,
	-- selection, and the home crumb's shadow at its left end, `$parentLeft`),
	-- the hover wash; a chevron of ours before its text on every crumb
	-- but the first (`sep`), its text in Polestar's face, the last crumb's
	-- (where the map is) in the text colour over the accent underline, the
	-- ones above it dim (the game's colour kept to give back); its list arrow
	-- (a dropdown) a chevron of ours shown only under the cursor (its hover),
	-- the square the game shows on hover emptied (the game writes its alpha).
	local function crumb(b, sep, last)
		if not usable(b) then return end
		fadeArt(b)
		local fs = rawget(b, "text")
		local p = parts[b]
		if not p then
			p = { wash = tex(b, "HIGHLIGHT", "white", "wash:hover") }
			p.wash:SetAllPoints(b)
			-- Crumbs overlap (each starts under the last one's end): the chevron sits in the gap before this one's text.
			p.sep = tex(b, "ARTWORK", Theme.Icon("chevron-right"), "textMuted", 7)
			p.sep:SetSize(8, 8)
			if fs then p.sep:SetPoint("RIGHT", fs, "LEFT", -4, 0) else p.sep:SetPoint("LEFT", b, "LEFT", 6, 0) end
			p.ul = tex(b, "OVERLAY", "white", "accent", 7)
			p.ul:SetHeight(2)
			parts[b] = p
		end
		p.wash:Show()
		p.sep:SetShown(sep and true or false)
		crumbLine(b, last)
		recolor(fs, last and "text" or "textDim", "body")
		local arrow = rawget(b, "MenuArrowButton")
		if arrow then
			empty(rawget(arrow, "NormalTexture"))
			empty(rawget(arrow, "PushedTexture"))
			dress(arrow, "chevron-down", { size = 10, lit = true })
		end
	end
	local function crumbs()
		local nav = rawget(WM, "NavBar")
		if not nav then return end
		local list = rawget(nav, "navList") or {}
		for i, b in ipairs(list) do crumb(b, i > 1, i == #list) end
		crumb(rawget(nav, "overflowButton"), false, false)
	end

	-- A zone heading of the quest list (pooled, ListHeaderVisualTemplate, or
	-- the slim campaign heading): its plate and the collapse button's gold
	-- plus and minus faded; as the bags' headings, a caret of ours in the icon
	-- colour (right folded, down open: the only sign of the state) and its
	-- name in the heading face and the text colour, a rule under it and the
	-- hover wash. The button swaps its
	-- string's font object on hover, so the name is a string of ours over the
	-- game's, faded (its text copied out of combat, after the list is built).
	local function questHeader(h)
		if not usable(h) then return end
		fadeArt(h)
		local src = rawget(h, "ButtonText") or rawget(h, "Text")
		local collapse = rawget(h, "CollapseButton")
		fadeArt(collapse)
		local p = parts[h]
		if not p then
			p = { wash = tex(h, "HIGHLIGHT", "white", "wash:hover"), rule = rule(h) }
			p.wash:SetAllPoints(h)
			p.rule:SetPoint("BOTTOMLEFT", h, "BOTTOMLEFT", 0, 0)
			p.rule:SetPoint("BOTTOMRIGHT", h, "BOTTOMRIGHT", 0, 0)
			if src then
				p.caret = tex(h, "OVERLAY", "chevron-down", "icon", 7)
				p.caret:SetSize(10, 10)
				p.caret:SetPoint("LEFT", src, "LEFT", 0, 0)
				p.name = label(h, "heading", "text")
				p.name:SetPoint("LEFT", src, "LEFT", 14, 0)
				p.name:SetPoint("RIGHT", h, "RIGHT", -8, 0)
			end
			parts[h] = p
		end
		show(p)
		if not src then return end
		fade(src)
		local folded = collapse and rawget(collapse, "collapsed") and true or false
		p.caret:SetTexture(Theme.Media(folded and "chevron-right" or "chevron-down"))
		p.name:SetText(ns.Clean(src:GetText()) or "")
	end
	local HEADER_POOLS = { "headerFramePool", "campaignHeaderMinimalFramePool", "covenantCallingsHeaderFramePool" }
	local function questHeaders()
		local q = QuestScrollFrame
		if not usable(q) then return end
		for _, k in ipairs(HEADER_POOLS) do
			local pool = rawget(q, k)
			if type(pool) == "table" and pool.EnumerateActive then
				for h in pool:EnumerateActive() do questHeader(h) end
			end
		end
	end

	-- A quest row (pooled QuestLogTitleTemplate, QuestScrollFrame.titleFramePool:
	-- the title and its objectives, the button as tall as both) boxed as the
	-- Character window's stat rows: a control ground and a faint edge of ours
	-- under it, the hover wash in its HIGHLIGHT layer. Nothing of the game's is
	-- faded: its tag, storyline and task icons, the track check and its yellow
	-- glow (HighlightTexture, which also marks the quest the map calls out)
	-- stay. Made once per pooled button, kept across its reuse.
	local function questRow(b)
		if not usable(b) then return end
		local p = parts[b]
		if not p then
			p = { ground = tex(b, "BACKGROUND", "white", "control") }
			calm[p.ground] = 0.6
			tint(p.ground)
			p.ground:SetPoint("TOPLEFT", b, "TOPLEFT", 2, -3)
			p.ground:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -2, -1)
			p.edges = ns.Hairlines(b, p.ground, function() return tex(b, "BORDER", "white", "wash:divider", 7) end)
			soft[p.edges] = true
			p.wash = tex(b, "HIGHLIGHT", "white", "wash:hover")
			p.wash:SetAllPoints(p.ground)
			edges(p)
			parts[b] = p
		end
		-- The tracking check (Checkbox.CheckMark, QuestLogTrackCheckboxTemplate):
		-- the stock texture itself takes Polestar's check glyph in the accent (its
		-- atlas kept in `emptied`, its colour in `marks`, both given back), so the
		-- game's own CheckMark:SetShown(isTracked) shows and hides it: no hook.
		local box = rawget(b, "Checkbox")
		local mark = usable(box) and rawget(box, "CheckMark")
		if mark and mark.GetObjectType and not marks[mark] then
			empty(mark)
			marks[mark] = { mark:GetVertexColor() }
			mark:SetTexture(Theme.Media("check"))
			tint(mark, "accent")
		end
		show(p)
	end
	local function questRows()
		local q = QuestScrollFrame
		local pool = usable(q) and rawget(q, "titleFramePool")
		if type(pool) == "table" and pool.EnumerateActive then
			for b in pool:EnumerateActive() do questRow(b) end
		end
	end

	-- The quest page (DetailsFrame): its frame and the strip behind Back
	-- faded, Back and the bottom buttons (Abandon, Share, Track) control
	-- boxes with the game's labels, its scroll bar ours. Its parchment and the
	-- rewards' tiles stay: the game's quest text on it is dark.
	local function questDetails(q)
		local d = rawget(q:GetParent() or {}, "DetailsFrame")
		if not usable(d) then return end
		fadeAll(rawget(d, "BorderFrame"))
		local bar = rawget(d, "BackFrame")
		if usable(bar) then
			fadeArt(bar)
			dress(rawget(bar, "BackButton"), nil, { box = true, inset = 1 })
		end
		for _, k in ipairs({ "AbandonButton", "ShareButton", "TrackButton" }) do dress(rawget(d, k), nil, { box = true, inset = 1 }) end
		local sf = rawget(d, "ScrollFrame")
		if usable(sf) then scrollbar(rawget(sf, "ScrollBar")) end
	end

	-- The quest log panel (QuestMapFrame's list, QuestScrollFrame): its
	-- parchment, frame, filigree and shadow faded (our window ground shows),
	-- the search box a control box run on to the gear, the gear a glyph, its
	-- scroll bar, the separator and story heading's rules, the zone headings,
	-- the quest rows boxed, the quest page. The quest count (QuestLogCount) is
	-- faded while the panel has our head over it (its "Quests n/max" at the
	-- column's top, with our anchors), else a control box as the search's.
	local function questPanel()
		local q = QuestScrollFrame
		if not usable(q) then return end
		fade(rawget(q, "Background"))
		fadeAll(rawget(q, "BorderFrame"))
		-- The search's box drawn on to the gear (the edit box stays the game's 200).
		local gear = rawget(q, "SettingsDropdown")
		search(rawget(q, "SearchBox"), nil, gear)
		local count = QuestLogCount
		if usable(count) then
			if geoOn then
				fade(count)
			else
				unfade(count)
				dress(count, nil, { box = true, plain = true, over = { rawget(count, "Left"), rawget(count, "Right") } })
				recolor(QuestLogQuestCount, "textDim", "small", true)
			end
		end
		-- (the game centres the gear on the search's line: both on QuestScrollFrame's top, QuestMapFrame.xml)
		dress(gear, "gear", { size = 12, color = "icon" })
		scrollbar(rawget(q, "ScrollBar"))
		local c = rawget(q, "Contents")
		if usable(c) then
			local sep = rawget(c, "Separator")
			if usable(sep) then divider(sep, rawget(sep, "Divider")) end
			local story = rawget(c, "StoryHeader")
			if usable(story) then
				fade(rawget(story, "Background"))
				fade(rawget(story, "HighlightTexture"))
				divider(story, rawget(story, "Divider"))
			end
		end
		questHeaders()
		questRows()
		questDetails(q)
	end

	-- OpenMap's corner grips (Window.lua's Grip: the chat window's size
	-- grabber as its state art, the left one mirrored): that art faded,
	-- Polestar's resize glyph of ours in the corner (muted, lit under the
	-- cursor). Sizing is OpenMap's: nothing else is touched. Ours is on the
	-- grip itself, so it hides with it ("Lock the map window").
	local GRABBER = 386864 -- Interface\ChatFrame\UI-ChatIM-SizeGrabber-Up
	local function isGrip(c)
		local n = c.GetNormalTexture and c:GetNormalTexture()
		local f = n and n:GetTexture()
		return f == GRABBER or (type(f) == "string" and f:lower():find("sizegrabber", 1, true)) and true or false
	end
	local function grip(g)
		local n = g:GetNormalTexture()
		local mirrored = (n:GetTexCoord()) == 1
		fadeArt(g)
		local p = parts[g]
		if not p then
			p = {}
			for i, layer in ipairs({ "ARTWORK", "HIGHLIGHT" }) do
				local t = tex(g, layer, "resize", i == 1 and "textMuted" or "text", 7)
				t:SetSize(10, 10)
				if mirrored then
					t:SetTexCoord(1, 0, 0, 1)
					t:SetPoint("BOTTOMLEFT", g, "BOTTOMLEFT", 4, 4)
				else
					t:SetPoint("BOTTOMRIGHT", g, "BOTTOMRIGHT", -4, 4)
				end
				p[i] = t
			end
			parts[g] = p
		end
		show(p)
	end

	-- OpenMap's tab rail (Panel.lua's BuildRail, on the canvas's edge): its
	-- OpenMap tab as our pin button, a 24 control box (its 40 x 42 tab 8 in,
	-- 9 from its ends) with the `layers` glyph, lit under the cursor; its
	-- ground and hover art faded, its picture (its own gold ring) emptied
	-- (OpenMap writes its alpha and vertex colour: SetLit, mouse down), its
	-- lit edge kept (OpenMap writes that alpha, pulsing); the fold arrow's
	-- page-arrow art greyed and tinted as our glyphs (OpenMap turns it each
	-- time, so a glyph of ours could not follow), the hover wash. The
	-- favourites stay OpenMap's.
	local function rail(r)
		local main = rawget(r, "main")
		if usable(main) then
			local icon = rawget(main, "icon")
			empty(icon)
			dress(main, "layers", { box = true, inset = 8, insetY = 1, size = 14, keep = { [icon or 0] = true, [rawget(main, "selected") or 0] = true } })
		end
		local arrow = rawget(r, "arrow")
		local icon = usable(arrow) and rawget(arrow, "icon")
		if icon then
			dress(arrow, nil, { keep = { [icon] = true } })
			greyed[icon] = true
			icon:SetDesaturated(true)
			icon:SetVertexColor(Theme.Color("icon"))
		end
	end

	-- OpenMap's place search's results (Nav.lua: a list in the game's
	-- dropdown art): that art faded, a ground and edge of ours, each row made
	-- so far a hover wash for its yellow one.
	local function results(list)
		local found
		for _, t in ipairs({ list:GetRegions() }) do
			if t:GetObjectType() == "Texture" and t.GetAtlas and t:GetAtlas() == "common-dropdown-bg" then fade(t) found = true end
		end
		if not found then return end
		local p = parts[list]
		if not p then
			p = { ground = tex(list, "BACKGROUND", "white", "bg") }
			p.ground:SetAllPoints(list)
			p.edges = ns.Hairlines(list, p.ground, function() return tex(list, "BORDER", "white", "wash:box", 7) end)
			edges(p)
			parts[list] = p
		end
		show(p)
		for _, row in ipairs(rawget(list, "rows") or {}) do dress(row) end
	end

	-- OpenMap's place search box (Nav.lua's PlaceSearch: ClearAllPoints, then
	-- RIGHT of the window's buttons, again whenever the window's size or
	-- buttons change) at the tab row's right end while our anchors are on, so
	-- the row reads crumbs | filter | Find a place. A post-hook on the box's
	-- own SetPoint (OpenMap's frame, not the game's) keeps OpenMap's last
	-- place to give back and moves it after each of OpenMap's; boxBusy stops
	-- ours calling itself. Out of combat (queued in it). In the tab row its
	-- box is 22 high (the filter's), centred on the row as the crumbs are.
	local function placeBox()
		if not (box and geoOn and spacer) then return end
		boxBusy = true
		box:ClearAllPoints()
		box:SetPoint("RIGHT", spacer, "BOTTOMRIGHT", -BOX_PAD, TABS / 2)
		boxBusy = false
		searchBox(box, -1)
	end
	-- 3. the nav bar's bottom-right: the filter (hung FILTER_X right of it by the
	-- game) lands with its box GAP left of the place search's rim, so the row
	-- reads crumbs | filter | Find a place and the crumbs never run under
	-- either. Again when OpenMap sizes its box (its SetWidth, after its SetPoint).
	local function placeNavRight()
		local nav = rawget(WM, "NavBar")
		if not (nav and spacer) then return end
		local x = NAV_RIGHT
		if box then
			local filter = rawget(WM, "WorldMapTrackingOptionsButton")
			local fw = filter and tonumber(filter:GetWidth()) or 32
			x = -(BOX_PAD + (tonumber(box:GetWidth()) or 0) + RIM + GAP + fw - FILTER_IN + FILTER_X)
		end
		nav:SetPoint("BOTTOMRIGHT", spacer, "BOTTOMRIGHT", x, 9)
	end
	local function takeBox(e)
		if box then return end
		box = e
		local n = e:GetNumPoints()
		if n and n > 0 then
			local p, rel, rp, x, y = e:GetPoint(1)
			boxSaved = { n = 5, p, rel, rp, x, y }
		end
		hooksecurefunc(e, "SetPoint", function(_, ...)
			if boxBusy then return end
			boxSaved = { n = select("#", ...), ... }
			if not geoOn then return end
			if InCombatLockdown() then pending = true return end
			placeBox()
		end)
		hooksecurefunc(e, "SetWidth", function()
			if not geoOn then return end
			if InCombatLockdown() then pending = true return end
			placeNavRight()
		end)
	end

	-- OpenMap's own pieces, children of the map with no names, found by shape:
	-- the grips (their art), the rail (keys main, arrow, favs), and in the
	-- place search's holder its search box (a SearchBoxTemplate, not the quest
	-- log's) and its results (keys pad, rows).
	local function openmapPieces()
		local questSearch = usable(QuestScrollFrame) and rawget(QuestScrollFrame, "SearchBox")
		for _, c in ipairs({ WM:GetChildren() }) do
			if c ~= back and usable(c) then
				if c:GetObjectType() == "Button" and isGrip(c) then grip(c) end
				if rawget(c, "main") and rawget(c, "arrow") and rawget(c, "favs") then rail(c) end
				for _, e in ipairs({ c:GetChildren() }) do
					if usable(e) then
						-- (OpenMap centres it on the window's buttons, its rim on the window's top
						-- edge: our box 3 in from its top and bottom clears the border; in our
						-- tab row, placeBox, 22 high)
						if e:GetObjectType() == "EditBox" and rawget(e, "searchIcon") and e ~= questSearch then
							search(e, (geoOn and e == box) and -1 or 3)
							takeBox(e)
						elseif type(rawget(e, "pad")) == "table" then results(e) end
					end
				end
			end
		end
	end

	-- The subtitle: the player's zone in the accent, then its level range from
	-- Polestar's zone levels (Polestar.Maps.GetZoneLevels, which its info bar on
	-- the map reads; the zone's map or the first parent that has one). No
	-- coordinates: nothing says the player moved but polling, and Polestar's
	-- info bar shows them.
	local function zoneLine()
		if not back then return end
		local name = ns.Clean(GetZoneText and GetZoneText()) or ""
		local PM, lo, hi = Polestar.Maps
		if PM and PM.GetZoneLevels and PM.FormatLevels and C_Map and C_Map.GetBestMapForUnit then
			local id = C_Map.GetBestMapForUnit("player")
			for _ = 1, 4 do
				if not id or id == 0 then break end
				lo, hi = PM.GetZoneLevels(id)
				if lo then break end
				local info = C_Map.GetMapInfo and C_Map.GetMapInfo(id)
				id = info and info.parentMapID
			end
		end
		local r, g, b = Theme.Color("accent")
		local text = name ~= "" and string.format("|cff%02x%02x%02x%s|r", r * 255, g * 255, b * 255, name) or ""
		if lo then text = text .. (text ~= "" and "  ·  " or "") .. (LEVEL or "Level") .. " " .. PM.FormatLevels(lo, hi) end
		back.Sub:SetText(text)
	end
	-- The quest panel head's count: quests in the log over the most it takes
	-- (QuestLogQuests_ShowQuestCount's numbers), in danger colour past it.
	local function questCount()
		if not back then return end
		local n = 0
		if C_QuestLog and C_QuestLog.GetNumQuestLogEntries then
			local _, quests = C_QuestLog.GetNumQuestLogEntries()
			n = tonumber(ns.Clean(quests)) or 0
		end
		local consts = Constants and Constants.QuestLogConsts
		local most = (consts and consts.MAXIMUM_NUM_QUESTS_LOG_CAN_ACCEPT)
			or (C_QuestLog and C_QuestLog.GetMaxNumQuestsCanAccept and C_QuestLog.GetMaxNumQuestsCanAccept()) or 0
		back.qCount:SetText(n .. "/" .. most)
		tint(back.qCount, most > 0 and n > most and "danger" or "textMuted")
	end

	local function build()
		back = CreateFrame("Frame", nil, WM)
		back:SetAllPoints(WM)
		back:SetFrameLevel(WM:GetFrameLevel()) -- under the canvas, the nav bar and OpenMap's chrome
		back.ground = H.Ground(back)
		-- Everything of the head hangs off the canvas's top (read, never written:
		-- ScrollContainer hangs off the spacer), so it follows whichever head is
		-- live: the band from the window's top down to the tab row (60 with ours,
		-- 31 under the game's 67), the tab row the TABS over the canvas. The band
		-- spans the map's column (placeArt: to the quest column's divider while
		-- the log shows, else the window's right).
		local sc = WM.ScrollContainer
		local strip = back:CreateTexture()
		strip:SetPoint("TOPRIGHT", WM, "TOPRIGHT", 0, 0)
		strip:SetPoint("BOTTOMLEFT", sc, "TOPLEFT", -2, TABS)
		strip:Hide()
		back.strip = strip
		back.head = H.Head(back, strip)
		-- Title and subtitle (placed by placeArt: compact or one line).
		back.Title = label(back, "display", "text")
		back.Title:SetText("World Map")
		back.Sub = label(back, "note", "textDim")
		-- The tab row's rule along the canvas's top, as a shell's (W.Divider).
		back.tabRule = rule(back)
		back.tabRule:SetPoint("BOTTOMLEFT", strip, "BOTTOMLEFT", 0, -TABS)
		back.tabRule:SetPoint("BOTTOMRIGHT", strip, "BOTTOMRIGHT", 0, -TABS)
		-- The quest log as a full-height flyout column (Character's Stats): a
		-- divider between the map's column and it from the window's top to its
		-- foot, and at the column's top its own head row, TABS high on the
		-- title's line ("Quests" and its count over an active tab's accent
		-- underline, a rule across the column under it); the panel starts
		-- HEAD_Q under the top (write 4). The spacer's top-right is the canvas's
		-- right on the window's top (read, never written here).
		local col = spacer or sc
		local colY = spacer and 0 or TABS
		back.side = ns.Crisp(tex(back, "BORDER", "white", "wash:divider", 6))
		back.side:SetPoint("TOPLEFT", col, "TOPRIGHT", 1, colY)
		back.side:SetPoint("BOTTOMLEFT", sc, "BOTTOMRIGHT", 1, -2)
		back.qTitle = label(back, "label", "text")
		back.qTitle:SetPoint("LEFT", col, "TOPRIGHT", 15, colY - TABS / 2)
		back.qTitle:SetText(QUESTS_LABEL or "Quests")
		back.qCount = label(back, "small", "textMuted")
		back.qCount:SetPoint("LEFT", back.qTitle, "RIGHT", 6, 0)
		back.qLine = tex(back, "OVERLAY", "white", "accent", 7)
		back.qLine:SetHeight(2)
		back.qLine:SetPoint("BOTTOMLEFT", back.qTitle, "LEFT", -4, -TABS / 2)
		back.qLine:SetPoint("BOTTOMRIGHT", back.qCount, "RIGHT", 4, -TABS / 2)
		back.qRule = rule(back)
		back.qRule:SetPoint("BOTTOMLEFT", col, "TOPRIGHT", 1, colY - TABS)
		back.qRule:SetPoint("BOTTOMRIGHT", WM, "TOPRIGHT", 0, colY - TABS)
		-- The canvas's edge: a hairline one pixel outside it (the canvas covers
		-- ours), on a rect anchored to it, so it follows OpenMap's sizing.
		back.canvas = back:CreateTexture()
		back.canvas:Hide()
		back.canvasEdges = ns.Hairlines(back, back.canvas)
	end
	-- The band art is cropped from its left edge (Theme.BandCoords), so a head
	-- wider than a compact window (Spellbook's 603) pushes the constellation off
	-- its right end. Ours shows the art's first REF_W px at the head's right
	-- end (the constellation where Spellbook has it), more of it from the left
	-- when the head is wider than REF_W.
	local REF_W = 603
	local function bandCrop()
		local h = back and back.head
		if not (h and h.sky and h.w and h.h) then return end
		local x0, x1, y0, y1 = Theme.BandCoords(math.max(h.w, REF_W), h.h)
		x0 = math.max(0, x1 - h.w / Theme.BAND_W)
		h.sky:SetTexCoord(x0, x1, y0, y1)
		h.stars:SetTexCoord(x0, x1, y0, y1)
	end
	local function paint()
		-- The ground as W.Shell paints our windows' (f.psBgAlpha = 1: Theme "bg",
		-- opaque whatever the windows' opacity), not the HUD's see-through one.
		H.PaintGround(back.ground, 1)
		H.PaintHead(back.head, true)
		if not back.head.cropped then
			back.head.cropped = true
			back.head.sizer:HookScript("OnSizeChanged", bandCrop) -- after H.Head's own re-crop
		end
		bandCrop()
		zoneLine()
		local px, sc = Theme.Pixel(back), WM.ScrollContainer
		back.side:SetWidth(px)
		back.canvas:ClearAllPoints()
		back.canvas:SetPoint("TOPLEFT", sc, "TOPLEFT", -px, px)
		back.canvas:SetPoint("BOTTOMRIGHT", sc, "BOTTOMRIGHT", px, -px)
		ns.PaintHairlines(back.canvasEdges, true, Theme.Wash("box"))
		for t in pairs(tinted) do tint(t) end
		for fs, role in pairs(faces) do H.SetFace(fs, Theme.FontSpec(role)) end
		for t in pairs(rules) do t:SetHeight(Theme.Pixel(t:GetParent())) end
		for t in pairs(greyed) do t:SetVertexColor(Theme.Color("icon")) end
		for _, p in pairs(parts) do if p.edges then edges(p) end end
		for fs, c in pairs(texts) do fs:SetTextColor(Theme.Color(c.color)) end
	end

	-- Our head laid out for the live head (strings and textures of ours only,
	-- so also in combat): with ours (96) the compact band, the title in
	-- Display and the subtitle a line under it; with the game's (67) a short
	-- band, title and subtitle on one line. The canvas/panel divider while the
	-- quest log shows, the panel's head while it also has our anchors.
	local function placeArt()
		if not back then return end
		local tall = liveHead == TALL
		if back.tall ~= tall then
			back.tall = tall
			local T, S = back.Title, back.Sub
			T:ClearAllPoints()
			S:ClearAllPoints()
			faces[T] = tall and "display" or "title"
			H.SetFace(T, Theme.FontSpec(faces[T]))
			if tall then
				T:SetPoint("TOPLEFT", back.strip, "TOPLEFT", PAD, -10)
				S:SetPoint("TOPLEFT", T, "BOTTOMLEFT", 0, -4)
			else
				T:SetPoint("LEFT", back.strip, "LEFT", PAD, 0)
				S:SetPoint("BOTTOMLEFT", T, "BOTTOMRIGHT", 8, 1)
			end
		end
		local log = rawget(WM, "QuestLog")
		local open = usable(log) and log:IsShown() and true or false
		back.side:SetShown(open)
		-- The band over the map's column alone while the quest column shows
		-- (to its divider), else across the window.
		if back.open ~= open then
			back.open = open
			local strip = back.strip
			strip:ClearAllPoints()
			strip:SetPoint("BOTTOMLEFT", WM.ScrollContainer, "TOPLEFT", -2, TABS)
			if open and spacer then strip:SetPoint("TOPRIGHT", spacer, "TOPRIGHT", 1, 0)
			else strip:SetPoint("TOPRIGHT", WM, "TOPRIGHT", 0, 0) end
		end
		local head = open and geoOn
		back.qTitle:SetShown(head)
		back.qCount:SetShown(head)
		back.qLine:SetShown(head)
		back.qRule:SetShown(head)
		lines()
	end

	-- The compact head's anchors (docs/addons.md, "OpenMap"; CLIENT.md rule 14's
	-- exception). Written only while the module is on, out of combat, outside
	-- a battleground or arena (OpenMap's own #472 test: there the window is
	-- Blizzard's to lay out) and outside OpenMap's controller view; never the
	-- canvas (ScrollContainer) or WorldMapFrame itself.
	local function inPvP()
		if type(IsInInstance) ~= "function" then return false end
		local inside, kind = IsInInstance()
		return inside and (kind == "pvp" or kind == "arena") or false
	end
	local function wantGeo()
		return started and spacer ~= nil and ns.Enabled("map") and not padView and not inPvP() and not InCombatLockdown()
	end
	-- The nav bar's top-left: crumbs centred on the tab row (TABS/2 over the
	-- canvas), their text under the title's. The game writes it again on every
	-- Minimize and Maximize (64 or 8 in from the spacer's top-left).
	local function placeNav()
		local nav = rawget(WM, "NavBar")
		if nav then nav:SetPoint("TOPLEFT", spacer, "BOTTOMLEFT", NAV_X, TABS - 9) end
	end
	-- 1. the spacer is made 96 by its SetPoint post-hook (Enable), here only
	-- asked for when the map is open on the game's 67; 2. the nav bar's
	-- top-left; 3. its bottom-right (placeNavRight), the filter's box beside
	-- the place search's, the crumbs never under either; 4. the quest log's
	-- top-right where the game puts it (-3 on the window's top-right) but
	-- HEAD_Q down, under its own head row at the column's top, its bottom the
	-- game's; 5. OpenMap's place search at the row's right end.
	local function applyGeometry()
		if not wantGeo() then return end
		geoOn = true
		placeNav()
		placeNavRight()
		local q = rawget(WM, "QuestLog")
		if usable(q) and q:GetParent() == WM then q:SetPoint("TOPRIGHT", WM, "TOPRIGHT", -3, -HEAD_Q) end
		placeBox()
		if WM:IsShown() and liveHead ~= TALL and type(WM.UpdateSpacerFrameAnchoring) == "function" then WM:UpdateSpacerFrameAnchoring() end
	end
	-- Every anchor given back as the game writes it (Blizzard_WorldMap.lua:
	-- AttachQuestLog, the nav bar's OnLoad and Minimize/Maximize), OpenMap's box
	-- to its own last place, and the spacer laid again by the game's own call
	-- while the map is open (our post-hook stands down: 67, refitted); closed,
	-- the game lays it at the next opening. Out of combat, else queued.
	local function restoreGeometry()
		if not geoOn then return end
		if InCombatLockdown() then pendingRestore = true return end
		pendingRestore = false
		geoOn = false
		local nav = rawget(WM, "NavBar")
		if nav then
			local maxed = type(WM.IsMaximized) == "function" and WM:IsMaximized()
			nav:SetPoint("TOPLEFT", spacer, "TOPLEFT", maxed and 8 or 64, -25)
			nav:SetPoint("BOTTOMRIGHT", spacer, "BOTTOMRIGHT", NAV_RIGHT, 9)
		end
		local q = rawget(WM, "QuestLog")
		if usable(q) and q:GetParent() == WM then q:SetPoint("TOPRIGHT", WM, "TOPRIGHT", -3, -25) end
		if box and boxSaved then
			boxBusy = true
			box:ClearAllPoints()
			box:SetPoint(unpack(boxSaved, 1, boxSaved.n))
			boxBusy = false
		end
		if box then searchBox(box, 3) end
		if WM:IsShown() and liveHead == TALL and type(WM.UpdateSpacerFrameAnchoring) == "function" then WM:UpdateSpacerFrameAnchoring() end
		if dressed and usable(QuestLogCount) then
			unfade(QuestLogCount)
			questPanel()
		end
		placeArt()
	end

	-- The quest log toggles: the map's own (SidePanelToggle) and OpenMap's copy
	-- of it on the full-screen map (same template), found as WorldMapFrame's
	-- children holding both buttons. Both sit 32 high, 1 up from the canvas's
	-- bottom right; our box (18) is drawn 6 lower, centred on the 22 high
	-- strip of Polestar's info bar along the canvas's foot (the button and
	-- its click area stay where the game puts them).
	local function toggles()
		for _, c in ipairs({ WM:GetChildren() }) do
			local open, close = rawget(c, "OpenButton"), rawget(c, "CloseButton")
			if open and close then
				dress(open, "chevron-right", { box = true, inset = 7, dy = -6, size = 12 })
				dress(close, "chevron-left", { box = true, inset = 7, dy = -6, size = 12 })
			end
		end
	end

	-- Polestar's info bar (Polestar's Maps/WorldMap.lua, `PolestarMapInfo`: the
	-- zone's level range and the coordinates in a strip along the canvas's
	-- foot) is drawn at 82 %, so the map's art and labels showed through it: a
	-- ground of ours under its own, opaque, on that frame (it shows and hides
	-- with it, as Polestar's settings say).
	local function infoBar()
		local bar = rawget(_G, "PolestarMapInfo")
		if not usable(bar) then return end
		local p = parts[bar]
		if not p then
			p = { ground = tex(bar, "BACKGROUND", "white", "bg", -8) }
			p.ground:SetAllPoints(bar)
			parts[bar] = p
		end
		show(p)
	end
	-- OpenMap's coordinates (Extras.lua: its pills at the canvas's bottom
	-- right, on a frame of ScrollContainer holding `player` and `cursor`)
	-- doubled the info bar's, half over its strip: faded (its alpha, given
	-- back) while Polestar shows its own (`maps.coords`), back when it does not.
	local function coords()
		for _, c in ipairs({ WM.ScrollContainer:GetChildren() }) do
			local p = usable(c) and rawget(c, "player")
			if type(p) == "table" and rawget(p, "at") and rawget(c, "cursor") then
				if Polestar.Get and Polestar.Get("maps.coords") then fade(c)
				elseif alpha[c] ~= nil then
					c:SetAlpha(alpha[c])
					alpha[c] = nil
				end
			end
		end
	end

	local function lay()
		if not ns.Enabled("map") then return end
		if InCombatLockdown() then pending = true return end
		pending = false
		if not back then build() end
		dressed = true
		for _, r in ipairs({ B:GetRegions() }) do fade(r) end
		fadeAll(B.NineSlice)
		fadeAll(B.PortraitContainer)
		fadeAll(B.TitleContainer)
		fade(WorldMapFramePortrait)
		-- The window's own rock ground (WorldMapFrameBg, a region of the map at
		-- our frame's level): drawn over our ground, it greyed the head and the
		-- quest column.
		fade(rawget(_G, "WorldMapFrameBg"))
		-- The help button's tour points at the stock window's art: faded and deaf.
		fadeAll(B.Tutorial)
		if B.Tutorial and B.Tutorial:IsMouseEnabled() then
			deaf[B.Tutorial] = true
			B.Tutorial:EnableMouse(false)
		end
		-- The nav bar's own art (its bar and inset), then its breadcrumbs.
		-- rawget: parentKeys a template may lack, never a method of the same name.
		local nav = rawget(WM, "NavBar")
		if nav then
			for _, r in ipairs({ nav:GetRegions() }) do fade(r) end
			for _, k in ipairs({ "InsetBorderBottomLeft", "InsetBorderBottomRight", "InsetBorderBottom", "InsetBorderLeft", "InsetBorderRight" }) do fade(rawget(nav, k)) end
			fadeAll(rawget(nav, "overlay"))
			crumbs()
		end
		dress(B.CloseButton, "close")
		local mm = B.MaximizeMinimizeFrame
		if mm then
			dress(mm.MaximizeButton, "window")
			dress(mm.MinimizeButton, "compact")
		end
		toggles()
		-- The filter (a dropdown) and its "filters changed" badge, in the accent.
		local filter = rawget(WM, "WorldMapTrackingOptionsButton")
		if filter then
			-- A 22 box as the place search's beside it, drawn 2 higher: the game hangs
			-- it 2 under the nav bar's middle, which is the tab row's (the crumbs').
			dress(filter, "sliders", { box = true, inset = FILTER_IN, dy = 2, size = 14 })
			dress(rawget(filter, "ResetButton"), "close", { size = 9, color = "accent" })
		end
		-- The pin button: its ring and ground ours, its pin icon and lit state the game's.
		local pin = rawget(WM, "WorldMapTrackingPinButton")
		if pin then
			dress(pin, nil, { box = true, inset = 4, keep = { [rawget(pin, "Icon") or 0] = true, [rawget(pin, "IconOverlay") or 0] = true, [rawget(pin, "ActiveTexture") or 0] = true } })
		end
		-- The floor dropdown (a DropdownButton among the overlay frames): an input box, its label the game's.
		for _, o in ipairs(rawget(WM, "overlayFrames") or {}) do
			if o ~= filter and o ~= nav and o:GetObjectType() == "DropdownButton" then dress(o, "chevron-down", { box = true, right = true, size = 10 }) end
		end
		-- OpenMap's pieces first (its place search box, which our anchors place),
		-- then our anchors, then the quest panel (its count follows them).
		openmapPieces()
		applyGeometry()
		questPanel()
		infoBar()
		coords()
		questCount()
		paint()
		placeArt()
		back:Show()
	end
	-- Everything given back: the alphas, the emptied art, the mouse, the strings' faces and colours, the greyed icons; ours hidden.
	local function undress()
		dressed = false
		for r, a in pairs(alpha) do r:SetAlpha(a) end
		wipe(alpha)
		for t, c in pairs(marks) do
			tinted[t] = nil
			t:SetVertexColor(c[1], c[2], c[3], c[4])
		end
		wipe(marks)
		for t, was in pairs(emptied) do
			if was[1] then t:SetAtlas(was[1]) elseif was[2] then t:SetTexture(was[2]) end
		end
		wipe(emptied)
		for b in pairs(deaf) do b:EnableMouse(true) end
		wipe(deaf)
		for t in pairs(greyed) do
			t:SetDesaturated(false)
			t:SetVertexColor(1, 1, 1)
		end
		wipe(greyed)
		for _, p in pairs(parts) do
			for _, t in pairs(p) do if t.Hide then t:Hide() end end
			if p.edges then for _, e in ipairs(p.edges) do e:Hide() end end
		end
		for fs, c in pairs(texts) do
			H.Face(fs, nil, false)
			fs:SetTextColor(c[1], c[2], c[3], c[4])
		end
		wipe(texts)
		if back then back:Hide() end
	end

	-- The map's menus (Blizzard_Menu, by tag: the floor list, the filter, a
	-- breadcrumb's list, which the game tags as the minimap's battlefield menu;
	-- the quest log's gear, a quest's and a zone heading's right-click).
	local MENUS = { "MENU_WORLD_MAP_FLOOR_NAV", "MENU_WORLD_MAP_TRACKING", "MENU_MINIMAP_BATTLEFIELD",
		"MENU_QUEST_MAP_FRAME_SETTINGS", "MENU_QUEST_MAP_LOG_TITLE", "MENU_QUEST_MAP_FRAME" }
	local function menuLook(menu)
		if dressed and WM:IsVisible() then ns.MenuLook(menu, 7) end
	end

	map.help = "On: Polestar's look on OpenMap's map (OpenMap is loaded: the map keys and micro button open its map). Off: OpenMap's map as it draws it."
	map.host = {
		Enable = function()
			-- Opened (stitched), or its controller view (ours stands aside), or
			-- back to Blizzard's own map while open: laid again.
			api.RegisterCallback(ADDON, "OpenMap_Showing", function(_, kind)
				if kind == "pad" then
					padView = true
					if back then back:Hide() end
					restoreGeometry()
				elseif WM:IsShown() then
					padView = false
					lay()
				end
			end)
			-- The head's height: the game writes the spacer's bottom-right (67 under
			-- the window's top, less the quest log's width while it shows) in
			-- UpdateSpacerFrameAnchoring, on every opening, display change and
			-- OpenMap refit, then fits the canvas to it. A post-hook on the spacer's
			-- own SetPoint runs between the two: the same point at 96, so the game's
			-- fit that follows is the only one. It also records which head is live
			-- for our art. spacerBusy: ours calls itself once.
			if spacer then
				for i = 1, spacer:GetNumPoints() do
					local p, _, _, _, y = spacer:GetPoint(i)
					if p == "BOTTOMRIGHT" then liveHead = y == -TALL and TALL or STOCK end
				end
				hooksecurefunc(spacer, "SetPoint", function(self, point, rel, relPoint, x, y)
					if spacerBusy or point ~= "BOTTOMRIGHT" then return end
					if y == -STOCK and wantGeo() then
						spacerBusy = true
						self:SetPoint(point, rel, relPoint, x, -TALL)
						spacerBusy = false
						liveHead = TALL
					else
						liveHead = y == -TALL and TALL or STOCK
					end
					placeArt()
				end)
				-- The game's Minimize and Maximize write the nav bar's top-left again.
				for _, name in ipairs({ "Minimize", "Maximize" }) do
					if type(rawget(WM, name)) == "function" then
						hooksecurefunc(WM, name, function()
							if not geoOn then return end
							if InCombatLockdown() then pending = true return end
							if wantGeo() then placeNav() end
						end)
					end
				end
			end
			started = true
			api.RegisterCallback(ADDON, "OpenMap_StitchedChanged", function() if WM:IsShown() then lay() end end)
			-- The crumbs change as the player goes deeper (a new pooled button) or
			-- back up (crumbs dropped; NavBar_CheckLength ends every change).
			local function navChanged(nav)
				if not (dressed and nav == rawget(WM, "NavBar")) then return end
				if InCombatLockdown() then
					pending = true
					lines() -- ours only: the underline follows the last crumb already dressed
				else
					crumbs()
				end
			end
			if type(NavBar_AddButton) == "function" then hooksecurefunc("NavBar_AddButton", navChanged) end
			if type(NavBar_CheckLength) == "function" then hooksecurefunc("NavBar_CheckLength", navChanged) end
			-- The quest list rebuilt (its zone headings handed out of their pools again).
			if type(QuestLogQuests_Update) == "function" then
				hooksecurefunc("QuestLogQuests_Update", function()
					if not dressed then return end
					if InCombatLockdown() then
						pending = true
					else
						questHeaders()
						questRows()
					end
				end)
			end
			if Menu and Menu.ModifyMenu then
				for _, tag in ipairs(MENUS) do
					Menu.ModifyMenu(tag, function(_, root) root:AddMenuAcquiredCallback(menuLook) end)
				end
			end
			Polestar.RegisterEvent("PLAYER_REGEN_ENABLED", function()
				if pendingRestore then
					pendingRestore = false
					if not wantGeo() then restoreGeometry() end
				end
				if pending then lay() end
			end)
			-- Into a battleground or arena: every anchor given back (the game lays
			-- the window there); out of one: ours again.
			Polestar.RegisterEvent("PLAYER_ENTERING_WORLD", function()
				if not (started and ns.Enabled("map")) then return end
				if inPvP() then restoreGeometry() elseif not geoOn then lay() end
			end)
			Polestar.RegisterEvent("ZONE_CHANGED_NEW_AREA", function() if back and dressed then zoneLine() end end)
			Polestar.RegisterEvent("QUEST_LOG_UPDATE", function() if back and dressed then questCount() end end)
			Theme.OnChanged(function() if back and dressed then paint() end end)
			-- Polestar's coordinates switched: OpenMap's faded or given back.
			if Polestar.On then
				Polestar.On("SETTING_CHANGED", function(path)
					if dressed and (path == "maps.coords" or path == "maps" or path == "") then coords() end
				end)
			end
			lay()
		end,
		Apply = function()
			if ns.Enabled("map") then
				lay()
			else
				undress()
				restoreGeometry()
			end
		end,
		Show = function() ns.Say("map: OpenMap's map is in use; the map key opens it.") end,
	}
end)
