--@ title: Damage meter: the guide window's head
--@ roots: DamageMeter
--@ stubs: stub_damagemeter.lua
-- The meter's head as the guide window's (the player's pick, 2026-12-16: "this doesn't look like the guide window"): no header band or rim (whatever Polestar's own settings), the guide's divider as the rule under the header strip, the glyphs in the accent (the guide's are gold), the session letter a gold label with no pill, every text plain (no outline). Round it the ground's window shadow. Switched off, nothing of ours is left.
local T = Polestar.Theme
local function near(a, b) return math.abs(a - b) < 1e-6 end
stub.damage({
	{ name = "Garrosh", class = "WARRIOR", amount = 412000 },
	{ name = "Anduin", class = "PRIEST", amount = 318000 },
	{ name = "Jaina", class = "MAGE", amount = 96000, me = true },
})
stub.advance(0.1)
local w = DamageMeterSessionWindow1
local c = w.MinimizeContainer
-- Our shown textures on the container whose file is `file` (in `layer`).
local function art(file, layer)
	local out = {}
	for _, r in ipairs({ c:GetRegions() }) do
		local t = r.GetTexture and tostring(r:GetTexture())
		if t and t:find("Polestar") and t:sub(-#file - 1) == "\\" .. file and r:IsShown() and (not layer or r:GetDrawLayer() == layer) then out[#out + 1] = r end
	end
	return out
end
-- No band, no rim, whatever Polestar's settings say (the guide window has none); the ground's window shadow round it.
local function head() return #art("band") + #art("band-stars") + #art("white", "OVERLAY") end
assert(head() == 0 and #art("shadow") == 16, "the meter wears a band or rim, or has no shadow")
Polestar.Set("ui.band", true)
Polestar.Set("ui.rim", true)
stub.advance(0.3)
assert(head() == 0, "Polestar's band or rim reached the meter")
Polestar.Set("ui.band", nil)
Polestar.Set("ui.rim", nil)
-- Under the header strip, the guide window's rule (the divider wash).
local rule
for _, r in ipairs({ c:GetRegions() }) do local l, sub = r:GetDrawLayer(); if l == "BORDER" and sub == 7 and r:IsShown() then rule = r end end
local dr, dg, db = T.Wash("divider")
local rr, rg, rb = rule:GetVertexColor()
assert(rule and near(rr, dr) and near(rg, dg) and near(rb, db), "the rule under the header is not the guide's divider")
-- The glyphs gold (the accent), the session letter a gold label, every header text plain (no outline), as the guide window's.
local ar, ag, ab = T.Accent()
for _, b in ipairs({ w.MinimizeButton, w.SettingsDropdown, w.DamageMeterTypeDropdown }) do
	for _, r in ipairs({ b:GetRegions() }) do
		if r.layer == "ARTWORK" and r.sublayer == 7 then
			local x, y, z = r:GetVertexColor()
			assert(near(x, ar) and near(y, ag) and near(z, ab), "a header glyph is not gold")
		end
	end
end
for _, fs in ipairs({ w.SessionTimer, w.DamageMeterTypeDropdown.TypeName, w.SessionDropdown.SessionName }) do
	assert(select(3, fs:GetFont()) == "", "a header text is outlined")
end
assert(w.SessionDropdown.SessionName:GetFont() == (T.FontSpec("label")) and select(1, w.SessionDropdown.SessionName:GetTextColor()) == ar, "the session letter is not a gold label")
-- No pill round the session letter: nothing of ours on its button but the letter.
for _, r in ipairs({ w.SessionDropdown:GetRegions() }) do
	assert(r.kind == "FontString" or r:GetAlpha() == 0 or not r:IsShown(), "a pill or box shows round the session letter")
end
-- Switched off: nothing of ours on the container; on again, back.
PolestarUI.Switch("damagemeter", false)
stub.advance(0.1)
for _, r in ipairs({ c:GetRegions() }) do
	assert(r == c.Background or r.kind == "FontString" or not r:IsShown(), "a texture of ours still shows on the window")
end
PolestarUI.Switch("damagemeter", true)
stub.advance(0.1)
assert(head() == 0 and #art("shadow") == 16, "not back when on again")
stub.assertNoErrors()
