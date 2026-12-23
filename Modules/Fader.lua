-- The HUD fade (docs/fade.md), as the guide window's opacity settings: the
-- combat pieces (unit frames, action bars) fade at rest, the info pieces
-- (minimap, experience bars, micro menu, bag bar) in fights; pointing at a
-- piece brings it back. Each piece fades only while its module is on.
--
-- Settings (Settings.lua, Setup.lua): PolestarUIDB.hudFade (false: off; nil
-- or true: on), PolestarUIDB.fadeRest and fadeFight (percent; nil: 40).
--
-- Only alpha changes (SetAlpha is no protected call: it runs in combat on
-- secure frames too). The stock pieces are Edit Mode systems whose own alpha
-- the game never writes (rule 17; those it does, buffs, cooldowns and the
-- resource display with their Opacity setting, are left alone); ours (the unit
-- frames) multiply the fade into the alpha they copy from the stock frame
-- (`apply`, F.K). Rest is no fight, no target and no cast; not health, which
-- the client keeps secret even out of a fight (UnitHealth("player"), checked
-- in game), so it cannot be compared. Hover: a post-hook on OnEnter of the piece and its
-- children; the cursor's leaving is checked every 0.1 s only while it is over
-- a piece (frames without the mouse give no leave), as Polestar's guide window does.

local ADDON, ns = ...
local Theme = Polestar.Theme

local F = {}
ns.Fader = F

local DEFAULT = 40
local IN, OUT = 0.2, 0.6 -- seconds to full, and to faded
local pieces, byFrame = {}, setmetatable({}, { __mode = "k" })
local inFight, target, casting, editing, moving = false, false, false, false, false
local started

-- The stock pieces: frame names (missing ones skipped) per module and group.
local STOCK = {
	{ key = "actionbars", group = "rest", names = { "MainActionBar", "MultiBarBottomLeft", "MultiBarBottomRight", "MultiBarLeft",
		"MultiBarRight", "MultiBar5", "MultiBar6", "MultiBar7", "StanceBar", "PetActionBar", "PossessActionBar" } },
	{ key = "minimap", group = "fight", names = { "MinimapCluster" } },
	{ key = "statusbars", group = "fight", names = { "MainStatusTrackingBarContainer", "SecondaryStatusTrackingBarContainer" } },
	-- hover: with "On hover only" (F.HoverOnly) hidden until the cursor is on them.
	{ key = "micromenu", group = "fight", hover = true, names = { "MicroMenuContainer" } },
	{ key = "bagbar", group = "fight", hover = true, names = { "BagsBar" } },
}

function F.On() return PolestarUIDB.hudFade ~= false end
-- The micro menu and bag bar only under the cursor (PolestarUIDB.hoverBars; nil: on), whatever the fade.
function F.HoverOnly() return PolestarUIDB.hoverBars ~= false end
local function hidden(p) return p.hover and F.HoverOnly() end
function F.Alpha(group)
	local v = PolestarUIDB[group == "rest" and "fadeRest" or "fadeFight"]
	return (tonumber(v) or DEFAULT) / 100
end

-- Where a piece should be now: 1, or its group's opacity.
local function goal(p)
	if p.hot or editing or moving or not ns.Enabled(p.key) then return 1 end
	if hidden(p) then return 0 end
	if not F.On() then return 1 end
	if p.group == "rest" then
		if inFight or target or casting then return 1 end
	elseif not inFight then
		return 1
	end
	return F.Alpha(p.group)
end

local function put(p, k)
	p.k = k
	if p.apply then p.apply(k) else p.frame:SetAlpha(k) end
end

-- The tween: an OnUpdate only while a piece is on its way.
local tween = CreateFrame("Frame")
local function step(_, dt)
	local busy = false
	for _, p in ipairs(pieces) do
		local to = p.to or p.k
		if p.k ~= to then
			local rate = (1 - (hidden(p) and 0 or F.Alpha(p.group))) / (to > p.k and IN or OUT)
			local k = to > p.k and math.min(to, p.k + rate * dt) or math.max(to, p.k - rate * dt)
			if rate <= 0 then k = to end
			put(p, k)
			busy = busy or k ~= to
		end
	end
	if not busy then tween:SetScript("OnUpdate", nil) end
end

local function update(snap)
	local moved = false
	for _, p in ipairs(pieces) do
		p.to = goal(p)
		if p.k ~= p.to then
			if snap or Theme.ReduceMotion() then put(p, p.to) else moved = true end
		end
	end
	if moved then tween:SetScript("OnUpdate", step) end
