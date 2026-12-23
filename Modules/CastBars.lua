-- Cast bars (docs/windows/castbars.md): the game's own player, target and
-- focus cast bars in the HUD's look, restyled in place, never rebuilt.
-- PlayerCastingBarFrame is an Edit Mode system and the target's and focus's
-- bars are children of the stock unit frames (docs/CLIENT.md, rules 16 and
-- 17): their place, size, Bar Size, Lock to Player Frame and
-- what shows and fades them stay the game's. The stock bar is never moved,
-- sized, shown or hidden and its children never re-anchored: its art, name,
-- cast time and icon are faded with SetAlpha (regions the game only shows,
-- hides and swaps atlases on), and a frame of ours under it (a child, so it
-- follows the bar's place, scale, alpha and visibility) draws the bar we
-- want: 20 units high from the stock bar's top (where the game's bar and its
-- text box were), a track, a flat fill whose right edge hangs on the game's
-- fill texture (so it follows the cast with no value or size read: cast
-- times and the bar's own geometry are secret, rule 3), a 1px hairline, the spell's icon at its left, its name
-- inside on the left and the time left inside on the right. What is ours is
-- kept in a weak table; no key is written on a stock frame. A bar is painted
-- in full only after a change (`tick`); each frame only its time is written.

local ADDON, ns = ...
local Theme = Polestar.Theme
local H = ns.HUD

local M = { noun = "cast bars" }
local KEY = "castbars"
local HEIGHT = 20 -- ours, in the stock bar's units (so Edit Mode's Bar Size scales it)
local CROP = 0.08 -- the icon's baked border, cropped as ns.GameIcon does
-- `shield`: the game marks a cast that cannot be interrupted (the target's
-- and focus's bars; never the player's own).
local BARS = {
	{ unit = "player", name = "PlayerCastingBarFrame" },
	{ unit = "target", name = "TargetFrameSpellBar", shield = true },
	{ unit = "focus", name = "FocusFrameSpellBar", shield = true },
}
-- CastingBarFrameBaseTemplate's and SmallCastingBarFrameTemplate's regions
-- the game never fades itself. The Spark is set to 1 again by the interrupt
-- animation (InterruptSparkAnim), so it is faded each frame after a cast ended.
local FADED = { "Border", "Background", "TextBorder", "DropShadow", "BorderShield", "Spark", "StandardGlow", "CraftGlow", "ChannelShadow",
	"Text", "CastTimeText", "Icon" }

-- What CastingBarMixin:OnEvent repaints its bar for, with no change of its
-- flags to see (a cast right after another, a delay, the shield).
-- UNIT_SPELLCAST_SUCCEEDED is not among them: the game's bar ignores it.
local EVENTS = { "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_DELAYED", "UNIT_SPELLCAST_CHANNEL_START",
	"UNIT_SPELLCAST_CHANNEL_UPDATE", "UNIT_SPELLCAST_CHANNEL_STOP", "UNIT_SPELLCAST_EMPOWER_START", "UNIT_SPELLCAST_EMPOWER_UPDATE",
	"UNIT_SPELLCAST_EMPOWER_STOP", "UNIT_SPELLCAST_INTERRUPTIBLE", "UNIT_SPELLCAST_NOT_INTERRUPTIBLE", "UNIT_SPELLCAST_INTERRUPTED",
	"UNIT_SPELLCAST_FAILED" }
-- Full paints after a change, one a frame: the second takes in what the game
-- writes after our first (its OnUpdate may run after ours).
local PAINTS = 2

local looks = setmetatable({}, { __mode = "k" }) -- stock cast bar -> our frame under it and its pieces
local driver, started

-- A stock bar the client has made, and lets addon code touch (rule 15).
local function stock(spec)
	local bar = rawget(_G, spec.name)
	if bar and not (bar.IsForbidden and bar:IsForbidden()) then return bar end
end

local tex = ns.HUD.Tex

