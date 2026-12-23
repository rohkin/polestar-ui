-- npm run live run tools/live/profile.lua [seconds] [combat] timeout=60: what each of Polestar: UI's own frames costs,
-- by the line that made it: its OnUpdate and OnEvent wrapped in a clock for some seconds (20), then put back.
-- combat: waits up to 25 s for a fight first. Not timed: hooks, Polestar.RegisterEvent handlers, protected frames.
local secs, fight = ...
if secs == "combat" then secs, fight = nil, secs end
secs = tonumber(secs) or 20
local t0 = GetTime()
while fight and not InCombatLockdown() and GetTime() - t0 < 25 do wait(0.2) end

local clock, stat, wrapped = debugprofilestop, {}, {}
local function source(f)
	local at = f:GetSourceLocation()
	return type(at) == "string" and not f:IsProtected() and at:match("PolestarUI/(.+)$")
end
local f = EnumerateFrames()
while f do
	local ok, at = pcall(source, f) -- a forbidden frame raises
	if ok and at then
		for _, s in ipairs({ "OnUpdate", "OnEvent" }) do
			local h = f:HasScript(s) and f:GetScript(s)
			if h then
				local r = stat[s .. " " .. at] or { calls = 0, ms = 0, max = 0 }
				stat[s .. " " .. at] = r
				local function timed(...)
					local a = clock()
					h(...)
					local d = clock() - a
					r.calls, r.ms, r.max = r.calls + 1, r.ms + d, math.max(r.max, d)
				end
				wrapped[#wrapped + 1] = { f, s, h, timed }
				f:SetScript(s, timed)
			end
		end
	end
	f = EnumerateFrames(f)
end
local began, from = InCombatLockdown(), GetTime()
wait(secs)
local took = GetTime() - from
for _, w in ipairs(wrapped) do
	if w[1]:GetScript(w[2]) == w[4] then w[1]:SetScript(w[2], w[3]) end -- else the module set another meanwhile
end

local list, sum = {}, 0
for k, r in pairs(stat) do
	sum = sum + r.ms
	if r.calls > 0 then list[#list + 1] = { k, r } end
end
table.sort(list, function(a, b) return a[2].ms > b[2].ms end)
out(("%d s, combat %s -> %s, %.0f fps, %d handlers: %.1f ms per second"):format(took, tostring(began), tostring(InCombatLockdown()), GetFramerate(), #wrapped, sum / took))
for i = 1, math.min(20, #list) do
	local r = list[i][2]
	out(("%7.3f ms/s %5.0f calls/s  avg %.4f  max %.3f  %s"):format(r.ms / took, r.calls / took, r.ms / r.calls, r.max, list[i][1]))
end
