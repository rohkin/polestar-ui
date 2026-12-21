--@ title: World Map: OpenMap's map in Polestar's look
--@ roots: WorldMapFrame
--@ stubs: stub_worldmap.lua, stub_openmap.lua
-- With OpenMap (OpenMapAPI 6) its map, the game's WorldMapFrame, takes Polestar's look in place (CLIENT.md, rule 15): the stock window art and the nav bar's own art faded, the help button deaf; the map's buttons (close, full screen, both quest log toggles, the filter and its badge, the pin, the floor dropdown, the breadcrumbs and their list arrows) keep their mouse, their labels and the pin's icon, their art faded (the list arrow's hover square emptied, the game writes its alpha) and glyphs, a control box and a hover wash of ours drawn on them, the hover in their HIGHLIGHT layer (no script or hook on them); a breadcrumb the game adds later (NavBar_AddButton) is dressed too, after combat when added in it; the map's menus (floor, filter, a breadcrumb's list) take the menu look by tag, only while the map shows. Under the map a frame of ours (ground, edge, shadow, head, title) that takes no mouse. OpenMap's title bar and corner grips are never faded nor made deaf, and its window is never held. The map keys, the quest log key and the micro button stay the game's (no override, no overlay), so each door opens the one map; nothing of ours shows, hides, places, scales, fades or hooks WorldMapFrame, its canvas, border frame, nav bar or any button it dresses (the stub errors), and no art is touched in combat (queued for after it); our own map is never built, not by /pui map either; switched off, every piece is given back; on again, faded again. Also: the compact head (opened, the spacer 96 and the canvas hung off it, the nav bar re-applied after Maximize and Minimize, the quest log's top-right 44 down, OpenMap's search box in the tab row, its width and its own place followed; in combat the game's 67 and no write, ours after it; stood down and given back in a battleground or arena; given back switched off, ours again on), the quest log as a flyout column (the stock parchment, frame, search rims and scroll bar faded, headings dressed after QuestLogQuests_Update, rows boxed, the tracking check the stock texture in our glyph shown and hidden by the game's own SetShown with no hook on it, queued in combat), OpenMap's grips, rail and search box.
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
local WM, T = WorldMapFrame, Polestar.Theme
local spacer, nav, QS = WM.TitleCanvasSpacerFrame, WM.NavBar, QuestScrollFrame
local box, rail, grips = stub.openMapBox, stub.openMapRail, stub.openMapGrips
-- The anchor a frame has at a point: its relative frame, relative point, x and y.
local function pt(f, which)
	for i = 1, f:GetNumPoints() do
		local p, rel, rp, x, y = f:GetPoint(i)
		if p == which then return rel, rp, x, y end
	end
end
local function at(f, which, rel, rp, x, y, what)
	local r, q, ax, ay = pt(f, which)
	assert(r == rel and q == rp and ax == x and ay == y, what .. ": " .. which .. " is " .. tostring(rp) .. " " .. tostring(ax) .. ", " .. tostring(ay))
end
-- The compact head's anchors (Addons/OpenMap.lua: ours on the nav bar, the quest log and OpenMap's search box)
-- or the game's own: PAD in from the window, crumbs centred on the 36 tab row (27 up from the 96 head's foot).
local NAV_X = ((Polestar.Widgets.SHELL and Polestar.Widgets.SHELL.pad or 32) - 8) - 22
local function geo(on, what)
	if on then
		at(nav, "TOPLEFT", spacer, "BOTTOMLEFT", NAV_X, 27, what)
		local rel, rp, x, y = pt(nav, "BOTTOMRIGHT")
		assert(rel == spacer and rp == "BOTTOMRIGHT" and y == 9 and x < -50, what .. ": nav bar's right end not ours")
		at(QuestMapFrame, "TOPRIGHT", WM, "TOPRIGHT", -3, -44, what)
		at(box, "RIGHT", spacer, "BOTTOMRIGHT", -8, 18, what)
	else
		at(nav, "TOPLEFT", spacer, "TOPLEFT", WM:IsMaximized() and 8 or 64, -25, what)
		at(nav, "BOTTOMRIGHT", spacer, "BOTTOMRIGHT", -50, 9, what)
		at(QuestMapFrame, "TOPRIGHT", WM, "TOPRIGHT", -3, -25, what)
		at(box, stub.openMapBoxPlace[1], stub.openMapBoxPlace[2], stub.openMapBoxPlace[3], stub.openMapBoxPlace[4], stub.openMapBoxPlace[5], what)
	end
