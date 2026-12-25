-- A wireframe of a screen layout preset (Layouts.lua): the setup's layout
-- cards (Setup.lua) and the settings' Layout tab preview (Settings.lua).
-- Drawn from the preset's own data (its Edit Mode entries, our places, the
-- unit frames' sizes), so it shows what "Use" writes: a screen rectangle and
-- a box per piece, toned by group, a piece shown only in fights (or on hover)
-- fainter, a hidden one left out. Pure arithmetic on a 16:9 screen at the
-- layouts' scale (UIParent 768 / SCALE high); built once per SetPreset, its
-- boxes kept for the next one. A readable sketch, not a pixel map: the pet,
-- stance and possess bars (some classes only), the tracked buff bars (empty
-- until set up), the tooltip's place and the raid frames outside the Healer
-- layout (they stand where the party does, which they replace) are left out.

local ADDON, ns = ...
if ns.tooOld then return end

local W, Theme = Polestar.Widgets, Polestar.Theme
local G = ns.LAYOUT_GEOMETRY
local SH = 768 / ns.LAYOUT_SCALE
local SW = SH * 16 / 9
-- Assumed, not laid out by Layouts.lua: the minimap's side at Size 100%, the stock cast bar's width.
local MINIMAP_SIZE, CAST_W = 198, 208

-- A point's place on a rect, as fractions of its width and height from the bottom left.
local POINTS = { TOPLEFT = { 0, 1 }, TOP = { 0.5, 1 }, TOPRIGHT = { 1, 1 }, LEFT = { 0, 0.5 }, CENTER = { 0.5, 0.5 },
	RIGHT = { 1, 0.5 }, BOTTOMLEFT = { 0, 0 }, BOTTOM = { 0.5, 0 }, BOTTOMRIGHT = { 1, 0 } }

-- The groups' tones (palette names): you and your target, the other unit frames and the group's,
-- the bars, chat and loot, the minimap and auras, the middle column (cooldowns, cast bar, resource).
local TONES = { you = "accent", units = "link", bars = "textMuted", chat = "skipped", map = "success", middle = "manual" }

-- Edit Mode names other frames anchor to -> our piece ids.
local FRAMES = { UIParent = "screen", MultiBarRight = "ActionBar:RightBar1", MultiBarLeft = "ActionBar:RightBar2",
	Minimap = "Minimap:", BuffFrame = "AuraFrame:BuffFrame" }

-- Action bars: a button 45 at Icon Size 100% (Edit Mode keeps it as (size - 50) / 10), padding 2.
local BUTTON = 45
local function barSize(s)
	local n, rows = s.NumIcons or 12, s.NumRows or 1
	local cols = math.ceil(n / rows)
	local k = (50 + 10 * (s.IconSize or 5)) / 100
	local pad = s.IconPadding or 2
	local w, h = cols * BUTTON * k + (cols - 1) * pad, rows * BUTTON * k + (rows - 1) * pad
	if s.Orientation == 1 then return h, w end
	return w, h
end

