-- The Bags (docs/windows/bags.md): the player's bags in Polestar shells, in
-- place of the stock ContainerFrameCombinedBags and ContainerFrame1..N. As the
-- stock bags, two looks by the combinedBags CVar: one window for every bag,
-- or a window per bag (separate), stacked as the stock frames.
-- Every slot is the stock ContainerFrameItemButtonTemplate, made by us and
-- restyled: a click starts in Blizzard's own scripts, so right-click use,
-- selling, splitting and applying a waiting spell are the game's, in combat
-- too. Nothing the template reads is written by us: its bag is its parent's
-- GetID (a holder frame per bag), its slot its own GetID, and we add only
-- ps* keys, our icon (w.Icon) and hooks (HookScript).

local ADDON, ns = ...
local W = Polestar.Widgets
local Theme = Polestar.Theme

local NAME = "PolestarUIBags"
local COLS, SIZE, GAP = 11, 36, 4 -- Bank's grid
local BAG_COLS, BAG_PAD, BAG_HEAD = 4, 8, 24 -- a separate bag's window: the stock ContainerFrame's 4 columns, a slim head
local SEARCH_H, MONEY_H = 22, 16 -- the backpack window's search row and money line
local STRIP = 28 -- the equipped bags' wells on the first row
local TOP = 16 + STRIP + 16 -- the grid starts under the first row
local MAX_H = 600 -- past this the body scrolls
local SPACING, COLUMN_GAP, OFFSET_Y = 8, 11, 85 -- UpdateContainerFrameAnchors' stack

local strip
local views = {} -- the windows: "main" (PolestarUIBags: every bag, or the backpack), else by bag
local order = {} -- the shown windows, in the order they opened (the stack)
local holders, wells = {}, {} -- per bag: the holder frame (its ID the bag), its wells by slot
local laid = {} -- per bag: its slot count as last laid out (a bag is in one window at a time)
local newItems = {} -- "bag:slot" of new items, kept past a stock close (it clears the flags)
local opener -- the frame that opened ours (the stock FRAME_THAT_OPENED_BAGS), by name
local made = 0
local M = {}
local look -- the look the windows were last opened in (combinedBags)
local relayout, restack, assigned, showSettings

local function combined() return GetCVar("combinedBags") ~= "0" end
local function keyring() return C_ActionBar.ShouldShowKeyring() and GetCVarBool("showKeyring") end

local function numSlots(bag)
	if bag == KEYRING_CONTAINER then return GetKeyRingSize() end
	return C_Container.GetContainerNumSlots(bag)
end

-- A bag that has a window of its own in the separate look.
local function canHold(bag)
	if bag == KEYRING_CONTAINER then return keyring() end
	return numSlots(bag) > 0
end

