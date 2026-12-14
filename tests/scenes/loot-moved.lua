--@ title: Loot: its own place (carried over from Edit Mode once), in combat
--@ roots: PolestarUILoot
--@ stubs: stub_loot.lua
-- Upgrading from 0.3, where ours followed the stock LootFrame's Edit Mode place: that place becomes ours once, as it first shows (read off the stock frame, never written); from then on it is ours alone (per Edit Mode layout, Move frames), and a later Edit Mode move of the stock frame does not move it. In combat the client hands the names over secret: they show through a game-font string (ours take none), the rest of the row as out of combat.
LootFrame:SetScale(0.8)
stub.moveLootFrame("BOTTOMRIGHT", "BOTTOMRIGHT", -300, 200)
stub.secretLoot, stub.inCombat = true, true
stub.openLoot()
local f = PolestarUILoot
local p, rel, rp, x, y = f:GetPoint(1)
assert(p == "BOTTOMRIGHT" and rel == UIParent and rp == "BOTTOMRIGHT", "not the layout's anchor: " .. tostring(p))
assert(math.abs(x * f:GetScale() + 300) < 0.01 and math.abs(y * f:GetScale() - 200) < 0.01, ("not the layout's place: %s, %s"):format(x, y))
local r = f.psRows[2]
assert(r.Raw:IsShown() and r.Raw:GetText() == stub.SECRET and not r.Name:IsShown(), "the secret name")
assert(r.Quality:GetText() == "Uncommon" and r:IsShown(), "the row")
-- Its own place from now on: the stock frame moved again changes nothing.
stub.moveLootFrame("TOPLEFT", "TOPLEFT", 50, -50)
f:Hide()
stub.openLoot()
assert(select(4, f:GetPoint(1)) == x and not PolestarUIDB.lootSeed, "followed the stock frame again")
