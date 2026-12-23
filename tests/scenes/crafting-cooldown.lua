--@ title: Crafting: Mooncloth, on cooldown
--@ roots: PolestarUICrafting
--@ stubs: stub_spellbook.lua, stub_professions.lua, stub_crafting.lua
-- The search finds Mooncloth: on cooldown and away from a moonwell it cannot be crafted. Closing ours ends the trade skill; reopened, it is still selected.
stub.openTradeSkill()
local f = PolestarUICrafting
local s = f.Search
s:SetText("moon")
stub.RunScript(s, "OnTextChanged")
local n, moon = 0
for _, r in ipairs({ f.NavScroll.Child:GetChildren() }) do if r:IsShown() and r.psRecipe then n = n + 1
moon = r end end
assert(n == 1 and moon.psRecipe.name == "Mooncloth", "search: " .. n)
stub.RunScript(moon, "OnEnter")
local tip = table.concat(GameTooltip.lines, "/")
assert(tip:find("High chance of a skill%-up %(%+2%)") and tip:find("Right%-click to set it as a favorite"), "row tooltip: " .. tip)
moon:Click()
s:SetText("")
stub.RunScript(s, "OnTextChanged")
assert(not f.footerButtons.right[1]:IsEnabled() and not f.footerButtons.right[2]:IsEnabled(), "craftable")
stub.RunScript(f.footerButtons.right[1], "OnEnter")
assert(GameTooltip.lines[1] == "On cooldown", "no reason on Craft: " .. tostring(GameTooltip.lines[1]))
f.Close:Click()
assert(stub.closed == 1 and not f:IsShown(), "trade skill left open")
stub.openTradeSkill()
assert(f.psProduct.Name:GetText() == "Mooncloth", "selection lost")
stub.fire("TRADE_SKILL_CLOSE")
assert(stub.closed == 1 and not f:IsShown(), "closed twice")
stub.openTradeSkill()
-- A spell's cooldown repaints the page's note, not the recipe list; a recipe ready again, the list too.
local reads, ids, cd = 0, C_TradeSkillUI.GetFilteredRecipeIDs, C_TradeSkillUI.GetRecipeCooldown
C_TradeSkillUI.GetFilteredRecipeIDs = function() reads = reads + 1; return ids() end
C_TradeSkillUI.GetRecipeCooldown = function(id) if id == 18560 then return 3600 end end
stub.fire("SPELL_UPDATE_COOLDOWN"); stub.advance(0)
local note
for _, fs in ipairs(f.psNotes) do if fs:IsShown() and tostring(fs:GetText()):find("Ready again", 1, true) then note = fs:GetText() end end
assert(reads == 0 and note == "Ready again in " .. SecondsToTime(3600), "cooldown: " .. reads .. " list reads, " .. tostring(note))
C_TradeSkillUI.GetRecipeCooldown = function() end
stub.fire("SPELL_UPDATE_COOLDOWN"); stub.advance(0)
assert(reads == 1, "the list not redrawn as the cooldown ended")
C_TradeSkillUI.GetFilteredRecipeIDs, C_TradeSkillUI.GetRecipeCooldown = ids, cd
stub.fire("TRADE_SKILL_LIST_UPDATE"); stub.advance(0)
