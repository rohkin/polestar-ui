-- How a window opens without running stock code: the secure hover button,
-- key bindings and micro button doors, NPC interactions, and the bags that
-- open with an NPC window.

local ADDON, ns = ...

-- One secure button of ours over the hovered target (a spell row, a gear
-- slot), out of combat, for the clicks the game protects (docs/CLIENT.md,
-- rule 4). It hangs off UIParent above the window's strata, and hides as the
-- mouse leaves, the target moves (a scroll, the dock sliding its window) or
-- hides, or combat starts.
-- A drag keeps it shown, and a press keeps it on the pressed target, until
-- release (rule 9). `o`:
--   enter(t), pickup(t): the target's hover and drag;
--   attrs(over, t): its secure attributes;
--   stale(t): also hide when true (optional);
--   setup(over): extra scripts, added with HookScript (optional).
-- Returns place(t), for the target's OnEnter.
function ns.Overlay(name, o)
	local over
	local function place(t)
		if InCombatLockdown() then return end
		if not over then
			over = CreateFrame("Button", name, UIParent, "SecureActionButtonTemplate")
			over:RegisterForClicks("LeftButtonUp", "RightButtonUp")
			over:RegisterForDrag("LeftButton")
			over:EnableMouse(true)
			over:SetAttribute("useOnKeyDown", false)
			local function release(self)
				self.psDragging, self.psPressed = nil, nil
				if not InCombatLockdown() and not self:IsMouseOver() then self:Hide() end
			end
			over:SetScript("OnMouseDown", function(self, button)
				if button == "LeftButton" then self.psPressed = self.psTarget end
			end)
			-- During a drag the release is the drag's: OnDragStop ends it.
			over:SetScript("OnMouseUp", function(self) if not self.psDragging then release(self) end end)
			over:SetScript("OnDragStart", function(self)
				self.psDragging = true
				o.pickup(self.psPressed or self.psTarget)
			end)
			over:SetScript("OnDragStop", release)
			over:SetScript("OnEnter", function(self) o.enter(self.psTarget) end)
			over:SetScript("OnLeave", function(self)
				Polestar.Widgets.HideTooltip()
				if not InCombatLockdown() and not self.psDragging and not self.psPressed then self:Hide() end
			end)
			over:SetScript("OnHide", function(self)
				self.psDragging, self.psPressed = nil, nil
				self.psTarget:UnlockHighlight()
			end)
			over:SetScript("OnUpdate", function(self)
				local t = self.psTarget
				if InCombatLockdown() then return end
				if not t:IsVisible() or t:GetTop() ~= self.psTop or t:GetLeft() ~= self.psLeft or (o.stale and o.stale(t)) then self:Hide() end
			end)
			Polestar.RegisterEvent("PLAYER_REGEN_DISABLED", function() over:Hide() end)
			if o.setup then o.setup(over) end
		end
		if over.psPressed then return end
		if over.psTarget and over.psTarget ~= t then over.psTarget:UnlockHighlight() end
		over.psTarget, over.psTop, over.psLeft = t, t:GetTop(), t:GetLeft()
		local k = t:GetEffectiveScale() / UIParent:GetEffectiveScale()
		over:ClearAllPoints()
		over:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", t:GetLeft() * k, t:GetTop() * k)
		over:SetSize(t:GetWidth() * k, t:GetHeight() * k)
		-- Above the window's strata: in it, a level higher, the game still gave
		-- the target the mouse.
		over:SetFrameStrata("DIALOG")
		over:SetFrameLevel(t:GetFrameLevel() + 20)
		o.attrs(over, t)
		t:LockHighlight() -- the target's hover wash, now under the button
		over:Show()
	end
	return place
end

-- A replaced window's doors that run no stock code (docs/CLIENT.md, rule 8):
-- each binding's keys click a button of ours (override bindings, set out of
-- combat), and an invisible secure button of ours lies over the micro button
-- while it is shown and enabled: a click opens ours, a shift-click clicks the
-- micro button from secure code, which opens the stock window untainted.
-- `actions` maps a binding name to its click. Only a module switched on
-- (ns.Enabled(`module`)) takes its doors; switched off, they are the game's.
local keyOwner, keyButtons, keySig = CreateFrame("Frame"), {}, nil
local function bindKeys()
	if InCombatLockdown() then return ns.AfterCombat(bindKeys, "bindKeys") end
	local sig = {}
	for action, d in pairs(keyButtons) do
		if ns.Enabled(d.module) then sig[#sig + 1] = action .. "=" .. table.concat({ GetBindingKey(action) }, ",") end
	end
	table.sort(sig)
	sig = table.concat(sig, ";")
	-- Only on a change: setting overrides fires UPDATE_BINDINGS again.
	if sig == keySig then return end
	keySig = sig
	ClearOverrideBindings(keyOwner)
	for action, d in pairs(keyButtons) do
		if ns.Enabled(d.module) then
			for _, key in ipairs({ GetBindingKey(action) }) do SetOverrideBindingClick(keyOwner, false, key, d.name) end
		end
	end
end
ns.BindKeys = bindKeys -- ns.Switch (Core/WindowMenu.lua) binds again as a module goes on or off

-- Our secure overlay over one micro button: its place, layer and visibility.
local function microDoor(module, micro, o)
	local on = ns.Enabled(module) and micro:IsVisible() and micro:IsEnabled()
	if on then
		local k = micro:GetEffectiveScale() / UIParent:GetEffectiveScale()
		local x, y, w, h = micro:GetLeft() * k, micro:GetBottom() * k, micro:GetWidth() * k, micro:GetHeight() * k
		-- Against what was set, not GetWidth: the client may round it.
		if x ~= o.psX or y ~= o.psY or w ~= o.psW or h ~= o.psH then
			o.psX, o.psY, o.psW, o.psH = x, y, w, h
			o:ClearAllPoints()
			o:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x, y)
			o:SetSize(w, h)
		end
	end
	-- Above the micro button, wherever Edit Mode or the bar puts it.
	if on and (o:GetFrameStrata() ~= micro:GetFrameStrata() or o:GetFrameLevel() <= micro:GetFrameLevel()) then
		o:SetFrameStrata(micro:GetFrameStrata())
		o:SetFrameLevel(micro:GetFrameLevel() + 10)
	end
	o:SetShown(on)
