-- The setup: a stepped window on the compact grid, its steps as top tabs
-- (ns.TopNav, a check on each one done): 1 Layout, 2 Game settings, 3 Chat,
-- 4 Windows, 5 HUD, 6 Finish (docking and a summary). Back and Next in the
-- footer, Finish on the last step (Finish and reload while a switch waits for
-- one); any tab can be clicked. An account that has not finished or closed
-- this version of the setup (SETUP_VERSION: a fresh install, or an update that
-- changed it) gets it at login, 4 s on, when nothing else is in the way
-- (combat, Polestar's Welcome or What's new, the clash prompt); /pui setup and
-- the settings' "Set Polestar: UI up again" open it any time.
-- PolestarUIDB.setupSeen: the version last finished or closed (0 or nil:
-- never); below SETUP_VERSION it is still due. Opening does not mark it.
-- PolestarUIDB.setupStep: the step to carry on at, stored just before a reload
-- the setup asks for (a layout: the step after it; the loot window: the one
-- after Chat). The next login opens it there, waiting as a first run does, the
-- steps before it checked; opening takes it (a setup closed half way does not
-- come back unasked), Finish clears it.

local ADDON, ns = ...
if ns.tooOld then return end

local W = Polestar.Widgets
local NAME = "PolestarUISetup"
-- Bump it in a release whose setup changed: every account then gets the setup again, once, at its next login.
local SETUP_VERSION = 2
ns.SETUP_VERSION = SETUP_VERSION
local f, switches, due
-- The step shown (or to show again: /pui setup carries on a setup closed half way), the steps done.
local step, done = 1, {}

local STEPS = {
	{ key = "layout", label = "Layout", title = "Screen layout", sub = "Start from a layout made for your role, or keep yours." },
	{ key = "game", label = "Game settings", title = "Game settings", sub = "A few of the game's options that suit this UI." },
	{ key = "chat", label = "Chat", title = "Chat", sub = "Polestar's chat, and a window of its own for your loot." },
	{ key = "windows", label = "Windows", title = "Windows", sub = "Which of the game's windows Polestar draws." },
	{ key = "hud", label = "HUD", title = "HUD", sub = "Which parts of the HUD Polestar draws, and how they fade." },
	{ key = "finish", label = "Finish", title = "All set", sub = "Docking, then what you chose." },
}
local LAYOUT, CHAT, LAST = 1, 3, #STEPS
-- On the Chat step (in this order), not the HUD's.
local CHAT_ORDER, CHAT_KEYS = { "chat", "lootfeed" }, { chat = true, lootfeed = true }

-- What each layout gives, short enough to read at a glance (its full help, Layouts.lua, is in the question after).
local PICK = {
	tank = "Your frame wide in the middle, debuffs over it and defensives under it; the target and its target beside it.",
	physical = "For melee and hunters: your frame and the target's either side of you, cooldowns between, swing timers in fights.",
	caster = "For spellcasters: as Physical DPS, with a larger cast bar under the cooldowns and no swing timers.",
	healer = "The game's raid-style party and raid frames in a row under you; your frame and the target's out to the sides.",
	minimal = "One action bar (two more in fights), slim frames close to you, nothing else in the middle. The least on screen.",
}

-- A switch flipped off a reloadOff module that had started: only /reload gives it back to the game.
local function needsReload()
	for _, key in ipairs(ns.order) do
		local m = ns.modules[key]
		if m.reloadOff and m.psStarted and not ns.Enabled(key) then return true end
	end
	return false
end

-- Before a reload the setup asks for: carry on at step `n` after it.
local function resumeAt(n)
	done[step] = true
	PolestarUIDB.setupStep = n
end

local show

local function markSeen()
	PolestarUIDB.setupSeen = SETUP_VERSION
end

local function finish()
	PolestarUIDB.setupStep = nil
	markSeen()
	local reload = needsReload()
	step, done = 1, {}
	if reload then ReloadUI() else f:Hide() end
end