end
F.Update = update

-- The cursor on a piece: full now; the watcher sees it leave.
local watcher = CreateFrame("Frame")
local since = 0
local function watch(_, dt)
	since = since + dt
	if since < 0.1 then return end
	since = 0
	local any = false
	for _, p in ipairs(pieces) do
		if p.hot then
			if p.frame:IsMouseOver() then any = true else p.hot = false end
		end
	end
	if not any then watcher:SetScript("OnUpdate", nil) end
	update()
end
local function enter(self)
	local p = byFrame[self]
	if not p or p.hot then return end
	p.hot = true
	since = 0
	watcher:SetScript("OnUpdate", watch)
	update()
end

-- Post-hooks on OnEnter (no Lua key written on a stock frame: rule 15), the
-- frame and its children two deep; each child once. Only on a frame that
-- takes the mouse already: a new OnEnter would give a container mouse motion.
local function hookTree(f, p, depth)
	if byFrame[f] or (f.IsForbidden and f:IsForbidden()) then return end
	byFrame[f] = p
	if f:GetScript("OnEnter") or (f.IsMouseMotionEnabled and f:IsMouseMotionEnabled()) then f:HookScript("OnEnter", enter) end
	if depth <= 0 then return end
	for _, c in ipairs({ f:GetChildren() }) do hookTree(c, p, depth - 1) end
end

-- Frames that count as a piece's hover (by its module key): our secure
-- doors over the micro buttons (Core/Doors.lua ns.Doors) take those buttons' mouse.
local links = {}
local function hookLink(frame, p)
	if byFrame[frame] then return end
	byFrame[frame] = p
	frame:HookScript("OnEnter", enter)
end
function F.Link(frame, key)
	links[#links + 1] = { frame, key }
	for _, p in ipairs(pieces) do if p.key == key then hookLink(frame, p) end end
end

-- A piece of ours: `frame` (its hover area), `key` (the module), `group`
-- ("rest" or "fight"), `apply(k)` (nil: frame:SetAlpha(k)), `hover` (see STOCK).
function F.Add(frame, key, group, apply, hover)
	local p = { frame = frame, key = key, group = group, apply = apply, hover = hover, k = 1 }
	pieces[#pieces + 1] = p
	hookTree(frame, p, apply and 0 or 2)
	for _, l in ipairs(links) do if l[2] == key then hookLink(l[1], p) end end
	if started then update(true) end
	return p
end

-- The fade on `frame` now (1 when it has none): ours multiply it in.
function F.K(frame)
	local p = byFrame[frame]
	return p and p.frame == frame and p.k or 1
end

local function onEvent(_, event, unit)
	if event == "PLAYER_REGEN_DISABLED" then inFight = true
	elseif event == "PLAYER_REGEN_ENABLED" then
		inFight = false
		casting = (ns.Clean(UnitCastingInfo("player")) or ns.Clean(UnitChannelInfo("player"))) and true or false
	elseif event == "PLAYER_TARGET_CHANGED" then target = UnitExists("target") and true or false
	elseif event:find("^UNIT_SPELLCAST") then
		if inFight then return end -- secret then; shown in a fight anyway
		casting = (ns.Clean(UnitCastingInfo("player")) or ns.Clean(UnitChannelInfo("player"))) and true or false
	end
	update()
end

Polestar.OnLogin(function()
	if ns.tooOld then return end
	for _, s in ipairs(STOCK) do
		for _, name in ipairs(s.names) do
			local f = rawget(_G, name)
			if f then F.Add(f, s.key, s.group, nil, s.hover) end
		end
	end
	inFight = InCombatLockdown() and true or false
	target = UnitExists("target") and true or false
	local ev = CreateFrame("Frame")
	for _, e in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_TARGET_CHANGED" }) do ev:RegisterEvent(e) end
	for _, e in ipairs({ "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED",
		"UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_STOP" }) do
		ev:RegisterUnitEvent(e, "player")
	end
	ev:SetScript("OnEvent", onEvent)
	-- Edit Mode and our Move frames: everything shown while placing.
	EventRegistry:RegisterCallback("EditMode.Enter", function() editing = true; update(true) end, F)
	EventRegistry:RegisterCallback("EditMode.Exit", function() editing = false; update() end, F)
	ns.OnMoveMode(function(on) moving = on and true or false; update(true) end)
	-- A module switched on or off: its pieces follow.
	hooksecurefunc(ns, "Switch", function() update(true) end)
	started = true
	update(true)
end)
