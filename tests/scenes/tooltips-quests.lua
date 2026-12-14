--@ title: Tooltips: an NPC on two quests
--@ roots: GameTooltip
--@ stubs: stub_tooltips.lua
-- The in-game Scarlet Missionary: Forever's level and creature type on lines of their own (the type line folded into its pill, no row), two quests, the threat line, the player as the target ("Target: You"), then another addon's double lines (a quest helper's, KillDex). The head stands apart from the first quest (a 12 px gap, the divider in its middle), and each quest heading sits on its faded title's bottom, so the line's spare height is room above it.
PolestarUI.Switch("tooltips", true)
preview.enableTooltips()
stub.units.player = { name = "Testchar", level = 8, class = "WARRIOR", player = true }
stub.units.mouseover = { name = "Scarlet Missionary", level = 8, reaction = 2, creature = "Humanoid", health = 22, max = 100 }
stub.units.mouseovertarget = stub.units.player
stub.tipLines.mouseover = { { "Scarlet Missionary", 1, 0.1, 0.1 }, { "Level 8", 1, 1, 1, "UnitLevel" }, { "Humanoid", 1, 1, 1 },
	{ "At War With The Scarlet Crusade", 1, 1, 1, "QuestTitle" }, { " - 3/3 Scarlet Missionary slain", 0.5, 0.5, 0.5, "QuestObjective", true },
	{ "Proof of Demise", 1, 1, 1, "QuestTitle" }, { " - 6/10 Scarlet Insignia Ring", 1, 1, 1, "QuestObjective" },
	{ "100% Threat", 1, 1, 1, "QuestObjective" } }
TooltipDataProcessor.AddTooltipPostCall(TooltipDataProcessor.AllTypes, function(tip, data)
	if tip ~= GameTooltip or data.type ~= Enum.TooltipDataType.Unit then return end
	tip:AddDoubleLine("At War With The Scarlet Crusade:", "Kill Scarlet Missionary 3/3", 1, 0.82, 0, 0.6, 1, 0.6)
	tip:AddDoubleLine("Proof of Demise:", "Scarlet Insignia Ring 6/10", 1, 0.82, 0, 1, 1, 1)
	tip:AddDoubleLine("KillDex", "3 Kills", 0.2, 0.6, 1, 0.2, 1, 0.2)
end)
local o = CreateFrame("Frame", nil, UIParent)
o:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 0, -60)
o:SetSize(1, 1)
GameTooltip:SetOwner(o, "ANCHOR_RIGHT")
stub.tipUnit(GameTooltip, "mouseover")
local texts, types = {}, 0
for _, f in ipairs({ GameTooltip.NineSlice:GetChildren() }) do
	for _, r in ipairs({ f:GetRegions() }) do
		if r:IsShown() and r.GetText and r:GetText() then texts[r:GetText()] = r if r:GetText() == "Humanoid" then types = types + 1 end end
	end
end
assert(types == 1 and texts.Humanoid:GetFontObject() == GameTooltipTextSmall and not texts.Hostile and GameTooltipTextLeft3:GetAlpha() == 0, "the type line is a row beside its pill")
-- The head's gap: from our bar's bottom to the first quest line's top.
local ours = GameTooltip.StatusBar:GetChildren()
local gap = -GameTooltipTextLeft4.points[1].y - (-ours.points[1].y + 6)
assert(gap >= 12, "the head is not apart from the first section: " .. gap)
for _, h in ipairs({ "AT WAR WITH THE SCARLET CRUSADE", "PROOF OF DEMISE" }) do
	assert(texts[h] and texts[h].points[1].point == "BOTTOMLEFT", "heading not on its title's bottom: " .. h)
