-- Crafting (docs/DESIGN.md, "Professions (ProfessionsFrame)"): the game's
-- crafting window in a Polestar shell. It opens when a profession is cast
-- (TRADE_SKILL_SHOW) and holds the trade skill until it closes.

local ADDON, ns = ...
local W = Polestar.Widgets
local Theme = Polestar.Theme

local NAME = "PolestarUICrafting"
local HEAD_H, ROW_H, TILE_H, PRODUCT, RECENT = 32, 28, 32, 40, 8
-- The client's recipe difficulty colours (its own colour constants), by
-- relativeDifficulty: optimal, medium, easy, trivial.
local DIFFICULTY = { [0] = "DIFFICULT_DIFFICULTY_COLOR", [1] = "FAIR_DIFFICULTY_COLOR", [2] = "EASY_DIFFICULTY_COLOR", [3] = "TRIVIAL_DIFFICULTY_COLOR" }

local f, query, sel, selKey, qty, most = nil, "", nil, nil, 1, 1
-- An enchant's item (its GUID), chosen in the item slot; nil: Craft lets the
-- game ask for it, as a cast does.
local target
local folded, lastSel = {}, {}
local closing -- the game closed the trade skill itself
-- A trade skill was opened: TRADE_SKILL_SHOW can come before its data, as
-- the stock window allows for; ours then opens on the list's first update.
local wanted
-- Off waits for /reload: routing TRADE_SKILL_SHOW back to the stock window
-- from our code would open it from tainted code (docs/CLIENT.md, rule 11).
local M = { reloadOff = true }
local heads, rows, tiles = {}, {}, {}
local refresh

-- The open trade skill's profession, or nil when none is open.
local function profession()
	local p = C_TradeSkillUI.GetChildProfessionInfo()
	if not (p and p.professionID ~= 0) then p = C_TradeSkillUI.GetBaseProfessionInfo() end
	if p and p.professionID ~= 0 then return p end
end

-- Another player's or the guild's recipes: shown, never crafted.
local function viewing()
	return C_TradeSkillUI.IsTradeSkillLinked() or C_TradeSkillUI.IsTradeSkillGuild()
end

-- A game filter hides recipes (its Filter menu: filterMenu).
local function filtering()
	local T = C_TradeSkillUI
	return T.GetOnlyShowSkillUpRecipes() or T.GetOnlyShowMakeableRecipes()
		or (T.AreAnyInventorySlotsFiltered and T.AreAnyInventorySlotsFiltered()) or false
end

-- Recipes crafted lately, newest first, for every profession (kept per character).
local function recent()
	PolestarUICharDB.recentRecipes = PolestarUICharDB.recentRecipes or {}
	return PolestarUICharDB.recentRecipes
end

local function remember(id)
	local list = recent()
	for i = #list, 1, -1 do if list[i] == id then table.remove(list, i) end end
	table.insert(list, 1, id)
	list[RECENT * 4 + 1] = nil
end

