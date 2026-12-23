-- Switching a window between Polestar's and the game's: ns.Switch, the "..."
-- menu with "Use game window", the button over a stock window that switches
-- back, and the /pui slash command.

local ADDON, ns = ...

local say, blocked, bindKeys = ns.Say, ns.Blocked, ns.BindKeys

-- A window as Polestar's (on) or the game's (off), saved per window in
-- PolestarUIDB.modules. Live: switched off, ours closes and its doors (keys,
-- micro button, toggle hook) are the game's again at once; switched on, they
-- are ours (Enable runs the first time). A module whose stock routing we
-- stopped (reloadOff) is the game's again only after /reload. Never in
-- combat: the doors' override bindings and secure buttons cannot change then.
-- `quiet`: no chat line (the setup page says it itself).
function ns.Switch(key, on, quiet)
	local m = ns.modules[key]
	if ns.tooOld then return print(ns.NEEDS) end
	if InCombatLockdown() then return say("windows cannot switch in combat; try again after it.") end
	if on and blocked(key) then return end
	PolestarUIDB.modules[key] = on
	if ns.WatchStock then ns.WatchStock() end
	if on and not m.psStarted then
		m.psStarted = true
		m.Enable()
	elseif not on and m.reloadOff and m.psStarted then
		return quiet or say(key .. ": the game's window after /reload.")
	elseif m.Apply and m.psStarted then
		m.Apply()
	end
	if not on and m.psFrame then m.psFrame:Hide() end
	bindKeys()
	if quiet then return end
	-- noStock: a module with no game counterpart (the loot feed) is simply on or off.
	local what = m.noStock and (on and "on" or "off") or ((on and "Polestar's " or "the game's ") .. (m.noun or "window"))
	say(key .. ": " .. what .. " (/pui " .. key .. (on and " off" or " on") .. " to switch back).")
end

local function stateOf(key)
	if ns.Enabled(key) then return "on" end
	if ns.modules[key].blockedBy then return "off while " .. ns.modules[key].blockedBy .. " is loaded" end
	return ns.modules[key].reloadOff and ns.modules[key].psStarted and "off after /reload" or "off"
end

-- The window's menu ("..."), Polestar's own (W.ShowMenu, as on the guide
-- window), left of the close button; the Menu scale (button or slider) moves left of it.
-- `options`: the window's own items (or a function(button) returning them),
-- first, a divider, then "Use game window".
-- "Use game window" closes ours and opens the game's window in its place. Our
-- code must not open it (rule 8), and a menu row is Polestar's, not secure: a
-- secure button of ours (PolestarUIGameWindow) lies over that row, placed by
-- position out of combat. Its PreClick switches the window off (ours closes,
-- the keys and micro button are the game's again); then its secure action
-- clicks the game's micro button, which opens the game's window from secure
-- code, as the micro overlays' shift-click does (ns.Doors). A window with no
-- micro button (Social) or that waits for /reload (NPC windows, crafting)
-- keeps the plain row: switched off, its keys open the game's window.
local gameDoor
local function gameMicro(key)
	local m = ns.modules[key]
	local micro = m.micro
	return not m.reloadOff and micro and micro:GetName() and micro
end
local function gameWindowDoor()
	local o = CreateFrame("Button", "PolestarUIGameWindow", UIParent, "SecureActionButtonTemplate")
	o:RegisterForClicks("LeftButtonUp")
	o:SetAttribute("useOnKeyDown", false)
	o:SetAttribute("type1", "macro")
	o:SetScript("PreClick", function(self)
		Polestar.Widgets.HideMenu()
		ns.Switch(self.psKey, false)
	end)
	local function row(script) return function() local r = o.psRow; if r and r:GetScript(script) then r:GetScript(script)(r) end end end
	o:SetScript("OnEnter", row("OnEnter"))
	o:SetScript("OnLeave", row("OnLeave"))
	o:Hide()
	-- Over the menu's row while it shows; out of combat only (a secure button
	-- cannot move or hide in combat; its macro does nothing there). Runs only
	-- while a window menu is open (ns.WindowMenu starts it): the first pass
	-- with no row, out of combat, hides the button and stops.
	o.psDriver = CreateFrame("Frame", nil, UIParent)
	o.psTick = function(self)
		if InCombatLockdown() then return end
		local menu, r = PolestarMenu
		for _, x in ipairs(menu and menu:IsVisible() and menu.rows or {}) do
			if x:IsVisible() and x.psItem == o.psItem then r = x end
		end
		o.psRow = r
		if not (r and r:GetLeft()) then
			o:Hide()
			return self:SetScript("OnUpdate", nil)
		end
		local k = r:GetEffectiveScale() / UIParent:GetEffectiveScale()
		o:ClearAllPoints()
		o:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", r:GetLeft() * k, r:GetBottom() * k)
		o:SetSize(r:GetWidth() * k, r:GetHeight() * k)
		o:SetFrameStrata(menu:GetFrameStrata())
		o:SetFrameLevel(r:GetFrameLevel() + 5)
		o:Show()
	end
	return o
