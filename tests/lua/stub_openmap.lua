-- OpenMap loaded (after stub_worldmap.lua): OpenMapAPI 6 as Addons/OpenMap.lua
-- reads it (API.lua: HoldWindow, IsWindowHeld, Showing, RegisterCallback for
-- OpenMap_Showing, fired from its hooks on the map's OnShow and OnHide on a
-- change). OpenMap's map is the game's WorldMapFrame; our code must never
-- place, scale, size, reparent, show or hide it: any such call with our code on
-- the stack fails the scene (stub.openMapWrites counts the tries).
stub.addonsLoaded.OpenMap = true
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
M.ScrollContainer = CreateFrame("Frame", nil, M)
M.ScrollContainer:SetPoint("TOPLEFT", M, "TOPLEFT", 2, -63)
M.ScrollContainer:SetPoint("BOTTOMRIGHT", M, "BOTTOMRIGHT", -2, 2)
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
stub.openMapGrips = { button(M, "BOTTOMRIGHT", M, "BOTTOMRIGHT", 1, -1), button(M, "BOTTOMLEFT", M, "BOTTOMLEFT", -1, -1) }
-- The nav bar (an overlay frame of the map's, WorldMapNavBarTemplate): its bar art and its breadcrumbs
-- (NavButtonTemplate: state art, separator arrows, selection, its text, a list arrow; NavigationBar.lua
-- makes and reuses them in NavBar_AddButton).
M.NavBar = CreateFrame("Frame", nil, M)
M.NavBar:SetPoint("TOPLEFT", M, "TOPLEFT", 64, -25)
M.NavBar:SetPoint("TOPRIGHT", M, "TOPRIGHT", -8, -25)
M.NavBar:SetHeight(33)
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
-- The pieces faded, and the frames made deaf: all visible and hearing as the game has them.
local home = M.NavBar.homeButton
stub.openMapPieces = { B.Bg, B.NineSlice.TopEdge, B.PortraitContainer.portrait, B.TitleContainer.TitleText, B.Tutorial:GetNormalTexture(),
	B.CloseButton:GetNormalTexture(), B.MaximizeMinimizeFrame.MaximizeButton:GetNormalTexture(), M.NavBar.InsetBorderBottom,
	home:GetNormalTexture(), home.arrowUp, home.arrowDown, home.selected, home.MenuArrowButton.Art,
	M.SidePanelToggle.OpenButton:GetNormalTexture(), M.SidePanelToggle.OpenButton.shadow, openMapToggle.CloseButton:GetNormalTexture(),
	filter.Icon, filter.ResetButton:GetNormalTexture(), pin.Background, pin.Border, floor.Background, floor.Arrow }
-- Art the game writes the alpha of (the list arrow's square on hover): emptied, not faded.
stub.openMapEmptied = { home.MenuArrowButton.NormalTexture, home.MenuArrowButton.PushedTexture }
stub.openMapDeaf = { B.Tutorial }
-- OpenMap's own chrome (its title bar moves the map, its grips size it): never faded, never deaf.
stub.openMapKept = { handle, stub.openMapGrips[1], stub.openMapGrips[2] }
-- The game's own, kept: the buttons we dress keep their mouse and alpha, the pin's icon and every label.
stub.openMapButtons = { B.CloseButton, B.MaximizeMinimizeFrame.MaximizeButton, B.MaximizeMinimizeFrame.MinimizeButton, home, home.MenuArrowButton,
	M.SidePanelToggle.OpenButton, M.SidePanelToggle.CloseButton, openMapToggle.OpenButton, openMapToggle.CloseButton, filter, filter.ResetButton, pin, floor }
stub.openMapLabels = { pin.Icon, floor.Text, home.text }

stub.openMapWrites = 0
local function ours() local s = debugstack() return s:find("Addons[/\\]OpenMap") or s:find("Modules[/\\]WorldMap") end
local guarded = { WorldMapFrame, WorldMapFrame.ScrollContainer, WorldMapFrame.BorderFrame, M.NavBar, M.SidePanelToggle, openMapToggle }
for _, b in ipairs(stub.openMapButtons) do guarded[#guarded + 1] = b end
for _, fr in ipairs(guarded) do
	for _, name in ipairs({ "SetPoint", "ClearAllPoints", "SetAllPoints", "SetScale", "SetSize", "SetWidth", "SetHeight", "SetParent", "Show", "Hide", "SetShown", "SetAlpha", "SetScript", "HookScript", "SetFrameLevel", "SetFrameStrata", "EnableMouse" }) do
		local orig = fr[name]
		fr[name] = function(self, ...)
			if ours() then
				stub.openMapWrites = stub.openMapWrites + 1
				error("WorldMapFrame (or a part of it): " .. name .. " from Polestar: UI")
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
