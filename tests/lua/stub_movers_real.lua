-- Polestar's own Move frames in place of stub_movers.lua's stand-in (after it):
-- core's door (Polestar/UI/Movers.lua), and the mode itself
-- (Polestar_Options/UI/Movers.lua) loaded by the first call that needs it, as
-- the game does. For what the stand-in has none of: boxes, Rect, MoveTo,
-- Reset, HideBox, Revert. stub.movers.specs, .open and stub.dragPlace stay empty.
--   stub.boxClick(key, button?)  a press let go on key's box (default: the right button)

table.insert(stub.polestarFiles, function()
	Polestar.UI = Polestar.UI or {}
	stub.loadPolestar("Polestar", "UI/Movers.lua")
	local loaded = false
	function Polestar.UI.LoadOptions()
		if loaded then return true end
		loaded = true
		Polestar.DB().moversHint = true -- its first-time callout, seen
		stub.loadPolestar("Polestar_Options", "UI/Movers.lua")
		stub.addonLoaded("Polestar_Options")
		return true
	end
end)

function stub.boxClick(key, button)
	stub.RunScript(Polestar.Movers.Box(key), "OnMouseUp", button or "RightButton")
end
