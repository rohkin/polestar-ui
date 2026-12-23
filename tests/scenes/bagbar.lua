--@ title: Bag bar
--@ roots: BagsBar
--@ stubs: stub_npc.lua, stub_bags.lua, stub_bagbar.lua
--@ saved: PolestarUIDB = { hoverBars = false }
-- The game's bag bar restyled in place, in the action buttons' look whatever the action bars' switch says: the frame art, the bar's art and its dividers faded, icons square (both stock masks off, the template's square and the item button's rounded one, cropped again after the game resets the coords with a new bag), our ground and 1px hairline round each, the free count in Polestar's number face, outlined; the fourth bag slot empty, a well. Our Bags window open lights every slot with the accent (the game's own open-bag highlight, which the parked stock bags never show, faded). The game re-sets the hover's alpha with each new icon: faded again.
PolestarUI.Switch("actionbars", false)
local Theme = Polestar.Theme
local function styled(b)
	return b:GetNormalTexture():GetAlpha() == 0 and b:GetHighlightTexture():GetAlpha() == 0 and b.icon.mask == nil
end
for _, b in ipairs(stub.bagButtons) do assert(styled(b), b:GetName() .. " is not restyled") end
assert(BagsBar.BorderArt:GetAlpha() == 0, "the bar's frame art shows")
for d in BagsBar.HorizontalDividersPool:EnumerateActive() do assert(d:GetAlpha() == 0, "a divider between the slots shows") end
assert(MainMenuBarBackpackButton.FreeSlots:GetFont() == (Theme.FontSpec("number")) and select(3, MainMenuBarBackpackButton.FreeSlots:GetFont()) == "OUTLINE", "the free count is not in Polestar's face")
local function lit(b)
	local r, g, bl = Theme.Accent()
	for _, t in ipairs({ b:GetRegions() }) do
		local l, s = t:GetDrawLayer()
		if t:IsShown() and l == "OVERLAY" and s == 6 and tostring(t:GetTexture()):find("white", 1, true) then return true end
	end
end
assert(not lit(CharacterBag0Slot), "lit with the bags closed")
-- The game's hover alpha after a new icon (UpdateTextures).
stub.advance(0.2)
stub.fire("BAG_UPDATE", 2) -- ours hears it before the game's handler here
stub.bagUpdateTextures(CharacterBag1Slot)
stub.advance(0.05)
assert(CharacterBag1Slot:GetHighlightTexture():GetAlpha() == 0, "the hover shows again after a new icon")
-- A new bag in the slot: the game resets the icon's coords; cropped again.
for _, e in ipairs({ { "PLAYER_EQUIPMENT_CHANGED", 33 }, { "UNIT_INVENTORY_CHANGED", "player" }, { "UPDATE_INVENTORY_ALERTS" }, { "BAG_UPDATE_DELAYED" } }) do
	stub.fire(unpack(e))
	stub.bagSetTexture(CharacterBag2Slot)
	stub.advance(0.05)
	assert(CharacterBag2Slot.icon:GetTexCoord() == 0.08 and CharacterBag2Slot:GetHighlightTexture():GetAlpha() == 0, e[1] .. ": a new bag's icon is not cropped again, or its hover shows")
end
-- An idle frame asks each slot its pressed state, nothing else; a press has no event and lights the next frame.
stub.advance(0.2)
local n = stub.countReads(function() stub.advance(0.05) end)
assert(n.GetButtonState == #stub.bagButtons, "the pressed state is not read each frame")
for _, k in ipairs({ "GetChecked", "IsVisible", "IsShown", "GetTexCoord", "GetText", "GetVertexColor", "GetAlpha" }) do
	assert(n[k] == 0, "an idle frame calls " .. k .. " on the slots (" .. n[k] .. ")")
end
CharacterBag0Slot:SetButtonState("PUSHED")
stub.advance(0.05)
assert(lit(CharacterBag0Slot), "a press is not painted the next frame")
CharacterBag0Slot:SetButtonState("NORMAL")
stub.advance(0.05)
assert(not lit(CharacterBag0Slot), "the press stayed after its end")
-- Our Bags window: the bar's click opens it, every slot lit.
stub.RunScript(MainMenuBarBackpackButton, "OnClick", "LeftButton")
stub.advance(0.1)
assert(PolestarUIBags:IsShown(), "the backpack's click does not open our bags")
stub.advance(0.05)
for _, b in ipairs(stub.bagButtons) do assert(lit(b), b:GetName() .. " is not lit with our bags open") end
-- Closed and opened again (the window's own OnHide and OnShow say so).
PolestarUIBags:Hide()
stub.advance(0.05)
for _, b in ipairs(stub.bagButtons) do assert(not lit(b), b:GetName() .. " is lit with our bags closed") end
PolestarUIBags:Show()
stub.advance(0.05)
for _, b in ipairs(stub.bagButtons) do assert(lit(b), b:GetName() .. " is not lit with our bags open again") end
-- A bag slot with no bag (the game's empty-bag art in its icon): that art faded under the empty slot's
-- star, as on the action bars; a bag put in (BAG_UPDATE_DELAYED) takes it away, taken out brings it back.
local function star(b)
	for _, r in ipairs({ b:GetRegions() }) do
		if r:IsShown() and tostring(r:GetTexture()):find("emblem", 1, true) then return r end
	end
end
assert(star(CharacterBag3Slot) and CharacterBag3Slot.icon:GetAlpha() == 0, "the empty bag slot has no star, or shows the game's empty-bag art")
assert(math.abs(select(4, star(CharacterBag3Slot):GetVertexColor()) - 0.05) < 1e-6, "the bag slot's star is not as faint as the action bars'")
for _, b in ipairs({ MainMenuBarBackpackButton, CharacterBag0Slot, CharacterReagentBag0Slot, KeyRingButton }) do
	assert(not star(b) and b.icon:GetAlpha() == 1, b:GetName() .. ": a star on a slot with a bag")
end
stub.bagEquip(CharacterBag3Slot, true)
assert(not star(CharacterBag3Slot) and CharacterBag3Slot.icon:GetAlpha() == 1, "the star stayed after a bag was put in")
stub.bagEquip(CharacterBag3Slot, false)
assert(star(CharacterBag3Slot) and CharacterBag3Slot.icon:GetAlpha() == 0, "no star after the bag was taken out")
