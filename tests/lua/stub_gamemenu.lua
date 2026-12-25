-- The game menu as Forever builds it (Blizzard_GameMenu/Shared/GameMenuFrame.lua,
-- MainMenuFrameTemplates.lua), after stub_movers.lua: each opening takes its
-- buttons from a pool (InitButtons: Options, Shop | AddOns, Edit Mode, Support,
-- Macros | Log Out, Exit Game | Return to Game), then Layout stacks every shown
-- child by layoutIndex, a topPadding opening a section; two equal indexes are
-- an error, as the client's. The menu and its buttons are guarded
-- (stub_editmode.lua): Polestar: UI only reads them, hooks InitButtons and
-- Layout, and hides the menu. Polestar's own button is its real file (UI/GameMenu.lua).
--   stub.menuOrder()   the shown buttons' texts, top to bottom ("|" before a section)
--   stub.menuSkin      true: a skin fades and resizes the pooled buttons at each opening, then lays the menu out again

require("stub_editmode")

GAMEMENU_OPTIONS, BLIZZARD_STORE, MACROS = "Options", "Shop", "Macros"
local ITEMS = { { GAMEMENU_OPTIONS }, { BLIZZARD_STORE }, { "AddOns", true }, { "Edit Mode" }, { "Support" }, { MACROS },
	{ "Log Out", true }, { "Exit Game" }, { "Return to Game", true } }
local TEMPLATE = "GameMenuFrameButtonTemplate"

-- The template (BigRedThreeSliceButtonTemplate): three slices and its label.
local create = CreateFrame
function CreateFrame(kind, name, parent, template, ...)
	local b = create(kind, name, parent, template, ...)
	if template ~= TEMPLATE then return b end
	b:SetSize(200, 36)
	for i, k in ipairs({ "Left", "Center", "Right" }) do
		local t = b:CreateTexture(nil, "BACKGROUND")
		t:SetColorTexture(i == 2 and 0.5 or 0.4, 0.08, 0.05, 1)
		t:SetPoint("TOPLEFT", b, "TOPLEFT", ({ 0, 20, 180 })[i], 0)
		t:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", ({ -180, -20, 0 })[i], 0)
		b[k] = t
	end
	local fs = b:CreateFontString(nil, "ARTWORK")
	fs:SetFont(STANDARD_TEXT_FONT, 16, "")
	fs:SetTextColor(1, 0.82, 0)
	fs:SetPoint("CENTER", b, "CENTER", 0, 0)
	b.fontString = fs
	function b:SetText(t) self.text = t; fs:SetText(t) end
	return b
end

local menu = CreateFrame("Frame", "GameMenuFrame", UIParent)
menu:Hide()
menu:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
menu.buttonTemplate = TEMPLATE
local ground = menu:CreateTexture(nil, "BACKGROUND")
ground:SetAllPoints(menu)
ground:SetColorTexture(0.07, 0.06, 0.05, 0.95)

local pool = {}
menu.buttonPool = {
	EnumerateActive = function()
		local i = 0
		return function() i = i + 1; return pool[i] end
	end,
}
function menu.InitButtons(self)
	for i, item in ipairs(ITEMS) do
		local b = pool[i]
		if not b then
			b = CreateFrame("Button", nil, self, TEMPLATE)
			stub.guard(b, stub.SYSTEM_CALLS, item[1])
			pool[i] = b
		end
		b.layoutIndex, b.topPadding = i, item[2] and 20 or nil
		b:SetText(item[1])
	end
end
local function stacked()
	local t = {}
	for _, c in ipairs(menu.children) do
		if c.parent == menu and c:IsShown() and c.layoutIndex then t[#t + 1] = c end
	end
	table.sort(t, function(a, b) return a.layoutIndex < b.layoutIndex end)
	return t
end
function menu.Layout(self)
	local y, last = 24, nil
	for _, c in ipairs(stacked()) do
		if c.layoutIndex == last then error("Duplicate layoutIndex found: " .. last) end
		last = c.layoutIndex
		y = y + (c.topPadding or 0)
		c:ClearAllPoints()
		c:SetPoint("TOP", self, "TOP", 0, -y)
		y = y + c:GetHeight()
	end
	self:SetSize(248, y + 24)
end
menu:SetScript("OnShow", function(self)
	self:InitButtons()
	self:Layout()
	if not stub.menuSkin then return end
	for _, b in ipairs(pool) do
		b:SetSize(180, 28)
		for _, k in ipairs({ "Left", "Center", "Right" }) do b[k]:SetAlpha(0) end
	end
	self:Layout()
end)

local calls = {}
for _, n in ipairs(stub.SYSTEM_CALLS) do if n ~= "Hide" then calls[#calls + 1] = n end end
stub.guard(menu, calls)
stub.hookAllowed[menu] = { InitButtons = true, Layout = true }

function stub.menuOrder()
	local t = {}
	for _, c in ipairs(stacked()) do t[#t + 1] = (c.topPadding and "| " or "") .. (c.text or "-") end
	return table.concat(t, ", ")
end

table.insert(stub.polestarFiles, function()
	Polestar.UI = Polestar.UI or {}
	stub.loadPolestar("Polestar", "UI/GameMenu.lua")
end)
