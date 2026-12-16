--@ title: Experience bar: Polestar's guide-level mark on the line
--@ roots: MainStatusTrackingBarContainer
--@ stubs: stub_statusbars.lua, stub_xpmark.lua
-- Polestar's guide-level mark (its tick and "Guide: 50 (8 levels)" label, sized for the game's 13-high bar) fitted to the experience bar's guide line: its frame laid on the line (the fill's width, 4 high), so its tick stands 2 past the line's top and bottom; its label faded and its text at the end of our row under the line, in the label's colour. Its frame comes after ours enabled (Polestar's first refresh with a target): found the next frame. A new target, the label setting off, no target: the row follows. Switched off, live: the frame on the game's StatusBar again, its label back.
local Main = MainStatusTrackingBarContainer
local xp = Main.bars[4]
local Mark = Polestar.QoL.XPMark
local function near(a, b) return math.abs(a - b) < 0.01 end
stub.finishStatusFade()
UnitLevel = function() return 42 end
stub.xpMark(50)
stub.advance(0.05)
local f = Mark.frame
local function info()
	for _, r in ipairs({ xp:GetChildren() }) do
		if r ~= xp.StatusBar and r ~= xp.OverlayFrame and r ~= rawget(xp, "ExhaustionTick") and r ~= f then
			for _, c in ipairs({ r:GetChildren() }) do
				for _, t in ipairs({ c:GetRegions() }) do
					if t.GetText and t:GetJustifyH() == "RIGHT" and t:GetText() then return t:GetText() end
				end
			end
		end
	end
end
local function onLine()
	local p = f.points
	return #p == 2 and p[1].point == "LEFT" and p[1].rel == xp.StatusBar and p[2].point == "RIGHT" and p[2].rel == xp.StatusBar
		and near(f:GetHeight(), 4) and f.Label:GetAlpha() == 0
end
assert(onLine(), "the mark is not laid on the line")
do -- Polestar's tick: 2 past the frame's top and bottom, so 2 past the line.
	local t = f.Tick.points
	assert(t[1].rel == f and t[1].y == 2 and t[2].rel == f and t[2].y == -2, "the tick does not stand 2 past the line")
end
assert(info():find("Guide: 50 (8 levels)", 1, true), "the guide target is not in the row: " .. tostring(info()))
-- In the label's colour.
do
	local r, g, b = f.Label:GetTextColor()
	local hex = ("%02x%02x%02x"):format(math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5))
	assert(info():find("|cff" .. hex .. "Guide: 50", 1, true), "the guide text is not in the label's colour")
end
-- A new target: the row follows; Polestar's label setting off: none in the row.
stub.xpMark(43)
assert(info():find("Guide: 43", 1, true) and not info():find("levels", 1, true), "the row did not follow a new target")
f.Label:SetShown(false)
assert(not info():find("Guide", 1, true), "the row kept a hidden label")
f.Label:SetShown(true)
-- No target: the mark hidden, none in the row.
stub.xpMark(nil)
assert(not f:IsShown() and not info():find("Guide", 1, true), "the row kept a hidden mark")
stub.xpMark(50)
assert(onLine() and info():find("Guide: 50", 1, true), "back with a target")
-- Off, live: on the game's StatusBar again, its label back; a redraw while off keeps it.
PolestarUI.Switch("statusbars", false)
assert(#f.points >= 1 and f.points[1].rel == xp.StatusBar and f.Label:GetAlpha() == 1 and f.points[1].point ~= "LEFT", "Polestar's mark is not back")
stub.xpMark(49)
assert(f.Label:GetAlpha() == 1, "a redraw while off faded the label")
PolestarUI.Switch("statusbars", true)
assert(onLine(), "not on the line when on again")
stub.advance(0.1)
