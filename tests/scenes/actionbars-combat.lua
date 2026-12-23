--@ title: Action bars: combat
--@ roots: MainActionBar, MultiBarBottomLeft, SpellFlyout
--@ stubs: stub_actionbars.lua
--@ saved: PolestarUIDB = { hudFade = false }
-- In combat: a theme change repaints the buttons already restyled (colours only: no protected call, no key, nothing moved). A flyout opened for the first time mid-fight keeps the game's look (its buttons are new, restyled only out of combat), and is restyled as combat ends. The first stance button stays checked; its accent follows the theme.
stub.inCombat = true
Polestar.Theme.Refresh()
assert(ActionButton1.NormalTexture:GetAlpha() == 0, "a theme change in combat lost the look")
stub.cascadeVisibility = true
stub.openFlyout(ActionButton6, 2)
stub.cascadeVisibility = false
stub.advance(0.5)
assert(SpellFlyoutPopupButton1.NormalTexture:GetAlpha() == 1 and SpellFlyoutPopupButton1.icon.mask ~= nil, "a new button was restyled in combat")
stub.inCombat = false
stub.fire("PLAYER_REGEN_ENABLED")
assert(SpellFlyoutPopupButton1.NormalTexture:GetAlpha() == 0 and SpellFlyoutPopupButton1.icon.mask == nil, "the flyout is not restyled after combat")
stub.inCombat = true
-- Empty slots in combat: a drag shows the grid (the game's ACTIONBAR_SHOWGRID), a spell dropped on an empty
-- slot (the game shows its icon) loses the emblem, a slot emptied (its icon hidden) gains it; colours and
-- shown states of our own textures only, so no protected call errors. Put back as it was for the picture.
local function logo(b)
	for _, r in ipairs({ b:GetRegions() }) do
		if r:IsShown() and tostring(r:GetTexture()):find("emblem", 1, true) then return r end
	end
end
stub.advance(0.2)
stub.fire("ACTIONBAR_SHOWGRID")
assert(logo(ActionButton12) and not logo(ActionButton1), "the emblem is not on the empty slot alone while dragging")
stub.gameEvent(function() ActionButton12.icon:Show() end, "ACTIONBAR_SLOT_CHANGED", 12)
stub.gameEvent(function() ActionButton1.icon:Hide() end, "ACTIONBAR_SLOT_CHANGED", 1)
assert(not logo(ActionButton12), "the emblem stayed on a slot given an action in combat")
assert(logo(ActionButton1), "no emblem on a slot emptied in combat")
stub.fire("ACTIONBAR_HIDEGRID")
-- Slot 0: every slot.
stub.gameEvent(function() ActionButton12.icon:Hide(); ActionButton1.icon:Show() end, "ACTIONBAR_SLOT_CHANGED", 0)
assert(logo(ActionButton12) and not logo(ActionButton1), "the emblem did not follow the slots back")
-- What the driver reads (Modules/ActionBars.lua, SIGNALS). An idle frame asks each shown button its pressed state, nothing else.
stub.advance(0.2)
local n = stub.countReads(function() stub.advance(0.05) end)
assert(n.GetButtonState > 0, "the pressed state is not read each frame")
for _, k in ipairs({ "GetChecked", "IsVisible", "IsShown", "GetTexCoord", "GetText", "GetVertexColor", "GetAlpha" }) do
	assert(n[k] == 0, "an idle frame calls " .. k .. " on the buttons (" .. n[k] .. ")")
end
-- One slot's event looks at that slot's button only; one of no shown button at none.
n = stub.countReads(function() stub.fire("ACTIONBAR_SLOT_CHANGED", 2); stub.advance(0.05) end)
assert(n.GetTexCoord == 1, "a slot's event looks at " .. n.GetTexCoord .. " buttons")
-- Each event the game changes the checked state on, the game's change after ours heard it; the accent wash follows (not TRADE_SKILL_SHOW: Crafting opens on it).
local function lit(b)
	for _, t in ipairs({ b:GetRegions() }) do
		local l, s = t:GetDrawLayer()
		if t:IsShown() and l == "OVERLAY" and s == 6 and tostring(t:GetTexture()):find("white", 1, true) then return true end
	end
end
for _, e in ipairs({ { "ACTIONBAR_UPDATE_STATE" }, { "PLAYER_ENTER_COMBAT" }, { "PLAYER_LEAVE_COMBAT" }, { "START_AUTOREPEAT_SPELL" },
	{ "STOP_AUTOREPEAT_SPELL" }, { "CURRENT_SPELL_CAST_CHANGED" }, { "TRADE_SKILL_CLOSE" }, { "ARCHAEOLOGY_CLOSED" },
	{ "UNIT_ENTERED_VEHICLE", "player" }, { "UNIT_EXITED_VEHICLE", "player" }, { "COMPANION_UPDATE", "MOUNT" }, { "ACTIONBAR_PAGE_CHANGED" },
	{ "UPDATE_BONUS_ACTIONBAR" }, { "UPDATE_OVERRIDE_ACTIONBAR" }, { "UPDATE_VEHICLE_ACTIONBAR" }, { "SPELL_UPDATE_ICON" }, { "GLOBAL_MOUSE_UP" } }) do
	stub.gameEvent(function() ActionButton3:SetChecked(true) end, unpack(e))
	assert(lit(ActionButton3), e[1] .. ": checked, not lit")
	stub.gameEvent(function() ActionButton3:SetChecked(false) end, unpack(e))
	assert(not lit(ActionButton3), e[1] .. ": lit, not checked")
end
-- The game's OnUpdate writes the checked state after a pet's event (stateDirty), a frame late for ours: caught the next.
for _, e in ipairs({ { "PET_BAR_UPDATE" }, { "UNIT_FLAGS", "pet" }, { "UNIT_AURA", "pet" }, { "ACTIONBAR_UPDATE_STATE" } }) do
	for _, v in ipairs({ true, false }) do
		stub.fire(unpack(e))
		stub.advance(0.05)
		ActionButton3:SetChecked(v)
		stub.advance(0.05)
		assert((lit(ActionButton3) or false) == v, e[1] .. ": the checked state written a frame later is missed")
	end
end
