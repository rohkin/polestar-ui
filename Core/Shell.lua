-- The window shell: W.Shell for our windows, their title, the compact grid,
-- and the parts laid out on it: the filter button and its menu, the game's
-- menus read into ours, top tabs, stat strip, icon rail, footer and flyout
-- panel (a flyout's seam with a docked window: Core/Dock.lua).

local ADDON, ns = ...

-- W.Shell for our windows: sized by the Menu scale (ui.menuScale), which
-- Polestar 0.4.3 draws at W.SETTINGS_SCALE_BASE for its settings window (and
-- migrated saved values by it); ours draw at the same base, so a saved scale
-- keeps its size (the default 100 % now draws at 92 %, as Polestar's settings
-- window). 0.4.0 ignores scaleBase/scaleLabel/scaleTip.
function ns.Shell(name, opts)
	local W = Polestar.Widgets
	opts.scalePath, opts.scaleBase = "ui.menuScale", W.SETTINGS_SCALE_BASE
	opts.scaleLabel = "Menu scale"
	opts.scaleTip = "Polestar: UI's windows and Polestar's settings window; applies when you let go. Right-click to reset."
	-- The scale as Polestar's guides window has it (0.5.0): a small window button beside the menu, its slider in a
	-- panel under it; before, the header slider.
	opts.scaleButton = W.HeaderScaleButton ~= nil
	-- Its panel's second slider, as the guides window's: the text size, the one Polestar's settings window
	-- keeps (ui.menuTextSize, against the general Text size), as the windows share its Menu scale.
	local Theme = Polestar.Theme
	if opts.scaleButton and Theme.TextScope then
		opts.textPath, opts.textLabel = "ui.menuTextSize", "Text size"
		opts.scaleTip = "Polestar: UI's windows and Polestar's settings window: their scale and their text size. Right-click resets the scale."
	end
	local f = W.Shell(name, opts)
	f.psScaleButton = opts.scaleButton
	if opts.textPath then Theme.TextScope(f, opts.textPath) end
	-- Its panel is made on the first click, on Polestar's layer: lifted off it while Polestar is hidden.
	if opts.scaleButton and rawget(f, "HeaderTools") then f.HeaderTools:HookScript("OnClick", function() ns.LiftPopups() end) end
	return f
end

-- The title a look drawn in the game's own art (Polestar's GameSkins: WoW
-- Forever, Blizzard, Classic) writes in its stock-like title bar: the window's
-- psTitle, else "Polestar", which every window of ours read. A window is
-- painted as it is made (W.Shell, Theme.Skin), before it knows its name: one
-- repaint when the title changes, so the bar reads it at once.
function ns.WindowTitle(f, text)
	if not text or rawget(f, "psTitle") == text then return end
	f.psTitle = text
	if rawget(f, "psSkin") then Polestar.Theme.Repaint(f) end
end

-- A shell made with `sidebar = 0` has no sidebar: the main column hangs off the
-- window itself, never off the 0-wide sidebar (docs/CLIENT.md, rule 12),
-- `left` past its left edge (a section rail's width). Polestar's emblem,
-- which sits on the sidebar or the rail, is parked out of sight.
function ns.Plain(f, left)
	f.Sidebar:Hide()
	if not f.psParked then
		f.psParked = CreateFrame("Frame", nil, f)
		f.psParked:Hide()
		for _, r in ipairs({ f.Emblem, f.Emblem.Glow, f.Emblem.Hot }) do r:SetParent(f.psParked) end
	end
	f.Main:ClearAllPoints()
	f.Main:SetPoint("TOPLEFT", f, "TOPLEFT", 1 + (left or 0), -1)
	f.Main:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, 1)
end

