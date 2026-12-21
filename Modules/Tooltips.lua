-- Tooltips (docs/DESIGN.md, "Tooltips"): the game's own tooltips in
-- Polestar's look, restyled in place, never replaced, so every addon that
-- adds lines to them (AddLine, TooltipDataProcessor) still does. Only the art
-- changes (docs/CLIENT.md, rule 15): the stock border's pieces faded out with
-- SetAlpha, a ground and hairline of ours under them on the tooltip's
-- NineSlice (so they hide with it on an embedded tooltip) with Polestar's
-- window shadow and accent rim, the border in an item's quality or a unit's
-- colour, the comparison's "Equipped" plate on our ground, the aura buttons'
-- tooltip through the client's own AuraContainerInbound, and the tooltip
-- fonts in Polestar's face at the game's sizes. A unit's or an item's fill is
-- drawn as a card (rule 15's tooltip card exception): its head (icon, name,
-- level, pills, the health bar) ours over the game's head lines, faded and
-- kept, in the tooltip's top padding; quest titles as small-caps headings;
-- dividers between sections; a "Target:" footer. No key is written on a
-- stock frame: what is ours is kept in a weak table by tooltip. Switched off,
-- all of it is the game's again at once.

local ADDON, ns = ...
local Theme = Polestar.Theme
local H = ns.HUD

local NAMES = { "GameTooltip", "ItemRefTooltip", "ShoppingTooltip1", "ShoppingTooltip2", "ItemRefShoppingTooltip1",
	"ItemRefShoppingTooltip2", "EmbeddedItemTooltip", "GameNoHeaderTooltip", "GameSmallHeaderTooltip" }
-- The tooltip font objects, each in the weight of a Polestar role.
local FONTS = { GameTooltipHeaderText = "heading", GameTooltipText = "body", GameTooltipTextSmall = "small" }
local BAR = "Interface\\TargetingFrame\\UI-TargetingFrame-BarFill" -- the health bar's stock fill (GameTooltip.xml)

local looks = setmetatable({}, { __mode = "k" }) -- tooltip or plate -> { fill, edges, tint, shadow, head, track, hp | art, color }
local stockFonts = {}
local M = { noun = "tooltips" }
-- The card: the tooltip's own inset (its lines' left and top), the head's icon, our health bar's height.
local INSET, ICON, BAR_H = 10, 32, 6
local HEAD_GAP = 12 -- between the head (its bar) and the game's first line after it
-- A quest's title and party member lines: faded, on a font object this much
-- taller (the game lays them out by it), ours drawn at their bottom, so each
-- section and each player sub-heading has room above it.
local ROOM = 6

-- A style reset (SharedTooltip_SetBackdropStyle, every hide) can lay a new
-- layout's pieces: faded again.
local function fade(tip, a) ns.FadeNine(tip.NineSlice, a) end

-- Our ground (fill) and the four hairlines round `rel`, on frame `f`.
local function ground(f, rel)
	local l = { fill = f:CreateTexture(nil, "BACKGROUND", nil, -8) }
	l.fill:SetTexture(Theme.Media("white"))
	l.fill:SetAllPoints(rel)
	l.edges = ns.Hairlines(f, rel)
	return l
end

