-- Talents (docs/DESIGN.md, "Talents"): the stock talents tab of
-- PlayerSpellsFrame in a Polestar shell. Forever's three classic trees live on
-- the client's trait engine: one C_Traits tree, a node group per talent tree.
-- Points are staged on the tree and applied, as the stock frame does.

local ADDON, ns = ...
local W = Polestar.Widgets

local NAME = "PolestarUITalents"
local NODE, PITCH, ROW, HEAD_H, TOP = 38, 46, 56, 40, 16 -- ROW: the vertical pitch, roomier than the columns

local f, group = nil, nil -- group: the spec group shown (1 Primary, 2 Secondary)
local query, found = "", 0 -- the sidebar search, and the talents it matched
local committing = false -- Apply runs as a cast: no changes until it ends
local activating -- the spec group being switched to (a cast), until it ends
local commits, switches = 0, 0 -- how many of each so far: a timeout ends only its own
local M = {}
local nodes, lines = {}, {}

local num = ns.Num

local function activeGroup() return C_SpecializationInfo.GetActiveSpecGroup() or 1 end
local function numGroups() return GetNumSpecGroups and GetNumSpecGroups() or 1 end
local function configOf(g) return C_SpecializationInfo.GetCombatConfigIDForSpecGroup(g) end

local function treeOf(config)
	local info = config and C_Traits.GetConfigInfo(config)
	return info and info.treeIDs and info.treeIDs[1]
end

local function spentIn(config)
	local tree = treeOf(config)
	local c = tree and C_Traits.GetTreeCurrencyInfo(config, tree, false)
	return c and c[1] and num(c[1].spent) or 0, c and c[1] and num(c[1].quantity) or 0
end

-- The node's entry and its icon: the client's override icon, else the spell's.
local function entryOf(config, info)
	local entryID = info.activeEntry and info.activeEntry.entryID or info.entryIDs[1]
	local entry = entryID and C_Traits.GetEntryInfo(config, entryID)
	local def = entry and entry.definitionID and C_Traits.GetDefinitionInfo(entry.definitionID)
	local icon = def and (def.overrideIcon or (def.spellID and C_Spell.GetSpellTexture(def.spellID)))
	return entryID, icon, def and def.spellID, def
end

-- One cell: the smallest step between positions past the client's few units
-- of jitter. Not ns.GridCell's quarter of the largest step: one node far off
-- the trees made that step huge and folded every tree into its first row.
-- 200 units is 20px on the stock canvas (pos / 10), half a stock button: two
-- rows or columns closer would overlap there.
local JITTER = 200
local function cell(v)
	table.sort(v)
	local s
	for i = 2, #v do
		local d = v[i] - v[i - 1]
		if d >= JITTER and (not s or d < s) then s = d end
	end
	return s or 1
end

-- The nodes the stock canvas draws (ClassTalentsFrameMixin:ShouldInstantiateNode
-- and UpdateTalentButtonPosition): a SubTreeSelection node or one of a
-- sub-tree (hero talents) is not on it.
local function onCanvas(info)
	return info and info.isVisible and not info.subTreeID
		and not (Enum.TraitNodeType and info.type == Enum.TraitNodeType.SubTreeSelection)
end

