--@ title: Settings: our page in Polestar's settings, and Settings... in a window's menu
--@ roots: PolestarUISpellbook, PolestarMenu
--@ stubs: stub_spellbook.lua
-- Settings.lua registers one page (key polestarui) whose controls keep their state in PolestarUIDB through get/set.
local ns = PolestarUI
local controls, sections, in_, subtitle, previews = {}, {}, {}, nil, {}
Polestar.Widgets.OnOptionsRegistered(function(spec)
	if spec.key ~= "polestarui" then return end
	assert(spec.page == "Polestar: UI" and spec.group == "setup", "page or group")
	subtitle = subtitle or spec.subtitle
	sections[spec.tab .. "/" .. spec.section] = true
	if spec.preview then previews[spec.tab] = spec.preview end
	for _, c in ipairs(spec.controls) do
		assert(c.kind == "color" and c.key == "polestarui.missingHealth" or (c.key == nil and ((c.get and c.set) or c.kind == "button")), "a control with a PolestarDB key: " .. tostring(c.label))
		controls[c.label] = c
		in_[spec.section] = in_[spec.section] or {}
		in_[spec.section][c.label] = c
	end
end)
for _, s in ipairs({ "Windows/Windows", "Windows/Docking", "HUD/HUD", "HUD/Frames look", "HUD/Plates look", "Unit frames/Unit frames", "Unit frames/Unit frames look", "Chat/Chat", "Chat/Chat look", "Damage meter/Damage meter look", "Icons/Icons look" }) do
	assert(sections[s], "no section " .. s)
end

-- A window toggle: off and on as /pui does, saved in PolestarUIDB.modules.
local sb = controls["Spellbook"]
assert(sb.get() == true, "spellbook not on")
sb.set(false)
assert(PolestarUIDB.modules.spellbook == false and sb.get() == false, "off not saved")
sb.set(true)
assert(PolestarUIDB.modules.spellbook == true, "on not saved")
-- Refused in combat, as /pui is.
stub.inCombat = true
sb.set(false)
stub.inCombat = false
assert(PolestarUIDB.modules.spellbook == true, "switched in combat")
-- Reset: no saved choice again.
sb.set(nil)
assert(PolestarUIDB.modules.spellbook == nil and sb.get() == true, "reset kept a choice")

-- An NPC window waits for /reload to switch off, and says so.
assert(controls["Gossip"].help:find("after /reload"), "no reload note: " .. controls["Gossip"].help)
assert(not sb.help:find("after /reload"), "reload note on a live window")
-- A HUD module sits on the HUD tab.
assert(controls["Unit frames"] and controls["Chat"], "no HUD toggles")

-- Docking.
local dock = controls["Dock windows"]
dock.set(false)
assert(PolestarUIDB.free == true and not ns.Docked(), "undock not saved")
dock.set(nil)
assert(PolestarUIDB.free == nil and dock.get() == true, "dock reset")

-- The setup page again, first on the Windows tab.
local setup = controls["Set Polestar: UI up again"]
assert(setup and setup.kind == "button" and setup.button == "Setup", "no setup row")
setup.onClick()
assert(PolestarUISetup:IsShown(), "the setup row did not open it")
PolestarUISetup:Hide()

-- The bags' rows (Docking), over PolestarUIDB.bags.
local cats, cols, ilvl, junk = controls["Sort bags into categories"], controls["Bag columns"], controls["Item level on gear"], controls["Sell junk at vendors"]
assert(cats and cols and ilvl and junk and in_["Docking"]["Bag columns"], "no bag rows under Docking")
cats.set(true); cols.set(14); ilvl.set(false); junk.set(true)
local bdb = PolestarUIDB.bags
assert(bdb.view == "categories" and cats.get() and bdb.columns == 14 and cols.get() == 14 and bdb.ilvl == false and bdb.sellJunk == true, "bag rows not saved")
cats.set(false)
assert(bdb.view == "grid", "categories not off")

