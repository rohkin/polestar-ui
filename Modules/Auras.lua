-- Player buffs and debuffs (docs/windows/auras.md): the game's own aura
-- buttons in the HUD's look, restyled in place, never rebuilt. BuffFrame and
-- DebuffFrame are Edit Mode systems (docs/CLIENT.md, rule 17): their place,
-- icon size, icons per row, direction, wrap, padding, opacity and visibility
-- stay the game's and the player's, and each button keeps the game's own
-- handlers (the tooltip, cancel on right-click, which only the game's code
-- may do in combat). On each button only its art changes: the icon cropped
-- square, the game's debuff and weapon-enchant borders faded with SetAlpha
-- (the game swaps their atlases and shows or hides them, which keeps the
-- alpha), a 1px hairline of ours round the icon (a debuff's in its dispel
-- type's colour, a weapon enchant's in the epic colour), the duration and
-- stack count in Polestar's number face, outlined, at the game's sizes and
-- colours. Nothing of a button is read but what kind of aura it holds; the
-- texts never (rule 3). What is ours is kept in a weak table; no key is
-- written on a stock frame. The target's and focus's auras are the client's
-- own aura container (made for addons) under our unit frames (below), the
-- game's veiled.

local ADDON, ns = ...
local Theme = Polestar.Theme
local H = ns.HUD

local M = { noun = "buffs and debuffs" }
local KEY = "auras"
local CROP = 0.08 -- the icon's baked border, cropped as ns.GameIcon does
local LOOK = H.ICONS -- the HUD look's Icons group (2 px at most while it follows Polestar)
-- AuraButtonArtTemplate's borders (BuffFrameTemplates.xml).
local FADED = { "DebuffBorder", "TempEnchantBorder" }

local looks = setmetatable({}, { __mode = "k" }) -- stock aura button -> its hairlines of ours
local driver, started
local paintStack -- the folded buffs' tile (below)

-- Every aura button of both frames (AuraFrameMixin:AuraFrame_OnLoad keeps
-- them in `auraFrames`); a private aura's anchor there is the game's alone.
local function each(fn)
	for _, name in ipairs({ "BuffFrame", "DebuffFrame" }) do
		local f = rawget(_G, name)
		local list = f and rawget(f, "auraFrames")
		if list then
			for _, b in ipairs(list) do
				if not rawget(b, "isAuraAnchor") then fn(b, f) end
			end
		end
	end
end

-- The hairline's colour by what the button holds (AuraButtonMixin's
-- `auraType`; Edit Mode's examples take their frame's): a debuff its dispel
-- type's (the game's colours; the plain debuff red while the type is secret),
-- a weapon enchant the epic colour (the game's border is purple), a buff the
-- border token.
local function edgeColor(b, f)
	local example = rawget(b, "isExample")
	local kind = example and rawget(f, "exampleAuraType") or rawget(b, "auraType")
	if kind == "Debuff" or kind == "DeadlyDebuff" then
		local info = not example and rawget(b, "buttonInfo")
		local types = AuraUtil and AuraUtil.GetDebuffDisplayInfoTable and AuraUtil.GetDebuffDisplayInfoTable()
		local d = types and (types[info and ns.Clean(info.debuffType) or "None"] or types.None)
		if d and d.color then return d.color:GetRGB() end
		return Theme.Color("danger")
	elseif kind == "TempEnchant" then
		local r, g, bl = ns.QualityRGB(4)
		if r then return r, g, bl end
	end
	return nil -- the HUD's edge (H.PaintTint)
end

local function paint(b, f, shown)
	local icon = rawget(b, "Icon")
	if not icon then return end
	local l = looks[b]
	if not l then
		l = { edges = ns.Hairlines(b, icon) }
		looks[b] = l
	end
	for _, k in ipairs(FADED) do
		local t = rawget(b, k)
		if t then t:SetAlpha(shown and 0 or 1) end
	end
	if shown ~= (l.square or false) then
		if shown then icon:SetTexCoord(CROP, 1 - CROP, CROP, 1 - CROP) else icon:SetTexCoord(0, 1, 0, 1) end
		l.square = shown
	end
	H.Face(rawget(b, "Count"), "number", shown)
	-- Where the game swaps the duration's font each frame (zhTW's smaller
	-- face for long buffs, AuraButtonMixin:OnUpdate), it stays the game's.
	if not SMALLER_AURA_DURATION_FONT_MIN_THRESHOLD then H.Face(rawget(b, "Duration"), "number", shown) end
	H.PaintTint(l.edges, shown, LOOK, edgeColor(b, f))
end

