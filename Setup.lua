-- The first-run setup page: one window of switches, which windows and HUD
-- parts are Polestar's, plus docking. On a first install (no saved data,
-- ns.fresh) it opens once, 4 s after login, when nothing else is in the way
-- (combat, Polestar's Welcome or What's new, the clash prompt); /pui setup
-- and the settings' "Set Polestar: UI up again" open it any time.
-- PolestarUIDB.setupSeen: below SEEN, it is still due.

local ADDON, ns = ...
if ns.tooOld then return end

local W = Polestar.Widgets
local NAME, SEEN = "PolestarUISetup", 1
local f, switches, due

-- A switch flipped off a reloadOff module that had started: only /reload gives it back to the game.
local function needsReload()
	for _, key in ipairs(ns.order) do
		local m = ns.modules[key]
		if m.reloadOff and m.psStarted and not ns.Enabled(key) then return true end
	end
	return false
end

local function footer()
	local reload = needsReload()
	ns.Footer(f, { { label = "All settings…", onClick = function() f:Hide(); ns.ShowSettings() end } },
		{ { label = reload and "Reload" or "Done", onClick = function() if reload then ReloadUI() else f:Hide() end end, opts = { primary = true } } })
end

local function build()
	f = ns.Shell(NAME, { width = 620, height = 560, sidebar = 0 })
	ns.Plain(f)
	Polestar.CloseOnEscape(NAME)
	W.ShellTitle(f, "Welcome to Polestar: UI", "Choose which windows and HUD parts are Polestar's. Change any later with /pui.")
	W.ShellTabs(f, nil)
	switches = {}
	footer()
	local body, pad, w = f.Body, W.SHELL.pad, f.BodyWidth
	local y = 0
	local function section(title)
		local h = W.SectionHeader(body)
		h.Text:SetText(title)
		h:SetPoint("TOPLEFT", body, "TOPLEFT", pad, -y)
		h:SetWidth(w)
		y = y + h:GetHeight() + 8
	end
	local function row(label, help, get, set)
		local text = W.Text(body, "label", "text")
		text:SetPoint("TOPLEFT", body, "TOPLEFT", pad, -y)
		text:SetWidth(w - 60)
		text:SetJustifyH("LEFT")
		text:SetWordWrap(true)
		text:SetText(label)
		local note = W.Text(body, "small", "textMuted")
		note:SetPoint("TOPLEFT", text, "BOTTOMLEFT", 0, -2)
		note:SetWidth(w - 60)
		note:SetJustifyH("LEFT")
		note:SetWordWrap(true)
		note:SetText(help)
		local sw = W.Switch(body, get, function(v) set(v); footer() end)
		sw:SetPoint("TOPRIGHT", body, "TOPLEFT", pad + w, -y)
		switches[#switches + 1] = sw
		y = y + math.ceil(text:GetStringHeight()) + 2 + math.ceil(note:GetStringHeight()) + 14
		return sw
	end
	f.psSwitch = {}
	local function modules(hud)
		for _, key in ipairs(ns.order) do
			if (ns.ModuleTab(key) == "HUD") == hud then
				local sw = row(ns.LABELS[key] or key, ns.ModuleHelp(key),
					function() return ns.Enabled(key) end, function(v) ns.SetModule(key, v, true) end)
				if ns.modules[key].blockedBy then ns.SetEnabled(sw, false, ns.ModuleHelp(key)) end
				f.psSwitch[key] = sw
			end
		end
	end
	section("Windows")
	modules(false)
	section("HUD")
	modules(true)
	row("Fade the HUD", "The unit frames and action bars fade while nothing is going on, the minimap, experience bars, micro menu and bag bar in fights, each to 40%; pointing at one brings it back. The sliders are on the HUD tab.",
		ns.Fader.On, function(v) PolestarUIDB.hudFade = v; ns.Fader.Update(true) end)
	section("Docking")
	row("Dock windows", "On: the windows line up from the top left as the game's do. Off: drag each where you like.",
		ns.Docked, function(v) ns.SetDocked(v) end)
	W.ShellBody(f, y + 12)
	return f
end

function ns.ShowSetup()
	PolestarUIDB.setupSeen = SEEN
	f = f or build()
	for _, sw in ipairs(switches) do sw:Refresh() end
	footer()
	f:Show()
end

-- Opens it if due and nothing is in the way; else the next try is the end of
-- what blocks it (the fight, the Welcome, What's new, the clash prompt).
local function try()
	if not due or PolestarUIDB.setupSeen >= SEEN or InCombatLockdown() then return end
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
	-- Accounts from before the setup page never get it unasked.
	if PolestarUIDB.setupSeen == nil then PolestarUIDB.setupSeen = ns.fresh and 0 or SEEN end
	-- Under the gamepad UI every module starts off: nothing to choose unasked.
	if PolestarUIDB.setupSeen >= SEEN or Polestar.GamepadUI() then return end
	Polestar.RegisterEvent("PLAYER_REGEN_ENABLED", try)
	Polestar.On("WELCOME_CLOSED", try)
	Polestar.On("WHATSNEW_CLOSED", try)
	C_Timer.After(4, function() due = true; try() end)
end)
