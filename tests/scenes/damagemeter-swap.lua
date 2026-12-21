--@ title: Damage meter: swapped with the loot window in a fight
--@ roots: PolestarUIDamageMeter1, ChatFrame3, ChatFrame3Tab
--@ stubs: stub_chat.lua, stub_damagemeter.lua
--@ saved: PolestarUIDB = { chatFade = true, chatRest = 0.35, chatHides = "never" }
-- The loot window (Chat, made on request): a game chat window off the dock at the bottom right, mirrored on the first,
-- taking the loot, money, currency, skill, XP, honour and reputation lines from the others. The meter's Visibility
-- "Swap with the loot window": hidden out of a fight; in one, its first window on the loot window's box (header to
-- ground, above its tab) and the loot window hidden; a few seconds after, back. Without a loot window: In combat.
local Chat, DM = PolestarUI.modules.chat, PolestarUI.modules.damagemeter
assert(Chat.MakeLootWindow(), "the loot window is not made")
local L = ChatFrame3
assert(L and L:IsShown() and not L.isDocked, "the loot window is not shown off the dock")
assert(PolestarUIDB.lootChat == 3 and Chat.LootWindow() == L, "the loot window is not kept")
for _, g in ipairs({ "LOOT", "MONEY", "CURRENCY", "SKILL", "COMBAT_XP_GAIN", "COMBAT_HONOR_GAIN", "COMBAT_FACTION_CHANGE" }) do
	assert(L:ContainsMessageGroup(g), "the loot window lacks " .. g)
	assert(not ChatFrame1:ContainsMessageGroup(g), "the first window still takes " .. g)
end
assert(ChatFrame1:ContainsMessageGroup("SAY") and not L:ContainsMessageGroup("SAY"), "talk moved too")
assert(L:IsEventRegistered("CHAT_MSG_LOOT") and not ChatFrame1:IsEventRegistered("CHAT_MSG_LOOT"), "loot lines go to the wrong window")
assert(stub.savedChat[3] and math.abs(L:GetWidth() - ChatFrame1:GetWidth()) < 0.01, "its place and size are not saved")
local pt, _, rel, x, y = L:GetPoint(1)
assert(pt == "BOTTOMRIGHT" and rel == "BOTTOMRIGHT" and x == -math.max(8, ChatFrame1:GetLeft()) and y == ChatFrame1:GetBottom(), "not mirrored on the first window: " .. table.concat({ tostring(pt), tostring(rel), tostring(x), tostring(y), tostring(ChatFrame1:GetLeft()), tostring(ChatFrame1:GetBottom()) }, " "))
-- Asked again: it is the loot window already, nothing done (no reload).
assert(not Chat.MakeLootWindow() and not rawget(_G, "ChatFrame4"), "made twice")
-- A loot window of the player's own (a window but the first taking loot lines) is found without ours.
PolestarUIDB.lootChat = nil
assert(Chat.LootWindow() == L, "the player's own loot window is not found")
local f, top, foot = PolestarUI.LootChat()
assert(f == L and top and foot, "no box for the meter")

DM.SetOption("visibility", DM.SWAP)
local w = DM.Window(1)
assert(not w:IsShown() and L:GetAlpha() == 1, "out of a fight the meter shows or the loot window hides")
stub.inCombat = true
stub.fire("PLAYER_REGEN_DISABLED")
stub.damage({ { name = "Thrall", class = "SHAMAN", amount = 412000, aps = 6866 }, { name = "Jaina", class = "MAGE", amount = 388000, aps = 6466, me = true } })
stub.dmUpdate()
assert(L:GetAlpha() == 0, "right after the event: " .. L:GetAlpha() .. " " .. tostring(w.covering) .. " " .. tostring(w:IsShown()))
stub.advance(0.2)
assert(w:IsShown() and w.covering, "in a fight the meter does not swap in")
assert(select(2, w:GetPoint(1)) == foot and L:GetAlpha() == 0, "the meter is not on the loot window box, or the window shows: " .. tostring(select(2, w:GetPoint(1)) == foot) .. " " .. L:GetAlpha())
-- Exactly the box: the ground's sides and foot, lifted to the header's top (HEADER, 32, over the ground; the stub
-- lays nothing out, so the anchors are checked): the swap does not jump.
local box = {}
for i = 1, w:GetNumPoints() do
	local p, rel, rp, x, y = w:GetPoint(i)
	box[p] = rel == foot and rp == p and x == 0 and y
end
assert(box.TOPLEFT == top:GetHeight() and box.TOPRIGHT == top:GetHeight() and box.BOTTOM == 0,
	"the meter is not the loot window's box: " .. tostring(box.TOPLEFT) .. " " .. tostring(box.TOPRIGHT) .. " " .. tostring(box.BOTTOM))
