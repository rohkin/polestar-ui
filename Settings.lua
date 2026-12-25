-- Polestar: UI's page in Polestar's settings (Polestar.RegisterOptions;
-- docs/settings.md). Every control keeps its state in our own saved data
-- (PolestarUIDB, PolestarUICharDB) through get/set, never in PolestarDB:
-- the page only reads and writes it, as /pui and the windows' menus do.
-- A reset (the page's or a section's) calls set(nil): our default again.

local ADDON, ns = ...
if ns.tooOld then return end

local PAGE, KEY = "Polestar: UI", "polestarui"
local WINDOWS, HUD, ICONS, LAYOUT = "Windows", "HUD", "Icons", "Layout"
-- The elements with a tab of their own (their options and their own look,
-- ns.HUD's CHAT, METER and UNITS): module key (its hudLook group too), tab,
-- what the look's help calls them. None has a band or rim row: the chat's and
-- the meter's heads are the guide window's plain row, and the unit frames lost
-- their stars and rim (the B1 look, 2026-12-19).
local ELEMENTS = {
	{ "unitframes", "Unit frames", "unit frames" },
	{ "chat", "Chat", "chat windows" }, -- no band or rim: its head is the guide window's plain row
	{ "damagemeter", "Damage meter", "damage meter's windows" }, -- no band or rim: its head is the guide window's plain row
}
local OWN_TAB = {}
for _, e in ipairs(ELEMENTS) do OWN_TAB[e[1]] = e[2] end

-- Each module's name on the page (and in the clash prompt, Core/Modules.lua); one missing here shows its /pui key.
local LABELS = {
	character = "Character", spellbook = "Spellbook", talents = "Talents", professions = "Professions",
	crafting = "Crafting", legacy = "Legacy", map = "World map and quest log", bank = "Bank", mail = "Mail",
	gossip = "Gossip", merchant = "Merchant", trainer = "Trainer", questdialog = "Quest dialog", loot = "Loot",
	social = "Social", auction = "Auction house", guild = "Guild", macros = "Macros", inspect = "Inspect",
	collections = "Collections", groupfinder = "Group finder", bags = "Bags", baganator = "Baganator skin",
	unitframes = "Unit frames", minimap = "Minimap", actionbars = "Action bars", bagbar = "Bag bar", micromenu = "Micro menu", auras = "Buffs and debuffs",
	castbars = "Cast bars", statusbars = "Experience and reputation bars", cooldowns = "Cooldown viewer", resource = "Personal resource display",
	nameplates = "Nameplates", damagemeter = "Damage meter", tooltips = "Tooltips", chat = "Chat",
	lootfeed = "Loot feed",
}
ns.LABELS = LABELS

-- A module with no window of its own (a noun of its own, as "unit frames")
-- is the HUD's; the Baganator skin dresses a window.
local function tabOf(key)
	local m = ns.modules[key]
	return m and m.noun and key ~= "baganator" and HUD or WINDOWS
end
ns.ModuleTab = tabOf

-- The default with no saved choice (ns.Enabled's), read without changing it.
local function default(key)
	local was = PolestarUIDB.modules[key]
	PolestarUIDB.modules[key] = nil
	local on = ns.Enabled(key)
	PolestarUIDB.modules[key] = was
	return on
end

-- As /pui <key> on|off (ns.Switch: refused in combat); nil: back to no saved choice.
-- `quiet`: no chat line (the setup page, Setup.lua).
local function setModule(key, v, quiet)
	if v == nil then
		local on = default(key)
		if ns.Enabled(key) ~= on then ns.Switch(key, on, quiet) end
		if ns.Enabled(key) == on then PolestarUIDB.modules[key] = nil end
	elseif v ~= ns.Enabled(key) then
		ns.Switch(key, v, quiet)
	end
end
ns.SetModule = setModule

-- A bags option (PolestarUIDB.bags) kept and drawn; nil: its default, read off
-- a table ns.BagsDB fills afresh (it fills the saved one only once).
local function bagSet(k, v)
	local db = ns.BagsDB()
	if v == nil then
		PolestarUIDB.bags = nil
		v = ns.BagsDB()[k]
		PolestarUIDB.bags = db
	end
	db[k] = v
	ns.BagsRefresh()
end

local function blockedNote(by) return "Off while " .. by .. " is loaded: its own bags and bank take its place." end

-- A module switch's help (here and on the setup page, Setup.lua).
function ns.ModuleHelp(key)
	local m = ns.modules[key]
	-- ns.Enabled: blocked beside another addon (Addons/Bagnon.lua), off and greyed.
	if m.blockedBy then return blockedNote(m.blockedBy) end
	local what = m.noun and ("the game's " .. m.noun) or "the game's own window"
	return m.help or ("On: Polestar's. Off: " .. what .. (m.reloadOff and ", after /reload." or ".") .. " Not in combat.")
end

local function moduleToggle(key)
	local m = ns.modules[key]
	return { kind = "toggle", label = LABELS[key] or key, search = "/pui " .. key, help = ns.ModuleHelp(key),
		disabled = m.blockedBy and function() return true end or nil,
		get = function() return ns.Enabled(key) end, set = function(v) setModule(key, v) end }
end

-- Unit frames: their options in PolestarUIDB.unitframes, read and applied live by the module.
local function uf() return ns.modules.unitframes end
local function ufGet(k) return uf().Option(k) end
local function ufSet(k, v) return uf().SetOption(k, v) end
local function ufToggle(k, label, help)
	return { kind = "toggle", label = label, help = help, search = "unit frames",
		get = function() return ufGet(k) end, set = function(v) ufSet(k, v) end }
end

-- The nameplates' cast bar: PolestarUIDB.nameplates through the module's Option/SetOption (live).
local function plateCast()
	local function get(k) return function() return ns.modules.nameplates.Option(k) end end
	local function set(k) return function(v) ns.modules.nameplates.SetOption(k, v) end end
	return {
		{ kind = "toggle", label = "Cast bar icon", search = "nameplate cast bar icon, spell icon",
			help = "The spell's icon at the left end of a nameplate's cast bar (with the game's own Spell Icon option on).",
			get = get("castIcon"), set = set("castIcon") },
		{ kind = "slider", label = "Cast bar height", min = 6, max = 16, step = 1, format = "%d", search = "nameplate cast bar height, thin cast bar",
			help = "In the plate's units (the game's Thin bar is 6, its cast area 16). Under 9, the spell's name and time go under the bar. Block and Cast Focus keep at least 16.",
			get = get("castHeight"), set = set("castHeight") },
	}
end

-- The loot feed: PolestarUIDB.lootfeed through the module's Option/SetOption (live).
local function lootFeed()
	local function get(k) return function() return ns.modules.lootfeed.Option(k) end end
	local function set(k) return function(v) ns.modules.lootfeed.SetOption(k, v) end end
	local function toggle(k, label, help) return { kind = "toggle", label = label, help = help, search = "loot feed, " .. label:lower(), get = get(k), set = set(k) } end
	return {
		toggle("items", "Items", "Items you loot, receive or create."),
		{ kind = "dropdown", label = "Lowest quality", search = "loot feed, quality, grey, poor, filter",
			help = "Items below it are left out of the feed (still in chat).",
			choices = function() return { { value = 0, label = "Poor" }, { value = 1, label = "Common" }, { value = 2, label = "Uncommon" }, { value = 3, label = "Rare" }, { value = 4, label = "Epic" } } end,
			get = get("minQuality"), set = set("minQuality") },
		toggle("money", "Money", "Money you loot, the moment it lands, and your share of a group's."),
		toggle("skills", "Skill-ups", "A skill's new rank, with its cap."),
		{ kind = "slider", label = "Rows stay", min = 2, max = 20, step = 1, format = "%d s", search = "loot feed, time, duration, fade, line time",
			help = "Seconds a row stays after its last loot. The mouse over the feed holds it.", get = get("time"), set = set("time") },
		{ kind = "slider", label = "Rows shown", min = 1, max = 10, step = 1, format = "%d", search = "loot feed, rows, max",
			help = "At most this many rows; the oldest leaves to make room.", get = get("max"), set = set("max") },
		toggle("growDown", "Grow down", "Newest at the top, older below (off: newest at the bottom)."),
		toggle("left", "Left side", "Rows aligned to the left and sliding in from the left."),
	}
end

-- Polestar's page re-checks a row's `disabled` (and redraws its value) only on
-- a SETTING_CHANGED, and the look rows are no settings: each look change
-- refreshes the look rows itself (the rows Options made, W.SetDisabledWhen
-- then w.psControl).
local W = Polestar.Widgets
local optionRows, lookControl = setmetatable({}, { __mode = "k" }), {}
hooksecurefunc(W, "SetDisabledWhen", function(w) optionRows[w] = true end)
local function refreshRows(of)
	local set = {}
	for w in pairs(optionRows) do if of[w.psControl] then set[w] = true end end
	W.RefreshShownAll(set)
end

-- One HUD look group's controls (PolestarUIDB.hudLook[group]), as Polestar's
-- Frames tab offers them for its windows. Shown as followed while off.
-- `el` (an ELEMENTS row): one element's own look over the Frames look.
local function lookControls(group, what, el)
	local H = ns.HUD
	local function db() PolestarUIDB.hudLook = PolestarUIDB.hudLook or {}; return PolestarUIDB.hudLook end
	local function own() local o = db()[group]; return o and o.override and o or nil end
	local function following() return own() == nil end
	local function repaint() Polestar.Theme.Refresh(); refreshRows(lookControl) end
	-- A value control: the override's own, else what Polestar's gives now; reset: Polestar's now.
	local function field(k, get, scale)
		return function() local o = own(); if o then return get(o[k], o) end return get(H.Seed(group)[k], H.Seed(group)) end,
			function(v) local o = own(); if not o then return end
				if v == nil then v = H.Seed(group)[k] elseif scale then v = v / scale end
				o[k] = v
				repaint()
			end
	end
	local function pct(v) return math.floor((tonumber(v) or 0) * 100 + 0.5) end
	local controls = {
		{ kind = "toggle", label = "Override Polestar's look", search = "hud border, shadow, background, " .. what,
			help = el and "Off: the " .. what .. " wear the Frames look (the HUD tab): Polestar's own settings, or that look's override. On: the settings below, for these alone."
				or "Off: the " .. what .. " wear Polestar's own Frames settings (border, shadow, background opacity). On: the settings below, for these alone.",
			get = function() return not following() end,
			set = function(v)
				local d = db()
				if v then
					local o = d[group]
					if not (o and o.borderSize) then o = H.Seed(group) end
					o.override = true
					d[group] = o
				elseif d[group] then
					d[group].override = nil
				end
				repaint()
			end },
	}
	local function add(c)
		c.search = c.search .. ", " .. what
		local was = c.disabled
		c.disabled = function() return following() or (was and was() or false) end
		controls[#controls + 1] = c
	end
	local borderOff = function() local o = own(); return o and o.border == false end
	local get, set
	get, set = field("border", function(v) return v ~= false end)
	add({ kind = "toggle", label = "Window border", search = "border, edge, outline", help = "The line round each of them.", get = get, set = set })
	get, set = field("borderSize", function(v) return tonumber(v) or 1 end)
	add({ kind = "slider", label = "Border", min = 1, max = 4, step = 1, format = "%d px", search = "border thickness, border size",
		help = "In screen pixels; a thicker border grows outward, as a window's.", disabled = borderOff, get = get, set = set })
	get, set = field("borderColor", function(v) return v or "scheme" end)
	local colorSet = set
	add({ kind = "dropdown", label = "Border colour", search = "border colour, edge colour", disabled = borderOff,
		help = "The scheme's hairline (the accent with Accent border on), or a colour of its own (which turns Accent border off).",
		choices = function()
			local list = { { value = "scheme", label = "The scheme's" }, { value = "class", label = "Class colour" }, { value = "white", label = "White" },
				{ value = "black", label = "Black" }, { value = "gold", label = "Gold" }, { value = "silver", label = "Silver" } }
			local o = own()
			if o and o.ownColor then list[#list + 1] = { value = "own", label = "Polestar's border colour" } end
			return list
		end,
		-- A colour and the accent are rivals, as Polestar's ui.borderColor and ui.borderAccent.
		get = get, set = function(v) if v == "scheme" then v = false end local o = own(); if o and v then o.borderAccent = false end colorSet(v) end })
	get, set = field("borderAccent", function(v) return v and true or false end)
	local accentSet = set
	add({ kind = "toggle", label = "Accent border", search = "accent border, gold border", disabled = borderOff,
		help = "The border takes your accent colour. Picking a border colour turns this off.", get = get,
		set = function(v) local o = own(); if o and v then o.borderColor = false end accentSet(v) end })
	get, set = field("hairline", pct, 100)
	add({ kind = "slider", label = "Hairlines", min = 0, max = 300, step = 10, format = "%d%%", search = "hairline, border opacity, stronger lines",
		help = "How strongly the border shows, against its colour's own.", get = get, set = set })
	local shadowOff = function() local o = own(); return o and o.shadow == false end
	get, set = field("shadow", function(v) return v ~= false end)
	add({ kind = "toggle", label = "Window shadow", search = "shadow, drop shadow, depth", help = "The soft shadow round each of them.", get = get, set = set })
	get, set = field("shadowStrength", pct, 100)
	add({ kind = "slider", label = "Shadow strength", min = 0, max = 200, step = 5, format = "%d%%", search = "shadow strength, darker shadow",
		help = "How dark the shadow falls, against the skin's.", disabled = shadowOff, get = get, set = set })
	get, set = field("ground", pct, 100)
	add({ kind = "slider", label = "Background", min = 0, max = 100, step = 5, format = "%d%%", search = "background opacity, ground, transparency, see through",
		help = "Their background's opacity: how much of the world shows through.", get = get, set = set })
	for _, c in ipairs(controls) do lookControl[c] = true end
	return controls
end

-- The Icons tab's preview: two buttons of ours (plain Buttons: no action, no
-- events), a filled one and an empty one (its icon hidden, as the game hides
-- an empty slot's: Polestar's emblem), in the action bars' own paint
-- (ns.ButtonLook.paint), so it cannot drift from the bars. Polestar's band
-- (UI.Preview.Band, there once Polestar_Options draws the page) lays it out
-- again on every Theme.Refresh, which each look change runs: its ground is a
-- Polestar painter.
local SIZE, GAP = 45, 8 -- ActionButtonTemplate's size; the gap between the two
local function previewButton(parent, empty)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(SIZE, SIZE)
	b.icon = b:CreateTexture(nil, "BACKGROUND")
	b.icon:SetAllPoints(b)
	b.icon:SetTexture("Interface\\Icons\\Spell_Nature_Lightning")
	b.icon:SetShown(not empty)
	b.HotKey = b:CreateFontString(nil, "OVERLAY")
	b.HotKey:SetFont(STANDARD_TEXT_FONT, 12, "OUTLINE")
	b.HotKey:SetPoint("TOPRIGHT", b, "TOPRIGHT", -1, -3)
	b.HotKey:SetText(empty and "2" or "1")
	return b
end

local function iconsPreview(host)
	local P, paint = Polestar.UI and Polestar.UI.Preview, ns.ButtonLook.paint
	if not (P and P.Band) then
		local f = CreateFrame("Frame", nil, host)
		local b, e = previewButton(f), previewButton(f, true)
		b:SetPoint("RIGHT", f, "CENTER", -GAP / 2, 0)
		e:SetPoint("LEFT", f, "CENTER", GAP / 2, 0)
		W.Painter(b, function() paint(b, true); paint(e, true) end)
		function f:Layout() return SIZE + 32 end
		return f
	end
	local f = P.Band(host)
	local b, e = previewButton(f), previewButton(f, true)
	f.Button, f.Empty = b, e
	function f:Content()
		paint(b, true)
		paint(e, true)
		local t = self:TrueScale()
		return (2 * SIZE + GAP) * t, SIZE * t, function(left, top, k)
			local g = t * k
			for i, x in ipairs({ b, e }) do
				x:SetScale(g)
				x:ClearAllPoints()
				x:SetPoint("TOPLEFT", self, "TOPLEFT", P.Snap(x, left / g + (i - 1) * (SIZE + GAP)), P.Snap(x, -top / g))
			end
		end
	end
	return f
end

-- Our page in the sidebar's Add-ons group (with Integrations, Community
-- guides, Recorder). spec.group names only Guiding, Look, Setup or About, so
-- the grouped layout (Polestar's default) takes it from its tree
-- (Polestar.UI.Options.Grouped.TREE, whose comment invites edits followed by
-- G.Invalidate), once Polestar_Options has loaded; the classic layout, which
-- has no Add-ons group, keeps it under Setup (spec.group).
local function intoAddons()
	local O = Polestar.UI and Polestar.UI.Options
	local G = O and O.Grouped
	if type(G) ~= "table" or type(G.TREE) ~= "table" then return false end
	for _, g in ipairs(G.TREE) do
		if g.key == "addons" and type(g.pages) == "table" then
			for _, k in ipairs(g.pages) do if k == KEY then return true end end
			table.insert(g.pages, 1, KEY)
			if G.Invalidate then G.Invalidate() end
			return true
		end
	end
	return false
end

local function register(spec)
	spec.page, spec.key, spec.icon, spec.order, spec.group = PAGE, KEY, "window", 66, "setup"
	local ok, err = Polestar.RegisterOptions(spec)
	if not ok then geterrorhandler()(err) end
end
if not intoAddons() then
	Polestar.RegisterEvent("ADDON_LOADED", function(_, name) if name == "Polestar_Options" then intoAddons() end end)
end

-- At login, after the modules have enabled: an NPC window says it waits for
-- /reload (reloadOff) only once ns.Interaction has run.
Polestar.OnLogin(function()
	if ns.tooOld then return end
	local windows, hud, blocked, names = {}, {}, {}, {}
	for _, key in ipairs(ns.order) do
		local by = ns.modules[key].blockedBy
		local list = by and blocked or tabOf(key) == HUD and hud or windows
		list[#list + 1] = moduleToggle(key)
		if by then names[#names + 1] = key end
	end
	-- Blocked toggles go first, side by side from the left column, under one wide note (Polestar's options API has no text row: a dimmed row with a disabled button says why). One shared reason: one note; else a note after each.
	-- The row's label is short (the grouped layout cuts a label at two lines beside its button); the reason is its tooltip.
	local function note(key, text)
		return { kind = "button", wide = true, label = "Off while " .. ns.modules[key].blockedBy .. " is loaded", help = text, button = "Blocked", onClick = function() end,
			disabled = function() return true end, search = "/pui " .. key }
	end
	local head, same = {}, true
	for _, k in ipairs(names) do same = same and ns.modules[k].blockedBy == ns.modules[names[1]].blockedBy end
	if same and #names > 0 then
		for _, c in ipairs(blocked) do head[#head + 1] = c end
		local by = ns.modules[names[1]].blockedBy
		head[#head + 1] = note(names[1], #names > 1 and "Bags and Bank are off while " .. by .. " is loaded: its own bags and bank take their place." or blockedNote(by))
	else
		for i, c in ipairs(blocked) do head[#head + 1] = c; head[#head + 1] = note(names[i], blockedNote(ns.modules[names[i]].blockedBy)) end
	end
	for _, c in ipairs(windows) do head[#head + 1] = c end
	-- The first-run setup page again (Setup.lua), first on the tab.
	table.insert(head, 1, { kind = "button", wide = true, label = "Set Polestar: UI up again", button = "Setup",
		search = "setup, first run, welcome, /pui setup", onClick = function() ns.ShowSetup() end })
	windows = head
	-- The page's subtitle (Polestar's registry keeps the first one given).
	local v = (C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata)(ADDON, "Version")
	register({ tab = WINDOWS, section = "Windows", controls = windows, subtitle = v and ("Version " .. v) or nil })
	register({ tab = WINDOWS, section = "Docking", controls = {
		{ kind = "toggle", label = "Dock windows", search = "dock, move, /pui dock",
			help = "On: the windows line up from the top left as the game's do. Off: drag each where you like.",
			get = function() return ns.Docked() end, set = function(v) ns.SetDocked(v ~= false) end },
		{ kind = "toggle", label = "Dock bags", search = "dock, move, bags, lock, /pui bagdock",
			help = "On: the bags open at the bottom right, each bag's window stacked on the last, as the game's. Off: drag each where you like.",
			get = function() return ns.BagsDocked() end, set = function(v) ns.SetBagsDocked(v ~= false) end },
		{ kind = "toggle", label = "Sort bags into categories", search = "bags, categories, sort, group, baganator", help = "The bags' window groups items by kind (Consumables, Armor, Junk...) instead of by bag.", get = function() return ns.BagsDB().view == "categories" end, set = function(v) ns.BagsDB().view = v and "categories" or "grid"; ns.BagsRefresh() end },
		{ kind = "button", label = "Bag groups", button = "Manage", search = "bags, groups, categories, pin, items, custom group, search",
			help = "The groups the bags sort into: their names, colours and order, and the items listed in each (shift-click items in, or type their names).",
			onClick = function() ns.ShowBagGroups() end },
		{ kind = "slider", label = "Bag columns", min = 11, max = 20, step = 1, format = "%d", search = "bags, columns, width", help = "Slots per row in the bags' window.", get = function() return ns.BagsDB().columns end, set = function(v) bagSet("columns", v) end },
		{ kind = "toggle", label = "Item level on gear", search = "bags, item level, ilvl", help = "Weapons and armor in the bags show their item level.", get = function() return ns.BagsDB().ilvl end, set = function(v) bagSet("ilvl", v) end },
		{ kind = "toggle", label = "Sell junk at vendors", search = "sell junk, grey items, vendor, merchant", help = "Sells your grey items when a vendor opens. Does nothing while Polestar's own Sell grey items is on.", get = function() return ns.BagsDB().sellJunk end, set = function(v) ns.BagsDB().sellJunk = v and true or false end },
	} })
	register({ tab = HUD, section = "HUD", controls = hud })
	-- The HUD fade (Modules/Fader.lua), as the guide window's opacity settings.
	local function fadeSlider(k, group, label, help)
		return { kind = "slider", label = label, min = 10, max = 100, step = 5, format = "%d%%", search = "fade, opacity, transparency, " .. label:lower(),
			help = help, disabled = function() return not ns.Fader.On() end,
			get = function() return math.floor(ns.Fader.Alpha(group) * 100 + 0.5) end,
			set = function(v) PolestarUIDB[k] = v; ns.Fader.Update(true) end }
	end
	register({ tab = HUD, section = "Fading", controls = {
		{ kind = "toggle", label = "Fade the HUD", search = "fade, hud, idle, combat, opacity, hide",
			help = "On (the default): the unit frames and action bars fade while nothing is going on, the minimap, experience bars, micro menu and bag bar in combat. Pointing at a piece brings it back. Off: all of it stays fully shown.",
			get = function() return ns.Fader.On() end, set = function(v) PolestarUIDB.hudFade = v; ns.Fader.Update(true) end },
		{ kind = "toggle", label = "Micro menu and bag bar on hover only", search = "micro menu, bag bar, hide, hover, mouseover",
			help = "On (the default): the micro menu and the bag bar stay hidden until you point at them, whatever the fade above. Off: they show, and fade with the HUD.",
			get = function() return ns.Fader.HoverOnly() end, set = function(v) PolestarUIDB.hoverBars = v; ns.Fader.Update(true) end },
		fadeSlider("fadeRest", "rest", "Idle opacity",
			"The unit frames and action bars fade to this out of combat with no target and no cast, and come back in full when you point at them. 100% keeps them as they are."),
		fadeSlider("fadeFight", "fight", "Combat opacity",
			"The minimap, experience bars, micro menu and bag bar fade to this while you fight, and come back in full when you point at them. 100% keeps them as they are."),
	} })
	-- Where our own pieces sit (Movers.lua): per Edit Mode layout, moved in Polestar's Move frames.
	local function scale(key, label, what)
		return { kind = "slider", label = label, min = 50, max = 200, step = 5, format = "%d%%", search = "scale, size, " .. what,
			help = "The " .. what .. "'s size, in the Edit Mode layout you are on.",
			get = function() return math.floor(ns.PlaceScale(key) * 100 + 0.5) end,
			set = function(v) ns.SetPlaceScale(key, v and v / 100 or 1) end }
	end
	register({ tab = LAYOUT, section = "Move frames", controls = {
		{ kind = "button", wide = true, label = "Move the unit frames, the bags, the loot window and the loot feed", button = "Move frames",
			search = "move, unlock, position, place, /pui move", onClick = function() ns.MoveMode() end },
		{ kind = "toggle", label = "Move frames button in the game menu", search = "game menu, escape, esc, move, button",
			help = "On (the default): a Move frames button in the game menu (Escape), under Polestar's. A change shows the next time the menu opens.",
			get = function() return PolestarUIDB.menuMoveFrames ~= false end, set = function(v) PolestarUIDB.menuMoveFrames = v end },
scale("PolestarUILoot", "Loot window scale", "loot window"),
		scale("PolestarUILootFeed", "Loot feed scale", "loot feed"),
		scale("PolestarUIBags", "Bags scale", "bags' window"),
	} })
	-- A whole-screen layout to start from (Layouts.lua): the choice, then a button that writes it (again).
	local picked, wireframes = nil, setmetatable({}, { __mode = "k" })
	-- None applied yet: the one for the player's class and specialization. An old "dps" reads as Physical DPS.
	local function presetChoice()
		local p = ns.LayoutPreset(picked or PolestarUIDB.layoutPreset or ns.SuggestedLayout())
		return p and p.key or "physical"
	end
	-- The tab's pinned preview: the picked layout's wireframe (LayoutPreview.lua, the setup's cards' too),
	-- 16:9 across the width (at most PREVIEW_W), drawn again when the dropdown picks another.
	local PREVIEW_W = 480
	local function layoutPreview(host)
		local f = CreateFrame("Frame", nil, host)
		local wire = ns.LayoutWireframe(f, PREVIEW_W, PREVIEW_W * 9 / 16)
		f.Wireframe = wire
		wireframes[wire] = true
		f.caption = function()
			local p = ns.LayoutPreset(presetChoice())
			return p and p.label or nil
		end
		-- Polestar's page sizes a registered frame's width only (UI.Preview.Place): the height is ours to
		-- set, or the frame has no rect and the wireframe anchored to it is never placed (CLIENT.md rule 12).
		function f:Layout(width)
			local w = math.min(PREVIEW_W, math.max(160, (width or PREVIEW_W) - 32))
			local h = math.floor(w * 9 / 16 + 0.5)
			self:SetSize(width or PREVIEW_W, h + 24)
			wire:SetSize(w, h)
			wire:ClearAllPoints()
			wire:SetPoint("TOP", self, "TOP", 0, -12)
			wire:SetPreset(presetChoice())
			return h + 24
		end
		return f
	end
	register({ tab = LAYOUT, section = "Screen layout", preview = layoutPreview, controls = {
		{ kind = "dropdown", label = "Layout", search = "layout, preset, dps, physical, melee, caster, tank, healer, minimal, edit mode, reset",
			help = "A whole screen laid out for a role: the bars, chat, cast bar, cooldowns and unit frames. Picking one changes nothing until you use the button below.",
			choices = function()
				local out = {}
				for _, p in ipairs(ns.LAYOUTS) do out[#out + 1] = { value = p.key, label = p.label } end
				return out
			end,
			get = presetChoice, set = function(v)
				picked = v
				for wire in pairs(wireframes) do wire:SetPreset(presetChoice()) end
			end },
		{ kind = "button", wide = true, button = "Use layout",
			label = "Use the layout picked above, or put the one you use back as it started",
			search = "layout, preset, reset, dps, physical, melee, caster, tank, healer, minimal",
			help = "Writes it into an Edit Mode layout named \"" .. ns.LAYOUT_NAME .. "\" (your other layouts stay; switch back in Edit Mode), sets UI scale to " .. ns.LAYOUT_SCALE .. " and reloads. Again on the same one: back to how it started.",
			onClick = function() ns.AskLayout(presetChoice()) end },
	} })
	-- The HUD's look, per group (ns.HUD: Edge, ShadowColor, GroundAlpha): Polestar's
	-- Frames settings, or with "Override" on the group's own, which start as
	-- Polestar's (H.Seed). Every change repaints (Theme.Refresh).
	for _, g in ipairs({ { "frames", "Frames look", "cast bars, the minimap, tooltips and (unless overridden on their own tabs) the unit frames, chat and the damage meter" },
		{ "plates", "Plates look", "nameplates and their cast bars" } }) do
		register({ tab = HUD, section = g[2], controls = lookControls(g[1], g[3]) })
		if g[1] == "plates" then
			register({ tab = HUD, section = "Nameplate cast bars", controls = plateCast() })
			register({ tab = HUD, section = "Loot feed", controls = lootFeed() })
		end
	end
	register({ tab = OWN_TAB.unitframes, section = "Unit frames", controls = {
		ufToggle("smooth", "Smooth bars", "Health and power glide to a new value instead of jumping."),
		ufToggle("trail", "Damage trail", "Health just lost stays red for a moment, then drains away."),
		ufToggle("range", "Fade out of range", "Party members and their pets out of range at 45% opacity, as the game's raid-style frames show them."),
		{ kind = "color", key = "polestarui.missingHealth", alpha = true, label = "Missing health colour", search = "unit frames, missing health, health bar background, track, opacity",
			help = "The part of the health bar the health has left, on every frame: any colour and opacity. Unset, it wears who the unit is: a player's class colour, an enemy's red, a neutral creature's amber, a friendly one's green. Right-click to go back to that.",
			shown = function() return Polestar.Theme.Color("bg") end },
	} })
	-- Where each unit frame group sits (UnitFrames.lua's PIECES): placed by
	-- Polestar (Move frames, a place and scale per Edit Mode layout) or by Edit Mode (ours fill the stock box).
	local places = { { kind = "button", wide = true, label = "Move the unit frames", button = "Move frames",
		search = "move, unlock, position, unit frames, /pui move", onClick = function() ns.MoveMode() end } }
	local own = {} -- a section per group: its sizes and look, as its box's panel in Move frames has them
	for _, piece in ipairs(uf().PIECES) do
		local g, what = piece.group, piece.label:lower()
		places[#places + 1] = { kind = "dropdown", label = piece.label .. ": placed by", search = "placed by, edit mode, move, " .. what,
			help = "Polestar: moved with Move frames (/pui move), a place of its own in each Edit Mode layout. Edit Mode: on the game's own frame's box, moved in Edit Mode. The totems and the game's cast bars stay on the game's frame either way.",
			choices = function() return { { value = "polestar", label = "Polestar" }, { value = "editmode", label = "Edit Mode" } } end,
			get = function() return uf().Placement(g) end, set = function(v) uf().SetPlacement(g, v) end }
		local s = scale(piece.key, piece.label .. " scale", what)
		s.disabled = function() return uf().Placement(g) == "editmode" end
		places[#places + 1] = s
		-- Its size (per Edit Mode layout, as the scale: the compact default, bigger
		-- if wanted) and its look (for every layout).
		local controls, power = {}, {} -- power: its power bar's row, whose automatic share follows the height
		local function size(i, d)
			local limit = uf().LIMITS[d]
			controls[#controls + 1] = { kind = "slider", label = piece.label .. " " .. d, min = limit[1], max = limit[2], step = 1, format = "%d",
				search = "size, " .. d .. ", bigger, " .. what,
				help = "The " .. what .. "'s " .. d .. " in its own units (before its scale), in the Edit Mode layout you are on. Placed by Edit Mode, centred on the game's box.",
				get = function() return math.floor(select(i, uf().Size(g)) + 0.5) end,
				set = function(v) if v == nil then v = false end if i == 1 then uf().SetSize(g, v, nil) else uf().SetSize(g, nil, v) refreshRows(power) end end }
		end
		size(1, "width")
		size(2, "height")
		for _, row in ipairs(uf().Rows(g, true)) do
			local c = { kind = row.kind or "slider", label = piece.label .. " " .. row.label:lower(), help = row.help,
				search = (row.look and "3d portraits, status text, number, percent, mana, " or "size, height, mana, rage, energy, ") .. row.label:lower() .. ", " .. what,
				min = row.min, max = row.max, step = row.step, format = row.format, choices = row.choices and function() return row.choices end, get = row.get, set = row.set }
			if not row.look then c.disabled, power[c] = function() return false end, true end -- `disabled`: so refreshRows finds its row
			controls[#controls + 1] = c
		end
		own[#own + 1] = { tab = OWN_TAB.unitframes, section = piece.label, controls = controls }
	end
	register({ tab = OWN_TAB.unitframes, section = "Unit frame places", controls = places })
	for _, spec in ipairs(own) do register(spec) end
	register({ tab = OWN_TAB.chat, section = "Chat", controls = {
		{ kind = "toggle", label = "Fade chat when idle", search = "chat fade, chat background, tabs",
			help = "On (the default): at rest the chat is its messages on the world, the selected tab faint; the background, outline, tabs and side buttons come back with the mouse over it or typing. Off: they stay fully shown. Old messages still fade out as the game does them.",
			get = function() return PolestarUIDB.chatFade ~= false end,
			set = function(v) PolestarUIDB.chatFade = v end },
		{ kind = "slider", label = "Idle opacity", min = 0, max = 100, step = 5, format = "%d%%", search = "chat fade, faded opacity, chat transparency",
			help = "How much of the chat's background, outline and tabs stays while it is faded. 0: all of it goes; the messages stay.",
			disabled = function() return PolestarUIDB.chatFade == false end,
			get = function() return math.floor(ns.modules.chat.Option("chatRest") * 100 + 0.5) end,
			set = function(v) ns.modules.chat.SetOption("chatRest", v and v / 100 or nil) end },
		{ kind = "dropdown", label = "Chat hides", search = "chat hides, hide chat, combat, idle, floating",
			help = "When the chat's background, tabs and buttons go. In combat and Always: the messages stay, each for its time. When idle: all of it, after a while with no new message (loot, money, XP, reputation and skill lines don't count). The mouse over the chat or typing brings it back.",
			choices = function() return { { value = "never", label = "Never" }, { value = "combat", label = "In combat" }, { value = "idle", label = "In combat and when idle" }, { value = "always", label = "Always" } } end,
			get = function() return ns.modules.chat.Option("chatHides") end,
			set = function(v) ns.modules.chat.SetOption("chatHides", v) end },
		{ kind = "slider", label = "Hide after", min = 3, max = 120, step = 1, format = "%d s", search = "chat idle, hide after",
			help = "Seconds with no new message before the idle chat hides.",
			disabled = function() return ns.modules.chat.Option("chatHides") ~= "idle" end,
			get = function() return ns.modules.chat.Option("chatIdle") end,
			set = function(v) ns.modules.chat.SetOption("chatIdle", v) end },
		{ kind = "slider", label = "Messages stay", min = 3, max = 120, step = 1, format = "%d s", search = "chat message time, line time, chat fade",
			help = "How long each message stays before it fades. The mouse over the chat shows faded ones again.",
			get = function() return ns.modules.chat.Option("chatLineTime") end,
			set = function(v) ns.modules.chat.SetOption("chatLineTime", v) end },
		{ kind = "toggle", label = "Keep chat across sessions", search = "chat history",
			help = ns.CHAT_HISTORY_HELP,
			get = function() return not PolestarUICharDB.chatNoHistory end,
			set = function(v) PolestarUICharDB.chatNoHistory = v == false or nil end },
		-- The loot window (Chat.lua): a chat window of the game's, made once; the damage meter can swap with it.
		{ kind = "button", wide = true, label = "A chat window for loot, money, XP and reputation", button = "Make loot window",
			search = "loot window, loot chat, second chat, right chat, reputation, experience, money, damage meter swap",
			help = "Opens a chat window at the bottom right for loot, money, currency, skill, experience, honour and reputation lines, and takes them out of your other chat windows. A floating chat window of yours that already shows loot is used as it is. The damage meter's Visibility can then swap it in during fights.",
			onClick = function()
				W.Modal({ title = "Make a loot window?",
					text = "A chat window at the bottom right takes your loot, money, currency, skill, experience, honour and reputation lines; your other windows stop showing them. A reload finishes it. You can close or change it in the chat's tab menu.",
					action = "Make it and reload",
					onAccept = function() if ns.modules.chat.MakeLootWindow() then ReloadUI() end end })
			end },
	} })
	local function meterChoices(label, k, list, search, help)
		return { kind = "dropdown", label = label, search = search, help = help,
			choices = function()
				local out = {}
				for _, c in ipairs(ns.modules.damagemeter[list]) do out[#out + 1] = { value = c.value, label = c.text } end
				return out
			end,
			get = function() return ns.modules.damagemeter.Option(k) end,
			set = function(v) ns.modules.damagemeter.SetOption(k, v) end }
	end
	local function meterSlider(label, k, min, max, step, format, search, help)
		return { kind = "slider", label = label, min = min, max = max, step = step, format = format, search = search, help = help,
			get = function() return ns.modules.damagemeter.Option(k) end,
			set = function(v) ns.modules.damagemeter.SetOption(k, v) end }
	end
	local function meterToggle(label, k, search, help)
		return { kind = "toggle", label = label, search = search, help = help,
			get = function() return ns.modules.damagemeter.Option(k) and true or false end,
			set = function(v) ns.modules.damagemeter.SetOption(k, v) end }
	end
	register({ tab = OWN_TAB.damagemeter, section = "Damage meter", controls = {
		{ kind = "dropdown", label = "Rows", search = "damage meter, rows, bars, lines, guide",
			help = "Guide lines: each entry's name and amount over a thin line in its colour, as the guide window's progress line. Slim bars: the name and amount on a slim bar.",
			choices = function()
				local out = {}
				for _, c in ipairs(ns.modules.damagemeter.ROWS) do out[#out + 1] = { value = c.value, label = c.text } end
				return out
			end,
			get = function() return ns.modules.damagemeter.Option("rows") end,
			set = function(v) ns.modules.damagemeter.SetOption("rows", v) end },
		-- The game's Edit Mode settings for its meter, ours now (seeded from Edit Mode once).
		meterChoices("Numbers", "numbers", "NUMBERS", "damage meter, numbers, per second, dps, percent, compact, complete",
			"Minimal: the amount. Compact: and the other amount in brackets (per second, or the total for DPS and HPS). Complete: and its share of the total (out of combat)."),
		meterChoices("Visibility", "visibility", "VISIBILITY", "damage meter, show, hide, visibility, combat, group",
			"When the damage meter shows. Swap with the loot window: in fights and a few seconds after, the first meter window takes the loot chat window's place (make one on the Chat tab); without one, as In combat."),
		meterSlider("Bar height", "barHeight", 12, 40, 1, "%d", "damage meter, bar height, row height",
			"A slim bar's height; with guide lines, the room for the name over the line (the row is 10 taller)."),
		meterSlider("Bar spacing", "spacing", 0, 12, 1, "%d", "damage meter, spacing, padding, gap", "The gap between slim bars; guide lines sit edge to edge."),
		{ kind = "slider", label = "Text size", min = 50, max = 150, step = 5, format = "%d%%", search = "damage meter, text size, font",
			get = function() return math.floor(ns.modules.damagemeter.Option("textScale") * 100 + 0.5) end,
			set = function(v) ns.modules.damagemeter.SetOption("textScale", v and v / 100 or nil) end },
		{ kind = "slider", label = "Whole window opacity", min = 20, max = 100, step = 5, format = "%d%%", search = "damage meter, opacity, transparency, alpha",
			help = "The whole meter, its text too.",
			get = function() return math.floor(ns.modules.damagemeter.Option("alpha") * 100 + 0.5) end,
			set = function(v) ns.modules.damagemeter.SetOption("alpha", v and v / 100 or nil) end },
		meterToggle("Spec icons", "icons", "damage meter, spec icon, class icon", "Each entry's spec icon at its start."),
		meterToggle("Class colour", "classColor", "damage meter, class colour, class color",
			"Each player's line in their class colour; off, the accent (enemies in the danger colour)."),
		meterToggle("Mark your row", "markYou", "damage meter, your row, highlight, self",
			"Your own entry marked as the guide window marks its current step: a faint wash and an accent rule at its left edge."),
	} })
	-- Each element's own look, on its tab: off (the default), the Frames look.
	for _, e in ipairs(ELEMENTS) do
		register({ tab = e[2], section = e[2] .. " look", controls = lookControls(e[1], e[3], e) })
	end
	register({ tab = ICONS, section = "Icons look", preview = iconsPreview,
		controls = lookControls("icons", "action and bag buttons, the micro menu, buffs and the cooldown viewer's icons") })
end)

-- Opens our page on `key`'s own tab (chat, damagemeter, unitframes), else on
-- the tab holding its toggle (a window's "..." menu).
-- Polestar.UI is absent only where Polestar's UI is not loaded (the preview).
function ns.ShowSettings(key)
	local UI = Polestar.UI
	if not UI then return end
	-- The settings window sits on Polestar's layer: hidden with Polestar, it would open unseen (Polestar's own commands unhide first).
	if Polestar.Hidden() then Polestar.SetHidden(false) end
	UI.ShowOptions(KEY)
	local O = UI.Options
	if O and O.Select then O.Select(KEY, key and (OWN_TAB[key] or tabOf(key)) or nil) end
end
