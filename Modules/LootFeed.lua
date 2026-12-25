-- Loot feed (docs/windows/lootfeed.md): what you loot, your money and your
-- skill-ups as rows sliding in at the bottom right, in the HUD's Frames look.
-- New: the game has no such feed (its LootAlertSystem toasts only special
-- loot, and stays the game's). It only listens: CHAT_MSG_LOOT, _MONEY and
-- _SKILL parsed with the client's own format strings, and PLAYER_MONEY while
-- the loot window is open (money at once). The chat lines stay; no chat
-- frame or filter is touched. Frames of ours on UIParent, nothing protected:
-- it works in combat. No polling: each row has its own timer, and animation
-- groups do the motion (none under Polestar's Reduce motion).

local ADDON, ns = ...
local Theme, W = Polestar.Theme, Polestar.Widgets
local H = ns.HUD

local KEY, NAME = "lootfeed", "PolestarUILootFeed"
-- noStock: no game counterpart, so its switch says on/off, not "the game's" (ns.Switch).
local M = { noun = "loot feed", noStock = true,
	help = "On: what you loot, your money and skill-ups slide in at the bottom right. Off: in chat only. Move it with Polestar's Move frames. Not in combat." }
local DEFAULTS = { items = true, minQuality = 0, money = true, skills = true, time = 5, max = 6, growDown = false, left = false }
local ROW_H, GAP, ICON, NAME_W, WIDTH = 30, 4, 20, 220, 300
local HOLD, MONEY_WINDOW = 1.5, 2 -- s every row stays after the mouse leaves; s the money paths are matched within
local BOOK = "Interface\\Icons\\INV_Misc_Book_09"
local WHITE = Theme.Media("white")

local holder, started
local rows, pool = {}, {} -- rows shown, oldest first; rows put back
local hovered = false

local function opt(k)
	local db = PolestarUIDB.lootfeed
	local v = db and db[k]
	if v == nil then return DEFAULTS[k] end
	return v
end

local function motion() return not Theme.ReduceMotion() end
local function hex(r, g, b) return ("%02x%02x%02x"):format(r * 255 + 0.5, g * 255 + 0.5, b * 255 + 0.5) end
local function colored(text, r, g, b) return "|cff" .. hex(Theme.Legible(r, g, b)) .. text .. "|r" end

---------------------------------------------------------------------------
-- Parsing: the client's own strings (every language), turned into anchored
-- patterns once; the multiple-count forms first, as the single ones match them.
---------------------------------------------------------------------------

local function pattern(fmt)
	if type(fmt) ~= "string" then return end
	local p = fmt:gsub("%%%d+%$", "%%") -- "%1$s" -> "%s": the captures are told apart by what they hold
	p = p:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")
	p = p:gsub("%%%%s", "(.+)"):gsub("%%%%d", "(%%d+)")
	return "^" .. p .. "$"
end

local lists
local function patterns()
	if lists then return lists end
	local function of(names, anchored)
		local out = {}
		for _, n in ipairs(names) do
			local p = pattern(rawget(_G, n))
			if p then out[#out + 1] = anchored and p or p:sub(2, -2) end
		end
		return out
	end
	lists = {
		loot = of({ "LOOT_ITEM_SELF_MULTIPLE", "LOOT_ITEM_SELF", "LOOT_ITEM_PUSHED_SELF_MULTIPLE", "LOOT_ITEM_PUSHED_SELF",
			"LOOT_ITEM_CREATED_SELF_MULTIPLE", "LOOT_ITEM_CREATED_SELF" }, true),
		money = of({ "YOU_LOOT_MONEY", "LOOT_MONEY_SPLIT" }, true),
		skill = of({ "SKILL_RANK_UP", "ERR_SKILL_UP_SI" }, true),
		coins = { pattern(rawget(_G, "GOLD_AMOUNT")), pattern(rawget(_G, "SILVER_AMOUNT")), pattern(rawget(_G, "COPPER_AMOUNT")) },
	}
	for i, p in pairs(lists.coins) do lists.coins[i] = p:sub(2, -2) end -- unanchored: one coin of a list
	return lists
end

-- The text and the number a line's two captures hold, whichever comes first.
local function split(a, b)
	if b and tonumber(a) and not tonumber(b) then return b, tonumber(a) end
	return a, tonumber(b)
end

local function match(list, msg)
	for _, p in ipairs(list) do
		local a, b = msg:match(p)
		if a then return split(a, b) end
	end
end

local function copperOf(text)
	local c, worth = 0, { 10000, 100, 1 }
	for i, p in pairs(patterns().coins) do
		local n = tonumber(text:match(p))
		if n then c = c + n * worth[i] end
	end
	return c
end

---------------------------------------------------------------------------
-- Rows
---------------------------------------------------------------------------

local function arm(row, t)
	if row.timer then row.timer:Cancel() end
	if row.data.sample then return end -- a sample stays until Move frames closes
	row.expires = GetTime() + t
	row.timer = not hovered and C_Timer.NewTimer(t, function() row.leave() end) or nil
end

local layout

local function release(row)
	if row.timer then row.timer:Cancel(); row.timer = nil end
	for _, g in ipairs(row.anims) do g:Stop() end
	-- Out of the list first: hiding a hovered row runs its OnLeave, which arms every row listed.
	for i, r in ipairs(rows) do
		if r == row then table.remove(rows, i) break end
	end
	row:Hide()
	pool[#pool + 1] = row
	if GameTooltip:GetOwner() == row then GameTooltip:Hide() end
	layout(true)
end

-- The two-translation trick: an instant offset, then its way back, so the
-- row ends where its anchor holds it (no snap when the group finishes).
local function glide(g, dx, dy, dur)
	local a = g:CreateAnimation("Translation")
	a:SetOffset(dx, dy); a:SetDuration(0)
	local b = g:CreateAnimation("Translation")
	b:SetOffset(-dx, -dy); b:SetDuration(dur); b:SetSmoothing("OUT")
	return a, b
end

local function paintRow(row)
	H.PaintGround(row.ground, H.GroundAlpha(H.FRAMES))
	local d = row.data
	if d.kind == "item" then
		local r, g, b = ns.QualityRGB(d.quality)
		row.Name:SetText(r and colored(d.name, r, g, b) or d.name)
		row.Count:SetText(d.count > 1 and ("x" .. d.count) or "")
	elseif d.kind == "money" then
		local c = H.COLORS.gold
		row.Name:SetText(colored("+ " .. ns.Coins(d.copper), c[1], c[2], c[3]))
		row.Count:SetText("")
	else
		row.Name:SetText(d.name)
		local cap = d.max and (" |cff" .. hex(Theme.Color("textMuted")) .. "/ " .. d.max .. "|r") or ""
		row.Count:SetText(d.rank .. cap)
	end
	row.Name:SetWidth(0)
	local nw = math.min(row.Name:GetStringWidth() or 0, NAME_W)
	row.Name:SetWidth(nw)
	local cw = row.Count:GetText() ~= "" and (row.Count:GetStringWidth() or 0) + 6 or 0
	row:SetWidth(math.ceil(8 + ICON + 8 + nw + cw + 10))
	ns.PaintItem(row.Well, { icon = d.icon, quality = d.kind == "item" and d.quality or nil })
end

local function makeRow()
	local row = CreateFrame("Frame", nil, holder)
	row:SetHeight(ROW_H)
	row.ground = H.Ground(row)
	row.ground.look = H.FRAMES
	row.Well = ns.ItemWell(row, ICON)
	row.Well:SetPoint("LEFT", row, "LEFT", 8, 0)
	row.Name = H.Text(row, "body")
	row.Name:SetPoint("LEFT", row.Well, "RIGHT", 8, 0)
	row.Count = H.Text(row, "body")
	row.Count:SetPoint("LEFT", row.Name, "RIGHT", 6, 0)
	-- Hover shows the item; clicks fall through to the world.
	row:EnableMouse(true)
	row:SetMouseClickEnabled(false)
	row:SetScript("OnEnter", function(self)
		hovered = true
		for _, r in ipairs(rows) do
			if r.timer then r.timer:Cancel(); r.timer = nil end
		end
		if self.data.link then
			GameTooltip:SetOwner(self, "ANCHOR_LEFT")
			GameTooltip:SetHyperlink(self.data.link)
			GameTooltip:Show()
		end
	end)
	row:SetScript("OnLeave", function(self)
		hovered = false
		if GameTooltip:GetOwner() == self then GameTooltip:Hide() end
		local now = GetTime()
		for _, r in ipairs(rows) do arm(r, math.max((r.expires or now) - now, HOLD)) end
	end)
	-- The light sweep: a soft band crossing the row, clipped to it.
	local clip = CreateFrame("Frame", nil, row)
	clip:SetAllPoints(row)
	clip:SetClipsChildren(true)
	row.SweepClip = clip
	-- A merge: the row's ground brightens for a moment (no scaling: it would poke past the feed's edge).
	row.Glint = clip:CreateTexture(nil, "OVERLAY")
	row.Glint:SetTexture(WHITE)
	row.Glint:SetBlendMode("ADD")
	row.Glint:SetAllPoints(clip)
	row.Glint:SetAlpha(0)
	row.Sweep = CreateFrame("Frame", nil, clip)
	row.Sweep:SetSize(48, ROW_H)
	row.Sweep:SetPoint("RIGHT", clip, "LEFT")
	row.Sweep:SetAlpha(0)
	for i, side in ipairs({ "LEFT", "RIGHT" }) do
		local t = row.Sweep:CreateTexture(nil, "OVERLAY")
		t:SetTexture(WHITE)
		t:SetBlendMode("ADD")
		t:SetPoint("TOP"); t:SetPoint("BOTTOM"); t:SetPoint(side)
		t:SetWidth(24)
		row.Sweep[i] = t
	end
	-- The epic burst: a glow spreading from the icon, the well flashing.
	row.Burst = row:CreateTexture(nil, "OVERLAY")
	row.Burst:SetTexture(Theme.Media("glow"))
	row.Burst:SetBlendMode("ADD")
	row.Burst:SetSize(ICON * 2, ICON * 2)
	row.Burst:SetPoint("CENTER", row.Well)
	row.Burst:SetAlpha(0)
	row.Flash = row.Well:CreateTexture(nil, "OVERLAY")
	row.Flash:SetTexture(WHITE)
	row.Flash:SetBlendMode("ADD")
	row.Flash:SetAllPoints(row.Well)
	row.Flash:SetAlpha(0)

	local g = row:CreateAnimationGroup() -- in: fade and glide from the side
	local fade = g:CreateAnimation("Alpha"); fade:SetFromAlpha(0); fade:SetToAlpha(1); fade:SetDuration(0.25)
	row.slideA, row.slideB = glide(g, 48, 0, 0.3)
	row.In = g
	g = row:CreateAnimationGroup() -- out: fade while drifting outward
	g:SetToFinalAlpha(true)
	fade = g:CreateAnimation("Alpha"); fade:SetFromAlpha(1); fade:SetToAlpha(0); fade:SetDuration(0.3)
	row.drift = g:CreateAnimation("Translation"); row.drift:SetDuration(0.3)
	g:SetScript("OnFinished", function() release(row) end)
	row.Out = g
	g = row:CreateAnimationGroup() -- a merge: the ground brightens, inside the row's box
	local up = g:CreateAnimation("Alpha"); up:SetTarget(row.Glint); up:SetFromAlpha(0.16); up:SetToAlpha(0); up:SetDuration(0.25)
	row.Bump = g
	-- A merge: the count fades up from dim. No Scale animation: on a font string the
	-- client left the glyphs stuck enlarged and pixelated after quick merges.
	g = row.Count:CreateAnimationGroup()
	local swell = g:CreateAnimation("Alpha"); swell:SetFromAlpha(0.25); swell:SetToAlpha(1); swell:SetDuration(0.3); swell:SetSmoothing("OUT")
	row.Swell = g
	g = row.Sweep:CreateAnimationGroup()
	local on = g:CreateAnimation("Alpha"); on:SetFromAlpha(1); on:SetToAlpha(1); on:SetDuration(0.5)
	row.sweepMove = g:CreateAnimation("Translation"); row.sweepMove:SetDuration(0.5); row.sweepMove:SetSmoothing("IN_OUT")
	g:SetScript("OnFinished", function() row.Sweep:SetAlpha(0) end)
	row.SweepAnim = g
	g = row:CreateAnimationGroup() -- the epic burst
	local grow = g:CreateAnimation("Scale"); grow:SetTarget(row.Burst); grow:SetScaleFrom(0.5, 0.5); grow:SetScaleTo(2.5, 2.5); grow:SetDuration(0.7); grow:SetSmoothing("OUT")
	local glow = g:CreateAnimation("Alpha"); glow:SetTarget(row.Burst); glow:SetFromAlpha(0.9); glow:SetToAlpha(0); glow:SetDuration(0.7)
	local flash = g:CreateAnimation("Alpha"); flash:SetTarget(row.Flash); flash:SetFromAlpha(0.7); flash:SetToAlpha(0); flash:SetDuration(0.5)
	row.BurstAnim = g
	g = row:CreateAnimationGroup() -- moved along the stack: glide to the new place
	row.moveA, row.moveB = glide(g, 0, 0, 0.2)
	row.Move = g
	row.anims = { row.In, row.Out, row.Bump, row.Swell, row.SweepAnim, row.BurstAnim, row.Move }

	function row.leave()
		row.timer = nil
		if not motion() then return release(row) end
		row.drift:SetOffset(opt("left") and -24 or 24, 0)
		row.Out:Play()
	end
	return row
end

local function sweep(row)
	if not motion() then return end
	local r, g, b = 1, 1, 1
	if row.data.kind == "item" and ns.QualityRGB(row.data.quality) then r, g, b = ns.QualityRGB(row.data.quality) end
	W.Gradient(row.Sweep[1], r, g, b, 0, r, g, b, 0.35)
	W.Gradient(row.Sweep[2], r, g, b, 0.35, r, g, b, 0)
	row.sweepMove:SetOffset((row:GetWidth() or WIDTH) + 48, 0)
	row.Sweep:SetAlpha(1)
	row.SweepAnim:Stop()
	row.SweepAnim:Play()
end

-- Rows stacked from the holder's corner: newest at the bottom (or the top
-- growing down), on the right (or the left). `glideOthers`: rows that moved
-- glide to their new place.
function layout(glideOthers)
	local n, down, left = #rows, opt("growDown"), opt("left")
	local v, hz = down and "TOP" or "BOTTOM", left and "LEFT" or "RIGHT"
	for i, row in ipairs(rows) do
		local y = (n - i) * (ROW_H + GAP) * (down and -1 or 1)
		if glideOthers and row.y and row.y ~= y and motion() and not row.Out:IsPlaying() then
			row.moveA:SetOffset(0, row.y - y); row.moveB:SetOffset(0, y - row.y)
			row.Move:Stop(); row.Move:Play()
		end
		row.y = y
		row:ClearAllPoints()
		row:SetPoint(v .. hz, holder, v .. hz, 0, y)
	end
	holder:SetShown(n > 0)
end

local function find(key)
	for _, row in ipairs(rows) do
		if row.data.key == key and not row.Out:IsPlaying() then return row end
	end
end

-- One loot: merged into its live row, else a new row at the end of the stack.
local function add(d)
	if not holder then return end
	local row = find(d.key)
	if row then
		local o = row.data
		if d.kind == "item" then o.count = o.count + d.count
		elseif d.kind == "money" then o.copper = o.copper + d.copper
		else o.rank, o.max = d.rank, d.max or o.max end
		paintRow(row)
		arm(row, opt("time"))
		if motion() then row.Bump:Play(); row.Swell:Play(); sweep(row) end
		return
	end
	while #rows >= opt("max") do release(rows[1]) end
	row = table.remove(pool) or makeRow()
	row.data, row.y = d, nil
	row:SetScale(1)
	row:SetAlpha(1)
	paintRow(row)
	rows[#rows + 1] = row
	layout(true)
	row:Show()
	arm(row, opt("time"))
	if motion() and not d.sample then
		local dx = opt("left") and -48 or 48
		row.slideA:SetOffset(dx, 0); row.slideB:SetOffset(-dx, 0)
		row.In:Play()
		sweep(row)
		if d.kind == "item" and (d.quality or 0) >= 4 then
			local r, g, b = ns.QualityRGB(d.quality)
			row.Burst:SetVertexColor(r or 1, g or 1, b or 1)
			row.Flash:SetVertexColor(r or 1, g or 1, b or 1)
			row.BurstAnim:Play()
		end
	end
end

local function clear()
	while rows[1] do release(rows[1]) end
end

-- While Move frames is open: a few rows at the feed's size and place, still
-- (no timer, no animation), so the player sees what the box places.
local SAMPLES = {
	{ kind = "item", name = "Gutgore Ripper", count = 1, quality = 4, icon = "Interface\\Icons\\INV_Weapon_ShortBlade_18" },
	{ kind = "item", name = "Linen Cloth", count = 4, quality = 1, icon = "Interface\\Icons\\INV_Fabric_Linen_01" },
	{ kind = "money", copper = 12345, icon = "Interface\\Icons\\INV_Misc_Coin_01" },
	{ kind = "skill", name = "Mining", rank = 151, max = 225, icon = "Interface\\Icons\\Trade_Mining" },
}
local function samples(on)
	for i = #rows, 1, -1 do
		if rows[i].data.sample then release(rows[i]) end
	end
	if not (on and ns.Enabled(KEY)) then return end
	for i, d in ipairs(SAMPLES) do
		local c = { sample = true, key = "sample:" .. i }
		for k, v in pairs(d) do c[k] = v end
		add(c)
	end
end

---------------------------------------------------------------------------
-- Sources
---------------------------------------------------------------------------

local function onLoot(msg)
	if not opt("items") then return end
	local link, count = match(patterns().loot, msg)
	if not (link and link:find("|H", 1, true)) then return end
	local id = link:match("item:(%d+)")
	local name = link:match("|h%[(.-)%]|h") or link
	local quality, icon
	local info = C_Item and C_Item.GetItemInfo and { C_Item.GetItemInfo(link) }
	if info and info[1] then quality, icon = info[3], info[10] end
	if not icon and C_Item and C_Item.GetItemInfoInstant then icon = select(5, C_Item.GetItemInfoInstant(link)) end
	if not quality then
		quality = tonumber(link:match("|cnIQ(%d)"))
		local c = not quality and link:match("|cff(%x%x%x%x%x%x)")
		for q, t in pairs(c and ITEM_QUALITY_COLORS or {}) do
			if t.r and hex(t.r, t.g, t.b) == c:lower() then quality = q end
		end
	end
	if quality and quality < opt("minQuality") then return end
	add({ kind = "item", key = (id or "") .. ":" .. name, link = link, name = name, count = count or 1, quality = quality, icon = icon })
end

-- Money: at once from PLAYER_MONEY while the loot window is open (or just
-- closed), and from the chat line; each path takes off what the other has
-- already shown, so no copper counts twice.
local money = { last = nil, open = false, closed = -math.huge, byMoney = 0, byChat = 0, at = 0 }
local function looting() return money.open or GetTime() - money.closed <= MONEY_WINDOW end
local function fresh()
	if GetTime() - money.at > MONEY_WINDOW then money.byMoney, money.byChat = 0, 0 end
	money.at = GetTime()
end

local function showMoney(c)
	if c > 0 and opt("money") then add({ kind = "money", key = "money", copper = c, icon = C_CurrencyInfo and C_CurrencyInfo.GetCoinIcon and C_CurrencyInfo.GetCoinIcon(c) }) end
end

local function onMoneyLine(msg)
	local text = match(patterns().money, msg)
	if not text then return end
	local c = copperOf(text)
	fresh()
	local seen = math.min(c, money.byMoney)
	money.byMoney, c = money.byMoney - seen, c - seen
	if looting() then money.byChat = money.byChat + c end
	showMoney(c)
end

local function onPlayerMoney()
	local now = ns.Clean(GetMoney())
	if not now then return end
	local gain = money.last and now - money.last or 0
	money.last = now
	if gain <= 0 or not looting() then return end
	fresh()
	local seen = math.min(gain, money.byChat)
	money.byChat, gain = money.byChat - seen, gain - seen
	money.byMoney = money.byMoney + gain
	showMoney(gain)
end

-- A skill's icon: the worn weapon of that kind, the shield for Defense, the
-- profession's spell, else a book.
local function skillIcon(name)
	if name == (rawget(_G, "DEFENSE") or "Defense") then
		local t = GetInventoryItemTexture("player", 17)
		if t then return t end
	end
	local near
	for _, slot in ipairs({ 16, 17, 18 }) do
		local link = GetInventoryItemLink("player", slot)
		local sub, icon
		if link and C_Item.GetItemInfoInstant then _, _, sub, _, icon = C_Item.GetItemInfoInstant(link) end
		if sub == name then return icon end
		if sub and not near and sub:find(name, 1, true) then near = icon end
	end
	if near then return near end
	return C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(name) or BOOK
end

local function skillCap(name)
	if not (C_SkillInfo and C_SkillInfo.GetNumSkillLines) then return end
	for i = 1, ns.Num(C_SkillInfo.GetNumSkillLines()) do
		local d = C_SkillInfo.GetSkillLineInfo(i)
		if d and ns.Clean(d.name) == name then return ns.Clean(d.maxRank) end
	end
end

local function onSkill(msg)
	if not opt("skills") then return end
	local name, rank = match(patterns().skill, msg)
	if not (name and rank) then return end
	local max = skillCap(name)
	add({ kind = "skill", key = "skill:" .. name, name = name, rank = rank, max = max and max > 0 and max or nil, icon = skillIcon(name) })
end

local HANDLERS = { CHAT_MSG_LOOT = onLoot, CHAT_MSG_MONEY = onMoneyLine, CHAT_MSG_SKILL = onSkill }
local function onEvent(_, event, msg)
	if event == "PLAYER_MONEY" then return onPlayerMoney() end
	if event == "LOOT_OPENED" then money.open, money.last = true, ns.Clean(GetMoney()) return end
	if event == "LOOT_CLOSED" then money.open, money.closed = false, GetTime() return end
	-- Chat text can come secret (CHAT_MSG_SKILL in chat lockdown): skipped.
	if type(msg) ~= "string" or (issecretvalue and issecretvalue(msg)) then return end
	HANDLERS[event](msg)
end
local EVENTS = { "CHAT_MSG_LOOT", "CHAT_MSG_MONEY", "CHAT_MSG_SKILL", "PLAYER_MONEY", "LOOT_OPENED", "LOOT_CLOSED" }

---------------------------------------------------------------------------
-- Place: per Edit Mode layout (ns.Place, Movers.lua), by default off
-- UIParent's bottom right; moved with Move frames (/pui move), scaled in our
-- settings (Layout tab).
---------------------------------------------------------------------------

local function size()
	holder:SetSize(WIDTH, opt("max") * (ROW_H + GAP) - GAP)
end

function M.Apply()
	if not started then return end
	local on = ns.Enabled(KEY)
	for _, e in ipairs(EVENTS) do
		if on then holder:RegisterEvent(e) else holder:UnregisterEvent(e) end
	end
	money.last = nil
	size()
	clear()
	if ns.Moving() then samples(true) end
end

function M.Enable()
	started = true
	holder = CreateFrame("Frame", NAME, UIParent)
	holder:SetFrameStrata("MEDIUM")
	holder:Hide()
	holder:SetScript("OnEvent", onEvent)
	ns.Place(NAME, holder, { label = "Loot feed", scaled = true, page = KEY, fixedSize = true,
		size = function() return WIDTH * ns.PlaceScale(NAME), (opt("max") * (ROW_H + GAP) - GAP) * ns.PlaceScale(NAME) end,
		enabled = function() return ns.Enabled(KEY) end,
		anchor = function() return "BOTTOMRIGHT", "BOTTOMRIGHT" end,
		default = function() return "BOTTOMRIGHT", "BOTTOMRIGHT", -40, 200 end })
	Theme.OnChanged(function()
		for _, row in ipairs(rows) do paintRow(row) end
	end, true)
	ns.OnMoveMode(samples)
	M.Apply()
end

-- Our options (Settings.lua): nil sets the default again; applied live.
M.Option = opt
function M.SetOption(k, v)
	PolestarUIDB.lootfeed = PolestarUIDB.lootfeed or {}
	PolestarUIDB.lootfeed[k] = v
	if not started then return end
	size()
	while #rows > opt("max") do release(rows[1]) end
	layout()
end

ns.Module(KEY, M)
