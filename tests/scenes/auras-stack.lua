--@ title: Buffs and debuffs: long buffs folded into a stack
--@ roots: BuffFrame, PolestarUIBuffStack
--@ stubs: stub_auras.lua
-- The game's collapse arrow folds the long buffs (no time or more than 90 s left) when the player clicks it; on its spot
-- a tile of ours: Polestar's layers glyph over how many are folded, the arrow's art faded under it. Pointing at it lists
-- them. Ours never folds (that tainted the game's buff frame): its clicks go through to the arrow, and a mouse release
-- while the pointer is on it repaints it.
stub.auras.buffs = {
	{ icon = { 0.3, 0.5, 0.85 }, time = 1800 }, { icon = { 0.85, 0.7, 0.25 }, time = 45, count = 3 }, { icon = { 0.4, 0.7, 0.35 } },
	{ icon = { 0.6, 0.35, 0.75 }, time = 7200 }, { icon = { 0.3, 0.65, 0.7 }, time = 12 },
}
stub.updateAuras()
stub.fire("PLAYER_ENTERING_WORLD")
stub.advance(0.2)
local arrow, tile = BuffFrame.CollapseAndExpandButton, PolestarUIBuffStack
assert(BuffFrame.isExpanded == true, "ours folded the buffs (the game's arrow alone may)")
assert(tile and tile:IsShown() and tile.count:GetText() == "", "unfolded, the tile shows a count")
assert(arrow.NormalTexture:GetAlpha() == 0, "the arrow's art is not faded under the tile")
assert(not tile:IsMouseClickEnabled(), "the tile takes the clicks meant for the arrow")
-- The player clicks the arrow (under ours); the release while pointing at the tile repaints it.
stub.RunScript(tile, "OnEnter")
stub.RunScript(arrow, "OnClick")
stub.fire("GLOBAL_MOUSE_UP", "LeftButton")
stub.advance(0.1)
local shown = 0
for _, b in ipairs(BuffFrame.auraFrames) do if b:IsShown() then shown = shown + 1 end end
assert(BuffFrame.isExpanded == false and shown == 2, "folded, the short buffs alone show: " .. shown)
assert(tile.count:GetText() == "3", "the tile does not show the folded count: " .. tostring(tile.count:GetText()))
stub.RunScript(tile, "OnLeave")
-- Nothing to fold: no tile, no arrow.
stub.auras.buffs = { { icon = { 0.3, 0.65, 0.7 }, time = 12 } }
stub.updateAuras()
stub.advance(0.1)
assert(not tile:IsShown(), "the tile stays with nothing folded")
stub.auras.buffs = {
	{ icon = { 0.3, 0.5, 0.85 }, time = 1800 }, { icon = { 0.85, 0.7, 0.25 }, time = 45, count = 3 }, { icon = { 0.4, 0.7, 0.35 } },
	{ icon = { 0.6, 0.35, 0.75 }, time = 7200 }, { icon = { 0.3, 0.65, 0.7 }, time = 12 },
}
stub.updateAuras()
stub.advance(0.1)
stub.assertNoErrors()
