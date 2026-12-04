--@ title: Tooltips: a player
--@ roots: GameTooltip, PolestarUITestTip
--@ stubs: stub_tooltips.lua
-- A player's unit tooltip: the name keeps the game's colour, the guild as <Guild> in guild green, the level by difficulty, the class in its class colour, the faction line in the Horde's colour. Beside it Forever's layout, a recent ally: the name light blue, the class on a line of its own after the level.
PolestarUI.Switch("tooltips", true)
preview.enableTooltips()
stub.units.mouseover = { name = "Thrall", level = 27, class = "SHAMAN", player = true, reaction = 5, guild = "Earthen Ring", faction = "Horde" }
stub.units.player = { name = "Testchar", level = 24, class = "WARRIOR", player = true }
stub.tipLines.mouseover = { { "Thrall", 1, 1, 1 }, { "Earthen Ring", 1, 1, 1 }, { "Level 27 Orc Shaman (Player)", 1, 1, 1 }, { "Horde", 1, 1, 1 } }
local o = CreateFrame("Frame", nil, UIParent)
o:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 0, -60)
o:SetSize(1, 1)
GameTooltip:SetOwner(o, "ANCHOR_RIGHT")
stub.tipUnit(GameTooltip, "mouseover")
local function line(i) return GameTooltip.tipRows[i] end
assert(line(1).left == "Thrall" and line(1).lc[1] == 1 and line(1).lc[3] == 1, "the name lost the game's colour")
assert(line(2).left == "<Earthen Ring>" and line(2).lc[1] == 0.25 and line(2).lc[2] == 1, "the guild is not <Guild> in guild green")
assert(line(3).left == "Level |cffff8040" .. "27|r Orc |cff0070de" .. "Shaman|r (Player)", "level/class not coloured: " .. line(3).left)
assert(line(4).left == "Horde" and line(4).lc[1] == 0.90, "the faction is not in the Horde's colour")
stub.units.focus = { name = "Hard Rohk", level = 20, class = "WARRIOR", player = true, reaction = 5, guild = "Clan Fieldmountain", faction = "Horde" }
stub.tipLines.focus = { { "Hard Rohk", 1, 1, 1 }, { "Clan Fieldmountain", 1, 1, 1 }, { "Level 20 Troll (Player)", 1, 1, 1 }, { "Warrior", 1, 1, 1 }, { "Horde", 1, 1, 1 } }
stub.allies["guid-Hard Rohk"] = true
local t = CreateFrame("GameTooltip", "PolestarUITestTip", UIParent, "GameTooltipTemplate")
t:SetOwner(o, "ANCHOR_BOTTOMRIGHT", 0, -120)
-- Until the game loads the allies (we never request them: restricted) the name keeps its colour.
stub.tipUnit(t, "focus")
assert(t.tipRows[1].lc[1] == 1, "an ally lit before the data is ready")
stub.alliesReady = true
stub.tipUnit(t, "focus")
assert(t.tipRows[1].lc[1] == 0.510 and t.tipRows[1].lc[3] == 1.0, "a recent ally's name is not light blue")
local f = t.tipRows
assert(f[2].left == "<Clan Fieldmountain>" and f[3].left == "Level |cffffd100" .. "20|r Troll (Player)", "Forever's level line: " .. f[3].left)
assert(f[4].left == "|cffc79c6eWarrior|r" and f[5].lc[1] == 0.90, "Forever's class line not coloured: " .. f[4].left)
--@ panel
--@ title: Tooltips: NPCs
--@ roots: GameTooltip, PolestarUITestTip
--@ stubs: stub_tooltips.lua
-- An NPC's: the title keeps its <>, the name its reaction colour, the level by difficulty and Rare Elite in silver and gold; a boss's "??" and Boss in red. In combat a secret line is left as the game wrote it.
PolestarUI.Switch("tooltips", true)
preview.enableTooltips()
stub.units.player = { name = "Testchar", level = 24, class = "WARRIOR", player = true }
stub.units.mouseover = { name = "Bloodfang", level = 14, class = "WARRIOR", reaction = 2, classification = "rareelite" }
stub.units.target = { name = "Ragnaros", level = -1, reaction = 2, classification = "worldboss" }
stub.tipLines.mouseover = { { "Bloodfang", 1, 0.1, 0.1 }, { "<Pack Leader>", 1, 1, 1 }, { "Level 14 Rare Elite Beast", 1, 1, 1 } }
stub.tipLines.target = { { "Ragnaros", 1, 0.1, 0.1 }, { "Level ?? Boss", 1, 1, 1 } }
local o = CreateFrame("Frame", nil, UIParent)
o:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 0, -60)
o:SetSize(1, 1)
GameTooltip:SetOwner(o, "ANCHOR_RIGHT")
stub.tipUnit(GameTooltip, "mouseover")
local r = GameTooltip.tipRows
assert(r[1].left == "Bloodfang" and r[1].lc[2] == 0.1, "the name lost its reaction colour")
assert(r[2].left == "<Pack Leader>", "the title's <> changed")
assert(r[3].left == "Level |cff808080" .. "14|r |cffbfbfc7Rare|r |cffffd100Elite|r Beast", "NPC level line: " .. r[3].left)
local t = CreateFrame("GameTooltip", "PolestarUITestTip", UIParent, "GameTooltipTemplate")
t:SetOwner(o, "ANCHOR_BOTTOMRIGHT", 0, -120)
stub.tipUnit(t, "target")
assert(t.tipRows[2].left == "Level |cffff1a1a??|r |cffff1a1aBoss|r", "boss line: " .. t.tipRows[2].left)
stub.units.target.level = stub.secret(-1)
stub.tipUnit(t, "target")
assert(t.tipRows[2].left == "Level ?? Boss", "a secret level still recoloured")
stub.units.target.level = -1
stub.tipUnit(t, "target")
