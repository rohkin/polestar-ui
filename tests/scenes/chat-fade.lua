--@ title: Chat: hiding and message time
--@ roots: GeneralDockManager, ChatFrame1, ChatFrame1ButtonFrame, ChatFrameToggleVoiceDeafenButton, ChatFrameToggleVoiceMuteButton, ChatFrame1EditBox, ChatFrame1Tab, ChatFrame2Tab, ChatFrame11Tab, QuickJoinToastButton, PolestarUIChatSocialIcon
--@ stubs: stub_chat.lua
--@ saved: PolestarUIDB = { chatFade = true }
-- The defaults: messages stay 30 s on every window (a whisper window opened later too); "Fade chat when idle" (on by default) fades the chrome to 0 ("Faded chat opacity" 0), the selected tab faint, the lines stay; the mouse over it shows faded lines again. "Chat hides" in fights and when idle: 10 s with no new line in the shown window hides all of it (loot or an unlisted channel does not count; a listed channel, typing, the mouse do bring it back; a secret edit box focus errors nothing); in a fight only the chrome goes, the lines float. Never, Always, In fights; Reduce motion snaps; switched off, the game's 120 s, fading and alpha are back. Drawn in a fight: the lines over the world, no panel.
local GA = Polestar.Theme.GroundAlpha() local function near(a, b) return math.abs(a - b) < 1e-6 end
local function fill(f) for _, r in ipairs({ f:GetRegions() }) do local t = r.GetTexture and r:GetTexture()
if t and tostring(t):find("Polestar") and r:GetDrawLayer() == "BACKGROUND" then return r end end end
local C = PolestarUI.modules.chat
local function times(t) for _, n in ipairs(CHAT_FRAMES) do if _G[n]:GetTimeVisible() ~= t then return false end end return true end
local function shown() return ChatFrame1:GetAlpha() end
local trade = { "wts", "Seller", "", "2. Trade - City", "", "", 0, 2, "Trade" }
local lfg = { "lfm", "Leader", "", "4. LookingForGroup", "", "", 0, 4, "LookingForGroup" }

stub.chatSample()
FCF_OpenTemporaryWindow("WHISPER", "Thrall", ChatFrame1)
assert(C.Option("chatLineTime") == 30 and times(30), "messages do not stay 30 s on every window")