-- Every row's reset (Polestar calls set(nil), a section's reset one row after the other): its default again, live.
-- Not the module switches (above); a look's rows are greyed here and write nothing.
for section, rows in pairs(in_) do
	for label, c in pairs(section ~= "Windows" and section ~= "HUD" and rows or {}) do
		if c.set then
			c.set(nil)
			local default, other = c.get(), nil
			if c.kind == "toggle" then other = not default
			elseif c.kind == "slider" then other = default == c.min and c.max or c.min
			else for _, x in ipairs(c.choices()) do if x.value ~= default then other = x.value end end end
			c.set(other)
			assert(c.get() == other or c.disabled and c.disabled(), section .. ", " .. label .. ": not set")
			c.set(nil)
			assert(c.get() == default, ("%s, %s: reset gives %s, not %s"):format(section, label, tostring(c.get()), tostring(default)))
		end
	end
end
for _, k in ipairs({ "Spec icons", "Class colour", "Mark your row" }) do assert(in_["Damage meter"][k].get() == true, k .. " off after a reset") end
assert(ilvl.get() == true and cols.get() == 11 and in_["Damage meter"]["Text size"].get() == 100 and in_["Damage meter"]["Whole window opacity"].get() == 100, "a reset is not the default")
assert(PolestarUIDB.bags == bdb, "a bags reset lost the other bag options")

-- The HUD's look, per group: Polestar's by default (each value row greyed, showing Polestar's); "Override" seeds the group's own from Polestar's, which then rule it alone; reset follows again.
local H, T, icons, frames = ns.HUD, Polestar.Theme, in_["Icons look"], in_["Frames look"]
local override = icons["Override Polestar's look"]
assert(override.get() == false and icons["Border"].disabled() and icons["Background"].disabled() and icons["Window shadow"].disabled(), "the Icons rows are not greyed while following")
assert(icons["Background"].get() == math.floor(T.GroundAlpha() * 100 + 0.5) and H.GroundAlpha(H.ICONS) == T.GroundAlpha(), "following does not show Polestar's opacity")
for _, k in ipairs({ "Window border", "Border", "Border colour", "Accent border", "Hairlines", "Window shadow", "Shadow strength", "Background" }) do
	assert(icons[k] and frames[k] and in_["Plates look"][k], "no " .. k .. " row in every group")
end
override.set(true)
local o = PolestarUIDB.hudLook.icons
assert(o.override and o.borderSize == 1 and o.border == true and o.shadow == true and o.ground == T.GroundAlpha() and not icons["Border"].disabled(), "the override did not start from Polestar's look")
icons["Border"].set(3)
icons["Background"].set(25)
icons["Border colour"].set("white")
icons["Window shadow"].set(false)
assert(o.borderSize == 3 and o.ground == 0.25 and o.borderColor == "white" and o.shadow == false and icons["Shadow strength"].disabled(), "the Icons rows did not save")
assert(H.GroundAlpha(H.ICONS) == 0.25 and select(6, H.Edge(H.ICONS)) == 3 and H.ShadowColor(H.ICONS) == nil, "the Icons look does not take its own")
assert(H.GroundAlpha(H.FRAMES) == T.GroundAlpha() and select(6, H.Edge(H.FRAMES)) == 1 and frames["Border"].disabled(), "the Frames look changed with the Icons'")
icons["Border colour"].set("scheme")
assert(o.borderColor == false and icons["Border colour"].get() == "scheme", "the scheme's colour not picked again")
icons["Border"].set(nil)
assert(o.borderSize == 1, "a row's reset is not Polestar's value")
override.set(nil)
assert(not PolestarUIDB.hudLook.icons.override and H.GroundAlpha(H.ICONS) == T.GroundAlpha() and icons["Border"].disabled(), "reset does not follow Polestar again")
override.set(true)
assert(PolestarUIDB.hudLook.icons.ground == 0.25, "the override's own values were lost while following")
override.set(nil)
-- The Icons tab's pinned preview (Polestar's band; a stand-in here): one button of ours in the action
-- bars' paint, laid out and painted again on every Icons look change (each runs Theme.Refresh).
assert(previews.Icons and not previews.HUD and not previews.Windows, "the preview is not the Icons tab's alone")
local hadUI = Polestar.UI
Polestar.UI = { Preview = stub.preview }
local pf = previews.Icons(UIParent)
Polestar.UI = hadUI
assert(pf:Layout(400) == 45 + 32 and pf.Button:GetObjectType() == "Button" and pf.Empty:GetObjectType() == "Button", "the preview is not two buttons at their real size")
local function emblem(b)
	for _, r in ipairs({ b:GetRegions() }) do if r:IsShown() and tostring(r:GetTexture()):find("emblem", 1, true) then return r end end
