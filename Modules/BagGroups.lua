-- Bag groups (docs/windows/bags.md, "The Bag groups window"): a window of
-- ours with no stock counterpart (no module) where the player shapes the
-- bags' category groups, built-in ones as fully as their own: every group
-- not deleted in the window's order on the left (colour, name, items listed;
-- click to pick, drag to reorder, an item dropped on a row lists it there),
-- the picked group on the right: its name, colour, place, its items list
-- (one item per line: a link shift-clicked from the bags, an item dropped on
-- the box, or a name typed in) and its rule (a custom group's search, a
-- built-in group's own test as a search keyword, rewritable and reset). Any
-- group but Other and Empty can be deleted (a built-in one set aside and
-- restored from the window's "..." menu, alone or all at once). Floats
-- beside the bags, so their items can be shift-clicked in. The data is
-- BagCategories.lua's (Cat.Listed, Cat.SetItems, Cat.ParseItems); every
-- change goes through Bags.lua's regroup (ns.BagsRethink) or relayout
-- (ns.BagsRefresh). Opened by ns.ShowBagGroups: the bags' "..." menu, a
-- heading's menu, the settings' Docking section.

local ADDON, ns = ...
local W = Polestar.Widgets
local Theme = Polestar.Theme
local Cat = ns.BagCategories

local NAME = "PolestarUIBagGroups"
local WIDTH, HEIGHT = 720, 640
local LIST_W, ROW_H, GAP = 232, 32, 24 -- the group list, its rows, the room between it and the editor
local TOP = 16 -- the content's top margin (under the band)
local NAME_Y, LOOK_Y, ITEMS_Y = 60, 124, 186 -- the editor's rows: name, colour, items
local HINT_H = 32 -- the items hint's two lines
local SEARCH_H = 18 + 30 + 8 + 60 -- the search block: label, field, its help (four lines)

local f, sel, busy
local rows = {}
local waiting = {} -- item IDs whose links the items box waits for (GET_ITEM_INFO_RECEIVED)
local events

---------------------------------------------------------------------------
-- Saving: on leaving a field, picking another group, and closing
---------------------------------------------------------------------------

-- The items box's text for group `k`: its item IDs as links (a bare number
-- while the client has not the item yet: asked for, the box filled again
-- when it comes), then its names.
local function itemsText(k)
	local ids, names = Cat.Listed(k)
	local lines = {}
	for _, id in ipairs(ids) do
		local _, link = C_Item.GetItemInfo(id)
		if type(link) == "string" and link ~= "" then
			lines[#lines + 1] = link
		else
			lines[#lines + 1] = tostring(id)
			waiting[id] = true
			if C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(id) end
		end
	end
	for _, n in ipairs(names) do lines[#lines + 1] = n end
	if next(waiting) then events:RegisterEvent("GET_ITEM_INFO_RECEIVED") end
	return table.concat(lines, "\n")
end

-- Each field's text into the group it was filled for (f.psFor: never another
-- one picked or made since), if changed; returns whether the
-- bags must group again (items, search) and whether a name changed.
local function saveItems()
	local k, e = f.psFor, f.Items
	if not (k and Cat.CanList(k)) then return false end
	local text = e:GetText() or ""
	if text == e.psLoaded then return false end
	e.psLoaded = text
	Cat.SetItems(k, Cat.ParseItems(text))
	return true
end

local function saveSearch()
	local k = f.psFor
	if k and Cat.HasRule(k) and not Cat.IsCustom(k) then return Cat.SetRule(k, f.Match:GetText()) end
	if not (k and Cat.IsCustom(k)) then return false end
	local s = strtrim(f.Match:GetText() or "")
	local c = ns.BagsDB().custom[k]
	if s == (c.search or "") then return false end
	c.search = s
	return true
end

-- A built-in group's name: empty (or its own) gives its own name back; a
-- group of one's own keeps its name when the field is left empty.
local function saveName()
	local k = f.psFor
	if not (k and Cat.Exists(k)) then return false end
	local name = strtrim(f.Name:GetText() or "")
	local db = ns.BagsDB()
	if Cat.IsCustom(k) then
		if name == "" or name == db.custom[k].name then return false end
		db.custom[k].name = name
		return true
	end
	local v = name ~= "" and name ~= Cat.OwnName(k) and name or nil
	if db.names[k] == v then return false end
	db.names[k] = v
	return true
end

-- Every field saved; the bags grouped again or laid out again as needed.
local function commit()
	if busy or not f or not (f.psFor and Cat.Exists(f.psFor)) then return end
	busy = true
	local items = saveItems()
	local search = saveSearch()
	local named = saveName()
	if items or search then ns.BagsRethink() elseif named then ns.BagsRefresh() end
	busy = false
end

---------------------------------------------------------------------------
-- The window
---------------------------------------------------------------------------

local paint

local function pick(k)
	commit()
	for _, e in ipairs({ f.Name, f.Items, f.Match }) do e:ClearFocus() end
	sel = k
	paint()
end

-- The item on the cursor listed in group `k` and put back (a row, the box).
local function dropOn(k)
	local kind, id = GetCursorInfo()
	if kind ~= "item" or not id then return false end
	ClearCursor()
	if not (k and Cat.CanList(k)) then return true end
	commit()
	ns.BagsDB().pins[id] = k
	ns.BagsRethink()
	paint()
	return true
end

local function rowEnter(r)
	local k = r.psKey
	GameTooltip:SetOwner(r, "ANCHOR_RIGHT")
	GameTooltip:SetText(Cat.Name(k), 1, 1, 1)
	local n = Cat.Pins(k)
	if n > 0 then GameTooltip:AddLine(("%d item%s listed"):format(n, n == 1 and "" or "s"), nil, nil, nil, true) end
	ns.TooltipHint("Click to edit it. Drag onto another group to reorder." .. (Cat.CanList(k) and " Drop an item here to list it in this group." or ""))
	GameTooltip:Show()
end

local function row(i)
	if rows[i] then return rows[i] end
	local r = CreateFrame("Button", nil, f.List.Child)
	r:SetHeight(ROW_H)
	W.Hover(r)
	-- The picked group's row: the selection wash and the accent bar (as Mail's, Crafting's).
	r.Sel = r:CreateTexture(nil, "BACKGROUND")
	r.Sel:SetTexture("Interface\\Buttons\\WHITE8X8")
	r.Sel:SetAllPoints(r)
	W.Painter(r.Sel, function(t) t:SetVertexColor(Theme.Wash("selected")) end)
	r.Bar = r:CreateTexture(nil, "ARTWORK")
	r.Bar:SetTexture("Interface\\Buttons\\WHITE8X8")
	r.Bar:SetWidth(2)
	r.Bar:SetPoint("TOPLEFT")
	r.Bar:SetPoint("BOTTOMLEFT")
	W.Color(r.Bar, "accent")
	-- The heading's colour, as the bags draw it.
	r.Dot = r:CreateTexture(nil, "ARTWORK")
	r.Dot:SetTexture(Theme.Media("disc-16"))
	r.Dot:SetSize(8, 8)
	r.Dot:SetPoint("LEFT", r, "LEFT", 12, 0)
	r.Count = W.Text(r, "number", "textMuted")
	r.Count:SetPoint("RIGHT", r, "RIGHT", -12, 0)
	r.Name = W.Text(r, "body", "text")
	r.Name:SetPoint("LEFT", r.Dot, "RIGHT", 10, 0)
	r.Name:SetPoint("RIGHT", r.Count, "LEFT", -8, 0)
	r.Name:SetJustifyH("LEFT")
	r.Name:SetWordWrap(false)
	r:RegisterForDrag("LeftButton")
	r:SetScript("OnClick", function(self)
		if GetTime() == self.psDragEnd then return end
		if dropOn(self.psKey) then return end
		pick(self.psKey)
	end)
	r:SetScript("OnReceiveDrag", function(self) dropOn(self.psKey) end)
	-- Dragged onto another row: takes its place (our frames only), as a heading in the bags.
	r:SetScript("OnDragStart", function(self)
		if GetCursorInfo() then return end
		self.psDragging = true
		self:SetAlpha(0.5)
	end)
	r:SetScript("OnDragStop", function(self)
		if not self.psDragging then return end
		self.psDragging, self.psDragEnd = nil, GetTime()
		self:SetAlpha(1)
		for _, o in ipairs(rows) do
			if o ~= self and o:IsShown() and o:IsMouseOver() then
				commit()
				if Cat.MoveTo(self.psKey, o.psKey) then ns.BagsRefresh(); paint() end
				return
			end
		end
	end)
	r:SetScript("OnEnter", rowEnter)
	r:SetScript("OnLeave", W.HideTooltip)
	rows[i] = r
	return r
end

local function paintList(order)
	local listH = f.List:GetHeight()
	for i, k in ipairs(order) do
		local r = row(i)
		r.psKey = k
		r:ClearAllPoints()
		r:SetPoint("TOPLEFT", f.List.Child, "TOPLEFT", 0, -(i - 1) * ROW_H)
		r:SetPoint("TOPRIGHT", f.List.Child, "TOPRIGHT", 0, -(i - 1) * ROW_H)
		local on = k == sel
		r.Sel:SetShown(on)
		r.Bar:SetShown(on)
		r.Name:SetText(Cat.Name(k))
		W.Color(r.Name, on and "text" or "textDim")
		W.Color(r.Dot, Cat.Color(k) or (k == "empty" and "text" or "accent"))
		local n = Cat.Pins(k)
		r.Count:SetText(n > 0 and tostring(n) or "")
		r:Show()
	end
	for i = #order + 1, #rows do rows[i]:Hide() end
	f.List.Child:SetWidth(LIST_W)
	W.SetScrollContent(f.List, #order * ROW_H, listH)
end

local COLOR_NAMES = {}
for _, c in ipairs(Cat.COLORS) do COLOR_NAMES[c[1]] = c[2] end

local function paintEditor(order)
	local k = sel
	local db = ns.BagsDB()
	local custom, listable = Cat.IsCustom(k), Cat.CanList(k)
	-- Another group (picked, made, or the last one deleted): no field keeps the
	-- keys with the old one's text (its loss saves nothing: busy).
	if k ~= f.psFor then
		busy = true
		for _, e in ipairs({ f.Name, f.Items, f.Match }) do e:ClearFocus() end
		busy = false
	end
	f.Head:SetText(Cat.Name(k))
	f.Kind:SetText(custom and "A group of your own" or ("Built-in group" .. (Cat.Name(k) ~= Cat.OwnName(k) and " (" .. Cat.OwnName(k) .. ")" or "")))
	ns.SetEnabled(f.Up, order[1] ~= k, "First already.")
	ns.SetEnabled(f.Down, order[#order] ~= k, "Last already.")
	if not f.Name:HasFocus() then f.Name:SetText(Cat.Name(k)) end
	f.NameHelp:SetText(custom and "" or "Leave it empty for its own name.")
	W.SetButtonText(f.Colour, COLOR_NAMES[Cat.Color(k)] or "Default")
	W.Color(f.Colour.Swatch, Cat.Color(k) or (k == "empty" and "text" or "accent"))
	-- The items list (not Recent or Empty: the bags fill those).
	f.ItemsWell:SetShown(listable)
	f.ItemsHint:SetShown(listable)
	f.NoItems:SetShown(not listable)
	if listable then
		local text = itemsText(k)
		local typing = f.Items:HasFocus()
		f.Items:SetText(text)
		f.Items.psLoaded = f.Items:GetText() or text
		f.Items:SetCursorPosition(typing and #text or 0)
	else
		f.Items.psLoaded = nil
	end
	-- The rule, at the foot: a custom group's search, a built-in group's own
	-- test (Reset puts it back); none for Other and Empty. The items box takes the room left.
	local ruled = custom or Cat.HasRule(k)
	for _, r in ipairs(f.MatchParts) do r:SetShown(ruled) end
	f.Reset:SetShown(ruled and not custom)
	f.MatchHelp:SetText(custom and f.MatchHelp.psCustom or f.MatchHelp.psBuiltin)
	if ruled and not f.Match:HasFocus() then f.Match:SetText(custom and (db.custom[k].search or "") or Cat.Rule(k) or "") end
	if not custom then ns.SetEnabled(f.Reset, Cat.RuleChanged(k), "Its own rule already (" .. (Cat.DefaultRule(k) or "") .. ").") end
	local h = f.psContentH - ITEMS_Y - 18 - HINT_H - TOP - (ruled and (SEARCH_H + 16) or 0)
	f.ItemsWell:SetHeight(h)
	f.Items:SetHeight(h)
	f.psFor = k
end

local NO_DELETE = { other = "Other catches every item no group takes.", empty = "Empty shows your free slots." }

function paint()
	local order = Cat.Visible()
	if not (sel and Cat.Exists(sel) and not Cat.Hidden(sel)) then sel = order[1] end
	local categories = ns.BagsDB().view == "categories"
	W.ShellTitle(f, "Bag groups", categories and "Shift-click items in your bags into a group's list."
		or "The bags sort into these with \"Sort into categories\" in their menu.")
	paintList(order)
	paintEditor(order)
	ns.SetEnabled(f.footerButtons.left[1], Cat.CanDelete(sel), NO_DELETE[sel])
end

local function newGroup()
	commit()
	for _, e in ipairs({ f.Name, f.Items, f.Match }) do e:ClearFocus() end
	local name, n = "New group", 1
	local taken = {}
	for _, k in ipairs(Cat.Order()) do taken[Cat.Name(k)] = true end
	while taken[name] do n = n + 1; name = "New group " .. n end
	sel = Cat.Add(name, "")
	paint()
	ns.BagsRethink()
	f.Name:SetFocus()
	f.Name:HighlightText()
end

-- Deletes group `k` once asked (the footer, the bags' heading menu): a
-- custom group for good, a built-in one set aside (restored from the
-- window's menu or the bags'); `after()` then.
function ns.AskDeleteGroup(k, after)
	if not Cat.CanDelete(k) then return end
	W.Modal({ title = "Delete " .. Cat.Name(k) .. "?", action = "Delete", danger = true,
		text = Cat.IsCustom(k) and "Its items go to the next group that fits, or Other."
			or "Its items go to the next group that fits, or Other. Restore it from the window's menu.",
		onAccept = function()
			Cat.Delete(k)
			ns.BagsRethink()
			if after then after() end
		end })
end

local function deleteGroup()
	local k = sel
	if not Cat.CanDelete(k) then return end
	commit()
	local order, next_ = Cat.Visible()
	for i, x in ipairs(order) do if x == k then next_ = order[i + 1] or order[i - 1] end end
	ns.AskDeleteGroup(k, function()
		sel = next_
		if f:IsShown() then paint() end
	end)
end

local function restore(keys)
	commit()
	for _, k in ipairs(keys) do Cat.Restore(k) end
	if #keys == 1 then sel = keys[1] end
	ns.BagsRethink()
	paint()
end

-- The window's "..." menu: the built-in groups taken away all at once (only
-- one's own, Other and Empty left), or each deleted one restored.
local function windowMenu(b)
	if W.MenuShown(b) then return W.HideMenu() end
	local live, dead = {}, {}
	for _, k in ipairs(Cat.Builtins()) do
		if Cat.Hidden(k) then dead[#dead + 1] = k else live[#live + 1] = k end
	end
	local items = {}
	if #live > 0 then
		items[#items + 1] = { text = "Remove built-in groups", icon = "trash", tip = "Deletes every built-in group but Other and Empty, so only your own groups sort the bags.",
			onClick = function()
				commit()
				W.Modal({ title = "Remove the built-in groups?", action = "Remove", danger = true,
					text = "Every built-in group but Other and Empty is deleted: their items go to your own groups, or Other. Restore them from this menu.",
					onAccept = function()
						for _, k in ipairs(live) do Cat.Delete(k) end
						ns.BagsRethink()
						if f:IsShown() then paint() end
					end })
			end }
	end
	if #dead > 0 then
		items[#items + 1] = { text = "Restore built-in groups", heading = true, disabled = true }
		for _, k in ipairs(dead) do
			items[#items + 1] = { text = "Restore " .. Cat.Name(k), onClick = function() restore({ k }) end }
		end
		if #dead > 1 then items[#items + 1] = { text = "Restore all", icon = "reset", onClick = function() restore(dead) end } end
	end
	W.ShowMenu(b, items, { minWidth = 200, short = true })
end

local function move(delta)
	commit()
	if Cat.Move(sel, delta) then ns.BagsRefresh(); paint() end
end

local function colourMenu(b)
	if W.MenuShown(b) then return W.HideMenu() end
	local k, db = sel, ns.BagsDB()
	local rows_ = { { text = "Default", checked = not Cat.Color(k) or nil, onClick = function() db.colors[k] = nil; ns.BagsRefresh(); paint() end } }
	for _, c in ipairs(Cat.COLORS) do
		rows_[#rows_ + 1] = { text = c[2], color = c[1], checked = Cat.Color(k) == c[1] or nil, onClick = function() db.colors[k] = c[1]; ns.BagsRefresh(); paint() end }
	end
	W.ShowMenu(b, rows_, { minWidth = 140, short = true, point = "TOPLEFT", relPoint = "BOTTOMLEFT" })
end

local function label(parent, text, x, y)
	local t = W.Text(parent, "label", "textMuted")
	t:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
	t:SetText(text)
	return t
end

-- A field left saves (Enter and Escape leave it).
local function onLeave(e)
	e:HookScript("OnEditFocusLost", function()
		if busy then return end
		commit()
		if f:IsShown() then paint() end
	end)
end

-- The items box: a multi-line box scrolled in its well, following the
-- cursor (as Macros' body). Enter is a new line; Escape leaves it.
local function itemsBox(parent, w)
	local well = CreateFrame("Frame", nil, parent)
	well:SetSize(w, 120)
	Theme.Skin(well, "editbox")
	local sf = W.Scroll(well)
	sf:SetAllPoints(well)
	local e = W.ScrollChild(sf, CreateFrame("EditBox", nil, sf))
	well:EnableMouse(true)
	e:SetAutoFocus(false)
	e:SetMultiLine(true)
	e:SetSize(w, 120)
	e:SetTextInsets(10, 10, 8, 8)
	Theme.Font(e, "label")
	W.Color(e, "text")
	e:SetScript("OnEditFocusGained", function() Theme.SetFocused(well, true) end)
	e:SetScript("OnEditFocusLost", function() Theme.SetFocused(well, false) end)
	e:SetScript("OnEscapePressed", e.ClearFocus)
	e:SetScript("OnCursorChanged", function(_, _, y, _, h)
		local at, top, view = sf:GetVerticalScroll(), -(y or 0), well:GetHeight()
		local bottom = top + (h or 16) + 8
		if top < at then W.ScrollTo(sf, top) elseif bottom > at + view then W.ScrollTo(sf, bottom - view) end
	end)
	-- An item dropped on the box (or a click with one on the cursor) is listed, as on a heading.
	local function drop() if dropOn(sel) then return true end end
	well:SetScript("OnMouseUp", function() if not drop() then e:SetFocus() end end)
	well:SetScript("OnReceiveDrag", drop)
	e:SetScript("OnReceiveDrag", drop)
	e:HookScript("OnMouseUp", drop)
	onLeave(e)
	return e, well
end

local function build()
	f = ns.Shell(NAME, { width = WIDTH, height = HEIGHT, sidebar = 0 })
	ns.WindowTitle(f, "Bag groups")
	-- The "..." menu left of Close (ns.Compact lays it there, as ns.WindowMenu's; no module, so not ns.WindowMenu).
	f.psMenu = W.IconButton(f.Header, "menu", 28, "Menu", function(self) windowMenu(self) end)
	-- Off Polestar's layer, as the bags (opened beside them, shown while Polestar is hidden too); before CloseOnEscape.
	ns.OffLayer(f)
	ns.Plain(f)
	ns.Compact(f)
	Polestar.CloseOnEscape(NAME)
	f.Search:Hide() -- the shell's own (ours is f.Match, the group's search)
	f.psRows = rows
	W.ShellTabs(f, {})
	ns.Footer(f, { { label = "Delete group", onClick = deleteGroup } }, { { label = "New group", onClick = newGroup, opts = { primary = true } } })
	W.ShellBody(f, 0)
	local c, pad = f.Content, f.psPad
	f.psContentH = HEIGHT - 2 - f.psHead - f.psFootH
	-- Left: every group, in the window's order.
	f.List = W.Scroll(c)
	f.List:SetPoint("TOPLEFT", c, "TOPLEFT", pad, -TOP)
	f.List:SetSize(LIST_W, f.psContentH - 2 * TOP)
	local rule = ns.Crisp(W.Divider(c, true))
	rule:SetPoint("TOPLEFT", f.List, "TOPRIGHT", GAP / 2, 0)
	rule:SetPoint("BOTTOMLEFT", f.List, "BOTTOMRIGHT", GAP / 2, 0)
	-- Right: the picked group.
	local x = pad + LIST_W + GAP
	local w = f.BodyWidth - LIST_W - GAP
	f.Head = W.Text(c, "heading", "text")
	f.Head:SetPoint("TOPLEFT", c, "TOPLEFT", x, -TOP)
	f.Head:SetWidth(w - 64)
	f.Head:SetJustifyH("LEFT")
	f.Head:SetWordWrap(false)
	f.Kind = W.Text(c, "small", "textDim")
	f.Kind:SetPoint("TOPLEFT", f.Head, "BOTTOMLEFT", 0, -4)
	f.Down = W.IconButton(c, "chevron-down", 28, "Move later", function() move(1) end)
	f.Down:SetPoint("TOPRIGHT", c, "TOPLEFT", x + w, -TOP + 2)
	f.Up = W.IconButton(c, "chevron-up", 28, "Move earlier", function() move(-1) end)
	f.Up:SetPoint("RIGHT", f.Down, "LEFT", -4, 0)
	label(c, "Name", x, NAME_Y)
	f.Name = ns.TextField(c, w, 60)
	f.Name:SetPoint("TOPLEFT", c, "TOPLEFT", x, -(NAME_Y + 18))
	onLeave(f.Name)
	f.NameHelp = W.Text(c, "small", "textDim")
	f.NameHelp:SetPoint("TOPRIGHT", c, "TOPLEFT", x + w, -(NAME_Y + 2))
	-- Colour (a menu of the heading palette).
	label(c, "Colour", x, LOOK_Y)
	f.Colour = W.Button(c, "Default", function(self) colourMenu(self) end, { width = 150 })
	f.Colour:SetPoint("TOPLEFT", c, "TOPLEFT", x, -(LOOK_Y + 18))
	-- The colour's dot left of the label (the label nudged right by half of it and its gap: W.SetButtonText's psLabelX).
	f.Colour.psLabelX = 9
	f.Colour.Swatch = f.Colour:CreateTexture(nil, "OVERLAY")
	f.Colour.Swatch:SetTexture(Theme.Media("disc-16"))
	f.Colour.Swatch:SetSize(10, 10)
	f.Colour.Swatch:SetPoint("RIGHT", f.Colour.Label, "LEFT", -8, 0)
	-- The items list.
	label(c, "Items", x, ITEMS_Y)
	f.ItemsHint = W.Text(c, "small", "textDim")
	f.ItemsHint:SetPoint("TOPLEFT", c, "TOPLEFT", x, -(ITEMS_Y + 18))
	f.ItemsHint:SetWidth(w)
	f.ItemsHint:SetJustifyH("LEFT")
	f.ItemsHint:SetWordWrap(true)
	f.ItemsHint:SetText("One item per line, kept in this group before any search: shift-click an item in your bags, drop one here, or type its name.")
	f.Items, f.ItemsWell = itemsBox(c, w)
	f.ItemsWell:SetPoint("TOPLEFT", c, "TOPLEFT", x, -(ITEMS_Y + 18 + HINT_H))
	f.NoItems = W.Text(c, "default", "textMuted")
	f.NoItems:SetPoint("TOPLEFT", c, "TOPLEFT", x, -(ITEMS_Y + 18))
	f.NoItems:SetWidth(w)
	f.NoItems:SetJustifyH("LEFT")
	f.NoItems:SetWordWrap(true)
	f.NoItems:SetText("The bags fill this group themselves: it lists no items.")
	-- The rule (a custom group's search, a built-in group's test), at the foot.
	local sy = f.psContentH - TOP - SEARCH_H
	local searchLabel = label(c, "Items matching", x, sy)
	f.Reset = W.Button(c, "Reset", function()
		local k = f.psFor
		if not (k and Cat.HasRule(k)) then return end
		commit()
		local changed = Cat.ResetRule(k)
		f.Match:SetText(Cat.Rule(k) or "") -- before the regroup, whose refresh saves the field again
		if changed then ns.BagsRethink() end
		paint()
	end, { ghost = true, height = 22 })
	f.Reset:SetPoint("BOTTOMRIGHT", c, "TOPLEFT", x + w, -(sy + 16))
	f.Reset.psTip = "Back to its own rule."
	f.Match = ns.TextField(c, w, 200)
	f.Match:SetPoint("TOPLEFT", c, "TOPLEFT", x, -(sy + 18))
	onLeave(f.Match)
	local help = W.Text(c, "small", "textDim")
	help:SetPoint("TOPLEFT", f.Match, "BOTTOMLEFT", 0, -8)
	help:SetWidth(w)
	help:SetJustifyH("LEFT")
	help:SetWordWrap(true)
	help.psCustom = "Items matching the search join this group before the built-in ones. Words search the name and kind; also #armor, q>rare, ilvl>50, ilvl20-30, boe, bop, soulbound, account, ! (not), & (and), | (or), ( ) to group."
	help.psBuiltin = "Items matching this rule join the group after your own groups, in the built-in order (Quest items before Junk, so a grey quest item is never junk). Empty: only its listed items. Same words as a search: #armor, q>rare, ilvl>50, boe, ! (not), & (and), | (or), ( )."
	help:SetText(help.psCustom)
	f.MatchHelp = help
	f.MatchParts = { searchLabel, f.Match, help }
	-- An item link shift-clicked while the items box has the keys goes in on
	-- a line of its own, as the stock ChatFrameUtil.InsertLink puts one into
	-- the macro body (a post-hook: the game's insert runs first, and puts it
	-- nowhere while no chat line is open).
	if ChatFrameUtil and ChatFrameUtil.InsertLink then hooksecurefunc(ChatFrameUtil, "InsertLink", function(text)
		local e = f.Items
		if not (e:IsVisible() and e:HasFocus()) or type(text) ~= "string" or not text:find("item:", 1, true) then return end
		if ChatFrameUtil.GetActiveWindow and ChatFrameUtil.GetActiveWindow() then return end
		local at, body = e:GetCursorPosition() or 0, e:GetText() or ""
		e:Insert(((at > 0 and body:sub(at, at) ~= "\n") and "\n" or "") .. text .. "\n")
	end) end
	-- A link the box waited for: the box filled again (not while typed in: it is saved on leaving).
	events = CreateFrame("Frame")
	events:SetScript("OnEvent", function(self, _, id)
		if not waiting[id] then return end
		waiting[id] = nil
		if not next(waiting) then self:UnregisterEvent("GET_ITEM_INFO_RECEIVED") end
		if f:IsShown() and not f.Items:HasFocus() then paint() end
	end)
	-- Closing saves what was typed.
	f:HookScript("OnHide", function()
		commit()
		wipe(waiting)
		events:UnregisterEvent("GET_ITEM_INFO_RECEIVED")
	end)
end

-- The groups changed elsewhere (a heading's menu, an item dropped on a
-- heading, the bags' regroup): drawn again, what was typed saved first.
function ns.BagGroupsRefresh()
	if busy or not (f and f:IsShown()) then return end
	commit()
	paint()
end

-- Opens the window on group `k` (else the one picked last, else the first);
-- `new`: on a new group of one's own, its name field taking the keys. Beside
-- the bags when they show (dragged, it stays where it is left until it closes).
function ns.ShowBagGroups(k, new)
	if not f then build() end
	if f:IsShown() then commit() end
	if k and Cat.Exists(k) then sel = k end
	if not f:IsShown() then
		local bags = _G.PolestarUIBags
		f:ClearAllPoints()
		if bags and bags:IsShown() then
			f:SetPoint("BOTTOMRIGHT", bags, "BOTTOMLEFT", -12, 0)
		else
			f:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
		end
	end
	paint()
	f:Show()
	if new then newGroup() end
end
