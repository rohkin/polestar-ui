--@ title: Target and focus auras: the client's aura container of ours, the game's veiled
--@ roots: PolestarUITargetFrame, PolestarUIFocusFrame
--@ stubs: stub_auras.lua
-- Under our target and focus frames, the client's own aura container (CustomAuraContainerTemplate, made for addons) with square aura icons of ours in a 1px hairline, the game's own aura container faded (rule 16's exception: SetAlpha on that container alone, out of combat). A hostile creature: debuffs first, the player's own first and large, another player's left out (the game's filter) unless the game shows it on every nameplate, then its buffs; a debuff's hairline in its dispel type's colour. A friend: buffs first. The time is the game's countdown in the number face, the stacks outlined. The client fills every button itself, so it keeps working while auras are secret (combat, an encounter, a keystone, a PvP match): the veil holds in combat.
local T, F = PolestarUITargetFrame, PolestarUIFocusFrame
local TA, FA = PolestarUITargetFrameAuras, PolestarUIFocusFrameAuras
-- The shown icons under one of our frames, line by line, left to right.
local function row(f)
	local out = {}
	for _, c in ipairs({ f:GetChildren() }) do
		for _, b in ipairs({ c:GetChildren() }) do
			if b.psAura and b:IsShown() and c:IsShown() then out[#out + 1] = b end
		end
	end
	table.sort(out, function(a, b)
		local p, q = a.points[1], b.points[1]
		if p.y ~= q.y then return p.y > q.y end
		return p.x < q.x
	end)
	return out
end
local function order(f)
	local s = {}
	for i, b in ipairs(row(f)) do s[i] = b.psAura.id end
	return table.concat(s, ",")
end
-- The hairline shown on top: the dispel set the client colours (a debuff), else the HUD's edge under it.
local function edge(b)
	local d = b.psPieces.dispel[1][1]
	if d:IsShown() then return d:GetVertexColor() end
	for _, r in ipairs({ b:GetRegions() }) do
		local layer, sub = r:GetDrawLayer()
		if layer == "BORDER" and sub == 7 and r:IsShown() and tostring(r:GetTexture()):find("white", 1, true) then return r:GetVertexColor() end
	end
end
local function stockAuras(f) return f.TargetFrameContent.TargetFrameContentContextual.Auras end
local function hostileFilter(c) local g = c.psAuras.groups return g.debuffs.filters ~= nil and g.debuffsShown.enabled end
stub.units.target = { name = "Kurzen", level = 25, health = 12400, max = 20000, power = 900, powerMax = 1200, reaction = 2, auras = {
	{ id = 2, harmful = true, fromPlayer = true, time = 30 }, { id = 3, harmful = true, dispel = "Poison", time = 90 },
	{ id = 1, harmful = true, mine = true, dispel = "Magic", time = 12, count = 3 }, { id = 4 }, { id = 5, harmful = true, mine = true, time = 5 },
	{ id = 6, harmful = true, fromPlayer = true, showAll = true, time = 40 },
} }
stub.units.focus = { name = "Paxton", level = 26, class = "PRIEST", player = true, health = 2000, max = 2000, power = 3000, powerMax = 4000, reaction = 5, auras = {
	{ id = 13, harmful = true, dispel = "Curse", time = 20 }, { id = 12 }, { id = 11, mine = true, time = 1800 },
} }
stub.fire("PLAYER_TARGET_CHANGED")
stub.fire("PLAYER_FOCUS_CHANGED")
stub.unitWatch()
stub.advance(0.2)
-- Ours: the client's container, one per frame, for its unit, hung under our frame, its line our frame's width.
assert(TA and TA.template == "CustomAuraContainerTemplate" and TA.psAuras.unit == "target" and FA.psAuras.unit == "focus", "not the client's aura container")
assert(TA:GetParent() == T and select(2, TA:GetPoint(1)) == T and TA.psAuras.maxLine == T:GetWidth(), "the container does not hang under our frame at its width")
-- The veil: the game's container faded, still shown, nothing else of it touched (the stub's guard).
assert(stockAuras(TargetFrame):GetAlpha() == 0 and stockAuras(FocusFrame):GetAlpha() == 0 and stockAuras(TargetFrame):IsShown(), "the game's auras are not veiled")
-- Faded, the game's buttons still took the mouse (its aura tooltip beside ours): the container is switched off too.
assert(not stockAuras(TargetFrame):IsEnabled() and not stockAuras(FocusFrame):IsEnabled(), "the game's aura buttons still take the mouse")
-- A hostile creature: the player's debuffs first, then the creature's own (another player's left out, but for the one
-- the game shows on every nameplate), then buffs.
assert(hostileFilter(TA) and not hostileFilter(FA), "the hostile filter: on for a hostile creature, off for a friendly player")
assert(order(T) == "1,5,3,6,4", "the target's row: " .. order(T))
-- A friend: buffs first (the player's own first), then debuffs.
assert(order(F) == "11,12,13", "the focus's row: " .. order(F))
local t = row(T)
assert(t[1]:GetWidth() == 26 and t[3]:GetWidth() == 22, "the player's own auras are not the large ones")
local info = AuraUtil.GetDebuffDisplayInfoTable()
local r, g, b = edge(t[1])
assert(r == info.Magic.color.r and b == info.Magic.color.b, "a magic debuff's hairline")
r, g, b = edge(t[2])
assert(r == info.None.color.r and g == info.None.color.g, "a plain debuff's hairline")
local br, bg, bb = Polestar.Theme.Color("border")
r, g, b = edge(t[5])
assert(r == br and g == bg and b == bb, "a buff's hairline is not the border token")
local p1, p2 = t[1].psPieces, t[2].psPieces
assert(p1.count:GetText() == "3" and p2.count:GetText() == "", "the stacks")
assert(p1.cooldown.duration and p1.cooldown:GetCountdownFontString():GetFont() == (Polestar.Theme.FontSpec("number")), "the time is not the game's countdown in our face")
assert(p1.count:GetFont() == (Polestar.Theme.FontSpec("number")) and select(3, p1.count:GetFont()) == "OUTLINE", "the stacks are not in the number face, outlined")
assert(t[1]:GetPoint(1) == "TOPLEFT" and t[1]:GetParent() == TA, "the icons are not the container's")
-- The tooltip: the game's, the button's own.
stub.RunScript(t[3], "OnEnter")
assert(stub.auraTip == "target:3", "the tooltip: " .. tostring(stub.auraTip))
-- The game's own option shows every debuff (its change says so).
stub.cvars.noBuffDebuffFilterOnTarget = "1"
stub.fire("CVAR_UPDATE", "noBuffDebuffFilterOnTarget")
assert(not hostileFilter(TA) and order(T) == "1,5,2,3,6,4", "noBuffDebuffFilterOnTarget: " .. order(T))
stub.cvars.noBuffDebuffFilterOnTarget = "0"
stub.fire("CVAR_UPDATE", "noBuffDebuffFilterOnTarget")
assert(hostileFilter(TA) and order(T) == "1,5,3,6,4", "the filter is not back: " .. order(T))
-- The target turns friendly (UNIT_FACTION): buffs first, every debuff shown.
stub.units.target.reaction = 5
stub.fire("UNIT_FACTION", "target")
assert(not hostileFilter(TA) and order(T) == "4,1,5,2,3,6", "a friendly target: " .. order(T))
stub.units.target.reaction = 2
stub.fire("UNIT_FACTION", "target")
assert(order(T) == "1,5,3,6,4", "hostile again: " .. order(T))
-- The unit frames off: the game's auras back, ours off; on again, veiled again.
PolestarUI.Switch("unitframes", false)
stub.advance(0.2)
assert(stockAuras(TargetFrame):GetAlpha() == 1 and stockAuras(TargetFrame):IsEnabled(), "the game's auras are not back with the unit frames off")
assert(not TA:IsShown() and not TA.psAuras.enabled, "our container still on with the unit frames off")
PolestarUI.Switch("unitframes", true)
stub.unitWatch()
stub.advance(0.2)
assert(stockAuras(TargetFrame):GetAlpha() == 0 and TA:IsShown() and order(T) == "1,5,3,6,4", "not veiled again: " .. order(T))
PolestarUI.Switch("auras", false)
assert(stockAuras(TargetFrame):GetAlpha() == 1 and order(T) == "", "auras off: the game's are not back, or ours still show")
PolestarUI.Switch("auras", true)
assert(stockAuras(TargetFrame):GetAlpha() == 0 and order(T) == "1,5,3,6,4", "auras on again: " .. order(T))
-- In combat auras are secret: the client refuses every aura call of a tainted caller (BugGrabber: 3,937
-- "Auras cannot be accessed when secret while tainted"), and its aura buttons too. The container is the
-- client's: it shows them still, so the veil holds and ours stays shown.
stub.fire("PLAYER_REGEN_DISABLED")
stub.inCombat = true
stub.fire("UNIT_AURA", "target")
stub.fire("PLAYER_TARGET_CHANGED")
stub.advance(0.2)
assert(stockAuras(TargetFrame):GetAlpha() == 0 and stockAuras(FocusFrame):GetAlpha() == 0 and not stockAuras(TargetFrame):IsEnabled(), "the veil lifted in combat")
assert(TA:IsShown() and FA:IsShown() and order(T) == "1,5,3,6,4" and order(F) == "11,12,13", "our auras do not show in combat: " .. order(T))
-- A new aura mid-fight: the client deals it.
table.insert(stub.units.target.auras, { id = 7, harmful = true, mine = true, time = 8 })
stub.fire("UNIT_AURA", "target")
assert(order(T) == "1,5,7,3,6,4", "a new aura in combat: " .. order(T))
-- A theme change mid-fight leaves the buttons alone (the stub errors on any touch of ours while secret)
-- and repaints them as the fight ends.
Polestar.Set("ui.borderSize", 2)
stub.advance(0.1)
-- The target turns friendly mid-fight and the client refuses the groups' setup in combat (to be seen in
-- game): set again as the fight ends.
stub.refuseAuraSetup = true
stub.units.target.reaction = 5
stub.fire("UNIT_FACTION", "target")
assert(hostileFilter(TA), "the refused setup changed something")
stub.inCombat = false
stub.fire("PLAYER_REGEN_ENABLED")
stub.advance(0.2)
stub.refuseAuraSetup = false
assert(not hostileFilter(TA) and order(T) == "4,1,5,7,2,3,6", "the setup is not done after the fight: " .. order(T))
local px = Polestar.Theme.Pixel(t[1])
assert(math.abs(t[1].psPieces.dispel[1][1]:GetHeight() - 2 * px) < 1e-6, "not repainted after the fight")
Polestar.Set("ui.borderSize", 1)
stub.units.target.reaction = 2
table.remove(stub.units.target.auras)
stub.fire("UNIT_FACTION", "target")
stub.fire("UNIT_AURA", "target")
-- Out of combat but secret (an encounter, a keystone, a PvP match): still ours, still veiled.
stub.aurasSecret = true
stub.fire("ADDON_RESTRICTION_STATE_CHANGED")
stub.fire("UNIT_AURA", "target")
stub.advance(0.2)
assert(stockAuras(TargetFrame):GetAlpha() == 0 and order(T) == "1,5,3,6,4", "secret out of combat: " .. order(T))
stub.aurasSecret = false
stub.fire("ADDON_RESTRICTION_STATE_CHANGED")
stub.advance(0.05)
-- Many auras: the client wraps them under the frame at its width (the focus 150: six a line); the buffs group takes 24 at most.
local keep = stub.units.focus.auras
local many = {}
for i = 1, 40 do many[i] = { id = 100 + i } end
stub.units.focus.auras = many
stub.fire("UNIT_AURA", "focus")
stub.advance(0.05)
local shown, tops, width = 0, {}, F:GetWidth()
for _, b in ipairs(row(F)) do
	shown = shown + 1
	local p = b.points[1]
	tops[p.y] = true
	assert(p.x + b:GetWidth() <= width, "an icon past the frame's width")
end
local lines = 0
for _ in pairs(tops) do lines = lines + 1 end
assert(lines == 4 and shown == 24, "the buffs do not wrap at the frame's width: " .. lines .. " lines, " .. shown .. " icons")
stub.units.focus.auras = keep
stub.fire("UNIT_AURA", "focus")
stub.advance(0.05)
assert(order(F) == "11,12,13", "the focus's row after the wrap: " .. order(F))
-- No poll: nothing of ours runs each frame for the container.
for _, f in ipairs(stub.frames) do
	local fn = f:GetScript("OnUpdate")
	assert(not (fn and f:IsVisible() and debug.getinfo(fn, "S").source:find("Auras.lua", 1, true)), "an aura repaint is still running")
end
