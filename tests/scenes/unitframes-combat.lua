--@ title: Unit frames: in combat (secret values, a new target, a layout queued)
--@ roots: PolestarUIPlayerFrame, PolestarUITargetFrame, PolestarUITargetToT
--@ saved: PolestarUIDB = { unitPlacement = { player = "editmode", target = "editmode", targettarget = "editmode", focus = "editmode", focustarget = "editmode", pet = "editmode", party = "editmode", boss = "editmode" } }
stub.cvars.statusText = "1"
stub.cvars.statusTextDisplay = "BOTH"
stub.units.player = { name = "Testchar", level = 24, class = "WARRIOR", player = true, health = 900, max = 2400, power = 80, powerMax = 100, powerType = 1, reaction = 5 }
stub.inCombat = true
stub.fire("PLAYER_REGEN_DISABLED")
-- A new target mid-fight: the secure unit watch shows ours; we only paint.
stub.units.target = { name = "Hogger", level = 11, health = 300, max = 1200, power = 0, powerMax = 0, reaction = 2, classification = "rareelite", threat = 2 }
stub.units.targettarget = stub.units.player
stub.fire("PLAYER_TARGET_CHANGED")
stub.unitWatch()
stub.advance(0.3)
local P, T = PolestarUIPlayerFrame, PolestarUITargetFrame
assert(T:IsShown() and PolestarUITargetToT:IsShown(), "target shown by the unit watch")
assert(issecretvalue(T.Health:GetValue()) and issecretvalue(P.Power:GetValue()), "secrets handed to the bars")
assert(T.healthText:GetText() == "300 |c" .. Polestar.Theme.Hex("textMuted") .. "\194\183 25%|r", "both, from secrets: " .. tostring(T.healthText:GetText()))
-- In combat, no aggro: the player's edge a quieter danger (45%), 1 px; the orange underline (status 2) under the target.
local e = P.Ground.edges[1]
local er, eg, eb, ea = e:GetVertexColor()
local dr, dg, db = Polestar.Theme.Color("danger")
assert(er == dr and eg == dg and eb == db and ea == 0.45 and e:GetHeight() == Polestar.Theme.Pixel(P), "in combat: not the quiet danger edge")
local lr, lg, lb = T.underline:GetVertexColor()
assert(T.underline:IsShown() and lr == 1 and lg == 0.6 and lb == 0, "no orange underline at status 2")
-- Aggro on the player (status 3 on anything): the edge in the threat colour, 2 px, at full alpha.
stub.units.player.aggro = 3
stub.fire("UNIT_THREAT_SITUATION_UPDATE", "player")
er, eg, eb, ea = e:GetVertexColor()
assert(er == 1 and eg == 0 and eb == 0 and ea == 1 and e:GetHeight() == 2 * Polestar.Theme.Pixel(P), "aggro: not the red 2 px edge")
-- The threat percent secret in a fight on this client: the line only, no number.
stub.secretThreat = true
stub.fire("UNIT_THREAT_LIST_UPDATE", "target")
assert(T.underline:IsShown() and T.threatText:GetText() == "", "a secret threat percent shows (or the line went)")
stub.secretThreat = nil
stub.fire("UNIT_THREAT_LIST_UPDATE", "target")
assert(T.threatText:GetText() == "100%", "the clean percent: " .. tostring(T.threatText:GetText()))
-- A status the client keeps secret: nothing, no error.
stub.units.target.threat = stub.secret(3)
stub.fire("UNIT_THREAT_LIST_UPDATE", "target")
assert(not T.underline:IsShown() and T.threatText:GetText() == "", "a secret status shows an underline")
stub.units.target.threat = 2
stub.fire("UNIT_THREAT_LIST_UPDATE", "target")
assert(T.levelText:GetText() == "11R+", "rank chip: " .. tostring(T.levelText:GetText()))
-- A player whose class the client keeps secret: no class tint, the shade under the missing part, no error; the warrior's colour back after.
local ToT = PolestarUITargetToT
local wr, wg, wb = Polestar.Theme.Legible(Polestar.Theme.ClassColor("WARRIOR"))
local nr, ng, nb = ToT.Name:GetTextColor()
assert(nr == wr and ng == wg and nb == wb, "the target of target (the warrior) is not in the class colour")
stub.units.targettarget = { name = "Jaina", level = 24, class = stub.secret("MAGE"), player = true, health = 500, max = 1400, reaction = 5 }
stub.advance(0.3) -- the target of target repaints five times a second
local sr, sg, sb = Polestar.Theme.Color("shade")
local kr, kg, kb = ToT.Health.Track:GetVertexColor()
nr, ng, nb = ToT.Name:GetTextColor()
assert(not (nr == wr and ng == wg and nb == wb) and kr == sr and kg == sg and kb == sb, "a secret class shows a class colour or tints the missing part")
stub.units.targettarget = stub.units.player
stub.advance(0.3)
nr, ng, nb = ToT.Name:GetTextColor()
assert(nr == wr and ng == wg and nb == wb, "the warrior's colour did not come back")
-- A layout applied in combat: ours cannot move now (protected), and wait.
local _, _, _, x0 = P:GetPoint(1)
stub.applyLayout({ [PlayerFrame] = { 300, 650 } })
stub.advance(0.1)
assert(select(4, P:GetPoint(1)) == x0, "not moved in combat")
-- A repaint mid-fight (a theme change) touches nothing protected: the veil, the
-- bars' hover included (the stub's protected target-of-target bars error), waits.
PolestarUI.modules.unitframes.Apply()
assert(not TargetFrameToT.HealthBar:IsMouseMotionEnabled(), "the target of target's bars took the mouse back mid-fight")
-- The fight ends: placed.
stub.inCombat = false
stub.fire("PLAYER_REGEN_ENABLED")
assert(select(4, P:GetPoint(1)) == PlayerFrame.Selection:GetLeft() + (PlayerFrame.Selection:GetWidth() - 220) / 2, "placed after combat")
stub.applyLayout({ [PlayerFrame] = { 260, 760 } })
stub.advance(0.1)
-- Back in the fight for the picture: the player's edge in danger.
stub.inCombat = true
stub.fire("PLAYER_REGEN_DISABLED")
-- A vehicle: the player's frame shows it, and its clicks follow (toggleForVehicle).
stub.vehicle = true
stub.units.vehicle = { name = "Demolisher", level = 24, health = 5000, max = 8000, power = 50, powerMax = 100, powerType = 3, reaction = 5 }
stub.fire("UNIT_ENTERED_VEHICLE", "player")
assert(P.Name:GetText() == "Demolisher", "vehicle shown: " .. tostring(P.Name:GetText()))
