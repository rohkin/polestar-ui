-- Unit tooltips (Modules/Tooltips.lua): TooltipDataProcessor's post-calls and
-- GameTooltip:SetUnit as the client runs them (TooltipDataHandler.lua
-- InternalProcessInfo: the lines, the post-calls, then Show). A unit's lines
-- come from stub.tipLines[unit] = { { text, r, g, b }, ... } (the game's
-- text and colours, as C++ writes them); stub.units[unit] carries guild and
-- faction too. Call after preview.enableTooltips(): the lines are the
-- preview's rows, each shown as GameTooltipTextLeft<i>.

Enum.TooltipDataType = Enum.TooltipDataType or {}
Enum.TooltipDataType.Unit = Enum.TooltipDataType.Unit or 2
local posts = {}
TooltipDataProcessor = { AllTypes = "ALL" }
function TooltipDataProcessor.AddTooltipPostCall(kind, fn) posts[#posts + 1] = { kind = kind, fn = fn } end

PLAYER_FACTION_COLORS = { [0] = { r = 0.90, g = 0.05, b = 0.07 }, [1] = { r = 0.29, g = 0.33, b = 0.91 } }
ELITE, BOSS = "Elite", "Boss"
stub.tipLines = {}
-- Recent allies: stub.allies[guid] = true (UnitGUID is "guid-<name>" in stub_unitframes.lua).
stub.allies = {}
-- Not loaded at login (the game's Recent Allies list asks for it); a scene sets stub.alliesReady = true.
stub.alliesReady = false
C_RecentAllies = {
	IsSystemEnabled = function() return true end,
	IsRecentAllyDataReady = function() return stub.alliesReady end,
	IsRecentAllyByGUID = function(guid) return stub.allies[guid] == true end,
	-- Protected in the client (ADDON_ACTION_FORBIDDEN): any call fails the scene.
	TryRequestRecentAlliesData = function() error("called restricted TryRequestRecentAlliesData") end,
}

local faction = UnitFactionGroup
function UnitFactionGroup(unit)
	local d = stub.units[unit]
	if d and d.faction then return d.faction, d.faction end
	return faction(unit)
end
function GetGuildInfo(unit) local d = stub.units[unit] return d and d.guild end

function stub.tipUnit(tt, unit)
	tt:ClearLines()
	for _, l in ipairs(stub.tipLines[unit]) do tt:AddLine(l[1], l[2], l[3], l[4]) end
	tt:Show() -- lays the rows out: their font strings
	tt.tipUnit = unit
	tt.IsForbidden = function() return false end
	tt.GetUnit = function(self) return UnitName(self.tipUnit), self.tipUnit end
	for i, row in ipairs(tt.tipPool) do _G[tt:GetName() .. "TextLeft" .. i] = row.left end
	for _, p in ipairs(posts) do
		if p.kind == Enum.TooltipDataType.Unit or p.kind == TooltipDataProcessor.AllTypes then p.fn(tt, { type = 2 }) end
	end
	-- What the post-calls wrote back into the rows, then the client's Show.
	for i, r in ipairs(tt.tipRows) do
		local fs = tt.tipPool[i].left
		r.left, r.lc = fs:GetText(), { fs:GetTextColor() }
	end
	tt:Show()
end
