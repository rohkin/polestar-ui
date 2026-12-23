-- Professions (docs/DESIGN.md, "Professions"): the stock professions overview
-- (ProfessionsFrame's book page on Forever) in a Polestar shell: a card per
-- profession slot with its rank and spells. The crafting window is Crafting.lua's.

local ADDON, ns = ...
local W = Polestar.Widgets

local NAME = "PolestarUIProfessions"
local PAD, ICON, ROW_H, GAP, BAR_H = 16, 40, 44, 24, 6
-- As the stock page lays them out: a primary is a wide, short card, its two
-- spells side by side; a secondary a narrow, tall one, its spells stacked.
-- Their art is drawn for those shapes.
local GROUPS = {
	{ slots = { 1, 2 }, perRow = 1, spellCols = 2, height = PAD + ICON + 12 + ROW_H - 8 + PAD },
	{ slots = { 3, 4, 5 }, perRow = 3, spellCols = 1, height = PAD + ICON + 12 + 2 * ROW_H - 8 + PAD },
}

local f
local M = {}
local cards = {}

local clean = ns.Clean

-- The stock page's slots, in its order: two primaries, then Cooking, Fishing
-- and First Aid, each with what the stock page says while it is empty.
local function slots()
	local p1, p2, faid, fish, cook = GetProfessions()
	local missing = PROFESSIONS_MISSING_PROFESSION or "Learn it from a profession trainer."
	return {
		{ index = p1, primary = true, label = PROFESSIONS_FIRST_PROFESSION or "First Profession", text = missing },
		{ index = p2, primary = true, label = PROFESSIONS_SECOND_PROFESSION or "Second Profession", text = missing },
		{ index = cook, label = PROFESSIONS_COOKING or "Cooking", text = PROFESSIONS_COOKING_MISSING or "Learn it from a cooking trainer.", art = "cooking" },
		{ index = fish, label = PROFESSIONS_FISHING or "Fishing", text = PROFESSIONS_FISHING_MISSING or "Learn it from a fishing trainer.", art = "fishing" },
		{ index = faid, label = PROFESSIONS_FIRST_AID or "First Aid", text = PROFESSIONS_FIRST_AID_MISSING or "Learn it from a first aid trainer.", art = "firstaid" },
	}
end

-- The stock page's card art behind each card, as the Talents window's class
-- art: under a wash of Polestar's sky, both feathered out at the card's sides,
-- the art cropped to the card's shape low in its height. Primaries wear their
-- profession's card (named by its client name, as the stock page names it),
-- secondaries their generic one; an empty slot its art greyed.
local ART_ALPHA, TINT_ALPHA, FEATHER = 1, 0.55, 64
local function cardAtlas(c)
	local get = C_Texture and C_Texture.GetAtlasInfo
	if not get then return end
	local slot = c.psSlot
	local name = slot.art and ("Profession-overview-card-generic-" .. slot.art)
		or (slot.index and ("Profession-overview-Card-" .. (c.psName or "")))
	return (name and get(name)) or get("Profession-overview-Card")
end

local function paintArt(c)
	local info = c.psSlot and cardAtlas(c)
	local w, h = c:GetWidth() - 2, c:GetHeight() - 2
	local on = info ~= nil and w > 2 * FEATHER
	for i = 1, 3 do
		c.psArt[i]:SetShown(on)
		c.psTint[i]:SetShown(on)
	end
	if not on then return end
	local l, r, t, b = info.leftTexCoord, info.rightTexCoord, info.topTexCoord, info.bottomTexCoord
	-- The stock card's own rounded frame is trimmed off every edge (the same
	-- share of each side, so the aspect holds). Tunable live:
	-- /run PolestarUI.ProfessionArtInset = 0.08
	local inset = ns.ProfessionArtInset or 0.06
	l, r, t, b = l + (r - l) * inset, r - (r - l) * inset, t + (b - t) * inset, b - (b - t) * inset
	-- Cover: keep the art's aspect, cropping whichever side is too long.
	local aspect = (h / w) / (info.height / info.width)
	if aspect < 1 then
		-- Which band of the art's height shows: 0 its top, 1 its bottom (the
		-- cards' scenes sit low). Tunable live: /run PolestarUI.ProfessionArtFocus = 0.9
		local span = (b - t) * aspect
		t = t + (b - t - span) * (ns.ProfessionArtFocus or 0.85)
		b = t + span
	else
		local mid, half = (l + r) / 2, (r - l) / aspect / 2
		l, r = mid - half, mid + half
	end
	local stops = { { 0, 0 }, { FEATHER, 1 }, { w - FEATHER, 1 }, { w, 0 } }
	local sr, sg, sb = Polestar.Theme.Color("sky")
	for i = 1, 3 do
		local x0, a0, x1, a1 = stops[i][1], stops[i][2], stops[i + 1][1], stops[i + 1][2]
		local art, tint = c.psArt[i], c.psTint[i]
		for _, p in ipairs({ art, tint }) do
			p:ClearAllPoints()
			p:SetPoint("TOPLEFT", c, "TOPLEFT", 1 + x0, -1)
			p:SetPoint("BOTTOMRIGHT", c, "BOTTOMLEFT", 1 + x1, 1)
		end
		art:SetTexture(info.file)
		art:SetTexCoord(l + (r - l) * x0 / w, l + (r - l) * x1 / w, t, b)
		art:SetDesaturated(c.psSlot.index == nil)
		art:SetGradient("HORIZONTAL", CreateColor(1, 1, 1, a0 * ART_ALPHA), CreateColor(1, 1, 1, a1 * ART_ALPHA))
		tint:SetGradient("HORIZONTAL", CreateColor(sr, sg, sb, a0 * TINT_ALPHA), CreateColor(sr, sg, sb, a1 * TINT_ALPHA))
	end
