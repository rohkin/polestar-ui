--@ title: Bags: item level and junk
--@ roots: PolestarUIBags
--@ stubs: stub_bags.lua
-- Weapons and armor show their item level in the slot's top left (read clean, by link; nothing else, and none under 2); a grey item shows a coin in the top right, unless a quest needs it or it sells for nothing. Neither is written on the stock template: our own text and texture. The item level setting (PolestarUIDB.bags.ilvl) takes it away. Polestar's marks come through Polestar.API.PaintBagButton: a grey a quest needs wears its quest mark, no coin. Shown last: the levels, coins and the mark in the bags' grid.
stub.items = { [101] = { 4, "INVTYPE_CHEST", 58 }, [105] = { 2, "INVTYPE_WEAPON", 60 }, [106] = { 4, "INVTYPE_SHIRT", 1 }, [107] = { 7 } }
stub.bags = {
	[0] = { { 132627, 3, 1, false, { id = 101 } }, { 135274, 2, 1, false, { id = 105 } }, { 135022, 1, 1, false, { id = 106 } }, { 132889, 1, 20, false, { id = 107 } },
		{ 133784, 0, 3 }, { 134939, 0, 1, false, { quest = { isQuestItem = true } } }, { 134400, 0, 1, false, { noValue = true } }, { 133784, 0, 2 } },
	[1] = {}, [2] = {}, [3] = {}, [4] = {}, [5] = {}, [-2] = {},
}
stub.newItems = {}
local function well(slot)
	for i = 1, 200 do
		local w = _G["PolestarUIBagsItem" .. i]
		if not w then return end
		if w.psBag == 0 and w.psSlot == slot then return w end
	end
end
-- Polestar's marks (Polestar.API.PaintBagButton): the scenes load only its Core and Theme, so its quest-marks
-- painter is stood in for, as Quests/BagMarks.lua draws it (16 px, top right, OVERLAY 3); slot 8's grey (item
-- 2008) is one a quest needs, so it wears the mark and no coin.
local marks, handed = {}, {}
Polestar.API.IsItemNeeded = function(id) return id == 2008 end
Polestar.BagSlots.Painter("quest-marks", function(b, view, id)
	handed[b] = (handed[b] or 0) + 1
	if id == 2008 and not marks[b] then
		marks[b] = b:CreateTexture(nil, "OVERLAY", nil, 3)
		marks[b]:SetSize(16, 16)
		marks[b]:SetPoint("TOPRIGHT", b, "TOPRIGHT", 0, 0)
		marks[b]:SetTexture("Interface/GossipFrame/ActiveQuestIcon")
	end
	if marks[b] then marks[b]:SetShown(id == 2008) end
end)
stub.pressKey("B")
local function lvl(slot) return tostring(well(slot).psIlvl:GetText() or "") end
assert(lvl(1) == "58" and lvl(2) == "60", "gear levels: " .. lvl(1) .. ", " .. lvl(2))
assert(lvl(3) == "" and lvl(4) == "" and lvl(5) == "", "a level on a shirt, a trade good or junk")
assert(well(5).psJunk:IsShown(), "no coin on a grey item")
assert(not well(6).psJunk:IsShown() and not well(7).psJunk:IsShown() and not well(1).psJunk:IsShown(), "a coin on a quest grey, a worthless grey or gear")
assert(marks[well(8)] and marks[well(8)]:IsShown() and not well(8).psJunk:IsShown(), "no Polestar mark on the needed grey, or a coin")
assert(not marks[well(5)] and handed[well(5)] == 1, "a mark on junk, or not handed over once")
-- Painted again only when the slot's item changes.
stub.fire("BAG_UPDATE_DELAYED")
assert(handed[well(5)] == 1, "handed over again with nothing changed")
-- Off: no levels.
PolestarUIDB.bags.ilvl = false
PolestarUI.BagsRefresh()
assert(lvl(1) == "" and lvl(2) == "", "levels left on")
PolestarUIDB.bags.ilvl = true
PolestarUI.BagsRefresh()
assert(lvl(2) == "60", "levels not back")
stub.assertNoErrors()