---------------------------------------------------------------------------
-- Target and focus auras: the client's own aura container under our unit frames
---------------------------------------------------------------------------

-- The stock target's and focus's auras are the client's secure aura
-- container (TargetFrameContent.TargetFrameContentContextual.Auras), whose
-- buttons addon code cannot reach. With the user's leave (docs/CLIENT.md,
-- rule 16's exception) that container alone is faded with SetAlpha(0) and
-- switched off with its SetEnabled(false), out of combat, and ours shows the
-- auras under our own target and focus frames instead.
--
-- Ours is the client's CustomAuraContainerTemplate (Blizzard_AuraContainer,
-- made for addons: its calls are secure delegates): the client reads,
-- filters, sorts, lays out and refreshes the auras itself, in combat too,
-- and fills each button's pieces (icon, sweep, stacks, the dispel type's
-- edge) with values our code never sees. A row of our own reading
-- C_UnitAuras is refused while auras are secret (combat, an encounter, a
-- keystone, a PvP match: "Auras cannot be accessed when secret while
-- tainted", rule 3): it had to hide, and the game's showed in every fight.
-- The container needs none of that, so the veil holds in combat.
--
-- Its buttons are the client's: once auras are secret, addon code may not
-- touch them (DenyTaintedAccessWhenAurasAreSecret). Everything of a button
-- is built in its group's initializeFrame (called once per button, before
-- the restriction, possibly mid-fight: buttons come in batches of 10), our
-- pieces kept in a weak table, no key written on it; a theme change repaints
-- them only out of combat while auras are not secret, each in pcall.
--
-- Should the template be missing or refuse us, the row of our own below
-- (paintLuaRow) stands in, hidden while auras are secret, as before.
local ROWS = {
	{ unit = "target", ours = "PolestarUITargetFrame", stock = "TargetFrame" },
	{ unit = "focus", ours = "PolestarUIFocusFrame", stock = "FocusFrame" },
}
local SIZE, SMALL, GAP = 26, 22, 2 -- the player's own auras large, as the game's (21 and 17), both a step up: 20 and 16 read ~13 and ~10 px at UI scale 0.65
-- The fallback row wraps onto this many lines under the frame, the frame's width each
-- (the player's ask, 2026-12-19: "more of the buffs on people"); past them, left out.
local LINES = 3

local fighting -- PLAYER_REGEN_DISABLED to PLAYER_REGEN_ENABLED
local function aurasSecret()
	return (C_Secrets and C_Secrets.ShouldAurasBeSecret and C_Secrets.ShouldAurasBeSecret()) or false
end
local function secret() return fighting or InCombatLockdown() or aurasSecret() end

local function stockAuras(row)
	local f = rawget(_G, row.stock)
	local c = f and rawget(f, "TargetFrameContent")
	c = c and rawget(c, "TargetFrameContentContextual")
	local a = c and rawget(c, "Auras")
	if a and not (a.IsForbidden and a:IsForbidden()) then return a end
end

-- The groups, one per kind, none overlapping (the client's filter strings:
-- PLAYER is cast by the player, !PLAYER is not). The game's rules
-- (TargetFrameAuraContainer.lua): the player's own large; debuffs
-- "HARMFUL|INCLUDE_NAME_PLATE_ONLY", at most 16, buffs at most 32; on a
-- hostile creature (no player, no other player's pet), another player's
-- debuffs left out unless nameplateShowAll or "noBuffDebuffFilterOnTarget":
-- "debuffs" then takes only debuffs not from a player, and "debuffsShown"
-- (off otherwise, so nothing shows twice) the players' nameplateShowAll ones.
local GROUPS = {
	{ key = "myDebuffs", filter = "HARMFUL|PLAYER|INCLUDE_NAME_PLATE_ONLY", size = SIZE, max = 16 },
	{ key = "debuffs", filter = "HARMFUL|!PLAYER", size = SMALL, max = 16 },
	{ key = "debuffsShown", filter = "HARMFUL|!PLAYER", size = SMALL, max = 16, filters = { isFromPlayerOrPlayerPet = true, nameplateShowAll = true } },
	{ key = "myBuffs", filter = "HELPFUL|PLAYER", size = SIZE, max = 8 },
	{ key = "buffs", filter = "HELPFUL|!PLAYER", size = SMALL, max = 24 },
}
-- A friend's buffs first, anyone else's debuffs first, as the game lays them (layoutIndex).
local ORDER = {
	friend = { myBuffs = 1, buffs = 2, myDebuffs = 3, debuffs = 4, debuffsShown = 5 },
	other = { myDebuffs = 1, debuffs = 2, debuffsShown = 3, myBuffs = 4, buffs = 5 },
}
local HOSTILE = { isFromPlayerOrPlayerPet = false }

local pieces = setmetatable({}, { __mode = "k" }) -- the client's aura button -> our pieces on it
local stale -- a theme change came while the buttons were out of reach

-- Hairlines `e` (ns.Hairlines) sized to `n` pixels as ns.PaintHairlines lays
-- them, nothing else: the dispel set's colour and shown state are the client's.
local function thick(e, n)
	local px = Theme.Pixel(e[1]:GetParent())
	local o = px * (n - 1)
	local top, bottom, left, right, rel = e[1], e[2], e[3], e[4], e.rel
	top:ClearAllPoints(); top:SetPoint("TOPLEFT", rel, "TOPLEFT", -o, o); top:SetPoint("TOPRIGHT", rel, "TOPRIGHT", o, o)
	bottom:ClearAllPoints(); bottom:SetPoint("BOTTOMLEFT", rel, "BOTTOMLEFT", -o, -o); bottom:SetPoint("BOTTOMRIGHT", rel, "BOTTOMRIGHT", o, -o)
	left:ClearAllPoints(); left:SetPoint("TOPLEFT", top, "BOTTOMLEFT", 0, 0); left:SetPoint("BOTTOMLEFT", bottom, "TOPLEFT", 0, 0)
	right:ClearAllPoints(); right:SetPoint("TOPRIGHT", top, "BOTTOMRIGHT", 0, 0); right:SetPoint("BOTTOMRIGHT", bottom, "TOPRIGHT", 0, 0)
	top:SetHeight(px * n); bottom:SetHeight(px * n); left:SetWidth(px * n); right:SetWidth(px * n)
end

-- Our look on one button: the HUD ground, the HUD's edge round every aura
-- (under the dispel set, which covers it on a debuff), the countdown and
-- stacks in the number face, outlined (H.SetFace: they hold secrets, rule 22).
local function dress(p)
	local gr, gg, gb = Theme.Color("bg")
	p.fill:SetVertexColor(gr, gg, gb, H.GroundAlpha(LOOK))
	H.PaintEdge(p.edges, true, LOOK)
	thick(p.dispel, select(6, H.Edge(LOOK)))
	local path, size = Theme.FontSpec("number")
	local fs = p.cd.GetCountdownFontString and p.cd:GetCountdownFontString()
	if fs then H.SetFace(fs, path, 11, "OUTLINE") end
	H.SetFace(p.count, path, size, "OUTLINE")
	p.count:SetTextColor(Theme.Color("text"))
end

-- Out of combat and while auras are not secret only; else after (flush).
local function redress()
	if InCombatLockdown() or aurasSecret() then stale = true return end
	stale = nil
	for _, p in pairs(pieces) do pcall(dress, p) end
end

-- A debuff's edge in its dispel type's colour (AuraUtil.SetAuraBorderColor,
-- the game's colours; a debuff with none the game's plain red), set by the
-- client even while the type is secret; on a buff the set hides.
local DISPEL = {
	style = Enum.CustomAuraButtonDispelTypeTextureStyle and Enum.CustomAuraButtonDispelTypeTextureStyle.PreserveAsset or 3,
	showWhenHarmful = true, showWithoutDispelType = true,
}

-- Each group's initializeFrame: everything of a button, once (see above).
local function initButton(size)
	return function(b)
		b:SetSize(size, size)
		local p = {}
		p.fill = b:CreateTexture(nil, "BACKGROUND")
		p.fill:SetTexture(Theme.Media("white"))
		p.fill:SetAllPoints(b)
		p.icon = ns.GameIcon(b, "BORDER")
		p.icon:SetAllPoints(b)
		p.edges = ns.Hairlines(b, b)
		p.dispel = ns.Hairlines(b, b, function()
			local t = b:CreateTexture(nil, "OVERLAY", nil, 7)
			t:SetTexture(Theme.Media("white"))
			return t
		end)
		-- The time left: the game's own sweep and countdown, fed by the client.
		p.cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
		p.cd:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
		p.cd:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
		p.cd:SetDrawEdge(false)
		p.cd:SetReverse(true)
		p.cd:SetHideCountdownNumbers(false)
		-- The stacks: a face before any text (rule 2), on the sweep.
		p.count = p.cd:CreateFontString(nil, "OVERLAY")
		p.count:SetShadowOffset(1, -1)
		p.count:SetShadowColor(0, 0, 0, 1)
		p.count:SetJustifyH("RIGHT")
		p.count:SetWordWrap(false)
		p.count:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 1, -1)
		pieces[b] = p
		dress(p)
		b:SetIcon(p.icon)
		b:SetDurationCooldown(p.cd)
		b:SetApplicationCount(p.count)
		for _, t in ipairs(p.dispel) do b:AddDispelTypeTexture(t, DISPEL) end
		-- The tooltip (the game's aura tooltip) and right-click are the button's own.
		b:SetTooltipAnchorPoint("ANCHOR_BOTTOMLEFT", 0, 0)
	end
end

local function layoutOf(g, index)
	return { elementSpacing = GAP, lineSpacing = GAP, elementWidth = g.size, elementHeight = g.size, layoutIndex = index }
end

-- What the unit asks of the groups -> { friend, hostile }; nil while the
-- client keeps an answer secret (the last setup stays).
local function wanted(unit)
	local friend = ns.Clean(UnitIsFriend("player", unit))
	local player = ns.Clean(UnitIsPlayer(unit))
	local pet = false
	if UnitIsOtherPlayersPet then pet = ns.Clean(UnitIsOtherPlayersPet(unit)) end
	if friend == nil or player == nil or pet == nil then return nil end
	friend = friend and true or false
	return { friend = friend, hostile = not friend and not player and not pet and not GetCVarBool("noBuffDebuffFilterOnTarget") }
end

-- The groups' order and the hostile filter for the unit now. In pcall: should
-- the client refuse it mid-fight, it is done again as the fight ends.
local function configure(row)
	local c, cfg = row.container, wanted(row.unit)
	local was = row.applied
	if not (c and cfg) or (was and was.friend == cfg.friend and was.hostile == cfg.hostile) then return end
	local ok, err = pcall(function()
		if not was or was.friend ~= cfg.friend then
			local order = ORDER[cfg.friend and "friend" or "other"]
			for _, g in ipairs(GROUPS) do c:SetAuraGroupLayout(g.key, layoutOf(g, order[g.key])) end
		end
		if not was or was.hostile ~= cfg.hostile then
			c:SetAuraGroupCandidateFilters("debuffs", cfg.hostile and HOSTILE or nil)
			c:SetAuraGroupEnabled("debuffsShown", cfg.hostile)
		end
	end)
	if ok then
		row.applied = cfg
	elseif InCombatLockdown() then
		ns.AfterCombat(function() configure(row) end, "auras:" .. row.unit)
	else
		geterrorhandler()(err)
	end
end

-- The container's line: our frame's width (clean: we size it), re-set as it changes, out of combat.
local function fit(row)
	local c, ours = row.container, rawget(_G, row.ours)
	if not (c and ours) then return end
	if InCombatLockdown() then return ns.AfterCombat(function() fit(row) end, "auras:fit:" .. row.unit) end
	local w = ns.Clean(ours:GetWidth())
	if w and w > 0 and w ~= row.width and pcall(c.SetFlowLayoutMaximumLineSize, c, w) then row.width = w end
end

-- Our container, once our frame is there, out of combat. Hung under our
-- frame by its own anchor (it sizes itself; nothing of ours hangs on it: it
-- gains the client's UntrustedLayoutScriptExecution aspect). No template, or
-- refused: the fallback row.
local function build(row)
	if row.container or row.lua or InCombatLockdown() then return end
	local ours = rawget(_G, row.ours)
	if not ours then return end
	local made, c = pcall(CreateFrame, "AuraContainer", row.ours .. "Auras", ours, "CustomAuraContainerTemplate")
	local ok = made and c and pcall(function()
		c:SetPoint("TOPLEFT", ours, "BOTTOMLEFT", 0, -3)
		c:SetUnit(row.unit)
		for i, g in ipairs(GROUPS) do
			c:AddAuraGroup(g.key, g.filter, { maxFrameCount = g.max, initializeFrame = initButton(g.size), candidateFilters = g.filters,
				layout = layoutOf(g, i) })
		end
	end)
	if not ok then
		row.lua = true
		if made and c then pcall(c.SetEnabled, c, false); pcall(c.Hide, c) end
		return
	end
	row.container = c
	fit(row)
	configure(row)
	ours:HookScript("OnSizeChanged", function() fit(row) end)
end

-- Fade the game's container while ours stands in, give it back otherwise.
-- Ours (the container): both modules on and our frame there, in combat and
-- while auras are secret too. The fallback row: not while auras are secret
-- (it is refused then: the veil lifts on PLAYER_REGEN_DISABLED, rule 4).
-- Out of combat only; a container that refuses is left alone, and ours
-- never shows beside it. -> true when it changed.
local function veil(row)
	local on = ns.Enabled(KEY) and ns.Enabled("unitframes") and rawget(_G, row.ours) ~= nil
	local want = (on and (row.container ~= nil or not secret())) or false
	if want == (row.veiled or false) or row.refused or InCombatLockdown() then return end
	local a = stockAuras(row)
	if not a then return end
	if pcall(a.SetAlpha, a, want and 0 or 1) then row.veiled = want else row.refused = true end
	-- Faded, its buttons still took the mouse (the game's aura tooltip beside
	-- ours): the container's own public switch drops them (rule 16's exception).
	if a.SetEnabled and not row.refused then pcall(a.SetEnabled, a, not want) end
	return true
end

-- Our container on while the game's is veiled, off and hidden otherwise; out of combat.
local function stand(row)
	local c, on = row.container, row.veiled == true
	if row.standing == on or InCombatLockdown() then return end
	if pcall(function() c:SetEnabled(on); c:SetShown(on) end) then row.standing = on end
end

-- The fallback: a row of ours reading C_UnitAuras, every value handed over
-- unread: the ids come sorted by the client (the player's own first:
-- UnitAuraSortRule Default, and the "PLAYER" filter says which are the
-- player's), the icon goes into SetTexture, the time into a Cooldown as a
-- duration object, the stack count into SetFormattedText; only the dispel
-- type (through ns.Clean: plain red while secret) and who applied it are
-- looked at. Hidden while auras are secret.
local function slot(row, i)
	local b = row.slots[i]
	if b then return b end
	b = CreateFrame("Frame", nil, row.frame)
	b.fill = b:CreateTexture(nil, "BACKGROUND")
	b.fill:SetTexture(Theme.Media("white"))
	b.fill:SetAllPoints(b)
	b.Icon = ns.GameIcon(b, "BORDER")
	b.Icon:SetAllPoints(b)
	b.edges = ns.Hairlines(b, b)
	-- The time left: the game's own sweep and countdown, fed a duration object.
	b.cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
	b.cd:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
	b.cd:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
	b.cd:SetDrawEdge(false)
	b.cd:SetReverse(true)
	b.cd:SetHideCountdownNumbers(false)
	b.count = H.Text(b.cd, "number", "text")
	b.count:SetJustifyH("RIGHT")
	b.count:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 1, -1)
	b:EnableMouse(true)
	b:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT")
		GameTooltip:SetUnitAuraByAuraInstanceID(row.unit, self.id)
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	row.slots[i] = b
	return b
end

local function ids(unit, filter)
	local get = C_UnitAuras and C_UnitAuras.GetUnitAuraInstanceIDs
	return get and get(unit, filter, 32, Enum.UnitAuraSortRule and Enum.UnitAuraSortRule.Default or 1) or {}
end

-- One kind of aura in the game's order, the player's own first.
local function gather(list, unit, filter, harmful)
	local own = {}
	for _, id in ipairs(ids(unit, filter .. "|PLAYER")) do
		if ns.Clean(id) then own[id] = true end
	end
	local all = ids(unit, filter)
	for pass = 1, 2 do
		for _, id in ipairs(all) do
			local mine = ns.Clean(id) and own[id] or false
			if mine == (pass == 1) then list[#list + 1] = { id = id, harmful = harmful, own = mine } end
		end
	end
end

-- The game's filter (TargetFrameAuraContainerPrivateMixin:ShouldShowAuraAsDebuff):
-- on a hostile creature, another player's debuffs are left out, unless
-- "noBuffDebuffFilterOnTarget" is set. What the client keeps secret shows.
local function leftOut(unit, a, aura)
	if not a.harmful or a.own or GetCVarBool("noBuffDebuffFilterOnTarget") then return false end
	if ns.Clean(UnitIsPlayer(unit)) ~= false or ns.Clean(UnitIsFriend("player", unit)) ~= false then return false end
	return ns.Clean(aura.isFromPlayerOrPlayerPet) == true and ns.Clean(aura.nameplateShowAll) ~= true
end

local function paintLuaRow(row)
	local ours = rawget(_G, row.ours)
	if not (ours and row.veiled and C_UnitAuras and C_UnitAuras.GetAuraDataByAuraInstanceID) or secret() then
		if row.frame then row.frame:Hide() end
		return
	end
	if not row.frame then
		row.frame = CreateFrame("Frame", nil, ours)
		row.frame:SetPoint("TOPLEFT", ours, "BOTTOMLEFT", 0, -3)
		row.frame:SetPoint("TOPRIGHT", ours, "BOTTOMRIGHT", 0, -3)
		row.frame:SetHeight(SIZE)
		row.slots = {}
	end
	row.frame:Show()
	local unit, list = row.unit, {}
	-- A friend's buffs first, anyone else's debuffs first, as the game lays them.
	local friend = ns.Clean(UnitIsFriend("player", unit)) == true
	if friend then gather(list, unit, "HELPFUL", false) end
	gather(list, unit, "HARMFUL", true)
	if not friend then gather(list, unit, "HELPFUL", false) end
	local types = AuraUtil and AuraUtil.GetDebuffDisplayInfoTable and AuraUtil.GetDebuffDisplayInfoTable()
	local face = Theme.FontSpec("number")
	local gr, gg, gb = Theme.Color("bg")
	-- Our own frame's width; should the client ever keep it secret, the slim frame's.
	local width, x, y, line, tall, n = ns.Clean(ours:GetWidth()) or 192, 0, 0, 1, 0, 0
	for _, a in ipairs(list) do
		local aura = C_UnitAuras.GetAuraDataByAuraInstanceID(unit, a.id)
		local size = a.own and SIZE or SMALL
		if aura and not leftOut(unit, a, aura) then
			-- Past the frame's width, the next line under the tallest of this one.
			if x > 0 and x + size > width then
				if line == LINES then break end
				line, x, y, tall = line + 1, 0, y + tall + GAP, 0
			end
			n = n + 1
			local b = slot(row, n)
			b.id = a.id
			b:SetSize(size, size)
			b:ClearAllPoints()
			b:SetPoint("TOPLEFT", row.frame, "TOPLEFT", x, -y)
			x = x + size + GAP
			tall = math.max(tall, size)
			b.fill:SetVertexColor(gr, gg, gb, H.GroundAlpha(LOOK))
			b.Icon:SetTexture(aura.icon)
			local d = C_UnitAuras.GetAuraDuration and C_UnitAuras.GetAuraDuration(unit, a.id)
			if d and b.cd.SetCooldownFromDurationObject then b.cd:SetCooldownFromDurationObject(d) else b.cd:Clear() end
			local fs = b.cd.GetCountdownFontString and b.cd:GetCountdownFontString()
			if fs then H.SetFace(fs, face, 9, "OUTLINE") end -- secret in combat: never Polestar's retry (HUD.lua)
			local count = C_UnitAuras.GetAuraApplicationDisplayCount and C_UnitAuras.GetAuraApplicationDisplayCount(unit, a.id, 2, 99)
			b.count:SetFormattedText("%s", count or "")
			local kind = a.harmful and types and (types[ns.Clean(aura.dispelName) or "None"] or types.None)
			if kind and kind.color then
				H.PaintTint(b.edges, true, LOOK, kind.color:GetRGB())
			elseif a.harmful then
				H.PaintTint(b.edges, true, LOOK, Theme.Color("danger"))
			else
				H.PaintEdge(b.edges, true, LOOK)
			end
			b:Show()
		end
	end
	for i = n + 1, #row.slots do row.slots[i]:Hide() end
	row.frame:SetHeight(math.max(SIZE, y + tall))
end

-- One row after an event (nil: no event of its own). The container reads
-- UNIT_AURA itself; a new target or focus it is told of, as the game's is
-- (TargetFrameMixin:OnEvent's UpdateAuras).
local CHANGED = { PLAYER_TARGET_CHANGED = "target", PLAYER_FOCUS_CHANGED = "focus" }
local function paintRow(row, event)
	if row.container then
		if event == "UNIT_AURA" then return end
		stand(row)
		if not row.veiled then return end
		configure(row)
		if CHANGED[event] == row.unit then pcall(row.container.UpdateAllAuras, row.container) end
	elseif row.lua then
		paintLuaRow(row)
	end
end

local function paintRows(unit, event)
	for _, row in ipairs(ROWS) do
		if unit == nil or unit == row.unit then paintRow(row, event) end
	end
end

local function veilRows()
	for _, row in ipairs(ROWS) do
		build(row)
		if veil(row) then paintRow(row) end
	end
end

function M.Apply()
	if not started then return end
	local shown = ns.Enabled(KEY)
	each(function(b, f) paint(b, f, shown) end)
	veilRows()
	paintRows()
	paintStack()
end

-- The game deals the auras over its buttons again on its own updates and
-- no hook may sit on them (rule 17): the shown buttons are painted again the
-- frame after each event its frames update on (BuffFrame.lua:
-- AuraFrameEventListenerMixin, BuffFrameMixin:OnEvent; Edit Mode's examples,
-- which also set the duration's font again). The collapse arrow and the
-- hidden buffs' timer only re-deal buffs over buff buttons (temporary
-- enchants come first), which changes nothing painted. The driver's
-- OnUpdate is set by soon() and clears itself after one pass.
local mine -- the player's buttons are due too
local function flush(self)
	self:SetScript("OnUpdate", nil)
	local all = mine
	mine = nil
	-- The unit frames switched on or off, combat ended, auras no longer
	-- secret: the game's target and focus auras veiled or given back.
	veilRows()
	-- A theme change while the container's buttons were out of reach.
	if stale then redress() end
	paintStack()
	if not (all and ns.Enabled(KEY)) then return end
	each(function(b, f) if b:IsVisible() then paint(b, f, true) end end)
end
local function soonVeil() if driver then driver:SetScript("OnUpdate", flush) end end
local function soon()
	mine = true
	soonVeil()
end

local EVENTS = { "UNIT_AURA", "PLAYER_TARGET_CHANGED", "PLAYER_FOCUS_CHANGED", "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED",
	"WEAPON_ENCHANT_CHANGED", "WEAPON_SLOT_CHANGED", "GROUP_ROSTER_UPDATE", "PLAYER_SPECIALIZATION_CHANGED", "PLAYER_ENTERING_WORLD",
	"EDIT_MODE_LAYOUTS_UPDATED", "ADDON_RESTRICTION_STATE_CHANGED", "UNIT_FACTION", "CVAR_UPDATE" }

-- No fold of ours (2026-12-19): folding the long buffs from our code
-- (BuffFrame:SetBuffsExpandedState, the arrow's Click) tainted the frame's
-- state, and in a fight its own timer (BuffFrameMixin's hideUnlessExpanded
-- pass) then errored on the secret aura values, tainted by PolestarUI.
-- Folding is the game's arrow alone, clicked by the player (rule 17).

-- The stack: a tile of ours on the arrow's spot (the player's pick,
-- 2026-12-19, the old Consolidated Buffs box): Polestar's layers glyph and
-- how many buffs are folded, the arrow's art faded under it (rule 17: art by
-- SetAlpha; ours a frame on UIParent hung on the arrow, nothing written on
-- it). Pointing at it lists the folded buffs with their time left, out of
-- combat (in one, the client refuses tainted aura reads: rule 3, the count
-- only). Clicks never land on ours: they go through to the arrow underneath,
-- so folding stays the game's code alone (a click of ours tainted it).
-- Painted in flush (aura, combat and Edit Mode events), never polled.
local stack
local ARROW_ART = { "NormalTexture", "PushedTexture", "HighlightTexture" }
local STACK_GAP = 4 -- units between the tile and the first buff
local function arrow()
	local bf = rawget(_G, "BuffFrame")
	return bf, bf and rawget(bf, "CollapseAndExpandButton")
end
local function folded(bf)
	local n = ns.Clean(rawget(bf, "numHideableBuffs"))
	return type(n) == "number" and n or 0
end
local function stackTip(self)
	local bf = arrow()
	GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT")
	local n = folded(bf)
	local open = rawget(bf, "isExpanded") ~= false
	GameTooltip:SetText(open and "Long buffs (shown)" or ("Long buffs folded: " .. n), 1, 1, 1)
	if secret() then
		GameTooltip:AddLine("The list shows after the fight.", Theme.Color("textMuted"))
	elseif C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
		local now, limit = GetTime(), BUFF_DURATION_WARNING_TIME or 90
		for i = 1, 40 do
			local a = C_UnitAuras.GetAuraDataByIndex("player", i, "HELPFUL")
			if not a then break end
			local left = (a.expirationTime or 0) > 0 and a.expirationTime - now or nil
			if (a.duration or 0) == 0 or not left or left > limit then
				local tr, tg, tb = Theme.Color("textMuted")
				GameTooltip:AddDoubleLine("|T" .. tostring(a.icon) .. ":14:14:0:0:64:64:5:59:5:59|t " .. (a.name or "?"),
					left and SecondsToTime(left, true) or "", 1, 1, 1, tr, tg, tb)
			end
		end
	end
	ns.TooltipHint(open and "Click to fold them." or "Click to show them.")
	GameTooltip:Show()
end
function paintStack()
	local bf, b = arrow()
	if not b then return end
	local on = ns.Enabled(KEY) and b:IsVisible() and not (EditModeManagerFrame and EditModeManagerFrame.IsEditModeActive and EditModeManagerFrame:IsEditModeActive())
	for _, k in ipairs(ARROW_ART) do
		local t = rawget(b, k) or (b["Get" .. k] and b["Get" .. k](b))
		if t then t:SetAlpha(on and 0 or 1) end
	end
	if not on then
		if stack then stack:Hide() end
		return
	end
	if not stack then
		stack = CreateFrame("Button", "PolestarUIBuffStack", UIParent)
		stack:SetFrameStrata("MEDIUM")
		-- The arrow's spot, 4 units right of it: on it, the tile touched the first buff
		-- (the player's ask, 2026-12-19); the gap to the minimap takes it.
		stack:SetPoint("TOPLEFT", b, "TOPLEFT", STACK_GAP, 0)
		stack:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", STACK_GAP, 0)
		stack.fill = H.Tex(stack, "BACKGROUND")
		stack.fill:SetAllPoints(stack)
		stack.edges = ns.Hairlines(stack, stack)
		stack.glyph = stack:CreateTexture(nil, "ARTWORK")
		stack.glyph:SetSize(11, 11)
		stack.glyph:SetPoint("TOP", stack, "TOP", 0, -3)
		stack.count = H.Text(stack, "number", "text")
		stack.count:SetJustifyH("CENTER")
		stack.count:SetPoint("BOTTOM", stack, "BOTTOM", 0, 3)
		-- The arrow's click under ours says nothing: while the pointer is on
		-- ours, a mouse release repaints it the next frame (and its list).
		stack:SetScript("OnEnter", function(self)
			self:RegisterEvent("GLOBAL_MOUSE_UP")
			stackTip(self)
		end)
		stack:SetScript("OnLeave", function(self)
			self:UnregisterEvent("GLOBAL_MOUSE_UP")
			GameTooltip:Hide()
		end)
		stack:SetScript("OnEvent", function(self)
			C_Timer.After(0, function()
				paintStack()
				if self:IsMouseOver() then stackTip(self) end
			end)
		end)
		-- The clicks are the arrow's, under ours: ours takes the pointer alone.
		stack:SetMouseClickEnabled(false)
	end
	stack:SetFrameLevel(b:GetFrameLevel() + 5)
	local open = rawget(bf, "isExpanded") ~= false
	local gr, gg, gb = Theme.Color("bg")
	stack.fill:SetVertexColor(gr, gg, gb, H.GroundAlpha(LOOK))
	H.PaintEdge(stack.edges, true, LOOK)
	stack.glyph:SetTexture(Theme.Media(Theme.Icon("layers")))
	stack.glyph:SetVertexColor(Theme.Accent())
	stack.glyph:SetAlpha(open and 0.5 or 1)
	stack.count:SetFormattedText("%s", open and "" or tostring(folded(bf)))
	stack:Show()
end
M.PaintStack = paintStack

function M.Enable()
	if not rawget(_G, "BuffFrame") then return end
	started = true
	driver = CreateFrame("Frame", nil, UIParent)
	-- pcall: an event this client may not know (ADDON_RESTRICTION_STATE_CHANGED: auras secret or no longer).
	for _, e in ipairs(EVENTS) do pcall(driver.RegisterEvent, driver, e) end
	driver:SetScript("OnEvent", function(_, event, unit)
		-- Friend or foe, and the game's option to show every debuff: the
		-- container's groups set again (TargetFrame.lua does so on UNIT_FACTION).
		if event == "UNIT_FACTION" then
			if unit == "player" then paintRows(nil, event) elseif unit == "target" or unit == "focus" then paintRows(unit, event) end
			return
		elseif event == "CVAR_UPDATE" then
			if unit == "noBuffDebuffFilterOnTarget" then paintRows(nil, event) end
			return
		end
		-- Combat starting: the fallback row's veil lifts now, while it still may (the container's holds).
		if event == "PLAYER_REGEN_DISABLED" then fighting = true; veilRows() elseif event == "PLAYER_REGEN_ENABLED" then fighting = false end
		if event == "UNIT_AURA" then paintRows(unit, event) else paintRows(nil, event) end
		-- Only the units painted here: the player's (or vehicle's) buttons; for the target and focus their veil alone
		-- (auras turned secret with no event of its own); a raid's or the nameplates' UNIT_AURA would repaint every frame.
		if event ~= "UNIT_AURA" or unit == "player" or unit == "vehicle" then soon() elseif unit == "target" or unit == "focus" then soonVeil() end
	end)
	EventRegistry:RegisterCallback("EditMode.Enter", soon, M)
	EventRegistry:RegisterCallback("EditMode.Exit", soon, M)
	-- The unit frames switched on or off: our rows stand in or the game's come back.
	hooksecurefunc(ns, "Switch", soon)
	Theme.OnChanged(function() redress(); paintRows(); soon() end)
	M.Apply()
end

ns.Module(KEY, M)
