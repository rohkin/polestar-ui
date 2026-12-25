-- Polestar's Move frames and Edit Mode's layouts, for Movers.lua's scenes.
-- The preview loads only Polestar's Core and Theme, so Polestar.Movers is a
-- stand-in, set as Polestar loads (before our modules register):
--   stub.movers.specs[key]   each registered spec; stub.movers.open: a session up;
--   stub.movers.unlocks      how many sessions began; stub.movers.refreshes: Movers.Refresh calls
--   PolestarMovers           the mode's root frame, shown while a session is up (made on the first unlock)
--   stub.polestarFiles       fns run as Polestar loads, after the stand-in is set; in one of them
--   stub.loadPolestar(addon, file)  runs a file of Polestar's checkout as that addon (stub_movers_real.lua, stub_gamemenu.lua)
-- Edit Mode's layouts (EditModeManagerFrame:GetActiveLayoutInfo, read only):
--   stub.layouts             { layoutName, layoutType } (0 preset, 1 account, 2 character)
--   stub.activeLayout        its index; nil until Edit Mode has loaded them (as at login)
--   stub.switchLayout(i)     the active layout changes, then EDIT_MODE_LAYOUTS_UPDATED
--   stub.dragPlace(key, dx, dy)  Move frames drags key's box by (dx, dy), UIParent's units
--   stub.placeOf(frame)      its first point's offsets in UIParent's units: point, x, y

-- As Polestar's: its core's Unlock loads the mode (Polestar_Options, on demand;
-- ADDON_LOADED) which puts its own Unlock in place, then runs that one; the
-- mode's root frame (PolestarMovers, built on the first unlock) shows while
-- the boxes do.
stub.movers = { specs = {}, open = false, unlocks = 0 }
local Movers
local function unlock(_, opts)
	if InCombatLockdown() then return false end
	if not PolestarMovers then
		-- On Polestar's layer, as its own. Under a hidden layer the client runs no OnShow/OnHide
		-- when the root shows or hides, only its shown state changes.
		local root = CreateFrame("Frame", "PolestarMovers", PolestarUIParent or UIParent)
		root:Hide()
		for name, shown in pairs({ Show = true, Hide = false }) do
			local method = root[name]
			root[name] = function(self, ...)
				if self:GetParent():IsVisible() then return method(self, ...) end
				self.shown = shown
			end
		end
	end
	stub.movers.open, stub.movers.unlocks = true, stub.movers.unlocks + 1
	stub.movers.back = opts and opts.back
	PolestarMovers:Show()
	return true
end
Movers = {
	Register = function(s) stub.movers.specs[s.key] = s; return true end,
	Unlock = function(...)
		if InCombatLockdown() then return false end
		Movers.Unlock = unlock
		stub.addonLoaded("Polestar_Options")
		return Movers.Unlock(...)
	end,
	Lock = function()
		if not stub.movers.open then return end
		stub.movers.open = false
		PolestarMovers:Hide()
		local back = stub.movers.back
		stub.movers.back = nil
		if back then back() end
	end,
	Refresh = function() stub.movers.refreshes = (stub.movers.refreshes or 0) + 1 end,
	IsUnlocked = function() return stub.movers.open end,
}

stub.polestarFiles = {}
local checkout = package.path:match(";([^;]+)[/\\]tests[/\\]lua/%?%.lua")
function stub.loadPolestar(addon, file)
	local path = checkout .. "/addon/" .. addon .. "/" .. file
	stub.addonSources["@" .. path] = addon
	assert(loadfile(path))(addon, Polestar)
end

local loaded = stub.addonLoaded
function stub.addonLoaded(name)
	if name == "Polestar" then
		Polestar.Movers = Movers
		for _, fn in ipairs(stub.polestarFiles) do fn() end
	end
	return loaded(name)
end

Enum.EditModeLayoutType = { Preset = 0, Account = 1, Character = 2, Server = 3 }
stub.layouts = {
	{ layoutName = "Modern", layoutType = 0 },
	{ layoutName = "Classic", layoutType = 0 },
	{ layoutName = "Raid", layoutType = 1 },
	{ layoutName = "Mine", layoutType = 2 },
}
function EditModeManagerFrame:GetActiveLayoutInfo()
	return stub.activeLayout and stub.layouts[stub.activeLayout] or nil
end

function stub.switchLayout(i)
	stub.activeLayout = i
	stub.fire("EDIT_MODE_LAYOUTS_UPDATED")
	stub.advance(0.05)
end

-- As Polestar's mode drags a box: its place (get) moved by (dx, dy) and handed
-- to set (the stub's frames do not resolve anchors into a rect).
function stub.dragPlace(key, dx, dy)
	local s = stub.movers.specs[key]
	local point, rel, x, y = s.get()
	s.set(point, rel, x + dx, y + dy)
end

function stub.placeOf(f)
	local p = f.points[1]
	local k = f:GetEffectiveScale() / UIParent:GetEffectiveScale()
	return p.point, p.x * k, p.y * k
end
