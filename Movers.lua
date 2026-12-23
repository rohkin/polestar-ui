-- Places of our own movable pieces (docs/movers.md): the Bags and each bag's
-- window, the loot window, the loot feed. Each piece's place is kept per Edit
-- Mode layout, PolestarUIDB.places[layout][key] = { point, relPoint, x, y,
-- scale = s } (UIParent's units; scale absent at 1), and moved in Polestar's
-- Move frames (Polestar.Movers; nothing of Polestar edited). Edit Mode's
-- active layout is only read (EditModeManagerFrame:GetActiveLayoutInfo):
-- nothing is ever written to Edit Mode or registered with it. A layout seen
-- for the first time starts as a copy of the one before, so nothing jumps;
-- after that, each layout keeps its own. /pui move and the settings' buttons
-- open the mode; the game's Edit Mode neither opens nor closes it.

local ADDON, ns = ...

local pieces, order, after = {}, {}, {}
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
-- points we set are not) }. -> place(): puts it there again.
function ns.Place(key, f, o)
	local p = { key = key, frame = f, default = o.default, enabled = o.enabled, scaled = o.scaled, seed = o.seed }
	if not pieces[key] then order[#order + 1] = key end
	pieces[key] = p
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
			end })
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

local function moveShown()
	local root = _G.PolestarMovers
	local on = root and root:IsShown() and true or false
	if on == moving then return end
	moving = on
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
