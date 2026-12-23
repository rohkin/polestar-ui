-- The game's chat windows as the client builds them (FloatingChatFrame.xml,
-- ChatFrameEditBox.xml, Blizzard_CombatLog.xml): each window's Background
-- and eight border pieces, its button frame (the same art), its tab's art and
-- glow, its edit box's art and focus pieces. Colour textures stand in for the
-- client's files. The FCF calls do what Modules/Chat.lua relies on: the
-- window alpha and colour are written into the stock pieces, a tab's
-- selected art follows FCFTab_UpdateColors, a whisper opens a new window.
-- stub.chatEvent runs the message event filters, as ChatFrame_MessageEventHandler.
-- Also each window's scroll bar, grip and scroll-to-bottom button, the side
-- buttons, a minimised window, the dock's overflow list, the chat's menus
-- (Blizzard_Menu's pooled frame) and chat bubbles. As the client shows it at
-- login: the IM style's edit box shown at 0.35, every window at rest (the
-- tabs faded to 0.4 and 0.2); FCF_FadeInChatFrame warms them. Not modelled:
-- the message frame clipping a line that sticks out at its top or bottom
-- (the preview does not clip).

local PIECES = { "TopLeftTexture", "BottomLeftTexture", "TopRightTexture", "BottomRightTexture", "LeftTexture", "RightTexture", "BottomTexture", "TopTexture" }
-- Each piece's anchors on the Background: corners 8 square, edges 3 thick, 4 outside it.
local AT = {
	TopLeftTexture = { { "BOTTOMRIGHT", "TOPLEFT", 4, -4 } }, TopRightTexture = { { "BOTTOMLEFT", "TOPRIGHT", -4, -4 } },
	BottomLeftTexture = { { "TOPRIGHT", "BOTTOMLEFT", 4, 4 } }, BottomRightTexture = { { "TOPLEFT", "BOTTOMRIGHT", -4, 4 } },
	LeftTexture = { { "TOPRIGHT", "TOPLEFT", -1, 0 }, { "BOTTOMRIGHT", "BOTTOMLEFT", -1, 0 } },
	RightTexture = { { "TOPLEFT", "TOPRIGHT", 1, 0 }, { "BOTTOMLEFT", "BOTTOMRIGHT", 1, 0 } },
	TopTexture = { { "BOTTOMLEFT", "TOPLEFT", 0, 1 }, { "BOTTOMRIGHT", "TOPRIGHT", 0, 1 } },
	BottomTexture = { { "TOPLEFT", "BOTTOMLEFT", 0, -1 }, { "TOPRIGHT", "BOTTOMRIGHT", 0, -1 } },
}

