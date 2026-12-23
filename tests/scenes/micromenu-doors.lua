--@ title: Micro menu: our doors
--@ roots: MicroMenuContainer
--@ stubs: stub_talents.lua, stub_micromenu.lua
--@ saved: PolestarUIDB = { hoverBars = false }
-- The talents door (Core/Doors.lua ns.Doors) over a restyled micro button: our secure button still lies above it, placed by position (not anchored: docs/CLIENT.md, rule 10), and opens ours on a click. While ours shows, the talents button wears the accent (its door's window), though the game never pushes it. The game's own window (a shift-click clicks the micro button from secure code; the game then pushes it) lights it too. The overlay holds the mouse, so the hover wash reads IsMouseOver.
local Theme = Polestar.Theme
stub.advance(0.1)
local b, o = TalentMicroButton, PolestarUITalentsMicro
local function accent()
	for _, r in ipairs({ b:GetRegions() }) do
		local l, s = r:GetDrawLayer()
		if r:IsShown() and l == "OVERLAY" and s == 6 and tostring(r:GetTexture()):find("white", 1, true) then return true end
	end
end
assert(b.Background:GetAlpha() == 0, "the micro button is not restyled")
assert(o:IsShown() and o:GetFrameStrata() == b:GetFrameStrata() and o:GetFrameLevel() > b:GetFrameLevel(), "the overlay is not above the micro button")
assert(select(2, o:GetPoint(1)) ~= b and math.abs(o:GetLeft() - b:GetLeft()) < 1e-6 and o:GetWidth() == b:GetWidth(), "the overlay is anchored to the micro button, or not over it")
assert(not accent(), "an accent before any window opened")
stub.advance(1) -- from rest
stub.RunScript(o, "PostClick", "LeftButton")
stub.advance(0.05)
assert(PolestarUITalents:IsShown() and not PlayerSpellsFrame:IsShown(), "the door does not open ours")
assert(accent(), "no accent while our window shows")
stub.advance(1)
PolestarUITalents:Hide()
stub.advance(0.05)
assert(not accent(), "the accent stays after ours closed")
-- Shift-click: the game's window, the game pushes its button.
stub.bindingRun.TOGGLETALENTS()
stub.microSetPushed(b, true)
stub.advance(0.05)
assert(accent(), "no accent while the game's window shows")
stub.microSetPushed(b, false)
stub.mouseOver = b
stub.advance(0.05)
local hover
for _, r in ipairs({ b:GetRegions() }) do local l, s = r:GetDrawLayer(); if r:IsShown() and l == "OVERLAY" and s == 5 then hover = r end end
assert(hover, "no hover wash under the overlay")
stub.mouseOver = nil
-- Off: the door still works and the game's art is back.
PolestarUI.Switch("micromenu", false)
stub.advance(0.1)
assert(o:IsShown() and b.Background:GetAlpha() == 1, "switched off, the door or the art")
stub.RunScript(o, "PostClick", "LeftButton")
assert(PolestarUITalents:IsShown(), "the door does not open ours with the micro menu off")
PolestarUITalents:Hide()
PolestarUI.Switch("micromenu", true)
stub.advance(0.1)

-- The overlays follow the menu. The stub keeps no layout: a button's rect is its x and y.
local DOORS = { PolestarUISpellbookMicro = SpellbookMicroButton, PolestarUITalentsMicro = TalentMicroButton, PolestarUIProfessionsMicro = ProfessionMicroButton,
	PolestarUILegacyMicro = LegacyMicroButton, PolestarUIWorldMapMicro = QuestLogMicroButton, PolestarUIGuildMicro = GuildMicroButton,
	PolestarUICollectionsMicro = CollectionsMicroButton, PolestarUIGroupFinderMicro = LFDMicroButton }
local doors = {}
for name, micro in pairs(DOORS) do if _G[name] then doors[_G[name]] = micro end end
local function put(x, y, step)
	for i, m in ipairs(stub.microButtons) do m.x, m.y = x + (i - 1) * (step or 27), y end
end
local function near(p, q) return math.abs(p - q) < 1e-6 end
local function off()
	for d, m in pairs(doors) do
		local k = m:GetEffectiveScale() / UIParent:GetEffectiveScale()
		local _, rel, _, x, y = d:GetPoint(1)
		if rel ~= UIParent or not near(x, m:GetLeft() * k) or not near(y, m:GetBottom() * k) or not near(d:GetWidth(), m:GetWidth() * k) or not near(d:GetHeight(), m:GetHeight() * k)
			or d:GetFrameStrata() ~= m:GetFrameStrata() or d:GetFrameLevel() <= m:GetFrameLevel() then return d:GetName() end
	end
	return nil
end
local n = 0
for _ in pairs(doors) do n = n + 1 end
assert(n >= 2 and doors[o] == b, "too few doors to test: " .. n)
-- Moved with no event (the vehicle bar takes the menu): over the buttons in the next frame.
put(300, 10)
stub.advance(0.05)
assert(not off(), "did not follow the menu moved: " .. tostring(off()))
-- Another order or spacing, a Size (Edit Mode's), another layer.
for i = 1, #stub.microButtons do -- each button in turn the one that stays
	for _, step in ipairs({ 27, -27 }) do
		put(300 - (i - 1) * step, 10, step)
		stub.advance(0.05)
		assert(not off(), "did not follow the order: " .. tostring(off()))
	end
end
stub.editMicroMenu({ size = 75 })
stub.advance(0.05)
assert(near(MicroMenu:GetScale(), 0.75) and not off(), "did not follow the scale: " .. tostring(off()))
MicroMenu.scale = 0.85 -- the vehicle bar's, no event
stub.advance(0.05)
assert(not off(), "did not follow a scale with no event: " .. tostring(off()))
for _, m in ipairs(stub.microButtons) do m.strata = "DIALOG" end
stub.advance(0.05)
assert(not off(), "did not follow the layer: " .. tostring(off()))
-- A greyed button is the game's (its tooltip says why); the menu hidden takes them all.
stub.microDisable(b)
stub.advance(0.05)
assert(not o:IsShown(), "an overlay over a greyed button")
b:Enable()
b:SetAlpha(1) -- the mixin's OnEnable
stub.advance(0.05)
assert(o:IsShown(), "no overlay on the button enabled again")
UIParent.Hide(MicroMenu)
stub.advance(0.05)
for d in pairs(doors) do assert(not d:IsShown(), d:GetName() .. " over a hidden menu") end
UIParent.Show(MicroMenu)
stub.advance(0.05)
for d in pairs(doors) do assert(d:IsShown(), d:GetName() .. " not back with the menu") end
-- In Edit Mode, each frame of a drag.
stub.enterEditMode()
for x = 310, 330, 10 do
	put(x, 40)
	stub.advance(0.05)
	assert(not off(), "behind the drag: " .. tostring(off()))
end
stub.exitEditMode()
stub.advance(0.05)
-- Widget calls made by one of our files during fn, whoever else runs.
local function calls(file, fn)
	local n, was = 0, {}
	for k, f in pairs(stub.Methods) do
		was[k] = f
		stub.Methods[k] = function(...)
			if (debug.getinfo(2, "S").source or ""):find(file, 1, true) then n = n + 1 end
			return f(...)
		end
	end
	fn()
	for k, f in pairs(was) do stub.Methods[k] = f end
	return n
end
-- At rest a few reads a door, no call on an overlay.
local touched = 0
for d in pairs(doors) do
	for _, k in ipairs({ "SetPoint", "ClearAllPoints", "SetSize", "Show", "Hide", "SetShown", "SetFrameStrata", "SetFrameLevel" }) do
		local f = d[k]
		rawset(d, k, function(...) touched = touched + 1; return f(...) end)
	end
end
local idle = calls("Doors.lua", function() stub.advance(0.5) end) / 10
assert(idle <= 2 * n + 5 and touched == 0, "at rest: " .. idle .. " calls a frame for " .. n .. " doors, " .. touched .. " on the overlays")
-- A change in a fight: nothing runs in it, all placed as it ends.
stub.fire("PLAYER_REGEN_DISABLED")
stub.inCombat = true
put(500, 80)
MicroMenu.scale = 1
stub.fire("EDIT_MODE_LAYOUTS_UPDATED")
assert(calls("Doors.lua", function() stub.advance(0.5) end) == 0 and touched == 0 and off(), "the doors' driver runs in a fight")
stub.inCombat = false
stub.fire("PLAYER_REGEN_ENABLED")
stub.advance(0.05)
assert(not off(), "a change made in a fight not placed after it: " .. tostring(off()))
-- As drawn before.
for _, m in ipairs(stub.microButtons) do m.x, m.y, m.strata = nil, nil, nil end
stub.editMicroMenu({ size = 100 })
stub.advance(1) -- the fight's fade gone
