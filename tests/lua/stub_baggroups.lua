-- The Bag groups window's client (Modules/BagGroups.lua): load after
-- stub_bags.lua. The game's link insert (ChatFrameUtil.InsertLink: with no
-- chat line open it puts the link nowhere, as stub_macros.lua's), an edit
-- box's cursor (at its end, as after typing) and item links the client may
-- not have yet: stub.itemLinks[id] is the link C_Item.GetItemInfo gives (nil:
-- not cached; C_Item.RequestLoadItemDataByID records the ask in
-- stub.itemAsked[id], and the scene fires GET_ITEM_INFO_RECEIVED itself).

ChatFrameUtil = ChatFrameUtil or {}
ChatFrameUtil.GetActiveWindow = ChatFrameUtil.GetActiveWindow or function() return stub.chatWindow end
ChatFrameUtil.InsertLink = ChatFrameUtil.InsertLink or function(link)
	if stub.chatWindow then stub.chatText = link return true end
	return false
end

local B = stub.Methods
B.GetCursorPosition = B.GetCursorPosition or function(self) return self.cursorAt or #(self.text or "") end

stub.itemLinks, stub.itemAsked = {}, {}
local itemInfo = C_Item.GetItemInfo
function C_Item.GetItemInfo(item, ...)
	local id = tonumber(item) or tonumber(tostring(item):match("item:(%d+)"))
	if id and stub.itemLinks[id] then return stub.itemLinks[id]:match("%[(.-)%]"), stub.itemLinks[id] end
	if id and stub.items[id] then return nil end -- known to the bags (GetItemInfoInstant), not cached
	if itemInfo then return itemInfo(item, ...) end
end
function C_Item.RequestLoadItemDataByID(id) stub.itemAsked[id] = true end