-- At rest, faded to 0 (the guide window's Transparent look): no ground, side icons or conversation icon, the selected tab's label faint (0.55), the others gone; the lines stay.
stub.advance(1.1)
assert(near(fill(ChatFrame1):GetAlpha(), 0) and near(ChatFrame1Tab.Text:GetAlpha(), 0.55) and ChatFrame2Tab.Text:GetAlpha() == 0 and ChatFrameChannelButton.Icon:GetAlpha() == 0 and ChatFrame11Tab.conversationIcon:GetAlpha() == 0, "not clear at rest")
assert(shown() == 1, "the lines went with the fade")
-- Warm: all of it, and the faded lines back; cooled, every line its time again.
FCF_FadeInChatFrame() stub.advance(0.2)
assert(near(fill(ChatFrame1):GetAlpha(), GA) and not ChatFrame1:GetFading(), "not warm, or the faded lines not back")
local resets = ChatFrame1.resets
FCF_FadeOutChatFrame() stub.advance(0.05)
assert(ChatFrame1:GetFading() and ChatFrame1.resets == resets + 1, "the lines do not fade again after the mouse leaves")

-- Idle: 10 s after the mouse left, the whole chat goes (eased).
stub.advance(9)
assert(shown() == 1, "hidden before 10 s")
stub.advance(1.7)
assert(shown() == 0, "not hidden when idle")
FCF_StartAlertFlash(ChatFrame11)
assert(ChatFrame11Tab.glow:IsShown() and ChatFrame11Tab.glow:GetAlpha() > 0, "the whisper's alert glow is gone")
-- Loot and a channel the window does not list are no new line; a listed channel is.
stub.fire("CHAT_MSG_LOOT", "You receive loot: [Linen Cloth].") stub.fire("CHAT_MSG_CHANNEL", unpack(lfg)) stub.advance(0.4)
assert(shown() == 0, "loot or an unlisted channel woke the chat")
stub.fire("CHAT_MSG_CHANNEL", unpack(trade)) stub.advance(0.4)
assert(shown() == 1, "a new line in the shown window did not bring it back")
-- Typing brings it back; a secret focus (dungeon fights) reads the game's active box.
stub.advance(11)
assert(shown() == 0, "not hidden again")
stub.activateChat(ChatFrame1EditBox) stub.advance(0.4)
assert(shown() == 1, "typing did not bring it back")
local box = ChatFrame1EditBox
box.HasFocus = function() return stub.SECRET end stub.advance(0.1)
assert(shown() == 1 and fill(box):IsShown(), "a secret focus lost the footer")
box.HasFocus = nil
stub.deactivateChat(box) stub.advance(11)
assert(shown() == 0, "not hidden after typing")

-- In a fight only the chrome goes; the lines stay, idle or not; the mouse brings the chrome back.
PolestarUIDB.chatFade = false
stub.fire("CHAT_MSG_CHANNEL", unpack(trade)) stub.advance(0.4)
stub.inCombat = true stub.fire("PLAYER_REGEN_DISABLED") stub.advance(0.7)
assert(near(fill(ChatFrame1):GetAlpha(), 0) and ChatFrame1Tab.Text:GetAlpha() == 0 and shown() == 1, "a fight did not float the lines")
stub.advance(11)
assert(shown() == 1, "idle hid the lines in a fight")
FCF_FadeInChatFrame() stub.advance(0.4)
assert(near(fill(ChatFrame1):GetAlpha(), GA), "the mouse did not bring the chrome back in a fight")
FCF_FadeOutChatFrame() stub.advance(0.7)
stub.inCombat = false stub.fire("PLAYER_REGEN_ENABLED") stub.advance(0.4)
assert(near(fill(ChatFrame1):GetAlpha(), GA) and shown() == 1, "not back after the fight")

-- The other modes.
C.SetOption("chatHides", "never") stub.advance(12)
assert(shown() == 1 and near(fill(ChatFrame1):GetAlpha(), GA), "Never hid it")
C.SetOption("chatHides", "always") stub.advance(0.7)
assert(near(fill(ChatFrame1):GetAlpha(), 0) and shown() == 1, "Always: not floating")
C.SetOption("chatHides", "combat") stub.advance(12)
assert(near(fill(ChatFrame1):GetAlpha(), GA) and shown() == 1, "In fights hid it out of a fight")
C.SetOption("chatHides", nil)
assert(C.Option("chatHides") == "idle", "the default is not In fights and when idle")
-- Reduce motion: at once.
Polestar.Set("ui.reduceMotion", true)
stub.advance(10.1)
assert(shown() == 0, "Reduce motion: not hidden at once")
stub.fire("CHAT_MSG_CHANNEL", unpack(trade)) stub.advance(0.05)
assert(shown() == 1, "Reduce motion: not back at once")
Polestar.Set("ui.reduceMotion", false)
-- Hide after: live.
C.SetOption("chatIdle", 3) stub.advance(3.7)
assert(shown() == 0, "Hide after not live")
C.SetOption("chatIdle", nil) stub.advance(0.4)
-- Messages stay: live, every window.
C.SetOption("chatLineTime", 60)
assert(times(60), "the line time not live")
C.SetOption("chatLineTime", nil)

-- Switched off: the game's time, fading and alpha.
FCF_FadeInChatFrame() stub.advance(0.1)
PolestarUI.Switch("chat", false)
assert(times(120) and ChatFrame1:GetFading() and shown() == 1, "the game's line time and fading not back")
PolestarUI.Switch("chat", true) FCF_FadeOutChatFrame() stub.advance(11)
assert(shown() == 0 and times(30), "not on again")
PolestarUI.Switch("chat", false)
assert(shown() == 1, "the chat's alpha not given back")
PolestarUI.Switch("chat", true)

-- Drawn: in a fight, the lines float with no panel.
stub.fire("CHAT_MSG_CHANNEL", unpack(trade))
stub.inCombat = true stub.fire("PLAYER_REGEN_DISABLED") stub.advance(0.7)
assert(shown() == 1 and near(fill(ChatFrame1):GetAlpha(), 0), "not floating in the fight")
stub.assertNoErrors()
