--@ title: Core: other addons doing the same job
--@ roots: PolestarModal
--@ stubs: stub_clash.lua
-- Details and Bartender4 loaded, ours on: one dialog at login, a row per addon's set of modules (the bag bar and micro menu with the bars); Save keeps ours where on, switches ours off where off, and never asks again.
local ns = PolestarUI
assert(PolestarModal and PolestarModal:IsShown(), "no clash dialog at login")
local keys = {}
for _, r in ipairs(ns.Clashes()) do keys[#keys + 1] = table.concat(r.keys, "+") .. "=" .. table.concat(r.addons, "+") end
assert(table.concat(keys, ",") == "actionbars+bagbar+micromenu=Bartender4,damagemeter=Details", table.concat(keys, ","))
stub.assertNoErrors()
--@ panel
--@ roots: PolestarModal
--@ stubs: stub_clash.lua
-- Theirs for the damage meter (its row's switch off), ours for the bars: saved, never asked again; Glass loaded later asks about the chat alone.
local ns = PolestarUI
local rows = { ns.clashBody:GetChildren() }
stub.RunScript(rows[#rows], "OnClick")
print = function() end
PolestarModal.Box.Action:Click()
assert(not PolestarModal:IsShown(), "the dialog stayed")
assert(not ns.Enabled("damagemeter") and PolestarUIDB.modules.damagemeter == false, "ours not off beside Details")
assert(ns.Enabled("actionbars"), "ours went off where kept")
assert(PolestarUIDB.clashes["Details:damagemeter"] == "theirs" and PolestarUIDB.clashes["Bartender4:actionbars"] == "ours", "not remembered")
assert(#ns.Clashes() == 0, "still undecided")
assert(C_AddOns.IsAddOnLoaded("Details"), "the other addon was touched")
stub.addonsLoaded.Glass = true
ns.AskClashes()
local list = ns.Clashes()
assert(PolestarModal:IsShown() and #list == 1 and list[1].keys[1] == "chat" and #list[1].keys == 1, "asked again, or not about Glass")
stub.assertNoErrors()
--@ panel
--@ roots: PolestarModal
--@ stubs: stub_daylight.lua
-- DaylightUI's suite: its core's windows in one row, each part's own; its Bags' stand-in Baganator (no skin API) leaves our Bags unblocked, asked here.
local ns = PolestarUI
assert(PolestarModal:IsShown() and not ns.modules.bags.blockedBy, "Baganator's stand-in blocked our bags")
local keys = {}
for _, r in ipairs(ns.Clashes()) do keys[#keys + 1] = table.concat(r.keys, "+") .. "=" .. table.concat(r.addons, "+") end
assert(keys[1]:find("^character%+spellbook") and keys[1]:find("=DaylightUI$"), keys[1])
assert(table.concat(keys, ","):find("bags%+bank=DaylightUI_Bags"), table.concat(keys, ","))
stub.assertNoErrors()
