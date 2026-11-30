--@ title: Auction House: a long list
--@ roots: PolestarUIAuction
--@ stubs: stub_npc.lua, stub_auction.lua
-- A long list is virtual: 500 results make only the rows the view holds (and one more), the scroll child as tall as all of them, the header row fixed over them; a scroll fills those rows again from the results at the new place. An item's info come in repaints only its rows, not the page. Near the end the next page is asked for and its rows added keep the place; a page request the client dropped is asked again once its throttle is ready. An item opened and Back (or the Buy tab) returns to the results where they were scrolled to. A new search starts at the top. Shown last: the list scrolled to result 201.
local T = Enum.PlayerInteractionType
local base = stub.browse
stub.browse = {}
for i = 1, 500 do
	local b = base[(i - 1) % 4 + 1]
	stub.browse[i] = { b[1], i, 100 + i, b[4] }
end
-- Krol Blade's info not in yet.
stub.ahPending[2244] = true
stub.interact(T.Auctioneer)
local f = PolestarUIAuction
local function search(text)
	f.Search:SetText(text)
	stub.RunScript(f.Search, "OnTextChanged", true)
	stub.RunScript(f.Search, "OnEnterPressed")
	stub.advance(0)
end
local function made()
	local n = 0
	for _, r in ipairs({ f.Body:GetChildren() }) do if rawget(r, "Cells") then n = n + 1 end end
	return n
end
local function shown()
	local out = {}
	for _, r in ipairs({ f.Body:GetChildren() }) do if rawget(r, "Cells") and r:IsShown() then out[#out + 1] = r end end
	table.sort(out, function(a, b) return a.psIndex < b.psIndex end)
	return out
end
local function scrollTo(y)
	f.Scroll:SetVerticalScroll(y)
	stub.RunScript(f.Scroll, "OnVerticalScroll", y)
end
search("")
local pool = math.ceil(f.psListH / 48) + 1
assert(tostring(f.Subtitle:GetText()):find("500 results", 1, true), "not the long list: " .. tostring(f.Subtitle:GetText()))
assert(#shown() == pool and made() <= pool + 2, ("%d rows made, %d shown for 500 results (the view holds %d)"):format(made(), #shown(), pool))
-- The header row stays over the list: in the shell's fixed slot, not the scroll child.
local head
for _, h in ipairs({ f.psFixed:GetChildren() }) do if rawget(h, "Arrow") and h:IsShown() then head = h end end
assert(head and f.psPreviewH > 0, "the header row not fixed over the list")
local top = select(5, shown()[1]:GetPoint(1))
assert(f.Scroll.psContent == -top + 500 * 48 + 24, "the scroll child not as tall as every result")

-- A scroll: the same rows, filled from result 201 on, placed where it lies.
scrollTo(-top + 200 * 48)
local r = shown()
assert(made() <= pool + 2 and r[1].psIndex == 201 and tostring(r[1].Cells[1].Text:GetText()) == "201", "the scroll did not refill from 201")
assert(select(5, r[1]:GetPoint(1)) == top - 200 * 48 and tostring(r[2].Cells[1].Text:GetText()) == "202", "a refilled row's place or data")

-- An item's info come in: only its rows are filled again, no page repaint.
local krol
for _, x in ipairs(r) do if x.psKey.itemID == 2244 then krol = x end end
assert(tostring(krol.Name:GetText()) == "", "a name before its info came in")
local painted, titled = 0, 0
local paintItem, shellTitle = PolestarUI.PaintItem, Polestar.Widgets.ShellTitle
PolestarUI.PaintItem = function(...) painted = painted + 1; return paintItem(...) end
Polestar.Widgets.ShellTitle = function(...) titled = titled + 1; return shellTitle(...) end
stub.ahPending[2244] = nil
stub.fire("ITEM_KEY_ITEM_INFO_RECEIVED", 2244)
stub.advance(0)
local krols = 0
for _, x in ipairs(r) do if x.psKey.itemID == 2244 then krols = krols + 1 end end
PolestarUI.PaintItem, Polestar.Widgets.ShellTitle = paintItem, shellTitle
assert(painted == krols and titled == 0, ("%d rows painted for %d of the item, the band %d times"):format(painted, krols, titled))
assert(tostring(krol.Name:GetText()) == "Krol Blade (40)", "the name not filled in: " .. tostring(krol.Name:GetText()))

-- An item opened, then Back: the results where they were.
local at = f.Scroll:GetVerticalScroll()
shown()[1]:Click()
assert(f.Scroll:GetVerticalScroll() == 0 and tostring(f.Title:GetText()) ~= "Browse", "the item not opened at its top")
f.footerButtons.left[1]:Click()
assert(f.Scroll:GetVerticalScroll() == at and shown()[1].psIndex == 201, "Back did not return to the place: " .. f.Scroll:GetVerticalScroll())
-- The Buy tab from an item: the same.
shown()[1]:Click()
f.tabButtons[1]:Click()
assert(tostring(f.Title:GetText()) == "Browse" and f.Scroll:GetVerticalScroll() == at and shown()[1].psIndex == 201, "the Buy tab did not show the results where they were")

-- Near the end: the next page asked for once; the client drops it (its
-- throttle): asked again once the throttle is ready; its rows added, the place kept.
stub.morePages, stub.moreAsked = 1, 0
stub.moreBrowse = { { 2589, 9999, 50, 7 } }
stub.dropMore = true
local near = -top + 480 * 48
scrollTo(near)
stub.advance(0)
scrollTo(near + 1)
assert(stub.moreAsked == 1, "the next page asked for more than once: " .. stub.moreAsked)
stub.dropMore = false
stub.fire("AUCTION_HOUSE_THROTTLED_SYSTEM_READY")
stub.advance(0)
assert(stub.moreAsked == 2 and tostring(f.Subtitle:GetText()):find("501 results", 1, true), "the dropped page not asked for again, or not added")
assert(f.Scroll:GetVerticalScroll() == near + 1 and shown()[1].psIndex == 481, "the place not kept as rows were added")
stub.moreBrowse = nil

-- A new search starts at the top.
search("")
assert(f.Scroll:GetVerticalScroll() == 0 and shown()[1].psIndex == 1, "a new search not at the top")
scrollTo(-top + 200 * 48)