end

-- A window's name in a game-art title bar (ns.WindowTitle) where its module's
-- settings label (ns.LABELS, Settings.lua: loaded after the modules, set by
-- the time a window is built on its first Show) reads oddly as one.
local WINDOW_TITLES = { map = "World map", questdialog = "Quest" }

function ns.WindowMenu(f, key, options)
	local W = Polestar.Widgets
	local m = ns.modules[key]
	m.psFrame = f
	ns.WindowTitle(f, WINDOW_TITLES[key] or (ns.LABELS and ns.LABELS[key]) or key)
	local b = W.IconButton(f.Header, "menu", 28, "Menu", function(self)
		if W.MenuShown(self) then return W.HideMenu() end
		local items = {}
		for _, it in ipairs(type(options) == "function" and options(self) or options or {}) do items[#items + 1] = it end
		if ns.ShowSettings and Polestar.UI then -- Settings.lua: our page in Polestar's settings (no Polestar.UI: the preview)
			items[#items + 1] = { text = "Settings\226\128\166", icon = "gear", onClick = function() ns.ShowSettings(key) end,
				tip = "Polestar: UI's page in Polestar's settings." }
		end
		if #items > 0 then items[#items + 1] = { separator = true } end
		local micro = gameMicro(key)
		local item = { text = "Use game window", icon = "window", onClick = function() ns.Switch(key, false) end,
			tip = (m.reloadOff and "After /reload, the game's own window opens in its place."
				or micro and "Closes this one and opens the game's own window in its place."
				or "Its keys open the game's own window from now on.")
				.. " Type /pui " .. key .. " on to come back."
				-- The micro door's shift-click (ns.Doors): here, not as a greyed row of the window's own.
				.. (m.micro and " To open the game's window just once, shift-click its micro button." or "") }
		items[#items + 1] = item
		if micro and not InCombatLockdown() then
			gameDoor = gameDoor or gameWindowDoor()
			gameDoor.psKey, gameDoor.psItem = key, item
			gameDoor:SetAttribute("macrotext", "/click [nocombat] " .. micro:GetName())
			gameDoor.psDriver:SetScript("OnUpdate", gameDoor.psTick)
		end
		W.ShowMenu(self, items, { minWidth = #items > 1 and 200 or nil, short = true })
	end, 14)
	local t = f.HeaderTools
	local function place()
		b:ClearAllPoints()
		if f.Close:IsShown() then
			b:SetPoint("RIGHT", f.Close, "LEFT", -4, 0)
		else
			b:SetPoint("TOPRIGHT", f.Header, "TOPRIGHT", -W.SHELL.pad, -12)
		end
		t:ClearAllPoints()
		t:SetPoint("RIGHT", b, "LEFT", rawget(f, "psScaleButton") and -4 or -14, 0)
	end
	hooksecurefunc(t, "Place", place) -- the shell places the scale again on a theme change
	place()
	f.psMenu = b
end

if not Polestar.GamepadUI() then
	-- On a stock window shown in place of ours (switched off), a small button
	-- of ours above its top right corner switches back. It is ours, on
	-- UIParent, placed by position: nothing is added to, hooked on or anchored
	-- to the stock frame, which is only read (docs/CLIENT.md, rule 10). Not
	-- shown when there is no room above it (a maximised map).
	-- Clicked, the stock window closes and ours opens in its place. Our code
	-- must not hide it (rules 1, 8, 14), so the click is a secure button of
	-- ours (PolestarUISwitch<key>) over the drawn one, clicking the stock
	-- window's own close button from secure code, as the micro overlays'
	-- shift-click does (ns.Doors); then ours switches on and opens. Not for a
	-- window whose closing ends what it shows (reloadOff: NPC windows,
	-- crafting): that one stays open, and ours opens from the next time.
	-- Hidden in combat, when the switch is refused: as the fight starts (rule
	-- 4), not by a state driver, which shows it again on each pass after our
	-- Hide.
	-- key -> { key, m, stock = m.stock, b = the drawn button, o = the secure
	-- one (both made when first needed), up = they show, x, y, w, h, strata =
	-- where o was put }; `off`: those whose window is the game's now.
	local entries, off = {}, {}
	-- Its close button: the frame's own (PortraitFrameTemplate), else its
	-- border's (the world map's is on BorderFrame; WorldMapFrame.CloseButton is
	-- set only for the gamepad). rawget: the parentKey fields, not methods.
	local function closeButton(fr)
		local border = rawget(fr, "BorderFrame")
		return rawget(fr, "CloseButton") or border and rawget(border, "CloseButton") or nil
	end
	local function useOurs(key)
		ns.Switch(key, true)
		if not ns.Enabled(key) then return end
		local fr = ns.modules[key].stock()
		if fr and fr:IsShown() then return say(key .. ": Polestar's window from the next time it opens.") end
		ns.Show(key)
	end
	local function hide(e)
		e.b:Hide()
		if InCombatLockdown() then return end
		e.o:Hide()
		e.up = false
	end
	local function make(e)
		local key = e.key
		e.b = Polestar.Widgets.Button(UIParent, "Polestar", nil, { height = 22, icon = "emblem" })
		local o = CreateFrame("Button", "PolestarUISwitch" .. key, UIParent, "SecureActionButtonTemplate")
		o:RegisterForClicks("LeftButtonUp")
		o:SetAttribute("useOnKeyDown", false)
		o:SetScript("PostClick", function() useOurs(key) end)
		o:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetText("Use Polestar's window")
			ns.TooltipHint("Closes this one and opens Polestar's; its keys and micro button open Polestar's from now on. Or type /pui " .. key .. " on.")
			GameTooltip:Show()
		end)
		o:SetScript("OnLeave", function() GameTooltip:Hide() end)
		e.o = o
	end
	-- Both buttons above `fr`, the stock window on screen; anchored again only on a change.
	local function place(e, fr)
		if InCombatLockdown() then return end
		local top = fr:GetTop()
		local k = top and fr:GetEffectiveScale() / UIParent:GetEffectiveScale()
		if not k or top * k + 30 > UIParent:GetTop() then
			if e.up then hide(e) end
			return
		end
		if not e.o then make(e) end
		local b, o, close = e.b, e.o, not e.m.reloadOff and closeButton(fr) or nil
		if o:GetAttribute("clickbutton") ~= close then
			o:SetAttribute("type1", close and "click" or nil)
			o:SetAttribute("clickbutton", close)
		end
		local x, y, w, h, strata = fr:GetRight() * k, top * k + 4, b:GetWidth(), b:GetHeight(), fr:GetFrameStrata()
		if x ~= e.x or y ~= e.y or w ~= e.w or h ~= e.h or strata ~= e.strata then
			e.x, e.y, e.w, e.h, e.strata = x, y, w, h, strata
			b:ClearAllPoints()
			b:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMLEFT", x, y)
			b:SetFrameStrata(strata)
			-- By position, on UIParent: anchored to ours, it would protect it (rule 10).
			o:ClearAllPoints()
			o:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMLEFT", x, y)
			o:SetSize(w, h)
			o:SetFrameStrata(strata)
			o:SetFrameLevel(b:GetFrameLevel() + 5)
		end
		if not e.up then
			e.up = true
			b:Show()
			o:Show()
		end
	end
	-- A stock frame says nothing we may hook when it shows or moves (rule 10),
	-- so this looks each frame, out of combat, while some window is the
	-- game's: only whether each of those shows, its place read only while it
	-- does.
	local watcher = CreateFrame("Frame", nil, UIParent)
	local function tick()
		for i = 1, #off do
			local e = off[i]
			local fr = e.stock()
			if fr and fr:IsVisible() then place(e, fr) elseif e.up then hide(e) end
		end
	end
	local function watch()
		watcher:SetScript("OnUpdate", #off > 0 and not InCombatLockdown() and tick or nil)
	end
	-- Lists the windows that are the game's, takes the buttons off the others,
	-- and starts or stops the watch: at login (blockedBy is set by then) and
	-- on each ns.Switch, the only things that change which those are.
	function ns.WatchStock()
		wipe(off)
		for _, key in ipairs(ns.order) do
			local m, e = ns.modules[key], entries[key]
			if m.stock and not m.blockedBy and not ns.Enabled(key) then
				e = e or { key = key, m = m, stock = m.stock }
				entries[key] = e
				off[#off + 1] = e
			elseif e and e.up then
				hide(e)
			end
		end
		watch()
		return watcher
	end
	-- The event comes before the lockdown: the secure ones can still hide.
	Polestar.RegisterEvent("PLAYER_REGEN_DISABLED", function()
		watcher:SetScript("OnUpdate", nil)
		for _, e in pairs(entries) do if e.up then hide(e) end end
	end)
	Polestar.RegisterEvent("PLAYER_REGEN_ENABLED", watch)

	-- /pui opens our settings; /pui help lists the windows and whether each is
	-- Polestar's; /pui <window> on|off switches it, /pui <window> opens ours;
	-- /pui move and /pui lock open and close Move frames (Movers.lua).
	SLASH_POLESTARUI1 = "/pui"
	SlashCmdList.POLESTARUI = function(msg)
		if ns.tooOld then return print(ns.NEEDS) end
		local key, state = (msg or ""):lower():match("^(%S*)%s*(%S*)")
		if key == "dock" then
			if state == "on" or state == "off" then ns.SetDocked(state == "on") end
			say("windows " .. (ns.Docked() and "dock as the game's do" or "move freely") .. " (/pui dock on|off)")
		elseif key == "bagdock" then
			if state == "on" or state == "off" then ns.SetBagsDocked(state == "on") end
			say("bags " .. (ns.BagsDocked() and "stack as the game's do" or "move freely") .. " (/pui bagdock on|off)")
		elseif key == "move" then
			ns.MoveMode()
		elseif key == "lock" then
			ns.LockMoveMode()
		elseif key == "" then
			ns.ShowSettings()
		elseif key == "setup" then
			ns.ShowSetup()
		elseif key == "meter" then
			ns.Show("damagemeter")
		elseif not ns.modules[key] then
			say("/pui opens the settings, /pui setup the first-run setup, /pui meter shows or hides the damage meter. Windows (on: Polestar's, off: the game's): /pui <window> on|off, /pui dock on|off, /pui bagdock on|off, /pui move (move the bags, loot window and loot feed; also with Edit Mode), /pui lock")
			for _, k in ipairs(ns.order) do say("  " .. k .. ": " .. stateOf(k)) end
		elseif state == "on" or state == "off" then
			ns.Switch(key, state == "on")
		else
			ns.Show(key)
		end
	end
end
