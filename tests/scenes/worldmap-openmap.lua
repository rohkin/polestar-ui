--@ title: World Map: OpenMap's map in Polestar's look
--@ roots: WorldMapFrame
--@ stubs: stub_worldmap.lua, stub_openmap.lua
-- With OpenMap (OpenMapAPI 6) its map, the game's WorldMapFrame, takes Polestar's look in place (CLIENT.md, rule 15): the stock window art and the nav bar's own art faded, the help button deaf; the map's buttons (close, full screen, both quest log toggles, the filter and its badge, the pin, the floor dropdown, the breadcrumbs and their list arrows) keep their mouse, their labels and the pin's icon, their art faded (the list arrow's hover square emptied, the game writes its alpha) and glyphs, a control box and a hover wash of ours drawn on them, the hover in their HIGHLIGHT layer (no script or hook on them); a breadcrumb the game adds later (NavBar_AddButton) is dressed too, after combat when added in it; the map's menus (floor, filter, a breadcrumb's list) take the menu look by tag, only while the map shows. Under the map a frame of ours (ground, edge, shadow, head, title) that takes no mouse. OpenMap's title bar and corner grips are never faded nor made deaf, and its window is never held. The map keys, the quest log key and the micro button stay the game's (no override, no overlay), so each door opens the one map; nothing of ours shows, hides, places, scales, fades or hooks WorldMapFrame, its canvas, border frame, nav bar or any button it dresses (the stub errors), and no art is touched in combat (queued for after it); our own map is never built, not by /pui map either; switched off, every piece is given back; on again, faded again.
local function one(what)
	assert(WorldMapFrame:IsShown() and not PolestarUIWorldMap, what .. ": not the game's map alone")
end
local function ours(b)
	local n = 0
	for _, r in ipairs({ b:GetRegions() }) do
		if r:GetDrawLayer() == "HIGHLIGHT" and r:IsShown() and r ~= b:GetHighlightTexture() then n = n + 1 end
	end
	return n > 0
end
local function faded(on, what)
	for i, r in ipairs(stub.openMapPieces) do assert((r:GetAlpha() == 0) == on, what .. ": piece " .. i .. (on and " not faded" or " not given back")) end
	for i, t in ipairs(stub.openMapEmptied) do assert((t:GetTexture() == nil) == on, what .. ": art " .. i .. (on and " not emptied" or " not given back")) end
	for i, b in ipairs(stub.openMapDeaf) do assert(b:IsMouseEnabled() ~= on, what .. ": button " .. i .. (on and " still hears" or " still deaf")) end
	for i, k in ipairs(stub.openMapKept) do
		assert(k:GetAlpha() == 1 and k:IsMouseEnabled(), what .. ": OpenMap's chrome " .. i .. " touched")
		local n = k.GetNormalTexture and k:GetNormalTexture()
		assert(not n or n:GetAlpha() == 1, what .. ": OpenMap's chrome " .. i .. " faded")
	end
	for i, b in ipairs(stub.openMapButtons) do
		assert(b:GetAlpha() == 1 and b:IsMouseEnabled(), what .. ": the map's button " .. i .. " lost its mouse or alpha")
		assert(ours(b) == on, what .. ": the map's button " .. i .. (on and " has no hover of ours" or " kept ours"))
	end
	for i, l in ipairs(stub.openMapLabels) do assert(l:GetAlpha() == 1, what .. ": label or icon " .. i .. " faded") end
