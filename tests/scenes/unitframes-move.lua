--@ title: Unit frames: placed by Polestar, moved in Move frames
--@ roots: PolestarUIPlayerFrame, PolestarUITargetFrame, PolestarUIFocusFrame, PolestarUIPetFrame, PolestarUIPartyFrames, PolestarUIBossFrames
--@ stubs: stub_movers.lua
-- Placed by Polestar (the default), every group has one box in Polestar's Move frames (party and bosses one per group, stacked by us 10 apart) and a place per Edit Mode layout (PolestarUIDB.places, ns.Place). Its first place is where the stock frame's box stands, filled; after that the stock frames are never read: Edit Mode moving them moves only the proxies. A layout seen for the first time copies the last one's places; a scale (the Unit frames tab's slider) is per layout too. Placing a secure frame in combat waits for the fight's end. Width and height per group (the Unit frames tab) default to the compact look, kept per layout as the scale. Drawn: back on Modern, the player dragged and the bosses at 80%.
local ns, mv = PolestarUI, stub.movers
stub.cvars.statusText = "1"
stub.units.pet = { name = "Wolf", level = 23, health = 700, max = 900, power = 60, powerMax = 100, powerType = 3, reaction = 5 }
stub.units.party1 = { name = "Paxton", level = 25, class = "PRIEST", player = true, health = 1500, max = 1800, power = 2000, powerMax = 3000, reaction = 5 }
stub.units.party2 = { name = "Aria", level = 24, class = "MAGE", player = true, health = 1200, max = 1400, power = 900, powerMax = 1000, reaction = 5 }
stub.units.boss1 = { name = "Edwin VanCleef", level = -1, health = 30000, max = 40000, reaction = 2, classification = "worldboss" }
stub.units.boss2 = { name = "Defias Blackguard", level = 21, health = 2000, max = 2000, reaction = 2, classification = "elite" }
stub.units.target = { name = "Kurzen", level = 25, health = 12400, max = 20000, power = 900, powerMax = 1200, powerType = 0, reaction = 2 }
stub.units.focus = { name = "Paxton", level = 26, class = "PRIEST", player = true, health = 2000, max = 2000, power = 3000, powerMax = 4000, reaction = 5 }
stub.secure(function() PetFrame:Show() end)
stub.updateParty()
stub.updateBosses()
stub.fire("PLAYER_TARGET_CHANGED")
stub.fire("PLAYER_FOCUS_CHANGED")
stub.fire("GROUP_ROSTER_UPDATE")
stub.unitWatch()
stub.switchLayout(1) -- Edit Mode has loaded its layouts: Modern
local P, T, Party, Boss = PolestarUIPlayerFrame, PolestarUITargetFrame, PolestarUIPartyFrames, PolestarUIBossFrames
local P1, P2, B2
local function near(a, b) return math.abs(a - b) < 1e-6 end
local function at(f) local _, x, y = stub.placeOf(f) return x, y end
-- A box for every group, none per party member or boss.
for _, key in ipairs({ "PolestarUIPlayerFrame", "PolestarUITargetFrame", "PolestarUITargetToT", "PolestarUIFocusFrame", "PolestarUIFocusToT", "PolestarUIPetFrame", "PolestarUIPartyFrames", "PolestarUIBossFrames" }) do
	assert(mv.specs[key] and mv.specs[key].enabled(), "no box for " .. key)
