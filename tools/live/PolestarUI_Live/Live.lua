-- Polestar: UI Live (dev tool, not shipped; docs/live.md): the game's end of tools/live.js.
-- In: a command is Lua source in a file. Each PolestarUI_Live_NN addon is load on demand, so its file is read from
-- disk when it is loaded, not at login: a signal (the game window resized and put back, DISPLAY_SIZE_CHANGED, or
-- /puilive) loads the next one, once each per UI load. Boot.lua holds a command run once after a reload.
-- Out: an addon can write nothing to disk before a reload except a screenshot, so the answer is one: a grid of
-- 4 px cells, 3 bits a cell (red, green, blue each on or off), which the tool reads back, in a black band across
-- the top of the screen (8 rows at most, 32 px; the rest of the screen stays as it is). A picture taken for a
-- command carries the same header in 56 cells at the top-left corner.
-- Only reads and calls what the command asks for; nothing runs unless a fresh command (id, expiry) is waiting.

-- `npm run live upgrade` sends this file as a command: the running copy hands its state over and steps down.
local was = PolestarUILive and PolestarUILive.state or {}
local L = {}
PolestarUILive = L

local CELL = 4 -- physical pixels a cell
local MAGIC = { 7, 0, 7, 0, 1, 2, 4, 7 } -- white black white black red green blue white
local FRAME_BYTES = 30000 -- a screenshot's payload at most (80,000 cells)
local BAND = 8 -- rows a data frame's band is high at most (the header's and 7 of payload: 1,260 bytes at 1920 px)
local BAND_FRAMES = 8 -- a longer answer is drawn over the whole screen in fewer frames (one a second)
local P8 = { 1, 8, 64, 512, 4096, 32768, 262144, 2097152 }

local ev = CreateFrame("Frame")
local slot, seq, stream, boots, lastSecond = was.slot or 0, was.seq or 0, was.stream or 0, was.boots or 0, was.lastSecond or 0
local ran, log, busy, again, shotWait, res, ready = was.ran or {}, was.log or {}, false, false, nil, nil, was.slot ~= nil

local function secret(v) return issecretvalue and issecretvalue(v) end
local function text(v) if secret(v) then return "<secret>" end return tostring(v) end

-- Coroutines: a command waits (timers, screenshots) without callbacks. An error ends the task; done gets it.
local tasks = {}
local function step(co, ...)
	if coroutine.status(co) ~= "suspended" then return end
	local ok, err = coroutine.resume(co, ...)
	if coroutine.status(co) == "dead" then
		local done = tasks[co]
		tasks[co] = nil
		if done then done(ok, not ok and text(err) or nil, not ok and debugstack(co) or nil) end
	end
end
local function spawn(fn, done)
	local co = coroutine.create(fn)
	tasks[co] = done
	step(co)
end
local function sleep(sec)
	local co = coroutine.running()
	C_Timer.After(sec or 0, function() step(co) end)
	coroutine.yield()
end

-- JSON, secrets as "<secret>".
local ESC = { ['"'] = '\\"', ["\\"] = "\\\\", ["\n"] = "\\n", ["\r"] = "\\r", ["\t"] = "\\t" }
local function quote(s)
	return '"' .. s:gsub('[%c"\\]', function(c) return ESC[c] or ("\\u%04x"):format(c:byte()) end) .. '"'
