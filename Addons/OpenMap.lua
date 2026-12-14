-- OpenMap (OpenMapAPI 6) stitches the world into one map on the game's own
-- WorldMapFrame, which it places and sizes itself (its title bar moves it,
-- its corner grips size it). Ours could not show it (a second canvas), so
-- beside OpenMap our map module takes none of its doors (M, L and the micro
-- button are the game's, so OpenMap's) and lays Polestar's look over that
-- map instead (docs/addons.md, "OpenMap"), as rule 15 allows a stock frame
-- (docs/CLIENT.md): the stock art faded with SetAlpha (alphas kept in a weak
-- table, given back when switched off); under the map, a frame of ours with
-- Polestar's ground, edge, shadow and head (band, rim, title). The map's
-- buttons (close, full screen, the quest log toggles, the filter and its
-- reset badge, the pin, the floor dropdown, the breadcrumbs and their
-- arrows) keep their clicks, menus and tooltips: their art is faded and
-- textures of ours drawn on them (rule 15; kept in weak tables), the hover
-- in their HIGHLIGHT layer, which the client shows by itself, so no script
-- or hook of ours is on any of them (DaylightUI's notes: a script on a piece
-- inside the map runs within the game's own opening of it and tainted the
-- quest pins). Their menus take the menu look by tag (ns.MenuLook). Ours
-- takes no mouse: OpenMap's title bar and grips work as they do. Never a
-- show, hide, place, scale, parent or script of WorldMapFrame or its parts,
-- no key written on them, no secure frame of ours on them (rules 8, 10, 14).
-- Out of combat only: at login, on OpenMap's callbacks (opened, stitched) and
-- on a new breadcrumb (post-hook on NavBar_AddButton), queued in combat.
-- Not done (docs/addons.md says why): DaylightUI's slim top row (it
-- re-anchors the canvas and the nav bar) and the quest log panel's restyle.
local ADDON, ns = ...

