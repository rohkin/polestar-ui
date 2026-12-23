-- The Bank (docs/windows/bank.md): the banker's Character and Warband banks in
-- a Polestar shell. The stock BankFrame ends the bank as it hides, so it is
-- never opened: ours takes the interaction (ns.Interaction, Core/Doors.lua).
-- Forever's stock bank (Camelot's BankFrame.lua) is a bank of bags
-- (C_Bank.ShouldUsePlayerBagsInBank): each bank shows every bought bag's slots
-- in one grid, with a strip of its bag slots to put bags in and buy. A client
-- that reports tabs instead shows each tab on its own.

local ADDON, ns = ...
local W = Polestar.Widgets
local Theme = Polestar.Theme

local NAME = "PolestarUIBank"
local CHAR, ACCT -- Enum.BankType's, read as the window is built
local COLS = 11
local PAD, HEAD, ROW, GAP, FOOT = 12, 32, 40, 12, 32
local SIZE, WGAP, STRIP, TOGGLE = 36, 4, 28, 24
local LINE_H, LINE_TEXT = 3, 5
local SIZES, SCREEN_MARGIN = { SIZE, 32, 28 }, 60
local TOP = HEAD + ROW + GAP -- the grid's top
local WIDTH = COLS * (SIZE + WGAP) - WGAP + 2 * PAD -- the normal width; the head needs it

local f, grid, strip, money
local shown -- the shown bank type (bags), or the shown tab's container ID (tabs)
local cur = {} -- as last painted: the bank type (t), its label, its containers' signature (sig)
local at = {} -- the shown wells, by container and slot
local M = { reloadOff = true } -- ns.Interaction: hiding the stock window ends the interaction
local paint, buy

local function bagMode() return C_Bank.ShouldUsePlayerBagsInBank() end

-- Polestar's dialogs of ours, so ours closes them as the bank ends
-- (BankPanelMixin:CloseAllBankPopups).
local asked
local function ask(spec, body)
	asked = spec
	if body then return ns.ModalWith(spec, body) end
	return W.Modal(spec)
end

local function enter(w)
	GameTooltip:SetOwner(w, "ANCHOR_RIGHT")
	if w.psFreeShown then -- the free entry (paintFree): the slot under it is only its first
		GameTooltip:SetText(("%d free"):format(w.psFreeCount or 0))
		GameTooltip:AddLine(w.psType == ACCT and "Free slots in the Warband bank." or "Free slots in the bank.", nil, nil, nil, true)
		ns.TooltipHint("Drop an item here to put it in.")
	else
		GameTooltip:SetBagItem(w.psBag, w.psSlot)
	end
	GameTooltip:Show()
end

-- Picks up from or places on a slot; a refundable item going into the Warband
-- bank asks first, and goes only if still held (BankPanelItemButtonMixin:HandleItemPickup,
-- ACCOUNT_BANK_DEPOSIT_NO_REFUND_CONFIRM).
-- While a spell waits for its item, picking up is applying it, forbidden to
-- us: the overlay's secure click does that ("target-bag", below).
local function pickupNow(w)
	local held = C_Cursor.GetCursorItem()
	if held and w.psType == ACCT and C_Bank.CanUseBank(ACCT) and C_Item.CanBeRefunded(held) then
		local guid = C_Item.GetItemGUID(held)
		return ask({ title = "Deposit a refundable item?", text = "Once in the Warband bank, it can no longer be sold back for a refund.",
			action = "Deposit", onCancel = ClearCursor, onAccept = function()
				local now = C_Cursor.GetCursorItem()
				if now and C_Item.GetItemGUID(now) == guid then ns.Pickup(C_Container.PickupContainerItem, w.psBag, w.psSlot) end
			end })
	end
	C_Container.PickupContainerItem(w.psBag, w.psSlot)
end
local function pickup(w) ns.Pickup(pickupNow, w) end

-- Splitting a stack: how many to pick up, on a stepper in Polestar's dialog.
local stepper, stepN, stepMax
local function split(bag, slot)
	local it = C_Container.GetContainerItemInfo(bag, slot)
	if not it or it.isLocked or it.stackCount < 2 then return end
	stepper = stepper or ns.Stepper(UIParent, { get = function() return stepN end, set = function(n) stepN = n end, max = function() return stepMax end })
	stepN, stepMax = 1, it.stackCount
	ask({ title = "Split the stack", text = "How many to pick up?", action = "Pick up",
		onAccept = function() C_Container.SplitContainerItem(bag, slot, stepN) end }, stepper)
	stepper.Paint()
end

-- A slot's click as the stock bank's (BankPanelItemButtonMixin:OnClick): a
-- modified click links or splits, a left-click picks up or places. The
-- unmodified right-click (to the bags) is the overlay's secure "item" action.
local function click(w, button)
	if IsModifiedClick() then
		if HandleModifiedItemClick(C_Container.GetContainerItemLink(w.psBag, w.psSlot)) then return end
		if not CursorHasItem() and IsModifiedClick("SPLITSTACK") then split(w.psBag, w.psSlot) end
	elseif button == "LeftButton" then
		pickup(w)
	end
end

-- Right-click is the protected UseContainerItem, and a click while a spell
-- waits for its item applies it: a secure button of ours over the hovered
-- slot, out of combat (docs/CLIENT.md, rule 4), handing its other clicks and
-- drops back to the slot.
local overlay = ns.Overlay("PolestarUIBankSlot", {
	enter = enter,
	pickup = pickup,
	setup = function(over)
		-- The spell applied, targeting is over by PostClick: no pickup after it.
		over:HookScript("PreClick", function(self) self.psTargeting = SpellIsTargeting() end)
		over:HookScript("PostClick", function(self, button) if not self.psTargeting then click(self.psTarget, button) end end)
		over:HookScript("OnReceiveDrag", function(self) pickup(self.psTarget) end)
	end,
	attrs = function(over, w)
		-- An empty slot gets no action: the game's "item" action expects an item.
		over:SetAttribute("type2", C_Container.GetContainerItemInfo(w.psBag, w.psSlot) and "item" or nil)
		over:SetAttribute("item", w.psBag .. " " .. w.psSlot)
		over:SetAttribute("*target-bag*", w.psBag)
		over:SetAttribute("*target-slot*", w.psSlot)
	end,
})