end
local r = GameTooltip.tipRows
assert(r[10] and r[10].left == "Target:" and r[10].right == "You" and r[13] and r[13].left == "KillDex", "the footer or the addon's lines")
stub.assertNoErrors()
--@ panel
--@ title: Tooltips: an NPC on two quests in a party
--@ roots: GameTooltip
--@ stubs: stub_tooltips.lua
-- The in-game Dark Enforcer, dead (a muted Dead pill; the game's "Corpse" line folded into it), in a party: under each quest's heading every member's name (QuestPlayer) with their objective under it. Each title and name line is faded on a font object 6 px taller, ours drawn on its bottom: a clear gap above each section and each name; a divider above each quest only. A refill and a hide give every line its own font back.
PolestarUI.Switch("tooltips", true)
preview.enableTooltips()
stub.units.player = { name = "Classic Rohk", level = 10, class = "WARRIOR", player = true }
stub.units.mouseover = { name = "Dark Enforcer", level = 10, reaction = 2, creature = "Humanoid", health = 0, max = 100, dead = true }
local Y = { 1, 0.82, 0 }
local function who(n) return { n, Y[1], Y[2], Y[3], "QuestPlayer" } end
local function obj(t, done) return { " - " .. t, done and 0.5 or 1, done and 0.5 or 1, done and 0.5 or 1, "QuestObjective", done } end
stub.tipLines.mouseover = { { "Dark Enforcer", 1, 0.1, 0.1 }, { "Level 10", 1, 1, 1, "UnitLevel" }, { "Humanoid", 1, 1, 1 }, { "Cult of the Damned", 1, 1, 1 }, { "Corpse", 1, 1, 1 },
	{ "The Cult of the Damned", 1, 1, 1, "QuestTitle" }, who("Classic Rohk"), obj("7/8 Dark Enforcer slain"), who("Glue Bones"), obj("7/8 Dark Enforcer slain"), who("Kharabhor Lifebane"), obj("8/8 Dark Enforcer slain", true),
	{ "Remnants of War", 1, 1, 1, "QuestTitle" }, who("Classic Rohk"), obj("11/12 Necrotic Crystal Fragment"), who("Glue Bones"), obj("7/12 Necrotic Crystal Fragment") }
local o = CreateFrame("Frame", nil, UIParent)
o:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 0, -60)
o:SetSize(1, 1)
GameTooltip:SetOwner(o, "ANCHOR_RIGHT")
stub.tipUnit(GameTooltip, "mouseover")
local function top(i) return -_G["GameTooltipTextLeft" .. i].points[1].y end
local texts, seps = {}, 0
for _, f in ipairs({ GameTooltip.NineSlice:GetChildren() }) do
	for _, c in ipairs({ f, f:GetChildren() }) do
		for _, r in ipairs({ c:GetRegions() }) do
			if r:IsShown() and r.GetText and r:GetText() then texts[r:GetText()] = r end
			if r:IsShown() and r.width == 4096 then seps = seps + 1 end
		end
	end
end
assert(texts["Glue Bones"] and texts["THE CULT OF THE DAMNED"] and GameTooltipTextLeft9:GetAlpha() == 0 and GameTooltipTextLeft8:GetAlpha() == 1, "the names are not ours over the faded lines")
assert(texts.Dead and not texts.Corpse and texts["Cult of the Damned"] and GameTooltipTextLeft5:GetAlpha() == 0, "dead: no Dead pill, or the Corpse row stays")
assert(seps == 2, "not a divider under the head and over the second quest only: " .. seps)
-- An objective follows its line at the game's pitch; a name or a heading line is ROOM (6 px) taller.
local pitch = top(9) - top(8)
assert(top(11) - top(10) == pitch and top(8) - top(7) >= pitch + 6 and top(7) - top(6) >= pitch + 6 and top(14) - top(13) >= pitch + 6, "no room above a name or a section: " .. (top(8) - top(7)) .. " vs " .. pitch)
assert(GameTooltipTextLeft9:GetFontObject() ~= GameTooltipText and GameTooltipTextLeft8:GetFontObject() == GameTooltipText, "the roomy font is not on the name lines only")
GameTooltip:Hide()
SharedTooltip_SetBackdropStyle(GameTooltip, nil)
assert(GameTooltipTextLeft9:GetFontObject() == GameTooltipText and GameTooltipTextLeft9:GetAlpha() == 1, "a name line's font or alpha outlived the hide")
GameTooltip:SetOwner(o, "ANCHOR_RIGHT")
stub.tipUnit(GameTooltip, "mouseover")
stub.assertNoErrors()
