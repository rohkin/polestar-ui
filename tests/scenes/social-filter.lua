--@ title: Social: filter, groups and presence
--@ roots: PolestarUISocial, PolestarMenu
--@ stubs: stub_social.lua
-- As the stock friends list: search "for keywords" atop a Filter menu (Status, then the tags this
-- game type has as Interests and Roles, no Delves) that filters presence and tags itself and asks
-- the restricted C_BattleNet.SearchFriends only for queue picks, from the click; WoW friends stay only
-- for presence filters; Favorites and Friends groups that fold; a
-- presence pip and an invite button on each friend; the player's presence and BattleTag in the subject block.
PolestarUI.Show("social", "friends")
local f = PolestarUISocial
local function row(name)
	for _, r in ipairs({ f.psPanel:GetChildren() }) do
		if r:IsShown() and r.Name and r.Name:GetText() == name then return r end
	end
end
local function menuRow(text)
	for _, r in ipairs(PolestarMenu.rows) do
		if r:IsShown() and r.Text:GetText() == text then return r end
	end
end
local function menuTexts()
	local t = {}
	for _, r in ipairs(PolestarMenu.rows) do if r:IsShown() and r.Text:GetText() ~= "" then t[#t + 1] = r.Text:GetText() end end
	return table.concat(t, ",")
end
assert(f.Search.Placeholder:GetText() == "Search", "placeholder")
-- Presence pips: online, away (WoW and Battle.net), busy, offline.
local Theme = Polestar.Theme
local function pip(name) return { row(name).Pip:GetVertexColor() } end
local function is(name, token)
	local c, w = pip(name), { Theme.Color(token) }
	return row(name).Pip:IsShown() and math.abs(c[1] - w[1]) < 0.01 and math.abs(c[2] - w[2]) < 0.01
end
assert(is("Aelric", "success") and is("Brannoc", "warning") and is("Mira", "warning") and is("Jon", "danger") and is("Eldric", "textMuted"), "pips")
assert(not row("Favorites · 0 of 1 online").Pip:IsShown(), "pip on a heading")
-- Invite: a friend in WoW only; the app and offline ones show it disabled.
assert(row("Mira").Invite:IsShown() and row("Mira").Invite:IsEnabled(), "invite in WoW")
assert(not row("Jon").Invite:IsEnabled() and not row("Eldric").Invite:IsEnabled(), "invite out of WoW")
assert(row("Jon").Invite.psTip == "Not in this game: can't invite" and row("Eldric").Invite.psTip == "Offline: can't invite", "invite reason")
row("Aelric").Invite:Click()
assert(stub.invited == "Aelric", "invite button")
row("Mira").Invite:Click()
assert(stub.invited == 2, "Battle.net invite")
-- Groups fold from their heading, at once.
stub.RunScript(row("Friends · 5 of 7 online"), "OnClick", "LeftButton")
assert(row("Friends · 5 of 7 online") and not row("Mira") and not row("Aelric") and row("Sefa"), "fold")
stub.RunScript(row("Friends · 5 of 7 online"), "OnClick", "LeftButton")
assert(row("Mira"), "unfold")
-- The Filter menu: Status, Interests and Roles; no Delves on this game type.
f.psFilter:Click()
assert(PolestarMenu:IsShown() and f.Search:IsShown() and f.Search:GetParent() == PolestarMenu, "no filter menu, or no search atop it")
assert(menuTexts() == "Status,Online,Away,Busy,Offline,In Queue,Available For Queue,Interests,Professions,PvP,Raiding,Dungeons,Questing,Roleplaying,Roles,DPS,Healer,Tank", "menu: " .. menuTexts())
-- Away: Mira as a Battle.net friend, Brannoc as a WoW friend, with no restricted search; the menu stays open.
menuRow("Away"):Click()
assert(stub.searchInfo == nil, "restricted search for presence")
assert(PolestarMenu:IsShown() and menuRow("Away").psItem.checked, "menu closed on a pick")
assert(row("Mira") and row("Brannoc") and not row("Jon") and not row("Aelric") and not row("Sefa"), "away filter")
assert(row("Friends · 2 of 2 online") and not row("Favorites · 0 of 1 online"), "group counts follow the filter")
assert(f.psFilter.psActive and f.psFilter.psTip == "Search and filter (1 on)", "filter count")
-- A tag keeps Battle.net friends only.
menuRow("Away"):Click()
menuRow("Raiding"):Click()
assert(stub.searchInfo == nil, "restricted search for a tag")
assert(row("Sefa") and row("Mira") and not row("Jon") and not row("Brannoc"), "tag filter")
-- A queue pick asks the client's search from the click; a later redraw never does.
menuRow("Raiding"):Click()
menuRow("Available For Queue"):Click()
assert(stub.searchInfo and stub.searchInfo.isAvailableForQueue and not stub.searchInfo.isAFK, "queue search")
stub.searchInfo = nil
stub.fire("BN_FRIEND_INFO_CHANGED")
assert(stub.searchInfo == nil, "restricted search off a click")
assert(row("Mira") and not row("Aelric"), "queue filter")
if not PolestarMenu:IsShown() then f.psFilter:Click() end
menuRow("Available For Queue"):Click()
menuRow("Raiding"):Click()
PolestarUI.Show("social", "friends")
-- The player's presence in the subject block: the BattleTag, a dot on the icon; a pick sets it through C_BattleNet.
local st = f.psStatus
assert(st.Label:GetText() == "Testchar#1000" and st:IsEnabled(), "BattleTag")
st:Click()
menuRow("Busy"):Click()
assert(stub.bnDND == true and not PolestarMenu:IsShown(), "set busy")
local c, w = { st.Dot:GetVertexColor() }, { Theme.Color("danger") }
assert(math.abs(c[1] - w[1]) < 0.01, "dot not busy")
st:Click()
assert(menuRow("Busy").psItem.checked, "busy not checked")
menuRow("Online"):Click()
assert(stub.bnDND == false and stub.bnAFK == false and stub.bnHidden == false, "set online")
-- Copy BattleTag: a modal with the tag selected.
st:Click()
menuRow("Copy BattleTag"):Click()
assert(PolestarModal:IsShown() and f.psCopy.Box:GetText() == "Testchar#1000", "copy BattleTag")
PolestarModal.Box.Action:Click()
-- Clear filters; off the friends page the button holds the search alone.
f.psFilter:Click()
menuRow("Clear filters"):Click()
assert(row("Jon") and row("Aelric") and not f.psFilter.psActive, "clear")
PolestarUI.Show("social", "ignored")
assert(f.psFilter:IsShown() and f.psFilter.psTip == "Search" and st:IsShown(), "not the search alone off the friends page")
PolestarUI.Show("social", "friends")
-- Leave the filter menu open on the picture.
f.psFilter:Click()
menuRow("Online"):Click()
