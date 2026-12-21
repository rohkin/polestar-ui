--@ title: Loot feed: secret lines skipped, combat, Reduce motion
--@ roots: PolestarUILootFeed
--@ stubs: stub_lootfeed.lua
-- A chat line the client hands over secret (CHAT_MSG_SKILL in chat lockdown) is skipped without an error. In combat a loot line still shows: nothing of the feed is protected. A new row slides in and sweeps light, an epic bursts; under Polestar's Reduce motion none of it plays and rows leave at once. Drawn: the epic and the item looted in combat.
local F = PolestarUILootFeed
local function shown()
	local out = {}
	for _, r in ipairs({ F:GetChildren() }) do if r:IsShown() then out[#out + 1] = r end end
	return out
end
stub.lootLine(stub.SECRET)
stub.moneyLine(stub.SECRET)
stub.skillLine(stub.SECRET)
assert(#shown() == 0 and not F:IsShown(), "a secret line showed")
-- Motion: the slide, the sweep and the epic's burst.
stub.lootLine("You receive loot: " .. stub.lootLink(873) .. ".")
local r = shown()[1]
assert(r.In.plays == 1 and r.SweepAnim.plays == 1 and r.BurstAnim.plays == 1, "no slide, sweep or burst")
stub.lootLine("You receive loot: " .. stub.lootLink(873) .. ".")
assert(r.Bump.plays == 1 and r.Swell.plays == 1 and r.SweepAnim.plays == 2, "no bump on a merge")
assert(r.SweepClip.clips and r.Sweep:GetParent() == r.SweepClip, "the sweep is not clipped to the row")
for _, a in ipairs({ r.Bump:GetAnimations() }) do assert(a:GetObjectType() ~= "Scale", "the merge scales the row") end
-- Reduce motion: nothing plays, and a row leaves without fading.
Polestar.Set("ui.reduceMotion", true)
stub.lootLine("You receive loot: " .. stub.lootLink(3307) .. ".")
local r2 = shown()[2]
assert(r2 ~= r and (r2.In.plays or 0) == 0 and (r2.SweepAnim.plays or 0) == 0, "animated under Reduce motion")
stub.advance(5.1)
assert(#shown() == 0 and (r.Out.plays or 0) == 0, "faded out under Reduce motion")
Polestar.Set("ui.reduceMotion", false)
-- Combat.
stub.inCombat = true
stub.lootLine("You receive loot: " .. stub.lootLink(873) .. ".")
stub.lootLine("You create: " .. stub.lootLink(9887) .. "x5.")
assert(#shown() == 2, "combat stopped the feed")
stub.inCombat = false
stub.assertNoErrors()
