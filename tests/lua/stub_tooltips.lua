-- Unit tooltips (Modules/Tooltips.lua): TooltipDataProcessor's post-calls and
-- GameTooltip:SetUnit as the client runs them (TooltipDataHandler.lua
-- InternalProcessInfo: the lines, the post-calls, then Show). A unit's lines
-- come from stub.tipLines[unit] = { { text, r, g, b }, ... } (the game's
-- text and colours, as C++ writes them); stub.units[unit] carries guild and
-- faction too, and its health (health, max) shows on the tooltip's stock bar
-- as the game's watch sets it. stub.tipItem(tt, link, id) fills an item's
-- tooltip the same way (its quality: stub.itemQuality[id]; its info:
-- stub.itemInfo[id] = { name, type, subType, equipLoc, level, icon }). The
-- post-calls get the lines as TooltipData lines too ({ leftText, leftColor,
-- type }: a tipLines entry's 5th field names its line type, "QuestTitle").
-- Call after preview.enableTooltips(): the lines are the preview's rows, each
-- shown as GameTooltipTextLeft<i>. The preview's tooltips take the tooltip
-- card's calls as the client does: SetPadding/ClearPadding (the lines move
-- down by the top padding, the tooltip grows), Get/SetMinimumWidth, and a
-- line's alpha and a font object of ours kept across a Show (the client's
-- Show does not repaint lines).

Enum.TooltipDataType = Enum.TooltipDataType or {}
Enum.TooltipDataType.Item = Enum.TooltipDataType.Item or 0
Enum.TooltipDataType.Unit = Enum.TooltipDataType.Unit or 2
for k, v in pairs({ UnitName = 2, QuestObjective = 8, SellPrice = 11, QuestTitle = 17, QuestPlayer = 18, ItemName = 22,
	FlavorText = 37, ItemBinding = 20, EquipSlot = 21, ItemLevel = 31, ItemSpellTriggerOnEquip = 45, UnitLevel = 47 }) do Enum.TooltipDataLineType[k] = v end
