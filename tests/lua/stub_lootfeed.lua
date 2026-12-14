-- The loot feed's client (Modules/LootFeed.lua): the English chat strings it
-- parses, item info for a few links (one not cached yet), the coin icon, the
-- player's money, and helpers that send the chat lines.
--   stub.lootLink(id) -> the item's link; stub.lootLine(text), stub.moneyLine(text),
--   stub.skillLine(text): fire the chat event with that line;
--   stub.money: what GetMoney answers (stub.gainMoney(c) adds and fires PLAYER_MONEY).
LOOT_ITEM_SELF = "You receive loot: %s."
LOOT_ITEM_SELF_MULTIPLE = "You receive loot: %sx%d."
LOOT_ITEM_PUSHED_SELF = "You receive item: %s."
LOOT_ITEM_PUSHED_SELF_MULTIPLE = "You receive item: %sx%d."
LOOT_ITEM_CREATED_SELF = "You create: %s."
LOOT_ITEM_CREATED_SELF_MULTIPLE = "You create: %sx%d."
LOOT_ITEM = "%s receives loot: %s."
YOU_LOOT_MONEY = "You loot %s"
LOOT_MONEY_SPLIT = "Your share of the loot is %s."
GOLD_AMOUNT = "%d Gold"
SILVER_AMOUNT = "%d Silver"
COPPER_AMOUNT = "%d Copper"
SKILL_RANK_UP = "Your skill in %s has increased to %d."
ERR_SKILL_UP_SI = "Your skill in %s has increased to %d."
DEFENSE = "Defense"
ITEM_QUALITY_COLORS[0] = { r = 0.62, g = 0.62, b = 0.62 }
ITEM_QUALITY_COLORS[5] = { r = 1, g = 0.5, b = 0 }

-- id = { name, quality, icon, cached }
local ITEMS = {
	[2589] = { "Linen Cloth", 1, 132889, true },
	[4306] = { "Silk Cloth", 1, 132905, true },
	[3307] = { "Barbaric Iron Gloves", 2, 132938, true },
	[9887] = { "Armored Chitin", 3, 134305, true },
	[873] = { "Staff of Jordan", 4, 135225, true },
	[2934] = { "Ruined Leather Scraps", 0, 134358, true },
	[19019] = { "Thunderfury, Blessed Blade of the Windseeker", 5, 135349, false },
}
local HEX = { [0] = "9d9d9d", "ffffff", "1eff00", "0070dd", "a335ee", "ff8000" }
function stub.lootLink(id)
	local it = ITEMS[id]
	return ("|cff%s|Hitem:%d::::::::60:::::|h[%s]|h|r"):format(HEX[it[2]], id, it[1])
end

local instant = C_Item.GetItemInfoInstant
function C_Item.GetItemInfoInstant(link)
	local id = tonumber(tostring(link):match("item:(%d+)"))
	local it = ITEMS[id]
	if it then return id, "Trade Goods", "Cloth", "", it[3], 7, 5 end
	return instant(link)
end
function C_Item.GetItemInfo(link)
	local id = tonumber(tostring(link):match("item:(%d+)"))
	local it = ITEMS[id]
	if not (it and it[4]) then return nil end
	return it[1], link, it[2], 30, 0, "Trade Goods", "Cloth", 20, "", it[3]
end

C_CurrencyInfo = C_CurrencyInfo or {}
function C_CurrencyInfo.GetCoinIcon(c) return c >= 10000 and 133784 or c >= 100 and 133786 or 133788 end

C_Spell = rawget(_G, "C_Spell") or {}
function C_Spell.GetSpellTexture(name) return name == "Blacksmithing" and 136241 or nil end

stub.money = 1000
function GetMoney() return stub.money end
function stub.gainMoney(c)
	stub.money = stub.money + c
	stub.fire("PLAYER_MONEY")
end

function stub.lootLine(text) stub.fire("CHAT_MSG_LOOT", text, "Testchar") end
function stub.moneyLine(text) stub.fire("CHAT_MSG_MONEY", text) end
function stub.skillLine(text) stub.fire("CHAT_MSG_SKILL", text) end
