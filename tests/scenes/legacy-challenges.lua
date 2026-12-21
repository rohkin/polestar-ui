--@ title: Legacy: Challenges
--@ roots: PolestarUILegacy
--@ stubs: stub_legacy.lua
-- The achievements key opens Challenges on the class's category; the categories fold under their groups at any depth, in the client’s order with children named first (the class one open), only those the client shows, no icons; a click unfolds a challenge's objectives, shift-click links it (chat open) or tracks it; the filter menu (under the search in its dropdown) at the tab row's end hides the incomplete ones (one earned on another character among them).
stub.pressKey("Y")
local f = PolestarUILegacy
assert(f:IsShown() and not LegacySystemFrame:IsShown(), "key")
assert(f.Title:GetText() == "Challenges: Warrior", "not the class category: " .. f.Title:GetText())
local v = f.psPages.challenges
local function shown() local t = {} for _, r in ipairs(v.rows) do if r:IsShown() then t[#t + 1] = r end end return t end
assert(#shown() == 3, "rows")
assert(shown()[1].Name.wrap == false, "challenge names never wrap") -- the preview stub keeps SetWordWrap as .wrap
local function cat(n) for _, b in ipairs({ f.psNav.Child:GetChildren() }) do if b:IsShown() and b.psCat and b.psCat.name == n then return b end end end
local dw = cat("Warrior")
assert(select(2, dw.Dot:GetPoint(1)) == dw and select(2, cat("Classes").Dot:GetPoint(1)) == cat("Classes"), "the unviewed dot in a fixed slot, not on the count")
local groups, kids = 0, {}
for _, b in ipairs({ f.psNav.Child:GetChildren() }) do if b:IsShown() and b.psCat then if b.psGroup then groups = groups + 1 elseif b.psGroup == nil then kids[#kids + 1] = b.psCat.name end end end
assert(groups == 3 and #kids == 2 and cat("Dungeons"), "groups " .. groups .. ", unfolded " .. table.concat(kids, ","))
assert(not cat("Season Journey"), "a category the client does not show")
assert(cat("Classes").psCat.count == 4 and cat("Druid").psCat.parent, "child named before its parent taken as a top category")
cat("Adventure"):Click()
cat("Explorer"):Click()
assert(cat("Eastern Kingdoms") and cat("Adventure").psCat.count == 1, "third level")
assert(f.Title:GetText() == "Challenges: Warrior", "a group with no challenges of its own was opened")
assert(not f.Sidebar:IsShown() and f.psNav:IsShown() and f.psNav:GetWidth() == 222, "the categories are a column of the page, no sidebar")
stub.modified.CHATLINK, stub.modified.QUESTWATCHTOGGLE = true, true
stub.chatOpen = true
shown()[2]:Click()
assert(stub.linked == "[Experienced Warrior]" and not stub.tracked[902], "link")
stub.chatOpen = false
shown()[2]:Click()
assert(stub.tracked[902], "track")
local tr; for _, r in ipairs(shown()) do if r.psData.id == 902 then tr = r end end
assert(tr.Date:GetText() == (TRACKING or "Tracking"), "a tracked challenge says so")
stub.modified = {}
local function item(t) for _, r in ipairs(PolestarMenu.rows) do if r:IsShown() and r.Text:GetText() == t then return r end end end
assert(f.TabRow:IsShown() and not f.Search:IsShown() and f.psFilter:GetParent() == f.TabRow and f.psFilter:IsShown(), "filter on the tab row")
stub.RunScript(f.psFilter, "OnClick")
item("Incomplete"):Click()
assert(PolestarMenu:IsShown() and #shown() == 1, "completed only: " .. #shown())
assert(f.psFilter.psActive and f.psFilter.psTip == "Search and filter (1 on)" and item("Clear filters"), "lit, counted, with Clear filters")
item("Clear filters"):Click()
assert(#shown() == 3 and not f.psFilter.psActive and f.psFilter.psTip == "Search and filter", "cleared")
stub.RunScript(f.psFilter, "OnClick")
assert(not item("Clear filters"), "no Clear filters at the defaults")
PolestarMenu:Hide()
shown()[2]:Click()
assert(shown()[2].crits[1]:IsShown() and shown()[2].crits[1].Bar:IsShown(), "objectives")
