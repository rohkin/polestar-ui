--@ title: Damage meter: the type menu, a category's types flying out
--@ roots: PolestarUIDamageMeter1, PolestarMenu
--@ stubs: stub_damagemeter.lua
-- The head's menus are Polestar's (the game's choices and order): the type menu's categories (Damage, Healing, Actions) each fly out their types, the current one ticked; a pick sets the window's type (Healing Done here).
local M = PolestarUI.modules.damagemeter
local W = Polestar.Widgets
stub.damage({ { name = "Thrall", class = "SHAMAN", amount = 412000 }, { name = "Rohk", class = "MAGE", amount = 64000, me = true } })
stub.damage({ { name = "Anduin", class = "PRIEST", amount = 99000 } }, Enum.DamageMeterType.HealingDone)
stub.dmUpdate()
stub.advance(0.1)
local w = M.Window(1)
local function rows(m)
	local t = {}
	for _, r in ipairs(m and m.rows or {}) do if r:IsShown() and r.psItem then t[#t + 1] = r end end
	return t
end
local function texts(list) local t = {} for i, r in ipairs(list) do t[i] = tostring(r.psItem.text) end return table.concat(t, " | ") end
M.MenuType(w)
assert(texts(rows(PolestarMenu)) == "Damage | Healing | Actions", "the type menu: " .. texts(rows(PolestarMenu)))
stub.RunScript(rows(PolestarMenu)[2], "OnEnter")
local fly = W.MenuFlyout and W.MenuFlyout()
assert(fly and texts(rows(fly)) == "Healing Done | HPS", "Healing's types: " .. (fly and texts(rows(fly)) or "none"))
rows(fly)[1]:Click()
stub.advance(0.1)
assert(w.typeBtn.label:GetText() == "Healing Done" and w.list.rows[1].who:GetText() == "Anduin", "the pick did not set the type")
M.MenuType(w)
stub.RunScript(rows(PolestarMenu)[1], "OnEnter")
--@ panel
--@ title: Damage meter: the session menu, each fight then Current and Overall
--@ roots: PolestarUIDamageMeter1, PolestarMenu
--@ stubs: stub_damagemeter.lua
-- The session menu: each fight the game still keeps (its name, else "Combat n", with its length), a divider, Current Segment and Overall, the window's own ticked; a fight picked: its letter is its number, its timer its length.
local M = PolestarUI.modules.damagemeter
stub.damage({ { name = "Thrall", class = "SHAMAN", amount = 412000 } })
stub.dmSessions = { { sessionID = 3, name = "Hogger", durationSeconds = 47 }, { sessionID = 4, name = "", durationSeconds = 121 } }
stub.advance(0.1)
local w = M.Window(1)
local function rows()
	local t = {}
	for _, r in ipairs(PolestarMenu.rows or {}) do if r:IsShown() and r.psItem and not r.psItem.separator then t[#t + 1] = r end end
	return t
end
local function texts() local t = {} for i, r in ipairs(rows()) do t[i] = tostring(r.psItem.text) .. (r.psItem.checked and "*" or "") end return table.concat(t, " | ") end
M.MenuSession(w)
assert(texts() == "Hogger [0:47] | Combat 4 [2:01] | Current Segment | Overall*", "the session menu: " .. texts())
rows()[1]:Click()
stub.advance(0.1)
assert(w.session.label:GetText() == "3" and w.timer:GetText() == "[0:47] ", "a fight picked: " .. tostring(w.session.label:GetText()) .. " " .. tostring(w.timer:GetText()))
M.MenuSession(w)
--@ panel
--@ title: Damage meter: the settings menu
--@ roots: PolestarUIDamageMeter1, PolestarMenu
--@ stubs: stub_damagemeter.lua
-- The settings menu: our settings and Move frames (Edit Mode's place in the game's), lock, interaction, Reset Data, Delete Window (never the first) and Create New Window (three at most).
local M = PolestarUI.modules.damagemeter
stub.damage({ { name = "Thrall", class = "SHAMAN", amount = 412000 } })
stub.advance(0.1)
local w = M.Window(1)
local function rows()
	local t = {}
	for _, r in ipairs(PolestarMenu.rows or {}) do if r:IsShown() and r.psItem and not r.psItem.separator then t[#t + 1] = r end end
	return t
end
local function texts() local t = {} for i, r in ipairs(rows()) do t[i] = tostring(r.psItem.text) .. (r.psItem.disabled and "-" or "") end return table.concat(t, " | ") end
M.MenuSettings(w)
assert(texts() == "Settings | Move frames | Lock Window | Make Noninteractive | Reset Data | Delete Window- | Create New Window", "the settings menu: " .. texts())
rows()[5]:Click()
assert(stub.dmReset, "Reset Data did not reset")
-- No rows left: one muted line says so, in the type's words.
stub.advance(0.1)
assert(w.notActive:GetText() == "No damage yet", "an empty meter says nothing: " .. tostring(w.notActive:GetText()))
M.MenuSettings(w)
rows()[3]:Click()
assert(w.data.locked and not w.grip:IsShown(), "Lock Window did not lock")
M.MenuSettings(w)
assert(rows()[3].psItem.text == "Unlock Window", "locked: no Unlock Window")