local function look(bar)
	local l = looks[bar]
	if l then return l end
	local fill = bar:GetStatusBarTexture()
	if not fill then return end
	-- A frame of ours under the bar: above every region of the game's (its
	-- fill, flash and effects), as wide as the bar, HEIGHT from its top.
	local box = Polestar.CreateFrameUnder("Frame", nil, bar)
	box:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, 0)
	box:SetPoint("TOPRIGHT", bar, "TOPRIGHT", 0, 0)
	box:SetHeight(HEIGHT)
	local function edge() return tex(box, "OVERLAY", 7) end
	l = { due = PAINTS, box = box, stockFill = fill, track = tex(box, "BACKGROUND"), fill = tex(box, "ARTWORK"), edges = ns.Hairlines(box, box, edge), shadow = H.Shadow(box, box, 8) }
	l.track:SetAllPoints(box)
	-- Our fill: from the game's fill's left to its right edge, at our own
	-- height. Nothing of the stock bar's geometry is read: its size, like
	-- its fill's, is secret in combat (rule 3).
	l.fill:SetPoint("TOPLEFT", fill, "TOPLEFT", 0, 0)
	l.fill:SetPoint("TOPRIGHT", fill, "TOPRIGHT", 0, 0)
	l.fill:SetHeight(HEIGHT)
	l.icon = tex(box, "ARTWORK")
	l.icon:SetTexCoord(CROP, 1 - CROP, CROP, 1 - CROP)
	l.icon:SetSize(HEIGHT, HEIGHT)
	l.icon:SetPoint("TOPRIGHT", box, "TOPLEFT", -2, 0)
	l.iconEdges = ns.Hairlines(box, l.icon, edge)
	-- As on the unit frames: the name from the left, cut where the time starts.
	l.time = H.Text(box, "number", "text")
	l.time:SetJustifyH("RIGHT")
	l.time:SetPoint("RIGHT", box, "RIGHT", -4, 0)
	l.name = H.Text(box, "label", "text")
	l.name:SetPoint("LEFT", box, "LEFT", 4, 0)
	l.name:SetPoint("RIGHT", l.time, "LEFT", -4, 0)
	-- The bar can show again with no event (the game's own SetShown).
	box:SetScript("OnShow", function() l.due = PAINTS end)
	looks[bar] = l
	return l
end

local function touch(bar)
	local l = looks[bar]
	if l then l.due = PAINTS end
end
local function touchAll()
	for _, l in pairs(looks) do l.due = PAINTS end
end
-- A live repaint of the theme too (a colour or opacity being dragged), which M.Apply is not told of.
Theme.OnChanged(touchAll)

-- The game's art, texts and icon faded or given back; ours shown or hidden.
local function dress(bar, l, on)
	l.due = PAINTS
	for _, k in ipairs(FADED) do
		local t = rawget(bar, k)
		if t then t:SetAlpha(on and 0 or 1) end
	end
	l.box:SetShown(on)
	l.fill:SetTexture(H.FillTexture())
	-- Until a cast colours it (Edit Mode's sample bar): the default fill.
	local r, g, b = H.ProgressColor("player")
	l.fill:SetVertexColor(r, g, b, 1)
end

local function castInfo(unit, channel)
	if channel then return UnitChannelInfo(unit) end
	return UnitCastingInfo(unit)
end

-- The fill's colour: H.ProgressColor (the guide window's progress line, the accent; the class colour with
-- Polestar's "Class colour"); a cast that cannot be interrupted in
-- textMuted (the game's grey shield bar). The client may hand that over
-- secret: then the texture picks the colour itself (SetVertexColorFromBoolean).
local function castColor(spec, l, channel)
	local r, g, b = H.ProgressColor(spec.unit)
	local locked
	if spec.shield then
		if channel then locked = select(7, UnitChannelInfo(spec.unit)) else locked = select(8, UnitCastingInfo(spec.unit)) end
	end
	if issecretvalue and issecretvalue(locked) then
		if l.fill.SetVertexColorFromBoolean then
			local mr, mg, mb = Theme.Color("textMuted")
			return l.fill:SetVertexColorFromBoolean(locked, CreateColor(mr, mg, mb, 1), CreateColor(r, g, b, 1))
		end
	elseif locked then
		r, g, b = Theme.Color("textMuted")
	end
	l.fill:SetVertexColor(r, g, b, 1)
end

-- The hairlines, at the thickness of a pixel at the bar's scale now. `l.tint`:
-- a colour token in place of the edge's (a nameplate's highlighted cast).
local function edges(l)
	l.px = Theme.Pixel(l.box)
	if l.tint then
		local r, g, b = Theme.Color(l.tint)
		H.PaintTint(l.edges, true, l.look, r, g, b, 1)
	else
		H.PaintEdge(l.edges, true, l.look)
	end
	if l.iconOn then H.PaintEdge(l.iconEdges, true, l.look) end
end

-- One shown bar in full, from its flags as `tick` read them.
local function paint(spec, bar, l)
	local empower = l.empowering and true or false
	local channel = l.channeling and true or false
	local live = empower or channel or (l.casting and true or false)
	local editing = l.editing and not live
	if live then l.failed = nil end
	l.live = live
	if spec.before then spec.before(bar, l, spec.unit) end
	-- An empowered cast keeps the game's stage art, seen through ours: only
	-- our hairline, icon, name and time stay over it.
	l.track:SetShown(not empower)
	l.fill:SetShown(not empower)
	local r, g, b = Theme.Color("bg")
	l.track:SetVertexColor(r, g, b, H.GroundAlpha(l.look))
	if live then
		castColor(spec, l, channel)
	elseif l.failed then
		r, g, b = Theme.Color("danger")
		l.fill:SetVertexColor(r, g, b, 1)
	end
	H.PaintShadow(l.shadow, true, nil, l.look)
	local spark = rawget(bar, "Spark")
	if spark then spark:SetAlpha(0) end
	-- The icon and the name, from the cast itself (secret for another unit:
	-- handed over unread; `known`, never secret, says there is a cast).
	local missing = false
	if live then
		local _, text, texture, _, _, known = castInfo(spec.unit, channel or empower)
		if known ~= nil then
			l.icon:SetTexture(texture)
			l.name:SetFormattedText("%s", text)
			l.iconSet = true
		else
			missing = true
		end
	elseif l.failed then
		l.name:SetFormattedText("%s", l.failed)
	elseif editing then
		l.name:SetFormattedText("%s", HUD_EDIT_MODE_CAST_BAR_LABEL or "Cast Bar")
	end
	if l.noName then l.name:SetText("") end
	l.iconOn = l.iconSet and not editing and not l.noIcon or false
	l.icon:SetShown(l.iconOn)
	if not l.iconOn then H.PaintEdge(l.iconEdges, false, l.look) end
	edges(l)
	-- The time left, from the cast's duration object (secret; never read),
	-- kept in `l.left` for `tick`: it holds the cast's time span and counts
	-- by itself; a delay fires an event and a new one is taken here.
	-- Always shown, whatever Edit Mode's Show Cast Time says (the game's own
	-- cast time is faded); a sample in Edit Mode.
	l.left = nil
	if not l.taken then
		local get = channel and UnitChannelDuration or UnitCastingDuration
		local d = live and not empower and get and get(spec.unit)
		if d then
			l.left = d
			l.time:SetFormattedText("%.1f", d:GetRemainingDuration())
		elseif editing then
			l.time:SetFormattedText("%.1f", 10)
		else
			l.time:SetText("")
			missing = missing or (live and not empower and get ~= nil)
		end
	end
	-- The client does not answer for the cast (yet): again next frame.
	if missing then l.due = math.max(l.due, 1) end
end

-- One shown bar, each frame. What the game's bar is doing is read off its
-- own flags (CastingBarMixin's `casting`, `channeling`, `reverseChanneling`,
-- `isInEditMode`: plain booleans, never secret). It is painted in full when
-- one changed or something marked it (`l.due`: an event, OnShow, the theme,
-- a new layout). Else only what changes with no signal is written: the time
-- left, the hairlines when the bar's scale changed (a nameplate's does with
-- its distance, the player's with Edit Mode's Bar Size), and after a cast the
-- spark, which the interrupt animation sets to 1.
local function tick(spec, bar, l)
	local casting, channeling = rawget(bar, "casting"), rawget(bar, "channeling")
	local empowering, editing = rawget(bar, "reverseChanneling"), rawget(bar, "isInEditMode")
	if casting ~= l.casting or channeling ~= l.channeling or empowering ~= l.empowering or editing ~= l.editing then
		l.casting, l.channeling, l.empowering, l.editing = casting, channeling, empowering, editing
		l.due = PAINTS
	end
	if l.due > 0 then
		l.due = l.due - 1
		return paint(spec, bar, l)
	end
	if Theme.Pixel(l.box) ~= l.px then edges(l) end
	if not l.live then
		local spark = rawget(bar, "Spark")
		if spark then spark:SetAlpha(0) end
	end
	if l.left then l.time:SetFormattedText("%.1f", l.left:GetRemainingDuration()) end