stub.Methods.SetIgnoreParentAlpha = stub.Methods.SetIgnoreParentAlpha or function(self, v) self.ignoreParentAlpha = v and true or false end
local posts = {}
TooltipDataProcessor = { AllTypes = "ALL" }
function TooltipDataProcessor.AddTooltipPostCall(kind, fn) posts[#posts + 1] = { kind = kind, fn = fn } end

PLAYER_FACTION_COLORS = { [0] = { r = 0.90, g = 0.05, b = 0.07 }, [1] = { r = 0.29, g = 0.33, b = 0.91 } }
ELITE, BOSS = "Elite", "Boss"
CORPSE, DEAD = CORPSE or "Corpse", DEAD or "Dead" -- GlobalStrings: the game's dead unit tooltip line, the unit frames' Dead
stub.tipLines = {}
-- Recent allies: stub.allies[guid] = true (UnitGUID is "guid-<name>" in stub_unitframes.lua).
stub.allies = {}
-- Not loaded at login (the game's Recent Allies list asks for it); a scene sets stub.alliesReady = true.
stub.alliesReady = false
C_RecentAllies = {
	IsSystemEnabled = function() return true end,
	IsRecentAllyDataReady = function() return stub.alliesReady end,
	IsRecentAllyByGUID = function(guid) return stub.allies[guid] == true end,
	-- Protected in the client (ADDON_ACTION_FORBIDDEN): any call fails the scene.
	TryRequestRecentAlliesData = function() error("called restricted TryRequestRecentAlliesData") end,
}

local faction = UnitFactionGroup
function UnitFactionGroup(unit)
	local d = stub.units[unit]
	if d and d.faction then return d.faction, d.faction end
	return faction(unit)
end
function GetGuildInfo(unit) local d = stub.units[unit] return d and d.guild end
function UnitRace(unit) local d = stub.units[unit] return d and d.race, d and d.race end
function UnitCreatureType(unit) local d = stub.units[unit] return d and d.creature end
function UnitIsUnit(a, b) return a == b or (stub.units[a] ~= nil and stub.units[a] == stub.units[b]) end

-- The aura buttons' tooltip style (Blizzard_AuraContainerInbound.lua): the last backdrop given, or "reset".
AuraContainerInbound = {
	SetTooltipBackdrop = function(o) stub.auraTip = o end,
	ResetTooltipStyle = function() stub.auraTip = "reset" end,
}

stub.itemQuality = {}
ITEM_QUALITY_COLORS = ITEM_QUALITY_COLORS or { [1] = { r = 1, g = 1, b = 1 }, [2] = { r = 0.12, g = 1, b = 0 }, [3] = { r = 0, g = 0.44, b = 0.87 }, [4] = { r = 0.64, g = 0.21, b = 0.93 } }
C_Item = C_Item or {}
function C_Item.GetItemQualityByID(id) return stub.itemQuality[id] end
stub.itemInfo = {}
function C_Item.GetItemInfo(id)
	local i = stub.itemInfo[id]
	if not i then return end
	return i.name, nil, stub.itemQuality[id], i.level, 1, i.type, i.subType, 1, i.equipLoc or "", i.icon
end
function C_Item.GetDetailedItemLevelInfo(id) local i = stub.itemInfo[id] return i and i.level end
function C_Item.GetItemIconByID(id) local i = stub.itemInfo[id] return i and i.icon end
INVTYPE_2HWEAPON, INVTYPE_WEAPON, ITEM_LEVEL_ABBR = "Two-Hand", "One-Hand", "iLvl"

-- The preview's tooltip (after preview.enableTooltips), taking the card's calls (see the top).
local function padded(tt)
	if tt.psPadded then return end
	tt.psPadded = true
	local show = tt.Show
	function tt.SetPadding(self, r, b, l, t) self.tipPad = { r or 0, b or 0, l or 0, t or 0 } end
	function tt.ClearPadding(self) self.tipPad = nil end
	function tt.GetPadding(self) local p = self.tipPad or { 0, 0, 0, 0 } return p[1], p[2], p[3], p[4] end
	function tt.GetMinimumWidth(self) return self.tipMinW or 0, false end
	function tt.Show(self)
		local alpha, kept = {}, {}
		for i, row in ipairs(self.tipPool or {}) do
			alpha[i] = { row.left.alpha, row.right.alpha }
			-- A line on a font object of ours (the card's roomy quest lines) keeps it: the client's Show lays it out by it.
			local fo = row.left:GetFontObject()
			if fo and fo ~= GameTooltipText and fo ~= GameTooltipHeaderText then
				kept[#kept + 1] = row.left
				row.left.SetFontObject = function() end
			end
		end
		show(self)
		for _, fs in ipairs(kept) do fs.SetFontObject = nil end
		for i, row in ipairs(self.tipPool or {}) do
			if alpha[i] then
				if alpha[i][1] then row.left:SetAlpha(alpha[i][1]) end
				if alpha[i][2] then row.right:SetAlpha(alpha[i][2]) end
			end
		end
		local p = self.tipPad
		if p then
			for _, row in ipairs(self.tipPool) do
				for _, fs in ipairs({ row.left, row.right }) do
					for _, pt in ipairs(fs.points) do pt.x, pt.y = pt.x + (pt.point == "TOPLEFT" and p[3] or -p[1]), pt.y - p[4] end
				end
			end
			self.width, self.height = self.width + p[1] + p[3], self.height + p[2] + p[4]
		end
	end
end
-- The TooltipData lines of what the tooltip shows (its rows), with each row's line type.
local function dataLines(tt, types)
	local out = {}
	for i, r in ipairs(tt.tipRows) do
		local t = types and types[i]
		out[i] = { leftText = r.left, leftColor = CreateColor(r.lc[1], r.lc[2], r.lc[3]), type = t and Enum.TooltipDataLineType[t[1]] or 0, completed = t and t[2] }
		if r.right then out[i].rightText, out[i].rightColor = r.right, CreateColor(r.rc[1], r.rc[2], r.rc[3]) end
	end
	return out
end

-- GameTooltip_OnShow's GameTooltip_CalculatePadding (GameTooltip.lua): with no
-- embedded item or bottom text it clears the padding, after the post-calls.
-- The stubs below call it as the client shows a filled tooltip.
function GameTooltip_CalculatePadding(tip)
	if tip.ClearPadding then tip:ClearPadding() end
end

local function post(tt, kind, data)
	for _, p in ipairs(posts) do
		if p.kind == kind or p.kind == TooltipDataProcessor.AllTypes then p.fn(tt, data) end
	end
end

function stub.tipItem(tt, link, id, more)
	padded(tt)
	tt:SetHyperlink(link)
	local types = { { "ItemName" } }
	for _, l in ipairs(more or {}) do
		-- { left, r, g, b, lineType, right, rr, rg, rb }: a double line when it has a right.
		if l[6] then tt:AddDoubleLine(l[1], l[6], l[2], l[3], l[4], l[7], l[8], l[9]) else tt:AddLine(l[1], l[2], l[3], l[4]) end
		types[#types + 1] = l[5] and { l[5] } or false
	end
	tt:Show() -- lays the rows out: their font strings
	for i, row in ipairs(tt.tipPool) do _G[tt:GetName() .. "TextLeft" .. i], _G[tt:GetName() .. "TextRight" .. i] = row.left, row.right end
	post(tt, Enum.TooltipDataType.Item, { type = Enum.TooltipDataType.Item, id = id, lines = dataLines(tt, types) })
	GameTooltip_CalculatePadding(tt)
	tt:Show()
end

-- What the post-calls wrote into the rows' font strings, back into the rows the preview lays out.
local function capture(tt)
	for i, r in ipairs(tt.tipRows) do
		local row = tt.tipPool[i]
		if row then
			r.left, r.lc = row.left:GetText(), { row.left:GetTextColor() }
			if r.right then r.right, r.rc = row.right:GetText(), { row.right:GetTextColor() } end
		end
	end
end
local function layout(tt)
	tt:Show()
	for i, row in ipairs(tt.tipPool) do _G[tt:GetName() .. "TextLeft" .. i], _G[tt:GetName() .. "TextRight" .. i] = row.left, row.right end
end

function stub.tipUnit(tt, unit)
	padded(tt)
	tt:ClearLines()
	for _, l in ipairs(stub.tipLines[unit]) do tt:AddLine(l[1], l[2], l[3], l[4]) end
	tt:Show() -- lays the rows out: their font strings
	tt.tipUnit = unit
	tt.IsForbidden = function() return false end
	tt.GetUnit = function(self) return UnitName(self.tipUnit), self.tipUnit end
	for i, row in ipairs(tt.tipPool) do _G[tt:GetName() .. "TextLeft" .. i], _G[tt:GetName() .. "TextRight" .. i] = row.left, row.right end
	-- The game's health watch (GameTooltipUnitHealthBarMixin:SetWatch): the bar shown at the unit's share.
	local d, bar = stub.units[unit], rawget(tt, "StatusBar")
	if type(bar) == "table" and d.health then
		if #bar.points == 0 then -- GameTooltip.xml's place: under the tooltip, 8 high
			bar:SetPoint("TOPLEFT", tt, "BOTTOMLEFT", 2, -1)
			bar:SetPoint("TOPRIGHT", tt, "BOTTOMRIGHT", -2, -1)
			bar:SetHeight(8)
		end
		bar:SetMinMaxValues(0, 1)
		bar:SetValue(d.health / (d.max or 1))
		bar:Show()
	end
	-- The client makes a line's font strings as it is added (GetLeftLine works at once): a
	-- line added by a post-call is laid out then, keeping what the post-calls wrote so far.
	local add, addDouble = tt.AddLine, tt.AddDoubleLine
	tt.AddLine = function(self, ...) capture(self) add(self, ...) layout(self) end
	tt.AddDoubleLine = function(self, ...) capture(self) addDouble(self, ...) layout(self) end
	local types = {}
	for i, l in ipairs(stub.tipLines[unit]) do types[i] = { l[5] or (i == 1 and "UnitName"), l[6] } end
	post(tt, Enum.TooltipDataType.Unit, { type = Enum.TooltipDataType.Unit, lines = dataLines(tt, types) })
	tt.AddLine, tt.AddDoubleLine = add, addDouble
	capture(tt)
	GameTooltip_CalculatePadding(tt)
	tt:Show()
end