end

-- The professions as the stock window's icon side-tabs: a slim rail of icons
-- (ns.GameRail, slim) at the window's left edge, each label in its tooltip:
-- the overview (this window), then each profession with a crafting window,
-- the open one marked. Shared with Crafting.lua; the window is made with
-- `rail = true`. Their icons stay the game's (the Two Families Rule).
-- Casting a profession is protected: out of combat a secure button of ours
-- takes the hovered icon's place
-- (ns.Overlay). ns.ProfessionTabs(window, onOverview) -> paint(skill line of
-- the open profession, or nil for the overview).
local OVERVIEW_ICON = "Interface\\Icons\\INV_SideTab_Professions_c60"

local overTab = ns.Overlay("PolestarUIProfessionTab", {
	enter = function(b)
		GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
		GameTooltip:SetText(b.psName)
		if not b.psActive then ns.TooltipHint("Click to open its recipes.") end
		GameTooltip:Show()
	end,
	pickup = function() end,
	attrs = function(over, b)
		over:SetAttribute("type1", not b.psActive and "spell" or nil)
		over:SetAttribute("spell", b.psSpell)
	end,
})

function ns.ProfessionTabs(win, onOverview)
	return function(current)
		local items = { { key = "overview", label = "Overview", icon = OVERVIEW_ICON } }
		-- GetProfessions() answers primary, primary, first aid, fishing, cooking;
		-- the page lists cooking, fishing, first aid: the rail does too.
		local slots = { GetProfessions() }
		for _, k in ipairs({ 1, 2, 5, 4, 3 }) do
			local i = slots[k]
			if i then
				local name, icon, _, _, _, offset, skillLine = GetProfessionInfo(i)
				local info = C_SpellBook.GetSpellBookItemInfo(offset + 1, Enum.SpellBookSpellBank.Player)
				if info and info.spellID and C_TradeSkillUI.CanTradeSkillShowCraftingUI(info.spellID) then
					items[#items + 1] = { key = skillLine, label = name, icon = icon, spell = info.spellID }
				end
			end
		end
		local active = current or "overview"
		ns.GameRail(win, items, active, function(key)
			if key == "overview" and current ~= nil and onOverview then onOverview() end
		end, { slim = true })
		for i, d in ipairs(items) do
			local b = win.railButtons[i]
			b.psName, b.psSpell, b.psActive = d.label, d.spell, d.key == active
			if not b.psCast then
				b.psCast = true
				b:HookScript("OnEnter", function(self) if self.psSpell then overTab(self) end end)
			end
		end
	end
end

-- The Professions and crafting windows share one place: each opens where the
-- other is, or was last (kept across sessions). Both are one size, so the
-- swap never jumps: { width without the rail, height }.
ns.ProfessionsSize = { 744, 600 }
local linked = {}
local function keepPlace(win)
	local l, t = win:GetLeft(), win:GetTop()
	if l and t then PolestarUIDB.pos.professions = { l, t } end
end
function ns.LinkPlace(win)
	if #linked == 0 then
		Polestar.RegisterEvent("PLAYER_LOGOUT", function()
			for _, o in ipairs(linked) do if o:IsShown() then keepPlace(o) end end
		end)
	end
	linked[#linked + 1] = win
	win.psDockGroup = linked -- docked, they swap in one slot (ns.Dock)
	win:HookScript("OnShow", function(self)
		if ns.Docked() then return end -- the dock places it
		local p = PolestarUIDB.pos.professions
		for _, o in ipairs(linked) do
			if o ~= self and o:IsShown() and o:GetLeft() then p = { o:GetLeft(), o:GetTop() } end
		end
		if not p then return end
		self:ClearAllPoints()
		self:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", p[1], p[2])
	end)
	win:HookScript("OnHide", keepPlace)
end

-- Unlearning, confirmed first, as the stock page's button.
local function unlearn(c)
	W.Modal({
		title = ("Unlearn %s?"):format(c.psName),
		text = "Your skill and every recipe you know in it are lost. A trainer can teach it again, from the start.",
		action = "Unlearn",
		danger = true,
		onAccept = function() C_SkillInfo.AbandonSkill(c.psSkillLine) end,
	})
end

local function newCard()
	local c = CreateFrame("Frame", nil, f.Body)
	Polestar.Theme.Skin(c, "panel")
	c.psArt, c.psTint = {}, {}
	for i = 1, 3 do
		c.psArt[i] = c:CreateTexture(nil, "BACKGROUND", nil, 2)
		c.psTint[i] = c:CreateTexture(nil, "BACKGROUND", nil, 3)
		c.psTint[i]:SetTexture("Interface\\Buttons\\WHITE8X8")
	end
	-- Repainted with the theme: the wash is Polestar's sky.
	W.Painter(c.psTint[1], function() paintArt(c) end)
	local well
	well, c.Icon = ns.ItemWell(c, ICON)
	well:SetPoint("TOPLEFT", c, "TOPLEFT", PAD, -PAD)
	-- A 24px button in the card's corner; a primary's name and bar stop short of it.
	c.Unlearn = W.IconButton(c, "cross", 24, UNLEARN_SKILL_TOOLTIP or "Unlearn", function() unlearn(c) end, 14)
	c.Unlearn:SetPoint("TOPRIGHT", c, "TOPRIGHT", -6, -6)
	c.Name = W.Text(c, "title", "text")
	c.Name:SetPoint("TOPLEFT", well, "TOPRIGHT", 12, 0)
	c.Name:SetHeight(18) -- one line: cut with an ellipsis, never down over the rank
	c.Name:SetJustifyH("LEFT")
	-- The skill bar: a track and the accent fill, the rank above its right end
	-- (docs/DESIGN.md, "Skill Bar"); thicker than the 2px line, being the card's only gauge.
	c.Bar = W.ProgressLine(c, BAR_H)
	c.Bar:SetPoint("BOTTOMLEFT", well, "BOTTOMRIGHT", 12, 0)
	c.Rank = W.Text(c, "number", "textDim")
	c.Rank:SetPoint("BOTTOMRIGHT", c.Bar, "TOPRIGHT", 0, 4)
	c.Missing = W.Text(c, "small", "textDim")
	c.Missing:SetSpacing(2)
	c.Missing:SetPoint("TOPLEFT", well, "BOTTOMLEFT", 0, -12)
	c.Missing:SetPoint("RIGHT", c, "RIGHT", -PAD, 0)
	c.Missing:SetJustifyH("LEFT")
	c.Missing:SetWordWrap(true)
	-- The full text in the card's tooltip while the line is cut short.
	c:EnableMouse(true)
	c:SetScript("OnEnter", function(self)
		if not self.psMissing then return end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(self.Name:GetText() or "")
		GameTooltip:AddLine(self.psMissing, nil, nil, nil, true)
		GameTooltip:Show()
	end)
	c:SetScript("OnLeave", W.HideTooltip)
	c.rows = {}
	return c
end

local function paintCard(c, slot, width, group)
	c:SetSize(width, group.height)
	c.psSlot = slot
	local known = slot.index ~= nil
	c.psName = known and GetProfessionInfo(slot.index) or nil
	paintArt(c)
	for _, r in ipairs(c.rows) do r:Hide() end
	c.Unlearn:SetShown(known and slot.primary)
	c.Bar:SetShown(known)
	c.Rank:SetShown(known)
	c.Missing:SetShown(not known)
	W.Color(c.Name, known and "text" or "textMuted")
	-- The name stops short of the unlearn button (a primary's), the bar too.
	local right = (known and slot.primary) and -(PAD + 24) or -PAD
	c.Name:SetPoint("RIGHT", c, "RIGHT", right, 0)
	c.Bar:SetPoint("RIGHT", c, "RIGHT", right, 0)
	c.psMissing = nil
	if not known then
		c.Icon:SetTexture("Interface\\Icons\\INV_Scroll_04")
		c.Icon:SetDesaturated(true)
		c.Name:SetText(slot.label)
		-- At most the lines that fit under the icon (2 on a primary's short card, 3 on
		-- a secondary's), so the text never reaches the border or the next heading.
		local text = (slot.text:gsub("|n", " "):gsub("%s+", " "))
		c.Missing:SetMaxLines(slot.primary and 2 or 3)
		c.Missing:SetText(text)
		c.psMissing = text
		return
	end
	local name, texture, rank, maxRank, numSpells, offset, skillLine, modifier = GetProfessionInfo(slot.index)
	c.psName, c.psSkillLine = name, skillLine
	c.Icon:SetTexture(texture)
	c.Icon:SetDesaturated(false)
	c.Name:SetText(name)
	rank, maxRank, modifier = clean(rank), clean(maxRank), clean(modifier)
	if rank and maxRank then
		c.Rank:SetText(modifier and modifier > 0 and ("%d/%d (+%d)"):format(rank, maxRank, modifier) or ("%d/%d"):format(rank, maxRank))
		W.SetProgress(c.Bar, maxRank > 0 and rank / maxRank or 0, width - PAD - ICON - 12 + right)
	end
	local bank = Enum.SpellBookSpellBank.Player
	local colW = (width - PAD * 2 - GAP * (group.spellCols - 1)) / group.spellCols
	for i = 1, math.min(numSpells or 0, 2) do
		local info = C_SpellBook.GetSpellBookItemInfo(offset + i, bank)
		if info then
			local r = c.rows[i] or ns.SpellRow.New(c)
			c.rows[i] = r
			r:ClearAllPoints()
			local col, line = (i - 1) % group.spellCols, math.floor((i - 1) / group.spellCols)
			r:SetPoint("TOPLEFT", c, "TOPLEFT", PAD + col * (colW + GAP), -(PAD + ICON + 12 + line * ROW_H))
			r:SetWidth(colW)
			ns.SpellRow.Paint(r, { slot = offset + i, bank = bank, info = info })
			-- The second line drops its cast time ("· Instant", "· 2 sec") when it
			-- does not fit beside the icon, rather than being cut mid-word.
			local sub = r.Sub:GetText()
			if sub and sub ~= "" and r.Sub:GetStringWidth() > colW - ICON - 12 - 8 then
				local short = sub:gsub(" · Instant$", ""):gsub(" · [%d%.]+ sec$", "")
				if short ~= sub then r.Sub:SetText(short) end
			end
			r:Show()
		end
	end
end

local function build()
	-- No sidebar: one page, nothing to navigate; the band names the window.
	-- The slim rail holds the professions; Polestar's emblem stays off it.
	local size = ns.ProfessionsSize
	f = ns.Shell(NAME, { width = size[1] + W.SHELL.rail, height = size[2], sidebar = 0, rail = true })
	ns.Dock(f)
	ns.WindowMenu(f, "professions")
	ns.Compact(f)
	ns.Plain(f, f.psRail)
	ns.LinkPlace(f)
	f.psTabs = ns.ProfessionTabs(f)
	f.psHeads = { W.SectionHeader(f.Body), W.SectionHeader(f.Body) }
	f.psHeads[1].Text:SetText("Primary")
	f.psHeads[2].Text:SetText("Secondary")
	-- The stock window's sounds: it never opens now to play them.
	f:HookScript("OnShow", function() PlaySound(SOUNDKIT.UI_PROFESSIONS_WINDOW_OPEN) end)
	f:HookScript("OnHide", function() PlaySound(SOUNDKIT.UI_PROFESSIONS_WINDOW_CLOSE) end)
	Polestar.CloseOnEscape(NAME)
end

-- Primaries one to a row, secondaries three, under their headings.
local function refresh()
	local list = slots()
	local learnt = (list[1].index and 1 or 0) + (list[2].index and 1 or 0)
	f.psTabs(nil)
	W.ShellTitle(f, "Professions", ("%d of 2 professions learnt"):format(learnt))
	W.ShellTabs(f, nil)
	ns.Footer(f, {}, {})
	local y = 0
	for g, group in ipairs(GROUPS) do
		local head = f.psHeads[g]
		head:ClearAllPoints()
		head:SetPoint("TOPLEFT", f.Body, "TOPLEFT", f.psPad, -y)
		head:SetWidth(f.BodyWidth)
		y = y + head:GetHeight() + 4
		local w = (f.BodyWidth - GAP * (group.perRow - 1)) / group.perRow
		for k, i in ipairs(group.slots) do
			local c = cards[i] or newCard()
			cards[i] = c
			local col, line = (k - 1) % group.perRow, math.floor((k - 1) / group.perRow)
			c:ClearAllPoints()
			c:SetPoint("TOPLEFT", f.Body, "TOPLEFT", f.psPad + col * (w + GAP), -(y + line * (group.height + 8)))
			paintCard(c, list[i], w, group)
		end
		y = y + math.ceil(#group.slots / group.perRow) * (group.height + 8)
	end
	W.ShellBody(f, y)
end

-- Drawn again on a look or scheme switch while open (Core/Modules.lua, repaintWindows).
function M.Repaint() if f and f:IsShown() then refresh() end end

function M.Show()
	if not f then build() end
	refresh()
	f:Show()
end

function M.Toggle()
	if f and f:IsShown() then f:Hide() else M.Show() end
end

function M.Enable()
	-- The professions key and micro button open ours; the stock window, whose
	-- show touches the micro buttons, is never touched (docs/CLIENT.md, rule 8).
	ns.Doors("professions", "Professions", { TOGGLEPROFESSIONBOOK = M.Toggle }, ProfessionMicroButton, M.Toggle)
	local function changed() if f and f:IsShown() then refresh() end end
	Polestar.RegisterEvent("SKILL_LINES_CHANGED", changed)
	Polestar.RegisterEvent("SPELLS_CHANGED", changed)
	Polestar.RegisterEvent("PLAYER_REGEN_ENABLED", changed)
	Polestar.RegisterEvent("SPELL_UPDATE_COOLDOWN", function()
		if not (f and f:IsShown()) then return end
		for _, c in ipairs(cards) do
			for _, r in ipairs(c.rows) do if r:IsShown() then ns.SpellRow.PaintCooldown(r) end end
		end
	end)
	-- A profession opened: the crafting window (Crafting.lua) takes over.
	Polestar.RegisterEvent("TRADE_SKILL_SHOW", function() if f then f:Hide() end end)
end

-- The stock window, for the button that switches back to ours (Core/WindowMenu.lua).
function M.stock() return ProfessionsFrame and ProfessionsFrame.BookPage and ProfessionsFrame.BookPage:IsShown() and ProfessionsFrame end

ns.Module("professions", M)
