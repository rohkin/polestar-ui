-- The Loot (docs/windows/loot.md): a small Polestar panel for the open loot.
-- The stock LootFrame ends the loot as it hides (CloseLoot), so it is never
-- opened: its own LOOT_OPENED is unregistered (docs/CLIENT.md, rule 15's
-- exception) and ours opens on it. LootSlot is plain Lua, not protected.
-- Auto-loot (the CVar and its modifier) is the game's: it loots the slots
-- itself and ours shows them clearing, as the stock window. Group rolls
-- (GroupLootFrame) and the bind and roll confirms (StaticPopups shown by
-- GameEvent) stay the game's. Master loot's menu is ours: the stock one reads
-- the clicked slot off LootFrame, which only the stock row writes.

local ADDON, ns = ...
local W = Polestar.Widgets
local Theme = Polestar.Theme

local NAME = "PolestarUILoot"
local WIDTH, ROW_H, ICON, TOP, PAD = 240, 40, 32, 52, 12

local secret = issecretvalue or function() return false end

local f
local rows, cleared = {}, {}
local picked -- the slot last clicked, for master loot's menu (the stock LootFrame.selectedSlot)
local asked -- our confirm, closed with the window
local ended -- the game closed the loot: hiding ours must not close it again
local sample -- shown as a sample while Move frames is open: no loot behind it
local M = { reloadOff = true }

local function enter(r)
	if sample then return end
	local t = ns.Clean(GetLootSlotType(r.psSlot))
	if t ~= Enum.LootSlotType.Item and t ~= Enum.LootSlotType.Currency then return end
	GameTooltip:SetOwner(r, "ANCHOR_RIGHT")
	if t == Enum.LootSlotType.Currency then GameTooltip:SetLootCurrency(r.psSlot) else GameTooltip:SetLootItem(r.psSlot) end
	GameTooltip:Show()
	-- The dress-up cursor while its modifier is down, as the stock row.
	if CursorUpdate then CursorUpdate(r) end
end

local function leave()
	W.HideTooltip()
	if ResetCursor then ResetCursor() end
end

-- As the stock row's OnUpdate: the tooltip again while it is ours (a
-- modifier pressed shows the comparison), and the cursor kept in step.
local function update(r)
	if sample then return end
	if GameTooltip:GetOwner() ~= r then return end
	enter(r)
	if CursorOnUpdate then CursorOnUpdate(r) end
end

