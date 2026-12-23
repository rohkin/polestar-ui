--@ title: Character: Stats in combat
--@ roots: PolestarUICharacter, PolestarUICharacterStats
-- First opened mid-fight: the stats and name read in the background before it still show, and the model's tooltip takes no secret name.
stub.fire("PLAYER_ENTERING_WORLD")
stub.advance(1)
-- Closed, a stat event reads again, a page along only after its own event; an achievement's criteria alone, or the module off, reads nothing.
local list, stat, pages, stats = GetStatisticsCategoryList, UnitResistance, 0, 0
GetStatisticsCategoryList = function() pages = pages + 1; return list() end
UnitResistance = function(...) stats = stats + 1; return stat(...) end
stub.fire("UNIT_STATS", "player"); stub.advance(1)
assert(pages == 0 and stats > 0, "a stat event: " .. pages .. " page reads, " .. stats .. " stat reads")
stats = 0
stub.fire("CRITERIA_UPDATE"); stub.fire("BAG_UPDATE_DELAYED"); stub.advance(1)
assert(pages == 0 and stats == 0, "read on criteria or the bags")
PolestarUIDB.modules.character = false
stub.fire("UNIT_STATS", "player"); stub.advance(1)
assert(stats == 0, "read while switched off")
PolestarUIDB.modules.character = nil
stub.fire("UNIT_STATS", "player"); stub.advance(1)
assert(pages == 1 and stats > 0, "the changed page not read with the stats")
GetStatisticsCategoryList, UnitResistance = list, stat
stub.inCombat = true
PolestarUI.Show("character")
stub.RunScript(PolestarUICharacter.psGear.Model, "OnEnter")
-- The gloves' Use: effect waits for the fight to end, and so does an enchant.
local gloves
for _, c in ipairs({ PolestarUICharacter.psGear:GetChildren() }) do if c.psLabel and c:GetID() == 10 then gloves = c end end
stub.RunScript(gloves, "OnEnter")
local tip = table.concat(GameTooltip.lines, "/")
assert(tip:find("Using it waits for the fight to end", 1, true) and not tip:find("Right-click", 1, true), "use hint in combat: " .. tip)
stub.targeting = true
stub.RunScript(gloves, "OnEnter")
assert(table.concat(GameTooltip.lines, "/"):find("Applying it here waits", 1, true), "targeting hint in combat")
stub.targeting = false
GameTooltip:Hide()
