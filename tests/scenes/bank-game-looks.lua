--@ title: Bank: the game's looks
--@ roots: PolestarUIBank
--@ stubs: stub_npc.lua, stub_bank.lua
-- In the game's looks (Forever's), the guide panel keeps its plain head over the skin's frame: the close and the gold glyphs in it, the search in the head.
Polestar.Set("ui.skin", "forever")
stub.interact(Enum.PlayerInteractionType.Banker)
local f = PolestarUIBank
assert(f:IsShown() and f.Close:IsShown() and f.psFind:IsShown() and f.Search:GetParent() == f.Header and f.Header:GetFrameLevel() > f:GetFrameLevel() + 40, "not the game's looks")