-- As the client: a frame shown or hidden runs OnShow / OnHide on what is on it too
-- (Modules/Chat.lua's eyes on the windows, their tabs and the strip).
stub.cascadeVisibility = true

local CHAT_FACE = "Fonts\\ARIALN.TTF" -- ChatFontNormal's face in the client

local function bordered(f, l, t, r, b)
	local name = f:GetName()
	local bg = f:CreateTexture(name .. "Background", "BACKGROUND")
	bg:SetPoint("TOPLEFT", f, "TOPLEFT", l, t)
	bg:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", r, b)
	bg:SetColorTexture(1, 1, 1, 1)
	f.Background = bg
	for _, k in ipairs(PIECES) do
		local p = f:CreateTexture(name .. k, "BORDER")
		for _, a in ipairs(AT[k]) do p:SetPoint(a[1], bg, a[2], a[3], a[4]) end
		local corner = #AT[k] == 1
		if corner or k:find("^Left") or k:find("^Right") then p:SetWidth(corner and 8 or 3) end
		if corner or k:find("^Top") or k:find("^Bottom") then p:SetHeight(corner and 8 or 3) end
		p:SetColorTexture(0.55, 0.55, 0.6, 1)
	end
end

local function each(frame, fn)
	for _, f in ipairs({ frame, frame.buttonFrame }) do
		local name = f:GetName()
		fn(f.Background)
		for _, k in ipairs(PIECES) do fn(_G[name .. k]) end
	end
end

function FCF_SetWindowAlpha(frame, alpha)
	each(frame, function(t) t:SetAlpha(alpha) end)
	frame.oldAlpha = alpha
end

function FCF_SetWindowColor(frame, r, g, b)
	each(frame, function(t) t:SetVertexColor(r, g, b) end)
end

NORMAL_FONT_COLOR = { r = 1, g = 0.82, b = 0 }
DEFAULT_TAB_SELECTED_COLOR_TABLE = { r = 1, g = 0.5, b = 0.25 }

-- The selected art, the label and glow coloured (the window's colour, else
-- the game's gold); a whisper's conversation icon in its colour.
function FCFTab_UpdateColors(tab, selected)
	for _, k in ipairs({ "ActiveLeft", "ActiveMiddle", "ActiveRight" }) do tab[k]:SetShown(selected) end
	local c = tab.selectedColorTable or DEFAULT_TAB_SELECTED_COLOR_TABLE
	local n = tab.selectedColorTable or NORMAL_FONT_COLOR
	if tab.Text then tab.Text:SetTextColor(n.r, n.g, n.b) end
	tab.glow:SetVertexColor(c.r, c.g, c.b)
	if tab.conversationIcon then tab.conversationIcon:SetVertexColor(c.r, c.g, c.b) end
end

-- The mouse-over fades (FCF_FadeInChatFrame, FCF_FadeOutChatFrame, done at
-- once): hasBeenFaded, the ground at the window alpha, each docked tab at its
-- mouse-over or rest alpha (FCFTab_UpdateAlpha: selected 1 / 0.4, others
-- 0.6 / 0.2), the scroll bar at 0.6 or gone (FCF_FadeInScrollbar). At login
-- every window is at rest.
local function fade(on)
	for _, name in ipairs(CHAT_FRAMES) do
		local f = _G[name]
		f.hasBeenFaded = on or nil
		if f.ScrollBar then
			f.ScrollBar:SetAlpha(on and 0.6 or 0)
			f.ScrollToBottomButton:SetAlpha(on and 0.65 or 0)
		end
		local selected = not f.isDocked or GENERAL_CHAT_DOCK.selected == f
		local t = _G[name .. "Tab"]
		t:SetAlpha(selected and (on and 1 or 0.4) or (on and 0.6 or 0.2))
	end
end
function FCF_FadeInChatFrame() fade(true) end
function FCF_FadeOutChatFrame() fade(false) end

-- The button frame on the window's left or right, 3 off its ground (FCF_SetButtonSide).
function FCF_SetButtonSide(frame, side)
	local b, bg = frame.buttonFrame, frame.Background
	b:ClearAllPoints()
	if side == "left" then
		b:SetPoint("TOPRIGHT", bg, "TOPLEFT", -3, -3)
		b:SetPoint("BOTTOMRIGHT", bg, "BOTTOMLEFT", -3, 6)
	else
		b:SetPoint("TOPLEFT", bg, "TOPRIGHT", 3, -3)
		b:SetPoint("BOTTOMLEFT", bg, "BOTTOMRIGHT", 3, 6)
	end
	frame.buttonSide = side
end

function FCF_StartAlertFlash(frame)
	_G[frame:GetName() .. "Tab"].glow:Show()
end

-- Button methods the chat's restyle reads.
local B = stub.Methods
B.GetDisabledTexture = B.GetDisabledTexture or function(self) return self.disabledTexture end
B.GetButtonState = B.GetButtonState or function(self) return self.buttonState or "NORMAL" end
B.SetButtonState = B.SetButtonState or function(self, s) self.buttonState = s end
B.IsForbidden = B.IsForbidden or function(self) return self.forbidden == true end
B.SetIgnoreParentAlpha = B.SetIgnoreParentAlpha or function(self, v) self.ignoreParentAlpha = v and true or false end
B.IsIgnoringParentAlpha = B.IsIgnoringParentAlpha or function(self) return self.ignoreParentAlpha == true end
-- The mouse: over stub.mouseOver (a scene sets it), else over nothing.
-- stub.mouseDown: the left button held (a press on a button sets its state too: stub.press).
local mouseOver = B.IsMouseOver
B.IsMouseOver = function(self, ...) return stub.mouseOver == self or mouseOver(self, ...) end
function IsMouseButtonDown(button) return button ~= "RightButton" and stub.mouseDown == true end
function stub.press(b) stub.mouseDown = true b:SetButtonState("PUSHED") end
function stub.release(b) stub.mouseDown = false b:SetButtonState("NORMAL") end

-- A stock button's art: its plate (normal), the pressed and disabled plates
-- (drawn only in their state, so hidden here) and the highlight.
local function art(b, r, g, bl)
	local function piece(layer, cr, cg, cb, ca)
		local t = b:CreateTexture(nil, layer)
		t:SetAllPoints(b)
		t:SetColorTexture(cr, cg, cb, ca)
		return t
	end
	b:SetNormalTexture(piece("ARTWORK", r, g, bl, 1))
	local p, d = piece("ARTWORK", r * 0.6, g * 0.6, bl * 0.6, 1), piece("ARTWORK", 0.3, 0.3, 0.3, 1)
	p:Hide()
	d:Hide()
	b:SetPushedTexture(p)
	b.disabledTexture = d
	b:SetHighlightTexture(piece("HIGHLIGHT", 1, 1, 1, 0.3))
	return b
end

local function button(name, parent, w, h, r, g, bl)
	local b = CreateFrame("Button", name, parent)
	b:SetSize(w, h)
	return art(b, r, g, bl)
end

-- A colour texture standing in for a coloured client icon, drawn grey while
-- desaturated (the preview desaturates only image files).
local function iconTexture(t, r, g, b)
	t:SetColorTexture(r, g, b, 1)
	local base = t.SetDesaturated
	function t.SetDesaturated(self, v)
		base(self, v)
		local y = 0.3 * r + 0.59 * g + 0.11 * b
		self:SetColorTexture(v and y or r, v and y or g, v and y or b, 1)
	end
end

-- An icon of its own (a voice button's state atlas, gold in the client), over the plate.
local function icon(b)
	b.Icon = b:CreateTexture(nil, "OVERLAY")
	b.Icon:SetSize(15, 15)
	b.Icon:SetPoint("CENTER", b, "CENTER", 0, 0)
	iconTexture(b.Icon, 0.95, 0.78, 0.2)
	return b
end

-- MinimalScrollBar: the track and thumb in three pieces each, the steppers' art a texture of their own.
local function scrollBar(f)
	local bar = CreateFrame("Frame", nil, f)
	bar:SetWidth(8)
	local function three(o, r, g, b)
		for _, k in ipairs({ "Begin", "Middle", "End" }) do
			local t = o:CreateTexture(nil, "ARTWORK")
			t:SetColorTexture(r, g, b, 1)
			t:SetPoint("LEFT", o, "LEFT", 0, 0)
			t:SetPoint("RIGHT", o, "RIGHT", 0, 0)
			o[k] = t
		end
		o.Begin:SetPoint("TOP", o, "TOP", 0, 0)
		o.Begin:SetHeight(4)
		o.End:SetPoint("BOTTOM", o, "BOTTOM", 0, 0)
		o.End:SetHeight(4)
		o.Middle:SetPoint("TOP", o.Begin, "BOTTOM", 0, 0)
		o.Middle:SetPoint("BOTTOM", o.End, "TOP", 0, 0)
	end
	bar.Track = CreateFrame("Frame", nil, bar)
	bar.Track:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, -13)
	bar.Track:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 0, 13)
	three(bar.Track, 0.25, 0.22, 0.18)
	bar.Track.Thumb = CreateFrame("Button", nil, bar.Track)
	bar.Track.Thumb:SetPoint("TOPLEFT", bar.Track, "TOPLEFT", 0, -30)
	bar.Track.Thumb:SetPoint("TOPRIGHT", bar.Track, "TOPRIGHT", 0, -30)
	bar.Track.Thumb:SetHeight(23)
	three(bar.Track.Thumb, 0.8, 0.6, 0.2)
	for _, s in ipairs({ { "Back", "TOP" }, { "Forward", "BOTTOM" } }) do
		local b = CreateFrame("Button", nil, bar)
		b:SetSize(17, 11)
		b:SetPoint(s[2], bar, s[2], 0, 0)
		b.Texture = b:CreateTexture(nil, "BACKGROUND")
		b.Texture:SetAllPoints(b)
		b.Texture:SetColorTexture(0.8, 0.6, 0.2, 1)
		bar[s[1]] = b
	end
	return bar
end

-- The dock (DockManagerTemplate: LOW strata, a frame of UIParent's), the
-- docked tabs its children (FCFDock_UpdateTabs: SetParent(dock)), so LOW and a
-- level above it, while every chat window is level 5 (FloatingChatFrameTemplate):
-- a window draws above the docked tabs. Anchored once ChatFrame1 is made.
local dock = CreateFrame("Frame", "GeneralDockManager", UIParent)
dock:SetFrameStrata("LOW")
dock:SetFrameLevel(1)

-- The game plays the scroll-to-bottom flash through these (ChatFrameUtil.lua).
ChatFrameUtil = ChatFrameUtil or {}
function ChatFrameUtil.StartFlash(region) region:SetAlpha(0) region:Show() end
function ChatFrameUtil.StopFlash(region) region:SetAlpha(1) region:Hide() end
-- The edit box being typed in (ACTIVE_CHAT_EDIT_BOX), set by stub.activateChat.
function ChatFrameUtil.GetActiveWindow() return stub.activeChat end

local tabs = {}
local function makeTab(id, text)
	local t = CreateFrame("Button", "ChatFrame" .. id .. "Tab", dock)
	t:SetFrameLevel(2)
	t:SetID(id)
	t:SetSize(20 + 7 * #text, 32)
	local prev = tabs[#tabs]
	if prev then t:SetPoint("LEFT", prev, "RIGHT", 1, 0) else t:SetPoint("BOTTOMLEFT", ChatFrame1Background, "TOPLEFT", 0, 0) end
	tabs[#tabs + 1] = t
	local function piece(k, layer, r, g, b, a)
		local p = t:CreateTexture(nil, layer)
		p:SetColorTexture(r, g, b, a)
		t[k] = p
		return p
	end
	for _, set in ipairs({ { "", "BACKGROUND", 0.12, 0.1, 0.08, 0.85 }, { "Active", "BORDER", 0.45, 0.35, 0.1, 0.6 }, { "Highlight", "HIGHLIGHT", 0.4, 0.4, 0.4, 0.4 } }) do
		local left = piece(set[1] .. "Left", set[2], set[3], set[4], set[5], set[6])
		left:SetPoint("BOTTOMLEFT", t, "BOTTOMLEFT", -2, 0)
		left:SetSize(16, 24)
		local right = piece(set[1] .. "Right", set[2], set[3], set[4], set[5], set[6])
		right:SetPoint("BOTTOMRIGHT", t, "BOTTOMRIGHT", 2, 0)
		right:SetSize(16, 24)
		local mid = piece(set[1] .. "Middle", set[2], set[3], set[4], set[5], set[6])
		mid:SetPoint("TOPLEFT", left, "TOPRIGHT", 0, 0)
		mid:SetPoint("BOTTOMRIGHT", right, "BOTTOMLEFT", 0, 0)
	end
	t.glow = piece("glow", "BORDER", 1, 1, 1, 0.7)
	t.glow:SetPoint("BOTTOMLEFT", t, "BOTTOMLEFT", 8, 0)
	t.glow:SetPoint("BOTTOMRIGHT", t, "BOTTOMRIGHT", -8, 0)
	t.glow:SetHeight(6)
	t.glow:Hide()
	t.Text = t:CreateFontString(nil, "ARTWORK", GameFontNormalSmall)
	t.Text:SetPoint("CENTER", t, "CENTER", 0, -5)
	t.Text:SetText(text)
	FCFTab_UpdateColors(t, false)
	return t
end

local function makeEditBox(f)
	local name = f:GetName() .. "EditBox"
	local e = CreateFrame("EditBox", name, f)
	e:SetHeight(32)
	e:SetPoint("TOPLEFT", f, "BOTTOMLEFT", -5, -2)
	e:SetPoint("RIGHT", f, "RIGHT", 16, 0)
	e:SetFrameStrata("DIALOG")
	for _, set in ipairs({ { "", "BACKGROUND", 0.1, 0.1, 0.1, 0.9 }, { "Focus", "BORDER", 0.7, 0.7, 0.7, 1 } }) do
		local l = e:CreateTexture(name .. set[1] .. "Left", set[2])
		local r = e:CreateTexture(name .. set[1] .. "Right", set[2])
		local m = e:CreateTexture(name .. set[1] .. "Mid", set[2])
		l:SetPoint("TOPLEFT", e, "TOPLEFT", 0, -5)
		l:SetPoint("BOTTOMLEFT", e, "BOTTOMLEFT", 0, 5)
		l:SetWidth(set[1] == "" and 32 or 3)
		r:SetPoint("TOPRIGHT", e, "TOPRIGHT", 0, -5)
		r:SetPoint("BOTTOMRIGHT", e, "BOTTOMRIGHT", 0, 5)
		r:SetWidth(set[1] == "" and 32 or 3)
		if set[1] == "" then
			m:SetPoint("TOPLEFT", l, "TOPRIGHT", 0, 0)
			m:SetPoint("BOTTOMRIGHT", r, "BOTTOMLEFT", 0, 0)
		else
			m:SetPoint("TOPLEFT", l, "TOPLEFT", 0, 0)
			m:SetPoint("TOPRIGHT", r, "TOPRIGHT", 0, 0)
			m:SetHeight(3)
		end
		for _, t in ipairs({ l, r, m }) do t:SetColorTexture(set[3], set[4], set[5], set[6]) end
		if set[1] == "Focus" then
			e.focusLeft, e.focusRight, e.focusMid = l, r, m
			for _, t in ipairs({ l, r, m }) do t:Hide() end
		end
	end
	-- The game's chat face (ChatFontNormal, Arial Narrow) on the box and its header.
	e:SetFont(CHAT_FACE, 14, "")
	e.header = e:CreateFontString(name .. "Header", "ARTWORK", ChatFontNormal)
	e.header:SetFont(CHAT_FACE, 14, "")
	e.header:SetPoint("LEFT", e, "LEFT", 15, 0)
	e:Hide()
	return e
end

-- ChatFrameFilters.lua: one filter per callback (ChatFrame_AddMessageEventFilter
-- is its deprecated name), called only while every argument is accessible.
local filters = {}
function ChatFrame_AddMessageEventFilter(event, fn)
	filters[event] = filters[event] or {}
	for _, f in ipairs(filters[event]) do if f == fn then return end end
	table.insert(filters[event], fn)
end
ChatFrameUtil.AddMessageEventFilter = ChatFrame_AddMessageEventFilter

-- A chat event as ChatFrame_MessageEventHandler shows it: through the
-- filters (a filter may drop it or hand back new text), then AddMessage;
-- with no sender (a loot, money or skill line) the text as it is.
function stub.chatEvent(frame, event, msg, sender)
	for _, fn in ipairs(filters[event] or {}) do
		if not (issecretvalue and (issecretvalue(msg) or issecretvalue(sender))) then
			local drop, new = fn(frame, event, msg, sender)
			if drop then return end
			msg = new or msg
		end
	end
	frame:AddMessage(sender and string.format("[%s] says: %s", sender, msg) or msg, 1, 1, 1)
end

-- Opening a chat line, as ChatFrameUtil.ActivateChat: shown, at full alpha, focused, its focus art on.
-- The box's scripts trigger ChatFrame.OnEditBoxShow and OnEditBoxFocusGained (ChatFrameEditBoxMixin).
function stub.activateChat(e)
	if not e:IsShown() then
		e:Show()
		EventRegistry:TriggerEvent("ChatFrame.OnEditBoxShow", e)
	end
	e:SetAlpha(1)
	stub.activeChat = e
	e:SetFocus()
	EventRegistry:TriggerEvent("ChatFrame.OnEditBoxFocusGained", e)
	for _, t in ipairs({ e.focusLeft, e.focusMid, e.focusRight }) do t:Show() end
end

-- Leaving it in the IM chat style (the client's default; ChatFrameEditBoxMixin:Deactivate):
-- still shown, at 0.35, no header, no focus art.
function stub.deactivateChat(e)
	if stub.activeChat == e then stub.activeChat = nil end
	e:ClearFocus()
	EventRegistry:TriggerEvent("ChatFrame.OnEditBoxFocusLost", e)
	e:SetAlpha(0.35)
	e.header:SetText("")
	for _, t in ipairs({ e.focusLeft, e.focusMid, e.focusRight }) do t:Hide() end
end

local function makeChat(id, name)
	local f = _G["ChatFrame" .. id] or CreateFrame("ScrollingMessageFrame", "ChatFrame" .. id, UIParent)
	f:ClearAllPoints()
	f:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 70, 120)
	f:SetSize(430, 120)
	f:SetFrameStrata("LOW")
	f:SetFrameLevel(5)
	f:SetID(id)
	f.isDocked = true
	bordered(f, -2, 3, 15, -6)
	local b = CreateFrame("Frame", f:GetName() .. "ButtonFrame", f)
	b:SetWidth(29)
	bordered(b, -2, 3, 2, -6)
	f.buttonFrame = b
	FCF_SetButtonSide(f, "left")
	f.editBox = makeEditBox(f)
	f.lines, f.history = {}, {}
	-- Its own font object (FontableFrameMixin, made custom by the game's
	-- size, UPDATE_CHAT_WINDOWS): SetFont reaches every line, as the object does.
	function f.SetFont(self, path, size, flags)
		stub.Methods.SetFont(self, path, size, flags)
		for _, e in ipairs(self.history) do e.fs:SetFont(path, size, flags) end
	end
	f:SetFont(CHAT_FACE, 14, "")
	-- Clickable links (on unless the window is made uninteractable: FCF_SetUninteractable).
	f.links = true
	function f.SetHyperlinksEnabled(self, on) self.links = on and true or false end
	function f.GetHyperlinksEnabled(self) return self.links end
	-- ScrollingMessageFrame (Blizzard_SharedXML): its history buffer, oldest
	-- first, each line with its extra data; GetMessageInfo(1) the oldest; at
	-- most 128 lines (ChatFrameOverrides: SetMaxLines(128)). BackFillMessage
	-- adds one at the old end while there is room. Drawn: the newest 7, the
	-- newest at the bottom.
	local function draw(self)
		local n = #self.history
		self.lines = {}
		for i = n, 1, -1 do
			local fs, k = self.history[i].fs, n - i + 1
			self.lines[k] = fs
			fs:ClearAllPoints()
			fs:SetPoint("BOTTOMLEFT", self, "BOTTOMLEFT", 2, 4 + (k - 1) * 16)
			fs:SetShown(k <= 7)
		end
	end
	local function entry(self, text, r, g, b, ...)
		local fs = self:CreateFontString(nil, "ARTWORK", ChatFontNormal)
		fs:SetFont(self:GetFont())
		fs:SetText(text)
		fs:SetTextColor(r or 1, g or 1, b or 1)
		fs:SetShadowOffset(1, -1)
		fs:SetShadowColor(0, 0, 0, 1)
		return { fs = fs, text = text, r = r, g = g, b = b, extra = { n = select("#", ...), ... } }
	end
	function f.AddMessage(self, text, r, g, b, ...)
		table.insert(stub.messages, tostring(text))
		table.insert(self.history, entry(self, text, r, g, b, ...))
		if #self.history > 128 then table.remove(self.history, 1).fs:Hide() end
		draw(self)
	end
	function f.BackFillMessage(self, text, r, g, b, ...)
		if #self.history >= 128 then return end
		table.insert(self.history, 1, entry(self, text, r, g, b, ...))
		draw(self)
	end
	-- ScrollingMessageFrameSecureMixin's fade setters (line alpha not modelled):
	-- 120 s and fading on at load (ChatFrameMixin:OnLoad, OnPreLoad); `resets` counts ResetAllFadeTimes.
	f.timeVisible, f.fading, f.fadeDuration, f.resets = 120, true, 3, 0
	function f.SetTimeVisible(self, t) self.timeVisible = t end
	function f.GetTimeVisible(self) return self.timeVisible end
	function f.SetFading(self, on) self.fading = on and true or false end
	function f.GetFading(self) return self.fading end
	function f.ResetAllFadeTimes(self) self.resets = self.resets + 1 end
	function f.HasGamepadFocus() return false end
	-- Its message groups (ChatFrameMixin:RegisterForMessages registers their events) and channels.
	f.channelList = id == 1 and { "General", "Trade" } or {}
	function f.ContainsChannel(self, ch) for _, c in ipairs(self.channelList) do if c == ch then return true end end return false end
	if id == 1 then
		for _, ev in ipairs({ "CHAT_MSG_SAY", "CHAT_MSG_GUILD", "CHAT_MSG_CHANNEL", "CHAT_MSG_LOOT", "CHAT_MSG_SYSTEM" }) do f:RegisterEvent(ev) end
	end
	-- Message groups (ChatFrameMixin:AddMessageGroup and the rest): kept in
	-- messageTypeList, each group's events registered (only the ones scenes ask about).
	local GROUP_EVENTS = { LOOT = { "CHAT_MSG_LOOT" }, MONEY = { "CHAT_MSG_MONEY" }, COMBAT_FACTION_CHANGE = { "CHAT_MSG_COMBAT_FACTION_CHANGE" },
		COMBAT_XP_GAIN = { "CHAT_MSG_COMBAT_XP_GAIN" }, SKILL = { "CHAT_MSG_SKILL" }, CURRENCY = { "CHAT_MSG_CURRENCY" }, COMBAT_HONOR_GAIN = { "CHAT_MSG_COMBAT_HONOR_GAIN" } }
	f.messageTypeList = id == 1 and { "SAY", "GUILD", "SYSTEM", "LOOT", "MONEY", "COMBAT_FACTION_CHANGE", "COMBAT_XP_GAIN", "SKILL" } or {}
	function f.ContainsMessageGroup(self, g) for _, v in ipairs(self.messageTypeList) do if v == g then return true end end return false end
	function f.AddMessageGroup(self, g)
		table.insert(self.messageTypeList, g)
		for _, ev in ipairs(GROUP_EVENTS[g] or {}) do self:RegisterEvent(ev) end
	end
	function f.RemoveMessageGroup(self, g)
		for i = #self.messageTypeList, 1, -1 do if self.messageTypeList[i] == g then table.remove(self.messageTypeList, i) end end
		for _, ev in ipairs(GROUP_EVENTS[g] or {}) do self:UnregisterEvent(ev) end
	end
	function f.GetNumMessages(self) return #self.history end
	function f.GetMaxLines() return 128 end
	function f.GetMessageInfo(self, i)
		local e = self.history[i]
		if e then return e.text, e.r, e.g, e.b, unpack(e.extra, 1, e.extra.n) end
	end
	function f.RemoveMessagesByPredicate(self, pred)
		for i = #self.history, 1, -1 do
			local e = self.history[i]
			if pred(e.text, e.r, e.g, e.b, unpack(e.extra, 1, e.extra.n)) then table.remove(self.history, i).fs:Hide() end
		end
		draw(self)
	end
	function f.Clear(self)
		for _, e in ipairs(self.history) do e.fs:Hide() end
		self.history = {}
		draw(self)
	end
	-- The grip (the first window's is edit mode's, hidden), scroll to bottom (shown once scrolled up), the scroll bar.
	f.ResizeButton = button(f:GetName() .. "ResizeButton", f, 16, 16, 0.7, 0.7, 0.7)
	f.ResizeButton:SetPoint("BOTTOMRIGHT", f.Background, "BOTTOMRIGHT", 0, 0)
	f.ResizeButton:SetShown(id ~= 1)
	f.ScrollToBottomButton = button(nil, f, 17, 15, 0.8, 0.6, 0.2)
	f.ScrollToBottomButton:SetPoint("BOTTOMRIGHT", f.ResizeButton, "TOPRIGHT", -2, -2)
	f.ScrollToBottomButton.Flash = f.ScrollToBottomButton:CreateTexture(nil, "OVERLAY")
	f.ScrollToBottomButton.Flash:SetAllPoints(f.ScrollToBottomButton)
	f.ScrollToBottomButton.Flash:SetColorTexture(1, 0.9, 0.4, 0.6)
	f.ScrollToBottomButton.Flash:Hide()
	f.ScrollBar = scrollBar(f)
	f.ScrollBar:SetPoint("TOPLEFT", f, "TOPRIGHT", 0, 0)
	f.ScrollBar:SetPoint("BOTTOMLEFT", f.ScrollToBottomButton, "TOPLEFT", 0, 2)
	-- The minimise button, on undocked windows only.
	b.minimizeButton = button(b:GetName() .. "MinimizeButton", b, 32, 32, 0.6, 0.5, 0.3)
	b.minimizeButton:SetPoint("TOP", b, "TOP", 0, 4)
	b.minimizeButton:SetShown(id ~= 1 and id < 11)
	table.insert(CHAT_FRAMES, f:GetName())
	makeTab(id, name)
	FCF_SetWindowColor(f, 0, 0, 0)
	FCF_SetWindowAlpha(f, 0.25)
	return f
end

makeChat(1, "General")
FCFTab_UpdateColors(ChatFrame1Tab, true)
-- The dock (FloatingChatFrame.lua): every window docked, General selected.
GENERAL_CHAT_DOCK = { selected = ChatFrame1 }
function FCFDock_GetSelectedWindow(dock) return dock.selected end
-- The dock laid again (every select, dock and undock ends in it): each docked
-- window shown only while selected, its tab coloured.
function FCFDock_UpdateTabs(dock)
	for _, name in ipairs(CHAT_FRAMES) do
		local f = _G[name]
		if f.isDocked then
			f:SetShown(f == dock.selected)
			FCFTab_UpdateColors(_G[name .. "Tab"], f == dock.selected)
		end
	end
end
-- A docked tab clicked (FCF_Tab_OnClick).
function stub.selectChat(f)
	GENERAL_CHAT_DOCK.selected = f
	FCFDock_UpdateTabs(GENERAL_CHAT_DOCK)
end
makeChat(2, "Combat Log"):Hide()
stub.makeChat = makeChat
-- At login: the IM style's edit box shown at rest, every window at rest.
stub.deactivateChat(ChatFrame1EditBox)
ChatFrame1EditBox:Show()
FCF_FadeOutChatFrame(ChatFrame1)

-- The first window's side buttons (FloatingChatFrame.xml, FloatingChatFrameVoiceChat.xml):
-- the chat menu's icon drawn into its plate, the channel and voice buttons' icons their own.
local channel = icon(button("ChatFrameChannelButton", ChatFrame1ButtonFrame, 27, 26, 0.35, 0.3, 0.25))
channel:SetPoint("TOP", ChatFrame1ButtonFrame, "TOP", 0, 0)
channel.Flash = channel:CreateTexture(nil, "OVERLAY")
channel.Flash:SetAllPoints(channel)
channel.Flash:SetColorTexture(1, 0.8, 0.3, 0.5)
channel.Flash:Hide()
local deafen = icon(button("ChatFrameToggleVoiceDeafenButton", UIParent, 27, 26, 0.35, 0.3, 0.25))
deafen:SetPoint("TOP", channel, "BOTTOM", 0, -2)
local mute = icon(button("ChatFrameToggleVoiceMuteButton", UIParent, 27, 26, 0.35, 0.3, 0.25))
mute:SetPoint("TOP", deafen, "BOTTOM", 0, -2)
-- Shown only in a voice channel (VoiceToggleButtonMixin): not by default.
deafen:Hide()
mute:Hide()
button("ChatFrameMenuButton", ChatFrame1ButtonFrame, 32, 32, 0.6, 0.5, 0.3):SetPoint("BOTTOM", ChatFrame1ButtonFrame, "BOTTOM", 0, 0)

-- The social button (QuickJoinToastButton, Blizzard_QuickJoin): ChatAlertFrame
-- keeps it above the chat on the button side; its friends icon and online
-- count; a click opens the friends list (QuickJoinToastMixin:OnClick).
local q = CreateFrame("Button", "QuickJoinToastButton", UIParent)
q:SetSize(32, 32)
q:SetFrameStrata("LOW")
q:SetPoint("BOTTOMLEFT", ChatFrame1ButtonFrame, "TOPLEFT", 0, 30)
q.FriendsButton = q:CreateTexture(nil, "BACKGROUND")
q.FriendsButton:SetAllPoints(q)
q.FriendsButton:SetColorTexture(0.95, 0.78, 0.2, 1)
q.FriendCount = q:CreateFontString(nil, "BORDER", GameFontHighlightSmall)
q.FriendCount:SetPoint("BOTTOM", q, "BOTTOM", 0, 4)
q.FriendCount:SetText("10")
q:SetHighlightTexture((function() local t = q:CreateTexture(nil, "HIGHLIGHT") t:SetAllPoints(q) t:SetColorTexture(1, 1, 1, 0.3) return t end)())
q:SetScript("OnClick", function() stub.socialOpened = (stub.socialOpened or 0) + 1 end)

-- A window minimised (FCF_MinimizeFrame): its minimised frame, made the first time, in its place.
function FCF_MinimizeFrame(chatFrame)
	local name = chatFrame:GetName() .. "Minimized"
	local m = _G[name]
	if not m then
		m = CreateFrame("Button", name, UIParent)
		m:SetSize(180, 32)
		m:SetPoint("TOPLEFT", chatFrame, "TOPLEFT", 0, 0)
		for _, set in ipairs({ { "", "BACKGROUND", 0.12, 0.1, 0.08, 0.85 }, { "Highlight", "HIGHLIGHT", 0.4, 0.4, 0.4, 0.4 } }) do
			local l, r, mid = m:CreateTexture(nil, set[2]), m:CreateTexture(nil, set[2]), m:CreateTexture(nil, set[2])
			l:SetPoint("LEFT", m, "LEFT", 0, 0)
			l:SetSize(16, 32)
			r:SetPoint("RIGHT", m, "RIGHT", 0, 0)
			r:SetSize(16, 32)
			mid:SetPoint("TOPLEFT", l, "TOPRIGHT", 0, 0)
			mid:SetPoint("BOTTOMRIGHT", r, "BOTTOMLEFT", 0, 0)
			for _, t in ipairs({ l, r, mid }) do t:SetColorTexture(set[3], set[4], set[5], set[6]) end
			m[set[1] .. "Left"], m[set[1] .. "Right"], m[set[1] .. "Middle"] = l, r, mid
		end
		m.glow = m:CreateTexture(nil, "BORDER")
		m.glow:SetPoint("BOTTOMLEFT", m, "BOTTOMLEFT", 8, 7)
		m.glow:SetPoint("BOTTOMRIGHT", m, "BOTTOMRIGHT", -24, 7)
		m.glow:SetHeight(6)
		m.glow:SetColorTexture(1, 0.75, 0.25, 0.7)
		m.glow:Hide()
		m.Text = m:CreateFontString(nil, "ARTWORK", GameFontNormalSmall)
		m.Text:SetPoint("LEFT", m, "LEFT", 15, 0)
		m.Text:SetText(_G[chatFrame:GetName() .. "Tab"].Text:GetText())
		m.Text:SetTextColor(1, 0.82, 0)
		button(name .. "MaximizeButton", m, 25, 25, 0.6, 0.5, 0.3):SetPoint("RIGHT", m, "RIGHT", -3, 0)
	end
	m:Show()
	chatFrame:Hide()
	_G[chatFrame:GetName() .. "Tab"]:Hide()
end

-- NineSlice pieces round frame `f`: corners `c` square, edges `e` thick, the centre inside.
local NINE = { TopLeftCorner = { "TOPLEFT" }, TopRightCorner = { "TOPRIGHT" }, BottomLeftCorner = { "BOTTOMLEFT" }, BottomRightCorner = { "BOTTOMRIGHT" },
	TopEdge = { "TOPLEFT", "TOPRIGHT", "h" }, BottomEdge = { "BOTTOMLEFT", "BOTTOMRIGHT", "h" }, LeftEdge = { "TOPLEFT", "BOTTOMLEFT", "w" }, RightEdge = { "TOPRIGHT", "BOTTOMRIGHT", "w" } }
local function nine(host, f, c, e, inset, r, g, b)
	for _, k in ipairs({ "Center", "TopLeftCorner", "TopRightCorner", "BottomLeftCorner", "BottomRightCorner", "TopEdge", "BottomEdge", "LeftEdge", "RightEdge" }) do
		local a = NINE[k]
		local t = host:CreateTexture(nil, k == "Center" and "BACKGROUND" or "BORDER")
		if not a then
			t:SetPoint("TOPLEFT", f, "TOPLEFT", inset, -inset)
			t:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -inset, inset)
			t:SetColorTexture(0.05, 0.05, 0.08, 0.85)
		else
			t:SetPoint(a[1], f, a[1], 0, 0)
			if a[2] then t:SetPoint(a[2], f, a[2], 0, 0) else t:SetSize(c, c) end
			if a[3] == "h" then t:SetHeight(e) elseif a[3] == "w" then t:SetWidth(e) end
			t:SetColorTexture(r, g, b, 1)
		end
		host[k] = t
	end
end

-- The dock (GeneralDockManager) and its overflow button, whose list
-- (TooltipBackdropTemplate: a NineSlice) names the docked windows.
dock:SetPoint("BOTTOMLEFT", ChatFrame1Background, "TOPLEFT", 0, 0)
dock:SetPoint("BOTTOMRIGHT", ChatFrame1Background, "TOPRIGHT", 0, 0)
dock:SetHeight(26)
local over = button("GeneralDockManagerOverflowButton", dock, 16, 16, 0.8, 0.7, 0.5)
over:SetPoint("BOTTOMRIGHT", dock, "BOTTOMRIGHT", 0, 0)
over:SetAlpha(0.6)
over:Hide() -- shown only while the tabs overflow
local list = CreateFrame("Frame", "GeneralDockManagerOverflowButtonList", over)
list:SetPoint("BOTTOMLEFT", over, "BOTTOMRIGHT", 0, 0)
list:SetWidth(160)
list.NineSlice = CreateFrame("Frame", nil, list)
list.NineSlice:SetAllPoints(list)
nine(list.NineSlice, list, 8, 3, 3, 0.6, 0.6, 0.65)
list:Hide()
-- The overflow list opened (FCFDockOverflowButton_OnClick): a row per window, under its count.
function stub.openOverflow()
	local n = list:CreateFontString(nil, "ARTWORK", GameFontDisable)
	n:SetPoint("TOPLEFT", list, "TOPLEFT", 24, -5)
	n:SetText(#CHAT_FRAMES .. " chat windows")
	n:SetTextColor(0.5, 0.5, 0.5)
	for i, name in ipairs(CHAT_FRAMES) do
		local r = list:CreateFontString(nil, "ARTWORK", GameFontNormalSmall)
		r:SetPoint("TOPLEFT", list, "TOPLEFT", 25, -19 - (i - 1) * 15)
		r:SetText(_G[name .. "Tab"].Text:GetText())
		r:SetTextColor(1, 0.82, 0)
	end
	list:SetHeight(25 + #CHAT_FRAMES * 15)
	over:Show()
	list:Show()
end

-- Blizzard_Menu as the chat's menus use it: a tagged menu's ModifyMenu
-- callbacks run as it is built; its root's acquired callbacks run on the
-- pooled menu frame (one, shared by every menu) once its style laid its
-- ground (MenuStyle1: common-dropdown-bg 10 out, 3 above and below, at
-- 92.5%). What is attached (AttachTexture) is freed when the menu closes.
local modifiers, menu, attached = {}, nil, {}
-- AttachTexture from our code writes the compositor's lists and the shared
-- texture pool tainted: the menu code that walks them next runs as ours
-- (s526: the session menu's generator on secret durations). Reported.
local function attachGuard()
	for level = 2, 40 do
		local info = debug.getinfo(level, "S")
		if not info then break end
		if stub.addonSources[info.source] == "PolestarUI" then
			return geterrorhandler()("AttachTexture called from PolestarUI code (taints the menu's compositor)")
		end
	end
end
Menu = { ModifyMenu = function(tag, fn) modifiers[tag] = modifiers[tag] or {}; table.insert(modifiers[tag], fn) end }
function stub.closeMenu()
	if not menu then return end
	for _, t in ipairs(attached) do
		t:Hide()
		for i, r in ipairs(menu.regions) do if r == t then table.remove(menu.regions, i) break end end
	end
	attached = {}
	local c = stub.cascadeVisibility
	stub.cascadeVisibility = true -- as the client: what is on the menu hides with it
	menu:Hide()
	stub.cascadeVisibility = c
end
function stub.openMenu(owner, tag, labels)
	stub.closeMenu()
	-- The root's items a modifier adds (CreateButton, CreateDivider): in root.items, a button as { label, fn }.
	local root = { callbacks = {}, items = {} }
	function root.AddMenuAcquiredCallback(self, fn) table.insert(self.callbacks, fn) end
	function root.CreateButton(self, label, fn) table.insert(self.items, { label, fn }) end
	function root.CreateDivider(self) table.insert(self.items, "-") end
	for _, fn in ipairs(modifiers[tag] or {}) do fn(owner, root) end
	if not menu then
		menu = CreateFrame("Frame", "StubMenu", UIParent)
		menu:SetFrameStrata("FULLSCREEN_DIALOG")
		menu.AttachTexture = function(self)
			attachGuard()
			local t = self:CreateTexture(nil, "ARTWORK")
			table.insert(attached, t)
			return t
		end
	end
	menu:ClearAllPoints()
	menu:SetPoint("BOTTOMLEFT", owner, "TOPRIGHT", 10, 0)
	menu:SetSize(150, 8 + #labels * 20 + 15)
	local bg = menu:AttachTexture()
	bg:SetPoint("TOPLEFT", menu, "TOPLEFT", -10, 3)
	bg:SetPoint("BOTTOMRIGHT", menu, "BOTTOMRIGHT", 10, -3)
	bg:SetColorTexture(0.1, 0.1, 0.1, 1)
	bg:SetAlpha(0.925)
	for _, fn in ipairs(root.callbacks) do fn(menu) end
	-- Each label on an item frame of its own, 20 levels over the menu (as the client lays them).
	for i, text in ipairs(labels) do
		local item = CreateFrame("Frame", nil, menu)
		item:SetFrameLevel(menu:GetFrameLevel() + 20)
		item:SetPoint("TOPLEFT", menu, "TOPLEFT", 8, -8 - (i - 1) * 20)
		item:SetSize(134, 20)
		local fs = item:CreateFontString(nil, "ARTWORK", GameFontHighlight)
		fs:SetPoint("TOPLEFT", item, "TOPLEFT", 0, 0)
		fs:SetText(text)
		table.insert(attached, item)
	end
	menu:Show()
	return menu, bg, root
end

-- Chat bubbles: the engine's frame (on the world) round a ChatBubbleTemplate,
-- a NineSlice panel 16 out round its text, with a tail. In an instance they
-- are forbidden, and C_ChatBubbles leaves them out.
local bubbleList = {}
C_ChatBubbles = { GetAllChatBubbles = function(includeForbidden)
	local out = {}
	for _, b in ipairs(bubbleList) do
		if b:IsShown() and (includeForbidden or not b.forbidden) then out[#out + 1] = b end
	end
	return out
end }
function stub.chatBubble(name, text, x, y, forbidden)
	local b = CreateFrame("Frame", nil, UIParent)
	b.forbidden = forbidden
	table.insert(bubbleList, b)
	local f = CreateFrame("Frame", name, b)
	f.forbidden = forbidden
	f.String = f:CreateFontString(nil, "ARTWORK", ChatFontNormal)
	f.String:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x, y)
	f.String:SetText(text)
	f:SetPoint("TOPLEFT", f.String, "TOPLEFT", -16, 16)
	f:SetPoint("BOTTOMRIGHT", f.String, "BOTTOMRIGHT", 16, -16)
	nine(f, f, 16, 6, 6, 0.75, 0.65, 0.4)
	f.Tail = f:CreateTexture(nil, "ARTWORK", nil, 7)
	f.Tail:SetSize(16, 12)
	f.Tail:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 24, 4)
	f.Tail:SetColorTexture(0.75, 0.65, 0.4, 1)
	return f
end

-- The chat as the scenes draw it: a few lines (the login lines cleared) and a whisper window's tab.
function stub.chatSample()
	ChatFrame1:Clear()
	ChatFrame1:AddMessage("Welcome to World of Warcraft!", 1, 1, 0)
	ChatFrame1:AddMessage("|cff40ff40[Guild] [Jegba]: you can turn in the box for 6.5k xp|r")
	ChatFrame1:AddMessage("|cff40ff40[Guild] [Satory]: what does it do?|r")
	stub.chatEvent(ChatFrame1, "CHAT_MSG_SAY", "anyone lfg for Deadmines?", "Thrall")
	ChatFrame1:AddMessage("|cff33ff99Another addon:|r its own line, through AddMessage", 0.8, 0.8, 1)
	FCF_OpenTemporaryWindow("WHISPER", "Jaina", ChatFrame1)
end

-- The combat log's filter strip, when Blizzard_CombatLog loads (on demand).
function stub.loadCombatLog()
	local q = CreateFrame("Frame", "CombatLogQuickButtonFrame_Custom", ChatFrame2Tab)
	local t = q:CreateTexture("CombatLogQuickButtonFrame_CustomTexture", "BACKGROUND")
	t:SetAllPoints(q)
	t:SetColorTexture(0, 0, 0, 0.7)
	q:SetPoint("BOTTOMLEFT", ChatFrame2, "TOPLEFT", 0, 3)
	q:SetPoint("BOTTOMRIGHT", ChatFrame2, "TOPRIGHT", 0, 3)
	q:SetHeight(24)
	stub.addonLoaded("Blizzard_CombatLog")
end

-- A docked tab that is not static (a whisper's, a window the player made),
-- as FCFDock_UpdateTabs lays it: in the dock's scroll frame, which leaves it
-- 2px above the static tabs' foot, 90 wide (FCFDock_CalculateTabSize's
-- MAX_SIZE), its label's box the rest of that width (PanelTemplates_TabResize,
-- 20 of side padding and the tab's sizePadding), the label centred in it.
function stub.dockDynamic(t, after)
	t:ClearAllPoints()
	-- The first one 2px up off the static tab before it; the next ones in line with it.
	t:SetPoint("BOTTOMLEFT", after, "BOTTOMRIGHT", 1, after.dynamic and 0 or 2)
	t.dynamic = true
	t.y = (t:GetParent():GetBottom() or 0) + 2 -- GetBottom as the client answers it (the stub lays nothing out)
	t:SetWidth(90)
	t.Text:SetWidth(90 - 20 - (t.sizePadding or 0))
end

-- A window pulled off the dock (FCF_UnDockFrame, FCFDock_RemoveChatFrame):
-- isDocked nil, its tab UIParent's again in MEDIUM strata, on the window's
-- ground 2 in (FCF_SetTabPosition), selected and at full alpha; the window
-- shown at x, y. And docked again (FCFDock_AddChatFrame): isDocked 1, the
-- tab the dock's, in line after `after`.
function stub.undockChat(f, x, y)
	local t = _G[f:GetName() .. "Tab"]
	f.isDocked = nil
	f:ClearAllPoints()
	f:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x, y)
	f:Show()
	t:SetParent(UIParent)
	t:SetFrameStrata("MEDIUM")
	t:ClearAllPoints()
	t:SetPoint("BOTTOMLEFT", f.Background, "TOPLEFT", 2, 0)
	t.y, t.dynamic = nil, nil
	t:SetAlpha(1)
	FCFTab_UpdateColors(t, true)
end

function stub.dockChat(f, after)
	local t = _G[f:GetName() .. "Tab"]
	f.isDocked = 1
	t:SetParent(dock)
	t:SetFrameStrata("LOW")
	t:SetFrameLevel(2)
	stub.dockDynamic(t, after)
	FCFTab_UpdateColors(t, false)
end

-- A whisper in its own window: docked, not selected, the first time a new frame.
local maxTemp = 11
-- A new window of the player's (FCF_OpenNewWindow): the next free id under
-- the whisper windows' (3..10), no groups with noDefaultChannels, docked and
-- selected; nil when all are used (stub.chatWindowsFull). FCF_UnDockFrame,
-- FCF_SetTabPosition and FCF_SavePositionAndDimensions as stub.undockChat
-- does it and the client saves it (stub.savedChat[id] = {x, y, w, h}).
stub.savedChat = {}
function FCF_OpenNewWindow(name, noDefaultChannels)
	if stub.chatWindowsFull then return nil end
	local id = 3
	while _G["ChatFrame" .. id] and _G["ChatFrame" .. id]:IsShown() do id = id + 1 end
	if id > 10 then return nil end
	local f = makeChat(id, name)
	if not noDefaultChannels then f:AddMessageGroup("SAY") end
	stub.dockDynamic(_G[f:GetName() .. "Tab"], tabs[#tabs - 1])
	f:Show()
	return f, id
end
function FCF_UnDockFrame(f)
	if f == ChatFrame1 or not f.isDocked then return end
	local t = _G[f:GetName() .. "Tab"]
	f.isDocked = nil
	t:SetParent(UIParent)
	t:SetFrameStrata("MEDIUM")
	FCFDock_UpdateTabs(dock) -- FCFDock_RemoveChatFrame
	t:SetAlpha(1)
end
function FCF_SetTabPosition(f)
	local t = _G[f:GetName() .. "Tab"]
	t:ClearAllPoints()
	t:SetPoint("BOTTOMLEFT", f.Background, "TOPLEFT", 2, 0)
	t.y, t.dynamic = nil, nil
end
function FCF_SavePositionAndDimensions(f)
	stub.savedChat[f:GetID()] = { f:GetLeft(), f:GetBottom(), f:GetWidth(), f:GetHeight() }
end

function FCF_OpenTemporaryWindow(chatType, chatTarget, source, select)
	local f = makeChat(maxTemp, chatTarget)
	maxTemp = maxTemp + 1
	FCF_SetWindowAlpha(f, source and source.oldAlpha or 0.25)
	-- FCF_SetTemporaryWindowType: the whisper colour, the conversation icon left of the label.
	local t = _G[f:GetName() .. "Tab"]
	t.selectedColorTable = { r = 1, g = 0.5, b = 1 }
	t.conversationIcon = t:CreateTexture(nil, "ARTWORK")
	t.conversationIcon:SetSize(12, 12)
	t.conversationIcon:SetPoint("RIGHT", t.Text, "LEFT", -2, 0)
	iconTexture(t.conversationIcon, 1, 1, 1)
	t.conversationIcon.iconDisplayInfo = { allowColorOverride = true }
	t.sizePadding = 10
	stub.dockDynamic(t, tabs[#tabs - 1])
	FCFTab_UpdateColors(t, false)
	fade(ChatFrame1.hasBeenFaded)
	if not select then f:Hide() end
	return f
end