-- The trees: the client's groups in order, each with its nodes on a grid read
-- off the client's positions (rounded to the nearest cell).
local function readTrees(config)
	local tree = treeOf(config)
	if not tree then return {} end
	local trees, byGroup = {}, {}
	local displays = C_Traits.GetGroupDisplayInfoByTreeID(tree) or {}
	table.sort(displays, function(a, b) return a.orderIndex < b.orderIndex end)
	local ids = {}
	for i, d in ipairs(displays) do
		trees[i] = { name = d.displayName, icon = d.icon, groupID = d.groupID, nodes = {} }
		byGroup[d.groupID] = trees[i]
		ids[i] = d.groupID
	end
	for _, gc in ipairs(C_Traits.GetGroupCurrencyInfo(config, ids) or {}) do
		local t = byGroup[gc.traitNodeGroupID]
		if t and gc.currencyInfos[1] then t.spent = num(gc.currencyInfos[1].spent) end
	end
	local ys, top = {}, nil
	for _, id in ipairs(C_Traits.GetTreeNodes(tree) or {}) do
		local info = C_Traits.GetNodeInfo(config, id)
		local t
		for _, g in ipairs(onCanvas(info) and info.groupIDs or {}) do t = t or byGroup[g] end
		if t then
			t.nodes[#t.nodes + 1] = info
			ys[#ys + 1] = info.posY
			top = math.min(top or info.posY, info.posY)
		end
	end
	local sy, sx = cell(ys), nil
	for _, t in ipairs(trees) do
		local xs = {}
		for i, n in ipairs(t.nodes) do xs[i] = n.posX end
		if #xs > 1 then sx = math.min(sx or math.huge, cell(xs)) end
	end
	for _, t in ipairs(trees) do
		local left
		for _, n in ipairs(t.nodes) do left = math.min(left or n.posX, n.posX) end
		-- shortcut: a tree with no talent in its first column is drawn one column left; classic trees all use it.
		for _, n in ipairs(t.nodes) do
			n.col = math.floor((n.posX - left) / (sx or 1) + 0.5)
			n.row = math.floor((n.posY - top) / sy + 0.5)
		end
	end
	return trees
end

-- A learnt talent that is not passive drags its spell, as the stock button
-- (TalentButtonBaseMixin:OnDragStart).
local function draggable(b)
	return b.psSpell and (b.psRank or 0) > 0 and not C_Spell.IsSpellPassive(b.psSpell)
end

-- The client blocks a spell pickup from addon code in combat (docs/CLIENT.md, rule 4).
local function nodeDrag(b)
	if InCombatLockdown() or not draggable(b) then return end
	C_Spell.PickupSpell(b.psSpell)
end

local function nodeEnter(b)
	-- The stock talent tooltip's lines (TalentDisplayMixin:SetTooltipInternal,
	-- Camelot's overrides): name, rank, subtext, this rank's and the next
	-- rank's text, then the tier and prerequisite it still waits on.
	local n, tip = b.psInfo, GameTooltip
	tip:SetOwner(b, "ANCHOR_RIGHT")
	local def = b.psDef or {}
	GameTooltip_SetTitle(tip, def.overrideName or (b.psSpell and C_Spell.GetSpellName(b.psSpell)) or "")
	GameTooltip_AddHighlightLine(tip, TALENT_BUTTON_TOOLTIP_RANK_FORMAT:format(b.psRank, num(n.maxRanks)))
	local sub = def.overrideSubtext or (b.psSpell and C_Spell.GetSpellSubtext(b.psSpell))
	if sub and sub ~= "" then
		GameTooltip_AddBlankLineToTooltip(tip)
		GameTooltip_AddColoredLine(tip, sub, DISABLED_FONT_COLOR)
	end
	local cur = n.activeEntry or n.nextEntry
	if cur then
		if not (sub and sub ~= "") then GameTooltip_AddBlankLineToTooltip(tip) end
		tip:AppendInfo("GetTraitEntry", cur.entryID, cur.rank)
	end
	if n.nextEntry and num(n.ranksPurchased) > 0 then
		GameTooltip_AddBlankLineToTooltip(tip)
		GameTooltip_AddHighlightLine(tip, TALENT_BUTTON_TOOLTIP_NEXT_RANK)
		tip:AppendInfo("GetTraitEntry", n.nextEntry.entryID, n.nextEntry.rank)
	end
	-- The highest tier gate and every other condition with text, as the stock
	-- frame filters them (AddConditionsToTooltip), then an unmet prerequisite.
	local conds, gate, met = {}, nil, {}
	for _, id in ipairs(n.conditionIDs or {}) do
		local c = C_Traits.GetConditionInfo(b.psConfig, id, false, b.psTree)
		if c then
			conds[#conds + 1] = c
			if c.isSufficient and c.isMet then met[c.type] = true end
			if c.isGate and (not gate or c.spentAmountRequired > gate.spentAmountRequired) then gate = c end
		end
	end
	local spaced = false
	local function line(add, text)
		if not spaced then GameTooltip_AddBlankLineToTooltip(tip); spaced = true end
		add(tip, text)
	end
	for _, c in ipairs(conds) do
		if c.tooltipText and (c.isMet or not met[c.type]) and (not c.isGate or c == gate) then
			line(GameTooltip_AddHighlightLine, c.tooltipText)
		end
	end
	if not n.meetsEdgeRequirements then line(GameTooltip_AddErrorLine, GENERIC_TRAIT_FRAME_EDGE_REQUIREMENTS_BUTTON_TOOLTIP) end
	-- What a click does now, on the active spec only.
	local hint = {}
	if group == activeGroup() and not committing then
		if n.canPurchaseRank then hint[#hint + 1] = "Click to learn a rank." end
		if n.canRefundRank and num(n.ranksPurchased) > 0 then hint[#hint + 1] = "Right-click to take one back." end
	end
	if draggable(b) then hint[#hint + 1] = "Drag it to an action bar." end
	if b.psSpell then hint[#hint + 1] = "Shift-click to link it in chat." end
	-- A learnt talent's spell on no action bar, as the stock tooltip says
	-- (SpellSearchUtil.GetActionBarStatusForTraitNode); stock code reads the
	-- bars, so not in combat (docs/CLIENT.md, rule 3).
	local U = ActionButtonUtil
	if draggable(b) and not InCombatLockdown() and U and U.GetActionBarStatusForSpell
		and U.GetActionBarStatusForSpell(b.psSpell, true, false) == U.ActionBarActionStatus.MissingFromAllBars then
		local c = LIGHTBLUE_FONT_COLOR
		tip:AddLine(TALENT_BUTTON_TOOLTIP_NOT_ON_ACTION_BAR or "Not on your action bars", c and c.r or 0.5, c and c.g or 0.75, c and c.b or 1, true)
	end
	if #hint > 0 then ns.TooltipHint(table.concat(hint, " ")) end
	tip:Show()
end

-- Shift-click links the talent's spell, as the stock frame.
-- Click spends a rank, right-click takes one back, as the stock buttons
-- (TalentButtonSpendMixin:OnClick): staged on the config until Apply. The
-- window redraws at once (docs/CLIENT.md, rule 6), its tooltip with it.
local function nodeClick(b, button)
	if b.psSpell and IsModifiedClick("CHATLINK") then
		ChatFrameUtil.InsertLink(C_Spell.GetSpellLink(b.psSpell))
		return
	end
	local n = b.psInfo
	if not n or committing or group ~= activeGroup() then return end
	local op, sound
	if button == "RightButton" then
		if not (n.canRefundRank and num(n.ranksPurchased) > 0) then return end
		op, sound = C_Traits.RefundRank, SOUNDKIT.UI_CLASS_TALENT_NODE_REFUND
	else
		if not n.canPurchaseRank then return end
		op, sound = C_Traits.PurchaseRank, SOUNDKIT.UI_CLASS_TALENT_NODE_SPEND
	end
	if not op(b.psConfig, n.ID) then
		UIErrorsFrame:AddExternalErrorMessage(GENERIC_TRAIT_FRAME_INTERNAL_ERROR or "That talent cannot be changed now.")
		return
	end
	PlaySound(sound)
	M.Show()
	if GameTooltip:GetOwner() == b then b:GetScript("OnEnter")(b) end
end

-- Apply commits the staged changes (C_ClassTalents.CommitConfig, as the
-- stock Apply): a cast, ended by TRAIT_CONFIG_UPDATED or CONFIG_COMMIT_FAILED,
-- or after the stock frame's 6 seconds at most.
local function apply()
	local can, canAdd, err = C_ClassTalents.CanChangeTalents()
	if not (can or canAdd) then
		UIErrorsFrame:AddExternalErrorMessage(err or GENERIC_TRAIT_FRAME_INTERNAL_ERROR or "Talents cannot be changed now.")
		return
	end
	committing, commits = true, commits + 1
	local n = commits
	PlaySound(SOUNDKIT.UI_CLASS_TALENT_APPLY_CHANGES)
	if not C_ClassTalents.CommitConfig() then
		committing = false
		UIErrorsFrame:AddExternalErrorMessage(GENERIC_TRAIT_FRAME_INTERNAL_ERROR or "Talents cannot be changed now.")
	else
		C_Timer.After(6, function()
			if committing and n == commits then
				committing = false
				if f:IsShown() then M.Show() end
			end
		end)
	end
	M.Show()
end

local function undo()
	C_Traits.RollbackConfig(configOf(group))
	M.Show()
end

-- Reset stages every point of the spec back out, as the stock ResetButton's
-- "all talents" (C_Traits.ResetTreeByCurrency for each of the tree's
-- currencies), confirmed first; Apply keeps it, Undo drops it.
local function reset()
	W.Modal({
		title = "Reset your talents?",
		text = "Every point in this spec comes back to spend. Nothing changes until you apply it; Undo drops it.",
		action = "Reset",
		danger = true,
		onAccept = function()
			local config = configOf(group)
			local tree = treeOf(config)
			for _, c in ipairs(C_Traits.GetTreeCurrencyInfo(config, tree, false) or {}) do
				if not C_Traits.ResetTreeByCurrency(config, tree, c.traitCurrencyID) then
					UIErrorsFrame:AddExternalErrorMessage(GENERIC_TRAIT_FRAME_INTERNAL_ERROR or "Talents cannot be changed now.")
				end
			end
			PlaySound(SOUNDKIT.UI_CLASS_TALENT_NODE_REFUND)
			M.Show()
		end,
	})
end

-- Activate makes the spec shown the active one, as the stock ActivateButton
-- (C_SpecializationInfo.SetActiveSpecGroup): a cast, ended by
-- ACTIVE_TALENT_GROUP_CHANGED, or after 10 seconds at most (interrupted).
local function activate()
	activating, switches = group, switches + 1
	local n = switches
	C_SpecializationInfo.SetActiveSpecGroup(group)
	C_Timer.After(10, function()
		if activating and n == switches then
			activating = nil
			if f:IsShown() then M.Show() end
		end
	end)
	M.Show()
end

local function newNode(parent)
	local b = ns.ItemWell(parent, NODE, "Button")
	W.Hover(b)
	-- The rank, once learnt, on a solid chip over the bottom-right corner,
	-- its hairline in the node's state colour: legible on any icon.
	b.Chip = CreateFrame("Frame", nil, b)
	b.Chip:SetSize(18, 18)
	b.Chip:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 2, -2)
	b.Chip:SetFrameLevel(b:GetFrameLevel() + 3)
	local bg = b.Chip:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	W.Painter(bg, function(t) t:SetColorTexture(Polestar.Theme.Color("bg")) end)
	b.Rank = W.Text(b.Chip, "number", "text")
	b.Rank:SetPoint("CENTER", 0, 0)
	b:SetScript("OnEnter", nodeEnter)
	b:SetScript("OnLeave", W.HideTooltip)
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	b:SetScript("OnClick", nodeClick)
	b:RegisterForDrag("LeftButton")
	b:SetScript("OnDragStart", nodeDrag)
	return b
end

-- The search, as the stock frame's: a talent's name or its description.
-- The stock search options (its SearchOptionsDropdown, kept for the session
-- as stock): passives left out of the matches; each match's ranks shown.
local hidePassives, showRanks = false, false

local function matches(spell, def)
	if query == "" then return true end
	if hidePassives and spell and C_Spell.IsSpellPassive(spell) then return false end
	local function has(text)
		return type(ns.Clean(text)) == "string" and text:lower():find(query, 1, true)
	end
	return has(def and def.overrideName) or (spell and (has(C_Spell.GetSpellName(spell)) or has(C_Spell.GetSpellDescription(spell)))) or false
end

-- The points on hand, by trait currency, for the trees being painted.
local onHand = {}

-- A node's state, as the stock button reckons it (CalculateVisualState):
-- maxed, selectable (CanPurchaseRank: the client's canPurchaseRank,
-- prerequisites met, the active spec, its cost on hand) or with points in it
-- keeps its colour; else
-- it is desaturated, darkest while its tier is closed (gated), dimmed while
-- a prerequisite is missing or its cost is not on hand. Maxed shows its
-- border and rank in the accent, partly learnt in success; the rank shows
-- once learnt.
local function lit(config, n, rank, max)
	if rank >= max or rank > 0 then return true end
	if not (n.canPurchaseRank and n.meetsEdgeRequirements) or group ~= activeGroup() then return false end
	for _, c in ipairs(C_Traits.GetNodeCost(config, n.ID) or {}) do
		if (onHand[c.ID] or 0) < num(c.amount) then return false end
	end
	return true
end

local function paintNode(b, config, n)
	local entryID, icon, spell, def = entryOf(config, n)
	-- Searching, a talent that does not match recedes.
	local match = matches(spell, def)
	if query ~= "" and match then found = found + 1 end
	b:SetAlpha(match and 1 or 0.25)
	b.psEntry, b.psSpell, b.psNode, b.psInfo, b.psDef, b.psConfig = entryID, spell, n.ID, n, def, config
	local rank, max = num(n.currentRank), num(n.maxRanks)
	b.psRank = rank
	local on = lit(config, n, rank, max)
	b.Icon:SetTexture(icon)
	b.Icon:SetDesaturated(not on)
	b.Icon:SetAlpha(on and 1 or n.isAvailable and 0.75 or 0.3)
	local state = rank >= max and "accent" or rank > 0 and "success" or nil
	-- "Show ranks": a match shows its ranks of the most ("2/3") while searching.
	local ranks = showRanks and query ~= "" and match
	b.Rank:SetText(ranks and ("%d/%d"):format(rank, max) or rank)
	b.Chip:SetWidth(ranks and math.max(18, math.ceil(b.Rank:GetStringWidth()) + 8) or 18)
	W.Color(b.Rank, state or "text")
	b.Chip:SetShown(rank > 0 or ranks)
	-- The node is a well (ns.WellBorder: kept over a look switch's repaint);
	-- the chip, a plain frame no look paints, takes its colour with the refresh.
	if state then
		local r, g, bl = Polestar.Theme.Color(state)
		ns.WellBorder(b, state, nil, nil, 1)
		ns.Crisp(Polestar.Theme.Border(b.Chip, r, g, bl, 1))
	else
		ns.WellBorder(b)
	end
end

-- The three trees side by side, each centred in a third of the main column
-- (the art's panels, between its seams); returns the height.
local function paintTrees(config)
	local trees = readTrees(config)
	onHand = {}
	local tree = treeOf(config)
	for _, c in ipairs(tree and C_Traits.GetTreeCurrencyInfo(config, tree, false) or {}) do onHand[c.traitCurrencyID] = num(c.quantity) end
	local colW = (f.BodyWidth + 2 * f.psPad) / math.max(#trees, 1)
	local at, ni, li, bottom = {}, 0, 0, 0
	for i, t in ipairs(trees) do
		local h = f.psHeads[i]
		if not h then
			h = CreateFrame("Frame", nil, f.Body)
			h:SetSize(1, 24)
			h.Well, h.Icon = ns.ItemWell(h, 24)
			h.Well:SetPoint("LEFT", 0, 0)
			h.Name = W.Text(h, "heading", "text")
			h.Name:SetPoint("LEFT", h.Well, "RIGHT", 8, 0)
			h.Spent = W.Text(h, "number", "textDim")
			h.Spent:SetPoint("LEFT", h.Name, "RIGHT", 8, 0)
			f.psHeads[i] = h
		end
		-- The grid (four columns at least) and its heading (icon, name, points)
		-- each centred in the column.
		local mid = (i - 0.5) * colW
		local cols = 3
		for _, n in ipairs(t.nodes) do cols = math.max(cols, n.col) end
		local gw = NODE + cols * PITCH
		local gx = mid - gw / 2
		h.Icon:SetTexture(t.icon)
		h.Name:SetText(t.name)
		-- The count keeps a two-digit width, so the heading stays put as points
		-- go in ("0" and "1" are not as wide).
		h.Spent:SetText("00")
		local reserve = math.ceil(h.Spent:GetStringWidth())
		h.Spent:SetText(t.spent or 0)
		h:SetWidth(24 + 8 + h.Name:GetStringWidth() + 8 + reserve)
		h:ClearAllPoints()
		h:SetPoint("TOP", f.Body, "TOPLEFT", mid, -TOP)
		h:Show()
		for _, n in ipairs(t.nodes) do
			ni = ni + 1
			local b = nodes[ni] or newNode(f.Body)
			nodes[ni] = b
			b:ClearAllPoints()
			b:SetPoint("TOPLEFT", f.Body, "TOPLEFT", gx + n.col * PITCH, -(TOP + HEAD_H + n.row * ROW))
			b:SetFrameLevel(f.Body:GetFrameLevel() + 2)
			paintNode(b, config, n)
			b.psTree = t.name -- the conditions name it ("Requires 10 points in Fire")
			b:Show()
			at[n.ID] = b
			bottom = math.max(bottom, TOP + HEAD_H + n.row * ROW + NODE)
		end
	end
	for i = #trees + 1, #f.psHeads do f.psHeads[i]:Hide() end
	for i = ni + 1, #nodes do nodes[i]:Hide() end
	-- Prerequisites: the client's edges, 2px between the icons, coloured as the stock arrows.
	for _, t in ipairs(trees) do
		for _, n in ipairs(t.nodes) do
			for _, e in ipairs(n.visibleEdges or {}) do
				local a, b = at[n.ID], at[e.targetNode]
				if a and b then
					li = li + 1
					local l = lines[li] or f.Body:CreateLine(nil, "BORDER")
					lines[li] = l
					l:SetThickness(2)
					-- Edge to edge, as the stock arrows run between the icons: a faded
					-- icon would show a line through its middle.
					local dx, dy = b.psInfo.col - a.psInfo.col, b.psInfo.row - a.psInfo.row
					local from, to = "BOTTOM", "TOP"
					if dy < 0 then from, to = "TOP", "BOTTOM"
					elseif dy == 0 then from, to = dx > 0 and "RIGHT" or "LEFT", dx > 0 and "LEFT" or "RIGHT" end
					l:SetStartPoint(from, a)
					l:SetEndPoint(to, b)
					-- As the stock arrows (TalentEdgeArrowMixin:UpdateState): yellow once met, grey while
					-- open, darker while the target's tier is closed; never the border wash, at ~10% alpha
					-- on the art only the long lines showed.
					local token = e.isActive and "accent" or b.psInfo.isAvailable and "textMuted" or "textOff"
					l:SetColorTexture(Polestar.Theme.Color(token))
					l:Show()
				end
			end
		end
	end
	for i = li + 1, #lines do lines[i]:Hide() end
	f.psEmpty:SetShown(#trees == 0)
	return bottom + TOP
end

-- What an Addons file adds (Addons/TalentsForever.lua): { button = a footer
-- button after Reset ({ label, onClick, tip, tipLines }), paint(f, nodes) after
-- the trees are drawn (nodes: our node buttons, `psNode` their node ID) }.
M.extras = {}

-- The class's talent art (the stock frame's talent-background-<class>) behind
-- the trees, under a wash of Polestar's sky blue, both feathered out at the
-- sides: full width, the middle band of its height (its aspect kept), so its
-- three panels sit behind the three trees.
local ART_ALPHA, TINT_ALPHA, FEATHER, SEAM = 0.5, 0.55, 160, 80
local ART_PIECES = 9
local function paintArt()
	local _, cls = UnitClass("player")
	local info = C_Texture and C_Texture.GetAtlasInfo("talent-background-" .. cls:lower())
	-- The main column under the band, from the shell's own sizes.
	local w = f.BodyWidth + 2 * f.psPad
	local h = f.psViewH
	local on = info ~= nil and w > 2 * FEATHER + 4 * SEAM and h > 0
	for i = 1, ART_PIECES do
		f.psArt[i]:SetShown(on)
		f.psTint[i]:SetShown(on)
	end
	-- The hairline where the art meets the band: 1px of the border wash,
	-- fading out from the middle to the column's edges.
	local ar, ag, ab, aa = Polestar.Theme.Wash("border")
	for i, s in ipairs(f.psStripe) do
		s:SetShown(on)
		s:ClearAllPoints()
		s:SetPoint("TOPLEFT", f.Content, "TOPLEFT", (i - 1) * w / 2, 0)
		s:SetSize(w / 2, 1)
		local a0, a1 = i == 1 and 0 or aa or 1, i == 1 and (aa or 1) or 0
		s:SetGradient("HORIZONTAL", CreateColor(ar, ag, ab, a0), CreateColor(ar, ag, ab, a1))
	end
	if not on then return end
	local l, r, t, b = info.leftTexCoord, info.rightTexCoord, info.topTexCoord, info.bottomTexCoord
	local keep = math.min(1, (h / w) / (info.height / info.width))
	local mid, half = (t + b) / 2, (b - t) * keep / 2
	t, b = mid - half, mid + half
	-- Alpha stops across the column: in from the left edge, out to nothing at
	-- each seam between the art's panels and in again, out at the right edge.
	-- shortcut: the seams are taken at a third and two thirds of the atlas, as its three panels sit; measure them if a class's art differs.
	local s1, s2 = w / 3, 2 * w / 3
	local stops = { { 0, 0 }, { FEATHER, 1 }, { s1 - SEAM, 1 }, { s1, 0 }, { s1 + SEAM, 1 }, { s2 - SEAM, 1 },
		{ s2, 0 }, { s2 + SEAM, 1 }, { w - FEATHER, 1 }, { w, 0 } }
	local sr, sg, sb = Polestar.Theme.Color("sky")
	for i = 1, ART_PIECES do
		local x0, a0, x1, a1 = stops[i][1], stops[i][2], stops[i + 1][1], stops[i + 1][2]
		local art, tint = f.psArt[i], f.psTint[i]
		for _, p in ipairs({ art, tint }) do
			p:ClearAllPoints()
			p:SetPoint("TOPLEFT", f.Content, "TOPLEFT", x0, 0)
			p:SetPoint("BOTTOMRIGHT", f.Content, "BOTTOMLEFT", x1, 0)
		end
		art:SetTexture(info.file)
		art:SetTexCoord(l + (r - l) * x0 / w, l + (r - l) * x1 / w, t, b)
		art:SetGradient("HORIZONTAL", CreateColor(1, 1, 1, a0 * ART_ALPHA), CreateColor(1, 1, 1, a1 * ART_ALPHA))
		tint:SetGradient("HORIZONTAL", CreateColor(sr, sg, sb, a0 * TINT_ALPHA), CreateColor(sr, sg, sb, a1 * TINT_ALPHA))
	end
end

local function build()
	-- Three four-column trees side by side, on the compact grid.
	f = ns.Shell(NAME, { width = 780, height = 650, searchPlaceholder = "Search talents", onSearch = function(text)
		query = (text or ""):lower()
		if f:IsShown() then M.Show() end
	end })
	ns.Dock(f)
	ns.WindowMenu(f, "talents")
	ns.Compact(f)
	-- The stock search options, on a filter at the tab row's end, its
	-- dropdown holding the search too (as the Spellbook's), lit while a
	-- search runs or an option is on.
	local function items()
		local function flip(set)
			return function()
				set()
				M.Show()
				ns.FilterMenu(f, items())
			end
		end
		local list = {
			{ text = CLASS_TALENT_SEARCH_OPTION_HIDE_PASSIVES or "Hide passives", checked = hidePassives, onClick = flip(function() hidePassives = not hidePassives end) },
			{ text = CLASS_TALENT_SEARCH_OPTION_SHOW_RANKS or "Show ranks", checked = showRanks, onClick = flip(function() showRanks = not showRanks end) },
		}
		if hidePassives or showRanks then
			list[#list + 1] = { separator = true }
			list[#list + 1] = { text = "Clear filters", onClick = function() hidePassives, showRanks = false, false; M.Show() end }
		end
		return list
	end
	ns.SearchInFilter(f, function() ns.FilterMenu(f, items()) end)
	f.psArt, f.psTint, f.psStripe = {}, {}, {}
	for i = 1, 2 do
		f.psStripe[i] = f.Content:CreateTexture(nil, "BORDER")
		f.psStripe[i]:SetTexture("Interface\\Buttons\\WHITE8X8")
	end
	for i = 1, ART_PIECES do
		f.psArt[i] = f.Content:CreateTexture(nil, "BACKGROUND", nil, 2)
		f.psTint[i] = f.Content:CreateTexture(nil, "BACKGROUND", nil, 3)
		f.psTint[i]:SetTexture("Interface\\Buttons\\WHITE8X8")
	end
	-- Repainted with the theme: the wash is Polestar's sky.
	W.Painter(f.psTint[1], function() paintArt() end)
	f.psHeads = {}
	f.psEmpty = W.Text(f.Body, "default", "textDim")
	f.psEmpty:SetPoint("TOPLEFT", f.Body, "TOPLEFT", f.psPad, -24)
	-- The stock window's sounds: it never opens now to play them.
	f:HookScript("OnShow", function() PlaySound(SOUNDKIT.UI_CLASS_TALENT_OPEN_WINDOW) end)
	f:HookScript("OnHide", function() PlaySound(SOUNDKIT.UI_CLASS_TALENT_CLOSE_WINDOW) end)
	Polestar.CloseOnEscape(NAME)
end

local function refresh()
	if group > numGroups() then group = activeGroup() end
	-- The stock spec tabs on top: the active spec with the dot, neither with a
	-- count (ns.TopNav shows a dot or a count, never both; the points spent
	-- are in each tree's heading). Secondary stays there before dual spec is learnt: locked,
	-- receding, its tooltip saying how to learn it, as the stock tab.
	local nav = {}
	for g = 1, 2 do
		local active, locked = g == activeGroup(), g > numGroups()
		nav[g] = { key = g, label = g == 1 and (DUAL_SPEC_PRIMARY or "Primary") or (DUAL_SPEC_SECONDARY or "Secondary"),
			dot = active or nil, locked = locked or nil,
			tip = locked and (TALENT_SPEC_LOCKED or "Learn Dual Talent Specialization from a class trainer.") or nil }
	end
	ns.TopNav(f, nav, group, function(k)
		group = k
		M.Show()
	end)
	local config = configOf(group)
	local _, left = spentIn(config)
	found = 0
	local height = paintTrees(config)
	for _, x in ipairs(M.extras) do if x.paint then x.paint(f, nodes) end end
	local active = group == activeGroup()
	local staged = active and config and not committing and C_Traits.ConfigHasStagedChanges(config)
	-- A spec without a combat config (a second spec just bought) has its talents
	-- made by the client once activated (TRAIT_CONFIG_CREATED), as the stock frame waits.
	local made = config or not C_SpecializationInfo.HasPlayerEarnedATalentPoint()
	f.psEmpty:SetText(made and "No talents yet: they open at level 10."
		or active and "Loading this spec's talents…" or "Activate this spec to spend its points.")
	local sub
	if not made and not activating then
		sub = active and "Loading this spec's talents…" or "Not your active spec"
	elseif query ~= "" then
		sub = found == 1 and "1 talent matches" or ("%d talents match"):format(found)
	elseif activating then
		sub = "Switching to this spec…"
	elseif not active then
		sub = "Not your active spec"
	elseif committing then
		sub = "Applying your talents…"
	else
		sub = left == 0 and "Every point is spent" or left == 1 and "1 point to spend" or ("%d points to spend"):format(left)
		if staged then sub = sub .. ". Your changes are not applied yet" end
	end
	-- The subject (the character) leads the subtitle.
	local className, classToken = UnitClass("player")
	W.ShellTitle(f, "Talents", ("Level %d %s · %s"):format(UnitLevel("player"), ns.ClassText(classToken, className), sub))
	W.SetIconState(f.psFilter, hidePassives or showRanks or query ~= "")
	-- Apply and Undo always there, so the layout never moves; disabled as
	-- Polestar disables (faded to 45%) while nothing is staged. On the spec
	-- that is not active, Activate takes Apply's place, as the stock frame's
	-- ActivateButton. The right side lays out from the edge.
	local why = not active and "Not your active spec" or committing and "Applying your talents…" or nil
	local first = active and { label = "Apply", onClick = apply, opts = { primary = true } }
		or { label = TALENT_SPEC_ACTIVATE or "Activate", onClick = activate, opts = { primary = true } }
	local footLeft = { { label = "Reset", onClick = reset } }
	for _, x in ipairs(M.extras) do footLeft[#footLeft + 1] = x.button end
	ns.Footer(f, footLeft, { first, { label = "Undo", onClick = undo } })
	for i = 2, #footLeft do
		local b = f.footerButtons.left[i]
		if footLeft[i].tip and not b.psTip then
			b.psTip, b.psTipLines = footLeft[i].tip, footLeft[i].tipLines
			b:HookScript("OnEnter", W.SimpleTip)
			b:HookScript("OnLeave", W.HideTip)
		end
	end
	local reset_ = f.footerButtons.left[1]
	reset_.psDanger = true
	W.RepaintButton(reset_)
	local resetWhy = why or activating and "Switching to this spec…" or (spentIn(config) == 0 and "No points spent") or nil
	ns.SetEnabled(reset_, not resetWhy, resetWhy)
	-- A disabled one says why in its tooltip; Apply also waits on the
	-- client's CanChangeTalents, as the stock Apply does.
	local can, canAdd, err = C_ClassTalents.CanChangeTalents()
	local apply_, undo_ = f.footerButtons.right[1], f.footerButtons.right[2]
	if active then
		local applyWhy = why or (not staged and "Nothing to apply") or (not (can or canAdd) and (err or "Talents cannot be changed now")) or nil
		ns.SetEnabled(apply_, not applyWhy, applyWhy)
	else
		local applyWhy = activating and "Switching to this spec…" or (InCombatLockdown() and "Not in combat") or nil
		ns.SetEnabled(apply_, not applyWhy, applyWhy)
	end
	local undoWhy = why or (not staged and "Nothing to undo") or nil
	ns.SetEnabled(undo_, not undoWhy, undoWhy)
	paintArt() -- the footer sets the content's height
	W.ShellBody(f, height)
end

-- Drawn again on a look or scheme switch while open (Core/Modules.lua, repaintWindows).
function M.Repaint() if f and f:IsShown() then refresh() end end

function M.Show(g)
	if not f then build() end
	group = g or group or activeGroup()
	refresh()
	f:Show()
end

function M.Toggle()
	if f and f:IsShown() then f:Hide() else M.Show() end
end

function M.Enable()
	-- The talents key and micro button open ours; the stock window is never
	-- touched (docs/CLIENT.md, rule 8). A talent link and inspecting another
	-- player stay the game's.
	-- Not before the first talent point, as the stock micro button stays
	-- disabled until then (its overlay then hands it the click).
	local function toggle() if C_SpecializationInfo.HasPlayerEarnedATalentPoint() then M.Toggle() end end
	ns.Doors("talents", "Talents", { TOGGLETALENTS = toggle }, TalentMicroButton, M.Toggle)
	local function changed() if f and f:IsShown() and not InCombatLockdown() then refresh() end end
	-- A commit ends (applied or refused): changes are open again.
	local function committed()
		committing = false
		if f and f:IsShown() then refresh() end
	end
	-- The spec switch ends: the spec it went to is shown, now the active one.
	Polestar.RegisterEvent("ACTIVE_TALENT_GROUP_CHANGED", function()
		activating = nil
		if f and f:IsShown() then group = activeGroup(); refresh() end
	end)
	Polestar.RegisterEvent("TRAIT_CONFIG_UPDATED", committed)
	Polestar.RegisterEvent("CONFIG_COMMIT_FAILED", committed)
	-- TRAIT_CONFIG_CREATED and PLAYER_TALENT_UPDATE: a fresh spec's config is made after the switch.
	for _, e in ipairs({ "TRAIT_NODE_CHANGED", "TRAIT_TREE_CURRENCY_INFO_UPDATED", "TRAIT_CONFIG_CREATED",
		"PLAYER_TALENT_UPDATE", "ACTIVE_COMBAT_CONFIG_CHANGED", "PLAYER_REGEN_ENABLED" }) do
		Polestar.RegisterEvent(e, changed)
	end
end

-- The stock window, for the button that switches back to ours (Core/WindowMenu.lua).
function M.stock() return PlayerSpellsFrame and PlayerSpellsFrame.TalentsFrame:IsShown() and PlayerSpellsFrame end

ns.Module("talents", M)
