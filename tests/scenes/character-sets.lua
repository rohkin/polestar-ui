--@ title: Character: Gear sets
--@ roots: PolestarUICharacter, PolestarUICharacterStats
-- The Gear sets tab: the worn set checked, one missing an item in red. Select and Equip wears it; in combat it waits for the fight to end; New set saves a named set without shirt and tabard.
PolestarUI.Show("character")
local d = PolestarUICharacterStats
for _, t in ipairs(d.Tabs) do if t:IsShown() and t.Label:GetText() == "Gear sets" then t:Click() end end
local sf = d.panes.sets.psView
assert(d.panes.sets:IsShown(), "pane not shown")
assert(sf.rows[1].Name:GetText() == "Tanking" and sf.rows[1].Check:IsShown(), "worn set")
assert(not sf.Equip:IsEnabled(), "Equip without a set")
sf.rows[2]:Click()
assert(sf.rows[2].Mark:IsShown() and sf.Equip:IsEnabled(), "not selected")
stub.inCombat = true
sf.Equip:Click()
assert(stub.equippedSet == nil, "equipped in combat")
stub.inCombat = false
stub.fire("PLAYER_REGEN_ENABLED")
assert(stub.equippedSet == 7, "not equipped after the fight")
stub.equippedSet = nil
stub.RunScript(sf.rows[2], "OnDoubleClick")
assert(stub.equippedSet == 7, "double-click")
-- The chosen set's flyout edit goes into its save; another set, saved from its menu or by a New set's Replace, keeps out only its own slots.
local menu
local show = Polestar.Widgets.ShowMenu
Polestar.Widgets.ShowMenu = function(a, items, o) menu = items; return show(a, items, o) end
local slot = {}
for _, c in ipairs({ PolestarUICharacter.psGear:GetChildren() }) do if c.psLabel then slot[c:GetID()] = c end end
local function saveFromMenu(r)
	r:Click("RightButton")
	for _, it in ipairs(menu) do if it.text == "Save the gear worn now" then it.onClick() end end
	PolestarModal.Box.Action:Click()
end
local function leaveOut(id)
	stub.modified.SHOWITEMFLYOUT = true
	stub.RunScript(slot[id], "OnEnter")
	for _, w in ipairs({ PolestarUICharacterFlyout.Grid:GetChildren() }) do if w:IsShown() and w.psEntry.text == "Leave out of the set" then w:Click() end end
	stub.modified.SHOWITEMFLYOUT = nil
end
sf.rows[1]:Click()
leaveOut(1)
saveFromMenu(sf.rows[1])
assert(stub.savedSet == 3 and C_EquipmentSet.GetIgnoredSlots(3)[1], "the chosen set's edit not saved")
saveFromMenu(sf.rows[2])
assert(stub.savedSet == 7 and C_EquipmentSet.GetIgnoredSlots(7)[4] and not C_EquipmentSet.GetIgnoredSlots(7)[1], "another set took the chosen one's left-out slots")
sf.rows[1]:Click()
sf.New:Click()
for _, c in ipairs({ PolestarModal.Box:GetChildren() }) do if rawget(c, "Field") then c.Field:SetText("Fishing") end end
PolestarModal.Box.Action:Click()
PolestarModal.Box.Action:Click()
local out = C_EquipmentSet.GetIgnoredSlots(7)
assert(out[4] and out[19] and not out[1], "Replace took the chosen set's left-out slots")
Polestar.Widgets.ShowMenu = show
-- The stock pane plays the equip sound on this event; ours would double it.
SOUNDKIT.PUT_DOWN_SMALL_CHAIN = "chain"
stub.fire("EQUIPMENT_SWAP_FINISHED", true, 3)
for _, id in ipairs(stub.sounds) do assert(id ~= "chain", "the equip sound twice") end
-- A new set: named, an icon picked, shirt and tabard left out.
sf.New:Click()
assert(PolestarModal:IsShown(), "no dialog")
local ed = PolestarModal.Box
local field
for _, c in ipairs({ ed:GetChildren() }) do if c.Field then field = c.Field end end
field:SetText("Raid")
PolestarModal.Box.Action:Click()
assert(stub.createdIgnoring[4] and stub.createdIgnoring[19], "shirt and tabard saved")
assert(sf.rows[3]:IsShown() and sf.rows[3].Name:GetText() == "Raid" and sf.rows[3].Mark:IsShown(), "new set not listed")
