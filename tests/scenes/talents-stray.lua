--@ title: Talents: a node off the trees
--@ roots: PolestarUITalents
--@ stubs: stub_talents.lua
-- A player's live tree had one node far right of its tree and far below every tree: the grid's cell was a quarter of the largest step, so that one gap swallowed every row and each tree drew in one overlapping row. The cell is now the smallest step past the client's jitter, whatever lies far off; a node the stock canvas does not draw (SubTreeSelection, a sub-tree's) is left out.
local function check(what)
	local seen, rowOf, n = {}, {}, 0
	for _, b in ipairs({ PolestarUITalents.Body:GetChildren() }) do
		if b.psInfo and b:IsShown() and b.psInfo.ID ~= 99999 then
			n = n + 1
			local _, _, _, x, y = b:GetPoint(1)
			local key = x .. "," .. y
			assert(not seen[key], what .. ": two talents on one spot " .. key)
			seen[key] = true
			-- A tier is a row: every talent of one tier on one row, each tier on its own.
			local tier = b.psTree .. math.floor((b.psInfo.posY - 1500) / 600 + 0.5)
			assert(rowOf[tier] == nil or rowOf[tier] == y, what .. ": a tier on two rows")
			rowOf[tier] = y
		end
	end
	local ys = {}
	for tier, y in pairs(rowOf) do
		local t = tier:match("^%D+")
		ys[t] = ys[t] or {}
		for _, other in ipairs(ys[t]) do assert(other ~= y, what .. ": two tiers of " .. t .. " on one row") end
		table.insert(ys[t], y)
	end
	assert(n > 30, what .. ": talents missing (" .. n .. ")")
	-- Every prerequisite between two drawn talents is a shown line between them, in the
	-- stock arrows' colours (met, open, gated), never the faint border wash.
	local drawn, line = {}, {}
	for _, b in ipairs({ PolestarUITalents.Body:GetChildren() }) do
		if b.psInfo and b:IsShown() then drawn[b.psInfo.ID] = b end
	end
	for _, l in ipairs({ PolestarUITalents.Body:GetChildren() }) do -- the stub keeps a Line with the frames
		if l.startPoint and l:IsShown() then line[l.startPoint[2]] = line[l.startPoint[2]] or {}; line[l.startPoint[2]][l.endPoint[2]] = l end
	end
	local T, edges = Polestar.Theme, { accent = 0, textMuted = 0, textOff = 0 }
	for id, b in pairs(drawn) do
		for _, e in ipairs(b.psInfo.visibleEdges or {}) do
			local to = drawn[e.targetNode]
			if to then
				local l = line[b] and line[b][to]
				assert(l, what .. ": no line for the prerequisite " .. id .. " -> " .. e.targetNode)
				local token = e.isActive and "accent" or to.psInfo.isAvailable and "textMuted" or "textOff"
				local r, g, bl = T.Color(token)
				local c = l.color or {}
				assert(c[1] == r and c[2] == g and c[3] == bl, what .. ": line " .. id .. " not in " .. token)
				-- Between the icons, never through a (faded) icon's middle: bottom to top down a
				-- column, side to side along a row.
				local dx, dy = to.psInfo.col - b.psInfo.col, to.psInfo.row - b.psInfo.row
				local want = dy > 0 and "BOTTOM TOP" or dy < 0 and "TOP BOTTOM" or dx > 0 and "RIGHT LEFT" or "LEFT RIGHT"
				assert(l.startPoint[1] .. " " .. l.endPoint[1] == want, what .. ": line " .. id .. " not edge to edge: " .. l.startPoint[1] .. " " .. l.endPoint[1])
				edges[token] = edges[token] + 1
			end
		end
	end
	assert(edges.accent + edges.textMuted + edges.textOff == 7, what .. ": the 7 prerequisites of the mage tree not all drawn")
end
local function stray()
	for _, b in ipairs({ PolestarUITalents.Body:GetChildren() }) do
		if b.psInfo and b:IsShown() and b.psInfo.ID == 99999 then return b end
	end
end

