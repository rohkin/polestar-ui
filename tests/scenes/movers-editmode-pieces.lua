--@ title: Move frames: the game's own pieces, through Edit Mode's layout
--@ roots: MinimapCluster, PolestarUIMoverPanel
--@ stubs: stub_minimap.lua, stub_actionbars.lua, stub_micromenu.lua, stub_movers.lua, stub_movers_real.lua, stub_layouts.lua, stub_editmodepieces.lua
--@ saved: PolestarUIDB = { layoutPreset = "physical" }
-- The minimap, the bars, the micro menu and the raid's frames have boxes in Move frames too (Modules/EditModeMovers.lua). Nothing is called on them (the stubs' guards): a move or a size goes into their entry of the active Edit Mode layout, all that is asked for in one save, and the game places them. Revert puts the entries back. Nothing is written on the game's own layouts or while Edit Mode is open (one chat line), and in a fight only after it. Resets take the entry of our preset on our layout, else of Modern. A hidden raid container has its stand-in box where its entry hangs it. Drawn: the minimap at 130%, its panel.
local ns, Mv = PolestarUI, Polestar.Movers
local MAP, BAR, MICRO, RAID = "EditMode.Minimap", "EditMode.ActionBar.MainBar", "EditMode.MicroMenu", "EditMode.UnitFrame.Raid"
local OURS = 5 -- our own layout, after Modern, Classic, Raid and Mine
stub.layouts[OURS] = { layoutName = ns.LAYOUT_NAME, layoutType = 1, systems = ns.LayoutSystems(ns.LayoutPreset("physical")) }
local lines, print0 = {}, print
print = function(m) lines[#lines + 1] = tostring(m) end

local function near(a, b) return math.abs(a - b) < 0.06 end
local function at(key, l, b, w, h, what)
	local x, y, bw, bh = Mv.Rect(key)
	assert(near(x, l) and near(y, b) and near(bw, w) and near(bh, h), ("%s: %s at %.2f %.2f, %.2f x %.2f"):format(what, key, x, y, bw, bh))
end
local function same(a, b)
	if type(a) ~= "table" or type(b) ~= "table" then return a == b end
	for k, v in pairs(a) do if not same(v, b[k]) then return false end end
	for k in pairs(b) do if a[k] == nil then return false end end
	return true
end
local function layouts() return C_EditMode.GetLayouts().layouts end
local function saves(n, what)
	assert(stub.editSaves == n, ("%s: %d saves, not %d"):format(what, stub.editSaves, n))
end
local function anchored(f, point, x, y, what)
	local e = stub.editEntry(f)
	local a = e.anchorInfo
	assert(a.point == point and a.relativePoint == point and a.relativeTo == "UIParent" and near(a.offsetX, x) and near(a.offsetY, y) and e.isInDefaultPosition == false,
		("%s: %s %s %.2f %.2f"):format(what, a.point, a.relativePoint, a.offsetX, a.offsetY))
end
local function row(id) for _, r in ipairs(PolestarUIMoverPanel.psRows) do if r.psKey == id and r:IsShown() then return r end end end
local function click(b) stub.RunScript(b, "OnClick") end

stub.switchLayout(3) -- Raid, a layout of the player's
SlashCmdList.POLESTARUI("move")
-- The boxes: what the player sees (the map, not its cluster; the micro menu without its padding).
at(MAP, 1703, 838, 198, 198, "at first")
at(BAR, 678, 45, 564, 47, "at first")
at(MICRO, 1558, 10, 352, 32, "at first")
at(RAID, 10, 1080 - 200 - 60, 230, 60, "the hidden raid's stand-in")
assert(Mv.Box(RAID):IsShown() and not CompactRaidFrameContainer:IsShown(), "the raid's box, or its container shown for it")
assert(not Mv.Box("EditMode.ActionBar.Bar2"), "a box for a bar switched off in the game's options")
assert(Mv.Box(BAR).Label:GetText() == "Action Bar 1", "its name")

-- Two moves, a size: the boxes at once, one save a moment later, in their own entries.
local before = layouts()
Mv.MoveTo(BAR, 700, 200)
Mv.MoveTo(RAID, 40, 500)
stub.boxClick(MICRO)
assert(row("Size") and row("Size").psGet() == 100 and PolestarUIMoverPanel.Note:IsShown(), "the micro menu's panel")
row("Size").psSet(90)
at(BAR, 700, 200, 564, 47, "asked for")
at(MICRO, 1558, 42 - 28.8, 316.8, 28.8, "asked for") -- its top left kept
saves(0, "before the quiet moment")
stub.advance(0.5)
anchored(MainActionBar, "BOTTOM", 700 + 282 - 960, 200, "the bar")
anchored(CompactRaidFrameContainer, "TOPLEFT", 40, 560 - 1080, "the raid")
assert(stub.editSetting(MicroMenuContainer, "Size") == 4 and stub.editSetting(MainActionBar, "IconSize") == 5, "a size in the wrong entry")
at(BAR, 700, 200, 564, 47, "landed")
at(RAID, 40, 500, 230, 60, "landed")
assert(near(MainActionBar:GetLeft(), 700) and near(MainActionBar:GetBottom(), 200), "the game did not place the bar")
-- One save for all; at most one more to set a grown frame's padding right.
assert(stub.editSaves == 1 or stub.editSaves == 2, "saves for one moment's changes: " .. stub.editSaves)
local x, y, w, h = Mv.Rect(MICRO)
assert(near(x, 1558) and near(y + h, 42), ("the micro menu's corner: %.2f %.2f"):format(x, y + h))
-- Only those entries, only in this layout.
local after = layouts()
assert(same(after[2], before[2]) and same(after[3], before[3]), "another layout changed")
for i, e in ipairs(after[1].systems) do
	local ours = e.system == Enum.EditModeSystem.MicroMenu or e.system == Enum.EditModeSystem.ActionBar and e.systemIndex == 1
		or e.system == Enum.EditModeSystem.UnitFrame and e.systemIndex == 5
	assert(ours ~= same(e, before[1].systems[i]), "entry " .. i .. (ours and " not written" or " written"))
end
-- Revert: the entries exactly as they were, in one save.
stub.editSaves = 0
Mv.Revert()
stub.advance(0.1)
saves(1, "Revert")
assert(same(layouts(), before) and Mv.Changed() == 0, "Revert left something")
at(BAR, 678, 45, 564, 47, "reverted")

-- A slider held writes nothing until it is let go.
stub.boxClick(BAR)
stub.advance(0.1) -- the micro menu's panel done with
stub.editSaves = 0
stub.RunScript(row("IconSize").Slider, "OnMouseDown")
for _, v in ipairs({ 110, 120, 130 }) do row("IconSize").psSet(v) stub.advance(0.5) end
saves(0, "a slider held")
stub.RunScript(row("IconSize").Slider, "OnMouseUp")
stub.advance(0.1)
assert(stub.editSaves >= 1 and stub.editSetting(MainActionBar, "IconSize") == 8, "a slider let go")
-- In the game's stack still (never moved): it grew there, its place left to the game.
assert(stub.editEntry(MainActionBar).isInDefaultPosition == true, "a size moved the bar out of the stack")
-- Reset size: Modern's.
click(PolestarUIMoverPanel.Size)
stub.advance(0.5)
assert(stub.editSetting(MainActionBar, "IconSize") == 5, "Reset size")

-- A fight: what is asked for waits for its end, then one save.
Mv.MoveTo(BAR, 300, 300)
stub.editSaves = 0
stub.inCombat = true
stub.fire("PLAYER_REGEN_DISABLED")
stub.advance(1)
saves(0, "in a fight")
stub.inCombat = false
stub.fire("PLAYER_REGEN_ENABLED")
stub.advance(0.1)
saves(1, "after the fight")
at(BAR, 300, 300, 564, 47, "after the fight")

-- Reset position: Modern's place, its size left. On our own layout: our preset's.
stub.boxClick(MICRO)
row("Size").psSet(150)
Mv.MoveTo(MICRO, 500, 500)
stub.advance(0.5)
click(PolestarUIMoverPanel.Place)
click(PolestarUIMoverPanel.Place)
Mv.Reset(BAR)
stub.advance(0.5)
local modern = EditModePresetLayoutManager:GetCopyOfPresetLayouts()[1].systems
local function entryIn(systems, system, index)
	for _, e in ipairs(systems) do if e.system == system and e.systemIndex == index then return e end end
end
assert(same(stub.editEntry(MainActionBar), entryIn(modern, Enum.EditModeSystem.ActionBar, 1)), "the bar's reset is not Modern's entry")
assert(same(stub.editEntry(MicroMenuContainer).anchorInfo, entryIn(modern, Enum.EditModeSystem.MicroMenu).anchorInfo) and stub.editSetting(MicroMenuContainer, "Size") == 16, "the micro menu's reset, or its size gone")
stub.switchLayout(OURS)
local preset = ns.LayoutSystems(ns.LayoutPreset("physical"))
Mv.MoveTo(MICRO, 500, 500)
stub.advance(0.5)
anchored(MicroMenuContainer, "BOTTOMLEFT", 496, 496, "our layout's micro menu")
Mv.Reset(MICRO)
stub.advance(0.5)
assert(same(stub.editEntry(MicroMenuContainer), entryIn(preset, Enum.EditModeSystem.MicroMenu)), "the reset on our layout is not our preset's entry")

-- The game's own layout keeps no change: one line for a drag's many, the box goes back.
stub.switchLayout(1)
stub.editSaves, lines = 0, {}
local bl, bb = Mv.Rect(BAR)
Mv.MoveTo(BAR, 100, 100)
Mv.MoveTo(BAR, 110, 100)
stub.advance(0.5)
saves(0, "on Modern")
assert(#lines == 1 and lines[1]:find('"Modern"', 1, true), "Modern's chat line: " .. table.concat(lines, " / "))
at(BAR, bl, bb, 564, 47, "on Modern")
-- Nor is anything written while Edit Mode is open.
stub.switchLayout(3)
stub.enterEditMode()
lines = {}
Mv.MoveTo(BAR, 100, 100)
Mv.MoveTo(BAR, 110, 100)
stub.advance(0.5)
saves(0, "with Edit Mode open")
assert(#lines == 1 and lines[1]:find("Edit Mode is open", 1, true), "Edit Mode's chat line: " .. table.concat(lines, " / "))
stub.exitEditMode()
print = print0

-- The minimap's size: the map's top left kept, though its header does not grow with it.
stub.boxClick(MAP)
Mv.MoveTo(MAP, 1500, 700)
row("Size").psSet(130)
stub.advance(0.5)
at(MAP, 1500, 700 + 198 - 257.4, 257.4, 257.4, "the map at 130%")
assert(stub.editSetting(MinimapCluster, "Size") == 8, "the minimap's size")
click(PolestarUIMoverPanel.Close)
stub.advance(0.1)
stub.boxClick(MAP) -- beside the map as it is now
stub.assertNoErrors()
