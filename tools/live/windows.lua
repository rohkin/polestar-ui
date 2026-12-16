-- npm run live run tools/live/windows.lua [key|all] [deep] timeout=400: every window and page Polestar: UI opens on
-- its own (or only <key>'s), each as a picture cut to the window plus an audit of its text (cut off, outside the
-- window). deep: on each page also every widget's tooltip (its OnEnter run, each tooltip audited, the first
-- pictured), the page's filter dropdown and, once a window, its "..." menu, pictured and audited.
-- Windows that need an NPC, a target or loot are not opened here: open one in game, then shot() it.
local only, deep = ...
if only == "all" then only = nil end
if only == "deep" then only, deep = nil, "deep" end
local PLAN = {
	{ "character", { "PaperDollFrame", "ReputationFrame", "SkillsFrame", "PVPRankFrame", "TokenFrame", "StatisticsFrame" } },
	{ "spellbook", function()
		local t = {}
		for i = 1, C_SpellBook.GetNumSpellBookSkillLines() do
			local info = C_SpellBook.GetSpellBookSkillLineInfo(i)
			if info and not info.shouldHide then t[#t + 1] = "line" .. i end
		end
		local pet = C_SpellBook.HasPetSpells()
		if pet and pet > 0 then t[#t + 1] = "pet" end
		return t
	end },
	{ "talents", function()
		local t = { 1 }
		if GetNumSpecGroups and GetNumSpecGroups() > 1 then t[2] = 2 end
		return t
	end },
	{ "professions", { false } },
	{ "legacy", { "track", "challenges", "tree" } },
	{ "map", { { "map", function(m) m.Show() end }, { "quests", function(m) m.ToggleQuests() end } } },
	{ "social", { "friends", "allies", "requests", "ignored", "raid" } },
	{ "guild", { "roster", "benefits", "info", "news", "log" } },
	{ "macros", { "general", "character" } },
	{ "collections", { "mounts", "pets", "toys", "appearances" } },
	{ "groupfinder", { "listing", "browse", "who" } },
	{ "bags", { false } },
}

if not ns then error("PolestarUI is not loaded", 0) end
if InCombatLockdown() then error("in combat: windows do not open", 0) end

local function closeAll()
	for _, p in ipairs(PLAN) do
		local m = ns.modules[p[1]]
		if m and m.psFrame and m.psFrame:IsShown() then m.psFrame:Hide() end
	end
end

local tips, hovered, menus = 0, 0, {}
local function deeper(key, label, f)
	local h, t = probe(label, f)
	hovered, tips = hovered + h, tips + t
	menu(label, f, f.psFilter, "filter")
	if not menus[key] then menus[key] = true; menu(label, f, f.psMenu, "menu") end
end

local n = 0
for _, p in ipairs(PLAN) do
	local key, pages = p[1], p[2]
	local m = ns.modules[key]
	if only and only ~= key then -- not asked for
	elseif not m then out(key .. ": not loaded")
	elseif not ns.Enabled(key) or not m.psStarted then out(key .. ": off (/pui " .. key .. " on)")
	elseif m.host then out(key .. ": drawn by another addon here")
	else
		if type(pages) == "function" then pages = pages() end
		for _, pg in ipairs(pages) do
			if InCombatLockdown() then closeAll(); error("combat started at " .. key, 0) end
			closeAll()
			local label, open = key, m.Show
			if type(pg) == "table" then label = key .. "-" .. pg[1]; open = function() pg[2](m) end
			elseif pg ~= false then label = key .. "-" .. tostring(pg); open = function() m.Show(pg) end end
			local ok, err = pcall(open)
			wait(0.6)
			local f = m.psFrame
			if not ok then
				check(false, label .. ": " .. tostring(err))
			elseif f and f:IsShown() then
				check(shot(label, f), label .. ": no picture")
				audit(f, label)
				if deep then deeper(key, label, f) end
				n = n + 1
			else
				check(false, label .. ": did not open")
			end
		end
	end
end
closeAll()
out(n .. " windows shot" .. (deep and (", %d widgets hovered, %d tooltips"):format(hovered, tips) or ""))
