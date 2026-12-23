--@ title: Chat: the window head (the guide window's plain row) and shadow, docked and floating
--@ roots: GeneralDockManager, ChatFrame1, ChatFrame1ButtonFrame, ChatFrame1Tab, ChatFrame2Tab, ChatFrame3, ChatFrame3ButtonFrame, ChatFrame3Tab
--@ stubs: stub_chat.lua
--@ saved: PolestarUIDB = { chatFade = false, chatRest = 0.35, chatHides = "never" }
-- The chat as a guide panel (the player's pick, 2026-12-17, as the damage meter's head): over the docked tabs a plain head row, the window's ground with the guide's divider along its foot (the selected tab's underline on it), no starlit band and no rim, whatever Polestar's Header band and Rim say; round header and window the window shadow (Polestar's Shadow, live). The docked window's side strip has the divider along its inner edge. A window pulled off the dock gets a header of its own under its tab, with the same divider and shadow; docked again, it is gone. With "Fade chat when idle" the divider and shadow rest with the ground. Switched off, nothing of ours is left.
local T = Polestar.Theme
local function near(a, b) return math.abs(a - b) < 1e-6 end
-- Our shown textures on f whose file is `file`.
local function art(f, file)
	local out = {}
	for _, r in ipairs({ f:GetRegions() }) do
		local t = r.GetTexture and tostring(r:GetTexture())
		if t and t:find("Polestar") and t:sub(-#file - 1) == "\\" .. file and r:IsShown() then out[#out + 1] = r end
	end
	return out
end
local function ours(f) local n = 0 for _, r in ipairs({ f:GetRegions() }) do if r.GetTexture and tostring(r:GetTexture()):find("Polestar") and r:IsShown() then n = n + 1 end end return n end
-- The guide's dividers (white, BORDER 6, under the hairlines' 7): a header's foot, a docked window's strip seam.
local function rules(f) local out = {} for _, r in ipairs(art(f, "white")) do local l, sub = r:GetDrawLayer() if l == "BORDER" and sub == 6 then out[#out + 1] = r end end return out end
local function overlay(f) local n = 0 for _, r in ipairs(art(f, "white")) do if r:GetDrawLayer() == "OVERLAY" then n = n + 1 end end return n end
-- No band, haze or rim ever; `rule` dividers and `shadow` shadow parts.
local function is(f, rule, shadow)
	return #art(f, "band") == 0 and #art(f, "band-stars") == 0 and #art(f, "glow") == 0 and overlay(f) == 0 and #rules(f) == rule and #art(f, "shadow") == shadow
end
local dock = GeneralDockManager
stub.chatSample()
stub.advance(0.3)
-- Docked (fade off: warm): the divider and the shadow on the dock, under the tabs; on the window only its strip's seam.
assert(is(dock, 1, 16), "the docked header is not a plain row with its divider and shadow")
assert(is(ChatFrame1, 1, 0), "a docked window carries a head of its own, or its strip has no seam")
local rule = rules(dock)[1]
local dr, dg, db, da = T.Wash("divider")
local rr, rg, rb, ra = rule:GetVertexColor()
assert(near(rr, dr) and near(rg, dg) and near(rb, db) and near(ra, da), "the header's divider is not the guide's")
assert(select(1, rule:GetPoint(1)) == "BOTTOMLEFT", "the divider not along the header's foot")
-- Polestar's Header band and Rim never bring a band or rim back; the shadow follows Polestar's live.
Polestar.Set("ui.band", true)
Polestar.Set("ui.rim", true)
stub.advance(0.3)
assert(is(dock, 1, 16), "Polestar's band or rim drew on the chat's plain head")
Polestar.Set("ui.band", nil)
Polestar.Set("ui.rim", nil)
Polestar.Set("ui.shadow", false)
stub.advance(0.3)
assert(is(dock, 1, 0), "the shadow shows with Polestar's shadow off")
Polestar.Set("ui.shadow", nil)
stub.advance(0.3)
-- A second window, docked: no header of its own. Pulled off the dock: its own, 32 tall on its ground, under its tab (which sits on the ground's top), with the head and the shadow round both.
local loot = stub.makeChat(3, "Loot")
loot:Hide()
stub.dockDynamic(ChatFrame3Tab, ChatFrame2Tab)
PolestarUI.modules.chat.Apply()
stub.advance(0.1)
assert(is(loot, 1, 0), "a docked second window has a header")
stub.undockChat(loot, 620, 120)
loot:AddMessage("You receive loot: [Runecloth]", 0.2, 0.9, 0.2)
stub.advance(0.3)
assert(is(loot, 1, 16), "a floating window has no header divider or shadow (or keeps its strip seam)")
assert(is(dock, 1, 16), "the dock lost its head to the floating window")
local ground, strip
for _, r in ipairs(art(loot, "white")) do
	local l, s = r:GetDrawLayer()
	if l == "BACKGROUND" and s == -8 then if r:GetHeight() == 32 then strip = r else ground = r end end
end
local p, rel, rp, _, y = strip:GetPoint(1)
assert(p == "BOTTOMLEFT" and rel == ground and rp == "TOPLEFT" and y == 0, "the floating header not on the window's ground")
local tp, trel, trp, _, ty = ChatFrame3Tab:GetPoint(1)
assert(tp == "BOTTOMLEFT" and trel == loot.Background and trp == "TOPLEFT" and ty == 0 and ChatFrame3Tab:GetHeight() == 32, "the floating tab not in its header")
assert(near(select(4, strip:GetVertexColor()), T.GroundAlpha()), "the floating header's ground not the window's")
-- Its fold (minimise) button on the header's right end, not atop the button strip inside the ground; its resize grip the game's, shown, with no frame of ours taking the mouse over the window.
local fold = loot.buttonFrame.minimizeButton
local fp, frel, frp, fx, fy = fold:GetPoint(1)
assert(fold:IsShown() and fold:GetNumPoints() == 1 and fp == "RIGHT" and frel == strip and frp == "RIGHT" and fx == 0 and fy == 0, "the fold button not on the floating header")
assert(loot.ResizeButton:IsShown(), "the floating window's resize grip hidden")
-- Its strip, now empty, keeps no room: the ground hangs off the window's own ground only (6 each side, the scroll bar inside), never the button frame.
for i = 1, ground:GetNumPoints() do
	assert(select(2, ground:GetPoint(i)) == loot.Background, "a floating window's ground still keeps its button strip's room")
end
for _, c in ipairs({ loot:GetChildren() }) do
	assert(c:GetName() or c == loot.ScrollBar or c == loot.ScrollToBottomButton or not c:IsMouseEnabled(), "a frame of ours takes the mouse over the floating window")
end
-- Made uninteractable floating (FCF_SetUninteractable: its links off, the dock's untouched). Ours leaves links and edit boxes to the game: every window's links as the game set them, no frame of ours taking the mouse over a window, its strip or the dock, and each edit box still hanging from its own window (which one shows is ChatFrameUtil.ChooseBoxForSend's pick).
loot.isUninteractable = true
loot:SetHyperlinksEnabled(false)
PolestarUI.modules.chat.Apply()
stub.advance(0.3)
assert(ChatFrame1:GetHyperlinksEnabled() and not loot:GetHyperlinksEnabled(), "ours changed a window's clickable links")
for _, host in ipairs({ ChatFrame1, ChatFrame1.buttonFrame, loot, loot.buttonFrame, dock }) do
	for _, c in ipairs({ host:GetChildren() }) do
		assert(c:GetName() or c == host.ScrollBar or c == host.ScrollToBottomButton or not c:IsMouseEnabled(), "a frame of ours takes the mouse over " .. host:GetName())
	end
end
for _, f in ipairs({ ChatFrame1, loot }) do
	local e = f.editBox
	assert(e:GetNumPoints() == 2 and select(2, e:GetPoint(1)) == f and select(2, e:GetPoint(2)) == f, f:GetName() .. "'s edit box moved off its window")
end
loot.isUninteractable = nil
loot:SetHyperlinksEnabled(true)
-- In game the floating tab sat 2px above the window's ground: its label, wash and underline are moved down onto the header, as a dynamic docked tab's are.
FCF_SetTabPosition(loot)
ChatFrame3Tab.y = 2
stub.advance(0.1)
assert(select(5, ChatFrame3Tab.Text:GetPoint()) == select(5, ChatFrame1Tab.Text:GetPoint()) - 2, "a floating tab's label not moved onto its header")
-- Docked again: its header, head and shadow gone (the dock's is over it); pulled off again, back.
-- Each from rest, in its next frame.
local docked = ours(ChatFrame1)
stub.advance(4)
stub.dockChat(loot, ChatFrame2Tab)
loot:Show()
stub.advance(0.05)
assert(is(loot, 1, 0) and ours(loot) == docked, "the header stays on a window docked again")
stub.advance(4)
stub.undockChat(loot, 620, 120)
stub.advance(0.05)
assert(is(loot, 1, 16), "the header not back on a window pulled off again")
-- "Fade chat when idle": at rest the divider and the shadow rest with the ground (0.35 of them).
PolestarUIDB.chatFade = true
stub.advance(1.2)
local _, _, _, sa = PolestarUI.HUD.ShadowColor()
assert(near(select(4, rule:GetVertexColor()), da * 0.35) and near(select(4, rules(loot)[1]:GetVertexColor()), da * 0.35), "the divider does not rest with the ground")
assert(near(select(4, art(dock, "shadow")[1]:GetVertexColor()), sa * (T.GroundAlpha() * 0.35 + 0.1)), "the shadow does not rest with the ground")
PolestarUIDB.chatFade = false
stub.advance(0.3)
assert(near(select(4, rule:GetVertexColor()), da), "the divider not warm again")
-- Switched off: nothing of ours on the dock, the docked window or the floating one; on again, all back at once.
PolestarUI.Switch("chat", false)
local op, orel, orp, _, oy = fold:GetPoint(1)
assert(op == "TOP" and orel == loot.buttonFrame and orp == "TOP" and oy == 4, "the fold button not back atop the button strip when off")
assert(ours(dock) == 0 and ours(ChatFrame1) == 0 and ours(loot) == 0, "ours still shows with the chat off")
stub.advance(0.3)
assert(ours(dock) == 0 and ours(loot) == 0, "ours came back while off")
PolestarUI.Switch("chat", true)
assert(is(dock, 1, 16) and is(loot, 1, 16), "not back when on again")
stub.advance(0.3)
stub.assertNoErrors()
