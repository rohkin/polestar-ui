--@ title: Character: the game's looks
--@ roots: PolestarUICharacter, PolestarUICharacterStats
-- In the game's looks (Forever's), the compact grid takes the skin's sizes: 32 tabs, the pad 20; the six sections stay top tabs on the row and the gear keeps its columns.
Polestar.Set("ui.skin", "forever")
PolestarUI.Show("character")
local f = PolestarUICharacter
assert(f:IsShown() and f.TabRow:GetHeight() == 32 and f.psPad == 20, "not the game's looks")
assert(f.tabButtons[6]:IsShown() and f.psTabsRight <= f:GetWidth() - f.psPad, "tabs overflow the row: " .. f.psTabsRight)
-- A look switched live while it shows (Halo, then Forever's again): the slots' borders (ns.WellBorder)
-- are laid again over each look's repaint of the wells, which hid them until the window was opened
-- again, and the item names keep their quality colour over the role colour's repaint.
local function slots(fr, list)
	for _, c in ipairs({ fr:GetChildren() }) do
		if rawget(c, "psWellBorder") and rawget(c, "psName") then list[#list + 1] = c end
		slots(c, list)
	end
	return list
end
local function near(a, b) return math.abs(a - b) < 1e-3 end
-- Then switched while it is closed and opened (Halo): Polestar paints a closed window's parts as it
-- shows, after its refresh drew them; and back to Forever's while it shows.
for i, skin in ipairs({ "halo", "forever", "halo", "forever" }) do
	if i == 3 then f:Hide() end
	Polestar.Set("ui.skin", skin)
	if i == 3 then PolestarUI.Show("character") end
	local n = 0
	for _, s in ipairs(slots(f, {})) do
		local q = s.psWellBorder
		assert(s.psBorder[1]:IsShown(), skin .. ": a slot's border hidden")
		if type(q[1]) == "number" then
			n = n + 1
			local r, g, b = s.psBorder[1]:GetVertexColor()
			assert(near(r, q[1]) and near(g, q[2]) and near(b, q[3]), skin .. ": a slot's quality border lost")
			local tr, tg, tb = s.psName:GetTextColor()
			assert(near(tr, q[1]) and near(tg, q[2]) and near(tb, q[3]), skin .. ": an item name lost its quality colour")
		end
	end
	assert(n > 0, skin .. ": no slot with a quality border")
end
-- Its name in the look's title bar (ns.WindowMenu: ns.WindowTitle), not "Polestar".
assert(f.psTitle == "Character", "the window's title: " .. tostring(f.psTitle))
