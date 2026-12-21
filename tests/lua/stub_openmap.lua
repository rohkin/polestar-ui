-- OpenMap loaded (after stub_worldmap.lua): OpenMapAPI 6 as Addons/OpenMap.lua
-- reads it (API.lua: HoldWindow, IsWindowHeld, Showing, RegisterCallback for
-- OpenMap_Showing, fired from its hooks on the map's OnShow and OnHide on a
-- change). OpenMap's map is the game's WorldMapFrame; our code must never
-- place, scale, size, reparent, show or hide it: any such call with our code on
-- the stack fails the scene (stub.openMapWrites counts the tries), but the
-- compact head's few anchors out of combat (stub.openMapAnchors counts them).
stub.addonsLoaded.OpenMap = true
-- The client's IsInInstance (stub.instance: nil, "pvp", "arena"): OpenMap's own test for leaving the window to Blizzard.
stub.instance = nil
function IsInInstance() return stub.instance ~= nil, stub.instance or "none" end
local held, calls = {}, {}
stub.openMapHolds = calls
OpenMapAPI = { major = 1, version = 6 }
function OpenMapAPI.HoldWindow(owner, on)
	assert(type(owner) == "string", "HoldWindow(owner, on)")
	calls[#calls + 1] = { owner, on and true or false }
	held[owner] = on and true or nil
end
function OpenMapAPI.IsWindowHeld() return next(held) ~= nil end
function OpenMapAPI.Showing() return WorldMapFrame:IsShown() and "stitched" or false end
local callbacks = {}
function OpenMapAPI.RegisterCallback(owner, event, fn)
	callbacks[event] = callbacks[event] or {}
	callbacks[event][owner] = fn
end
function OpenMapAPI.UnregisterCallback(owner, event) if callbacks[event] then callbacks[event][owner] = nil end end
local was = false
local function changed()
	local now = OpenMapAPI.Showing()
	if now == was then return end
	was = now
	for _, fn in pairs(callbacks.OpenMap_Showing or {}) do fn("OpenMap_Showing", now) end
end
WorldMapFrame:HookScript("OnShow", changed)
WorldMapFrame:HookScript("OnHide", changed)
function stub.openMapStitched() for _, fn in pairs(callbacks.OpenMap_StitchedChanged or {}) do fn("OpenMap_StitchedChanged", true) end end

-- The window's pieces Addons/OpenMap.lua fades (Blizzard_WorldMap.xml,
-- PortraitFrameTemplateMinimizable), its canvas under the title and nav
-- strip, and OpenMap's own: its title bar and its two corner grips.
local M = WorldMapFrame
local function tex(f) local t = f:CreateTexture(nil, "ARTWORK") t:SetTexture("Interface/Stock") return t end
local function button(parent, ...)
	local b = CreateFrame("Button", nil, parent)
	b:SetNormalTexture("Interface/Stock")
	b:SetSize(24, 24)
	b:EnableMouse(true)
	if ... then b:SetPoint(...) end
	return b
end
-- The head over the canvas (Blizzard_WorldMap.xml/.lua): TitleCanvasSpacerFrame, its
-- bottom-right written by UpdateSpacerFrameAnchoring (67 under the top, the quest log's
-- width in while it shows), the canvas hung off it; Minimize/Maximize write the nav bar's
-- top-left again.
WorldMapConstants = WorldMapConstants or { NAVBAR_X_OFFSET = -50 }
M.questLogWidth = 333
M.TitleCanvasSpacerFrame = CreateFrame("Frame", nil, M)
M.TitleCanvasSpacerFrame:SetPoint("TOPLEFT", M, "TOPLEFT", 2, 0)
function M:UpdateSpacerFrameAnchoring()
	local log = rawget(self, "QuestLog")
	self.TitleCanvasSpacerFrame:SetPoint("BOTTOMRIGHT", self, "TOPRIGHT", (log and log:IsShown()) and -3 - self.questLogWidth or -3, -67)
	stub.spacerFits = (stub.spacerFits or 0) + 1
end
function M:IsMaximized() return self.isMaximized or false end
function M:Minimize()
	self.isMaximized = false
	self.NavBar:SetPoint("TOPLEFT", self.TitleCanvasSpacerFrame, "TOPLEFT", 64, -25)
