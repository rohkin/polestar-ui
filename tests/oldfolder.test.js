'use strict';
// The addon folder was Polestar_UI; an old copy left installed beside PolestarUI starts none of
// our modules, is disabled and gets one chat line asking to delete it.

const test = require('node:test');
const { dumpPanel, metricsLua, loadFonts } = require('../tools/preview');

const run = (old) => dumpPanel({
	roots: [], stubs: [],
	saved: `${old ? 'table.insert(stub.addons, { name = "Polestar_UI", loaded = true })' : ''}
C_AddOns.DisableAddOn = function(n) stub.disabledAddOn = n end
stub.printed = {}
local print0 = print
print = function(m, ...) table.insert(stub.printed, tostring(m)); return print0(m, ...) end`,
	script: `local started = 0
for _, key in ipairs(PolestarUI.order) do if PolestarUI.modules[key].psStarted then started = started + 1 end end
local said = 0
for _, m in ipairs(stub.printed) do if m:find("old Polestar_UI folder", 1, true) then said = said + 1 end end
if ${old} then
	assert(started == 0, started .. " modules started beside the old folder")
	assert(said == 1, "the delete line printed " .. said .. " times")
	assert(stub.disabledAddOn == "Polestar_UI", "the old addon was not disabled")
	assert(PolestarUIDB.setupSeen == 0, "a first install stopped here: the setup is not due at the next login")
	PolestarUI.Show("spellbook")
	assert(not (PolestarUISpellbook and PolestarUISpellbook:IsShown()), "a window opened beside the old folder")
else
	assert(started > 0 and said == 0 and stub.disabledAddOn == nil, "the guard fired without the old folder")
end`,
}, metricsLua(loadFonts()));

test('an old Polestar_UI folder: no module starts, it is disabled, one line says so', () => { run(true); });
test('without it, modules start as before', () => { run(false); });

// W.ScaleSetting and W.SETTINGS_SCALE_BASE came with Polestar 0.4.3; the minimum is 0.4.0.
test('on Polestar 0.4.0 the places of 0.3 still carry over', () => {
	dumpPanel({
		roots: [], stubs: ['stub_movers.lua'],
		// Polestar's own shell (0.5.0 here) needs them back after the login.
		saved: `PolestarUIDB = { pos = { PolestarUIBagsBackpack = { 300, 600 } } }
local W = Polestar.Widgets
stub.scale = { W.ScaleSetting, W.SETTINGS_SCALE_BASE }
W.ScaleSetting, W.SETTINGS_SCALE_BASE = nil, nil
Polestar.Set("ui.menuScale", 1.2)`,
		script: `Polestar.Widgets.ScaleSetting, Polestar.Widgets.SETTINGS_SCALE_BASE = unpack(stub.scale)
stub.switchLayout(1)
local p = PolestarUIDB.places.Modern and PolestarUIDB.places.Modern.PolestarUIBagsBackpack
assert(PolestarUIDB.placesVersion == 1 and p and math.abs(p[3] - 360) < 1e-6 and math.abs(p[4] - 720) < 1e-6, "not carried over")`,
	}, metricsLua(loadFonts()));
});
