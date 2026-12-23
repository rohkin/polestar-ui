-- Chat (docs/DESIGN.md, "Chat"): the game's own chat windows in Polestar's
-- look, restyled in place, never replaced: every addon that writes into them
-- (AddMessage, message filters, chat mods) still does, and the edit box,
-- which runs secure slash commands, is only drawn over. Only the art changes
-- (docs/CLIENT.md, rule 15): the stock border pieces hidden, the stock ground
-- emptied (SetTexture(nil)) but left to the game, which keeps writing its
-- alpha. Calm at rest: a soft ground, no outline, the side icons gone; warm
-- (the game's mouse-over fade-in, read from `hasBeenFaded`, or typing): the
-- full ground and its hairline, the side icons back. Calm only with "Fade
-- chat when idle" on (PolestarUIDB.chatFade: nil or true, the default since
-- 2026-12-17, the player's pick: at rest the guide window's Transparent look,
-- the lines on the world and the selected tab faint); false, always warm.
-- "Chat hides" takes the chrome away in fights and the whole chat when idle
-- (the windows' own alpha, which the game never writes); each message's time
-- is ours through the game's secure fade setters (`lines`, `reveal`).
-- The tabs', edit box's and buttons'
-- art faded with SetAlpha; textures of ours added, kept in a weak table by
-- frame (on the chat's menus, through the menu's own compositor). No
-- key is written on a stock frame, nothing is sized or reparented, nothing
-- moved but a floating window's fold button (onto its header, `float`).
-- The tabs take Polestar's face; the messages and the edit box keep the
-- game's chat font (Polestar's face there read poorly in game). Switched off, all
-- of it is the game's again at once. Also ours: a copy window and the chat history across sessions
-- ("Copy and history", below).

local ADDON, ns = ...
local Theme = Polestar.Theme

-- FloatingBorderedFrame's border pieces (FloatingChatFrame.xml), on a chat
-- window and on its button frame; its Background is the ground.
local PIECES = { "TopLeftTexture", "BottomLeftTexture", "TopRightTexture", "BottomRightTexture", "LeftTexture", "RightTexture", "BottomTexture", "TopTexture" }
local GROUND = "Interface\\ChatFrame\\ChatFrameBackground"
-- ChatTabArtTemplate's art (its glow, the new-message flash, stays the game's).
local TAB = { "Left", "Middle", "Right", "ActiveLeft", "ActiveMiddle", "ActiveRight", "HighlightLeft", "HighlightMiddle", "HighlightRight" }
-- ChatFrameEditBoxTemplate's art, by global name after the edit box's.
local INPUT = { "Left", "Mid", "Right", "FocusLeft", "FocusMid", "FocusRight" }

local looks = setmetatable({}, { __mode = "k" }) -- stock frame -> its textures of ours
local M = { noun = "chat" }
local driver

local tex = ns.HUD.Tex

local H = ns.HUD
local hairline, paintLine = ns.Hairlines, ns.PaintHairlines
-- Our edges, grounds, heads and shadows wear the chat's look (H.CHAT: its own override, else the Frames look).
local LOOK = H.CHAT
local function edge(e, on) H.PaintEdge(e, on, LOOK) end
-- As ns.PaintGround (bg, times `k`), at the chat look's Background opacity.
local function paintGround(fill, on, k)
	local r, g, b = Theme.Color("bg")
	fill:SetVertexColor(r, g, b, H.GroundAlpha(LOOK) * (k or 1))
	fill:SetShown(on)
end

-- A frame never restyled has nothing to give back.
local function look(f, make)
	if not f then return end
	if not looks[f] and ns.Enabled("chat") then looks[f] = make(f) end
	return looks[f]
end

-- The stock border pieces hidden and the stock ground emptied (a chat
-- window's or its button frame's); the game keeps fading that ground.
local function bare(f, on)
	f.Background:SetTexture(not on and GROUND or nil)
	local name = f:GetName()
	for _, k in ipairs(PIECES) do
		local p = name and _G[name .. k]
		if p then p:SetShown(not on) end
	end
end