local function wire(w)
	if w.psBank then return end
	w.psBank = true
	w:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	w:RegisterForDrag("LeftButton")
	w:HookScript("OnEnter", function(self)
		enter(self)
		overlay(self)
	end)
	w:HookScript("OnLeave", W.HideTooltip)
	w:SetScript("OnClick", click)
	w:SetScript("OnDragStart", pickup)
	w:SetScript("OnReceiveDrag", pickup)
	-- The game's quest marks and cooldown sweep, as the stock slot shows them.
	w.psQuest = w:CreateTexture(nil, "OVERLAY")
	w.psQuest:SetAllPoints(w.Icon)
	w.psCooldown = CreateFrame("Cooldown", nil, w, "CooldownFrameTemplate")
	w.psCooldown:SetAllPoints(w.Icon)
	-- Lit while the cursor is on the bag the slot belongs to (BagIndicator).
	w.psGlow = w:CreateTexture(nil, "OVERLAY", nil, 2)
	w.psGlow:SetTexture("Interface\\Buttons\\WHITE8X8")
	w.psGlow:SetAllPoints(w)
	W.Painter(w.psGlow, function(t) t:SetVertexColor(Theme.Wash("selected")) end)
	w.psGlow:Hide()
end

-- The search dims what does not match.
local function paintSearch(w, it)
	w:SetAlpha(w.psFreeShown and 0 or it and it.isFiltered and 0.25 or 1) -- the free entry's well stays unseen
end

-- A slot's cooldown sweep. A slot known `empty` is cleared, and so is one
-- whose item has no cooldown (CooldownFrame_Set clears on a 0 duration): a
-- sort moves the item away and the well keeps its Cooldown frame.
local function paintCooldown(w, empty)
	if not CooldownFrame_Set then return end -- the preview's bank scenes without it
	local start, duration, on = C_Container.GetContainerItemCooldown(w.psBag, w.psSlot)
	if empty then
		CooldownFrame_Clear(w.psCooldown)
	elseif ns.Clean(start) and ns.Clean(duration) then
		CooldownFrame_Set(w.psCooldown, start, duration, ns.Clean(on))
	end
end

local api = Polestar.API
local function paintSlot(w)
	local it = C_Container.GetContainerItemInfo(w.psBag, w.psSlot)
	w.psIt = it
	ns.PaintItem(w, it and { icon = it.iconFileID, quality = it.quality, count = it.stackCount, desat = it.isLocked })
	paintSearch(w, it)
	local q = it and C_Container.GetContainerItemQuestInfo(w.psBag, w.psSlot)
	w.psQuest:SetShown(q ~= nil and (q.questID ~= nil or q.isQuestItem))
	if q then w.psQuest:SetTexture(q.questID and not q.isActive and TEXTURE_ITEM_QUEST_BANG or TEXTURE_ITEM_QUEST_BORDER) end
	paintCooldown(w, not it)
	-- Polestar's marks (0.4.5), as the Bags' wells (Bags.lua paintSlot): only when the slot's item changed.
	local link = it and ns.Clean(it.hyperlink)
	local marked = link or (not it and "")
	if api and api.PaintBagButton and marked and marked ~= w.psMarked then
		w.psMarked = marked
		api.PaintBagButton(w, w.psBag, w.psSlot, link)
	end
	return it
end

---------------------------------------------------------------------------
-- Bag slots (Forever's bank of bags): BankItemButtonBagMixin
---------------------------------------------------------------------------

local function bagSlots(t) return t == CHAR and Enum.BagIndex.Characterbanktab or Enum.BagIndex.Accountbanktab end
local function bagContainer(t, n) return (t == CHAR and Enum.BagIndex.CharacterBankTab_1 or Enum.BagIndex.AccountBankTab_1) + n - 1 end

local function glow(container, on)
	for _, w in ipairs({ grid:GetChildren() }) do
		if w.psGlow then w.psGlow:SetShown(on and w:IsShown() and w.psBag == container) end
	end
end

local function wireBag(b)
	if b.psBagSlot then return end
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	b:RegisterForDrag("LeftButton")
	-- A bag goes in or comes out as any item: picked up and placed. A slot
	-- not bought yet buys the next (the stock Purchase button beside them).
	local function take(self) ns.Pickup(C_Container.PickupContainerItem, bagSlots(self.psType), self.psNum) end
	b:SetScript("OnClick", function(self)
		if self.psBought then take(self) else buy(self.psType) end
	end)
	b:SetScript("OnDragStart", take)
	b:SetScript("OnReceiveDrag", take)
	b:HookScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		if not self.psBought then
			local d = C_Bank.CanPurchaseBankTab(self.psType) and C_Bank.FetchNextPurchasableBankTabData(self.psType)
			GameTooltip:SetText("Bag slot not bought yet")
			if d then
				local r, g, bl = Theme.Color(d.canAfford and "text" or "danger")
				GameTooltip:AddLine("The next costs " .. ns.Coins(d.tabCost) .. ".", r, g, bl)
				ns.TooltipHint("Click to buy it.")
			end
		elseif not GameTooltip:SetBagItem(bagSlots(self.psType), self.psNum) then
			GameTooltip:SetText("Bag slot")
			ns.TooltipHint("Drop a bag here to add its slots to the bank.")
		end
		GameTooltip:Show()
		glow(bagContainer(self.psType, self.psNum), true)
	end)
	b:HookScript("OnLeave", function(self)
		W.HideTooltip()
		glow(nil, false)
	end)
	b.psBagSlot = true
end

