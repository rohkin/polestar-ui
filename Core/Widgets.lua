-- Widgets and small helpers every window shares: crisp edges, icon and item
-- wells, item grid, names and their fonts, secret-safe values, coins, fields,
-- steppers, dialogs with a body of ours.

local ADDON, ns = ...

-- A texture for a game icon (item, currency, spell), cropped of the border
-- the client bakes into its icons, as Polestar's own icons are.
-- Our 1-physical-pixel edges off the pixel grid: snapped, the client rounds an
-- edge's two sides each its own way at a fractional scale and drops it (whole
-- sides of a border vanished; docs/CLIENT.md, rule 21). Each argument a texture
-- or a list of them (a Theme.Border or ns.Hairlines set), nils skipped; set
-- once, it stays with the texture. -> the first argument.
local function crisp(t)
	if t.SetSnapToPixelGrid then t:SetSnapToPixelGrid(false) end
	if t.SetTexelSnappingBias then t:SetTexelSnappingBias(0) end
end
function ns.Crisp(...)
	for i = 1, select("#", ...) do
		local v = select(i, ...)
		if type(v) == "table" and not v.GetObjectType then
			for _, t in ipairs(v) do crisp(t) end
		elseif v then
			crisp(v)
		end
	end
	return (...)
end

function ns.GameIcon(parent, layer)
	local t = parent:CreateTexture(nil, layer or "ARTWORK")
	t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	return t
end

-- A game value the client may hand over secret in combat (docs/CLIENT.md, rule 3): nil when it is.
function ns.Clean(v)
	if v == nil or (issecretvalue and issecretvalue(v)) then return nil end
	return v
end

-- A class name (or any text) in its class colour, lifted to stay legible on the ground (Theme.Legible); plain when `token` is no class or secret.
function ns.ClassText(token, text)
	local c = ns.Clean(token) and RAID_CLASS_COLORS and RAID_CLASS_COLORS[token]
	if not c then return text end
	local r, g, b = Polestar.Theme.Legible(c.r, c.g, c.b)
	return ("|cff%02x%02x%02x%s|r"):format(r * 255 + 0.5, g * 255 + 0.5, b * 255 + 0.5, text)
end

-- A number the client may hand over secret in combat (docs/CLIENT.md, rule 3): 0 when it is.
function ns.Num(v)
	if v == nil or (issecretvalue and issecretvalue(v)) then return 0 end
	return v
end

-- One cell of the client's grid: the smallest step between positions,
-- ignoring the few units the client nudges a node off it (steps under a
-- quarter of the largest).
function ns.GridCell(v)
	table.sort(v)
	local big, s = 0, nil
	for i = 2, #v do big = math.max(big, v[i] - v[i - 1]) end
	for i = 2, #v do
		local d = v[i] - v[i - 1]
		if d >= big / 4 and d > 0 and (not s or d < s) then s = d end
	end
	return s or 1
end

-- An inset well holding a game icon, in the Polestar look: returns the well and
-- its icon (also well.Icon). `kind` is its frame type, "Frame" when not given;
-- `template` and `name`, a template it inherits and its global name.
-- A well's border is one physical pixel at the scale it was laid at
-- (Theme.Border, through PixelUtil); a window's scale can change under it (the
-- Menu scale, the UI scale, the display) with no repaint of the well, and an
-- edge left under a pixel at the new scale loses sides to the client's
-- rounding. Each well's border is laid again then, once a scale has changed.
local wells = setmetatable({}, { __mode = "k" })
local function relayWells()
	local T = Polestar.Theme
	for w in pairs(wells) do
		local e = w.psBorder
		if e and e.px ~= T.Pixel(w) then
			local shown = e[1]:IsShown()
			local r, g, b, a = e[1]:GetVertexColor()
			ns.Crisp(T.Border(w, r, g, b, a, nil, w.psBorderSize))
			if not shown then for i = 1, 4 do e[i]:Hide() end end
		end
	end
end
local function watchScale()
	-- A frame later: after the shells' own listeners have set the new scale.
	local function later() C_Timer.After(0, relayWells) end
	local ev = CreateFrame("Frame")
	ev:RegisterEvent("UI_SCALE_CHANGED")
	ev:RegisterEvent("DISPLAY_SIZE_CHANGED")
	ev:SetScript("OnEvent", later)
	Polestar.On("SETTING_CHANGED", function(path)
		if path == "ui.menuScale" or path == "" or path == "ui" then later() end
	end)
	watchScale = nil