-- A unit under a physical pixel (the Menu scale on a small UI scale): one pixel
-- is 1.25 units. The icon sits inside its well's border edges and under them,
-- so it cannot cover an edge (ns.ItemWell).
PixelUtil = { GetNearestPixelSize = function() return 1.25 end }
stub.fire("UI_SCALE_CHANGED")
-- A plain node far off: the trees keep their grid, the node draws far below them.
stub.stray = {}
PolestarUI.Show("talents")
check("a plain node off the trees")
for _, b in ipairs({ PolestarUITalents.Body:GetChildren() }) do
	if b.psInfo and b:IsShown() then
		local e = b.psBorder
		local _, l, lp = b.Icon:GetPoint(1)
		local _, r, rp = b.Icon:GetPoint(2)
		assert(l == e[3] and lp == "TOPRIGHT" and r == e[4] and rp == "BOTTOMLEFT", "a talent's icon not inside its border edges")
		assert(e[1]:GetHeight() == 1.25 and e[3]:GetWidth() == 1.25, "a talent's border not one physical pixel")
		-- Off the pixel grid (ns.Crisp), the rank chip's too: snapped, the client drops
		-- sides of a 1-pixel edge at a fractional scale.
		for _, set in ipairs({ e, b.Chip.psBorder or {} }) do
			for i = 1, #set do
				assert(set[i].snapToPixelGrid == false and set[i].texelSnappingBias == 0, "a talent's (or its rank chip's) border edge snaps to the pixel grid")
			end
		end
		-- The client snaps an edge and the icon to the pixel grid each its own way: the
		-- icon must draw under every edge, or it covers a side where they round apart.
		local il, is = b.Icon:GetDrawLayer()
		for i = 1, 4 do
			local el, es = e[i]:GetDrawLayer()
			assert(il == el and is < es or il == "BACKGROUND" and el ~= "BACKGROUND", "a talent's icon draws over its border edge " .. i)
		end
	end
end
assert(stray(), "a plain node off the trees not drawn")
-- The stock canvas leaves out a SubTreeSelection node and a sub-tree's node.
stub.stray = { type = Enum.TraitNodeType.SubTreeSelection }
PolestarUI.Show("talents")
check("a SubTreeSelection node")
assert(not stray(), "a SubTreeSelection node drawn")
stub.stray = { subTreeID = 7 }
PolestarUI.Show("talents")
check("a sub-tree's node")
assert(not stray(), "a sub-tree's node drawn")
-- The Menu scale changing under open wells: each border is laid again at one
-- physical pixel of the new scale (PixelUtil as the client's, 1080 pixels high).
-- A border left at the old scale's pixel is under one at a smaller scale, and
-- the client drops sides of it.
PixelUtil = { GetNearestPixelSize = function(size, scale, least)
	local k = 768 / 1080
	return math.max(least or 0, math.floor(size * scale / k + 0.5)) * k / scale
end }
stub.fire("UI_SCALE_CHANGED")
stub.stray = nil
PolestarUI.Show("talents")
for _, menu in ipairs({ 0.7, 1.4 }) do
	Polestar.Set("ui.menuScale", menu)
	stub.advance(0.1)
	for _, b in ipairs({ PolestarUITalents.Body:GetChildren() }) do
		if b.psInfo and b:IsShown() then
			local px = PixelUtil.GetNearestPixelSize(1, b:GetEffectiveScale(), 1)
			for i = 1, 4 do
				local e = b.psBorder[i]
				local n = i <= 2 and e:GetHeight() or e:GetWidth()
				assert(math.abs(n - px) < 1e-9, ("Menu scale %s: a talent's border edge %d is %.3f units, a pixel is %.3f"):format(menu, i, n, px))
			end
		end
	end
end
Polestar.Set("ui.menuScale", 1)
-- The scheme switched while the window shows: its lines, which its refresh colours, follow
-- (Core/Modules.lua's repaintWindows: the window's Repaint after the theme's refresh), and back.
local scheme = Polestar.Get("ui.scheme")
Polestar.Set("ui.scheme", scheme == "graphite" and "dusk" or "graphite")
check("the scheme switched")
Polestar.Set("ui.scheme", scheme)
check("the scheme back")
stub.assertNoErrors()