end
-- The spacer's bottom-right: the head's height under the window's top, the quest log's width in while it shows.
local function head(h, what)
	local rel, rp, x, y = pt(spacer, "BOTTOMRIGHT")
	assert(rel == WM and rp == "TOPRIGHT" and y == -h, what .. ": the head is " .. tostring(y) .. ", not " .. h)
	assert(x == (QuestMapFrame:IsShown() and -3 - WM.questLogWidth or -3), what .. ": the head's right end moved (" .. tostring(x) .. ")")
end
local function near(a, b) return math.abs(a - b) < 1e-6 end
local function colour(r, g, b, name, what)
	local tr, tg, tb = T.Color(name)
	assert(near(r, tr) and near(g, tg) and near(b, tb), what .. ": not the " .. name .. " colour")
end
-- A string of ours (shown, drawn) carrying this text, and a shown texture of ours on a frame.
local function ourText(f, text)
	for _, r in ipairs({ f:GetRegions() }) do
		if r:GetObjectType() == "FontString" and r ~= rawget(f, "ButtonText") and r:GetText() == text and r:IsShown() and r:GetAlpha() > 0 then return r end
	end
end
local function hasTex(f, path)
	for _, r in ipairs({ f:GetRegions() }) do
		if r:GetObjectType() == "Texture" and r:GetTexture() == path and r:IsShown() then return true end
	end
	return false
end
-- OpenMap's own pieces: the grips' glyphs, the rail's tab and arrow, the search boxes' hints and magnifiers.
local function pieces(on, what)
	local r, g, b = rail.arrow.icon:GetVertexColor()
	assert(rail.arrow.icon.desaturated == on, what .. ": the rail's fold arrow " .. (on and "not greyed" or "still greyed"))
	if on then colour(r, g, b, "icon", what .. ": the fold arrow") else assert(r == 1 and g == 1 and b == 1, what .. ": the fold arrow's colour not given back") end
	assert(rail.main.selected:GetAlpha() == 1 and rail.main.icon:GetAlpha() == 1, what .. ": the rail's lit edge or picture faded")
	for i, bx in ipairs({ box, QS.SearchBox }) do
		local fr, fg, fb = bx.Instructions:GetTextColor()
		if on then colour(fr, fg, fb, "textDim", what .. ": search hint " .. i) else assert(fr == 0.5 and fg == 0.5, what .. ": search hint " .. i .. " colour not given back") end
	end
	for i, gr in ipairs(grips) do assert(gr:GetNormalTexture():GetAlpha() == (on and 0 or 1), what .. ": grip " .. i .. " art") end
end
local function faded(on, what)
	pieces(on, what)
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
-- The compact head's anchors are ours from the login (the map closed: the game lays the spacer at 67 on its next opening);
-- the quest count's own frame is faded, the column's head shows it.
head(67, "at login")
geo(true, "at login")
assert(QuestLogCount:GetAlpha() == 0, "the quest count is not faded under our own head")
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
-- Opened: the game's OnShow laid the head at 67, ours made it 96 (60 band + 36 tab row) in the same call, the canvas
-- hanging off it by the game's own anchors (never written); our band is the compact one.
head(96, "M")
assert(look.tall == true, "the compact band is not ours")
at(WM.ScrollContainer, "TOPLEFT", spacer, "BOTTOMLEFT", 0, 0, "the canvas")
geo(true, "M")
assert(stub.openMapAnchors > 0 and stub.openMapWrites == 0, "no anchor written, or something else was")
-- Minimize and Maximize: the game writes the nav bar's top-left again, ours puts it back in the same call.
WM:Maximize()
at(nav, "TOPLEFT", spacer, "BOTTOMLEFT", NAV_X, 27, "Maximize")
WM:Minimize()
at(nav, "TOPLEFT", spacer, "BOTTOMLEFT", NAV_X, 27, "Minimize")
-- OpenMap sizes and places its own search box again: the crumbs' right end follows its width, the box stays in our tab row,
-- OpenMap's place is the one given back.
local _, _, wide = pt(nav, "BOTTOMRIGHT")
box:SetWidth(200)
local _, _, wider = pt(nav, "BOTTOMRIGHT")
assert(wider == wide - 40, "the crumbs' right end did not follow the search box's width")
box:ClearAllPoints()
box:SetPoint("RIGHT", WM.BorderFrame.CloseButton, "LEFT", -200, 0)
stub.openMapBoxPlace = { "RIGHT", WM.BorderFrame.CloseButton, "LEFT", -200, 0 }
geo(true, "OpenMap's own place")
-- The quest log opens as a full-height column: the head's right end gives it its width, its own head row shows.
stub.quests = { { head = "Elwynn Forest" }, { title = "Kobold Candles", tracked = true }, { title = "The Fargodeep Mine", tracked = false }, { head = "Westfall", collapsed = true } }
QuestMapFrame:Show()
WM:UpdateSpacerFrameAnchoring()
QuestLogQuests_Update()
head(96, "the quest log")
assert(look.side:IsShown() and look.qTitle:IsShown() and look.qCount:IsShown() and look.qLine:IsShown() and look.qRule:IsShown(), "the quest column's head row is not ours")
assert(look.qCount:GetText():find("/", 1, true), "the quest count is not in the head row")
-- Zone headings, dressed as the list is rebuilt: the game's plate, text and plus/minus faded, a caret, the name and a hover of ours.
local names = { "Elwynn Forest", "Westfall" }
local function dressedList(what)
	local heads, rows = QS.headerFramePool.order, QS.titleFramePool.order
	for i, h in ipairs(heads) do
		assert(h.ButtonText:GetAlpha() == 0 and h.Background:GetAlpha() == 0 and h.CollapseButton:GetNormalTexture():GetAlpha() == 0, what .. ": heading " .. i .. "'s own art not faded")
		assert(ourText(h, h.ButtonText:GetText()) and ours(h), what .. ": heading " .. i .. " has no name or hover of ours")
		local folded = h.CollapseButton.collapsed
		assert(hasTex(h, T.Media(folded and "chevron-right" or "chevron-down")) and not hasTex(h, T.Media(folded and "chevron-down" or "chevron-right")), what .. ": heading " .. i .. "'s caret")
	end
	-- Quest rows: boxed, nothing of the game's faded; the tracking check is the stock texture itself in our glyph.
	for i, row in ipairs(rows) do
		local mark = row.Checkbox.CheckMark
		assert(ours(row) and row.Text:GetAlpha() == 1 and mark:GetAlpha() == 1, what .. ": quest row " .. i)
		assert(mark:GetTexture() == T.Media("check") and mark.atlas == nil, what .. ": row " .. i .. "'s check is not our glyph")
		assert(rawget(mark, "SetShown") == nil, what .. ": row " .. i .. "'s check has a hook on SetShown")
		local r, g, b = mark:GetVertexColor()
		colour(r, g, b, "accent", what .. ": row " .. i .. "'s check")
	end
	return heads, rows