local function footer()
	local right
	if step < LAST then
		right = { { label = "Next", onClick = function() done[step] = true; show(step + 1) end, opts = { primary = true } } }
	else
		right = { { label = needsReload() and "Finish and reload" or "Finish", onClick = finish, opts = { primary = true } } }
	end
	if step > 1 then right[2] = { label = "Back", onClick = function() show(step - 1) end } end
	ns.Footer(f, { { label = "All settings…", onClick = function() f:Hide(); ns.ShowSettings() end } }, right)
	f.psNext, f.psBack = f.footerButtons.right[1], step > 1 and f.footerButtons.right[2] or nil
end

local function nav()
	local items = {}
	for i, s in ipairs(STEPS) do
		items[i] = { key = i, label = i .. " " .. s.label, glyph = done[i] and "check" or nil, glyphColor = "success" }
	end
	ns.TopNav(f, items, step, function(k) show(k) end)
end

-- A page per step on the body, its rows laid down from the top; returns the page and its helpers.
local function page()
	local body, pad, w = f.Body, f.psPad, f.BodyWidth
	local p = CreateFrame("Frame", nil, body)
	p:SetPoint("TOPLEFT", body, "TOPLEFT", 0, 0)
	p:SetPoint("TOPRIGHT", body, "TOPRIGHT", 0, 0)
	p:Hide()
	p.y = 16
	local function text(role, color, x, width, s)
		local t = W.Text(p, role, color)
		t:SetPoint("TOPLEFT", p, "TOPLEFT", pad + x, -p.y)
		t:SetWidth(width)
		t:SetJustifyH("LEFT")
		t:SetWordWrap(true)
		t:SetText(s)
		return t
	end
	local h = {}
	function h.intro(s)
		local t = text("small", "textMuted", 0, w, s)
		p.y = p.y + math.ceil(t:GetStringHeight()) + 16
		return t
	end
	function h.section(title)
		local s = W.SectionHeader(p)
		s.Text:SetText(title)
		s:SetPoint("TOPLEFT", p, "TOPLEFT", pad, -(p.y - 16))
		s:SetWidth(w)
		p.y = p.y - 16 + s:GetHeight() + 8
	end
	-- A label, its note under it, and `widget` (made by `make(page)`) at the right, `ww` wide.
	local function line(label, help, ww, make)
		local name = text("label", "text", 0, w - ww - 20, label)
		local note = W.Text(p, "small", "textMuted")
		note:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 0, -2)
		note:SetWidth(w - ww - 20)
		note:SetJustifyH("LEFT")
		note:SetWordWrap(true)
		note:SetText(help)
		local widget = make(p)
		widget:SetPoint("TOPRIGHT", p, "TOPLEFT", pad + w, -p.y)
		p.y = p.y + math.max(28, math.ceil(name:GetStringHeight()) + 2 + math.ceil(note:GetStringHeight())) + 14
		return widget, name, note
	end
	function h.row(label, help, get, set)
		local sw = line(label, help, 44, function(parent) return W.Switch(parent, get, function(v) set(v); footer() end) end)
		switches[#switches + 1] = sw
		return sw
	end
	-- A row with its button at the right (as ElvUI's installer: game settings, chat).
	function h.action(label, help, button, onClick, opts)
		local o = { width = 120 }
		for k, v in pairs(opts or {}) do o[k] = v end
		return line(label, help, 120, function(parent)
			local b = W.Button(parent, button, onClick, o)
			b:SetWidth(120)
			return b
		end)
	end
	function h.module(key)
		local sw = h.row(ns.LABELS[key] or key, ns.ModuleHelp(key),
			function() return ns.Enabled(key) end, function(v) ns.SetModule(key, v, true) end)
		if ns.modules[key].blockedBy then ns.SetEnabled(sw, false, ns.ModuleHelp(key)) end
		f.psSwitch[key] = sw
	end
	-- One plain line with a small dot before it (a list item).
	function h.item(s)
		local t = text("label", "text", 14, w - 14, s)
		local dot = W.Tex(p, "ARTWORK", "circle", "textMuted")
		dot:SetSize(5, 5)
		dot:SetPoint("RIGHT", t, "TOPLEFT", -8, -7)
		p.y = p.y + math.ceil(t:GetStringHeight()) + 6
		return t, dot
	end
	function h.gap(n) p.y = p.y + n end
	return p, h
end

-- Layout cards: three to a row, the thumbnail 16:9 (a wireframe of the screen, LayoutPreview.lua), under
-- it the name (the suggested one's tag under that) and a Use button. Smaller to fit the step's room
-- (CARDS_ROOM: the 580 high window's body less the intro and the keep row), never scrolled.
local CARD_GAP, CARD_FOOT, USE_W, CARDS_ROOM = 16, 34, 64, 330

-- 1: a card per screen layout (Layouts.lua), the one for the player's class and specialization marked.
local function layoutPage()
	local p, h = page()
	h.intro("Each lays out the whole screen for a role: unit frames, bars, chat, minimap and the rest. It goes into an Edit Mode layout of its own at UI scale "
		.. ns.LAYOUT_SCALE .. ", then the game reloads and the setup carries on here.")
	local suggested = ns.SuggestedLayout()
	f.psSuggested = suggested
	f.psLayout, f.psChoice = {}, {}
	local pad, w, list = f.psPad, f.BodyWidth, ns.LAYOUTS
	local perRow = 3
	local rows = math.ceil(#list / perRow)
	local cw = math.floor((w - (perRow - 1) * CARD_GAP) / perRow)
	-- The thumbnail's height from the width, both cut down while the rows run past the room.
	local th = math.floor(cw * 9 / 16 + 0.5)
	local fit = math.floor((CARDS_ROOM - (rows - 1) * CARD_GAP) / rows) - CARD_FOOT
	if th > fit then th, cw = fit, math.floor(fit * 16 / 9) end
	local ch = th + CARD_FOOT
	local top = p.y
	for i, l in ipairs(list) do
		local row, col = math.floor((i - 1) / perRow), (i - 1) % perRow
		-- A short last row centred under the full ones.
		local inRow = math.min(perRow, #list - row * perRow)
		local x0 = math.floor((w - inRow * cw - (inRow - 1) * CARD_GAP) / 2)
		local c = CreateFrame("Frame", nil, p)
		c:SetSize(cw, ch)
		c:SetPoint("TOPLEFT", p, "TOPLEFT", pad + x0 + col * (cw + CARD_GAP), -(top + row * (ch + CARD_GAP)))
		local thumb = ns.LayoutWireframe(c, cw, th)
		thumb:SetPoint("TOPLEFT", c, "TOPLEFT", 0, 0)
		thumb:SetPreset(l.key)
		-- What it gives: the card's tooltip (the full help is in the question after).
		local tip = PICK[l.key] or l.help
		c:EnableMouse(true)
		c:SetScript("OnEnter", function(self) W.Tooltip(self, "ANCHOR_RIGHT", l.label, { tip }) end)
		c:SetScript("OnLeave", function(self) W.HideTooltip(self) end)
		local b = W.Button(c, "Use", function() ns.AskLayout(l.key, function() resumeAt(LAYOUT + 1) end) end,
			{ primary = l.key == suggested, width = USE_W })
		b:SetWidth(USE_W)
		b:SetPoint("BOTTOMRIGHT", c, "BOTTOMRIGHT", 0, 0)
		local name = W.Text(c, "label", "text")
		name:SetWidth(cw - USE_W - 8)
		name:SetText(l.label)
		local tag
		if l.key == suggested then
			name:SetPoint("TOPLEFT", thumb, "BOTTOMLEFT", 0, -6)
			tag = W.Text(c, "small", "accent")
			tag:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 0, -1)
			tag:SetWidth(cw - USE_W - 8)
			tag:SetText("Suggested for you")
		else
			name:SetPoint("LEFT", b, "LEFT", -(cw - USE_W), 0)
		end
		f.psLayout[l.key] = b
		f.psChoice[l.key] = { button = b, name = name, tag = tag, thumb = thumb, tip = tip, card = c }
	end
	p.y = top + rows * ch + (rows - 1) * CARD_GAP + 16
	f.psKeepLayout = h.action("Keep my current layout", "Nothing moves. The Layout tab in the settings has these any time.", "Keep mine",
		function() done[LAYOUT] = true; show(LAYOUT + 1) end)
	return p
end

-- 2: the game's options that suit this UI (Layouts.lua's ns.GAME_CVARS), one per line, set live.
local function gamePage()
	local p, h = page()
	h.intro("Apply sets these at once, no reload. Each stays the game's own option: change it back in the game's settings.")
	for _, c in ipairs(ns.GAME_CVARS) do
		if c[3] and GetCVar(c[1]) ~= nil then h.item(c[3]) end
	end
	h.gap(10)
	f.psGameSettings = h.action("Set the game up for this UI", "Only the options this client has.", "Apply", function()
		if ns.ApplyGameSettings() > 0 then done[2] = true; nav() end
	end)
	return p
end

-- 3: Polestar's chat and loot feed, and a chat window for loot (Chat.lua; it reloads).
local function chatPage()
	local p, h = page()
	for _, key in ipairs(CHAT_ORDER) do
		if ns.modules[key] then h.module(key) end
	end
	h.gap(4)
	f.psLootChat = h.action("A chat window for loot, money, XP and reputation",
		"At the bottom right, the main chat's mirror; the damage meter swaps in over it during fights. A reload finishes it.",
		"Make it", function()
			W.Modal({ title = "Make a loot window?",
				text = "A chat window at the bottom right takes your loot, money, currency, skill, experience, honour and reputation lines; your other windows stop showing them. A reload finishes it, then the setup carries on.",
				action = "Make it and reload",
				onAccept = function()
					if ns.modules.chat.MakeLootWindow() then resumeAt(CHAT + 1); ReloadUI() end
				end })
		end)
	return p
end

local function modulesPage(hud)
	local p, h = page()
	h.intro(hud and "On: Polestar draws it, in its look. Off: the game's own." or "On: Polestar's window. Off: the game's own.")
	for _, key in ipairs(ns.order) do
		if (ns.ModuleTab(key) == "HUD") == hud and not CHAT_KEYS[key] then h.module(key) end
	end
	if hud then
		h.section("Fading")
		h.row("Fade the HUD", "The unit frames and action bars fade while nothing is going on, the minimap, experience bars, micro menu and bag bar in combat, each to 40%; pointing at one brings it back. The sliders are on the HUD tab.",
			ns.Fader.On, function(v) PolestarUIDB.hudFade = v; ns.Fader.Update(true) end)
		h.row("Micro menu and bag bar on hover only", "Both stay hidden until you point at their corner (under the chat in the layouts).",
			ns.Fader.HoverOnly, function(v) PolestarUIDB.hoverBars = v; ns.Fader.Update(true) end)
	end
	return p
end

-- 6: docking, then a summary of the choices (painted on each show) and where to change them.
local function finishPage()
	local p, h = page()
	h.row("Dock windows", "On: the windows line up from the top left as the game's do. Off: drag each where you like.",
		ns.Docked, function(v) ns.SetDocked(v) end)
	h.section("Your setup")
	f.psSummary = {}
	-- Measured on a stand-in line: summary() writes them.
	for i = 1, 5 do f.psSummary[i] = h.item("-") end
	h.gap(10)
	h.intro("Change any of it later: /pui opens the settings, /pui setup brings this back.")
	f.psReloadNote = h.intro("Some windows go back to the game's after a reload: Finish reloads.")
	return p
end

local function summary()
	local preset = PolestarUIDB.layoutPreset and ns.LayoutPreset(PolestarUIDB.layoutPreset)
	local chat = ns.modules.chat
	local loot = chat and chat.LootWindow and chat.LootWindow()
	local n = { [true] = { 0, 0 }, [false] = { 0, 0 } }
	for _, key in ipairs(ns.order) do
		local c = n[ns.ModuleTab(key) == "HUD"]
		c[2] = c[2] + 1
		if ns.Enabled(key) then c[1] = c[1] + 1 end
	end
	local lines = {
		"Screen layout: " .. (preset and preset.label or "your own"),
		"Game settings: " .. (PolestarUIDB.gameSettings and "set for this UI" or "as they were"),
		"Loot window: " .. (loot and "yes, at the bottom right" or "none"),
		("Windows: %d of %d Polestar's"):format(n[false][1], n[false][2]),
		("HUD: %d of %d parts Polestar's"):format(n[true][1], n[true][2]),
	}
	for i, t in ipairs(f.psSummary) do t:SetText(lines[i]) end
	f.psReloadNote:SetShown(needsReload())
end

local BUILD = { layoutPage, gamePage, chatPage, function() return modulesPage(false) end, function() return modulesPage(true) end, finishPage }

local function build()
	f = ns.Shell(NAME, { width = 660, height = 580, sidebar = 0 })
	ns.WindowTitle(f, "Polestar: UI setup")
	-- Off Polestar's layer (W.Shell's parent), which hiding Polestar hides: the addon opens it (first run,
	-- /pui setup), so it shows while Polestar is hidden too. Before CloseOnEscape, which skips a window under
	-- the hidden layer.
	ns.OffLayer(f)
	ns.Plain(f)
	ns.Compact(f)
	Polestar.CloseOnEscape(NAME)
	f.Search:Hide()
	switches, f.psSwitch, f.psPages = {}, {}, {}
	W.ShellTitle(f, STEPS[1].title, "")
	nav()
	footer()
	for i, make in ipairs(BUILD) do f.psPages[i] = make() end
	-- Closed by the player (the close button, Escape, "All settings…"): not asked again. A hidden parent
	-- (Alt+Z, a cinematic) also runs OnHide, the window itself still shown. A reload asked for from a step
	-- resumes by setupStep either way.
	f:HookScript("OnHide", function(self) if not self:IsShown() then markSeen() end end)
	return f
end

-- Step `n`: its page, title, tabs and footer.
function show(n)
	step = math.max(1, math.min(LAST, n))
	local s = STEPS[step]
	for i, p in ipairs(f.psPages) do p:SetShown(i == step) end
	f.psStep = step
	W.ShellTitle(f, s.title, ("Step %d of %d. %s"):format(step, LAST, s.sub))
	nav()
	footer()
	for _, sw in ipairs(switches) do sw:Refresh() end
	if step == LAST then summary() end
	local p = f.psPages[step]
	p:SetHeight(p.y)
	W.ShellBody(f, p.y + 12)
	W.ScrollTo(f.Scroll, 0)
end

-- Opens it at step `at`, else where a reload left it (PolestarUIDB.setupStep, the steps before it done),
-- else where it was closed, else the first.
function ns.ShowSetup(at)
	f = f or build()
	local saved = PolestarUIDB.setupStep
	PolestarUIDB.setupStep = nil
	if saved then for i = 1, saved - 1 do done[i] = true end end
	show(at or saved or step)
	f:Show()
end

-- Due: this version not finished or closed yet, or a setup a reload interrupted.
local function wanted()
	return (PolestarUIDB.setupSeen or 0) < SETUP_VERSION or PolestarUIDB.setupStep ~= nil
end

-- Opens it if due and nothing is in the way; else the next try is the end of
-- what blocks it (the fight, the Welcome, What's new, the clash prompt).
local function try()
	-- Already open (not yet marked): a later retry event leaves it as it is.
	if not due or not wanted() or (f and f:IsShown()) or InCombatLockdown() then return end
	local UI = Polestar.UI
	if UI and UI.Welcome and UI.Welcome.Busy and UI.Welcome.Busy() then return end
	if UI and UI.WhatsNew and UI.WhatsNew.IsShown and UI.WhatsNew.IsShown() then return end
	local c = ns.clashBody
	if c and c:IsShown() then
		if not c.psSetupWaits then c.psSetupWaits = true; c:HookScript("OnHide", try) end
		return
	end
	ns.ShowSetup()
end

Polestar.OnLogin(function()
	if ns.tooOld then return end
	-- Under the gamepad UI every module starts off: nothing to choose unasked.
	if not wanted() or Polestar.GamepadUI() then return end
	Polestar.RegisterEvent("PLAYER_REGEN_ENABLED", try)
	Polestar.On("WELCOME_CLOSED", try)
	Polestar.On("WHATSNEW_CLOSED", try)
	C_Timer.After(4, function() due = true; try() end)
end)
