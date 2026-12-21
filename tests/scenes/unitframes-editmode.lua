--@ title: Unit frames: placed by Edit Mode, ours follow the game's boxes
--@ roots: PolestarUIPlayerFrame, PolestarUITargetFrame, PolestarUITargetToT, PolestarUIFocusFrame, PlayerFrameSelection, TargetFrameSelection, FocusFrameSelection
--@ saved: PolestarUIDB = { unitPlacement = { player = "editmode", target = "editmode", targettarget = "editmode", focus = "editmode", focustarget = "editmode", pet = "editmode", party = "editmode", boss = "editmode" } }
stub.cvars.statusText = "1"
stub.units.target = { name = "Testchar", level = 24, class = "WARRIOR", player = true, health = 1000, max = 1000, power = 40, powerMax = 100, powerType = 1, reaction = 5 }
stub.units.focus = stub.units.target
stub.units.targettarget = stub.units.target
stub.fire("PLAYER_TARGET_CHANGED")
stub.unitWatch()
local P, T, F = PolestarUIPlayerFrame, PolestarUITargetFrame, PolestarUIFocusFrame
local function on(f, stock)
	local _, _, _, x, y = f:GetPoint(1)
	local w, h = PolestarUI.modules.unitframes.Size(f.spec.group) -- centred on the box at its own size
	return x == stock.Selection:GetLeft() + (stock.Selection:GetWidth() - w) / 2 and y == stock.Selection:GetTop() - (stock.Selection:GetHeight() - h) / 2
		and f:GetWidth() == w and f:GetHeight() == h and f:GetScale() == stock:GetEffectiveScale() / UIParent:GetEffectiveScale()
end
-- Edit Mode opens: the game's boxes show on the stock frames, which still stand where ours are.
stub.enterEditMode()
assert(PlayerFrame.Selection:IsShown() and on(P, PlayerFrame) and on(T, TargetFrame) and on(F, FocusFrame), "ours under the boxes")
-- The player drags the player box and resizes the target (Frame Size): ours follow as it moves.
stub.moveSystem(PlayerFrame, 300, 700)
stub.moveSystem(TargetFrame, 600, 700, 1.2)
stub.advance(0.1)
assert(on(P, PlayerFrame), "player follows the drag")
assert(on(T, TargetFrame) and T:GetScale() == 1.2, "target follows its new size")
-- Ours never move the stock frame (rule 16): that would error in the stub.
assert(not PlayerFrame:IsMouseEnabled() and PlayerFrame:IsShown(), "stock frame left in place")
-- Closing Edit Mode keeps them where they were left.
stub.exitEditMode()
assert(not PlayerFrame.Selection:IsShown() and on(P, PlayerFrame), "placed on close")
-- Edit Mode closed: its per-frame placing stops (the driver, a frame of no parent).
for _, f in ipairs(stub.frames) do
	local fn = f:GetScript("OnUpdate")
	assert(not (fn and f:GetParent() == nil and debug.getinfo(fn, "S").source:find("UnitFrames.lua", 1, true)), "the Edit Mode placing still runs")
end
-- Another layout (switched in Edit Mode's dropdown): ours take its places.
stub.applyLayout({ [PlayerFrame] = { 260, 760, 1 }, [FocusFrame] = { 900, 400, 0.8 } })
stub.advance(0.1)
assert(on(P, PlayerFrame) and on(F, FocusFrame) and F:GetScale() == 0.8, "layout switch followed")
-- The targets of target follow their stock frames, which hang off the target and focus.
assert(select(4, PolestarUITargetToT:GetPoint(1)) == TargetFrameToT:GetLeft() + (TargetFrameToT:GetWidth() - 110) / 2, "target of target follows")
-- Edit Mode open again for the picture: the boxes over ours.
stub.applyLayout({ [TargetFrame] = { 560, 760, 1 } })
stub.advance(0.1)
stub.enterEditMode()