end
local heads, rows = dressedList("quest list")
assert(#heads == 2 and #rows == 2, "the list was not handed out")
for i, h in ipairs(heads) do assert(h.ButtonText:GetText() == names[i] and ourText(h, names[i]), "heading " .. i .. "'s name") end
-- Shown and hidden by the game's own CheckMark:SetShown, which nothing of ours is on.
assert(rows[1].Checkbox.CheckMark:IsShown() and not rows[2].Checkbox.CheckMark:IsShown(), "the check does not follow the game's own SetShown")
rows[2].Checkbox.CheckMark:SetShown(true)
assert(rows[2].Checkbox.CheckMark:IsShown(), "the game's SetShown did not show the check")
-- The list is rebuilt with more in it: the pooled buttons handed out again and the new ones dressed by the post-hook.
table.insert(stub.quests, { head = "Duskwood" })
table.insert(stub.quests, { title = "Worgen in the Woods", tracked = true })
QuestLogQuests_Update()
heads, rows = dressedList("rebuilt list")
assert(#heads == 3 and #rows == 3 and ourText(heads[3], "Duskwood"), "the new heading was not dressed")
WorldMapFrame.BorderFrame.CloseButton:Click()
assert(not look:IsVisible(), "ours stayed after the map closed")
assert(not openMenu("MENU_WORLD_MAP_TRACKING"), "a menu took the map's look while the map was closed")
QuestLogMicroButton:Click()
one("the micro button")
WorldMapFrame.BorderFrame.CloseButton:Click()
-- In combat: the game's keys open and close it; nothing of ours is laid, only after it.
local anchors = stub.openMapAnchors
stub.inCombat = true
stub.pressKey("L")
one("L in combat")
-- Opened in combat the game's own 67 head stays (nothing of ours is written), ours is the short band over the same tab row,
-- the anchors from before the fight kept.
head(67, "L in combat")
assert(look.tall == false and stub.openMapAnchors == anchors, "an anchor or the head was written in combat")
geo(true, "L in combat")
-- The game lays a piece's art again mid-fight (a re-layout): left until combat ends, then faded.
local bg = stub.openMapPieces[1]
bg:SetAlpha(1)
stub.openMapStitched()
local late = NavBar_AddButton(WorldMapFrame.NavBar, { name = "Elwynn Forest" })
assert(bg:GetAlpha() == 1 and stub.openMapCombatWrites == 1 and late:GetNormalTexture():GetAlpha() == 1, "art touched in combat")
-- The game writes the nav bar again (Maximize) and the list is rebuilt with a heading: both wait for the end of the fight.
WM:Maximize()
at(nav, "TOPLEFT", spacer, "TOPLEFT", 8, -25, "Maximize in combat")
table.insert(stub.quests, { head = "Redridge Mountains" })
QuestLogQuests_Update()
local fresh = QS.headerFramePool.order[#QS.headerFramePool.order]
assert(fresh.ButtonText:GetAlpha() == 1 and not ourText(fresh, "Redridge Mountains"), "a heading dressed in combat")
assert(stub.openMapAnchors == anchors and stub.openMapCombatWrites == 1, "something written in combat")
stub.inCombat = false
stub.fire("PLAYER_REGEN_ENABLED")
assert(bg:GetAlpha() == 0 and late:GetNormalTexture():GetAlpha() == 0, "the art laid in combat was not faded after it")
head(96, "after the fight")
assert(look.tall == true, "the compact band did not come back after the fight")
geo(true, "after the fight")
dressedList("after the fight")
assert(fresh.ButtonText:GetAlpha() == 0 and ourText(fresh, "Redridge Mountains"), "the heading was not dressed after the fight")
WM:Minimize()
-- Into a battleground: every anchor given back as the game lays them (Maximized: the nav bar 8 in), the head at 67, the quest
-- count's own frame back; the art stays dressed; nothing written while there, however the map opens or the nav bar is written.
WM:Maximize()
at(nav, "TOPLEFT", spacer, "BOTTOMLEFT", NAV_X, 27, "Maximize")
stub.instance = "pvp"
stub.fire("PLAYER_ENTERING_WORLD", false, false)
head(67, "in a battleground")
geo(false, "in a battleground")
assert(look.tall == false and QuestLogCount:GetAlpha() == 1, "the game's head and the quest count were not given back in a battleground")
do
	local qr, qg, qb = QuestLogQuestCount:GetTextColor()
	colour(qr, qg, qb, "textDim", "the quest count's text")
end
faded(true, "in a battleground")
anchors = stub.openMapAnchors
WM:Minimize()
at(nav, "TOPLEFT", spacer, "TOPLEFT", 64, -25, "Minimize in a battleground")
WM.BorderFrame.CloseButton:Click()
WM:Show()
head(67, "reopened in a battleground")
geo(false, "reopened in a battleground")
assert(stub.openMapAnchors == anchors, "an anchor written in a battleground")
stub.instance = "arena"
stub.fire("PLAYER_ENTERING_WORLD", false, false)
assert(stub.openMapAnchors == anchors and not look.qTitle:IsShown(), "an arena was not given the same standing aside")
stub.instance = nil
stub.fire("PLAYER_ENTERING_WORLD", false, false)
head(96, "out of the battleground")
geo(true, "out of the battleground")
assert(look.tall == true and QuestLogCount:GetAlpha() == 0 and look.qTitle:IsShown(), "ours did not come back out of the battleground")
faded(true, "out of the battleground")
-- /pui map opens nothing of ours, and says why.
local said, print0 = {}, print
print = function(m) said[#said + 1] = m end
PolestarUI.Show("map")
print = print0
assert(not PolestarUIWorldMap and said[1] and said[1]:find("OpenMap"), "/pui map did not point to OpenMap's map")
-- Switched off: every piece given back, ours hidden; on again: faded again.
PolestarUI.Switch("map", false)
faded(false, "switched off")
head(67, "switched off")
geo(false, "switched off")
assert(QuestLogCount:GetAlpha() == 1, "the quest count's frame was not given back")
do
	local r, g, b = QuestLogQuestCount:GetTextColor()
	assert(r == 1 and g == 0.82 and b == 0, "the quest count's text did not get the game's colour back")
end
for i, h in ipairs(QS.headerFramePool.order) do assert(h.ButtonText:GetAlpha() == 1 and not ourText(h, h.ButtonText:GetText()), "heading " .. i .. " kept ours") end
for i, row in ipairs(QS.titleFramePool.order) do
	local mark, r, g, b = row.Checkbox.CheckMark
	r, g, b = mark:GetVertexColor()
	assert(mark.atlas == "common-icon-checkmark" and mark.texture == nil and r == 1 and g == 1 and b == 1, "quest row " .. i .. "'s check was not given back")
end
r, g = home.text:GetTextColor()
assert(r == 1 and g == 0.82, "the breadcrumb's text did not get the game's colour back")
assert(not look:IsShown() and WorldMapFrame:IsShown(), "switching off left ours")
PolestarUI.Switch("map", true)
faded(true, "switched on")
head(96, "switched on")
geo(true, "switched on")
assert(QuestLogCount:GetAlpha() == 0 and look.tall == true, "the quest count or the band after switching on")
dressedList("switched on")
assert(look:IsVisible(), "switching on did not bring ours back")
one("switched off and on")
assert(stub.openMapWrites == 0 and #stub.openMapHolds == 0, "our code wrote or held WorldMapFrame")
stub.assertNoErrors()
