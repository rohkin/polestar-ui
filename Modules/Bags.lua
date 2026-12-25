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
local BAG_COLS, BAG_PAD, BAG_HEAD = 4, 12, 24 -- a separate bag's window: the stock ContainerFrame's 4 columns, room round the wells (the player asked, 2026-12-17), a slim head
local SEARCH_H, MONEY_H = 22, 16 -- the backpack window's search row and money line
local STRIP = 28 -- the equipped bags' wells, on the row under the head right of their toggles
local TOGGLE = 24 -- the row's toggles (bag slots, keyring): gold glyphs, as the guide window's
-- The combined window, the guide panel (docs/windows/bags.md): the head, the
-- row under it (toggles, equipped bags, space line), the grid MAIN_GAP under
-- the row's divider, the footer row; MAIN_PAD in from the sides.
local MAIN_HEAD, ROW_H, MAIN_GAP, FOOT_H, MAIN_PAD = 32, 40, 12, 32, 12
-- The space line (the guide window's progress line): "n of m used" and
-- "n free" LINE_TEXT over a LINE_H line.
local LINE_H, LINE_TEXT = 3, 5
local SIZES, SCREEN_MARGIN = { SIZE, 32, 28 }, 60 -- the well sizes the combined window shrinks through to fit the screen, the room kept clear of its edges
local SPACING, COLUMN_GAP, OFFSET_Y = 14, 11, 85 -- UpdateContainerFrameAnchors' stack (its 8 apart widened to 14: the player asked for room, 2026-12-17)
-- The stack's gaps at least GAP_PX pixels on screen clear of an ornate skin's
-- corners, which reach CORNER_REACH past a window's edge (Celestial's 3): at
-- 8 the corners met (UI review, 2026-12-17). restack's stackGap.
local GAP_PX, CORNER_REACH = 10, 3
local HEAD_H, SECTION_GAP = W.PLAIN_SECTION_H or 30, 8 -- a category's heading, the room under its wells
local MIN_COLS, MAX_COLS = COLS, 20 -- narrower cuts the band's subtitle
local Cat = ns.BagCategories