end

-- A well's border as last asked for (ns.WellBorder): `r` nil is the theme's
-- border wash, a string a palette colour (Theme.Color), else r, g, b, a as
-- given; read again from the palette each time it is laid.
local function layWellBorder(w)
	local q = w.psWellBorder
	if not q then return end
	local T = Polestar.Theme
	local r, g, b, a = q[1], q[2], q[3], q[4]
	if r == nil then
		r, g, b, a = T.Wash("border")
	elseif type(r) == "string" then
		local ca
		r, g, b, ca = T.Color(r)
		a = a or ca or 1
	end
	ns.Crisp(T.Border(w, r, g, b, a, q[5]))
end

-- Sets a well's border and keeps the request, laid again after every paint of
-- the well (its psAfterPaint): Theme.Border is drawn once, and a look's inset
-- painter run by a look switch hides it (Polestar's and Hearth's) or draws
-- its own over it, so the quality or selection border went until the window
-- next painted it. `r` nil: the theme's border wash; a string: a palette
-- colour (`a` its alpha, else the palette's, else 1); else r, g, b, a.
-- `layer` as Theme.Border's (only the first call on a frame makes the edges).
function ns.WellBorder(w, r, g, b, a, layer)
	local q = w.psWellBorder
	if not q then
		q = {}
		w.psWellBorder = q
		-- After the look's paint, which runs on every repaint of a skinned
		-- frame (a look switch, its first showing after one): one hook per
		-- frame, chained after a psAfterPaint it had.
		local own = rawget(w, "psAfterPaint")
		w.psAfterPaint = own and function(self) own(self); layWellBorder(self) end or layWellBorder
	end
	q[1], q[2], q[3], q[4], q[5] = r, g, b, a, layer
	layWellBorder(w)
end

function ns.ItemWell(parent, size, kind, template, name)
	local well = CreateFrame(kind or "Frame", name, parent, template)
	well:SetSize(size, size)
	Polestar.Theme.Skin(well, "inset")
	ns.WellBorder(well)
	local e = well.psBorder
	-- Under the border's edges (BORDER 0, theirs BORDER 7) and inside them: the
	-- client snaps a 1px edge and an icon to the pixel grid each its own way, so
	-- an icon drawn over the border covered a side of it, by each well's place
	-- on the grid (the Menu scale times the UI scale).
	local icon = ns.GameIcon(well, "BORDER")
	icon:SetPoint("TOPLEFT", e[3], "TOPRIGHT", 0, 0)
	icon:SetPoint("BOTTOMRIGHT", e[4], "BOTTOMLEFT", 0, 0)
	well.Icon = icon
	wells[well] = true
	if watchScale then watchScale() end
	return well, icon
end

-- The player's name (UnitName, UnitPVPName: `fn`) as last read out of combat:
-- in combat the client may hand our code a secret one, which tooltips and our
-- strings refuse (docs/CLIENT.md, rule 3). A nil is kept too.
local knownName = {}
function ns.PlayerText(fn)
	local v = fn("player")
	if not (issecretvalue and issecretvalue(v)) then knownName[fn] = v or false end
	return knownName[fn] or nil
end

-- A unit's name as the game shows it. On Forever a character has a surname:
-- UnitName's second value is it (no realm), and the game joins the two with
-- CHARACTERNAME_SURNAME_SEPARATOR (the Camelot NameUtil's
-- FormatUnitNameForDisplay, behind GetUnitName). The player's own name drops
-- it while C_PlayerInfo.ShouldDisplaySurname() is false, as the stock unit
-- frame does. Either part can be secret in combat (docs/CLIENT.md, rule 3):
-- never compared or joined in Lua then; a secret surname counts as present.
local function isSecret(v) return issecretvalue and issecretvalue(v) or false end
local function surnameOf(unit)
	local name, surname = UnitName(unit)
	if not isSecret(surname) and (surname == nil or surname == "") then return name, nil end
	if unit == "player" or (UnitIsUnit and ns.Clean(UnitIsUnit(unit, "player"))) then
		if RegionalUniqueNamesEnabled and RegionalUniqueNamesEnabled() and C_PlayerInfo and C_PlayerInfo.ShouldDisplaySurname and not C_PlayerInfo.ShouldDisplaySurname() then
			return name, nil
		end
	end
	return name, surname
end
local function separator()
	local c = Constants and Constants.CharacterNameSeparatorConsts
	return c and c.CHARACTERNAME_SURNAME_SEPARATOR or " "
end

-- The format and its args for SetFormattedText (takes secrets).
function ns.UnitNameText(unit)
	local name, surname = surnameOf(unit)
	if not isSecret(name) and name == nil then return "%s", "" end
	if not isSecret(surname) and surname == nil then return "%s", name end
	return "%s%s%s", name, separator(), surname
end

-- The joined name as one string; a secret part gives back a secret value (so
-- ns.Clean and ns.PlayerText treat the name as secret); nil for no name.
function ns.UnitFullName(unit)
	local name, surname = surnameOf(unit)
	if isSecret(name) or name == nil then return name end
	if isSecret(surname) then return surname end
	if surname == nil then return name end
	return name .. separator() .. surname
end

-- Player-written text (names, notes) in any script, without reading it: a
-- font family (CreateFontFamily) holds Polestar's face for Latin and the
-- client's own faces for Cyrillic, Hangul and Chinese, and the engine picks
-- one per glyph. Names are secret in combat and cannot be scanned
-- (docs/CLIENT.md, rule 3). One family per face, size and flags, made once.
local ALPHABETS = { "russian", "korean", "simplifiedchinese", "traditionalchinese" }
local families, familyCount, clientFaces = {}, 0, nil
function ns.FontFamily(path, size, flags)
	if not (CreateFontFamily and GameFontNormal and GameFontNormal.GetFontObjectForAlphabet) or not path then return nil end
	flags = flags or ""
	local key = path .. "|" .. size .. "|" .. flags
	if families[key] ~= nil then return families[key] or nil end
	if not clientFaces then
		clientFaces = {}
		for _, a in ipairs(ALPHABETS) do
			local ok, obj = pcall(GameFontNormal.GetFontObjectForAlphabet, GameFontNormal, a)
			clientFaces[a] = ok and obj and obj:GetFont() or nil
		end
	end
	local members = { { alphabet = "roman", file = path, height = size, flags = flags } }
	for _, a in ipairs(ALPHABETS) do
		members[#members + 1] = { alphabet = a, file = clientFaces[a] or path, height = size, flags = flags }
	end
	familyCount = familyCount + 1
	local ok, fam = pcall(CreateFontFamily, "PolestarUIFamily" .. familyCount, members)
	families[key] = ok and fam or false
	return families[key] or nil
end

-- Puts the font string on the family of its Polestar font and keeps it there:
-- every Polestar repaint (skin, font, text size, a CJK retext) ends in
-- fs:SetFont, and a post-hook moves it onto that font's family. Colour,
-- shadow and justification survive (SetFontObject would take the family's).
-- -> true, or false when the client has no font families (fs unchanged).
local named = setmetatable({}, { __mode = "k" })
local function onFamily(fs, path, size, flags)
	-- Polestar's own CJK font for a whole string (Theme.ScriptFont) is no Latin face: keep the family.
	local T = Polestar.Theme
	if path and (path == T.ScriptFont("\227\129\130") or path == T.ScriptFont("\234\176\128")) then path = nil end
	local fam = path and ns.FontFamily(path, size, flags) or named[fs]
	if not fam or fam == true then return end
	named[fs] = fam
	local r, g, b, a = fs:GetTextColor()
	local sr, sg, sb, sa = fs:GetShadowColor()
	local sx, sy = fs:GetShadowOffset()
	local jh, jv = fs:GetJustifyH(), fs:GetJustifyV()
	fs:SetFontObject(fam)
	fs:SetTextColor(r, g, b, a)
	if sr then fs:SetShadowColor(sr, sg, sb, sa) end
	if sx then fs:SetShadowOffset(sx, sy) end
	if jh then fs:SetJustifyH(jh) end
	if jv then fs:SetJustifyV(jv) end
end
function ns.NameFont(fs)
	if named[fs] then return true end
	local path, size, flags = fs:GetFont()
	if not ns.FontFamily(path, size, flags) then return false end
	named[fs] = true
	hooksecurefunc(fs, "SetFont", onFamily)
	onFamily(fs, path, size, flags)
	return true
end

-- A player name on a string made with W.Text in `role`: on the font family,
-- else (no families) the old scan, which reads the text and so only runs on
-- names that are never secret: a name past Latin-1 that Polestar's face may
-- not draw takes the game's font object; CJK is Polestar's own.
function ns.NameText(fs, role, text)
	text = text or ""
	if ns.NameFont(fs) then return fs:SetText(text) end
	local Theme = Polestar.Theme
	if text:find("[\196-\244]") and not Theme.ScriptFont(text) then
		fs:SetFontObject(GameFontHighlight)
		fs.psGameFace = true
	elseif fs.psGameFace then
		fs.psGameFace = nil
		Theme.Font(fs, role)
	end
	fs:SetText(text)
end

-- The sidebar's head in a game window (docs/DESIGN.md, "Subject Block"), in
-- place of Polestar's lockup: a 36px icon well on the band's title line, the
-- name in Title right of it, one Small textDim line under it. Returns
-- { icon, name, line }.
function ns.SubjectBlock(f)
	local W = Polestar.Widgets
	-- Reparented, not hidden: the shell re-shows its version line on every show.
	local holder = CreateFrame("Frame", nil, f)
	holder:Hide()
	for _, r in ipairs({ f.Emblem, f.Emblem.Glow, f.Emblem.Hot, f.Wordmark, f.Tagline, f.Status, f.Stage }) do r:SetParent(holder) end
	local well, icon = ns.ItemWell(f.Sidebar, 36)
	well:SetPoint("LEFT", f.Sidebar, "TOPLEFT", 24, -47)
	local name = W.Text(f.Sidebar, "title", "text")
	name:SetPoint("BOTTOMLEFT", f.Sidebar, "TOPLEFT", 24 + 36 + 12, -47)
	local line = W.Text(f.Sidebar, "small", "textDim")
	line:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 0, -6)
	-- To the sidebar's 24 edge; longer text ends in the client's ellipsis.
	for _, t in ipairs({ name, line }) do t:SetWidth(f.Sidebar:GetWidth() - (24 + 36 + 12) - 24) end
	return { icon = icon, name = name, line = line }
end

-- Paints an item well (ns.ItemWell) as the game shows the item: its icon, a
-- border in its raw quality colour from uncommon up (docs/DESIGN.md, "Slot
-- Tile"), the stack count at the bottom right when over 1, desaturated (sold
-- out, locked) or red (unusable). `it` nil empties the well.
function ns.PaintItem(w, it)
	local Theme = Polestar.Theme
	it = it or {}
	w.Icon:SetTexture(it.icon)
	w.Icon:SetDesaturated(it.desat and true or false)
	if it.unusable then w.Icon:SetVertexColor(Theme.Color("danger")) else w.Icon:SetVertexColor(1, 1, 1) end
	local r, g, b = ns.QualityRGB(it.quality)
	if r and it.quality >= 2 then ns.WellBorder(w, r, g, b, 1) else ns.WellBorder(w) end
	local n = it.count or 0
	if n > 1 and not w.psCount then
		w.psCount = ns.HUD.Text(w, "number", "text", "OVERLAY")
		w.psCount:SetPoint("BOTTOMRIGHT", w, "BOTTOMRIGHT", -3, 3)
	end
	if w.psCount then w.psCount:SetText(n > 1 and n or "") end
end

-- A grid of item wells (buttons, with the hover wash), `cols` to a row, `size`
-- square, `gap` apart. Returns the grid's frame, for the caller to anchor;
-- grid.Layout(n) shows the first n wells (made as needed, kept for reuse),
-- hides the rest, fits the frame's height and returns those n wells.
function ns.ItemGrid(parent, cols, size, gap)
	local g = CreateFrame("Frame", nil, parent)
	g:SetSize(cols * (size + gap) - gap, 1)
	local wells = {}
	-- Another shape (the Bank fitting the screen); the next Layout applies it.
	function g.Shape(c, s)
		cols, size = c, s
		g:SetWidth(cols * (size + gap) - gap)
	end
	function g.Layout(n)
		local shown = {}
		for i = 1, n do
			local w = wells[i]
			if not w then
				w = ns.ItemWell(g, size, "Button")
				Polestar.Widgets.Hover(w)
				wells[i] = w
			end
			local k = i - 1
			w:SetSize(size, size)
			w:ClearAllPoints()
			w:SetPoint("TOPLEFT", g, "TOPLEFT", (k % cols) * (size + gap), -math.floor(k / cols) * (size + gap))
			w:Show()
			shown[i] = w
		end
		for i = n + 1, #wells do wells[i]:Hide() end
		-- Never 0 high: a frame of size 0 has no rect (docs/CLIENT.md, rule 12).
		g:SetHeight(math.max(1, math.ceil(n / cols) * (size + gap) - gap))
		return shown
	end
	return g
end

-- A guide window's divider (one pixel, Theme.Wash("divider"), BORDER 6 under
-- the hairlines' 7), across `f` at `rel`'s foot (or top), repainted with the
-- theme: the Bags' and the Bank's plain heads, rows and footers.
function ns.Rule(f, rel, top)
	local Theme = Polestar.Theme
	local t = ns.Crisp(f:CreateTexture(nil, "BORDER", nil, 6))
	t:SetTexture(Theme.Media("white"))
	local edge = top and "TOP" or "BOTTOM"
	t:SetPoint("TOPLEFT", rel, edge .. "LEFT", 1, 0)
	t:SetPoint("TOPRIGHT", rel, edge .. "RIGHT", -1, 0)
	local function paint()
		t:SetHeight(Theme.Pixel(f))
		t:SetVertexColor(Theme.Wash("divider"))
	end
	paint()
	Theme.OnChanged(paint)
	return t
end

-- A money line: gold, silver and copper, each a number and the game's coin.
local COINS = { { 10000, "Interface\\MoneyFrame\\UI-GoldIcon" }, { 100, "Interface\\MoneyFrame\\UI-SilverIcon" }, { 1, "Interface\\MoneyFrame\\UI-CopperIcon" } }
local COIN = 12

function ns.Money(parent)
	local m = CreateFrame("Frame", nil, parent)
	m:SetHeight(COIN + 2)
	m.psParts = {}
	for i, c in ipairs(COINS) do
		local p = { text = Polestar.Widgets.Text(m, "number", "text"), coin = m:CreateTexture(nil, "ARTWORK") }
		p.coin:SetSize(COIN, COIN)
		p.coin:SetTexture(c[2])
		m.psParts[i] = p
	end
	return m
end

-- Writes `copper` into a money line as the game writes it (GetMoneyString:
-- units at zero left out, copper alone for none), in the `color` token (text
-- when not given). The line is as wide as what it shows: anchor it by either end.
function ns.SetMoney(m, copper, color)
	copper = math.floor(copper or 0)
	local x = 0
	for i, c in ipairs(COINS) do
		local p = m.psParts[i]
		local n = math.floor(copper / c[1])
		if i > 1 then n = n % 100 end
		local on = n > 0 or (i == #COINS and copper == 0)
		p.text:SetShown(on)
		p.coin:SetShown(on)
		if on then
			if x > 0 then x = x + 6 end
			p.text:SetText(n)
			Polestar.Widgets.Color(p.text, color or "text")
			p.text:ClearAllPoints()
			p.text:SetPoint("LEFT", m, "LEFT", x, 0)
			x = x + math.ceil(p.text:GetStringWidth()) + 2
			p.coin:ClearAllPoints()
			p.coin:SetPoint("LEFT", m, "LEFT", x, 0)
			x = x + COIN
		end
	end
	m:SetWidth(x)
end

-- Enables or disables a button as Polestar disables: faded to 45%. `why`,
-- when given, is the reason a disabled one shows in its tooltip (the client
-- sends a disabled button its mouse-overs only when asked). A Polestar switch
-- (W.Switch) dims itself on each Refresh: it is told through
-- W.SetDisabledWhen, and its reason is its own tooltip while off.
-- A primary button (W.Button's psPrimary) disabled wears the secondary look
-- while off (b.psDimPrimary): faded, dark text on the accent fill was
-- unreadable; enabled again, it is primary again. Both through
-- W.RepaintButton, so the skin and a theme change paint what it is now.
function ns.SetEnabled(b, on, why)
	if rawget(b, "Knob") then
		if b.psOwnTip == nil then
			b.psOwnTip = b.psTip or false
			b:SetMotionScriptsWhileDisabled(true)
			Polestar.Widgets.SetDisabledWhen(b, function() return b.psOff end)
		end
		b.psOff, b.psTip = not on, not on and why or b.psOwnTip or nil
		return b:Refresh()
	end
	b:SetEnabled(on and true or false)
	b:SetAlpha(on and 1 or 0.45)
	local dim = rawget(b, "psDimPrimary") and true or false
	if (rawget(b, "psPrimary") or dim) and dim == (on and true or false) then
		b.psDimPrimary = not on or nil
		b.psPrimary = on and true or nil
		Polestar.Widgets.RepaintButton(b)
	end
	b.psReason = not on and why or nil
	if not why or b.psReasonHooked then return end
	b.psReasonHooked = true
	b:SetMotionScriptsWhileDisabled(true)
	b:HookScript("OnEnter", function(self)
		if not self.psReason then return end
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText(self.psReason, 1, 1, 1, 1, true)
		GameTooltip:Show()
	end)
	b:HookScript("OnLeave", function(self) if GameTooltip:GetOwner() == self then GameTooltip:Hide() end end)
end

-- A pickup from a bag, bank or window slot: `fn(...)`, never while a spell
-- waits for its item. Then the click would apply the spell, forbidden to
-- addon code (docs/CLIENT.md, rule 4); a window that applies it does so from
-- its secure overlay. No combat block: container pickups are not protected.
function ns.Pickup(fn, ...)
	if not SpellIsTargeting() then return fn(...) end
end

-- A one-line text box in the Polestar look, `w` wide; Enter and Escape leave it.
function ns.TextField(parent, w, letters)
	local Theme, W = Polestar.Theme, Polestar.Widgets
	local e = CreateFrame("EditBox", nil, parent)
	e:SetSize(w, 30)
	e:SetAutoFocus(false)
	if letters then e:SetMaxLetters(letters) end
	e:SetTextInsets(10, 10, 0, 0)
	Theme.Font(e, "label")
	W.Color(e, "text")
	Theme.Skin(e, "editbox")
	e:SetScript("OnEditFocusGained", function(self) Theme.SetFocused(self, true) end)
	e:SetScript("OnEditFocusLost", function(self) Theme.SetFocused(self, false) end)
	e:SetScript("OnEscapePressed", e.ClearFocus)
	e:SetScript("OnEnterPressed", e.ClearFocus)
	return e
end

-- Coins as plain text for a label or dialog line ("1,234g 2s 3c", units
-- above the largest left out), in Polestar's coin symbols (the client's own,
-- else its translated g s c) and the gold in thousands.
function ns.Coins(c)
	local G, S, C = Polestar.CoinSymbols()
	local g, s = math.floor(c / 10000), math.floor(c / 100) % 100
	if g > 0 then return ("%s%s %d%s %d%s"):format(Polestar.Thousands(g), G, s, S, c % 100, C) end
	if s > 0 then return ("%d%s %d%s"):format(s, S, c % 100, C) end
	return ("%d%s"):format(c % 100, C)
end

-- A numeric editbox in the Polestar look; done(box) runs as it loses focus.
local function numberBox(parent, width, letters, done)
	local Theme, W = Polestar.Theme, Polestar.Widgets
	local e = CreateFrame("EditBox", nil, parent)
	e:SetSize(width, 28)
	e:SetAutoFocus(false)
	e:SetNumeric(true)
	e:SetMaxLetters(letters)
	e:SetJustifyH("CENTER")
	Theme.Font(e, "number")
	W.Color(e, "text")
	Theme.Skin(e, "editbox")
	e:SetScript("OnEditFocusGained", function(self)
		Theme.SetFocused(self, true)
		self:HighlightText()
	end)
	e:SetScript("OnEditFocusLost", function(self)
		Theme.SetFocused(self, false)
		if done then done(self) end
	end)
	e:SetScript("OnEnterPressed", e.ClearFocus)
	e:SetScript("OnEscapePressed", e.ClearFocus)
	return e
end

-- Gold, silver and copper fields, each with its coin; onChange(copper) as the
-- player types. Returns the frame; frame.Set(copper) fills it.
function ns.MoneyInput(parent, onChange)
	local m = CreateFrame("Frame", nil, parent)
	m:SetHeight(28)
	local boxes, x = {}, 0
	local function total()
		local c = 0
		for i, b in ipairs(boxes) do c = c + (tonumber(b:GetText()) or 0) * COINS[i][1] end
		return c
	end
	for i, c in ipairs(COINS) do
		local b = numberBox(m, i == 1 and 64 or 36, i == 1 and 6 or 2)
		b:SetPoint("LEFT", m, "LEFT", x, 0)
		b:SetScript("OnTextChanged", function(_, user) if user then onChange(total()) end end)
		local coin = m:CreateTexture(nil, "ARTWORK")
		coin:SetSize(COIN, COIN)
		coin:SetTexture(c[2])
		coin:SetPoint("LEFT", b, "RIGHT", 4, 0)
		x = x + b:GetWidth() + 4 + COIN + 10
		boxes[i] = b
	end
	m:SetWidth(x - 10)
	function m.Set(copper)
		copper = math.floor(copper or 0)
		boxes[1]:SetText(math.floor(copper / 10000))
		boxes[2]:SetText(math.floor(copper / 100) % 100)
		boxes[3]:SetText(copper % 100)
	end
	return m
end

-- A quantity stepper: -, the count, +, Max. `o`: get(), set(n) (n kept within
-- 1 and max()), max(), digits (how many the count takes: 3 unless given; more
-- widens its box). The owner calls stepper.Paint() after its own changes.
function ns.Stepper(parent, o)
	local W = Polestar.Widgets
	local s = CreateFrame("Frame", nil, parent)
	s:SetSize(200, 28)
	local function set(n)
		o.set(math.max(1, math.min(n, o.max())))
		s.Paint()
	end
	s.Less = W.Button(s, "\226\128\147", function() set(o.get() - 1) end, { width = 28 })
	s.Less:SetPoint("LEFT", s, "LEFT", 0, 0)
	local digits = o.digits or 3
	s.Box = numberBox(s, digits > 3 and 16 + 9 * digits or 48, digits, function(self) set(tonumber(self:GetText()) or 1) end)
	-- As typed too: a click on the owner's button leaves the box its focus.
	s.Box:SetScript("OnTextChanged", function(self, user) if user then set(tonumber(self:GetText()) or 1) end end)
	s.Box:SetPoint("LEFT", s.Less, "RIGHT", 4, 0)
	s.More = W.Button(s, "+", function() set(o.get() + 1) end, { width = 28 })
	s.More:SetPoint("LEFT", s.Box, "RIGHT", 4, 0)
	s.Max = W.Button(s, "Max", function() set(math.huge) end, { ghost = true })
	s.Max:SetPoint("LEFT", s.More, "RIGHT", 8, 0)
	function s.Paint()
		local n, most = o.get(), o.max()
		if not s.Box:HasFocus() then s.Box:SetText(n) end
		ns.SetEnabled(s.Less, n > 1)
		ns.SetEnabled(s.More, n < most)
		ns.SetEnabled(s.Max, n < most)
	end
	return s
end

-- Polestar's dialog (W.Modal, `spec` as there) with a body of ours under its
-- text: a stepper, a money input, a field. The body hides with the dialog, or
-- when the next dialog takes its place.
local modalBody
function ns.ModalWith(spec, body)
	if not modalBody then
		hooksecurefunc(Polestar.Widgets, "Modal", function() if modalBody then modalBody:Hide() end end)
	end
	local s = Polestar.Widgets.Modal(spec)
	local box = s.Box
	if not body.psModal then
		body.psModal = true
		s:HookScript("OnHide", function() body:Hide() end)
	end
	body:SetParent(box)
	-- Its text ends 20 above the footer (54 tall): the body takes that place.
	local top = box:GetHeight() - 20 - 54
	body:ClearAllPoints()
	body:SetPoint("TOPLEFT", box, "TOPLEFT", 24, -(top + 8))
	box:SetHeight(box:GetHeight() + body:GetHeight() + 20)
	modalBody = body
	body:Show()
	return s
end

-- Closes Polestar's dialog while it still shows `spec`: a window's own
-- dialog, as the window hides.
function ns.CloseModal(spec)
	if spec and PolestarModal and PolestarModal:IsShown() and PolestarModal.psSpec == spec then PolestarModal:Hide() end
end

-- Polestar's Menu scale as our windows wear it. Both parts are from Polestar
-- 0.4.3; before it, windows drew at the setting itself.
function ns.MenuScale()
	local W = Polestar.Widgets
	return (W.ScaleSetting and W.ScaleSetting("ui.menuScale") or tonumber(Polestar.Get("ui.menuScale")) or 1) * (W.SETTINGS_SCALE_BASE or 1)
end

-- An item quality's colour as r, g, b (nil when the client has none).
function ns.QualityRGB(q)
	if q == nil then return end
	if C_Item and C_Item.GetItemQualityColor then
		local ok, r, g, b = pcall(C_Item.GetItemQualityColor, q)
		if ok and type(r) == "number" then return r, g, b end
	end
	local t = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
	if t then return t.r, t.g, t.b end
end
