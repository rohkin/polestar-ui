--@ title: Unit frames: player, target and its target, focus and its target
--@ roots: PolestarUIPlayerFrame, PolestarUITargetFrame, PolestarUITargetToT, PolestarUIFocusFrame, PolestarUIFocusToT
stub.cvars.statusText = "1"
stub.cvars.statusTextDisplay = "BOTH"
stub.units.player = { name = "Testchar", level = 24, class = "WARRIOR", player = true, health = 1830, max = 2400, heals = 300, power = 45, powerMax = 100, powerType = 1, reaction = 5 }
stub.units.target = { name = "Kurzen", level = 25, health = 12400, max = 20000, power = 900, powerMax = 1200, powerType = 0, reaction = 2, classification = "elite", threat = 3 }
stub.units.targettarget = stub.units.player
stub.units.focus = { name = "Paxton", surname = "Vale", level = 26, class = "PRIEST", player = true, health = 2000, max = 2000, absorbs = 400, power = 3000, powerMax = 4000, powerType = 0, reaction = 5 }
stub.units.focustarget = { name = "Kobold Miner", level = 23, health = 0, max = 800, dead = true, reaction = 4 }
stub.fire("PLAYER_TARGET_CHANGED")
stub.fire("PLAYER_FOCUS_CHANGED")
stub.unitWatch()
stub.advance(0.3)
local P, T = PolestarUIPlayerFrame, PolestarUITargetFrame
assert(P:IsShown() and T:IsShown() and PolestarUITargetToT:IsShown() and PolestarUIFocusFrame:IsShown(), "frames shown")
-- Placed by Polestar, ours start where the stock frames' Edit Mode boxes are (read once): 220 x 32, centred in the box.
local PS, TS = PlayerFrame.Selection, TargetFrame.Selection
assert(P:GetPoint(1) == "TOPLEFT" and select(4, P:GetPoint(1)) == PS:GetLeft() + (PS:GetWidth() - 220) / 2, "player on its box")
assert(select(5, T:GetPoint(1)) == TS:GetTop() - (TS:GetHeight() - 32) / 2 and T:GetHeight() == 32 and T:GetWidth() == 220, "target centred in its box")
assert(PolestarUIFocusFrame:GetWidth() == 150 and PolestarUIFocusFrame:GetHeight() == 22 and PolestarUITargetToT:GetWidth() == 110
	and PolestarUITargetToT:GetHeight() == 18, "focus or target of target not at their sizes")
