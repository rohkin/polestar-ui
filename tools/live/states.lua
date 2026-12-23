-- npm run live run tools/live/states.lua [seconds] timeout=60: the action buttons' states in our look (Modules/ActionStates.lua),
-- all at once on the main bar's buttons for so many seconds (default 20), with a picture (states.png), then put back.
-- Only our own visuals are driven (ns.ButtonLook.state): the game's states, the slots and the casts are not touched, and a real
-- state meanwhile shows too. The cast, the interrupt and the flashes run again every few seconds, as they pass by themselves.
-- The HUD fade is lifted meanwhile (ns.ShowAll, as hud.lua: the HUD's samples show too). Out of combat only; a fight that starts
-- ends the demo, and the fade comes back after it.
local seconds = tonumber((...)) or 20
if not ns then error("PolestarUI is not loaded", 0) end
if not (ns.ButtonLook and ns.ButtonLook.state and ns.ShowAll) then error("the loaded PolestarUI is older: reload first", 0) end
if InCombatLockdown() then out("in combat: nothing shown; run it after the fight") return end
if not ns.Enabled("actionbars") then out("the action bars module is off (/pui actionbars on)") return end

-- Each a button, left to right; `every`: what passes by itself, run again each round.
local STATES = {
	{ "casting", "casting (3 s), then the done flash" }, { "interrupted", "interrupted", every = true }, { "placing", "placing a ground spell" },
	{ "proc", "proc" }, { "attack", "auto-attack" }, { "ready", "cooldown ready", every = true }, { "equipped", "equipped" },
	{ "autoOn", "autocast on", with = "auto" }, { "new", "new action" }, { "find", "find on bar" }, { "locked", "locked" }, { "auto", "autocast available" },
}
local ROUND, CAST = 4, 3

-- The main bar's buttons that show, then the bottom left bar's when empty slots are hidden.
local buttons = {}
for _, name in ipairs({ "ActionButton", "MultiBarBottomLeftButton" }) do
	for i = 1, 12 do
		local b = rawget(_G, name .. i)
		if b and b:IsVisible() and #buttons < #STATES then buttons[#buttons + 1] = b end
	end
end

local function put(b, name, on, sec) return ns.ButtonLook.state(b, name, on, sec) end
local function clear()
	for i, b in ipairs(buttons) do
		put(b, STATES[i][1], false)
		if STATES[i].with then put(b, STATES[i].with, false) end
	end
	if buttons[1] then put(buttons[1], "success", false) end
	if ns.ShowAll(false) then return end
	ns.AfterCombat(function() ns.ShowAll(false) end, "live:states")
	out("combat: the HUD fade comes back after the fight")
end

-- As hud.lua: the body yields its waits and pictures to this loop, so an error in it still puts all back.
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
local function pause(sec)
	coroutine.yield("wait", sec)
	return not InCombatLockdown()
end

local ok, err = guarded(function()
	check(ns.ShowAll(true), "show-all refused")
	for i, b in ipairs(buttons) do
		local s = STATES[i]
		if s.with then put(b, s.with, true) end
		if not s.every and s[1] ~= "casting" then check(put(b, s[1], true), b:GetName() .. ": not in our look") end
		out(b:GetName() .. ": " .. s[2])
	end
	for i = #buttons + 1, #STATES do out("no button showing for: " .. STATES[i][2]) end
	if not buttons[1] then return end
	local taken
	for _ = 1, math.max(1, math.ceil(seconds / ROUND)) do
		put(buttons[1], "casting", true, CAST)
		if not pause(1.7) then return end
		for i, b in ipairs(buttons) do
			if STATES[i].every then put(b, STATES[i][1], false); put(b, STATES[i][1], true) end
		end
		if not pause(0.1) then return end
		if not taken then
			taken = true
			check(coroutine.yield("shot", "states", MainActionBar), "states: no picture")
		end
		if not pause(CAST - 1.8) then return end
		put(buttons[1], "casting", false)
		put(buttons[1], "success", true)
		if not pause(0.5) then return end
		put(buttons[1], "success", false)
		if not pause(ROUND - CAST - 0.5) then return end
	end
end)
clear()
if not ok then check(false, "states: " .. tostring(err)) end
out("put back")