-- Edit Mode systems drawn (system:index -> size, tone, label?), UI units at the layouts' scale. The
-- heights are the ones Layouts.lua's comments measured in game; the widths a few icons' worth.
local SYSTEMS = {
	["ActionBar:MainBar"] = { bar = true, tone = "bars", label = "Bars" },
	["ActionBar:Bar2"] = { bar = true, tone = "bars" },
	["ActionBar:Bar3"] = { bar = true, tone = "bars" },
	["ActionBar:RightBar1"] = { bar = true, tone = "bars" },
	["ActionBar:RightBar2"] = { bar = true, tone = "bars" },
	["ActionBar:ExtraBar1"] = { bar = true, tone = "bars" },
	["ActionBar:ExtraBar2"] = { bar = true, tone = "bars" },
	["ActionBar:ExtraBar3"] = { bar = true, tone = "bars" },
	["PersonalResourceDisplay:"] = { 160, 15, tone = "middle" },
	["CooldownViewer:Essential"] = { 360, 50, tone = "middle" },
	["CooldownViewer:Utility"] = { 240, 30, tone = "middle" },
	["CooldownViewer:BuffIcon"] = { 300, 40, tone = "middle" },
	["SwingTimer:MainHand"] = { 200, 15, tone = "middle" },
	["SwingTimer:OffHand"] = { 200, 15, tone = "middle" },
	["SwingTimer:Ranged"] = { 200, 15, tone = "middle" },
	-- Hidden until pointed at while "on hover only" is on (Fader.lua).
	["MicroMenu:"] = { 250, 28, tone = "bars", hover = true },
	["Bags:"] = { 170, 28, tone = "bars", hover = true },
	["StatusTrackingBar:StatusTrackingBar1"] = { 900, 10, tone = "bars" },
	["StatusTrackingBar:StatusTrackingBar2"] = { 900, 10, tone = "bars", dim = true },
	["AuraFrame:BuffFrame"] = { 340, 72, tone = "map" },
	["AuraFrame:DebuffFrame"] = { 340, 40, tone = "map" },
	-- The game's raid-style party (Healer: a row of 5) and the raid at its least frame size: 8 groups
	-- of 5 frames 72 x 36 side by side (Layouts.lua: 576 wide, its foot 192 under its top).
	["UnitFrame:Party"] = { 500, 50, tone = "units", dim = true },
	["UnitFrame:Raid"] = { 576, 192, tone = "units", dim = true },
}

-- Our pieces (Layouts.lua places) -> unit group (its size: the preset's, else UNIT_SIZE), tone, label.
local UNITS = {
	PolestarUIPlayerFrame = { "player", "you", "You" }, PolestarUITargetFrame = { "target", "you", "Target" },
	PolestarUITargetToT = { "targettarget", "units" }, PolestarUIFocusFrame = { "focus", "units", "Focus" },
	PolestarUIFocusToT = { "focustarget", "units" }, PolestarUIPetFrame = { "pet", "units" },
}

local function rectAt(rel, relPoint, point, x, y, w, h)
	local a, b = POINTS[relPoint] or POINTS.CENTER, POINTS[point] or POINTS.CENTER
	local ax, ay = rel[1] + a[1] * rel[3] + x, rel[2] + a[2] * rel[4] + y
	return { ax - b[1] * w, ay - b[2] * h, w, h }
end

-- A setting's value as the preset is written (a function picks it then: Minimal's swing timers).
local function value(v)
	if type(v) == "function" then return v() end
	return v
end

