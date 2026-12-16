--@ title: Character: the largest text size
--@ roots: PolestarUICharacter
-- The size button's Text size (ui.menuTextSize) at its most, 150 %: Character's six top tabs no longer fit their row, so they drop their stock icons and keep their labels whole, inside the window; at 100 % they wear them again. Changed with the window open, the tabs follow at once. Shown: Statistics at 150 %.
local function check(big)
	local f = PolestarUICharacter
	local right = f:GetRight()
	for _, t in ipairs(f.tabButtons) do
		if t:IsShown() then
			assert(t:GetRight() <= right - 8, ("tab %s past the window: %s > %s"):format(tostring(t.Label:GetText()), t:GetRight(), right))
			assert(t.Label:GetStringWidth() <= t:GetWidth(), "tab label wider than its tab: " .. tostring(t.Label:GetText()))
			assert(t.psNavIcon:IsShown() == not big, "tab icon " .. (big and "kept" or "lost") .. ": " .. tostring(t.Label:GetText()))
		end
	end
end
PolestarUI.Show("character")
check(false)
Polestar.Set("ui.menuTextSize", 1.5)
stub.advance(0.5)
check(true)
Polestar.Set("ui.menuTextSize", 1)
stub.advance(0.5)
check(false)
PolestarUICharacter:Hide()
Polestar.Set("ui.menuTextSize", 1.5)
stub.advance(0.5)
PolestarUI.Show("character", "StatisticsFrame")
check(true)