-- The bank's bag slots past its first, bought or not (RefreshBagButtons).
local function paintBags(t, bought)
	local n = C_Bank.FetchMaxNumBankTabs(t) - 1
	strip.Shape(math.max(1, n), STRIP)
	local wells = strip.Layout(n)
	for k, b in ipairs(wells) do
		wireBag(b)
		b.psType, b.psNum, b.psBought = t, k + 1, bought[k + 1] ~= nil
		local it = b.psBought and C_Container.GetContainerItemInfo(bagSlots(t), k + 1)
		ns.PaintItem(b, it and { icon = it.iconFileID, quality = it.quality })
		b:SetAlpha(b.psBought and 1 or 0.45)
	end
	return n
end

---------------------------------------------------------------------------
-- Money and buying
---------------------------------------------------------------------------

-- Polestar's dialog with a money input of ours, made once.
local moneyIn, amount, cost
local function moneyDialog(spec, fn, bankType)
	moneyIn = moneyIn or ns.MoneyInput(UIParent, function(c) amount = c end)
	amount = 0
	moneyIn.Set(0)
	spec.onAccept = function() if amount > 0 then fn(bankType, amount) end end
	ask(spec, moneyIn)
end

-- A bag slot or a tab: its cost, red when short (CONFIRM_BUY_BANK_TAB).
function buy(bankType)
	local d = C_Bank.FetchNextPurchasableBankTabData(bankType)
	if not d then return end
	cost = cost or ns.Money(UIParent)
	ns.SetMoney(cost, d.tabCost, not d.canAfford and "danger" or nil)
	ask({ title = d.purchasePromptTitle ~= "" and d.purchasePromptTitle or "Buy a bank slot", text = d.purchasePromptBody, action = "Buy",
		onAccept = function() C_Bank.PurchaseBankTab(bankType) end }, cost)
end

local function deposit(bankType)
	if bankType ~= ACCT then return C_Bank.AutoDepositItemsIntoBank(bankType) end
	-- As the stock bank warns (ACCOUNT_BANK_DEPOSIT_ALL_NO_REFUND_CONFIRM).
	ask({ title = "Deposit all", text = "Items you could still sell back for a refund stop being refundable in the Warband bank.",
		action = "Deposit", onAccept = function() C_Bank.AutoDepositItemsIntoBank(bankType) end })
end

-- Sorting, asked first unless the player said not to (BankAutoSortButtonMixin,
-- BankCleanUpConfirmationPopup and its bankConfirmTabCleanUp setting).
local quiet
-- While a Clean up runs, a slot it empties leaves no gap (ns.SortWindow, Bags.lua).
local sorting
local function cleanUp(bankType)
	local function sort()
		PlaySound(SOUNDKIT.UI_BAG_SORTING_01)
		sorting = sorting or ns.SortWindow("bankSortEnd") -- Bags.lua loads after us
		sorting.Start()
		C_Container.SortBank(bankType)
		if cur.cats and f:IsShown() then paint() end -- the gaps go now
	end
	if not GetCVarBool("bankConfirmTabCleanUp") then return sort() end
	if not quiet then
		quiet = CreateFrame("Frame", nil, UIParent)
		quiet:SetSize(240, 20)
		quiet.Check = W.Checkbox(quiet)
		quiet.Check:SetPoint("LEFT", quiet, "LEFT", 0, 0)
		local label = W.Text(quiet, "label", "text")
		label:SetPoint("LEFT", quiet.Check, "RIGHT", 8, 0)
		label:SetText("Do not ask again")
	end
	quiet.Check:SetChecked(false)
	ask({ title = "Clean up the bank?", text = "Items are sorted and stacked across its slots.", action = "Clean up", onAccept = function()
		SetCVar("bankConfirmTabCleanUp", quiet.Check:GetChecked() and "0" or "1")
		sort()
	end }, quiet)
end

