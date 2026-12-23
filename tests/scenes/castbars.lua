--@ title: Cast bars: player, target (cannot be interrupted), focus (interrupted)
--@ roots: PlayerCastingBarFrame, PolestarUITargetFrame, TargetFrameSpellBar, PolestarUIFocusFrame, FocusFrameSpellBar
--@ stubs: stub_castbars.lua
-- The game's own cast bars restyled in place: the game's art, name, time and icon faded where they are, and a frame of ours under each bar, 20 high from the bar's top: a track, a flat fill whose edge hangs on the game's fill (so it follows the cast with nothing read), a hairline, the spell's icon at its left, its name inside on the left and the time left inside on the right (the player's too, with Edit Mode's Show Cast Time off). A bar is painted in full only when something changed: each change mid-cast (another cast, a channel, a delay, a failure, another target, the shield, the theme, the scale) shows on the next frame, and a frame with none only counts the time down. The player casts (accent); the target's cast cannot be interrupted, which the client hands over secret (textMuted); the focus's channel is interrupted (danger, "Interrupted").
local T = Polestar.Theme
-- Ours under a stock bar: the frame, its fill (hung on the game's fill), its icon, time and name.
local function ours(bar)
	local box = bar:GetChildren()
	local o = { box = box, texts = {} }
	for _, r in ipairs({ box:GetRegions() }) do
		if r.kind == "FontString" then
			o.texts[#o.texts + 1] = r
		elseif r.points[1] and r.points[1].rel == bar:GetStatusBarTexture() then
			o.fill = r
		elseif r.texCoord then
			o.icon = r
		end
	end
	o.time, o.name = o.texts[1], o.texts[2]
	return o
end
local function is(tex, r, g, b) local x, y, z = tex:GetVertexColor() return x == r and y == g and z == b end
stub.units.target = { name = "Kurzen", level = 25, health = 12400, max = 20000, power = 900, powerMax = 1200, reaction = 2 }
stub.units.focus = { name = "Paxton", level = 26, class = "PRIEST", player = true, health = 2000, max = 2000, power = 3000, powerMax = 4000, reaction = 5 }
stub.fire("PLAYER_TARGET_CHANGED")
stub.fire("PLAYER_FOCUS_CHANGED")
stub.unitWatch()
do -- Changes mid-cast. `next`: one frame, by when each must show.
	local P, TB = PlayerCastingBarFrame, TargetFrameSpellBar
	local p, t = ours(P), ours(TB)
	local function next() stub.advance(0.01) end
	local function look(o, what, name, time, token, icon)
		assert(o.name:GetText() == name, what .. ": the name is " .. tostring(o.name:GetText()))
		assert(o.time:GetText() == time, what .. ": the time is " .. tostring(o.time:GetText()))
		assert(is(o.fill, T.Color(token)), what .. ": the fill is not in " .. token)
		if icon then assert(o.icon:IsShown() and o.icon:GetTexture() == icon, what .. ": the icon is " .. tostring(o.icon:GetTexture())) end
	end
	-- A cast right after another: the same flags, the bar never hidden.
	local c = { name = "Frostbolt", icon = 135846, time = 2 }
	stub.cast("player", c)
	next()
	look(p, "a cast", "Frostbolt", "2.0", "accent", 135846)
	stub.advance(0.1)
	c = { name = "Pyroblast", icon = 135808, time = 6 }
	stub.cast("player", c)
	next()
	look(p, "a cast right after another", "Pyroblast", "6.0", "accent", 135808)
	-- Mid-cast, nothing changed: the time counts down, for a few calls.
	stub.advance(0.1)
	c.elapsed = 1.5
	local n = stub.clientCalls(function() stub.RunScript(p.box, "OnUpdate", 0.01) end)
	assert(p.time:GetText() == "4.5", "the time does not count down mid-cast: " .. p.time:GetText())
	assert(n <= 6, "a mid-cast frame makes " .. n .. " calls into the client")
	-- A pushback: the time left is read off a new duration.
	stub.delayCast("player", 0.5)
	next()
	look(p, "a delayed cast", "Pyroblast", "5.0", "accent", 135808)
	-- The theme, and one of its colours dragged (a live repaint), mid-cast.
	local own = Polestar.Get("ui.accent")
	local r0, g0, b0 = T.Color("accent")
	Polestar.Set("ui.accent", { 0.2, 0.6, 1 })
	next()
	assert(not is(p.fill, r0, g0, b0), "the accent did not change")
	look(p, "a theme change", "Pyroblast", "5.0", "accent")
	local r1, g1, b1 = T.Color("accent")
	stub.advance(0.1)
	Polestar.Live(Polestar.Set, "ui.accent", { 0.9, 0.3, 0.6 })
	next()
	next()
	assert(not is(p.fill, r1, g1, b1), "a colour being dragged does not reach the bar")
	look(p, "a live repaint", "Pyroblast", "5.0", "accent")
	Polestar.SettleLive()
	Polestar.Set("ui.accent", own)
	next()
	look(p, "the theme back", "Pyroblast", "5.0", "accent")
	assert(is(p.fill, r0, g0, b0), "the accent is not back")
	-- The bar's scale (Edit Mode's Bar Size, no event): the hairline stays one pixel.
	PixelUtil = { GetNearestPixelSize = function(_, scale) return 1 / scale end }
	P:SetScale(2)
	next()
	local thin
	for _, r in ipairs({ p.box:GetRegions() }) do if r.kind == "Texture" and r:IsShown() and r:GetHeight() == 0.5 then thin = r end end
	assert(thin, "the hairline does not follow the bar's scale")
	P:SetScale(1)
	next()
	PixelUtil = nil
	-- A channel right after a cast, and one of its ticks lost.
	stub.cast("player", { name = "Blizzard", icon = 135857, time = 8, elapsed = 7, channel = true })
	next()
	look(p, "a channel after a cast", "Blizzard", "7.0", "accent", 135857)
	stub.advance(0.1)
	stub.delayCast("player", -1)
	next()
	look(p, "a channel cut short", "Blizzard", "6.0", "accent")
	-- A failure: the game's word, danger, no time; the spark, which the game's animation sets to 1 with no event, faded each frame.
	stub.cast("player", { name = "Scorch", time = 1.5 })
	next()
	stub.failCast("player")
	next()
	look(p, "a failed cast", "Failed", "", "danger")
	stub.advance(0.1)
	P.Spark:SetAlpha(1)
	next()
	assert(P.Spark:GetAlpha() == 0, "the spark shows while its animation runs")
	stub.cast("player", { name = "Scorch", time = 1.5 })
	next()
	look(p, "a cast after a failure", "Scorch", "1.5", "accent")
	-- An interrupt, then a cast in the same frame: no danger left on it.
	stub.interruptCast("player")
	stub.cast("player", { name = "Fire Blast", time = 1 })
	next()
	look(p, "a cast in the interrupt's frame", "Fire Blast", "1.0", "accent")
	stub.interruptCast("player")
	next()
	look(p, "an interrupted cast", "Interrupted", "", "danger")
	-- Another target, casting as the last one was: no cast event, the same flags.
	stub.cast("target", { name = "Heal", icon = 135907, time = 3 })
	stub.advance(0.1)
	look(t, "the target's cast", "Heal", "3.0", "accent", 135907)
	stub.casts.target = { name = "Shoot", icon = 132222, time = 4, elapsed = 1, locked = true }
	stub.fire("PLAYER_TARGET_CHANGED")
	next()
	look(t, "another target's cast", "Shoot", "3.0", "textMuted", 132222)
	-- Whether it can be interrupted changes mid-cast (secret).
	stub.advance(0.1)
	stub.lockCast("target", false)
	next()
	look(t, "a cast that can be interrupted again", "Shoot", "3.0", "accent")
	stub.advance(0.1)
	stub.lockCast("target", true)
	next()
	look(t, "a cast that no longer can", "Shoot", "3.0", "textMuted")
	-- The bar hidden and shown again by the game with no event, the cast going on.
	stub.advance(0.1)
	stub.cascadeVisibility = true
	TB:Hide()
	stub.casts.target.name = "Aimed Shot"
	TB:Show()
	stub.cascadeVisibility = nil
	next()
	look(t, "a bar shown again", "Aimed Shot", "3.0", "textMuted", 132222)
end
stub.cast("player", { name = "Fireball", time = 2.5, elapsed = 1.5 })
stub.cast("target", { name = "Shadow Bolt", time = 3, elapsed = 1.8, locked = true })
stub.cast("focus", { name = "Mind Flay", time = 3, elapsed = 2, channel = true })
stub.advance(0.1)
local P, TB, FB = PlayerCastingBarFrame, TargetFrameSpellBar, FocusFrameSpellBar
local p, t, f = ours(P), ours(TB), ours(FB)
local ar, ag, ab = T.Color("accent")
-- Ours: 20 high from the bar's top, as wide as the bar; the stock bar itself untouched.
assert(p.box:GetHeight() == 20 and p.box:GetPoint(1) == "TOPLEFT" and select(2, p.box:GetPoint(1)) == P, "our frame is not hung on the bar's top")
assert(P:IsShown() and P:GetWidth() == 208 and P:GetHeight() == 11 and P:GetAlpha() == 1, "the bar itself was touched")
assert(p.fill:IsShown() and is(p.fill, ar, ag, ab) and p.fill:GetHeight() == 20 and p.fill.points[2].rel == P:GetStatusBarTexture(), "the player's fill is not ours in the accent (the guide window's progress line) at our height")
for _, k in ipairs({ "Border", "Background", "TextBorder", "Spark", "Text", "Icon" }) do
	assert(P[k]:GetAlpha() == 0, "the game's " .. k .. " is not faded")
end
assert(P.Spark:IsShown() and P.Text:GetText() == "Fireball", "the game's regions were hidden or written")
-- The name inside on the left, the icon at the bar's height, the time left on the right.
assert(p.name:GetText() == "Fireball" and p.name:GetFont() == (T.FontSpec("label")), "the player's name: " .. tostring(p.name:GetText()))
assert(p.icon:IsShown() and p.icon:GetHeight() == 20 and p.icon:GetTexture() == 136116, "the player's icon")
assert(p.time:GetText() == "1.0", "the player's time (shown whatever Edit Mode's Show Cast Time says): " .. tostring(p.time:GetText()))
-- The target's cast cannot be interrupted: secret, so the texture picks the colour; its name and icon are secret too, handed over unread.
local mr, mg, mb = T.Color("textMuted")
assert(is(t.fill, mr, mg, mb), "a cast that cannot be interrupted is not in textMuted")
assert(TB.BorderShield:IsShown() and TB.BorderShield:GetAlpha() == 0, "the game's shield shows")
assert(t.name:GetText() == "Shadow Bolt" and t.time:GetText() == "1.2" and t.icon:GetTexture() == 136116, "the target's name, time and icon: " .. tostring(t.time:GetText()))
-- Another spell failing mid-cast (a key pressed) leaves the cast as it is.
stub.failCast("player", true)
stub.advance(0.1)
assert(P.casting and is(p.fill, ar, ag, ab) and p.name:GetText() == "Fireball", "another spell's failure ended the cast in danger")
-- An interrupt: danger, the game's word for it, no time; the spark (set to 1 by the game's animation) faded again.
assert(is(f.fill, ar, ag, ab) and f.time:GetText() == "2.0", "a channel is not in the accent with its time left")
stub.interruptCast("focus")
stub.advance(0.1)
local dr, dg, db = T.Color("danger")
assert(is(f.fill, dr, dg, db) and f.name:GetText() == "Interrupted" and f.time:GetText() == "", "an interrupted cast is not in danger")
assert(FB.Spark:GetAlpha() == 0, "the spark shows after an interrupt")
-- In combat the target's and focus's bars answer their size with secrets (seen in the client): nothing of a stock bar's geometry is read, so a cast paints without an error.
stub.inCombat = true
assert(issecretvalue(TB:GetHeight()) and issecretvalue(TB:GetWidth()), "the stub's bar is not secret in combat")
stub.cast("target", { name = "Shadow Bolt", time = 3, elapsed = 0.6, locked = true })
stub.advance(0.2)
assert(#stub.errors == 0 and t.name:GetText() == "Shadow Bolt" and t.time:GetText() == "2.4" and t.fill:GetHeight() == 20, "a cast in combat: " .. tostring(stub.errors[1]))
stub.inCombat = false
local function polls(file)
	local n = 0
	for _, f in ipairs(stub.frames) do
		local fn = f:GetScript("OnUpdate")
		if fn and f:IsVisible() and debug.getinfo(fn, "S").source:find(file, 1, true) then n = n + 1 end
	end
	return n
end
-- No driver polls: only the box of a shown bar paints each frame (it runs only while its bar shows).
local shown = 0
for _, b in ipairs({ PlayerCastingBarFrame, TargetFrameSpellBar, FocusFrameSpellBar }) do if b:IsVisible() then shown = shown + 1 end end
assert(polls("CastBars.lua") == shown, "cast bar OnUpdates: " .. polls("CastBars.lua") .. " for " .. shown .. " shown bars")
-- Our hairlines (the box's and the icon's, 1 physical pixel) off the pixel grid (ns.Crisp): snapped, the client drops sides of them at a fractional scale.
for _, b in ipairs({ PlayerCastingBarFrame, TargetFrameSpellBar, FocusFrameSpellBar }) do
	local box, px, n = b:GetChildren(), nil, 0
	px = T.Pixel(box)
	for _, r in ipairs({ box:GetRegions() }) do
		if r.kind == "Texture" and r:IsShown() and (r:GetHeight() == px or r:GetWidth() == px) then
			n = n + 1
			assert(r.snapToPixelGrid == false and r.texelSnappingBias == 0, "a cast bar hairline snaps to the pixel grid")
		end
	end
	assert(n >= 4, "cast bar hairlines not found: " .. n)
end
