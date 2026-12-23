--@ title: HUD fade: the micro menu and bag bar on hover only
--@ roots: MicroMenuContainer
--@ stubs: stub_micromenu.lua
-- "Micro menu and bag bar on hover only" (Fader.lua, on by default): the micro menu stays at alpha 0 until the cursor is on one of its buttons or on one of our doors over them (Core/Doors.lua ns.Doors: the secure button takes the micro button's mouse), back to 0 once it leaves; Edit Mode shows it; the setting off gives it the HUD fade's alpha again. Drawn: pointed at.
local Fader = PolestarUI.Fader
local M = MicroMenuContainer
local function near(a, b) return math.abs(a - b) < 0.01 end
stub.advance(1)
assert(Fader.HoverOnly() and near(M:GetAlpha(), 0), "not hidden at rest: " .. M:GetAlpha())
-- The cursor on a door (the talents button's): the whole menu shows.
stub.mouseOver = M
stub.RunScript(PolestarUITalentsMicro, "OnEnter")
stub.advance(0.5)
assert(near(M:GetAlpha(), 1), "a door's hover did not show it: " .. M:GetAlpha())
-- Gone: hidden again.
stub.mouseOver = nil
stub.advance(1)
assert(near(M:GetAlpha(), 0), "not hidden after the cursor left: " .. M:GetAlpha())
-- Edit Mode shows it.
stub.enterEditMode()
stub.advance(0.5)
assert(near(M:GetAlpha(), 1), "hidden in Edit Mode")
stub.exitEditMode()
stub.advance(1)
assert(near(M:GetAlpha(), 0), "Edit Mode left it shown")
-- Off: at rest it shows (the HUD fade touches it only in fights).
PolestarUIDB.hoverBars = false
Fader.Update(true)
assert(near(M:GetAlpha(), 1), "off: still hidden")
PolestarUIDB.hoverBars = nil
Fader.Update(true)
stub.mouseOver = M
stub.RunScript(CharacterMicroButton, "OnEnter")
stub.advance(0.5)
assert(near(M:GetAlpha(), 1), "a micro button's hover did not show it")
stub.assertNoErrors()