end

-- Each bar's look, made (and dressed) once its fill exists; the driver
-- retries each frame only while one is still missing. A made bar is kept up
-- each frame by its own box (a child of the bar: it runs only while the bar
-- shows, so only while a cast or Edit Mode's sample is up).
local function update()
	local missing = false
	for _, spec in ipairs(BARS) do
		local bar = stock(spec)
		if bar then
			local fresh = not looks[bar]
			local l = look(bar)
			if l and fresh then
				dress(bar, l, true)
				if bar:IsVisible() then tick(spec, bar, l) end
			end
			if l and not l.watched then
				l.watched = true
				l.box:SetScript("OnUpdate", function() tick(spec, bar, l) end)
				l.box:SetScript("OnHide", function() l.iconSet = nil end)
			end
			missing = missing or not l
		end
	end
	if not missing then driver:SetScript("OnUpdate", nil) end
end

-- A smaller look for another module's bar (a nameplate's): `o.height` (the
-- bar's own height, from the caller's layout numbers: never read off the bar),
-- `o.icon` the icon's size (default the height), `o.below`: the name and
-- time under the bar instead of inside it (a bar too thin for text),
-- `o.inside`: the icon inside the bar at its left end, the name after it
-- (`o.noIcon`: the name from the bar's left end, the caller hides the icon),
-- `o.text` the texts' size (their roles' faces, outlined as H.Text's),
-- `o.look` its HUD look group (H.Edge: a nameplate's, H.PLATES).
local function fit(l, o)
	l.look = o.look
	l.box:SetHeight(o.height)
	l.fill:SetHeight(o.height)
	l.icon:SetSize(o.icon or o.height, o.icon or o.height)
	l.icon:ClearAllPoints()
	if o.inside then l.icon:SetPoint("TOPLEFT", l.box, "TOPLEFT", 0, 0) else l.icon:SetPoint("TOPRIGHT", l.box, "TOPLEFT", -2, 0) end
	l.time:ClearAllPoints()
	l.name:ClearAllPoints()
	if o.below then
		l.time:SetPoint("TOPRIGHT", l.box, "BOTTOMRIGHT", -1, -2)
		l.name:SetPoint("TOPLEFT", l.box, "BOTTOMLEFT", 1, -2)
	elseif o.inside then
		l.time:SetPoint("RIGHT", l.box, "RIGHT", -3, 0)
		if o.noIcon then l.name:SetPoint("LEFT", l.box, "LEFT", 3, 0) else l.name:SetPoint("LEFT", l.icon, "RIGHT", 3, 0) end
	else
		l.time:SetPoint("RIGHT", l.box, "RIGHT", -4, 0)
		l.name:SetPoint("LEFT", l.box, "LEFT", 4, 0)
	end
	l.name:SetPoint("RIGHT", l.time, "LEFT", -4, 0)
	if o.text then
		H.Sized(l.name, "label", o.text)
		H.Sized(l.time, "number", o.text)
	end
end

-- For another module's stock CastingBarMixin bar (a nameplate's castBar):
-- dress(bar, o?) gives it this look (nil if it has no fill yet; `o` as fit
-- above, again whenever the caller's layout changes), paint(bar, spec) keeps
-- a visible bar up each frame (`tick`), touch(bar) has it painted in full
-- after a change paint cannot see (each of EVENTS for its unit, another
-- unit), fail(bar, word) ends a live cast in danger with that word,
-- undress(bar) gives the game's art back.
-- spec, one kept table per bar: {unit, shield?, before?}; before(bar, l, unit)
-- runs first in each full paint and may set on `l` (dress's return): `tint`
-- (the hairline's colour token), `noIcon`, `noName`, and `taken` (the caller
-- wrote l.time itself: no time left there).
-- dress fades "BorderShield" (and Spark, Icon, Text): a caller that wants the
-- game's shield shown sets it back to alpha 1 after each dress.
ns.CastLook = {
	EVENTS = EVENTS,
	dress = function(bar, o)
		local l = look(bar)
		if l then
			if o then fit(l, o) end
			dress(bar, l, true)
		end
		return l
	end,
	touch = touch,
	fail = function(bar, word)
		local l = looks[bar]
		if l and l.live then l.failed = word end
		touch(bar)
	end,
	paint = function(bar, spec)
		local l = looks[bar]
		if l then tick(spec, bar, l) end
	end,
	undress = function(bar)
		local l = looks[bar]
		if l then dress(bar, l, false) end
	end,
}

function M.Apply()
	if not started then return end
	local on = ns.Enabled(KEY)
	for _, spec in ipairs(BARS) do
		local bar = stock(spec)
		local l = bar and look(bar)
		if l then
			dress(bar, l, on)
			if on and bar:IsVisible() then tick(spec, bar, l) end
		end
	end
	driver:SetShown(on)
	if on then update() end
end

-- A bar's unit had a cast event: painted again at its next OnUpdate, after
-- the game's own handler ran, whichever came first. An interrupt or a
-- failure ends a cast in danger, with the game's word for it. The game tells
-- them from another spell's failure by the cast's id (secret for another
-- unit); ours by the bar itself: it was casting (our last look at it) and,
-- once the game's handler ran, it no longer is.
local function castEvent(spec, event)
	local bar = stock(spec)
	if not bar then return end
	if event == "UNIT_SPELLCAST_FAILED" then return ns.CastLook.fail(bar, FAILED or "Failed") end
	if event == "UNIT_SPELLCAST_INTERRUPTED" then return ns.CastLook.fail(bar, INTERRUPTED or "Interrupted") end
	touch(bar)
end

function M.Enable()
	if not rawget(_G, "PlayerCastingBarFrame") then return end
	started = true
	driver = CreateFrame("Frame", nil, UIParent)
	-- The game's bars take another unit's cast on these, with no cast event.
	for _, e in ipairs({ "PLAYER_TARGET_CHANGED", "PLAYER_FOCUS_CHANGED", "PLAYER_ENTERING_WORLD" }) do driver:RegisterEvent(e) end
	driver:SetScript("OnEvent", touchAll)
	for _, spec in ipairs(BARS) do
		local ear = CreateFrame("Frame") -- one per bar: the client hands it its unit's events only
		for _, e in ipairs(EVENTS) do ear:RegisterUnitEvent(e, spec.unit) end
		ear:SetScript("OnEvent", function(_, event) castEvent(spec, event) end)
	end
	driver:SetScript("OnUpdate", update)
	Theme.OnChanged(function() if ns.Enabled(KEY) then M.Apply() end end, true)
	M.Apply()
end

ns.Module(KEY, M)
