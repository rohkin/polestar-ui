--@ title: Tooltips: a player
--@ roots: GameTooltip, PolestarUITestTip
--@ stubs: stub_tooltips.lua
-- A player's unit tooltip as a card: the game's head lines faded (their text kept), ours in the tooltip's top padding: the portrait, the name in the class colour, the level by difficulty at the right, pills (race, class in its class colour), the guild as <Guild> in guild green and the faction in the Horde's colour, our health bar in the class colour in the head (the game's bar faded under the tooltip, ours following its fill), then a divider over a "Target:" footer naming the target in its colour; the border in the class colour. Under it Forever's layout, a recent ally: the name light blue (over the class colour), the class line faded into a pill, and the player as the target: "You".
PolestarUI.Switch("tooltips", true)
preview.enableTooltips()
stub.units.mouseover = { name = "Thrall", level = 27, class = "SHAMAN", player = true, reaction = 5, guild = "Earthen Ring", faction = "Horde", health = 60, max = 100, race = "Orc" }
stub.units.player = { name = "Testchar", level = 24, class = "WARRIOR", player = true }
stub.units.mouseovertarget = { name = "Kurdran", level = 27, class = "WARRIOR", player = true, reaction = 2 }
stub.tipLines.mouseover = { { "Thrall", 1, 1, 1 }, { "Earthen Ring", 1, 1, 1 }, { "Level 27 Orc Shaman (Player)", 1, 1, 1 }, { "Horde", 1, 1, 1 } }
local o = CreateFrame("Frame", nil, UIParent)
o:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 0, -60)
o:SetSize(1, 1)
GameTooltip:SetOwner(o, "ANCHOR_RIGHT")
stub.tipUnit(GameTooltip, "mouseover")
local function line(i) return GameTooltip.tipRows[i] end
-- What the card draws: its shown strings by text (text -> font string), its shown pill caps.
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
local sh = RAID_CLASS_COLORS.SHAMAN
local texts, caps = card(GameTooltip)
local function colour(fs, c) local r, g, b = fs:GetTextColor() return math.abs(r - c.r) < 0.002 and math.abs(g - c.g) < 0.002 and math.abs(b - c.b) < 0.002 end
assert(texts.Thrall and colour(texts.Thrall, sh), "the card's name is not in its class colour")
assert(texts["27"] and texts.Orc and texts.Shaman and colour(texts.Shaman, sh), "the level or pills are missing")
assert(caps == 4, "not two pills: " .. caps)
assert(texts["<Earthen Ring>"] and texts["<Earthen Ring>"]:GetTextColor() == 0.25 and texts.Horde and texts.Horde:GetTextColor() == 0.90, "the guild or faction row is not coloured")
-- The game's head lines: faded, their text the game's (addons read them).
for i = 1, 4 do assert(_G["GameTooltipTextLeft" .. i]:GetAlpha() == 0, "head line " .. i .. " not faded") end
assert(line(1).left == "Thrall" and line(3).left == "Level 27 Orc Shaman (Player)", "a head line's text changed")
local _, _, _, top = GameTooltip:GetPadding()
assert(top > 0, "no room made for the head")
assert(line(6) and line(6).left == "Target:" and line(6).right == "Kurdran" and line(6).rc[1] == RAID_CLASS_COLORS.WARRIOR.r and GameTooltipTextLeft6:GetAlpha() == 1, "no target footer: " .. tostring(line(6) and line(6).left))
-- The border in the class colour; our bar in the head in it, its right edge carried from the game's fill.
local function edgeRGB(tip) for _, t in ipairs({ tip.NineSlice:GetRegions() }) do local l, s = t:GetDrawLayer()
if l == "BORDER" and s == 7 and t:IsShown() then return t:GetVertexColor() end end end
local er, eg, eb = edgeRGB(GameTooltip)
assert(er == sh.r and eg == sh.g and eb == sh.b, "the border is not the class colour")
local bar = GameTooltip.StatusBar
local ours = bar:GetChildren()
local hp
for _, t in ipairs({ ours:GetRegions() }) do if t:GetDrawLayer() == "ARTWORK" then hp = t end end
local hr, hg, hb = hp:GetVertexColor()
assert(hp:IsShown() and hr == sh.r and hb == sh.b, "our health fill is not in the class colour")
assert(bar:GetAlpha() == 0 and ours.ignoreParentAlpha and ours.points[1].rel == GameTooltip, "our bar is not in the head over the faded game's")
local edge = ours:GetChildren()
assert(edge.points[2].rel == bar:GetStatusBarTexture(), "our fill does not follow the game's")
stub.units.focus = { name = "Hard", surname = "Rohk", guid = "guid-Hard Rohk", level = 20, class = "WARRIOR", player = true, reaction = 5, guild = "Clan Fieldmountain", faction = "Horde", race = "Troll" }
stub.tipLines.focus = { { "Hard Rohk", 1, 1, 1 }, { "Clan Fieldmountain", 1, 1, 1 }, { "Level 20 Troll (Player)", 1, 1, 1 }, { "Warrior", 1, 1, 1 }, { "Horde", 1, 1, 1 } }
stub.allies["guid-Hard Rohk"] = true
local t = CreateFrame("GameTooltip", "PolestarUITestTip", UIParent, "GameTooltipTemplate")
stub.tooltipArt(t) -- an addon's GameTooltipTemplate: the look on its first fill
t:SetOwner(o, "ANCHOR_BOTTOMRIGHT", 0, -170)
-- Until the game loads the allies (we never request them: restricted) the name is in its class colour.
stub.tipUnit(t, "focus")
assert(card(t)["Hard Rohk"] and colour(card(t)["Hard Rohk"], RAID_CLASS_COLORS.WARRIOR), "an ally lit before the data is ready") -- Forever's surname joined to the name
stub.alliesReady = true
stub.tipUnit(t, "focus")
local tt = card(t)
assert(colour(tt["Hard Rohk"], { r = 0.510, g = 0.773, b = 1.0 }), "a recent ally's name is not light blue")
assert(tt.Troll and tt.Warrior and tt.Warrior:GetFontObject() == GameTooltipTextSmall and tt["<Clan Fieldmountain>"] and PolestarUITestTipTextLeft4:GetAlpha() == 0, "Forever's class line not a pill")
-- The player as the target: "You".
stub.units.focustarget = stub.units.player
stub.tipUnit(t, "focus")
assert(t.tipRows[7] and t.tipRows[7].right == "You", "the player as the target is not You")
-- Hidden, the card is down: the border the Frames look's, the lines, padding and the game's bar back.
GameTooltip:Hide()
SharedTooltip_SetBackdropStyle(GameTooltip, nil)
local br = edgeRGB(GameTooltip)
assert(br ~= sh.r, "the class border outlived the hide")
local _, hidden = card(GameTooltip)
assert(hidden == 0 and GameTooltipTextLeft1:GetAlpha() == 1 and GameTooltip.tipPad == nil and bar:GetAlpha() == 1, "the card outlived the hide")
GameTooltip:SetOwner(o, "ANCHOR_RIGHT")
stub.tipUnit(GameTooltip, "mouseover")
--@ panel
--@ title: Tooltips: NPCs
--@ roots: GameTooltip, PolestarUITestTip, PolestarUITestTip2
--@ stubs: stub_tooltips.lua
-- An NPC's card, as the reference: the name, the level at the right, the name in the reaction colour (danger; no reaction pill), a pill of the creature type in its own casing, the health bar in the reaction colour; the client's quest lines below, each quest's title faded under a small-caps heading in the accent, a divider above each quest; another addon's line (added by its post-call) under them, the game's. Beside it a rare elite with a title: the title a row, Rare silver and Elite gold pills. Under them a tooltip with no art of its own (no NineSlice: no look) keeps the game's words, coloured: a boss's "??" and Boss in red; in combat a secret line is left as the game wrote it.
PolestarUI.Switch("tooltips", true)
preview.enableTooltips()
stub.units.player = { name = "Testchar", level = 24, class = "WARRIOR", player = true }
stub.units.mouseover = { name = "Decrepit Darkhound", level = 6, reaction = 2, creature = "Demon", health = 100, max = 100 }
stub.units.focus = { name = "Bloodfang", level = 14, class = "WARRIOR", reaction = 2, classification = "rareelite", creature = "Beast", health = 40, max = 100 }
stub.units.target = { name = "Ragnaros", level = -1, reaction = 2, classification = "worldboss" }
stub.tipLines.mouseover = { { "Decrepit Darkhound", 1, 0.1, 0.1 }, { "Level 6 Demon", 1, 1, 1 },
	{ "A New Plague", 1, 1, 1, "QuestTitle" }, { " - Darkhound Blood: 5/5", 0.5, 0.5, 0.5, "QuestObjective", true },
	{ "Hides for the Forsaken", 1, 1, 1, "QuestTitle" }, { " - Darkhound Hide: 6/6", 0.5, 0.5, 0.5, "QuestObjective", true } }
