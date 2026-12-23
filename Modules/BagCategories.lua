-- The Bags' categories (docs/windows/bags.md, "Categories"): which group a
-- bag slot's item goes in, from what the client knows without loading the
-- item (C_Item.GetItemInfoInstant, the link's name, the slot's quest and
-- equipment-set info), and our search syntax (custom groups and the search
-- box). Called only out of combat for grouping (Bags.lua groups then): a
-- value still secret leaves the item where it was (Cat.Of returns nil).

local ADDON, ns = ...
local W = Polestar.Widgets

local Cat = {}
ns.BagCategories = Cat

-- The built-in groups in the window's default order.
Cat.GROUPS = {
	{ key = "recent", name = "Recent" },
	{ key = "quest", name = "Quest items" },
	{ key = "consumable", name = "Consumables" },
	{ key = "weapon", name = "Weapons" },
	{ key = "armor", name = "Armor" },
	{ key = "reagent", name = "Reagents" },
	{ key = "tradegoods", name = "Trade goods" },
	{ key = "key", name = "Keys" },
	{ key = "other", name = "Other" },
	{ key = "junk", name = "Junk" },
	{ key = "empty", name = "Empty" },
}

-- A foldable heading's caret (Polestar's chevron-right folded, chevron-down
-- open, in the heading's text colour) left of its text, which moves over by
-- Cat.CARET px; `folded` nil takes it away (the keyring's heading). Called
-- after W.SetSection/W.Color: `color` is the heading's colour token.
Cat.CARET = 14
function Cat.Caret(head, folded, color)
	local c = head.psCaret
	if folded == nil then
		if c then c:Hide() end
		head.Text:SetPoint("BOTTOMLEFT", head, "BOTTOMLEFT", 0, 8)
		return 0
	end
	if not c then
		c = head:CreateTexture(nil, "OVERLAY")
		c:SetSize(10, 10)
		c:SetPoint("LEFT", head.Text, "LEFT", -Cat.CARET, 0)
		head.psCaret = c
	end
	c.psFolded = folded and true or false
	c:SetTexture(Polestar.Theme.Media(folded and "chevron-right" or "chevron-down"))
	W.Color(c, color)
	c:Show()
	head.Text:SetPoint("BOTTOMLEFT", head, "BOTTOMLEFT", Cat.CARET, 8)
	return Cat.CARET
end
local BUILTIN = {}
for _, g in ipairs(Cat.GROUPS) do BUILTIN[g.key] = g end

-- Item classes (Enum.ItemClass; the numbers the client has always used).
local CONSUMABLE, CONTAINER, WEAPON, GEM, ARMOR, REAGENT, PROJECTILE, TRADEGOODS, RECIPE, QUIVER, QUEST, KEY, MISC = 0, 1, 2, 3, 4, 5, 6, 7, 9, 11, 12, 13, 15

-- The first test that passes names the group. Quest and equipment-set items
-- come before Junk: a grey one kept for a set or a quest must never read as junk.
Cat.PRIORITY = { "recent", "quest", "junk", "key", "consumable", "weapon", "armor", "reagent", "tradegoods" }
local TESTS = {
	recent = function(f) return f.recent end,
	quest = function(f) return f.quest end,
	junk = function(f) return f.quality == 0 and not f.inSet and not f.quest end,
	key = function(f) return f.classID == KEY end,
	consumable = function(f) return f.classID == CONSUMABLE end,
	weapon = function(f) return f.classID == WEAPON end,
	armor = function(f) return f.classID == ARMOR end,
	reagent = function(f) return f.classID == REAGENT end,
	tradegoods = function(f) return f.classID == TRADEGOODS end,
}

-- What the client knows of the item `it` (C_Container.GetContainerItemInfo)
-- in bag, slot without loading it; nil while its ID is secret.
function Cat.Facts(bag, slot, it, recent)
	local id = ns.Clean(it.itemID)
	if not id then return end
	local q = C_Container.GetContainerItemQuestInfo(bag, slot)
	local _, typeName, subName, loc, _, classID = C_Item.GetItemInfoInstant(id)
	local link = ns.Clean(it.hyperlink)
	local slotName = loc and loc ~= "" and _G[loc]
	return {
		id = id,
		bag = bag,
		link = link,
		name = link and (link:match("%[(.-)%]") or ""):lower() or "",
		kind = ((typeName or "") .. "\n" .. (subName or "") .. "\n" .. (type(slotName) == "string" and slotName or "")):lower(),
		recent = recent and true or false,
		quality = ns.Clean(it.quality),
		classID = classID,
		quest = classID == QUEST or (q and (ns.Clean(q.isQuestItem) or ns.Clean(q.questID) ~= nil)) or false,
		bound = ns.Clean(it.isBound) or false,
		inSet = C_Container.GetContainerItemEquipmentSetInfo and ns.Clean(C_Container.GetContainerItemEquipmentSetInfo(bag, slot)) or false,
	}
end

---------------------------------------------------------------------------
-- The groups the player shapes (PolestarUIDB.bags: order, names, custom,
-- pins, pinNames, collapsed; ns.BagsDB fills them)
---------------------------------------------------------------------------

-- Every group's key, in the window's order: the saved order, then any
-- built-in group it lacks where it falls, then custom ones it lacks.
local function buildOrder()
	local db = ns.BagsDB()
	local out, seen = {}, {}
	local function add(k)
		if not seen[k] and (BUILTIN[k] or db.custom[k]) then seen[k] = true; out[#out + 1] = k end
	end
	for _, k in ipairs(type(db.order) == "table" and db.order or {}) do add(k) end
	for _, g in ipairs(Cat.GROUPS) do add(g.key) end
	local rest = {}
	for k in pairs(db.custom) do if not seen[k] then rest[#rest + 1] = k end end
	table.sort(rest)
	for _, k in ipairs(rest) do add(k) end
	return out
end

-- The same list, kept: Cat.Of reads it per item. Read it only; what changes
-- the groups (Move, MoveTo, Add, Remove) saves a new `order` table, which
-- ends the kept one.
local kept, keptOrder, keptCustom
function Cat.Order()
	local db = ns.BagsDB()
	if not kept or keptOrder ~= db.order or keptCustom ~= db.custom then
		kept, keptOrder, keptCustom = buildOrder(), db.order, db.custom
	end
	return kept
end

function Cat.Exists(k) return BUILTIN[k] ~= nil or ns.BagsDB().custom[k] ~= nil end
function Cat.IsCustom(k) return ns.BagsDB().custom[k] ~= nil end

function Cat.Name(k)
	local db = ns.BagsDB()
	local c = db.custom[k]
	if c then return c.name end
	return db.names[k] or (BUILTIN[k] and BUILTIN[k].name) or k
end

-- `k` one place earlier (delta -1) or later (+1) among the groups not
-- deleted (it swaps with the next one shown); false at an end.
function Cat.Move(k, delta)
	local order = buildOrder()
	for i, x in ipairs(order) do
		if x == k then
			local j = i + delta
			while order[j] and Cat.Hidden(order[j]) do j = j + delta end
			if j < 1 or j > #order then return false end
			order[i], order[j] = order[j], order[i]
			ns.BagsDB().order = order
			return true
		end
	end
	return false
end

-- The groups the window and the bags show: Cat.Order() less the deleted built-in ones.
function Cat.Visible()
	local out = {}
	for _, k in ipairs(Cat.Order()) do if not Cat.Hidden(k) then out[#out + 1] = k end end
	return out
end

-- `k` to the place of group `target` (a drag of its heading); false if none.
function Cat.MoveTo(k, target)
	local order = buildOrder()
	local from, to
	for i, x in ipairs(order) do
		if x == k then from = i end
		if x == target then to = i end
	end
	if not from or not to or from == to then return false end
	table.remove(order, from)
	table.insert(order, to, k)
	ns.BagsDB().order = order
	return true
end

-- Heading colours: a palette of Theme tokens (they follow the scheme), by
-- group in PolestarUIDB.bags.colors; nil is the heading's own.
Cat.COLORS = { { "accent", "Accent" }, { "success", "Green" }, { "warning", "Orange" }, { "danger", "Red" }, { "manual", "Purple" }, { "skipped", "Cyan" } }
function Cat.Color(k)
	local t = ns.BagsDB().colors[k]
	for _, c in ipairs(Cat.COLORS) do if c[1] == t then return t end end
end

-- A built-in group the player deleted (all but Other and Empty; saved as
-- PolestarUIDB.bags.hidden[k], as the "hidden" groups before it): its items
-- fall to the next group that fits, and it leaves the bags and the Bag
-- groups window's list. Its name, colour, rule and items list are kept, so a
-- restore brings it back as it was.
function Cat.CanHide(k) return BUILTIN[k] ~= nil and k ~= "other" and k ~= "empty" end
function Cat.Hidden(k) return ns.BagsDB().hidden[k] == true and Cat.CanHide(k) end
function Cat.CanDelete(k) return Cat.IsCustom(k) or Cat.CanHide(k) end
-- A custom group goes for good (Cat.Remove); a built-in one is set aside.
function Cat.Delete(k)
	if Cat.IsCustom(k) then return Cat.Remove(k) end
	if Cat.CanHide(k) then ns.BagsDB().hidden[k] = true end
end
function Cat.Restore(k) ns.BagsDB().hidden[k] = nil end
-- The built-in groups that can be deleted, in the window's order.
function Cat.Builtins()
	local out = {}
	for _, k in ipairs(Cat.Order()) do if Cat.CanHide(k) then out[#out + 1] = k end end
	return out
end

-- A new custom group, first in the order; returns its key.
function Cat.Add(name, search)
	local db = ns.BagsDB()
	local n = 1
	while db.custom["c" .. n] do n = n + 1 end
	local k = "c" .. n
	local order = buildOrder()
	db.custom[k] = { name = name, search = search }
	table.insert(order, 1, k)
	db.order = order
	return k
end

function Cat.Remove(k)
	local db = ns.BagsDB()
	db.custom[k], db.collapsed[k], db.colors[k] = nil, nil, nil
	Cat.Unpin(k)
	db.order = buildOrder()
end

-- A built-in group's own name (a rename aside); nil for a custom one.
function Cat.OwnName(k) return BUILTIN[k] and BUILTIN[k].name end

-- A built-in group's rule: its own test (TESTS, written as its search
-- keyword: "#consumable") unless the player wrote another
-- (PolestarUIDB.bags.rules[k], our search syntax; "" catches only its listed
-- items). Other (the catch-all) and Empty have none. The built-in groups
-- keep Cat.PRIORITY's order whatever their rules (Quest before Junk).
function Cat.HasRule(k) return TESTS[k] ~= nil end
function Cat.DefaultRule(k) return TESTS[k] and ("#" .. k) or nil end
function Cat.RuleChanged(k) return TESTS[k] ~= nil and ns.BagsDB().rules[k] ~= nil end
function Cat.Rule(k)
	if not TESTS[k] then return end
	local r = ns.BagsDB().rules[k]
	if r ~= nil then return r end
	return Cat.DefaultRule(k)
end
-- Saves `text` as group `k`'s rule (its own rule again when equal to it);
-- returns whether that changed anything.
function Cat.SetRule(k, text)
	if not TESTS[k] then return false end
	local rules = ns.BagsDB().rules
	text = strtrim(text or "")
	local v = text:lower() ~= Cat.DefaultRule(k) and text or nil
	if rules[k] == v then return false end
	rules[k] = v
	return true
end
function Cat.ResetRule(k) return Cat.SetRule(k, Cat.DefaultRule(k)) end

-- The items listed in a group (its pins): by item ID (db.pins: a link
-- shift-clicked in, an item dropped on its heading or list) and by name
-- (db.pinNames: lowercased, typed in; matches an item not in the client's
-- cache too). One item, one group: listed in another, it moves (last write
-- wins). Recent and Empty list none.
function Cat.CanList(k) return Cat.Exists(k) and k ~= "recent" and k ~= "empty" end

-- The items listed in group `k`: its item IDs (ascending) and names (sorted).
function Cat.Listed(k)
	local db = ns.BagsDB()
	local ids, names = {}, {}
	for id, to in pairs(db.pins) do if to == k then ids[#ids + 1] = id end end
	for n, to in pairs(db.pinNames) do if to == k then names[#names + 1] = n end end
	table.sort(ids)
	table.sort(names)
	return ids, names
end

-- Group `k`'s list replaced by `ids` and `names` (Cat.ParseItems).
function Cat.SetItems(k, ids, names)
	local db = ns.BagsDB()
	for id, to in pairs(db.pins) do if to == k then db.pins[id] = nil end end
	for n, to in pairs(db.pinNames) do if to == k then db.pinNames[n] = nil end end
	if not Cat.CanList(k) then return end
	for _, id in ipairs(ids or {}) do db.pins[id] = k end
	for _, n in ipairs(names or {}) do db.pinNames[n] = k end
end

function Cat.Unpin(k) Cat.SetItems(k) end

-- An items box's text as item IDs and names, one per line: a line holding
-- an item link (`item:<id>`) or a bare number is that item's ID; any other
-- text (a link's [name], brackets and colour codes dropped) a lowercased name.
function Cat.ParseItems(text)
	local ids, names, seenID, seenName = {}, {}, {}, {}
	for line in ((text or "") .. "\n"):gmatch("(.-)\n") do
		local id = tonumber(line:match("item:(%d+)")) or tonumber(strtrim(line))
		if id then
			if not seenID[id] then seenID[id] = true; ids[#ids + 1] = id end
		else
			local s = line:match("|h%[(.-)%]|h") or line:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
			s = strtrim(s):gsub("^%[(.*)%]$", "%1")
			s = strtrim(s):lower()
			if s ~= "" and not seenName[s] then seenName[s] = true; names[#names + 1] = s end
		end
	end
	return ids, names
end

-- The items listed in group `k` (by ID and by name).
function Cat.Pins(k)
	local ids, names = Cat.Listed(k)
	return #ids + #names
end

---------------------------------------------------------------------------
-- Our search syntax: words (the name, the item's kind), `#word` (the kind
-- and our keywords only), `q>rare` (`q<op>quality`), `ilvl>50` and
-- `ilvl20-30`, the binding words (boe, bop, bou, boa/account, soulbound),
-- `!` not, `&` (or a space) and, `|` or `;` or, `( )` to group; and binds
-- tighter than or. An unclosed ( closes at the end, a stray ) is dropped.
---------------------------------------------------------------------------

local QUALITY = { poor = 0, junk = 0, common = 1, uncommon = 2, rare = 3, epic = 4, legendary = 5, artifact = 6, heirloom = 7 }
local KEYWORDS = {
	junk = TESTS.junk, quest = TESTS.quest, new = TESTS.recent, recent = TESTS.recent,
	set = function(f) return f.inSet end,
	gear = function(f) return f.classID == WEAPON or f.classID == ARMOR end,
	consumable = TESTS.consumable, weapon = TESTS.weapon, armor = TESTS.armor, reagent = TESTS.reagent,
	tradegoods = TESTS.tradegoods, trade = TESTS.tradegoods, key = TESTS.key,
	container = function(f) return f.classID == CONTAINER end, bag = function(f) return f.classID == CONTAINER end,
	gem = function(f) return f.classID == GEM end, recipe = function(f) return f.classID == RECIPE end,
	ammo = function(f) return f.classID == PROJECTILE end, quiver = function(f) return f.classID == QUIVER end,
	misc = function(f) return f.classID == MISC end,
}
-- An item a term asks about before the client has loaded it (its binding,
-- its item level): loaded once, then Cat.OnLoaded's functions run with the
-- bags holding such items ({ [bag] = true }), once a frame.
local waiting, loaded, onLoaded = {}, nil, {} -- waiting: per item ID its bags; false once answered
function Cat.OnLoaded(fn) onLoaded[#onLoaded + 1] = fn end
local function itemLoaded(_, id, ok)
	local bags = waiting[id]
	if not bags then return end
	waiting[id] = false
	if not ok then return end
	if not loaded then
		loaded = {}
		C_Timer.After(0, function()
			local l = loaded
			loaded = nil
			for _, fn in ipairs(onLoaded) do fn(l) end
		end)
	end
	for bag in pairs(bags) do loaded[bag] = true end
end
local listening
local function load(f)
	local w = waiting[f.id]
	if w then w[f.bag] = true end
	if w ~= nil or not C_Item.RequestLoadItemDataByID or not C_Item.IsItemDataCachedByID or C_Item.IsItemDataCachedByID(f.id) then return end
	if not listening then
		listening = true
		Polestar.RegisterEvent("ITEM_DATA_LOAD_RESULT", itemLoaded)
	end
	waiting[f.id] = { [f.bag] = true }
	C_Item.RequestLoadItemDataByID(f.id)
end

-- What the client says of the item's binding: C_Item.GetItemInfo's 14th value
-- (Enum.ItemBind: 1 pickup, 2 equip, 3 use, 7-9 an account), kept by item ID
-- once known (an item not loaded yet answers nothing). Whether this item is
-- bound now is the slot's isBound (f.bound).
local binds = {}
local function bindOf(f)
	local id = f.id
	local b = binds[id]
	if b == nil then
		local info = (C_Item and C_Item.GetItemInfo) or GetItemInfo
		b = info and select(14, info(id))
		if type(b) == "number" then binds[id] = b else b = nil; load(f) end
	end
	return b
end
local function account(f) local b = bindOf(f); return b == 7 or b == 8 or b == 9 end
local BIND = {
	boe = function(f) return bindOf(f) == 2 and not f.bound end,
	bop = function(f) return bindOf(f) == 1 end,
	bou = function(f) return bindOf(f) == 3 and not f.bound end,
	soulbound = function(f) return f.bound and not account(f) end,
	boa = account,
}
BIND.accountbound, BIND.account, BIND.warbound, BIND.bound = BIND.boa, BIND.boa, BIND.boa, BIND.soulbound
for k, fn in pairs(BIND) do KEYWORDS[k] = fn end
local function plural(w) return KEYWORDS[w] or (w:sub(-1) == "s" and KEYWORDS[w:sub(1, -2)]) end

local function compare(a, op, b)
	if a == nil or b == nil then return false end
	if op == ">" then return a > b elseif op == ">=" then return a >= b
	elseif op == "<" then return a < b elseif op == "<=" then return a <= b end
	return a == b
end

local function atom(s)
	local test
	local op, v = s:match("^q([<>=:]=?)(%w+)$")
	local lo, hi = s:match("^ilvl(%d+)%-(%d+)$")
	local iop, n = s:match("^ilvl([<>=:]=?)(%d+)$")
	if op then
		op = op:gsub(":", "="):gsub("==", "=")
		local want = tonumber(v) or QUALITY[v]
		test = function(f) return compare(f.quality, op, want) end
	elseif lo or iop then
		iop = iop and iop:gsub(":", "="):gsub("==", "=")
		lo, hi, n = tonumber(lo), tonumber(hi), tonumber(n)
		test = function(f)
			local l = f.link and Cat.Level and Cat.Level(f.link)
			if not l then
				if f.classID == WEAPON or f.classID == ARMOR then load(f) end
				return false
			end
			if lo then return l >= lo and l <= hi end
			return compare(l, iop, n)
		end
	elseif s:sub(1, 1) == "#" then
		local w = s:sub(2)
		local kw = plural(w)
		test = function(f) return (kw and kw(f)) or f.kind:find(w, 1, true) ~= nil end
	else
		local kw = plural(s)
		test = function(f) return (kw and kw(f)) or f.name:find(s, 1, true) ~= nil or f.kind:find(s, 1, true) ~= nil end
	end
	return test
end

-- Whether `text` is ours to search (an operator, a keyword mark or a
-- comparison), not plain words for the client's own search.
function Cat.IsQuery(text)
	text = (text or ""):lower()
	for w in text:gmatch("%w+") do if BIND[w] then return true end end
	return text:find("[&|;!#()]") ~= nil or text:find("%f[%w]q[<>=:]") ~= nil or text:find("%f[%w]ilvl[%d<>=:]") ~= nil
end

-- Words and operators of `text`: "(" ")" "&" "|" "!" and the words between.
local function tokens(text)
	local out, depth = {}, 0
	for sep, word in text:gmatch("([%(%)&|;!]?)([^%s%(%)&|;!]*)") do
		if sep == "(" then depth = depth + 1 end
		if sep == ")" then depth = depth - 1 end
		if sep ~= "" and depth >= 0 then out[#out + 1] = sep == ";" and "|" or sep end
		depth = math.max(depth, 0)
		if word ~= "" then out[#out + 1] = word end
	end
	return out
end

-- or > and > not > a word or a ( group ); a term with nothing in it is nil.
local function parse(tk)
	local pos = 1
	local expr
	local function unary()
		local t = tk[pos]
		if t == "!" then
			pos = pos + 1
			local x = unary()
			return x and function(f) return not x(f) end
		elseif t == "(" then
			pos = pos + 1
			local x = expr()
			if tk[pos] == ")" then pos = pos + 1 end
			return x
		elseif t and t ~= ")" and t ~= "&" and t ~= "|" then
			pos = pos + 1
			return atom(t)
		end
	end
	local function conj()
		local all = {}
		while tk[pos] and tk[pos] ~= "|" and tk[pos] ~= ")" do
			if tk[pos] == "&" then pos = pos + 1 end
			local before = pos
			local x = unary()
			if x then all[#all + 1] = x end
			if pos == before then pos = pos + 1 end -- never stuck
		end
		if #all == 0 then return end
		return function(f) for _, t in ipairs(all) do if not t(f) then return false end end return true end
	end
	function expr()
		local any = {}
		repeat
			local x = conj()
			if x then any[#any + 1] = x end
			local more = tk[pos] == "|"
			if more then pos = pos + 1 end
		until not more
		if #any == 0 then return end
		return function(f) for _, t in ipairs(any) do if t(f) then return true end end return false end
	end
	return expr()
end

-- `text` as a test of an item's facts (Cat.Facts), nil for no terms. Cached.
local compiled = {}
function Cat.Compile(text)
	text = strtrim((text or ""):lower())
	local c = compiled[text]
	if c ~= nil then return c or nil end
	c = parse(tokens(text))
	compiled[text] = c or false
	return c
end

-- The group of the item `it` (C_Container.GetContainerItemInfo) in bag, slot:
-- "empty" for none, nil while its ID is secret. A listed item first (by ID,
-- then by name: Cat.Listed), then the custom groups' searches in the
-- window's order, then the built-in groups' rules (their own tests, or the
-- player's: Cat.Rule) in Cat.PRIORITY's order.
function Cat.Of(bag, slot, it, recent)
	if not it then return "empty" end
	local f = Cat.Facts(bag, slot, it, recent)
	if not f then return end
	local db = ns.BagsDB()
	local pin = db.pins[f.id]
	if pin and Cat.CanList(pin) and not Cat.Hidden(pin) then return pin end
	pin = f.name ~= "" and db.pinNames[f.name]
	if pin and Cat.CanList(pin) and not Cat.Hidden(pin) then return pin end
	for _, k in ipairs(Cat.Order()) do
		local c = db.custom[k]
		local test = c and Cat.Compile(c.search)
		if test and test(f) then return k end
	end
	local rules = db.rules
	for _, k in ipairs(Cat.PRIORITY) do
		if not Cat.Hidden(k) then
			local test = TESTS[k]
			if rules[k] ~= nil then test = Cat.Compile(rules[k]) end
			if test and test(f) then return k end
		end
	end
	return "other"
end
