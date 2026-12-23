--@ title: Talents: switched back
--@ roots: PolestarUITalents
--@ stubs: stub_talents.lua
--@ saved: PolestarUIDB = { modules = { talents = false } }
-- The switch: saved off, the talents key is the game's and a Polestar button sits above the stock window (ours on UIParent, not anchored to it); it closes the stock window (its own close button, clicked by a secure button of ours) and opens ours, switched on live (keys, overlay); hidden in combat. The window's menu switches it off live and opens the game's window in its place (a secure button of ours over the row clicks the micro button); not in combat; /pui switches and lists each window (the Character toggle hook stands aside while off; crafting off waits for /reload).
local said = {}
print = function(m) said[#said + 1] = m end
local function lastSaid() return said[#said] or "" end
stub.pressKey("N")
assert(not PolestarUITalents and PlayerSpellsFrame:IsShown() and not PolestarUITalentsMicro, "saved off: the key did not open the stock window")
stub.advance(0.1)
local sb
for _, c in ipairs({ UIParent:GetChildren() }) do if c:IsShown() and type(c.Label) == "table" and c.Label.GetText and c.Label:GetText() == "Polestar" then sb = c end end
local p, rel, rp, x, y = sb:GetPoint(1)
assert(sb and rel == UIParent and p == "BOTTOMRIGHT" and rp == "BOTTOMLEFT" and x == PlayerSpellsFrame:GetRight() and y == PlayerSpellsFrame:GetTop() + 4, "no switch-back button above the stock window, or anchored to it")
-- Its click is a secure button of ours over it (by position, on UIParent) that clicks the stock close button from secure code.
local o = PolestarUISwitchtalents
local op, orel, orp, ox, oy = o:GetPoint(1)
assert(o:IsShown() and orel == UIParent and ox == x and oy == y and o:GetAttribute("type1") == "click" and o:GetAttribute("clickbutton") == PlayerSpellsFrame.CloseButton, "no secure click over the stock button, or it does not close the stock window")
stub.fire("PLAYER_REGEN_DISABLED") -- the client's order: the event, then the lockdown
assert(not o:IsShown(), "the secure button not hidden as combat starts")
stub.inCombat = true
stub.advance(0.5)
assert(not sb:IsShown() and not o:IsShown(), "in combat (no switch): the stock button still shown")
stub.inCombat = false
stub.advance(0.1)
assert(sb:IsShown() and o:IsShown(), "after combat: no stock button")
-- Placed again only on a change: the stock window's place or strata.
local moves, setPoint = 0, o.SetPoint
o.SetPoint = function(...) moves = moves + 1; return setPoint(...) end
stub.advance(0.2)
assert(moves == 0, "anchored again with nothing changed: " .. moves)
local strata = PlayerSpellsFrame:GetFrameStrata()
PlayerSpellsFrame:SetFrameStrata("DIALOG")
stub.advance(0.1)
assert(moves == 1 and o:GetFrameStrata() == "DIALOG" and sb:GetFrameStrata() == "DIALOG", "did not follow the stock window's strata")
PlayerSpellsFrame:SetFrameStrata(strata)
stub.advance(0.1)
o.SetPoint = nil
-- The client's secure click: the action (the stock close button's own click), then our PostClick.
o:GetAttribute("clickbutton"):Click()
stub.RunScript(o, "PostClick", "LeftButton", false)
local f = PolestarUITalents
assert(PolestarUIDB.modules.talents == true and stub.overrides["N"] == "PolestarUITalentsTOGGLETALENTS", "the stock button did not switch on live")
assert(not PlayerSpellsFrame:IsShown() and f and f:IsShown(), "the stock button did not close the stock window and open ours")
-- Long enough for a state driver's pass (0.2 s): an invisible button left there would take the clicks.
stub.advance(0.5)
assert(not sb:IsShown() and not o:IsShown() and PolestarUITalentsMicro:IsShown(), "on: the overlay, no stock button")
stub.pressKey("N")
assert(not f:IsShown(), "on: the key closes ours")
stub.pressKey("N")
assert(f:IsShown(), "on: the key opens ours")
f.psMenu:Click()
-- The window's options first, a divider, then "Use game window".
local row = PolestarMenu.rows[1]
assert(PolestarMenu:IsShown() and row:IsShown() and row.psItem.text == "Use game window" and row.psItem.tip:find("/pui talents on", 1, true), "menu entry")
assert(select(2, f.psMenu:GetPoint(1)) == f.Close and select(2, f.HeaderTools:GetPoint(1)) == f.psMenu, "menu button between the scale and the close button")
-- Its click is a secure button of ours over the row (by position, on UIParent) whose macro clicks the game's micro button.
stub.advance(0.1)
local g = PolestarUIGameWindow
assert(g and g:IsShown() and select(2, g:GetPoint(1)) == UIParent and g:GetLeft() == row:GetLeft() and g:GetTop() == row:GetTop() and g:GetWidth() == row:GetWidth(), "no secure button over Use game window")
assert(g:GetAttribute("type1") == "macro" and g:GetAttribute("macrotext") == "/click [nocombat] TalentMicroButton", "it does not click the game's micro button")
-- The client's secure click: our PreClick, then the action (the micro button's own click).
stub.RunScript(g, "PreClick", "LeftButton", false)
TalentMicroButton:Click()
assert(not f:IsShown() and PolestarUIDB.modules.talents == false and not stub.overrides["N"], "off: ours closed, the key unbound")
assert(PlayerSpellsFrame:IsShown() and PlayerSpellsFrame.TalentsFrame:IsShown() and not PolestarMenu:IsShown(), "off: the game's window did not open in its place")
stub.advance(0.1)
assert(not g:IsShown(), "the secure button stayed after the menu closed")
assert(not g.psDriver:GetScript("OnUpdate"), "the menu closed: its secure button's driver still runs")
stub.advance(0.1)
assert(not PolestarUITalentsMicro:IsShown(), "off: overlay still over the micro button")
stub.pressKey("N")
assert(not f:IsShown(), "off: the key opened ours")
stub.inCombat = true
SlashCmdList.POLESTARUI("talents on")
stub.inCombat = false
assert(PolestarUIDB.modules.talents == false and lastSaid():find("combat"), "switched in combat")
SlashCmdList.POLESTARUI("talents on")
assert(PolestarUIDB.modules.talents == true and stub.overrides["N"], "/pui talents on")
SlashCmdList.POLESTARUI("character off")
-- The stock-window watch runs only while a window is the game's.
local watch = PolestarUI.WatchStock()
stub.advance(0.1)
assert(watch:GetScript("OnUpdate"), "a window off: no stock-window watch")
ToggleCharacter()
assert(not (PolestarUICharacter and PolestarUICharacter:IsShown()), "character off: the toggle opened ours")
SlashCmdList.POLESTARUI("character on")
ToggleCharacter()
assert(PolestarUICharacter:IsShown(), "character on: the toggle did not open ours")
PolestarUICharacter:Hide()
SlashCmdList.POLESTARUI("crafting off")
assert(PolestarUIDB.modules.crafting == false and lastSaid():find("/reload", 1, true), "crafting off waits for /reload")
said = {}
SlashCmdList.POLESTARUI("help")
local list = table.concat(said, "/")
assert(#said == 1 + #PolestarUI.order and list:find("/pui opens the settings", 1, true) and list:find("talents: on", 1, true) and list:find("crafting: off after /reload", 1, true) and list:find("map: on", 1, true), "listing: " .. list)
SlashCmdList.POLESTARUI("crafting on")
stub.pressKey("N")
assert(f:IsShown(), "on again: the key opens ours")
stub.advance(0.1)
assert(not watch:GetScript("OnUpdate"), "every window on: the stock-window watch still runs")