-- The bags a window shows, in groups each starting a new row. Combined: the
-- backpack and the equipped bags; the reagent bag; the keyring when the game
-- shows it. Separate: the window's own bag.
-- shortcut: the combined window also holds the reagent bag and the keyring
-- (stock gives them windows of their own in both looks); bags.md stage 2.
local function groups(v)
	if v.bag then return { { v.bag } } end
	local held = {}
	for bag = 0, Constants.InventoryConstants.NumBagSlots do held[#held + 1] = bag end
	local out = { held, { Constants.InventoryConstants.NumBagSlots + 1 } }
	if keyring() then out[#out + 1] = { KEYRING_CONTAINER } end
	return out
end

local function key(bag, slot) return bag .. ":" .. slot end

local function bagName(bag)
	if bag == KEYRING_CONTAINER then return KEYRING or "Keyring" end
	local n = C_Container.GetBagName and ns.Clean(C_Container.GetBagName(bag))
	if n and n ~= "" then return n end
	return bag == 0 and (BACKPACK_TOOLTIP or "Backpack") or "Bag"
end

---------------------------------------------------------------------------
-- The wells
---------------------------------------------------------------------------

-- A bag's holder, on the grid of the window showing it (`grid`: moved there).
local function holder(bag, grid)
	local h = holders[bag]
	if not h then
		h = CreateFrame("Frame", nil, grid)
		h:SetID(bag) -- the template's GetBagID reads it (never SetBagID: bags.md)
		holders[bag], wells[bag] = h, {}
	elseif grid and h:GetParent() ~= grid then
		h:SetParent(grid)
	end
	if grid then
		h:ClearAllPoints()
		h:SetAllPoints(grid)
		h:Show()
	end
	return h
end

local function makeWell(bag, slot)
	made = made + 1
	-- Named: the template names its cooldown $parentCooldown.
	local w = ns.ItemWell(holders[bag], SIZE, "ItemButton", "ContainerFrameItemButtonTemplate", NAME .. "Item" .. made)
	w:SetID(slot)
	-- The template's own registration does not take on a button addon code
	-- makes: without this, a right-click does nothing (docs/CLIENT.md, rule 18).
	w:RegisterForClicks("AnyUp")
	w.psBag, w.psSlot = bag, slot
	-- The template's art out; ours is the well's (ns.ItemWell) and W.Hover.
	w:ClearNormalTexture()
	w:ClearPushedTexture()
	w:ClearHighlightTexture()
	w.IconBorder:SetAlpha(0)
	w.BattlepayItemTexture:Hide()
	W.Hover(w)
	-- New items: an accent edge, pulsing, until hovered or its window closes.
	local edge = CreateFrame("Frame", nil, w)
	edge:SetAllPoints(w)
	W.Painter(edge, function(e) local r, g, b = Theme.Accent(); ns.Crisp(Theme.Border(e, r, g, b, 1, "OVERLAY", 2)) end)
	local pulse = edge:CreateAnimationGroup()
	pulse:SetLooping("BOUNCE")
	local a = pulse:CreateAnimation("Alpha")
	a:SetFromAlpha(1)
	a:SetToAlpha(0.3)
	a:SetDuration(0.6)
	edge:SetScript("OnShow", function() pulse:Play() end)
	edge:SetScript("OnHide", function() pulse:Stop() end)
	edge:Hide()
	w.psNew = edge
	-- The template's hover clears the game's flag (RemoveNewItem); ours follows.
	w:HookScript("OnEnter", function(self)
		newItems[key(self.psBag, self.psSlot)] = nil
		self.psNew:Hide()
	end)
	wells[bag][slot] = w
	return w
end

-- A slot's cooldown sweep; an item that cannot be used yet (enable 0) greys. Returns whether it greyed.
-- A slot known `empty` is cleared, and so is one whose item has no cooldown
-- (CooldownFrame_Set clears on a 0 duration): a sort moves the item away and
-- the well keeps its Cooldown frame, so nothing else ends the old sweep.
local function paintCooldown(w, empty)
	local start, duration, enable = C_Container.GetContainerItemCooldown(w.psBag, w.psSlot)
	start, duration, enable = ns.Clean(start), ns.Clean(duration), ns.Clean(enable)
	if empty then
		CooldownFrame_Clear(w.Cooldown)
	elseif start and duration then
		CooldownFrame_Set(w.Cooldown, start, duration, enable)
	end
	local grey = not empty and enable == 0
	if grey then w.Icon:SetVertexColor(0.4, 0.4, 0.4) end
	return grey
end

-- The search dims what does not match.
-- The frame's own SetAlpha: the template's (ItemButtonMixin) fades only its parts, none of them ours.
local function paintSearch(w, it)
	UIParent.SetAlpha(w, it and ns.Clean(it.isFiltered) and 0.25 or 1)
end

-- One slot as the stock bags show it: icon, quality, count, locked, search
-- miss, quest mark, cooldown, new. Values the client may hand over secret in
-- combat are read clean (docs/CLIENT.md, rule 3). Returns the item, if any.
local function paintSlot(w)
	local bag, slot = w.psBag, w.psSlot
	local it = C_Container.GetContainerItemInfo(bag, slot)
	ns.PaintItem(w, it and { icon = it.iconFileID, quality = ns.Clean(it.quality), count = ns.Num(it.stackCount), desat = ns.Clean(it.isLocked) })
	paintSearch(w, it)
	local q = it and C_Container.GetContainerItemQuestInfo(bag, slot)
	w:UpdateQuestItem(q and q.isQuestItem, q and q.questID, q and q.isActive)
	w.psGrey = paintCooldown(w, not it)
	local k = key(bag, slot)
	if it and C_NewItems.IsNewItem(bag, slot) then newItems[k] = true end
	if not it then newItems[k] = nil end
	w.psNew:SetShown(newItems[k] or false)
	return it
end

-- Paints every slot of window `v` and returns the free and total slots of
-- its first group (combined: the backpack and equipped bags, the stock
-- count's). `place` lays the wells out in its grid first; without it they
-- stay where they are (the caller knows the grid still fits: `fits`).
local function layout(v, place)
	local grid, cols = v.grid, v.cols
	local i, free, total = 0, 0, 0
	local was = v.has
	if place then v.has = {} end
	for g, bags in ipairs(groups(v)) do
		if g > 1 and i % cols > 0 then i = i + cols - i % cols end
		for _, bag in ipairs(bags) do
			local h = holder(bag, place and grid)
			local n = place and numSlots(bag) or laid[bag]
			if place then laid[bag], v.has[bag] = n, true end
			for slot = 1, n do
				local w = wells[bag][slot] or makeWell(bag, slot)
				if place then
					w:ClearAllPoints() -- the template anchors itself BOTTOMRIGHT of its parent
					w:SetPoint("TOPLEFT", grid, "TOPLEFT", (i % cols) * (SIZE + GAP), -math.floor(i / cols) * (SIZE + GAP))
					w:SetFrameLevel(h:GetFrameLevel() + 2)
					w.psNew:SetFrameLevel(w:GetFrameLevel() + 3)
					w:Show()
				end
				i = i + 1
				local it = paintSlot(w)
				if g == 1 then
					total = total + 1
					if not it then free = free + 1 end
				end
			end
			if place then for slot = n + 1, #wells[bag] do wells[bag][slot]:Hide() end end
		end
	end
	if place then
		-- A bag no longer here (the keyring switched off, the look changed), unless another window took it.
		for bag in pairs(was or {}) do
			if not v.has[bag] and holders[bag]:GetParent() == grid then holders[bag]:Hide() end
		end
		-- Never 0 high (docs/CLIENT.md, rule 12).
		grid:SetHeight(math.max(1, math.ceil(i / cols) * (SIZE + GAP) - GAP))
	end
	return free, total
end

-- The grid is still the bags': the same bags, each with as many slots.
local function fits(v)
	local n = 0
	for _, bags in ipairs(groups(v)) do
		for _, bag in ipairs(bags) do
			n = n + 1
			if not v.has[bag] or laid[bag] ~= numSlots(bag) then return false end
		end
	end
	for _ in pairs(v.has) do n = n - 1 end
	return n == 0
end

-- The shown wells, without asking the client anything.
local function eachWell(fn)
	for bag, n in pairs(laid) do
		if holders[bag]:IsVisible() then
			for slot = 1, n do fn(wells[bag][slot]) end
		end
	end
end

---------------------------------------------------------------------------
-- The equipped bags (the main window's first row)
---------------------------------------------------------------------------

local function paintStrip()
	local bags = {}
	for bag = 0, Constants.InventoryConstants.NumBagSlots + 1 do bags[#bags + 1] = bag end
	for k, b in ipairs(strip.Layout(#bags)) do
		local bag = bags[k]
		b.psBag = bag
		b.psInv = bag > 0 and C_Container.ContainerIDToInventoryID(bag) or nil
		local icon = bag == 0 and "Interface\\Buttons\\Button-Backpack-Up" or GetInventoryItemTexture("player", b.psInv)
		ns.PaintItem(b, { icon = icon or "Interface\\PaperDoll\\UI-PaperDoll-Slot-Bag", quality = b.psInv and GetInventoryItemQuality("player", b.psInv) })
		b:SetAlpha(icon and 1 or 0.45)
		if not b.psStrip then
			b.psStrip = true
			b:HookScript("OnEnter", function(self)
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				if not (self.psInv and GameTooltip:SetInventoryItem("player", self.psInv)) then
					GameTooltip:SetText(self.psInv and "Bag slot" or BACKPACK_TOOLTIP or "Backpack")
				end
				local list = assigned(self.psBag)
				if list then GameTooltip:AddLine((BAG_FILTER_ASSIGNED_TO or "Assigned to: %s"):format(list), nil, nil, nil, true) end
				ns.TooltipHint("Right-click for bag settings.")
				GameTooltip:Show()
			end)
			b:HookScript("OnLeave", W.HideTooltip)
			-- The combined frame's portrait menu holds each bag's settings: ours, a right-click on that bag.
			b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
			b:HookScript("OnClick", function(self, button) if button == "RightButton" then showSettings(self, self.psBag) end end)
		end
	end
end

---------------------------------------------------------------------------
-- The windows
---------------------------------------------------------------------------

local function cleanUp()
	PlaySound(SOUNDKIT.UI_BAG_SORTING_01)
	C_Container.SortBags()
end

local function anyOpen()
	for _, v in pairs(views) do if v.f:IsShown() then return true end end
	return false
end

-- The window a bag shows in: combined, the one window; separate, its own.
local function viewKey(bag)
	return combined() and "main" or bag
end
local function shown(bag)
	local v = views[viewKey(bag)]
	return v and v.f:IsShown() or false
end

-- The bags the shown windows hold.
local function openBags()
	local out = {}
	for _, v in pairs(views) do
		if v.f:IsShown() then for bag in pairs(v.has or {}) do out[#out + 1] = bag end end
	end
	return out
end

local closeAll, openBag

-- Stock's AddButtons_BagModeToggle: every bag closes, the look changes, and
-- the bags that were open open again in it (OnCombinedBagSettingChanged).
local function relook()
	local bags = openBags()
	closeAll()
	look = combined()
	table.sort(bags, function(a, b) return (a < 0 and 99 or a) < (b < 0 and 99 or b) end)
	for _, bag in ipairs(bags) do openBag(bag) end
end

local function menu()
	local on, docked = combined(), ns.BagsDocked()
	return { { text = on and "Separate bags" or "Combine bags", onClick = function()
		SetCVar("combinedBags", on and "0" or "1")
		relook()
	end }, { text = docked and "Unlock bags" or "Lock bags", icon = docked and "move" or "lock",
		tip = docked and "Drag each bag's window where you like; it stays there." or "The bags stack at the bottom right again, as the game's.",
		onClick = function() ns.SetBagsDocked(not docked) end } }
end

-- Docked (ns.BagsDocked), no window of ours drags, and Move frames shows no box for it.
local function unlocked() return not ns.BagsDocked() end

---------------------------------------------------------------------------
-- A bag's settings (the stock portrait's menu, ContainerFrame_OnLoad:
-- ContainerFrame_AddButtons_BagFilters, _BagCleanup, AddButtons_BagModeToggle),
-- written straight to the client (C_Container), never through the stock
-- ContainerFrameSettingsManager (a key written there from our code taints it):
-- its frames refresh their own cache on BAG_SLOT_FLAGS_UPDATED.
---------------------------------------------------------------------------

local FILTERS = { { "ClassEquipment", "Equipment" }, { "ClassConsumables", "Consumables" }, { "ClassProfessionGoods", "Profession Goods" },
	{ "ClassJunk", "Junk" }, { "ClassQuestItems", "Quest Items" }, { "ClassReagents", "Reagents" } }

-- ContainerFrame_CanContainerUseFilterMenu: bags 1-4, not a profession bag.
local function canFilter(bag)
	if bag < 1 or bag > Constants.InventoryConstants.NumBagSlots then return false end
	return not (IsInventoryItemProfessionBag and IsInventoryItemProfessionBag("player", C_Container.ContainerIDToInventoryID(bag)))
end

local function flagText(flag, fallback) return BAG_FILTER_LABELS and BAG_FILTER_LABELS[flag] or fallback end

-- The filters a bag is assigned to, as stock's tooltip lists them ("Equipment, Junk"), or nil.
function assigned(bag)
	if not canFilter(bag) then return end
	local F, out = Enum.BagSlotFlags, {}
	for _, it in ipairs(FILTERS) do
		local flag = F[it[1]]
		if flag and C_Container.GetBagSlotFlag(bag, flag) then out[#out + 1] = flagText(flag, it[2]) end
	end
	return #out > 0 and table.concat(out, LIST_DELIMITER or ", ") or nil
end

-- One flag row: checked while set, a click flips it (the menu closes, as stock's MenuResponse.Close).
local function flagRow(text, get, set)
	return { text = text, checked = get() and true or nil, onClick = function() set(not get()) end }
end

local function bagFlagRow(bag, flag, text)
	return flagRow(text, function() return C_Container.GetBagSlotFlag(bag, flag) end,
		function(v) C_Container.SetBagSlotFlag(bag, flag, v) end)
end

local function bagSettings(bag)
	if bag == KEYRING_CONTAINER then return {} end
	local F, items = Enum.BagSlotFlags, {}
	if canFilter(bag) then
		items[#items + 1] = { text = BAG_FILTER_ASSIGN_TO or "Assign to Bag:", heading = true, disabled = true }
		for _, it in ipairs(FILTERS) do
			local flag = F[it[1]]
			if flag then items[#items + 1] = bagFlagRow(bag, flag, flagText(flag, it[2])) end
		end
	end
	items[#items + 1] = { text = BAG_FILTER_IGNORE or "Ignore this bag", heading = true, disabled = true }
	local cleanup, junk = BAG_FILTER_CLEANUP or "Cleanup", SELL_ALL_JUNK_ITEMS_EXCLUDE_FLAG or "Sell Junk"
	if bag == 0 then
		if C_Container.GetBackpackAutosortDisabled then
			items[#items + 1] = flagRow(cleanup, C_Container.GetBackpackAutosortDisabled, C_Container.SetBackpackAutosortDisabled)
		end
		if C_Container.GetBackpackSellJunkDisabled then
			items[#items + 1] = flagRow(junk, C_Container.GetBackpackSellJunkDisabled, C_Container.SetBackpackSellJunkDisabled)
		end
	else
		if F.DisableAutoSort then items[#items + 1] = bagFlagRow(bag, F.DisableAutoSort, cleanup) end
		if F.ExcludeJunkSell then items[#items + 1] = bagFlagRow(bag, F.ExcludeJunkSell, junk) end
	end
	-- AddButtons_BagModeToggle: the backpack and bags 1-4 only.
	if bag >= 0 and bag <= Constants.InventoryConstants.NumBagSlots then
		local on = combined()
		items[#items + 1] = { separator = true }
		items[#items + 1] = { text = on and (BAG_COMMAND_CONVERT_TO_INDIVIDUAL or "Convert to individual bags") or (BAG_COMMAND_CONVERT_TO_COMBINED or "Convert to combined bag"),
			onClick = function()
				SetCVar("combinedBags", on and "0" or "1")
				relook()
			end }
	end
	return items
end

-- The stock portrait's tooltip: the bag's name (its quality's colour), its
-- binding, what it is assigned to, "Click for Bag Settings".
local BINDINGS = { [0] = "TOGGLEBACKPACK", "TOGGLEBAG4", "TOGGLEBAG3", "TOGGLEBAG2", "TOGGLEBAG1", "TOGGLEREAGENTBAG1" }
local function bagTip(owner, bag)
	GameTooltip:SetOwner(owner, "ANCHOR_LEFT")
	local text, r, g, b = bagName(bag), 1, 1, 1
	if bag > 0 then
		local q = GetInventoryItemQuality("player", C_Container.ContainerIDToInventoryID(bag))
		if q and C_Item and C_Item.GetItemQualityColor then r, g, b = C_Item.GetItemQualityColor(q) end
	end
	local key = BINDINGS[bag] and GetBindingKey(BINDINGS[bag])
	GameTooltip:SetText(key and (text .. " " .. (NORMAL_FONT_COLOR_CODE or "") .. "(" .. key .. ")" .. (FONT_COLOR_CODE_CLOSE or "")) or text, r, g, b)
	local list = assigned(bag)
	if list then GameTooltip:AddLine((BAG_FILTER_ASSIGNED_TO or "Assigned to: %s"):format(list), nil, nil, nil, true) end
	if bag ~= KEYRING_CONTAINER then ns.TooltipHint(CLICK_BAG_SETTINGS or "Click for Bag Settings") end
	GameTooltip:Show()
end

function showSettings(owner, bag)
	if W.MenuShown(owner) then return W.HideMenu() end
	local items = bagSettings(bag)
	if #items > 0 then W.ShowMenu(owner, items, { minWidth = 180, short = true }) end
end

local LABELS = { [0] = "Backpack", [1] = "Bag 1", [2] = "Bag 2", [3] = "Bag 3", [4] = "Bag 4", [5] = "Reagent bag" }

-- What every window does on show and hide: the stack, the sounds, the new
-- items seen, the search ours set.
local function wire(v)
	local f = v.f
	f:HookScript("OnShow", function()
		PlaySound(SOUNDKIT.IG_BACKPACK_OPEN)
		order[#order + 1] = v
		restack()
	end)
	f:HookScript("OnHide", function()
		PlaySound(SOUNDKIT.IG_BACKPACK_CLOSE)
		for i = #order, 1, -1 do if order[i] == v then table.remove(order, i) end end
		if not anyOpen() then opener = nil end
		-- As the stock frame's hide (UpdateNewItemList): seen now, no longer new.
		for bag in pairs(v.has or {}) do
			if holders[bag]:GetParent() == v.grid then
				for slot = 1, laid[bag] or 0 do
					C_NewItems.RemoveNewItem(bag, slot)
					newItems[key(bag, slot)] = nil
				end
			end
		end
		-- The client's one search is the bank's too: ours ends only what it set.
		if v.search and v.search:GetText() ~= "" then
			v.search:SetText("")
			C_Container.SetItemSearch("")
		end
		restack()
	end)
	Polestar.CloseOnEscape(f:GetName())
end

-- The combined window: a Polestar shell.
local function buildMain()
	local v = { key = "main", cols = COLS, top = TOP }
	-- As wide as the grid needs: its columns, the compact pad (ns.Compact's) each side, the frame's 2px edge.
	local width = COLS * (SIZE + GAP) - GAP + 2 * (W.SHELL.pad - 8) + 2
	local f = ns.Shell(NAME, { width = width, height = 400, searchPlaceholder = "Search the bags",
		onSearch = function(text) C_Container.SetItemSearch(text or "") end })
	v.f, v.search = f, f.Search
	ns.Float(f, "Bags", unlocked)
	-- The shell drags only a frame that answers IsMovable (as ns.Dock's).
	local isMovable = f.IsMovable
	f.IsMovable = function(self) return unlocked() and isMovable(self) end
	ns.WindowMenu(f, "bags", menu)
	ns.Plain(f)
	ns.Compact(f)
	ns.TopNav(f, {}, nil, function() end) -- the search onto the tab row
	strip = ns.ItemGrid(f.Body, 6, STRIP, 4)
	strip:SetPoint("TOPLEFT", f.Body, "TOPLEFT", f.psPad, -16)
	f.psStrip = strip
	v.money = ns.Money(f.Body)
	v.money:SetPoint("RIGHT", f.Body, "TOPRIGHT", -f.psPad, -16 - STRIP / 2)
	v.grid = CreateFrame("Frame", nil, f.Body)
	v.grid:SetSize(COLS * (SIZE + GAP) - GAP, 1)
	v.grid:SetPoint("TOPLEFT", f.Body, "TOPLEFT", f.psPad, -TOP)
	f.psGrid = v.grid
	return v
end

-- A separate bag's window, as small as the stock ContainerFrame (178 wide, 4
-- columns): the window's ground and edge, a slim head (Polestar's band and
-- rim, the bag's name, close; the backpack's "..." menu), the grid; the
-- backpack's also the search and Clean up over its grid and the money under
-- it, as the stock backpack frame. On the Menu scale; dragged by its head.
local function buildBag(k)
	local H = ns.HUD
	local backpack = k == 0
	local v = { key = k, bag = k, cols = BAG_COLS, compact = true }
	local name = backpack and NAME .. "Backpack" or k == KEYRING_CONTAINER and NAME .. "Keyring" or NAME .. "Bag" .. k
	local f = CreateFrame("Frame", name, UIParent)
	f:Hide()
	f:SetFrameStrata("MEDIUM")
	f:SetToplevel(true)
	f:EnableMouse(true)
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:SetWidth(BAG_COLS * (SIZE + GAP) - GAP + 2 * BAG_PAD)
	Theme.Skin(f, "window")
	local function scale() f:SetScale(W.ScaleSetting("ui.menuScale") * W.SETTINGS_SCALE_BASE) end
	scale()
	Polestar.On("SETTING_CHANGED", function(path)
		if path == "ui.menuScale" or path == "" or path == "ui" then scale(); restack() end
	end)
	local head = CreateFrame("Frame", nil, f)
	head:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
	head:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
	head:SetHeight(BAG_HEAD)
	f.psDragBar = head
	head:EnableMouse(true)
	head:RegisterForDrag("LeftButton")
	-- Dropped: kept as ns.Float keeps a place (TOPLEFT off UIParent's BOTTOMLEFT).
	head:SetScript("OnDragStart", function() if unlocked() then f.psDragging = true; f:StartMoving() end end)
	head:SetScript("OnDragStop", function()
		if not f.psDragging then return end
		f.psDragging = nil
		f:StopMovingOrSizing()
		if f.SetUserPlaced then f:SetUserPlaced(false) end -- ours keeps the place, not the client's layout cache
		local x, y = f:GetLeft(), f:GetTop()
		f:ClearAllPoints()
		f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, y)
	end)
	local band = H.Head(f, head)
	H.PaintHead(band, true)
	Theme.OnChanged(function() H.PaintHead(band, true) end)
	f.Close = W.IconButton(head, "close", 20, "Close", function() f:Hide() end, 10)
	f.Close:SetPoint("RIGHT", head, "RIGHT", -4, 0)
	local right = f.Close
	if backpack then
		f.psMenu = W.IconButton(head, "menu", 20, "Menu", function(self)
			if W.MenuShown(self) then return W.HideMenu() end
			local items = menu()
			items[#items + 1] = { separator = true }
			items[#items + 1] = { text = "Use game window", icon = "window", onClick = function() ns.Switch("bags", false) end,
				tip = "The game's own bags open in their place. Type /pui bags on to come back." }
			W.ShowMenu(self, items, { minWidth = 200, short = true })
		end, 12)
		f.psMenu:SetPoint("RIGHT", f.Close, "LEFT", -2, 0)
		right = f.psMenu
	end
	-- The stock portrait's job on the bag's name (the 4-column window has no room for
	-- an icon too): hover tells the bag's settings, a click opens them; a drag still moves it.
	f.psPortrait = CreateFrame("Button", nil, head)
	f.psPortrait:SetPoint("TOPLEFT", head, "TOPLEFT", BAG_PAD, 0)
	f.psPortrait:SetPoint("BOTTOMRIGHT", right, "BOTTOMLEFT", -4, -2)
	f.psPortrait:SetScript("OnEnter", function(self) bagTip(self, k) end)
	f.psPortrait:SetScript("OnLeave", W.HideTooltip)
	f.psPortrait:SetScript("OnClick", function(self) showSettings(self, k) end)
	f.psPortrait:RegisterForDrag("LeftButton")
	f.psPortrait:SetScript("OnDragStart", head:GetScript("OnDragStart"))
	f.psPortrait:SetScript("OnDragStop", head:GetScript("OnDragStop"))
	f.Title = W.Text(f.psPortrait, "label", "text")
	f.Title:SetWordWrap(false)
	f.Title:SetJustifyH("LEFT")
	f.Title:SetPoint("LEFT", head, "LEFT", BAG_PAD, 0)
	f.Title:SetPoint("RIGHT", right, "LEFT", -4, 0)
	local top = BAG_HEAD + 4
	if backpack then
		v.search = W.SearchBox(f, "Search", function(text) C_Container.SetItemSearch(text or "") end)
		v.search:SetHeight(SEARCH_H)
		v.search:SetPoint("TOPLEFT", f, "TOPLEFT", BAG_PAD, -top)
		v.search:SetPoint("RIGHT", f, "RIGHT", -(BAG_PAD + SEARCH_H + 4), 0)
		f.Search = v.search
		f.psSort = W.IconButton(f, "layers", SEARCH_H, "Clean up", cleanUp, 12)
		f.psSort:SetPoint("LEFT", v.search, "RIGHT", 4, 0)
		top = top + SEARCH_H + 6
		v.money = ns.Money(f)
		v.money:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -BAG_PAD, BAG_PAD)
	end
	v.top, v.f = top, f
	v.grid = CreateFrame("Frame", nil, f)
	v.grid:SetSize(BAG_COLS * (SIZE + GAP) - GAP, 1)
	v.grid:SetPoint("TOPLEFT", f, "TOPLEFT", BAG_PAD, -top)
	f.psGrid = v.grid
	ns.Float(f, LABELS[k] or "Keyring", unlocked)
	return v
end

local function build(k)
	local v = k == "main" and buildMain() or buildBag(k)
	wire(v)
	views[k] = v
	return v
end

local function title(v, free, total)
	if v.compact then
		return v.f.Title:SetText(bagName(v.bag))
	end
	local sub = ("%d of %d free."):format(free, total)
	local who = ns.PlayerText(UnitName)
	W.ShellTitle(v.f, "Bags", who and (who .. " · " .. sub) or sub)
end

-- Everything of a window: the grid laid out, the window sized to it, the
-- footer. On open, when a bag comes or goes (BAG_CONTAINER_UPDATE), when the
-- look changes. The caller restacks.
function relayout(v)
	local f = v.f
	local free, total = layout(v, true)
	if v.key == "main" then paintStrip() end
	if v.money then ns.SetMoney(v.money, GetMoney()) end
	title(v, free, total)
	if v.compact then
		return f:SetHeight(v.top + v.grid:GetHeight() + BAG_PAD + (v.money and MONEY_H + 4 or 0))
	end
	local h = v.top + v.grid:GetHeight() + 24
	f:SetHeight(math.min(MAX_H, f.psHead + f.psTabsH + f.psFootH + h + 2))
	ns.Footer(f, { { label = "Clean up", onClick = cleanUp } }, {}) -- after the height: it lays the view out
	W.ShellBody(f, h)
end

-- The contents only: every slot where it is, the equipped bags, the free
-- count. A bag's slots no longer its wells: laid out again.
local function repaint()
	local moved
	for _, v in pairs(views) do
		if v.f:IsShown() then
			if not fits(v) then
				relayout(v)
				moved = true
			else
				local free, total = layout(v)
				if v.key == "main" then paintStrip() end
				title(v, free, total)
			end
		end
	end
	if moved then restack() end
end

-- The shown windows stacked as UpdateContainerFrameAnchors stacks the stock
-- ones: in the order they opened, up from the bottom right clear of the right
-- bars, a new column to the left when the screen's height runs out; one
-- closed leaves no gap. Unlocked (not ns.BagsDocked), one the player dragged
-- (or placed with Move frames) stays where it was left; docked, its place is
-- kept for when they unlock.
function restack()
	local x, y, colW
	local docked = ns.BagsDocked()
	for _, v in ipairs(order) do
		local f = v.f
		if docked or not PolestarUIDB.pos[f:GetName()] then
			local screenH = UIParent:GetHeight() * UIParent:GetEffectiveScale() / f:GetEffectiveScale()
			if not x then
				x, y, colW = -(EditModeUtil:GetRightActionBarWidth() + 10), OFFSET_Y, 0
			elseif y + f:GetHeight() > screenH then
				x, y, colW = x - colW - COLUMN_GAP, OFFSET_Y, 0
			end
			f:ClearAllPoints()
			f:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", x, y)
			y, colW = y + f:GetHeight() + SPACING, math.max(colW, f:GetWidth())
		end
	end
end

-- Stock's OpenBag: the bag's window (combined: the one window), if allowed and the bag is there.
function openBag(bag)
	if not ContainerFrame_AllowedToOpenBags() then return end
	local k = viewKey(bag)
	if shown(bag) or (k ~= "main" and not canHold(bag)) then return end
	local v = views[k] or build(k)
	look = combined()
	relayout(v)
	v.f:Show()
end

local function closeBag(bag)
	local v = views[viewKey(bag)]
	if v then v.f:Hide() end
end

function closeAll()
	for _, v in pairs(views) do v.f:Hide() end
end

-- Stock's ToggleBag (and ToggleBackpack, bag 0): an open backpack closes every bag.
local function toggleBag(bag)
	if shown(bag) then
		if bag == 0 or combined() then closeAll() else closeBag(bag) end
	else
		openBag(bag)
	end
end

-- Stock's OpenAllBagsInternal: the backpack and bags 1 to the reagent bag (not the keyring).
local function openAll()
	openBag(0)
	if combined() then return end
	for bag = 1, Constants.InventoryConstants.NumBagSlots + 1 do openBag(bag) end
end

-- Stock's ToggleAllBags: the open ones close; unless every bag was open, all open.
local function toggleAll()
	if combined() then return toggleBag(0) end
	local open, total = 0, 1
	for _, bag in ipairs({ 0, KEYRING_CONTAINER }) do
		if shown(bag) then open = open + 1; closeBag(bag) end
	end
	for bag = 1, Constants.InventoryConstants.NumBagSlots + 1 do
		if numSlots(bag) > 0 then total = total + 1 end
		if shown(bag) then open = open + 1; closeBag(bag) end
	end
	if open < total then openAll() end
end

M.Show = openAll

-- ns.OpenBags / ns.CloseBags (Core.lua): an NPC window of ours opens every
-- bag and closes them only if it opened them, as the stock FRAME_THAT_OPENED_BAGS.
function M.Open(frame)
	if anyOpen() then return end
	openAll()
	if anyOpen() then opener = frame and frame:GetName() end
end
function M.Close(frame)
	if frame and frame:GetName() ~= opener then return end
	closeAll()
end

-- ns.SetBagsDocked: docked again, every shown window snaps back to the stack.
function M.Restack() restack() end

-- A bag's window shows (the bag bar lights its slot).
function M.IsOpen(bag) return shown(bag) end

---------------------------------------------------------------------------
-- The game's doors
---------------------------------------------------------------------------

-- While ours is on, the stock bag frames live under a hidden frame of ours
-- (docs/CLIENT.md, rule 19): the game's toggles still open and close them,
-- their state stays the game's, but they never show, so their OnShow/OnHide
-- never run, from our code or any, and nothing of theirs is tainted. Moved
-- only while hidden (a shown one moved would run its OnShow/OnHide as ours);
-- one shown when ours switched on is parked once it closes.
local parked = {} -- stock frame -> its own parent
local hider
local function reparent(fr, p)
	local strata, level = fr:GetFrameStrata(), fr:GetFrameLevel()
	fr:SetParent(p)
	fr:SetFrameStrata(strata)
	fr:SetFrameLevel(level)
end
local function park()
	if not hider then
		hider = CreateFrame("Frame", nil, UIParent)
		hider:SetAllPoints(UIParent) -- the stock frames anchor to their parent's corner
		hider:Hide()
	end
	local frames = { ContainerFrameCombinedBags }
	for i = 1, NUM_CONTAINER_FRAMES do frames[#frames + 1] = _G["ContainerFrame" .. i] end
	for _, fr in ipairs(frames) do
		if not parked[fr] and not fr:IsShown() then
			parked[fr] = fr:GetParent()
			reparent(fr, hider)
		end
	end
end
-- Switched off: each given back closed. Hide() first, while invisible (no
-- script runs): given back shown, it would show and run its OnShow as ours.
-- One another addon has since re-parked stays theirs.
local function unpark()
	for fr, p in pairs(parked) do
		if fr:GetParent() == hider then
			fr:Hide()
			reparent(fr, p)
		end
	end
	parked = {}
end

-- The stock toggles open from the inside (ToggleAllBags -> OpenBackpack ->
-- ToggleBackpack -> ToggleBag -> ...), and the parked frames' state need not
-- be ours (ours also opens and closes on its own): so what the game asked is
-- decided once, at the end of the frame, from every call of that frame, the
-- outermost kind first (all bags, the backpack, a bag, an open, a close).
local pending
local function settle()
	local p = pending
	pending = nil
	if combined() then
		-- One window: any toggle flips it (from ours at the frame's first call).
		if p.all or p.backpack or p.toggle then
			if p.was then closeAll() else openAll() end
		elseif p.open or p.openAll or p.context then
			openAll()
		elseif p.close then
			closeAll()
		end
	elseif p.all then
		toggleAll()
	elseif p.backpack then
		toggleBag(0)
	elseif p.toggle then
		for _, bag in ipairs(p.toggles) do toggleBag(bag) end
	elseif p.openAll then
		if not anyOpen() then openAll() end
	elseif p.open or p.context then
		for _, bag in ipairs(p.opens) do openBag(bag) end
		if #p.opens == 0 then openBag(0) end -- the parked frames already open: ours shows the backpack
	elseif p.close then
		closeAll()
	end
	if p.opener and anyOpen() then opener = p.opener end
end

local function asked(kind, frame, bag)
	if not ns.Enabled("bags") then return end
	park()
	if not pending then
		pending = { was = anyOpen(), toggles = {}, opens = {} }
		C_Timer.After(0, settle)
	end
	if kind == "close" then
		-- Only the frame that opened ours (or none named) closes it.
		if frame and frame:GetName() ~= opener then return end
	elseif (kind == "openAll" or kind == "context") and frame and not pending.was and not pending.opener then
		pending.opener = frame:GetName()
	end
	if kind == "toggle" then pending.toggles[#pending.toggles + 1] = bag end
	if kind == "open" then pending.opens[#pending.opens + 1] = bag end
	pending[kind] = true
end

function M.Enable()
	-- The preview loads the stock bags only in bag scenes (stub_bags.lua).
	if not ToggleAllBags then return end
	look = combined()
	-- The keys open ours and run no stock code (docs/CLIENT.md, rule 8), with
	-- the bag the game's binding names (Bindings: TOGGLEBAG1 is bag 4); the bag
	-- bar stays the game's (rule 17): its clicks run the stock toggles on the
	-- parked frames, and the hooks below follow them.
	local keys = { OPENALLBAGS = toggleAll }
	for k, bag in pairs({ TOGGLEBACKPACK = 0, TOGGLEBAG1 = 4, TOGGLEBAG2 = 3, TOGGLEBAG3 = 2, TOGGLEBAG4 = 1, TOGGLEREAGENTBAG1 = 5 }) do
		keys[k] = function() toggleBag(bag) end
	end
	ns.Doors("bags", "Bags", keys)
	hooksecurefunc("ToggleAllBags", function() asked("all") end)
	hooksecurefunc("ToggleBackpack", function() asked("backpack") end)
	hooksecurefunc("ToggleBag", function(bag) asked("toggle", nil, bag) end)
	hooksecurefunc("OpenBag", function(bag) asked("open", nil, bag) end)
	hooksecurefunc("OpenBackpack", function() asked("open", nil, 0) end)
	hooksecurefunc("OpenAllBags", function(frame) asked("openAll", frame) end)
	hooksecurefunc("OpenAllBagsMatchingContext", function(frame) asked("context", frame) end)
	-- Not CloseBag/CloseBackpack: CloseAllBags calls them past its own opener
	-- check (the stock one's), which need not be ours.
	hooksecurefunc("CloseAllBags", function(frame) asked("close", frame) end)
	-- Each event repaints only what it changed, as the stock ContainerFrame: a
	-- sort fires ITEM_LOCK_CHANGED twice a moved slot (one well each) and
	-- BAG_UPDATE_DELAYED once the bags settled (every slot, no layout).
	local function on(e, fn)
		Polestar.RegisterEvent(e, function(_, ...) if anyOpen() then fn(...) end end)
	end
	-- A bag gone closes its window, as the stock one; the rest laid out again.
	on("BAG_CONTAINER_UPDATE", function()
		for _, v in pairs(views) do
			if v.f:IsShown() then
				if v.bag and not canHold(v.bag) then v.f:Hide() else relayout(v) end
			end
		end
		restack()
	end)
	for _, e in ipairs({ "BAG_UPDATE_DELAYED", "BAG_NEW_ITEMS_UPDATED", "QUEST_ACCEPTED", "PLAYER_REGEN_ENABLED" }) do on(e, function() repaint() end) end
	on("UNIT_QUEST_LOG_CHANGED", function(unit) if unit == "player" then repaint() end end)
	-- An equipped item's lock names no slot.
	on("ITEM_LOCK_CHANGED", function(bag, slot)
		local w = slot and laid[bag] and slot <= laid[bag] and wells[bag][slot]
		if w then paintSlot(w) end
	end)
	on("BAG_UPDATE_COOLDOWN", function()
		eachWell(function(w)
			local was = w.psGrey
			w.psGrey = paintCooldown(w) -- an emptied slot's cooldown reads 0: cleared too
			if was and not w.psGrey then w.Icon:SetVertexColor(1, 1, 1) end -- usable again (ns.PaintItem's colour)
		end)
	end)
	on("INVENTORY_SEARCH_UPDATE", function()
		eachWell(function(w) paintSearch(w, C_Container.GetContainerItemInfo(w.psBag, w.psSlot)) end)
	end)
	on("PLAYER_MONEY", function()
		for _, v in pairs(views) do if v.money then ns.SetMoney(v.money, GetMoney()) end end
	end)
	-- The look changed elsewhere (the game's settings): the open bags open again in it.
	Polestar.RegisterEvent("CVAR_UPDATE", function(_, name)
		if name == "combinedBags" and combined() ~= look then relook() end
	end)
	M.ready = true
	park()
end

-- ns.Switch: on parks the stock frames, off closes ours and gives them back, live.
function M.Apply()
	if not M.ready then return end
	if ns.Enabled("bags") then park() else closeAll(); unpark() end
end

-- The stock window, for the button that switches back to ours (Core.lua).
function M.stock() return ContainerFrameCombinedBags and ContainerFrameCombinedBags:IsShown() and ContainerFrameCombinedBags end

ns.Module("bags", M)