-- The compact grid (docs/DESIGN.md, "The Game Window Shell"): Polestar's shell
-- lays out by W.SHELL (a 112 band, 40 tabs, 56 footer, 32 pad) on every
-- ShellTabs, ShellFooter and ShellBody; a window made compact (ns.Compact) is
-- laid out again after each, by its own sizes (f.psHead, f.psTabsH, f.psFootH,
-- f.psPad). Polestar is not changed: these are post-hooks on its table.
local function compactPlace(f)
	local W, pad = Polestar.Widgets, f.psPad
	local mainW = f:GetWidth() - 2 - (f.psRail or 0) - (f.Sidebar:IsShown() and f.psSidebar or 0)
	f.BodyWidth = mainW - 2 * pad
	f.Band:SetTexCoord(Polestar.Theme.BandCoords(mainW, f.psHead))
	f.psHazeOpts.width = mainW * 0.9
	f.psHaze:SetSize(mainW * 0.9, f.psHead)
	-- Less the shell's pinned slot over the scroll (W.ShellPreviewSlot: Collections' summary strip).
	f.psViewH = f:GetHeight() - f.psHead - (f.TabRow:IsShown() and f.psTabsH or 0) - (f.Footer:IsShown() and f.psFootH or 0) - (rawget(f, "psPreviewH") or 0)
	local x = pad - 12
	for _, t in ipairs(f.tabButtons) do
		if t:IsShown() then
			t:SetHeight(f.psTabsH)
			t:ClearAllPoints()
			t:SetPoint("BOTTOMLEFT", f.TabRow, "BOTTOMLEFT", x, 0)
			x = x + t:GetWidth() + 4
		end
	end
	f.psTabsRight = x
	for side, sign in pairs({ left = 1, right = -1 }) do
		local b = f.footerButtons[side][1]
		if b and b:IsShown() then
			b:ClearAllPoints()
			b:SetPoint(side == "left" and "LEFT" or "RIGHT", f.Footer, side == "left" and "LEFT" or "RIGHT", sign * (pad - (b.psGhost and 8 or 0)), 0)
		end
	end
	-- The search (ns.TopNav) takes the tab row's room right of the tabs, 200 at most.
	if f.psTopNav and not rawget(f, "psSearchInFilter") then
		local filter = rawget(f, "psFilter")
		local room = mainW - pad - x - 12 - (filter and 36 or 0)
		f.Search:SetWidth(math.max(120, math.min(200, room)))
	end
	-- The body's scroll bar in the pad's gutter, clear of the window's border: its right edge half the pad in
	-- (Polestar's stands 4 + 2 in), its whole strip (W.ScrollBarRoom: a game look's wider bar and arrows) 2
	-- short of the content; never nearer the edge than Polestar's. The body (BodyWidth + 2 pads) is wider than
	-- the view by that: only its right pad is cut.
	local bar = W.ScrollBarRoom and W.ScrollBarRoom(f.Scroll) or 8
	local inset = math.max(4, math.min(math.floor(pad / 2) - 2, pad - 2 - bar))
	f.Scroll:SetPoint("BOTTOMRIGHT", f.Content, "BOTTOMRIGHT", -inset, 4)
end

do
	local W = Polestar.Widgets
	for _, name in ipairs({ "ShellTabs", "ShellFooter" }) do
		hooksecurefunc(W, name, function(f) if rawget(f, "psCompact") then compactPlace(f) end end)
	end
	hooksecurefunc(W, "ShellBody", function(f) if rawget(f, "psCompact") then f.Body:SetWidth(f.BodyWidth + 2 * f.psPad) end end)
end

-- The header's tools on the compact band's middle: the close button (when the
-- skin draws it there; the game's looks put it on the frame's corner), the
-- "..." menu and the scale (button, or before Polestar 0.5.0 the slider) left of it; the title on the band's top line, clear of them.
local function compactHeader(f)
	local head, H, pad = f.Header, f.psHead, f.psPad
	f.Close:ClearAllPoints()
	f.Close:SetPoint("RIGHT", head, "TOPRIGHT", -12, -H / 2)
	local right = f.Close:IsShown() and f.Close or nil
	for _, it in ipairs({ { rawget(f, "psMenu"), 4 }, { rawget(f, "HeaderTools"), rawget(f, "psScaleButton") and 4 or 14 } }) do
		local b = it[1]
		if b and b:IsShown() then
			b:ClearAllPoints()
			if right then b:SetPoint("RIGHT", right, "LEFT", -it[2], 0) else b:SetPoint("RIGHT", head, "TOPRIGHT", -pad, -H / 2) end
			right = b
		end
	end
	f.Title:ClearAllPoints()
	f.Title:SetPoint("TOPLEFT", head, "TOPLEFT", pad, -10)
	if right then
		f.Title:SetPoint("TOPRIGHT", right, "TOPLEFT", -16, H / 2 - right:GetHeight() / 2 - 10)
	else
		f.Title:SetPoint("TOPRIGHT", head, "TOPRIGHT", -pad, -10)
	end
