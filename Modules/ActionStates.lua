-- The action buttons' states in Polestar's look (docs/windows/actionbars.md, "States"): what the game
-- draws over a button while it casts, is interrupted, waits for a place on the ground, procs, repeats an
-- attack, comes off cooldown, holds an equipped item, a pet's autocast, a new action, a spell looked for or
-- a locked one. The look itself, and the driver that calls Read and Flags, are Modules/ActionBars.lua's.
--
-- The game's art goes with one SetAlpha(0) on its state frame or texture, whose alpha nothing else writes
-- (its animations are its children's); two textures whose alpha the game does write are emptied. Nothing is
-- shown, hidden, moved or hooked on a button (CLIENT.md, rules 15 and 17). When a state is on comes from:
-- * an empty frame of ours under the game's state frame (its OnShow, OnHide): cast, burst, interrupt,
--   placing, cooldown ready, autocast;
-- * a post-hook on a global or table function the game calls by name (rule 20): proc, find, new;
-- * the game's own flags and textures, read when ActionBars' signals say they may have changed.
-- Ours hang on `l.fx`, a frame of ours on the button (not under a faded frame), so they fade with the bar.
-- It is made with the look, out of combat; its parts when first needed, in combat too (their parent is ours,
-- not protected). Pulses are animation groups: nothing here runs each frame.

local ADDON, ns = ...
local Theme = Polestar.Theme
local H = ns.HUD
local LOOK = H.ICONS

local S = {}
ns.ButtonStates = S

local FRAMES = { "SpellCastAnimFrame", "InterruptDisplay", "TargetReticleAnimFrame", "CooldownFlash", "AutoCastOverlay", "SpellActivationAlert" }
local FADED = { "Flash", "NewActionTexture", "LevelLinkLockIcon" } -- only shown and hidden by the game
local EMPTIED = { "Border", "SpellHighlightTexture" } -- their alpha is the game's (SetVertexColor's, an animation's)

-- Who gets the button's one edge, the first that is on: { state, colour, least thickness in px, animation, alpha (1) }.
-- `checked` is the button's own edge (l.edges), as with none on.
local EDGE = {
	{ "interrupted", "danger", 2, "out" },
	{ "attack", "danger", 2, "pulse" },
	{ "proc", "accent" },
	{ "placing", "accent", 2, "pulse" },
	{ "casting", "accent" },
	{ "checked" },
	{ "find", "text" },
	{ "equipped", "success", nil, nil, 0.6 },
}
local FILL, LINE = 0.22, 3 -- the cast: its wash's alpha, its progress line's height
local STOPPED, PLACING, LOCKED, FLASH, STILL = 0.35, 0.30, 0.55, 0.45, 0.18 -- the washes' alphas (STILL: a flash with Reduce motion)
local HOLD, FADE = 1, 0.25 -- interrupted: as long as the game's (ActionButtonInterruptTemplate)
local GLOW, GLOW_ALPHA, GLOW_LEVEL = 9, 0.8, 400 -- the glow's reach; over every bar's buttons (50 to 100), under their keys and counts (500)
local FAINT = 0.4 -- autocast available, not on

local function color(token)
	if token == "accent" then return Theme.Accent() end
	local r, g, b = Theme.Color(token)
	return r, g, b
end

-- Whether a state is on: the game's (l.on), or the demo's (l.force: tools/live/states.lua).
local function is(l, name) return l.on and (l.on[name] or l.force and l.force[name]) or false end

---------------------------------------------------------------------------
-- Parts
---------------------------------------------------------------------------

-- The animation `f.anim` runs while f shows; none with Reduce motion.
local function play(f)
	local g = f.anim
	if g and not Theme.ReduceMotion() then
		if not g:IsPlaying() then g:Play() end
	elseif g then
		g:Stop()
	end
end
local function animate(f, g)
	if f.anim and f.anim ~= g then f.anim:Stop() end
	f.anim = g
	if f:IsVisible() then play(f) end
end

-- A frame of ours over the button, hidden, for what pulses or fades as one.
local function layer(l, level)
	local f = Polestar.CreateFrameUnder("Frame", nil, l.fx)
	f:SetAllPoints(l.fx)
	f:SetFrameLevel(level or l.fx:GetFrameLevel() + 2) -- over the cast's bar
	f:Hide()
	f:SetScript("OnShow", play)
	f:SetScript("OnHide", function(self) if self.anim then self.anim:Stop() end end)
	return f
end

-- Its alpha to and fro, or once from full to nothing (and it stays so until hidden).
local function pulse(f, low, sec)
	local g = f:CreateAnimationGroup()
	g:SetLooping("BOUNCE")
	local a = g:CreateAnimation("Alpha")
	a:SetFromAlpha(1); a:SetToAlpha(low); a:SetDuration(sec); a:SetSmoothing("IN_OUT")
	return g
end
local function out(f, sec, delay)
	local g = f:CreateAnimationGroup()
	g:SetToFinalAlpha(true)
	local a = g:CreateAnimation("Alpha")
	a:SetFromAlpha(1); a:SetToAlpha(0); a:SetDuration(sec); a:SetSmoothing("OUT")
	if delay then a:SetStartDelay(delay) end
	return g
end

local function wash(f, sub)
	local t = H.Tex(f, "ARTWORK", sub or 0)
	t:SetAllPoints(f)
	return t
end

-- A soft glow round f: Polestar's shadow art (white, clear at texel 8 of 64, nearly full at 28) as eight
-- slices outside f, none over it. (H.Shadow's own are dropped a little and half as strong at the edge.)
local T0, T1 = 8 / 64, 28 / 64
local function halo(f, reach)
	local parts = {}
	local xs = { { "LEFT", -reach, T0 }, { "LEFT", 0, T1 }, { "RIGHT", 0, 1 - T1 }, { "RIGHT", reach, 1 - T0 } }
	local ys = { { "TOP", reach, T0 }, { "TOP", 0, T1 }, { "BOTTOM", 0, 1 - T1 }, { "BOTTOM", -reach, 1 - T0 } }
	for j = 1, 3 do
		for i = 1, 3 do
			if i ~= 2 or j ~= 2 then
				local x0, x1, y0, y1 = xs[i], xs[i + 1], ys[j], ys[j + 1]
				local t = H.Tex(f, "BACKGROUND", 0, "shadow")
				t:SetTexCoord(x0[3], x1[3], y0[3], y1[3])
				t:SetPoint("TOPLEFT", f, y0[1] .. x0[1], x0[2], y0[2])
				t:SetPoint("BOTTOMRIGHT", f, y1[1] .. x1[1], x1[2], y1[2])
				parts[#parts + 1] = t
			end
		end
	end
	return parts
end

-- Each part paints itself from the states it shows: made when one first turns on, repainted with the theme.
-- `start`: a state just turned on (a flash begins again).
local PARTS = {}

-- Casting: the accent wash filling with the cast and the line along its bottom. The client moves the bar
-- by itself (timeCast); the line's end hangs on the fill's (never read: it may be secret, rule 3).
function PARTS.cast(l)
	local on, c = is(l, "casting"), l.cast
	if not on then return c and c:Hide() end
	if not c then
		c = Polestar.CreateFrameUnder("StatusBar", nil, l.fx)
		c:SetAllPoints(l.fx)
		c:SetStatusBarTexture(Theme.Media("white"))
		c.line = H.Tex(c, "OVERLAY", 1)
		c.line:SetPoint("BOTTOMLEFT", c, "BOTTOMLEFT")
		c.line:SetPoint("BOTTOMRIGHT", c:GetStatusBarTexture(), "BOTTOMRIGHT")
		c.line:SetHeight(math.max(2, LINE * l.k))
		l.cast = c
	end
	local r, g, b = Theme.Accent()
	c:SetStatusBarColor(r, g, b, FILL)
	c.line:SetVertexColor(r, g, b, 1)
	c:Show()
end

-- Cast done (accent), off cooldown (text): a wash that fades at once.
function PARTS.flash(l, start)
	local token = is(l, "success") and "accent" or is(l, "ready") and "text"
	local f = l.flash
	if not token then return f and f:Hide() end
	if not f then
		f = layer(l)
		f.wash = wash(f)
		f.anim = out(f, 0.4)
		l.flash = f
	end
	local r, g, b = color(token)
	f.wash:SetVertexColor(r, g, b, Theme.ReduceMotion() and STILL or FLASH)
	if start then
		f:Hide()
		f:SetAlpha(1)
		f:Show()
	end
end

function PARTS.placing(l)
	local on = is(l, "placing")
	if on and not l.placing then l.placing = wash(l.fx) end
	if not l.placing then return end
	local r, g, b = Theme.Accent()
	l.placing:SetVertexColor(r, g, b, PLACING)
	l.placing:SetShown(on)
end

-- A proc's accent glow, a looked for spell's in the text colour (the proc first).
function PARTS.glow(l)
	local token = is(l, "proc") and "accent" or is(l, "find") and "text"
	local f = l.glow
	if not token then return f and f:Hide() end
	if not f then
		f = layer(l, GLOW_LEVEL)
		f.parts = halo(f, GLOW * l.k)
		f.anim = pulse(f, 0.4, 0.7)
		l.glow = f
	end
	local r, g, b = color(token)
	for _, t in ipairs(f.parts) do t:SetVertexColor(r, g, b, GLOW_ALPHA) end
	f:Show()
end

-- Autocast: corner brackets, faint while it is only available, pulsing while on.
function PARTS.corners(l)
	local f = l.corners
	if not is(l, "auto") then return f and f:Hide() end
	if not f then
		f = layer(l)
		f.parts, f.pulse = {}, pulse(f, 0.35, 0.7)
		local long, thick = 9 * l.k, math.max(1.5, 2 * l.k)
		for _, p in ipairs({ "TOPLEFT", "TOPRIGHT", "BOTTOMLEFT", "BOTTOMRIGHT" }) do
			for i = 1, 2 do
				local t = ns.Crisp(H.Tex(f, "OVERLAY", 1))
				t:SetPoint(p, f, p)
				t:SetSize(i == 1 and long or thick, i == 1 and thick or long)
				f.parts[#f.parts + 1] = t
			end
		end
		l.corners = f
	end
	local on = is(l, "autoOn")
	local r, g, b = Theme.Accent()
	for _, t in ipairs(f.parts) do t:SetVertexColor(r, g, b, on and 1 or FAINT) end
	f:Show()
	animate(f, on and f.pulse or nil)
	if not on then f:SetAlpha(1) end
end

function PARTS.new(l)
	local on = is(l, "new")
	if on and not l.dot then
		l.dot = H.Tex(l.fx, "OVERLAY", 2, "disc-16")
		l.dot:SetSize(8 * l.k, 8 * l.k)
		l.dot:SetPoint("TOPLEFT", l.fx, "TOPLEFT", 3 * l.k, -3 * l.k)
	end
	if not l.dot then return end
	l.dot:SetVertexColor(color("accent"))
	l.dot:SetShown(on)
end

-- Locked (the game greys the icon): the ground over it, and Polestar's lock.
function PARTS.lock(l)
	local on = is(l, "locked")
	if on and not l.lock then
		l.lock, l.lockWash = H.Tex(l.fx, "OVERLAY", 3, "lock"), wash(l.fx, 1)
		l.lock:SetSize(18 * l.k, 18 * l.k)
		l.lock:SetPoint("CENTER", l.fx, "CENTER")
	end
	if not l.lock then return end
	local r, g, b = color("bg")
	l.lockWash:SetVertexColor(r, g, b, LOCKED)
	l.lock:SetVertexColor(color("text"))
	l.lockWash:SetShown(on)
	l.lock:SetShown(on)
end

local PART = { casting = "cast", success = "flash", ready = "flash", placing = "placing", proc = "glow", find = "glow",
	auto = "corners", autoOn = "corners", new = "new", locked = "lock" } -- interrupted, attack and equipped are the edge alone

---------------------------------------------------------------------------
-- The edge
---------------------------------------------------------------------------

-- The button's one edge for look `l` (l.isChecked: the caller's), when who has it changed, or `force`. A
-- state's lies on a frame of its own, so it can pulse, over the button's plain one.
function S.Edge(l, force)
	local who
	for _, e in ipairs(EDGE) do
		if e[1] == "checked" and l.isChecked or e[1] ~= "checked" and is(l, e[1]) then who = e break end
	end
	if l.edgeOf == who and not force then return end
	local new = l.edgeOf ~= who
	l.edgeOf = who
	if who and who[1] == "checked" then
		local r, g, b = Theme.Accent()
		H.PaintTint(l.edges, true, LOOK, r, g, b, 1)
	else
		H.PaintEdge(l.edges, true, LOOK)
	end
	local f = l.edge
	if not (who and who[2]) then return f and f:Hide() end
	if not f then
		f = layer(l)
		f.edges = ns.Hairlines(f, f, function() return H.Tex(f, "OVERLAY", 7) end)
		f.wash = wash(f)
		f.pulse, f.out = pulse(f, 0.35, 0.5), out(f, FADE, HOLD)
		l.edge = f
	end
	local r, g, b = color(who[2])
	ns.PaintHairlines(f.edges, true, r, g, b, who[5] or 1, math.max(who[3] or 1, select(6, H.Edge(LOOK))))
	f.wash:SetVertexColor(r, g, b, STOPPED)
	f.wash:SetShown(who[1] == "interrupted")
	if new then
		f:Hide()
		f.anim = nil
		f:SetAlpha(1)
	end
	f:Show()
	animate(f, who[4] and f[who[4]] or nil)
end

---------------------------------------------------------------------------
-- States
---------------------------------------------------------------------------

local function repaint(l, name, on)
	local part = PART[name]
	if part then PARTS[part](l, on) end
	S.Edge(l)
end

local news = setmetatable({}, { __mode = "k" }) -- the buttons with a new action's dot (their looks)
local casts = setmetatable({}, { __mode = "k" }) -- the looks casting

local function set(l, name, on)
	on = on and true or nil
	if not l.on or l.on[name] == on then return end
	l.on[name] = on
	if name == "casting" then casts[l] = on end
	repaint(l, name, on)
end

-- The cast's time into the bar, which the client then fills (a cast, an empowered one) or drains (a
-- channel). Refused or unknown: the whole wash, still.
local function timeCast(l, d, drain)
	local c = l.cast
	if not d then
		d = UnitCastingDuration and UnitCastingDuration("player")
		if not d and ns.Clean((select(9, UnitChannelInfo("player")))) and UnitEmpoweredChannelDuration then
			d = UnitEmpoweredChannelDuration("player", false)
		elseif not d and UnitChannelDuration then
			d, drain = UnitChannelDuration("player"), true
		end
	end
	local way = Enum.StatusBarTimerDirection
	if d and pcall(c.SetTimerDuration, c, d, Enum.StatusBarInterpolation.Immediate, drain and way.RemainingTime or way.ElapsedTime) then return end
	c:SetMinMaxValues(0, 1)
	c:SetValue(1)
end
local function cast(l)
	set(l, "casting", true)
	timeCast(l)
end
-- A cast pushed back, a channel cut shorter: its new time.
function S.Retime() for l in pairs(casts) do timeCast(l) end end

-- What the game keeps as flags: attacking (`flashing`: StartFlash, StopFlash; its Flash blinks by it) and
-- autocast on (AutoCastOverlayMixin's; its Shine is a texture). Two keys read, nothing asked of a widget.
function S.Flags(b, l)
	if not l.on then return end
	local f = rawget(b, "flashing")
	set(l, "attack", f == 1 or f == true)
	local o = rawget(b, "AutoCastOverlay")
	if o then set(l, "autoOn", ns.Clean(rawget(o, "autoCastEnabled"))) end
end

local function shown(b, key)
	local t = rawget(b, key)
	return t and ns.Clean(t:IsShown())
end
-- Everything with no signal of its own, on ActionBars' signals.
function S.Read(b, l)
	if not l.on then return end
	S.Flags(b, l)
	set(l, "equipped", shown(b, "Border"))
	set(l, "new", shown(b, "NewActionTexture"))
	set(l, "locked", shown(b, "LevelLinkLockIcon"))
	news[b] = l.on.new and l or nil
end

-- A proc's alert is made by the game when first needed, in a fight too.
local function alert(b, l)
	local a = rawget(b, "SpellActivationAlert")
	if a then a:SetAlpha(0) end
	set(l, "proc", a and a:IsShown())
end

-- The slots a level link locks: the game looks again on ACTION_USABLE_CHANGED only. -> whether this one turned.
local lockedSlots = {}
function S.LockTurned(slot)
	local now = slot and C_LevelLink and C_LevelLink.IsActionLocked and ns.Clean(C_LevelLink.IsActionLocked(slot)) or nil
	if not slot or lockedSlots[slot] == now then return false end
	lockedSlots[slot] = now
	return true
end

-- The post-hooks, once. looks: button -> its look; mark(b): look at b again next frame.
function S.Watch(looks, mark)
	if rawget(_G, "SharedActionButton_RefreshSpellHighlight") then
		hooksecurefunc("SharedActionButton_RefreshSpellHighlight", function(b, on)
			local l = looks[b]
			if l then set(l, "find", ns.Clean(on)) end
		end)
	end
	local alerts = rawget(_G, "ActionButtonSpellAlertManager")
	if alerts then
		local function follow(_, b)
			local l = looks[b]
			if l and l.on then alert(b, l) end
		end
		hooksecurefunc(alerts, "ShowAlert", follow)
		hooksecurefunc(alerts, "HideAlert", follow)
	end
	-- Hovered or used: the game hides the new action's glow just after this, with no event.
	if rawget(_G, "ClearNewActionHighlight") then
		hooksecurefunc("ClearNewActionHighlight", function() for b in pairs(news) do mark(b) end end)
	end
end

---------------------------------------------------------------------------
-- On a button
---------------------------------------------------------------------------

-- An empty frame of ours under the game's `f`: says when it shows and hides (with the button too).
local function eye(f, onShow, onHide)
	local e = Polestar.CreateFrameUnder("Frame", nil, f)
	e:SetScript("OnShow", onShow)
	e:SetScript("OnHide", onHide)
end
local function eyes(b, l, mark)
	local function follow(key, name)
		local f = rawget(b, key)
		if f then eye(f, function() set(l, name, true) end, function() set(l, name, false) end) end
	end
	-- The cast effects are the action buttons' alone (ActionBarActionButtonMixin): a pet's, a stance's and a flyout's never play theirs.
	local c = rawget(b, "PlaySpellCastAnim") and rawget(b, "SpellCastAnimFrame")
	if c then
		eye(c, function() if l.on then cast(l) end end, function() set(l, "casting", false) end)
		-- The end burst: the cast is done. Cast again meanwhile, the game hides the burst alone and its cast
		-- frame, still shown, starts over: no OnShow there.
		if c.EndBurst then
			eye(c.EndBurst, function() set(l, "casting", false); set(l, "success", true) end, function()
				set(l, "success", false)
				if l.on and c:IsVisible() then cast(l) end
			end)
		end
		follow("InterruptDisplay", "interrupted")
		follow("TargetReticleAnimFrame", "placing")
		follow("CooldownFlash", "ready")
	end
	local o = rawget(b, "AutoCastOverlay")
	-- (Whether it is on is written just after it shows: looked at next frame.)
	if o then eye(o, function() set(l, "auto", true); mark(b) end, function() set(l, "auto", false) end) end
end

local function visible(b, key)
	local f = rawget(b, key)
	return f and f:IsVisible()
end
-- What is on as the look is put on (a module switched on mid-cast, a proc already up).
local function sync(b, l)
	local c = rawget(b, "PlaySpellCastAnim") and visible(b, "SpellCastAnimFrame") and b.SpellCastAnimFrame
	if c and not (c.EndBurst and c.EndBurst:IsShown()) then cast(l) end
	set(l, "placing", rawget(b, "PlaySpellCastAnim") and visible(b, "TargetReticleAnimFrame"))
	set(l, "auto", visible(b, "AutoCastOverlay"))
	set(l, "find", shown(b, "SpellHighlightTexture"))
	alert(b, l)
	S.Read(b, l)
end

-- The states on button `b` (its look `l`, made out of combat) put on, repainted, or taken off and the game's given back.
function S.Dress(b, l, on, mark)
	if not on and not l.on then return end
	local a = on and 0 or 1
	for _, k in ipairs(FRAMES) do H.Fade(a, rawget(b, k)) end
	for _, k in ipairs(FADED) do H.Fade(a, rawget(b, k)) end
	l.art = l.art or {}
	for _, k in ipairs(EMPTIED) do
		local t = rawget(b, k)
		if t then
			l.art[k] = l.art[k] or t:GetAtlas()
			if l.art[k] then
				if on then t:SetTexture(nil) else t:SetAtlas(l.art[k]) end
			end
		end
	end
	if not on then
		l.on, l.force, l.edgeOf, casts[l], news[b] = nil, nil, nil, nil, nil
		for _, part in pairs(PARTS) do part(l) end
		if l.edge then l.edge:Hide() end
		return
	end
	if not l.fx then
		l.k = (ns.Clean(b:GetWidth()) or 45) / 45 -- the template's size; a pet's, a stance's and a flyout's are smaller
		l.fx = Polestar.CreateFrameUnder("Frame", nil, b)
		l.fx:SetAllPoints(b)
		eyes(b, l, mark)
	end
	if not l.on then
		l.on = {}
		sync(b, l)
	else
		for _, part in pairs(PARTS) do part(l) end
	end
end

-- The demo's one way in (tools/live/states.lua, ns.ButtonLook.state): our visuals for a state on or off, the
-- game's own state kept beside it. `sec`: how long a cast lasts. -> whether the button wears our look.
function S.Force(l, name, on, sec)
	if not l.on then return false end
	l.force = l.force or {}
	l.force[name] = on and true or nil
	repaint(l, name, on)
	if name == "casting" and on then
		local d = C_DurationUtil and C_DurationUtil.CreateDuration()
		if d then d:SetTimeFromStart(GetTime(), sec or 3) end
		timeCast(l, d)
	end
	if not next(l.force) then l.force = nil end
	return true
end
