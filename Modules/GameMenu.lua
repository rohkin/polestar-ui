-- A "Move frames" button in the game menu (Escape), right under Polestar's own
-- "Polestar" button (its UI/GameMenu.lua): closes the menu and opens our move
-- mode (ns.MoveMode, /pui move). The game's own Edit Mode entry is untouched.
-- Off in the settings' Layout tab (PolestarUIDB.menuMoveFrames = false). Not to
-- be confused with ns.GameMenu (Core/Shell.lua), which reads Blizzard menus.
--
-- Where: the menu's InitButtons takes its buttons from a pool, then its layout
-- stacks every shown child by layoutIndex, a topPadding opening a section. Ours
-- is a child of the menu made from the menu's own button template, with an
-- index between Polestar's and the next button's and no padding, so the two
-- are one section. Beside EllesmereUI or ElvUI Polestar's is anchored by hand
-- and a spacer keeps its room: ours hangs under it with a spacer of its own.
--
-- Order: ours must run after Polestar's hook on InitButtons, which it sets in
-- Polestar.OnLogin. Post-hooks run in the order they were set, and
-- ns.AfterLogin runs from that same queue, joined after Polestar's files
-- loaded, so ours is always the later one. Were Polestar's button not there all
-- the same (its setting off, a change of Polestar's), ours is a section of its
-- own after Shop, on an index Polestar's (halfway) never has: the layout raises
-- an error on two equal ones.
--
-- Taint: nothing is written on the menu or its buttons, only read; the fields
-- (layoutIndex, topPadding) are on our own frames, made under UIParent and then
-- set under the menu. With the gamepad interface there is no hook at all: its
-- focus walks the menu's children (docs/windows/gamemenu.md).

local ADDON, ns = ...

local SECTION = 20 -- the menu's own section gap (MainMenuFrameMixin.AddSection)

local button, spacer, ref -- ref: the button ours looks like and follows
local ground -- our flat ground in a skinned menu: { frame, bg, edges, hl }

local function wanted()
	return PolestarUIDB.menuMoveFrames ~= false and Polestar.Movers ~= nil and Polestar.Movers.Unlock ~= nil
end

-- Hide(), not the HideUIPanel of the menu's own buttons and Polestar's: from
-- addon code that hands the panel to a forbidden frame and can do nothing
-- (docs/CLIENT.md, rule 1), and in combat it only prints "Interface action
-- blocked", the menu staying open. The panel manager still holds the menu as
-- its centre panel then, and lets go on the next Escape or panel shown
-- (CloseWindows counts shown panels only, so no Escape is lost). The menu's
-- OnHide runs as ours (rule 8), but touches no secure frame: its events and
-- the micro buttons' look.
local function onClick()
	local menu, fight = GameMenuFrame, InCombatLockdown()
	-- The mode's boxes hang on Polestar's layer: hidden, they would not show.
	if not fight and Polestar.Hidden() then Polestar.SetHidden(false) end
	if Polestar.Get("ui.gameMenuSound") ~= false then Polestar.PlaySound(SOUNDKIT.IG_MAINMENU_OPTION) end
	if not (fight and menu:IsProtected()) then menu:Hide() end
	ns.MoveMode() -- in combat: "Not in combat."
end

---------------------------------------------------------------------------
-- Its look: the followed button's, read only
---------------------------------------------------------------------------

-- The template's three slices (Center in the red template, Middle in older ones).
local SLICES = { "Left", "Center", "Middle", "Right" }

-- A skin's button: the template's slices are there, and all faded or hidden.
local function skinned(r)
	local found = false
	for _, k in ipairs(SLICES) do
		local t = r[k]
		if type(t) == "table" then
			if t:IsShown() and t:GetAlpha() > 0 then return false end
			found = true
		end
	end
	return found
end

local function textures(f)
	local out = {}
	for _, t in ipairs({ f:GetRegions() }) do
		if t:IsObjectType("Texture") and not (ground and t == ground.hl) then out[#out + 1] = t end
	end
	return out
end

-- The art a skin set as the button's own state textures (ClassicUI Forever's
-- red button). -> whether there is any
local function copyArt(r)
	local normal = r:GetNormalTexture()
	if not (normal and normal:GetTexture()) then return false end
	for _, state in ipairs({ "Normal", "Pushed", "Highlight", "Disabled" }) do
		local t = r["Get" .. state .. "Texture"](r)
		local file = t and t:GetTexture()
		if file then
			button["Set" .. state .. "Texture"](button, file)
			local mine = button["Get" .. state .. "Texture"](button)
			mine:SetTexCoord(t:GetTexCoord())
			mine:SetBlendMode(t:GetBlendMode())
		end
	end
	return true
end

-- A flat ground as Polestar's button has in a skinned menu, in the colours of
-- the followed button's backdrop where it has one (ElvUI), else Polestar's own
-- fallback. Its colours from EllesmereUI's settings cannot be read off it.
local function paintGround(r)
	if not ground then
		local f = CreateFrame("Frame", nil, button)
		f:SetPoint("TOPLEFT", button, "TOPLEFT", 2, -2)
		f:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -2, 2)
		f:SetFrameLevel(button:GetFrameLevel()) -- under the label
		local bg, hl = f:CreateTexture(nil, "BACKGROUND"), button:CreateTexture(nil, "HIGHLIGHT")
		bg:SetAllPoints(f)
		hl:SetAllPoints(f)
		hl:SetColorTexture(1, 1, 1, 0.1)
		ground = { frame = f, bg = bg, hl = hl, edges = ns.Hairlines(f, f) }
	end
	local cr, cg, cb, ca = 0.1, 0.1, 0.1, 0.8
	local er, eg, eb, ea = 1, 1, 1, 0.08
	local drop = r.backdrop
	if type(drop) == "table" and drop.GetBackdropColor and drop:GetBackdropColor() then
		cr, cg, cb, ca = drop:GetBackdropColor()
		if drop:GetBackdropBorderColor() then er, eg, eb, ea = drop:GetBackdropBorderColor() end
	end
	ground.bg:SetColorTexture(cr, cg, cb, ca or 1)
	ns.PaintHairlines(ground.edges, true, er, eg, eb, ea or 1)
