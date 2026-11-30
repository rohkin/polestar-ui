-- Tooltips (docs/DESIGN.md, "Tooltips"): the game's own tooltips in
-- Polestar's look, restyled in place, never replaced, so every addon that
-- adds lines to them (AddLine, TooltipDataProcessor) still does. Their text
-- is the game's; only the art changes (docs/CLIENT.md, rule 15): the stock
-- border's pieces faded out with SetAlpha, a ground and hairline of ours
-- under them on the tooltip's NineSlice (so they hide with it on an embedded
-- tooltip), the health bar flat on a shade track, the comparison's
-- "Equipped" plate on our ground, and the tooltip fonts in Polestar's face at
-- the game's sizes. No key is written on a stock frame:
-- what is ours is kept in a weak table by tooltip. Switched off, all of it
-- is the game's again at once.

local ADDON, ns = ...
local Theme = Polestar.Theme
local H = ns.HUD

local NAMES = { "GameTooltip", "ItemRefTooltip", "ShoppingTooltip1", "ShoppingTooltip2", "ItemRefShoppingTooltip1",
	"ItemRefShoppingTooltip2", "EmbeddedItemTooltip", "GameNoHeaderTooltip", "GameSmallHeaderTooltip" }
-- The tooltip font objects, each in the weight of a Polestar role.
local FONTS = { GameTooltipHeaderText = "heading", GameTooltipText = "body", GameTooltipTextSmall = "small" }
local BAR = "Interface\\TargetingFrame\\UI-TargetingFrame-BarFill" -- the health bar's stock fill (GameTooltip.xml)

local looks = setmetatable({}, { __mode = "k" }) -- tooltip or plate -> { fill, edges, track | art, color }
local stockFonts = {}
local M = { noun = "tooltips" }

-- A style reset (SharedTooltip_SetBackdropStyle, every hide) can lay a new
-- layout's pieces: faded again.
local function fade(tip, a) ns.FadeNine(tip.NineSlice, a) end

-- Our ground (fill) and the four hairlines round `rel`, on frame `f`.
local function ground(f, rel)
	local l = { fill = f:CreateTexture(nil, "BACKGROUND", nil, -8) }
	l.fill:SetTexture(Theme.Media("white"))
	l.fill:SetAllPoints(rel)
	l.edges = ns.Hairlines(f, rel)
	return l
end

local function look(tip)
	local l = looks[tip]
	if l then return l end
	l = ground(tip.NineSlice, tip)
	local bar = tip.StatusBar
	if bar then
		l.track = bar:CreateTexture(nil, "BACKGROUND")
		l.track:SetTexture(Theme.Media("white"))
		l.track:SetAllPoints(bar)
	end
	looks[tip] = l
	return l
end

