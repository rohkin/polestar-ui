--@ title: Tooltips: item head lines
--@ roots: GameTooltip, ShoppingTooltip1, PolestarUITestTip
--@ stubs: stub_tooltips.lua
-- A quest reward choice's item (the Quest dialog's reward button: GameTooltip, shown after the fill, so GameTooltip_OnShow's padding pass runs after the post-calls) as a card: every game line of its head faded under ours (the name, the bind line and "Unique" as rows, the slot line as pills in its own colours: Mail red, can't wear), the room kept after the game's padding pass; the game's lines from the armour on, durability, the price, and the reward's own line under them. Beside it the comparison ("Equipped", Soulbound, Feet and Cloth pills), and under them a quest item with no slot line: its bind line a row, no slot pills; with no slot line to end the head, an untyped line (Unique) stays the game's.
local s = stub.withShoppingTooltip()
PolestarUI.Switch("tooltips", true)
preview.enableTooltips()
stub.itemQuality[31] = 2
stub.itemQuality[32] = 1
stub.itemQuality[33] = 1
stub.itemInfo[31] = { name = "Cryptwalker Boots", type = "Armor", subType = "Mail", equipLoc = "INVTYPE_FEET", level = 12, icon = 134400 }
stub.itemInfo[32] = { name = "Apprentice's Boots", type = "Armor", subType = "Cloth", equipLoc = "INVTYPE_FEET", level = 1, icon = 134400 }
stub.itemInfo[33] = { name = "Darkhound Blood", type = "Quest", subType = "Quest", equipLoc = "", level = 1, icon = 134400 }
local function card(tip)
	local texts, caps = {}, 0
	local frames = {}
	for _, f in ipairs({ tip.NineSlice:GetChildren() }) do frames[#frames + 1] = f for _, c in ipairs({ f:GetChildren() }) do frames[#frames + 1] = c end end
	for _, f in ipairs(frames) do
		for _, r in ipairs({ f:GetRegions() }) do
			if r:IsShown() and r.GetText and r:GetText() then texts[r:GetText()] = r end
			if r:IsShown() and r.GetTexture and tostring(r:GetTexture()):find("disc%-32") then caps = caps + 1 end
		end
	end
	return texts, caps
end
local o = CreateFrame("Frame", nil, UIParent)
o:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 0, -60)
o:SetSize(1, 1)
local t = GameTooltip
t:SetOwner(o, "ANCHOR_RIGHT")
stub.tipItem(t, "|cff1eff00|Hitem:31|h[Cryptwalker Boots]|h|r", 31, {
	{ "Binds when picked up", 1, 1, 1, "ItemBinding" }, { "Unique", 1, 1, 1 },
	{ "Feet", 1, 1, 1, "EquipSlot", "Mail", 1, 0.125, 0.125 }, { "61 Armor", 1, 1, 1 }, { "Durability 30 / 30", 1, 1, 1 },
	{ "Sell Price: 34c", 1, 1, 1, "SellPrice" }, { "Click to choose this reward.", 0.5, 0.5, 0.5 } })
for i = 1, 4 do assert(_G["GameTooltipTextLeft" .. i]:GetAlpha() == 0, "head line " .. i .. " not faded") end
assert(GameTooltipTextRight4:GetAlpha() == 0 and GameTooltipTextLeft5:GetAlpha() == 1, "the slot line's right or the armour line")
assert(select(4, t:GetPadding()) > 0, "the game's padding pass took the head's room")
local texts, caps = card(t)
assert(texts["Binds when picked up"] and texts.Unique and texts.Feet and texts.Mail and caps == 6, "the head's rows or pills")
assert(texts.Mail:GetTextColor() == 1 and select(2, texts.Mail:GetTextColor()) == 0.125, "the subtype pill lost the game's red")
-- The comparison: Soulbound a row, the slot line as pills.
s:SetOwner(t, "ANCHOR_NONE")
s:ClearAllPoints()
s:SetPoint("TOPLEFT", t, "TOPRIGHT", 4, -24)
s.CompareHeader:Show()
s.CompareHeader.Label:SetText("Equipped")
s.CompareHeader:SetWidth(s.CompareHeader.Label:GetStringWidth() + 30)
stub.tipItem(s, "|cffffffff|Hitem:32|h[Apprentice's Boots]|h|r", 32, {
	{ "Soulbound", 1, 1, 1, "ItemBinding" }, { "Feet", 1, 1, 1, "EquipSlot", "Cloth", 1, 1, 1 }, { "2 Armor", 1, 1, 1 }, { "Durability 8 / 16", 1, 1, 1 } })
local st = card(s)
assert(st.Soulbound and st.Feet and st.Cloth and ShoppingTooltip1TextLeft3:GetAlpha() == 0 and ShoppingTooltip1TextLeft4:GetAlpha() == 1, "the comparison's head")
-- A quest item: no slot line, no slot pills.
local a = CreateFrame("GameTooltip", "PolestarUITestTip", UIParent)
stub.tooltipArt(a)
a.StatusBar = false
a:SetOwner(o, "ANCHOR_BOTTOMRIGHT", 0, -220)
stub.tipItem(a, "|cffffffff|Hitem:33|h[Darkhound Blood]|h|r", 33, { { "Quest Item", 1, 1, 1, "ItemBinding" }, { "Unique (20)", 1, 1, 1 } })
local q, qc = card(a)
assert(q["Quest Item"] and not q["Unique (20)"] and qc == 0 and PolestarUITestTipTextLeft2:GetAlpha() == 0 and PolestarUITestTipTextLeft3:GetAlpha() == 1, "the quest item's head")