end
assert(#stub.openMapHolds == 0, "OpenMap's window was held")
assert(not PolestarUIWorldMapTOGGLEWORLDMAP and not PolestarUIWorldMapMicro, "our map doors were taken")
faded(true, "at login")
local home = WorldMapFrame.NavBar.homeButton
local r, g = home.text:GetTextColor()
assert(not (r == 1 and g == 0.82), "the breadcrumb's text kept the game's gold")
stub.pressKey("M")
one("M")
-- A breadcrumb the game adds as the player goes deeper: dressed as it comes.
local crumb = NavBar_AddButton(WorldMapFrame.NavBar, { name = "Eastern Kingdoms" })
assert(crumb:GetNormalTexture():GetAlpha() == 0 and ours(crumb), "a new breadcrumb was not dressed")
-- The map's menus: the menu look by tag while the map shows.
local function openMenu(tag)
	local root = { callbacks = {} }
	function root.AddMenuAcquiredCallback(self, fn) table.insert(self.callbacks, fn) end
	root.tag = tag
	Menu.PopulateDescription(function() end, WorldMapFrame.WorldMapTrackingOptionsButton, root)
	local menu = CreateFrame("Frame", nil, UIParent)
	menu:SetSize(150, 120)
	menu:SetPoint("TOPLEFT", WorldMapFrame.WorldMapTrackingOptionsButton, "BOTTOMLEFT", 0, 0)
	for _, fn in ipairs(root.callbacks) do fn(menu) end
	local kids = { menu:GetChildren() }
	return kids[1] and kids[1]:IsShown()
end
assert(openMenu("MENU_WORLD_MAP_TRACKING") and openMenu("MENU_WORLD_MAP_FLOOR_NAV"), "the map's menus are not in the menu look")
-- Ours: a frame under the map's own children, in its strata, deaf to the mouse.
local look
for _, c in ipairs({ WorldMapFrame:GetChildren() }) do
	if c ~= WorldMapFrame.BorderFrame and c ~= WorldMapFrame.ScrollContainer and c ~= WorldMapFrame.NavBar and not c:IsMouseEnabled() and c:GetFrameLevel() == WorldMapFrame:GetFrameLevel() and c.ground then look = c end
end
assert(look and look:IsVisible(), "no look of ours under the map")
WorldMapFrame.BorderFrame.CloseButton:Click()
assert(not look:IsVisible(), "ours stayed after the map closed")
assert(not openMenu("MENU_WORLD_MAP_TRACKING"), "a menu took the map's look while the map was closed")
QuestLogMicroButton:Click()
one("the micro button")
WorldMapFrame.BorderFrame.CloseButton:Click()
-- In combat: the game's keys open and close it; nothing of ours is laid, only after it.
stub.inCombat = true
stub.pressKey("L")
one("L in combat")
-- The game lays a piece's art again mid-fight (a re-layout): left until combat ends, then faded.
local bg = stub.openMapPieces[1]
bg:SetAlpha(1)
stub.openMapStitched()
local late = NavBar_AddButton(WorldMapFrame.NavBar, { name = "Elwynn Forest" })
assert(bg:GetAlpha() == 1 and stub.openMapCombatWrites == 1 and late:GetNormalTexture():GetAlpha() == 1, "art touched in combat")
stub.inCombat = false
stub.fire("PLAYER_REGEN_ENABLED")
assert(bg:GetAlpha() == 0 and late:GetNormalTexture():GetAlpha() == 0, "the art laid in combat was not faded after it")
-- /pui map opens nothing of ours, and says why.
local said, print0 = {}, print
print = function(m) said[#said + 1] = m end
PolestarUI.Show("map")
print = print0
assert(not PolestarUIWorldMap and said[1] and said[1]:find("OpenMap"), "/pui map did not point to OpenMap's map")
-- Switched off: every piece given back, ours hidden; on again: faded again.
PolestarUI.Switch("map", false)
faded(false, "switched off")
r, g = home.text:GetTextColor()
assert(r == 1 and g == 0.82, "the breadcrumb's text did not get the game's colour back")
assert(not look:IsShown() and WorldMapFrame:IsShown(), "switching off left ours")
PolestarUI.Switch("map", true)
faded(true, "switched on")
assert(look:IsVisible(), "switching on did not bring ours back")
one("switched off and on")
assert(stub.openMapWrites == 0 and #stub.openMapHolds == 0, "our code wrote or held WorldMapFrame")
stub.assertNoErrors()
