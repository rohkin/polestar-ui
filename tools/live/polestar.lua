-- npm run live run tools/live/polestar.lua [settings|guides|all] [deep] timeout=600: Polestar's own windows, the
-- reference ours are built to match. Every page and tab of its settings window (ours, "polestarui", among them)
-- and every section of its guides window, each as a picture cut to the window plus an audit of its text.
-- deep: on each also every widget's tooltip (the first pictured).
-- Pictures: polestar-settings-<page>-<tab>.png, polestar-guides-<section>.png.
-- Only Polestar's own calls that its slash commands and our ShowSettings make; the windows are put back as found.
local which, deep = ...
if which == "deep" then which, deep = nil, "deep" end
if which == "all" then which = nil end

local UI = Polestar and Polestar.UI
if not UI then error("Polestar is not loaded", 0) end
if InCombatLockdown() then error("in combat: windows do not open", 0) end
if Polestar.Hidden and Polestar.Hidden() then Polestar.SetHidden(false) end -- its windows sit on its layer (Settings.lua does the same)

local function slug(s) return (tostring(s or ""):lower():gsub("[^%w]+", "-"):gsub("^%-+", ""):gsub("%-+$", "")) end

local n, hovered, tips = 0, 0, 0
local hidBy -- the first stack that hid a window mid-pass (login popups close Polestar's windows)
local function watch(f)
	if f and not f.psLiveWatch then
		f.psLiveWatch = true
		f:HookScript("OnHide", function() if keep.passing and not hidBy then hidBy = debugstack(2, 6, 0) end end)
	end
end
local function look(label, f, reopen)
	wait(0.5)
	if f and not f:IsShown() and reopen then
		out(label .. ": window was closed, reopening" .. (hidBy and ("\n" .. hidBy) or ""))
		hidBy = nil
		reopen(); wait(0.5)
	end
	if not (f and f:IsShown()) then check(false, label .. ": not shown"); return end
	check(shot(label, f), label .. ": no picture")
	audit(f, label)
	n = n + 1
	if deep then
		local h, t = probe(label, f)
		hovered, tips = hovered + h, tips + t
	end
end

-- The settings window: Polestar_Options loads on its first open (UI.ShowOptions is a loader stub until then).
if not which or which == "settings" then
	UI.ShowOptions()
	wait(0.5)
	local O, win = UI.Options, PolestarOptions
	if not (O and O.Pages and O.Select and win) then
		check(false, "settings: Polestar_Options did not load (UI.Options.Pages missing)")
	else
		watch(win); keep.passing = true
		local layout = O.Grouped and O.Grouped.On and O.Grouped.On() and "grouped" or "classic"
		local pages = O.Pages()
		out(("settings: %d pages, %s layout"):format(#pages, layout))
		for _, p in ipairs(pages) do
			local tabs = #p.tabs > 0 and p.tabs or { "" }
			for _, t in ipairs(tabs) do
				if InCombatLockdown() then win:Hide(); error("combat started at settings " .. p.key, 0) end
				local ok, err = pcall(O.Select, p.key, t ~= "" and t or nil)
				local label = "polestar-settings-" .. slug(p.key) .. (t ~= "" and #tabs > 1 and "-" .. slug(t) or "")
				if ok then look(label, win, function() UI.ShowOptions(); O.Select(p.key, t ~= "" and t or nil) end) else check(false, label .. ": " .. tostring(err)) end
			end
		end
		keep.passing = false
		win:Hide()
	end
end

-- The guides window: its rail's sections, Guides first.
if not which or which == "guides" then
	local ok, err = pcall(UI.ShowPicker)
	local P, win = UI.Picker, PolestarPicker
	if not ok then
		check(false, "guides: " .. tostring(err))
	elseif not (P and P.Sections and P.ShowSection and win) then
		check(false, "guides: no sections to walk (UI.Picker.Sections missing)")
	else
		watch(win); keep.passing = true
		local was = P.Section()
		local list = P.Sections()
		out(("guides: %d sections"):format(#list))
		for _, s in ipairs(list) do
			if InCombatLockdown() then win:Hide(); error("combat started at guides " .. s.key, 0) end
			local label = "polestar-guides-" .. slug(s.key)
			local ok2, err2 = pcall(P.ShowSection, s.key)
			if ok2 then look(label, win, function() UI.ShowPicker(); P.ShowSection(s.key) end) else check(false, label .. ": " .. tostring(err2)) end
		end
		pcall(P.ShowSection, was)
		keep.passing = false
		win:Hide()
	end
end

out(n .. " pages shot" .. (deep and (", %d widgets hovered, %d tooltips"):format(hovered, tips) or ""))