end
assert(emblem(pf.Empty) and not emblem(pf.Button), "the preview's empty slot has no emblem, or the filled one has")
local laid = pf.laidOut
override.set(true)
icons["Border"].set(2)
assert(pf.laidOut >= laid + 2, "the preview did not repaint on a look change")
override.set(nil)
pf:Hide()
-- The Layout tab's pinned preview: the picked layout's wireframe (LayoutPreview.lua), drawn again on a pick.
assert(previews.Layout, "no layout preview")
local layoutDrop = in_["Screen layout"]["Layout"]
local lf = previews.Layout(UIParent)
local lh = lf:Layout(400)
assert(lh > 0 and lf.Wireframe.psKey == layoutDrop.get(), "the wireframe is not the picked layout")
-- Polestar's page sizes only its width: the height is ours, else the frame has no rect in the client (rule 12).
assert(lf:GetHeight() == lh, "the preview frame has no height of its own")
-- Moved under a panel standing higher (the grouped page's Preview panel): the boxes come back over it on show.
local panel = CreateFrame("Frame", nil, UIParent)
panel:SetFrameLevel(lf:GetFrameLevel() + 40)
local cascaded = stub.cascadeVisibility
stub.cascadeVisibility = true -- as the client: a shown parent shows (OnShow) what it holds
lf:Hide()
lf:SetParent(panel)
lf:Show()
stub.cascadeVisibility = cascaded
assert(lf.Wireframe.psBoxes[1]:GetFrameLevel() > panel:GetFrameLevel(), "the wireframe's boxes stay under the panel")
layoutDrop.set("minimal")
assert(lf.Wireframe.psKey == "minimal" and lf.caption() == "Minimal", "the wireframe did not follow the pick")
local shown = {}
for _, pc in ipairs(lf.Wireframe.psPieces) do shown[pc.id] = pc end
assert(not shown["ActionBar:RightBar1"] and shown["ActionBar:Bar2"].dim and not shown["ActionBar:MainBar"].dim, "Minimal's hidden and in-combat bars")
layoutDrop.set(nil)
lf:Hide()
-- The Frames look's rows as Polestar's page makes them (W.SetDisabledWhen, then psControl): turning the
-- override on enables every row at once (the page re-checks `disabled` on a setting change only), and each
-- row writes the frames group's own value, which the painted edge follows.
local W, rowOf = Polestar.Widgets, {}
local host = CreateFrame("Frame", nil, UIParent)
for label, c in pairs(frames) do
	local w = W.Toggle(host, label, nil, nil, nil, { get = function() return c.get() end, set = c.set })
	W.SetDisabledWhen(w, c.disabled)
	w.psControl = c
	rowOf[label] = w
end
assert(not rowOf["Accent border"]:IsEnabled(), "the Accent border row is not greyed while following")
frames["Override Polestar's look"].set(true)
for label, w in pairs(rowOf) do assert(w:IsEnabled() and not (frames[label].disabled and frames[label].disabled()), label .. " stays greyed with the override on") end
local fo = PolestarUIDB.hudLook.frames
local function edge() local _, r, g, b, a = H.Edge(H.FRAMES); return r, g, b, a end
frames["Border colour"].set("white")
assert(edge() == 1 and select(2, edge()) == 1, "the edge does not take its own colour")
frames["Accent border"].set(true)
local ar, ag, ab = T.Accent()
local er, eg, eb, ea = edge()
assert(fo.borderAccent == true and fo.borderColor == false and frames["Border colour"].get() == "scheme" and er == ar and eg == ag and eb == ab and ea == 0.8, "Accent border did not take the edge over its own colour")
frames["Border colour"].set("gold")
assert(fo.borderAccent == false and not frames["Accent border"].get() and select(2, edge()) == 0.82, "a colour did not turn Accent border off")
frames["Accent border"].set(false)
assert(fo.borderAccent == false, "Accent border off not saved")
frames["Window border"].set(false)
assert(not rowOf["Accent border"]:IsEnabled() and not rowOf["Border"]:IsEnabled() and rowOf["Hairlines"]:IsEnabled(), "the border rows are not greyed with the border off")
assert(not H.Edge(H.FRAMES), "the edge still shows with the border off")
frames["Window border"].set(true)
-- Each slider writes its own key (they once all wrote the last row's, ground).
local ground = fo.ground
frames["Hairlines"].set(50)
assert(fo.hairline == 0.5 and fo.ground == ground and select(5, H.Edge(H.FRAMES)) == 0.5, "Hairlines not painted, or written to another key")
local _, _, _, sa = H.ShadowColor(H.FRAMES)
frames["Shadow strength"].set(50)
assert(fo.shadowStrength == 0.5 and fo.ground == ground and select(4, H.ShadowColor(H.FRAMES)) < sa, "Shadow strength not painted, or written to another key")
frames["Background"].set(40)
assert(fo.ground == 0.4 and fo.hairline == 0.5 and fo.shadowStrength == 0.5 and H.GroundAlpha(H.FRAMES) == 0.4, "the ground not saved")
assert(not PolestarUIDB.hudLook.plates or not PolestarUIDB.hudLook.plates.override, "the Plates look took the Frames override")
frames["Override Polestar's look"].set(nil)
assert(not rowOf["Accent border"]:IsEnabled(), "the rows are not greyed again when following")
host:Hide()
-- Unit frames' options: each group's own look (PolestarUIDB.unitLooks) and size (unitSizes).
local uf = ns.modules.unitframes
assert(not controls["3D portraits"] and not controls["Power text"], "a switch for every frame at once is back")
local portrait = controls["Player frame portrait"]
assert(portrait.get() == false, "portraits on by default")
portrait.set(true)
assert(PolestarUIDB.unitLooks.player.portrait == true and portrait.get() == true and uf.Look("player", "portrait") == true, "portrait not saved")
assert(controls["Target frame portrait"].get() == false, "one group's portrait reached another")
portrait.set(nil)
assert(portrait.get() == false and PolestarUIDB.unitLooks.player == nil, "portrait reset")
-- Round trips with the module.
uf.SetLook("player", "portrait", true)
assert(portrait.get() == true, "page did not see the module's change")
uf.SetLook("player", "portrait", nil)
-- The power bar in percent of the height; a new height keeps the share.
local power, height = controls["Player frame power bar"], controls["Player frame height"]
assert(power.get() == 9 and not select(3, uf.Power("player")), "automatic not shown in percent: " .. tostring(power.get()))
power.set(25)
assert(power.get() == 25 and uf.Power("player") == 0.25, "the power bar not saved")
height.set(100)
assert(height.get() == 100 and power.get() == 25 and select(2, uf.Power("player")) == 25, "the height did not leave the share")
height.set(nil)
power.set(nil)
assert(height.get() == 32 and power.get() == 9 and not select(3, uf.Power("player")), "size reset")

-- Chat history, per character.
local keep = controls["Keep chat across sessions"]
assert(keep.get() == true, "history off by default")
keep.set(false)
assert(PolestarUICharDB.chatNoHistory == true, "history off not saved")
keep.set(nil)
assert(PolestarUICharDB.chatNoHistory == nil and keep.get(), "history reset")
-- Chat fade, account-wide: on by default (at rest the guide window's Transparent look).
local fade = controls["Fade chat when idle"]
assert(fade.get() == true, "chat does not fade by default")
fade.set(false)
assert(PolestarUIDB.chatFade == false and not fade.get(), "chat fade off not saved")
fade.set(nil)
assert(PolestarUIDB.chatFade == nil and fade.get(), "chat fade reset")
local rest, hides, after, stay = controls["Idle opacity"], controls["Chat hides"], controls["Hide after"], controls["Messages stay"]
assert(rest.get() == 0 and not rest.disabled(), "faded opacity not 0 by default, or greyed with the fade on")
fade.set(false) assert(rest.disabled(), "faded opacity not greyed with the fade off") fade.set(nil)
rest.set(35) assert(math.abs(PolestarUIDB.chatRest - 0.35) < 1e-9 and rest.get() == 35, "faded opacity not saved")
rest.set(nil) assert(PolestarUIDB.chatRest == nil and rest.get() == 0, "faded opacity reset")
assert(hides.get() == "idle" and not after.disabled(), "chat hides not In fights and when idle by default")
hides.set("never") assert(PolestarUIDB.chatHides == "never" and after.disabled(), "chat hides not saved, or Hide after not greyed")
hides.set(nil) assert(PolestarUIDB.chatHides == nil and hides.get() == "idle", "chat hides reset")
assert(after.get() == 10) after.set(30) assert(PolestarUIDB.chatIdle == 30 and after.get() == 30, "hide after not saved")
after.set(nil) assert(PolestarUIDB.chatIdle == nil and after.get() == 10, "hide after reset")
assert(stay.get() == 30) stay.set(60) assert(PolestarUIDB.chatLineTime == 60 and ns.modules.chat.Option("chatLineTime") == 60, "messages stay not saved")
stay.set(nil) assert(PolestarUIDB.chatLineTime == nil and stay.get() == 30, "messages stay reset")

-- Settings... in the window's menu (Polestar's UI is absent in the preview: a stand-in) opens our page on the window's tab.
local opened
Polestar.UI = { ShowOptions = function(k) opened = { k } end, Options = { Select = function(k, tab) opened[2], opened[3] = k, tab end } }
ns.Show("spellbook")
PolestarUISpellbook.psMenu:Click()
local row
for _, r in ipairs(PolestarMenu.rows) do if r:IsShown() and r.psItem and r.psItem.icon == "gear" then row = r end end
assert(row, "no Settings... row")
row.psItem.onClick()
assert(opened and opened[1] == "polestarui" and opened[3] == "Windows", "page not opened on its tab")
-- Bare /pui opens the page, with Polestar hidden too (the window is on its layer); its subtitle carries the version.
opened = nil
-- A stand-in hidden state (the real one would redraw Polestar's frames in this scene).
local hidden, realHidden, realSet = true, Polestar.Hidden, Polestar.SetHidden
Polestar.Hidden, Polestar.SetHidden = function() return hidden end, function(on) hidden = on end
SlashCmdList.POLESTARUI("")
Polestar.Hidden, Polestar.SetHidden = realHidden, realSet
assert(opened and opened[1] == "polestarui", "bare /pui did not open the settings")
assert(not hidden, "settings opened under Polestar's hidden layer")
assert((subtitle or ""):find("^Version %S"), "no version subtitle: " .. tostring(subtitle))
PolestarUISpellbook.psMenu:Click()
