-- Edit Mode's layouts as Layouts.lua writes them (after stub_movers.lua):
--   the client's enums (the names Layouts.lua looks up; CooldownViewer and
--   PersonalResourceDisplay left out, as a client without them would be),
--   EditModePresetLayoutManager:GetCopyOfPresetLayouts() (Modern, Classic: one
--   system entry per system and index, in its default position),
--   C_EditMode.GetLayouts() (stub.layouts without the presets),
--   C_EditMode.SaveLayouts(info) -> stub.savedLayouts, C_EditMode.SetActiveLayout(i) -> stub.activeLayout,
--   the game's switches for bars 2 to 8: stub.barToggles (GetActionBarToggles / SetActionBarToggles; all off
--   at first; stub.barTogglesSet counts the calls).

Enum.EditModeSystem = { ActionBar = 0, CastBar = 1, Minimap = 2, UnitFrame = 3, AuraFrame = 6, ChatFrame = 8,
	MicroMenu = 13, Bags = 14, StatusTrackingBar = 15, SwingTimer = 29 }
Enum.EditModeActionBarSystemIndices = { MainBar = 1, Bar2 = 2, Bar3 = 3, RightBar1 = 4, RightBar2 = 5, ExtraBar1 = 6, ExtraBar2 = 7, ExtraBar3 = 8,
	StanceBar = 11, PetActionBar = 12, PossessActionBar = 13 }
Enum.EditModeUnitFrameSystemIndices = { Player = 1, Target = 2, Focus = 3, Party = 4, Raid = 5, Boss = 6, Pet = 8 }
Enum.EditModeAuraFrameSystemIndices = { BuffFrame = 1, DebuffFrame = 2 }
Enum.EditModeStatusTrackingBarSystemIndices = { StatusTrackingBar1 = 1, StatusTrackingBar2 = 2 }
Enum.EditModeActionBarSetting = { Orientation = 0, NumRows = 1, NumIcons = 2, IconSize = 3, IconPadding = 4, VisibleSetting = 5,
	HideBarArt = 6, HideBarScrolling = 8, AlwaysShowButtons = 9 }
Enum.EditModeUnitFrameSetting = { UseRaidStylePartyFrames = 4, UseHorizontalGroups = 6 }
Enum.EditModeCastBarSetting = { BarSize = 0, LockToPlayerFrame = 1 }
Enum.EditModeSwingTimerSystemIndices = { MainHand = 1, OffHand = 2, Ranged = 3 }
Enum.EditModeSwingTimerSetting = { Scale = 0, Opacity = 1, Visibility = 2, Width = 3, Height = 4 }
Enum.EditModeSwingTimerVisibility = { Always = 0, InCombat = 1, Hidden = 2 }
Enum.EditModeChatFrameSetting = { WidthHundreds = 0, WidthTensAndOnes = 1, HeightHundreds = 2, HeightTensAndOnes = 3 }
Enum.ActionBarVisibleSetting = { Always = 0, InCombat = 1, OutOfCombat = 2, Hidden = 3 }
Constants = Constants or {}
Constants.EditModeConsts = { EditModeMaxLayoutsPerType = 5 }

local function preset(name)
	local systems = {}
	for sysName, system in pairs(Enum.EditModeSystem) do
		local idx = ({ ActionBar = Enum.EditModeActionBarSystemIndices, UnitFrame = Enum.EditModeUnitFrameSystemIndices,
			AuraFrame = Enum.EditModeAuraFrameSystemIndices, StatusTrackingBar = Enum.EditModeStatusTrackingBarSystemIndices,
			SwingTimer = Enum.EditModeSwingTimerSystemIndices })[sysName]
		for _, i in pairs(idx or { false }) do
			systems[#systems + 1] = { system = system, systemIndex = i or nil, isInDefaultPosition = true,
				anchorInfo = { point = "CENTER", relativeTo = "UIParent", relativePoint = "CENTER", offsetX = 0, offsetY = 0 },
				settings = { { setting = 0, value = 0 } } }
		end
	end
	return { layoutName = name, layoutType = 0, systems = systems }
end

EditModePresetLayoutManager = {
	GetCopyOfPresetLayouts = function() return { preset("Modern"), preset("Classic") } end,
}

C_EditMode = C_EditMode or {}
function C_EditMode.GetLayouts()
	local layouts = {}
	for _, l in ipairs(stub.layouts) do
		if l.layoutType ~= 0 then layouts[#layouts + 1] = { layoutName = l.layoutName, layoutType = l.layoutType, systems = l.systems or {} } end
	end
	return { activeLayout = stub.activeLayout, layouts = layouts }
end
function C_EditMode.SaveLayouts(info)
	if InCombatLockdown() then error("SaveLayouts in combat") end
	stub.savedLayouts = info
end
function C_EditMode.SetActiveLayout(i) stub.activeLayout = i end

stub.barToggles, stub.barTogglesSet = { false, false, false, false, false, false, false }, 0
function GetActionBarToggles() return unpack(stub.barToggles, 1, 7) end
function SetActionBarToggles(...)
	assert(select("#", ...) == 7, "SetActionBarToggles takes 7")
	for i = 1, 7 do assert(type((select(i, ...))) == "boolean", "SetActionBarToggles: not a boolean") end
	stub.barToggles, stub.barTogglesSet = { ... }, stub.barTogglesSet + 1
end
