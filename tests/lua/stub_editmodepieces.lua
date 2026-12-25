-- Edit Mode as Modules/EditModeMovers.lua reads and writes it, over the stock
-- frames of stub_minimap.lua, stub_actionbars.lua and stub_micromenu.lua (all
-- guarded: rule 17) and stub_layouts.lua's enums and presets; load after them
-- and stub_movers.lua. Five systems: the minimap, the main bar, bar 2, the
-- micro menu and the raid's container, hidden since the login (its rect no use).
--   C_EditMode.GetLayouts()        a copy, as the client's; SaveLayouts(info) keeps one in
--                                  stub.layouts and applies nothing; SetActiveLayout(i) places every
--                                  system and fires EDIT_MODE_LAYOUTS_UPDATED before it returns
--   stub.editSaves                 how many SaveLayouts; both calls error in combat
--   stub.editEntry(frame, i?)      frame's saved entry in layout i (default: the active one)
--   stub.editSetting(frame, name, i?)  a setting's saved value, by its enum name
--   EditModeSettingDisplayInfoManager  the size sliders of the game's dialog
-- stub.switchLayout(i) goes through SetActiveLayout.

Enum.EditModeMicroMenuSetting = { Orientation = 0, Order = 1, Size = 2, DeprecatedEyeSize = 3 }
Enum.EditModeUnitFrameSetting.FrameWidth, Enum.EditModeUnitFrameSetting.FrameHeight = 9, 10
CreateFrame("Frame", "CompactRaidFrameContainer", UIParent):Hide()
CompactRaidFrameContainer:SetSize(1, 1)
stub.guard(CompactRaidFrameContainer, stub.SYSTEM_CALLS)

local S = Enum.EditModeSystem
-- frame, system, index, its setting enum, its label; at: Modern's anchor; set: Modern's settings, as saved;
-- inset: the padding round its Selection; managed: the game places it while it is in its default position.
local PIECES = {
	{ MinimapCluster, S.Minimap, nil, Enum.EditModeMinimapSetting, "Minimap", at = { "TOPRIGHT", 0, 0 }, set = { HeaderUnderneath = 0, Size = 5 }, size = "Size" },
	{ MainActionBar, S.ActionBar, 1, Enum.EditModeActionBarSetting, "Action Bar %s", at = { "BOTTOM", 0, 45 }, set = { IconSize = 5, VisibleSetting = 0 }, size = "IconSize", managed = true },
	{ MultiBarBottomLeft, S.ActionBar, 2, Enum.EditModeActionBarSetting, "Action Bar %s", at = { "BOTTOM", 0, 100 }, set = { IconSize = 5, VisibleSetting = 0 }, size = "IconSize", managed = true },
	{ MicroMenuContainer, S.MicroMenu, nil, Enum.EditModeMicroMenuSetting, "Micro Menu", at = { "BOTTOMRIGHT", -6, 6 }, set = { Orientation = 0, Size = 6 }, size = "Size", inset = 4 },
	{ CompactRaidFrameContainer, S.UnitFrame, 5, Enum.EditModeUnitFrameSetting, "Raid Frames", at = { "TOPLEFT", 10, -200 }, set = { FrameWidth = 0, FrameHeight = 0 } },
}
local byFrame = {}
MicroMenuContainer:SetSize(360, 40)
rawset(EditModeManagerFrame, "registeredSystemFrames", {})
for i, p in ipairs(PIECES) do
	local f = p[1]
	byFrame[f], EditModeManagerFrame.registeredSystemFrames[i] = p, f
	p.w, p.h = f:GetSize()
	f.system, f.systemIndex, f.systemNameString, f.addSystemIndexToName = p[2], p[3], p[5], p[2] == S.ActionBar
	if p.inset then f.Selection = CreateFrame("Frame", nil, f) f.Selection:Hide() end
end
EditModeUtil = EditModeUtil or {}
function EditModeUtil:IsBottomAnchoredActionBar(f) return f == MainActionBar or f == MultiBarBottomLeft end
function EditModeUtil:IsRightAnchoredActionBar() return false end

-- EditModeSettingDisplayInfo.lua: raw values count the slider's steps from its least.
local function slider(setting, name, low, high, step)
	return { setting = setting, name = name, minValue = low, maxValue = high, stepSize = step, ConvertValue = function(self, v, forDisplay)
		if forDisplay then return math.max(low, math.min(high, v * step + low)) end
		return (v - low) / step
	end }
