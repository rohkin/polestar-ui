-- Polestar's guide-level mark on the game's XP bar (Polestar/QoL/XPMark.lua,
-- option qol.xpTargetMark; Polestar's QoL is not loaded in the tests), as it
-- draws: each refresh asks Mark.Label(level, target) through the table, then
-- the first time makes a frame of its own under the shown XP bar
-- (SetAllPoints on its StatusBar, set again only when the bar changes, a
-- level over OverlayFrame): Tick (an accent texture 2 wide, TOPRIGHT and
-- BOTTOMRIGHT on the frame 2 above and below, at `share` of its width, set
-- again on OnSizeChanged) and Label ("Guide: 50 (8 levels)", accent,
-- outlined, RIGHT on the tick's LEFT less 3). No target: the frame hidden.
-- Load after stub_statusbars.lua.
--
--   stub.xpMark(target, share?)   the guide's level target (nil: none), then Polestar's refresh

local Mark
local OVERHANG, GAP = 2, 3

local function install()
	if Mark or not Polestar then return end
	Polestar.QoL = Polestar.QoL or {}
	Polestar.QoL.XPMark = Polestar.QoL.XPMark or {}
	Mark = Polestar.QoL.XPMark
	function Mark.Label(level, target)
		if type(target) ~= "number" or target < level then return nil end
		if target == level + 1 then return ("Guide: %d"):format(target) end
		return ("Guide: %d (%d levels)"):format(target, target - level)
	end
end
local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", install)

local frame
local function place(share)
	local x = share and -(1 - share) * frame:GetWidth() or 0
	frame.Tick:ClearAllPoints()
	frame.Tick:SetPoint("TOPRIGHT", frame, "TOPRIGHT", x, OVERHANG)
	frame.Tick:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", x, -OVERHANG)
end

local function attach(bar)
	if not frame then
		frame = CreateFrame("Frame", nil, bar)
		local r, g, b = Polestar.Theme.Accent()
		frame.Tick = frame:CreateTexture(nil, "OVERLAY")
		frame.Tick:SetTexture(Polestar.Theme.Media("white"))
		frame.Tick:SetWidth(2)
		frame.Tick:SetVertexColor(r, g, b, 1)
		frame.Label = frame:CreateFontString(nil, "OVERLAY")
		Polestar.Theme.Font(frame.Label, "small")
		Polestar.Theme.SetOutline(frame.Label, true)
		frame.Label:SetTextColor(r, g, b, 1)
		frame.Label:SetJustifyH("RIGHT")
		frame.Label:SetPoint("RIGHT", frame.Tick, "LEFT", -GAP, 0)
		frame:SetScript("OnSizeChanged", function(self) place(self.share) end)
		Mark.frame = frame
	end
	local fill = bar.StatusBar
	if frame.bar ~= bar or frame.fill ~= fill then
		frame.bar, frame.fill = bar, fill
		frame:SetParent(bar)
		frame:ClearAllPoints()
		frame:SetAllPoints(fill)
	end
	frame:SetFrameStrata("MEDIUM")
	frame:SetFrameLevel(bar.OverlayFrame:GetFrameLevel() + 1)
	return frame
end

function stub.xpMark(target, share)
	local bar = MainStatusTrackingBarContainer.bars[4]
	local text = target and Mark.Label(UnitLevel("player"), target)
	if not (text and bar:IsShown()) then
		if frame then frame:Hide() end
		return
	end
	attach(bar).Label:SetText(text)
	frame.share = share
	place(share)
	frame:Show()
end
