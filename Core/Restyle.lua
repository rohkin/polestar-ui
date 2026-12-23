-- Art of ours on a stock frame: NineSlice fading, hairlines, ground, a game
-- menu in our look, and the model well's backdrop.

local ADDON, ns = ...

-- The in-place restyle kit (Tooltips.lua, Chat.lua): art of ours on a stock
-- frame, made and painted through widget calls only, never a key written on
-- it (docs/CLIENT.md, rule 15).
-- The NineSlice pieces (nineSliceSetup in NineSlice.lua) keyed on `holder`, at alpha `a`.
local NINE = { "TopLeftCorner", "TopRightCorner", "BottomLeftCorner", "BottomRightCorner", "TopEdge", "BottomEdge", "LeftEdge", "RightEdge", "Center" }
function ns.FadeNine(holder, a)
	for _, k in ipairs(NINE) do
		local p = holder[k]
		if p then p:SetAlpha(a) end
	end
end

-- Four hairlines round region `rel` (top, bottom, left, right): white
-- textures on frame `f`, or what `make()` returns (the caller's own, in another layer).
local EDGES = { { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" }, { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }
function ns.Hairlines(f, rel, make)
	local e = {}
	for i, p in ipairs(EDGES) do
		local t = make and make()
		if not t then
			t = f:CreateTexture(nil, "BORDER", nil, 7)
			t:SetTexture(Polestar.Theme.Media("white"))
		end
		t:SetPoint(p[1], rel, p[1], 0, 0)
		t:SetPoint(p[2], rel, p[2], 0, 0)
		e[i] = ns.Crisp(t)
	end
	e.rel = rel
	return e
end

-- Shows (or hides) hairlines `e` in r, g, b, a, `n` (default 1) pixels of
-- their frame thick, laid as Theme.Border lays a window's: the first pixel
-- inside `rel`, the rest outward; the sides between the top and the bottom.
-- (Hairlines `e` not made by ns.Hairlines: sized only.)
function ns.PaintHairlines(e, on, r, g, b, a, n)
	local px = Polestar.Theme.Pixel(e[1]:GetParent())
	n = n or 1
	if not e.rel then ns.Crisp(e) end -- hairlines of the caller's (ns.Hairlines crisps its own)
	local rel = e.rel
	if rel and (e.px ~= px or e.n ~= n) then
		e.px, e.n = px, n
		local o = px * (n - 1)
		local top, bottom, left, right = e[1], e[2], e[3], e[4]
		top:ClearAllPoints(); top:SetPoint("TOPLEFT", rel, "TOPLEFT", -o, o); top:SetPoint("TOPRIGHT", rel, "TOPRIGHT", o, o)
		bottom:ClearAllPoints(); bottom:SetPoint("BOTTOMLEFT", rel, "BOTTOMLEFT", -o, -o); bottom:SetPoint("BOTTOMRIGHT", rel, "BOTTOMRIGHT", o, -o)
		left:ClearAllPoints(); left:SetPoint("TOPLEFT", top, "BOTTOMLEFT", 0, 0); left:SetPoint("BOTTOMLEFT", bottom, "TOPLEFT", 0, 0)
		right:ClearAllPoints(); right:SetPoint("TOPRIGHT", top, "BOTTOMRIGHT", 0, 0); right:SetPoint("BOTTOMRIGHT", bottom, "TOPRIGHT", 0, 0)
	end
	px = px * n
	for i, t in ipairs(e) do
		t:SetShown(on)
		t:SetVertexColor(r, g, b, a)
		if i <= 2 then t:SetHeight(px) else t:SetWidth(px) end
	end
end

-- Polestar's window ground on texture `fill`: bg at the HUD Frames look's
-- Background opacity (ns.HUD.GroundAlpha, HUD.lua loads after this file),
-- times `k` (0.85 for the tooltip look: 0.80 at the default 0.94).
function ns.PaintGround(fill, on, k)
	local r, g, b = Polestar.Theme.Color("bg")
	local H = ns.HUD
	fill:SetVertexColor(r, g, b, H.GroundAlpha(H.FRAMES) * (k or 1))
	fill:SetShown(on)
end

-- A game menu (Blizzard_Menu, pooled frames every menu shares) in our look;
-- call from a tag's root:AddMenuAcquiredCallback. The style's ground (a
-- compositor attachment, reset when the menu closes) is faded; ours is on a
-- frame of our own on the menu, under its items (they sit 20 levels up),
-- hidden with the menu so the next menu on that frame is the game's. Never
-- the menu's AttachTexture: its compositor lists and the shared texture
-- pool, written from our code, taint the menu code that walks them next
-- (closing one menu by opening another ran the session menu's generator
-- tainted: secret durations, s526; rule 15). `foot`: how far above the
-- menu's foot ours ends. `ns.MenuPiece(menu)`: a texture of ours on it.
local menuSkins = setmetatable({}, { __mode = "k" })
function ns.MenuLook(menu, foot)
	local s = menuSkins[menu]
	if not s then
		s = CreateFrame("Frame", nil, menu)
		s:SetAllPoints(menu)
		s:SetScript("OnHide", s.Hide) -- the menu closed: shown again only by a tagged menu
		s.fill = s:CreateTexture(nil, "BACKGROUND", nil, -8)
		s.fill:SetTexture(Polestar.Theme.Media("white"))
		s.fill:SetPoint("TOPLEFT", s, "TOPLEFT", 0, 0)
		s.edges = ns.Hairlines(s, s.fill)
		s.pieces, s.used = {}, 0
		menuSkins[menu] = s
	end
	for _, r in ipairs({ menu:GetRegions() }) do r:SetAlpha(0) end
	s:SetFrameLevel(menu:GetFrameLevel())
	s.fill:SetPoint("BOTTOMRIGHT", s, "BOTTOMRIGHT", 0, foot or 0)
	ns.PaintGround(s.fill, true)
	ns.HUD.PaintEdge(s.edges, true, ns.HUD.FRAMES) -- the HUD Frames look's edge
	for _, t in ipairs(s.pieces) do t:Hide(); t:ClearAllPoints() end
	s.used = 0
	s:Show()
end

function ns.MenuPiece(menu)
	local s = menuSkins[menu]
	if not (s and s:IsShown()) then return end
	s.used = s.used + 1
	local t = s.pieces[s.used]
	if not t then
		t = s:CreateTexture(nil, "ARTWORK", nil, 7)
		s.pieces[s.used] = t
	end
	t:Show()
	return t
end

-- The model well's backdrop (docs/DESIGN.md, "Model Well"): Polestar's glow
-- texture in `shade` at 60%, fading out towards the edges, no border.
function ns.ModelShade(holder, layer)
	local shade = Polestar.Widgets.Tex(holder, layer or "BACKGROUND", "glow")
	shade:SetAllPoints(holder)
	Polestar.Widgets.Painter(shade, function(t) local r, g, b = Polestar.Theme.Color("shade"); t:SetVertexColor(r, g, b, 0.6) end)
	return shade
end
