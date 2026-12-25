-- Where a window stands: the dock (laid out as the stock panel manager's),
-- a docked window's flyouts and the seam between them, and floating windows.

local ADDON, ns = ...

-- Docking, the default (PolestarUIDB.free turns it off): our windows lay out
-- as the stock panel manager lays out pushable "left" panels
-- (UpdateUIPanelPositions in UIParentPanelManager.lua): from the top left, in
-- the order they opened, 32 apart, right of any stock panel open, and not
-- draggable. When they do not fit (GetMaxUIPanelsWidth), the oldest closes,
-- unless it is the one just opened (or whose flyout just opened): then the
-- next oldest. Their size is Polestar's Menu scale
-- (ui.menuScale), the player's to set. We cannot place the stock panels (their
-- manager is forbidden to us, docs/CLIENT.md rule 1), so ours give way to
-- them. A stock "center" panel closes ours itself: they are UISpecialFrames.
local dock, stock, hooked, newest, listening, swap = {}, {}, {}, nil, false, nil
function ns.Docked() return not PolestarUIDB.free end

-- A window's width with its shown flyouts (ns.DockFlyout).
local function footprint(f)
	local w = f:GetWidth()
	for _, o in ipairs(f.psFlyouts or {}) do if o:IsShown() then w = w + o:GetWidth() end end
	return w
end