-- What a recipe needs besides reagents: its tools and places, its cooldown,
-- the game's own reason. -> { { text, colour } }, whether that blocks it now
local function notes(info)
	local out, names, missing = {}, {}, false
	for _, r in ipairs(C_TradeSkillUI.GetRecipeRequirements(info.recipeID) or {}) do
		names[#names + 1] = r.name
		missing = missing or not r.met
	end
	if #names > 0 then out[#out + 1] = { "Requires " .. table.concat(names, ", "), missing and "warning" or "textDim" } end
	local cd = C_TradeSkillUI.GetRecipeCooldown(info.recipeID)
	if cd and cd > 0 then out[#out + 1] = { "Ready again in " .. SecondsToTime(cd), "warning" } end
	if info.disabled and info.disabledReason then out[#out + 1] = { info.disabledReason, "warning" } end
	return out, missing or (cd and cd > 0) or info.disabled or not info.craftable
end

-- The learnt recipes by category in the client's order, "Can make now" and
-- "Recent" first; while searching, only the categories with a match.
-- -> sections, recipe info by ID.
-- A search for item levels, as the stock search box takes it: "~20" (18 to
-- 22) or "10-20" (or one level). -> min, max, or nil for a name.
local function levels(text)
	local near = text:match("^~(%d+)$")
	if near then return math.max(1, near - 2), near + 2 end
	local lo, hi = text:match("^(%d+)%s*%-*%s*(%d*)$")
	if not lo then return end
	lo = math.max(1, math.min(10000, tonumber(lo)))
	return lo, math.max(lo, math.min(10000, tonumber(hi) or lo))
end

-- The client's item level filter (it acts on GetFilteredRecipeIDs), set for
-- a level search and cleared after one, as the stock search box does.
local levelFiltered = false
local function levelFilter(text)
	local set = C_TradeSkillUI.SetRecipeItemLevelFilter
	if not set then return false end
	local lo, hi = levels(text)
	if lo then
		set(lo, hi)
	elseif levelFiltered then
		set(0, 0)
	end
	levelFiltered = lo ~= nil
	return levelFiltered
end

-- Seconds until the recipe can be made again, or nil.
local function cooldown(id)
	local cd = C_TradeSkillUI.GetRecipeCooldown(id)
	return cd and cd > 0 and cd or nil
end
-- The recipes the last redraw showed waiting for their cooldown: out of "Can
-- make now", or on the page; and the recipe the page shows.
local waiting, shown = {}, nil

local function sections()
	local byID, cats, list = {}, {}, {}
	waiting = {}
	local match = query ~= "" and not levelFiltered and query
	for _, id in ipairs(C_TradeSkillUI.GetFilteredRecipeIDs() or {}) do
		local info = C_TradeSkillUI.GetRecipeInfo(id)
		if info and info.learned and not info.isDummyRecipe and (not match or info.name:lower():find(match, 1, true)) then
			info.count = C_TradeSkillUI.GetCraftableCount(id) or 0
			local c = cats[info.categoryID]
			if not c then
				local ci = C_TradeSkillUI.GetCategoryInfo(info.categoryID)
				c = { key = "c" .. info.categoryID, label = ci and ci.name or "", order = ci and ci.uiOrder or 0, n = #list, recipes = {} }
				cats[info.categoryID] = c
				list[#list + 1] = c
			end
			info.psCategory = c.label
			byID[id] = info
			table.insert(c.recipes, info)
		end
	end
	table.sort(list, function(a, b) if a.order ~= b.order then return a.order < b.order end return a.n < b.n end)
	-- Another player's or the guild's recipes: their categories only.
	if query ~= "" or viewing() then return list, byID end
	local make, last = { key = "make", label = "Can make now", recipes = {} }, { key = "recent", label = "Recent", recipes = {} }
	for _, c in ipairs(list) do
		for _, r in ipairs(c.recipes) do
			if r.count > 0 then
				if not select(2, notes(r)) then table.insert(make.recipes, r) elseif cooldown(r.recipeID) then waiting[r.recipeID] = true end
			end
		end
	end
	for _, id in ipairs(recent()) do
		if byID[id] and #last.recipes < RECENT then table.insert(last.recipes, byID[id]) end
	end
	-- Favorites first, as the stock list groups them (not while searching).
	local fav = { key = "fav", label = PROFESSIONS_CATEGORY_FAVORITE or "Favorites", recipes = {} }
	for _, c in ipairs(list) do
		for _, r in ipairs(c.recipes) do if r.favorite then table.insert(fav.recipes, r) end end
	end
	table.insert(list, 1, last)
	table.insert(list, 1, make)
	table.insert(list, 1, fav)
	return list, byID
end

-- A recipe made a favorite or not, as the stock star and the list's
-- right-click menu (C_TradeSkillUI.SetRecipeFavorite); redrawn at once
-- (docs/CLIENT.md, rule 6).
local function setFavorite(id, on)
	C_TradeSkillUI.SetRecipeFavorite(id, on)
	PlaySound(SOUNDKIT.UI_PROFESSION_TRACK_RECIPE_CHECKBOX)
	refresh()
end

-- Tracking a recipe or not (C_TradeSkillUI.SetRecipeTracked), redrawn at once
-- (docs/CLIENT.md, rule 6).
local function setTracked(id, on)
	C_TradeSkillUI.SetRecipeTracked(id, on, false)
	PlaySound(SOUNDKIT.UI_PROFESSION_TRACK_RECIPE_CHECKBOX)
	refresh()
end

local function insertLink(link)
	local insert = (ChatFrameUtil and ChatFrameUtil.InsertLink) or ChatEdit_InsertLink
	if link and insert then insert(link) end
end

-- What a recipe makes, as the game's tooltip shows it.
-- A recipe row adds what the stock row shows beside its name: the chance of a
-- skill-up (its difficulty, the points an optimal one gives) or the game's
-- reason it is disabled; and what its clicks do.
local SKILL_UP = { [0] = "High", [1] = "Medium", [2] = "Low" }
local function productTip(owner, id, info)
	GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
	if GameTooltip.SetRecipeResultItem then GameTooltip:SetRecipeResultItem(id) else GameTooltip:SetSpellByID(id) end
	if not info then
		ns.TooltipHint("Shift-click to link it in chat.")
	else
		local chance = SKILL_UP[info.relativeDifficulty]
		if info.disabled and info.disabledReason then
			GameTooltip:AddLine(info.disabledReason, 0.5, 0.5, 0.5, true)
		elseif info.canSkillUp and chance and not viewing() then
			local c = _G[DIFFICULTY[info.relativeDifficulty]]
			local n = info.numSkillUps or 1
			GameTooltip:AddLine(("%s chance of a skill-up%s"):format(chance, n > 1 and (" (+%d)"):format(n) or ""), c and c.r, c and c.g, c and c.b)
		end
		ns.TooltipHint(viewing() and "Shift-click to link it in chat."
			or "Shift-click to link it in chat, or to track it while the chat line is closed. Right-click to set it as a favorite.")
	end
	GameTooltip:Show()
end

-- An item's icon and name: the name in its quality colour, lifted to read;
-- the well as ns.PaintItem paints it (docs/DESIGN.md, "Slot Tile").
local function paintQuality(text, well, q, icon)
	ns.PaintItem(well, { icon = icon, quality = q })
	local r, g, b = ns.QualityRGB(q)
	W.Uncolor(text)
	if r then text:SetTextColor(Theme.Legible(r, g, b)) else W.Color(text, "text") end
end

local function place(b, y)
	b:ClearAllPoints()
	b:SetPoint("TOPLEFT", f.NavScroll.Child, "TOPLEFT", 0, -y)
	b:SetPoint("TOPRIGHT", f.NavScroll.Child, "TOPRIGHT", 0, -y)
	b:Show()
end

-- A category's heading in the sidebar: a click folds its recipes away.
local function headRow(i)
	if heads[i] then return heads[i] end
	local h = CreateFrame("Button", nil, f.NavScroll.Child)
	h:SetHeight(HEAD_H)
	W.Hover(h)
	h.Chevron = W.Tex(h, "ARTWORK", "chevron-down", "textMuted")
	h.Chevron:SetSize(12, 12)
	h.Chevron:SetPoint("LEFT", h, "LEFT", W.SHELL.side, 0)
	h.Count = W.Text(h, "number", "textMuted")
	h.Count:SetPoint("RIGHT", h, "RIGHT", -W.SHELL.side, 0)
	h.Label = W.Text(h, "label", "textDim")
	h.Label:SetPoint("LEFT", h.Chevron, "RIGHT", 8, 0)
	h.Label:SetPoint("RIGHT", h.Count, "LEFT", -8, 0)
	h.Label:SetJustifyH("LEFT")
	h.Label:SetWordWrap(false)
	h:SetScript("OnClick", function(self)
		folded[self.psKey] = not folded[self.psKey]
		refresh()
	end)
	heads[i] = h
	return h
end

-- A recipe row (docs/DESIGN.md, "Recipe Row").
local function recipeRow(i)
	if rows[i] then return rows[i] end
	local r = CreateFrame("Button", nil, f.NavScroll.Child)
	r:SetHeight(ROW_H)
	W.Hover(r)
	r.Sel = r:CreateTexture(nil, "BACKGROUND")
	r.Sel:SetTexture("Interface\\Buttons\\WHITE8X8")
	r.Sel:SetAllPoints(r)
	W.Painter(r.Sel, function(t) t:SetVertexColor(Theme.Wash("selected")) end)
	r.Bar = r:CreateTexture(nil, "ARTWORK")
	r.Bar:SetTexture("Interface\\Buttons\\WHITE8X8")
	r.Bar:SetWidth(2)
	r.Bar:SetPoint("TOPLEFT")
	r.Bar:SetPoint("BOTTOMLEFT")
	W.Color(r.Bar, "accent")
	r.Icon = ns.GameIcon(r)
	r.Icon:SetSize(16, 16)
	r.Icon:SetPoint("LEFT", r, "LEFT", W.SHELL.side, 0)
	r.Count = W.Text(r, "number", "textMuted")
	r.Count:SetPoint("RIGHT", r, "RIGHT", -W.SHELL.side, 0)
	r.Name = W.Text(r, "body", "text")
	r.Name:SetPoint("LEFT", r.Icon, "RIGHT", 8, 0)
	r.Name:SetJustifyH("LEFT")
	-- A long name (an enchant's) takes a second line, as the shell's nav rows.
	r.Name:SetWordWrap(true)
	r.Name:SetMaxLines(2)
	r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	r:SetScript("OnClick", function(self, button)
		local id = self.psRecipe.recipeID
		-- Right-click: the stock list's menu, Set or Remove favorite (a learnt recipe of ours).
		if button == "RightButton" then
			if W.MenuShown(self) then return W.HideMenu() end
			if not self.psRecipe.learned or viewing() then return end
			local on = C_TradeSkillUI.IsRecipeFavorite(id)
			return W.ShowMenu(self, { { text = on and (BATTLE_PET_UNFAVORITE or "Remove favorite") or (BATTLE_PET_FAVORITE or "Set favorite"),
				onClick = function() setFavorite(id, not on) end } }, { minWidth = 160 })
		end
		-- The tracking key (shift-click, as the link's): a link while the chat
		-- line is open, else tracking, as the stock list.
		local chat = ChatFrameUtil and ChatFrameUtil.GetActiveWindow and ChatFrameUtil.GetActiveWindow()
		if IsModifiedClick("CHATLINK") and (chat or not IsModifiedClick("RECIPEWATCHTOGGLE")) then
			return insertLink(C_TradeSkillUI.GetRecipeLink(id))
		end
		if IsModifiedClick("RECIPEWATCHTOGGLE") then
			if self.psRecipe.learned and not viewing() then setTracked(id, not C_TradeSkillUI.IsRecipeTracked(id, false)) end
			return
		end
		if id ~= sel then qty, target = 1, nil end
		sel, selKey = id, self.psKey
		refresh()
	end)
	r:SetScript("OnEnter", function(self) productTip(self, self.psRecipe.recipeID, self.psRecipe) end)
	r:SetScript("OnLeave", W.HideTooltip)
	rows[i] = r
	return r
end

local function paintRow(r, info, key)
	r.psRecipe, r.psKey = info, key
	r.Icon:SetTexture(info.icon)
	r.Name:SetText(info.name)
	local c = _G[DIFFICULTY[info.relativeDifficulty] or ""]
	W.Uncolor(r.Name)
	if c then r.Name:SetTextColor(Theme.Legible(c.r, c.g, c.b)) else W.Color(r.Name, "text") end
	r.Count:SetText(info.count > 0 and info.count or "")
	-- The name runs from the icon to the count; the row grows for a second line.
	local side = W.SHELL.side
	r.Name:SetWidth((f.psSidebar or W.SHELL.sidebar) - 1 - (side + 16 + 8) - side - (info.count > 0 and r.Count:GetStringWidth() + 8 or 0))
	r:SetHeight(math.max(ROW_H, math.ceil(r.Name:GetStringHeight()) + 12))
	local on = info.recipeID == sel and key == selKey
	r.Sel:SetShown(on)
	r.Bar:SetShown(on)
end

-- The sidebar under the search: each section's heading, then its recipes
-- unless folded (a search shows every match).
local function paintNav(list)
	local y, hi, ri = 0, 0, 0
	for _, s in ipairs(list) do
		if #s.recipes > 0 then
			hi = hi + 1
			local h = headRow(hi)
			local open = query ~= "" or not folded[s.key]
			h.psKey = s.key
			h.Label:SetText(s.label)
			h.Count:SetText(#s.recipes)
			h.Chevron:SetTexture(Theme.Media(open and "chevron-down" or "chevron-right"))
			place(h, y)
			y = y + HEAD_H
			if open then
				for _, info in ipairs(s.recipes) do
					ri = ri + 1
					local r = recipeRow(ri)
					paintRow(r, info, s.key)
					place(r, y)
					y = y + r:GetHeight()
				end
			end
		end
	end
	for i = hi + 1, #heads do heads[i]:Hide() end
	for i = ri + 1, #rows do rows[i]:Hide() end
	f.NavScroll.Child:SetWidth((f.psSidebar or W.SHELL.sidebar) - 1)
	W.SetScrollContent(f.NavScroll, y, f:GetHeight() - 2 - f.psNavTop - f.psNavFoot)
end

-- What the player holds of a reagent (an item, or a currency).
local function held(reagent)
	if reagent.itemID then
		local count = ItemUtil and ItemUtil.GetCraftingReagentCount and ItemUtil.GetCraftingReagentCount(reagent.itemID)
		return count or C_Item.GetItemCount(reagent.itemID) or 0
	end
	local c = reagent.currencyID and C_CurrencyInfo.GetCurrencyInfo(reagent.currencyID)
	return c and c.quantity or 0
end

-- A reagent tile (docs/DESIGN.md, "Reagent Tile"): the game's tooltip, and
-- its modified clicks (link, dressing room).
local function tile(i)
	if tiles[i] then return tiles[i] end
	local t = CreateFrame("Button", nil, f.Body)
	t:SetHeight(TILE_H)
	W.Hover(t)
	t.Well, t.Icon = ns.ItemWell(t, TILE_H)
	t.Well:SetPoint("LEFT", t, "LEFT", 0, 0)
	t.Count = W.Text(t, "number", "text")
	t.Count:SetPoint("RIGHT", t, "RIGHT", -8, 0)
	t.Name = W.Text(t, "label", "text")
	t.Name:SetPoint("LEFT", t.Well, "RIGHT", 8, 0)
	t.Name:SetPoint("RIGHT", t.Count, "LEFT", -8, 0)
	t.Name:SetJustifyH("LEFT")
	t.Name:SetWordWrap(false)
	t:SetScript("OnEnter", function(self) if self.psItem then W.ItemTip(self, self.psItem) end end)
	t:SetScript("OnLeave", W.HideTooltip)
	t:SetScript("OnClick", function(self) if self.psItem then W.ItemClick(self.psItem) end end)
	tiles[i] = t
	return t
end

local function paintTile(t, slot)
	local reagent = slot.reagents[1]
	local have = 0
	for _, r in ipairs(slot.reagents) do have = have + held(r) end
	local name, icon, q
	if reagent.itemID then
		W.PrefetchItem(reagent.itemID)
		name, icon, q = C_Item.GetItemNameByID(reagent.itemID), C_Item.GetItemIconByID(reagent.itemID), C_Item.GetItemQualityByID(reagent.itemID)
	else
		local c = C_CurrencyInfo.GetCurrencyInfo(reagent.currencyID)
		name, icon = c and c.name, c and c.iconFileID
	end
	t.psItem = reagent.itemID
	t.Name:SetText(name or RETRIEVING_ITEM_INFO or "Loading")
	paintQuality(t.Name, t.Well, q, icon)
	t.Count:SetText(("%d/%d"):format(have, slot.quantityRequired))
	W.Color(t.Count, have >= slot.quantityRequired and "text" or "danger")
end

-- An item by its GUID (a bag or worn item): name, icon, quality, worn.
local function itemByGUID(guid)
	local id = C_Item.GetItemIDByGUID(guid)
	if not id then return end
	W.PrefetchItem(id)
	local loc = C_Item.GetItemLocation(guid)
	return C_Item.GetItemNameByID(id), C_Item.GetItemIconByID(id), C_Item.GetItemQualityByID(id), loc and loc:IsEquipmentSlot()
end

-- The items an enchant can go on, as the game's item slot lists them.
local function targetMenu(slot)
	if W.MenuShown(slot) then return W.HideMenu() end
	local items = {}
	for _, guid in ipairs(C_TradeSkillUI.GetEnchantItems(sel) or {}) do
		local name, _, _, worn = itemByGUID(guid)
		if name then
			items[#items + 1] = { text = worn and (name .. " (equipped)") or name, checked = guid == target,
				onClick = function() target = guid; refresh() end }
		end
	end
	if #items == 0 then items[1] = { text = "Nothing in your bags or gear takes it.", disabled = true } end
	W.ShowMenu(slot, items, { point = "TOPLEFT", relPoint = "BOTTOMLEFT", minWidth = 200, current = true })
end

-- The recipe page: the product, what it says, its reagents in two columns,
-- then the notes. -> the body height.
local function paintPage(info)
	local id = info.recipeID
	local s = C_TradeSkillUI.GetRecipeSchematic(id, false)
	local x, w, y = f.psPad, f.BodyWidth, 24
	local p = f.psProduct
	local name, icon, q = s.name, s.icon, nil
	if s.outputItemID then
		W.PrefetchItem(s.outputItemID)
		name = C_Item.GetItemNameByID(s.outputItemID) or name
		icon = C_Item.GetItemIconByID(s.outputItemID) or icon
		q = C_Item.GetItemQualityByID(s.outputItemID)
	end
	p.psRecipe, p.psItem = id, s.outputItemID
	p.Name:SetText(name)
	paintQuality(p.Name, p.Well, q, icon)
	local made = s.quantityMax > s.quantityMin and ("Makes %d\226\128\147%d"):format(s.quantityMin, s.quantityMax)
		or s.quantityMin > 1 and ("Makes %d"):format(s.quantityMin) or nil
	p.Sub:SetText(made or "")
	p.Sub:SetShown(made ~= nil)
	-- With a "Makes" line the name sits above the well's middle.
	p.Name:ClearAllPoints()
	p.Name:SetPoint(made and "BOTTOMLEFT" or "LEFT", p.Well, "RIGHT", 12, made and 1 or 0)
	p.Name:SetPoint("RIGHT", p, "RIGHT", -32, 0)
	-- The favorite star, as the stock page's (not for another player's recipes).
	local fav = info.learned and not viewing()
	p.Fav:SetShown(fav)
	if fav then
		local on = C_TradeSkillUI.IsRecipeFavorite(id)
		W.SetIconState(p.Fav, on)
		p.Fav.psTip = on and (BATTLE_PET_UNFAVORITE or "Remove favorite") or (BATTLE_PET_FAVORITE or "Set favorite")
	end
	p:ClearAllPoints()
	p:SetPoint("TOPLEFT", f.Body, "TOPLEFT", x, -y)
	p:SetWidth(w)
	p:Show()
	y = y + PRODUCT + 16
	local desc = C_TradeSkillUI.GetRecipeDescription(id, {}) or ""
	f.psDesc:SetWidth(w)
	f.psDesc:SetText(desc)
	f.psDesc:ClearAllPoints()
	f.psDesc:SetPoint("TOPLEFT", f.Body, "TOPLEFT", x, -y)
	f.psDesc:SetShown(desc ~= "")
	if desc ~= "" then y = y + f.psDesc:GetStringHeight() + 16 end
	local slots = {}
	for _, slot in ipairs(s.reagentSlotSchematics) do
		if slot.reagentType == Enum.CraftingReagentType.Basic and not slot.hiddenInCraftingForm and slot.reagents[1] then
			slots[#slots + 1] = slot
		end
	end
	local head = f.psReagents
	head:SetShown(#slots > 0)
	head:ClearAllPoints()
	head:SetPoint("TOPLEFT", f.Body, "TOPLEFT", x, -y)
	head:SetWidth(w)
	if #slots > 0 then y = y + head:GetHeight() + 12 end
	local cw = (w - 8) / 2
	for i, slot in ipairs(slots) do
		local t = tile(i)
		local col, line = (i - 1) % 2, math.floor((i - 1) / 2)
		t:ClearAllPoints()
		t:SetPoint("TOPLEFT", f.Body, "TOPLEFT", x + col * (cw + 8), -(y + line * (TILE_H + 8)))
		t:SetWidth(cw)
		paintTile(t, slot)
		t:Show()
	end
	for i = #slots + 1, #tiles do tiles[i]:Hide() end
	y = y + math.ceil(#slots / 2) * (TILE_H + 8)
	-- An enchant: the item it goes on, as the game's item slot. A chosen item
	-- no longer in the bags or worn is let go.
	f.psEnchant = s.recipeType == Enum.TradeskillRecipeType.Enchant
	local t = f.psTarget
	f.psHead2:SetShown(f.psEnchant)
	t:SetShown(f.psEnchant)
	if f.psEnchant then
		if target and not tContains(C_TradeSkillUI.GetEnchantItems(id) or {}, target) then target = nil end
		y = y + 8
		f.psHead2:ClearAllPoints()
		f.psHead2:SetPoint("TOPLEFT", f.Body, "TOPLEFT", x, -y)
		f.psHead2:SetWidth(w)
		y = y + f.psHead2:GetHeight() + 12
		local name, icon, q = nil, nil, nil
		if target then name, icon, q = itemByGUID(target) end
		t.Icon:SetShown(icon ~= nil)
		t.Name:SetText(name or PROFESSIONS_ADD_ENCHANT or "Add an item")
		paintQuality(t.Name, t.Well, q, icon)
		if not name then W.Color(t.Name, "textMuted") end
		t:ClearAllPoints()
		t:SetPoint("TOPLEFT", f.Body, "TOPLEFT", x, -y)
		t:SetWidth((w - 8) / 2)
		y = y + TILE_H
	end
	local list = notes(info)
	for i, fs in ipairs(f.psNotes) do
		local n = list[i]
		fs:SetShown(n ~= nil)
		if n then
			y = y + 8
			fs:SetWidth(w)
			fs:SetText(n[1])
			W.Color(fs, n[2])
			fs:ClearAllPoints()
			fs:SetPoint("TOPLEFT", f.Body, "TOPLEFT", x, -y)
			y = y + fs:GetStringHeight()
		end
	end
	-- "Track recipe", as the stock page's checkbox: its reagents on the
	-- objective tracker. Only for the player's own recipes with reagents.
	local tr = f.psTrack
	tr:SetShown(#slots > 0 and info.learned and not viewing())
	if tr:IsShown() then
		y = y + 16
		tr:ClearAllPoints()
		tr:SetPoint("TOPLEFT", f.Body, "TOPLEFT", x, -y)
		tr.Box:SetChecked(C_TradeSkillUI.IsRecipeTracked(id, false))
		y = y + tr:GetHeight()
	end
	return y + 24
end

local function hidePage()
	f.psProduct:Hide()
	f.psDesc:Hide()
	f.psReagents:Hide()
	f.psHead2:Hide()
	f.psTarget:Hide()
	f.psTrack:Hide()
	f.psEnchant = false
	for _, t in ipairs(tiles) do t:Hide() end
	for _, fs in ipairs(f.psNotes) do fs:Hide() end
end

-- Why the game would refuse the craft, in the stock window's order
-- (ValidateCraftRequirements), or nil when it would take it.
local function whyNot(info)
	if not info then return "No recipe chosen" end
	if viewing() then return "Not your recipes: they are only shown" end
	if info.disabled or not info.craftable then return info.disabledReason or "You can't craft this now" end
	local cd = C_TradeSkillUI.GetRecipeCooldown(info.recipeID)
	if cd and cd > 0 then return PROFESSIONS_RECIPE_COOLDOWN or "On cooldown" end
	for _, r in ipairs(C_TradeSkillUI.GetRecipeRequirements(info.recipeID) or {}) do
		if not r.met then return PROFESSIONS_MISSING_REQUIREMENT or "Missing a requirement" end
	end
	if info.count <= 0 then return PROFESSIONS_INSUFFICIENT_REAGENTS or "Missing reagents" end
end

-- The footer: the quantity stepper on the left, Craft all and Craft on the
-- right, each enabled only when the game would take it.
-- The guild's recipes: "View crafters" asks the client who in the guild
-- knows the recipe (C_GuildInfo.QueryGuildMembersForRecipe), as the stock
-- button; the answer (GUILD_RECIPE_KNOWN_BY_MEMBERS) lists them in a menu
-- under it, the online ones in their class colour, a click whispering one.
local crafters -- { skill line, recipe } asked for, until the answer comes
local function craftersMenu(b)
	local items = {}
	if crafters then
		items[1] = { text = SEARCH_LOADING_TEXT or "Loading…", disabled = true }
	else
		for i = 1, select(3, GetGuildRecipeInfoPostQuery()) or 0 do
			local name, full, cls, online = GetGuildRecipeMember(i)
			items[#items + 1] = { text = online and cls and ns.ClassText(cls, name) or name, disabled = not online,
				onClick = function() ChatFrameUtil.SendTell(full) end }
		end
		if #items == 0 then items[1] = { text = "No one in your guild knows it.", disabled = true } end
	end
	W.ShowMenu(b, items, { minWidth = 180, point = "BOTTOMRIGHT", relPoint = "TOPRIGHT" })
end

local function viewCrafters(b)
	if W.MenuShown(b) then return W.HideMenu() end
	local p = profession()
	local skill = p and (p.parentProfessionID or p.professionID)
	local id = skill and sel and C_GuildInfo.QueryGuildMembersForRecipe(skill, sel)
	if not id then return end
	crafters = { skill, id }
	craftersMenu(b)
end

local function guildRecipeKnown()
	local skill, id = GetGuildRecipeInfoPostQuery()
	if not (crafters and crafters[1] == skill and crafters[2] == id) then return end
	crafters = nil
	local b = f and f.footerButtons.right[1]
	if b and W.MenuShown(b) then craftersMenu(b) end
end

local function paintFooter(info)
	f.psStep:SetShown(not C_TradeSkillUI.IsTradeSkillGuild())
	if C_TradeSkillUI.IsTradeSkillGuild() then
		ns.Footer(f, {}, { { label = GUILD_TRADE_SKILL_VIEW_CRAFTERS or "View crafters", onClick = viewCrafters, opts = { primary = true } } })
		local noRecipe = not (info and info.learned) and "No recipe chosen" or nil
		ns.SetEnabled(f.footerButtons.right[1], not noRecipe, noRecipe)
		return
	end
	local why = whyNot(info)
	local can = why == nil
	most = can and info.count or 1
	-- An enchant goes on one item; more only into one that stores them (a
	-- vellum), as the game's window allows.
	if f.psEnchant and not (target and C_TradeSkillUI.CanStoreEnchantInItem(target)) then most = 1 end
	qty = math.max(1, math.min(qty, most))
	local function craft(n)
		if f.psEnchant and target then
			C_TradeSkillUI.CraftEnchant(info.recipeID, n, nil, C_Item.GetItemLocation(target))
		else
			C_TradeSkillUI.CraftRecipe(info.recipeID, n)
		end
		remember(info.recipeID)
		refresh()
	end
	ns.Footer(f, {}, {
		{ label = info and info.alternateVerb or "Craft", onClick = function() craft(qty) end, opts = { primary = true } },
		{ label = "Craft all", onClick = function() craft(most) end },
	})
	f.psStep.Paint()
	for _, b in ipairs(f.footerButtons.right) do ns.SetEnabled(b, not why, why) end
end

-- The profession's tool and gear slots, as the stock page's
-- (ConfigureInventorySlots): each slot the client lists for the profession
-- (GetProfessionSlots) and has enabled, worn items in Polestar's wells at the
-- foot of the recipe list, level with the footer. A slot name the client lacks
-- is skipped.
local GEAR_SLOTS = { "Prof0ToolSlot", "Prof0Gear0Slot", "Prof0Gear1Slot", "Prof1ToolSlot", "Prof1Gear0Slot", "Prof1Gear1Slot",
	"CookingToolSlot", "CookingGear0Slot", "FishingToolSlot", "FishingGear0Slot", "FishingGear1Slot" }
local GEAR = 28

local function gearEnter(s)
	GameTooltip:SetOwner(s, "ANCHOR_BOTTOM")
	if not GameTooltip:SetInventoryItem("player", s:GetID()) then GameTooltip:SetText(s.psLabel) end
	GameTooltip:Show()
end

-- Left: pick up or put down (the stock slot's own call); with a modifier,
-- the client's link and try-on. While a spell targets an item, picking up is
-- applying it, which is not ours to call (docs/CLIENT.md, rule 4).
local function gearPickup(s) ns.Pickup(PickupInventoryItem, s:GetID()) end
local function gearClick(s, button)
	local link = GetInventoryItemLink("player", s:GetID())
	if link and IsModifiedClick() and HandleModifiedItemClick(link) then return end
	if button == "LeftButton" then gearPickup(s) end
end

-- Using a worn item (right-click) is protected: out of combat a secure button
-- takes the hovered slot's place (ns.Overlay), its right click the game's
-- "item" action; the rest it hands back to the slot, as the Character's.
local overGear = ns.Overlay("PolestarUICraftingGear", {
	enter = gearEnter,
	pickup = gearPickup,
	setup = function(over)
		over:HookScript("PostClick", function(self, button) gearClick(self.psTarget, button) end)
		over:HookScript("OnReceiveDrag", function(self) gearPickup(self.psTarget) end)
	end,
	attrs = function(over, s)
		local id = s:GetID()
		over:SetAttribute("type2", GetInventoryItemID("player", id) and "item" or nil)
		over:SetAttribute("item", tostring(id))
	end,
})

local function gearSlot(name, id)
	f.psGear = f.psGear or {}
	local s = f.psGear[name]
	if s then return s end
	s = ns.ItemWell(f.Sidebar, GEAR, "Button")
	s:SetID(id)
	s.psLabel = _G[name:upper()] or name
	W.Hover(s)
	s:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	s:RegisterForDrag("LeftButton")
	s:SetScript("OnClick", gearClick)
	s:SetScript("OnDragStart", gearPickup)
	s:SetScript("OnReceiveDrag", gearPickup)
	s:SetScript("OnEnter", function(self) gearEnter(self); overGear(self) end)
	s:SetScript("OnLeave", W.HideTooltip)
	f.psGear[name] = s
	return s
end

-- Left to right from the sidebar's edge, as the stock row: the tool, then its
-- gear, 12px between a profession's tool and its gear. The recipe list ends
-- above them (f.psNavFoot), or at the window's foot without any.
local function paintGear(p)
	for _, s in pairs(f.psGear or {}) do s:Hide() end
	local T = C_TradeSkillUI
	local x, prev = W.SHELL.side, nil
	local wanted = {}
	if not viewing() and p.profession and T.GetProfessionSlots then
		for _, id in ipairs(T.GetProfessionSlots(p.profession) or {}) do wanted[id] = true end
	end
	for _, name in ipairs(GEAR_SLOTS) do
		local ok, id = pcall(C_PaperDollInfo.GetInventorySlotInfo, name)
		if ok and id and wanted[id] and C_PaperDollInfo.IsInventorySlotEnabled(name) then
			local s = gearSlot(name, id)
			if prev then x = x + GEAR + (prev.psTool and 12 or 4) end
			s.psTool = name:find("ToolSlot") ~= nil
			s:ClearAllPoints()
			s:SetPoint("LEFT", f.Sidebar, "BOTTOMLEFT", x, f.psFootH / 2)
			ns.PaintItem(s, { icon = GetInventoryItemTexture("player", id), quality = GetInventoryItemQuality("player", id) })
			s:Show()
			prev = s
		end
	end
	f.psNavFoot = prev and f.psFootH or 0
	f.NavScroll:SetPoint("BOTTOMRIGHT", f.Sidebar, "BOTTOMRIGHT", -1, f.psNavFoot)
end

-- The first section holding the recipe, `key`'s if it is one of them.
local function sectionOf(list, id, key)
	local first
	for _, s in ipairs(list) do
		for _, r in ipairs(s.recipes) do
			if r.recipeID == id then
				if s.key == key then return key end
				first = first or s.key
			end
		end
	end
	return first
end

function refresh()
	local p = profession()
	if not p then return end
	f.psTabs(p.parentProfessionID or p.professionID)
	-- The profession and its rank lead the subtitle; its skill bar runs along the band's foot.
	local rank, most, mod = p.skillLevel or 0, p.maxSkillLevel or 0, p.skillModifier or 0
	local lead = ("%s · %s · "):format(p.parentProfessionName or p.professionName,
		mod > 0 and ("%d/%d (+%d)"):format(rank, most, mod) or ("%d/%d"):format(rank, most))
	local list, byID = sections()
	if not byID[sel] then
		sel, selKey, qty = nil, nil, 1
		for _, s in ipairs(list) do
			if s.recipes[1] then sel = s.recipes[1].recipeID break end
		end
	end
	selKey = sel and sectionOf(list, sel, selKey)
	if query == "" then lastSel[p.professionID] = sel end
	paintGear(p)
	paintNav(list)
	local info = sel and byID[sel]
	local linked, who = C_TradeSkillUI.IsTradeSkillLinked()
	if info then
		W.ShellTitle(f, "Professions", lead .. (linked and who and ("%s's recipe: you cannot craft it."):format(who) or info.psCategory))
		W.ShellBody(f, paintPage(info))
		if cooldown(info.recipeID) then waiting[info.recipeID] = true end
	else
		hidePage()
		W.ShellTitle(f, "Professions", lead .. ((query ~= "" or filtering()) and "No recipe you know matches." or "You know no recipes yet: a trainer teaches them."))
		W.ShellBody(f, 0)
	end
	W.SetProgress(f.psBar, most > 0 and rank / most or 0, f.BodyWidth)
	W.ShellWatermark(f, info == nil)
	W.SetIconState(f.psFilter, filtering())
	paintFooter(info)
	shown = info
end

-- A cooldown changed: the page's note and the footer. A recipe ready again may
-- move in the list, so then everything.
local function paintCooldown()
	for id in pairs(waiting) do if not cooldown(id) then return refresh() end end
	if not shown then return end
	W.ShellBody(f, paintPage(shown))
	if cooldown(shown.recipeID) then waiting[shown.recipeID] = true end
	paintFooter(shown)
end

-- The game's own recipe filters, as its Filter menu: skill-ups, materials,
-- item slots. They act on GetFilteredRecipeIDs. The list redraws at once and
-- again on the client's TRADE_SKILL_LIST_UPDATE (docs/CLIENT.md, rule 6); the
-- menu opens again after each pick, so several can be set in a row.
local function filterMenu(anchor)
	if W.MenuShown(anchor) then return W.HideMenu() end
	local T = C_TradeSkillUI
	local function pick(fn)
		return function()
			fn()
			refresh()
			filterMenu(anchor)
		end
	end
	local items = {}
	if not T.IsTradeSkillGuild() then
		items[#items + 1] = { text = TRADESKILL_FILTER_HAS_SKILL_UP or "Has skill up", checked = T.GetOnlyShowSkillUpRecipes(),
			onClick = pick(function() T.SetOnlyShowSkillUpRecipes(not T.GetOnlyShowSkillUpRecipes()) end) }
	end
	items[#items + 1] = { text = CRAFT_IS_MAKEABLE or "Have materials", checked = T.GetOnlyShowMakeableRecipes(),
		onClick = pick(function() T.SetOnlyShowMakeableRecipes(not T.GetOnlyShowMakeableRecipes()) end) }
	-- Slots: a slot shown is "checked"; the client calls showing it
	-- SetInventorySlotFilter(i, true), as the stock menu's Check All does.
	local n = T.GetAllFilterableInventorySlotsCount and T.GetAllFilterableInventorySlotsCount() or 0
	if n > 0 then
		local function all(on) return pick(function() for i = 1, n do T.SetInventorySlotFilter(i, on) end end) end
		items[#items + 1] = { separator = true }
		items[#items + 1] = { text = CHECK_ALL or "Check all", onClick = all(true) }
		items[#items + 1] = { text = UNCHECK_ALL or "Uncheck all", onClick = all(false) }
		for i = 1, n do
			items[#items + 1] = { text = T.GetFilterableInventorySlotName(i), checked = not T.IsInventorySlotFiltered(i),
				onClick = pick(function() T.SetInventorySlotFilter(i, T.IsInventorySlotFiltered(i)) end) }
		end
	end
	-- Back to the stock defaults (its filter menu's reset): no skill-up or
	-- materials filter, every slot shown.
	if filtering() then
		items[#items + 1] = { separator = true }
		items[#items + 1] = { text = "Clear filters", onClick = function()
			T.SetOnlyShowSkillUpRecipes(false)
			T.SetOnlyShowMakeableRecipes(false)
			for i = 1, n do T.SetInventorySlotFilter(i, true) end
			refresh()
		end }
	end
	W.ShowMenu(anchor, items, { minWidth = 180 })
end

-- The window menu's options: the stock link button's menu. "Link profession" puts
-- the profession's link in the chat line (or the macro being written), as
-- its click; then the channels it posts the link in, as its menu does.
local function optionsItems()
	local T = C_TradeSkillUI
	local can = T.CanTradeSkillListLink() and not viewing()
	local items = { { text = "Link profession", disabled = not can, onClick = function()
		local link = T.GetTradeSkillListLink()
		if MacroFrameText and MacroFrameText:IsShown() and MacroFrameText:HasFocus() then
			MacroFrameText:Insert(link)
		else
			insertLink(link)
		end
	end } }
	local channels = {
		{ SLASH_GUILD1 or "/g", GUILD or "Guild", IsInGuild() },
		{ SLASH_PARTY1 or "/p", PARTY or "Party", GetNumSubgroupMembers() > 0 },
		{ SLASH_RAID1 or "/raid", RAID or "Raid", IsInRaid() },
	}
	local list = { GetChannelList() }
	for i = 1, #list, 3 do
		local name = ChatFrameUtil.ResolveChannelName and ChatFrameUtil.ResolveChannelName(list[i + 1]) or list[i + 1]
		channels[#channels + 1] = { "/" .. list[i], name, not list[i + 2] }
	end
	items[#items + 1] = { separator = true }
	items[#items + 1] = { text = TRADESKILL_POST or "Post in", disabled = true }
	for _, c in ipairs(channels) do
		items[#items + 1] = { text = c[2], disabled = not (can and c[3]), onClick = function()
			local link = T.GetTradeSkillListLink()
			if link then ChatFrameUtil.OpenChat(("%s %s"):format(c[1], link), DEFAULT_CHAT_FRAME) end
		end }
	end
	return items
end

local function build()
	-- The Professions window's size (ns.ProfessionsSize), so the two swap in place.
	local size = ns.ProfessionsSize
	f = ns.Shell(NAME, { width = size[1] + W.SHELL.rail, height = size[2], rail = true, searchPlaceholder = "Search recipes", onSearch = function(text)
		query = (text or ""):lower()
		levelFilter(query)
		if f and f:IsShown() then refresh() end
	end })
	ns.Dock(f)
	ns.WindowMenu(f, "crafting", optionsItems)
	ns.Compact(f)
	-- No lockup: the sidebar is the recipe list. Reparented, not hidden: the
	-- shell re-shows its version line on every show.
	local parked = CreateFrame("Frame", nil, f)
	parked:Hide()
	for _, r in ipairs({ f.Emblem, f.Emblem.Glow, f.Emblem.Hot, f.Wordmark, f.Tagline, f.Status, f.Stage }) do r:SetParent(parked) end
	-- The profession's skill bar along the band's foot, across the body.
	f.psBar = W.ProgressLine(f.Header, 2)
	f.psBar:SetPoint("BOTTOMLEFT", f.Header, "BOTTOMLEFT", f.psPad, 4)
	f.psBar:SetPoint("BOTTOMRIGHT", f.Header, "BOTTOMRIGHT", -f.psPad, 4)

	-- The recipe page's parts; the reagent tiles are made as needed.
	local p = CreateFrame("Button", nil, f.Body)
	p:SetHeight(PRODUCT)
	p.Well, p.Icon = ns.ItemWell(p, PRODUCT)
	p.Well:SetPoint("LEFT", p, "LEFT", 0, 0)
	p.Name = W.Text(p, "title", "text")
	p.Name:SetJustifyH("LEFT")
	p.Sub = W.Text(p, "small", "textDim")
	p.Sub:SetPoint("TOPLEFT", p.Well, "RIGHT", 12, -3)
	p:SetScript("OnEnter", function(self) productTip(self.Well, self.psRecipe) end)
	p:SetScript("OnLeave", W.HideTooltip)
	p:SetScript("OnClick", function(self)
		if not (self.psItem and W.ItemClick(self.psItem)) and IsModifiedClick("CHATLINK") then
			insertLink(C_TradeSkillUI.GetRecipeLink(self.psRecipe))
		end
	end)
	p.Fav = W.IconButton(p, "star", 24, "Set favorite", function()
		setFavorite(sel, not C_TradeSkillUI.IsRecipeFavorite(sel))
	end, 14)
	p.Fav:SetPoint("RIGHT", p, "RIGHT", 0, 0)
	f.psProduct = p
	f.psDesc = W.Text(f.Body, "default", "textDim")
	f.psDesc:SetJustifyH("LEFT")
	f.psDesc:SetWordWrap(true)
	f.psReagents = W.SectionHeader(f.Body)
	W.SetSection(f.psReagents, "Reagents")
	f.psHead2 = W.SectionHeader(f.Body)
	W.SetSection(f.psHead2, "Item to enchant")
	-- The enchant's item slot: a click lists the items it can go on, a
	-- right-click clears it.
	local t = CreateFrame("Button", nil, f.Body)
	t:SetHeight(TILE_H)
	W.Hover(t)
	t.Well, t.Icon = ns.ItemWell(t, TILE_H)
	t.Well:SetPoint("LEFT", t, "LEFT", 0, 0)
	t.Name = W.Text(t, "label", "textMuted")
	t.Name:SetPoint("LEFT", t.Well, "RIGHT", 8, 0)
	t.Name:SetPoint("RIGHT", t, "RIGHT", -8, 0)
	t.Name:SetJustifyH("LEFT")
	t.Name:SetWordWrap(false)
	t:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	t:SetScript("OnClick", function(self, button)
		if button == "RightButton" then
			target = nil
			W.HideMenu()
			return refresh()
		end
		targetMenu(self)
	end)
	t:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		if target then
			GameTooltip:SetItemByGUID(target)
			ns.TooltipHint("Click to choose another item. Right-click to clear it.")
		else
			GameTooltip:SetText(PROFESSIONS_ADD_ENCHANT or "Add an item")
			ns.TooltipHint("Click to choose the item to enchant. Without one, Craft asks for it, as casting the enchant does.")
		end
		GameTooltip:Show()
	end)
	t:SetScript("OnLeave", W.HideTooltip)
	f.psTarget = t
	f.psNotes = {}
	for i = 1, 3 do
		f.psNotes[i] = W.Text(f.Body, "note", "textDim")
		f.psNotes[i]:SetJustifyH("LEFT")
		f.psNotes[i]:SetWordWrap(true)
	end
	-- The "Track recipe" checkbox: the box and its label click alike.
	local tr = CreateFrame("Button", nil, f.Body)
	tr:SetSize(160, 18)
	local function toggle() setTracked(sel, not C_TradeSkillUI.IsRecipeTracked(sel, false)) end
	tr.Box = W.Checkbox(tr, toggle)
	tr.Box:SetPoint("LEFT", tr, "LEFT", 0, 0)
	tr.Label = W.Text(tr, "label", "textDim")
	tr.Label:SetPoint("LEFT", tr.Box, "RIGHT", 8, 0)
	tr.Label:SetText(PROFESSIONS_TRACK_RECIPE or "Track recipe")
	tr:SetScript("OnClick", toggle)
	f.psTrack = tr

	-- The quantity stepper: -, the count, +, Max.
	f.psStep = ns.Stepper(f.Footer, {
		get = function() return qty end,
		set = function(n) qty = n; refresh() end,
		max = function() return most end,
	})
	f.psStep:SetPoint("LEFT", f.Footer, "LEFT", f.psPad, 0)

	-- The search and filter head the recipe list, level with the band; the
	-- filter's glyph in the accent while a filter hides recipes. The list
	-- starts on the band's line, level with the rail's first icon.
	local top = (f.psHead - 30) / 2
	f.Search:ClearAllPoints()
	f.Search:SetPoint("TOPLEFT", f.Sidebar, "TOPLEFT", W.SHELL.side, -top)
	f.Search:SetPoint("TOPRIGHT", f.Sidebar, "TOPRIGHT", -(W.SHELL.side + 30 + 6), -top)
	f.psFilter = W.IconButton(f.Sidebar, "sliders", 30, "Filter", filterMenu, 14)
	f.psFilter:SetPoint("TOPRIGHT", f.Sidebar, "TOPRIGHT", -W.SHELL.side, -top)
	Theme.Skin(f.psFilter, "editbox")
	f.psNavTop, f.psNavFoot = f.psHead, 0
	f.NavScroll:ClearAllPoints()
	f.NavScroll:SetPoint("TOPLEFT", f.Sidebar, "TOPLEFT", 0, -f.psNavTop)
	f.NavScroll:SetPoint("BOTTOMRIGHT", f.Sidebar, "BOTTOMRIGHT", -1, 0)

	W.ShellTabs(f, nil)
	ns.LinkPlace(f)
	f.psTabs = ns.ProfessionTabs(f, function()
		f:Hide()
		ns.Show("professions")
	end)
	-- The stock window's sounds: it never opens now to play them. Closing
	-- ours ends the trade skill, as closing the stock window does.
	f:HookScript("OnShow", function() PlaySound(SOUNDKIT.UI_PROFESSIONS_WINDOW_OPEN) end)
	f:HookScript("OnHide", function()
		PlaySound(SOUNDKIT.UI_PROFESSIONS_WINDOW_CLOSE)
		if not closing then C_TradeSkillUI.CloseTradeSkill() end
		closing, wanted = nil, nil
		if levelFiltered then levelFilter("") end
	end)
	Polestar.CloseOnEscape(NAME)
end

function M.Show()
	local p = profession()
	if not p then return end
	if not f then build() end
	if f.psProf ~= p.professionID then
		f.psProf = p.professionID
		sel, selKey, qty, query, target = lastSel[p.professionID], nil, 1, "", nil
		f.Search:SetText("")
	end
	closing = nil
	levelFilter(query) -- cleared as the window hid, its search kept
	refresh()
	f:Show()
end

function M.Enable()
	-- The game's crafting window ends the trade skill as it hides, so it
	-- cannot be closed under ours: the game's open is stopped instead, and
	-- ours opens on the same event (docs/CLIENT.md, rule 11).
	if GameEvent and GameEvent.UnregisterInternalEvent then GameEvent.UnregisterInternalEvent("TRADE_SKILL_SHOW") end
	Polestar.RegisterEvent("TRADE_SKILL_SHOW", function()
		wanted = true
		M.Show()
	end)
	Polestar.RegisterEvent("TRADE_SKILL_CLOSE", function()
		wanted = nil
		if f and f:IsShown() then
			closing = true
			f:Hide()
		end
	end)
	-- Bags, ranks and item names change in bursts: one redraw a frame.
	-- Spell cooldowns change with every cast: alone, only what shows one.
	local pending
	local function changed(event)
		if wanted and not (f and f:IsShown()) then return M.Show() end
		if not (f and f:IsShown()) then return end
		local queued = pending
		if event ~= "SPELL_UPDATE_COOLDOWN" then pending = refresh else pending = pending or paintCooldown end
		if queued then return end
		C_Timer.After(0, function()
			local paint = pending
			pending = nil
			if f:IsShown() and not (C_TradeSkillUI.IsDataSourceChanging and C_TradeSkillUI.IsDataSourceChanging()) then paint() end
		end)
	end
	Polestar.RegisterEvent("GUILD_RECIPE_KNOWN_BY_MEMBERS", guildRecipeKnown)
	for _, e in ipairs({ "TRADE_SKILL_LIST_UPDATE", "TRADE_SKILL_NAME_UPDATE", "BAG_UPDATE_DELAYED", "SKILL_LINES_CHANGED",
		"GET_ITEM_INFO_RECEIVED", "SPELL_UPDATE_COOLDOWN", "TRACKED_RECIPE_UPDATE", "PLAYER_EQUIPMENT_CHANGED" }) do
		Polestar.RegisterEvent(e, changed)
	end
end

-- Drawn again on a look or scheme switch while open (Core/Modules.lua, repaintWindows),
-- not while the data source changes under it (as changed's redraw).
function M.Repaint()
	if f and f:IsShown() and not (C_TradeSkillUI.IsDataSourceChanging and C_TradeSkillUI.IsDataSourceChanging()) then refresh() end
end

-- The stock window, for the button that switches back to ours (Core/WindowMenu.lua).
function M.stock() return ProfessionsFrame and not (ProfessionsFrame.BookPage and ProfessionsFrame.BookPage:IsShown()) and ProfessionsFrame end

ns.Module("crafting", M)
