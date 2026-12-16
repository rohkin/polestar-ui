-- live_harness.lua <Live.lua> <slots dir> <shots dir> <slots>: runs tools/live/PolestarUI_Live/Live.lua under a
-- stand-in for the few client calls it makes, loads each slot on a resize signal, and writes every Screenshot() as
-- a PPM of a 640x360 screen (a blue "world", the grid's textures over it) named by its second.
local LIVE, SLOTS, SHOTS, COUNT = arg[1], arg[2], arg[3], tonumber(arg[4])
local W, H = 640, 360
local now, timers, handlers = 1000000000.4, {}, {}

time = function() return math.floor(now) end
C_Timer = {}
function C_Timer.After(sec, fn) timers[#timers + 1] = { at = now + sec, fn = fn } end
function C_Timer.NewTimer(sec, fn)
	local t = { at = now + sec, fn = fn }
	function t:Cancel() self.dead = true end
	timers[#timers + 1] = t
	return t
end

local function region(kind)
	local r = { kind = kind, shown = true }
	function r:GetObjectType() return kind end
	function r:Show() self.shown = true end
	function r:Hide() self.shown = false end
	function r:IsVisible() return self.shown end
	function r:SetSize(w, h) self.w, self.h = w, h end
	function r:ClearAllPoints() self.x, self.y, self.all = nil, nil, nil end
	function r:SetPoint(_, _, _, x, y) self.x, self.y = x or 0, -(y or 0) end
	function r:SetAllPoints() self.all = true end
	function r:SetColorTexture(R, G, B) self.rgb = { R * 255, G * 255, B * 255 } end
	function r:SetSnapToPixelGrid() end
	function r:SetTexelSnappingBias() end
	return r
end

function CreateFrame()
	local f = region("Frame")
	f.textures = {}
	function f:SetFrameStrata() end
	function f:SetFrameLevel() end
	function f:SetScale(s) self.scale = s end
	function f:CreateTexture()
		local t = region("Texture")
		self.textures[#self.textures + 1] = t
		return t
	end
	function f:SetScript(_, fn) handlers[#handlers + 1] = { f, fn } end
	function f:RegisterEvent() end
	function f:UnregisterAllEvents() self.deaf = true end
	return f
end

local frames = {}
do
	local make = CreateFrame
	CreateFrame = function(...) local f = make(...); frames[#frames + 1] = f; return f end
end

local function fire(event, ...)
	for _, h in ipairs(handlers) do
		if not h[1].deaf then h[2](nil, event, ...) end
	end
end

WorldFrame, UIParent = {}, { GetEffectiveScale = function() return 0.711 end }
GameTooltip = { Hide = function() end, IsShown = function() return false end }
SlashCmdList = {}
function GetPhysicalScreenSize() return W, H end
function InCombatLockdown() return false end
function debugstack(co) return debug.traceback(co) end
local cvar = { screenshotFormat = "jpg" }
function GetCVar(k) return cvar[k] end
function SetCVar(k, v) cvar[k] = v end

C_AddOns = {}
function C_AddOns.DoesAddOnExist(name) return (tonumber(name:match("_(%d+)$")) or 99) <= COUNT end
function C_AddOns.LoadAddOn(name) dofile(SLOTS .. "/" .. name .. "/Slot.lua"); return true end

local taken = {}
function Screenshot()
	assert(cvar.screenshotFormat == "png", "a screenshot not taken as png")
	local stamp = time()
	assert(not taken[stamp], "two screenshots in one second")
	taken[stamp] = true
	local px = {}
	for i = 1, W * H do px[i] = "\30\60\90" end
	for _, f in ipairs(frames) do
		if f.shown and f.scale then
			assert(math.abs(f.scale - 768 / H) < 1e-9, "the grid is not on the pixel scale")
			for _, t in ipairs(f.textures) do
				if t.shown and t.rgb then
					local x, y, w, h = t.x or 0, t.y or 0, t.w, t.h
					if t.all then x, y, w, h = 0, 0, W, H end
					local c = string.char(t.rgb[1], t.rgb[2], t.rgb[3])
					for yy = y, math.min(H, y + h) - 1 do
						for xx = x, math.min(W, x + w) - 1 do px[yy * W + xx + 1] = c end
					end
				end
			end
		end
	end
	local out = assert(io.open(("%s/WoWScrnShot_010126_%06d.ppm"):format(SHOTS, stamp % 1000000), "wb"))
	out:write(("P6\n%d %d\n255\n"):format(W, H), table.concat(px))
	out:close()
	C_Timer.After(0.9, function() fire("SCREENSHOT_SUCCEEDED") end) -- as measured in the client
end

function HarnessSource()
	local f = assert(io.open(LIVE, "rb"))
	local s = f:read("*a")
	f:close()
	return s
end

-- A frame a command can point shot() and audit() at: 200x100 units, 40,60 from the bottom-left, two units a pixel.
function HarnessFrame()
	local f = region("Frame")
	function f:GetRect() return 40, 60, 200, 100 end
	function f:GetEffectiveScale() return 0.5 * 768 / H end
	function f:GetDebugName() return "HarnessFrame" end
	function f:IsForbidden() return false end
	function f:GetAlpha() return 1 end
	function f:GetChildren() end
	function f:IsVisible() return true end
	function f:GetRegions()
		local s = region("FontString")
		function s:GetRect() return 40, 60, 500, 20 end
		function s:GetEffectiveScale() return 0.5 * 768 / H end
		function s:GetDebugName() return "HarnessFrame.Title" end
		function s:GetAlpha() return 1 end
		function s:GetText() return "A title that does not fit" end
		function s:IsTruncated() return true end
		return s
	end
	return f
end

local function advance(sec)
	local stop = now + sec
	while now < stop do
		now = now + 0.05
		local due = timers
		timers = {}
		for _, t in ipairs(due) do
			if t.dead then -- cancelled
			elseif t.at <= now then t.fn()
			else timers[#timers + 1] = t end
		end
	end
end

dofile(LIVE)
fire("PLAYER_ENTERING_WORLD", false, true)
fire("DISPLAY_SIZE_CHANGED") -- the client's own while the UI loads: no slot is spent on it
advance(3)
for _ = 1, COUNT do
	fire("DISPLAY_SIZE_CHANGED")
	advance(0.3)
	fire("DISPLAY_SIZE_CHANGED")
	advance(30)
end
-- A signal with every slot used: one chat line, nothing else.
local printed
print = function(s) printed = s end
fire("DISPLAY_SIZE_CHANGED")
advance(2)
assert(printed and printed:find("no command slot left"), "no line when the slots ran out")
