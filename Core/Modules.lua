-- Polestar: UI, a companion to Polestar: the game's own windows remade in
-- Polestar's look, drawn with Polestar's kit (Polestar.Widgets, Polestar.Theme).
--
-- Taint: Forever's gamepad UI reads parts of the default UI from secure code,
-- so nothing here writes into Blizzard frames; our windows are our own, and a
-- stock window is closed the moment the game opens it (docs/DESIGN.md, "The
-- Replacement Contract"). The exceptions are the tooltips and the chat,
-- restyled in place (Modules/Tooltips.lua, Modules/Chat.lua). With the gamepad UI on, every module starts off and
-- no slash command is registered.
--
-- This file, loaded first: the version and old-folder guards, the module
-- registry (ns.Module, ns.Enabled, ns.Show), login, the after-combat queue,
-- the clash prompt and Polestar's pop-ups. The rest of the core: Core/*.lua.

local ADDON, ns = ...
PolestarUI = ns

-- Polestar 0.4.0 or newer (its settings registry, frame movers, coin
-- symbols); an older one gets a chat line at login and no module. Only a
-- plain release number ("0.3.7", "0.3.7.1") is checked: a dev or test build passes.
ns.NEEDS = "Polestar: UI needs Polestar 0.4.0 or newer; update Polestar."
function ns.PolestarTooOld(v)
	local a, b, c = tostring(v):match("^(%d+)%.(%d+)%.(%d+)%.?%d*$")
	if not a then return false end
	a, b, c = tonumber(a), tonumber(b), tonumber(c)
	return a * 1e6 + b * 1e3 + c < 4000
end
ns.tooOld = ns.PolestarTooOld(Polestar.version)

-- Our folder was Polestar_UI until Polestar's rule took the Polestar_* names
-- for its own suite; an old copy left in AddOns would load beside us.
local OLD = "Polestar_UI"
local function oldFolder()
	local A = C_AddOns or {}
	local loaded, state = A.IsAddOnLoaded or IsAddOnLoaded, A.GetAddOnEnableState
	if loaded and loaded(OLD) then return true end
	return state ~= nil and (state(OLD, UnitName("player")) or 0) > 0
end

ns.modules, ns.order = {}, {}

-- A module: { Enable = fn (once, at login or when switched on), Show = fn(...),
-- stock = fn (the stock window it replaces, when that is the one shown),
-- reloadOff = true (switching it off waits for /reload), Apply = fn (a module
-- with no window: switched on or off again live, it restyles or restores),
-- noun = what it switches ("window" when not given), micro = the game's micro
-- button that opens its stock window (ns.Doors sets it; "Use game window"
-- clicks it) }, keyed by its
-- slash-command name.
function ns.Module(key, m)
	ns.modules[key] = m
	ns.order[#ns.order + 1] = key
	return m
end

-- Runs fn at PLAYER_LOGIN, before the modules are enabled (every addon and its
-- saved variables are loaded): for an Addons/*.lua file, which cannot rely on
-- load order. Now, if login has passed.
local late = {}
function ns.AfterLogin(fn)
	if late then late[#late + 1] = fn else fn() end
end

-- With no saved choice a module is on, unless the gamepad UI is, or the
-- module says `defaultOff` (our Bags beside Baganator, Addons/Baganator.lua).
-- A module with `blockedBy` (another addon's name, set in ns.AfterLogin: our
-- Bags and Bank beside Bagnon) is off whatever was saved, and cannot switch on.
function ns.Enabled(key)
	local m = ns.modules[key]
	if m and m.blockedBy then return false end
	local v = PolestarUIDB and PolestarUIDB.modules[key]
	if v == nil then
		return not Polestar.GamepadUI() and not (m and m.defaultOff)
	end
	return v
end

function ns.Say(msg) print("|cffe6ba66Polestar: UI|r " .. msg) end
local say = ns.Say

-- The game blocked or forbade a call of ours ("Interface action failed because
-- of an AddOn"): one line naming it, once per function a session, so it is
-- reported (docs/CLIENT.md, rule 4).
local reported = {}
local function onBlocked(_, addon, fn)
	if addon ~= ADDON then return end
	fn = tostring(fn)
	if reported[fn] then return end
	reported[fn] = true
	say("the game blocked " .. fn .. ". Please report it.")
end
Polestar.RegisterEvent("ADDON_ACTION_BLOCKED", onBlocked)
Polestar.RegisterEvent("ADDON_ACTION_FORBIDDEN", onBlocked)

-- Runs fn now out of combat, else when the fight ends, in the order queued
-- (rule 4); a `key` replaces the call queued earlier with that key.
local afterCombat = {}
function ns.AfterCombat(fn, key)
	if not InCombatLockdown() then return fn() end
	for _, q in ipairs(afterCombat) do
		if key ~= nil and q.key == key then q.fn = fn return end
	end
	afterCombat[#afterCombat + 1] = { fn = fn, key = key }
end
Polestar.RegisterEvent("PLAYER_REGEN_ENABLED", function()
	local q = afterCombat
	afterCombat = {}
	for _, e in ipairs(q) do xpcall(e.fn, geterrorhandler()) end
end)

-- An open window's parts its own paint colours from the palette (a node's
-- border, a connector line, a name in a legible quality colour) are drawn
-- once by its refresh: a look or scheme switch repaints what Polestar skinned
-- and coloured, not those. One listener for every window: after a full
-- refresh (a live repaint, a slider dragged, is followed by one as it
-- settles), each module whose window shows and that has m.Repaint (its
-- refresh, as it runs on the module's own events) draws again. A closed one
-- draws with the new palette as it next opens. After the fight, as a setting
-- can change in combat and a refresh may lay out what holds secure parts.
local function repaintWindows()
	for _, m in pairs(ns.modules) do
		local f = m.Repaint and m.psFrame
		if f and f:IsShown() then xpcall(m.Repaint, geterrorhandler()) end
	end
end
Polestar.Theme.OnChanged(function() ns.AfterCombat(repaintWindows, "repaintWindows") end, true)

-- Says why a blocked module stays off; true when it is.
local function blocked(key)
	local m = ns.modules[key]
	if not (m and m.blockedBy) then return false end
	say(key .. ": off while " .. m.blockedBy .. " is loaded (its own window takes its place).")
	return true
end
ns.Blocked = blocked -- ns.Switch (Core/WindowMenu.lua) asks it too

function ns.Show(key, ...)
	if ns.tooOld then return print(ns.NEEDS) end
	local m = ns.modules[key]
	if blocked(key) then return end
	if m and m.Show then m.Show(...) end
end

Polestar.OnLogin(function()
	-- A first install (no saved data yet): the setup page opens once (Setup.lua).
	ns.fresh = PolestarUIDB == nil
	-- setupSeen 0: still due at the next login when this one stops below (too old, the old folder).
	PolestarUIDB = PolestarUIDB or { setupSeen = 0 }
	PolestarUIDB.modules = PolestarUIDB.modules or {}
	PolestarUIDB.pos = PolestarUIDB.pos or {}
	PolestarUICharDB = PolestarUICharDB or {}
	if ns.tooOld then return print(ns.NEEDS) end
	if oldFolder() then
		-- Both copies would take the same windows: none of ours starts, the old one is off after /reload.
		ns.tooOld, ns.NEEDS = true, "Polestar: UI: the old Polestar_UI folder is still installed. Delete Interface\\AddOns\\Polestar_UI, then /reload."
		local A = C_AddOns or {}
		local disable = A.DisableAddOn or DisableAddOn
		if disable then disable(OLD) end
		return print(ns.NEEDS)
	end
	local q = late
	late = nil
	-- Each step on its own: one that errors is logged, the rest (and every module) still start.
	local report = geterrorhandler()
	for _, fn in ipairs(q) do xpcall(fn, report) end
	for _, key in ipairs(ns.order) do
		if ns.Enabled(key) then
			ns.modules[key].psStarted = true
			xpcall(ns.modules[key].Enable, report)
		end
	end
	if ns.WatchStock then ns.WatchStock() end
	ns.AfterCombat(ns.AskClashes)
end)

-- Other addons that draw what a module of ours draws: { folder, our keys... }.
-- Beside one, ours on and the pair not decided, one dialog at login asks
-- whose to keep; the answer is kept in PolestarUIDB.clashes["<addon>:<key>"]
-- ("ours" or "theirs"), never asked again. Theirs switches ours off (a saved
-- choice, ns.Switch); the other addon is never touched. Bagnon and Baganator
-- block our Bags and Bank outright (blockedBy, Addons/); Immersion, the
-- auction addons and the plate addons in Nameplates.lua start ours off
-- (defaultOff), so they ask only once ours was switched on.
local FULL_UI = { "actionbars", "bagbar", "micromenu", "unitframes", "nameplates", "castbars", "auras", "chat",
	"minimap", "tooltips", "statusbars", "bags", "bank" }
ns.CLASHES = {
	{ "ElvUI", unpack(FULL_UI) }, { "Tukui", unpack(FULL_UI) },
	-- DaylightUI's core holds its windows, each its own switch there; its other parts are their own folders.
	{ "DaylightUI", "character", "spellbook", "talents", "inspect", "crafting", "guild", "legacy", "groupfinder", "mail",
		"social", "gossip", "questdialog", "merchant", "trainer" },
	{ "DaylightUI_ActionBars", "actionbars" }, { "DaylightUI_AuctionHouse", "auction" }, { "DaylightUI_Bags", "bags", "bank" },
	{ "DaylightUI_Buffs", "auras" }, { "DaylightUI_Chat", "chat" }, { "DaylightUI_InfoPanel", "statusbars", "damagemeter", "minimap" },
	{ "DaylightUI_Nameplates", "nameplates" }, { "DaylightUI_Tooltip", "tooltips" }, { "DaylightUI_UnitFrames", "unitframes" }, { "DaylightUI_QoL", "lootfeed" },
	{ "AdiBags", "bags", "bank" }, { "ArkInventory", "bags", "bank" }, { "BetterBags", "bags" }, { "Combuctor", "bags", "bank" },
	{ "Bartender4", "actionbars", "bagbar", "micromenu" }, { "Dominos", "actionbars", "bagbar", "micromenu" },
	{ "ShadowedUnitFrames", "unitframes" }, { "PitBull4", "unitframes" }, { "UnhaltedUnitFrames", "unitframes" },
	{ "Plater", "nameplates" }, { "Platynator", "nameplates" }, { "Kui_Nameplates", "nameplates" }, { "TidyPlates_ThreatPlates", "nameplates" },
	{ "Quartz", "castbars" },
	{ "Prat-3.0", "chat" }, { "Glass", "chat" }, { "Chattynator", "chat" },
	{ "Details", "damagemeter" }, { "Skada", "damagemeter" }, { "Recount", "damagemeter" },
	{ "SexyMap", "minimap" }, { "TipTac", "tooltips" }, { "TinyTooltip", "tooltips" },
}

-- The undecided clashes: modules beside the same addons share a row,
-- { keys = {...}, addons = {...} }, in the list's order.
function ns.Clashes()
	local A = C_AddOns or {}
	local loaded = A.IsAddOnLoaded or IsAddOnLoaded
	local decided = PolestarUIDB.clashes or {}
	local byKey, keys = {}, {}
	for _, c in ipairs(ns.CLASHES) do
		if loaded and loaded(c[1]) then
			for i = 2, #c do
				local key = c[i]
				if ns.modules[key] and ns.Enabled(key) and not decided[c[1] .. ":" .. key] then
					if not byKey[key] then byKey[key], keys[#keys + 1] = {}, key end
					table.insert(byKey[key], c[1])
				end
			end
		end
	end
	local rows, bySet = {}, {}
	for _, key in ipairs(keys) do
		local set = table.concat(byKey[key], ",")
		local row = bySet[set]
		if not row then
			row = { keys = {}, addons = byKey[key] }
			bySet[set], rows[#rows + 1] = row, row
		end
		row.keys[#row.keys + 1] = key
	end
	return rows
end

-- The dialog: a switch per row, on keeping Polestar's; Save remembers each
-- and switches ours off where the other addon's is kept. Ask later (or
-- Escape) remembers nothing.
local BODY_W = 352
function ns.AskClashes()
	local list = ns.Clashes()
	if #list == 0 then return end
	local W = Polestar.Widgets
	local body = CreateFrame("Frame", nil, UIParent)
	local y = 0
	for _, row in ipairs(list) do
		row.keep = true
		local names = {}
		for i, key in ipairs(row.keys) do names[i] = (ns.LABELS and ns.LABELS[key]) or key end
		local others = table.concat(row.addons, ", "):gsub("_", " ")
		local label = W.Text(body, "label", "text")
		label:SetPoint("TOPLEFT", body, "TOPLEFT", 0, -y)
		label:SetWidth(BODY_W - 60)
		label:SetJustifyH("LEFT")
		label:SetWordWrap(true)
		-- The other addon on the row itself: the state line names it only once switched off.
		label:SetText(table.concat(names, ", ") .. " — " .. others)
		local state = W.Text(body, "small", "textMuted")
		state:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 0, -2)
		local function paint() state:SetText(row.keep and "Polestar's" or others .. "'s (Polestar's off)") end
		local sw = W.Switch(body, function() return row.keep end, function(v) row.keep = v; paint() end,
			"On: Polestar's. Off: " .. others .. "'s.")
		sw:SetPoint("TOPRIGHT", body, "TOPRIGHT", 0, -y)
		row.switch = sw
		paint()
		y = y + math.ceil(label:GetStringHeight()) + 2 + math.ceil(state:GetStringHeight()) + 12
	end
	body:SetSize(BODY_W, y - 12)
	ns.ModalWith({
		title = "Other addons do the same job",
		text = "These addons draw the same parts of the game as Polestar: UI. Pick whose to keep; the other addon is never turned off. /pui switches them later.",
		action = "Save", cancel = "Ask later",
		onAccept = function()
			PolestarUIDB.clashes = PolestarUIDB.clashes or {}
			for _, row in ipairs(list) do
				for _, key in ipairs(row.keys) do
					if not row.keep then ns.Switch(key, false) end
					-- Refused in combat: still undecided, asked again next login.
					if row.keep or not ns.Enabled(key) then
						for _, a in ipairs(row.addons) do PolestarUIDB.clashes[a .. ":" .. key] = row.keep and "ours" or "theirs" end
					end
				end
			end
		end,
	}, body)
	ns.clashBody = body
end

-- Ends the shown tooltip with a hint of what the player can do here, in
-- textMuted after a blank line (docs/DESIGN.md, "Header").
function ns.TooltipHint(text)
	local r, g, b = Polestar.Theme.Color("textMuted")
	GameTooltip:AddLine(" ")
	GameTooltip:AddLine(text, r, g, b, true)
end

-- Polestar's pop-ups our windows use (its dialog, its settings tooltip, the size button's panel and the
-- catcher under it) hang off its layer (PolestarUIParent), which hides with Polestar (/polestar hide): our
-- windows, on UIParent, stay. While Polestar is hidden they move onto UIParent, so our windows' dialogs and
-- size panels still show; back onto the layer when Polestar shows again. Each is made late: lifted as it is
-- made (post-hooks on W.Modal and W.Tip, the size button's click) and on POLESTAR_HIDDEN.
local function popups()
	local list = { _G.PolestarModal, _G.PolestarTip }
	for i = 1, 50 do
		local pop = _G["PolestarSizes" .. i]
		if not pop then break end
		list[#list + 1] = pop
		list[#list + 1] = rawget(pop, "Catcher")
	end
	return list
end
function ns.LiftPopups()
	local layer = _G.PolestarUIParent
	if not (layer and Polestar.Hidden) then return end
	local to = Polestar.Hidden() and UIParent or layer
	for _, f in ipairs(popups()) do
		local from = f:GetParent()
		if from ~= to and (from == layer or from == UIParent) then
			local strata, level = f:GetFrameStrata(), f:GetFrameLevel()
			f:SetParent(to)
			f:SetFrameStrata(strata)
			f:SetFrameLevel(level)
		end
	end
end
ns.AfterLogin(function()
	local W = Polestar.Widgets
	for _, fn in ipairs({ "Modal", "Tip" }) do
		if type(W[fn]) == "function" then hooksecurefunc(W, fn, function() if Polestar.Hidden() then ns.LiftPopups() end end) end
	end
	if Polestar.On then Polestar.On("POLESTAR_HIDDEN", function() ns.LiftPopups() end) end
	ns.LiftPopups()
end)