end

-- A shell (W.Shell) on the compact grid: a 60 band (the title in Display, its
-- subtitle one line under it), 36 tabs (the skin's when smaller), a 44 footer
-- and a 24 pad (the skin's less 8). The band's art is cropped to the new
-- height, never stretched. f.psPad is the body's edge: lay content out by it,
-- not W.SHELL.pad. Call after ns.WindowMenu.
function ns.Compact(f)
	local W, Theme = Polestar.Widgets, Polestar.Theme
	f.psCompact = true
	f.psHead, f.psTabsH, f.psFootH, f.psPad = 60, math.min(W.SHELL.tabs, 36), 44, W.SHELL.pad - 8
	f.Header:SetHeight(f.psHead)
	f.TabRow:SetHeight(f.psTabsH)
	f.Footer:SetHeight(f.psFootH)
	-- Polestar's haze is sized to its band on every repaint: ours, as tall as this one.
	f.Haze:SetAlpha(0)
	f.psHazeOpts = { height = f.psHead }
	f.psHaze = W.Haze(f.Header, f.psHazeOpts)
	Theme.Font(f.Title, "display")
	f.Subtitle:SetWordWrap(false)
	f.Subtitle:SetHeight(16)
	f.Subtitle:ClearAllPoints()
	f.Subtitle:SetPoint("TOPLEFT", f.Title, "BOTTOMLEFT", 0, -4)
	f.Subtitle:SetPoint("TOPRIGHT", f.Title, "BOTTOMRIGHT", 0, -4)
	local tools = rawget(f, "HeaderTools")
	if tools then hooksecurefunc(tools, "Place", function() compactHeader(f) end) end
	compactHeader(f)
	compactPlace(f)
end

-- The filter button at tab weight (docs/DESIGN.md, "The Game Window Shell"):
-- its glyph alone, no box, in the tab labels' resting colour; in the accent
-- while a filter or search is on (W.SetIconState's psActive) or its menu is
-- open. ns.SearchInFilter and ns.TopNav give it to f.psFilter; a window's own
-- filter button takes it through ns.FilterLook(b) (and no editbox skin).
local filterLooks, filterHooked = setmetatable({}, { __mode = "k" }), false
local function filterGlyph(b)
	local W, Theme = Polestar.Widgets, Polestar.Theme
	local lit = rawget(b, "psActive") or W.MenuShown(b)
	W.Color(b.Icon, lit and "accent" or (Theme.Kit() and "tabRest" or "textDim"), b:IsEnabled() and 1 or 0.35)
end
local function filterGlyphs() for b in pairs(filterLooks) do filterGlyph(b) end end
function ns.FilterLook(b)
	if filterLooks[b] then return b end
	local W = Polestar.Widgets
	if not filterHooked then
		filterHooked = true
		hooksecurefunc(W, "SetIconState", function(x) if filterLooks[x] then filterGlyph(x) end end)
		-- The shared menu opened on one (or another owner), or put away.
		hooksecurefunc(W, "ShowMenu", function()
			local m = PolestarMenu
			if m and not rawget(m, "psFilterLook") then
				m.psFilterLook = true
				m:HookScript("OnHide", filterGlyphs)
			end
			filterGlyphs()
		end)
		Polestar.Theme.OnChanged(filterGlyphs, true)
	end
	filterLooks[b] = true
	-- Its own hover and leave colour the glyph first (iconHover, icon).
	b.psOnEnter = function(self) if W.MenuShown(self) then W.Color(self.Icon, "accent") end end
	b.psOnLeave = filterGlyph
	filterGlyph(b)
	return b
end

-- The search inside the filter's dropdown (the tab row keeps its room for the
-- tabs): f.psFilter, a "sliders" button (made here unless the window has one),
-- opens `menu(button)` (default: the search alone), which shows its rows
-- through ns.FilterMenu; the box takes the focus only when clicked (movement
-- keys must still move the character), Enter keeps the search and closes,
-- any other menu, the dropdown's or the window's hiding puts it away.
local filterHost -- the window ns.FilterMenu is showing, while it shows
function ns.SearchInFilter(f, menu)
	local W = Polestar.Widgets
	f.psSearchInFilter = true
	menu = menu or function() ns.FilterMenu(f, {}) end
	local function click(self)
		if W.MenuShown(self) then return W.HideMenu() end
		menu(self)
	end
	if rawget(f, "psFilter") then
		f.psFilter:SetScript("OnClick", click)
	else
		f.psFilter = W.IconButton(f.TabRow, "sliders", 30, "Search and filter", click, 14)
	end
	ns.FilterLook(f.psFilter)
	f.psFilter.psTip = "Search and filter"
	f.Search:Hide()
	f.Search:HookScript("OnEnterPressed", function() W.HideMenu() end)
	f:HookScript("OnHide", function() if W.MenuShown(f.psFilter) then W.HideMenu() end end)
	-- Another menu on the shared frame (a submenu of the filter too) leaves the box out.
	hooksecurefunc(W, "ShowMenu", function() if filterHost ~= f then f.Search:ClearFocus(); f.Search:Hide() end end)
	return f.psFilter
end

-- W.ShowMenu on f.psFilter (opts as its) with f.Search over a blank first row.
function ns.FilterMenu(f, items, opts)
	local W = Polestar.Widgets
	local list = { { text = "", disabled = true } }
	if #items > 0 then list[2] = { separator = true } end
	for _, it in ipairs(items) do list[#list + 1] = it end
	opts = opts or {}
	opts.minWidth = math.max(opts.minWidth or 0, 220)
	opts.short = true -- every row shown: no list filter beside our search
	filterHost = f
	local menu = W.ShowMenu(f.psFilter, list, opts)
	filterHost = nil
	local s, row = f.Search, menu.rows[1]
	if not rawget(f, "psFilterHooked") then
		f.psFilterHooked = true
		menu:HookScript("OnHide", function() s:ClearFocus(); s:Hide() end)
	end
	s:SetParent(menu)
	s:SetFrameLevel(row:GetFrameLevel() + 5)
	s:ClearAllPoints()
	s:SetPoint("TOPLEFT", row, "TOPLEFT", 6, 0)
	s:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -6, 0)
	s:Show()
	return menu
end

-- A game menu (Blizzard_Menu) as rows of Polestar's: `generator(owner, root)`
-- run into a root description as MenuUtil.CreateContextMenu does
-- (Menu.PopulateDescription), so what other addons add under its tag
-- (Menu.ModifyMenu) comes too; nothing of the game's menu frames is shown.
-- Titles are headings, dividers and spacers separators, checkboxes and radios
-- checked rows, a submenu a "…" row whose list flies out beside it (Polestar
-- 0.5.0's item.flyout; one level: a submenu inside a flyout, and every
-- submenu before 0.5.0, opens in place with a "Back" row first). A click
-- picks the entry as the game's menu would (its responder, then its
-- MenuResponse): Open and Refresh show the level again, regenerated so checks
-- are read anew (a flyout's opened again); Close goes up one level (a
-- flyout's: its menu); nil and CloseAll leave it shut. `show(items, depth)`
-- shows one level (ns.FilterMenu or W.ShowMenu) and returns the menu.
local function hookGameRows(menu)
	local W = Polestar.Widgets
	for _, row in ipairs(menu.rows) do
		if not rawget(row, "psGameHooked") then
			row.psGameHooked = true
			-- The entry's own tooltip (its OnEnter), on our row; the flyout it opened gets the same.
			row:HookScript("OnEnter", function(self)
				local it = self.psItem
				if it and it.psEnter then pcall(it.psEnter, self, it.psDesc) end
				local fl = it and it.flyout and W.MenuFlyout()
				if fl then hookGameRows(fl) end
			end)
			row:HookScript("OnLeave", function(self)
				local it = self.psItem
				if it and it.psLeave then pcall(it.psLeave, self, it.psDesc) end
			end)
		end
	end
end

function ns.GameMenu(owner, generator, show)
	local flyouts = Polestar.Widgets.MenuFlyout ~= nil
	local path = {}
	local refly -- the row whose flyout a pick in it showed again
	local open
	-- fly: the text of the row whose flyout these rows are.
	local function rows(desc, depth, fly)
		local items, gap = {}, false
		local function add(it)
			if gap and #items > 0 then items[#items + 1] = { separator = true } end
			gap = false
			items[#items + 1] = it
			return it
		end
		if depth > 0 and not fly then
			add({ text = BACK or "Back", onClick = function() path[#path] = nil; open() end })
			gap = true
		end
		for _, e in desc:EnumerateElementDescriptions() do
			local text, kids, picks = MenuUtil.GetElementText(e), e:HasElements(), e:HasResponder()
			if text == nil and not kids then
				gap = true
			else
				local it = add({ text = text, disabled = not e:IsEnabled(), psDesc = e, psEnter = e:GetOnEnter(), psLeave = e:GetOnLeave() })
				if picks then
					it.checked = (e:IsCheckbox() or e:IsRadio()) and e:IsSelected() or nil
					it.onClick = function()
						local _, r = e:Pick(MenuInputContext.MouseButton, "LeftButton")
						local again = r == MenuResponse.Open or r == MenuResponse.Refresh
						if r == MenuResponse.Close and not fly then
							if depth == 0 then return end
							path[#path] = nil
						elseif not again and r ~= MenuResponse.Close then
							return
						end
						refly = again and fly or nil
						open()
					end
				elseif not kids then
					it.disabled, it.heading = true, true -- a title (disabled: 0.4.0 has no heading)
				end
				if kids then
					local function into()
						if fly then path[#path + 1] = fly end
						path[#path + 1] = text
						open()
					end
					if flyouts and not fly then
						-- Its click still goes in (a gamepad's way), unless it picks.
						it.text, it.psFly = (text or "") .. "…", text
						it.flyout = function() return rows(e, depth + 1, text) end
						if not picks then it.onClick = into end
					else
						local row = { text = (text or "") .. "…", disabled = it.disabled, onClick = into }
						if picks then add(row) else it.text, it.onClick = row.text, row.onClick end
					end
				end
			end
		end
		return items
	end
	function open()
		local root = MenuUtil.CreateRootMenuDescription(MenuVariants.GetDefaultContextMenuMixin())
		Menu.PopulateDescription(generator, owner, root)
		-- Down the path by text: the description is new each time.
		local desc, depth = root, 0
		for _, text in ipairs(path) do
			local found
			for _, e in desc:EnumerateElementDescriptions() do
				if MenuUtil.GetElementText(e) == text and e:HasElements() then found = e break end
			end
			if not found then break end
			desc, depth = found, depth + 1
		end
		for i = #path, depth + 1, -1 do path[i] = nil end
		local menu = show(rows(desc, depth), depth)
		hookGameRows(menu)
		local again
		again, refly = refly, nil
		-- A pick in a flyout that keeps it (a check): the flyout shown again, its checks read anew.
		for _, row in ipairs(again and menu.rows or {}) do
			if row:IsShown() and row.psItem and row.psItem.psFly == again then
				row:GetScript("OnEnter")(row)
				local fl = Polestar.Widgets.MenuFlyout()
				if fl then hookGameRows(fl) end
				break
			end
		end
	end
	open()
end

-- Page nav as top tabs (docs/DESIGN.md, "The Game Window Shell"): the window
-- has no sidebar (ns.Plain); its pages are W.ShellTabs, each keeping a nav
-- row's state, and the search (f.Search, and f.psFilter when the window has
-- one) moves to the tab row's right end. items: { key, label, icon (a game
-- texture, cropped), glyph (a Polestar glyph name, tinted glyphColor, else as
-- the nav's idle glyphs: the setup's step checks), count, dot, locked, tip }: a locked tab recedes and its
-- click does nothing; `tip` (its tooltip under the label) says why. `active`
-- nil marks none (a search across every page).
-- The tabs are measured from their labels: a text setting changed with the window open (the size button's
-- Text size, Polestar's text size or font) lays them out again a frame later, after the labels repaint.
-- The tab row's room for the tabs, from the first tab's left: up to the filter and the search (ns.TopNav).
local function tabRoom(f)
	local mainW = f:GetWidth() - 2 - (f.psRail or 0) - (f.Sidebar:IsShown() and f.psSidebar or 0)
	local filter, search = rawget(f, "psFilter"), not rawget(f, "psSearchInFilter") and f.Search:IsShown()
	return mainW - f.psPad - (filter and filter:IsShown() and 36 or 0) - (search and 126 or 0) - (f.psPad - 12)
end

local topNavs, watchingText = setmetatable({}, { __mode = "k" }), false
local TEXT_PATHS = { ["ui.menuTextSize"] = true, ["ui.textSize"] = true, ["ui.font"] = true, ui = true, [""] = true }
local function watchText()
	watchingText = true
	Polestar.On("SETTING_CHANGED", function(path)
		if not TEXT_PATHS[path] then return end
		C_Timer.After(0, function()
			for f, args in pairs(topNavs) do
				if f:IsShown() then ns.TopNav(f, args[1], args[2], args[3]) end
			end
		end)
	end)
end

function ns.TopNav(f, items, active, onSelect)
	local W, Theme = Polestar.Widgets, Polestar.Theme
	topNavs[f] = { items, active, onSelect }
	if not watchingText then watchText() end
	if not f.psTopNav then
		f.psTopNav = true
		if f.Sidebar:IsShown() then ns.Plain(f, f.psRail) end
		f.psKeepTabRow = true
		local pad = f.psPad or W.SHELL.pad
		local filter = rawget(f, "psFilter")
		-- f.psSearchInFilter: the window hosts its search in the filter's dropdown (Spellbook).
		local inFilter = filter and rawget(f, "psSearchInFilter")
		if not inFilter then
			f.Search:SetParent(f.TabRow)
			f.Search:ClearAllPoints()
		end
		if filter then
			ns.FilterLook(filter)
			filter:SetParent(f.TabRow)
			filter:ClearAllPoints()
			filter:SetPoint("RIGHT", f.TabRow, "RIGHT", -pad, 0)
			if not inFilter then f.Search:SetPoint("RIGHT", filter, "LEFT", -6, 0) end
		else
			f.Search:SetPoint("RIGHT", f.TabRow, "RIGHT", -pad, 0)
		end
	end
	local locked, icons = {}, 0
	for _, it in ipairs(items) do
		locked[it.key] = it.locked
		if it.icon or it.glyph or it.locked then icons = icons + 1 end
	end
	-- The row's room (Polestar's tabs give up padding, down to 16 each, to fit it), less what our icons add.
	if f.psCompact then f.psTabRoom = function() return tabRoom(f) - 22 * icons end end
	W.ShellTabs(f, items, active, function(k) if not locked[k] then onSelect(k) end end)
	for i, it in ipairs(items) do
		local t = f.tabButtons[i]
		if t and t:IsShown() then
			if not t.psNavIcon then
				t.psNavIcon = ns.GameIcon(t)
				t.psNavIcon:SetSize(16, 16)
				t.psNavIcon:SetPoint("RIGHT", t.Label, "LEFT", -6, 0)
				t.psNavCount = W.Text(t, "number", "textMuted")
				t.psNavCount:SetPoint("LEFT", t.Label, "RIGHT", 6, 0)
				t.psNavDot = W.Tex(t, "ARTWORK", "circle", "warning")
				t.psNavDot:SetSize(6, 6)
				t.psNavDot:SetPoint("LEFT", t.Label, "RIGHT", 6, 0)
				t:HookScript("OnEnter", function(self)
					if not self.psNavTip then return end
					GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
					GameTooltip:SetText(self.Label:GetText())
					if self.psNavLocked then
						GameTooltip:AddLine(self.psNavTip, 1, 0.2, 0.2, true)
					else
						GameTooltip:AddLine(self.psNavTip, 1, 1, 1, true)
					end
					GameTooltip:Show()
				end)
				t:HookScript("OnLeave", W.HideTooltip)
			end
			-- A locked page without a stock icon wears the lock glyph.
			local glyph = it.glyph or (it.locked and "lock")
			local icon = it.icon or (glyph and Theme.Media(glyph))
			t.psNavIcon:SetSize(it.glyph and 12 or 16, it.glyph and 12 or 16)
			t.psNavIcon:SetShown(icon and true or false)
			t.psNavIcon:SetTexture(icon)
			if it.icon then
				W.Uncolor(t.psNavIcon)
				t.psNavIcon:SetVertexColor(1, 1, 1, 1)
				t.psNavIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
			elseif icon then
				t.psNavIcon:SetTexCoord(0, 1, 0, 1)
				-- A glyph in Polestar's idle glyph colour, as its nav rows and rail (the "icon" token, Polestar 0.4.0 on).
				W.Color(t.psNavIcon, it.glyphColor or "icon")
			end
			local count = it.count and it.count ~= 0 and not it.dot
			t.psNavCount:SetText(count and it.count or "")
			t.psNavCount:SetShown(count and true or false)
			t.psNavDot:SetShown(it.dot and true or false)
			t.psNavTip, t.psNavLocked = it.tip, it.locked
			if it.locked then W.Color(t.Label, "textMuted") end
			t:SetAlpha(it.locked and 0.55 or 1)
			-- The tab widens by what it now holds; its label shifts to keep the lot centred.
			local l = icon and 22 or 0
			local r = count and math.ceil(t.psNavCount:GetStringWidth()) + 6 or it.dot and 12 or 0
			t:SetWidth(t:GetWidth() + l + r)
			local p, rel, rp, _, y = t.Label:GetPoint(1)
			t.Label:ClearAllPoints()
			t.Label:SetPoint(p, rel, rp, (l - r) / 2, y)
		end
	end
	if f.psCompact then
		compactPlace(f)
		-- Tabs still past the row's room at the least padding (a larger text size, many pages: Character at
		-- 150 %) drop their icons, the labels kept whole.
		if f.psTabsRight - 4 > tabRoom(f) + f.psPad - 12 then
			for _, t in ipairs(f.tabButtons) do
				if t:IsShown() and t.psNavIcon and t.psNavIcon:IsShown() then
					t.psNavIcon:Hide()
					t:SetWidth(t:GetWidth() - 22)
					local p, rel, rp, x, y = t.Label:GetPoint(1)
					t.Label:SetPoint(p, rel, rp, x - 11, y)
				end
			end
			compactPlace(f)
		end
	else
		local x = W.SHELL.pad - 12
		for _, t in ipairs(f.tabButtons) do
			if t:IsShown() then
				t:ClearAllPoints()
				t:SetPoint("BOTTOMLEFT", f.TabRow, "BOTTOMLEFT", x, 0)
				x = x + t:GetWidth() + 4
			end
		end
	end
end

-- A summary strip of count tiles, as Polestar's Characters page draws its own (Alts/View.lua: not exported):
-- each tile on the panel fill, its number in Display, a muted caption of two lines at most under it.
-- strip.Paint(values, width): values = { { number, caption, colorToken? }, ... }, one tile each, side by side
-- across `width`. ns.STRIP_H tall; lay what follows ns.STRIP_H + ns.STRIP_GAP under its top.
ns.STRIP_H, ns.STRIP_GAP = 58, 8
function ns.StatStrip(parent)
	local W = Polestar.Widgets
	local strip = CreateFrame("Frame", nil, parent)
	strip:SetHeight(ns.STRIP_H)
	strip.tiles = {}
	function strip.Paint(values, width)
		strip:SetWidth(width)
		local n = #values
		local tw = (width - ns.STRIP_GAP * (n - 1)) / n
		for i, v in ipairs(values) do
			local t = strip.tiles[i]
			if not t then
				t = CreateFrame("Frame", nil, strip)
				t:SetHeight(ns.STRIP_H)
				W.Fill(t, "panel")
				t.Num = W.Text(t, "display", "text")
				t.Num:SetPoint("TOPLEFT", t, "TOPLEFT", 10, -7)
				t.Cap = W.Text(t, "small", "textMuted")
				t.Cap:SetPoint("TOPLEFT", t, "TOPLEFT", 10, -30)
				t.Cap:SetWordWrap(true)
				t.Cap:SetMaxLines(2)
				t.Cap:SetJustifyH("LEFT")
				t.Cap:SetJustifyV("TOP")
				strip.tiles[i] = t
			end
			t:ClearAllPoints()
			t:SetPoint("TOPLEFT", strip, "TOPLEFT", math.floor((i - 1) * (tw + ns.STRIP_GAP) + 0.5), 0)
			t:SetWidth(math.floor(tw))
			W.Color(t.Num, v[3] or "text")
			t.Num:SetText(v[1])
			t.Cap:SetWidth(math.floor(tw) - 20)
			t.Cap:SetText(v[2])
			t:Show()
		end
		for i = n + 1, #strip.tiles do strip.tiles[i]:Hide() end
	end
	return strip
end

-- A section rail (W.ShellRail) wearing the game's icons, not glyphs (the Two
-- Families Rule): the rail's tint taken off, the client's border cropped,
-- 24px. The rail grows to its widest label; a window without a sidebar hangs
-- its main column off the rail's edge (docs/CLIENT.md, rule 12). Shared by
-- Professions (ns.ProfessionTabs) and Character. items: { key, label, icon, tip }.
-- opts.slim: a 48 rail of icons only, from the band's line down, each label in
-- its tooltip (where the stock window has icon side-tabs).
local SLIM = 48
function ns.GameRail(win, items, active, onSelect, opts)
	local W = Polestar.Widgets
	W.ShellRail(win, items, nil, active, onSelect)
	for i, d in ipairs(items) do
		local b = win.railButtons[i]
		local t = b.Icon
		W.Uncolor(t)
		t:SetTexture(d.icon)
		t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		t:SetSize(24, 24)
		-- As Polestar's rail lights its page's glyph (accent) over idle ones (icon colour): the game's icons
		-- take no tint, so the idle ones are grey and dimmed, the page's (and a hovered one) in full colour.
		b.psRailOn = d.key == active
		if not b.psRailLit then
			b.psRailLit = function(self, hot)
				local lit = self.psRailOn or hot
				self.Icon:SetDesaturated(not lit)
				local v = lit and 1 or 0.6
				self.Icon:SetVertexColor(v, v, v, 1)
			end
			b:HookScript("OnEnter", function(self) self:psRailLit(true) end)
			b:HookScript("OnLeave", function(self) self:psRailLit(false) end)
		end
		b:psRailLit(false)
	end
	if opts and opts.slim then
		local grow = SLIM - win.psRail
		if grow ~= 0 then
			win.psRail = SLIM
			win.Rail:SetWidth(SLIM)
			win.Sidebar:SetPoint("TOPLEFT", win, "TOPLEFT", 1 + SLIM, -1)
			win.Sidebar:SetPoint("BOTTOMLEFT", win, "BOTTOMLEFT", 1 + SLIM, 1)
			win:SetWidth(win:GetWidth() + grow)
			W.LayoutRim(win)
		end
		local top = win.psHead or W.SHELL.header
		for i, b in ipairs(win.railButtons) do
			if b:IsShown() then
				b:SetSize(SLIM, SLIM)
				b.Label:Hide()
				b.Icon:ClearAllPoints()
				b.Icon:SetPoint("CENTER", b, "CENTER", 0, 0)
				b:ClearAllPoints()
				b:SetPoint("TOPLEFT", win.Rail, "TOPLEFT", 0, -(top + (i - 1) * SLIM))
			end
		end
	end
	if not win.Sidebar:IsShown() then ns.Plain(win, win.psRail) end
	if win.psCompact then compactPlace(win) end
end

-- W.ShellFooter, its buttons back on at full alpha: the footer reuses them page
-- to page, and one greyed on the last page would stay greyed. The caller greys
-- its own after (ns.SetEnabled). W.ShellFooter has just set each one's
-- psPrimary from its spec and painted it: a primary dimmed on the last page
-- (psDimPrimary) is forgotten, not made primary again.
function ns.Footer(f, left, right)
	Polestar.Widgets.ShellFooter(f, left, right)
	for _, side in pairs(f.footerButtons) do
		for _, b in ipairs(side) do
			b.psDimPrimary = nil
			ns.SetEnabled(b, true)
		end
	end
end

-- A flyout: a window-skinned panel flush on the right edge of window `f`, as
-- tall as it and `width` wide, that takes the mouse. With the window it reads
-- as one window (joinFlyout): one border and one shadow round both, a
-- divider between. The caller shows it and calls ns.DockFlyout.
function ns.Flyout(f, name, width)
	local d = CreateFrame("Frame", name, f)
	d:SetPoint("TOPLEFT", f, "TOPRIGHT", 0, 0)
	d:SetPoint("BOTTOMLEFT", f, "BOTTOMRIGHT", 0, 0)
	d:SetWidth(width)
	d:EnableMouse(true)
	-- Its outer border is the window's, drawn on psRim (joinFlyout).
	d.psNoBorder = true
	d.psRim = CreateFrame("Frame", nil, d)
	d.psDivider = Polestar.Widgets.Divider(d, true)
	d.psDivider:SetPoint("TOPLEFT", d, "TOPLEFT", 0, 0)
	d.psDivider:SetPoint("BOTTOMLEFT", d, "BOTTOMLEFT", 0, 0)
	Polestar.Theme.Skin(d, "window")
	return d
end
