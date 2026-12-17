--@ title: Settings: the Bags in Polestar's Move frames, placed through our saved place
--@ roots: PolestarUIBags
--@ stubs: stub_npc.lua, stub_bags.lua
-- Polestar's movers (absent in the preview, which loads only Polestar's Core and Theme): a stand-in records the registration. Docked (the default), no box; unlocked (Lock bags off), Move frames and the header place it.
local spec
Polestar.Movers = { Register = function(s) spec = s; return true end }
PolestarUI.Show("bags")
assert(spec and spec.key == "PolestarUIBags" and spec.label == "Bags", "no mover for the bags")
assert(spec.frame() == PolestarUIBags, "mover frame")
-- Docked (the bags' default) Move frames shows no box for it and its header does not drag; unlocked, both place it.
assert(spec.enabled and not spec.enabled(), "a mover box while the bags are docked")
PolestarUI.SetBagsDocked(false)
assert(spec.enabled(), "no mover box once the bags are unlocked")
local point = spec.get()
assert(point == "BOTTOMRIGHT", "default place: " .. tostring(point))
-- A move lands in the layout's places (UIParent's units, ns.Place), as our own drag saves it.
spec.set("TOPLEFT", "BOTTOMLEFT", 200, 700)
local k = PolestarUIBags:GetEffectiveScale() / UIParent:GetEffectiveScale()
local p = { PolestarUI.Placed("PolestarUIBags") }
assert(p[1] == "TOPLEFT" and p[3] == 200 and p[4] == 700, "set not saved")
assert(math.abs(PolestarUIBags.points[1].x - 200 / k) < 1e-6, "set not applied")
local _, _, x, y = spec.get()
assert(math.abs(x - 200) < 0.01 and math.abs(y - 700) < 0.01, "get does not read it back")
spec.reset()
assert(PolestarUI.Placed("PolestarUIBags") == nil and spec.get() == "BOTTOMRIGHT", "reset")
spec.set("TOPLEFT", "BOTTOMLEFT", 300, 600)
-- Dragged by its plain head (the client moves it, StartMoving): dropped, the new place is saved.
local f = PolestarUIBags
stub.RunScript(f.Header, "OnDragStart")
assert(f.psDragging, "the head did not pick it up")
-- Where the client's StartMoving left it (the stub does not move frames).
f.GetLeft, f.GetTop = function() return 380 end, function() return 650 end
stub.RunScript(f.Header, "OnDragStop")
f.GetLeft, f.GetTop = nil, nil
p = { PolestarUI.Placed("PolestarUIBags") }
local _, rel, _, x, y = f:GetPoint(1)
assert(rel == UIParent and x == 380 and y == 650 and not f.psDragging, "the head did not drop it where it was moved")
assert(math.abs(p[3] - x * k) < 1e-6 and math.abs(p[4] - y * k) < 1e-6, "drag not saved")
