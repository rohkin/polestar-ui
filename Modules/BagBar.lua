-- Bag bar (docs/windows/bagbar.md): the game's backpack and bag slot buttons
-- in the action buttons' look (ns.ButtonLook, Modules/ActionBars.lua),
-- restyled in place, never rebuilt. BagsBar is an Edit Mode system
-- (docs/CLIENT.md, rule 17): its place, size, orientation, direction and
-- padding stay the game's; clicks, drag and drop, equipping a bag and the
-- tooltips stay the buttons' own. The bar's frame art and dividers are faded; the open-bag
-- highlight is faded and lights our accent instead (while our Bags window
-- holding that bag shows, when it is on: the parked stock bags never light it). The game
-- re-sets the hover's alpha with every icon (UpdateTextures), so it is faded
-- again on the events the game updates the icons on (EVENTS); each frame reads
-- only the pressed state, which has no event. A bag slot with no bag shows the empty slot's star (as the
-- action bars) over its faded empty-bag art, repainted on BAG_UPDATE_DELAYED,
-- the event the game updates the slots on. Nothing is written on a stock frame; switched off, live,
-- everything is the game's again.

local ADDON, ns = ...
local Theme = Polestar.Theme

local M = { noun = "bag bar" }
local BUTTONS = { "MainMenuBarBackpackButton", "CharacterBag0Slot", "CharacterBag1Slot", "CharacterBag2Slot",
	"CharacterBag3Slot", "CharacterReagentBag0Slot", "KeyRingButton" }

local started, driver, editing
local due = false -- something but a press may have changed: all of it is looked at on the next OnUpdate
local function soon() due = true end
-- The slots that hold a bag (their ID is the inventory slot: BaseBagSlotButtonMixin:HasBagEquipped).
local SLOTS = { CharacterBag0Slot = true, CharacterBag1Slot = true, CharacterBag2Slot = true,
	CharacterBag3Slot = true, CharacterReagentBag0Slot = true }

local function on() return ns.Enabled("bagbar") end

-- The bag each button opens.
local BAG = { MainMenuBarBackpackButton = 0, CharacterBag0Slot = 1, CharacterBag1Slot = 2, CharacterBag2Slot = 3,
	CharacterBag3Slot = 4, CharacterReagentBag0Slot = 5, KeyRingButton = -2 }

-- Our window holding the slot's bag open lights it (combined: one window, every slot); else the game's own highlight.
local function lit(b)
	local bags = ns.modules.bags
	if ns.Enabled("bags") and bags.ready then return bags.IsOpen(BAG[b:GetName()] or 0) end
	local h = rawget(b, "SlotHighlightTexture")
	return h and h:IsShown()
end

-- The dividers between the buttons (BagsBarMixin:UpdateDividers, Camelot's
-- useDividers): pooled frames the bar acquires again with each Layout.
local function dividers(a)
	for _, k in ipairs({ "HorizontalDividersPool", "VerticalDividersPool" }) do
		local pool = rawget(BagsBar, k)
		if pool then
			for d in pool:EnumerateActive() do
				if d:GetAlpha() ~= a then d:SetAlpha(a) end
			end
		end
	end
end

-- No bag in the slot (a secret answer counts as a bag).
local function noBag(b)
	if not SLOTS[b:GetName() or ""] then return false end
	local t = GetInventoryItemTexture("player", b:GetID())
	return not (issecretvalue and issecretvalue(t)) and t == nil
end

local function each(fn)
	for _, n in ipairs(BUTTONS) do
		local b = rawget(_G, n)
		if b then fn(b) end
	end
end

function M.Apply()
	if not started then return end
	local shown = on()
	each(function(b)
		ns.ButtonLook.paint(b, shown, lit, noBag)
		local h = rawget(b, "SlotHighlightTexture")
		if h then h:SetAlpha(shown and 0 or 1) end
		local hl = b:GetHighlightTexture()
		-- Off: UpdateTextures' own alpha for its hover.
		if hl and not shown then hl:SetAlpha(0.4) end
	end)
	local art = rawget(BagsBar, "BorderArt")
	if art then art:SetAlpha(shown and 0 or 1) end
	dividers(shown and 0 or 1)
	driver:SetShown(shown)
	soon() -- the game's own handler of the same event may run after ours
end

local function settle(b)
	local hl = b:GetHighlightTexture()
	if hl and hl:GetAlpha() ~= 0 then hl:SetAlpha(0) end
	ns.ButtonLook.tick(b)
end
-- In Edit Mode everything each frame: the game lays the bar out again (new dividers) as a setting is dragged.
local function update()
	each(ns.ButtonLook.press)
	if not (due or editing) then return end
	due = false
	each(settle)
	dividers(0)
end

-- The events the game sets the icons on (PaperDollItemSlotButton_OnEvent, BaseBagSlotButtonMixin and
-- KeyRingMixin:BagSlotOnEvent), and a specialization's Edit Mode layout.
local EVENTS = { "PLAYER_ENTERING_WORLD", "BAG_UPDATE", "PLAYER_EQUIPMENT_CHANGED", "UPDATE_INVENTORY_ALERTS",
	"AZERITE_ITEM_POWER_LEVEL_CHANGED", "AZERITE_EMPOWERED_ITEM_SELECTION_UPDATED" }

-- What lights a slot: our bag windows (made when first opened; each names itself to Polestar.CloseOnEscape
-- before it first shows), the game's (ContainerFrame's callbacks), and which of the two (the Bags switch).
local function watchBags()
	hooksecurefunc(Polestar, "CloseOnEscape", function(name)
		local f = type(name) == "string" and name:find("^PolestarUIBags") and rawget(_G, name)
		if not f then return end
		f:HookScript("OnShow", soon)
		f:HookScript("OnHide", soon)
	end)
	EventRegistry:RegisterCallback("ContainerFrame.OpenBag", soon, M)
	EventRegistry:RegisterCallback("ContainerFrame.CloseBag", soon, M)
	hooksecurefunc(ns, "Switch", soon)
end

function M.Enable()
	if not (rawget(_G, "BagsBar") and ns.ButtonLook) then return end
	started = true
	-- Under the bar: it rests while the bar is hidden, and its OnShow says when the slots show (the game updates them then).
	driver = Polestar.CreateFrameUnder("Frame", nil, BagsBar)
	driver:SetScript("OnUpdate", update)
	driver:SetScript("OnShow", soon)
	driver:SetScript("OnEvent", soon)
	for _, e in ipairs(EVENTS) do driver:RegisterEvent(e) end
	driver:RegisterUnitEvent("UNIT_INVENTORY_CHANGED", "player")
	driver:RegisterUnitEvent("PLAYER_SPECIALIZATION_CHANGED", "player")
	watchBags()
	-- The bar expanded: laid out again.
	EventRegistry:RegisterCallback("MainMenuBarManager.OnExpandChanged", soon, M)
	EventRegistry:RegisterCallback("EditMode.Enter", function() editing = true end, M)
	-- Edit Mode's Size scales the bar: the hairlines one pixel again.
	EventRegistry:RegisterCallback("EditMode.Exit", function() editing = false; M.Apply() end, M)
	Polestar.RegisterEvent("EDIT_MODE_LAYOUTS_UPDATED", M.Apply)
	Polestar.RegisterEvent("BAG_UPDATE_DELAYED", M.Apply)
	Theme.OnChanged(function() if on() then M.Apply() end end, true)
	M.Apply()
end

ns.Module("bagbar", M)