-- PolestarUIDB.bags: the combined window's view ("grid": by bag, "categories"),
-- its columns, the item level on gear, and Merchant's selling of greys.
-- Categories the player shapes (BagCategories.lua): custom groups
-- ({ name, search } by key), pins (item ID -> group) and pinNames (a
-- lowercased item name -> group: a group's items list, Modules/BagGroups.lua), renamed built-ins, the
-- collapsed groups, their heading colours and hidden groups, and the order (a list of keys; nil: the default).
-- `slots`, `keys`: the tab row's toggles show the equipped bags and the keyring (both off at first).
local DEFAULTS = { view = "grid", columns = COLS, ilvl = true, sellJunk = false, slots = false, keys = false, bankSlots = true }
local TABLES = { "custom", "pins", "pinNames", "names", "collapsed", "colors", "hidden", "rules" }
local filled
function ns.BagsDB()
	local d = PolestarUIDB.bags
	if type(d) ~= "table" then d = {}; PolestarUIDB.bags = d end
	if d ~= filled then
		for k, v in pairs(DEFAULTS) do if d[k] == nil then d[k] = v end end
		for _, k in ipairs(TABLES) do if type(d[k]) ~= "table" then d[k] = {} end end
		filled = d
	end
	return d
end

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
-- Categories: each slot's group as last grouped (out of combat only), the
-- slots emptied while the window showed (kept in their group, a gap, until it
-- closes: nothing slides under the cursor), the bags changed since (BAG_UPDATE).
local slotCat, gaps, heads, ilvls = {}, {}, {}, {}
local dirty = { [0] = true, true, true, true, true, true, [KEYRING_CONTAINER or -1] = true }

-- A Clean up shows its result as it goes. The client says nothing when a sort
-- ends, so its window (`on`) lasts until SORT_QUIET s after the last bag event
-- (a one-shot timer, restarted by Touch), or Stop. It ends after the fight
-- when one is on, behind the regroup queued before it (`key`).
local SORT_QUIET = 1
function ns.SortWindow(key)
	local s, timer = { on = false }, nil
	local function disarm()
		if timer then timer:Cancel(); timer = nil end
	end
	local function arm()
		disarm()
		timer = C_Timer.NewTimer(SORT_QUIET, function()
			timer = nil
			ns.AfterCombat(function() if not timer then s.on = false end end, key)
		end)
	end
	function s.Start() s.on = true; arm() end
	function s.Touch() if s.on then arm() end end
	function s.Stop() s.on = false; disarm() end
	return s
end
local sorting = ns.SortWindow("bagsSortEnd")

local function combined() return GetCVar("combinedBags") ~= "0" end
local function keyring() return C_ActionBar.ShouldShowKeyring() and GetCVarBool("showKeyring") end
-- The combined window holds the keyring only while its toggle is on (the player's pick, 2026-12-17).
local function keysShown() return keyring() and ns.BagsDB().keys end

-- The player's own bags; any other is the Bank window's.
local function carried(bag) return bag == KEYRING_CONTAINER or bag >= 0 and bag <= Constants.InventoryConstants.NumBagSlots + 1 end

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
	if keysShown() then out[#out + 1] = { KEYRING_CONTAINER } end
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
	-- Ours, never the template's JunkIcon (its UpdateJunkItem owns that).
	w.psIlvl = W.Text(w, "number", "text", "OVERLAY")
	w.psIlvl:SetPoint("TOPLEFT", w, "TOPLEFT", 3, -3)
	w.psJunk = w:CreateTexture(nil, "OVERLAY", nil, 5)
	w.psJunk:SetAtlas("bags-junkcoin")
	w.psJunk:SetSize(14, 14)
	w.psJunk:SetPoint("TOPRIGHT", w, "TOPRIGHT", -2, -2)
	w.psJunk:Hide()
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

-- The search dims what does not match: the client's (isFiltered), or ours
-- (`query`, BagCategories' syntax) while the text is ours; an item whose
-- facts are secret keeps its dimming.
-- The frame's own SetAlpha: the template's (ItemButtonMixin) fades only its parts, none of them ours.
local query
local function paintSearch(w, it)
	local miss = it and ns.Clean(it.isFiltered)
	if query and it then
		local f = Cat.Facts(w.psBag, w.psSlot, it, newItems[key(w.psBag, w.psSlot)])
		if not f then return end
		miss = not query(f)
	end
	-- A free entry's well stays under its words, unseen (paintFree).
	UIParent.SetAlpha(w, w.psFreeShown and 0 or miss and 0.25 or 1)
end

-- A weapon's or armor's item level, nil for anything else or not known yet
-- (an item not loaded: no text until the next paint). Kept by link.
local function gearLevel(link)
	local n = ilvls[link]
	if n ~= nil then return n or nil end
	local _, _, _, loc, _, classID = C_Item.GetItemInfoInstant(link)
	if not ((classID == 2 or classID == 4) and loc and loc ~= "") then
		ilvls[link] = false
		return
	end
	n = ns.Clean(C_Item.GetDetailedItemLevelInfo(link))
	if n then ilvls[link] = n > 1 and n or false end
	return n and n > 1 and n or nil
end
Cat.Level = gearLevel -- the search's ilvl terms

-- One slot as the stock bags show it: icon, quality, count, locked, search
-- miss, quest mark, cooldown, new; then ours: the item level on gear, a coin
-- on a grey item. Values the client may hand over secret in combat are read
-- clean (docs/CLIENT.md, rule 3); a secret link keeps the level last shown.
-- Returns the item, if any.
local api = Polestar.API
local function paintSlot(w)
	local bag, slot = w.psBag, w.psSlot
	local it = C_Container.GetContainerItemInfo(bag, slot)
	local quality = it and ns.Clean(it.quality)
	ns.PaintItem(w, it and { icon = it.iconFileID, quality = quality, count = ns.Num(it.stackCount), desat = ns.Clean(it.isLocked) })
	paintSearch(w, it)
	local q = it and C_Container.GetContainerItemQuestInfo(bag, slot)
	w:UpdateQuestItem(q and q.isQuestItem, q and q.questID, q and q.isActive)
	local link = it and ns.Clean(it.hyperlink)
	if not it or not ns.BagsDB().ilvl then
		w.psIlvl:SetText("")
	elseif link then
		w.psIlvl:SetText(gearLevel(link) or "")
	end
	w.psJunk:SetShown(quality == 0 and not ns.Clean(it.hasNoValue) and not (q and (ns.Clean(q.isQuestItem) or ns.Clean(q.questID)))
		and not (api and api.IsItemNeeded and api.IsItemNeeded(ns.Clean(it.itemID))) or false)
	-- Polestar's marks (quest, upgrade, step glow, keep lock; 0.4.5): textures on the well, none of its keys written.
	-- Handed over only when the slot's item changed: Polestar repaints them itself when a mark changes.
	-- A secret link (combat) keeps the marks: Polestar would read the slot, secret too, and clear them.
	local marked = link or (not it and "")
	if api and api.PaintBagButton and marked and marked ~= w.psMarked then
		w.psMarked = marked
		api.PaintBagButton(w, bag, slot, link)
	end
	w.psGrey = paintCooldown(w, not it)
	local k = key(bag, slot)
	if it and C_NewItems.IsNewItem(bag, slot) then newItems[k] = true end
	if not it then newItems[k] = nil end
	w.psNew:SetShown(newItems[k] or false)
	return it
end

-- The combined window in categories (PolestarUIDB.bags.view).
local function catView(v) return v.key == "main" and ns.BagsDB().view == "categories" end
local function mainOpen() return views.main and views.main.f:IsShown() or false end

-- Groups the slots of every changed bag (dirty), out of combat only. While the
-- combined window shows in categories, a slot emptied keeps its group (a gap)
-- and a recent item stays recent, so nothing moves under the cursor; both end
-- as it closes, and neither holds while a Clean up runs. Returns whether a slot changed group.
-- `force` (the player changed the groups): recent items are grouped again too.
local function regroup(force)
	if InCombatLockdown() then return false end
	local keep, changed = not sorting.on and mainOpen() and catView(views.main), false
	for bag in pairs(dirty) do
		for slot = 1, numSlots(bag) do
			local k = key(bag, slot)
			local was = slotCat[k]
			local it = C_Container.GetContainerItemInfo(bag, slot)
			if not it and keep and was and was ~= "empty" then
				gaps[k] = true
			elseif force or not (keep and was == "recent" and it) then
				gaps[k] = nil
				slotCat[k] = Cat.Of(bag, slot, it, it and (newItems[k] or C_NewItems.IsNewItem(bag, slot))) or was or "other"
			end
			changed = changed or slotCat[k] ~= was
		end
	end
	dirty = {}
	return changed
end

-- The combined window closed: its gaps are empty slots again, and the bags
-- of its recent items (no longer new) are grouped again.
local function ungap()
	for k, c in pairs(slotCat) do
		if gaps[k] then slotCat[k] = "empty" end
		if c == "recent" then dirty[tonumber(k:match("^(-?%d+)"))] = true end
	end
	gaps = {}
end

local function putWell(w, h, grid, x, y, size)
	w:SetSize(size, size)
	w:ClearAllPoints() -- the template anchors itself BOTTOMRIGHT of its parent
	w:SetPoint("TOPLEFT", grid, "TOPLEFT", x, -y)
	w:SetFrameLevel(h:GetFrameLevel() + 2)
	w.psNew:SetFrameLevel(w:GetFrameLevel() + 3)
	w.psFree = nil
	if w.psFreeText then w.psFreeText:Hide() end
	if w.psFreeShown then w.psFreeShown = nil; UIParent.SetAlpha(w, 1) end
	w:Show()
end

-- A well out of the layout: hidden with its free words (a frame on the grid, not on the well).
local function hideWell(w)
	w:Hide()
	w.psFree = nil -- else a repaint in place shows the words again
	if w.psFreeText then w.psFreeText:Hide() end
	if w.psFreeShown then w.psFreeShown = nil; UIParent.SetAlpha(w, 1) end
end

-- The free entry: an empty slot of its kind standing for all of them (the
-- rest hidden), as words in the guide window's look ("28 free in bags · 4 in
-- the reagent bag": the count, then the words muted), the player's pick
-- (2026-12-17). The slot's well stays
-- under the words, unseen and as wide as them, so an item dropped or clicked
-- there goes in that slot; one that lands in it (in combat, before the next
-- grouping) shows as a well again, the words hidden. The keyring has none.
-- An entry after another (`w.psFreeAfter`, set by layoutGroups) has a dot in
-- the gap before it and leaves "free" out.
local FREE_WORD = { "free in bags", "free in the reagent bag" }
local FREE_AFTER = { "in bags", "in the reagent bag" }
local FREE_TIP = { "Free slots in your bags.", "Free slots in the reagent bag." }
local FREE_H, HGAP = 20, 12 -- HGAP: between groups side by side, and between the free entries
local function paintFree(w, n, size)
	if not w.psFreeText then
		-- A frame of ours on the grid (the well's own alpha is 0): count and word together.
		local t = CreateFrame("Frame", nil, w:GetParent())
		w.psFreeText = t
		w.psFreeN = W.Text(t, "number", "text")
		w.psFreeN:SetPoint("LEFT", t, "LEFT", 0, 0)
		w.psFreeWord = W.Text(t, "label", "textMuted")
		w.psFreeWord:SetPoint("LEFT", w.psFreeN, "RIGHT", 4, 0)
		w.psFreeDot = W.Text(t, "label", "textMuted")
		w.psFreeDot:SetPoint("CENTER", t, "LEFT", -HGAP / 2, 0)
		w.psFreeDot:SetText("\194\183")
		w:HookScript("OnEnter", function(self)
			if not self.psFreeShown then return end
			W.Color(self.psFreeWord, "text")
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetText(("%d free"):format(self.psFreeCount or 0))
			GameTooltip:AddLine(FREE_TIP[self.psFree] or FREE_TIP[1], nil, nil, nil, true)
			ns.TooltipHint("Drop an item here to put it in.")
			GameTooltip:Show()
		end)
		w:HookScript("OnLeave", function(self) W.Color(self.psFreeWord, "textMuted") end)
	end
	local t = w.psFreeText
	t:SetParent(w:GetParent())
	t:SetFrameLevel(w:GetFrameLevel() + 1)
	t:ClearAllPoints()
	t:SetPoint("TOPLEFT", w, "TOPLEFT", 0, 0)
	t:SetPoint("BOTTOMRIGHT", w, "BOTTOMRIGHT", 0, 0)
	w.psFreeCount = n
	w.psFreeN:SetText(n)
	local words = w.psFreeAfter and FREE_AFTER or FREE_WORD
	w.psFreeWord:SetText(words[w.psFree] or words[1])
	w.psFreeDot:SetShown(w.psFreeAfter or false)
	local held = C_Container.GetContainerItemInfo(w.psBag, w.psSlot)
	w.psFreeShown = not held or nil
	t:SetShown(not held)
	if held then
		w:SetSize(size, size)
		paintSearch(w, held)
	else
		w:SetSize(math.floor(w.psFreeN:GetStringWidth() + 4 + w.psFreeWord:GetStringWidth() + 0.5), FREE_H)
		UIParent.SetAlpha(w, 0)
	end
	return w:GetWidth()
end

local rethink, headMenu, pinTo

-- A group's heading: a click folds it, a right-click opens its menu, an item
-- dropped on it is listed there (its items list).
local function makeHead(grid, k)
	local head = W.SectionHeader(grid, { plain = true })
	head:SetHeight(HEAD_H)
	head.psKey = k
	head:EnableMouse(true)
	head:SetScript("OnMouseUp", function(self, button)
		if GetTime() == self.psDragEnd then return end -- the drop's own mouse-up
		if GetCursorInfo() == "item" then return pinTo(self.psKey) end
		if button == "RightButton" then return headMenu(self) end
		local c = ns.BagsDB().collapsed
		c[self.psKey] = not c[self.psKey] or nil
		ns.BagsRefresh()
	end)
	head:SetScript("OnReceiveDrag", function(self) pinTo(self.psKey) end)
	-- Dragged onto another heading: takes its place (our frames only).
	head:RegisterForDrag("LeftButton")
	head:SetScript("OnDragStart", function(self)
		if GetCursorInfo() then return end
		self.psDragging = true
		self:SetAlpha(0.5)
	end)
	head:SetScript("OnDragStop", function(self)
		if not self.psDragging then return end
		self.psDragging, self.psDragEnd = nil, GetTime()
		self:SetAlpha(1)
		for target, other in pairs(heads) do
			if other ~= self and other:IsShown() and other:IsMouseOver() then
				if Cat.MoveTo(self.psKey, target) then ns.BagsRefresh() end
				return
			end
		end
	end)
	head:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText(Cat.Name(self.psKey))
		local pins = Cat.Pins(self.psKey)
		if pins > 0 then GameTooltip:AddLine(("%d item%s listed"):format(pins, pins == 1 and "" or "s"), nil, nil, nil, true) end
		local can = self.psKey ~= "recent" and self.psKey ~= "empty"
		ns.TooltipHint((ns.BagsDB().collapsed[self.psKey] and "Click to show." or "Click to fold.") .. " Right-click for options. Drag onto another heading to reorder."
			.. (can and " Drop an item here to keep it in this group." or ""))
		GameTooltip:Show()
	end)
	head:SetScript("OnLeave", W.HideTooltip)
	heads[k] = head
	return head
end

-- The keyring's heading in categories (shown by its toggle): plain, no menu.
local keyHead

-- Categories: every slot painted, then laid out under its group's heading (in
-- Cat.Order, the group's slots in bag order). Groups pack side by side, a
-- row of them as wide as the grid, each as wide as its wells (its heading's
-- text at least); one wider than the grid takes its own rows. Empty slots
-- show as one free entry per kind (bags, reagent bag: words, paintFree); a
-- folded group its heading alone. The keyring (while its toggle shows it) is
-- no category's: its keys under a "Keyring" heading of their own, last, its
-- empty slots hidden and never counted. Headings carry no count (the
-- player's pick, 2026-12-17). Grouped first when out of combat; in combat by
-- the last grouping (a slot never grouped: Other, or Empty). Returns as `layout`.
local function layoutGroups(v)
	local grid, cols, size = v.grid, v.cols, v.size or SIZE
	regroup()
	local was = v.has
	v.has = {}
	local lists, free, total = {}, 0, 0
	local tiles, freeBy, keys = {}, {}, {}
	for g, bags in ipairs(groups(v)) do
		for _, bag in ipairs(bags) do
			local h = holder(bag, grid)
			local n = numSlots(bag)
			laid[bag], v.has[bag] = n, true
			for slot = 1, n do
				local w = wells[bag][slot] or makeWell(bag, slot)
				local it = paintSlot(w)
				if g == 1 then
					total = total + 1
					if not it then free = free + 1 end
				end
				w.psKind = g
				if bag == KEYRING_CONTAINER then
					w.psCat = "keyring"
					if it then keys[#keys + 1] = w end
				else
					local c = slotCat[key(bag, slot)] or (it and "other" or "empty")
					if not Cat.Exists(c) then c = it and "other" or "empty" end -- a group deleted since
					w.psCat = c
					if c == "empty" then
						freeBy[g] = (freeBy[g] or 0) + 1
						if not tiles[g] then tiles[g] = w end
					else
						lists[c] = lists[c] or {}
						lists[c][#lists[c] + 1] = w
					end
				end
			end
			for slot = n + 1, #wells[bag] do hideWell(wells[bag][slot]) end
		end
	end
	for g = 1, 2 do
		if tiles[g] then
			lists.empty = lists.empty or {}
			lists.empty[#lists.empty + 1] = tiles[g]
		end
	end
	for bag in pairs(was or {}) do
		if not v.has[bag] and holders[bag]:GetParent() == grid then holders[bag]:Hide() end
	end
	local db = ns.BagsDB()
	local width, step = cols * (size + GAP) - GAP, size + GAP
	local x, y, rowH, placed, shown = 0, 0, 0, {}, {}
	local function place(head, list, text, color, folded, wordy)
		head:SetHeight(HEAD_H)
		W.SetSection(head, text)
		local tone = folded and "textMuted" or color
		W.Color(head.Text, tone)
		local n = folded and 0 or #list
		local textW = head.Text:GetStringWidth() + Cat.Caret(head, folded, tone) -- foldable headings only (the keyring's passes nil)
		local bw, bh, c
		if wordy then -- the free entries: words on one line, HGAP apart
			bw = 0
			for i = 1, n do
				local w = list[i]
				w.psFree, w.psFreeAfter = w.psKind, i > 1 or nil
				bw = bw + (i > 1 and HGAP or 0) + paintFree(w, freeBy[w.psKind], size)
			end
			bw = math.max(bw, math.ceil(textW))
			bh = HEAD_H + (n > 0 and math.max(FREE_H, size) or 0)
		else
			c = math.min(cols, math.max(n, math.ceil((textW + GAP) / step)))
			bw = c * step - GAP
			bh = HEAD_H + (n > 0 and math.ceil(n / c) * step - GAP or 0)
		end
		if x > 0 and x + bw > width then
			x, y, rowH = 0, y + rowH + SECTION_GAP, 0
		end
		head:ClearAllPoints()
		head:SetPoint("TOPLEFT", grid, "TOPLEFT", x, -y)
		head:SetWidth(bw)
		head:Show()
		local wx = x
		for i = 1, n do
			local w = list[i]
			if wordy then
				local ww, wh = w:GetSize()
				putWell(w, holders[w.psBag], grid, wx, y + HEAD_H + math.floor((size - FREE_H) / 2), size) -- the words on the wells' middle
				w:SetSize(ww, wh) -- putWell squares it: the entry keeps its words' size
				w.psFree = w.psKind
				paintFree(w, freeBy[w.psKind], size)
				wx = wx + w:GetWidth() + HGAP
			else
				putWell(w, holders[w.psBag], grid, x + ((i - 1) % c) * step, y + HEAD_H + math.floor((i - 1) / c) * step, size)
			end
			shown[w] = true
		end
		x, rowH = x + bw + HGAP, math.max(rowH, bh)
	end
	for _, k in ipairs(Cat.Order()) do
		local list = lists[k]
		if list then
			place(heads[k] or makeHead(grid, k), list, Cat.Name(k), Cat.Color(k) or (k == "empty" and "text" or "accent"), db.collapsed[k] or false, k == "empty")
			placed[k] = true
		end
	end
	for k, head in pairs(heads) do if not placed[k] then head:Hide() end end
	if keysShown() then -- an empty keyring: one muted line saying so (no bare heading), so the toggle shows it took
		if not keyHead then keyHead = W.SectionHeader(grid, { plain = true }) end
		keyHead:SetParent(grid)
		place(keyHead, keys, #keys > 0 and (KEYRING or "Keyring") or "No keys on your keyring", #keys > 0 and "accent" or "textMuted")
	elseif keyHead then
		keyHead:Hide()
	end
	-- Hidden only now: a well shown again in the same pass never runs its OnHide.
	for bag in pairs(v.has) do
		for slot = 1, laid[bag] do if not shown[wells[bag][slot]] then hideWell(wells[bag][slot]) end end
	end
	v.f.psHeads = heads
	v.f.psKeyHead = keyHead
	v.tiles = tiles
	grid:SetHeight(math.max(1, y + rowH))
	return free, total
end

-- Paints every slot of window `v` and returns the free and total slots of
-- its first group (combined: the backpack and equipped bags, the stock
-- count's). `place` lays the wells out in its grid first; without it they
-- stay where they are (the caller knows the grid still fits: `fits`).
local function layout(v, place)
	if place and catView(v) then return layoutGroups(v) end
	if place and v.key == "main" then
		for _, h in pairs(heads) do h:Hide() end
		if keyHead then keyHead:Hide() end
	end
	local grid, cols, size = v.grid, v.cols, v.size or SIZE
	local i, free, total, freeBy = 0, 0, 0, {}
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
				if place then putWell(w, h, grid, (i % cols) * (size + GAP), math.floor(i / cols) * (size + GAP), size) end
				i = i + 1
				local it = paintSlot(w)
				if g == 1 then
					total = total + 1
					if not it then free = free + 1 end
				end
				if not it then freeBy[g] = (freeBy[g] or 0) + 1 end
			end
			if place then for slot = n + 1, #wells[bag] do hideWell(wells[bag][slot]) end end
		end
	end
	if place then
		-- A bag no longer here (the keyring switched off, the look changed), unless another window took it.
		for bag in pairs(was or {}) do
			if not v.has[bag] and holders[bag]:GetParent() == grid then holders[bag]:Hide() end
		end
		-- Never 0 high (docs/CLIENT.md, rule 12).
		grid:SetHeight(math.max(1, math.ceil(i / cols) * (size + GAP) - GAP))
	elseif catView(v) then
		-- Repainted in place: the free entries' counts (no entry moves).
		for g, w in pairs(v.tiles or {}) do if w.psFree then paintFree(w, freeBy[g] or 0, size) end end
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

-- The stock bag slot buttons' moves (Blizzard_MainMenuBarBagButtons,
-- BaseBagSlotButtonMixin; the backpack's MainMenuBarBackpackMixin): a drag
-- picks the equipped bag up (PickupBagFromSlot; the backpack never), a drop
-- or a left-click with an item on the cursor puts it in (PutItemInBag on a
-- bag slot: a bag is equipped or swapped there, any other item goes in its
-- contents; PutItemInBackpack on the backpack). None is protected. Stock's
-- plain left-click toggles that bag's window: here the bag already shows in
-- this window, and ToggleBag would close it (our toggle hook), so it does
-- nothing. A well is our own plain button (ns.ItemGrid: no template, no
-- script of its own), so its drag scripts are set; the click is hooked.
local function stripPut(b)
	if not CursorHasItem() then return false end
	if b.psInv then PutItemInBag(b.psInv) else PutItemInBackpack() end
	return true
end

local function paintStrip()
	local bags = {}
	for bag = 0, Constants.InventoryConstants.NumBagSlots + 1 do bags[#bags + 1] = bag end
	for k, b in ipairs(strip.Layout(#bags)) do
		local bag = bags[k]
		b.psBag = bag
		b.psInv = bag > 0 and C_Container.ContainerIDToInventoryID(bag) or nil
		local icon = bag == 0 and "Interface\\Buttons\\Button-Backpack-Up" or GetInventoryItemTexture("player", b.psInv)
		-- Greyed while on the cursor, as stock (PaperDollItemSlotButton_UpdateLock: IsInventoryItemLocked).
		ns.PaintItem(b, { icon = icon or "Interface\\PaperDoll\\UI-PaperDoll-Slot-Bag", quality = b.psInv and GetInventoryItemQuality("player", b.psInv),
			desat = b.psInv and icon and IsInventoryItemLocked(b.psInv) or nil })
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
				ns.TooltipHint((self.psInv and "Drag to move or take off this bag; drop a bag here to equip it, or an item to put it in. "
					or "Drop an item here to put it in your backpack. ") .. "Right-click for bag settings.")
				GameTooltip:Show()
			end)
			b:HookScript("OnLeave", W.HideTooltip)
			-- The combined frame's portrait menu holds each bag's settings: ours, a right-click on that bag.
			b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
			b:HookScript("OnClick", function(self, button)
				if button == "RightButton" then return showSettings(self, self.psBag) end
				stripPut(self)
			end)
			b:RegisterForDrag("LeftButton")
			b:SetScript("OnDragStart", function(self)
				if self.psInv and GetInventoryItemTexture("player", self.psInv) then ns.Pickup(PickupBagFromSlot, self.psInv) end
			end)
			b:SetScript("OnReceiveDrag", stripPut)
		end
	end
end

---------------------------------------------------------------------------
-- The windows
---------------------------------------------------------------------------

-- The player asked for another order: the gaps go now, and so does Recent
-- (kept by slot, it would mark whatever the sort puts there).
local function cleanUp()
	PlaySound(SOUNDKIT.UI_BAG_SORTING_01)
	sorting.Start()
	local moved = next(gaps) ~= nil
	for k in pairs(gaps) do slotCat[k] = "empty" end
	gaps = {}
	for k in pairs(newItems) do
		local bag, slot = k:match("^(-?%d+):(%d+)$")
		bag, slot = tonumber(bag), tonumber(slot)
		C_NewItems.RemoveNewItem(bag, slot)
		newItems[k] = nil
		dirty[bag], moved = true, true
	end
	eachWell(function(w) w.psNew:Hide() end)
	C_Container.SortBags()
	local v = views.main
	if moved and mainOpen() and catView(v) then relayout(v); restack() end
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
	-- An open keyring stays open: combined, its toggle goes on.
	if look then for _, bag in ipairs(bags) do if bag == KEYRING_CONTAINER then ns.BagsDB().keys = true end end end
	table.sort(bags, function(a, b) return (a < 0 and 99 or a) < (b < 0 and 99 or b) end)
	for _, bag in ipairs(bags) do openBag(bag) end
end

-- Settings changed (the menu's Categories, our settings page): the combined
-- window laid out again; the item levels repainted.
function ns.BagsRefresh()
	local v = views.main
	if v and v.f:IsShown() then relayout(v) end
	for _, x in pairs(views) do
		if x.f:IsShown() and x ~= v then relayout(x) end
	end
	restack()
	if ns.BankRefresh then ns.BankRefresh() end -- the bank's categories follow the bags'
	if ns.BagGroupsRefresh then ns.BagGroupsRefresh() end -- the Bag groups window (BagGroups.lua)
end

-- The search box (both looks): our syntax (BagCategories) dims by our own
-- test, with the client's search cleared; plain words stay the client's.
local function setSearch(text)
	text = text or ""
	query = Cat.IsQuery(text) and Cat.Compile(text) or nil
	C_Container.SetItemSearch(query and "" or text)
	eachWell(function(w) paintSearch(w, C_Container.GetContainerItemInfo(w.psBag, w.psSlot)) end)
end

---------------------------------------------------------------------------
-- The groups the player shapes: fold, order, rename, custom groups, pins
---------------------------------------------------------------------------

-- The groups changed: every bag grouped again (recent items too), out of
-- combat (else once it ends), and the window laid out again.
function rethink()
	for bag in pairs(laid) do dirty[bag] = true end
	for bag = 0, Constants.InventoryConstants.NumBagSlots + 1 do dirty[bag] = true end
	dirty[KEYRING_CONTAINER] = true
	ns.AfterCombat(function()
		regroup(true)
		ns.BagsRefresh()
	end, "bagsRethink") -- not BAG_UPDATE_DELAYED's key: its plain regroup would replace this one
	-- The Bag groups window at once, in combat too (its lists, counts, marks).
	if ns.BagGroupsRefresh then ns.BagGroupsRefresh() end
end
ns.BagsRethink = function() rethink() end

-- The item on the cursor listed in group `k` (by item ID: its items list,
-- Cat.Listed) and put back.
function pinTo(k)
	local kind, id = GetCursorInfo()
	if kind ~= "item" or not id then return end
	ClearCursor()
	if not Cat.CanList(k) then return end
	ns.BagsDB().pins[id] = k
	rethink()
end

-- A heading's right-click menu.
function headMenu(head)
	if W.MenuShown(head) then return W.HideMenu() end
	local k, db = head.psKey, ns.BagsDB()
	local order = Cat.Visible()
	local items = {
		{ text = db.collapsed[k] and "Show" or "Fold", onClick = function() db.collapsed[k] = not db.collapsed[k] or nil; ns.BagsRefresh() end },
		{ text = "Move earlier", disabled = order[1] == k or nil, onClick = function() Cat.Move(k, -1); ns.BagsRefresh() end },
		{ text = "Move later", disabled = order[#order] == k or nil, onClick = function() Cat.Move(k, 1); ns.BagsRefresh() end },
		{ text = "Edit group...", tip = "Its name, its items list" .. (Cat.IsCustom(k) and " and its search" or "") .. ", in the Bag groups window.",
			onClick = function() ns.ShowBagGroups(k) end },
	}
	items[#items + 1] = { text = "Colour", onClick = function()
		local rows = { { text = "Default", checked = not Cat.Color(k) or nil, onClick = function() db.colors[k] = nil; ns.BagsRefresh() end } }
		for _, c in ipairs(Cat.COLORS) do
			rows[#rows + 1] = { text = c[2], color = c[1], checked = Cat.Color(k) == c[1] or nil, onClick = function() db.colors[k] = c[1]; ns.BagsRefresh() end }
		end
		W.ShowMenu(head, rows, { minWidth = 140, short = true, point = "TOPLEFT", relPoint = "BOTTOMLEFT" })
	end }
	local pins = Cat.Pins(k)
	if pins > 0 then
		items[#items + 1] = { text = ("Unpin %d item%s"):format(pins, pins == 1 and "" or "s"), onClick = function()
			Cat.Unpin(k)
			rethink()
		end }
	end
	-- Any group but Other and Empty (asked first: ns.AskDeleteGroup, BagGroups.lua); a built-in one can be restored.
	if Cat.CanDelete(k) then
		items[#items + 1] = { text = "Delete group", color = "danger", onClick = function() ns.AskDeleteGroup(k) end }
	end
	items[#items + 1] = { separator = true }
	items[#items + 1] = { text = "New group...", icon = "plus", onClick = function() ns.ShowBagGroups(nil, true) end }
	W.ShowMenu(head, items, { minWidth = 180, short = true, point = "TOPLEFT", relPoint = "BOTTOMLEFT" })
end

local function menu()
	local on, docked = combined(), ns.BagsDocked()
	local items = { { text = on and "Separate bags" or "Combine bags", onClick = function()
		SetCVar("combinedBags", on and "0" or "1")
		relook()
	end }, { text = docked and "Unlock bags" or "Lock bags", icon = docked and "move" or "lock",
		tip = docked and "Drag each bag's window where you like; it stays there." or "The bags stack at the bottom right again, as the game's.",
		onClick = function() ns.SetBagsDocked(not docked) end } }
	if on then
		local db = ns.BagsDB()
		items[#items + 1] = { text = "Sort into categories", checked = db.view == "categories" or nil,
			tip = "Groups the items by kind (Consumables, Armor, Junk...) instead of by bag.",
			onClick = function()
				db.view = db.view == "categories" and "grid" or "categories"
				ns.BagsRefresh()
			end }
		if db.view == "categories" then
			items[#items + 1] = { text = "Manage groups...", icon = "layers", tip = "Every group: its name, colour, place and the items listed in it, in the Bag groups window.",
				onClick = function() ns.ShowBagGroups() end }
			items[#items + 1] = { text = "New group...", icon = "plus", tip = "A group of your own, filled by its items list and a search.", onClick = function() ns.ShowBagGroups(nil, true) end }
			local first = true
			for _, k in ipairs(Cat.Order()) do
				if Cat.Hidden(k) then
					if first then items[#items + 1] = { text = "Deleted groups", heading = true, disabled = true }; first = false end
					items[#items + 1] = { text = "Restore " .. Cat.Name(k), onClick = function() Cat.Restore(k); rethink() end }
				end
			end
		end
	end
	return items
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
		if v.key == "main" then sorting.Stop(); ungap() end
		-- The client's one search is the bank's too: ours ends only what it set.
		if v.search and v.search:GetText() ~= "" then
			v.search:SetText("")
			setSearch("")
		end
		restack()
	end)
	Polestar.CloseOnEscape(f:GetName())
end

-- The combined window's columns (PolestarUIDB.bags.columns) and its width:
-- the grid and MAIN_PAD each side.
local function mainCols() return math.max(MIN_COLS, math.min(MAX_COLS, math.floor(tonumber(ns.BagsDB().columns) or COLS))) end
local function mainWidth(cols, size) return cols * ((size or SIZE) + GAP) - GAP + 2 * MAIN_PAD end

local rule = ns.Rule

-- The row's toggles (bag slots, keyring): lit (accent) while on, muted while
-- off. W.SetIconState's own off colour ("icon") is gold in some schemes, so
-- on and off looked the same; the hover's leave gives the muted back too.
local function mutedOff(b)
	if not b.psActive then W.Color(b.Icon, "textMuted", b:IsEnabled() and 1 or 0.35) end
end
local function paintToggle(b, on, enabled)
	W.SetIconState(b, on, enabled)
	b.psOnLeave = mutedOff
	mutedOff(b)
end

-- Our bag windows: a plain frame of ours in the window's skin (its ground and
-- edge, the border the player keeps, 2026-12-17), on the Menu scale, with the
-- guide window's plain head (the player's pick, 2026-12-17, as the meter's and
-- the chat's: no starlit band or rim, the guide's divider along its foot, the
-- glyphs gold), `headH` high, dragged by it while unlocked; a close at its right.
local function plainWindow(name, width, headH)
	local f = CreateFrame("Frame", name, UIParent)
	f:Hide()
	f:SetFrameStrata("MEDIUM")
	f:SetToplevel(true)
	f:EnableMouse(true)
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:SetWidth(width)
	-- Opaque whatever the windows' opacity (ui.bgOpacity), as W.Shell makes
	-- every window: below it the text of frames behind (the zone text, a
	-- money line) read through the bags' ground.
	f.psBgAlpha = 1
	Theme.Skin(f, "window")
	local function scale() f:SetScale(ns.MenuScale()) end
	scale()
	Polestar.On("SETTING_CHANGED", function(path)
		if path == "ui.menuScale" or path == "" or path == "ui" then scale(); restack() end
	end)
	local head = CreateFrame("Frame", nil, f)
	head:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
	head:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
	head:SetHeight(headH)
	-- Over the skin's border art (Celestial's ornate frame, 40 levels up), which hid the close.
	head:SetFrameLevel(f:GetFrameLevel() + 50)
	f.Header, f.psDragBar = head, head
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
	f.psRule = rule(f, head)
	f.Close = W.IconButton(head, "close", 20, "Close", function() f:Hide() end, 10)
	f.Close:SetPoint("RIGHT", head, "RIGHT", -4, 0)
	return f, head
end

-- The "..." menu of our own windows: menu() (the combined window's or the
-- backpack's), Settings..., then Use game window (as ns.WindowMenu's).
local function menuButton(head, size)
	local b = W.IconButton(head, "menu", size, "Menu", function(self)
		if W.MenuShown(self) then return W.HideMenu() end
		local items = menu()
		if ns.ShowSettings and Polestar.UI then
			items[#items + 1] = { text = "Settings\226\128\166", icon = "gear", onClick = function() ns.ShowSettings("bags") end,
				tip = "Polestar: UI's page in Polestar's settings." }
		end
		items[#items + 1] = { separator = true }
		items[#items + 1] = { text = "Use game window", icon = "window", onClick = function() ns.Switch("bags", false) end,
			tip = "The game's own bags open in their place. Type /pui bags on to come back." }
		W.ShowMenu(self, items, { minWidth = 200, short = true })
	end, 12)
	W.SetIconState(b, true)
	return b
end

-- The combined window as the guide panel (the player's pick, 2026-12-17: "A",
-- the border kept): the plain head ("Bags", the player's name muted; gold
-- glyphs: search, Clean up, menu; close), a row with the toggles (bag slots,
-- keyring), the equipped bags while theirs is on and the space line (the
-- guide window's progress line: "n of m used", "n free"), the guide's divider
-- under it; the grid; a footer row under the divider: "Clean up ›" as the
-- guide window's links, the money. The search shows in the head, over the
-- title, while its glyph is on or it holds text.
local function buildMain()
	local v = { key = "main", cols = mainCols(), top = MAIN_HEAD + ROW_H + MAIN_GAP }
	local f, head = plainWindow(NAME, mainWidth(v.cols), MAIN_HEAD)
	v.f = f
	ns.modules.bags.psFrame = f
	f.psPad = MAIN_PAD
	f.Close:SetPoint("RIGHT", head, "RIGHT", -(MAIN_PAD - 6), 0)
	f.psMenu = menuButton(head, 24)
	f.psMenu:SetPoint("RIGHT", f.Close, "LEFT", -2, 0)
	f.psSort = W.IconButton(head, "layers", 24, "Clean up", cleanUp, 13)
	W.SetIconState(f.psSort, true)
	f.psSort:SetPoint("RIGHT", f.psMenu, "LEFT", -2, 0)
	f.psFind = W.IconButton(head, "search", 24, "Search the bags", function()
		v.searching = not v.searching or f.Search:GetText() ~= ""
		if not v.searching then f.Search:ClearFocus() end
		v.paintHead()
		if v.searching then f.Search:SetFocus() end
	end, 13)
	f.psFind:SetPoint("RIGHT", f.psSort, "LEFT", -2, 0)
	f.Title = W.Text(head, "heading", "text")
	f.Title:SetPoint("LEFT", head, "LEFT", MAIN_PAD, 0)
	f.Title:SetText("Bags")
	f.Subtitle = W.Text(head, "label", "textMuted")
	f.Subtitle:SetPoint("LEFT", f.Title, "RIGHT", 8, 0)
	f.Subtitle:SetPoint("RIGHT", f.psFind, "LEFT", -8, 0)
	f.Subtitle:SetJustifyH("LEFT")
	f.Subtitle:SetWordWrap(false)
	v.search = W.SearchBox(head, "Search the bags", setSearch)
	v.search:SetHeight(SEARCH_H)
	v.search:SetPoint("LEFT", head, "LEFT", MAIN_PAD - 2, 0)
	v.search:SetPoint("RIGHT", f.psFind, "LEFT", -6, 0)
	f.Search = v.search
	v.search:HookScript("OnEditFocusLost", function(self)
		if self:GetText() == "" then v.searching = false; v.paintHead() end
	end)
	function v.paintHead()
		local on = v.searching or v.search:GetText() ~= ""
		v.search:SetShown(on)
		f.Title:SetShown(not on)
		f.Subtitle:SetShown(not on)
		W.SetIconState(f.psFind, true)
	end
	v.search:HookScript("OnTextChanged", function() v.paintHead() end)
	f:HookScript("OnShow", function() v.searching = false; v.paintHead() end) -- the last close ended the search (wire)
	v.paintHead()
	-- The row under the head.
	local row = CreateFrame("Frame", nil, f)
	row:SetPoint("TOPLEFT", head, "BOTTOMLEFT", 0, 0)
	row:SetPoint("TOPRIGHT", head, "BOTTOMRIGHT", 0, 0)
	row:SetHeight(ROW_H)
	f.TabRow = row
	rule(f, row)
	-- The toggles (the player's pick, 2026-12-17, as other bag addons do): the
	-- equipped bags and the keyring show only while theirs is on, the glyph
	-- gold then, muted while off (paintToggle).
	local function toggle(icon, field, tip)
		return W.IconButton(row, icon, TOGGLE, tip, function()
			local db = ns.BagsDB()
			db[field] = not db[field]
			relayout(v)
			restack()
		end, 14)
	end
	f.psSlots = toggle("icon-collect", "slots", "Bag slots")
	f.psSlots:SetPoint("LEFT", row, "LEFT", MAIN_PAD - 4, 0)
	f.psKeys = toggle("key", "keys", KEYRING or "Keyring")
	f.psKeys:SetPoint("LEFT", f.psSlots, "RIGHT", 2, 0)
	strip = ns.ItemGrid(row, 6, STRIP, 4)
	strip:SetPoint("LEFT", f.psKeys, "RIGHT", 8, 0)
	f.psStrip = strip
	-- The space line: the guide window's progress line for the slots used,
	-- right of the toggles (and of the equipped bags while shown).
	v.line = W.ProgressLine(row, LINE_H)
	v.line:SetPoint("RIGHT", row, "RIGHT", -MAIN_PAD, -(LINE_TEXT + 6) / 2)
	v.used = W.Text(row, "label", "textMuted")
	v.used:SetPoint("BOTTOMLEFT", v.line, "TOPLEFT", 0, LINE_TEXT)
	v.free = W.Text(row, "label", "textMuted")
	v.free:SetPoint("BOTTOMRIGHT", v.line, "TOPRIGHT", 0, LINE_TEXT)
	f.psLine, f.psUsed, f.psFreeLine = v.line, v.used, v.free
	v.grid = CreateFrame("Frame", nil, f)
	v.grid:SetSize(v.cols * (SIZE + GAP) - GAP, 1)
	v.grid:SetPoint("TOPLEFT", f, "TOPLEFT", MAIN_PAD, -v.top)
	f.psGrid = v.grid
	-- The footer row.
	local foot = CreateFrame("Frame", nil, f)
	foot:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
	foot:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
	foot:SetHeight(FOOT_H)
	f.Footer = foot
	rule(f, foot, true)
	-- Clean up as the guide window's links ("Go back for it ›"): gold words, no button.
	f.psClean = W.Link(foot, "Clean up \226\128\186", cleanUp)
	f.psClean.psTip = "Sorts your bags, as the game's Clean up."
	f.psClean:SetPoint("LEFT", foot, "LEFT", MAIN_PAD, 0)
	v.money = ns.Money(foot)
	v.money:SetPoint("RIGHT", foot, "RIGHT", -MAIN_PAD, 0)
	f.psMoney = v.money
	v.place = ns.Float(f, "Bags", unlocked, NAME)
	return v
end

-- A separate bag's window, as small as the stock ContainerFrame (4 columns):
-- the plain window (plainWindow: the bag's name, close; the backpack's "..."
-- menu), the grid; the backpack's also the search and Clean up over its grid
-- and the money under it, as the stock backpack frame.
local function buildBag(k)
	local backpack = k == 0
	local v = { key = k, bag = k, cols = BAG_COLS, compact = true }
	local name = backpack and NAME .. "Backpack" or k == KEYRING_CONTAINER and NAME .. "Keyring" or NAME .. "Bag" .. k
	local f, head = plainWindow(name, BAG_COLS * (SIZE + GAP) - GAP + 2 * BAG_PAD, BAG_HEAD)
	local right = f.Close
	if backpack then
		f.psMenu = menuButton(head, 20)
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
	local top = BAG_HEAD + 10
	if backpack then
		v.search = W.SearchBox(f, "Search", setSearch)
		v.search:SetHeight(SEARCH_H)
		v.search:SetPoint("TOPLEFT", f, "TOPLEFT", BAG_PAD, -top)
		v.search:SetPoint("RIGHT", f, "RIGHT", -(BAG_PAD + SEARCH_H + 4), 0)
		f.Search = v.search
		f.psSort = W.IconButton(f, "layers", SEARCH_H, "Clean up", cleanUp, 12)
		W.SetIconState(f.psSort, true)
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
	v.place = ns.Float(f, LABELS[k] or "Keyring", unlocked, NAME)
	return v
end

-- Every bag window is the Menu scale times the "Bags scale" place scale
-- (ns.PlaceScale(NAME), Settings' Layout tab): a hook on its SetScale
-- multiplies what the shell or buildBag set (`psBase`).
local function userScale(f)
	f.psBase = f:GetScale()
	hooksecurefunc(f, "SetScale", function(self, s)
		if self.psRescaling then return end
		self.psBase, self.psRescaling = s, true
		self:SetScale(s * ns.PlaceScale(NAME))
		self.psRescaling = nil
		local v = views.main
		if v and v.f == self and self:IsShown() then relayout(v); restack() end -- the screen's room changed
	end)
	f:SetScale(f.psBase)
end
local function rescale()
	for _, v in pairs(views) do v.f:SetScale(v.f.psBase) end
	restack()
end
-- Movers.lua keeps the scale; the windows follow it as it is set.
local setPlaceScale = ns.SetPlaceScale
if setPlaceScale then
	function ns.SetPlaceScale(key, scale)
		setPlaceScale(key, scale)
		if key == NAME then rescale() end
	end
end

local function build(k)
	local v = k == "main" and buildMain() or buildBag(k)
	userScale(v.f)
	wire(v)
	views[k] = v
	return v
end

-- The subtitle leads with the player; the space line under the tab row says
-- what is used and free (bags 0-4: the stock count's; the reagent bag and the
-- keyring not in it), so the subtitle no longer repeats it.
local function title(v, free, total)
	if v.compact then
		return v.f.Title:SetText(bagName(v.bag))
	end
	v.f.Subtitle:SetText(ns.PlayerText(ns.UnitFullName) or "")
	local used = total - free
	v.used:SetText(("|c%s%d|r of %d used"):format(Theme.Hex("text"), used, total))
	v.free:SetText(("%d free"):format(free))
	-- In categories the Empty group says what is free (bags and reagent bag): not twice.
	v.free:SetShown(not catView(v))
	-- The line's width from clean layout numbers (its anchors may not have resolved yet).
	local left = MAIN_PAD - 4 + 2 * TOGGLE + 2 + (ns.BagsDB().slots and 8 + strip:GetWidth() or 0) + 12
	W.SetProgress(v.line, total > 0 and used / total or 0, v.f:GetWidth() - MAIN_PAD - left)
end

-- Everything of a window: the grid laid out, the window sized to it, the
-- footer. On open, when a bag comes or goes (BAG_CONTAINER_UPDATE), when the
-- look changes. The caller restacks.
-- The combined window never scrolls: it fits all its slots. Taller than the
-- screen allows, it takes more columns first (up to the screen's width; the
-- columns the player chose are the normal width), then a smaller well, and
-- past that overflows the bottom, clamped to the screen. Runs on relayout only.
local function fitMain(v)
	local f, base = v.f, mainCols()
	local k = UIParent:GetEffectiveScale() / f:GetEffectiveScale()
	local screenW, screenH = UIParent:GetWidth() * k - SCREEN_MARGIN, UIParent:GetHeight() * k - SCREEN_MARGIN
	local room = screenH - (v.top + MAIN_GAP + FOOT_H)
	local free, total
	local function try(size, cols)
		v.size, v.cols = size, cols
		f:SetWidth(mainWidth(cols, size))
		v.grid:SetWidth(cols * (size + GAP) - GAP)
		free, total = layout(v, true)
		return v.grid:GetHeight() <= room
	end
	local size, widest
	for _, s in ipairs(SIZES) do
		size = s
		if try(size, base) then return free, total end
		widest = math.max(base, math.floor((screenW - mainWidth(0, size) + GAP) / (size + GAP)))
		if widest > base and try(size, widest) then
			local lo, hi = base, widest -- the fewest columns that fit
			while hi - lo > 1 do
				local mid = math.floor((lo + hi) / 2)
				if try(size, mid) then hi = mid else lo = mid end
			end
			try(size, hi)
			return free, total
		end
	end
	try(size, widest) -- nothing fits: the smallest wells, the widest window
	return free, total
end

function relayout(v)
	local f = v.f
	local free, total
	if v.key == "main" then free, total = fitMain(v) else free, total = layout(v, true) end
	if v.key == "main" then paintStrip() end
	if v.money then ns.SetMoney(v.money, GetMoney()) end
	title(v, free, total)
	if v.key == "main" then
		local db = ns.BagsDB()
		strip:SetShown(db.slots)
		paintToggle(f.psSlots, db.slots)
		paintToggle(f.psKeys, db.keys and keyring(), keyring())
		f.psKeys.psTip = keyring() and (KEYRING or "Keyring") or "Keyring: you have no keys yet."
		-- The space line takes the row right of the toggles, or of the equipped bags while shown.
		v.line:SetPoint("LEFT", db.slots and strip or f.psKeys, "RIGHT", 12, -(LINE_TEXT + 6) / 2)
		f.psLaidOut = (f.psLaidOut or 0) + 1
	end
	if v.compact then
		return f:SetHeight(v.top + v.grid:GetHeight() + BAG_PAD + (v.money and MONEY_H + 4 or 0))
	end
	f:SetHeight(v.top + v.grid:GetHeight() + MAIN_GAP + FOOT_H) -- all of it: never a scrollbar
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
-- (or placed with Move frames) goes where the Edit Mode layout keeps it
-- (ns.Place); docked, its place is kept for when they unlock.
-- The gap, in the window's own units (`least`: SPACING or COLUMN_GAP).
local function stackGap(f, least)
	local ppu = Theme.PixelsPerUnit and Theme.PixelsPerUnit(f) or 1
	if not ppu or ppu <= 0 then ppu = 1 end
	return math.max(least, math.ceil(GAP_PX / ppu) + 2 * CORNER_REACH)
end
function restack()
	local x, y, colW
	local docked = ns.BagsDocked()
	for _, v in ipairs(order) do
		local f = v.f
		if not docked and ns.Placed(f:GetName()) then
			v.place()
		else
			local screenH = UIParent:GetHeight() * UIParent:GetEffectiveScale() / f:GetEffectiveScale()
			f.psGap = stackGap(f, SPACING)
			if not x then
				x, y, colW = -(EditModeUtil:GetRightActionBarWidth() + 10), OFFSET_Y, 0
			elseif y + f:GetHeight() > screenH then
				x, y, colW = x - colW - stackGap(f, COLUMN_GAP), OFFSET_Y, 0
			end
			f:ClearAllPoints()
			f:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", x, y)
			y, colW = y + f:GetHeight() + f.psGap, math.max(colW, f:GetWidth())
		end
	end
end

-- A layout switch: each shown window where the new layout keeps it.
ns.OnPlaces(rescale)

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

-- ns.OpenBags / ns.CloseBags (Core/Doors.lua): an NPC window of ours opens every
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
		-- The bag bar's keyring alone: the window's keyring toggle (open, the
		-- keys shown; open with the keys, they go and the window stays).
		if p.toggle and not (p.all or p.backpack) and #p.toggles == 1 and p.toggles[1] == KEYRING_CONTAINER and keyring() then
			local db = ns.BagsDB()
			db.keys = not (p.was and db.keys)
			if views.main and views.main.f:IsShown() then relayout(views.main); restack() else openAll() end
		-- One window: any toggle flips it (from ours at the frame's first call).
		elseif p.all or p.backpack or p.toggle then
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
	-- Categories: a changed bag is grouped again once the bags settled, out of
	-- combat (else when it ends), open or not, so a window opened mid-fight
	-- has its groups; the open window is laid out again only if a slot moved.
	Polestar.RegisterEvent("BAG_UPDATE", function(_, bag)
		if bag and not carried(bag) then return end
		if bag then dirty[bag] = true end
		sorting.Touch()
	end)
	local function regrouped()
		if not ns.Enabled("bags") or ns.BagsDB().view ~= "categories" then return end -- grouped when they are
		if regroup() and mainOpen() and catView(views.main) then
			relayout(views.main)
			restack()
		end
	end
	Polestar.RegisterEvent("BAG_UPDATE_DELAYED", function()
		sorting.Touch()
		ns.AfterCombat(regrouped, "bagsRegroup")
	end)
	-- An item a rule could not judge until the client loaded it: its bags again.
	Cat.OnLoaded(function(bags)
		for bag in pairs(bags) do if carried(bag) then dirty[bag] = true end end
		ns.AfterCombat(regrouped, "bagsRegroup")
		if query and anyOpen() then eachWell(function(w) paintSearch(w, C_Container.GetContainerItemInfo(w.psBag, w.psSlot)) end) end
	end)
	on("UNIT_QUEST_LOG_CHANGED", function(unit) if unit == "player" then repaint() end end)
	-- An equipped item's lock names no slot (bag is its inventory slot): an
	-- equipped bag picked up or put down greys or clears its strip well.
	on("ITEM_LOCK_CHANGED", function(bag, slot)
		if not slot then
			if views.main and views.main.f:IsShown() and strip:IsShown() then paintStrip() end
			return
		end
		local w = laid[bag] and slot <= laid[bag] and wells[bag][slot]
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

-- The stock window, for the button that switches back to ours (Core/WindowMenu.lua).
function M.stock() return ContainerFrameCombinedBags and ContainerFrameCombinedBags:IsShown() and ContainerFrameCombinedBags end

ns.Module("bags", M)
