--@ title: Action bars: states
--@ roots: MainActionBar, PetActionBar
--@ stubs: stub_actionbars.lua
--@ saved: PolestarUIDB = { hudFade = false }
-- What the game draws over a button for its states, in Polestar's look (Modules/ActionStates.lua); the game's art faded or emptied. Main bar, left to right: casting (60%), interrupted, placing a ground spell, a proc (its alert made in combat), auto-attack (checked too: danger has the edge), off cooldown, a new action, equipped, looked for on the bar, locked. Pet bar: autocast on, autocast available. Asserted: each on and off, who gets the one edge, a recast during the end burst, combat, off and on again, a theme change, nothing read on an idle frame.
local Theme, H = Polestar.Theme, PolestarUI.HUD
local A = ActionButton1
local function near(a, b) return math.abs((a or 9) - b) < 1e-3 end
local function same(t, r, g, b) local x, y, z = t:GetVertexColor() return near(x, r) and near(y, g) and near(z, b) end
-- Every texture of ours showing on b's own frames (not the game's), by draw order.
local function ours(b, out)
	out = out or {}
	for _, r in ipairs({ b:GetRegions() }) do if not stub.guarded[r] and r.kind == "Texture" and r:IsVisible() then out[#out + 1] = r end end
	for _, c in ipairs({ b:GetChildren() }) do if not stub.guarded[c] then ours(c, out) end end
	return out
end
-- Whether a frame-wide hairline of ours over b shows in this token's colour, n px thick at least.
local function edge(b, token)
	local r, g, bl
	if token == "accent" then r, g, bl = Theme.Accent() else r, g, bl = Theme.Color(token) end
	for _, t in ipairs(ours(b)) do
		local l, s = t:GetDrawLayer()
		if l == "OVERLAY" and s == 7 and t:GetParent() ~= b and same(t, r, g, bl) then return t end
	end
	return false
end
local function count(b) return #ours(b) end
local idle = count(A)
local function back(what) assert(count(A) == idle, what .. ": ours still shows after it (" .. count(A) .. ", " .. idle .. ")") end

-- The game's art: faded, or emptied where the game writes its alpha.
for _, k in ipairs({ "SpellCastAnimFrame", "InterruptDisplay", "TargetReticleAnimFrame", "CooldownFlash", "AutoCastOverlay", "Flash", "NewActionTexture", "LevelLinkLockIcon" }) do
	assert(A[k]:GetAlpha() == 0, k .. " still draws")
end
assert(not A.Border:GetTexture() and not A.SpellHighlightTexture:GetTexture(), "the border or the search glow still draws")

-- In combat from here: parts are made as states first turn on.
stub.inCombat = true
stub.advance(0.2)
local function bar(b)
	for _, c in ipairs({ b:GetChildren() }) do
		if not stub.guarded[c] then
			for _, d in ipairs({ c:GetChildren() }) do if d.timer and d:IsVisible() then return d end end
		end
	end
end
stub.cast(A, 0.25)
assert(edge(A, "accent") and bar(A) and near(bar(A):GetValue(), 0.25), "a cast does not fill the button")
stub.castDone(A)
assert(not bar(A) and not edge(A, "accent") and count(A) > idle, "a cast done has no flash")
-- Cast again before the burst is over: the game's frame never hid.
stub.cast(A, 0.1)
assert(bar(A) and near(bar(A):GetValue(), 0.1), "a recast during the burst is missed")
-- Pushed back: the client's new time.
stub.playerCast.part = 0.05
stub.fire("UNIT_SPELLCAST_DELAYED", "player")
assert(near(bar(A):GetValue(), 0.05), "a pushed back cast keeps its old time")
stub.castOver(A)
back("a stopped cast")
stub.cast(A, 0.25, true)
assert(near(bar(A):GetValue(), 0.75), "a channel does not drain")
stub.castOver(A)
back("a channel")
for _, s in ipairs({ { "InterruptDisplay", "danger" }, { "TargetReticleAnimFrame", "accent" }, { "CooldownFlash" } }) do
	stub.stateFrame(A, s[1], true)
	assert(count(A) > idle and (not s[2] or edge(A, s[2])), s[1] .. ": nothing of ours")
	if s[1] == "TargetReticleAnimFrame" then
		local t = edge(A, "accent")
		assert(t:GetHeight() >= 2 * Theme.Pixel(t:GetParent()) - 1e-3, "the placing edge is thin")
	end
	stub.stateFrame(A, s[1], false)
	back(s[1])
end
-- A proc: the alert made now, in combat, and faded.
ActionButtonSpellAlertManager:ShowAlert(A)
assert(A.SpellActivationAlert:GetAlpha() == 0 and edge(A, "accent"), "a proc made in combat keeps the game's look")
ActionButtonSpellAlertManager:HideAlert(A)
back("a proc")
SharedActionButton_RefreshSpellHighlight(A, true)
assert(edge(A, "text"), "a spell looked for has no edge")
SharedActionButton_RefreshSpellHighlight(A, nil)
back("a spell looked for")
stub.gameEvent(function() A.flashing = 1 end, "PLAYER_ENTER_COMBAT")
assert(edge(A, "danger"), "no edge while attacking")
A.Flash:Show()
stub.advance(0.1)
A.Flash:Hide()
assert(edge(A, "danger"), "the attack's edge follows the game's blink")
stub.gameEvent(function() A.flashing = 0 end, "PLAYER_LEAVE_COMBAT")
back("an attack")
for _, s in ipairs({ { "Border", "success" }, { "NewActionTexture" }, { "LevelLinkLockIcon" } }) do
	stub.gameEvent(function() A[s[1]]:Show() end, "ACTIONBAR_SLOT_CHANGED", 1)
	assert(count(A) > idle and (not s[2] or edge(A, s[2])), s[1] .. ": nothing of ours")
	if s[1] == "NewActionTexture" then -- hovered: no event, the global says so
		ClearNewActionHighlight(1)
		A.NewActionTexture:Hide()
		stub.advance(0.05)
	else
		stub.gameEvent(function() A[s[1]]:Hide() end, "ACTIONBAR_SLOT_CHANGED", 1)
	end
	back(s[1])
end
-- A lock that turns with the slot's usability alone (a level link).
local locked
C_LevelLink = { IsActionLocked = function(slot) return slot == locked end }
for _, v in ipairs({ 1, false }) do
	locked = v
	stub.gameEvent(function() A.LevelLinkLockIcon:SetShown(v == 1) end, "ACTION_USABLE_CHANGED", { { slot = 1, usable = v ~= 1, noMana = false } })
	assert((count(A) > idle) == (v == 1), "a level link's lock does not follow the slot's usability")
end
local P = PetActionButton1
local petIdle = count(P)
stub.stateFrame(P, "AutoCastOverlay", true, false)
assert(count(P) == petIdle + 8, "no brackets with autocast available")
stub.stateFrame(P, "AutoCastOverlay", false, false)
assert(count(P) == petIdle, "the brackets stayed")

-- One edge, the first of: interrupted, attack, proc, placing, casting, checked, looked for, equipped.
stub.gameEvent(function() A.Border:Show() end, "ACTIONBAR_SLOT_CHANGED", 1)
SharedActionButton_RefreshSpellHighlight(A, true)
assert(edge(A, "text") and not edge(A, "success"), "equipped over looked for")
stub.gameEvent(function() A:SetChecked(true) end, "ACTIONBAR_UPDATE_STATE")
assert(not edge(A, "text"), "looked for over checked")
stub.cast(A, 0.5)
assert(edge(A, "accent"), "checked over casting")
stub.gameEvent(function() A.flashing = 1 end, "START_AUTOREPEAT_SPELL")
assert(edge(A, "danger") and not edge(A, "accent"), "casting over an attack")
stub.castOver(A)
stub.gameEvent(function() A.flashing = 0; A:SetChecked(false) end, "STOP_AUTOREPEAT_SPELL")
SharedActionButton_RefreshSpellHighlight(A, false)
assert(edge(A, "success"), "equipped has no edge once alone")
assert(near(select(4, edge(A, "success"):GetVertexColor()), 0.6), "the equipped edge is not dimmed")

-- An idle frame with states on reads the pressed state alone.
stub.advance(0.2)
local n = stub.countReads(function() stub.advance(0.05) end)
for k, v in pairs(n) do assert(v == 0 or k == "GetButtonState", "an idle frame calls " .. k) end

-- Off, live: the game's art back and ours gone; on again with a state up: ours back.
stub.inCombat = false
ActionButtonSpellAlertManager:ShowAlert(A)
PolestarUI.Switch("actionbars", false)
assert(#ours(A) == 0, "ours still shows switched off")
assert(A.SpellActivationAlert:GetAlpha() == 1 and A.InterruptDisplay:GetAlpha() == 1 and A.Flash:GetAlpha() == 1, "the game's state art is not back")
assert(A.Border:GetAtlas() == "UI-HUD-ActionBar-IconFrame-Border" and A.SpellHighlightTexture:GetAtlas(), "the emptied art is not back")
stub.stateFrame(A, "InterruptDisplay", true)
assert(#ours(A) == 0, "a state drew ours switched off")
stub.stateFrame(A, "InterruptDisplay", false)
PolestarUI.Switch("actionbars", true)
stub.advance(0.1)
assert(A.SpellActivationAlert:GetAlpha() == 0 and edge(A, "accent"), "a proc up as the look came on is missed")
Theme.Refresh()
assert(edge(A, "accent"), "a theme change lost the state")
ActionButtonSpellAlertManager:HideAlert(A)
stub.gameEvent(function() A.Border:Hide() end, "ACTIONBAR_SLOT_CHANGED", 1)
back("all of it")

-- The demo's way in (tools/live/states.lua): ours alone, the game's state kept.
assert(PolestarUI.ButtonLook.state(A, "proc", true) and edge(A, "accent"), "the demo shows nothing")
PolestarUI.ButtonLook.state(A, "proc", false)
back("the demo")

-- The picture.
stub.inCombat = true
stub.cast(ActionButton1, 0.6)
stub.stateFrame(ActionButton2, "InterruptDisplay", true)
stub.stateFrame(ActionButton3, "TargetReticleAnimFrame", true)
ActionButtonSpellAlertManager:ShowAlert(ActionButton4)
stub.gameEvent(function() ActionButton5.flashing = 1; ActionButton5:SetChecked(true) end, "PLAYER_ENTER_COMBAT")
stub.stateFrame(ActionButton6, "CooldownFlash", true)
stub.gameEvent(function() ActionButton7.NewActionTexture:Show(); ActionButton10.LevelLinkLockIcon:Show() end, "ACTIONBAR_SLOT_CHANGED", 0)
SharedActionButton_RefreshSpellHighlight(ActionButton9, true)
stub.stateFrame(PetActionButton1, "AutoCastOverlay", true, true)
stub.stateFrame(PetActionButton2, "AutoCastOverlay", true, false)
