--@ title: Damage meter: six sources, the player's row pinned
--@ roots: DamageMeter
--@ stubs: stub_damagemeter.lua
-- The game's own damage meter restyled in place: the header art faded, the window ground emptied and our HUD ground in its place (the meter's Background Transparency times the HUD's Background opacity), the guide window's rule under the header strip, the texts in Polestar's faces, plain (the type label as a title, the timer dim, the session letter a gold label), the glyphs gold; on each row the guide window's progress line (3 high along the bar's foot; the game's fill faded): a track in the progress wash and a fill in the accent lit toward its end, whose edge hangs on the game's fill; the name and value plain over it, at the bar's ends (or, with Rows: Slim bars, a slim bar with the texts on it); the row's own background art faded, a hairline round the spec icon. Below the visible rows the game pins the player's row; it is dressed the same (no mark of its own, as stock).
local T = Polestar.Theme
stub.damage({
	{ name = "Garrosh", class = "WARRIOR", amount = 412000 },
	{ name = "Anduin", class = "PRIEST", amount = 318000 },
	{ name = "Water Elemental", amount = 254000 },
	{ name = "Alleria", class = "HUNTER", amount = 201000 },
	{ name = "Thrall", class = "SHAMAN", amount = 150000 },
	{ name = "Jaina", class = "MAGE", amount = 96000, me = true },
})
stub.advance(0.1)
local w = DamageMeterSessionWindow1
local c = w.MinimizeContainer
-- The window: nothing moved; the header faded; the ground emptied, its alpha still the game's.
assert(w:GetPoint(1) == "TOPLEFT" and select(2, w:GetPoint(1)) == DamageMeter, "window 1 is no longer on the system")
assert(w.Header:GetAlpha() == 0, "the header art shows")
assert(c.Background:GetTexture() == nil and c.Background:GetAtlas() == nil and c.Background:GetAlpha() == 0.6, "the game's ground is not emptied, or its alpha was touched")
-- Ours: the ground on the container at 0.6 x the HUD's Background opacity.
local ground
for _, r in ipairs({ c:GetRegions() }) do
	if r ~= c.Background and r.layer == "BACKGROUND" and r.sublayer == -8 and r.points[1] and r.points[1].rel == c and #r.points == 2 then ground = r break end