local function look(tip)
	local l = looks[tip]
	if l then return l end
	l = ground(tip.NineSlice, tip)
	-- On the NineSlice too: an embedded tooltip shows neither.
	l.shadow = H.Shadow(tip.NineSlice, tip)
	l.head = H.Head(tip.NineSlice, tip, { band = false, look = H.FRAMES })
	-- The card's art (card): on the NineSlice too, cut at the tooltip's inner
	-- edges (a divider spans past them from its line's centre).
	l.card = CreateFrame("Frame", nil, tip.NineSlice)
	l.card:SetPoint("TOPLEFT", tip, "TOPLEFT", INSET, 0)
	l.card:SetPoint("BOTTOMRIGHT", tip, "BOTTOMRIGHT", -INSET, 0)
	l.card:SetClipsChildren(true)
	l.cut = CreateFrame("Frame", nil, l.card) -- the dividers, a frame under the clipping one
	l.cut:SetAllPoints(l.card)
	l.icon = l.card:CreateTexture(nil, "ARTWORK")
	l.icon:SetPoint("TOPLEFT", l.card, "TOPLEFT", 0, -INSET)
	l.icon:SetSize(ICON, ICON)
	l.icon:Hide()
	l.faded = {}
	l.fonts = {} -- { line, its own font object } of the quest lines on the roomy font
	local bar = tip.StatusBar
	if type(bar) == "table" then
		-- Our bar: a frame on the game's (it shows and hides with it), not faded
		-- with it (a card fades the game's), on it or in the card's head.
		l.bar = CreateFrame("Frame", nil, bar)
		l.bar:SetIgnoreParentAlpha(true)
		l.bar:SetAllPoints(bar)
		l.track = l.bar:CreateTexture(nil, "BACKGROUND")
		l.track:SetTexture(Theme.Media("white"))
		l.track:SetAllPoints(l.bar)
		-- Our fill, its right edge on the game's fill: it follows every value the
		-- game sets (secret ones too) with nothing read or polled. `edge` carries
		-- that edge to our bar's top, wherever our bar lies (its own height is
		-- never used); our bar spans the game's bar's width, so the shares match.
		local edge = CreateFrame("Frame", nil, l.bar)
		edge:SetPoint("TOPLEFT", l.bar, "TOPLEFT", 0, 0)
		edge:SetPoint("RIGHT", bar:GetStatusBarTexture(), "RIGHT", 0, 0)
		l.hp = l.bar:CreateTexture(nil, "ARTWORK")
		l.hp:SetPoint("TOPLEFT", l.bar, "TOPLEFT", 0, 0)
		l.hp:SetPoint("BOTTOMLEFT", l.bar, "BOTTOMLEFT", 0, 0)
		l.hp:SetPoint("TOPRIGHT", edge, "TOPRIGHT", 0, 0)
		l.hp:SetVertexColor(Theme.Color("sky"))
	end
	looks[tip] = l
	return l
end

-- The next piece of pool `key` (made by `make` the first time: a list of
-- regions); clearCard hides them all.
local function take(l, key, make)
	local pool = l[key] or { n = 0 }
	l[key] = pool
	pool.n = pool.n + 1
	pool[pool.n] = pool[pool.n] or make()
	return pool[pool.n]
end

-- The card taken down (every fill starts without it, every hide, switched
-- off): our pieces hidden, the game's lines, padding, minimum width and
-- health bar as they were.
local function clearCard(tip)
	local l = looks[tip]
	if not (l and l.card) then return end
	for _, key in ipairs({ "texts", "pills", "seps" }) do
		local pool = l[key]
		if pool then
			for i = 1, pool.n do
				for _, r in ipairs(pool[i]) do r:Hide() end
			end
			pool.n = 0
		end
	end
	l.icon:Hide()
	for i, f in ipairs(l.fonts) do
		f[1]:SetFontObject(f[2] or GameTooltipText)
		l.fonts[i] = nil
	end
	for i, fs in ipairs(l.faded) do
		fs:SetAlpha(1)
		l.faded[i] = nil
	end
	if l.padded then
		if tip.ClearPadding then tip:ClearPadding() else tip:SetPadding(0, 0, 0, 0) end
		l.padded = nil
	end
	if l.minW then
		tip:SetMinimumWidth(l.minW)
		l.minW = nil
	end
	if l.inHead then
		tip.StatusBar:SetAlpha(1)
		l.bar:ClearAllPoints()
		l.bar:SetAllPoints(tip.StatusBar)
		l.inHead = nil
	end
end

-- The ground: the scheme's bg where white text still reads on it (7:1), else
-- the fixed dark Theme.TIP_GROUND (a light look's tooltip stays dark; the
-- game's lines and Theme.TipColor assume it). Solid; follows the scheme live.
local WHITE = { 1, 1, 1 }
local function groundRGB()
	local c = { Theme.Color("bg") }
	if Theme.Contrast(WHITE, c) >= 7 then return c[1], c[2], c[3] end
	return Theme.TIP_GROUND[1], Theme.TIP_GROUND[2], Theme.TIP_GROUND[3]
end

local function paintGround(l, on)
	local r, g, b = groundRGB()
	l.fill:SetVertexColor(r, g, b, 1)
	l.fill:SetShown(on)
	-- The HUD Frames look's edge, or the item's quality or unit's colour (shown with the border off too).
	local t = l.tint
	H.PaintTint(l.edges, on, H.FRAMES, t and t[1], t and t[2], t and t[3], t and 1)
end

-- The comparison's "Equipped" plate (ShoppingTooltipTemplate's CompareHeader,
-- GameTooltip.xml): its atlas (the plate's first region) faded, our ground
-- and hairline under its label, the label in text. The game sets the label's
-- text and the plate's width on each comparison, never this art or colour.
local function plate(tip, on)
	local h = rawget(tip, "CompareHeader") -- only the comparison tooltips have one
	if not h then return end
	local l = looks[h]
	if not l then
		local art = h:GetRegions()
		l = ground(h, h)
		l.art, l.color = art, { h.Label:GetTextColor() }
		looks[h] = l
	end
	l.tint = looks[tip].tint -- the plate's border as its tooltip's
	l.art:SetAlpha(on and 0 or 1)
	paintGround(l, on)
	if on then h.Label:SetTextColor(Theme.Color("text")) else h.Label:SetTextColor(unpack(l.color)) end
end

local function paint(tip, on)
	local l = look(tip)
	fade(tip, on and 0 or 1)
	paintGround(l, on)
	if not on then clearCard(tip) end
	-- A tooltip's ground is solid (paintGround), so the shadow takes it at full.
	H.PaintShadow(l.shadow, on, 1, H.FRAMES)
	H.PaintHead(l.head, on)
	if l.bar then
		-- The game's fill (green, HealthBar_OnValueChanged) lies under ours.
		tip.StatusBar:SetStatusBarTexture(on and Theme.Media("white") or BAR)
		local r, g, b = Theme.Color("shade")
		l.track:SetVertexColor(r, g, b, 0.6)
		l.hp:SetTexture(H.FillTexture())
		l.bar:SetShown(on)
	end
	plate(tip, on)
end

-- The border in r, g, b (an item's quality, a unit's colour), or nil: the Frames look's again.
local function setTint(tip, r, g, b)
	local l = looks[tip]
	if not l then return end
	local t = l.tint
	if t and r and t[1] == r and t[2] == g and t[3] == b or not (t or r) then return end -- a refill: unchanged
	l.tint = r and { r, g, b } or nil
	if not ns.Enabled("tooltips") then return end
	paintGround(l, true)
	plate(tip, true)
end

-- The aura buttons' tooltip (AuraButtonTooltip) is the client's, out of our
-- reach; the client takes a style for it through AuraContainerInbound (a
-- secure delegate, official API): our ground and hairline as a backdrop, or
-- the game's default layout again when off.
local function auraTip(on)
	local A = AuraContainerInbound
	if not (A and A.SetTooltipBackdrop and A.ResetTooltipStyle and CreateColor) then return end
	if not on then return pcall(A.ResetTooltipStyle) end
	local white, px = Theme.Media("white"), Theme.Pixel(UIParent)
	local shown, er, eg, eb, ea, n = H.Edge(H.FRAMES)
	local e = shown and n * px or 0
	local r, g, b = groundRGB()
	pcall(A.SetTooltipBackdrop, {
		backdropInfo = { bgFile = white, edgeFile = shown and white or nil, edgeSize = e, insets = { left = e, right = e, top = e, bottom = e } },
		centerColor = CreateColor(r, g, b, 1),
		borderColor = shown and CreateColor(er, eg, eb, ea or 1) or nil,
	})
end

-- A tooltip of our own (GameTooltipTemplate; Addons/Questie.lua's) in the same look, as the named ones.
local extra = {}
function M.Add(tip)
	extra[#extra + 1] = tip
	paint(tip, ns.Enabled("tooltips"))
end

function M.Apply()
	local on = ns.Enabled("tooltips")
	for _, name in ipairs(NAMES) do
		local tip = _G[name]
		if tip then paint(tip, on) end
	end
	for _, tip in ipairs(extra) do paint(tip, on) end
	auraTip(on)
	for name, role in pairs(FONTS) do
		local f = _G[name]
		if f then
			stockFonts[name] = stockFonts[name] or { f:GetFont() }
			local s = stockFonts[name]
			Theme.SetFace(f, on and (Theme.FontSpec(role)) or s[1], s[2], s[3] or "")
		end
	end
end

local function hex(c, text) return ("|cff%02x%02x%02x%s|r"):format(c.r * 255 + 0.5, c.g * 255 + 0.5, c.b * 255 + 0.5, text) end
local GOLD, SILVER = { r = 1, g = 0.82, b = 0 }, { r = 0.75, g = 0.75, b = 0.78 }
local RED = { r = 1, g = 0.1, b = 0.1 } -- QuestDifficultyColors.impossible
-- shortcut: placeholder blue, swap for the in-game overhead colour once captured
local ALLY = FRIENDS_BNET_NAME_COLOR or { r = 0.510, g = 0.773, b = 1.0 }
local Allies = C_RecentAllies

-- A recent ally (C_RecentAllies answers only while its system is up and its data loaded).
local function recentAlly(unit)
	if not (Allies and Allies.IsSystemEnabled and Allies.IsSystemEnabled() and Allies.IsRecentAllyDataReady()) then return false end
	local guid = ns.Clean(UnitGUID(unit))
	return guid and ns.Clean(Allies.IsRecentAllyByGUID(guid)) or false
end

-- The first `word` in `text` (plain, a whole word) in colour `c`; text unchanged when absent.
local function tint(text, word, c)
	if not word or word == "" or not c then return text end
	local s = (" " .. text .. " "):find(" " .. word .. " ", 1, true)
	if not s then return text end
	return text:sub(1, s - 1) .. hex(c, word) .. text:sub(s + #word)
end

-- A unit's colour: a player's class, else H.UnitColor (reaction; grey when dead or tapped).
local function unitRGB(unit)
	local r, g, b = H.ClassColor(unit)
	if r then return r, g, b end
	return H.UnitColor(unit)
end

-- A theme colour that reads on the tooltip's dark ground.
local function tipRGB(token)
	if Theme.TipColor then return Theme.TipColor(token) end
	return Theme.Color(token)
end

local function upper(s) return s and s:upper() end
local function size(font) local _, s = font:GetFont() return s or 12 end

-- A font string of ours on the card (a tooltip font object: Polestar's face,
-- set before its text, rule 2), its text clean.
local function text(l, font, str, r, g, b)
	local fs = take(l, "texts", function() return { l.card:CreateFontString(nil, "OVERLAY") } end)[1]
	fs:SetFontObject(font)
	fs:SetText(str)
	fs:SetTextColor(r, g, b, 1)
	fs:ClearAllPoints()
	fs:Show()
	return fs
end

-- Polestar's pills (W.Chip's capsule: disc-32 caps and a white middle, the
-- label's colour washed at PILL_WASH) from x, y on the card, list
-- { { text, r, g, b }, ... }; returns the row's right end. Not W.Chip
-- itself: W.Painter would hook the tooltip (a hidden ancestor) to repaint it.
local PILL_PAD, PILL_GAP, PILL_WASH = 5, 4, 0.16
local function pills(l, list, x, y)
	local h = size(GameTooltipTextSmall) + 4
	local cap = h / 2
	for _, it in ipairs(list) do
		local fs = text(l, GameTooltipTextSmall, it[1], it[2], it[3], it[4])
		fs:SetPoint("TOPLEFT", l.card, "TOPLEFT", x + PILL_PAD, -(y + 2))
		local w = fs:GetStringWidth() + PILL_PAD * 2
		local p = take(l, "pills", function()
			local p = {}
			for i = 1, 3 do
				p[i] = l.card:CreateTexture(nil, "ARTWORK", nil, -1)
				p[i]:SetTexture(Theme.Media(i == 2 and "white" or "disc-32"))
			end
			p[1]:SetTexCoord(0, 0.5, 0, 1)
			p[3]:SetTexCoord(0.5, 1, 0, 1)
			p[2]:SetPoint("TOPLEFT", p[1], "TOPRIGHT", 0, 0)
			p[2]:SetPoint("BOTTOMRIGHT", p[3], "BOTTOMLEFT", 0, 0)
			return p
		end)
		p[1]:SetPoint("TOPLEFT", l.card, "TOPLEFT", x, -y)
		p[3]:SetPoint("TOPLEFT", l.card, "TOPLEFT", x + w - cap, -y)
		for _, t in ipairs(p) do
			if t ~= p[2] then t:SetSize(cap, h) end
			t:SetVertexColor(it[2], it[3], it[4], PILL_WASH)
			t:Show()
		end
		x = x + w + PILL_GAP
	end
	return x - PILL_GAP
end

-- A Polestar divider (the `divider` wash, 1 px) through `point` of the line
-- `fs` (a game line or ours), as wide as the card (cut at its edges).
local function divider(l, fs, point, relPoint, y)
	local t = take(l, "seps", function()
		local t = ns.Crisp(l.cut:CreateTexture(nil, "ARTWORK"))
		t:SetTexture(Theme.Media("white"))
		return { t }
	end)[1]
	t:ClearAllPoints()
	t:SetPoint(point, fs, relPoint, 0, y)
	t:SetSize(4096, Theme.Pixel(l.card))
	t:SetVertexColor(Theme.Wash("divider"))
	t:Show()
end

-- The head's room on top, the game's own sides kept (clean numbers, or none).
local function pad(tip, top)
	local r, b, left = tip:GetPadding()
	tip:SetPadding(ns.Clean(r) or 0, ns.Clean(b) or 0, ns.Clean(left) or 0, top)
end

-- The card's head (docs/CLIENT.md, rule 15's tooltip card exception) over
-- the game's first `o.h` lines, which are faded and kept (addons read them):
-- o.icon(texture) paints the icon; o.name and o.right ({ text, r, g, b }: the
-- level) on its first row, o.pills under them, o.rows ({ text, r, g, b }: the
-- head's other lines), then our health bar (o.bar). The tooltip's top padding
-- makes the room the faded lines leave short, from clean numbers of ours
-- (font sizes, the game's 2 px between lines), and its minimum width fits
-- the head. A divider above the first line after it.
local function head(tip, l, o)
	local name = tip:GetName()
	for i = 1, o.h do
		for _, side in ipairs({ "TextLeft", "TextRight" }) do
			local fs = _G[name .. side .. i]
			if fs then
				fs:SetAlpha(0)
				l.faded[#l.faded + 1] = fs
			end
		end
	end
	local hs, bs = size(GameTooltipHeaderText), size(GameTooltipText)
	o.icon(l.icon)
	l.icon:Show()
	local x = ICON + 8
	local fs = text(l, GameTooltipHeaderText, o.name[1], o.name[2], o.name[3], o.name[4])
	fs:SetPoint("TOPLEFT", l.card, "TOPLEFT", x, -INSET)
	local w = x + fs:GetStringWidth()
	if o.right then
		local r = text(l, GameTooltipHeaderText, o.right[1], o.right[2], o.right[3], o.right[4])
		r:SetPoint("TOPRIGHT", l.card, "TOPRIGHT", 0, -INSET)
		w = w + 16 + r:GetStringWidth()
	end
	local y = INSET + hs + 4
	if #o.pills > 0 then
		w = math.max(w, pills(l, o.pills, x, y))
		y = y + size(GameTooltipTextSmall) + 8
	end
	for _, row in ipairs(o.rows) do
		local f = text(l, GameTooltipText, row[1], row[2], row[3], row[4])
		f:SetPoint("TOPLEFT", l.card, "TOPLEFT", x, -y)
		w = math.max(w, x + f:GetStringWidth())
		y = y + bs + 2
	end
	y = math.max(y, INSET + ICON)
	if o.bar and l.bar then
		-- The game's bar faded (its alpha is never the game's to write); ours in the head.
		y = y + 6
		tip.StatusBar:SetAlpha(0)
		l.bar:ClearAllPoints()
		l.bar:SetPoint("TOPLEFT", tip, "TOPLEFT", 2, -y)
		l.bar:SetPoint("TOPRIGHT", tip, "TOPRIGHT", -2, -y)
		l.bar:SetHeight(BAR_H)
		l.inHead = true
		y = y + BAR_H
	end
	y = y + HEAD_GAP -- the head apart from the first section, the divider in the middle
	-- y: where the next line should start. The faded lines take hs, then bs each, 2 px apart.
	local top = y - INSET - (hs + (o.h - 1) * (bs + 2)) - 2
	if top > 0 then
		l.padded = top
		pad(tip, top)
	end
	local min = ns.Clean((tip:GetMinimumWidth())) or 0
	l.minW = min
	tip:SetMinimumWidth(math.max(min, w + INSET * 2))
	local after = _G[name .. "TextLeft" .. (o.h + 1)]
	if after and tip:NumLines() > o.h then divider(l, after, "BOTTOM", "TOP", HEAD_GAP / 2) end
	return true
end

-- The game's lines after the head: a divider above each new section (a quest,
-- an item's effects, its flavour text, its price: TooltipData line types),
-- and a quest's title faded under a small-caps heading of ours in the accent.
local LT, SECTION, QUEST = {}, {}, {}
local function lineTypes() -- read at the first fill
	if next(LT) or not Enum.TooltipDataLineType then return end
	LT = Enum.TooltipDataLineType
	for _, k in ipairs({ "QuestTitle", "ItemSpellTriggerOnEquip", "ItemSpellTriggerOnUse", "ItemSpellTriggerOnProc", "FlavorText", "SellPrice" }) do
		if LT[k] then SECTION[LT[k]] = true end
	end
	for _, k in ipairs({ "QuestTitle", "QuestPlayer", "QuestObjective" }) do
		if LT[k] then QUEST[LT[k]] = true end
	end
end
-- A clean line colour of the tooltip data's (a ColorMixin), or nil.
local function lineRGB(c)
	if type(c) ~= "table" or not c.GetRGB then return end
	local r, g, b = c:GetRGB()
	r, g, b = ns.Clean(r), ns.Clean(g), ns.Clean(b)
	if r and g and b then return r, g, b end
end

-- The roomy font: the tooltip's body face, ROOM taller (set at each use: it follows Polestar's face).
local roomy
local function roomyFont()
	roomy = roomy or CreateFont("PolestarUITipRoomy")
	local file, s, flags = GameTooltipText:GetFont()
	roomy:SetFont(file, (s or 12) + ROOM, flags or "")
	return roomy
end
-- Beyond rule 15's card exception's first list (docs/CLIENT.md, its quest
-- section bullet): a quest title or party member line (QuestTitle,
-- QuestPlayer) also goes on the roomy font while faded, the game's own line
-- spacing being 2 px; its own font object is given back with its alpha.
local function sections(tip, l, lines, h)
	local name, last = tip:GetName(), nil
	for i = h + 1, math.min(#lines, tip:NumLines()) do
		local kind, fs = ns.Clean(lines[i].type), _G[name .. "TextLeft" .. i]
		if fs and kind then
			local t = (kind == LT.QuestTitle or kind == LT.QuestPlayer) and ns.Clean(lines[i].leftText)
			if t then
				fs:SetAlpha(0)
				l.faded[#l.faded + 1] = fs
				l.fonts[#l.fonts + 1] = { fs, fs:GetFontObject() }
				fs:SetFontObject(roomyFont())
				local mine
				if kind == LT.QuestTitle then
					mine = text(l, GameTooltipTextSmall, upper(t), tipRGB("accent"))
				else
					local r, g, b = lineRGB(lines[i].leftColor)
					if not r then r, g, b = tipRGB("text") end
					mine = text(l, GameTooltipText, t, r, g, b)
				end
				mine:SetPoint("BOTTOMLEFT", fs, "BOTTOMLEFT", 0, 0)
			end
			-- A section's divider: in the room above a roomy title, else just above the line.
			if i > h + 1 and SECTION[kind] and kind ~= last then divider(l, fs, "BOTTOM", "TOP", t and 1 - ROOM / 2 or 1) end
		end
		last = kind
	end
end

-- What the unit card and the game's lines share: from the unit APIs, clean only.
local function unitFacts(unit)
	local u = { player = ns.Clean(UnitIsPlayer(unit)) }
	local _, token = UnitClass(unit)
	u.cc = u.player and ns.Clean(token) and RAID_CLASS_COLORS and RAID_CLASS_COLORS[token]
	u.guild = u.player and ns.Clean((GetGuildInfo(unit)))
	local side, faction = UnitFactionGroup(unit)
	u.faction = ns.Clean(faction)
	side = ns.Clean(side)
	u.fc = PLAYER_FACTION_COLORS and PLAYER_FACTION_COLORS[side == "Horde" and 0 or side == "Alliance" and 1 or -1]
	local level = ns.Clean(UnitEffectiveLevel(unit))
	u.lv = level and (level > 0 and tostring(level) or "??")
	u.lc = level and level <= 0 and RED
	if level and level > 0 and C_PlayerInfo and C_PlayerInfo.GetContentDifficultyCreatureForPlayer then
		local d = ns.Clean(C_PlayerInfo.GetContentDifficultyCreatureForPlayer(unit))
		u.lc = d and GetDifficultyColor(d)
	end
	u.class = ns.Clean((UnitClass(unit)))
	u.creature = ns.Clean(UnitCreatureType(unit))
	u.dead = ns.Clean(UnitIsDead(unit)) or (UnitIsCorpse and ns.Clean(UnitIsCorpse(unit)))
	u.kind = ns.Clean(UnitClassification(unit))
	return u
end

local GUILD = ChatTypeInfo and ChatTypeInfo.GUILD or { r = 0.25, g = 1, b = 0.25 }
local function hasWord(text, word) return word and (" " .. text .. " "):find(" " .. word .. " ", 1, true) end

-- A unit's card: the portrait, the name (a player's in the class colour, a
-- recent ally's light blue), the level by difficulty, pills (a player's race
-- and class; an NPC's type and rank; Dead), no reaction pill (the name's colour), the head's other lines as rows
-- (the guild as <Guild> in guild green, the faction in its colour, a title,
-- PvP), the health bar; the game's head is every line before its first quest
-- line. Nil (the game's lines stay) without clean data or a name.
local function unitCard(tip, unit, data, u)
	local l, lines = looks[tip], type(data) == "table" and data.lines
	if not (l and l.card and type(lines) == "table" and tip:GetName()) or rawget(tip, "IsEmbedded") then return end
	local name = ns.Clean(ns.UnitFullName(unit))
	if not name then return end
	local h = #lines
	for i, d in ipairs(lines) do
		if QUEST[ns.Clean(d.type)] then
			h = i - 1
			break
		end
	end
	h = math.min(h, tip:NumLines())
	if h < 1 then return end
	local list, rows = {}, {}
	local function add(label, r, g, b) if label and label ~= "" then list[#list + 1] = { label, r, g, b } end end
	local dr, dg, db = tipRGB("textDim")
	if u.player then
		add(ns.Clean((UnitRace(unit))), dr, dg, db)
		if u.cc and u.class then add(u.class, u.cc.r, u.cc.g, u.cc.b) end
	else
		-- No reaction pill: the name, bar and border carry it in their colour.
		add(u.creature, tipRGB("sky"))
		if u.kind == "rare" or u.kind == "rareelite" then add(ITEM_QUALITY3_DESC or "Rare", SILVER.r, SILVER.g, SILVER.b) end
		if u.kind == "elite" or u.kind == "rareelite" then add(ELITE or "Elite", GOLD.r, GOLD.g, GOLD.b) end
		if u.kind == "worldboss" then add(BOSS or "Boss", RED.r, RED.g, RED.b) end
	end
	if u.dead then add(DEAD or "Dead", dr, dg, db) end
	local levelDone, guild = false, u.guild
	for i = 2, h do
		local t = ns.Clean(lines[i].leftText)
		if t and t ~= "" then
			if u.lv and not levelDone and (ns.Clean(lines[i].type) == LT.UnitLevel or hasWord(t, u.lv)) then
				levelDone = true
			elseif u.player and t == u.class then -- Forever's class line: a pill
			elseif not u.player and t == u.creature then -- an NPC's own type line: its pill
			elseif u.dead and t == CORPSE then -- the game's "Corpse" line: the Dead pill
			elseif guild and t:find(guild, 1, true) == 1 then
				rows[#rows + 1] = { "<" .. t .. ">", GUILD.r, GUILD.g, GUILD.b }
				guild = nil
			elseif u.fc and t == u.faction then
				rows[#rows + 1] = { t, u.fc.r, u.fc.g, u.fc.b }
			else
				local r, g, b = lineRGB(lines[i].leftColor)
				if not r then r, g, b = dr, dg, db end
				rows[#rows + 1] = { t, r, g, b }
			end
		end
	end
	local c = u.player and (recentAlly(unit) and ALLY or u.cc)
	local nr, ng, nb = tipRGB("text")
	if c then nr, ng, nb = c.r, c.g, c.b
	elseif not u.player then nr, ng, nb = unitRGB(unit) end -- an NPC's reaction (grey dead or tapped)
	local lc = u.lc or GOLD
	head(tip, l, {
		h = h,
		icon = function(t)
			SetPortraitTexture(t, unit)
			t:SetTexCoord(0.12, 0.88, 0.12, 0.88)
		end,
		name = { name, nr, ng, nb },
		right = u.lv and { u.lv, lc.r, lc.g, lc.b },
		pills = list,
		rows = rows,
		bar = true,
	})
	sections(tip, l, lines, h)
	return true
end

-- The game's unit lines in their colours, where no card is drawn (no look:
-- no NineSlice; or no clean name or data): the guild as <Guild> in guild
-- chat green, Horde/Alliance in the faction's colour, on the level line the
-- level by difficulty (TargetFrame's CheckLevel; "??" red), Elite gold, Rare
-- silver, Boss red, a player's class in its class colour; a player's name in
-- the class colour, a recent ally's light blue. Only clean text is read (rule
-- 3); a secret line is left as it is.
local function colourLines(tip, unit, u)
	local name = tip:GetName()
	local first = _G[name .. "TextLeft1"]
	local cc = u.cc
	if first and u.player then
		local c = recentAlly(unit) and ALLY or cc
		if c then first:SetTextColor(c.r, c.g, c.b) end
	end
	local guild, levelDone = u.guild, false
	for i = 2, tip:NumLines() do
		local fs = _G[name .. "TextLeft" .. i]
		local text = fs and ns.Clean(fs:GetText())
		if text then
			if guild and text:find(guild, 1, true) == 1 then
				fs:SetText("<" .. text .. ">")
				fs:SetTextColor(GUILD.r, GUILD.g, GUILD.b)
				guild = nil
			elseif u.fc and text == u.faction then
				fs:SetTextColor(u.fc.r, u.fc.g, u.fc.b)
			else
				local t = text
				if u.lv and not levelDone and hasWord(text, u.lv) then
					levelDone = true
					t = tint(t, u.lv, u.lc)
					if u.kind == "elite" or u.kind == "rareelite" then t = tint(t, ELITE, GOLD) end
					if u.kind == "rare" or u.kind == "rareelite" then t = tint(t, ITEM_QUALITY3_DESC, SILVER) end
					if u.kind == "worldboss" then t = tint(t, BOSS, RED) end
				end
				-- A player's class: on the level line, or Forever's own line after it.
				if cc then
					local c = tint(t, u.class, cc)
					if c ~= t then t, cc = c, nil end
				end
				if t ~= text then fs:SetText(t) end
			end
		end
	end
end

local TARGET_LABEL = (TARGET or "Target") .. ":"
local function unitLines(tip, unit, data)
	local name = tip:GetName()
	if not name then return end
	local u = unitFacts(unit)
	if not unitCard(tip, unit, data, u) then colourLines(tip, unit, u) end
	-- Who the unit targets, in their colour ("You" for the player), as a
	-- footer under a Polestar divider on a blank double line of ours. Added
	-- before the game's Show, so the tooltip fits them.
	local tu = unit .. "target"
	if ns.Clean(UnitExists(tu)) then
		local who = ns.Clean(UnitIsUnit(tu, "player")) and (YOU or "You") or ns.Clean(ns.UnitFullName(tu))
		if who then
			local r, g, b = unitRGB(tu)
			local lr, lg, lb = tipRGB("textMuted")
			tip:AddDoubleLine(" ", " ")
			local L, l = _G[name .. "TextLeft" .. tip:NumLines()], looks[tip]
			if L and l and l.card then divider(l, L, "CENTER", "CENTER", 0) end
			tip:AddDoubleLine(TARGET_LABEL, who, lr, lg, lb, r, g, b)
		end
	end
end

-- An item's quality (Item data carries its id), or nil.
local function quality(data)
	local id = ns.Clean(data.id)
	if not (id and C_Item) then return end
	if C_Item.GetItemQualityByID then return ns.Clean(C_Item.GetItemQualityByID(id)) end
	if C_Item.GetItemInfo then return ns.Clean(select(3, C_Item.GetItemInfo(id))) end
end

-- The item's head: its name line, the lines of head types after it, and up
-- to its slot line (EquipSlot, "Feet ... Mail") when one comes before the
-- body (within the first lines, before any section): every line the card
-- covers is faded, none is left under it. -> the head's last line, the slot line's index or nil
local HEAD_ITEM = { "ItemName", "ItemBinding", "ItemQuality", "ItemLevel", "ItemUpgradeLevel" }
local function itemHead(lines, n)
	local head = {}
	for _, k in ipairs(HEAD_ITEM) do
		if LT[k] then head[LT[k]] = true end
	end
	for i = 2, math.min(n, 6) do
		local kind = ns.Clean(lines[i].type)
		if kind == LT.EquipSlot and LT.EquipSlot then return i, i end
		if SECTION[kind] then break end
	end
	local h = 1
	while h < n and head[ns.Clean(lines[h + 1].type)] do h = h + 1 end
	return h
end

-- A pill in a TooltipData line's own text and colour (the game's red: an
-- armour type the player can't wear), its white as textDim.
local function linePill(list, text, color)
	text = ns.Clean(text)
	if not text or text == "" then return end
	local r, g, b = lineRGB(color)
	if not r or r > 0.99 and g > 0.99 and b > 0.99 then r, g, b = tipRGB("textDim") end
	list[#list + 1] = { text, r, g, b }
end

-- An item's card: its icon, its name in its quality's colour, pills (item
-- level; the slot line's slot and type, in its colours), the head's other
-- lines (binding, Unique, ...) as rows, over the game's head lines; the
-- game's lines below with a divider above each section. Nil (the game's
-- lines stay) while the item's info is not cached or not clean.
local function itemCard(tip, data, q)
	local l, lines = looks[tip], data.lines
	if not (l and l.card and type(lines) == "table" and #lines > 0 and tip:GetName() and C_Item and C_Item.GetItemInfo) or rawget(tip, "IsEmbedded") then return end
	local id = ns.Clean(data.id)
	if not id then return end
	local info = { C_Item.GetItemInfo(id) }
	local name = ns.Clean(info[1])
	if not name then return end
	local h, slot = itemHead(lines, math.min(#lines, tip:NumLines()))
	local ilvl = C_Item.GetDetailedItemLevelInfo and ns.Clean(C_Item.GetDetailedItemLevelInfo(ns.Clean(data.hyperlink) or id)) or ns.Clean(info[4])
	local list, rows = {}, {}
	if ilvl and ilvl > 1 then list[1] = { (ITEM_LEVEL_ABBR or "iLvl") .. " " .. ilvl, tipRGB("accent") } end
	local dr, dg, db = tipRGB("textDim")
	for i = 2, h do
		local d = lines[i]
		local kind = ns.Clean(d.type)
		if i == slot then
			linePill(list, d.leftText, d.leftColor)
			linePill(list, d.rightText, d.rightColor)
		elseif kind ~= LT.ItemLevel then -- the item level: its pill
			local t = ns.Clean(d.leftText)
			if t and t ~= "" then
				local r, g, b = lineRGB(d.leftColor)
				if not r then r, g, b = dr, dg, db end
				rows[#rows + 1] = { t, r, g, b }
			end
		end
	end
	local c = q and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
	local nr, ng, nb = tipRGB("text")
	if c then nr, ng, nb = c.r, c.g, c.b end
	head(tip, l, {
		h = h,
		icon = function(t)
			t:SetTexture(C_Item.GetItemIconByID and C_Item.GetItemIconByID(id) or nil)
			t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		end,
		name = { name, nr, ng, nb },
		pills = list,
		rows = rows,
	})
	sections(tip, l, lines, h)
	return true
end

-- Every fill of every tooltip (TooltipDataProcessor's all-types post-call,
-- before the game's Show): a tooltip not seen yet takes the look (once), the
-- border an item's quality from uncommon up or a unit's colour, else the
-- Frames look's (a refill or another type on a shown tooltip, no hide
-- between); a unit's or an item's card, a unit's health fill its colour.
local function filled(tip, data)
	if not ns.Enabled("tooltips") or tip:IsForbidden() then return end
	if not looks[tip] and type(rawget(tip, "NineSlice")) == "table" then M.Add(tip) end
	local T, kind = Enum.TooltipDataType, type(data) == "table" and ns.Clean(data.type)
	clearCard(tip)
	lineTypes()
	local r, g, b
	if kind == T.Item then
		local q = quality(data)
		if q and q >= 2 then r, g, b = ns.QualityRGB(q) end
		itemCard(tip, data, q)
	elseif kind == T.Unit and tip.GetUnit then
		local unit = ns.Clean(select(2, tip:GetUnit()))
		if unit then
			r, g, b = unitRGB(unit)
			local l = looks[tip]
			if l and l.hp then l.hp:SetVertexColor(r, g, b) end
			unitLines(tip, unit, data)
		end
	end
	setTint(tip, r, g, b)
end

function M.Enable()
	if TooltipDataProcessor and TooltipDataProcessor.AllTypes and Enum.TooltipDataType then
		TooltipDataProcessor.AddTooltipPostCall(TooltipDataProcessor.AllTypes, filled)
	end
	-- Never C_RecentAllies.TryRequestRecentAlliesData (ADDON_ACTION_FORBIDDEN): the game's
	-- Recent Allies list asks for the data; recentAlly reads it per tooltip once it is ready.
	-- A style reset while hidden (every hide) ends the tint too; one on a shown
	-- tooltip (a fill's own backdrop style, after the post-calls) keeps it.
	hooksecurefunc("SharedTooltip_SetBackdropStyle", function(tip)
		if not (looks[tip] and ns.Enabled("tooltips")) then return end
		fade(tip, 0)
		if not tip:IsShown() then
			setTint(tip)
			clearCard(tip)
		end
	end)
	-- The game's padding pass (GameTooltip_OnShow, an embedded item or bottom
	-- text shown or hidden) runs after the post-calls and sets or clears all
	-- four sides: a card's top is set again after it.
	if GameTooltip_CalculatePadding then
		hooksecurefunc("GameTooltip_CalculatePadding", function(tip)
			local l = looks[tip]
			if l and l.padded and ns.Enabled("tooltips") then pad(tip, l.padded) end
		end)
	end
	Theme.OnChanged(function() if ns.Enabled("tooltips") then M.Apply() end end)
	M.Apply()
end

ns.Module("tooltips", M)