end
local function json(v, depth)
	depth = depth or 0
	if secret(v) then return '"<secret>"' end
	local t = type(v)
	if t == "nil" then return "null" end
	if t == "boolean" then return tostring(v) end
	if t == "string" then return quote(v) end
	if t == "number" then
		if v ~= v or v == math.huge or v == -math.huge then return "null" end
		if v == math.floor(v) and math.abs(v) < 1e15 then return ("%d"):format(v) end
		return ("%.14g"):format(v)
	end
	if t ~= "table" then return quote("<" .. t .. ">") end
	if depth > 8 then return '"<deep>"' end
	local o, n = {}, #v
	if n > 0 or next(v) == nil then
		for i = 1, n do o[i] = json(v[i], depth + 1) end
		return "[" .. table.concat(o, ",") .. "]"
	end
	for k, x in pairs(v) do o[#o + 1] = quote(text(k)) .. ":" .. json(x, depth + 1) end
	table.sort(o)
	return "{" .. table.concat(o, ",") .. "}"
end

-- The grid: a frame of no parent whose unit is one physical pixel, over everything.
local matrix, back, cells = nil, nil, {}
local function grid()
	local w, h = GetPhysicalScreenSize()
	if not matrix then
		matrix = CreateFrame("Frame")
		matrix:SetFrameStrata("TOOLTIP")
		matrix:SetFrameLevel(9000)
		matrix:Hide()
		back = matrix:CreateTexture(nil, "BACKGROUND")
		back:SetColorTexture(0, 0, 0, 1)
	end
	matrix:SetScale(768 / h)
	matrix:ClearAllPoints()
	matrix:SetPoint("TOPLEFT", WorldFrame, "TOPLEFT")
	matrix:SetSize(w, h)
	return math.floor(w / CELL), math.floor(h / CELL)
end

-- values[1..n]: 0..7, row by row from the top-left; rows: a data frame, over a black band that many rows high
-- across the top; nil: a picture's header strip, as long as its cells.
local function paint(values, n, rows)
	local c = grid()
	for i = 1, n do
		local t = cells[i]
		if not t then
			t = matrix:CreateTexture(nil, "ARTWORK")
			t:SetSize(CELL, CELL)
			if t.SetSnapToPixelGrid then t:SetSnapToPixelGrid(false); t:SetTexelSnappingBias(0) end
			cells[i] = t
		end
		if t.cols ~= c then
			t.cols = c
			t:ClearAllPoints()
			t:SetPoint("TOPLEFT", matrix, "TOPLEFT", ((i - 1) % c) * CELL, -math.floor((i - 1) / c) * CELL)
		end
		local v = values[i]
		t:SetColorTexture(v % 2, math.floor(v / 2) % 2, math.floor(v / 4), 1)
		t:Show()
	end
	for i = n + 1, #cells do cells[i]:Hide() end
	back:ClearAllPoints()
	back:SetPoint("TOPLEFT", matrix, "TOPLEFT")
	if rows then back:SetSize(c * CELL, rows * CELL) else back:SetSize(n * CELL, CELL) end
	matrix:Show()
end

-- Appends bytes as cells, 3 bytes to 8 cells (the last group padded with zero bytes).
local function pack(values, n, bytes)
	for i = 1, #bytes, 3 do
		local a, b, c = bytes:byte(i, i + 2)
		local x = a * 65536 + (b or 0) * 256 + (c or 0)
		for k = 8, 1, -1 do
			n = n + 1
			values[n] = math.floor(x / P8[k]) % 8
		end
	end
	return n
end

local function adler(s)
	local a, b = 1, 0
	for i = 1, #s do
		a = (a + s:byte(i)) % 65521
		b = (b + a) % 65521
	end
	return b * 65536 + a
end

local function u16(x) return string.char(math.floor(x / 256) % 256, x % 256) end
local function u32(x) return u16(math.floor(x / 65536)) .. u16(x % 65536) end

-- Magic, then 18 bytes: version, kind (1 data, 2 picture), flags (1: deflated), columns, stream or picture
-- number, frame, frames, payload length (3), its Adler-32, the UI load's number.
local function header(kind, flags, cols, number, frame, frames, payload)
	local values, n = {}, #MAGIC
	for i = 1, n do values[i] = MAGIC[i] end
	local len = #payload
	n = pack(values, n, string.char(1, kind, flags) .. u16(cols) .. u16(number % 65536) .. string.char(frame, frames)
		.. string.char(math.floor(len / 65536) % 256) .. u16(len % 65536) .. u32(adler(payload)) .. u16(boots % 65536))
	return values, n
end

-- One screenshot, started as a second starts (the file is named by its second: never two in one). Yields until
-- the client says it is written; false when it failed or said nothing for 5 s.
local function snap()
	local t0 = time()
	repeat sleep(0.05) until time() ~= t0 and time() > lastSecond
	lastSecond = time()
	local co, mine = coroutine.running(), {} -- mine: this wait and no later one of the same command
	shotWait = { co = co, mine = mine }
	local old = GetCVar("screenshotFormat")
	if old ~= "png" then pcall(SetCVar, "screenshotFormat", "png") end
	Screenshot()
	C_Timer.After(5, function() if shotWait and shotWait.mine == mine then shotWait = nil; step(co, false) end end)
	local ok = coroutine.yield()
	if old and old ~= "png" then pcall(SetCVar, "screenshotFormat", old) end
	return ok
end

-- A string out, in as many data frames as it takes: each a band across the top of the screen, as high as its
-- cells need (BAND rows at most), the header's row first. An answer that would take more than BAND_FRAMES bands
-- (about 10 KB deflated at 1920x1080) is drawn over the whole screen instead, as before (30,000 bytes a frame).
-- The tool reads the cells row by row either way: it needs no band height.
local function send(body)
	local flags = 0
	if C_EncodingUtil and C_EncodingUtil.CompressString then
		local ok, z = pcall(C_EncodingUtil.CompressString, body)
		if ok and type(z) == "string" and #z < #body then body, flags = z, 1 end
	end
	local cols, rows = grid()
	local cap = math.floor((math.min(BAND, rows) - 1) * cols / 8) * 3
	if math.ceil(#body / cap) > BAND_FRAMES then cap = math.min(FRAME_BYTES, math.floor((rows - 1) * cols / 8) * 3) end
	local frames = math.max(1, math.ceil(#body / cap))
	stream = stream + 1
	for f = 1, frames do
		local part = body:sub((f - 1) * cap + 1, f * cap)
		local values, n = header(1, flags, cols, stream, f - 1, frames, part)
		for i = n + 1, cols do values[i] = 0 end
		n = pack(values, cols, part)
		for try = 1, 3 do
			paint(values, n, math.ceil(n / cols))
			if snap() then break end
		end
	end
	matrix:Hide()
end

-- A frame's box in physical pixels from the top-left, nil when it has none.
local function box(f)
	local ok, l, b, w, h = pcall(f.GetRect, f)
	if not ok or not l or secret(l) or secret(w) then return end
	local _, ph = GetPhysicalScreenSize()
	local k = f:GetEffectiveScale() * ph / 768
	return math.floor(l * k + 0.5), math.floor(ph - (b + h) * k + 0.5), math.floor(w * k + 0.5), math.floor(h * k + 0.5)
end

-- What a command sees besides the globals. Its own globals stay in its environment; keep lasts the UI load.
local lib = { keep = was.keep or {} }
lib.wait = sleep
lib.json = json
lib.box = box
L.lib = lib -- a command can add to it: PolestarUILive.lib.name = fn

function lib.out(...)
	local t = {}
	for i = 1, select("#", ...) do t[i] = text((select(i, ...))) end
	res.out[#res.out + 1] = table.concat(t, " ")
end
lib.print = lib.out

function lib.check(ok, msg)
	if not ok then res.checks[#res.checks + 1] = text(msg or "check failed") end
	return ok
end

-- The box round a window, its shown docked flyouts (ns.DockFlyout) and any other frame given.
local function around(f, ...)
	local x0, y0, x1, y1
	local function add(g)
		local x, y, w, h = box(g)
		if not x then return end
		x0, y0 = math.min(x0 or x, x), math.min(y0 or y, y)
		x1, y1 = math.max(x1 or x + w, x + w), math.max(y1 or y + h, y + h)
	end
	add(f)
	for _, fly in ipairs(f.psFlyouts or {}) do if fly:IsShown() then add(fly) end end
	for i = 1, select("#", ...) do add((select(i, ...))) end
	if x0 then return x0, y0, x1 - x0, y1 - y0 end
end

-- shot(label, frame?, ...): a picture of the screen as it is; the tool cuts it to the frame's box (with its
-- docked flyouts and the other frames given). A screenshot the client fails is taken again, three times at most.
function lib.shot(label, f, ...)
	local s = { label = text(label) }
	if f then s.x, s.y, s.w, s.h = around(f, ...) end
	for try = 1, 3 do
		seq = seq + 1
		s.seq, s.tries = seq, try
		paint(header(2, 0, 0, seq, 0, 1, ""))
		s.ok = snap()
		matrix:Hide()
		if s.ok then break end
	end
	res.shots[#res.shots + 1] = s
	return s.ok
end

local function name(r)
	local ok, v = pcall(r.GetDebugName, r)
	v = ok and type(v) == "string" and not secret(v) and v or "?"
	return #v > 70 and "..." .. v:sub(-67) or v
end

-- tree(frame, depth?): the visible regions under a frame, one line each: kind, name, box in pixels, and a
-- font string's text (TRUNCATED when it does not fit), a texture's atlas or file.
function lib.tree(root, depth)
	local lines = {}
	local function line(r, d)
		local kind = r:GetObjectType()
		local x, y, w, h = box(r)
		local s = ("%s%s %s %s,%s %sx%s"):format(("  "):rep(d), kind, name(r), text(x), text(y), text(w), text(h))
		if kind == "FontString" then
			local ok, t = pcall(r.GetText, r)
			if ok and t and not secret(t) then s = s .. " " .. quote(#t > 60 and t:sub(1, 57) .. "..." or t) end
			local ok2, cut = pcall(r.IsTruncated, r)
			if ok2 and cut and not secret(cut) then s = s .. " TRUNCATED" end
		elseif kind == "Texture" then
			local a = r:GetAtlas()
			local ok, file = pcall(r.GetTexture, r)
			s = s .. " " .. text(a or (ok and file) or "-")
		end
		lines[#lines + 1] = s
	end
	local function walk(f, d)
		if #lines > 600 or not f:IsVisible() then return end
		line(f, d)
		for _, r in ipairs({ f:GetRegions() }) do
			if r:IsVisible() then line(r, d + 1) end
		end
		if d < (depth or 6) then
			for _, c in ipairs({ f:GetChildren() }) do
				if not (c.IsForbidden and c:IsForbidden()) then walk(c, d + 1) end
			end
		end
	end
	walk(root, 0)
	return table.concat(lines, "\n")
end

-- audit(frame, tag?, slack?): text by the numbers. Text that can be seen (not scrolled or clipped out of sight)
-- and lies outside the window and its docked flyouts by more than `slack` pixels (2) is a failed check; text that
-- does not fit its width (ends in an ellipsis) is a note, since some is meant to. `tag` leads each line. Returns
-- the failed checks' count.
function lib.audit(root, tag, slack)
	slack = slack or 2
	local lead, n, seen, bounds = tag and tag .. ": " or "", 0, 0, {}
	local function bound(f)
		local x, y, w, h = box(f)
		if x then bounds[#bounds + 1] = { x - slack, y - slack, x + w + slack, y + h + slack } end
	end
	bound(root)
	for _, fly in ipairs(root.psFlyouts or {}) do if fly:IsShown() then bound(fly) end end
	local function look(r, cut)
		if r:GetObjectType() ~= "FontString" then return end
		local x, y, w, h = box(r)
		if not x or w <= 0 or h <= 0 then return end
		local x0, y0, x1, y1 = x, y, x + w, y + h
		if cut then
			x0, y0, x1, y1 = math.max(x0, cut[1]), math.max(y0, cut[2]), math.min(x1, cut[3]), math.min(y1, cut[4])
			if x1 <= x0 or y1 <= y0 then return end -- out of sight
		end
		seen = seen + 1
		local ok, short = pcall(r.IsTruncated, r)
		if ok and short and not secret(short) and #res.notes < 80 then
			local ok2, t = pcall(r.GetText, r)
			res.notes[#res.notes + 1] = lead .. "text cut" .. (ok2 and t and not secret(t) and " " .. quote(t:sub(1, 40)) or "") .. ": " .. name(r)
		end
		for _, b in ipairs(bounds) do
			if x0 >= b[1] and y0 >= b[2] and x1 <= b[3] and y1 <= b[4] then return end
		end
		local b = bounds[1]
		if not b then return end
		n = n + 1
		res.checks[#res.checks + 1] = ("%stext outside the window by %d,%d,%d,%d (left, top, right, bottom): %s"):format(lead,
			math.max(0, b[1] - x0), math.max(0, b[2] - y0), math.max(0, x1 - b[3]), math.max(0, y1 - b[4]), name(r))
	end
	local function walk(f, cut)
		if n > 40 or not f:IsVisible() or (f.IsForbidden and f:IsForbidden()) then return end
		if f ~= root and (f:GetObjectType() == "ScrollFrame" or (f.DoesClipChildren and f:DoesClipChildren())) then
			local x, y, w, h = box(f)
			if x then
				cut = cut and { math.max(cut[1], x), math.max(cut[2], y), math.min(cut[3], x + w), math.min(cut[4], y + h) } or { x, y, x + w, y + h }
			end
		end
		for _, r in ipairs({ f:GetRegions() }) do
			local a = r:GetAlpha() -- secret on some regions after a fight: counts as seen
			if r:IsVisible() and (secret(a) or a > 0) then look(r, cut) end
		end
		for _, c in ipairs({ f:GetChildren() }) do walk(c, cut) end
	end
	walk(root)
	return n, seen
end

-- Visible widgets under a frame that answer the mouse (protected ones are the game's to hover).
local function hoverables(root, list)
	for _, c in ipairs({ root:GetChildren() }) do
		if c:IsVisible() and not (c.IsForbidden and c:IsForbidden()) then
			if c:GetScript("OnEnter") and c:IsMouseEnabled() and not c:IsProtected() then list[#list + 1] = c end
			hoverables(c, list)
		end
	end
	return list
end

-- menu(label, frame, button, what): the button's own OnClick; the Polestar menu it opens pictured with the frame
-- and audited, then shut. -> shown
function lib.menu(label, f, button, what)
	if type(button) ~= "table" or not (button.IsVisible and button:IsVisible() and button:GetScript("OnClick")) then return false end
	local ok, err = pcall(button:GetScript("OnClick"), button, "LeftButton")
	sleep(0.3)
	local menu = PolestarMenu
	if not ok then
		lib.check(false, label .. ": the " .. what .. " button raised: " .. text(err))
	elseif menu and menu:IsShown() then
		lib.check(lib.shot(label .. "-" .. what, f, menu), label .. "-" .. what .. ": no picture")
		lib.audit(menu, label .. " " .. what)
		menu:Hide()
		return true
	end
	return false
end

-- probe(label, frame): every widget's OnEnter run in turn (a hover without the mouse); each tooltip it shows
-- audited, the first pictured with the frame; an OnEnter that raises fails. -> hovered, tooltips
function lib.probe(label, f)
	local hovered, tips, pictured = 0, 0, false
	for _, c in ipairs(hoverables(f, {})) do
		GameTooltip:Hide()
		hovered = hovered + 1
		local ok, err = pcall(c:GetScript("OnEnter"), c)
		if not ok then lib.check(false, label .. ": OnEnter raised on " .. name(c) .. ": " .. text(err)) end
		if GameTooltip:IsShown() then
			tips = tips + 1
			lib.audit(GameTooltip, label .. " tooltip")
			if not pictured then
				pictured = true
				sleep(0.1)
				lib.check(lib.shot(label .. "-tooltip", f, GameTooltip), label .. "-tooltip: no picture")
			end
		end
		local leave = c:GetScript("OnLeave")
		if leave then pcall(leave, c) end
	end
	GameTooltip:Hide()
	return hovered, tips
end

local function note(kind, msg)
	log[#log + 1] = { t = time(), kind = kind, msg = msg }
	if #log > 200 then table.remove(log, 1) end
end

-- Runs one command, then sends its report.
local function run(cmd, from)
	busy = true
	ran[cmd.id] = true
	res = { id = cmd.id, from = from, slot = slot, boot = boots, out = {}, shots = {}, checks = {}, notes = {}, t = time() }
	local first = #log + 1
	local env = setmetatable({}, { __index = function(_, k)
		local v = lib[k]
		if v ~= nil then return v end
		if k == "ns" then return PolestarUI end
		return _G[k]
	end })
	spawn(function()
		local fn, err = loadstring(cmd.src, "=command")
		if not fn then error("syntax: " .. text(err), 0) end
		setfenv(fn, env)
		local r = { fn(unpack(cmd.args or {})) }
		for i = 1, #r do lib.out(type(r[i]) == "table" and json(r[i]) or r[i]) end
	end, function(ok, err, stack)
		if matrix then matrix:Hide() end
		local r = res
		r.ok, r.err, r.stack = ok, err, stack and stack:sub(1, 1500) or nil
		r.errors = {}
		for i = first, #log do r.errors[#r.errors + 1] = log[i] end
		r.earlier = first - 1 -- client errors and blocked actions logged before this command, this UI load
		r.combat = InCombatLockdown() and true or false
		r.grabber = BugGrabber and true or false
		local w, h = GetPhysicalScreenSize()
		r.screen = { w, h, UIParent:GetEffectiveScale() }
		local left = 0
		while C_AddOns.DoesAddOnExist(("PolestarUI_Live_%02d"):format(slot + left + 1)) do left = left + 1 end
		r.left = left
		spawn(function()
			local good, body = pcall(json, r)
			send(good and body or json({ id = r.id, ok = false, err = "the report could not be written: " .. text(body) }))
		end, function()
			busy = false
			local src = L.upgrade
			if src then
				-- The report is out: the new copy takes the events, the counters and what commands kept.
				L.upgrade = nil
				local fn, err = loadstring(src, "=Live.lua")
				if not fn then return print("|cff88ccffPUI live|r: the upgrade does not compile: " .. text(err)) end
				ev:UnregisterAllEvents()
				if EventRegistry then EventRegistry:UnregisterCallback("BugGrabber.BugGrabbed", ev) end
				L.state = { slot = slot, seq = seq, stream = stream, boots = boots, lastSecond = lastSecond, ran = ran, log = log, keep = lib.keep }
				local ok, why = pcall(fn)
				if not ok then print("|cff88ccffPUI live|r: the upgrade failed, /reload: " .. text(why)) end
				return
			end
			if again then again = false; L.Pull("queued") end
		end)
	end)
end

local function fresh(cmd)
	return type(cmd) == "table" and type(cmd.id) == "string" and type(cmd.src) == "string" and not ran[cmd.id]
		and type(cmd.expires) == "number" and cmd.expires >= time()
end

-- A slot's file calls this as it loads.
function L.Exec(cmd) L.incoming = cmd end

-- Loads the next slot and runs its command when it is a fresh one.
function L.Pull(why)
	if busy then again = true; return end
	local name = ("PolestarUI_Live_%02d"):format(slot + 1)
	if not C_AddOns.DoesAddOnExist(name) then
		print("|cff88ccffPUI live|r: no command slot left this UI load; /reload gives them back.")
		return
	end
	slot = slot + 1
	L.incoming = nil
	local ok, reason = C_AddOns.LoadAddOn(name)
	if not ok and reason == "DISABLED" then
		C_AddOns.EnableAddOn(name)
		ok, reason = C_AddOns.LoadAddOn(name)
	end
	local cmd = L.incoming
	L.incoming = nil
	if not ok then return print("|cff88ccffPUI live|r: " .. name .. " did not load: " .. text(reason)) end
	if fresh(cmd) then run(cmd, why) end
end

local resize
ev:SetScript("OnEvent", function(_, event, a, b)
	if event == "SCREENSHOT_SUCCEEDED" or event == "SCREENSHOT_FAILED" then
		local w = shotWait
		if w then shotWait = nil; step(w.co, event == "SCREENSHOT_SUCCEEDED") end
	elseif event == "DISPLAY_SIZE_CHANGED" then
		-- The tool's signal is two changes (smaller, then back): one pull, half a second after the last.
		-- The client sends some of its own as the UI loads: not before the world is entered.
		if not ready then return end
		if resize then resize:Cancel() end
		resize = C_Timer.NewTimer(0.5, function() resize = nil; L.Pull("resize") end)
	elseif event == "PLAYER_ENTERING_WORLD" then
		if not (a or b) then return end -- a login or a reload, not a zone change
		PolestarUILiveDB = PolestarUILiveDB or {}
		boots = (PolestarUILiveDB.boots or 0) + 1
		PolestarUILiveDB.boots = boots
		C_Timer.After(2, function() ready = true end)
		-- Once per id, also across reloads (a queued boot command waits days: `boot ... later`).
		local cmd = PolestarUILiveBoot
		local function due() return fresh(cmd) and PolestarUILiveDB.bootRan ~= cmd.id end
		if due() then
			C_Timer.After(3, function()
				if not busy and due() then PolestarUILiveDB.bootRan = cmd.id; run(cmd, "boot") end
			end)
		end
	elseif event == "ADDON_ACTION_BLOCKED" or event == "ADDON_ACTION_FORBIDDEN" then
		note(event == "ADDON_ACTION_BLOCKED" and "blocked" or "forbidden", text(a) .. " " .. text(b))
	elseif event == "LUA_WARNING" then
		note("warning", text(b or a))
	end
end)
for _, e in ipairs({ "SCREENSHOT_SUCCEEDED", "SCREENSHOT_FAILED", "DISPLAY_SIZE_CHANGED", "PLAYER_ENTERING_WORLD", "ADDON_ACTION_BLOCKED",
	"ADDON_ACTION_FORBIDDEN", "LUA_WARNING" }) do
	pcall(ev.RegisterEvent, ev, e)
end

-- Errors as BugGrabber takes them, with the top of the stack.
if EventRegistry and BugGrabber and BugGrabber.GetErrorByID then
	EventRegistry:RegisterCallback("BugGrabber.BugGrabbed", function(_, id)
		local ok, e = pcall(BugGrabber.GetErrorByID, BugGrabber, id)
		if ok and type(e) == "table" then
			note("error", text(e.message):sub(1, 300) .. "\n" .. text(e.stack):sub(1, 500))
		else
			note("error", "?")
		end
	end, ev)
end

-- The reload button: shown by the tool (L.NeedReload, from `live boot` and `live remind`) when a check waits
-- for a reload, hidden after it (a reload starts with it hidden). A click is the player's own: ReloadUI on a
-- hardware click, as a macro's /reload; the addon never reloads by itself. Dragged anywhere; its place kept
-- (PolestarUILiveDB.reloadAt). Right-click hides it. The frame is reused by an upgraded copy (its global name).
local function reloadButton()
	local b = _G.PolestarUILiveReload
	if b then return b end
	b = CreateFrame("Button", "PolestarUILiveReload", UIParent, "UIPanelButtonTemplate")
	b:SetSize(190, 30)
	b:SetFrameStrata("DIALOG")
	b:SetText("Reload for Claude")
	b:SetMovable(true)
	b:SetClampedToScreen(true)
	b:RegisterForDrag("LeftButton")
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	b.Note = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	b.Note:SetPoint("TOP", b, "BOTTOM", 0, -3)
	b.Note:SetWidth(260)
	-- A slow pulse, so it is seen.
	b.Glow = b:CreateAnimationGroup()
	b.Glow:SetLooping("BOUNCE")
	local a = b.Glow:CreateAnimation("Alpha")
	a:SetFromAlpha(1)
	a:SetToAlpha(0.55)
	a:SetDuration(0.8)
	b:SetScript("OnDragStart", function(self) self:StartMoving() end)
	b:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		local point, _, rel, x, y = self:GetPoint(1)
		PolestarUILiveDB = PolestarUILiveDB or {}
		PolestarUILiveDB.reloadAt = { point, rel, x, y }
	end)
	b:SetScript("OnClick", function(self, button)
		if button == "RightButton" then self:Hide() return end
		ReloadUI()
	end)
	b:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
		GameTooltip:SetText("Claude waits for a reload")
		GameTooltip:AddLine("Click: reload the UI, then the waiting check runs. Drag: move. Right-click: hide.", 1, 1, 1, true)
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	b:Hide()
	return b
end

-- Show the reload button with `why` under it (or hide it: why == false).
function L.NeedReload(why)
	local b = reloadButton()
	if why == false then b.Glow:Stop(); b:Hide() return end
	b:ClearAllPoints()
	local at = PolestarUILiveDB and PolestarUILiveDB.reloadAt
	if at then b:SetPoint(at[1], UIParent, at[2], at[3], at[4]) else b:SetPoint("TOP", UIParent, "TOP", 0, -120) end
	b.Note:SetText(text(why or "A check waits for a reload."))
	b:Show()
	b.Glow:Play()
end

SLASH_POLESTARUILIVE1 = "/puilive"
SlashCmdList.POLESTARUILIVE = function() L.Pull("slash") end
