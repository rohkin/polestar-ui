--@ title: Core: our pop-ups while Polestar is hidden
--@ roots: PolestarUISpellbook PolestarModal
--@ stubs: stub_spellbook.lua
-- Polestar hidden (/polestar hide) hides its layer and all on it; our windows, on UIParent, stay. Its dialog and the size button's panel (the scale and the text size, as the guides window's), which our windows use, move onto UIParent while it is hidden (ns.LiftPopups), as they are made and when it hides, and back onto its layer when it shows. Shown: the spellbook with its size panel open and a dialog, Polestar hidden.
local W = Polestar.Widgets
local layer = PolestarUIParent
assert(layer, "no Polestar layer")
Polestar.SetHidden(true)
assert(not layer:IsVisible(), "the layer did not hide")
PolestarUI.Show("spellbook")
local f = PolestarUISpellbook
assert(f:IsVisible(), "our window hid with Polestar")
local t = f.HeaderTools
assert(f.psScaleButton and t, "no scale button")
t:Click()
local pop
for i = 1, 20 do local p = _G["PolestarSizes" .. i]; if p and p:IsShown() then pop = p end end
assert(pop and pop:IsVisible(), "the size panel is not visible while Polestar is hidden")
assert(pop:GetFrameStrata() == "DIALOG", "the size panel lost its strata: " .. tostring(pop:GetFrameStrata()))
-- Its two sliders, as the guides window's: the scale and the text size (the settings window's, ui.menuTextSize).
assert(pop.rows.scale and pop.rows.text, "the size panel lacks the text size")
local _, before = f.Title:GetFont()
Polestar.Set("ui.menuTextSize", 1.5)
stub.advance(0.5)
local _, after = f.Title:GetFont()
assert(after > before * 1.3, ("the text size did not reach the window: %s -> %s"):format(before, after))
Polestar.Set("ui.menuTextSize", 1)
stub.advance(0.5)
W.Modal({ title = "Leave the guild?", text = "You can be invited back.", action = "Leave" })
assert(PolestarModal:IsVisible(), "the dialog is not visible while Polestar is hidden")
assert(PolestarModal:GetFrameStrata() == "FULLSCREEN_DIALOG", "the dialog lost its strata")
-- Shown again: back on the layer (hidden with it next time).
Polestar.SetHidden(false)
assert(PolestarModal:GetParent() == layer and pop:GetParent() == layer, "not back on Polestar's layer")
Polestar.SetHidden(true)
assert(PolestarModal:GetParent() == UIParent and pop:GetParent() == UIParent, "not lifted on the next hide")
stub.assertNoErrors()