-- The ground: the scheme's bg where white text still reads on it (7:1), else
-- the fixed dark Theme.TIP_GROUND (a light look's tooltip stays dark; the
-- game's lines and Theme.TipColor assume it). Solid; follows the scheme live.
local WHITE = { 1, 1, 1 }
local function groundRGB()
	local c = { Theme.Color("bg") }
	if Theme.Contrast(WHITE, c) >= 7 then return c[1], c[2], c[3] end
	return Theme.TIP_GROUND[1], Theme.TIP_GROUND[2], Theme.TIP_GROUND[3]
end

local function paintGround(l, on)
	local r, g, b = groundRGB()
	l.fill:SetVertexColor(r, g, b, 1)
	l.fill:SetShown(on)
	H.PaintEdge(l.edges, on, H.FRAMES) -- the HUD Frames look's edge
end

-- The comparison's "Equipped" plate (ShoppingTooltipTemplate's CompareHeader,
-- GameTooltip.xml): its atlas (the plate's first region) faded, our ground
-- and hairline under its label, the label in text. The game sets the label's
-- text and the plate's width on each comparison, never this art or colour.
local function plate(tip, on)
	local h = rawget(tip, "CompareHeader") -- only the comparison tooltips have one
	if not h then return end
	local l = looks[h]
	if not l then
		local art = h:GetRegions()
		l = ground(h, h)
		l.art, l.color = art, { h.Label:GetTextColor() }
		looks[h] = l
	end
	l.art:SetAlpha(on and 0 or 1)
	paintGround(l, on)
	if on then h.Label:SetTextColor(Theme.Color("text")) else h.Label:SetTextColor(unpack(l.color)) end
end

local function paint(tip, on)
	local l = look(tip)
	fade(tip, on and 0 or 1)
	paintGround(l, on)
	if l.track then
		-- The fill's colour stays the game's (health, HealthBar_OnValueChanged).
		tip.StatusBar:SetStatusBarTexture(on and Theme.Media("white") or BAR)
		local r, g, b = Theme.Color("shade")
		l.track:SetVertexColor(r, g, b, 0.6)
		l.track:SetShown(on)
	end
	plate(tip, on)
end

-- A tooltip of our own (GameTooltipTemplate; Addons/Questie.lua's) in the same look, as the named ones.
local extra = {}
function M.Add(tip)
	extra[#extra + 1] = tip
	paint(tip, ns.Enabled("tooltips"))
end

function M.Apply()
	local on = ns.Enabled("tooltips")
	for _, name in ipairs(NAMES) do
		local tip = _G[name]
		if tip then paint(tip, on) end
	end
	for _, tip in ipairs(extra) do paint(tip, on) end
	for name, role in pairs(FONTS) do
		local f = _G[name]
		if f then
			stockFonts[name] = stockFonts[name] or { f:GetFont() }
			local s = stockFonts[name]
			Theme.SetFace(f, on and (Theme.FontSpec(role)) or s[1], s[2], s[3] or "")
		end
	end
end

-- Unit lines in the game's colours: the guild as <Guild> in guild chat green,
-- Horde/Alliance in the faction's colour, and on the level line the level by
-- difficulty (TargetFrame's CheckLevel; "??" red), a player's class in its
-- class colour, Elite gold, Rare silver, Boss red. The names keep the game's
-- colour, but a recent ally's, light blue. Only clean text is read (rule 3); a secret line is left as it is.
local function hex(c, text) return ("|cff%02x%02x%02x%s|r"):format(c.r * 255 + 0.5, c.g * 255 + 0.5, c.b * 255 + 0.5, text) end
local GOLD, SILVER = { r = 1, g = 0.82, b = 0 }, { r = 0.75, g = 0.75, b = 0.78 }
local RED = { r = 1, g = 0.1, b = 0.1 } -- QuestDifficultyColors.impossible
-- shortcut: placeholder blue, swap for the in-game overhead colour once captured
local ALLY = FRIENDS_BNET_NAME_COLOR or { r = 0.510, g = 0.773, b = 1.0 }
local Allies = C_RecentAllies

-- A recent ally (C_RecentAllies answers only while its system is up and its data loaded).
local function recentAlly(unit)
	if not (Allies and Allies.IsSystemEnabled and Allies.IsSystemEnabled() and Allies.IsRecentAllyDataReady()) then return false end
	local guid = ns.Clean(UnitGUID(unit))
	return guid and ns.Clean(Allies.IsRecentAllyByGUID(guid)) or false
end

-- The first `word` in `text` (plain, a whole word) in colour `c`; text unchanged when absent.
local function tint(text, word, c)
	if not word or word == "" or not c then return text end
	local s = (" " .. text .. " "):find(" " .. word .. " ", 1, true)
	if not s then return text end
	return text:sub(1, s - 1) .. hex(c, word) .. text:sub(s + #word)
end

local function unitLines(tip)
	if not ns.Enabled("tooltips") or tip:IsForbidden() then return end
	local name, unit = tip:GetName(), ns.Clean(select(2, tip:GetUnit()))
	if not (name and unit) then return end
	local player = ns.Clean(UnitIsPlayer(unit))
	if player and recentAlly(unit) then
		local fs = _G[name .. "TextLeft1"]
		if fs then fs:SetTextColor(ALLY.r, ALLY.g, ALLY.b) end
	end
	local guild = player and ns.Clean((GetGuildInfo(unit)))
	local side, faction = UnitFactionGroup(unit)
	side, faction = ns.Clean(side), ns.Clean(faction)
	local fc = PLAYER_FACTION_COLORS and PLAYER_FACTION_COLORS[side == "Horde" and 0 or side == "Alliance" and 1 or -1]
	local level = ns.Clean(UnitEffectiveLevel(unit))
	local lv = level and (level > 0 and tostring(level) or "??")
	local lc = level and level <= 0 and RED
	if level and level > 0 and C_PlayerInfo and C_PlayerInfo.GetContentDifficultyCreatureForPlayer then
		local d = ns.Clean(C_PlayerInfo.GetContentDifficultyCreatureForPlayer(unit))
		lc = d and GetDifficultyColor(d)
	end
	local class, token = UnitClass(unit)
	local cc = player and ns.Clean(token) and RAID_CLASS_COLORS and RAID_CLASS_COLORS[token]
	class = ns.Clean(class)
	local kind = ns.Clean(UnitClassification(unit))
	local levelDone
	for i = 2, tip:NumLines() do
		local fs = _G[name .. "TextLeft" .. i]
		local text = fs and ns.Clean(fs:GetText())
		if text then
			if guild and text:find(guild, 1, true) == 1 then
				local c = ChatTypeInfo and ChatTypeInfo.GUILD
				fs:SetText("<" .. text .. ">")
				fs:SetTextColor(c and c.r or 0.25, c and c.g or 1, c and c.b or 0.25)
				guild = nil
			elseif fc and text == faction then
				fs:SetTextColor(fc.r, fc.g, fc.b)
			else
				local t = text
				if lv and not levelDone and (" " .. text .. " "):find(" " .. lv .. " ", 1, true) then
					t = tint(t, lv, lc)
					if kind == "elite" or kind == "rareelite" then t = tint(t, ELITE, GOLD) end
					if kind == "rare" or kind == "rareelite" then t = tint(t, ITEM_QUALITY3_DESC, SILVER) end
					if kind == "worldboss" then t = tint(t, BOSS, RED) end
					levelDone = true
				end
				-- The class: on the level line, or (Forever) a line of its own after it.
				if cc then
					local c = tint(t, class, cc)
					if c ~= t then t, cc = c, nil end
				end
				if t ~= text then fs:SetText(t) end
			end
		end
	end
end

function M.Enable()
	if TooltipDataProcessor and Enum.TooltipDataType then
		TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, unitLines)
	end
	-- The allies' data is asked for once; it may need a request out of combat (RECENT_ALLIES_DATA_READY says when it is in).
	if Allies and Allies.TryRequestRecentAlliesData and Allies.IsSystemEnabled and Allies.IsSystemEnabled()
		and not Allies.IsRecentAllyDataReady() and not InCombatLockdown() then
		Allies.TryRequestRecentAlliesData()
	end
	hooksecurefunc("SharedTooltip_SetBackdropStyle", function(tip)
		if looks[tip] and ns.Enabled("tooltips") then fade(tip, 0) end
	end)
	Theme.OnChanged(function() if ns.Enabled("tooltips") then M.Apply() end end)
	M.Apply()
end

ns.Module("tooltips", M)