-- As the stock row: a modified click links (Polestar's HandleModifiedItemClick hook sees it), else loots.
local function click(r)
	if sample then return end
	if IsModifiedClick() then return HandleModifiedItemClick(ns.Clean(GetLootSlotLink(r.psSlot))) end
	picked = r.psSlot
	LootSlot(r.psSlot)
end

-- Master loot (GroupLootFrame_OnLoad's menu, the gamepad one with the
-- candidates in it): Assign Loot, by class in a raid, and Request Roll. An
-- item of the threshold quality or better asks first (CONFIRM_LOOT_DISTRIBUTION).
-- `live()`: the loot asked about is still open with the item in it.
local function give(slot, p, live)
	if not live() then return end
	local _, name, _, _, q = GetLootSlotInfo(slot)
	name, q = ns.Clean(name), ns.Clean(q)
	local min = Constants and Constants.LootConsts and Constants.LootConsts.MasterLootQualityThreshold or 2
	if not (q and q >= min) then return GiveMasterLoot(slot, p.index) end
	local col = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
	local item = col and col.hex and (col.hex .. (name or "") .. "|r") or name or ""
	asked = { title = MASTER_LOOTER or "Master Looter", text = (CONFIRM_LOOT_DISTRIBUTION or "You wish to assign %s to %s. Is this correct?"):format(item, p.name),
		action = YES or "Yes", onAccept = function() if live() then GiveMasterLoot(slot, p.index) end end }
	W.Modal(asked)
end
local function masterMenu()
	local slot, loot, players = picked, cleared, {}
	local r -- the row the slot is on now: one cleared above it moved it up
	for _, x in ipairs(rows) do if slot and x:IsShown() and x.psSlot == slot then r = x end end
	if not (r and f:IsShown()) then return end
	local function live() return loot == cleared and not loot[slot] end -- `cleared` is a new table per loot
	for i = 1, MAX_RAID_MEMBERS or 40 do
		local name, class, className = GetMasterLootCandidate(slot, i)
		if name then players[#players + 1] = { index = i, name = name, class = class or "", className = className } end
	end
	table.sort(players, function(a, b) if a.class == b.class then return a.name < b.name end return a.class < b.class end)
	MenuUtil.CreateContextMenu(r, function(_, root)
		root:SetTag("MENU_GROUP_LOOT")
		root:CreateTitle(MASTER_LOOTER or "Master Looter")
		local assign = root:CreateButton(ASSIGN_LOOT or "Assign Loot")
		local list, class = assign, nil
		for _, p in ipairs(players) do
			if IsInRaid() and p.class ~= class then
				class = p.class
				list = assign:CreateButton(ns.ClassText(p.className, p.class), function() end)
			end
			list:CreateButton(ns.ClassText(p.className, p.name), function() give(slot, p, live) end)
		end
		root:CreateButton(REQUEST_ROLL or "Request Roll", function() if live() then DoMasterLootRoll(slot) end end)
	end)
end

local function newRow(n)
	local r = CreateFrame("Button", nil, f)
	r:SetSize(WIDTH - 2 * PAD + 8, ROW_H)
	r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	W.Hover(r)
	r.Well = ns.ItemWell(r, ICON)
	r.Well:SetPoint("LEFT", r, "LEFT", 4, 0)
	-- A quest item's mark over its icon, as the stock IconQuestTexture.
	r.Quest = r.Well:CreateTexture(nil, "OVERLAY")
	r.Quest:SetAllPoints(r.Well)
	r.Name = W.Text(r, "label", "text")
	-- A name the client hands over secret (combat) goes in a string on a game
	-- font: ours take no secret (docs/CLIENT.md, rule 3).
	r.Raw = r:CreateFontString(nil, "ARTWORK")
	r.Raw:SetFontObject(GameFontNormal)
	-- The quality under the name, as the stock tag ("Uncommon").
	r.Quality = W.Text(r, "small", "textMuted")
	r.Quality:SetPoint("TOPLEFT", r.Well, "RIGHT", 10, -2)
	for _, t in ipairs({ r.Name, r.Raw, r.Quality }) do
		t:SetPoint("RIGHT", r, "RIGHT", -4, 0)
		t:SetJustifyH("LEFT")
	end
	r:SetScript("OnClick", click)
	r:SetScript("OnEnter", enter)
	r:SetScript("OnLeave", leave)
	r:SetScript("OnUpdate", update)
	rows[n] = r
	return r
end

-- The sample's slots, as GetLootSlotInfo answers.
local SAMPLE = {
	{ "Interface\\Icons\\INV_Misc_Coin_02", "4 Silver\n12 Copper", 0, nil, 0, false, false, nil, nil, true },
	{ "Interface\\Icons\\INV_Sword_04", "Worn Shortsword", 1, nil, 2 },
	{ "Interface\\Icons\\INV_Fabric_Linen_01", "Linen Cloth", 3, nil, 1 },
}

local function paint()
	f.Title:SetText(not sample and IsFishingLoot() and "Fishing" or "Loot")
	local n = 0
	for slot = 1, sample and #SAMPLE or GetNumLootItems() do
		local icon, name, count, currencyID, quality, locked, isQuestItem, questID, isActive, isCoin
		if sample then icon, name, count, currencyID, quality, locked, isQuestItem, questID, isActive, isCoin = unpack(SAMPLE[slot], 1, 10)
		else icon, name, count, currencyID, quality, locked, isQuestItem, questID, isActive, isCoin = GetLootSlotInfo(slot) end
		if (secret(icon) or icon) and (sample or not cleared[slot]) then
			n = n + 1
			local r = rows[n] or newRow(n)
			r.psSlot = slot
			r:SetPoint("TOPLEFT", f, "TOPLEFT", PAD - 4, -(TOP + (n - 1) * ROW_H))
			isCoin = ns.Clean(isCoin)
			-- A currency container shows what it holds, as the stock row.
			if ns.Clean(currencyID) and CurrencyContainerUtil and not (secret(name) or secret(count) or secret(quality) or secret(icon)) then
				name, icon, count, quality = CurrencyContainerUtil.GetCurrencyContainerInfo(currencyID, count, name, icon, quality)
			end
			quality = not isCoin and ns.Clean(quality) or nil
			ns.PaintItem(r.Well, { icon = icon, quality = quality, count = ns.Num(count), unusable = ns.Clean(locked) })
			questID = ns.Clean(questID)
			-- The stock row's own art (TEXTURE_ITEM_QUEST_BANG / _BORDER).
			local mark = questID and not ns.Clean(isActive) and TEXTURE_ITEM_QUEST_BANG or (questID or ns.Clean(isQuestItem)) and TEXTURE_ITEM_QUEST_BORDER or nil
			r.Quest:SetTexture(mark)
			r.Quest:SetShown(mark ~= nil)
			local tag = quality and _G["ITEM_QUALITY" .. quality .. "_DESC"]
			r.Quality:SetText(tag or "")
			-- The name over its tag, else in the row's middle. A coin slot's name
			-- is the game's money text, a line per coin ("1 Silver\n50 Copper").
			local text = secret(name) and r.Raw or r.Name
			for _, t in ipairs({ r.Name, r.Raw }) do
				t:ClearAllPoints()
				t:SetPoint("RIGHT", r, "RIGHT", -4, 0)
				if tag then t:SetPoint("BOTTOMLEFT", r.Well, "RIGHT", 10, 1) else t:SetPoint("LEFT", r.Well, "RIGHT", 10, 0) end
				t:SetWordWrap(isCoin and true or false)
				t:SetShown(t == text)
			end
			text:SetText(name or "")
			if text == r.Name then
				W.Uncolor(r.Name)
				local qr, qg, qb = ns.QualityRGB(quality)
				if qr then r.Name:SetTextColor(Theme.Legible(qr, qg, qb)) else W.Color(r.Name, "text") end
			end
			r:Show()
		end
	end
	for i = n + 1, #rows do rows[i]:Hide() end
	f:SetHeight(TOP + math.max(n, 1) * ROW_H + PAD)
end

local function underMouse() return GetCVarBool("lootUnderMouse") end
local placed -- ns.Place's: puts it where the layout keeps it

local function build()
	f = CreateFrame("Frame", NAME, UIParent)
	f:SetWidth(WIDTH)
	f:SetFrameStrata("HIGH")
	f:SetClampedToScreen(true)
	f:EnableMouse(true)
	-- The title a game-art look writes in its title bar (ns.WindowTitle), set before the first paint.
	f.psTitle = "Loot"
	Theme.Skin(f, "window")
	f.Title = W.Text(f, "heading", "text")
	f.Title:SetPoint("TOPLEFT", f, "TOPLEFT", PAD + 4, -18)
	f.Close = W.IconButton(f, "close", 28, "Close", function() f:Hide() end, 14)
	f.Close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -10, -10)
	f.psRows = rows
	f:Hide()
	f:SetScript("OnHide", function()
		if not (ended or sample) then CloseLoot() end
		ended, sample = nil, nil
		cleared, picked = {}, nil
		ns.CloseModal(asked)
	end)
	Polestar.CloseOnEscape(NAME)
	placed = ns.Place(NAME, f, { label = "Loot window", scaled = true, page = "loot", enabled = function() return not underMouse() end,
		size = function() return WIDTH * ns.PlaceScale(NAME), (TOP + 4 * ROW_H) * ns.PlaceScale(NAME) end,
		default = function() return "TOPLEFT", "TOPLEFT", 16, -116 end })
end

-- Its place per Edit Mode layout (ns.Place, Movers.lua): the stock
-- default (a UI panel in the left slot) until moved with Move frames (/pui
-- move); with lootUnderMouse at the cursor instead, as LootFrameMixin:Open
-- places the stock one (no box then).

-- Upgrading from 0.3 (Movers.lua's migration): the stock LootFrame's Edit Mode
-- place, which ours followed then, becomes ours once (read off it, never written).
local function seed()
	PolestarUIDB.lootSeed = nil
	local L = LootFrame
	if ns.Placed(NAME) or not (L and L.systemInfo and L.systemInfo.isInDefaultPosition == false and L:GetPoint(1)) then return end
	local p, rel, rp, x, y = L:GetPoint(1)
	if rel and rel ~= UIParent then return end
	local k = L:GetEffectiveScale() / UIParent:GetEffectiveScale()
	ns.SetPlace(NAME, p, rp, x * k, y * k)
end

local function place()
	if PolestarUIDB.lootSeed then seed() end
	placed()
	if not underMouse() then return end
	local x, y = GetCursorPosition()
	local s = f:GetEffectiveScale()
	f:ClearAllPoints()
	f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / s - 30, math.max(y / s + 50, 350))
end

-- While Move frames is open, the sample at its place (title and a few rows),
-- unless real loot shows; at the cursor (lootUnderMouse) it has no box, so no sample.
local function showSample(on)
	if not f then return end
	if on and not f:IsShown() and not underMouse() and ns.Enabled("loot") then
		sample = true
		placed()
		paint()
		f:Show()
	elseif not on and sample then
		f:Hide()
	end
end

-- Shown on the game's LOOT_OPENED (else only as Move frames' sample).
function M.Show()
	if not f then build() end
	sample = nil
	place()
	paint()
	f:Show()
	f:Raise()