---------------------------------------------------------------------------
-- The window: the guide panel, as the combined bags (Bags.lua buildMain, the
-- player's pick, 2026-12-17: the bank to match): a plain head (the banks as
-- text tabs, the banker muted; gold glyphs: search, Clean up, menu; close),
-- a row under it (the bag slots' toggle and strip, the space line), the grid
-- (never a scrollbar: it widens, then shrinks its wells, to fit the screen),
-- and a footer row of links and the money. The window's skin and border kept.
---------------------------------------------------------------------------

local head, row, foot, line, usedText, freeText, search, searching
local tabs, links = {}, {}

-- Locked banks say why (BankPanelLockPromptMixin).
local function lockedText(reason)
	local R = Enum.BankLockedReason
	return reason == R.BankConversionFailed and "This bank could not be converted. Try again later."
		or reason == R.BankDisabled and "This bank is disabled."
		or reason == R.NoAccountInventoryLock and "Another of your characters is using the Warband bank."
		or "This bank is locked."
end

local function slotsShown() return ns.BagsDB().bankSlots ~= false end

-- A head tab: the bank's name in the heading's face, the shown one in the
-- text colour, the others muted (lit under the cursor), as the chat's tabs.
local function tab(i)
	local b = tabs[i]
	if b then return b end
	b = CreateFrame("Button", nil, f.psTabs)
	-- Both faces made once; b.Label is the one shown.
	b.psFaces = {}
	for _, role in ipairs({ "heading", "label" }) do
		b.psFaces[role] = W.Text(b, role, "textMuted")
		b.psFaces[role]:SetPoint("LEFT", b, "LEFT", 0, 0)
	end
	b.Label = b.psFaces.heading
	b:SetScript("OnEnter", function(self) if not self.psOn then W.Color(self.Label, "text") end end)
	b:SetScript("OnLeave", function(self) if not self.psOn then W.Color(self.Label, "textMuted") end end)
	b:SetScript("OnClick", function(self) self.psPick(self.psKey) end)
	tabs[i] = b
	return b
end

-- A footer link ("Deposit all ›"), as the bags' "Clean up ›".
local function link(i)
	local b = links[i]
	if b then return b end
	b = W.Link(foot, "", function(self) if self.psRun then self.psRun() end end)
	links[i] = b
	return b
end

-- The "..." menu: Sort into categories (the bags' setting), Settings..., then Use game window (as ns.WindowMenu's).
local function menuButton()
	local b = W.IconButton(head, "menu", 24, "Menu", function(self)
		if W.MenuShown(self) then return W.HideMenu() end
		local db = ns.BagsDB()
		local items = { { text = "Sort into categories", checked = db.view == "categories" or nil,
			tip = "Groups the items by kind (Consumables, Armor, Junk...) instead of by bag, as the bags do.",
			onClick = function()
				db.view = db.view == "categories" and "grid" or "categories"
				ns.BagsRefresh()
			end } }
		if ns.ShowSettings and Polestar.UI then
			items[#items + 1] = { text = "Settings\226\128\166", icon = "gear", onClick = function() ns.ShowSettings("bank") end,
				tip = "Polestar: UI's page in Polestar's settings." }
		end
		items[#items + 1] = { separator = true }
		items[#items + 1] = { text = "Use game window", icon = "window", onClick = function() ns.Switch("bank", false) end,
			tip = "After /reload, the game's own window opens in its place. Type /pui bank on to come back." }
		W.ShowMenu(self, items, { minWidth = #items > 1 and 200 or nil, short = true })
	end, 12)
	W.SetIconState(b, true)
	return b
end

local function paintHead()
	local on = searching or (search:GetText() or "") ~= ""
	search:SetShown(on)
	f.psTabs:SetShown(not on)
	f.Subtitle:SetShown(not on)
	W.SetIconState(f.psFind, true)
end

local function build()
	CHAR, ACCT = Enum.BankType.Character, Enum.BankType.Account
	f = CreateFrame("Frame", NAME, UIParent)
	f:Hide()
	f:SetFrameStrata("MEDIUM")
	f:SetToplevel(true)
	f:EnableMouse(true)
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:SetWidth(WIDTH)
	f:SetHeight(TOP + GAP + FOOT)
	f.psPad = PAD
	-- The title a game-art look writes in its title bar (ns.WindowTitle), set before the first paint.
	f.psTitle = "Bank"
	Theme.Skin(f, "window")
	M.psFrame = f
	-- On the Menu scale, as our shells.
	local function scale() f:SetScale(ns.MenuScale()) end
	scale()
	Polestar.On("SETTING_CHANGED", function(path)
		if path == "ui.menuScale" or path == "" or path == "ui" then scale(); ns.Relayout() end
	end)
	ns.Dock(f)
	-- The head, over the skin's border art (Celestial's ornate frame, 40 levels up).
	head = CreateFrame("Frame", nil, f)
	head:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
	head:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
	head:SetHeight(HEAD)
	head:SetFrameLevel(f:GetFrameLevel() + 50)
	f.Header = head
	head:EnableMouse(true)
	head:RegisterForDrag("LeftButton")
	-- Dragged while not docked (ns.Dock answers IsMovable).
	head:SetScript("OnDragStart", function() if f:IsMovable() then f.psDragging = true; f:StartMoving() end end)
	head:SetScript("OnDragStop", function()
		if not f.psDragging then return end
		f.psDragging = nil
		f:StopMovingOrSizing()
		if f.SetUserPlaced then f:SetUserPlaced(false) end
	end)
	ns.Rule(f, head)
	f.Close = W.IconButton(head, "close", 20, "Close", function() f:Hide() end, 10)
	f.Close:SetPoint("RIGHT", head, "RIGHT", -(PAD - 6), 0)
	f.psMenu = menuButton()
	f.psMenu:SetPoint("RIGHT", f.Close, "LEFT", -2, 0)
	f.psSort = W.IconButton(head, "layers", 24, "Clean up", function() if cur.t then cleanUp(cur.t) end end, 13)
	W.SetIconState(f.psSort, true)
	f.psSort:SetPoint("RIGHT", f.psMenu, "LEFT", -2, 0)
	f.psFind = W.IconButton(head, "search", 24, "Search the bank", function()
		searching = not searching or (search:GetText() or "") ~= ""
		if not searching then search:ClearFocus() end
		paintHead()
		if searching then search:SetFocus() end
	end, 13)
	f.psFind:SetPoint("RIGHT", f.psSort, "LEFT", -2, 0)
	-- The banks as tabs (one bank: its name alone, not clickable), the banker after them.
	f.psTabs = CreateFrame("Frame", nil, head)
	f.psTabs:SetPoint("LEFT", head, "LEFT", PAD, 0)
	f.psTabs:SetSize(1, HEAD)
	f.tabButtons = tabs
	f.Title = W.Text(head, "heading", "text") -- the shown bank's name: read by tests and the shots, drawn by its tab
	f.Title:Hide()
	f.Subtitle = W.Text(head, "label", "textMuted")
	f.Subtitle:SetPoint("LEFT", f.psTabs, "RIGHT", 10, 0)
	f.Subtitle:SetPoint("RIGHT", f.psFind, "LEFT", -8, 0)
	f.Subtitle:SetJustifyH("LEFT")
	f.Subtitle:SetWordWrap(false)
	search = W.SearchBox(head, "Search the bank", function(text) C_Container.SetItemSearch(text or "") end)
	search:SetHeight(22)
	search:SetPoint("LEFT", head, "LEFT", PAD - 2, 0)
	search:SetPoint("RIGHT", f.psFind, "LEFT", -6, 0)
	f.Search = search
	search:HookScript("OnEditFocusLost", function(self)
		if (self:GetText() or "") == "" then searching = false; paintHead() end
	end)
	search:HookScript("OnTextChanged", paintHead)
	-- The row: the bag slots' toggle, the strip while it is on, the space line.
	row = CreateFrame("Frame", nil, f)
	row:SetPoint("TOPLEFT", head, "BOTTOMLEFT", 0, 0)
	row:SetPoint("TOPRIGHT", head, "BOTTOMRIGHT", 0, 0)
	row:SetHeight(ROW)
	f.TabRow = row
	ns.Rule(f, row)
	f.psSlots = W.IconButton(row, "icon-collect", TOGGLE, "Bag slots", function()
		local db = ns.BagsDB()
		db.bankSlots = not slotsShown()
		paint()
	end, 14)
	f.psSlots:SetPoint("LEFT", row, "LEFT", PAD - 4, 0)
	strip = ns.ItemGrid(row, COLS, STRIP, 4)
	strip:SetPoint("LEFT", f.psSlots, "RIGHT", 8, 0)
	f.psStrip = strip
	line = W.ProgressLine(row, LINE_H)
	line:SetPoint("RIGHT", row, "RIGHT", -PAD, -(LINE_TEXT + 6) / 2)
	usedText = W.Text(row, "label", "textMuted")
	usedText:SetPoint("BOTTOMLEFT", line, "TOPLEFT", 0, LINE_TEXT)
	freeText = W.Text(row, "label", "textMuted")
	freeText:SetPoint("BOTTOMRIGHT", line, "TOPRIGHT", 0, LINE_TEXT)
	f.psLine, f.psUsed, f.psFreeLine = line, usedText, freeText
	grid = ns.ItemGrid(f, COLS, SIZE, WGAP)
	grid:SetPoint("TOPLEFT", f, "TOPLEFT", PAD, -TOP)
	f.psGrid = grid
	f.psNote = W.Text(f, "default", "textDim")
	f.psNote:SetPoint("TOPLEFT", f, "TOPLEFT", PAD, -TOP)
	f.psNote:SetPoint("RIGHT", f, "RIGHT", -PAD, 0)
	f.psNote:SetWordWrap(true)
	f.psNote:SetJustifyH("LEFT")
	-- The footer row: the bank's actions as links, the player's money.
	foot = CreateFrame("Frame", nil, f)
	foot:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
	foot:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
	foot:SetHeight(FOOT)
	f.Footer = foot
	ns.Rule(f, foot, true)
	money = ns.Money(foot)
	money:SetPoint("RIGHT", foot, "RIGHT", -PAD, 0)
	f.psMoney = money
	f.psActions = {}
	-- The search is the bags' too: it ends with the bank, and so do our dialogs.
	f:HookScript("OnShow", function() searching = false; paintHead() end)
	f:HookScript("OnHide", function()
		search:SetText("")
		C_Container.SetItemSearch("")
		ns.CloseModal(asked)
		if sorting then sorting.Stop() end
	end)
	paintHead()
	Polestar.CloseOnEscape(NAME)
end

-- The tabs: in a bank of bags, one per bank; with tabs, each bank's tabs
-- (named by the bank when both show) and "Buy a tab" while one can be bought.
local function navigation()
	local NAMES = { [CHAR] = "Bank", [ACCT] = "Warband bank" }
	local both = C_Bank.CanViewBank(CHAR) and C_Bank.CanViewBank(ACCT)
	local nav, sel, curType, curLabel = {}, nil, nil, nil
	for _, t in ipairs({ CHAR, ACCT }) do
		if C_Bank.CanViewBank(t) then
			if bagMode() then
				nav[#nav + 1] = { key = "t" .. t, label = NAMES[t] }
				if "t" .. t == shown or not sel then sel, curType, curLabel = "t" .. t, t, NAMES[t] end
			else
				local bank = t == CHAR and "Character" or "Warband"
				for i, d in ipairs(C_Bank.FetchPurchasedBankTabData(t) or {}) do
					local label = (d.name or "") ~= "" and d.name or ("Tab %d"):format(i)
					nav[#nav + 1] = { key = d.ID, label = both and (bank .. " " .. label) or label }
					if d.ID == shown or not sel then sel, curType, curLabel = d.ID, t, label end
				end
				if C_Bank.CanPurchaseBankTab(t) then nav[#nav + 1] = { key = "buy" .. t, label = both and (bank .. ": buy a tab") or "Buy a tab" } end
			end
		end
	end
	shown = sel
	local function pick(k)
		if type(k) == "string" and k:sub(1, 3) == "buy" then return buy(tonumber(k:sub(4))) end
		shown = k
		paint()
	end
	-- Many tabs (a bank of tabs) take the label's face, to fit the head.
	local role = #nav > 2 and "label" or "heading"
	local x = 0
	for i, it in ipairs(nav) do
		local b = tab(i)
		b.psKey, b.psPick, b.psOn = it.key, pick, it.key == shown
		b.psFaces.heading:SetShown(role == "heading")
		b.psFaces.label:SetShown(role == "label")
		b.Label = b.psFaces[role]
		b.Label:SetText(it.label)
		W.Color(b.Label, b.psOn and "text" or "textMuted")
		b:SetSize(math.floor(b.Label:GetStringWidth() + 0.5), HEAD)
		b:ClearAllPoints()
		b:SetPoint("LEFT", f.psTabs, "LEFT", x, 0)
		b:EnableMouse(#nav > 1)
		b:Show()
		x = x + b:GetWidth() + 14
	end
	for i = #nav + 1, #tabs do tabs[i]:Hide() end
	f.psTabs:SetWidth(math.max(1, x - 14))
	f.Title:SetText(curLabel or "Bank")
	return curType, curLabel
end

-- The containers a bank shows: every bought bag of it, or the one tab. Also
-- its bought bags or tabs, why it is locked, and a signature of what the
-- layout hangs on (the containers and their slot counts).
local function contents(t)
	local locked = t and C_Bank.FetchBankLockedReason(t)
	local data = t and not locked and C_Bank.FetchPurchasedBankTabData(t) or {}
	local containers, sig = {}, { tostring(locked), #data }
	if bagMode() then
		for _, d in ipairs(data) do containers[#containers + 1] = d.ID end
	elseif shown and not locked then
		containers[1] = shown
	end
	for _, id in ipairs(containers) do sig[#sig + 1] = id .. ":" .. C_Container.GetContainerNumSlots(id) end
	return containers, data, locked, table.concat(sig, " ")
end

-- The banker in the head (and what the Warband bank holds); the space line
-- says what is used and free.
local function title(free, total)
	local t = cur.t
	local banker = ns.Clean(UnitName("npc"))
	local sub = banker or ""
	if t and C_Bank.DoesBankTypeSupportMoneyTransfer(t) then
		sub = (banker and banker .. " \194\183 " or "") .. "Holds " .. ns.Coins(C_Bank.FetchDepositedMoney(t))
	end
	f.Subtitle:SetText(sub)
	line:SetShown(total > 0)
	usedText:SetShown(total > 0)
	freeText:SetShown(total > 0)
	local used = total - free
	usedText:SetText(("|c%s%d|r of %d used"):format(Theme.Hex("text"), used, total))
	freeText:SetText(("%d free"):format(free))
	-- The line's width from clean layout numbers (its anchors may not have resolved yet).
	local left = PAD - 4 + TOGGLE + (strip:IsShown() and 8 + strip:GetWidth() or 0) + 12
	W.SetProgress(line, total > 0 and used / total or 0, f:GetWidth() - PAD - left)
end

-- The hovered slot's item may have moved: its secure action follows.
local function rehover()
	local over = PolestarUIBankSlot
	if over and over:IsShown() and not InCombatLockdown() then overlay(over.psTarget) end
end

-- Categories (the bags' setting, PolestarUIDB.bags.view, and their groups:
-- ns.BagCategories, shaped in the bags' window): each slot under its group's
-- plain heading, the groups packed side by side as the combined bags lay
-- them out (Bags.lua layoutGroups), the empty slots one free entry ("35
-- slots": words over the first empty slot, unseen, so a drop there lands
-- in it). A slot keeps its group until the next layout, so an item taken
-- out leaves an empty well where it was; an item put in an empty slot, or
-- one changed in place, lays the window out again (repaint).
local HEAD_H, SECTION_GAP, HGAP, FREE_H = W.PLAIN_SECTION_H or 30, 8, 12, 20
local heads = {}
local function catView() return ns.BagsDB().view == "categories" end

local function makeHead(k)
	local head = W.SectionHeader(grid, { plain = true })
	head:SetHeight(HEAD_H)
	head.psKey = k
	head:EnableMouse(true)
	head:SetScript("OnMouseUp", function(self)
		local c = ns.BagsDB().collapsed
		c[self.psKey] = not c[self.psKey] or nil
		ns.BagsRefresh() -- the bank's too (ns.BankRefresh)
	end)
	head:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText(ns.BagCategories.Name(self.psKey))
		ns.TooltipHint((ns.BagsDB().collapsed[self.psKey] and "Click to show." or "Click to fold.") .. " The bags' window shapes the groups (right-click a heading there).")
		GameTooltip:Show()
	end)
	head:SetScript("OnLeave", W.HideTooltip)
	heads[k] = head
	return head
end

-- The free entry: the count, then "slots" muted, over the slot's unseen well.
local function paintFree(w, n)
	if not w.psFreeText then
		local t = CreateFrame("Frame", nil, grid)
		w.psFreeText = t
		w.psFreeN = W.Text(t, "number", "text")
		w.psFreeN:SetPoint("LEFT", t, "LEFT", 0, 0)
		w.psFreeWord = W.Text(t, "label", "textMuted")
		w.psFreeWord:SetPoint("LEFT", w.psFreeN, "RIGHT", 4, 0)
		w.psFreeWord:SetText("slots")
		w:HookScript("OnEnter", function(self) if self.psFreeShown then W.Color(self.psFreeWord, "text") end end)
		w:HookScript("OnLeave", function(self) W.Color(self.psFreeWord, "textMuted") end)
	end
	local t = w.psFreeText
	t:SetFrameLevel(w:GetFrameLevel() + 1)
	t:ClearAllPoints()
	t:SetAllPoints(w)
	t:Show()
	w.psFreeShown, w.psFreeCount = true, n
	w.psFreeN:SetText(n)
	w:SetSize(math.floor(w.psFreeN:GetStringWidth() + 4 + w.psFreeWord:GetStringWidth() + 0.5), FREE_H)
	w:SetAlpha(0)
	return w:GetWidth()
end

-- Lays the shown wells (`wells`, painted, each its psCat) out in groups at
-- `cols` of `size` (grid.Layout already sized them); returns the height.
local function layoutCats(wells, cols, size, free)
	local Cat = ns.BagCategories
	local db = ns.BagsDB()
	local lists, empties = {}, {}
	for _, w in ipairs(wells) do
		w.psFreeShown = nil
		if w.psFreeText then w.psFreeText:Hide() end
		paintSearch(w, w.psIt)
		if w.psCat == "empty" then
			empties[#empties + 1] = w
		else
			lists[w.psCat] = lists[w.psCat] or {}
			table.insert(lists[w.psCat], w)
		end
	end
	if #empties > 0 then lists.empty = { empties[1] } end
	for i = 2, #empties do empties[i]:Hide() end
	local width, step = cols * (size + WGAP) - WGAP, size + WGAP
	local x, y, rowH, placed = 0, 0, 0, {}
	for _, k in ipairs(Cat.Order()) do
		local list = lists[k]
		if list then
			placed[k] = true
			local head = heads[k] or makeHead(k)
			local folded = db.collapsed[k] or false
			W.SetSection(head, Cat.Name(k))
			local tone = folded and "textMuted" or Cat.Color(k) or (k == "empty" and "text" or "accent")
			W.Color(head.Text, tone)
			local textW = head.Text:GetStringWidth() + Cat.Caret(head, folded, tone)
			local n = folded and 0 or #list
			local bw, bh, c
			if k == "empty" then
				bw = math.max(n > 0 and paintFree(list[1], free) or 0, math.ceil(textW))
				bh = HEAD_H + (n > 0 and math.max(FREE_H, size) or 0)
			else
				c = math.min(cols, math.max(n, math.ceil((textW + WGAP) / step)))
				bw = c * step - WGAP
				bh = HEAD_H + (n > 0 and math.ceil(n / c) * step - WGAP or 0)
			end
			if x > 0 and x + bw > width then x, y, rowH = 0, y + rowH + SECTION_GAP, 0 end
			head:ClearAllPoints()
			head:SetPoint("TOPLEFT", grid, "TOPLEFT", x, -y)
			head:SetWidth(bw)
			head:Show()
			for i, w in ipairs(list) do
				w:ClearAllPoints()
				if i > n then
					w:Hide()
					if w.psFreeText then w.psFreeText:Hide() end
				elseif k == "empty" then
					w:SetPoint("TOPLEFT", grid, "TOPLEFT", x, -(y + HEAD_H + math.floor((size - FREE_H) / 2))) -- the words on the wells' middle
				else
					w:SetPoint("TOPLEFT", grid, "TOPLEFT", x + ((i - 1) % c) * step, -(y + HEAD_H + math.floor((i - 1) / c) * step))
				end
			end
			x, rowH = x + bw + HGAP, math.max(rowH, bh)
		end
	end
	for k, head in pairs(heads) do if not placed[k] then head:Hide() end end
	local h = math.max(1, y + rowH)
	grid:SetHeight(h)
	return h
end

local function hideCats()
	for _, head in pairs(heads) do head:Hide() end
end

-- The grid's shape: the normal 11 columns of 36 while the screen holds them;
-- taller than it, more columns (to its width), then smaller wells (as the
-- combined bags, Bags.lua fitMain). Never narrower than the normal width.
-- `measure(cols, size)` lays the grid out so and returns its height; the
-- last call is the shape kept.
local function fit(measure)
	local k = UIParent:GetEffectiveScale() / f:GetEffectiveScale()
	local screenW, screenH = UIParent:GetWidth() * k - SCREEN_MARGIN, UIParent:GetHeight() * k - SCREEN_MARGIN
	local room = screenH - (TOP + GAP + FOOT)
	local cols, size
	for _, s in ipairs(SIZES) do
		local least = math.ceil((WIDTH - 2 * PAD + WGAP) / (s + WGAP))
		local most = math.max(least, math.floor((screenW - 2 * PAD + WGAP) / (s + WGAP)))
		cols, size = most, s
		if measure(least, s) <= room then
			cols = least
			break
		end
		if measure(most, s) <= room then
			local lo, hi = least, most -- the fewest columns that fit
			while hi - lo > 1 do
				local mid = math.floor((lo + hi) / 2)
				if measure(mid, s) <= room then hi = mid else lo = mid end
			end
			cols = hi
			measure(cols, s)
			break
		end
	end
	f:SetWidth(math.max(WIDTH, cols * (size + WGAP) - WGAP + 2 * PAD))
end

-- A slot's group, kept until the next layout.
local function categorize(w, it)
	local Cat = ns.BagCategories
	local c = Cat.Of(w.psBag, w.psSlot, it, false) or (it and "other" or "empty")
	if not Cat.Exists(c) then c = it and "other" or "empty" end
	w.psCat, w.psCatLink = c, it and ns.Clean(it.hyperlink) or nil
end

-- Everything: tabs, layout, footer. On open, a tab, and the tab, setting and
-- money events.
function paint()
	local t, label = navigation()
	ns.SetMoney(money, GetMoney())
	local bags = bagMode()
	local containers, data, locked, sig = contents(t)
	cur.t, cur.label, cur.sig = t, label, sig
	local byNum = {}
	for i, d in ipairs(data) do byNum[i] = d end
	-- The bag slots: a bank of bags with one bought; shown while the toggle is on.
	local hasStrip = bags and t and not locked and #data > 0
	local stripN = hasStrip and slotsShown() and paintBags(t, byNum) or 0
	if stripN == 0 then strip.Layout(0) end
	strip:SetShown(stripN > 0)
	W.SetIconState(f.psSlots, hasStrip and slotsShown(), hasStrip and true or false)
	line:SetPoint("LEFT", stripN > 0 and strip or f.psSlots, "RIGHT", 12, -(LINE_TEXT + 6) / 2)
	local total = 0
	for _, id in ipairs(containers) do total = total + C_Container.GetContainerNumSlots(id) end
	grid.Shape(COLS, SIZE)
	local wells, k, free = grid.Layout(total), 0, 0
	local cats = catView() and total > 0
	cur.cats = cats
	-- The last free entry goes, its words too: they are on the grid, and its
	-- well may be past the slots laid out now.
	for _, r in pairs(at) do
		for _, w in pairs(r) do if w.psFreeShown then w.psFreeShown = nil; w.psFreeText:Hide() end end
	end
	at = {}
	for _, id in ipairs(containers) do
		at[id] = {}
		for slot = 1, C_Container.GetContainerNumSlots(id) do
			k = k + 1
			local w = wells[k]
			wire(w)
			w.psBag, w.psSlot, w.psType = id, slot, t
			at[id][slot] = w
			local it = paintSlot(w)
			if not it then free = free + 1 end
			if cats then categorize(w, it) end
		end
	end
	if cats then
		fit(function(c, s) grid.Shape(c, s); grid.Layout(total); return layoutCats(wells, c, s, free) end)
	else
		hideCats()
		fit(function(c, s) grid.Shape(c, s); return math.ceil(total / c) * (s + WGAP) - WGAP end)
		grid.Layout(total)
	end
	-- Nothing to show: why (locked), or what buying the first slot gives.
	local first = t and not locked and #data == 0 and C_Bank.CanPurchaseBankTab(t) and C_Bank.FetchNextPurchasableBankTabData(t)
	f.psNote:SetShown(locked ~= nil or first ~= nil)
	f.psNote:SetText(locked and lockedText(locked) or first and first.purchasePromptBody or "")
	ns.SetEnabled(f.psSort, t and not locked and #data > 0 or false, "Nothing to clean up.")
	title(free, total)
	-- The footer's links: buy the first slot, deposit all, the money moves.
	local acts = {}
	if t and not locked then
		if first then
			acts[#acts + 1] = { ("Buy (%s)"):format(ns.Coins(first.tabCost)), function() buy(t) end, "Buys the bank's first slot." }
		end
		if #data > 0 and C_Bank.DoesBankTypeSupportAutoDeposit(t) then
			acts[#acts + 1] = { "Deposit all", function() deposit(t) end, "Puts what you carry into the bank, as the game's Deposit all." }
		end
		if C_Bank.DoesBankTypeSupportMoneyTransfer(t) then
			acts[#acts + 1] = { "Deposit money", function() moneyDialog({ title = "Deposit money", text = "Into your Warband bank.", action = "Deposit" }, C_Bank.DepositMoney, t) end,
				"Into your Warband bank.", C_Bank.CanDepositMoney(t), GetMoney() == 0 and "You have no money to deposit." or "The Warband bank cannot take money now." }
			acts[#acts + 1] = { "Withdraw money", function()
				moneyDialog({ title = "Withdraw money", text = "Your Warband bank holds " .. GetMoneyString(C_Bank.FetchDepositedMoney(t), true) .. ".", action = "Withdraw" }, C_Bank.WithdrawMoney, t)
			end, "Out of your Warband bank.", C_Bank.CanWithdrawMoney(t), C_Bank.FetchDepositedMoney(t) == 0 and "Your Warband bank holds no money." or "The Warband bank cannot pay out now." }
		end
	end
	f.psActions = {}
	local prev
	for i, a in ipairs(acts) do
		local b = link(i)
		W.SetLinkText(b, a[1] .. " \226\128\186")
		b.psRun, b.psTip = a[2], a[3]
		-- Off says why in its tooltip.
		local on = a[4] ~= false
		ns.SetEnabled(b, on, a[5])
		b.psTip = on and a[3] or nil
		b:ClearAllPoints()
		if prev then b:SetPoint("LEFT", prev, "RIGHT", 16, 0) else b:SetPoint("LEFT", foot, "LEFT", PAD, 0) end
		b:Show()
		prev = b
		f.psActions[i] = b
	end
	for i = #acts + 1, #links do links[i]:Hide() end
	grid:SetShown(total > 0)
	local body = math.max(total > 0 and grid:GetHeight() or 0, f.psNote:IsShown() and f.psNote:GetStringHeight() or 0)
	f:SetHeight(TOP + body + GAP + FOOT)
	f.psLaidOut = (f.psLaidOut or 0) + 1
	rehover()
end

-- The contents only: every slot where it is, the bag slots, the free count.
-- Containers come or gone, or a slot count changed: everything.
local function repaint()
	local _, data, _, sig = contents(cur.t)
	if sig ~= cur.sig then return paint() end
	if strip:IsShown() then paintBags(cur.t, data) end
	local free, total = 0, 0
	local tile
	for _, r in pairs(at) do
		for _, w in pairs(r) do
			total = total + 1
			local it = paintSlot(w)
			if not it then free = free + 1 end
			if w.psFreeShown then tile = w end
			-- A slot a Clean up emptied: no gap.
			if cur.cats and not it and sorting and sorting.on and w.psCat ~= "empty" then return paint() end
			-- Categories: an item put in an empty slot, or another item in a slot's place, lays them out again.
			if cur.cats and it then
				local link = ns.Clean(it.hyperlink)
				if w.psCat == "empty" then return paint() end
				if link ~= w.psCatLink then
					local c = ns.BagCategories.Of(w.psBag, w.psSlot, it, false)
					if c and c ~= w.psCat then return paint() end
					w.psCatLink = link
				end
			end
		end
	end
	if tile then paintFree(tile, free) end
	title(free, total)
	rehover()
end

-- A sort sends BAG_UPDATE a bag at every step, and no BAG_UPDATE_DELAYED for
-- the bank is promised (the stock panel does not wait for one): one repaint a
-- frame, as the stock panel's MarkDirty.
local dirty
local function later()
	if dirty then return end
	dirty = true
	C_Timer.After(0, function()
		dirty = nil
		if f:IsShown() then repaint() end
	end)
end

-- The bags' categories setting or their groups changed (ns.BagsRefresh).
function ns.BankRefresh()
	if f and f:IsShown() then paint() end
end

function M.Show()
	-- As BankFrame_Open: nothing to show, nothing opens (the interaction ends).
	if not C_Bank.AreAnyBankTypesViewable() then return end
	if not f then build() end
	paint()
	f:Show()
end

function M.Enable()
	ns.Interaction("bank", { Enum.PlayerInteractionType.Banker, Enum.PlayerInteractionType.CharacterBanker, Enum.PlayerInteractionType.AccountBanker },
		{ frame = NAME, close = function() C_Bank.CloseBankFrame() end, bags = true })
	-- Each event repaints only what it changed, as the stock BankPanel.
	local function on(e, fn)
		Polestar.RegisterEvent(e, function(_, ...) if f and f:IsShown() then fn(...) end end)
	end
	for _, e in ipairs({ "BANK_TABS_CHANGED", "BANK_TAB_SETTINGS_UPDATED", "BAG_CONTAINER_UPDATE", "PLAYER_MONEY", "ACCOUNT_MONEY" }) do on(e, function() paint() end) end
	-- The bank's containers and its bag slots; the player's own bags are the Bags window's.
	on("BAG_UPDATE", function(bag)
		if at[bag] or bag == Enum.BagIndex.Characterbanktab or bag == Enum.BagIndex.Accountbanktab then
			if sorting then sorting.Touch() end
			later()
		end
	end)
	-- An item a group's rule could not judge until the client loaded it.
	ns.BagCategories.OnLoaded(function(bags)
		if not (f and f:IsShown() and cur.cats) then return end
		for bag in pairs(bags) do if at[bag] then return paint() end end
	end)
	on("PLAYERBANKSLOTS_CHANGED", later)
	on("PLAYER_ACCOUNT_BANK_TAB_SLOTS_CHANGED", later)
	on("ITEM_LOCK_CHANGED", function(bag, slot)
		local w = slot and at[bag] and at[bag][slot]
		if w then paintSlot(w) end
	end)
	on("INVENTORY_SEARCH_UPDATE", function()
		for _, row in pairs(at) do
			for _, w in pairs(row) do paintSearch(w, C_Container.GetContainerItemInfo(w.psBag, w.psSlot)) end
		end
	end)
	on("BAG_UPDATE_COOLDOWN", function()
		for _, row in pairs(at) do
			for _, w in pairs(row) do paintCooldown(w) end
		end
	end)
end

-- The stock window, for the button that switches back to ours (Core/WindowMenu.lua).
function M.stock() return BankFrame and BankFrame:IsShown() and BankFrame end

ns.Module("bank", M)
