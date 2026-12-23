-- The Auction House (docs/windows/auction.md): the mainline C_AuctionHouse's
-- Buy, Sell and Auctions in a Polestar shell. The stock window ends the
-- auction house as it hides, and Forever opens it from two routes (the
-- interaction manager and GameEvent's AUCTION_HOUSE_SHOW): ours takes both
-- (ns.Interaction, Core/Doors.lua), so the stock addon is never loaded. The calls
-- the client restricts to a hardware event (buy, bid, post, cancel) run only
-- straight from our buttons' clicks, never from an event or a timer.

local ADDON, ns = ...
local W = Polestar.Widgets

local NAME = "PolestarUIAuction"
local ROW_H = 48
-- Over the list, fixed as it scrolls (the shell's preview slot): the header
-- row from HEAD_Y down, under the bid bar (BAR_H) or the commodity panel (STRIP_H).
local HEAD_Y, BAR_H, STRIP_H = 8, 38, 64
-- A quote this far over the listed price is refused, as the stock buy dialog
-- does (MAXIMUM_PREVIEW_PRICE_DIFFERENTIAL).
local QUOTE_SLACK = 1.05

-- Forever's categories, as the stock list builds them (Camelot's
-- Blizzard_AuctionData.lua, the stock addon we never load): each node a
-- name, its item class filters (a node's filters are its children's too, as
-- AuctionCategoryMixin:AddFilter adds them up), its children, and the column
-- the stock browse list adds for it (SetDetailColumnString). Built on first
-- show: the names come from the client.
local tree
local function buildTree()
	local E, I = Enum, C_Item
	local IC, WS, AS, IT = E.ItemClass, E.ItemWeaponSubclass, E.ItemArmorSubclass, E.InventoryType
	local top = {}
	local function node(parent, name)
		local c = { name = name or "", filters = {}, kids = {}, parent = parent }
		table.insert(parent and parent.kids or top, c)
		return c
	end
	local function add(c, classID, subClassID, inv)
		local flt = { classID = classID, subClassID = subClassID, inventoryType = inv }
		while c do
			table.insert(c.filters, flt)
			c = c.parent
		end
	end
	-- CreateSubCategoryAndFilter: named after the slot, the subclass or the class.
	local function auto(parent, classID, subClassID, inv)
		local name = inv and I.GetItemInventorySlotInfo(inv) or subClassID and I.GetItemSubClassInfo(classID, subClassID)
			or I.GetItemClassInfo(classID)
		local c = node(parent, name)
		add(c, classID, subClassID, inv)
		return c
	end
	local function each(parent, classID, list) for _, s in ipairs(list) do auto(parent, classID, s) end end
	local function generate(parent, classID) each(parent, classID, C_AuctionHouse.GetAuctionItemSubClasses(classID) or {}) end
	local LEVEL = AUCTION_HOUSE_BROWSE_HEADER_REQUIRED_LEVEL or "Req. Level"

	local wpn = node(nil, AUCTION_CATEGORY_WEAPONS or "Weapons")
	wpn.detail = LEVEL
	each(node(wpn, AUCTION_SUBCATEGORY_ONE_HANDED or "One-Handed"), IC.Weapon,
		{ WS.Axe1H, WS.Mace1H, WS.Sword1H, WS.Dagger, WS.Unarmed, WS.Wand })
	each(node(wpn, AUCTION_SUBCATEGORY_TWO_HANDED or "Two-Handed"), IC.Weapon, { WS.Axe2H, WS.Mace2H, WS.Sword2H, WS.Polearm, WS.Staff })
	each(node(wpn, AUCTION_SUBCATEGORY_RANGED or "Ranged"), IC.Weapon, { WS.Bows, WS.Crossbow, WS.Guns, WS.Thrown })
	local misc = node(wpn, AUCTION_SUBCATEGORY_MISCELLANEOUS or "Miscellaneous")
	auto(misc, IC.Weapon, WS.Fishingpole)
	add(node(misc, AUCTION_SUBCATEGORY_OTHER or "Other"), IC.Weapon, WS.Generic)

	local arm = node(nil, AUCTION_CATEGORY_ARMOR or "Armor")
	arm.detail = LEVEL
	local SLOTS = { IT.IndexHeadType, IT.IndexShoulderType, IT.IndexChestType, IT.IndexWaistType, IT.IndexLegsType,
		IT.IndexFeetType, IT.IndexWristType, IT.IndexHandType, IT.IndexRelicType }
	for _, kind in ipairs({ AS.Plate, AS.Mail, AS.Leather, AS.Cloth }) do
		local k = auto(arm, IC.Armor, kind)
		for _, slot in ipairs(SLOTS) do
			local c = auto(k, IC.Armor, kind, slot)
			if slot == IT.IndexChestType then add(c, IC.Armor, kind, IT.IndexRobeType) end
		end
	end
	each(node(arm, AUCTION_SUBCATEGORY_RELIC or "Relic"), IC.Armor, { AS.Idol, AS.Libram, AS.Totem })
	misc = node(arm, I.GetItemSubClassInfo(IC.Armor, AS.Generic))
	auto(misc, IC.Armor, AS.Generic, IT.IndexNeckType)
	add(node(misc, AUCTION_SUBCATEGORY_CLOAK or "Cloak"), IC.Armor, AS.Cloth, IT.IndexCloakType)
	auto(misc, IC.Armor, AS.Generic, IT.IndexFingerType)
	auto(misc, IC.Armor, AS.Generic, IT.IndexTrinketType)
	auto(misc, IC.Armor, AS.Generic, IT.IndexHoldableType)
	auto(misc, IC.Armor, AS.Shield)
	auto(misc, IC.Armor, AS.Generic, IT.IndexBodyType)

	local cont = node(nil, AUCTION_CATEGORY_CONTAINERS or "Containers")
	cont.detail = AUCTION_HOUSE_BROWSE_HEADER_CONTAINER_SLOTS or "Slots"
	local CS, QS = E.ItemContainerSubclass, E.ItemQuiverSubclass
	each(node(cont, AUCTION_SUBCATEGORY_STANDARD_CONTAINER or "Standard"), IC.Container, { CS.Bag, CS.Soul })
	each(node(cont, AUCTION_SUBCATEGORY_AMMO_CONTAINER or "Ammo"), IC.Quiver, { QS.Quiver, QS.Ammopouch })
	each(node(cont, AUCTION_SUBCATEGORY_REAGENT_CONTAINER or "Reagent"), IC.Container,
		{ CS.Herb, CS.Enchanting, CS.Engineering, CS.Mining, CS.Leatherworking, CS.Tacklebox, CS.Cooking, CS.Reagent })

	local cons = node(nil, AUCTION_CATEGORY_CONSUMABLES or "Consumables")
	cons.detail = LEVEL
	local US = E.ItemConsumableSubclass
	for _, s in ipairs(C_AuctionHouse.GetAuctionItemSubClasses(IC.Consumable) or {}) do
		if s ~= US.Itemenhancement and s ~= US.ItemenhancementTemporary then auto(cons, IC.Consumable, s) end
		-- After bandages, the item enhancements under one heading.
		if s == US.Bandage then
			each(node(cons, AUCTION_SUBCATEGORY_ITEM_ENHANCEMENT or "Item Enhancement"), IC.Consumable,
				{ US.Itemenhancement, US.ItemenhancementTemporary })
		end
	end

	generate(node(nil, AUCTION_CATEGORY_TRADE_GOODS or "Trade Goods"), IC.Tradegoods)
	generate(node(nil, AUCTION_CATEGORY_PROJECTILE or "Projectiles"), IC.Projectile)
	local rec = node(nil, AUCTION_CATEGORY_RECIPES or "Recipes")
	rec.detail = AUCTION_HOUSE_BROWSE_HEADER_RECIPE_SKILL or "Skill"
	generate(rec, IC.Recipe)
	-- Books go last (SetSortIndex(100)).
	local book = I.GetItemSubClassInfo(IC.Recipe, E.ItemRecipeSubclass.Book)
	for i, c in ipairs(rec.kids) do
		if c.name == book then table.insert(rec.kids, table.remove(rec.kids, i)) break end
	end
	add(node(nil, AUCTION_CATEGORY_QUEST_ITEMS or "Quest Items"), IC.Questitem)
	local m = node(nil, AUCTION_CATEGORY_MISCELLANEOUS or "Miscellaneous")
	add(m, IC.Miscellaneous)
	generate(m, IC.Miscellaneous)
	return top
end
local BANDS = { [0] = "Under 30 min", "30 min to 2 h", "2 to 12 h", "Over 12 h" }
local DURATIONS = { "12 hours", "24 hours", "48 hours" }
-- The client's error texts (AuctionHouseErrorToErrorText lives in the stock addon, never loaded).
local ERRORS = {
	NotEnoughMoney = "ERR_NOT_ENOUGH_MONEY", HigherBid = "ERR_AUCTION_HIGHER_BID", BidIncrement = "ERR_AUCTION_BID_INCREMENT",
	BidOwn = "ERR_AUCTION_BID_OWN", ItemNotFound = "ERR_ITEM_NOT_FOUND", RestrictedAccountTrial = "ERR_RESTRICTED_ACCOUNT_TRIAL",
	HasRestriction = "ERR_HAS_RESTRICTION", IsBusy = "ERR_AUCTION_HOUSE_BUSY", Unavailable = "ERR_AUCTION_HOUSE_UNAVAILABLE",
	ItemHasQuote = "ERR_AUCTION_ITEM_HAS_QUOTE", DatabaseError = "ERR_AUCTION_DATABASE_ERROR", MinBid = "ERR_AUCTION_MIN_BID",
	NotEnoughItems = "ERR_AUCTION_ENOUGH_ITEMS", RepairItem = "ERR_AUCTION_REPAIR_ITEM", UsedCharges = "ERR_AUCTION_USED_CHARGES",
	QuestItem = "ERR_AUCTION_QUEST_ITEM", BoundItem = "ERR_AUCTION_BOUND_ITEM", ConjuredItem = "ERR_AUCTION_CONJURED_ITEM",
	LimitedDurationItem = "ERR_AUCTION_LIMITED_DURATION_ITEM", IsBag = "ERR_AUCTION_BAG", EquippedBag = "ERR_AUCTION_EQUIPPED_BAG",
	WrappedItem = "ERR_AUCTION_WRAPPED_ITEM", LootItem = "ERR_AUCTION_LOOT_ITEM", DoubleBid = "ERR_AUCTION_DOUBLE_BID",
	ItemBoundToAccountUntilEquip = "ERR_NOT_SAME_ACCOUNT",
}

local AH -- C_AuctionHouse, set in Enable
local f, money
local tab = "buy"
local sel, searched = {}, nil -- the browse: the category path ({ top, sub, subsub } indexes); whether a search ran
local view -- an item's listings: { key, info, n (commodity count) }
local quote -- a commodity purchase waiting on its quote: { id, n, unit, total, name }
local sell = { n = 1, price = 0, bid = 0, buyoutOnly = true } -- loc, key, commodity, touched, multi
local pendingPost, bidAmount
local rows = {}
-- The list shown: n results from `top` down, a pool of rows over the visible
-- ones only (refilled on scroll); fill(row, i) writes result i into a row,
-- lit(row, i) whether it shows picked.
local list = { n = 0, top = 0, upto = 0 }
-- The auction picked in a list (its auctionID, and its row's data as last
-- filled), as the stock lists' selection: Bid, Buyout and Cancel act on it.
local chosen, chosenData
local own -- the item key picked on Auctions or Bids (nil: all of them)
local bidBar -- the page shows the bid bar (each page sets it as it paints)
local browseAt = 0 -- the browse list's offset as an item was opened (back there on Back)
local SEARCHING = "Searching\226\128\166" -- the stock list's spinner, while a query's results are not in
local M = { reloadOff = true } -- ns.Interaction: hiding the stock window ends the interaction
local paint, paintPage, later, moreResults, sellState, paintSellForm, toTop, refill, paintChosen

local coins = ns.Coins

-- The band: the page's title; the auctioneer leads the subtitle.
local function title(t, sub)
	local who = ns.Clean(UnitName("npc")) or "Auction House"
	W.ShellTitle(f, t, sub and (who .. " \194\183 " .. sub) or who)
end

-- The sorts each list asks the client for, two at most, the last clicked
-- first, kept for the account as the stock g_auctionHouseSortsBySearchContext
-- (InitAuctionHouseSortsBySearchContext's defaults; a commodity list has none).
local function sorts(ctx)
	local S = Enum.AuctionHouseSortOrder
	PolestarUIDB.auctionSorts = PolestarUIDB.auctionSorts or {}
	local list = PolestarUIDB.auctionSorts[ctx]
	if not list then
		local kind = ctx:match("^%a+")
		local a, b
		if kind == "browse" then a, b = S.Price, S.Name
		elseif kind == "item" then a, b = S.Buyout, S.Bid
		elseif kind == "owned" then a, b = S.Name, S.Price end
		list = a and { { sortOrder = a, reverseSort = false }, { sortOrder = b, reverseSort = false } } or {}
		PolestarUIDB.auctionSorts[ctx] = list
	end
	return list
end

-- AddSortType: the column clicked goes first; clicked while first, it turns.
local function sortBy(ctx, order)
	local list, rev = sorts(ctx), false
	for i, t in ipairs(list) do
		if t.sortOrder == order then
			if i == 1 then rev = not t.reverseSort end
			table.remove(list, i)
			break
		end
	end
	table.insert(list, 1, { sortOrder = order, reverseSort = rev })
	list[3] = nil
end

-- Polestar's dialogs of ours, so ours closes them as it hides.
local asked
local function ask(spec, body)
	asked = spec
	if body then ns.ModalWith(spec, body) else W.Modal(spec) end
end

local function system(text)
	if text and ChatFrameUtil and ChatFrameUtil.AddSystemMessage then ChatFrameUtil.AddSystemMessage(text) end
end

local function caption(parent, text, x, y)
	local t = W.Text(parent, "small", "textDim")
	t:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
	t:SetText(text)
	return t
end

---------------------------------------------------------------------------
-- The search options, as the stock filter dropdown's (AuctionHouseSearchBar):
-- a level range and the client's filter groups, kept per character as the
-- stock g_auctionHouseFilters. They go with the next search.

local options, filterList, filterMenu, paintFilterGlyph
do
local FILTER_NAMES = {
	UncollectedOnly = AUCTION_HOUSE_FILTER_UNCOLLECTED_ONLY or "Uncollected only",
	UsableOnly = AUCTION_HOUSE_FILTER_USABLE_ONLY or "Usable only",
	CurrentExpansionOnly = AUCTION_HOUSE_FILTER_CURRENTEXPANSION_ONLY or "Current expansion only",
	UpgradesOnly = AUCTION_HOUSE_FILTER_UPGRADES_ONLY or "Upgrades only",
	ExactMatch = "Exact match",
	LegendaryCraftedItemOnly = AUCTION_HOUSE_FILTER_RUNECARVING or "Legendary crafted only",
}
local QUALITY_FILTERS = { PoorQuality = 0, CommonQuality = 1, UncommonQuality = 2, RareQuality = 3, EpicQuality = 4, LegendaryQuality = 5, ArtifactQuality = 6 }
local GROUP_NAMES = { Equipment = AUCTION_HOUSE_FILTER_CATEGORY_EQUIPMENT or "Equipment", Rarity = AUCTION_HOUSE_FILTER_CATEGORY_RARITY or "Rarity" }

local function enumName(t, v)
	for k, x in pairs(t or {}) do if x == v then return k end end
end

-- AUCTION_HOUSE_DEFAULT_FILTERS: every rarity on, every other filter off.
local function defaultFilter(v) return QUALITY_FILTERS[enumName(Enum.AuctionHouseFilter, v) or ""] ~= nil end

function options()
	local o = PolestarUICharDB.auctionFilters
	if not o then
		o = { minLevel = 0, maxLevel = 0, filters = {} }
		PolestarUICharDB.auctionFilters = o
	end
	return o
end

local function filterOn(v)
	local on = options().filters[v]
	if on == nil then return defaultFilter(v) end
	return on
end

-- How many search options are off their default (the level range counts one).
local function filtered()
	local o, n = options(), 0
	if o.minLevel ~= 0 or o.maxLevel ~= 0 then n = 1 end
	for v, on in pairs(o.filters) do if on ~= defaultFilter(v) then n = n + 1 end end
	return n
end

function filterList()
	local out = {}
	for _, g in ipairs(AH.GetFilterGroups() or {}) do
		for _, v in ipairs(g.filters) do if filterOn(v) then out[#out + 1] = v end end
	end
	return out
end

local function filterLabel(v)
	local name = enumName(Enum.AuctionHouseFilter, v) or ""
	local q = QUALITY_FILTERS[name]
	if not q then return FILTER_NAMES[name] or name end
	local text = _G["ITEM_QUALITY" .. q .. "_DESC"] or name
	local r, g, b = ns.QualityRGB(q)
	if r then
		r, g, b = Polestar.Theme.Legible(r, g, b)
		text = ("|cff%02x%02x%02x%s|r"):format(r * 255, g * 255, b * 255, text)
	end
	return text
end

-- The filter glyph: lit while an option differs from its default, its tooltip counting them.
function paintFilterGlyph()
	local on = filtered()
	W.SetIconState(f.psFilter, on > 0)
	f.psFilter.psTip = on > 0 and ("Filters (%d on)"):format(on) or "Filters"
end

-- The level range, as the stock dropdown's two boxes: over a blank row of the
-- menu, kept as they are typed. Parented to the shared menu frame only while
-- ours shows (another menu on it hides them).
local levelBox, filterShowing
local function levelBoxes(menu, row)
	if not levelBox then
		levelBox = CreateFrame("Frame", nil, menu)
		local function field()
			local e = ns.TextField(levelBox, 56, 3)
			e:SetNumeric(true)
			e:SetHeight(24)
			e:SetJustifyH("CENTER")
			e:SetScript("OnTextChanged", function(_, user)
				if not user then return end
				local o = options()
				o.minLevel, o.maxLevel = tonumber(levelBox.Min:GetText()) or 0, tonumber(levelBox.Max:GetText()) or 0
				paintFilterGlyph()
			end)
			return e
		end
		levelBox.Min = field()
		levelBox.Min:SetPoint("LEFT", levelBox, "LEFT", 0, 0)
		local dash = W.Text(levelBox, "label", "textDim")
		dash:SetPoint("LEFT", levelBox.Min, "RIGHT", 8, 0)
		dash:SetText("\226\128\147")
		levelBox.Max = field()
		levelBox.Max:SetPoint("LEFT", dash, "RIGHT", 8, 0)
		menu:HookScript("OnHide", function() levelBox.Min:ClearFocus(); levelBox.Max:ClearFocus(); levelBox:Hide() end)
		hooksecurefunc(W, "ShowMenu", function() if not filterShowing then levelBox:Hide() end end)
	end
	local o = options()
	levelBox.Min:SetText(o.minLevel > 0 and o.minLevel or "")
	levelBox.Max:SetText(o.maxLevel > 0 and o.maxLevel or "")
	levelBox:SetParent(menu)
	levelBox:SetFrameLevel(row:GetFrameLevel() + 5)
	levelBox:ClearAllPoints()
	levelBox:SetPoint("TOPLEFT", row, "TOPLEFT", 10, 0)
	levelBox:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -10, 0)
	levelBox:Show()
end

-- The stock filter dropdown: the level range, the client's filter groups, Clear
-- filters. A toggle shows it again at once, open (no repaint: they go with the next search).
local function showFilters(anchor)
	local o = options()
	local items = { { text = AUCTION_HOUSE_FILTER_DROP_DOWN_LEVEL_RANGE or "Level range", disabled = true }, { text = "", disabled = true } }
	for _, g in ipairs(AH.GetFilterGroups() or {}) do
		items[#items + 1] = { separator = true }
		local head = GROUP_NAMES[enumName(Enum.AuctionHouseFilterCategory, g.category) or ""]
		if head then items[#items + 1] = { text = head, disabled = true } end
		for _, v in ipairs(g.filters) do
			items[#items + 1] = { text = filterLabel(v), checked = filterOn(v), onClick = function()
				o.filters[v] = not filterOn(v)
				paintFilterGlyph()
				showFilters(anchor)
			end }
		end
	end
	if filtered() > 0 then
		items[#items + 1] = { separator = true }
		items[#items + 1] = { text = "Clear filters", onClick = function()
			PolestarUICharDB.auctionFilters = nil
			paintFilterGlyph()
		end }
	end
	filterShowing = true
	local menu = W.ShowMenu(anchor, items, { point = "TOPRIGHT", relPoint = "BOTTOMRIGHT", minWidth = 220, short = true })
	filterShowing = false
	levelBoxes(menu, menu.rows[2])
end

function filterMenu(anchor)
	if W.MenuShown(anchor) then return W.HideMenu() end
	showFilters(anchor)
end
end -- the search options

---------------------------------------------------------------------------
-- Buy: the browse, then an item's listings.

-- The category picked, deepest first (nil: all).
local function picked()
	local c, list = nil, tree
	for _, i in ipairs(sel) do
		c = list[i]
		list = c.kids
	end
	return c
end

local function browseCtx() return searched == "fav" and "browse:fav" or "browse" .. (sel[1] or "") end

local browseFailed
local function browse()
	tab, view, searched, browseFailed = "buy", nil, true, nil
	local c = picked()
	local o = options()
	toTop()
	AH.SendBrowseQuery({ searchString = f.Search:GetText() or "", sorts = sorts(browseCtx()), itemClassFilters = c and c.filters or {},
		filters = filterList(), minLevel = o.minLevel, maxLevel = o.maxLevel })
	paint()
end

-- The favorites list (QueryAll(AllFavorites)): the stock star search.
local function favorites()
	tab, view, searched, sel, browseFailed = "buy", nil, "fav", {}, nil
	toTop()
	AH.SearchForFavorites(sorts(browseCtx()))
	paint()
end

-- A favorite set or not, as the stock star (AuctionHouseFavoriteButtonBaseMixin):
-- not while favorites are unavailable, nor past the most allowed. Redrawn at once.
local function canFavorite(key) return AH.FavoritesAreAvailable() and (AH.IsFavoriteItem(key) or not AH.HasMaxFavorites()) end
local function setFavorite(key, on)
	if not canFavorite(key) then return end
	AH.SetFavoriteItem(key, on)
	paint()
end

-- The stock favorite menu (AuctionHouseFavoriteContextMenu).
local function favoriteMenu(owner, key)
	local on = AH.IsFavoriteItem(key)
	W.ShowMenu(owner, { { text = on and (AUCTION_HOUSE_DROPDOWN_REMOVE_FAVORITE or "Remove favorite") or (AUCTION_HOUSE_DROPDOWN_SET_FAVORITE or "Set favorite"),
		disabled = not canFavorite(key), onClick = function() setFavorite(key, not on) end } },
		{ point = "TOPLEFT", relPoint = "BOTTOMLEFT", minWidth = 160 })
end

local function research()
	-- An item's auctions keep to the level range, as the stock QueryItem.
	if view then AH.SendSearchQuery(view.key, sorts("item:buy"), true, options().minLevel, options().maxLevel) end
end

local function open(key)
	local info = AH.GetItemKeyInfo(key)
	if not info then return end
	-- Where the browse list was, for Back.
	if not view then browseAt = f.Scroll:GetVerticalScroll() end
	view = { key = key, info = info, n = 1 }
	toTop()
	research()
	paint()
end

-- n of a commodity at its listed prices, cheapest first, leaving out the
-- player's own (AggregateSearchResultsByQuantity): how many, their total, and
-- the last listing they reach (the rows the stock list highlights).
local function aggregate(id, n)
	local got, total, upto = 0, 0, 0
	for i = 1, AH.GetNumCommoditySearchResults(id) do
		local r = AH.GetCommoditySearchResultInfo(id, i)
		if r then
			local take = math.min(r.quantity - (r.numOwnerItems or 0), n - got)
			got, total, upto = got + take, total + take * r.unitPrice, i
			if got >= n then break end
		end
	end
	return got, total, upto
end

local function lost(text)
	if quote then AH.CancelCommoditiesPurchase() end
	quote = nil
	ask({ title = "Not bought", text = text, action = "OK" })
end

-- Buy's click: the restricted StartCommoditiesPurchase, straight from it.
local function buyCommodity()
	local id = view.info.itemID
	local got, total = aggregate(id, view.n)
	if got == 0 then return end
	local unit = math.ceil(total / got)
	quote = { id = id, n = got, unit = unit, total = total, name = view.info.itemName }
	AH.StartCommoditiesPurchase(id, got, unit)
end

-- The client's quote (COMMODITY_PRICE_UPDATED): asked, as the stock buy
-- dialog shows it; its confirm is the dialog button's click.
local function quoted(unit, total)
	local q = quote
	if not q then return end
	if unit > q.unit * QUOTE_SLACK then return lost("The price went up too far since the search. Search again.") end
	local up = unit > q.unit and (" The price went up by %s."):format(coins(total - q.total)) or ""
	local title = ("Buy %d %s?"):format(q.n, q.name or "")
	ask({ title = title, action = "Buy",
		text = ("It costs %s (%s each).%s"):format(coins(total), coins(unit), up),
		onAccept = function()
			quote = nil
			AH.ConfirmCommoditiesPurchase(q.id, q.n)
		end,
		onCancel = function()
			quote = nil
			AH.CancelCommoditiesPurchase()
		end })
	-- The quote's countdown, as the stock buy dialog's: its last ten seconds
	-- in the title, and at none left the dialog closes (the quote dropped).
	local spec = asked
	f.psQuote:SetScript("OnUpdate", function(self)
		local rem = AH.GetQuoteDurationRemaining()
		if not (PolestarModal:IsShown() and PolestarModal.psSpec == spec) then
			self:SetScript("OnUpdate", nil)
		elseif rem <= 0 then
			self:SetScript("OnUpdate", nil)
			PolestarModal.Box.Cancel:Click()
		else
			PolestarModal.Box.Title:SetText(rem <= 10 and ("%s  %d"):format(title, rem) or title)
		end
	end)
end

-- The player's bids: the auctions bid on, kept per character as the stock
-- g_activeBidAuctionIDs (QueryBids asks for them by ID), and those outbid
-- this session (UpdateBidLists): one bid on that no longer shows the player
-- as its bidder.
local outbid = {}
local function bidList()
	PolestarUICharDB.auctionBids = PolestarUICharDB.auctionBids or {}
	return PolestarUICharDB.auctionBids
end

local function queryBids() AH.QueryBids(sorts("owned:bids"), bidList()) end

local function bidsUpdated()
	for _, id in ipairs(bidList()) do outbid[id] = true end
	local list, me = {}, ns.Clean(UnitGUID("player"))
	for i = 1, AH.GetNumBids() do
		local b = AH.GetBidInfo(i)
		if b then
			if #list < 100 then list[#list + 1] = b.auctionID end
			if b.bidder and b.bidder == me then outbid[b.auctionID] = nil end
		end
	end
	PolestarUICharDB.auctionBids = list
end

-- AuctionHouseFrameMixin:GetBidStatus: "mine", "outbid", "other" or nil.
local function bidStatus(r)
	if not r.bidder then return nil end
	if r.bidder == ns.Clean(UnitGUID("player")) then return "mine" end
	if outbid[r.auctionID] then return "outbid" end
	return "other"
end
local BID_TEXT = { mine = AUCTION_HOUSE_HIGHEST_BIDDER or "You are the highest bidder", outbid = AUCTION_HOUSE_OUTBID or "Outbid" }
local BID_COLOR = { mine = "success", outbid = "danger" }

-- The auction picked (an item's listing, a bid of the player's, one of the
-- player's own): a click picks it, as the stock lists' selection; the bid
-- field, Bid and Buyout over the list (or Cancel auction) act on it, each off
-- with its reason (AuctionHouseBuySystemMixin, AuctionHouseBidFrameMixin).
-- PlaceBid runs from our dialog button's click, as the stock BID_AUCTION and
-- BUYOUT_AUCTION dialogs confirm both.
local NO_MONEY = AUCTION_HOUSE_TOOLTIP_TITLE_NOT_ENOUGH_MONEY or ERR_NOT_ENOUGH_MONEY or "You don't have enough money."
local NOINFO = {}
local buyoutChosen, bidChosen, paintBidBar, cancelChosen, pickRow, litChosen, litUpto
do
local OWN = AUCTION_HOUSE_TOOLTIP_TITLE_OWN_AUCTION or "That auction is yours."
local TOO_LOW = AUCTION_HOUSE_BID_AMOUNT_IS_TOO_LOW or "Your bid is too low."
local function mineAuction(d) return d.containsOwnerItem or d.status ~= nil end
local function chosenName(d) return (AH.GetItemKeyInfo(d.itemKey or (view and view.key) or own) or NOINFO).itemName or "" end

local function buyout(r)
	if not r.buyoutAmount or r.buyoutAmount > GetMoney() then return UIErrorsFrame:AddExternalErrorMessage(NO_MONEY) end
	ask({ title = ("Buy out %s?"):format(chosenName(r)), text = ("It costs %s."):format(coins(r.buyoutAmount)), action = "Buy",
		onAccept = function() AH.PlaceBid(r.auctionID, r.buyoutAmount) end })
end
function buyoutChosen() if chosenData then buyout(chosenData) end end

-- Bid's click: at the buyout or over it buys out; under the least is refused.
function bidChosen()
	local r, amount = chosenData, bidAmount or 0
	if not r then return end
	if r.buyoutAmount and r.buyoutAmount > 0 and amount >= r.buyoutAmount then return buyout(r) end
	if amount < (r.minBid or 0) then return UIErrorsFrame:AddExternalErrorMessage(TOO_LOW) end
	ask({ title = ("Bid on %s?"):format(chosenName(r)), text = ("Your bid: %s."):format(coins(amount)), action = "Bid",
		onAccept = function() AH.PlaceBid(r.auctionID, amount) end })
end

-- The bid field, Bid and Buyout for the auction picked.
function paintBidBar()
	local b, r, money = f.psBidBar, chosen and chosenData, GetMoney()
	local least, buy, amount = r and r.minBid or 0, r and r.buyoutAmount or 0, bidAmount or 0
	local pick = "Pick an auction in the list first."
	local whyBid = not r and pick or mineAuction(r) and OWN or bidStatus(r) == "mine" and BID_TEXT.mine
		or least == 0 and "Buyout only: it takes no bids." or least > money and NO_MONEY
		or amount < least and TOO_LOW or amount > money and NO_MONEY or nil
	local whyBuy = not r and pick or mineAuction(r) and OWN or buy == 0 and "Bids only: it has no buyout." or buy > money and NO_MONEY or nil
	ns.SetEnabled(b.Bid, not whyBid, whyBid)
	ns.SetEnabled(b.Buyout, not whyBuy, whyBuy)
	b.Price:SetShown(buy > 0)
	if buy > 0 then ns.SetMoney(b.Price, buy, buy > money and "danger" or nil) end
end

-- Cancel auction (Auctions): one of the player's own, still up, that the client lets go.
local function cancel(o)
	if not o or o.status == Enum.AuctionStatus.Sold or not AH.CanCancelAuction(o.auctionID) then return end
	local cost = AH.GetCancelCost(o.auctionID) or 0
	ask({ title = "Cancel this auction?", action = "Cancel auction", danger = true,
		text = cost > 0 and ("Cancelling costs %s, and the deposit is not returned."):format(coins(cost)) or "The deposit is not returned.",
		onAccept = function() AH.CancelAuction(o.auctionID) end })
end
function cancelChosen() cancel(chosen and chosenData) end
local function whyNoCancel(r)
	if not r then return "Pick one of your auctions in the list first." end
	if not mineAuction(r) then return "That auction is not yours." end
	if r.status == Enum.AuctionStatus.Sold then return "It has sold: its money comes by mail." end
	if not AH.CanCancelAuction(r.auctionID) then return "The auction house will not cancel it." end
end

-- What acts on the auction picked, for it: the bid bar, Cancel auction.
function paintChosen()
	if f.psBidBar:IsShown() then paintBidBar() end
	local c = (tab == "auctions" or own) and f.footerButtons.right[1]
	if c and c:IsShown() then
		local why = whyNoCancel(chosen and chosenData)
		ns.SetEnabled(c, not why, why)
	end
end

-- A row clicked: picked (its highlight survives the rows' recycling: kept by auctionID).
function pickRow(r)
	local d = r.psData
	if not d or not d.auctionID then return end
	chosen, chosenData = d.auctionID, d
	-- The bid starts at the least one, as the stock bid frame's SetPrice.
	bidAmount = d.minBid or 0
	f.psBidBar.Input.Set(bidAmount)
	PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
	refill(true)
	paintChosen()
end
-- lit(): the row of the auction picked (its data kept fresh as it refills).
function litChosen(r)
	local d = r.psData
	if chosen and d and d.auctionID == chosen then
		chosenData = d
		return true
	end
	return false
end
-- The commodity rows the quantity chosen buys from (CommoditiesList's highlight).
function litUpto(_, i) return i <= list.upto end
end -- the auction picked

---------------------------------------------------------------------------
-- Rows as the stock lists' tables: a header of columns, the sortable ones a
-- click away (AuctionHouseTableHeaderStringMixin); each row the well and the
-- name (a line under it) in the fill column, then the page's columns, each
-- a text or a money line, laid out from the right.

-- A row's item link: its own, else the item key's sample (AuctionHouseUtil).
local function rowLink(r)
	local d, k = r.psData, r.psKey
	return d and d.itemLink or (k and AH.GetItemKeySampleLink(k))
end

local BAND_TIPS = { [0] = AUCTION_HOUSE_TOOLTIP_TIME_LEFT_SHORT or "Short (under 30 minutes)",
	AUCTION_HOUSE_TOOLTIP_TIME_LEFT_MEDIUM or "Medium (30 minutes to 2 hours)", AUCTION_HOUSE_TOOLTIP_TIME_LEFT_LONG or "Long (2 to 12 hours)",
	AUCTION_HOUSE_TOOLTIP_TIME_LEFT_VERY_LONG or "Very long (over 12 hours)" }

-- The stock row tooltip (AuctionHouseUtil.SetAuctionHouseTooltip): the item,
-- then for a listing its sellers, time left and the player's bid; for one of
-- the player's own, its high bidder or buyer (RequestOwnedAuctionBidderInfo).
local function enter(r)
	local k = r.psKey
	if not k then return end
	GameTooltip:SetOwner(r, "ANCHOR_RIGHT")
	local link = rowLink(r)
	if link then GameTooltip:SetHyperlink(link, nil, nil, true)
	else GameTooltip:SetItemKey(k.itemID, k.itemLevel, k.itemSuffix, AH.GetItemKeyRequiredLevel(k)) end
	local d = r.psData
	if d and d.owners then
		GameTooltip:AddLine(" ")
		local o = d.owners
		local names = {}
		for i, n in ipairs(o) do names[i] = n == "player" and (AUCTION_HOUSE_SELLER_YOU or "You") or n end
		if #o == 1 then
			GameTooltip:AddLine((AUCTION_HOUSE_TOOLTIP_SELLER_FORMAT or "Seller: %s"):format(names[1]), nil, nil, nil, true)
		elseif #o > 1 then
			local list = table.concat(names, PLAYER_LIST_DELIMITER or ", ")
			if (d.totalNumberOfOwners or #o) > #o then
				GameTooltip:AddLine((AUCTION_HOUSE_TOOLTIP_OVERFLOW_SELLERS_FORMAT or "Sellers: %s and %d more"):format(list, d.totalNumberOfOwners - #o), nil, nil, nil, true)
			else
				GameTooltip:AddLine((AUCTION_HOUSE_TOOLTIP_MULTIPLE_SELLERS_FORMAT or "Sellers: %s"):format(list), nil, nil, nil, true)
			end
		end
		if d.timeLeft then GameTooltip:AddLine((AUCTION_HOUSE_TOOLTIP_DURATION_FORMAT or "Time left: %s"):format(BAND_TIPS[d.timeLeft] or "")) end
	end
	local status = d and d.bidder ~= nil and d.auctionID and bidStatus(d)
	if status == "mine" or status == "outbid" then GameTooltip:AddLine(BID_TEXT[status]) end
	-- One of the player's own with a bid: the bidder, asked for when not known yet.
	if d and d.status ~= nil and d.bidder then
		if d.bidder == "" then d.bidder = AH.RequestOwnedAuctionBidderInfo(d.auctionID) or "" end
		if d.bidder ~= "" then
			local sold = d.status == Enum.AuctionStatus.Sold
			GameTooltip:AddLine(((sold and AUCTION_HOUSE_BUYER_FORMAT or AUCTION_HOUSE_HIGH_BIDDER_FORMAT) or (sold and "Buyer: %s" or "High bidder: %s")):format(d.bidder))
		end
	end
	if r.psHint then ns.TooltipHint(r.psHint) end
	GameTooltip:Show()
end

-- A modified click on a row: the stock rows' dress-up and chat link
-- (GenerateRowSelectedCallbackWithInspect). -> whether it was one.
local function modifiedRow(r)
	local link = rowLink(r)
	if not link then return false end
	if IsModifiedClick("DRESSUP") then
		DressUpLink(link)
		return true
	elseif IsModifiedClick("CHATLINK") then
		ChatFrameUtil.InsertLink(link)
		return true
	end
	return false
end

local MAX_COLS = 5
local itemLook = {} -- ns.PaintItem's argument, reused: no table per row

local function row(k)
	local r = rows[k]
	if r then return r end
	r = CreateFrame("Button", nil, f.Body)
	r:SetHeight(ROW_H)
	W.Hover(r)
	-- Picked: the selected wash, as the stock lists' selected row.
	r.Sel = W.Painter(W.Tex(r, "BACKGROUND"), function(t) t:SetVertexColor(Polestar.Theme.Wash("selected")) end)
	r.Sel:SetAllPoints(r)
	r.Sel:Hide()
	r.Well = ns.ItemWell(r, 36)
	r.Well:SetPoint("LEFT", r, "LEFT", 6, 0)
	r.Name = W.Text(r, "label", "text")
	r.Name:SetJustifyH("LEFT")
	r.Name:SetWordWrap(false)
	r.Line = W.Text(r, "small", "textDim")
	r.Line:SetPoint("TOPLEFT", r.Well, "RIGHT", 10, -3)
	r.Line:SetJustifyH("LEFT")
	r.Line:SetWordWrap(false)
	-- The browse list's favorite star (AuctionHouseTableCellFavoriteMixin).
	r.Fav = W.IconButton(r, "star", 24, nil, function(self)
		local k = self:GetParent().psKey
		setFavorite(k, not AH.IsFavoriteItem(k))
	end, 14)
	-- Off, it says why (ns.SetEnabled's tooltip); on, the row's.
	r.Fav:SetScript("OnEnter", function(self) if self:IsEnabled() then enter(self:GetParent()) end end)
	r.Fav:Hide()
	r.Cells = {}
	for i = 1, MAX_COLS do
		local c = { Text = W.Text(r, "label", "text"), Money = ns.Money(r) }
		c.Text:SetJustifyH("RIGHT")
		c.Text:Hide()
		c.Money:Hide()
		r.Cells[i] = c
	end
	r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	r:SetScript("OnClick", function(self, button)
		if IsModifiedClick() and modifiedRow(self) then return end
		if self.psClick then self.psClick(self, button) end
	end)
	r:SetScript("OnEnter", enter)
	r:SetScript("OnLeave", W.HideTooltip)
	rows[k] = r
	return r
end

-- The columns' right edges, right to left from the row's end, and where the
-- name column ends; kept on the column set until the body's width changes.
local function edges(cols)
	if cols.psW ~= f.BodyWidth then
		local out, x = cols.psRight or {}, f.BodyWidth - 10
		for i = #cols, 1, -1 do
			out[i] = x
			x = x - cols[i].w
		end
		cols.psRight, cols.psNameEnd, cols.psW = out, x - 12, f.BodyWidth
	end
	return cols.psRight, cols.psNameEnd
end

-- A pooled row laid out for a column set: anchored once, until the set or
-- the body's width changes.
local function layoutRow(r, cols)
	if r.psCols == cols and r.psW == f.BodyWidth then return end
	local right, nameEnd = edges(cols)
	r:SetWidth(f.BodyWidth)
	for i, c in ipairs(r.Cells) do
		c.Text:ClearAllPoints()
		c.Money:ClearAllPoints()
		if right[i] then
			c.Text:SetPoint("RIGHT", r, "LEFT", right[i], 0)
			c.Money:SetPoint("RIGHT", r, "LEFT", right[i], 0)
		end
	end
	r.Line:SetPoint("RIGHT", r, "LEFT", nameEnd, 0)
	r.Fav:ClearAllPoints()
	r.Fav:SetPoint("RIGHT", r, "LEFT", right[#cols], 0)
	r.psCols, r.psW, r.psNameEnd, r.psOne = cols, f.BodyWidth, nameEnd, nil
end

-- A row's item: the well, the name (`name`, else the item's), a line under
-- it (none: the name in the row's middle), dimmed or not; `fav` true or
-- false shows the favorite star (nil: none).
local favAvail, favMax
local function rowItem(r, key, info, name, line, dim, fav)
	r.psKey = key
	itemLook.icon, itemLook.quality, itemLook.desat = info.iconFileID, info.quality, dim
	ns.PaintItem(r.Well, itemLook)
	r.Name:SetText(name or info.itemName or "")
	local cr, cg, cb = ns.QualityRGB(info.quality)
	W.Uncolor(r.Name)
	if dim then W.Color(r.Name, "textMuted")
	elseif cr and info.quality ~= 1 then r.Name:SetTextColor(Polestar.Theme.Legible(cr, cg, cb))
	else W.Color(r.Name, "text") end
	line = line or ""
	r.Line:SetText(line)
	local one = line == ""
	if r.psOne ~= one then
		r.psOne = one
		r.Name:ClearAllPoints()
		if one then r.Name:SetPoint("LEFT", r.Well, "RIGHT", 10, 0) else r.Name:SetPoint("BOTTOMLEFT", r.Well, "RIGHT", 10, 2) end
		r.Name:SetPoint("RIGHT", r, "LEFT", r.psNameEnd, 0)
	end
	r.Fav:SetShown(fav ~= nil)
	if fav ~= nil then
		W.SetIconState(r.Fav, fav)
		ns.SetEnabled(r.Fav, favAvail and (fav or not favMax), not favAvail and "Favorites are not available now."
			or (AUCTION_HOUSE_FAVORITES_MAXED_TOOLTIP or "You have the most favorites allowed."))
	end
end

-- Cell i: a text, or a money line; each written only when it changed.
local function cellText(r, i, text, color)
	local c = r.Cells[i]
	c.Money:Hide()
	c.Text:Show()
	if c.psText ~= text then
		c.psText = text
		c.Text:SetText(text)
	end
	color = color or "text"
	if c.psColor ~= color then
		c.psColor = color
		W.Color(c.Text, color)
	end
end
local function cellMoney(r, i, copper, color)
	local c = r.Cells[i]
	c.Text:Hide()
	c.Money:Show()
	if c.psCopper ~= copper or c.psMoneyColor ~= color then
		c.psCopper, c.psMoneyColor = copper, color
		ns.SetMoney(c.Money, copper, color)
	end
end
-- A price the player cannot pay is red.
local function cellCost(r, i, copper) cellMoney(r, i, copper, copper > GetMoney() and "danger" or nil) end
-- Cells from i on: none.
local function cellsEnd(r, i)
	for k = i, MAX_COLS do
		r.Cells[k].Text:Hide()
		r.Cells[k].Money:Hide()
	end
end

-- The visible rows, from the list's data: the pool holds enough rows to fill
-- the view (and one more), each placed at its result's place in the scroll
-- child. A scroll within the same first row changes nothing.
function refill(force)
	if not f then return end
	if not list.fill then
		for _, r in ipairs(rows) do r:Hide() end
		return
	end
	local first = math.max(1, math.floor((f.Scroll:GetVerticalScroll() - list.top) / ROW_H) + 1)
	if not force and first == list.first then return end
	list.first = first
	favAvail, favMax = AH.FavoritesAreAvailable(), AH.HasMaxFavorites()
	local count = math.ceil(f.psListH / ROW_H) + 1
	for k = 1, count do
		local i = first + k - 1
		local r = i <= list.n and row(k) or rows[k]
		if r then
			if i <= list.n then
				layoutRow(r, list.cols)
				if r.psIndex ~= i or r.psTop ~= list.top then
					r.psIndex, r.psTop = i, list.top
					r:ClearAllPoints()
					r:SetPoint("TOPLEFT", f.Body, "TOPLEFT", f.psPad, -(list.top + (i - 1) * ROW_H))
				end
				local on = list.fill(r, i) ~= false
				r:SetShown(on)
				r.Sel:SetShown(on and list.lit ~= nil and list.lit(r, i))
			else
				r:Hide()
			end
		end
	end
	for k = count + 1, #rows do rows[k]:Hide() end
end

-- An item's info come in (ITEM_KEY_ITEM_INFO_RECEIVED, EXTRA_BROWSE_INFO_RECEIVED): its rows only.
local function refillItem(id)
	if not (f and f:IsShown() and list.fill) then return end
	favAvail, favMax = AH.FavoritesAreAvailable(), AH.HasMaxFavorites()
	for _, r in ipairs(rows) do
		if r:IsShown() and r.psKey and r.psKey.itemID == id then r:SetShown(list.fill(r, r.psIndex) ~= false) end
	end
end

local heads = {}
local function head(i)
	local h = heads[i]
	if h then return h end
	h = CreateFrame("Button", nil, f.psFixed)
	h:SetHeight(24)
	h.Text = W.Text(h, "small", "textDim")
	h.Arrow = W.Tex(h, "ARTWORK", "chevron-up", "accent")
	h.Arrow:SetSize(10, 10)
	h:SetScript("OnClick", function(self)
		sortBy(self.psCtx, self.psSort)
		PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
		toTop()
		self.psRequery()
		-- The arrow at once; the rows follow with the results.
		paintPage()
	end)
	heads[i] = h
	return h
end

-- The header row at `top`: the name column's label (`label`, sorting by
-- `sort`), then each column's, right-aligned over it. A sortable one's arrow
-- shows while it sorts first. Laid out again only when something in it
-- changed. -> the top of the rows under it.
local headKey, headUsed
local function header(top, label, sort, cols, ctx, requery)
	headUsed = true
	local first = ctx and sorts(ctx)[1]
	local key = ("%s:%s:%s:%s:%s:%s:%s"):format(tostring(cols), top, label, tostring(ctx), first and first.sortOrder or "",
		first and tostring(first.reverseSort) or "", f.BodyWidth)
	if key == headKey then return top + 28 end
	headKey = key
	local right = edges(cols)
	for i = 1, #cols + 1 do
		local c = cols[i - 1]
		local h = head(i)
		h:ClearAllPoints()
		h.Text:SetText((i == 1 and label or c and c.label) or "")
		h.Text:ClearAllPoints()
		h.Arrow:ClearAllPoints()
		h:SetWidth(math.ceil(h.Text:GetStringWidth()) + 14)
		if i == 1 then
			h:SetPoint("TOPLEFT", f.psFixed, "TOPLEFT", f.psPad + 6, -top)
			h.Text:SetPoint("LEFT", h, "LEFT", 0, 0)
			h.Arrow:SetPoint("LEFT", h.Text, "RIGHT", 4, 0)
		else
			h:SetPoint("TOPRIGHT", f.psFixed, "TOPLEFT", f.psPad + right[i - 1], -top)
			h.Text:SetPoint("RIGHT", h, "RIGHT", 0, 0)
			h.Arrow:SetPoint("RIGHT", h.Text, "LEFT", -4, 0)
		end
		local s = sort
		if i > 1 then s = c.sort end
		local sortable = ctx ~= nil and s ~= nil
		h:EnableMouse(sortable)
		h.psCtx, h.psSort, h.psRequery = ctx, s, requery
		local on = sortable and first ~= nil and first.sortOrder == s
		h.Arrow:SetShown(on)
		if on then h.Arrow:SetTexture(Polestar.Theme.Media(first.reverseSort and "chevron-down" or "chevron-up")) end
		W.Color(h.Text, on and "text" or "textDim")
		h:Show()
	end
	for i = #cols + 2, #heads do heads[i]:Hide() end
	return top + 28
end

local function count(n) return BreakUpLargeNumbers and BreakUpLargeNumbers(n) or tostring(n) end
-- "1 result", "3 results": a band subtitle's count.
local function many(n, one, more) return (n == 1 and one or more):format(count(n)) end

-- The time left: a band (AuctionHouseUtil.GetTimeLeftBandText, short in
-- red), or seconds as the stock TimeLeftFormatter writes them (one unit,
-- red under an hour). -> text, color
local function band(t) return BANDS[t] or "", t == 0 and "danger" or "textDim" end
local function left(sec, sold)
	local text
	if sec >= 86400 then text = ("%dd"):format(math.floor(sec / 86400))
	elseif sec >= 3600 then text = ("%dh"):format(math.floor(sec / 3600))
	else text = ("%dm"):format(math.ceil(sec / 60)) end
	return text, (sold or sec >= 3600) and "textDim" or "danger"
end
-- A row's time left: its seconds when known, else its band.
local function timeLeft(r, i, d, sold)
	if d.timeLeftSeconds then cellText(r, i, left(d.timeLeftSeconds, sold)) else cellText(r, i, band(d.timeLeft)) end
end

-- Each list's columns (the stock tables' layouts), made once: a row is
-- anchored again only when its list's set changes.
local COLS
local function makeCols()
	local S = Enum.AuctionHouseSortOrder
	local function c(label, w, sort) return { label = label, w = w, sort = sort } end
	local BID, BUYOUT, TL = AUCTION_HOUSE_HEADER_BID_PRICE or "Bid", AUCTION_HOUSE_HEADER_BUYOUT_PRICE or "Buyout", TIME_LEFT or "Time Left"
	COLS = {
		-- The stock commodity list: unit price and quantity, unsorted.
		commodity = { c(AUCTION_HOUSE_HEADER_UNIT_PRICE or "Unit Price", 170), c(AUCTION_HOUSE_BROWSE_HEADER_QUANTITY or "Quantity", 110) },
		-- The stock item list: current bid, buyout, quantity, time left.
		item = { c(AUCTION_HOUSE_HEADER_CURRENT_BID or "Current Bid", 150, S.Bid), c(BUYOUT, 150, S.Buyout), c("", 50), c(TL, 90) },
		sellItem = { c(BID, 150, S.Bid), c(BUYOUT, 150, S.Buyout), c("", 60) },
		ownItem = { c(BID, 150, S.Bid), c(BUYOUT, 150, S.Buyout), c("", 60), c(TL, 90) },
		-- The stock auctions list: name, bid, buyout, time left.
		owned = { c(BID, 150, S.Bid), c(BUYOUT, 150, S.Buyout), c(TL, 90, S.TimeRemaining) },
		bids = { c(BID, 150, S.Bid), c(BUYOUT, 150, S.Buyout), c(TL, 110) },
		browse = {},
	}
end
-- The browse columns: the one a category adds (required level, slots,
-- skill), as the stock layout, then how many, the price and the star.
local function browseCols(detail)
	local k = detail or ""
	if not COLS.browse[k] then
		local S, cols = Enum.AuctionHouseSortOrder, {}
		if detail then cols[#cols + 1] = { label = detail, sort = S.Level, w = 90 } end
		cols[#cols + 1] = { label = AUCTION_HOUSE_BROWSE_HEADER_QUANTITY or "Available", w = 90 }
		cols[#cols + 1] = { label = AUCTION_HOUSE_BROWSE_HEADER_PRICE or "Price", sort = S.Price, w = 170 }
		cols[#cols + 1] = { label = "", w = 34 }
		COLS.browse[k] = cols
	end
	return COLS.browse[k]
end

-- The name as the stock list shows it: an equipment's required level after
-- it, unless a column shows it (AuctionHouseUtil.GetItemDisplayTextFromItemKey).
local function displayName(key, info, hideLevel)
	local lvl = AH.GetItemKeyRequiredLevel(key) or 0
	if info.isEquipment and lvl > 0 and not hideLevel then
		return (AUCTION_HOUSE_EQUIPMENT_RESULT_FORMAT or "%s (%d)"):format(info.itemName or "", lvl)
	end
	return info.itemName
end

-- The sellers (AuctionHouseUtil.GetSellersString).
local function sellers(r)
	local o = r.owners or {}
	if #o == 1 then return r.containsOwnerItem and (AUCTION_HOUSE_SELLER_YOU or "You") or o[1] end
	if #o > 1 then return (AUCTION_HOUSE_NUM_SELLERS or "%d sellers"):format(r.totalNumberOfOwners or #o) end
	return ""
end

-- The footer, built again only when its key changes (a page, a button's
-- label or state); `build` returns its left and right specs.
local footKey
local function footer(key, build)
	if footKey == key then return end
	footKey = key
	ns.Footer(f, build())
end
local function noFooter() return {}, {} end

-- A bid cell: the bid in green when it is the player's, red once outbid
-- (SetBidsFrameBidTextColor); no bid yet: the least one, muted.
local function bidCell(r, i, d, status)
	local amount = d.bidAmount or d.minBid
	if amount then cellMoney(r, i, amount, BID_COLOR[status] or (d.bidAmount and "textDim" or "textMuted")) else cellText(r, i, "") end
end

-- Each page sets its title, footer and header and returns how many rows,
-- where they start, the text shown when there are none, how a row is
-- filled (fill(row, i), false: no such result) and its columns.
-- The WoW Token, a category of its own where the client shows it
-- (C_WowTokenUI.ShouldDisplayInAuctionHouse), as the stock token results:
-- the market price, and Buy (C_WowTokenPublic.BuyToken, from its click),
-- which the game's own token dialog confirms.
local token = {}
local function tokenShown() return C_WowTokenUI and C_WowTokenUI.ShouldDisplayInAuctionHouse() end
local function tokenPage()
	tab, view, searched, sel = "buy", nil, "token", {}
	token.disabled = not C_WowTokenPublic.GetCommerceSystemStatus()
	C_WowTokenPublic.UpdateMarketPrice()
	paint()
end
local function buyToken()
	C_WowTokenPublic.BuyToken()
	PlaySound(SOUNDKIT.IG_MAINMENU_OPEN)
end
local function tokenFooter() return {}, { { label = BUYOUT or "Buy", onClick = buyToken, opts = { primary = true } } } end
local function paintToken()
	local price = C_WowTokenPublic.GetCurrentMarketPrice()
	local line
	if token.disabled then line = TOKEN_AUCTIONS_UNAVAILABLE or "WoW Tokens are unavailable now."
	elseif not price then line = TOKEN_MARKET_PRICE_NOT_AVAILABLE or "The market price is not available."
	elseif token.noneUntil then line = TOKEN_NONE_FOR_SALE or "None for sale; try again in a minute."
	else line = ("Market price: %s"):format(coins(price)) end
	title(TOKEN_FILTER_LABEL or "WoW Token", line)
	local why = (token.disabled or token.noneUntil) and line or price and GetMoney() < price and (ERR_NOT_ENOUGH_MONEY or "You don't have enough money.") or nil
	footer(price and "token" or "none", price and tokenFooter or noFooter)
	if price then ns.SetEnabled(f.footerButtons.right[1], not why, why) end
	-- Under the price, what a token is for (TUTORIAL_TOKEN_ABOUT_TOKENS is only the stock help's title).
	return 0, 0, "Bought with gold, a WoW Token can be redeemed for game time."
end

-- TOKEN_BUY_RESULT, as the stock token results take it.
local function tokenBought(_, result)
	if result == LE_TOKEN_RESULT_ERROR_DISABLED then
		token.disabled = true
	elseif result == LE_TOKEN_RESULT_ERROR_NONE_FOR_SALE then
		-- None for sale: Buy waits a minute.
		token.noneUntil = GetTime() + 60
		C_Timer.After(60, function()
			token.noneUntil = nil
			if f:IsShown() then paintPage() end
		end)
		ask({ title = TOKEN_FILTER_LABEL or "WoW Token", text = TOKEN_NONE_FOR_SALE or "None for sale now.", action = "OK" })
	elseif result == LE_TOKEN_RESULT_ERROR_AUCTIONABLE_TOKEN_OWNED then
		ask({ title = TOKEN_FILTER_LABEL or "WoW Token", text = TOKEN_AUCTIONABLE_TOKEN_OWNED or "You already have a WoW Token to sell.", action = "OK" })
	elseif result == LE_TOKEN_RESULT_ERROR_TOO_MANY_TOKENS then
		UIErrorsFrame:AddExternalErrorMessage(SPELL_FAILED_TOO_MANY_OF_ITEM)
	elseif result == LE_TOKEN_RESULT_ERROR_TRIAL_RESTRICTED then
		UIErrorsFrame:AddExternalErrorMessage(ERR_RESTRICTED_ACCOUNT_TRIAL)
	elseif result == LE_TOKEN_RESULT_ERROR_NOT_ENOUGH_PURCHASED_GAME_TIME then
		UIErrorsFrame:AddExternalErrorMessage(ERR_NOT_ENOUGH_PURCHASED_GAME_TIME)
	elseif result ~= LE_TOKEN_RESULT_SUCCESS then
		UIErrorsFrame:AddExternalErrorMessage(ERR_AUCTION_DATABASE_ERROR)
	else
		system((ERR_AUCTION_WON_S or "You won an auction for %s"):format(C_Item.GetItemInfo(WOW_TOKEN_ITEM_ID or 122284) or ""))
		C_WowTokenPublic.UpdateTokenCount()
	end
	if f and f:IsShown() then paintPage() end
end

-- A browse row: a click opens its listings, a right-click the stock
-- favorite menu (AuctionHouseFavoritableLineTemplate).
local BROWSE_HINT = "Click to see its listings; right-click to set it as a favorite."
local function browseClick(r, button)
	if button == "RightButton" then return favoriteMenu(r, r.psKey) end
	open(r.psKey)
end
local function fillBrowse(r, i)
	local b = list.data[i]
	if not b then return false end
	local info = AH.GetItemKeyInfo(b.itemKey) or NOINFO
	local none, c = b.totalQuantity == 0, 1
	rowItem(r, b.itemKey, info, displayName(b.itemKey, info, list.detail ~= nil), b.containsOwnerItem and "Yours among them" or nil,
		none, AH.IsFavoriteItem(b.itemKey))
	if list.detail then
		-- Equipment shows its required level (AuctionHouseTableCellLevelMixin).
		local extra = AH.GetExtraBrowseInfo(b.itemKey)
		if info.isEquipment then extra = math.max(1, AH.GetItemKeyRequiredLevel(b.itemKey) or 0) end
		cellText(r, 1, extra and tostring(extra) or "")
		c = 2
	end
	cellText(r, c, count(b.totalQuantity), none and "textMuted" or nil)
	if none then cellText(r, c + 1, AUCTION_HOUSE_NONE_AVAILABLE or "None available", "textMuted") else cellCost(r, c + 1, b.minPrice) end
	cellsEnd(r, c + 2)
	r.psClick, r.psHint, r.psData = browseClick, BROWSE_HINT, nil
end

local function paintBrowse()
	local favs = searched == "fav"
	-- The results, read once per page paint (a scroll reads them from here).
	list.data = searched and not browseFailed and AH.GetBrowseResults() or NOINFO
	local n = #list.data
	-- None yet and more to come: the search is out (the stock list's ResultsPending).
	local pending = searched and not browseFailed and n == 0 and not AH.HasFullBrowseResults()
	title(favs and (FAVORITES or "Favorites") or picked() and picked().name or "Browse",
		searched and not browseFailed and not pending and many(n, "%s result", "%s results") or nil)
	footer("none", noFooter)
	list.detail = sel[1] and tree[sel[1]].detail
	local cols = browseCols(list.detail)
	local y = 0
	if searched then y = header(HEAD_Y, AUCTION_HOUSE_BROWSE_HEADER_NAME or "Name", Enum.AuctionHouseSortOrder.Name, cols, browseCtx(), favs and favorites or browse) end
	if browseFailed then return 0, y, ERR_AUCTION_DATABASE_ERROR or "The auction house could not search. Try again.", fillBrowse, cols end
	if pending then return 0, y, SEARCHING, fillBrowse, cols end
	return n, y, searched and "Nothing found." or (AUCTION_HOUSE_BROWSE_FAVORITES_TIP or "Tip: right-click an item to set it as a favorite."), fillBrowse, cols
end

-- Back to the browse results, where they were scrolled to.
local function back()
	view = nil
	toTop()
	paint()
	W.ScrollTo(f.Scroll, browseAt)
	refill()
	moreResults()
end

-- The stock refresh button: the listings asked for again.
local function refresh()
	if not AH.HasSearchResults(view.key) then return research() end
	if view.info.isCommodity then AH.RefreshCommoditySearchResults(view.info.itemID)
	else AH.RefreshItemSearchResults(view.key, options().minLevel, options().maxLevel) end
end

-- An item's listings: Back, Refresh, and its favorite as the stock item display's star.
local function viewFooter()
	local k, on = view.key, AH.IsFavoriteItem(view.key)
	return { { label = "Back", onClick = back }, { label = REFRESH or "Refresh", onClick = refresh, opts = { icon = "reload" } },
		canFavorite(k) and { label = on and (AUCTION_HOUSE_DROPDOWN_REMOVE_FAVORITE or "Remove favorite") or (AUCTION_HOUSE_DROPDOWN_SET_FAVORITE or "Set favorite"),
			onClick = function() setFavorite(k, not on) end, opts = { icon = "star" } } or nil }, {}
end
local function viewKey() return ("view:%s:%s:%s"):format(tostring(view.key), tostring(canFavorite(view.key)), tostring(AH.IsFavoriteItem(view.key))) end

-- A listing clicked: every unit up to its price, the player's own left out
-- (AggregateCommoditySearchResultsByMaxPrice).
local function pickPrice(row)
	local id, max, n = view.info.itemID, row.psData.unitPrice, 0
	for i = 1, AH.GetNumCommoditySearchResults(id) do
		local r = AH.GetCommoditySearchResultInfo(id, i)
		if not r or r.unitPrice > max then break end
		n = n + r.quantity - (r.numOwnerItems or 0)
	end
	view.n = math.max(1, n)
	paintPage()
end

local PICK_HINT = "Click to buy every one listed up to this price."
local function fillCommodity(r, i)
	local d = AH.GetCommoditySearchResultInfo(view.info.itemID, i)
	if not d then return false end
	local who = sellers(d)
	rowItem(r, view.key, view.info, nil, (d.numOwnerItems or 0) > 0 and ("%s (%d yours)"):format(who, d.numOwnerItems) or who)
	cellMoney(r, 1, d.unitPrice)
	cellText(r, 2, count(d.quantity))
	cellsEnd(r, 3)
	r.psClick, r.psHint, r.psData = pickPrice, PICK_HINT, d
end

-- The stock commodity buy frame over the list: how many, the unit price, the
-- total and Buy together (off, saying why, with none or over the player's money).
local function paintCommodity()
	local id = view.info.itemID
	local most = aggregate(id, math.huge)
	view.n = math.max(1, math.min(view.n, most))
	local got, total, upto = aggregate(id, view.n)
	list.upto = upto
	-- The stock refresh frame: how many are up, and the list asked for again.
	title(view.info.itemName, (AUCTION_HOUSE_QUANTITY_AVAILABLE_FORMAT or "%s available"):format(count(AH.GetCommoditySearchResultsQuantity(id))))
	footer(viewKey(), viewFooter)
	local strip = f.psBuy
	strip.Stepper.Paint()
	ns.SetMoney(strip.Total, total, total > GetMoney() and "danger" or nil)
	ns.SetMoney(strip.Unit, got > 0 and math.ceil(total / got) or 0)
	ns.SetEnabled(strip.Buy, got > 0 and total <= GetMoney(), got == 0 and "None to buy." or NO_MONEY)
	local y = header(HEAD_Y + STRIP_H, AUCTION_HOUSE_HEADER_ITEM or "Item", nil, COLS.commodity)
	local n = AH.GetNumCommoditySearchResults(id)
	return n, y, n == 0 and not AH.HasFullCommoditySearchResults(id) and SEARCHING or "None listed.", fillCommodity, COLS.commodity, litUpto
end

local BUY_HINT = "Click to pick it; bid or buy it out over the list."
local function fillItem(r, i)
	local d = AH.GetItemSearchResultInfo(view.key, i)
	if not d then return false end
	local mine, status = d.containsOwnerItem, bidStatus(d)
	local who = sellers(d)
	if not d.buyoutAmount then who = who ~= "" and who .. ", bid only" or "Bid only" end
	rowItem(r, view.key, view.info, nil, BID_TEXT[status] or who)
	bidCell(r, 1, d, status)
	if not d.buyoutAmount then cellText(r, 2, "") elseif mine then cellMoney(r, 2, d.buyoutAmount) else cellCost(r, 2, d.buyoutAmount) end
	cellText(r, 3, (d.quantity or 1) > 1 and count(d.quantity) or "")
	cellText(r, 4, band(d.timeLeft))
	cellsEnd(r, 5)
	r.psClick, r.psHint, r.psData = pickRow, not mine and BUY_HINT or nil, d
end

local function paintItem()
	title(view.info.itemName, (AUCTION_HOUSE_QUANTITY_AVAILABLE_FORMAT or "%s available"):format(count(AH.GetItemSearchResultsQuantity(view.key))))
	footer(viewKey(), viewFooter)
	bidBar = true
	local y = header(HEAD_Y + BAR_H, AUCTION_HOUSE_HEADER_ITEM or "Item", nil, COLS.item, "item:buy", research)
	local n = AH.GetNumItemSearchResults(view.key)
	return n, y, n == 0 and not AH.HasFullItemSearchResults(view.key) and SEARCHING or "None listed.", fillItem, COLS.item, litChosen
end

---------------------------------------------------------------------------
-- Sell: the item from the cursor, how many, the price, the duration.

-- What the window and its events call; the rest stays inside (a chunk has 200 locals at most).
local setItem, listed, confirmPost, buildSell, paintSell, multisell
local SELL_COL = 230
do
local SILVER = 100

-- The stock default (AuctionHouseSellFrameMixin:GetDefaultPrice): the
-- vendor price times the client's multiplier, up to the next silver.
local function defaultPrice(id)
	if not AH.ShouldAutoPopulatePrice() then return 0 end
	local vendor = select(11, C_Item.GetItemInfo(id))
	local k = Constants and Constants.AuctionConstants and Constants.AuctionConstants.DEFAULT_AUCTION_PRICE_MULTIPLIER or 1.5
	local p = vendor and vendor * k or SILVER
	p = p + (SILVER - p % SILVER)
	return math.max(math.floor(p), SILVER)
end

-- The duration the stock dropdown keeps (the auctionHouseDurationDropdown CVar).
local function duration() return tonumber(GetCVar("auctionHouseDurationDropdown")) or 2 end

function setItem(loc)
	if loc and not (loc:IsValid() and AH.IsSellItemValid(loc, true)) then return end
	-- A WoW Token sells only through the client's own token code
	-- (C_WowTokenUI.StartTokenSell takes no call from an addon's): the game's window.
	if loc and C_WowTokenPublic and C_WowTokenPublic.IsAuctionableWowToken(C_Item.GetItemID(loc)) then
		ask({ title = TOKEN_FILTER_LABEL or "WoW Token", action = "OK",
			text = "A WoW Token is sold from the game's own auction window: choose \"Use game window\" in this window's menu, then /reload." })
		return
	end
	if sell.multi then return end -- the stock disabled overlay while a multisell runs
	sell.loc, sell.n, sell.touched, pendingPost = loc, 1, false, nil
	sell.bid, sell.buyoutOnly = 0, true
	sell.from = nil
	if loc then
		sell.key = AH.GetItemKeyFromItem(loc)
		sell.commodity = AH.GetItemCommodityStatus(loc) == Enum.ItemCommodityStatus.Commodity
		-- The listings shown under the form, kept after a post (the stock
		-- refreshListWithPreviousItem); equipment's without its level and
		-- suffix, to compare alike (ConvertItemSellItemKey).
		local k = AH.GetItemKeyFromItem(loc)
		local info = AH.GetItemKeyInfo(k)
		if info and info.isEquipment then k.itemLevel, k.itemSuffix = 0, 0 end
		sell.listKey, sell.listCommodity = k, sell.commodity
		sell.price = defaultPrice(C_Item.GetItemID(loc))
		-- A commodity starts at the stack's count, an item at one.
		if sell.commodity then sell.n = math.max(1, math.min(C_Item.GetStackCount(loc) or 1, AH.GetAvailablePostCount(loc))) end
		f.psSell.Price.Set(sell.price)
		f.psSell.Bid.Set(0)
		toTop()
		AH.SendSellSearchQuery(sell.listKey, sorts(sell.commodity and "commodity:sell" or "item:sell"), true)
	else
		sell.price = 0
		f.psSell.Price.Set(0)
		f.psSell.Bid.Set(0)
	end
	paintPage()
	return true
end

local function take()
	local loc = C_Cursor.GetCursorItem()
	if loc and setItem(loc) then ClearCursor() end
end

-- The listing a price is taken from: an item's cheapest buyout at its own
-- item level (any level for an uncommon one), as the stock GetBestEntry; a
-- commodity's cheapest.
local function bestEntry()
	if sell.commodity then return AH.GetCommoditySearchResultInfo(sell.key.itemID, 1) end
	local lvl = C_Item.GetCurrentItemLevel(sell.loc)
	local any = C_Item.GetItemQuality(sell.loc) == 2
	local best
	for i = 1, AH.GetNumItemSearchResults(sell.listKey) do
		local r = AH.GetItemSearchResultInfo(sell.listKey, i)
		if r and (any or r.itemKey.itemLevel == lvl) then
			local a, b = r.buyoutAmount or math.huge, best and (best.buyoutAmount or math.huge) or math.huge
			if not best or a < b or (a == b and (r.bidAmount or math.huge) < (best.bidAmount or math.huge)) then best = r end
		end
	end
	return best
end

-- A listing taken (clicked, or the best one until the player types a
-- price): its buyout (and an item's bid, when a starting price shows), as
-- the stock sell frames' OnSearchResultSelected.
local function takePrice(r)
	sell.price = r.unitPrice or r.buyoutAmount or 0
	sell.from = sell.price
	f.psSell.Price.Set(sell.price)
	if not sell.commodity and not sell.buyoutOnly then
		sell.bid = r.bidAmount or 0
		f.psSell.Bid.Set(sell.bid)
	end
end

function listed(id)
	if tab ~= "sell" or not sell.loc or sell.touched or sell.key.itemID ~= id or not AH.ShouldAutoPopulatePrice() then return end
	local r = bestEntry()
	if r then takePrice(r) end
end

-- The bid and buyout an item goes up with: none for a zero (GetPrice).
local function prices()
	local bid = not sell.commodity and not sell.buyoutOnly and sell.bid > 0 and sell.bid or nil
	return bid, sell.price > 0 and sell.price or nil
end

local function deposit()
	if not sell.loc then return 0 end
	return sell.commodity and AH.CalculateCommodityDeposit(sell.key.itemID, duration(), sell.n)
		or AH.CalculateItemDeposit(sell.loc, duration(), sell.n) or 0
end

-- CanPostItem: why the post cannot go yet (nil: it can).
local function cannotPost()
	if not sell.loc or not sell.loc:IsValid() then return AUCTION_HOUSE_SELL_FRAME_ERROR_ITEM or "Choose an item to sell." end
	if sell.multi then return "" end
	if GetMoney() < deposit() then return AUCTION_HOUSE_SELL_FRAME_ERROR_DEPOSIT or "Not enough money for the deposit." end
	if sell.n < 1 then return AUCTION_HOUSE_SELL_FRAME_ERROR_QUANTITY or "Choose how many to sell." end
	if not AH.IsThrottledMessageSystemReady() then return ERR_GENERIC_THROTTLE or "The auction house is busy. Try again in a moment." end
	local bid, buy = prices()
	if not bid and not buy then return AUCTION_HOUSE_SELL_FRAME_ERROR_PRICE or "Set a price." end
	if bid and buy and buy <= bid then return AUCTION_HOUSE_SELL_FRAME_ERROR_BUYOUT or "The buyout must be more than the starting price." end
end

-- Post's click: the restricted PostCommodity/PostItem, straight from it. A
-- post the client wants confirmed waits for AUCTION_HOUSE_POST_WARNING.
local function post()
	local s = sell
	if cannotPost() then return end
	PlaySound(SOUNDKIT.LOOT_WINDOW_COIN_SOUND)
	local bid, buy = prices()
	local args = s.commodity and { s.loc, duration(), s.n, s.price } or { s.loc, duration(), s.n, bid, buy }
	args.commodity = s.commodity
	local fn = s.commodity and AH.PostCommodity or AH.PostItem
	-- Several items post one by one (the multisell events); one clears now.
	if fn(unpack(args, 1, 5)) then pendingPost = args elseif s.commodity or s.n == 1 then setItem(nil) end
end

function confirmPost()
	local p = pendingPost
	if not p then return end
	ask({ title = "Post this auction?", text = CONFIRM_AUCTION_POSTING_TEXT or "The auction house asks you to confirm this post.", action = "Post",
		onAccept = function()
			pendingPost = nil
			local fn = p.commodity and AH.ConfirmPostCommodity or AH.ConfirmPostItem
			fn(unpack(p, 1, 5))
			if p.commodity or p[3] == 1 then setItem(nil) end
		end,
		onCancel = function() pendingPost = nil end })
end

local function durationMenu(self)
	local items = {}
	for i, label in ipairs(DURATIONS) do
		items[i] = { text = label, checked = duration() == i, onClick = function()
			SetCVar("auctionHouseDurationDropdown", i)
			paintSellForm()
		end }
	end
	W.ShowMenu(self, items, { point = "TOPLEFT", relPoint = "BOTTOMLEFT", minWidth = 140, current = true })
end

-- The form over the listings, fixed as they scroll, in three columns: the
-- item, then how many and the Buyout only box; the price (and an item's
-- starting price); the duration, the deposit and the total.
local SELL_R1, SELL_R2 = 80, 136
function buildSell()
	local s = CreateFrame("Frame", nil, f.psFixed)
	s:SetPoint("TOPLEFT", f.psFixed, "TOPLEFT", 0, 0)
	s:SetPoint("TOPRIGHT", f.psFixed, "TOPRIGHT", 0, 0)
	s:SetHeight(1)
	local x, x2, x3 = f.psPad, f.psPad + SELL_COL, f.psPad + 2 * SELL_COL
	s.Well = ns.ItemWell(s, 56, "Button")
	s.Well:SetPoint("TOPLEFT", s, "TOPLEFT", x, -12)
	W.Hover(s.Well)
	s.Well:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	s.Well:SetScript("OnClick", function(_, button) if button == "RightButton" then setItem(nil) else take() end end)
	s.Well:SetScript("OnReceiveDrag", take)
	-- The item's tooltip, and how the well takes and gives back an item.
	s.Well:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		local link = sell.loc and sell.loc:IsValid() and C_Item.GetItemLink(sell.loc)
		if link then GameTooltip:SetHyperlink(link) else GameTooltip:SetText(AUCTION_HOUSE_SELL_FRAME_ERROR_ITEM or "Choose an item to sell.", 1, 1, 1) end
		ns.TooltipHint(link and "Right-click to clear it." or "Drop an item from your bags here, or right-click it in your bags.")
		GameTooltip:Show()
	end)
	s.Well:SetScript("OnLeave", W.HideTooltip)
	s.Name = W.Text(s, "label", "text")
	s.Name:SetPoint("BOTTOMLEFT", s.Well, "RIGHT", 12, 2)
	s.Line = W.Text(s, "small", "textDim")
	s.Line:SetPoint("TOPLEFT", s.Well, "RIGHT", 12, -4)
	for _, t in ipairs({ s.Name, s.Line }) do
		t:SetPoint("RIGHT", s, "LEFT", x3 - 16, 0)
		t:SetJustifyH("LEFT")
		t:SetWordWrap(false)
	end
	caption(s, AUCTION_HOUSE_DURATION_LABEL or "Duration", x3, 12)
	s.Duration = W.Button(s, DURATIONS[2], durationMenu, { width = 120 })
	s.Duration:SetPoint("TOPLEFT", s, "TOPLEFT", x3, -30)
	local y = SELL_R1
	s.QuantityCaption = caption(s, AUCTION_HOUSE_QUANTITY_LABEL or "Quantity", x, y)
	s.Stepper = ns.Stepper(s, { get = function() return sell.n end, set = function(n) sell.n = n; sellState() end,
		max = function() return sell.loc and AH.GetAvailablePostCount(sell.loc) or 1 end, digits = 8 })
	s.Stepper:SetPoint("TOPLEFT", s, "TOPLEFT", x, -(y + 18))
	s.PriceCaption = caption(s, "", x2, y)
	s.Price = ns.MoneyInput(s, function(c)
		sell.price, sell.touched = c, true
		sellState()
	end)
	caption(s, AUCTION_HOUSE_DEPOSIT_LABEL or "Deposit", x3, y)
	s.Deposit = ns.Money(s)
	s.Deposit:SetPoint("TOPLEFT", s, "TOPLEFT", x3, -(y + 18 + 7))
	y = SELL_R2
	-- An item's starting price, while Buyout only is off (the stock secondary price).
	s.BidCaption = caption(s, AUCTION_HOUSE_STARTING_PRICE_LABEL or "Starting price", x2, y)
	s.Bid = ns.MoneyInput(s, function(c)
		sell.bid = c
		sellState()
	end)
	caption(s, AUCTION_HOUSE_TOTAL_PRICE_LABEL or "Total", x3, y)
	s.Total = ns.Money(s)
	s.Total:SetPoint("TOPLEFT", s, "TOPLEFT", x3, -(y + 18 + 7))
	-- The stock Buyout only checkbox: on, the price is a buyout; off, a
	-- starting price and an optional buyout.
	local bo = CreateFrame("Button", nil, s)
	bo:SetSize(160, 18)
	local function toggle()
		sell.buyoutOnly = not sell.buyoutOnly
		sell.bid = 0
		s.Bid.Set(0)
		PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
		paintSellForm()
	end
	bo.Box = W.Checkbox(bo, toggle)
	bo.Box:SetPoint("LEFT", bo, "LEFT", 0, 0)
	bo.Label = W.Text(bo, "label", "textDim")
	bo.Label:SetPoint("LEFT", bo.Box, "RIGHT", 8, 0)
	bo.Label:SetText(AUCTION_HOUSE_BUYOUT_MODE_CHECK_BOX or "Buyout only")
	bo:SetScript("OnClick", toggle)
	bo:SetScript("OnEnter", function(self)
		W.Tooltip(self, "ANCHOR_RIGHT", AUCTION_HOUSE_BUYOUT_MODE_CHECK_BOX or "Buyout only",
			{ AUCTION_HOUSE_BUYOUT_MODE_TOOLTIP or "Uncheck to set a starting price for bids as well." })
	end)
	bo:SetScript("OnLeave", W.HideTooltip)
	bo:SetPoint("TOPLEFT", s, "TOPLEFT", x, -(y + 18 + 5))
	s.BuyoutOnly = bo
	-- Why Post cannot go yet (the stock Post button's tooltip), or the multisell's progress.
	y = y + 18 + 28 + 8
	s.Reason = W.Text(s, "small", "danger")
	s.Reason:SetPoint("TOPLEFT", s, "TOPLEFT", x, -y)
	s.Reason:SetPoint("RIGHT", s, "RIGHT", -f.psPad, 0)
	s.Reason:SetJustifyH("LEFT")
	s.psHeight = y + 16 + 8
	return s
end

-- The listings while posting, as the stock commodity and item sell lists:
-- a click takes a listing's price.
local function sellRequery()
	if sell.listKey then AH.SendSellSearchQuery(sell.listKey, sorts(sell.listCommodity and "commodity:sell" or "item:sell"), true) end
end
local function pickListing(row)
	if not sell.loc then return end
	sell.touched = true
	takePrice(row.psData)
	sellState()
end
local TAKE_HINT = "Click to take its price."
local function fillSellCommodity(r, i)
	local k = sell.listKey
	local d = AH.GetCommoditySearchResultInfo(k.itemID, i)
	if not d then return false end
	rowItem(r, k, AH.GetItemKeyInfo(k) or NOINFO, nil, sellers(d))
	cellMoney(r, 1, d.unitPrice)
	cellText(r, 2, count(d.quantity))
	cellsEnd(r, 3)
	r.psClick, r.psHint, r.psData = pickListing, sell.loc and TAKE_HINT or nil, d
end
local function fillSellItem(r, i)
	local k = sell.listKey
	local d = AH.GetItemSearchResultInfo(k, i)
	if not d then return false end
	local key = d.itemKey or k
	rowItem(r, key, AH.GetItemKeyInfo(key) or NOINFO, nil, sellers(d))
	if d.bidAmount then cellMoney(r, 1, d.bidAmount, "textDim") else cellText(r, 1, "") end
	if d.buyoutAmount then cellMoney(r, 2, d.buyoutAmount) else cellText(r, 2, "") end
	cellText(r, 3, (d.quantity or 1) > 1 and count(d.quantity) or "")
	cellsEnd(r, 4)
	r.psClick, r.psHint, r.psData = pickListing, sell.loc and TAKE_HINT or nil, d
end
local function paintSellList(top)
	local k = sell.listKey
	if not k then return 0, top, nil end
	local none = AUCTION_HOUSE_NONE_AVAILABLE or "None listed."
	local item = AUCTION_HOUSE_HEADER_ITEM or "Item"
	if sell.listCommodity then
		return AH.GetNumCommoditySearchResults(k.itemID), header(top, item, nil, COLS.commodity), none, fillSellCommodity, COLS.commodity
	end
	return AH.GetNumItemSearchResults(k), header(top, item, nil, COLS.sellItem, "item:sell", sellRequery), none, fillSellItem, COLS.sellItem
end

-- What the quantity, price and duration change: the deposit, the total, why
-- Post cannot go yet, and Post (a keystroke repaints only these).
function sellState()
	if not (f and f:IsShown() and tab == "sell") then return end
	local s, loc = f.psSell, sell.loc
	local bid, buy = prices()
	-- A buyout at or under the starting price is red (the stock PriceError).
	W.Color(s.PriceCaption, bid and buy and buy <= bid and "danger" or "textDim")
	local d = deposit()
	ns.SetMoney(s.Deposit, d, d > GetMoney() and "danger" or nil)
	ns.SetMoney(s.Total, loc and sell.n * (buy or bid or 0) or 0)
	local why = cannotPost()
	-- A price a silver under a listing's: the stock undercut tip.
	local tip = not why and sell.from and sell.price == sell.from - SILVER and (AUCTION_HOUSE_UNDERCUT_TUTORIAL or "Undercutting by a silver is enough.")
	s.Reason:SetText(sell.multi and (AUCTION_CREATING or "Creating auction %d of %d"):format(sell.multi[1], sell.multi[2]) or loc and (why or tip) or "")
	W.Color(s.Reason, (sell.multi or tip) and "textDim" or "danger")
	local p = f.footerButtons.right[1]
	if loc and p then ns.SetEnabled(p, not why, why ~= "" and why or nil) end
end

-- The form: the item, the fields it shows and where.
function paintSellForm()
	local s, loc = f.psSell, sell.loc
	local info = loc and AH.GetItemKeyInfo(sell.key) or NOINFO
	if loc then itemLook.icon, itemLook.quality, itemLook.desat = info.iconFileID, info.quality, nil end
	ns.PaintItem(s.Well, loc and itemLook)
	s.Name:SetText(loc and info.itemName or "No item")
	s.Line:SetText(not loc and "Drop an item from your bags here, or right-click it in your bags." or sell.commodity and "Sold by the unit; buyers take any amount."
		or "Each one is posted as its own auction.")
	local item = loc and not sell.commodity
	s.PriceCaption:SetText(sell.commodity and (AUCTION_HOUSE_UNIT_PRICE_LABEL or "Unit price")
		or (item and not sell.buyoutOnly) and (AUCTION_HOUSE_BUYOUT_OPTIONAL_LABEL or "Buyout (optional)") or (AUCTION_HOUSE_BUYOUT_LABEL or "Buyout"))
	-- Quantity only when more than one could go (as the stock QuantityInput).
	local many = loc and AH.GetAvailablePostCount(loc) > 1
	s.QuantityCaption:SetShown(many)
	s.Stepper:SetShown(many)
	s.Stepper.Paint()
	s.BuyoutOnly:SetShown(item and true or false)
	s.BuyoutOnly.Box:SetChecked(sell.buyoutOnly)
	-- The starting price over the buyout, as the stock layout (layoutIndex 25, 30).
	local two = item and not sell.buyoutOnly
	s.BidCaption:SetShown(two)
	s.Bid:SetShown(two)
	local x2, y0, y1 = f.psPad + SELL_COL, SELL_R1, SELL_R2
	for _, t in ipairs({ { s.BidCaption, s.Bid, y0 }, { s.PriceCaption, s.Price, two and y1 or y0 } }) do
		t[1]:SetPoint("TOPLEFT", s, "TOPLEFT", x2, -t[3])
		t[2]:SetPoint("TOPLEFT", s, "TOPLEFT", x2, -(t[3] + 18))
	end
	W.SetButtonText(s.Duration, DURATIONS[duration()])
	sellState()
end

local function clearSell() setItem(nil) end
function paintSell()
	local loc = sell.loc
	title("Sell", loc and ("%s in your bags"):format(count(AH.GetAvailablePostCount(loc))) or "No item chosen")
	footer(("sell:%s:%s"):format(tostring(loc ~= nil), tostring(sell.multi ~= nil)), function()
		return { loc and not sell.multi and { label = "Clear", onClick = clearSell } or nil },
			{ loc and { label = "Post", onClick = post, opts = { primary = true } } or nil }
	end)
	paintSellForm()
	return paintSellList(f.psSell.psHeight)
end

-- Several of an item post one by one (AUCTION_MULTISELL_*): their progress
-- shows under the form, which takes no other item until they are done.
function multisell(e, done, total)
	if e == "AUCTION_MULTISELL_START" then
		sell.multi = { 0, done }
	elseif e == "AUCTION_MULTISELL_UPDATE" then
		sell.multi = { done, total }
		if done == total then
			sell.multi = nil
			setItem(nil)
		end
	else
		sell.multi = nil
		setItem(nil)
	end
	if f and f:IsShown() then paintPage() end
end
end -- Sell

---------------------------------------------------------------------------
-- Auctions: the player's own; a click picks one, Cancel auction cancels it.

local function queryOwned() AH.QueryOwnedAuctions(sorts("owned:auctions")) end
local CANCEL = AUCTION_HOUSE_CANCEL_AUCTION_BUTTON or "Cancel auction"
local function ownedFooter()
	return { { label = REFRESH or "Refresh", onClick = queryOwned, opts = { icon = "reload" } } }, { { label = CANCEL, onClick = cancelChosen } }
end
local CANCEL_HINT = "Click to pick it; Cancel auction is below."
local function fillOwned(r, i)
	local o = AH.GetOwnedAuctionInfo(i)
	if not o then return false end
	local sold = o.status == Enum.AuctionStatus.Sold
	rowItem(r, o.itemKey, AH.GetItemKeyInfo(o.itemKey) or NOINFO, nil, ("\195\151%d"):format(o.quantity), sold)
	-- A bid shows green once someone bid; a sold one's money is on its way.
	if sold then cellText(r, 1, AUCTION_HOUSE_INCOMING_AMOUNT or "Incoming", "textDim")
	elseif o.bidAmount then cellMoney(r, 1, o.bidAmount, o.bidder and "success" or "textDim")
	else cellText(r, 1, "") end
	if o.buyoutAmount then cellMoney(r, 2, o.buyoutAmount, sold and "textDim" or nil) else cellText(r, 2, "") end
	if o.timeLeftSeconds then cellText(r, 3, left(o.timeLeftSeconds, sold))
	elseif sold then cellText(r, 3, "Sold", "textDim")
	else cellText(r, 3, band(o.timeLeft)) end
	cellsEnd(r, 4)
	r.psClick, r.psHint, r.psData = pickRow, sold and "Its money comes by mail." or CANCEL_HINT, o
end

local function paintOwned()
	local n, sold = AH.GetNumOwnedAuctions(), 0
	for i = 1, n do
		local o = AH.GetOwnedAuctionInfo(i)
		if o and o.status == Enum.AuctionStatus.Sold then sold = sold + 1 end
	end
	title("Your auctions", many(n, "%s auction", "%s auctions") .. (sold > 0 and (" \194\183 %d sold"):format(sold) or ""))
	-- The stock list's refresh and cancel buttons.
	footer("owned", ownedFooter)
	local y = header(HEAD_Y, AUCTION_HOUSE_HEADER_ITEM or "Item", Enum.AuctionHouseSortOrder.Name, COLS.owned, "owned:auctions", queryOwned)
	return n, y, "You have no auctions.", fillOwned, COLS.owned, litChosen
end

-- One item of the player's auctions or bids, picked in the sidebar (the
-- stock summary list): all its listings (SendSearchQuery, the player's own
-- kept apart), the player's to cancel, the others to bid on or buy as on Buy.
local function ownCtx(info) return info.isCommodity and "commodity:auctions" or (tab == "bids" and "item:bids" or "item:auctions") end
local function queryOwn()
	local info = own and AH.GetItemKeyInfo(own)
	if info then AH.SendSearchQuery(own, sorts(ownCtx(info)), true) end
end
local function ownFooter()
	return { { label = REFRESH or "Refresh", onClick = queryOwn, opts = { icon = "reload" } } }, { { label = CANCEL, onClick = cancelChosen } }
end

local function fillOwnCommodity(r, i)
	local d = AH.GetCommoditySearchResultInfo(own.itemID, i)
	if not d then return false end
	local mine = d.containsOwnerItem
	rowItem(r, own, AH.GetItemKeyInfo(own) or NOINFO, nil, sellers(d))
	cellMoney(r, 1, d.unitPrice, not mine and "textDim" or nil)
	cellText(r, 2, count(d.quantity))
	cellsEnd(r, 3)
	r.psClick, r.psHint, r.psData = mine and pickRow or nil, mine and CANCEL_HINT or nil, d
end
local function fillOwnItem(r, i)
	local d = AH.GetItemSearchResultInfo(own, i)
	if not d then return false end
	local mine, status = d.containsOwnerItem, bidStatus(d)
	local key = d.itemKey or own
	rowItem(r, key, AH.GetItemKeyInfo(key) or NOINFO, nil, BID_TEXT[status] or sellers(d))
	bidCell(r, 1, d, status)
	if d.buyoutAmount then cellMoney(r, 2, d.buyoutAmount) else cellText(r, 2, "") end
	cellText(r, 3, (d.quantity or 1) > 1 and count(d.quantity) or "")
	timeLeft(r, 4, d)
	cellsEnd(r, 5)
	r.psClick, r.psHint, r.psData = pickRow, mine and CANCEL_HINT or BUY_HINT, d
end

local function paintOwnItem()
	local info = AH.GetItemKeyInfo(own) or NOINFO
	local listed = info.isCommodity and AH.GetNumCommoditySearchResults(own.itemID) or AH.GetNumItemSearchResults(own)
	title(displayName(own, info) or "", many(listed, "%s listing", "%s listings"))
	footer("own", ownFooter)
	local item = AUCTION_HOUSE_HEADER_ITEM or "Item"
	if info.isCommodity then
		local pending = listed == 0 and not AH.HasFullCommoditySearchResults(own.itemID)
		return listed, header(HEAD_Y, item, nil, COLS.commodity), pending and SEARCHING or "None listed.", fillOwnCommodity, COLS.commodity, litChosen
	end
	bidBar = true
	local pending = listed == 0 and not AH.HasFullItemSearchResults(own)
	return listed, header(HEAD_Y + BAR_H, item, nil, COLS.ownItem, ownCtx(info), queryOwn), pending and SEARCHING or "None listed.", fillOwnItem, COLS.ownItem, litChosen
end

-- Bids: the auctions the player bid on (QueryBids), as the stock Bids tab.
local function bidsFooter() return { { label = REFRESH or "Refresh", onClick = queryBids, opts = { icon = "reload" } } }, {} end
local function fillBid(r, i)
	local b = AH.GetBidInfo(i)
	if not b then return false end
	local status = bidStatus(b)
	rowItem(r, b.itemKey, AH.GetItemKeyInfo(b.itemKey) or NOINFO, nil, BID_TEXT[status])
	if b.bidAmount then cellMoney(r, 1, b.bidAmount, BID_COLOR[status] or "textDim") else cellText(r, 1, "") end
	if b.buyoutAmount then cellCost(r, 2, b.buyoutAmount) else cellText(r, 2, "") end
	cellText(r, 3, band(b.timeLeft))
	cellsEnd(r, 4)
	r.psClick, r.psHint, r.psData = pickRow, BUY_HINT, b
end

local function paintBids()
	local n, lost = AH.GetNumBids(), 0
	for i = 1, n do
		local b = AH.GetBidInfo(i)
		if b and bidStatus(b) == "outbid" then lost = lost + 1 end
	end
	title(AUCTION_HOUSE_BIDS_SUB_TAB or "Bids", many(n, "%s bid", "%s bids") .. (lost > 0 and (" \194\183 %d outbid"):format(lost) or ""))
	footer("bids", bidsFooter)
	bidBar = true
	local y = header(HEAD_Y + BAR_H, AUCTION_HOUSE_HEADER_ITEM or "Item", Enum.AuctionHouseSortOrder.Name, COLS.bids, "owned:bids", queryBids)
	return n, y, "You have no bids.", fillBid, COLS.bids, litChosen
end

---------------------------------------------------------------------------
-- The window.

local TABS = { { key = "buy", label = "Buy" }, { key = "sell", label = "Sell" }, { key = "auctions", label = "Auctions" },
	{ key = "bids", label = AUCTION_HOUSE_BIDS_SUB_TAB or "Bids" } }

local function selectTab(k)
	-- Buy shows the browse results (the stock Buy tab), where they were.
	if k == "buy" and view then
		tab, own = k, nil
		return back()
	end
	tab, own = k, nil
	toTop()
	if k == "auctions" then AH.QueryOwnedAuctions(sorts("owned:auctions")) end
	if k == "bids" then queryBids() end
	paint()
end

-- The category list (the sidebar's rows, W.ShellNav) from this far down the column.
local NAV_TOP = 12

-- The search box takes the tab row's room left of the Search and filter
-- buttons and the money, 200 at most (ns.TopNav's width counts the filter only).
local function fitSearch()
	local room = f.BodyWidth + f.psPad - (f.psTabsRight or 0) - 12 - 72 - 14 - money:GetWidth()
	f.Search:SetWidth(math.max(120, math.min(200, room)))
end

local function build()
	-- The compact grid. The sidebar stays as the category column (content,
	-- as Crafting's recipe list), its lockup gone; the pages are top tabs,
	-- the money, search box, filters and Search button on the tab row.
	f = ns.Shell(NAME, { width = 880, height = 600, sidebar = 200, searchPlaceholder = "Search" })
	ns.Dock(f)
	ns.WindowMenu(f, "auction")
	-- Reparented, not hidden: the shell re-shows its version line on every show.
	local parked = CreateFrame("Frame", nil, f)
	parked:Hide()
	for _, r in ipairs({ f.Emblem, f.Emblem.Glow, f.Emblem.Hot, f.Wordmark, f.Tagline, f.Status, f.Stage }) do r:SetParent(parked) end
	f.NavScroll:ClearAllPoints()
	f.NavScroll:SetPoint("TOPLEFT", f.Sidebar, "TOPLEFT", 0, -NAV_TOP)
	f.NavScroll:SetPoint("BOTTOMRIGHT", f.Sidebar, "BOTTOMRIGHT", -1, 0)
	-- Enter searches: each query counts against the client's throttle, so not per keystroke.
	f.Search:HookScript("OnEnterPressed", browse)
	-- A scroll refills the pooled rows (only when the first one shown changes).
	f.Scroll:HookScript("OnVerticalScroll", function()
		refill()
		moreResults()
	end)
	-- The stock search bar: the search box always shown, the filter dropdown
	-- (lit while an option is set) and the Search button at the tab row's end.
	f.psFilter = W.IconButton(f.TabRow, "sliders", 30, "Filters", function(self) filterMenu(self) end, 14)
	ns.FilterLook(f.psFilter)
	f.psFilter.psTip = "Filters"
	f.psSearchGo = W.IconButton(f.TabRow, "search", 30, AUCTION_HOUSE_SEARCH_BUTTON or "Search", function()
		PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
		browse()
	end, 14)
	Polestar.Theme.Skin(f.psSearchGo, "editbox")
	money = ns.Money(f.TabRow)
	f.psMoney = money
	-- ns.TopNav drops a shown sidebar (ns.Plain) on its first call: this one keeps it.
	f.Sidebar:Hide()
	ns.TopNav(f, TABS, tab, selectTab)
	f.Sidebar:Show()
	ns.Compact(f)
	f.psSearchGo:SetPoint("RIGHT", f.TabRow, "RIGHT", -f.psPad, 0)
	f.psFilter:ClearAllPoints()
	f.psFilter:SetPoint("RIGHT", f.psSearchGo, "LEFT", -6, 0)
	f.Search:ClearAllPoints()
	f.Search:SetPoint("RIGHT", f.psFilter, "LEFT", -6, 0)
	money:SetPoint("RIGHT", f.Search, "LEFT", -14, 0)
	f.psEmpty = W.Text(f.Body, "default", "textDim")
	f.psListH = f.psViewH
	-- What stays over the list as it scrolls (the shell's preview slot): the
	-- header row, the commodity panel or the bid bar, the Sell form.
	f.psFixed = CreateFrame("Frame", nil, W.ShellPreviewSlot(f))
	-- The stock commodity buy frame: how many, the unit price, the total and Buy.
	local strip = CreateFrame("Frame", nil, f.psFixed)
	strip:SetPoint("TOPLEFT", f.psFixed, "TOPLEFT", f.psPad, -HEAD_Y)
	strip:SetPoint("TOPRIGHT", f.psFixed, "TOPRIGHT", -f.psPad, -HEAD_Y)
	strip:SetHeight(STRIP_H - 8)
	strip.Stepper = ns.Stepper(strip, { get = function() return view.n end, set = function(n) view.n = n; paintPage() end,
		max = function() return math.max(1, aggregate(view.info.itemID, math.huge)) end, digits = 8 })
	strip.Stepper:SetPoint("TOPLEFT", strip, "TOPLEFT", 0, 0)
	strip.Buy = W.Button(strip, BUY or "Buy", buyCommodity, { primary = true, width = 100 })
	strip.Buy:SetPoint("TOPRIGHT", strip, "TOPRIGHT", 0, 0)
	local u = W.Text(strip, "small", "textDim")
	u:SetPoint("TOPLEFT", strip, "TOPLEFT", 0, -38)
	u:SetText(AUCTION_HOUSE_UNIT_PRICE_LABEL or "Unit price")
	strip.Unit = ns.Money(strip)
	strip.Unit:SetPoint("LEFT", u, "RIGHT", 10, 0)
	local t = W.Text(strip, "small", "textDim")
	t:SetPoint("TOPLEFT", strip, "TOPLEFT", SELL_COL, -38)
	t:SetText(AUCTION_HOUSE_TOTAL_PRICE_LABEL or "Total")
	strip.Total = ns.Money(strip)
	strip.Total:SetPoint("LEFT", t, "RIGHT", 10, 0)
	f.psBuy = strip
	-- The stock bid and buyout frames: the bid (from the least one), Bid; the buyout, Buyout.
	local bar = CreateFrame("Frame", nil, f.psFixed)
	bar:SetPoint("TOPLEFT", f.psFixed, "TOPLEFT", f.psPad, -HEAD_Y)
	bar:SetPoint("TOPRIGHT", f.psFixed, "TOPRIGHT", -f.psPad, -HEAD_Y)
	bar:SetHeight(28)
	local bt = W.Text(bar, "small", "textDim")
	bt:SetPoint("LEFT", bar, "LEFT", 0, 0)
	bt:SetText(AUCTION_HOUSE_BID_LABEL or "Your bid")
	bar.Input = ns.MoneyInput(bar, function(c)
		bidAmount = c
		paintBidBar()
	end)
	bar.Input:SetPoint("LEFT", bt, "RIGHT", 10, 0)
	bar.Bid = W.Button(bar, AUCTION_HOUSE_BID_BUTTON or "Bid", bidChosen, { width = 80 })
	bar.Bid:SetPoint("LEFT", bar.Input, "RIGHT", 12, 0)
	bar.Buyout = W.Button(bar, AUCTION_HOUSE_BUYOUT_BUTTON or "Buyout", buyoutChosen, { primary = true, width = 100 })
	bar.Buyout:SetPoint("RIGHT", bar, "RIGHT", 0, 0)
	bar.Price = ns.Money(bar)
	bar.Price:SetPoint("RIGHT", bar.Buyout, "LEFT", -10, 0)
	bar:Hide()
	f.psBidBar = bar
	f.psQuote = CreateFrame("Frame", nil, f)
	f.psSell = buildSell()
	f:HookScript("OnShow", function() PlaySound(SOUNDKIT.AUCTION_WINDOW_OPEN) end)
	-- As the stock hide: a pending quote or post dropped, the browse reset, our dialogs gone.
	f:HookScript("OnHide", function()
		ns.CloseModal(asked)
		if W.MenuShown(f.psFilter) then W.HideMenu() end
		if quote then AH.CancelCommoditiesPurchase() end
		-- A multisell still running stops (the stock item sell frame's OnHide).
		if sell.multi then
			AH.CancelSell()
			sell.multi = nil
		end
		quote, pendingPost, view, searched, sel, sell.loc, sell.listKey, own, chosen, chosenData = nil, nil, nil, false, {}, nil, nil, nil, nil, nil
		f.Search:SetText("")
		PlaySound(SOUNDKIT.AUCTION_WINDOW_CLOSE)
	end)
	Polestar.CloseOnEscape(NAME)
end

-- The sidebar: All, the top categories, and under the one picked its
-- subcategories (and under the subcategory picked, its own), indented, as the
-- stock list opens them. A click on the one picked closes it again.
local function paintNav()
	-- On Auctions and Bids: all of them, then each item among them (the stock
	-- summary list, GetOwnedAuctionType / GetBidType).
	if tab == "auctions" or tab == "bids" then
		local bids = tab == "bids"
		local nav, found = { { key = "all", label = bids and (AUCTION_HOUSE_ALL_BIDS or "All bids") or (AUCTION_HOUSE_ALL_AUCTIONS or "All auctions") } }, false
		local keys = {}
		for i = 1, bids and AH.GetNumBidTypes() or AH.GetNumOwnedAuctionTypes() do
			local k = bids and AH.GetBidType(i) or AH.GetOwnedAuctionType(i)
			local info = k and AH.GetItemKeyInfo(k)
			if info then
				keys[i] = k
				nav[#nav + 1] = { key = i, label = displayName(k, info) }
				if own and own.itemID == k.itemID and own.itemLevel == k.itemLevel and own.itemSuffix == k.itemSuffix then found = i end
			end
		end
		-- An item no longer among them: back to all (ValidateDisplayMode).
		if own and not found then own = nil end
		W.ShellNav(f, nav, found or "all", function(k)
			own = keys[k]
			toTop()
			queryOwn()
			paint()
		end)
		for _, b in ipairs(f.navButtons) do
			b.Icon:ClearAllPoints()
			b.Icon:SetPoint("LEFT", b, "LEFT", W.SHELL.side, 0)
		end
		return
	end
	-- Favorites, the stock search bar's star: dimmed while there are none.
	local nav, depth = { { key = "", label = "All" }, { key = "fav", label = FAVORITES or "Favorites", icon = "star", count = not AH.HasFavorites() and 0 or nil } }, {}
	local function walk(list, path, d)
		for i, c in ipairs(list) do
			local key = path .. i .. "."
			nav[#nav + 1] = { key = key, label = c.name }
			depth[#nav] = d
			if sel[d + 1] == i then walk(c.kids, key, d + 1) end
		end
	end
	walk(tree, "", 0)
	if tokenShown() then nav[#nav + 1] = { key = "token", label = TOKEN_FILTER_LABEL or "WoW Token" } end
	local active = tab == "buy" and not view and (searched or #sel > 0) and ((searched == "fav" or searched == "token") and searched or table.concat(sel, ".") .. (#sel > 0 and "." or "")) or false
	W.ShellNav(f, nav, active, function(k)
		if k == "token" then return tokenPage() end
		if k == "fav" then
			if AH.HasFavorites() then favorites() end
			return
		end
		local path = {}
		for n in k:gmatch("%d+") do path[#path + 1] = tonumber(n) end
		-- One on the picked path again closes it, as the stock list's toggle.
		local on = #path > 0
		for d, i in ipairs(path) do on = on and sel[d] == i end
		if on then table.remove(path) end
		-- Only picked, as the stock OnFilterClicked: the search goes on Enter or Search.
		sel, tab = path, "buy"
		if view then view = nil; toTop() end
		if searched == "fav" or searched == "token" then searched, browseFailed = nil, nil end
		paint()
	end)
	for i, b in ipairs(f.navButtons) do
		local d = depth[i] or 0
		b.Icon:ClearAllPoints()
		b.Icon:SetPoint("LEFT", b, "LEFT", W.SHELL.side + 16 * d, 0)
		if d > 0 then b.Icon:Hide() end
	end
end

-- Long lists come in pages: within 30 rows of the end, the next is asked
-- for (the stock lists' refresh callbacks, RequestMore*Results), once per
-- page. A request the client dropped (its throttle) is asked again once it is
-- ready (AUCTION_HOUSE_THROTTLED_SYSTEM_READY clears the mark), and so is the
-- next page once rows come in.
local askedMore
function moreResults()
	local l = list
	if l.n == 0 then return end
	-- The item whose listings show: Buy's view, Sell's listings, one of the player's.
	local key, commodity
	if tab == "sell" then key, commodity = sell.listKey, sell.listCommodity
	elseif tab ~= "buy" then key, commodity = own, own and (AH.GetItemKeyInfo(own) or NOINFO).isCommodity
	elseif view then key, commodity = view.key, view.info.isCommodity end
	if not key and tab ~= "buy" then return end -- the player's own auctions and bids come whole
	local last = (f.Scroll:GetVerticalScroll() + f.psListH - l.top) / ROW_H
	if l.n - last >= 30 then return end
	local mark = tab .. ":" .. (key and key.itemID or "browse") .. ":" .. l.n
	if askedMore == mark then return end
	askedMore = mark
	if not key then
		if searched and not AH.HasFullBrowseResults() then AH.RequestMoreBrowseResults() end
	elseif commodity then
		if not AH.HasFullCommoditySearchResults(key.itemID) then AH.RequestMoreCommoditySearchResults(key.itemID) end
	elseif not AH.HasFullItemSearchResults(key) then
		AH.RequestMoreItemSearchResults(key)
	end
end
local function askAgain()
	askedMore = nil
	if f and f:IsShown() then moreResults() end
end

-- The page shown: its title, footer and header (each laid out again only
-- when it changed) and its rows. What a data event repaints.
local function page()
	if tab == "sell" then return paintSell()
	elseif own and (tab == "auctions" or tab == "bids") then return paintOwnItem()
	elseif tab == "auctions" then return paintOwned()
	elseif tab == "bids" then return paintBids()
	elseif searched == "token" and not view then return paintToken()
	elseif not view then return paintBrowse()
	elseif view.info.isCommodity then return paintCommodity() end
	return paintItem()
end

-- The list's own view: the body's, less what stays over it.
local function listHeight()
	return f:GetHeight() - f.psHead - (f.TabRow:IsShown() and f.psTabsH or 0) - (f.Footer:IsShown() and f.psFootH or 0) - (f.psPreviewH or 0)
end

local fixedH
function paintPage()
	headUsed, bidBar = false, false
	local n, top, empty, fill, cols, lit = page()
	if not headUsed then
		for _, h in ipairs(heads) do h:Hide() end
		headKey = nil
	end
	f.psBidBar:SetShown(bidBar)
	-- The header and what is over it stay put; the rows scroll under them.
	if top ~= fixedH then
		fixedH = top
		W.ShellPreview(f, f.psFixed, top)
	end
	list.n, list.fill, list.cols, list.lit = n, fill, cols, lit
	f.psEmpty:ClearAllPoints()
	f.psEmpty:SetPoint("TOPLEFT", f.Body, "TOPLEFT", f.psPad, -12)
	f.psEmpty:SetText(empty or "")
	W.Color(f.psEmpty, empty == SEARCHING and "textMuted" or browseFailed and tab == "buy" and not view and "danger" or "textDim")
	f.psEmpty:SetShown(n == 0 and empty ~= nil)
	f.psListH = listHeight()
	f.Body:SetWidth(f.BodyWidth + 2 * f.psPad)
	W.SetScrollContent(f.Scroll, math.max(1, n) * ROW_H + 24, f.psListH)
	refill(true)
	moreResults()
	paintChosen()
end

-- Everything: the tabs, the sidebar, the tab row's tools, then the page.
-- For a change of page, tab or category.
function paint()
	ns.TopNav(f, TABS, tab, selectTab)
	-- W.ShellNav sizes its rows' view to the shell's footer line; ours runs to the column's foot.
	f.psNavTop = NAV_TOP - W.SHELL.footer
	paintNav()
	paintFilterGlyph()
	ns.SetMoney(money, GetMoney())
	fitSearch()
	f.psSell:SetShown(tab == "sell")
	f.psBuy:SetShown(tab == "buy" and view and view.info.isCommodity and true or false)
	paintPage()
end

-- What the client sends (results, item info) repaints at most once a frame,
-- the next one: `full` for the sidebar too (the items among the player's
-- auctions and bids, the favorites).
local queued
function later(full)
	if not (f and f:IsShown()) then return end
	if queued then
		if full then queued = "full" end
		return
	end
	queued = full and "full" or "page"
	C_Timer.After(0, function()
		local q = queued
		queued = nil
		if not f:IsShown() then return end
		if q == "full" then paint() else paintPage() end
	end)
end

-- A new result set starts at its top, nothing picked; more rows added keep the offset.
function toTop()
	if not f then return end
	list.first, chosen, chosenData = nil, nil, nil
	f.Scroll:SetVerticalScroll(0)
end

-- Drawn again on a look or scheme switch while open (Core/Modules.lua, repaintWindows).
-- (later: the next frame, once, with the sidebar; no new query.)
function M.Repaint() later(true) end

function M.Show()
	tree = tree or buildTree()
	if not COLS then makeCols() end
	if not f then build() end
	tab = "buy"
	paint()
	f:Show()
	-- The bids, for the outbid marks (the stock addon asks as it loads).
	queryBids()
	-- As the stock window opens: the favorites listed when there are any.
	if AH.HasFavorites() then favorites() end
end

-- Right-click from the bags sells, as the game's bag code does for the stock
-- window (ContainerFrameItemButton_OnClick calls AuctionHouseFrame:SetPostItem,
-- a frame it knows only by name and that is never loaded now). A button of
-- ours lies over the hovered bag slot while ours is open (ns.Overlay, out of
-- combat), for an item the auction house takes or any while selling: its
-- right-click puts the item on the Sell page; its other clicks and drags are
-- the slot's, as the stock bag button's.
local function bagLoc(t) return ItemLocation:CreateFromBagAndSlot(t:GetBagID(), t:GetID()) end
-- Never in combat, nor while a spell waits for an item: the slot's own click applies it.
local function bagPickup(t)
	if InCombatLockdown() then return end
	ns.Pickup(C_Container.PickupContainerItem, t:GetBagID(), t:GetID())
end
local function bagClick(t, button)
	if IsModifiedClick() then return t:OnModifiedClick(button) end
	if button == "RightButton" then
		if setItem(bagLoc(t)) then
			tab = "sell"
			paint()
		end
	else
		bagPickup(t)
	end
end

local function bagDoor(shown)
	local place = ns.Overlay("PolestarUIAuctionBagSlot", {
		enter = function(t)
			GameTooltip:SetOwner(t, "ANCHOR_RIGHT")
			GameTooltip:SetBagItem(t:GetBagID(), t:GetID())
			ns.TooltipHint("Right-click to sell it here.")
			GameTooltip:Show()
		end,
		pickup = bagPickup,
		stale = function() return not shown() or SpellIsTargeting() end,
		setup = function(over)
			over:HookScript("PostClick", function(self, button) bagClick(self.psTarget, button) end)
			over:HookScript("OnReceiveDrag", function(self) bagPickup(self.psTarget) end)
		end,
		attrs = function() end,
	})
	EventRegistry:RegisterCallback("ContainerFrameItemButton.EnterButton", function(_, b)
		if not shown() or InCombatLockdown() or SpellIsTargeting() or not b.GetBagID then return end
		local loc = bagLoc(b)
		if not loc:IsValid() or not (tab == "sell" or AH.IsSellItemValid(loc, false)) then return end
		place(b)
	end)
end

local function onError(_, err)
	for name, v in pairs(Enum.AuctionHouseError or {}) do
		if v == err and _G[ERRORS[name] or ""] then UIErrorsFrame:AddExternalErrorMessage(_G[ERRORS[name]]) end
	end
end

function M.Enable()
	-- The NPC is the only door: ours takes its interaction and Forever's
	-- AUCTION_HOUSE_SHOW route (and opens on either), and the stock window is never opened
	-- (docs/DESIGN.md, "NPC windows: how they open").
	AH = C_AuctionHouse
	ns.Interaction("auction", { Enum.PlayerInteractionType.Auctioneer }, { frame = NAME, bags = true,
		close = function() C_AuctionHouse.CloseAuctionHouse() end, internal = { "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED" }, events = { "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED" } })
	local function shown() return f and f:IsShown() end
	bagDoor(shown)
	-- Each event repaints only the part it changes (later: once a frame).
	local function browsing() return tab == "buy" and not view end
	local function browseChanged() if browsing() then later() end end
	Polestar.RegisterEvent("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED", browseChanged)
	Polestar.RegisterEvent("AUCTION_HOUSE_BROWSE_RESULTS_ADDED", browseChanged)
	-- An item's listings: the item's view, one of the player's, or Sell's.
	local function listingsChanged() if view or own or tab == "sell" then later() end end
	Polestar.RegisterEvent("ITEM_SEARCH_RESULTS_ADDED", listingsChanged)
	Polestar.RegisterEvent("COMMODITY_SEARCH_RESULTS_ADDED", listingsChanged)
	Polestar.RegisterEvent("COMMODITY_SEARCH_RESULTS_UPDATED", function(_, id) listed(id); listingsChanged() end)
	Polestar.RegisterEvent("ITEM_SEARCH_RESULTS_UPDATED", function(_, key) listed(key and key.itemID); listingsChanged() end)
	-- One item's info, once per item: its rows; the sidebar and band only where they name it.
	Polestar.RegisterEvent("ITEM_KEY_ITEM_INFO_RECEIVED", function(_, id)
		if not shown() then return end
		refillItem(id)
		if tab == "auctions" or tab == "bids" or (view and view.key.itemID == id) or (tab == "sell" and sell.key and sell.key.itemID == id) then later(true) end
	end)
	Polestar.RegisterEvent("EXTRA_BROWSE_INFO_RECEIVED", function(_, id) refillItem(id) end)
	Polestar.RegisterEvent("OWNED_AUCTIONS_UPDATED", function() if tab == "auctions" then later(true) end end)
	Polestar.RegisterEvent("BID_ADDED", function() if tab == "bids" or view or own then later() end end)
	Polestar.RegisterEvent("AUCTION_HOUSE_FAVORITES_UPDATED", function() if tab == "buy" then later(true) end end)
	-- Money: its line; Sell's deposit and Post at once; the prices' colours.
	Polestar.RegisterEvent("PLAYER_MONEY", function()
		if not shown() then return end
		ns.SetMoney(money, GetMoney())
		fitSearch()
		if tab == "sell" then sellState() else later() end
	end)
	-- The throttle: Sell's Post, and a page request it may have dropped asked again.
	Polestar.RegisterEvent("AUCTION_HOUSE_THROTTLED_SYSTEM_READY", function()
		sellState()
		askAgain()
	end)
	Polestar.RegisterEvent("AUCTION_HOUSE_THROTTLED_MESSAGE_SENT", sellState)
	Polestar.RegisterEvent("COMMODITY_PRICE_UPDATED", function(_, unit, total) quoted(unit, total) end)
	Polestar.RegisterEvent("COMMODITY_PRICE_UNAVAILABLE", function() if quote then lost("None left at that price. Search again.") end end)
	Polestar.RegisterEvent("COMMODITY_PURCHASE_FAILED", function() lost("The purchase failed. Search again.") end)
	Polestar.RegisterEvent("COMMODITY_PURCHASE_SUCCEEDED", function()
		PlaySound(SOUNDKIT.LOOT_WINDOW_COIN_SOUND)
		-- Back to one, as the stock buy display after a purchase.
		-- The listings refreshed in place, as the stock buy dialog's OnHide.
		if view then
			view.n = 1
			refresh()
			if shown() then paintPage() end
		end
	end)
	-- The auction bought is gone: nothing picked.
	Polestar.RegisterEvent("AUCTION_HOUSE_PURCHASE_COMPLETED", function()
		chosen, chosenData = nil, nil
		if view then refresh() end
	end)
	Polestar.RegisterEvent("TOKEN_BUY_RESULT", tokenBought)
	Polestar.RegisterEvent("TOKEN_MARKET_PRICE_UPDATED", function(_, result)
		if result == LE_TOKEN_RESULT_ERROR_DISABLED then token.disabled = true end
		if searched == "token" then later() end
	end)
	Polestar.RegisterEvent("TOKEN_STATUS_CHANGED", function()
		token.disabled = C_WowTokenPublic and not C_WowTokenPublic.GetCommerceSystemStatus()
		if shown() and searched == "token" then C_WowTokenPublic.UpdateMarketPrice() end
		if searched == "token" then later() end
	end)
	Polestar.RegisterEvent("AUCTION_HOUSE_BROWSE_FAILURE", function()
		browseFailed = true
		browseChanged()
	end)
	-- A bidder's name come in: the tooltip showing it, again.
	Polestar.RegisterEvent("OWNED_AUCTION_BIDDER_INFO_RECEIVED", function(_, id, name)
		for _, r in ipairs(rows) do
			if r:IsShown() and r.psData and r.psData.auctionID == id then
				r.psData.bidder = name
				if GameTooltip:GetOwner() == r then enter(r) end
			end
		end
	end)
	-- A link shift-clicked with no chat line open searches for its item, as
	-- the stock window takes it (ChatFrameUtil.InsertLink, SetSearchText).
	if ChatFrameUtil and ChatFrameUtil.InsertLink then hooksecurefunc(ChatFrameUtil, "InsertLink", function(text)
		if not shown() or tab ~= "buy" or type(text) ~= "string" or ChatFrameUtil.GetActiveWindow() then return end
		local focus = GetCurrentKeyBoardFocus()
		if focus and focus ~= f.Search then return end
		local item
		if text:find("battlepet:", 1, true) then item = text:match("%[(.+)%]")
		elseif text:find("item:", 1, true) then item = C_Item.GetItemInfo(text) end
		if item then f.Search:SetText(item) end
	end) end
	Polestar.RegisterEvent("BIDS_UPDATED", function()
		bidsUpdated()
		-- The Bids tab and its sidebar; the outbid marks on a listing.
		if tab == "bids" then later(true) elseif view or own then later() end
	end)
	-- Someone outbid the player, or bid on theirs: asked again, as the stock Auctions tab.
	Polestar.RegisterEvent("AUCTION_HOUSE_NEW_BID_RECEIVED", function()
		if not shown() then return end
		if tab == "auctions" then AH.QueryOwnedAuctions(sorts("owned:auctions")) end
		queryBids()
	end)
	Polestar.RegisterEvent("AUCTION_CANCELED", function()
		chosen, chosenData = nil, nil
		if shown() then AH.QueryOwnedAuctions(sorts("owned:auctions")) end
	end)
	Polestar.RegisterEvent("AUCTION_HOUSE_POST_WARNING", confirmPost)
	Polestar.RegisterEvent("AUCTION_HOUSE_POST_ERROR", function()
		if shown() then ask({ title = "Not posted", text = AUCTION_POSTING_ERROR_TEXT or "The auction could not be posted.", action = "OK" }) end
	end)
	for _, e in ipairs({ "AUCTION_MULTISELL_START", "AUCTION_MULTISELL_UPDATE", "AUCTION_MULTISELL_FAILURE" }) do
		Polestar.RegisterEvent(e, multisell)
	end
	-- What the stock frame said while open.
	Polestar.RegisterEvent("AUCTION_HOUSE_AUCTION_CREATED", function() system(ERR_AUCTION_STARTED) end)
	Polestar.RegisterEvent("AUCTION_HOUSE_SHOW_COMMODITY_WON_NOTIFICATION", function(_, name, n)
		if ERR_AUCTION_COMMODITY_WON_S then system(ERR_AUCTION_COMMODITY_WON_S:format(name, n)) end
	end)
	Polestar.RegisterEvent("AUCTION_HOUSE_SHOW_ERROR", onError)
end

-- The stock window, for the button that switches back to ours (Core/WindowMenu.lua).
function M.stock() return AuctionHouseFrame and AuctionHouseFrame:IsShown() and AuctionHouseFrame end

ns.Module("auction", M)