end

local microDoors, microDriver = {}
function ns.Doors(module, name, actions, micro, onMicro)
	for action, fn in pairs(actions) do
		local b = CreateFrame("Button", "PolestarUI" .. name .. action, UIParent)
		b:SetScript("OnClick", function() fn() end)
		keyButtons[action] = { module = module, name = b:GetName() }
	end
	if not keySig then
		Polestar.RegisterEvent("UPDATE_BINDINGS", bindKeys)
	end
	keySig = false
	bindKeys()
	if not micro then return end
	ns.modules[module].micro = micro
	local o = CreateFrame("Button", "PolestarUI" .. name .. "Micro", UIParent, "SecureActionButtonTemplate")
	o:RegisterForClicks("LeftButtonUp")
	o:SetAttribute("useOnKeyDown", false)
	o:SetAttribute("shift-type1", "click")
	o:SetAttribute("clickbutton", micro)
	o:SetScript("PostClick", function() if not IsShiftKeyDown() then onMicro() end end)
	o:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(micro.tooltipText or "")
		ns.TooltipHint("Shift-click for the game's own window.")
		GameTooltip:Show()
	end)
	o:SetScript("OnLeave", function() GameTooltip:Hide() end)
	-- Our own frame, not the micro button's child, nor anchored to it: a secure
	-- frame anchored to a frame makes that frame protected, and the game's own
	-- Enable() of the micro button was then blocked in combat (docs/CLIENT.md,
	-- rule 10). A driver places it over the button by position, out of combat
	-- only (a secure button cannot be shown or moved in combat).
	microDoors[#microDoors + 1] = { module = module, micro = micro, o = o }
	-- Hovering it is hovering the micro menu (its "On hover only" fade, Fader.lua).
	if ns.Fader then ns.Fader.Link(o, "micromenu") end
	if microDriver then return end
	-- One driver for every door: no hook tells us the micro bar moved (Edit Mode, the bar's layout).
	microDriver = CreateFrame("Frame", nil, UIParent)
	microDriver:SetScript("OnUpdate", function()
		if InCombatLockdown() then return end
		for _, d in ipairs(microDoors) do microDoor(d.module, d.micro, d.o) end
	end)
end

-- An NPC window (docs/DESIGN.md, "NPC windows: how they open"): the stock
-- window ends the interaction as it hides, so it is never opened. Ours takes
-- the interaction `types` from the game's manager (RegisterPlayerInteraction,
-- its own API, replacing the stock entry) and opens through ns.Show(key);
-- the routes Forever also sends through GameEvent (`o.internal`, event names)
-- are stopped. Ours is `o.frame` (its global name); closed by the player it
-- ends the interaction (`o.close`, the stock close call), closed by the game
-- it does not end it again. `o.bags` opens the bags with it and closes them
-- after, as the stock window did. `o.events = { show, hide }`: game events
-- that open and close it too (a route stopped in `o.internal`), for a client
-- that sends only those; when both routes fire it opens and closes once.
-- Call it from the module's Enable.
function ns.Interaction(key, types, o)
	-- The preview loads the interaction manager only in NPC scenes.
	if not RegisterPlayerInteraction then return end
	for _, e in ipairs(o.internal or {}) do GameEvent.UnregisterInternalEvent(e) end
	local hooked, ended
	local function shown() return _G[o.frame] and _G[o.frame]:IsShown() end
	local info = {
		frame = o.frame,
		showFunc = function()
			-- Already open (the other route came first): not opened again.
			if shown() then return end
			ns.Show(key)
			local f = _G[o.frame]
			-- Not opened: end the interaction, as the stock show does.
			if not (f and f:IsShown()) then return o.close() end
			if not hooked then
				hooked = true
				f:HookScript("OnHide", function(self)
					if o.bags then ns.CloseBags(self) end
					if not ended then o.close() end
					ended = nil
				end)
			end
			if o.bags then ns.OpenBags(f) end
		end,
		hideFunc = function()
			ended = true
			_G[o.frame]:Hide()
			ended = nil
		end,
	}
	for _, t in ipairs(types) do RegisterPlayerInteraction(t, info) end
	if o.events then
		Polestar.RegisterEvent(o.events[1], function() if not shown() then info.showFunc() end end)
		Polestar.RegisterEvent(o.events[2], function() if shown() then info.hideFunc() end end)
	end
end

-- The bags an NPC window opens and closes with it (ns.Interaction's o.bags),
-- `f` their opener as the stock FRAME_THAT_OPENED_BAGS: ours while the Bags
-- module is on (Modules/Bags.lua), else the game's.
local function ourBags()
	local m = ns.modules.bags
	return m and m.ready and ns.Enabled("bags") and m
end
function ns.OpenBags(f)
	local m = ourBags()
	if m then m.Open(f) else OpenAllBags(f) end
end
function ns.CloseBags(f)
	local m = ourBags()
	if m then m.Close(f) else CloseAllBags(f) end
end