end
function M:Maximize()
	self.isMaximized = true
	self.NavBar:SetPoint("TOPLEFT", self.TitleCanvasSpacerFrame, "TOPLEFT", 8, -25)
end
M:UpdateSpacerFrameAnchoring()
-- The game lays the head again on every opening (the script, so before OpenMap's hooks).
M:SetScript("OnShow", function(self) self:UpdateSpacerFrameAnchoring() end)
M.ScrollContainer = CreateFrame("Frame", nil, M)
M.ScrollContainer:SetPoint("TOPLEFT", M.TitleCanvasSpacerFrame, "BOTTOMLEFT", 0, 0)
M.ScrollContainer:SetPoint("BOTTOMRIGHT", M, "BOTTOMRIGHT", -3, 2)
-- The quest log panel as AttachQuestLog lays it (QuestMapFrame, the map's child, hidden).
QuestMapFrame = CreateFrame("Frame", "QuestMapFrame", M)
QuestMapFrame:SetSize(330, 0)
QuestMapFrame:SetPoint("TOPRIGHT", M, "TOPRIGHT", -3, -25)
QuestMapFrame:SetPoint("BOTTOMRIGHT", M, "BOTTOMRIGHT", -3, 3)
QuestMapFrame:Hide()
M.QuestLog = QuestMapFrame
local B = M.BorderFrame
B:SetAllPoints(M)
B:SetFrameStrata("HIGH")
B.Bg = tex(B)
B.NineSlice = CreateFrame("Frame", nil, B)
B.NineSlice.TopEdge = tex(B.NineSlice)
B.PortraitContainer = CreateFrame("Frame", nil, B)
B.PortraitContainer.portrait = tex(B.PortraitContainer)
B.TitleContainer = CreateFrame("Frame", nil, B)
B.TitleContainer.TitleText = B.TitleContainer:CreateFontString(nil, "OVERLAY")
B.Tutorial = button(B, "TOPLEFT", B, "TOPLEFT", 43, 19)
B.CloseButton:SetNormalTexture("Interface/Stock")
B.CloseButton:EnableMouse(true)
B.MaximizeMinimizeFrame = CreateFrame("Frame", nil, B)
B.MaximizeMinimizeFrame.MaximizeButton = button(B.MaximizeMinimizeFrame)
B.MaximizeMinimizeFrame.MinimizeButton = button(B.MaximizeMinimizeFrame)
-- Placed as PortraitFrameTemplateMinimizable has them: close in the top-right corner, full screen left of it (windowed).
B.CloseButton:SetSize(24, 24)
B.CloseButton:SetPoint("TOPRIGHT", B, "TOPRIGHT", -2, -1)
B.MaximizeMinimizeFrame:SetSize(24, 24)
B.MaximizeMinimizeFrame:SetPoint("RIGHT", B.CloseButton, "LEFT", 0, 0)
B.MaximizeMinimizeFrame.MaximizeButton:SetAllPoints(B.MaximizeMinimizeFrame)
B.MaximizeMinimizeFrame.MinimizeButton:SetAllPoints(B.MaximizeMinimizeFrame)
B.MaximizeMinimizeFrame.MinimizeButton:Hide()
local handle = CreateFrame("Frame", nil, M)
handle:SetPoint("TOPLEFT", M, "TOPLEFT", 70, 0)
handle:SetPoint("TOPRIGHT", M, "TOPRIGHT", -70, 0)
handle:SetHeight(22)
handle:EnableMouse(true)
-- OpenMap's corner grips (Window.lua's Grip: the chat window's size grabber as state art, the left one mirrored).
local function grip(mirrored, ...)
	local g = button(M, ...)
	local n = g:GetNormalTexture()
	n:SetTexture(386864) -- Interface\ChatFrame\UI-ChatIM-SizeGrabber-Up
	g:SetPushedTexture(386863)
	n:SetTexCoord(mirrored and 1 or 0, mirrored and 0 or 1, 0, 1)
	function n:GetTexCoord() return unpack(self.texCoord) end
	return g
end
stub.openMapGrips = { grip(false, "BOTTOMRIGHT", M, "BOTTOMRIGHT", 1, -1), grip(true, "BOTTOMLEFT", M, "BOTTOMLEFT", -1, -1) }
-- The nav bar (an overlay frame of the map's, WorldMapNavBarTemplate): its bar art and its breadcrumbs
-- (NavButtonTemplate: state art, separator arrows, selection, its text, a list arrow; NavigationBar.lua
-- makes and reuses them in NavBar_AddButton).
M.NavBar = CreateFrame("Frame", nil, M)
M.NavBar:SetPoint("TOPLEFT", M.TitleCanvasSpacerFrame, "TOPLEFT", 64, -25)
M.NavBar:SetPoint("BOTTOMRIGHT", M.TitleCanvasSpacerFrame, "BOTTOMRIGHT", WorldMapConstants.NAVBAR_X_OFFSET, 9)
M.NavBar.InsetBorderBottom = tex(M.NavBar)
local function crumbButton(after)
	local b = button(M.NavBar)
	b:SetSize(110, 30)
	if after then b:SetPoint("LEFT", after, "RIGHT", 14, 0) else b:SetPoint("LEFT", M.NavBar, "LEFT", 0, 0) end
	b.arrowUp, b.arrowDown, b.selected = tex(b), tex(b), tex(b)
	b.text = b:CreateFontString(nil, "OVERLAY")
	b.text:SetFont("Fonts\\FRIZQT__.TTF", 12, "")
	b.text:SetTextColor(1, 0.82, 0, 1)
	b.text:SetPoint("LEFT", b, "LEFT", 20, 0)
	local a = button(b, "RIGHT", b, "RIGHT", -2, 0)
	a.Art = tex(a)
	a.NormalTexture, a.PushedTexture = a:GetNormalTexture(), tex(a)
	b.MenuArrowButton = a
	return b
end
M.NavBar.homeButton = crumbButton()
M.NavBar.homeButton.text:SetText("World")
M.NavBar.homeButton:SetWidth(M.NavBar.homeButton.text:GetStringWidth() + 53)
M.NavBar.navList = { M.NavBar.homeButton }
M.NavBar.overflowButton = crumbButton()
M.NavBar.overflowButton:Hide()
function NavBar_AddButton(nav, data)
	local b = crumbButton(nav.navList[#nav.navList])
	b.text:SetText(data.name)
	b.MenuArrowButton:SetShown(data.listFunc ~= nil)
	b:SetWidth(b.text:GetStringWidth() + (data.listFunc and 53 or 30)) -- as NavigationBar.lua sizes it
	nav.navList[#nav.navList + 1] = b
	return b
end
-- The quest log toggles (WorldMapSidePanelToggleTemplate): the map's own, and OpenMap's copy on the full-screen map.
local function toggle(...)
	local t = CreateFrame("Frame", nil, M)
	t:SetSize(32, 32)
	t:SetPoint(...)
	t.OpenButton, t.CloseButton = button(t, "CENTER", t, "CENTER", 0, 0), button(t, "CENTER", t, "CENTER", 0, 0)
	t.OpenButton.shadow = tex(t.OpenButton)
	t.CloseButton:Hide()
	return t
end
M.SidePanelToggle = toggle("BOTTOMRIGHT", M.ScrollContainer, "BOTTOMRIGHT", -2, 1)
local openMapToggle = toggle("BOTTOMRIGHT", M.ScrollContainer, "BOTTOMRIGHT", -40, 1)
-- The filter (a DropdownButton: its icon, a "filters changed" badge), the pin button (its ring and
-- ground, its pin icon), and the floor dropdown (WowStyle1DropdownTemplate: its ground, arrow, label).
local filter = CreateFrame("DropdownButton", nil, M)
filter:SetSize(32, 32)
filter:SetPoint("TOPRIGHT", M.ScrollContainer, "TOPRIGHT", -4, -2)
filter:EnableMouse(true)
filter.Icon = tex(filter)
filter.ResetButton = button(filter, "CENTER", filter, "TOPRIGHT", -5, -7)
M.WorldMapTrackingOptionsButton = filter
local pin = button(M, "TOPRIGHT", M.ScrollContainer, "TOPRIGHT", -4, -34)
pin:SetSize(32, 32)
pin.Background, pin.Border, pin.Icon = tex(pin), tex(pin), tex(pin)
M.WorldMapTrackingPinButton = pin
local floor = CreateFrame("DropdownButton", nil, M)
floor:SetSize(160, 26)
floor:SetPoint("TOPLEFT", M.ScrollContainer, "TOPLEFT", 2, 0)
floor:EnableMouse(true)
floor.Background, floor.Arrow = tex(floor), tex(floor)
floor.Text = floor:CreateFontString(nil, "OVERLAY")
floor.Text:SetFont("Fonts\\FRIZQT__.TTF", 12, "")
floor.Text:SetText("Upper Floor")
floor.Text:SetPoint("LEFT", floor, "LEFT", 10, 0)
M.overlayFrames = { floor, filter, pin, M.NavBar, M.SidePanelToggle }
-- The window's own rock ground (a named region of the map, at its own frame level).
local rock = M:CreateTexture("WorldMapFrameBg", "BACKGROUND")
rock:SetTexture("Interface/Stock")
-- A SearchBoxTemplate box: its rim (Left, Middle, Right), magnifier, hint and clear button.
local function searchBox(parent, w)
	local e = CreateFrame("EditBox", nil, parent)
	e:SetSize(w, 20)
	e.Left, e.Middle, e.Right = tex(e), tex(e), tex(e)
	e.Left:SetSize(8, 20)
	e.Left:SetPoint("LEFT", e, "LEFT", -5, 0)
	e.Right:SetSize(8, 20)
	e.Right:SetPoint("RIGHT", e, "RIGHT", 5, 0)
	e.Middle:SetHeight(20)
	e.Middle:SetPoint("LEFT", e.Left, "RIGHT", 0, 0)
	e.Middle:SetPoint("RIGHT", e.Right, "LEFT", 0, 0)
	e.searchIcon = tex(e)
	e.searchIcon:SetSize(10, 10)
	e.searchIcon:SetPoint("LEFT", e, "LEFT", 0, 0)
	e.Instructions = e:CreateFontString(nil, "ARTWORK")
	e.Instructions:SetFont("Fonts\\FRIZQT__.TTF", 12, "")
	e.Instructions:SetText("Search")
	e.Instructions:SetTextColor(0.5, 0.5, 0.5, 1)
	e.Instructions:SetPoint("LEFT", e, "LEFT", 14, 0)
	e.clearButton = button(e, "RIGHT", e, "RIGHT", -2, 0)
	e.clearButton:SetSize(14, 14)
	e.clearButton.Icon = tex(e.clearButton)
	return e
end
-- OpenMap's own pieces: no names, found by shape. Its place search (a holder on the map, the box in it),
-- its place before ours (stub.openMapBoxPlace), and the rail's tab and fold arrow (keys main, arrow, favs).
local holder = CreateFrame("Frame", nil, M)
holder:SetSize(220, 28)
holder:SetPoint("TOPRIGHT", M, "TOPRIGHT", -120, -4)
local box = searchBox(holder, 160)
box:SetPoint("RIGHT", B.CloseButton, "LEFT", -150, 0)
stub.openMapBox = box
stub.openMapBoxPlace = { box:GetPoint(1) }
local rail = CreateFrame("Frame", nil, M)
rail:SetSize(40, 120)
rail:SetPoint("TOPLEFT", M, "TOPRIGHT", 0, -80)
rail.main = button(rail, "TOP", rail, "TOP", 0, -4)
rail.main.icon, rail.main.selected = tex(rail.main), tex(rail.main)
rail.arrow = button(rail, "BOTTOM", rail, "BOTTOM", 0, 4)
rail.arrow.icon = tex(rail.arrow)
rail.favs = CreateFrame("Frame", nil, rail)
stub.openMapRail = rail

-- The quest log panel (QuestMapFrame's list: QuestScrollFrame, Blizzard_QuestMapFrame.xml): its parchment
-- and frame, search box, count, gear, minimal scroll bar, and the pools of zone headings and quest rows
-- QuestLogQuests_Update hands out (stub.quests: { head, collapsed } or { title, tracked }).
local QS = CreateFrame("Frame", "QuestScrollFrame", QuestMapFrame)
QS:SetAllPoints(QuestMapFrame)
QS.Background = tex(QS)
QS.BorderFrame = CreateFrame("Frame", nil, QS)
QS.BorderFrame.Top, QS.BorderFrame.Shadow = tex(QS.BorderFrame), tex(QS.BorderFrame)
QS.SearchBox = searchBox(QS, 200)
QS.SearchBox:SetPoint("TOPLEFT", QS, "TOPLEFT", 20, -52)
QS.SettingsDropdown = button(QS, "TOPRIGHT", QS, "TOPRIGHT", -12, -52)
QS.SettingsDropdown:SetSize(22, 22)
QS.SettingsDropdown.Icon = tex(QS.SettingsDropdown)
QuestLogCount = CreateFrame("Frame", "QuestLogCount", QuestMapFrame)
QuestLogCount:SetSize(90, 20)
QuestLogCount:SetPoint("TOPLEFT", QS, "TOPLEFT", 20, -24)
QuestLogCount.Left, QuestLogCount.Right = tex(QuestLogCount), tex(QuestLogCount)
QuestLogCount.Left:SetPoint("LEFT", QuestLogCount, "LEFT", 0, 0)
QuestLogCount.Right:SetPoint("RIGHT", QuestLogCount, "RIGHT", 0, 0)
QuestLogQuestCount = QuestLogCount:CreateFontString("QuestLogQuestCount", "OVERLAY")
QuestLogQuestCount:SetFont("Fonts\\FRIZQT__.TTF", 12, "")
QuestLogQuestCount:SetText("3/25")
QuestLogQuestCount:SetTextColor(1, 0.82, 0, 1)
QuestLogQuestCount:SetPoint("CENTER", QuestLogCount, "CENTER", 0, 0)
local sb = CreateFrame("Frame", nil, QS)
sb:SetSize(8, 260)
sb:SetPoint("TOPRIGHT", QS, "TOPRIGHT", -2, -86)
sb.Track = CreateFrame("Frame", nil, sb)
sb.Track:SetAllPoints(sb)
sb.Track.Begin, sb.Track.Middle, sb.Track.End = tex(sb.Track), tex(sb.Track), tex(sb.Track)
sb.Track.Thumb = CreateFrame("Frame", nil, sb.Track)
sb.Track.Thumb:SetSize(8, 60)
sb.Track.Thumb:SetPoint("TOP", sb.Track, "TOP", 0, 0)
sb.Track.Thumb.Begin, sb.Track.Thumb.Middle, sb.Track.Thumb.End = tex(sb.Track.Thumb), tex(sb.Track.Thumb), tex(sb.Track.Thumb)
sb.Back = button(sb, "BOTTOM", sb, "TOP", 0, 0)
sb.Forward = button(sb, "TOP", sb, "BOTTOM", 0, 0)
QS.ScrollBar = sb
QS.Contents = CreateFrame("Frame", nil, QS)
QS.Contents:SetPoint("TOPLEFT", QS, "TOPLEFT", 10, -86)
QS.Contents:SetPoint("BOTTOMRIGHT", QS, "BOTTOMRIGHT", -14, 4)
-- ObjectPoolMixin: Acquire, ReleaseAll, EnumerateActive in the order handed out.
local function pool(make)
	local p = { free = {}, order = {} }
	function p:Acquire()
		local b = table.remove(self.free) or make()
		self.order[#self.order + 1] = b
		b:Show()
		return b
	end
	function p:ReleaseAll()
		for _, b in ipairs(self.order) do b:Hide(); self.free[#self.free + 1] = b end
		self.order = {}
	end
	function p:EnumerateActive()
		local i = 0
		return function() i = i + 1 local b = self.order[i] if b then return b, true end end
	end
	return p
end
QS.headerFramePool = pool(function()
	local h = CreateFrame("Button", nil, QS.Contents)
	h:SetSize(290, 24)
	h.Background = tex(h)
	h.ButtonText = h:CreateFontString(nil, "OVERLAY")
	h.ButtonText:SetFont("Fonts\\FRIZQT__.TTF", 12, "")
	h.ButtonText:SetTextColor(1, 0.82, 0, 1)
	h.ButtonText:SetPoint("LEFT", h, "LEFT", 22, 0)
	h.CollapseButton = button(h, "LEFT", h, "LEFT", 2, 0)
	h.CollapseButton:SetSize(16, 16)
	return h
end)
QS.titleFramePool = pool(function()
	local r = CreateFrame("Button", nil, QS.Contents)
	r:SetSize(290, 38)
	r.Text = r:CreateFontString(nil, "OVERLAY")
	r.Text:SetFont("Fonts\\FRIZQT__.TTF", 12, "")
	r.Text:SetTextColor(1, 0.82, 0, 1)
	r.Text:SetPoint("TOPLEFT", r, "TOPLEFT", 32, -6)
	r.Checkbox = CreateFrame("Frame", nil, r)
	r.Checkbox:SetSize(16, 16)
	r.Checkbox:SetPoint("LEFT", r, "LEFT", 8, 0)
	-- The check is an atlas, which SetTexture replaces and SetAtlas replaces again, as in the client.
	local mark = r.Checkbox:CreateTexture(nil, "ARTWORK")
	mark:SetAtlas("common-icon-checkmark")
	mark.SetTexture = function(self, t) self.texture, self.atlas, self.color = t, nil, nil return true end
	mark.SetAtlas = function(self, a) self.atlas, self.texture = a, nil return true end
	r.Checkbox.CheckMark = mark
	return r
end)
stub.quests = {}
-- The game's rebuild of the list: every heading and row handed out again, in order; a row's check shown
-- or hidden by the game's own CheckMark:SetShown (stub.quests[i].tracked).
function QuestLogQuests_Update()
	QS.headerFramePool:ReleaseAll()
	QS.titleFramePool:ReleaseAll()
	local y = 0
	for _, e in ipairs(stub.quests) do
		if e.head then
			local h = QS.headerFramePool:Acquire()
			h:SetPoint("TOPLEFT", QS.Contents, "TOPLEFT", 0, -y)
			h.ButtonText:SetText(e.head)
			h.CollapseButton.collapsed = e.collapsed or false
			y = y + 26
		else
			local r = QS.titleFramePool:Acquire()
			r:SetPoint("TOPLEFT", QS.Contents, "TOPLEFT", 0, -y)
			r.Text:SetText(e.title)
			r.Checkbox.CheckMark:SetShown(e.tracked and true or false)
			y = y + 40
		end
	end
end

-- The pieces faded, and the frames made deaf: all visible and hearing as the game has them.
local home = M.NavBar.homeButton
stub.openMapPieces = { B.Bg, B.NineSlice.TopEdge, B.PortraitContainer.portrait, B.TitleContainer.TitleText, B.Tutorial:GetNormalTexture(),
	B.CloseButton:GetNormalTexture(), B.MaximizeMinimizeFrame.MaximizeButton:GetNormalTexture(), M.NavBar.InsetBorderBottom,
	home:GetNormalTexture(), home.arrowUp, home.arrowDown, home.selected, home.MenuArrowButton.Art,
	M.SidePanelToggle.OpenButton:GetNormalTexture(), M.SidePanelToggle.OpenButton.shadow, openMapToggle.CloseButton:GetNormalTexture(),
	filter.Icon, filter.ResetButton:GetNormalTexture(), pin.Background, pin.Border, floor.Background, floor.Arrow,
	-- the window's rock ground, the quest log's parchment and frame, both search boxes' rims, its gear's and the
	-- scroll bar's art, the rail's tab and arrow art, the grips' state art
	rock, QS.Background, QS.BorderFrame.Top, QS.BorderFrame.Shadow, QS.SearchBox.Left, QS.SearchBox.Middle, QS.SearchBox.Right,
	box.Left, box.Middle, box.Right, QS.SettingsDropdown:GetNormalTexture(), sb.Track.Begin, sb.Track.Middle, sb.Track.End,
	sb.Track.Thumb.Begin, sb.Track.Thumb.Middle, sb.Track.Thumb.End, sb.Back:GetNormalTexture(), sb.Forward:GetNormalTexture(),
	rail.main:GetNormalTexture(), rail.arrow:GetNormalTexture(), stub.openMapGrips[1]:GetNormalTexture(), stub.openMapGrips[2]:GetNormalTexture() }
-- Art the game writes the alpha of (the list arrow's square on hover): emptied, not faded.
stub.openMapEmptied = { home.MenuArrowButton.NormalTexture, home.MenuArrowButton.PushedTexture, QS.SearchBox.searchIcon, box.searchIcon,
	QS.SearchBox.clearButton.Icon, box.clearButton.Icon, rail.main.icon }
stub.openMapDeaf = { B.Tutorial }
-- OpenMap's own chrome (its title bar moves the map): never faded, never deaf. Its grips keep their mouse and alpha
-- (stub.openMapGrips) but their art is faded and a glyph of ours drawn on them; its rail keeps its selected edge.
stub.openMapKept = { handle }
-- The game's own, kept: the buttons we dress keep their mouse and alpha, the pin's icon and every label.
stub.openMapButtons = { B.CloseButton, B.MaximizeMinimizeFrame.MaximizeButton, B.MaximizeMinimizeFrame.MinimizeButton, home, home.MenuArrowButton,
	M.SidePanelToggle.OpenButton, M.SidePanelToggle.CloseButton, openMapToggle.OpenButton, openMapToggle.CloseButton, filter, filter.ResetButton, pin, floor,
	stub.openMapGrips[1], stub.openMapGrips[2], rail.main, rail.arrow, QS.SettingsDropdown, QS.SearchBox.clearButton, box.clearButton, sb.Back, sb.Forward }
stub.openMapLabels = { pin.Icon, floor.Text, home.text, QS.SearchBox.Instructions, box.Instructions, QuestLogQuestCount, rail.main.icon, rail.arrow.icon }

stub.openMapWrites = 0
local function ours() local s = debugstack() return s:find("Addons[/\\]OpenMap") or s:find("Modules[/\\]WorldMap") end
local guarded = { WorldMapFrame, WorldMapFrame.ScrollContainer, WorldMapFrame.BorderFrame, M.NavBar, M.SidePanelToggle, openMapToggle,
	M.TitleCanvasSpacerFrame, QuestMapFrame, QS, QS.SearchBox, QS.Contents, box, rail, rail.main, rail.arrow }
for _, b in ipairs(stub.openMapButtons) do guarded[#guarded + 1] = b end
-- The compact head's anchors, the only writes ours may make on the map's frames (docs/addons.md,
-- "OpenMap"), never in combat: the spacer's bottom-right, the nav bar's top-left and bottom-right,
-- the quest log's top-right, and OpenMap's own place search box (any point: it is OpenMap's frame, moved into
-- the tab row and back). Only out of combat. stub.openMapAnchors counts the SetPoints.
local allowed = { [M.TitleCanvasSpacerFrame] = { BOTTOMRIGHT = true }, [M.NavBar] = { TOPLEFT = true, BOTTOMRIGHT = true },
	[QuestMapFrame] = { TOPRIGHT = true }, [box] = { SetPoint = true, ClearAllPoints = true } }
local function mayWrite(fr, name, point)
	local a = allowed[fr]
	if stub.inCombat or not a then return false end
	if a[name] then return true end
	return name == "SetPoint" and a[point] == true
end
stub.openMapAnchors = 0
for _, fr in ipairs(guarded) do
	for _, name in ipairs({ "SetPoint", "ClearAllPoints", "SetAllPoints", "SetScale", "SetSize", "SetWidth", "SetHeight", "SetParent", "Show", "Hide", "SetShown", "SetAlpha", "SetScript", "HookScript", "SetFrameLevel", "SetFrameStrata", "EnableMouse" }) do
		local orig = fr[name]
		fr[name] = function(self, ...)
			if ours() then
				local point = ...
				if mayWrite(fr, name, point) then
					if name == "SetPoint" then stub.openMapAnchors = stub.openMapAnchors + 1 end
				else
					stub.openMapWrites = stub.openMapWrites + 1
					error("WorldMapFrame (or a part of it): " .. name .. (name == "SetPoint" and (" " .. tostring(point)) or "") .. " from Polestar: UI" .. (stub.inCombat and " in combat" or ""))
				end
			end
			return orig(self, ...)
		end
	end
end
-- SetAlpha on a region (a texture, a font string) in combat: counted, as asked of ours.
stub.openMapCombatWrites = 0
for _, r in ipairs(stub.openMapPieces) do
	local orig = r.SetAlpha
	r.SetAlpha = function(self, ...)
		if stub.inCombat then stub.openMapCombatWrites = stub.openMapCombatWrites + 1 end
		return orig(self, ...)
	end
end