end
EditModeSettingDisplayInfoManager = { systemSettingDisplayInfo = {
	[S.Minimap] = { { setting = 0, name = "Header Underneath" }, slider(2, "Size", 50, 200, 10) },
	[S.ActionBar] = { slider(3, "Icon Size", 50, 200, 10), slider(4, "Icon Padding", 2, 10, 1) },
	[S.MicroMenu] = { slider(2, "Size", 70, 200, 5) },
	[S.UnitFrame] = { slider(9, "Frame Width", 72, 144, 1), slider(10, "Frame Height", 36, 72, 1) },
} }

local function copy(t)
	if type(t) ~= "table" then return t end
	local c = {}
	for k, v in pairs(t) do c[k] = copy(v) end
	return c
end
local function find(systems, p)
	for _, e in ipairs(systems) do if e.system == p[2] and e.systemIndex == p[3] then return e end end
end

-- Modern's entries of the five, and a player's layout that starts as Modern.
local presetsOf = EditModePresetLayoutManager.GetCopyOfPresetLayouts
function EditModePresetLayoutManager.GetCopyOfPresetLayouts()
	local presets = presetsOf()
	for _, l in ipairs(presets) do
		for _, p in ipairs(PIECES) do
			local e = find(l.systems, p)
			e.anchorInfo = { point = p.at[1], relativeTo = "UIParent", relativePoint = p.at[1], offsetX = p.at[2], offsetY = p.at[3] }
			e.settings = {}
			for name, v in pairs(p.set) do e.settings[#e.settings + 1] = { setting = p[4][name], value = v } end
			table.sort(e.settings, function(a, b) return a.setting < b.setting end)
		end
	end
	return presets
end
for _, l in ipairs(stub.layouts) do
	if l.layoutType ~= 0 then l.systems = EditModePresetLayoutManager.GetCopyOfPresetLayouts()[1].systems end
end

local function systemsOf(i)
	return stub.layouts[i].systems or EditModePresetLayoutManager.GetCopyOfPresetLayouts()[i].systems
end
function stub.editEntry(f, i) return find(systemsOf(i or stub.activeLayout), byFrame[f]) end
function stub.editSetting(f, name, i)
	for _, s in ipairs(stub.editEntry(f, i).settings) do if s.setting == byFrame[f][4][name] then return s.value end end
end

-- The game places them: size, then the entry's anchor on UIParent. The raid's container stays unfilled.
local function part(point) return point:find("LEFT") and 0 or point:find("RIGHT") and 1 or 0.5, point:find("BOTTOM") and 0 or point:find("TOP") and 1 or 0.5 end
local function apply()
	for _, p in ipairs(PIECES) do
		local f, a = p[1], stub.editEntry(p[1]).anchorInfo
		if p.size then
			local k = 1
			for _, d in ipairs(EditModeSettingDisplayInfoManager.systemSettingDisplayInfo[p[2]]) do
				if d.setting == p[4][p.size] then k = d:ConvertValue(stub.editSetting(f, p.size), true) / 100 end
			end
			local w, h = p.w * k, p.h * k
			if f == MinimapCluster then
				f.MinimapContainer:SetScale(k)
				w, h = 215 * k + 41, 226 * k + 30 -- stub_minimap.lua's: the header and its margins keep their size
			end
			assert(a.relativeTo == "UIParent", "stub_editmodepieces: hung on another frame")
			local px, py = part(a.point)
			local rx, ry = part(a.relativePoint)
			local x, y = rx * UIParent.width + a.offsetX - px * w, ry * UIParent.height + a.offsetY - py * h
			if f == MinimapCluster then
				stub.placeMinimap(x, y + h)
			else
				f:SetSize(w, h)
				rawset(f, "x", x) rawset(f, "y", y)
			end
			if p.inset then
				local s = f.Selection
				s.x, s.y = x + p.inset, y + p.inset
				s:SetSize(w - 2 * p.inset, h - 2 * p.inset)
			end
		end
	end
end

stub.editSaves = 0
function C_EditMode.GetLayouts()
	local layouts = {}
	for _, l in ipairs(stub.layouts) do if l.layoutType ~= 0 then layouts[#layouts + 1] = copy(l) end end
	return { activeLayout = stub.activeLayout, layouts = layouts }
end
function C_EditMode.SaveLayouts(info)
	if InCombatLockdown() then error("SaveLayouts in combat") end
	assert(not EditModeManagerFrame:IsShown(), "SaveLayouts while Edit Mode is open")
	stub.editSaves = stub.editSaves + 1
	for i, l in ipairs(info.layouts) do stub.layouts[2 + i] = copy(l) end
end
function C_EditMode.SetActiveLayout(i)
	if InCombatLockdown() then error("SetActiveLayout in combat") end
	stub.activeLayout = i
	apply()
	stub.fire("EDIT_MODE_LAYOUTS_UPDATED")
end
function stub.switchLayout(i)
	C_EditMode.SetActiveLayout(i)
	stub.advance(0.05)
end