end
local _, _, _, ga = ground:GetVertexColor()
assert(ground and ground:IsShown() and math.abs(ga - 0.6 * Polestar.Theme.GroundAlpha()) < 1e-6, "our ground's alpha: " .. tostring(ga))
-- A row: our fill (hung on the game's fill) in the accent mixed 0.55 into the ground colour, the row's art faded, the texts in Polestar's faces.
local e = c.ScrollBox.ScrollTarget:GetChildren()
local sb = e.StatusBar
-- Our slim bar's fill: the region hung on the game's fill (Slim bars only); found by its colour layer (ARTWORK 7) otherwise.
local fill
for _, r in ipairs({ sb:GetRegions() }) do local l, sub = r:GetDrawLayer(); if l == "ARTWORK" and sub == 7 then fill = r end end
local line = sb:GetChildren() -- our guide line (a bar of ours fed the entry's value)
local ar, ag, ab = T.Accent()
local br, bg, bb = T.Color("bg")
local function near(u, v) return math.abs(u - v) < 1e-6 end
do -- Guide lines (the default): the guide window's progress line along the bar's foot, 4 in from its sides, 3 high, the entry's value of its maximum, the accent at 80% lit 30% of the way to white at its end; the game's fill faded.
	local g = line:GetStatusBarTexture().gradient
	assert(line:IsShown() and not fill:IsShown() and g and g.orientation == "HORIZONTAL" and near(g.min[1], ar * 0.8) and near(g.max[1], ar + (1 - ar) * 0.3)
		and near(g.min[3], ab * 0.8) and g.min[4] == 1, "the row's line is not ours in the accent")
	local p = line.points
	assert(p[1].point == "BOTTOMLEFT" and p[1].rel == sb and p[1].x == 4 and p[2].point == "BOTTOMRIGHT" and p[2].x == -4 and line.height == 3, "the row is not a line along its foot")
	local lo, hi = line:GetMinMaxValues()
	assert(stub.reveal(line:GetValue()) == stub.reveal(e.value) and stub.reveal(hi) == stub.reveal(e.maxValue) and lo == 0, "the line is not the entry's share")
	assert(sb:GetStatusBarTexture():GetAlpha() == 0, "the game's fill shows under ours")
	-- The texts over the line, in line with its ends (the header's grid), plain (no outline).
	local n, v = sb.Name.points, sb.Value.points
	assert(n[1].point == "LEFT" and n[1].rel == sb and n[1].x == 4 and n[1].y == 3.5 and v[1].point == "RIGHT" and v[1].x == -4 and v[1].y == 3.5, "the row's texts are not over the line")
	assert(select(3, sb.Name:GetFont()) == "" and select(3, sb.Value:GetFont()) == "", "the row's texts are outlined")
end
-- Slim bars (the meter tab's Rows): the bar 1 in from the game's fill's top and bottom, the accent mixed into the ground 35% at its start to 70% at its end, the texts 4 in on its middle; back to lines.
PolestarUI.modules.damagemeter.SetOption("rows", "bars")
stub.advance(0.1)
do
	local g = fill.gradient
	assert(fill:IsShown() and not line:IsShown() and near(g.min[1], ar * 0.35 + br * 0.65) and near(g.max[1], ar * 0.7 + br * 0.3) and fill.points[1].y == -1 and fill.points[2].y == 1, "slim bars: not the mixed, slim bar")
	assert(sb.Name.points[1].x == 4 and sb.Name.points[1].y == 0 and sb.Value.points[1].x == -4, "slim bars: the texts are not on the bar")
end
PolestarUI.modules.damagemeter.SetOption("rows", nil)
stub.advance(0.1)
assert(line:IsShown() and not fill:IsShown() and sb.Name.points[1].y == 3.5, "not back to guide lines")
assert(sb.Background:GetAlpha() == 0 and sb.BackgroundEdge:GetAlpha() == 0, "the row's art shows")
assert(sb.Name:GetFont() == (T.FontSpec("label")) and sb.Value:GetFont() == (T.FontSpec("number")), "the row's texts are not in Polestar's faces")
-- The player's row, pinned below the visible ones, dressed alike.
assert(c.LocalPlayerEntry:IsShown() and c.LocalPlayerEntry.StatusBar.Background:GetAlpha() == 0, "the pinned player's row is not dressed")
-- The game sets the art again (a style update on acquire): faded again next frame.
stub.damage({ { name = "Garrosh", class = "WARRIOR", amount = 500000 }, { name = "Jaina", class = "MAGE", amount = 96000, me = true } })
assert(sb.Background:GetAlpha() == 1, "the stub did not set the art again")
stub.advance(0.1)
assert(sb.Background:GetAlpha() == 0 and sb.Background:GetAtlas() ~= nil, "the art is not faded again")
stub.damage({
	{ name = "Garrosh", class = "WARRIOR", amount = 412000 },
	{ name = "Anduin", class = "PRIEST", amount = 318000 },
	{ name = "Water Elemental", amount = 254000 },
	{ name = "Alleria", class = "HUNTER", amount = 201000 },
	{ name = "Thrall", class = "SHAMAN", amount = 150000 },
	{ name = "Jaina", class = "MAGE", amount = 96000, me = true },
})
stub.advance(0.1)
-- The header's buttons: the game's art faded (it swaps atlases, never alphas), our glyphs in the accent, the session button its letter alone.
local min, set, ses, kind = w.MinimizeButton, w.SettingsDropdown, w.SessionDropdown, w.DamageMeterTypeDropdown
assert(min:GetNormalTexture():GetAlpha() == 0 and min:GetPushedTexture():GetAlpha() == 0 and min:GetHighlightTexture():GetAlpha() == 0, "the minimize button's art shows")
assert(set.Icon:GetAlpha() == 0 and ses.Background:GetAlpha() == 0 and ses.Arrow:GetAlpha() == 0 and kind.Arrow:GetAlpha() == 0, "a dropdown's art shows")
local function glyph(b)
	for _, r in ipairs({ b:GetRegions() }) do if r.layer == "ARTWORK" and r.sublayer == 7 then return r end end
end
assert(glyph(min):IsShown() and tostring(glyph(min):GetTexture()):find("chevron%-up"), "the minimize glyph: " .. tostring(glyph(min):GetTexture()))
assert(tostring(glyph(set):GetTexture()):find("gear") and tostring(glyph(kind):GetTexture()):find("chevron%-down"), "the settings or type glyph")
-- The type label a title (heading face, text colour), the session letter ("C") a label in the accent, the timer dim.
for _, t in ipairs({ { kind.TypeName, "heading", "text" }, { ses.SessionName, "label", "accent" }, { w.SessionTimer, "number", "textDim" } }) do
	local r, g, b = t[1]:GetTextColor()
	local tr, tg, tb = T.Color(t[3])
	assert(t[1]:GetFont() == (T.FontSpec(t[2])) and r == tr and g == tg and b == tb, "a header text is not in our face and colour: " .. t[2])
end
-- The type label one size up (with the game's face, one weight, it reads as a title only by size).
assert(select(2, kind.TypeName:GetFont()) == select(2, GameFontNormalMed1:GetFont()) + 1, "the type label is not one size up")
-- The game setting the letter's colour again: ours again next frame.
ses.SessionName:SetTextColor(1, 1, 1)
stub.advance(0.1)
assert(select(1, ses.SessionName:GetTextColor()) == (T.Color("accent")), "the session letter's colour was not put back")
-- Something setting the letter's font again (a font object): ours again next frame.
ses.SessionName:SetFontObject(GameFontNormalMed1)
stub.advance(0.1)
assert(ses.SessionName:GetFont() == (T.FontSpec("label")), "the session letter's face was not put back")
-- The session button: every texture of the template (Background, Arrow) faded; no pill of ours, the letter alone (the guide window's way).
for _, r in ipairs({ ses:GetRegions() }) do
	assert(r.kind == "FontString" or r:GetAlpha() == 0 or not r:IsShown(), "a box or pill shows round the session letter")
end
-- The ground's shadow lies outside the container only: its pieces are cut at the edge (under a translucent ground the part inside showed as a darker frame within the frame).
local shadows = 0
for _, r in ipairs({ c:GetRegions() }) do
	if r.kind ~= "FontString" and r:GetTexture() == T.Media("shadow") then
		local p, q = r.points[1], r.points[2]
		local function side(s, sign, axis)
			return p.relPoint:find(s) and q.relPoint:find(s) and p[axis] * sign >= 0 and q[axis] * sign >= 0
		end
		assert(p.rel == c and q.rel == c and (side("TOP", 1, "y") or side("BOTTOM", -1, "y") or side("LEFT", -1, "x") or side("RIGHT", 1, "x")), "a shadow piece reaches inside the window")
		shadows = shadows + 1
	end
end
assert(shadows == 16, "the ground's shadow: " .. shadows .. " pieces")
local function polls(file)
	local n = 0
	for _, f in ipairs(stub.frames) do
		local fn = f:GetScript("OnUpdate")
		if fn and f:IsVisible() and debug.getinfo(fn, "S").source:find(file, 1, true) then n = n + 1 end
	end
	return n
end
-- The repaint runs only while the meter shows (its driver is under it).
assert(polls("DamageMeter.lua") == 1, "no repaint while shown")
DamageMeter:Hide()
assert(polls("DamageMeter.lua") == 0, "a repaint runs while the meter is hidden")
DamageMeter:Show()
-- Edit Mode's bar icons off: the live client keeps the (empty) Icon frame shown over the bar's start; our hairline round it hides; on again, it shows.
local function iconEdges(row)
	local n = 0
	for _, r in ipairs({ row.Icon:GetRegions() }) do if r.layer == "OVERLAY" and r.sublayer == 7 and r:IsShown() then n = n + 1 end end
	return n
end
local first = c.ScrollBox.ScrollTarget:GetChildren()
assert(iconEdges(first) == 4, "no hairline round the bar icon")
stub.dmSetting("icons", false)
stub.advance(0.1)
assert(iconEdges(first) == 0, "the icon's hairline shows with bar icons off")
stub.dmSetting("icons", true)
stub.advance(0.1)
assert(iconEdges(first) == 4, "the icon's hairline is not back with bar icons on")