end
assert(not mv.specs.PolestarUIPartyFrame1 and not mv.specs.PolestarUIBossFrame2, "a box per member")
-- First places: centred on the stock boxes, at the compact default size (the boss body at the bosses' scale).
local px, py = at(P)
local sel = PlayerFrame.Selection
assert(near(px, sel:GetLeft() + (sel:GetWidth() - 220) / 2) and near(py, sel:GetTop() - (sel:GetHeight() - 32) / 2) and P:GetHeight() == 32 and P:GetWidth() == 220, "player not seeded on its box")
assert(PolestarUIPetFrame:GetHeight() == 18 and PolestarUITargetToT:GetHeight() == 18 and PolestarUIFocusFrame:GetWidth() == 150 and PolestarUIFocusFrame:GetHeight() == 22 and P1 == nil, "the pet's, focus's and target of target's default sizes")
assert(PolestarUIDB.places.Modern.PolestarUIPlayerFrame, "the seed not saved")
assert(near(Boss:GetScale(), 0.75), "bosses not at their scale: " .. Boss:GetScale())
-- Party and bosses stacked in their holders by us: one size, 10 apart.
P1, P2, B2 = PolestarUIPartyFrame1, PolestarUIPartyFrame2, PolestarUIBossFrame2
assert(P1:GetParent() == Party and select(2, P2:GetPoint(1)) == Party and select(5, P2:GetPoint(1)) == -(34 + 10) and P2:GetHeight() == 34 and P2:GetWidth() == 140, "party not stacked")
assert(select(5, B2:GetPoint(1)) == -(30 + 10) and B2:GetScale() == 1 and B2:GetWidth() == 200, "bosses not stacked")
assert(Party:GetHeight() == 4 * 34 + 3 * 10 and Boss:GetHeight() == 5 * 30 + 4 * 10, "holder sizes")
-- Each group moves with its box.
stub.dragPlace("PolestarUIPlayerFrame", 40, -20)
local x, y = at(P)
assert(near(x, px + 40) and near(y, py - 20), "player drag")
local hx, hy = at(Party)
stub.dragPlace("PolestarUIPartyFrames", 0, 60)
x, y = at(Party)
assert(near(x, hx) and near(y, hy + 60) and select(2, P1:GetPoint(1)) == Party, "party drag")
stub.dragPlace("PolestarUIBossFrames", -100, 0)
stub.dragPlace("PolestarUITargetFrame", 10, 0)
stub.dragPlace("PolestarUIFocusFrame", 0, 10)
stub.dragPlace("PolestarUIPetFrame", 0, -5)
stub.dragPlace("PolestarUITargetToT", 5, 5)
stub.dragPlace("PolestarUIFocusToT", 5, 5)
-- Edit Mode moves the stock frames: only the proxies move.
local tx, ty = at(T)
stub.applyLayout({ [PlayerFrame] = { 100, 100 }, [TargetFrame] = { 900, 900, 1.3 }, [PartyFrame] = { 600, 600 } })
stub.advance(0.1)
x, y = at(P)
assert(near(x, px + 40) and near(y, py - 20) and select(1, at(T)) == tx and T:GetScale() == 1, "ours followed the stock frames")
-- Raid, seen for the first time: a copy; then moved on Raid alone, with a scale.
stub.switchLayout(3)
x, y = at(P)
assert(near(x, px + 40) and near(y, py - 20), "jumped on a new layout")
stub.dragPlace("PolestarUIPlayerFrame", 200, 0)
ns.SetPlaceScale("PolestarUIPlayerFrame", 1.5)
assert(P:GetScale() == 1.5, "scale")
stub.switchLayout(1)
x, y = at(P)
assert(near(x, px + 40) and near(y, py - 20) and P:GetScale() == 1, "Modern's place or scale lost")
-- A size per group (the Unit frames tab's sliders), per layout: the frame and its box (a holder: the stack) follow; false resets.
local uf = ns.modules.unitframes
uf.SetSize("player", 260, 60)
assert(P:GetWidth() == 260 and P:GetHeight() == 60 and not P.portrait:IsShown() and mv.refreshes, "the player's size (no portrait at first)")
uf.SetSize("party", nil, 70)
assert(P2:GetHeight() == 70 and select(5, P2:GetPoint(1)) == -(70 + 10) and Party:GetHeight() == 4 * 70 + 3 * 10 and Party:GetWidth() == 140, "the party's size or stack")
stub.switchLayout(4) -- never seen: a copy
assert(P:GetHeight() == 60, "a new layout's size not copied")
stub.switchLayout(3) -- seen before: its own
assert(P:GetHeight() == 32, "Raid took Modern's size")
uf.SetSize("player", nil, 50)
uf.SetSize("player", false, false)
assert(P:GetHeight() == 32 and PolestarUIDB.unitSizes.Raid.player == nil, "reset")
stub.switchLayout(1)
assert(P:GetHeight() == 60, "Modern's size lost after Raid's")
uf.SetSize("player", false, false)
uf.SetSize("party", nil, false)
-- In combat a scale (or place) waits for the fight's end: secure frames.
stub.inCombat = true
stub.fire("PLAYER_REGEN_DISABLED")
ns.SetPlaceScale("PolestarUIBossFrames", 0.8)
assert(near(Boss:GetScale(), 0.75), "the holder of secure frames scaled in combat")
stub.dragPlace("PolestarUIPlayerFrame", 0, 0)
stub.inCombat = false
stub.fire("PLAYER_REGEN_ENABLED")
assert(Boss:GetScale() == 0.8, "not scaled after the fight")
stub.assertNoErrors()
