-- npm run live run tools/live/hud.lua [all|nometer|meter] [keep|off] timeout=60: every HUD piece Polestar: UI draws
-- at once, without Move frames' boxes, in one full-screen picture (hud-all.png) plus a rect list of every piece shown.
-- The unit frames stand in with the player where no unit is (target, focus, targets of target, pet, party 1-4 and their
-- pets, boss 1-5), the loot window and loot feed show their samples and the HUD fade lifts (ns.ShowAll, Movers.lua: the
-- Move frames callbacks without the mode); the damage meter is shown unless it would cover the loot window (Swap;
-- `meter` shows it anyway, `nometer` never). Then all of it is put back and checked: nothing shown that was not.
-- keep: leaves it showing for the player to look at; `off` (a later command) puts it back. Out of combat only.
local args = {}
for _, w in ipairs({ ... }) do args[w] = true end
if not ns then error("PolestarUI is not loaded", 0) end
if not ns.ShowAll then error("ns.ShowAll is missing: the loaded Movers.lua is older, reload first", 0) end
if InCombatLockdown() then out("in combat: nothing shown or restored (stand-ins change protected attributes); run it after the fight") return end

local UNITS = { "PolestarUIPlayerFrame", "PolestarUITargetFrame", "PolestarUITargetToT", "PolestarUIFocusFrame", "PolestarUIFocusToT", "PolestarUIPetFrame" }
for i = 1, 4 do UNITS[#UNITS + 1] = "PolestarUIPartyFrame" .. i; UNITS[#UNITS + 1] = "PolestarUIPartyPetFrame" .. i end
for i = 1, 5 do UNITS[#UNITS + 1] = "PolestarUIBossFrame" .. i end

-- Stock HUD frames (ours dress them) and Polestar's guide window, arrow and launcher: listed when shown.
local STOCK = { "MinimapCluster", "Minimap", "MainActionBar", "MainMenuBar", "MultiBarBottomLeft", "MultiBarBottomRight",
	"MultiBarRight", "MultiBarLeft", "MultiBar5", "MultiBar6", "MultiBar7", "StanceBar", "PetActionBar", "PossessActionBar",
	"ExtraActionBarFrame", "BagsBar", "MicroMenuContainer", "BuffFrame", "DebuffFrame", "PlayerCastingBarFrame",
	"StatusTrackingBarManager", "MainStatusTrackingBarContainer", "SecondaryStatusTrackingBarContainer",
	"EssentialCooldownViewer", "UtilityCooldownViewer", "BuffIconCooldownViewer", "BuffBarCooldownViewer",
	"PersonalResourceDisplayFrame", "SwingTimerMainHandFrame", "SwingTimerOffHandFrame", "SwingTimerRangedFrame",
	"ObjectiveTrackerFrame", "QuestWatchFrame", "CompactRaidFrameContainer", "CompactPartyFrame", "GeneralDockManager",
	"PolestarGuideFrame", "PolestarNavArrow", "PolestarLauncher", "GameTooltip" }
for i = 1, (NUM_CHAT_WINDOWS or 10) do STOCK[#STOCK + 1] = "ChatFrame" .. i end
local SKIP = { PolestarUIParent = true, PolestarUILiveReload = true } -- Polestar's layer; the bridge's own button

local function secret(v) return issecretvalue and issecretvalue(v) end

-- Every candidate piece: ours (named PolestarUI*, on UIParent, and the unit frames in their holders) and the stock list.
local function scan()
	local list, seen = {}, {}
	local function add(f, name)
		if f and not seen[f] and type(f) == "table" and f.IsVisible then seen[f] = true; list[#list + 1] = { name = name, f = f } end
	end
	local function walk(parent, depth)
		for _, c in ipairs({ parent:GetChildren() }) do
			local ok, name = pcall(c.GetName, c)
			if ok and type(name) == "string" and name:find("^PolestarUI") and not SKIP[name] and (depth == 1 or rawget(c, "spec")) then
				add(c, name)
			end
			if depth < 3 and ok and type(name) == "string" and name:find("^PolestarUI") then walk(c, depth + 1) end
		end
	end
	walk(UIParent, 1)
	for _, n in ipairs(STOCK) do add(rawget(_G, n), n) end
	return list
end

local function visible(list)
	local t = {}
	for _, p in ipairs(list) do
		local ok, v = pcall(p.f.IsVisible, p.f)
		if ok and v and not secret(v) then t[p.name] = true end
	end
	return t
end

-- One line a shown piece: UIParent units (origin bottom-left) and physical pixels (origin top-left, as box()).
local function rects(list)
	local ui = UIParent:GetEffectiveScale()
	local pw, ph = GetPhysicalScreenSize()
	out(("rects: ui=left,bottom,w,h in UIParent units (screen %.0f x %.0f, origin bottom-left; GetRect * effective scale / UIParent's); px=x,y,w,h physical pixels (screen %d x %d, origin top-left); a=effective alpha; s=scale over UIParent's")
		:format(UIParent:GetWidth(), UIParent:GetHeight(), pw, ph))
	local rows = {}
	for _, p in ipairs(list) do
		local f = p.f
		local okv, vis = pcall(f.IsVisible, f)
		local ok, l, bt, w, h = pcall(f.GetRect, f)
		if okv and vis and ok and l and not (secret(l) or secret(w)) and w > 1 and h > 1 then
			local k = f:GetEffectiveScale() / ui
			local x, y, pw2, ph2 = box(f)
			-- One bad piece (a nil from a stock frame mid-change) costs its line, not the list.
			local okl, line = pcall(string.format, "%-36s ui=%.0f,%.0f,%.0f,%.0f px=%s,%s,%s,%s a=%s s=%.2f", tostring(p.name),
				l * k, bt * k, w * k, h * k, tostring(x), tostring(y), tostring(pw2), tostring(ph2), tostring(ns.Clean(f:GetEffectiveAlpha())), k)
			rows[#rows + 1] = { -(bt + h) * k, okl and line or (tostring(p.name) .. " (no rect: " .. tostring(line) .. ")") }
		end
	end
	table.sort(rows, function(r1, r2) return r1[1] < r2[1] end) -- top of the screen first
	for _, r in ipairs(rows) do out(r[2]) end
	out(#rows .. " pieces shown")
end

-- The damage meter: shown through its own toggle (as the loot window's glyph does), put back the same way.
local dm = ns.modules.damagemeter
local function meterWin() return dm and dm.Window and ns.Enabled("damagemeter") and dm.Window(1) end
local function showMeter()
	local w = meterWin()
	if not w or w:IsShown() or args.nometer then return false end
	if dm.Option("visibility") == "swap" and not args.meter then
		out("damage meter: not shown (Swap: it would cover the loot window; add `meter` to show it)")
		return false
	end
	dm.Toggle()
	return w:IsShown() and true or false
end

-- Puts it all back; true when every piece could be.
local function restore(state)
	local ok = ns.ShowAll(false)
	if not ok then
		ns.AfterCombat(function() ns.ShowAll(false) end, "live:hud")
		check(false, "combat: the stand-ins go back after the fight")
	end
	local w = meterWin()
	if state and state.meter and w and w:IsShown() then dm.Toggle() end -- hidden again (shown by the player's toggle, until the next fight)
	keep.hud = nil
	return ok
end

local function verify(before, list)
	check(not ns.ShowingAll(), "show-all still on")
	local now = visible(list)
	for name in pairs(now) do check(before[name], name .. " is showing and was not before (or came on meanwhile: a target, a group)") end
	for _, n in ipairs(UNITS) do
		local f = rawget(_G, n)
		if f then check(not rawget(f, "psPreview"), n .. " still stands in") end
	end
end

local list = scan()

if args.off then
	local state = keep.hud
	if restore(state) then wait(0.6) end
	if state then verify(state.before, list) end
	out(state and "restored" or "nothing kept: show-all switched off anyway")
	return
end

if ns.Moving() then out("Move frames is open: its boxes are in the picture (/pui lock first)") end
if EditModeManagerFrame and EditModeManagerFrame:IsShown() then out("Edit Mode is open: its boxes are in the picture") end
if not UIParent:IsShown() then out("the interface is hidden (Alt+Z): the picture shows none of it") end

local before = visible(list)
local state = { before = before }

-- A pcall that may wait: the body yields its waits and pictures to this loop, which takes them in the command's
-- own coroutine (the bridge's wait and shot resume the coroutine that called them; pcall cannot yield in 5.1).
local function guarded(fn)
	local co = coroutine.create(fn)
	local r = { coroutine.resume(co) }
	while r[1] and coroutine.status(co) == "suspended" do
		local got
		if r[2] == "wait" then wait(r[3]) elseif r[2] == "shot" then got = shot(r[3], r[4]) end
		r = { coroutine.resume(co, got) }
	end
	return r[1], r[2]
end

local ok, err = guarded(function()
	check(ns.ShowAll(true), "show-all refused")
	state.meter = showMeter()
	keep.hud = state
	coroutine.yield("wait", 0.8) -- unit watches, paints and the fade settle
	list = scan()
	check(coroutine.yield("shot", "hud-all", UIParent), "hud-all: no picture")
	rects(list)
	local missing = {}
	for _, n in ipairs(UNITS) do
		local f = rawget(_G, n)
		if f and not f:IsVisible() then missing[#missing + 1] = n end
	end
	if #missing > 0 then out("unit frames not shown (module off, or a holder hidden): " .. table.concat(missing, ", ")) end
end)
if not ok then check(false, "hud: " .. tostring(err)) end

out("skipped: cast bars (Edit Mode's sample or a real cast), swing timers (a fight), nameplates (units in view), raid frames (a raid),"
	.. " real loot, tooltips; buffs, debuffs, cooldowns, the guide window and chat as they are now")

if args.keep and ok then
	out("kept showing: `npm run live run tools/live/hud.lua off` puts it back (out of combat)")
	return
end
if restore(state) then wait(0.6) end
verify(before, list)
out("restored")
