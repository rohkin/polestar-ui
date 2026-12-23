--@ title: Action bars: Edit Mode
--@ roots: MainActionBar, MultiBarBottomLeft, MultiBarRight, PetActionBar, StanceBar
--@ stubs: stub_actionbars.lua
--@ saved: PolestarUIDB = { hudFade = false }
-- Edit Mode's bar settings stay the game's: the bottom left bar at Icon Size 80% in 2 rows, the main bar with Hide Bar Art (the game swaps its slot art for the slot background and the frame's atlas, which keeps our fades). Our textures hang on the buttons, so they follow; leaving Edit Mode repaints them. Nothing of ours moved, scaled, hid or wrote a key on a bar, a container or a button (the stub's guards).
stub.editBar("MultiBarBottomLeft", { iconSize = 80, rows = 2 })
stub.editBar("MainActionBar", { hideArt = true })
assert(MultiBarBottomLeftButtonContainer1:GetScale() == 0.8 and MultiBarBottomLeft.rows == 2, "the bar's settings were undone")
assert(ActionButton1.SlotBackground:IsShown() and ActionButton1.SlotBackground:GetAlpha() == 0, "the slot background shows with Hide Bar Art")
assert(ActionButton1.NormalTexture:GetAtlas() == "UI-HUD-ActionBar-IconFrame-AddRow" and ActionButton1.NormalTexture:GetAlpha() == 0, "the frame art shows after its atlas changed")
assert(ActionButton1.icon.mask == nil, "an icon is masked again")
-- The pet and stance bars' own events, each heard before the game's handler changes the button.
local function logo(b)
	for _, r in ipairs({ b:GetRegions() }) do
		if r:IsShown() and tostring(r:GetTexture()):find("emblem", 1, true) then return true end
	end
	return false
end
local function lit(b)
	for _, t in ipairs({ b:GetRegions() }) do
		local l, s = t:GetDrawLayer()
		if t:IsShown() and l == "OVERLAY" and s == 6 and tostring(t:GetTexture()):find("white", 1, true) then return true end
	end
	return false
end
stub.advance(0.2)
for _, e in ipairs({ { "PET_BAR_UPDATE" }, { "PET_BAR_UPDATE_USABLE" }, { "PET_UI_UPDATE" }, { "UNIT_PET", "player" }, { "UNIT_FLAGS", "pet" },
	{ "UNIT_AURA", "pet" }, { "PLAYER_CONTROL_LOST" }, { "PLAYER_CONTROL_GAINED" }, { "PLAYER_FARSIGHT_FOCUS_CHANGED" }, { "PLAYER_TARGET_CHANGED" },
	{ "PLAYER_MOUNT_DISPLAY_CHANGED" }, { "GLOBAL_MOUSE_UP" } }) do
	stub.gameEvent(function() PetActionButton2.icon:Hide(); PetActionButton2:SetChecked(true) end, unpack(e))
	assert(logo(PetActionButton2) and lit(PetActionButton2), e[1] .. ": a pet button emptied and checked is not repainted")
	stub.gameEvent(function() PetActionButton2.icon:Show(); PetActionButton2:SetChecked(false) end, unpack(e))
	assert(not logo(PetActionButton2) and not lit(PetActionButton2), e[1] .. ": a pet button filled and unchecked is not repainted")
end
for _, e in ipairs({ "UPDATE_SHAPESHIFT_FORM", "UPDATE_SHAPESHIFT_FORMS", "UPDATE_SHAPESHIFT_USABLE", "UPDATE_SHAPESHIFT_COOLDOWN", "UPDATE_POSSESS_BAR" }) do
	stub.gameEvent(function() StanceButton1:SetChecked(false); StanceButton2:SetChecked(true) end, e)
	assert(lit(StanceButton2) and not lit(StanceButton1), e .. ": the new stance is not lit")
	stub.gameEvent(function() StanceButton1:SetChecked(true); StanceButton2:SetChecked(false) end, e)
	assert(lit(StanceButton1) and not lit(StanceButton2), e .. ": the stance back is not lit")
end
-- An icon whose coords were reset is cropped again on its slot's event.
stub.gameEvent(function() ActionButton2.icon:SetTexCoord(0, 1, 0, 1) end, "ACTIONBAR_SLOT_CHANGED", ActionButton2.action)
assert(ActionButton2.icon:GetTexCoord() == 0.08, "an icon with its coords reset is not cropped again")
-- A bar hidden is asked nothing; what changed while it was hidden is painted as it shows again.
stub.cascadeVisibility = true
MainActionBar:Hide()
stub.advance(0.05)
local shown = stub.countReads(function() stub.advance(0.05) end).GetButtonState
ActionButton2.icon:Hide()
MainActionBar:Show()
stub.advance(0.05)
assert(logo(ActionButton2), "a slot emptied while its bar was hidden has no emblem as it shows")
stub.advance(0.1)
assert(stub.countReads(function() stub.advance(0.05) end).GetButtonState == shown + 12, "a hidden bar's buttons are asked each frame")
stub.cascadeVisibility = false
stub.gameEvent(function() ActionButton2.icon:Show() end, "ACTIONBAR_SLOT_CHANGED", ActionButton2.action)
