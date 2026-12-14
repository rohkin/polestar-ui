--@ title: Tooltips: item quality
--@ roots: GameTooltip, ShoppingTooltip1, PolestarUITestTip
--@ stubs: stub_tooltips.lua
-- An epic item's tooltip as a card: the game's head lines (name, bind, slot) faded under ours (the icon, the name in its quality colour, pills: item level and the slot line's slot and type, the bind line a row) in the tooltip's top padding, a divider above the game's lines and above each section (its effects, its flavour text, its price); the border in its quality colour; beside it the comparison, a rare item, its border and its "Equipped" plate's in blue. Under them a tooltip the module never named (an addon's, GameTooltipTemplate) takes the look on its first fill, a common item: the Frames look's border. Hidden, the border is the Frames look's again. The aura buttons' tooltip takes our ground and edge through AuraContainerInbound, repainted on a scheme change and given back when switched off.
local s = stub.withShoppingTooltip()
PolestarUI.Switch("tooltips", true)
preview.enableTooltips()
stub.itemQuality[19019], stub.itemQuality[2244], stub.itemQuality[25] = 4, 3, 1
stub.itemInfo[19019] = { name = "Thunderfury, Blessed Blade of the Windseeker", type = "Weapon", subType = "Sword", equipLoc = "INVTYPE_WEAPON", level = 80, icon = 134400 }
stub.itemInfo[2244] = { name = "Krol Blade", type = "Weapon", subType = "Sword", equipLoc = "INVTYPE_2HWEAPON", level = 63, icon = 134400 }
stub.itemInfo[25] = { name = "Worn Shortsword", type = "Weapon", subType = "Sword", equipLoc = "INVTYPE_WEAPON", level = 2, icon = 134400 }
local TF = { { "Binds when picked up", 1, 1, 1, "ItemBinding" }, { "One-Hand", 1, 1, 1, "EquipSlot", "Sword", 1, 1, 1 }, { "44 - 84 Damage", 1, 1, 1 }, { "+5 Agility", 1, 1, 1 },
	{ "Equip: Chance on hit to blast your enemy with lightning.", 0.12, 1, 0, "ItemSpellTriggerOnEquip" },
	{ "\"The blade of the Windlord.\"", 1, 0.82, 0, "FlavorText" }, { "Sell Price: 25g", 1, 1, 1, "SellPrice" } }
-- What the card draws: its shown strings by text, its pills' caps, its dividers.
local function card(tip)
	local texts, caps, seps = {}, 0, 0
	local frames = {}
	for _, f in ipairs({ tip.NineSlice:GetChildren() }) do frames[#frames + 1] = f for _, c in ipairs({ f:GetChildren() }) do frames[#frames + 1] = c end end
	for _, f in ipairs(frames) do
		for _, r in ipairs({ f:GetRegions() }) do
			if r:IsShown() and r.GetText and r:GetText() then texts[r:GetText()] = r end
			if r:IsShown() and r.GetTexture and tostring(r:GetTexture()):find("disc%-32") then caps = caps + 1 end
			if r:IsShown() and r.width == 4096 then seps = seps + 1 end
		end
	end
	return texts, caps, seps
end
local function edge(f) for _, t in ipairs({ f:GetRegions() }) do local l, sub = t:GetDrawLayer()
if l == "BORDER" and sub == 7 and t:IsShown() then return t:GetVertexColor() end end end
local function near(a, b) return math.abs(a - b) < 0.002 end
local function quality(f, q) local r, g, b = edge(f) local c = ITEM_QUALITY_COLORS[q]
return near(r, c.r) and near(g, c.g) and near(b, c.b) end
local o = CreateFrame("Frame", nil, UIParent)
o:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 0, -60)
o:SetSize(1, 1)
local t = GameTooltip
t:SetOwner(o, "ANCHOR_RIGHT")
stub.tipItem(t, "|cffa335ee|Hitem:19019|h[Thunderfury, Blessed Blade of the Windseeker]|h|r", 19019, TF)
assert(quality(t.NineSlice, 4), "the epic item's border is not purple")
local texts, caps, seps = card(t)
local name, epic = texts["Thunderfury, Blessed Blade of the Windseeker"], ITEM_QUALITY_COLORS[4]
assert(name and near(select(1, name:GetTextColor()), epic.r) and near(select(3, name:GetTextColor()), epic.b), "the card's name is not in its quality colour")
assert(texts["iLvl 80"] and texts["One-Hand"] and texts.Sword and caps == 6 and texts["Binds when picked up"], "the item's pills or bind row")
assert(GameTooltipTextLeft3:GetAlpha() == 0 and GameTooltipTextRight3:GetAlpha() == 0 and GameTooltipTextLeft4:GetAlpha() == 1 and select(4, t:GetPadding()) > 0, "the head lines not faded under the head")
assert(seps == 4, "not a divider under the head and above each section: " .. seps)
-- The comparison: its border and its plate's.
local h = s.CompareHeader
s:SetOwner(t, "ANCHOR_NONE")
s:ClearAllPoints()
s:SetPoint("TOPLEFT", t, "TOPRIGHT", 4, -24)
h:Show()
h.Label:SetText("Equipped")
h:SetWidth(h.Label:GetStringWidth() + 30)
stub.tipItem(s, "|cff0070dd|Hitem:2244|h[Krol Blade]|h|r", 2244, { { "Two-Hand", 1, 1, 1, "EquipSlot", "Sword", 1, 1, 1 }, { "+15 Strength", 1, 1, 1 } })
assert(quality(s.NineSlice, 3) and quality(h, 3), "the rare comparison's border or plate is not blue")
-- An addon's own tooltip, never named: the look on its first fill; a common item keeps the Frames look's edge.
local a = CreateFrame("GameTooltip", "PolestarUITestTip", UIParent)
stub.tooltipArt(a)
a.StatusBar = false
a:SetOwner(o, "ANCHOR_BOTTOMRIGHT", 0, -200)
stub.tipItem(a, "|cffffffff|Hitem:25|h[Worn Shortsword]|h|r", 25, { { "One-Hand", 1, 1, 1, "EquipSlot", "Sword", 1, 1, 1 } })
assert(a.NineSlice.Center:GetAlpha() == 0, "an unnamed tooltip did not take the look")
local fr, fg, fb = edge(a.NineSlice)
local wr, wg, wb = select(2, PolestarUI.HUD.Edge(PolestarUI.HUD.FRAMES))
assert(near(fr, wr) and near(fg, wg) and near(fb, wb), "a common item's border is not the Frames look's")
-- Hidden (a style reset while hidden), the tint is gone; shown again with an item, back.
t:Hide()
SharedTooltip_SetBackdropStyle(t, nil)
local hr, hg, hb = edge(t.NineSlice)
assert(near(hr, wr) and near(hg, wg) and near(hb, wb), "the quality border outlived the hide")
assert(GameTooltipTextLeft1:GetAlpha() == 1 and t.tipPad == nil and select(2, card(t)) == 0, "the card outlived the hide")
t:SetOwner(o, "ANCHOR_RIGHT")
stub.tipItem(t, "|cffa335ee|Hitem:19019|h[Thunderfury, Blessed Blade of the Windseeker]|h|r", 19019, TF)
assert(quality(t.NineSlice, 4), "the quality border did not come back")
-- The aura tooltip: our ground and edge, given back when off.
local A = stub.auraTip
assert(type(A) == "table" and A.backdropInfo.bgFile:find("white") and A.centerColor, "the aura tooltip is not styled")
local before = { A.centerColor:GetRGB() }
Polestar.Set("ui.scheme", "graphite")
local after = { stub.auraTip.centerColor:GetRGB() }
assert(before[1] ~= after[1] or before[3] ~= after[3], "the aura tooltip did not follow the scheme")
PolestarUI.Switch("tooltips", false)
assert(stub.auraTip == "reset", "the aura tooltip is not the game's when off")
PolestarUI.Switch("tooltips", true)
Polestar.Set("ui.scheme", "dusk")
-- Filled again for the picture (switching off took the cards down).
stub.tipItem(t, "|cffa335ee|Hitem:19019|h[Thunderfury, Blessed Blade of the Windseeker]|h|r", 19019, TF)
stub.tipItem(s, "|cff0070dd|Hitem:2244|h[Krol Blade]|h|r", 2244, { { "Two-Hand", 1, 1, 1, "EquipSlot", "Sword", 1, 1, 1 }, { "+15 Strength", 1, 1, 1 } })
stub.tipItem(a, "|cffffffff|Hitem:25|h[Worn Shortsword]|h|r", 25, { { "One-Hand", 1, 1, 1, "EquipSlot", "Sword", 1, 1, 1 } })
