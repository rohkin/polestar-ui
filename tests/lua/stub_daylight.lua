-- DaylightUI's suite loaded (Core/Modules.lua, ns.CLASHES): only its presence, and the
-- Baganator stand-in DaylightUI_Bags puts in _G without Baganator's API.
for _, name in ipairs({ "DaylightUI", "DaylightUI_ActionBars", "DaylightUI_AuctionHouse", "DaylightUI_Bags", "DaylightUI_Buffs",
	"DaylightUI_Chat", "DaylightUI_InfoPanel", "DaylightUI_Nameplates", "DaylightUI_Tooltip", "DaylightUI_UnitFrames", "DaylightUI_QoL" }) do
	stub.addonsLoaded[name] = true
end
Baganator = {}