end

function M.Enable()
	if not f then build() end
	-- The stock window's own open, stopped (docs/CLIENT.md, rule 15's exception).
	if LootFrame then LootFrame:UnregisterEvent("LOOT_OPENED") end
	Polestar.RegisterEvent("LOOT_OPENED", function(_, _, fromItem)
		cleared, ended, picked = {}, nil, nil
		M.Show()
		if fromItem then PlaySound(SOUNDKIT.UI_CONTAINER_ITEM_OPEN)
		elseif IsFishingLoot() then PlaySound(SOUNDKIT.FISHING_REEL_IN)
		elseif GetNumLootItems() == 0 then PlaySound(SOUNDKIT.LOOT_WINDOW_OPEN_EMPTY) end
	end)
	-- The stock GroupLootFrame opens its own menu first (at the cursor, with
	-- no slot to act on); ours, a frame later, takes its place.
	Polestar.RegisterEvent("OPEN_MASTER_LOOT_LIST", function() C_Timer.After(0, masterMenu) end)
	Polestar.RegisterEvent("LOOT_SLOT_CLEARED", function(_, slot)
		cleared[slot] = true
		if f:IsShown() then paint() end
	end)
	Polestar.RegisterEvent("LOOT_SLOT_CHANGED", function() if f:IsShown() then paint() end end)
	Polestar.RegisterEvent("LOOT_CLOSED", function()
		if not f:IsShown() or sample then return end
		ended = true
		f:Hide()
		showSample(ns.Moving())
	end)
	ns.OnMoveMode(showSample)
end

-- The stock window, for the button that switches back to ours (Core/WindowMenu.lua).
function M.stock() return LootFrame and LootFrame:IsShown() and LootFrame end

ns.Module("loot", M)