local function layout()
	if not ns.Docked() then return end
	local L, ui = GetUIPanelLayoutAttribute, UIParent:GetEffectiveScale()
	local gap, x = L("PANEl_SPACING_X"), L("LEFT_OFFSET")
	for fr in pairs(stock) do
		if fr:IsShown() and fr:GetRight() then
			x = math.max(x, fr:GetRight() * fr:GetEffectiveScale() / ui + gap)
		else
			stock[fr] = nil
		end
	end
	-- A window filling the screen (the map's full screen) is out of the dock.
	local docked = {}
	for _, f in ipairs(dock) do if not f.psFull then docked[#docked + 1] = f end end
	local right = x
	for i, f in ipairs(docked) do
		right = right + footprint(f) * f:GetScale() + (i > 1 and gap or 0)
	end
	if right > GetMaxUIPanelsWidth() then
		-- The oldest that is not the newest (one just opened, or whose flyout did).
		for _, f in ipairs(docked) do
			if f ~= newest then
				f:Hide() -- its OnHide lays the rest out
				return
			end
		end
	end
	for _, f in ipairs(docked) do
		local s = f:GetScale()
		local h = f:GetHeight() * s
		-- The stock clamp (ClampUIPanelY): bottom no lower than 140, top at least 10 down.
		local y = L("TOP_OFFSET")
		local bottom = UIParent:GetTop() + y - h
		if bottom < 140 then y = y + 140 - bottom end
		y = math.min(y, -10)
		f:ClearAllPoints()
		f:SetPoint("TOPLEFT", UIParent, "TOPLEFT", x / s, y / s)
		x = x + footprint(f) * s + gap
	end
end

local function undock(f)
	for i = #dock, 1, -1 do if dock[i] == f then table.remove(dock, i) end end
end

ns.Relayout = layout

-- A piece Polestar's paint shows again (Show, SetShown) kept hidden while
-- r.psJoined.
local function keepHidden(r, on)
	if not r then return end
	if not r.psKeepHidden then
		r.psKeepHidden = true
		local function back(self) if self.psJoined then self:Hide() end end
		hooksecurefunc(r, "Show", back)
		hooksecurefunc(r, "SetShown", back)
	end
	r.psJoined = on
	if on then r:Hide() end
end

-- The window and its shown flyout as one window. Polestar paints each frame's
-- border (Theme.Border, growing n px outward), contact lines (psSkin.edge:
-- light, top, bottom, left, right) and shadow (psShadow) alone; here the
-- window's right border and contact line go while the flyout shows, the
-- flyout's border is the window's continued on psRim (its top and bottom from
-- where the window's end, no left one), and the window's shadow reaches round
-- the flyout, whose own never shows. Put away, the window is painted again.
-- Called again on each paint of the window (its psAfterPaint, ns.DockFlyout),
-- of its border (the Theme.Border hook below) and full theme change.
-- A look that frames a window in art of its own instead of Theme.Border (the
-- game's looks' metal, Celestial's ornate frame, other registered skins')
-- keeps that art in frames in the window's kit store (psSkin.kit; a
-- registered skin's under kit.api[skin id]), anchored to the window: while
-- joined, each anchored to the window's right side is held on the flyout's
-- instead, so the one frame runs round both; the flyout's own art frames are
-- hidden after each of its paints (flyoutArt). The look's own text there (the
-- game's looks' title) stays over the window. Art drawn as textures on the
-- window itself cannot be moved: such a look keeps its frame at the seam.
local REGION_KINDS = { Texture = true, FontString = true, MaskTexture = true, Line = true }
local function kitRegions(t, fn, depth, seen)
	for _, v in pairs(t) do
		if type(v) == "table" and not seen[v] then
			seen[v] = true
			if v.GetObjectType then
				-- fn(region, isFrame, isText)
				local kind = v:GetObjectType()
				if v.GetNumPoints then fn(v, not REGION_KINDS[kind], kind == "FontString") end
			elseif depth < 4 then
				kitRegions(v, fn, depth + 1, seen)
			end
		end
	end
end
-- How far region v's right side lies right of `to`'s, along right anchors; nil when it is not held there.
local function rightOf(v, to, n)
	if v == to then return 0 end
	if n > 6 or not v.GetNumPoints then return nil end
	for i = 1, v:GetNumPoints() do
		local p, rel, rp, x = v:GetPoint(i)
		if rel and p:find("RIGHT") and rp and rp:find("RIGHT") then
			local o = rightOf(rel, to, n + 1)
			if o then return o + x end
		end
	end
end
local function holdRight(fr, from, to)
	local kit = fr.psSkin and fr.psSkin.kit
	if not kit then return end
	local texts = {}
	kitRegions(kit, function(v, frame, text)
		if frame then
			local moved = {}
			for i = 1, v:GetNumPoints() do
				local p, rel, rp, x, y = v:GetPoint(i)
				if rel == from and rp and rp:find("RIGHT") then moved[#moved + 1] = { p, rp, x, y } end
			end
			for _, m in ipairs(moved) do v:SetPoint(m[1], to, m[2], m[3], m[4]) end
		elseif text then
			texts[#texts + 1] = v
		end
	end, 1, {})
	if to == fr then return end -- put back: the window's repaint places its text again
	for _, fs in ipairs(texts) do
		local held = {}
		for i = 1, fs:GetNumPoints() do
			local p, rel, rp, x, y = fs:GetPoint(i)
			local o = rel ~= fr and p:find("RIGHT") and rp and rp:find("RIGHT") and rightOf(rel, to, 1)
			if o then held[#held + 1] = { p, rp, x + o, y } end
		end
		for _, m in ipairs(held) do fs:SetPoint(m[1], fr, m[2], m[3], m[4]) end
	end
end
local function flyoutArt(fly)
	local kit = fly.psSkin and fly.psSkin.kit
	if kit then kitRegions(kit, function(v, frame) if frame then v:Hide() end end, 1, {}) end
end

local function joinFlyout(f, fly)
	local Theme = Polestar.Theme
	local on = fly:IsShown()
	if on then holdRight(f, f, fly) else holdRight(f, fly, f) end
	local e, rim = f.psBorder, fly.psRim
	if e and e[1]:IsShown() then
		local n = f.psBorderSize or 1
		local o = (n - 1) * Theme.Pixel(fly)
		rim:ClearAllPoints()
		rim:SetPoint("TOPLEFT", fly, "TOPLEFT", 2 * o, 0)
		rim:SetPoint("BOTTOMRIGHT", fly, "BOTTOMRIGHT", 0, 0)
		local r, g, b, a = Theme.Color("windowBorder")
		ns.Crisp(Theme.Border(rim, r, g, b, a, nil, n))
		rim.psBorder[3]:Hide()
	elseif rim.psBorder then
		for i = 1, 4 do rim.psBorder[i]:Hide() end
	end
	local fe, de = f.psSkin and f.psSkin.edge, fly.psSkin and fly.psSkin.edge
	keepHidden(e and e[4], on)
	keepHidden(fe and fe[5], on)
	keepHidden(de and de[4], true)
	keepHidden(fly.psShadow, true)
	local s = f.psShadow
	if s and s.psOut then
		s:SetPoint("BOTTOMRIGHT", on and fly or f, "BOTTOMRIGHT", s.psOut, -s.psOut - s.psDrop)
	end
	local was = f.psJoined
	f.psJoined = on
	if was and not on then Theme.Repaint(f) end
end

-- A flyout hung off a docked window's right edge, outside it (the Character
-- window's stats drawer, ns.Flyout), one window with it (joinFlyout): while
-- shown, the dock counts its width as the window's and the window keeps it on
-- screen. A flyout inside the window (the map's quest log) needs none: the
-- window grows, and the dock follows its size.
function ns.DockFlyout(f, fly)
	f.psFlyouts = f.psFlyouts or {}
	table.insert(f.psFlyouts, fly)
	local function join() joinFlyout(f, fly) end
	local function changed()
		join()
		f:SetClampRectInsets(0, footprint(f) - f:GetWidth(), 0, 0)
		if f:IsShown() then layout() end
	end
	-- Opening a flyout counts as opening its window: the dock closes another.
	fly:HookScript("OnShow", function() if f:IsShown() then newest = f end; changed() end)
	fly:HookScript("OnHide", changed)
	fly:HookScript("OnSizeChanged", changed)
	-- Shown or hidden while the window was shut sends neither; a window shut
	-- through a theme change is painted as it shows, maybe after this.
	f:HookScript("OnShow", function() changed(); C_Timer.After(0, join) end)
	-- The window's border painted anew (its thickness), or turned off; a
	-- shadow made anew.
	f.psFlyoutJoins = f.psFlyoutJoins or {}
	table.insert(f.psFlyoutJoins, join)
	Polestar.Theme.OnChanged(join, true)
	-- After every paint of either (a look framing the window in its own art,
	-- joinFlyout): the window's frame held round the flyout, the flyout's own hidden.
	if not rawget(f, "psFlyoutPaint") then
		f.psFlyoutPaint = true
		local after = rawget(f, "psAfterPaint")
		f.psAfterPaint = function(self)
			if after then after(self) end
			for _, fn in ipairs(self.psFlyoutJoins) do fn() end
		end
	end
	local own = rawget(fly, "psAfterPaint")
	fly.psAfterPaint = function(self)
		if own then own(self) end
		flyoutArt(self)
	end
	flyoutArt(fly)
	join()
end
hooksecurefunc(Polestar.Theme, "Border", function(fr)
	for _, fn in ipairs(rawget(fr, "psFlyoutJoins") or {}) do fn() end
end)

function ns.SetDocked(on)
	PolestarUIDB.free = not on or nil
	layout()
end

-- The bags dock on their own (PolestarUIDB.bagsFree turns it off): docked, they
-- open where the game's do, each bag's window stacked on the last, and none
-- drags; free, each is dragged where the player likes and kept there
-- (Modules/Bags.lua, M.Restack).
function ns.BagsDocked() return not PolestarUIDB.bagsFree end
function ns.SetBagsDocked(on)
	PolestarUIDB.bagsFree = not on or nil
	local m = ns.modules.bags
	if m and m.Restack then m.Restack() end
end

-- W.Shell parents to Polestar's layer (Polestar.UIParent), which hiding
-- Polestar hides; ours stand in for the game's windows, so they hang off
-- UIParent (no secure child: allowed in combat too).
local function offLayer(f)
	local strata = f:GetFrameStrata()
	f:SetParent(UIParent)
	f:SetFrameStrata(strata)
end
-- For a window of ours that is neither docked nor floating but must show whatever Polestar's state (the setup).
ns.OffLayer = offLayer
hooksecurefunc(Polestar.Widgets, "Modal", function() if PolestarModal:GetParent() ~= UIParent then offLayer(PolestarModal) end end)

-- A window that floats, as the stock bags (no UI panel, so never docked: it
-- pushes no window aside and the dock never closes it): off Polestar's layer,
-- first where the stock bags open (UpdateContainerFrameAnchors: the bottom
-- right, clear of the right action bars), then draggable and kept where the
-- player leaves it: its place per Edit Mode layout, by its name (ns.Place,
-- Movers.lua), which Polestar's Move frames moves too; `label` names its box
-- there; `enabled()` false: not placed, no box (docked bags: Bags stacks them);
-- `scaleKey`: the place scale its box's panel sets (ns.Place).
function ns.Float(f, label, enabled, scaleKey)
	offLayer(f)
	if not rawget(f, "psTitle") then ns.WindowTitle(f, label) end
	return ns.Place(f:GetName(), f, { label = label, enabled = enabled, scaleKey = scaleKey, page = "bags", dragged = true, anchor = function() return "TOPLEFT", "BOTTOMLEFT" end,
		default = function()
			local k = f:GetEffectiveScale() / UIParent:GetEffectiveScale()
			return "BOTTOMRIGHT", "BOTTOMRIGHT", -(EditModeUtil:GetRightActionBarWidth() + 10) * k, 85 * k
		end })
end

function ns.Dock(f)
	offLayer(f)
	-- Docked, the dock places it: the shell's drag (Polestar's ns.StartDrag)
	-- moves only a frame that answers IsMovable.
	local isMovable = f.IsMovable
	f.IsMovable = function(self) return not ns.Docked() and not self.psFull and isMovable(self) end
	-- Windows sharing one place (psDockGroup, ns.LinkPlace) swap in place: one
	-- shown as its partner hides, the same moment, takes the partner's slot.
	f:HookScript("OnShow", function(self)
		undock(self)
		local g, at = self.psDockGroup, #dock + 1
		if g then
			for i, o in ipairs(dock) do if o.psDockGroup == g then at = i end end
			if swap and swap.group == g and swap.time == GetTime() then at = math.min(at, swap.at) end
		end
		table.insert(dock, at, self)
		newest = self
		layout()
	end)
	f:HookScript("OnHide", function(self)
		for i, o in ipairs(dock) do
			if o == self and self.psDockGroup then swap = { group = self.psDockGroup, at = i, time = GetTime() } end
		end
		undock(self)
		layout()
	end)
	f:HookScript("OnSizeChanged", function(self) if self:IsShown() then layout() end end)
	if listening then return end
	listening = true
	-- After the shells' own listeners have applied the new scale.
	Polestar.On("SETTING_CHANGED", function(path)
		if path == "ui.menuScale" or path == "" or path == "ui" then layout() end
	end)
	-- Next frame: a stock window we replace is shown and hidden again at once
	-- (ToggleCharacter), and must not push ours aside.
	EventRegistry:RegisterCallback("UIParentPanelManager.ShowUIPanel", function(_, fr)
		C_Timer.After(0, function()
			-- A frame with no panel area is only shown, never placed (a bag
			-- addon's bags): it is no panel, and pushes ours nowhere.
			if not (fr and fr:IsShown() and fr:GetAttribute("UIPanelLayout-defined")) then return end
			stock[fr], newest = true, fr
			if not hooked[fr] then
				hooked[fr] = true
				-- A stock panel hidden by Hide() sends no HideUIPanel event.
				fr:HookScript("OnHide", layout)
			end
			layout()
		end)
	end)
end