stub.tipLines.focus = { { "Bloodfang", 1, 0.1, 0.1 }, { "<Pack Leader>", 1, 1, 1 }, { "Level 14 Rare Elite Beast", 1, 1, 1 } }
stub.tipLines.target = { { "Ragnaros", 1, 0.1, 0.1 }, { "Level ?? Boss", 1, 1, 1 } }
-- Another addon's post-call (KillDex's), after ours.
TooltipDataProcessor.AddTooltipPostCall(TooltipDataProcessor.AllTypes, function(tip, data)
	if tip == GameTooltip and data.type == Enum.TooltipDataType.Unit then tip:AddDoubleLine("KillDex", "9 Kills", 0.2, 0.6, 1, 0.2, 1, 0.2) end
end)
local o = CreateFrame("Frame", nil, UIParent)
o:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 0, -60)
o:SetSize(1, 1)
GameTooltip:SetOwner(o, "ANCHOR_RIGHT")
stub.tipUnit(GameTooltip, "mouseover")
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
local texts, caps, seps = card(GameTooltip)
assert(texts["Decrepit Darkhound"] and texts["6"] and not texts.HOSTILE and not texts.Hostile and texts.Demon and caps == 2, "the NPC's head is not drawn")
local ur, ug, ub = PolestarUI.HUD.UnitColor("mouseover")
local nr, ng, nb = texts["Decrepit Darkhound"]:GetTextColor()
assert(math.abs(nr - ur) < 0.002 and math.abs(ng - ug) < 0.002 and math.abs(nb - ub) < 0.002, "the NPC's name is not in its reaction colour")
assert(texts["A NEW PLAGUE"] and texts["HIDES FOR THE FORSAKEN"] and GameTooltipTextLeft3:GetAlpha() == 0 and GameTooltipTextLeft4:GetAlpha() == 1, "the quest titles are not headings")
assert(seps == 2, "not a divider above each quest: " .. seps)
local r = GameTooltip.tipRows
assert(r[7] and r[7].left == "KillDex" and r[7].right == "9 Kills" and GameTooltipTextLeft7:GetAlpha() == 1, "the other addon's line is missing")
local t2 = CreateFrame("GameTooltip", "PolestarUITestTip2", UIParent, "GameTooltipTemplate")
stub.tooltipArt(t2)
t2.StatusBar = CreateFrame("StatusBar", "PolestarUITestTip2StatusBar", t2)
t2.StatusBar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-TargetingFrame-BarFill")
t2:SetOwner(o, "ANCHOR_RIGHT", 300, 0)
stub.tipUnit(t2, "focus")
local f = card(t2)
assert(f.Bloodfang and f["<Pack Leader>"] and f.Beast and f.Rare and f.Elite and f["14"], "the rare elite's card")
local t = CreateFrame("GameTooltip", "PolestarUITestTip", UIParent, "GameTooltipTemplate")
t:SetOwner(o, "ANCHOR_BOTTOMRIGHT", 0, -170)
stub.tipUnit(t, "target")
assert(t.tipRows[2].left == "Level |cffff1a1a??|r |cffff1a1aBoss|r", "boss line: " .. t.tipRows[2].left)
stub.units.target.level = stub.secret(-1)
stub.tipUnit(t, "target")
assert(t.tipRows[2].left == "Level ?? Boss", "a secret level still recoloured")
stub.units.target.level = -1
stub.tipUnit(t, "target")