assert(w:GetFrameLevel() > ChatFrame3Tab:GetFrameLevel(), "the meter is under the loot window's tab")
assert(not w.grip:IsShown(), "swapped in, the meter can still be resized")
stub.inCombat = false
stub.fire("PLAYER_REGEN_ENABLED")
stub.advance(2)
assert(w:IsShown() and L:GetAlpha() == 0, "the meter leaves at once after the fight")
stub.advance(2.5)
assert(not w:IsShown() and not w.covering and L:GetAlpha() == 1, "the meter does not hand the window back after the fight: " .. tostring(w:IsShown()) .. tostring(w.covering) .. L:GetAlpha())
-- A fight again before the delay ends: it stays.
stub.inCombat = true
stub.fire("PLAYER_REGEN_DISABLED")
stub.inCombat = false
stub.fire("PLAYER_REGEN_ENABLED")
stub.advance(1)
stub.inCombat = true
stub.fire("PLAYER_REGEN_DISABLED")
stub.advance(5)
assert(w:IsShown() and L:GetAlpha() == 0, "a new fight inside the delay hid the meter")
stub.inCombat = false
stub.fire("PLAYER_REGEN_ENABLED")
stub.advance(4.5)
-- The toggle (key binding, /pui meter, the glyphs): out of a fight the meter swaps in and stays; its own glyph hands
-- the window back. In a fight, hidden through it and not back for the delay after.
assert(not w:IsShown(), "the meter did not leave before the toggle")
PolestarUI.Show("damagemeter")
stub.advance(0.2)
assert(w:IsShown() and w.covering and L:GetAlpha() == 0 and w.loot:IsShown(), "the toggle does not swap the meter in")
stub.advance(10)
assert(w:IsShown(), "the toggled meter left on its own")
stub.RunScript(w.loot, "OnClick")
assert(not w:IsShown() and L:GetAlpha() == 1, "the meter's glyph does not hand the loot window back")
stub.advance(0.2)
assert(ChatFrame3Tab.Text:GetAlpha() > 0, "handed back, the loot window's tab label stays hidden")
-- Handed back while the chat is idle (Chat hides): the chat wakes, so the window, its lines and its tab show again
-- (an idle chat stayed hidden until the mouse or a talk line came; loot lines do not wake it).
Chat.SetOption("chatHides", "idle")
Chat.SetOption("chatIdle", 3)
PolestarUI.Show("damagemeter")
stub.advance(4)
assert(w:IsShown() and w.covering and ChatFrame1:GetAlpha() == 0, "the chat did not go idle under the meter")
stub.RunScript(w.loot, "OnClick")
stub.advance(0.5)
assert(not w:IsShown() and L:GetAlpha() == 1 and ChatFrame3Tab.Text:GetAlpha() > 0,
	"handed back to an idle chat, the loot window stays hidden: " .. L:GetAlpha() .. " " .. ChatFrame3Tab.Text:GetAlpha())
Chat.SetOption("chatHides", "never")
Chat.SetOption("chatIdle", nil)
stub.advance(0.5)
stub.inCombat = true
stub.fire("PLAYER_REGEN_DISABLED")
stub.advance(0.2)
PolestarUI.Show("damagemeter")
assert(not w:IsShown() and L:GetAlpha() == 1, "the toggle does not hide the meter in a fight")
stub.inCombat = false
stub.fire("PLAYER_REGEN_ENABLED")
stub.advance(0.5)
assert(not w:IsShown(), "the hidden meter came back after the fight")
stub.inCombat = true
stub.fire("PLAYER_REGEN_DISABLED")
stub.advance(0.2)
assert(w:IsShown() and w.covering, "the next fight does not swap the meter in again")
stub.inCombat = false
stub.fire("PLAYER_REGEN_ENABLED")
stub.advance(4.5)
-- In a raid: the meter stays in out of fights; switched to the loot window, it stays there through fights until
-- switched back or the raid is left.
local raid = false
IsInRaid = function() return raid end
raid = true
stub.fire("GROUP_ROSTER_UPDATE")
assert(w:IsShown() and w.covering and L:GetAlpha() == 0, "in a raid the meter is not in out of a fight")
stub.RunScript(w.loot, "OnClick")
assert(not w:IsShown() and L:GetAlpha() == 1, "in a raid the toggle does not hand the loot window back")
stub.inCombat = true
stub.fire("PLAYER_REGEN_DISABLED")
stub.advance(0.2)
stub.inCombat = false
stub.fire("PLAYER_REGEN_ENABLED")
stub.advance(5)
assert(not w:IsShown() and L:GetAlpha() == 1, "in a raid a fight undid the switch to the loot window")
raid = false
stub.fire("GROUP_ROSTER_UPDATE")
assert(not w:IsShown() and L:GetAlpha() == 1, "out of the raid the meter stays in")
-- The loot window closed: as In combat, at the meter's own place, nothing hidden.
L:Hide()
stub.inCombat = true
stub.fire("PLAYER_REGEN_DISABLED")
stub.advance(0.2)
assert(w:IsShown() and not w.covering and L:GetAlpha() == 1, "without a loot window the meter does not stand alone")
stub.inCombat = false
stub.fire("PLAYER_REGEN_ENABLED")
stub.advance(4.5)
L:Show()
-- Another visibility: the window back at full alpha, the meter at its place.
DM.SetOption("visibility", nil)
assert(w:IsShown() and not w.covering and L:GetAlpha() == 1, "Always after Swap")
stub.inCombat = true
stub.fire("PLAYER_REGEN_DISABLED")
stub.advance(0.2)
assert(not w.covering and L:GetAlpha() == 1, "Always covers the loot window")
stub.inCombat = false
stub.fire("PLAYER_REGEN_ENABLED")
-- Made in a fight: refused.
stub.inCombat = true
assert(not Chat.MakeLootWindow(), "made in a fight")
stub.inCombat = false
stub.assertNoErrors()
