-- Action bars (docs/windows/actionbars.md): the game's own action buttons in
-- Polestar's look, restyled in place, never rebuilt. The bars are Edit Mode
-- systems and the buttons secure: their place, size, rows, icon size, art
-- setting and paging stay the game's and the player's (docs/CLIENT.md, rule
-- 16). On each button only its art changes: the slot and frame art faded
-- with SetAlpha (the game swaps their atlases, which keeps the alpha), the
-- hover faded, the checked glow emptied (its alpha the game writes), the
-- icon unmasked and cropped square, and textures of ours added: a ground, a
-- 1px hairline, the hover wash, an accent wash while pressed or checked and
-- an accent hairline while checked, and Polestar's emblem faint in an empty
-- slot (its icon hidden: the game hides it with no action). The key, count and macro name in
-- Polestar's faces at the game's sizes and colours, the key and count
-- outlined (the count is never read: secret in combat). What the game draws over
-- a button for its states (a cast, a proc, an attack, an equipped item, ...) is
-- Modules/ActionStates.lua's, as is who gets the button's one edge. Cooldowns and
-- the bar art (end caps, dividers: Edit Mode's Hide Bar Art) stay the game's. What is ours is
-- kept in weak tables; no key is written on a stock frame. Buttons the game
-- makes later (the spell flyout, the zone ability, the override bar) are
-- restyled out of combat. Each frame reads only what has no event, the pressed
-- state of the buttons that show; the rest is read when the event the game
-- changes it on fires (SIGNALS).

local ADDON, ns = ...
local Theme = Polestar.Theme
local H = ns.HUD
local States = ns.ButtonStates

local M = { noun = "action bars" }
-- The buttons by name (ActionBar.lua names the bars' buttons; the others are
-- their templates' names), with how many each bar has at most.
local NAMED = {
	{ "ActionButton", 12 }, { "MultiBarBottomLeftButton", 12 }, { "MultiBarBottomRightButton", 12 },
	{ "MultiBarLeftButton", 12 }, { "MultiBarRightButton", 12 }, { "MultiBar5Button", 12 }, { "MultiBar6Button", 12 },
	{ "MultiBar7Button", 12 }, { "PetActionButton", 10 }, { "StanceButton", 10 }, { "PossessButton", 2 },
	{ "MultiCastActionButton", 12 }, { "MultiCastSummonSpellButton" }, { "MultiCastRecallSpellButton" },
	{ "OverrideActionBarButton", 6 }, { "SpellFlyoutPopupButton", 40 },
}
-- ActionButtonTemplate's slot art (UpdateButtonArt shows one or the other).
local SLOT = { "SlotArt", "SlotBackground" }
-- Each with its face and, on ours, its outline (the key and count legible over any icon).
-- FreeSlots: the backpack's free count (the bag bar, Modules/BagBar.lua).
local FONTS = { { "HotKey", "number", "OUTLINE", true }, { "Count", "number", "OUTLINE" }, { "Name", "small" },
	{ "FreeSlots", "number", "OUTLINE" } }
local CROP = 0.08 -- the icon's baked border, cropped as ns.GameIcon does
local LOOK, SHADOW = H.ICONS, 6 -- the HUD look's Icons group (2 px at most while it follows Polestar); the shadow's reach

local looks = setmetatable({}, { __mode = "k" }) -- stock button -> its textures of ours and what it was
local driver, started

local function on() return ns.Enabled("actionbars") end

local tex = ns.HUD.Tex

local function look(b)
	local l = looks[b]
	if l then return l end
	local pet = (b:GetName() or ""):find("^PetActionButton") ~= nil
	local icon = rawget(b, "icon") or rawget(b, "Icon")
	if not icon then return end
	-- An item button's icon also wears ItemButtonMixin:PostOnLoad's rounded `Mask` (the bag bar).
	l = { icon = icon, masks = { rawget(b, "IconMask") or rawget(b, "SquareMask"), b.GetItemButtonIconTexture and rawget(b, "Mask") or nil }, fill = tex(b, "BACKGROUND", -8), wash = tex(b, "OVERLAY", 6),
		hover = tex(b, "HIGHLIGHT"), edges = ns.Hairlines(b, b, function() return tex(b, "OVERLAY", 7) end), fonts = {}, shadow = H.Shadow(b, b, SHADOW), pet = pet }
	l.checked = b.GetCheckedTexture and b:GetCheckedTexture()
	l.atlas = l.checked and l.checked:GetAtlas()
	l.fill:SetAllPoints(b)
	l.wash:SetAllPoints(b)
	l.hover:SetAllPoints(b)
	l.logo = b:CreateTexture(nil, "ARTWORK")
	l.logo:SetTexture(Theme.Media("emblem"))
	l.logo:SetPoint("CENTER", b, "CENTER")
	for _, f in ipairs(FONTS) do
		local fs = rawget(b, f[1])
		if fs then l.fonts[#l.fonts + 1] = { fs = fs, role = f[2], flags = f[3], dot = f[4], stock = { fs:GetFont() }, owner = b, pet = pet } end
	end
	looks[b] = l
	return l
end

-- Pressed (a click or its key) or checked (a stance, an auto-attack, a
-- spell waiting for its target): the accent wash; checked, the accent hairline.
-- The key's range dot (RANGE_INDICATOR, "●"; "•" in some locales), written
-- in place of a missing binding: Fira Sans and Open Sans have no glyph for it
-- (a box), so the dot keeps the game's face. The game compares this text too.
local function dotted(fs)
	local t = fs:GetText()
	return RANGE_INDICATOR ~= nil and ns.Clean(t) == RANGE_INDICATOR
end

-- The game writes the key into a fixed box (ActionButton.lua: SetSize(width - 8, 10)) sized for
-- its narrow Arial, and spells some keys out ("s-Mouse Wheel Up"): in Polestar's wider face they
-- were cut to "s-M…". The box and its text are the game's (rule 16: no SetSize or SetText on it),
-- so a key that does not fit first shrinks (to MIN_KEY); one still too wide is faded (SetAlpha, which
-- the game never writes on it) and a string of ours over it says it short ("sWU", "cM4"), following
-- the stock key's text, shown state and colour (red out of range).
local shorts, petShorts = {}, {} -- button -> its key (an l.fonts entry) while ours says it short
local MIN_KEY = 9 -- the smallest key size; a key that cannot fit at it is cut as the game would
local SHORT = { { "KEY_MOUSEWHEELUP", "Mouse Wheel Up", "WU" }, { "KEY_MOUSEWHEELDOWN", "Mouse Wheel Down", "WD" },
	{ "KEY_BUTTON3", "Middle Mouse", "M3" }, { "KEY_SPACE", "Spacebar", "Sp" }, { "KEY_PAGEUP", "Page Up", "PU" },
	{ "KEY_PAGEDOWN", "Page Down", "PD" }, { "KEY_INSERT", "Insert", "Ins" }, { "KEY_DELETE", "Delete", "Del" } }
for i = 4, 31 do SHORT[#SHORT + 1] = { "KEY_BUTTON" .. i, "Mouse Button " .. i, "M" .. i } end
for i = 0, 9 do SHORT[#SHORT + 1] = { "KEY_NUMPAD" .. i, "Num Pad " .. i, "N" .. i } end
-- The key said short: each spelt-out key name (the client's own string, else the English) as above.
local function shortKey(t)
	for _, k in ipairs(SHORT) do
		local name = rawget(_G, k[1]) or k[2]
		local a, b = t:find(name, 1, true)
		if a then t = t:sub(1, a - 1) .. k[3] .. t:sub(b + 1) end
	end
	return t
end
-- The face on fs at the game's size, shrunk until its text fits w; -> whether it fits.
-- Every face here through H.SetFace: the game writes the count and hotkey texts, secret in
-- combat, and Polestar's next-frame retry compares the text (CLIENT.md rule 22).
local function fit(fs, face, size, flags, w)
	ns.HUD.SetFace(fs, face, size, flags)
	local tw = fs:GetUnboundedStringWidth()
	if w <= 0 or tw <= w then return true end
	local n = math.max(MIN_KEY, math.floor(size * w / tw))
	ns.HUD.SetFace(fs, face, n, flags)
	return n * tw / size <= w
end
-- The string of ours over the faded key: its shown state and colour, as the game's.
-- (The game colours it with SetVertexColor; its text colour is set once, with the face.)
local function follow(f)
	local o, shown = f.over, f.fs:IsShown()
	local r, g, b = f.fs:GetVertexColor()
	if shown == o:IsShown() and r == f.r and g == f.g and b == f.b then return end
	f.r, f.g, f.b = r, g, b
	o:SetShown(shown)
	o:SetVertexColor(r, g, b, 1)
end
local function setFace(f, shown)
	local s = f.stock
	if not s[1] then return end
	f.text = f.dot and f.fs:GetText() or nil
	f.isDot = f.dot and dotted(f.fs) or false
	local ours = shown and not f.isDot
	local face, flags = ours and (Theme.FontSpec(f.role)) or s[1], (shown and f.flags) or s[3] or ""
	local short
	if ours and f.dot then
		local t, w = ns.Clean(f.text) or "", f.fs:GetWidth()
		if not fit(f.fs, face, s[2], flags, w) and (f.over or not InCombatLockdown()) then
			short = shortKey(t)
			if not f.over then
				f.over = f.fs:GetParent():CreateFontString(nil, "OVERLAY")
				ns.HUD.SetFace(f.over, face, s[2], flags) -- a font before its text (rule 2)
				f.over:SetPoint("TOPRIGHT", f.fs, "TOPRIGHT")
				f.over:SetJustifyH("RIGHT")
				f.over:SetWordWrap(false)
			end
			f.over:SetWidth(w)
			f.over:SetText(short)
			-- Still too wide: the modifiers' hyphens go too ("c-M4" -> "cM4").
			if not fit(f.over, face, s[2], flags, w) then
				f.over:SetText((short:gsub("(%a)%-", "%1")))
				fit(f.over, face, s[2], flags, w)
			end
			local tr, tg, tb = f.fs:GetTextColor()
			f.over:SetTextColor(tr, tg, tb, 1) -- not its alpha: the faded key's SetAlpha(0) is its text colour's alpha
			f.r = nil
			follow(f)
		end
	else
		ns.HUD.SetFace(f.fs, face, s[2], flags)
	end
	if f.dot then f.fs:SetAlpha(short and 0 or 1) end
	if f.over and not short then f.over:Hide() end
	f.short = short
	if f.dot then (f.pet and petShorts or shorts)[f.owner] = short and f or nil end
end

-- Checked, or lit by the caller's own test (`l.lit`: the bag bar's open bags).
local function isChecked(b, l)
	if l.lit then return l.lit(b) and true or false end
	return b.GetChecked and b:GetChecked() and true or false
end

-- The edge is the first state's that has one (States.Edge), painted when that changed, or `force`.
local function paintState(b, l, force)
	l.state = b:GetButtonState()
	local pushed, checked = l.state == "PUSHED", isChecked(b, l)
	l.isChecked = checked
	local r, g, bl = Theme.Accent()
	l.wash:SetVertexColor(r, g, bl, pushed and 0.3 or 0.15)
	l.wash:SetShown(pushed or checked)
	States.Edge(l, force)
end

-- Empty (the game hides the icon of a slot with no action): Polestar's emblem, faint, in the
-- lighter accent: the accent half way to white (Polestar 0.4.0 has no lighter accent token; its
-- own bright star, emblem-hot, is a fixed light gold), so it follows every scheme and skin.
-- A caller's own test (`l.isEmpty`: the bag bar's slot with no bag, whose icon shows the game's
-- empty-bag art) is read only when painted (the caller's events); its icon is then faded.
local LOGO = 0.6 -- of the button: the emblem's ink is 32 of its 44px box, so about 45% of the slot
local LIGHT, FAINT = 0.5, 0.05 -- the mix toward white; the alpha
local function paintLogo(b, l, shown)
	if l.isEmpty then
		l.empty = l.isEmpty(b) and true or false
		l.icon:SetAlpha(shown and l.empty and 0 or 1)
	else
		l.empty = not l.icon:IsShown()
	end
	if shown and l.empty then
		local r, g, bl = Theme.Accent()
		local s = (b:GetWidth() or 0) * LOGO
		l.logo:SetSize(s, s)
		l.logo:SetVertexColor(r + (1 - r) * LIGHT, g + (1 - g) * LIGHT, bl + (1 - bl) * LIGHT, FAINT)
	end
	l.logo:SetShown(shown and l.empty)
end

local fade = H.Fade

-- The buttons that show, for the driver: an empty frame of ours on each says when it shows and hides
-- (with its bar too), so none is asked each frame.
local seen, stale = {}, false -- button -> its look; seen changed since the driver's list was made
local due, busy = {}, false -- button -> the frames still to look at all of it; anything due at all
local function see(b, l, shown)
	if (seen[b] ~= nil) ~= shown then seen[b], stale = shown and l or nil, true end
	if shown then due[b], busy = 2, true end
end
-- Look at all of `b` next frame.
local function mark(b) if seen[b] then due[b], busy = due[b] or 1, true end end

local function paint(b, shown, lit, isEmpty)
	local l = look(b)
	if not l then return end
	l.lit = lit or l.lit
	l.isEmpty = isEmpty or l.isEmpty
	local a = shown and 0 or 1
	for _, k in ipairs(SLOT) do fade(a, rawget(b, k)) end
	fade(a, b:GetNormalTexture(), b:GetPushedTexture(), b:GetHighlightTexture())
	if l.checked then
		if shown then l.checked:SetTexture(nil) elseif l.atlas then l.checked:SetAtlas(l.atlas) end
	end
	if shown ~= (l.square or false) then
		for _, m in pairs(l.masks) do
			if shown then l.icon:RemoveMaskTexture(m) else l.icon:AddMaskTexture(m) end
		end
		if shown then l.icon:SetTexCoord(CROP, 1 - CROP, CROP, 1 - CROP) else l.icon:SetTexCoord(0, 1, 0, 1) end
	end
	l.square = shown
	for _, f in ipairs(l.fonts) do setFace(f, shown) end
	local r, g, bl = Theme.Color("bg")
	l.fill:SetVertexColor(r, g, bl, H.GroundAlpha(LOOK))
	l.hover:SetVertexColor(Theme.Wash("hover"))
	l.fill:SetShown(shown)
	l.hover:SetShown(shown)
	H.PaintShadow(l.shadow, shown, nil, LOOK)
	paintLogo(b, l, shown)
	if not l.lit then States.Dress(b, l, shown, mark) end
	if shown then paintState(b, l, true) else l.wash:Hide(); ns.PaintHairlines(l.edges, false, 0, 0, 0, 0) end
	if shown and not l.lit then -- one with its own `lit` has its own driver (the bag bar)
		if not l.eye then
			l.eye = Polestar.CreateFrameUnder("Frame", nil, b)
			l.eye:SetScript("OnShow", function() see(b, l, true) end)
			l.eye:SetScript("OnHide", function() see(b, l, false) end)
		end
		see(b, l, b:IsVisible())
	end
end

-- Pressed or let go: painted at once. No event says so: called each frame. -> whether it changed.
local function press(b)
	local l = looks[b]
	if not (l and l.square) or b:GetButtonState() == l.state then return false end
	paintState(b, l)
	return true
end

-- Everything else of one restyled button, when a signal says the game may have changed it: checked, empty, the icon's crop, the key.
local function tick(b)
	local l = looks[b]
	if not (l and l.square and b:IsVisible()) then return end
	if isChecked(b, l) ~= l.isChecked then paintState(b, l) end
	States.Read(b, l)
	-- A slot given or emptied of its action (a drag, a page or form swap: the game shows or hides its icon).
	if not l.isEmpty and l.icon:IsShown() == l.empty then paintLogo(b, l, true) end
	-- An item button's new icon resets its coords (SetItemButtonTexture: SetTexCoord(0, 1, 0, 1)).
	-- (Coords come back as float32: compared loosely.)
	if math.abs((l.icon:GetTexCoord() or 0) - CROP) > 1e-3 then l.icon:SetTexCoord(CROP, 1 - CROP, CROP, 1 - CROP) end
	-- A new key, or the range dot and back: its face and fit again.
	for _, f in ipairs(l.fonts) do
		if f.dot and f.fs:GetText() ~= f.text then setFace(f, true) elseif f.short then follow(f) end
	end
end

-- The look for other stock item buttons (the bag bar), whatever this
-- module's switch: paint(b, shown, lit?, isEmpty?), and from the caller's driver
-- press(b) each frame and tick(b) when something else may have changed.
-- state(b, name, on, sec?): dev only (tools/live/states.lua), our picture of a state on a dressed button.
ns.ButtonLook = { paint = paint, press = press, tick = tick,
	state = function(b, name, on, sec) return looks[b] and States.Force(looks[b], name, on, sec) or false end }

-- Every button there is now: the bars' (by name) and the zone ability's.
local function each(fn)
	for _, n in ipairs(NAMED) do
		if n[2] then
			for i = 1, n[2] do
				local b = rawget(_G, n[1] .. i)
				if b then fn(b) end
			end
		elseif rawget(_G, n[1]) then
			fn(_G[n[1]])
		end
	end
	local z = rawget(_G, "ZoneAbilityFrame")
	local c = z and rawget(z, "SpellButtonContainer")
	if c then for _, b in ipairs({ c:GetChildren() }) do fn(b) end end
end

-- New buttons out of combat: the game makes a flyout's and the zone ability's
-- when their frame first shows (from the frame's own code, the same moment or
-- just after), so a hidden frame of ours on each says when (rule 17: a frame
-- of ours under it, nothing written on it); the end of combat (M.Apply) does
-- any made mid-fight.
local function dressNew()
	if started and on() and not InCombatLockdown() then each(function(b) if not looks[b] then paint(b, true) end end) end
end
local watched = setmetatable({}, { __mode = "k" })
local function watch(f)
	if not f or watched[f] or InCombatLockdown() then return end
	watched[f] = Polestar.CreateFrameUnder("Frame", nil, f)
	watched[f]:SetScript("OnShow", function() C_Timer.After(0, dressNew) end)
end

-- The events the stock code changes the buttons on (Blizzard_ActionBar, ActionBarController), by what
-- they can change, and for how many frames we look: 1, the game wrote it in its own handler, so it is
-- there by our next OnUpdate; 2, the game writes it in an OnUpdate of its own (stateDirty) or the
-- client does (C_ActionBar.RegisterActionUIButton: the action buttons' checked state), maybe after ours.
local SIGNALS = {
	-- An action, a page, a key: everything, on every button that shows.
	all = { PLAYER_ENTERING_WORLD = 2, ACTIONBAR_PAGE_CHANGED = 1, UPDATE_BONUS_ACTIONBAR = 1, UPDATE_VEHICLE_ACTIONBAR = 1,
		UPDATE_OVERRIDE_ACTIONBAR = 1, UPDATE_POSSESS_BAR = 1, UPDATE_MULTI_CAST_ACTIONBAR = 1, UPDATE_BINDINGS = 1,
		GAME_PAD_ACTIVE_CHANGED = 1, SPELL_UPDATE_ICON = 1, PET_STABLE_UPDATE = 1, PET_STABLE_SHOW = 1 },
	-- The checked state alone. GLOBAL_MOUSE_UP: a click or a drop shorter than a frame, never seen pressed.
	checked = { ACTIONBAR_UPDATE_STATE = 2, CURRENT_SPELL_CAST_CHANGED = 2, PET_BAR_UPDATE = 2, UNIT_FLAGS = 2, UNIT_AURA = 2,
		GLOBAL_MOUSE_UP = 2, SPELL_FLYOUT_UPDATE = 1, PLAYER_ENTER_COMBAT = 1, PLAYER_LEAVE_COMBAT = 1, START_AUTOREPEAT_SPELL = 1,
		STOP_AUTOREPEAT_SPELL = 1, TRADE_SKILL_SHOW = 1, TRADE_SKILL_CLOSE = 1, ARCHAEOLOGY_CLOSED = 1, UNIT_ENTERED_VEHICLE = 1,
		UNIT_EXITED_VEHICLE = 1, COMPANION_UPDATE = 1, UPDATE_SHAPESHIFT_FORM = 1, UPDATE_SHAPESHIFT_FORMS = 1,
		UPDATE_SHAPESHIFT_USABLE = 1, UPDATE_SHAPESHIFT_COOLDOWN = 1 },
	-- PetActionBarMixin:OnEvent's Update, and its drags (they repaint the bar with no event of their own).
	pet = { PET_BAR_UPDATE = 1, PET_BAR_UPDATE_USABLE = 1, PET_UI_UPDATE = 1, UNIT_PET = 1, UNIT_FLAGS = 1, UNIT_AURA = 1,
		PLAYER_CONTROL_LOST = 1, PLAYER_CONTROL_GAINED = 1, PLAYER_FARSIGHT_FOCUS_CHANGED = 1, PLAYER_TARGET_CHANGED = 1,
		PLAYER_MOUNT_DISPLAY_CHANGED = 1, GLOBAL_MOUSE_UP = 2 },
}
local UNIT = { UNIT_FLAGS = "pet", UNIT_AURA = "pet", UNIT_PET = "player", UNIT_ENTERED_VEHICLE = "player", UNIT_EXITED_VEHICLE = "player" }
-- A cast pushed back or a channel cut: its time again (States.Retime).
local RETIME = { UNIT_SPELLCAST_DELAYED = 1, UNIT_SPELLCAST_CHANNEL_UPDATE = 1, UNIT_SPELLCAST_EMPOWER_UPDATE = 1 }
local left = { all = 0, checked = 0, pet = 0 } -- the frames still to look, by the same three

local function onEvent(_, event, arg)
	if RETIME[event] then
		States.Retime()
	elseif event == "ACTION_USABLE_CHANGED" then
		for _, c in ipairs(arg) do
			if States.LockTurned(ns.Clean(c.slot)) then for b in pairs(seen) do if rawget(b, "action") == c.slot then mark(b) end end end
		end
	elseif event == "ACTIONBAR_SLOT_CHANGED" and arg ~= 0 then
		for b in pairs(seen) do if rawget(b, "action") == arg then due[b], busy = due[b] or 1, true end end
	elseif event == "ACTION_RANGE_CHECK_UPDATE" then
		-- The key's colour: the game's own string shows it, only one said short by ours follows it.
		for b in pairs(shorts) do if rawget(b, "action") == arg then due[b], busy = due[b] or 1, true end end
	elseif event == "ACTIONBAR_SLOT_CHANGED" then
		left.all, busy = math.max(left.all, 1), true
	elseif event ~= "COMPANION_UPDATE" or arg == "MOUNT" then
		for k, events in pairs(SIGNALS) do
			if events[event] then left[k], busy = math.max(left[k], events[event]), true end
		end
	end
end

local listening
local function listen(yes)
	if listening == yes then return end
	listening = yes
	driver:UnregisterAllEvents()
	if not yes then return end
	driver:RegisterEvent("ACTIONBAR_SLOT_CHANGED")
	driver:RegisterEvent("ACTION_RANGE_CHECK_UPDATE")
	driver:RegisterEvent("ACTION_USABLE_CHANGED")
	for e in pairs(RETIME) do driver:RegisterUnitEvent(e, "player") end
	for _, events in pairs(SIGNALS) do
		for e in pairs(events) do
			if UNIT[e] then driver:RegisterUnitEvent(e, UNIT[e]) else driver:RegisterEvent(e) end
		end
	end
end

function M.Apply()
	if not started then return end
	local shown = on()
	each(function(b)
		-- A button not yet restyled waits for the end of combat.
		if looks[b] or not InCombatLockdown() then paint(b, shown) end
	end)
	watch(rawget(_G, "SpellFlyout"))
	watch(rawget(_G, "ZoneAbilityFrame"))
	listen(shown)
	driver:SetShown(shown)
end

local list, marks, n = {}, {}, 0 -- the buttons that show and their looks, as arrays
local function relist()
	stale, n = false, 0
	for b, l in pairs(seen) do
		n = n + 1
		list[n], marks[n] = b, l
	end
	for i = #list, n + 1, -1 do list[i], marks[i] = nil, nil end
end

-- What the signals since the last frame may have changed.
local function settle()
	local all, checked, pet = left.all > 0, left.checked > 0, left.pet > 0
	if all or checked or pet then
		for i = 1, n do
			local b, l = list[i], marks[i]
			if all or (pet and l.pet) then
				tick(b)
			elseif checked then
				States.Flags(b, l)
				if isChecked(b, l) ~= l.isChecked then paintState(b, l) end
			end
		end
	end
	busy = false
	for k, v in pairs(left) do
		if v > 0 then left[k], busy = v - 1, busy or v > 1 end
	end
	for b, v in pairs(due) do
		if not all then tick(b) end
		due[b], busy = v > 1 and v - 1 or nil, busy or v > 1
	end
end

-- Each frame, all that has no event: the pressed state of the buttons that show (a key or the mouse),
-- and the colour of a pet button's key said short (the pet bar checks its range in its own OnUpdate).
-- A press or its end is a click too: all of that button is looked at again.
local function update()
	if stale then relist() end
	for i = 1, n do
		local b, l = list[i], marks[i]
		if b:GetButtonState() ~= l.state then
			paintState(b, l)
			due[b], busy = 2, true
		end
	end
	for b, f in pairs(petShorts) do if seen[b] then follow(f) end end
	if busy then settle() end
end

function M.Enable()
	if not rawget(_G, "MainActionBar") then return end
	started = true
	driver = CreateFrame("Frame", nil, UIParent)
	driver:SetScript("OnUpdate", update)
	driver:SetScript("OnEvent", onEvent)
	States.Watch(looks, mark)
	-- Edit Mode's icon size scales the buttons: the hairlines one pixel again.
	EventRegistry:RegisterCallback("EditMode.Exit", M.Apply, M)
	Polestar.RegisterEvent("EDIT_MODE_LAYOUTS_UPDATED", M.Apply)
	Polestar.RegisterEvent("PLAYER_REGEN_ENABLED", M.Apply)
	Polestar.RegisterEvent("ADDON_LOADED", function(_, name)
		if name == "Blizzard_OverrideActionBar" or name == "Blizzard_ZoneAbility" then M.Apply() end
	end)
	Theme.OnChanged(function() if on() then M.Apply() end end, true)
	M.Apply()
end

ns.Module("actionbars", M)
