--@ title: Spellbook: Pet
--@ roots: PolestarUISpellbook
--@ stubs: stub_spellbook.lua
-- A pet's book: right-click toggles autocast (the game's slash command on the secure button); a pet command does not cast.
stub.pet = true
PolestarUI.Show("spellbook", "pet")
local byName = {}
for _, c in ipairs({ PolestarUISpellbook.Body:GetChildren() }) do if c.psSpell and c:IsShown() then byName[c.psSpell.info.name] = c end end
stub.RunScript(byName["Growl"], "OnEnter")
local o = PolestarUISpellbookCast
assert(o:GetAttribute("type2") == "macro" and o:GetAttribute("macrotext") == "/petautocasttoggle Growl", "no autocast")
assert(o:GetAttribute("type1") == "spell" and o:GetAttribute("spell") == "Growl", "no cast")
stub.RunScript(byName["Attack"], "OnEnter")
assert(o:GetAttribute("type1") == nil and o:GetAttribute("type2") == nil, "command casts")
-- The list changes under the resting cursor: the button casts no spell its row no longer holds.
local growl = byName["Growl"]
stub.RunScript(growl, "OnEnter")
stub.advance(0.05)
assert(o:IsShown() and o:GetAttribute("spell") == "Growl", "the button gone with nothing changed")
local held = growl.psSpell
growl.psSpell = byName["Attack"].psSpell
stub.advance(0.05)
assert(not o:IsShown(), "the old spell still cast from another's row")
growl.psSpell = held
-- The pet book's key closes the book again, with no pet too (it opened on the first section).
stub.pressKey("SHIFT-P")
assert(not PolestarUISpellbook:IsShown(), "the pet book's key did not close it")
stub.pet = false
stub.pressKey("SHIFT-P")
assert(PolestarUISpellbook:IsShown(), "the pet book's key opened nothing")
stub.pressKey("SHIFT-P")
assert(not PolestarUISpellbook:IsShown(), "with no pet the key did not close the book")
stub.pet = true
PolestarUI.Show("spellbook", "pet")
-- The tabs wear the stock tabs' icons: the class's for General, each skill line's, the pet's.
local icons = {}
for _, b in ipairs(PolestarUISpellbook.tabButtons) do if b:IsShown() then icons[#icons + 1] = tostring(b.psNavIcon:GetTexture()) end end
assert(table.concat(icons, ",") == "626001,135902,135903,132270", "tab icons: " .. table.concat(icons, ","))