ns.AfterLogin(function()
	local api, map, WM = OpenMapAPI, ns.modules.map, WorldMapFrame
	if not (map and type(api) == "table" and (tonumber(api.version) or 0) >= 6 and api.RegisterCallback
		and WM and WM.BorderFrame and WM.ScrollContainer) then return end

	local W, H, Theme = Polestar.Widgets, ns.HUD, Polestar.Theme
	local B = WM.BorderFrame
	local weak = { __mode = "k" }
	local alpha = setmetatable({}, weak) -- a stock region -> its own alpha
	local emptied = setmetatable({}, weak) -- a stock texture whose alpha the game writes -> its file
	local deaf = setmetatable({}, weak) -- a stock button whose mouse we took
	local mine = setmetatable({}, weak) -- our textures on stock buttons (never faded as theirs)
	local tinted = setmetatable({}, weak) -- our texture -> its palette name ("wash:<name>": a wash)
	local parts = setmetatable({}, weak) -- a stock button -> our textures on it
	local texts = setmetatable({}, weak) -- a stock breadcrumb's text -> its own r, g, b, a
	local back, pending, dressed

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
	-- A texture whose alpha the game writes on hover (the breadcrumb arrow's square): emptied, its file kept.
	local function empty(t)
		if type(t) ~= "table" or emptied[t] then return end
		emptied[t] = t:GetTexture() or false
		t:SetTexture(nil)
	end

	-- Colours of ours are set from the palette here, never through W.Color: a
	-- full repaint while the map is closed would hook the hidden map's OnShow.
	local function tint(t, name)
		if name then tinted[t] = name else name = tinted[t] end
		local wash = name:match("^wash:(.+)")
		if wash then t:SetVertexColor(Theme.Wash(wash)) else t:SetVertexColor(Theme.Color(name)) end
	end
	local function tex(parent, layer, media, name, sub)
		local t = parent:CreateTexture(nil, layer, nil, sub)
		t:SetTexture(Theme.Media(media or "white"))
		mine[t] = true
		tint(t, name)
		return t
	end
	local function edges(p)
		ns.PaintHairlines(p.edges, true, Theme.Wash("box"))
	end

	-- A stock button in Polestar's look: its art faded (o.keep: regions left
	-- the game's; font strings are always kept), and on it, once: o.box, a
	-- control's ground and edge (o.inset in from its edges); the glyph `icon`
	-- (o.size, o.color, o.right: at its right end, a dropdown's chevron); in
	-- its HIGHLIGHT layer a hover wash and the glyph lit.
	local function dress(b, icon, o)
		if type(b) ~= "table" or (b.IsForbidden and b:IsForbidden()) then return end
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
			local n = o.inset or 0
			local function inset(t)
				t:SetPoint("TOPLEFT", b, "TOPLEFT", n, -n)
				t:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -n, n)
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
			p.wash = inset(tex(b, "HIGHLIGHT", "white", "wash:hover"))
			if icon then
				local size = o.size or 16
				for i, layer in ipairs({ "ARTWORK", "HIGHLIGHT" }) do
					local g = tex(b, layer, Theme.Icon(icon), i == 1 and (o.color or "icon") or "iconHover", 7)
					g:SetSize(size, size)
					if o.right then g:SetPoint("RIGHT", b, "RIGHT", -8, 0) else g:SetPoint("CENTER", b, "CENTER", 0, 0) end
					p[#p + 1] = g
				end
			end
			parts[b] = p
		end
		for _, t in pairs(p) do if t.Show then t:Show() end end
		if p.edges then for _, e in ipairs(p.edges) do e:Show() end end
	end

	-- A breadcrumb: its state art, separator arrows and selection faded, a
	-- chevron of ours as its separator, the hover wash; its text in
	-- Polestar's face and text colour (the game's kept to give back); its
	-- list arrow (a dropdown) a chevron of ours, the square the game shows
	-- on hover emptied (the game writes its alpha).
	local function crumb(b)
		if type(b) ~= "table" or (b.IsForbidden and b:IsForbidden()) then return end
		for _, get in ipairs(STATES) do if b[get] then fade(b[get](b)) end end
		for _, k in ipairs({ "arrowUp", "arrowDown", "selected" }) do fade(rawget(b, k)) end
		local p = parts[b]
		if not p then
			p = { wash = tex(b, "HIGHLIGHT", "white", "wash:hover") }
			p.wash:SetAllPoints(b)
			p.sep = tex(b, "ARTWORK", Theme.Icon("chevron-right"), "icon", 7)
			p.sep:SetSize(10, 10)
			p.sep:SetPoint("LEFT", b, "RIGHT", 2, 0)
			parts[b] = p
		end
		p.wash:Show()
		p.sep:Show()
		local fs = rawget(b, "text")
		if fs and fs.GetTextColor then
			if not texts[fs] then texts[fs] = { fs:GetTextColor() } end
			H.Face(fs, "body", true)
			fs:SetTextColor(Theme.Color("text"))
		end
		local arrow = rawget(b, "MenuArrowButton")
		if arrow then
			empty(rawget(arrow, "NormalTexture"))
			empty(rawget(arrow, "PushedTexture"))
			dress(arrow, "chevron-down", { size = 10 })
		end
	end
	local function crumbs()
		local nav = rawget(WM, "NavBar")
		if not nav then return end
		for _, b in ipairs(rawget(nav, "navList") or {}) do crumb(b) end
		crumb(rawget(nav, "overflowButton"))
	end

	local function build()
		back = CreateFrame("Frame", nil, WM)
		back:SetAllPoints(WM)
		back:SetFrameLevel(WM:GetFrameLevel()) -- under the canvas, the nav bar and OpenMap's chrome
		back.ground = H.Ground(back)
		-- The head: the strip over the canvas (the title row and the nav bar).
		local strip = back:CreateTexture()
		strip:SetPoint("TOPRIGHT", WM, "TOPRIGHT", 0, 0)
		strip:SetPoint("BOTTOMLEFT", WM.ScrollContainer, "TOPLEFT", -2, 0)
		strip:Hide()
		back.head = H.Head(back, strip)
		back.Title = W.Text(back, "title")
		W.Uncolor(back.Title)
		back.Title:SetPoint("TOPLEFT", WM, "TOPLEFT", 12, -5)
		back.Zone = W.Text(back, "note")
		W.Uncolor(back.Zone)
		back.Zone:SetPoint("LEFT", back.Title, "RIGHT", 8, 0)
		back.Title:SetText("World Map")
		-- The nav bar's box (DaylightUI's input look): ground and edge of ours round it, under its crumbs.
		local nav = rawget(WM, "NavBar")
		if nav then
			back.nav = back:CreateTexture(nil, "BACKGROUND", nil, 1)
			back.nav:SetTexture(Theme.Media("white"))
			back.nav:SetAllPoints(nav)
			back.navEdges = ns.Hairlines(back, back.nav)
		end
	end
	local function paint()
		H.PaintGround(back.ground, H.GroundAlpha())
		H.PaintHead(back.head, true)
		back.Title:SetTextColor(Theme.Color("text"))
		back.Zone:SetTextColor(Theme.Color("textDim"))
		if back.nav then
			local r, g, b = Theme.Color("control")
			back.nav:SetVertexColor(r, g, b, 0.85)
			ns.PaintHairlines(back.navEdges, true, Theme.Wash("box"))
		end
		for t in pairs(tinted) do tint(t) end
		for _, p in pairs(parts) do if p.edges then edges(p) end end
		for fs in pairs(texts) do fs:SetTextColor(Theme.Color("text")) end
	end

	-- The quest log toggles: the map's own (SidePanelToggle) and OpenMap's copy
	-- of it on the full-screen map (same template), found as WorldMapFrame's
	-- children holding both buttons.
	local function toggles()
		for _, c in ipairs({ WM:GetChildren() }) do
			local open, close = rawget(c, "OpenButton"), rawget(c, "CloseButton")
			if open and close then
				dress(open, "chevron-right", { box = true, inset = 5, size = 12 })
				dress(close, "chevron-left", { box = true, inset = 5, size = 12 })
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
			dress(filter, "sliders", { box = true, inset = 4 })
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
		back.Zone:SetText(GetZoneText() or "")
		paint()
		back:Show()
	end
	-- Everything given back: the alphas, the emptied art, the mouse, the crumbs' text; ours hidden.
	local function undress()
		dressed = false
		for r, a in pairs(alpha) do r:SetAlpha(a) end
		wipe(alpha)
		for t, file in pairs(emptied) do if file then t:SetTexture(file) end end
		wipe(emptied)
		for b in pairs(deaf) do b:EnableMouse(true) end
		wipe(deaf)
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
	-- breadcrumb's list, which the game tags as the minimap's battlefield menu).
	local MENUS = { "MENU_WORLD_MAP_FLOOR_NAV", "MENU_WORLD_MAP_TRACKING", "MENU_MINIMAP_BATTLEFIELD" }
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
					if back then back:Hide() end
				elseif WM:IsShown() then
					lay()
				end
			end)
			api.RegisterCallback(ADDON, "OpenMap_StitchedChanged", function() if WM:IsShown() then lay() end end)
			-- A breadcrumb the game adds as the player goes deeper (a new pooled button).
			if type(NavBar_AddButton) == "function" then
				hooksecurefunc("NavBar_AddButton", function(nav)
					if not (dressed and nav == rawget(WM, "NavBar")) then return end
					if InCombatLockdown() then pending = true else crumbs() end
				end)
			end
			if Menu and Menu.ModifyMenu then
				for _, tag in ipairs(MENUS) do
					Menu.ModifyMenu(tag, function(_, root) root:AddMenuAcquiredCallback(menuLook) end)
				end
			end
			Polestar.RegisterEvent("PLAYER_REGEN_ENABLED", function() if pending then lay() end end)
			Polestar.RegisterEvent("ZONE_CHANGED_NEW_AREA", function() if back and back:IsVisible() then back.Zone:SetText(GetZoneText() or "") end end)
			Theme.OnChanged(function() if back and dressed then paint() end end)
			lay()
		end,
		Apply = function()
			if ns.Enabled("map") then lay() else undress() end
		end,
		Show = function() ns.Say("map: OpenMap's map is in use; the map key opens it.") end,
	}
end)