-- Preset `key`'s pieces: { x, y, w, h, tone, dim, label, id } (x, y the bottom left, UI units at the
-- layouts' scale on a 16:9 screen SW x SH), in drawing order. nil for an unknown key.
function ns.LayoutPieces(key)
	local p = ns.LayoutPreset(key)
	if not p then return nil end
	-- The entries piled up as Edit Mode keeps them: the last place given stands, settings add up.
	local order, state = {}, {}
	for _, e in ipairs(p.systems) do
		local id = e[1] .. ":" .. (e[2] or "")
		local s = state[id]
		if not s then
			s = { settings = {} }
			state[id] = s
			order[#order + 1] = id
		end
		if e[3] then s.anchor = { e[3], e[4], e[5], e[6], e[7] } end
		for k, v in pairs(e[8] or {}) do s.settings[k] = value(v) end
	end
	local partyRaidStyle = state["UnitFrame:Party"] and state["UnitFrame:Party"].settings.UseRaidStylePartyFrames == 1
	local hoverOnly = ns.Fader and ns.Fader.HoverOnly and ns.Fader.HoverOnly()
	local rects, out = { screen = { 0, 0, SW, SH } }, {}
	local function add(id, r, tone, dim, label)
		rects[id] = r
		out[#out + 1] = { r[1], r[2], r[3], r[4], tone = tone, dim = dim or false, label = label, id = id }
	end
	local resolve
	-- A system's rect (placing what it hangs on first); nil: not drawn.
	function resolve(id)
		if rects[id] ~= nil then return rects[id] or nil end
		rects[id] = false
		local s, d = state[id], SYSTEMS[id]
		if not s then return nil end
		local st = s.settings
		if id == "ChatFrame:" and s.anchor then
			-- Edit Mode keeps the chat's box on screen, EDGE in, whatever its offset says.
			local h = st.HeightHundreds and (st.HeightHundreds * 100 + (st.HeightTensAndOnes or 0)) or G.CHAT[2]
			add(id, { math.max(s.anchor[4], G.CHAT[3]), s.anchor[5], G.CHAT[1], h }, "chat", false, "Chat")
			return rects[id]
		end
		if id == "Minimap:" and s.anchor then
			-- The cluster's corner, the map MINIMAP_RIGHT in from its right and its top MINIMAP_TOP down.
			local m = MINIMAP_SIZE
			add(id, { SW + s.anchor[4] - G.MINIMAP_RIGHT - m, SH + s.anchor[5] - G.MINIMAP_TOP - m, m, m }, "map", false, "Map")
			return rects[id]
		end
		if not (d and s.anchor) then return nil end
		if id == "UnitFrame:Party" or id == "UnitFrame:Raid" then
			if not partyRaidStyle then return nil end
		end
		local vis = st.VisibleSetting or st.Visibility
		if vis == "Hidden" then return nil end
		local w, h = d[1], d[2]
		if d.bar then w, h = barSize(st) end
		if id == "UnitFrame:Party" and st.UseHorizontalGroups ~= 1 then w, h = h, w end
		local a = s.anchor
		local relId = FRAMES[a[2]]
		local rel = relId and (relId == "screen" and rects.screen or resolve(relId))
		if not rel then return nil end
		local dim = d.dim or vis == "InCombat" or (d.hover and hoverOnly) or false
		add(id, rectAt(rel, a[3], a[1], a[4], a[5], w, h), d.tone, dim, d.label)
		return rects[id]
	end
	for _, id in ipairs(order) do
		if id == "CastBar:" then
			-- Ours (20 high, the stock bar's width) hangs from the stock bar's top, 5.5 over its centre,
			-- both scaled by Bar Size (Edit Mode keeps it as (size - 100) / 10).
			local s = state[id]
			if s.anchor then
				local k = (100 + 10 * (s.settings.BarSize or 0)) / 100
				local w, h = CAST_W * k, 20 * k
				local c = rectAt(rects.screen, s.anchor[3], "CENTER", s.anchor[4], s.anchor[5], 0, 0)
				add(id, { c[1] - w / 2, c[2] + 5.5 * k - h, w, h }, "middle", false)
			end
		else
			resolve(id)
		end
	end
	-- Our own pieces, by their centres or edges off the screen's.
	local function place(name, w, h, tone, dim, label)
		local v = p.places[name]
		if v then add(name, rectAt(rects.screen, v[2], v[1], v[3], v[4], w, h), tone, dim, label) end
	end
	-- The loot window mirrors the chat at the bottom right (the damage meter swaps in over it in fights).
	local c = G.CHAT
	add("loot", { SW - c[3] - c[1], c[4], c[1], c[2] }, "chat", false, "Loot")
	place("PolestarUILootFeed", G.FEED[1], G.FEED[2], "chat", true)
	place("PolestarUIBossFrames", G.BOSS[1], G.BOSS[2], "units", true)
	if not partyRaidStyle then place("PolestarUIPartyFrames", G.PARTY[1], G.PARTY[2], "units", true) end
	for _, name in ipairs({ "PolestarUIPetFrame", "PolestarUIFocusFrame", "PolestarUIFocusToT", "PolestarUITargetToT",
		"PolestarUIPlayerFrame", "PolestarUITargetFrame" }) do
		local u = UNITS[name]
		local size = p.sizes[u[1]] or G.UNIT_SIZE[u[1]]
		place(name, size[1], size[2], u[2], false, u[3])
	end
	return out
end

-- One box: a fill, a 1-pixel edge (CLIENT.md rule 21) and a label for when it fits.
local function newBox(f)
	local b = CreateFrame("Frame", nil, f)
	b.Fill = b:CreateTexture(nil, "BACKGROUND")
	b.Fill:SetTexture(Theme.Media("white"))
	b.Fill:SetAllPoints(b)
	b.Label = W.Text(b, "caption", "text")
	W.Uncolor(b.Label) -- coloured with its box (draw, which theme changes run again)
	b.Label:SetPoint("CENTER", b, "CENTER", 0, 0)
	b.Label:SetJustifyH("CENTER")
	return b
end

local function paintBox(b, tone, fillA, edgeA, labelAlpha)
	local r, g, bl, a = Theme.Color(tone)
	a = a or 1
	b.Fill:SetVertexColor(r, g, bl, a * fillA)
	ns.Crisp(Theme.Border(b, r, g, bl, a * edgeA))
	if labelAlpha then
		b.Label:SetTextColor(r, g, bl, labelAlpha)
	end
end

-- The boxes' levels over the screen, later pieces on top. Frame levels are absolute: set while the
-- frame stood elsewhere (Polestar's page lays its preview out in one place, then moves the host into
-- its Preview panel, over an opaque ground), they would stay under that ground. Again on every show.
local function restack(f)
	f.Screen:SetFrameLevel(f:GetFrameLevel() + 1)
	local base = f.Screen:GetFrameLevel()
	for i, box in ipairs(f.psBoxes) do box:SetFrameLevel(base + i) end
end

-- The frame's boxes for its preset (ns.LayoutPieces), fitted to its size, the screen centred.
local function draw(f)
	local fw, fh = f:GetWidth() or 0, f:GetHeight() or 0
	local k = math.min(fw / SW, fh / SH)
	if k <= 0 then return end
	local ox, oy = (fw - SW * k) / 2, (fh - SH * k) / 2
	local screen = f.Screen
	screen:ClearAllPoints()
	screen:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", ox, oy)
	screen:SetSize(SW * k, SH * k)
	local r, g, b, a = Theme.Color("inputBg")
	screen.Fill:SetVertexColor(r, g, b, a or 1)
	ns.Crisp(Theme.Border(screen, Theme.Color("border")))
	local pieces = f.psKey and ns.LayoutPieces(f.psKey) or {}
	f.psPieces = pieces
	for i, pc in ipairs(pieces) do
		local box = f.psBoxes[i] or newBox(screen)
		f.psBoxes[i] = box
		box:ClearAllPoints()
		box:SetPoint("BOTTOMLEFT", screen, "BOTTOMLEFT", pc[1] * k, pc[2] * k)
		local w, h = math.max(1, pc[3] * k), math.max(1, pc[4] * k)
		box:SetSize(w, h)
		local label = pc.label
		box.Label:SetText(label or "")
		local fits = label and (box.Label:GetStringWidth() or 0) <= w - 4 and h >= 13
		box.Label:SetShown(fits and true or false)
		paintBox(box, TONES[pc.tone] or "text", pc.dim and 0.12 or 0.3, pc.dim and 0.45 or 0.9, fits and (pc.dim and 0.6 or 1) or nil)
		box.psPiece = pc
		box:Show()
	end
	for i = #pieces + 1, #f.psBoxes do f.psBoxes[i]:Hide() end
	restack(f)
end

-- A w x h frame (resized later as any frame) drawing one preset: f:SetPreset(key) draws `key`'s,
-- f:Redraw() again at the frame's size now. Theme changes repaint it.
function ns.LayoutWireframe(parent, w, h)
	local f = CreateFrame("Frame", nil, parent)
	f:SetSize(w or 190, h or 107)
	f.Screen = CreateFrame("Frame", nil, f)
	f.Screen.Fill = f.Screen:CreateTexture(nil, "BACKGROUND")
	f.Screen.Fill:SetTexture(Theme.Media("white"))
	f.Screen.Fill:SetAllPoints(f.Screen)
	f.psBoxes = {}
	function f:SetPreset(key)
		self.psKey = key
		draw(self)
	end
	function f:Redraw() draw(self) end
	W.Painter(f, draw)
	f:HookScript("OnShow", restack)
	return f
end