end

-- After each placing, and again after each layout and opening: a skin restyles
-- the menu's buttons then, Polestar's button follows, and ours follows that.
local function mirror()
	if not (button and button:IsShown() and ref) then return end
	local w, h = ref:GetSize()
	if w > 0 and h > 0 and (w ~= button:GetWidth() or h ~= button:GetHeight()) then button:SetSize(w, h) end
	local mine, theirs = button:GetFontString(), ref:GetFontString()
	if mine and theirs then
		local face, size, flags = theirs:GetFont()
		if face then mine:SetFont(face, size, flags) end
		mine:SetTextColor(theirs:GetTextColor())
	end
	local skin = skinned(ref)
	local art = skin and copyArt(ref)
	if not art then
		local other = textures(ref)
		for i, t in ipairs(textures(button)) do t:SetAlpha(skin and other[i] and other[i]:GetAlpha() or 1) end
	end
	if skin then
		for _, k in ipairs(SLICES) do
			if type(button[k]) == "table" then button[k]:SetAlpha(0) end
		end
		if not art then paintGround(ref) end
	end
	if ground then
		ground.frame:SetShown(skin and not art)
		ground.hl:SetShown(skin and not art)
	end
end

---------------------------------------------------------------------------
-- Its place: after the menu's InitButtons, before its layout
---------------------------------------------------------------------------

-- The menu's button after which ours opens a section: Shop, else Options.
local function followed(menu)
	local options
	for b in menu.buttonPool:EnumerateActive() do
		local text = b:GetText()
		if text and b.layoutIndex then
			if text == BLIZZARD_STORE then return b end
			if text == GAMEMENU_OPTIONS then options = b end
		end
	end
	return options
end

-- The first layout index of the menu's own buttons after `index`.
local function nextIndex(menu, index)
	local found
	for b in menu.buttonPool:EnumerateActive() do
		local i = b.layoutIndex
		if i and i > index and (not found or i < found) then found = i end
	end
	return found or index + 1
end

local function build(menu)
	button = CreateFrame("Button", "PolestarUIGameMenuButton", UIParent, menu.buttonTemplate or "MainMenuFrameButtonTemplate")
	button:SetParent(menu)
	button:SetText("Move frames")
	button:SetScript("OnClick", onClick)
end

local function place(menu)
	if button then button:Hide() end
	if spacer then spacer:Hide() end
	if not wanted() then return end
	-- Polestar's button as placed for this opening: by index, or by hand with
	-- its spacer holding the index.
	local own = PolestarGameMenuButton
	local room = Polestar.UI and Polestar.UI.GameMenu and Polestar.UI.GameMenu.Spacer and Polestar.UI.GameMenu.Spacer()
	if own and not own:IsShown() then own = nil end
	if room and not room:IsShown() then room = nil end
	local index = own and (own.layoutIndex or room and room.layoutIndex)
	if not index then own = nil end
	ref = own or followed(menu)
	if not ref then return end
	if not button then build(menu) end
	button:SetSize(ref:GetSize())
	button:ClearAllPoints()
	button.layoutIndex, button.topPadding = nil, nil
	if own then
		index = (index + nextIndex(menu, index)) / 2
	else
		index = ref.layoutIndex
		index = index + (nextIndex(menu, index) - index) * 0.75
	end
	if own and not own.layoutIndex then
		if not spacer then
			spacer = CreateFrame("Frame", nil, UIParent)
			spacer:SetParent(menu)
		end
		-- The gap Polestar's keeps over itself, over ours too.
		local gap = math.max(0, room:GetHeight() - own:GetHeight())
		spacer:SetSize(1, button:GetHeight() + gap)
		spacer.layoutIndex = index
		spacer:Show()
		button:SetPoint("TOP", own, "BOTTOM", 0, -gap)
	else
		button.layoutIndex, button.topPadding = index, not own and SECTION or nil
	end
	button:Show()
	mirror()
end

ns.AfterLogin(function()
	local menu = GameMenuFrame
	-- No InitButtons: an older client's menu of fixed buttons.
	if ns.tooOld or Polestar.GamepadUI() or not (menu and menu.InitButtons and menu.buttonPool) then return end
	hooksecurefunc(menu, "InitButtons", place)
	hooksecurefunc(menu, "Layout", mirror)
	menu:HookScript("OnShow", mirror)
end)
