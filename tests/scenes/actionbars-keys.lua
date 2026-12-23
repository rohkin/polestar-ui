--@ title: Action bars: modifier keys
--@ roots: MainActionBar
--@ stubs: stub_actionbars.lua
--@ saved: PolestarUIDB = { hudFade = false }
-- Modifier keys as the game writes them (GetBindingText(key, 1)) into its fixed key box (the button's width less 8): short ones ("s-Q", "c-F", "a-1") whole at the game's size; a wider one ("a-PgDn") shrinks to fit; spelt-out ones ("s-Mouse Wheel Up", "c-Mouse Button 4", "a-Num Pad 5") are faded and said short over them by a string of ours ("s-WU", "c-M4", "a-N5"; the hyphen dropped too while still too wide), never cut to "s-M…". The fifth out of range: ours turns red with the game's. A key rebound later fits again.
local size = select(2, ActionButton1.HotKey:GetFont())
local KEYS = { "s-Q", "c-F", "a-1", "a-PgDn", "s-Mouse Wheel Up", "c-Mouse Wheel Down", "c-Mouse Button 4", "a-Num Pad 5" }
stub.advance(0.2)
stub.gameEvent(function() for i, k in ipairs(KEYS) do _G["ActionButton" .. i].HotKey:SetText(k) end end, "UPDATE_BINDINGS")
-- The text drawn on a key: the game's, or ours over it when the game's is faded.
local function drawn(b)
	if b.HotKey:GetAlpha() ~= 0 then return b.HotKey end
	for _, r in ipairs({ b.HotKey:GetParent():GetRegions() }) do
		if r ~= b.HotKey and r ~= b.Count and r.GetText and r:IsShown() then return r end
	end
end
local function whole(fs) return fs:GetUnboundedStringWidth() <= ActionButton1.HotKey:GetWidth() end
for i, k in ipairs(KEYS) do
	local fs = drawn(_G["ActionButton" .. i])
	assert(fs, k .. ": no key drawn")
	assert(fs:GetFont() == (Polestar.Theme.FontSpec("number")), k .. ": not in Polestar's face")
	assert(select(2, fs:GetFont()) >= 9, k .. ": below 9")
	assert(whole(fs), k .. ": cut short (" .. fs:GetText() .. ", " .. fs:GetUnboundedStringWidth() .. ")")
end
for i = 1, 3 do
	assert(drawn(_G["ActionButton" .. i]) == _G["ActionButton" .. i].HotKey and select(2, _G["ActionButton" .. i].HotKey:GetFont()) == size, KEYS[i] .. ": a short key changed")
end
-- (The modifier's hyphen goes only when the short key is still too wide.)
local function said(b, ...) local t = drawn(b):GetText(); for _, v in ipairs({ ... }) do if t == v then return true end end end
assert(said(ActionButton5, "s-WU", "sWU") and said(ActionButton7, "c-M4", "cM4") and said(ActionButton8, "a-N5", "aN5"), "a spelt-out key is not said short: " .. drawn(ActionButton5):GetText())
-- Out of range (the game reddens its key): ours follows; unbound later (the game hides it): ours hides.
stub.advance(0.2)
stub.gameEvent(function() ActionButton5.HotKey:SetVertexColor(1, 0.1, 0.1) end, "ACTION_RANGE_CHECK_UPDATE", ActionButton5.action, false, true)
assert(select(1, drawn(ActionButton5):GetVertexColor()) == 1 and select(2, drawn(ActionButton5):GetVertexColor()) == 0.1, "ours is not red with the game's key")
-- Only a key said short by ours is followed: a whole one's slot in or out of range reads nothing.
stub.advance(0.2)
local n = stub.countReads(function() stub.fire("ACTION_RANGE_CHECK_UPDATE", ActionButton1.action, false, true); stub.advance(0.05) end)
assert(n.GetVertexColor == 0 and n.GetText == 0, "a whole key's range check is read")
-- A pet button's range is the pet bar's own OnUpdate, with no event: followed each frame while its key is said short.
local petKey = PetActionButton1.HotKey:GetText()
stub.gameEvent(function() PetActionButton1.HotKey:SetText("s-Mouse Wheel Up") end, "UPDATE_BINDINGS")
stub.advance(0.2)
PetActionButton1.HotKey:SetVertexColor(1, 0.1, 0.1)
stub.advance(0.05)
assert(drawn(PetActionButton1) ~= PetActionButton1.HotKey and select(2, drawn(PetActionButton1):GetVertexColor()) == 0.1, "a pet's short key is not red with the game's")
stub.gameEvent(function() PetActionButton1.HotKey:SetText(petKey); PetActionButton1.HotKey:SetVertexColor(1, 1, 1) end, "GAME_PAD_ACTIVE_CHANGED")
assert(drawn(PetActionButton1) == PetActionButton1.HotKey, "the pet's key is not the game's again")
-- Rebound: a short key back as the game's, a long one said short.
stub.gameEvent(function()
	ActionButton7.HotKey:SetText("c-E")
	ActionButton3.HotKey:SetText("a-Mouse Button 5")
end, "UPDATE_BINDINGS")
assert(drawn(ActionButton7) == ActionButton7.HotKey and select(2, ActionButton7.HotKey:GetFont()) == size, "a rebound short key is not the game's at its size")
assert(said(ActionButton3, "a-M5", "aM5"), "a rebound long key is not said short")
-- Switched off: the game's keys back, ours gone.
PolestarUI.Switch("actionbars", false, true)
assert(ActionButton5.HotKey:GetAlpha() == 1 and drawn(ActionButton5) == ActionButton5.HotKey, "the game's key is not back")
PolestarUI.Switch("actionbars", true, true)
stub.advance(0.2)
stub.gameEvent(function() ActionButton5.HotKey:SetVertexColor(0.6, 0.6, 0.6) end, "ACTION_RANGE_CHECK_UPDATE", ActionButton5.action, true, true)
