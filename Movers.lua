-- Places of our own movable pieces (docs/movers.md): the Bags and each bag's
-- window, the loot window, the loot feed. Each piece's place is kept per Edit
-- Mode layout, PolestarUIDB.places[layout][key] = { point, relPoint, x, y,
-- scale = s } (UIParent's units; scale absent at 1), and moved in Polestar's
-- Move frames (Polestar.Movers; nothing of Polestar edited). Edit Mode's
-- active layout is only read here (EditModeManagerFrame:GetActiveLayoutInfo;
-- the game's own pieces in Move frames: Modules/EditModeMovers.lua). A layout seen
-- for the first time starts as a copy of the one before, so nothing jumps;
-- after that, each layout keeps its own. /pui move and the settings' buttons
-- open the mode; the game's Edit Mode neither opens nor closes it.

local ADDON, ns = ...
local W, Theme = Polestar.Widgets, Polestar.Theme

local pieces, order, after = {}, {}, {}
local panels = {} -- key -> what a right-click on its box sets: a piece of ours, or ns.MoverPanel's
local scaleOwner = {} -- scale key -> the piece that keeps it for Revert (pieces can share one: the bags)
local active -- the layout key places are read from and written to

-- The active Edit Mode layout's key: its name (a character's: with the
-- character, whose names can repeat); nil before Edit Mode knows it.
-- A layout's key from its name and type (Layouts.lua writes places under it).
function ns.LayoutKey(name, layoutType)
	local T = Enum and Enum.EditModeLayoutType
	if T and T.Character and layoutType == T.Character then
		name = name .. " (" .. tostring(ns.PlayerText(UnitName) or "?") .. "-" .. tostring(GetRealmName and GetRealmName() or "?") .. ")"
	end
	return name
end

local function layoutKey()
	local E = EditModeManagerFrame
	local info = E and E.GetActiveLayoutInfo and E:GetActiveLayoutInfo()
	local name = info and info.layoutName
	if type(name) ~= "string" or name == "" then return nil end
	return ns.LayoutKey(name, info.layoutType)
end

local function copy(t)
	local c = {}
	for k, v in pairs(t) do c[k] = type(v) == "table" and copy(v) or v end
	return c
end

local function layout()
	local all = PolestarUIDB.places
	all[active] = all[active] or {}
	return all[active]
end

-- The saved place of `key` in the active layout: point, relPoint, x, y
-- (UIParent's units), or nil (its default).
function ns.Placed(key)
	local p = layout()[key]
	if p and p[1] then return p[1], p[2], p[3], p[4] end
end

local function ratio(f) return f:GetEffectiveScale() / UIParent:GetEffectiveScale() end

local known -- Edit Mode has said its active layout (follow)

local function save(key, point, rel, x, y)
	local t = layout()
	local s = t[key] and t[key].scale
	t[key] = { point, rel, x, y, scale = s }
end

-- A piece with o.seed and no place in the active layout takes the seed's
-- (the unit frames: where the stock frame stands, read once). Before Edit
-- Mode has said its layout the stock frames may not stand where it puts
-- them yet: such a seed is `early`, dropped and taken again once it says.
local function seed(p)
	local point, rel, x, y, s = p.seed()
	if not point then return end
	save(p.key, point, rel, x, y)
	local e = layout()[p.key]
	if s and s ~= 1 and not e.scale then e.scale = s end
	e.early = not known or nil
end

local function apply(p)
	local f = p.frame
	local on = not p.enabled or p.enabled()
	if on and p.seed and not ns.Placed(p.key) then seed(p) end
	if p.scaled == true or (p.scaled and p.scaled()) then f:SetScale(ns.PlaceScale(p.key)) end
	if not on then return end
	local point, rel, x, y = ns.Placed(p.key)
	if not point then point, rel, x, y = p.default() end
	local k = ratio(f)
	p.applying = true
	f:ClearAllPoints()
	f:SetPoint(point, UIParent, rel, x / k, y / k)
	p.applying = nil
end

local function place(p)
	-- Moving a protected frame (or one holding secure children) waits for the fight's end.
	if InCombatLockdown() and p.frame.IsProtected and p.frame:IsProtected() then
		return ns.AfterCombat(function() apply(p) end, "place:" .. p.key)
	end
	apply(p)
end

-- Every piece where the active layout keeps it, then the ns.OnPlaces callers.
local function placeAll()
	for _, key in ipairs(order) do place(pieces[key]) end
	for _, fn in ipairs(after) do fn() end
	-- The boxes (and our panel's values) are the last layout's.
	if ns.Moving() and Polestar.Movers.Refresh then Polestar.Movers.Refresh() end
end

-- fn() after every piece is placed again (a layout switch): Bags restacks.
function ns.OnPlaces(fn) after[#after + 1] = fn end

-- Sets `key`'s place in the active layout (UIParent's units) and puts it there.
function ns.SetPlace(key, point, rel, x, y)
	save(key, point, rel, x, y)
	if pieces[key] then place(pieces[key]) end
end

-- A piece's scale in the active layout (1 unless set).
function ns.PlaceScale(key)
	local p = layout()[key]
	return p and p.scale or 1
end
function ns.SetPlaceScale(key, s)
	local t = layout()
	if s == 1 then s = nil end
	if t[key] then t[key].scale = s elseif s then t[key] = { scale = s } end
	if pieces[key] then place(pieces[key]) end
end

-- A piece as Move frames keeps it for Revert and Discard: its place (nil: the
-- default), its size (or all its `keep` holds), its scale. A shared scale is kept by one piece only, or
-- another's older copy could undo the revert.
local function stateOf(p)
	local e, t = layout()[p.key], {}
	if e and e[1] then t.place = { e[1], e[2], e[3], e[4], early = e.early } end
	if p.keep then t.kept = p.keep.save() elseif p.resize then t.size = { p.resize.get() } end
	if p.scaleKey and scaleOwner[p.scaleKey] == p.key then t.scale = ns.PlaceScale(p.scaleKey) end
	return t
end

-- Back to such a state; nil: every default.
local function restoreState(p, v)
	v = v or { scale = 1 }
	local t, at = layout(), v.place
	local s = t[p.key] and t[p.key].scale
	if at then
		-- An early seed is only early until Edit Mode has said its layout.
		t[p.key] = { at[1], at[2], at[3], at[4], scale = s, early = not known and at.early or nil }
	else
		t[p.key] = s and { scale = s } or nil
	end
	local r = p.resize
	if p.keep then
		p.keep.restore(v.kept)
	elseif r then
		if v.size then r.set(v.size[1], v.size[2]) else r.set(r.w, r.h) end
	end
	place(p)
	-- Last, and through ns: Bags' wrap rescales and restacks its windows.
	if p.scaleKey then ns.SetPlaceScale(p.scaleKey, v.scale or ns.PlaceScale(p.scaleKey)) end
	if p.done then p.done() end
end

-- The panel of a box whose spec is not ns.Place's (Modules/EditModeMovers.lua):
-- o = { label, page (nil: no Its settings button), note = a dim line under the
-- rows, done = fn (as resize.done), loose = fn (true: something else places
-- it, so a size change leaves its corner alone), sliders = fn -> { { key, label,
-- help?, min, max, step, format (a string or fn), get = fn -> v, set = fn(v),
-- default = fn -> v (nil: set(nil)), shown = fn?, hold = fn(on)? (pressed, let go) } } }. A row may
-- also be of kind = "toggle" or "dropdown" (choices = a list of { value, text }, or
-- a function giving one), and `look` (no size: Reset size leaves it alone).
function ns.MoverPanel(key, o)
	panels[key] = { key = key, label = o.label or key, page = o.page, note = o.note, done = o.done, loose = o.loose, sliders = o.sliders }
end

-- ns.Place(key, frame, o): `frame` placed from the active layout's place, else
-- o.default() -> point, relPoint, x, y (UIParent's units), and moved in
-- Polestar's Move frames. o = { label, default, size = fn -> w, h (its box
-- while it has no size), enabled = fn (false: not placed by us, no box),
-- anchor = fn -> point, relPoint (a move's point), scaled = true (a scale of
-- its own, ns.SetPlaceScale; or a function: scaled only while it answers
-- true), seed = fn -> point, relPoint, x, y, scale? (its first place in a
-- layout that has none, saved; else default), fixedSize, dragged = true (the player drags
-- it: a point set on it by the drag, TOPLEFT off UIParent's BOTTOMLEFT as
-- ns.DragWindow and the bag windows' drop set it, is kept as its place; the
-- points we set are not), scaleKey = the key its scale is kept under (its own
-- while `scaled`; the bags share one), resize = its width and height, page = the
-- module key whose settings tab its panel opens }. -> place(): puts it there again.
-- A right-click on its box opens the panel: a slider for the scale of scaleKey,
-- and for resize = { get = fn -> w, h (the piece's own units), set = fn(w, h)
-- (light: runs at each step of a slider's drag), w, h (the default), minW, maxW,
-- minH, maxH (the screen's size at most), fixedH = fn (true: no height to set
-- now), help (the sliders' tooltip), done = fn (once the panel closes, and after
-- a revert) }. rows = fn -> more rows (as ns.MoverPanel's sliders): before the
-- scale, those marked `look` after it; `inside`: it changes no size of the box.
-- keep = { save = fn -> value, restore = fn(value; nil: the defaults) }: what Revert
-- and Discard put back in place of the size (that and what the rows set).
function ns.Place(key, f, o)
	local p = { key = key, label = o.label or key, page = o.page, frame = f, default = o.default, enabled = o.enabled, scaled = o.scaled, seed = o.seed,
		resize = o.resize, more = o.rows, keep = o.keep, scaleKey = o.scaleKey or o.scaled and key or nil }
	if p.scaleKey and not scaleOwner[p.scaleKey] then scaleOwner[p.scaleKey] = key end
	if not pieces[key] then order[#order + 1] = key end
	pieces[key], p.done = p, o.resize and o.resize.done
	panels[key] = (p.resize or p.scaleKey or p.more) and p or nil -- else Polestar's own menu
	if o.dragged then
		hooksecurefunc(f, "SetPoint", function(_, point, rel, relPoint, x, y)
			if p.applying or not (point == "TOPLEFT" and rel == UIParent and relPoint == "BOTTOMLEFT") then return end
			local k = ratio(f)
			save(key, point, relPoint, x * k, y * k)
		end)
	end
	place(p)
	local Movers = Polestar.Movers
	if Movers then
		Movers.Register({ key = key, label = o.label or key, frame = function() return f end, enabled = o.enabled,
			size = o.size, fixedSize = o.fixedSize, anchor = o.anchor, settings = "polestarui",
			get = function()
				local point, rel, x, y = ns.Placed(key)
				if point then return point, rel, x, y end
				return o.default()
			end,
			set = function(point, rel, x, y)
				save(key, point, rel, x, y)
				place(p)
			end,
			reset = function()
				local s = layout()[key] and layout()[key].scale
				layout()[key] = s and { scale = s } or nil
				place(p)
			end,
			save = function() return stateOf(p) end,
			restore = function(v) restoreState(p, v) end })
	end
	return function() place(p) end
end

-- The layout Edit Mode now has active: a new one copies the last one's places.
-- The first time it says one, early seeds (seed) are taken again.
local function follow()
	local key = layoutKey()
	if not key or (key == active and known) then return end
	known = true
	local all = PolestarUIDB.places
	if key ~= active then
		if not all[key] then all[key] = copy(all[active] or {}) end
		active = key
		PolestarUIDB.placesLayout, PolestarUICharDB.placesLayout = key, key
	end
	-- layout(): a layout first seen at login (active already its key) has no table yet.
	for k, v in pairs(layout()) do
		if type(v) == "table" and v.early then all[active][k] = nil end
	end
	placeAll()
end

-- Today's places (PolestarUIDB.pos, kept one more release for a downgrade)
-- into the active layout, once: the bag windows' were in their own units
-- (the Menu scale), the feed's off UIParent's bottom right.
local function migrate()
	if PolestarUIDB.placesVersion == 1 then return end
	local t, W = layout(), Polestar.Widgets
	-- Both from Polestar 0.4.3; before it, windows drew at the setting itself.
	local k = W.ScaleSetting and W.ScaleSetting("ui.menuScale") or tonumber(Polestar.Get("ui.menuScale")) or 1
	k = k * (W.SETTINGS_SCALE_BASE or 1)
	for name, v in pairs(PolestarUIDB.pos or {}) do
		if type(v) == "table" and v[1] and v[2] and not t[name] then
			if name == "PolestarUILootFeed" then
				t[name] = { "BOTTOMRIGHT", "BOTTOMRIGHT", v[1], v[2] }
			elseif name:find("^PolestarUIBags") then
				t[name] = { "TOPLEFT", "BOTTOMLEFT", v[1] * k, v[2] * k }
			end
		end
	end
	-- The loot window followed the stock LootFrame's Edit Mode place: read once, when it first shows (Loot.lua).
	PolestarUIDB.lootSeed = true
	PolestarUIDB.placesVersion = 1
end

---------------------------------------------------------------------------
-- The mode's doors: /pui move, the settings' buttons
---------------------------------------------------------------------------

function ns.MoveMode()
	local Movers = Polestar.Movers
	if not (Movers and Movers.Unlock) then return ns.Say("Move frames needs Polestar's settings (Polestar_Options).") end
	if InCombatLockdown() then return ns.Say("Not in combat.") end
	Movers.Unlock()
end

function ns.LockMoveMode()
	local Movers = Polestar.Movers
	if Movers and Movers.Lock then Movers.Lock() end
end

-- While the mode's boxes show (any door: ours, Polestar's /polestar unlock,
-- its settings), pieces that are empty at rest show a sample (Loot, the loot
-- feed). Polestar.Movers sends no signal, so: its root frame (PolestarMovers,
-- built on the first unlock) shown or hidden. Its file loads on demand and
-- puts its own Unlock in place, so ours hooks that one on ADDON_LOADED; the
-- hook finds the root once it exists. A fight's pause hides the root too.
local moveFns, moving, hookedRoot, hookedMode = {}, false, false, false

-- fn(on) as the mode's boxes show (true) and go (false).
function ns.OnMoveMode(fn) moveFns[#moveFns + 1] = fn end
function ns.Moving() return moving end

-- Dev only (the live bridge's tools/live/hud.lua): every sample and stand-in
-- without the mode's boxes. The callbacks run as the mode opening would run
-- them; off hands them the mode's own state. ns.ShowingAll() lets the unit
-- frames stand in where the mode would not (party while raid-style, a group
-- placed by Edit Mode). Out of combat only; nothing calls it in the addon.
local showingAll = false
function ns.ShowingAll() return showingAll end
function ns.ShowAll(on)
	if InCombatLockdown() then return false end
	showingAll = on and true or false
	for _, fn in ipairs(moveFns) do fn(showingAll or moving) end
	return true
end

---------------------------------------------------------------------------
-- A right-click on one of our boxes: a small panel of ours in place of
-- Polestar's menu, as Edit Mode's settings for a system: sliders for the
-- piece's width, height and scale, its other options, and that menu's actions. The box's top left
-- corner stays put, whatever point its place is kept at.
---------------------------------------------------------------------------

local PANEL_W, PANEL_PAD, PANEL_HEAD, ROW_H, BUTTON_H, PANEL_GAP = 320, 16, 40, 32, 28, 12

local panel -- built on the first right-click; panel.psPiece: whose it is while shown
local wrapped = {} -- box -> true once its right-click is ours

local floor, min, max, abs = math.floor, math.min, math.max, math.abs

-- Another window on the same scale (the bags): its box changes too.
local function sharesScale(p)
	if not p.scaleKey then return false end
	for key, o in pairs(pieces) do
		if key ~= p.key and o.scaleKey == p.scaleKey then return true end
	end
end

-- Runs apply() (the piece's new size) and puts the box's top left back where it
-- was; MoveTo saves that at the piece's own anchor point. The corner is kept
-- from the first change, not read back each time: a box clamped at the
-- screen's edge would creep away over a slider's drag. Moved by anything else
-- since, its corner is read anew. `inside`: only what is in the box changes, so
-- its place is left alone.
local function change(p, apply, inside)
	if InCombatLockdown() then return end
	local Movers = Polestar.Movers
	p.changed = true
	if p.loose and p.loose() then
		apply()
		return Movers.Refresh()
	end
	if inside then
		apply()
		return Movers.Refresh()
	end
	local left, bottom, _, high = Movers.Rect(p.key)
	local at = p.corner
	if not at or abs(left - at.nowLeft) > 0.5 or abs(bottom + high - at.nowTop) > 0.5 then
		at = { left = left, top = bottom + high }
		p.corner = at
	end
	apply()
	_, _, _, high = Movers.Rect(p.key)
	Movers.MoveTo(p.key, at.left, at.top - high)
	left, bottom, _, high = Movers.Rect(p.key)
	at.nowLeft, at.nowTop = left, bottom + high
	if p.more or sharesScale(p) then Movers.Refresh() end -- its other rows, the other boxes
end

-- The piece's full pass, once its sliders are done with.
local function finish(p)
	if not (p and p.changed) then return end
	p.changed = nil
	if p.done then p.done() end
end

local function percent(v) return ("%d%%"):format(floor(v * 100 + 0.5)) end

-- An ns.Place piece's rows: its width and height, its scale, and its own (o.rows).
local function placeSliders(p)
	local t, r = {}, p.resize
	if r then
		local k = ratio(p.frame)
		t[1] = { key = "w", label = "Width", help = r.help, min = r.minW, max = min(r.maxW, floor(UIParent:GetWidth() / k)), step = 1, format = "%d",
			get = function() return floor((r.get()) + 0.5) end,
			set = function(v) r.set(v, select(2, r.get())) end,
			default = function() return r.w end }
		t[2] = { key = "h", label = "Height", help = r.help, min = r.minH, max = min(r.maxH, floor(UIParent:GetHeight() / k)), step = 1, format = "%d",
			get = function() return floor(select(2, r.get()) + 0.5) end,
			set = function(v) r.set((r.get()), v) end,
			default = function() return r.h end,
			shown = function() return not (r.fixedH and r.fixedH()) end }
	end
	if p.scaleKey then
		t[#t + 1] = { key = "scale", label = "Scale", min = 0.5, max = 2, step = 0.05, format = percent, -- as the settings' sliders
			get = function() return ns.PlaceScale(p.scaleKey) end,
			set = function(v) ns.SetPlaceScale(p.scaleKey, floor(v * 100 + 0.5) / 100) end,
			default = function() return 1 end }
	end
	local at = p.scaleKey and #t or #t + 1 -- the sizes among its own go here, before the scale
	for _, s in ipairs(p.more and p.more() or {}) do
		if s.look then
			t[#t + 1] = s
		else
			table.insert(t, at, s)
			at = at + 1
		end
	end
	return t
end

-- The control of one row; set(nil), a right-click: its default.
local function control(s, set)
	local opts = { get = s.get, set = set }
	if s.kind == "toggle" then return W.Toggle(panel, s.label, nil, s.help, nil, opts) end
	if s.kind == "dropdown" then
		opts.reset = true
		return W.Dropdown(panel, s.label, nil, s.choices, s.help, nil, opts)
	end
	return W.Slider(panel, s.label, nil, s.min, s.max, s.step, s.format, s.help, nil, opts)
end

-- A piece's rows, made once each: a slider keeps its own limits, and the
-- settings window's Undo can hold a reset one's setter.
local function rowsOf(p)
	if p.rows then return p.rows end
	p.rows = {}
	for i, s in ipairs(p.sliders and p.sliders() or placeSliders(p)) do
		local row = control(s, function(v)
			change(p, function() if v == nil then v = s.default() end s.set(v) end, s.look or s.inside)
		end)
		W.CompactRow(row, { height = ROW_H })
		row.psKey, row.psSpec = s.key, s
		if s.hold then
			row.Slider:HookScript("OnMouseDown", function() s.hold(true) end)
			row.Slider:HookScript("OnMouseUp", function() s.hold(false) end)
		end
		p.rows[i] = row
	end
	return p.rows
end

local function rowOn(row) return not row.psSpec.shown or row.psSpec.shown() end

local layPanel
local function refreshPanel()
	if not (panel and panel:IsShown()) then return end
	local moved
	for _, row in ipairs(rowsOf(panel.psPiece)) do
		row:Refresh()
		if row:IsShown() ~= (rowOn(row) and true or false) then moved = true end
	end
	if moved then layPanel() end
end

local function buildPanel()
	panel = CreateFrame("Frame", "PolestarUIMoverPanel", PolestarMovers) -- goes with the mode's boxes
	panel:Hide()
	panel:SetFrameLevel(PolestarMovers:GetFrameLevel() + 450) -- over the boxes, their guides and the bar
	panel:SetClampedToScreen(true)
	panel:EnableMouse(true)
	panel:EnableMouseWheel(true) -- none of it reaches the boxes under it
	panel:SetScript("OnMouseWheel", function() end)
	panel.psMenu = true -- an opaque ground, as Polestar's own menus
	Theme.Skin(panel, "panel")
	panel.Title = W.Text(panel, "heading", "text")
	panel.Title:SetPoint("LEFT", panel, "TOPLEFT", PANEL_PAD, -PANEL_HEAD / 2)
	panel.Title:SetPoint("RIGHT", panel, "TOPRIGHT", -(PANEL_PAD + 28), -PANEL_HEAD / 2)
	panel.Close = W.IconButton(panel, "close", 24, "Close", function() panel:Hide() end, 12)
	panel.Close:SetPoint("RIGHT", panel, "TOPRIGHT", -10, -PANEL_HEAD / 2)
	local wide = (PANEL_W - 2 * PANEL_PAD - 8) / 2
	local function button(text, onClick)
		return W.Button(panel, text, onClick, { width = wide, height = BUTTON_H })
	end
	panel.Size = button("Reset size", function()
		local p = panel.psPiece
		change(p, function()
			for _, row in ipairs(rowsOf(p)) do
				local s = row.psSpec
				if rowOn(row) and not s.look then s.set(s.default()) end
			end
		end)
		refreshPanel()
	end)
	-- A second click, as in Polestar's menu.
	panel.Place = W.Confirm(button("Reset position"), "Reset position", function() Polestar.Movers.Reset(panel.psPiece.key) end)
	panel.Place.psSetText = W.SetButtonText
	panel.Settings = button("Its settings", function() ns.ShowSettings(panel.psPiece.page) end)
	panel.HideBox = button("Hide this box", function() Polestar.Movers.HideBox(panel.psPiece.key) end)
	panel.Note = W.Text(panel, "caption", "textMuted")
	panel.Note:SetJustifyH("LEFT")
	-- Hidden with the mode's root, it would come back with it. A row's open list goes with it.
	panel:SetScript("OnHide", function(self)
		if self:IsShown() then self:Hide() end
		for _, row in ipairs(self.psRows or {}) do
			if row.psSpec.kind == "dropdown" and W.MenuShown(row.Button) then W.HideMenu() end
		end
		local p = self.psPiece
		self.psPiece = nil
		finish(p)
	end)
	-- Escape closes the panel alone (a row's open list first): over the mode's root it
	-- gets the key first, and hands on every other (the arrows nudge the selected box).
	panel:EnableKeyboard(true)
	panel:SetScript("OnKeyDown", function(self, key)
		local mine = key == "ESCAPE"
		if not InCombatLockdown() then self:SetPropagateKeyboardInput(not mine) end
		if not mine then return end
		if W.MenuShown() then W.HideMenu() else self:Hide() end
	end)
end

function layPanel()
	local p = panel.psPiece
	local y, sized = PANEL_HEAD, false
	for _, row in ipairs(rowsOf(p)) do
		local on = rowOn(row)
		row:SetShown(on)
		if on then
			sized = sized or not row.psSpec.look
			row:ClearAllPoints()
			row:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, -y)
			y = y + W.LayoutRow(row, PANEL_W)
			row:Refresh()
		end
	end
	panel.Note:SetShown(p.note ~= nil)
	if p.note then
		y = y + 6
		panel.Note:SetWidth(PANEL_W - 2 * PANEL_PAD)
		panel.Note:SetText(p.note)
		panel.Note:ClearAllPoints()
		panel.Note:SetPoint("TOPLEFT", panel, "TOPLEFT", PANEL_PAD, -y)
		y = y + panel.Note:GetStringHeight()
	end
	y = y + 12
	local n = 0
	for _, b in ipairs({ panel.Size, panel.Place, panel.Settings, panel.HideBox }) do
		local on = (b ~= panel.Size or sized) and (b ~= panel.Settings or p.page ~= nil)
		b:SetShown(on)
		if on then
			local right, down = n % 2, floor(n / 2)
			n = n + 1
			b:ClearAllPoints()
			b:SetPoint(right == 1 and "TOPRIGHT" or "TOPLEFT", panel, right == 1 and "TOPRIGHT" or "TOPLEFT",
				right == 1 and -PANEL_PAD or PANEL_PAD, -(y + down * (BUTTON_H + 8)))
		end
	end
	local lines = math.ceil(n / 2)
	panel:SetSize(PANEL_W, y + lines * BUTTON_H + (lines - 1) * 8 + PANEL_PAD)
end

-- Right of the box, else left of it, its top at the box's; set once: a box
-- that grows under a slider never moves the slider.
local function placePanel(b)
	local k = ratio(panel)
	local sw, sh = UIParent:GetWidth(), UIParent:GetHeight()
	local w, h = panel:GetWidth() * k, panel:GetHeight() * k
	local x = b.psLeft + b.psW + PANEL_GAP
	if x + w > sw then x = b.psLeft - PANEL_GAP - w end
	if x < 0 then x = max(0, sw - w) end -- as wide as the screen: over it
	local top = max(h, min(sh, b.psBottom + b.psH))
	panel:ClearAllPoints()
	panel:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / k, top / k)
end

local function openPanel(b)
	local p = panels[b.psKey]
	if InCombatLockdown() then return end
	if not panel then buildPanel() end
	if panel.psPiece ~= p then
		finish(panel.psPiece)
		for _, row in ipairs(panel.psRows or {}) do row:Hide() end
		-- A first click on Reset position was for the other box.
		panel.Place.psArmed = nil
		W.SetButtonText(panel.Place, "Reset position")
	end
	panel.psPiece, panel.psRows, p.corner = p, rowsOf(p), nil
	Polestar.Movers.Unlock(p.key) -- up already: selects the box, as Polestar's menu does
	W.HideTooltip(b)
	panel.Title:SetText(p.label)
	panel:SetScale(ns.MenuScale())
	layPanel()
	placePanel(b)
	panel:Show()
end

-- Our box's right-click, once per box; every other press stays Polestar's.
local function wrapBox(key)
	local p, b = panels[key], Polestar.Movers.Box(key)
	if not (p and b) or wrapped[b] then return end
	wrapped[b] = true
	local theirs = b:GetScript("OnMouseUp")
	b:SetScript("OnMouseUp", function(self, button, ...)
		if button ~= "RightButton" or IsShiftKeyDown() then return theirs(self, button, ...) end
		-- The mode's root ticks only while a box is dragged.
		if not PolestarMovers:GetScript("OnUpdate") then openPanel(self) end
	end)
	b:HookScript("OnHide", function(self)
		local shown = panel and panel.psPiece
		if shown and shown.key == self.psKey then panel:Hide() end
	end)
end

-- Movers.Rect runs each time a box is placed, the first included, whatever
-- made it (an unlock, a feature switched on, a hidden box back): so that is
-- where a new box is found. A Polestar without these: its own menu.
local function hookBoxes()
	local Movers = Polestar.Movers
	for _, fn in ipairs({ "Box", "Rect", "MoveTo", "Reset", "HideBox", "Refresh", "Revert" }) do
		if not Movers[fn] then return end
	end
	hooksecurefunc(Movers, "Rect", wrapBox)
	hooksecurefunc(Movers, "Refresh", refreshPanel)
	hooksecurefunc(Movers, "Revert", refreshPanel)
	Theme.OnChanged(function() if panel and panel:IsShown() then layPanel() end end, true)
end

local function moveShown()
	local root = _G.PolestarMovers
	local on = root and root:IsShown() and true or false
	if on == moving then return end
	moving = on
	if panel and not on then panel:Hide() end
	for _, fn in ipairs(moveFns) do fn(on) end
	-- The boxes were placed before the samples showed: fit them to the samples.
	local Movers = Polestar.Movers
	if on and Movers and Movers.Refresh then Movers.Refresh() end
end

local function hookRoot()
	local root = _G.PolestarMovers
	if hookedRoot or not root then return end
	hookedRoot = true
	root:HookScript("OnShow", moveShown)
	root:HookScript("OnHide", moveShown)
	moveShown()
end

local function hookMode()
	local Movers = Polestar.Movers
	if hookedMode or not (Movers and Movers.Unlock and C_AddOns.IsAddOnLoaded("Polestar_Options")) then return end
	hookedMode = true
	hooksecurefunc(Movers, "Unlock", hookRoot)
	hookBoxes()
	-- The root hangs on Polestar's layer; while the player has that hidden (Polestar's guide hidden) the root's
	-- Show/Hide run no OnShow/OnHide, so the calls that end or begin a session check the shown state too.
	-- A fight's pause (Polestar hides the root inside its own handler) has no call to hook: with the layer
	-- hidden it is missed, with the layer shown the OnHide hook sees it. No polling.
	for _, fn in ipairs({ "Unlock", "Lock", "Save" }) do
		if Movers[fn] then hooksecurefunc(Movers, fn, moveShown) end
	end
	hookRoot()
end

ns.AfterLogin(function()
	PolestarUIDB.places = PolestarUIDB.places or {}
	-- The layout this character had last (else the account's, else any saved): Edit Mode says its own only once
	-- loaded, and follow() then switches to it, a layout seen for the first time copying this one.
	active = PolestarUICharDB.placesLayout or PolestarUIDB.placesLayout or next(PolestarUIDB.places) or layoutKey() or "Default"
	migrate()
	follow()
	PolestarUIDB.placesLayout, PolestarUICharDB.placesLayout = active, active
	-- A layout switch, a reset, the login's first apply: read the next frame, once Edit Mode has its layout.
	Polestar.RegisterEvent("EDIT_MODE_LAYOUTS_UPDATED", function() C_Timer.After(0, follow) end)
	hookMode()
	Polestar.RegisterEvent("ADDON_LOADED", function(_, name) if name == "Polestar_Options" then hookMode() end end)
end)
