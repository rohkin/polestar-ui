-- The Spellbook (docs/DESIGN.md, "Spellbook"): the stock spellbook tab of
-- PlayerSpellsFrame in a Polestar shell. Talents are Talents.lua's.

local ADDON, ns = ...
local W = Polestar.Widgets

local NAME = "PolestarUISpellbook"
local ROW_H, ICON, COL_GAP, TOP = 44, 36, 24, 16

local f, section, query = nil, nil, ""
local M = {}
local rows = {}

local clean = ns.Clean

local function bank(name) return Enum.SpellBookSpellBank[name] end

-- A pet spell's autocast: allowed, then on.
local function autocast(s)
	if s.bank ~= bank("Pet") then return false, false end
	local allowed, on = C_SpellBook.GetSpellBookItemAutoCast(s.slot, s.bank)
	return clean(allowed) or false, clean(on) or false
end

-- The categories, as the stock (Camelot) book's tabs: every shown skill line
-- (General, the class's), then the pet's, each with its tab's icon: the skill line's,
-- the class's for General, the pet's (`game`; none for a pet without one).
local function categories()
	local list = {}
	for i = 1, C_SpellBook.GetNumSpellBookSkillLines() do
		local info = C_SpellBook.GetSpellBookSkillLineInfo(i)
		if info and not info.shouldHide then
			local class = i == 1 and C_SpellBook.GetClassSkillLineInfo and C_SpellBook.GetClassSkillLineInfo()
			list[#list + 1] = { key = "line" .. i, label = info.name,
				game = class and class.iconID or info.iconID,
				offset = info.itemIndexOffset, n = info.numSpellBookItems, bank = bank("Player") }
		end
	end
	local pet = C_SpellBook.HasPetSpells()
	if pet and pet > 0 and (not PetHasSpellbook or PetHasSpellbook()) then
		list[#list + 1] = { key = "pet", label = PET or "Pet", game = GetPetIcon and GetPetIcon() or nil,
			offset = 0, n = pet, bank = bank("Pet") }
	end
	return list
end

local FLYOUT = Enum.SpellBookItemType.Flyout
local open = {} -- the flyouts opened, by flyout ID

-- A flyout's spells the player knows, as entries of the book (each is a
-- loose spell of the book too): GetFlyoutSlotInfo, as the stock flyout.
-- A flyout's spell is hidden from the book: found only with includeHidden,
-- and never as the flyout holding it (includeFlyouts is on by default, which
-- listed the flyout itself once per spell).
local function flyoutSpells(id)
	local out = {}
	local _, _, n = GetFlyoutInfo(id)
	for i = 1, n or 0 do
		local spellID, _, known = GetFlyoutSlotInfo(id, i)
		local slot, bank
		if known then slot, bank = C_SpellBook.FindSpellBookSlotForSpell(spellID, true, false) end
		local info = slot and C_SpellBook.GetSpellBookItemInfo(slot, bank)
		if info and info.itemType ~= FLYOUT then out[#out + 1] = { slot = slot, bank = bank, info = info, member = true } end
	end
	return out
end

-- A category's spells as the stock book shows them: its passives and lower
-- ranks per the stock settings (the same CVars), which a search ignores, as
-- the stock book's does. Flyouts per its "Use flyouts" (spellBookHideFlyouts):
-- on, a flyout is one entry and its loose spells are left out, an opened one
-- listing its spells after it; off, its loose spells instead. A search looks
-- at the loose spells.
local function spells(cat, out, match)
	local hidePassive = not match and GetCVarBool("spellBookHidePassives")
	local allRanks = match or GetCVarBool("ShowAllSpellRanks")
	local flyouts = not match and not GetCVarBool("spellBookHideFlyouts")
	local loose = C_SpellBook.IsSpellBookItemLooseFlyoutMember
	for slot = cat.offset + 1, cat.offset + cat.n do
		local info = C_SpellBook.GetSpellBookItemInfo(slot, cat.bank)
		local t = info and info.itemType
		local name = info and clean(info.name)
		if name and t ~= Enum.SpellBookItemType.None
			and (flyouts or t ~= FLYOUT)
			and not (flyouts and loose and loose(slot, cat.bank))
			and not (hidePassive and info.isPassive)
			and (allRanks or not (C_SpellBook.IsSpellBookItemLowRank and C_SpellBook.IsSpellBookItemLowRank(slot, cat.bank)))
			and (not match or name:lower():find(match, 1, true)) then
			out[#out + 1] = { slot = slot, bank = cat.bank, info = info }
			if t == FLYOUT and open[info.actionID] then
				for _, s in ipairs(flyoutSpells(info.actionID)) do out[#out + 1] = s end
			end
		end
	end
	return out
end

-- The line under a spell's name: "Rank 4 · 95 Mana · 3 sec", "Passive",
-- "Learn at level 20".
local function detail(s)
	local info = s.info
	if info.itemType == Enum.SpellBookItemType.FutureSpell then
		local lvl = C_SpellBook.GetSpellBookItemLevelLearned(s.slot, s.bank)
		return lvl and lvl > 0 and ("Learn at level %d"):format(lvl) or "Not learned yet"
	end
	if info.isPassive then return "Passive" end
	if info.itemType == FLYOUT then
		local n = #flyoutSpells(info.actionID) -- the known ones, as its click lists them
		return n == 1 and "1 spell" or ("%d spells"):format(n or 0)
	end
	local parts = {}
	local allowed, on = autocast(s)
	if allowed then parts[1] = on and "Autocast on" or "Autocast off" end
	local rank = clean(info.subName)
	if rank and rank ~= "" then parts[#parts + 1] = rank end
	local id = info.spellID
	if id then
		for _, c in ipairs(C_Spell.GetSpellPowerCost(id) or {}) do
			local cost = clean(c.cost)
			if cost and cost > 0 then
				parts[#parts + 1] = ("%d %s"):format(cost, _G[c.name] or c.name)
				break
			end
		end
		local sp = C_Spell.GetSpellInfo(id)
		local ms = sp and clean(sp.castTime)
		if ms then parts[#parts + 1] = ms > 0 and ("%g sec"):format(math.floor(ms / 100 + 0.5) / 10) or "Instant" end
	end
	return table.concat(parts, " · ")
end

local function castable(s)
	local t = s.info.itemType
	-- Pet commands (Attack, Follow) are pet actions, not spells: cast by name
	-- they would be the player's own. They drag to the pet bar instead.
	return not s.info.isPassive and t == Enum.SpellBookItemType.Spell and not s.info.isOffSpec
end

-- Whether a spell is on none of the action bars, as the stock book marks it
-- (ActionButtonUtil's status, as SpellSearchUtil reads it). Stock code reads
-- the bars, so only out of combat; in combat the last answer stays
-- (docs/CLIENT.md, rule 3).
local unplaced = {}
local function missing(s)
	local U = ActionButtonUtil
	local info = s.info
	local key = s.bank .. ":" .. s.slot
	if InCombatLockdown() or not (U and U.ActionBarActionStatus) then return unplaced[key] or false end
	local t, status = info.itemType, nil
	if info.isPassive or info.isOffSpec or t == Enum.SpellBookItemType.FutureSpell then
		status = nil
	elseif t == Enum.SpellBookItemType.Spell and U.GetActionBarStatusForSpell then
		local auto = C_Spell.IsAutoAttackSpell and (C_Spell.IsAutoAttackSpell(info.spellID) or C_Spell.IsRangedAutoAttackSpell(info.spellID))
		if not auto then status = U.GetActionBarStatusForSpell(info.actionID, true, false) end
	elseif t == Enum.SpellBookItemType.PetAction and U.GetActionBarStatusForPetAction then
		status = U.GetActionBarStatusForPetAction(info.actionID)
	elseif t == FLYOUT and U.GetActionBarStatusForFlyout then
		status = U.GetActionBarStatusForFlyout(info.actionID)
	end
	unplaced[key] = status == U.ActionBarActionStatus.MissingFromAllBars
	return unplaced[key]
end

local function rowEnter(r)
	GameTooltip:SetOwner(r, "ANCHOR_RIGHT")
	GameTooltip:SetSpellBookItem(r.psSpell.slot, r.psSpell.bank)
	if missing(r.psSpell) then
		local c = LIGHTBLUE_FONT_COLOR
		GameTooltip:AddLine(TALENT_BUTTON_TOOLTIP_NOT_ON_ACTION_BAR or "Not on your action bars", c and c.r or 0.5, c and c.g or 0.75, c and c.b or 1, true)
	end
	if r.psSpell.info.itemType == FLYOUT then
		ns.TooltipHint((open[r.psSpell.info.actionID] and "Click to hide its spells. " or "Click to show its spells. ")
			.. "Drag it to an action bar. Shift-click to link it in chat.")
	elseif r.psSpell.info.itemType ~= Enum.SpellBookItemType.FutureSpell then
		local hint = castable(r.psSpell) and "Click to cast it. " or ""
		if autocast(r.psSpell) then hint = hint .. "Right-click to turn its autocast on or off. " end
		ns.TooltipHint(hint .. "Drag it to an action bar. Shift-click to link it in chat.")
	end
	GameTooltip:Show()
end

-- Shift-click links it (into the macro text when that is open), as the stock
-- book. A click on a flyout shows its spells after it, or hides them.
local function rowClick(r)
	local s = r.psSpell
	if s and s.info.itemType == FLYOUT and not IsModifiedClick() then
		open[s.info.actionID] = not open[s.info.actionID] or nil
		M.Show()
		if GameTooltip:GetOwner() == r or GameTooltip:GetOwner() == PolestarUISpellbookCast then rowEnter(r) end
		return
	end
	if not (s and IsModifiedClick("CHATLINK")) then return end
	if MacroFrameText and MacroFrameText:HasFocus() then
		ChatFrameUtil.InsertLink(s.info.name)
	else
		ChatFrameUtil.InsertLink(C_SpellBook.GetSpellBookItemLink(s.slot, s.bank))
	end
end

-- The client blocks a spell pickup from addon code in combat (docs/CLIENT.md, rule 4).
local function pickup(r)
	local s = r.psSpell
	if InCombatLockdown() then return end
	if s and s.info.itemType ~= Enum.SpellBookItemType.FutureSpell then C_SpellBook.PickupSpellBookItem(s.slot, s.bank) end
end

-- Casting is protected. So out of combat one secure button takes the hovered
-- row's place (ns.Overlay), its left click the game's "spell" action;
-- everything else (drag, link) it hands back to the row. In combat the rows
-- still link; dragging waits for the fight to end.
local armed = {} -- the spell the button casts now
local overRow = ns.Overlay("PolestarUISpellbookCast", {
	enter = rowEnter,
	pickup = pickup,
	setup = function(over)
		over:HookScript("PostClick", function(self) rowClick(self.psTarget) end)
	end,
	-- The list changed under a resting cursor: the row holds another spell
	-- (the button hides, and the row's OnEnter places it again).
	stale = function(r)
		local s = r.psSpell
		return not s or s.slot ~= armed.slot or s.bank ~= armed.bank or s.info.spellID ~= armed.id
	end,
	attrs = function(over, r)
		local s = r.psSpell
		armed.slot, armed.bank, armed.id = s.slot, s.bank, s.info.spellID
		-- The player's spells by ID (that rank exactly); the pet's by name, as a macro casts them.
		over:SetAttribute("type1", castable(s) and "spell" or nil)
		over:SetAttribute("spell", s.bank == bank("Pet") and s.info.name or s.info.spellID)
		-- Autocast is protected too: the game's own slash command, as a macro runs it.
		local auto = autocast(s)
		over:SetAttribute("type2", auto and "macro" or nil)
		over:SetAttribute("macrotext", auto and ((SLASH_PET_AUTOCASTTOGGLE1 or "/petautocasttoggle") .. " " .. s.info.name) or nil)
	end,
})

local function newRow(parent)
	local r = CreateFrame("Button", nil, parent)
	r:SetHeight(ICON)
	W.Hover(r)
	local well
	well, r.Icon = ns.ItemWell(r, ICON)
	well:SetPoint("LEFT", r, "LEFT", 0, 0)
	r.Well = well
	r.Cooldown = CreateFrame("Cooldown", nil, well, "CooldownFrameTemplate")
	r.Cooldown:SetAllPoints(r.Icon)
	-- On no action bar: a dot in the accent on the well's corner, as the
	-- stock book's highlight.
	r.Unplaced = r.Well:CreateTexture(nil, "OVERLAY")
	r.Unplaced:SetSize(8, 8)
	r.Unplaced:SetPoint("CENTER", r.Well, "TOPRIGHT", -2, -2)
	r.Unplaced:SetTexture(Polestar.Theme.Media("circle"))
	W.Color(r.Unplaced, "accent")
	r.Name = W.Text(r, "label", "text")
	r.Sub = W.Text(r, "note", "textDim")
	r.Sub:SetPoint("TOPLEFT", well, "RIGHT", 12, -3)
	r.Sub:SetPoint("RIGHT", r, "RIGHT", -8, 0)
	for _, t in ipairs({ r.Name, r.Sub }) do t:SetJustifyH("LEFT") end
	r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	r:RegisterForDrag("LeftButton")
	r:SetScript("OnClick", rowClick)
	r:SetScript("OnDragStart", pickup)
	r:SetScript("OnEnter", function(self)
		rowEnter(self)
		overRow(self)
	end)
	r:SetScript("OnLeave", W.HideTooltip)
	return r
end

-- The stock book's sweep; the client may hand the times over secret in
-- combat, which the sweep takes but our code cannot test (docs/CLIENT.md, rule 3).
local function paintCooldown(r)
	local s = r.psSpell
	if not (s and s.info.itemType ~= Enum.SpellBookItemType.FutureSpell) then return r.Cooldown:Clear() end
	-- A duration object: the client's way to hand a cooldown that may be secret
	-- (in combat) to addon code; SetCooldown refuses secret times from us.
	local getDuration = C_SpellBook.GetSpellBookItemCooldownDuration
	if getDuration and r.Cooldown.SetCooldownFromDurationObject then
		local d = getDuration(s.slot, s.bank)
		if d then r.Cooldown:SetCooldownFromDurationObject(d) else r.Cooldown:Clear() end
		return
	end
	local cd = C_SpellBook.GetSpellBookItemCooldown(s.slot, s.bank)
	if cd and ((issecretvalue and issecretvalue(cd.isEnabled)) or cd.isEnabled) then
		r.Cooldown:SetCooldown(cd.startTime, cd.duration, cd.modRate)
	else
		r.Cooldown:Clear()
	end
end

local function paintRow(r, s)
	r.psSpell = s
	local future = s.info.itemType == Enum.SpellBookItemType.FutureSpell
	r.Icon:SetTexture(s.info.iconID)
	r.Icon:SetDesaturated(future)
	r.Name:SetText(s.info.name)
	W.Color(r.Name, future and "textMuted" or "text")
	local sub = detail(s)
	r.Sub:SetText(sub)
	W.Color(r.Sub, future and "textMuted" or "textDim")
	-- With no second line the name sits on the well's middle.
	r.Name:ClearAllPoints()
	r.Name:SetPoint(sub ~= "" and "BOTTOMLEFT" or "LEFT", r.Well, "RIGHT", 12, sub ~= "" and 1 or 0)
	r.Name:SetPoint("RIGHT", r, "RIGHT", -8, 0)
	-- Autocast on: the well's hairline in the accent.
	local _, on = autocast(s)
	if on then ns.WellBorder(r.Well, "accent", nil, nil, 1) else ns.WellBorder(r.Well) end
	r.Unplaced:SetShown(missing(s))
	paintCooldown(r)
end

-- A spellbook row for other windows' spells (the Professions window's).
ns.SpellRow = { New = newRow, Paint = paintRow, PaintCooldown = paintCooldown }

-- Two columns of rows, in book order down the left column, then the right.
-- Returns the body height.
local function paintList(list)
	local col = (f.BodyWidth - COL_GAP) / 2
	local half = math.ceil(#list / 2)
	for i, s in ipairs(list) do
		local r = rows[i] or newRow(f.Body)
		rows[i] = r
		local c, k = i <= half and 0 or 1, i <= half and i or i - half
		r:ClearAllPoints()
		-- A flyout's spells sit indented under it.
		local indent = s.member and 24 or 0
		r:SetPoint("TOPLEFT", f.Body, "TOPLEFT", f.psPad + c * (col + COL_GAP) + indent, -(TOP + (k - 1) * ROW_H))
		r:SetWidth(col - indent)
		paintRow(r, s)
		r:Show()
	end
	for i = #list + 1, #rows do rows[i]:Hide() end
	f.psEmpty:SetShown(#list == 0)
	return 2 * TOP + half * ROW_H
end

-- The stock book shows the assisted combat spell above its pages
-- (AssistedCombatManager's action spell, where the client has one): ours
-- lists it first under General, a spell row like any other.
local function assisted(cat, out)
	local m = AssistedCombatManager
	if cat.key ~= "line1" or not (m and m.HasActionSpell and m:HasActionSpell()) then return out end
	local slot, b = C_SpellBook.FindSpellBookSlotForSpell(m:GetActionSpellID(), true)
	if slot and (slot <= cat.offset or slot > cat.offset + cat.n) then
		local info = C_SpellBook.GetSpellBookItemInfo(slot, b)
		if info then out[#out + 1] = { slot = slot, bank = b, info = info } end
	end
	return out
end

-- Extra top tabs after the book's, an Addons file's (Addons/WhatsTraining.lua):
-- { key, label, icon, subtitle() (after the character), paint(f) -> body
-- height, hide(), option(button) -> a "..." menu item or nil }.
M.pages = {}
local function pageOf(key) for _, p in ipairs(M.pages) do if p.key == key then return p end end end

-- The stock book's settings (its CVars), as its settings menu: no ranks for
-- Rogue and Warrior.
local function settings()
	local list = { { "spellBookHidePassives", SPELLBOOK_FILTER_PASSIVES or "Hide passives" },
		{ "spellBookHideFlyouts", SPELLBOOK_USE_FLYOUTS or "Use flyouts", true } }
	local _, cls = UnitClass("player")
	if cls ~= "ROGUE" and cls ~= "WARRIOR" then list[#list + 1] = { "ShowAllSpellRanks", SHOW_ALL_SPELL_RANKS or "Show all ranks" } end
	return list
end

local function default(cvar) return C_CVar and C_CVar.GetCVarDefault and C_CVar.GetCVarDefault(cvar) or "0" end

-- The filter menu: each setting, then "Clear filters" while one is off its
-- default. A search ignores them, so they wait while one runs, as stock.
-- -> items, whether one is off its default.
local showFilter

local function filterItems()
	local items, any = {}, false
	for _, s in ipairs(settings()) do
		local cvar = s[1]
		any = any or (GetCVar(cvar) or "0") ~= default(cvar)
		-- "Use flyouts" is checked while the CVar (hide them) is off.
		items[#items + 1] = { text = s[2], checked = GetCVarBool(cvar) ~= (s[3] or false), disabled = query ~= "", onClick = function()
			SetCVar(cvar, GetCVarBool(cvar) and "0" or "1")
			M.Show()
			showFilter()
		end }
	end
	if any then
		items[#items + 1] = { separator = true }
		items[#items + 1] = { text = "Clear filters", onClick = function()
			for _, s in ipairs(settings()) do SetCVar(s[1], default(s[1])) end
			M.Show()
		end }
	end
	return items, any
end

-- The filter's dropdown hosts the search at its top (ns.SearchInFilter).
function showFilter() ns.FilterMenu(f, (filterItems())) end

local function optionsItems(self)
	local items = {}
	for _, p in ipairs(M.pages) do items[#items + 1] = p.option and p.option(self) or nil end
	return items
end

local function build()
	f = ns.Shell(NAME, { width = 720, height = 600, searchPlaceholder = "Search", onSearch = function(text)
		local was = query ~= ""
		query = (text or ""):lower()
		if f:IsShown() then M.Show() end
		-- The filters wait while a search runs: their rows follow it starting or ending.
		if (query ~= "") ~= was and W.MenuShown(f.psFilter) then showFilter() end
	end })
	ns.Dock(f)
	ns.WindowMenu(f, "spellbook", optionsItems)
	ns.Compact(f)
	-- The stock book's settings act on the list: a filter at the tab row's end,
	-- its dropdown holding the search too (the Training tab needs the row's
	-- room), its glyph in the accent while a search runs or a setting is off its default.
	ns.SearchInFilter(f, showFilter)
	f.psEmpty = W.Text(f.Body, "default", "textDim")
	f.psEmpty:SetPoint("TOPLEFT", f.Body, "TOPLEFT", f.psPad, -TOP)
	f.psEmpty:SetText("No spells here.")
	-- The stock window's sounds: it never opens now to play them.
	f:HookScript("OnShow", function() PlaySound(SOUNDKIT.UI_CLASS_TALENT_OPEN_WINDOW) end)
	f:HookScript("OnHide", function() PlaySound(SOUNDKIT.UI_CLASS_TALENT_CLOSE_WINDOW) end)
	Polestar.CloseOnEscape(NAME)
end

local function refresh()
	local cats = categories()
	local found = false
	for _, c in ipairs(cats) do if c.key == section then found = true end end
	found = found or pageOf(section) ~= nil
	if not found then section = cats[1] and cats[1].key end
	W.SetIconState(f.psFilter, select(2, filterItems()) or query ~= "")
	-- The stock book's category tabs on top, each with its icon (the Two
	-- Families Rule): the class's for General, each skill line's, the pet's.
	local tabs = {}
	for i, c in ipairs(cats) do tabs[i] = { key = c.key, label = c.label, icon = c.game } end
	for _, p in ipairs(M.pages) do tabs[#tabs + 1] = { key = p.key, label = p.label, icon = p.icon } end
	-- The subject (the character) leads the subtitle.
	local className, classToken = UnitClass("player")
	local who = ("Level %d %s · "):format(UnitLevel("player"), ns.ClassText(classToken, className))
	local list = {}
	for _, p in ipairs(M.pages) do p.hide() end
	local page = query == "" and pageOf(section)
	if page then
		ns.TopNav(f, tabs, section, function(k) section = k; M.Show() end)
		W.ShellTitle(f, page.label, who .. page.subtitle())
		ns.Footer(f, {}, {})
		for _, r in ipairs(rows) do r:Hide() end
		W.ShellBody(f, page.paint(f))
		return
	elseif query ~= "" then
		for _, c in ipairs(cats) do spells(c, list, query) end
		ns.TopNav(f, tabs, nil, function(k) section = k; f.Search:SetText(""); M.Show() end)
		W.ShellTitle(f, "Search", who .. (#list == 1 and "1 spell" or #list .. " spells") .. " match")
	else
		local cur
		for _, c in ipairs(cats) do if c.key == section then cur = c end end
		ns.TopNav(f, tabs, section, function(k) section = k; M.Show() end)
		if cur then spells(cur, assisted(cur, list)) end
		-- An opened flyout's spells are not counted again.
		local n = 0
		for _, s in ipairs(list) do if not s.member then n = n + 1 end end
		W.ShellTitle(f, "Spellbook", who .. (n == 1 and "1 spell" or n .. " spells"))
	end
	ns.Footer(f, {}, {})
	W.ShellBody(f, paintList(list))
end

function M.Show(key)
	if not f then build() end
	section = key or section
	refresh()
	f:Show()
end

-- Redraws the open book (an Addons page's data changed).
function M.Refresh() if f and f:IsShown() then refresh() end end
-- Drawn again on a look or scheme switch while open (Core/Modules.lua, repaintWindows).
M.Repaint = M.Refresh

-- `key`'s own key closes the book on its section, and also with no such
-- section (the pet's, with no pet), where it opened on the first.
function M.Toggle(key)
	local there = key ~= nil and pageOf(key) ~= nil
	for _, c in ipairs(categories()) do if c.key == key then there = true end end
	if f and f:IsShown() and (key == section or not there) then f:Hide() else M.Show(key) end
end

function M.Enable()
	-- The spellbook keys and micro button open ours; the stock window is never
	-- touched (docs/CLIENT.md, rule 8). A spell link and a new-spell toast stay
	-- the game's.
	ns.Doors("spellbook", "Spellbook", { TOGGLESPELLBOOK = function() M.Toggle() end, TOGGLEPETBOOK = function() M.Toggle("pet") end },
		SpellbookMicroButton, function() M.Toggle() end)
	local function changed() if f and f:IsShown() then refresh() end end
	Polestar.RegisterEvent("SPELLS_CHANGED", changed)
	Polestar.RegisterEvent("PET_BAR_UPDATE", changed) -- autocast turned on or off
	-- A spell placed on a bar or taken off; bars change in bursts (a page,
	-- a stance): one redraw a frame.
	local pending
	Polestar.RegisterEvent("ACTIONBAR_SLOT_CHANGED", function()
		if pending or not (f and f:IsShown()) then return end
		pending = true
		C_Timer.After(0, function() pending = nil; changed() end)
	end)
	Polestar.RegisterEvent("SPELL_UPDATE_COOLDOWN", function()
		if not (f and f:IsShown()) then return end
		for _, row in ipairs(rows) do if row:IsShown() then paintCooldown(row) end end
	end)
	Polestar.RegisterEvent("PLAYER_REGEN_ENABLED", changed)
	Polestar.RegisterEvent("UNIT_PET", function(_, unit) if unit == "player" then changed() end end)
end

-- The stock window, for the button that switches back to ours (Core/WindowMenu.lua).
function M.stock() return PlayerSpellsFrame and PlayerSpellsFrame.SpellBookFrame:IsShown() and PlayerSpellsFrame end

ns.Module("spellbook", M)