-- The window as one flat Polestar surface: one ground round the message
-- area and the button strip on its side, its hairline only while warm; the
-- tab header above both (the dock's, or a floating window's own); the edit box hangs below as its
-- footer (input) while typing. All of it textures of ours, anchored to the
-- stock grounds: no stock frame moves.
-- Nothing of ours on a docked window reaches above its ground: the window
-- (frame level 5) draws above the docked tabs, children of GeneralDockManager
-- (LOW strata, a level or two), so a ground of ours there covered the tabs.
local HEADER = 32 -- a tab's band: all of its 32 (its whole clickable area), the label centred in it
local LABEL_LIFT = 5 -- the stock label sits 5 low (CENTER 0,-5: centred in the old 22 band)
-- Room between the text and our ground's edge on a side with no button strip, past the stock
-- ground (2 off the text; on the right PAD + 2 more, the scroll bar's 8 inside): 8 and 10 in all.
local PAD = 6

-- The button frame's ground sits 1px off the window's, level with it, on
-- the side FCF_SetButtonSide picked (re-placed from its hook).
local function place(f, l)
	local bg, side = f.Background, f.buttonFrame.Background
	local left = f.buttonSide ~= "right"
	-- shortcut: the strip's room stays while the game hides the button frame (gamepad mode); follow its OnHide if players ask.
	l.fill:ClearAllPoints()
	if l.seam then l.seam:SetShown(ns.Enabled("chat") and (f.isDocked or f == _G.ChatFrame1)) end
	if not f.isDocked and f ~= _G.ChatFrame1 then
		-- Floating: its strip held only the fold button, now on its header, so
		-- no room is kept for it; PAD each side, the scroll bar (8 past the
		-- window, 6 past its ground) inside on the right.
		l.fill:SetPoint("TOPLEFT", bg, "TOPLEFT", -PAD, 0)
		l.fill:SetPoint("BOTTOMRIGHT", bg, "BOTTOMRIGHT", PAD + 2, 0)
		return
	end
	l.fill:SetPoint("TOPLEFT", left and side or bg, "TOPLEFT", left and 0 or -PAD, 0)
	-- The text's side as a floating window's: PAD past the stock ground (and the scroll bar on the right).
	l.fill:SetPoint("BOTTOMRIGHT", left and bg or side, "BOTTOMRIGHT", left and PAD + 2 or 0, 0)
	-- The strip's own column: the guide's divider along its inner edge.
	if l.seam then
		l.seam:ClearAllPoints()
		l.seam:SetPoint("TOP", l.fill, "TOP", 0, 0)
		l.seam:SetPoint("BOTTOM", l.fill, "BOTTOM", 0, 0)
		l.seam:SetPoint(left and "LEFT" or "RIGHT", side, left and "RIGHT" or "LEFT", 0, 0)
	end
end

-- Our options (Settings.lua), flat in PolestarUIDB beside chatFade: nil is the default.
-- chatRest: the faded chat's opacity (0..1, with "Fade chat when idle");
-- chatLineTime: seconds each message stays (SetTimeVisible, every window);
-- chatHides: "never", "combat", "idle" (in fights and when idle) or "always";
-- chatIdle: seconds with no new line before the idle chat hides.
local DEFAULTS = { chatRest = 0, chatLineTime = 30, chatHides = "idle", chatIdle = 10 }
local function opt(k)
	local v = PolestarUIDB[k]
	if v == nil then return DEFAULTS[k] end
	return v
end

-- The driver (M.Enable) repaints only while something moves, is hovered or
-- was touched: every path that changes what it draws calls touch() (a hook, an
-- event, an eye, our own setters). It then runs LINGER seconds, as the game
-- lays a tab or window it moved a frame later.
local LINGER = 0.3
local stir = LINGER -- seconds the full pass still runs
local function touch() if stir < LINGER then stir = LINGER end end

-- An eye: an empty frame of ours under stock frame `f`, whose OnShow and
-- OnHide tell that `f` came or went (no script or key on `f`).
local eyes = setmetatable({}, { __mode = "k" })
local function watch(f)
	if not f or eyes[f] then return end
	local e = Polestar.CreateFrameUnder("Frame", nil, f)
	e:SetScript("OnShow", touch)
	e:SetScript("OnHide", touch)
	eyes[f] = e
end

-- Polestar's window ground (bg at the Background opacity setting), not the
-- player's chat opacity, and its hairline; over the tabs the window head and
-- round it all the window shadow: chatRest of them at rest, all of them while
-- warm. The driver eases `l.warm` between 0 and 1.
local OLD_REST = 0.35 -- the rest the tabs' and shadow's looks were tuned at: full there, scaled below it
local FADE_IN, FADE_OUT = 0.15, 1 -- seconds: the game's fade-in, a calmer fade-out

-- "Chat hides": `chrome` (panel, head, shadow, tabs, buttons) and `text` (the
-- windows' own alpha, so the lines too: idle only), each 0 hidden to 1 shown,
-- eased by the driver: out over HIDE_OUT, back over HIDE_IN (at once under
-- Reduce motion).
local HIDE_OUT, HIDE_IN = 0.6, 0.35
local chrome, text = 1, 1
-- The loot window while the damage meter covers it (ns.ChatCover): its own
-- alpha 0 (its ground, floating header and shadow are its textures) and its
-- tab's label gone; the rest of the chat as it was.
local covered

-- The warmth `w` (0 at rest, 1 warm) on a ground and its hairline (a
-- texture's alpha is its vertex colour's: the whole alpha is set here), and
-- on a header's head and shadow, times `chrome`. A window's top edge is its header's foot:
-- not drawn (the header's own edges carry the outline round both). The
-- header's foot never is.
local function paintWarm(l, w)
	local rest = opt("chatRest")
	local k = (rest + (1 - rest) * w) * chrome
	local ground = H.GroundAlpha(LOOK) * k
	l.fill:SetAlpha(ground)
	local _, r, g, b, a = H.Edge(LOOK)
	for i, t in ipairs(l.edges) do
		-- Open: a window's top (its header's foot), a header's foot, a window's
		-- foot while its edit box hangs under it (the footer's edges go on).
		local open = i == 1 and l.win or i == 2 and (l.dock or l.typing)
		t:SetVertexColor(r, g, b, open and 0 or (a or 1) * k)
	end
	local dr, dg, db, da = Theme.Wash("divider")
	if l.seam then l.seam:SetVertexColor(dr, dg, db, da * k) end
	if l.rule then
		l.rule:SetVertexColor(dr, dg, db, da * k)
		H.PaintShadow(l.shadow, k > 0, ground, LOOK)
		-- Its +0.1 would linger on a clear chat: faded out below the old rest.
		if k < OLD_REST then
			for _, t in ipairs(l.shadow) do
				local sr, sg, sb, sa = t:GetVertexColor()
				t:SetVertexColor(sr, sg, sb, sa * k / OLD_REST)
			end
		end
	end
end

-- A header: HEADER tall over a window's ground `foot`, as wide: our ground and
-- hairline, the guide window's plain head (the player's pick, 2026-12-17, as
-- the damage meter's: no starlit band, no rim), the guide's divider along its
-- foot (`rule`, the selected tab's underline on it), and Polestar's window
-- shadow round header and window together (one hidden texture of ours spans
-- both). `sizer`: a frame on the header's rect (the floating tabs' foot). Textures on `host`: the
-- dock for the docked windows (under the tabs, its children), a floating
-- window itself (its tab, MEDIUM strata, sits above it).
local function headed(host, foot, f)
	local l = { dock = true, warm = 0, fill = tex(host, "BACKGROUND", -8) }
	l.fill:SetPoint("BOTTOMLEFT", foot, "TOPLEFT", 0, 0)
	l.fill:SetPoint("BOTTOMRIGHT", foot, "TOPRIGHT", 0, 0)
	l.fill:SetHeight(HEADER)
	l.edges = hairline(host, l.fill)
	l.rule = ns.Crisp(tex(host, "BORDER", 6)) -- under the hairlines (BORDER 7)
	l.rule:SetPoint("BOTTOMLEFT", l.fill, "BOTTOMLEFT", 0, 0)
	l.rule:SetPoint("BOTTOMRIGHT", l.fill, "BOTTOMRIGHT", 0, 0)
	l.rule:SetHeight(Theme.Pixel(host))
	l.sizer = CreateFrame("Frame", nil, host)
	l.sizer:SetAllPoints(l.fill)
	local span = host:CreateTexture()
	span:SetPoint("TOPLEFT", l.fill, "TOPLEFT", 0, 0)
	span:SetPoint("BOTTOMRIGHT", foot, "BOTTOMRIGHT", 0, 0)
	span:Hide()
	l.shadow = H.Shadow(host, span)
	return l
end

-- A header shown at warmth `w`, or hidden (off; a floating window docked).
local function paintHeader(l, on, w)
	paintGround(l.fill, on)
	edge(l.edges, on)
	l.paint = nil
	l.rule:SetShown(on)
	if on then return paintWarm(l, w) end
	H.PaintShadow(l.shadow, false)
end

-- A floating window's own header, made the first time it shows floating (the
-- unused windows, hidden and undocked, get none), hidden while it is docked
-- (the dock's header is over it then). Called from the driver as the window
-- floats, shows or docks, and on every repaint.
-- Its fold (minimise) button goes on the header's right end: at its stock
-- place, the top of the button strip, it sat inside our ground. The one stock
-- frame moved (a plain button; the game only shows and hides it, never
-- anchors it again); switched off, back at its XML anchor.
local function float(f, l)
	local on = ns.Enabled("chat") and not f.isDocked and f ~= _G.ChatFrame1 -- the first window's header is always the dock's
	place(f, l) -- docked or floating: the strip kept or not
	if on and not l.float and f:IsShown() then
		l.float = headed(f, l.fill, f)
		-- The damage meter swapped in before this header existed sits on the tab: on the header now.
		if ns.LootChatChanged then ns.LootChatChanged() end
	end
	if not l.float then return end
	paintHeader(l.float, on, l.warm)
	local b = f.buttonFrame.minimizeButton
	b:ClearAllPoints()
	if ns.Enabled("chat") then b:SetPoint("RIGHT", l.float.fill, "RIGHT", 0, 0) else b:SetPoint("TOP", f.buttonFrame, "TOP", 0, 4) end
end

local function panel(f)
	local l = look(f, function()
		local l = { win = f, warm = 0, fill = tex(f, "BACKGROUND", -8) }
		l.edges = hairline(f, l.fill)
		l.seam = ns.Crisp(tex(f, "BORDER", 6))
		l.seam:SetWidth(Theme.Pixel(f))
		watch(f)
		return l
	end)
	if not l then return end
	local on = ns.Enabled("chat")
	bare(f, on)
	bare(f.buttonFrame, on)
	paintGround(l.fill, on)
	edge(l.edges, on)
	if not on then l.seam:Hide() end
	l.paint = nil -- the driver repaints the warmth
	float(f, l)
end

-- The tab header of the docked windows (headed): on GeneralDockManager, so
-- under the tabs (its children), over the first window's ground. Warm as the
-- warmest shown docked window. A floating window has its own (float).
local function header()
	local d, w = _G.GeneralDockManager, looks[_G.ChatFrame1]
	if not d or not w then return end
	local l = look(d, function() return headed(d, w.fill, _G.ChatFrame1) end)
	if l then paintHeader(l, ns.Enabled("chat"), l.paint or 0) end -- at the warmth the driver last gave it
end

-- A tab as the Character window's top tabs (Polestar's shell tab): plain
-- text centred in it, no box, no ground, the label textDim, the selected one
-- in the text colour over a 2px accent underline across the tab's foot; the
-- hover wash. A tab the game colours (a whisper's) keeps its label colour;
-- its conversation icon is drawn flat in Polestar's icon colour. The tabs' own
-- fade (0.4 selected, 0.2 others at rest) stays the game's. The new-message
-- glow stays the game's, in the accent. FCFTab_UpdateColors writes the
-- label, glow and icon colours; its hook paints ours over them. The label and
-- underline are out of the tab's fade (SetIgnoreParentAlpha: the game's 0.2
-- left a label unreadable over the world); the driver fades them itself,
-- legible at rest (TAB_REST, only with the fade on), full while the chat is
-- warm or the tab hovered.
-- At rest (Idle opacity 0, the default) the selected tab's label at
-- TAB_FAINT and the others gone, as the guide window's Transparent rule; from
-- OLD_REST up, TAB_REST (the selected tab, the others), between them scaled.
local TAB_REST = { [true] = 0.85, [false] = 0.7 }
local TAB_FAINT = 0.55
local function paintTab(t, l, selected)
	local on = ns.Enabled("chat")
	l.sel = selected
	l.bar:SetShown(on and selected)
	local c = t.selectedColorTable
	local icon = t.conversationIcon
	if icon then icon:SetDesaturated(on) end
	if on then
		if not c then t.Text:SetTextColor(Theme.Color(selected and "text" or "textDim")) end
		t.glow:SetVertexColor(Theme.Accent())
		if icon then icon:SetVertexColor(Theme.Color("icon")) end
	else
		local n = c or NORMAL_FONT_COLOR
		t.Text:SetTextColor(n.r, n.g, n.b)
		if icon then
			local x = icon.iconDisplayInfo and icon.iconDisplayInfo.allowColorOverride and c
			icon:SetVertexColor(x and x.r or 1, x and x.g or 1, x and x.b or 1)
		end
		c = c or DEFAULT_TAB_SELECTED_COLOR_TABLE
		t.glow:SetVertexColor(c.r, c.g, c.b)
	end
end

-- Whether a tab is the selected one, as the dock decides it (FCFDock_UpdateTabs:
-- undocked, or the dock's selected window). Not from its Active art, which
-- shows until the dock first colours the tab (the combat log's, at login).
local function selectedTab(t)
	local f = _G["ChatFrame" .. t:GetID()]
	if f and GENERAL_CHAT_DOCK and FCFDock_GetSelectedWindow then
		return not f.isDocked or FCFDock_GetSelectedWindow(GENERAL_CHAT_DOCK) == f
	end
	return t.ActiveMiddle:IsShown()
end

-- A docked tab the dock lays out in its scroll frame (a window the player
-- made, past the static General and Combat Log: FCFDock_UpdateTabs) sits a
-- few px off the dock's foot and is stretched to 90 (FCFDock_CalculateTabSize)
-- with its label centred in it: it sits a little high. So the label, wash
-- and underline are moved by `dy`, the tab's foot to the dock's, so all sit
-- on the header; a floating window's tab the same way onto its own header
-- (in game it sat some 2px above the window's ground). Repainted by the driver.
local function placeTab(t, l, dy)
	l.dy = dy
	local a = l.at
	t.Text:ClearAllPoints()
	t.Text:SetPoint(a[1], a[2], a[3], a[4], a[5] + LABEL_LIFT + dy)
	l.hover:ClearAllPoints()
	l.hover:SetPoint("BOTTOMLEFT", t, "BOTTOMLEFT", 0, dy)
	l.hover:SetPoint("TOPRIGHT", t, "TOPRIGHT", 0, HEADER - 32 + dy)
end

-- The label in Polestar's face (the shell tabs' `label`) at the game's size:
-- the game sizes a tab to its text once, so a larger size would cut the name short.
local function tab(t)
	local l = look(t, function()
		-- The hover wash under the label (BACKGROUND, shown by the driver): in
		-- the HIGHLIGHT layer it drew over the label and washed it out.
		local l = { tab = true, bar = tex(t, "ARTWORK"), hover = tex(t, "BACKGROUND"), font = { t.Text:GetFont() },
			at = { t.Text:GetPoint(1) } }
		-- The underline: across the band's foot, as a shell tab's.
		l.bar:SetPoint("BOTTOMLEFT", l.hover, "BOTTOMLEFT", 0, 0)
		l.bar:SetPoint("BOTTOMRIGHT", l.hover, "BOTTOMRIGHT", 0, 0)
		l.bar:SetHeight(2)
		watch(t)
		return l
	end)
	if not l then return end
	local on = ns.Enabled("chat")
	for _, k in ipairs(TAB) do t[k]:SetAlpha(on and 0 or 1) end
	l.bar:SetVertexColor(Theme.Accent())
	l.hover:SetVertexColor(Theme.Wash("hover"))
	l.over, l.alpha = nil, nil -- the driver repaints the hover and the fade
	l.hover:Hide()
	t.Text:SetIgnoreParentAlpha(on)
	l.bar:SetIgnoreParentAlpha(true)
	t.Text:SetAlpha(1)
	if t.conversationIcon then t.conversationIcon:SetAlpha(1) end -- the driver fades it while on
	placeTab(t, l, 0) -- the driver measures the offset
	local f = l.font
	Theme.SetFace(t.Text, on and (Theme.FontSpec("label")) or f[1], f[2], f[3] or "")
	paintTab(t, l, selectedTab(t))
end

-- The edit box as the window's footer row, only while typing (the player's
-- pick, 2026-12-17: the guide panel's footer): the window's ground carried on
-- under it, the guide's divider between them (the window's foot edge opens,
-- `typing`), the window's edge round the rest; its text stays the game's chat
-- font. Its letter limit stays the game's (255 visible). Not typing, no
-- footer, whether the game hides the box (classic style) or leaves it shown
-- at 0.35 (IM style, the default). The driver follows the focus.
local FOOTER = 24 -- below the window's ground, the stock box's text centred in it
-- An edit box's focus: HasFocus came back secret in dungeon fights (rule 3),
-- then the game's own pick of the box being typed in.
local function focused(e)
	local v = ns.Clean(e:HasFocus())
	if v == nil then return ChatFrameUtil and ChatFrameUtil.GetActiveWindow and ChatFrameUtil.GetActiveWindow() == e or false end
	return v and true or false
end
local function paintFocus(e, l)
	l.focus = focused(e)
	l.fill:SetShown(l.focus)
	for _, t in ipairs(l.edges) do t:SetShown(l.focus) end
	local w = l.owner
	if w and w.typing ~= l.focus then
		w.typing = l.focus
		w.paint = nil -- the driver opens or closes the window's foot
	end
end

local function input(e, f)
	local w = looks[f]
	local l = look(e, function()
		local l = { fill = tex(e, "BACKGROUND", -8), owner = w }
		l.fill:SetPoint("TOPLEFT", w.fill, "BOTTOMLEFT", 0, 0)
		l.fill:SetPoint("TOPRIGHT", w.fill, "BOTTOMRIGHT", 0, 0)
		l.fill:SetHeight(FOOTER)
		l.edges = hairline(e, l.fill)
		return l
	end)
	if not l then return end
	local on = ns.Enabled("chat")
	local name = e:GetName()
	for _, k in ipairs(INPUT) do
		local p = name and _G[name .. k]
		if p then p:SetAlpha(on and 0 or 1) end
	end
	paintGround(l.fill, on)
	edge(l.edges, on)
	-- Its top: the guide's divider (the window's foot over it is open).
	l.edges[1]:SetVertexColor(Theme.Wash("divider"))
	if on then paintFocus(e, l) elseif l.owner then l.owner.typing = nil end
end

-- The combat log's filter strip (Blizzard_CombatLog, loaded on demand): its
-- black band faded, a divider under it; the window's ground shows through.
local function strip()
	local f = _G.CombatLogQuickButtonFrame_Custom
	local l = look(f, function()
		local l = { line = ns.Crisp(tex(f, "BORDER", 7)) }
		l.line:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
		l.line:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
		return l
	end)
	if not l then return end
	local on = ns.Enabled("chat")
	local band = _G.CombatLogQuickButtonFrame_CustomTexture
	if band then band:SetAlpha(on and 0 or 1) end
	l.line:SetVertexColor(Theme.Color("divider"))
	l.line:SetHeight(Theme.Pixel(f))
	l.line:SetShown(on)
end

-- The side buttons, scroll bars, grips, minimised windows and the dock's
-- overflow. Their stock art is faded with SetAlpha: the game swaps their
-- atlases on state changes (SetAtlas keeps the alpha) but never writes it.

-- A stock button as Polestar's icon button: its plate faded, the hover
-- wash, and `icon` (a Polestar glyph) in place of the stock one; without
-- one, the stock icon (`b.Icon`, which the game swaps through the voice
-- states) stays, drawn flat in Polestar's icon colour.
-- The driver nudges the glyph while pressed and dims it while disabled.
-- keepLit: the highlight is the game's alert pulse, kept. side: a button of
-- the side strip, whose icon shows only while the chat is warm.
local function iconButton(b, icon, size, keepLit, side)
	local l = look(b, function()
		local l = { hover = tex(b, "HIGHLIGHT"), side = side }
		l.hover:SetAllPoints(b)
		if icon then
			l.glyph = b:CreateTexture(nil, "ARTWORK")
			l.glyph:SetSize(size, size)
			l.glyph:SetPoint("CENTER", b, "CENTER", 0, 0)
		end
		return l
	end)
	if not l then return end
	local on = ns.Enabled("chat")
	H.Fade(on and 0 or 1, b:GetNormalTexture(), b:GetPushedTexture(), b:GetDisabledTexture(), not keepLit and b:GetHighlightTexture())
	l.hover:SetVertexColor(Theme.Wash("hover"))
	l.hover:SetShown(on)
	-- The side strip's icons in the accent, as the damage meter's glyphs (the
	-- guide panel's gold); the window's own buttons in the icon colour.
	local function tint(t) if side then t:SetVertexColor(Theme.Accent()) else t:SetVertexColor(Theme.Color("icon")) end end
	if l.glyph then
		l.glyph:SetTexture(Theme.Media(Theme.Icon(icon)))
		tint(l.glyph)
		l.glyph:SetShown(on)
		l.state = nil
	end
	local i = not icon and b.Icon
	if i then
		i:SetDesaturated(on)
		if on then tint(i) else i:SetVertexColor(1, 1, 1) end
		i:SetAlpha(1)
	end
	-- What the driver fades: the glyph, else the stock icon.
	l.mark = l.glyph or i or nil
	l.dim, l.shown = 1, nil
end

-- The driver's part: the glyph 1px down while pressed, dim while disabled.
local function paintState(b, l)
	local s = b:IsEnabled() and b:GetButtonState() or "DISABLED"
	if s == l.state then return end
	l.state = s
	l.glyph:SetPoint("CENTER", b, "CENTER", 0, s == "PUSHED" and -1 or 0)
	l.dim = s == "DISABLED" and 0.35 or 1
end

-- The scroll-to-bottom button's flash (an ADD arrow the game plays while the
-- window is scrolled up: ChatFrameMixin:OnUpdate) is hidden by its vertex
-- colour (black, clear: nothing under ADD), not its alpha: StartFlash and
-- StopFlash write that (0, 1), and the animation drives it. Our glyph takes
-- the accent while it plays instead.
local function scrollFlash(b)
	local l, fl = looks[b], b.Flash
	if not l or not fl then return end
	if ns.Enabled("chat") then fl:SetVertexColor(0, 0, 0, 0) else fl:SetVertexColor(1, 1, 1, 1) end
	l.glyph:SetVertexColor(Theme.Color("icon"))
end

-- The buttons left of the first window (FloatingChatFrame.xml,
-- FloatingChatFrameVoiceChat.xml, TextToSpeech.xml): the chat menu's icon in
-- Polestar's speech glyph; the channel, voice and speech buttons keep their
-- own icons on our ground.
local SIDE = { { "ChatFrameMenuButton", "icon-talk" }, { "ChatFrameChannelButton" }, { "ChatFrameToggleVoiceDeafenButton" },
	{ "ChatFrameToggleVoiceMuteButton" }, { "TextToSpeechButton" } }

-- A window's scroll bar (MinimalScrollBar) as Polestar's thin strip: the
-- track's and thumb's art faded, a 2px thumb of ours (4px under the cursor),
-- the steppers as glyph buttons.
local function scrollbar(bar)
	if not bar then return end
	local thumb = bar.Track.Thumb
	local l = look(bar, function()
		local l = { thumb = tex(thumb, "ARTWORK", 7), lit = tex(thumb, "HIGHLIGHT") }
		l.thumb:SetPoint("TOP", thumb, "TOP", 0, 0)
		l.thumb:SetPoint("BOTTOM", thumb, "BOTTOM", 0, 0)
		l.thumb:SetWidth(2)
		l.lit:SetPoint("TOP", thumb, "TOP", 0, 0)
		l.lit:SetPoint("BOTTOM", thumb, "BOTTOM", 0, 0)
		l.lit:SetWidth(4)
		return l
	end)
	if not l then return end
	local on = ns.Enabled("chat")
	local t = bar.Track
	H.Fade(on and 0 or 1, t.Begin, t.Middle, t.End, thumb.Begin, thumb.Middle, thumb.End, bar.Back.Texture, bar.Forward.Texture)
	l.thumb:SetVertexColor(Theme.Color("textMuted"))
	l.thumb:SetShown(on)
	l.lit:SetVertexColor(Theme.Color("iconHover"))
	l.lit:SetShown(on)
	iconButton(bar.Back, "chevron-up", 8)
	iconButton(bar.Forward, "chevron-down", 8)
end

-- A minimised window (FloatingChatFrameMinimizedTemplate, made the first
-- time FCF_MinimizeFrame runs) as a tab: Polestar's panel and hairline, the
-- hover wash; its new-message glow stays the game's.
local MINI = { "Left", "Middle", "Right", "HighlightLeft", "HighlightMiddle", "HighlightRight" }
local function minimized(m)
	local l = look(m, function()
		local l = { fill = tex(m, "BACKGROUND", -8), hover = tex(m, "HIGHLIGHT") }
		-- The stock art's visible part: the middle 22 of its 32.
		l.fill:SetPoint("TOPLEFT", m, "TOPLEFT", 0, -5)
		l.fill:SetPoint("BOTTOMRIGHT", m, "BOTTOMRIGHT", 0, 5)
		l.edges = hairline(m, l.fill)
		l.hover:SetAllPoints(l.fill)
		return l
	end)
	if not l then return end
	local on = ns.Enabled("chat")
	for _, k in ipairs(MINI) do m[k]:SetAlpha(on and 0 or 1) end
	l.fill:SetVertexColor(Theme.Color("panel"))
	l.fill:SetShown(on)
	edge(l.edges, on)
	l.hover:SetVertexColor(Theme.Wash("hover"))
	l.hover:SetShown(on)
	iconButton(_G[m:GetName() .. "MaximizeButton"], "chevron-up", 12)
end

-- The dock's overflow button (its highlight is the alert pulse, kept) and
-- its list (TooltipBackdropTemplate): the list's NineSlice faded under our
-- ground and hairline.
local function overflow()
	iconButton(_G.GeneralDockManagerOverflowButton, "chevron-right", 12, true)
	local list = _G.GeneralDockManagerOverflowButtonList
	local l = look(list, function()
		local l = { fill = tex(list.NineSlice, "BACKGROUND", -8) }
		l.fill:SetAllPoints(list)
		l.edges = hairline(list.NineSlice, l.fill)
		return l
	end)
	if not l then return end
	local on = ns.Enabled("chat")
	ns.FadeNine(list.NineSlice, on and 0 or 1)
	paintGround(l.fill, on)
	edge(l.edges, on)
end

-- The chat's own menus (Blizzard_Menu, by their tags): a tab's right-click
-- menu, a channel name's, the chat menu button's (its submenus share the
-- callback). Menu frames are pooled and shared by every menu in the game:
-- ns.MenuLook (Core/Restyle.lua). No other menu is touched.
local MENUS = { "MENU_FCF_TAB", "MENU_CHAT_FRAME_CHANNEL", "MENU_CHAT_SHORTCUTS" }
-- The items sit 8 in from the top and 15 from the bottom (MenuStyle1's inset): 8 all round.
local function menuLook(menu)
	if ns.Enabled("chat") then ns.MenuLook(menu, 7) end
end

-- Chat bubbles (ChatBubbleTemplate, a NineSlice panel inside each bubble)
-- in our tooltip look: the pieces and tail faded, our ground (a touch more
-- see-through than the windows', as the tooltips') and hairline 8 in from
-- the frame (the text sits 16 in). C_ChatBubbles hands out only the bubbles
-- addons may touch: in instances they are forbidden and stay the game's.
-- The engine reuses bubble frames, so ours are repainted whenever the scan
-- sees them, and given back, switched off, while not forbidden.
local function bubble(f, on)
	if not f or f:IsForbidden() then return end
	local l = look(f, function()
		local l = { fill = tex(f, "BACKGROUND", -8) }
		l.fill:SetPoint("TOPLEFT", f, "TOPLEFT", 8, -8)
		l.fill:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -8, 8)
		l.edges = hairline(f, l.fill)
		l.bubble = true
		return l
	end)
	if not l then return end
	ns.FadeNine(f, on and 0 or 1)
	f.Tail:SetAlpha(on and 0 or 1)
	paintGround(l.fill, on, 0.85)
	edge(l.edges, on)
end

local function bubbles()
	for _, b in ipairs(C_ChatBubbles.GetAllChatBubbles()) do bubble((b:GetChildren()), true) end
end

-- The social (Quick Join) button in the side strip, at its foot: just above
-- the chat menu button, which the game keeps at the strip's bottom, so it
-- stays inside the strip whether the voice buttons show or not, and never
-- above the window. The stock QuickJoinToastButton cannot move:
-- ChatAlertFrame places it (an auto-anchored alert subsystem) and would put
-- it back, and a move of ours would taint that layout. So ours is a copy, one
-- more button of the strip: a voice button's size (27x26) and spacing (2), a
-- 15px friend icon (flat in the accent, as the strip's other icons) centred as the voice
-- icons are, the online count at its foot, faded with the strip.
-- Its clicks go through a secure button of ours, placed over the icon out
-- of combat (a secure frame anchored to a frame would protect it:
-- docs/CLIENT.md, rule 10). With our Social window on, a click opens ours
-- (PostClick, as our doors do), shift-click the stock button; with it off,
-- or while a Quick Join toast shows (its click opens that group), a click is
-- the stock button's own (type "click": its OnClick runs untainted). The
-- route is set out of combat (attributes are locked in combat).
-- The stock button's icon, count and highlight are faded; its toasts and
-- queue icon (alpha the game animates) stay, and so does its click area.
local SOCIAL_W, SOCIAL_H, SOCIAL_ICON = 27, 26, 15 -- VoiceToggleButtonTemplate's
local social -- { icon frame, glyph, count, hit (the secure button) }
local function socialButton()
	local q = _G.QuickJoinToastButton
	local strip = _G.ChatFrameMenuButton
	if not q or not strip then return end
	if not social and ns.Enabled("chat") then
		local f = CreateFrame("Frame", "PolestarUIChatSocialIcon", UIParent)
		f:SetSize(SOCIAL_W, SOCIAL_H)
		f:SetFrameStrata("MEDIUM")
		f:SetPoint("BOTTOM", strip, "TOP", 0, 2)
		local glyph = f:CreateTexture(nil, "ARTWORK")
		glyph:SetSize(SOCIAL_ICON, SOCIAL_ICON)
		glyph:SetPoint("CENTER", f, "CENTER", 0, 0)
		-- A friend silhouette with no plate (the stock button's atlas has one).
		glyph:SetAtlas("groupfinder-icon-friend")
		local hover = tex(f, "BACKGROUND")
		hover:SetAllPoints(f)
		hover:Hide()
		local count = f:CreateFontString(nil, "OVERLAY")
		count:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, 1)
		local hit = CreateFrame("Button", "PolestarUIChatSocial", UIParent, "SecureActionButtonTemplate")
		hit:RegisterForClicks("LeftButtonUp")
		hit:SetAttribute("useOnKeyDown", false)
		hit:SetAttribute("shift-type1", "click")
		hit:SetAttribute("clickbutton", q)
		hit:SetScript("PostClick", function()
			local m = ns.modules.social
			if not IsShiftKeyDown() and not hit:GetAttribute("type1") and m and m.Toggle then m.Toggle() end
		end)
		hit:SetFrameStrata("MEDIUM")
		hit:SetScript("OnEnter", function(self)
			hover:Show()
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			if q:IsEnabled() then
				GameTooltip_SetTitle(GameTooltip, MicroButtonTooltipText(SOCIAL_BUTTON, "TOGGLESOCIAL"))
				if not hit:GetAttribute("type1") then ns.TooltipHint("Shift-click for the game's own window.") end
			elseif q.disabledTooltip then
				GameTooltip:AddLine(q.disabledTooltip, ERROR_COLOR.r, ERROR_COLOR.g, ERROR_COLOR.b)
			end
			GameTooltip:Show()
		end)
		hit:SetScript("OnLeave", function() hover:Hide() GameTooltip:Hide() end)
		social = { f = f, glyph = glyph, hover = hover, count = count, hit = hit }
		watch(q)
		watch(strip)
	end
	if not social then return end
	local on = ns.Enabled("chat")
	for _, k in ipairs({ "FriendsButton", "FriendCount" }) do
		if q[k] then q[k]:SetAlpha(on and 0 or 1) end
	end
	H.Fade(on and 0 or 1, q:GetHighlightTexture())
	social.glyph:SetDesaturated(true)
	social.glyph:SetVertexColor(Theme.Accent())
	social.hover:SetVertexColor(Theme.Wash("hover"))
	Theme.SetFace(social.count, Theme.FontSpec("small"))
	social.count:SetTextColor(Theme.Color("textMuted"))
	social.text, social.x, social.y = nil, nil, nil
	social.f:SetShown(on)
	if not on and not InCombatLockdown() then social.hit:Hide() end
end

-- The driver's part: the count copied, the icon shown with the stock button,
-- the secure button over the icon (out of combat; its alpha any time).
local function paintSocial(alpha)
	local q, s = _G.QuickJoinToastButton, social
	local text = q.FriendCount and q.FriendCount:GetText()
	if text ~= s.text then
		s.text = text
		s.count:SetText(text ~= "0" and text or "")
	end
	s.f:SetAlpha(alpha)
	s.hit:SetAlpha(alpha)
	if InCombatLockdown() then return end
	-- The route: ours, unless our Social window is off or a toast shows.
	local route = (not ns.Enabled("social") or q.displayedToast) and "click" or nil
	if s.hit:GetAttribute("type1") ~= route then s.hit:SetAttribute("type1", route) end
	local show = q:IsShown() and _G.ChatFrameMenuButton:IsVisible()
	if s.f:IsShown() ~= show then s.f:SetShown(show) end
	if s.hit:IsShown() ~= show then s.hit:SetShown(show) end
	if show then
		local k = s.f:GetEffectiveScale() / UIParent:GetEffectiveScale()
		local x, y = s.f:GetLeft(), s.f:GetBottom()
		if x and (x ~= s.x or y ~= s.y) then
			s.x, s.y = x, y
			s.hit:ClearAllPoints()
			s.hit:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x * k, y * k)
			s.hit:SetSize(SOCIAL_W * k, SOCIAL_H * k)
		end
	end
end

-- Copy and history. Neither hooks a chat window nor writes a key on one
-- (rule 15; ChatFrame1 is an Edit Mode system, rule 17): lines are read
-- from the window's own buffer (GetNumMessages, GetMessageInfo), so every
-- addon's AddMessage hook and message filter has already had its say, and
-- put back with the frame's own BackFillMessage, the call addons write
-- chat with (as AddMessage). A line the game keeps secret (rule 3: in
-- combat, in instances) is never read: skipped in the history, a
-- placeholder in the copy.
local W = Polestar.Widgets
local MARK, DIVIDER = "PolestarUIHistory", "PolestarUIHistoryDivider" -- a put-back line's extra data, after the game's three (id, access id, line id)
-- A put-back line's colour, faded toward grey (a saturated colour stays
-- readable, as a plain darkening did not): c * DIM + GREY, undone at save.
local DIM, GREY = 0.6, 0.2
-- Per window: the game's chat keeps 128 lines (SetMaxLines), all of them
-- kept; a mod that raises that is cut to the newest 500 (some 75 KB a window).
local CAP = 500
local HIDDEN = "(hidden: the game keeps this line secret)"

ns.CHAT_HISTORY_HELP = "Keep each chat window's last lines across /reload and logout, on this computer only (whispers too). Off, they are forgotten at logout." -- the switch's help here and in Settings.lua
local function keeping() return not PolestarUICharDB.chatNoHistory end

-- The permanent windows by index (a whisper window's index is not the
-- same next session), not the combat log (ChatFrame2, IsCombatLog).
local function windows()
	local out = {}
	for i = 1, NUM_CHAT_WINDOWS or 10 do
		local f = _G["ChatFrame" .. i]
		if i ~= 2 and f and f.GetNumMessages and f.BackFillMessage then out[i] = f end
	end
	return out
end

-- The 8th of a line's values: our mark on a put-back line.
local function mark(...) return ns.Clean((select(8, ...))) end
local function old(...)
	local m = mark(...)
	return m == MARK or m == DIVIDER
end
local function round(v) return math.floor(v * 1000 + 0.5) / 1000 end

-- At logout (and /reload), each window's lines into PolestarUICharDB.chat
-- (oldest first, { text, r, g, b }): a put-back line at its own colour
-- again, the divider left out, so nothing is kept twice. A Battle.net
-- name is a token good for one session only: its link made plain text,
-- the name a placeholder.
local function save()
	if not ns.Enabled("chat") then return end
	if not keeping() then
		PolestarUICharDB.chat = nil
		return
	end
	local out = { at = time() }
	for i, f in pairs(windows()) do
		local list, n = {}, f:GetNumMessages()
		for j = math.max(1, n - CAP + 1), n do
			local text, r, g, b = f:GetMessageInfo(j)
			local m = mark(f:GetMessageInfo(j))
			text = ns.Clean(text)
			if type(text) == "string" and m ~= DIVIDER then
				local function c(v)
					v = ns.Clean(v) or 1
					return round(m == MARK and (v - GREY) / DIM or v)
				end
				text = text:gsub("|HBNplayer.-|h(.-)|h", "%1"):gsub("|K.-|k", "Battle.net friend")
				list[#list + 1] = { text, c(r), c(g), c(b) }
			end
		end
		if #list > 0 then out[i] = list end
	end
	PolestarUICharDB.chat = out
end

-- At login, the last session's lines above this one's, dimmed, under a
-- divider with the time they were saved.
local function replay()
	local h = PolestarUICharDB.chat
	if not h or not keeping() then return end
	local wins = windows()
	local r, g, b = Theme.Color("textMuted")
	for i, list in pairs(h) do
		local f = type(i) == "number" and wins[i]
		if f and #list > 0 then
			f:BackFillMessage(("- previous session, %s -"):format(date("%d %b %H:%M", h.at or time())), r, g, b, nil, nil, nil, DIVIDER)
			for j = #list, 1, -1 do
				local l = list[j]
				local function c(v) return (v or 1) * DIM + GREY end
				f:BackFillMessage(l[1], c(l[2]), c(l[3]), c(l[4]), nil, nil, nil, MARK)
			end
		end
	end
end

-- The copy window: a window's lines as plain text, colours, textures and
-- links' codes stripped (an item stays "[Name]"), oldest first, scrolled to
-- the newest. All of it selected as it opens (Ctrl+C); a drag selects a part.
local COPY_W, COPY_H, PAD = 560, 440, 20
local TOP, FOOT = 80, 52 -- the well's top and the footer's height
local WELL_W, WELL_H = COPY_W - 2 * PAD, COPY_H - TOP - FOOT
local copy

local function plain(text)
	return (text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn.-:", ""):gsub("|r", "")
		:gsub("|H.-|h(.-)|h", "%1"):gsub("|T.-|t", ""):gsub("|A.-|a", ""):gsub("|K.-|k", "?"))
end

local function chatText(f)
	local out, hidden = {}, 0
	for i = 1, f:GetNumMessages() do
		local text = ns.Clean((f:GetMessageInfo(i)))
		if type(text) ~= "string" then
			hidden = hidden + 1
			text = HIDDEN
		end
		out[#out + 1] = plain(text)
	end
	return table.concat(out, "\n"), hidden
end

-- The last sessions' lines out of the saved history and out of the windows.
local function clearHistory()
	PolestarUICharDB.chat = nil
	for _, f in pairs(windows()) do
		if f.RemoveMessagesByPredicate then f:RemoveMessagesByPredicate(old) end
	end
	if copy and copy:IsShown() then M.Copy(copy.chat) end
end

local function buildCopy()
	local f = CreateFrame("Frame", "PolestarUIChatCopy", UIParent)
	f:SetSize(COPY_W, COPY_H)
	f:SetPoint("CENTER", UIParent, "CENTER", 0, 60)
	f:SetFrameStrata("DIALOG")
	f:SetToplevel(true)
	f:SetClampedToScreen(true)
	f:EnableMouse(true)
	f:SetMovable(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving)
	f:SetScript("OnDragStop", f.StopMovingOrSizing)
	f:Hide()
	-- The title a game-art look writes in its title bar (ns.WindowTitle), set before the first paint.
	f.psTitle = "Copy chat"
	Theme.Skin(f, "window")
	f.Close = W.IconButton(f, "close", 28, "Close", function() f:Hide() end, 14)
	f.Close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -10, -10)
	f.Title = W.Text(f, "heading", "text")
	f.Title:SetPoint("TOPLEFT", f, "TOPLEFT", PAD, -18)
	f.Title:SetPoint("RIGHT", f.Close, "LEFT", -8, 0)
	f.Title:SetJustifyH("LEFT")
	f.Title:SetWordWrap(false)
	f.Hint = W.Text(f, "note", "textDim")
	f.Hint:SetPoint("TOPLEFT", f, "TOPLEFT", PAD, -50)
	f.Hint:SetWidth(WELL_W)
	f.Hint:SetJustifyH("LEFT")
	f.Hint:SetWordWrap(false)
	-- The box scrolls in its well (as Polestar's report box, UI/Report.lua).
	local well = CreateFrame("Frame", nil, f)
	well:SetSize(WELL_W, WELL_H)
	well:SetPoint("TOPLEFT", f, "TOPLEFT", PAD, -TOP)
	f.Scroll = W.Scroll(well)
	f.Scroll:SetAllPoints(well)
	f.Box = W.ScrollChild(f.Scroll, W.CopyBox(f.Scroll, { lines = 2, well = well }))
	Theme.Font(f.Box, "small")
	f.Box:SetWidth(WELL_W)
	f.Box:SetScript("OnMouseUp", nil) -- a click or drag selects what it covers, not all of it
	f.Box:SetScript("OnEscapePressed", function() f:Hide() end)
	-- The text in the box's font at its inner width: what its height is measured on.
	f.Measure = W.Text(f, "small", "text")
	f.Measure:SetWidth(WELL_W - 20)
	f.Measure:SetJustifyH("LEFT")
	f.Measure:SetWordWrap(true)
	f.Measure:SetNonSpaceWrap(true)
	f.Measure:Hide()
	-- The history's switch and its clear button.
	f.Keep = W.Switch(f, keeping, function(v) PolestarUICharDB.chatNoHistory = not v or nil end,
		ns.CHAT_HISTORY_HELP)
	f.Keep:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", PAD - 4, 14)
	f.KeepLabel = W.Text(f, "label", "text")
	f.KeepLabel:SetPoint("LEFT", f.Keep, "RIGHT", 6, 0)
	f.KeepLabel:SetText("Keep chat across sessions")
	f.Clear = W.Button(f, "Clear history", clearHistory)
	f.Clear:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -PAD, 12)
	Polestar.CloseOnEscape("PolestarUIChatCopy")
	copy = f
end

-- The selected docked window, else the first.
local function current()
	local f = GENERAL_CHAT_DOCK and FCFDock_GetSelectedWindow and FCFDock_GetSelectedWindow(GENERAL_CHAT_DOCK)
	return f or _G.ChatFrame1
end

function M.Copy(f)
	f = f or current()
	if not f or not f.GetNumMessages then return end
	if not copy then buildCopy() end
	copy.chat = f
	local tab = _G[f:GetName() .. "Tab"]
	copy.Title:SetText("Copy chat: " .. (tab and tab.Text:GetText() or f:GetName()))
	local text, hidden = chatText(f)
	copy.Hint:SetText(hidden > 0 and ("%d line(s) the game keeps secret are left out. Ctrl+C copies the rest."):format(hidden)
		or "All of it is selected: Ctrl+C copies it. Drag over a part to copy only that.")
	W.SetCopyText(copy.Box, text)
	copy.Measure:SetText(text)
	local _, breaks = text:gsub("\n", "")
	local h = math.floor(math.max(copy.Measure:GetStringHeight(), (breaks + 1) * 12) + 16 + 0.5)
	copy.Box:SetHeight(h)
	W.SetScrollContent(copy.Scroll, h, WELL_H)
	W.ScrollTo(copy.Scroll, h - WELL_H)
	copy.Keep:Refresh()
	copy:Show()
	copy:Raise()
	W.SelectCopy(copy.Box)
end

-- The copy button in the side strip, above the social button (a voice
-- button's size and spacing), faded with the strip; a click copies the
-- selected docked window. Not secure: it only opens our window.
local copyButton
local function copyStrip()
	local strip = _G.ChatFrameMenuButton
	if not strip then return end
	if not copyButton and ns.Enabled("chat") then
		-- Named, for /fstack and the preview (W.IconButton makes it unnamed, on this frame).
		copyButton = CreateFrame("Frame", "PolestarUIChatCopyButton", UIParent)
		copyButton:SetSize(SOCIAL_H, SOCIAL_H)
		copyButton:SetFrameStrata("MEDIUM")
		copyButton:SetPoint("BOTTOM", social and social.f or strip, "TOP", 0, 2)
		copyButton.Button = W.IconButton(copyButton, "compact", SOCIAL_H, "Copy chat text", function() M.Copy() end, SOCIAL_ICON)
		copyButton.Button:SetAllPoints(copyButton)
		-- In the accent with the strip's other icons (W.IconButton's active colour).
		copyButton.Button.psActive = true
		W.Color(copyButton.Button.Icon, "accent")
	end
	if copyButton then copyButton:SetShown(ns.Enabled("chat") and strip:IsVisible()) end
end

-- The messages: ScrollingMessageFrameSecureMixin's SetTimeVisible,
-- SetFading and ResetAllFadeTimes are secure elevation barriers (they run as
-- if untainted: docs/CLIENT.md, rule 15), ours to call on any chat window, in
-- combat too. Each line stays chatLineTime (the game's 120), then fades over
-- the game's 3 s. While a window is warm (the mouse on it, typing) its faded
-- lines come back (SetFading(false)); cooled, every line stays chatLineTime
-- more: the game's own gamepad focus pattern, left to it while it has that focus.
local GAME_TIME = 120 -- ChatFrameMixin:OnLoad's
local function reveal(f, l, hot)
	l.hot = hot
	if not f.SetFading or (f.HasGamepadFocus and f:HasGamepadFocus()) then return end
	if not hot and not l.revealed then return end
	l.revealed = hot or nil
	f:SetFading(not hot)
	if not hot then f:ResetAllFadeTimes() end
end

-- Every window's line time and its own alpha (`text`); switched off, the game's.
local function lines()
	local on = ns.Enabled("chat")
	local t = on and opt("chatLineTime") or GAME_TIME
	for _, name in ipairs(CHAT_FRAMES) do
		local f = _G[name]
		if f and f.SetTimeVisible then
			if f:GetTimeVisible() ~= t then f:SetTimeVisible(t) end
			f:SetAlpha(on and (f == covered and 0 or text) or 1)
			local l = looks[f]
			if not on and l and l.revealed then reveal(f, l, false) end
		end
	end
end

-- What the driver walks, found once per Apply (and per minimised window made):
-- `wins`, each window with its tab, edit box, their looks and its own glyph
-- buttons; `loose`, the other buttons (the side strip's, the overflow's, the
-- minimised windows').
local wins, loose = {}, {}
local function gather()
	wipe(wins)
	wipe(loose)
	local own = {}
	for _, name in ipairs(CHAT_FRAMES) do
		local f = _G[name]
		local l = f and looks[f]
		if l then
			local t, e, bar = _G[name .. "Tab"], f.editBox, f.ScrollBar
			local w = { f = f, l = l, tab = t, tl = looks[t], box = e, bl = looks[e], bar = bar, buttons = {} }
			for _, b in pairs({ f.buttonFrame.minimizeButton, f.ResizeButton, f.ScrollToBottomButton, bar and bar.Back, bar and bar.Forward }) do
				own[b] = true
				w.buttons[#w.buttons + 1] = { b = b, l = looks[b] }
			end
			wins[#wins + 1] = w
		end
	end
	for b, l in pairs(looks) do
		if l.mark and not own[b] then loose[#loose + 1] = { b = b, l = l } end
	end
end

function M.Apply()
	for _, name in ipairs(CHAT_FRAMES) do
		local f = _G[name]
		if f then
			panel(f)
			tab(_G[name .. "Tab"])
			input(f.editBox, f)
			iconButton(f.buttonFrame.minimizeButton, "chevron-down", 12)
			iconButton(f.ResizeButton, "resize", 10)
			iconButton(f.ScrollToBottomButton, "chevron-down", 12)
			scrollFlash(f.ScrollToBottomButton)
			scrollbar(f.ScrollBar)
			minimized(_G[name .. "Minimized"])
		end
	end
	header()
	strip()
	for _, b in ipairs(SIDE) do iconButton(_G[b[1]], b[2], 14, false, true) end
	socialButton()
	copyStrip()
	overflow()
	if ns.Enabled("chat") then
		bubbles()
	else
		for f, l in pairs(looks) do if l.bubble then bubble(f, false) end end
	end
	lines()
	gather()
	touch()
	driver:SetShown(ns.Enabled("chat"))
end

-- "Chat hides" (chatHides): in fights (PLAYER_REGEN_*) and under "Always" the
-- chrome goes and the lines float with their own time; idle (no new line in
-- a shown window for chatIdle seconds, out of combat) the whole chat goes,
-- lines too. The mouse on it or typing brings it back in every mode, a new
-- line too while idle. A C_Timer, restarted by each of those, says idle.
local combat, idle, idleTimer = false, false, nil
local function wake()
	if idle then touch() end
	idle = false
	if idleTimer then idleTimer:Cancel() end
	idleTimer = C_Timer.NewTimer(opt("chatIdle"), function()
		idleTimer, idle = nil, true
		touch()
	end)
end

-- What counts as a new line: talk and system lines, not loot, money,
-- currency, skill, XP or reputation (not registered), and only in a window
-- shown (a docked one only while its tab is selected) that takes it
-- (the game registers each window for its message groups), a channel's only
-- where that window lists the channel.
local NEW_LINES = { "CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_EMOTE", "CHAT_MSG_TEXT_EMOTE", "CHAT_MSG_WHISPER",
	"CHAT_MSG_WHISPER_INFORM", "CHAT_MSG_BN_WHISPER", "CHAT_MSG_BN_WHISPER_INFORM", "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER",
	"CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER", "CHAT_MSG_RAID_WARNING", "CHAT_MSG_INSTANCE_CHAT", "CHAT_MSG_INSTANCE_CHAT_LEADER",
	"CHAT_MSG_GUILD", "CHAT_MSG_OFFICER", "CHAT_MSG_CHANNEL", "CHAT_MSG_SYSTEM", "CHAT_MSG_MONSTER_SAY", "CHAT_MSG_MONSTER_YELL",
	"CHAT_MSG_MONSTER_EMOTE", "CHAT_MSG_MONSTER_WHISPER", "CHAT_MSG_MONSTER_PARTY" }
local function newLine(event, ...)
	if not ns.Enabled("chat") then return end
	for _, name in ipairs(CHAT_FRAMES) do
		local f = _G[name]
		if f and f:IsVisible() and f:IsEventRegistered(event) then
			-- A channel's base name (arg 9) may be secret: then it counts.
			local ch = event == "CHAT_MSG_CHANNEL" and f.ContainsChannel and ns.Clean((select(9, ...)))
			if not ch or f:ContainsChannel(ch) then return wake() end
		end
	end
end

---------------------------------------------------------------------------
-- The loot window (the player's pick, 2026-12-17: ElvUI's right-hand
-- "Loot / Trade" chat, with the damage meter over it in fights as
-- AddOnSkins' embed does; the meter's side is DamageMeter.lua's "Swap with
-- the loot window"). Made once, on request (Settings, Chat): a game chat
-- window of its own (FCF_OpenNewWindow, no default channels), off the dock,
-- mirrored on the first window at the bottom right, taking the loot, money,
-- currency, skill, XP, honour and reputation lines, which the other windows
-- give up. All of it is the game's own chat settings, saved by the client
-- (AddChatWindowMessages, SetChatWindowSavedPosition): the window stays the
-- player's, closed or changed in the game's menus. A /reload ends the
-- setup: our calls touched the chat frames' tables and the last active edit
-- box, and the reload builds them again untainted from the saved settings.
---------------------------------------------------------------------------
local LOOT_GROUPS = { "LOOT", "MONEY", "CURRENCY", "SKILL", "COMBAT_XP_GAIN", "COMBAT_HONOR_GAIN", "COMBAT_FACTION_CHANGE" }

-- The loot window: the one we made while it still takes loot lines, else
-- one of the player's own (any window but the first taking them: an ElvUI
-- one, a Loot tab of theirs), a floating shown one first; `any`: docked or
-- closed too (else only shown and floating).
local function takesLoot(f) return f and f ~= _G.ChatFrame1 and f.ContainsMessageGroup and f:ContainsMessageGroup("LOOT") end
local function floats(f) return not f.isDocked and f:IsShown() end
local function lootWindow(any)
	local id = PolestarUIDB.lootChat
	local f = id and _G["ChatFrame" .. id]
	if not takesLoot(f) then
		f = nil
		for i = 2, NUM_CHAT_WINDOWS or 10 do
			local o = _G["ChatFrame" .. i]
			if takesLoot(o) and (floats(o) or any and not f) then
				f = o
				if floats(o) then break end
			end
		end
	end
	if not f or not any and not floats(f) then return nil end
	return f
end
M.LootWindow = lootWindow

-- The loot window and the box it shows in: its top (our floating header, else
-- its tab) and its foot (our ground round it, else the stock ground: its sides
-- and foot are the box's; the stock tab is narrower); nil without one.
function ns.LootChat()
	local f = lootWindow()
	if not f then return nil end
	local l = ns.Enabled("chat") and looks[f]
	if l and l.float then return f, l.float.fill, l.fill end
	return f, _G[f:GetName() .. "Tab"], l and l.fill or f.Background
end

-- The damage meter over the loot window (on) or gone (off). Handed back, the
-- chat wakes (Chat hides): an idle chat would keep the window, its lines and
-- its tab hidden until the mouse or a new talk line came (loot lines do not).
function ns.ChatCover(on)
	local f = on and lootWindow() or nil
	if f == covered then return end
	local old = covered
	covered = f
	for _, w in pairs({ old or false, f or false }) do
		if w then
			w:SetAlpha(w == covered and 0 or ns.Enabled("chat") and text or 1)
			local t = looks[_G[w:GetName() .. "Tab"]]
			if t then t.alpha = nil end -- the driver repaints its label
		end
	end
	touch()
	if old and not f and driver and ns.Enabled("chat") then wake() end
end

function M.MakeLootWindow()
	if InCombatLockdown() then ns.Say("The loot window can be made after the fight.") return false end
	-- One of the player's already (or ours from before): kept where it is,
	-- given what it lacks; nothing to do, no reload.
	local f = lootWindow(true)
	local made = not f
	if made then
		f = FCF_OpenNewWindow(LOOT or "Loot", true)
		if not f then ns.Say("Every chat window is in use: close one in the chat's tab menu, then try again.") return false end
	end
	PolestarUIDB.lootChat = f:GetID()
	local missing = made or f.isDocked
	for _, g in ipairs(LOOT_GROUPS) do if not f:ContainsMessageGroup(g) then missing = true end end
	for _, name in ipairs(CHAT_FRAMES) do
		local o = _G[name]
		for _, g in ipairs(LOOT_GROUPS) do
			if o and o ~= f and o.ContainsMessageGroup and o:ContainsMessageGroup(g) then missing = true end
		end
	end
	if not missing then
		ns.Say(("Your chat window \"%s\" is your loot window already: the damage meter can swap with it."):format(_G[f:GetName() .. "Tab"].Text:GetText() or ""))
		return false
	end
	for _, name in ipairs(CHAT_FRAMES) do
		local o = _G[name]
		if o and o ~= f and o.RemoveMessageGroup then
			for _, g in ipairs(LOOT_GROUPS) do o:RemoveMessageGroup(g) end
		end
	end
	for _, g in ipairs(LOOT_GROUPS) do
		if not f:ContainsMessageGroup(g) then f:AddMessageGroup(g) end
	end
	if not made and not f.isDocked then
		if ns.Enabled("chat") then M.Apply() end
		return true -- the player's own window, where they put it
	end
	local main = _G.ChatFrame1
	M.PlaceLootWindow(f, main:GetWidth(), main:GetHeight(), math.max(8, main:GetLeft() or 40), main:GetBottom() or 40)
	return true
end

-- The loot window (f, else the one there is) undocked at the bottom right, w x h, `inset` from the
-- right edge and `bottom` up (UIParent's units): the main chat's mirror. Layouts.lua sets it with a layout.
function M.PlaceLootWindow(f, w, h, inset, bottom)
	f = f or lootWindow()
	if not f or InCombatLockdown() then return false end
	if f.isDocked then FCF_UnDockFrame(f) end
	local k = UIParent:GetEffectiveScale() / f:GetEffectiveScale()
	f:ClearAllPoints()
	f:SetSize(w * k, h * k)
	f:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -inset * k, bottom * k)
	f:Show()
	FCF_SetTabPosition(f, 0)
	FCF_SavePositionAndDimensions(f)
	if ns.Enabled("chat") then M.Apply() end
	return true
end

-- Our options (Settings.lua): nil sets the default again; applied live.
M.Option = opt
function M.SetOption(k, v)
	PolestarUIDB[k] = v
	if not driver then return end
	for _, l in pairs(looks) do l.paint, l.alpha = nil, nil end -- the driver repaints the rest
	lines()
	touch()
	wake()
end

local COOL = 2.2 -- seconds it runs on after the mouse left: the game's scroll bar fade-out (2), its steppers dimmed meanwhile
local anyHot = false -- a shown window warm last pass
local held = false -- a glyph pressed since the mouse button went down
local active = false -- something eases, is warm or is pressed: the next frame is a full pass too

-- A button's press and dimming, then its glyph's or icon's fade (`warm`: the
-- side strip's, `c`: the others'); true while pressed.
local function paintButton(b, l, visible, warm, c)
	if l.glyph and visible then paintState(b, l) end
	local a = l.dim * (l.side and warm or c)
	if a ~= l.shown then
		l.shown = a
		l.mark:SetAlpha(a)
	end
	return visible and l.state == "PUSHED"
end

-- The driver's full pass: eases each window's warmth (the game's mouse-over
-- fade-in, read from its hasBeenFaded, or its edit box typed in), "Chat hides"
-- and the tabs' labels, follows the edit boxes' focus and the glyphs' states,
-- and shows the side strip's icons while a shown window is warm.
local function pass(elapsed)
	-- On (the default): calm at rest; off, always warm (Settings, "Fade chat when idle").
	local fading = PolestarUIDB.chatFade ~= false
	-- Chat hides: eased toward what the mode, the fight, the idle clock and
	-- last frame's warmth (`anyHot`) ask.
	local mode = opt("chatHides")
	local textOff = mode == "idle" and idle and not combat and not anyHot
	local chromeOff = not anyHot and (textOff or mode == "always" or combat and mode ~= "never")
	local snap = Theme.ReduceMotion()
	local cTo, tTo = chromeOff and 0 or 1, textOff and 0 or 1
	local c = snap and cTo or chromeOff and math.max(0, chrome - elapsed / HIDE_OUT) or math.min(1, chrome + elapsed / HIDE_IN)
	local t = snap and tTo or textOff and math.max(0, text - elapsed / HIDE_OUT) or math.min(1, text + elapsed / HIDE_IN)
	local moving = c ~= cTo or t ~= tTo
	chrome = c
	if t ~= text then
		text = t
		for _, w in ipairs(wins) do w.f:SetAlpha(w.f == covered and 0 or t) end
	end
	local hotNow = false
	local warmest, docked, dockTab = 0, 0, false
	for _, w in ipairs(wins) do
		local f, tab = w.f, w.tab
		w.open = f:IsShown()
		-- Nothing of a closed window can be hovered or typed in.
		w.live = w.open or f.isDocked or tab:IsShown()
		w.over = w.live and tab:IsMouseOver() and tab:IsVisible() or false
		if w.over and f.isDocked then dockTab = true end
	end
	for _, w in ipairs(wins) do
		local f, l, e = w.f, w.l, w.box
		-- Also over its tab (any docked tab, docked), its edit box or our
		-- social button: the game's fade-in waits for a still mouse, and
		-- leaves at the edit box.
		-- The edit box's state through ns.Clean: secret in dungeon fights (focused()).
		local hot = f.hasBeenFaded or w.over or (f.isDocked and dockTab)
			or (e and w.live and (focused(e) or (ns.Clean(e:IsVisible()) and ns.Clean(e:IsMouseOver()))))
			or (f == ChatFrame1 and social and social.hit:IsVisible() and social.hit:IsMouseOver())
			or (f == ChatFrame1 and copyButton and copyButton:IsVisible() and copyButton.Button:IsMouseOver())
		hot = hot and true or false
		if hot ~= l.hot then reveal(f, l, hot) end
		if hot and w.open then hotNow = true end
		local up = hot or not fading
		local k = up and math.min(1, l.warm + elapsed / FADE_IN) or math.max(0, l.warm - elapsed / FADE_OUT)
		if k ~= (up and 1 or 0) then moving = true end
		l.warm = k
		local floats = not f.isDocked and w.open
		if l.floats ~= floats then
			local was = l.floats
			l.floats = floats
			float(f, l) -- pulled off the dock, shown floating or docked: its own header
			-- A loot window docked, closed or floating again: the damage meter's swap follows it
			-- (a covered window docked would stay at alpha 0 until the meter's next event).
			if was ~= nil and ns.LootChatChanged and (f == covered or takesLoot(f)) then ns.LootChatChanged() end
		end
		if k ~= l.paint or c ~= l.chrome then
			l.paint, l.chrome = k, c
			paintWarm(l, k)
			if l.float and not f.isDocked then paintWarm(l.float, k) end
		end
		if w.open and k > warmest then warmest = k end
		if w.open and f.isDocked and k > docked then docked = k end
	end
	-- Cooled: the idle clock starts again.
	if anyHot and not hotNow then
		wake()
		stir = math.max(stir, COOL)
	end
	if anyHot ~= hotNow then touch() end
	anyHot = hotNow
	local dock = _G.GeneralDockManager
	local h = looks[dock]
	if h and (h.paint ~= docked or h.chrome ~= c) then
		h.paint, h.chrome = docked, c
		paintWarm(h, docked)
	end
	local pushed = false
	for _, o in ipairs(loose) do
		if paintButton(o.b, o.l, o.l.glyph and o.b:IsVisible(), warmest * c, c) then pushed = true end
	end
	-- Below the old rest (chatRest) the labels fade with the ground, to 0 at 0.
	local q = math.min(1, opt("chatRest") / OLD_REST)
	for _, w in ipairs(wins) do
		local f, wl, tab, l = w.f, w.l, w.tab, w.tl
		-- Its buttons whether they show or not: one pressed as it hid is upright when it is back.
		local visible = w.open and f:IsVisible()
		for _, o in ipairs(w.buttons) do
			if paintButton(o.b, o.l, visible, warmest * c, c) then pushed = true end
		end
		if w.bl and w.bl.focus ~= nil and w.bl.focus ~= focused(w.box) and w.box:IsVisible() then paintFocus(w.box, w.bl) end
		-- A hovered tab: the wash under its label. Label and
		-- underline faded by ours: legible at rest, full while warm (its
		-- window's warmth, the header's when docked) or hovered, under any
		-- fade above the tab (its parent's alpha).
		if l and w.live then
			if w.over ~= l.over then
				l.over = w.over
				l.hover:SetShown(w.over)
				paintTab(tab, l, selectedTab(tab))
			end
			local hl = f.isDocked and h or wl
			-- On the header: a docked tab's foot to the dock's, a floating
			-- one's to its own header's (the head's frame is its rect).
			local foot = f.isDocked and dock or wl.float and wl.float.sizer
			local bottom, base = tab:GetBottom(), foot and foot:GetBottom()
			local dy = bottom and base and math.floor((base - bottom) * 10 + 0.5) / 10 or 0
			if dy ~= l.dy then placeTab(tab, l, dy) end
			local rest = l.sel and TAB_FAINT + (TAB_REST[true] - TAB_FAINT) * q or TAB_REST[false] * q
			local k = w.over and 1 or hl and hl.paint or 0
			local a = (rest + (1 - rest) * k) * (tab:GetParent():GetEffectiveAlpha() or 1) * c * (f == covered and 0 or 1)
			if a ~= l.alpha then
				l.alpha = a
				tab.Text:SetAlpha(a)
				l.bar:SetAlpha(a)
				-- The conversation icon too (under the tab's own fade); the alert glow stays the game's.
				if tab.conversationIcon then tab.conversationIcon:SetAlpha((q + (1 - q) * k) * c) end
			end
		end
	end
	if social then
		social.alpha = warmest * c
		paintSocial(social.alpha)
	end
	if copyButton then
		copyButton:SetAlpha(warmest * c)
		local show = _G.ChatFrameMenuButton:IsVisible()
		if copyButton:IsShown() ~= show then copyButton:SetShown(show) end
	end
	held = pushed or held and IsMouseButtonDown("LeftButton")
	active = moving or hotNow or held
end

-- The mouse on a tab, a shown window's edit box, the social or the copy
-- button. No signal tells: read each frame (IsVisible only under the mouse).
local function hovered()
	for i = 1, #wins do
		local w = wins[i]
		if w.live and w.tab:IsMouseOver() and w.tab:IsVisible() then return true end
		if w.open and w.box and ns.Clean(w.box:IsMouseOver()) and ns.Clean(w.box:IsVisible()) then return true end
	end
	if social and social.hit:IsMouseOver() and social.hit:IsVisible() then return true end
	return copyButton and copyButton.Button:IsMouseOver() and copyButton:IsVisible() or false
end

-- At rest: whether something no signal tells changed since the last frame at
-- rest (`seen`; not `fresh`: full passes ran since, look once more).
local seen, fresh = { press = 0 }, false
local function changed()
	if hovered() then
		fresh = false
		return true
	end
	local s, new = seen, not fresh
	fresh = true
	-- "Fade chat when idle", which the settings write straight to the saved table.
	local v = PolestarUIDB.chatFade
	if v ~= s.fade then s.fade, new = v, true end
	-- A fade above the tabs (the whole interface's).
	v = (_G.GeneralDockManager or UIParent):GetEffectiveAlpha()
	if v ~= s.alpha then s.alpha, new = v, true end
	-- A press: the frame the button goes down or up and the next (a pressed glyph then keeps the pass on).
	v = IsMouseButtonDown("LeftButton")
	if v ~= s.down then s.down, s.press = v, 2 end
	if s.press > 0 then s.press, new = s.press - 1, true end
	-- The steppers' dimming, on a scroll bar the game shows (scrolled by keys, or before its first fade).
	for i = 1, #wins do
		local w = wins[i]
		if w.open and w.bar and w.bar:GetAlpha() > 0 then
			local back, forward = w.bar.Back:IsEnabled(), w.bar.Forward:IsEnabled()
			if back ~= w.back or forward ~= w.forward then w.back, w.forward, new = back, forward, true end
		end
	end
	-- The social button: its place (Edit Mode, another addon, moved the
	-- window), a Quick Join toast, and the friend count while it shows.
	if social then
		local q = _G.QuickJoinToastButton
		local x, y = social.f:GetRect()
		if x ~= s.x or y ~= s.y then s.x, s.y, new = x, y, true end
		if q.displayedToast ~= s.toast then s.toast, new = q.displayedToast, true end
		if (social.alpha or 0) > 0 and q.FriendCount then
			v = q.FriendCount:GetText()
			if v ~= s.count then s.count, new = v, true end
		end
	end
	return new
end

function M.Enable()
	driver = CreateFrame("Frame", nil, UIParent)
	-- New bubbles: no event says one opened, but only a message said aloud
	-- shows one, so the scan runs a few times a second for a second after one.
	local scan, listen = 0, 0
	for _, e in ipairs({ "CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER",
		"CHAT_MSG_MONSTER_SAY", "CHAT_MSG_MONSTER_YELL", "CHAT_MSG_MONSTER_PARTY" }) do
		Polestar.RegisterEvent(e, function() listen = 1 end)
	end
	for _, e in ipairs(NEW_LINES) do Polestar.RegisterEvent(e, newLine) end
	combat = ns.Clean(InCombatLockdown()) and true or false
	Polestar.RegisterEvent("PLAYER_REGEN_DISABLED", function() combat = true touch() end)
	Polestar.RegisterEvent("PLAYER_REGEN_ENABLED", function() combat = false touch() wake() end)
	wake()
	driver:SetScript("OnUpdate", function(_, elapsed)
		if listen > 0 then
			listen = listen - elapsed
			scan = scan + elapsed
			if scan >= 0.1 then
				scan = 0
				bubbles()
			end
		end
		if active or stir > 0 then
			fresh = false
			stir = stir - elapsed
		elseif #wins == 0 or not changed() then
			return
		end
		pass(elapsed)
	end)
	-- What tells the driver (windows, tabs and the strip's buttons shown or
	-- hidden: their eyes). The game's fade-in and out write hasBeenFaded; the
	-- dock lays its tabs, selects, docks and undocks through FCFDock_UpdateTabs.
	for _, name in ipairs({ "FCF_FadeInChatFrame", "FCF_FadeOutChatFrame", "FCFDock_UpdateTabs", "FCF_SetTabPosition" }) do
		if _G[name] then hooksecurefunc(name, touch) end
	end
	-- An edit box typed in, left, shown or hidden: the game's own signals (no script of ours on it).
	for _, e in ipairs({ "FocusGained", "FocusLost", "Show", "Hide" }) do
		EventRegistry:RegisterCallback("ChatFrame.OnEditBox" .. e, touch, M)
	end
	for _, e in ipairs({ "UI_SCALE_CHANGED", "DISPLAY_SIZE_CHANGED" }) do Polestar.RegisterEvent(e, touch) end
	hooksecurefunc(ns, "Switch", touch) -- our Social window on or off: the social button's click
	-- A new whisper window (a new frame the first time), a tab selected.
	if ChatFrameUtil and ChatFrameUtil.StartFlash then
		local function glyph(region, on)
			local b = region:GetParent()
			local l = looks[b]
			if l and l.glyph and region == b.Flash and ns.Enabled("chat") then
				region:SetVertexColor(0, 0, 0, 0) -- again: the game just wrote its alpha
				if on then l.glyph:SetVertexColor(Theme.Accent()) else l.glyph:SetVertexColor(Theme.Color("icon")) end
			end
		end
		hooksecurefunc(ChatFrameUtil, "StartFlash", function(region) glyph(region, true) end)
		hooksecurefunc(ChatFrameUtil, "StopFlash", function(region) glyph(region, false) end)
	end
	hooksecurefunc("FCF_OpenTemporaryWindow", function() if ns.Enabled("chat") then M.Apply() end end)
	-- A window minimised (its minimised frame made the first time).
	hooksecurefunc("FCF_MinimizeFrame", function(f)
		if not ns.Enabled("chat") then return end
		minimized(_G[f:GetName() .. "Minimized"])
		gather()
		touch()
	end)
	hooksecurefunc("FCFTab_UpdateColors", function(t, selected)
		local l = looks[t]
		if l and ns.Enabled("chat") then
			paintTab(t, l, selected and true or false)
			touch() -- the selected tab's rest is its own
		end
	end)
	-- The window moved to the other side of the screen: its button strip with it.
	hooksecurefunc("FCF_SetButtonSide", function(f)
		local l = looks[f]
		if l and ns.Enabled("chat") then place(f, l) end
	end)
	-- Each time one of the chat's menus is built, ours is laid on it as it opens.
	for _, tag in ipairs(MENUS) do
		Menu.ModifyMenu(tag, function(_, root) root:AddMenuAcquiredCallback(menuLook) end)
	end
	-- The tab menu's "Copy chat text", under the game's items.
	Menu.ModifyMenu("MENU_FCF_TAB", function(owner, root)
		local f = ns.Enabled("chat") and owner and _G["ChatFrame" .. owner:GetID()]
		if not f then return end
		root:CreateDivider()
		root:CreateButton("Copy chat text", function() M.Copy(f) end)
	end)
	Polestar.RegisterEvent("PLAYER_LOGOUT", save)
	Polestar.RegisterEvent("ADDON_LOADED", function(_, name)
		if name == "Blizzard_CombatLog" and ns.Enabled("chat") then strip() end
	end)
	Theme.OnChanged(function() if ns.Enabled("chat") then M.Apply() end end, true)
	M.Apply()
	replay()
end

ns.Module("chat", M)