-- The stock frames stay (Edit Mode's proxies), their art and bars hidden, their mouse off.
assert(PlayerFrame:IsShown() and not PlayerFrame:IsMouseEnabled(), "stock player kept, mouse off")
assert(not PlayerFrame.PlayerFrameContainer:IsShown() and not PlayerFrame.PlayerFrameContent.PlayerFrameContentMain:IsShown(), "stock art hidden")
assert(PlayerFrame.PlayerFrameContent.PlayerFrameContentContextual:IsShown(), "stock icons and auras kept")
assert(TargetFrameToT:GetAlpha() == 0, "stock target of target faded")
-- Faded, its bars (TextStatusBar) would still show the game's unit tooltip over ours: their hover off.
assert(not TargetFrameToT.HealthBar:IsMouseMotionEnabled() and not TargetFrameToT.ManaBar:IsMouseMotionEnabled(), "the faded target of target's bars still take the mouse")
-- Secure: targets on left click, the game's unit menu on right click.
assert(T:GetAttribute("*type1") == "target" and T:GetAttribute("*type2") == "togglemenu" and T:GetAttribute("unit") == "target", "secure clicks")
assert(P:GetAttribute("toggleForVehicle"), "player follows the vehicle")
-- Threat: no glow any more; the target's underline in the game's status colour (3: red), its percent beside it.
assert(not T.Ground.glow[1]:IsShown() and not P.Ground.glow[1]:IsShown(), "a threat glow shows")
local lr, lg, lb = T.underline:GetVertexColor()
assert(T.underline:IsShown() and lr == 1 and lg == 0 and lb == 0, "no red underline under the securely tanked target")
assert(T.threatText:GetText() == "100%" and select(2, T.Name:GetPoint(2)) == T.threatText, "threat percent: " .. tostring(T.threatText:GetText()))
assert(not PolestarUIFocusFrame.underline:IsShown(), "an underline on a focus with no threat")
-- The look: a dark fill (a gradient, never a flat bar colour); an NPC's missing part in its reaction colour,
-- a player's the look's shade at the ground's opacity, their class colour a stripe on the frame's outer side.
local grad = T.Health:GetStatusBarTexture().gradient
assert(grad and grad.orientation == "VERTICAL" and grad.max[1] > grad.min[1] and not T.Health.barColor, "the fill is not the dark gradient")
local dr, dg, db = Polestar.Theme.Color("danger")
local kr, kg, kb, ka = T.Health.Track:GetVertexColor()
assert(kr == dr and kg == dg and kb == db and ka == 0.45, "the hostile target's missing part is not danger at 45%")
local wr, wg, wb = Polestar.Theme.ClassColor("WARRIOR")
local sr, sg, sb = Polestar.Theme.Color("shade")
kr, kg, kb, ka = P.Health.Track:GetVertexColor()
assert(kr == sr and kg == sg and kb == sb and ka == PolestarUI.HUD.GroundAlpha(PolestarUI.HUD.UNITS), "the player's missing part is not the shade at the ground's opacity")
-- The fill stands clear of that shade (CIELAB L*, 15 at least), its bottom stop the darker.
local L = PolestarUI.modules.unitframes.Lightness
assert(L(grad.min[1], grad.min[2], grad.min[3]) - L(sr, sg, sb) >= 15, "the fill is too close to the missing part")
-- No class stripe any more: the class colour is the name's only (a player, the target of target, the focus).
local px = Polestar.Theme.Pixel(P)
local lw = { Polestar.Theme.Legible(wr, wg, wb) }
local ToT = PolestarUITargetToT
assert(rawget(P, "ClassStripe") == nil and rawget(T, "ClassStripe") == nil, "a class stripe is back")
kr, kg, kb = ToT.Name:GetTextColor()
assert(kr == lw[1] and kg == lw[2] and kb == lw[3], "the target of target's name is not in the class colour")
kr, kg, kb = P.Name:GetTextColor()
assert(kr == lw[1] and kg == lw[2] and kb == lw[3], "the player's name is not in the class colour")
kr, kg, kb = T.Name:GetTextColor()
assert(kr == dr and kg == dg and kb == db, "the enemy's name is not in danger")
-- Forever's surname (UnitName's second value) follows the first name, as stock's GetUnitName joins them.
assert(PolestarUIFocusFrame.Name:GetText() == "Paxton Vale", "the focus's surname: " .. tostring(PolestarUIFocusFrame.Name:GetText()))
-- The player's own drops it while the game says not to show it (stock's player frame); a secret surname still counts, unread.
stub.units.player.surname = "Rohk"
assert(PolestarUI.UnitFullName("player") == "Testchar Rohk", "the player's full name")
local regional, display = rawget(_G, "RegionalUniqueNamesEnabled"), C_PlayerInfo.ShouldDisplaySurname
RegionalUniqueNamesEnabled, C_PlayerInfo.ShouldDisplaySurname = function() return true end, function() return false end
assert(select("#", PolestarUI.UnitNameText("player")) == 2 and PolestarUI.UnitFullName("player") == "Testchar", "the player's surname shown against ShouldDisplaySurname")
RegionalUniqueNamesEnabled, C_PlayerInfo.ShouldDisplaySurname = regional, display
stub.units.player.surname = stub.secret("Rohk")
assert(issecretvalue(PolestarUI.UnitFullName("player")) and select("#", PolestarUI.UnitNameText("player")) == 4, "a secret surname dropped or read")
stub.units.player.surname = nil
-- No stars, no rim: nothing of Media/star4 or the band on the player's frame.
for _, r in ipairs({ P.Health:GetRegions() }) do assert(not tostring(r.GetTexture and r:GetTexture()):find("star4") and not tostring(r.GetTexture and r:GetTexture()):find("band%-stars"), "a star on the health bar: " .. tostring(r:GetTexture())) end
assert(rawget(P, "head") == nil and rawget(P.Health, "Sparkle") == nil, "the player's frame still has a head or stars: " .. tostring(rawget(P, "head")) .. tostring(rawget(P.Health, "Sparkle")))
-- Values are the client's secrets, handed over unread.
assert(issecretvalue(T.Health:GetValue()), "health handed over as the secret it is")
assert(T.healthText:GetText() == "12.4K |c" .. Polestar.Theme.Hex("textMuted") .. "\194\183 62%|r", "health text: " .. tostring(T.healthText:GetText()))
assert(T.levelText:GetText() == "25+", "level and rank: " .. tostring(T.levelText:GetText()))
assert(P.levelText:GetText() == "24", "the player's level: " .. tostring(P.levelText:GetText()))
assert(T.powerText:GetText() == "", "power text shows by default")
assert(not T.portrait:IsShown() and not P.portrait:IsShown(), "portraits by default")
assert(PolestarUIFocusToT:IsShown(), "a dead target of target still shows (only a dead target hides it)")
-- The portrait (with "3D portraits" on): the model loads again only for another unit, unseen until framed.
PolestarUI.modules.unitframes.SetOption("portrait", true)
stub.advance(0.3)
local m, loads = T.portrait.Model, 0
local setUnit = m.SetUnit
m.SetUnit = function(self, ...) loads = loads + 1 return setUnit(self, ...) end
stub.fire("PLAYER_TARGET_CHANGED")
stub.fire("UNIT_THREAT_SITUATION_UPDATE", "target")
stub.fire("UNIT_HEALTH", "target")
stub.fire("PLAYER_REGEN_DISABLED")
stub.fire("PLAYER_REGEN_ENABLED")
assert(loads == 0, "the model loaded again for the same unit: " .. loads)
assert(m:GetAlpha() == 1, "a framed model is hidden")
local thug = stub.units.target
stub.units.target = { name = "Defias Pillager", level = 25, health = 900, max = 1000, reaction = 2 }
stub.fire("PLAYER_TARGET_CHANGED")
assert(loads == 1 and m:GetAlpha() == 0, "a new unit's model shows before it is framed")
stub.RunScript(m, "OnModelLoaded")
assert(m:GetAlpha() == 1, "the model is not shown once framed")
stub.units.target = thug
stub.fire("PLAYER_TARGET_CHANGED")
stub.advance(0.3)
assert(loads == 2 and m:GetAlpha() == 1, "a model that never says it loaded is not shown")
PolestarUI.modules.unitframes.SetOption("portrait", nil)
-- The level takes stock's colour (CheckLevel): by the gap to the player's 24, gold on a friend, red on "??".
local function levelRGB(u) stub.units.target = u stub.fire("PLAYER_TARGET_CHANGED") return T.levelText:GetTextColor() end
local function same(u, c) local r, g, b = levelRGB(u) return math.abs(r - c.r) < 0.01 and math.abs(g - c.g) < 0.01 and math.abs(b - c.b) < 0.01 end
local C, kurzen = QuestDifficultyColors, stub.units.target
assert(same({ name = "A", level = 10, reaction = 2 }, C.trivial), "grey")
assert(same({ name = "A", level = 18, reaction = 2 }, C.standard), "green")
assert(same({ name = "A", level = 25, reaction = 2 }, C.difficult), "yellow")
assert(same({ name = "A", level = 27, reaction = 2 }, C.verydifficult), "orange")
assert(same({ name = "A", level = 29, reaction = 2 }, C.impossible), "red")
assert(same({ name = "A", level = -1, reaction = 2 }, C.impossible), "skull")
local mr, mg, mb = Polestar.Theme.Color("textDim")
assert(same({ name = "A", level = 25, reaction = 5 }, { r = mr, g = mg, b = mb }), "a friend's level is not muted")
assert(same({ name = "A", level = stub.SECRET, reaction = 2 }, { r = mr, g = mg, b = mb }), "a secret level keeps the neutral colour")
stub.units.target = kurzen stub.fire("PLAYER_TARGET_CHANGED")
-- The client's default status text (Interface > Status Text: None) still shows the numbers on mouse-over, as stock does.
stub.cvars.statusText, stub.cvars.statusTextDisplay = "0", "NONE"
stub.fire("CVAR_UPDATE", "statusText")
assert(P.healthText:GetText() == "", "health text hidden off mouse-over: " .. tostring(P.healthText:GetText()))
stub.RunScript(P, "OnEnter")
assert(P.healthText:GetText() == "1830 / 2400", "health text on mouse-over: " .. tostring(P.healthText:GetText()))
stub.RunScript(P, "OnLeave")
assert(P.healthText:GetText() == "", "health text kept after mouse-over: " .. tostring(P.healthText:GetText()))
stub.cvars.statusText, stub.cvars.statusTextDisplay = "1", "BOTH"
stub.fire("CVAR_UPDATE", "statusText")
