'use strict';
// tools/live.js and the PolestarUI_Live addon end to end, without the game: tests/lua/live_harness.lua runs the
// addon's Live.lua, loads three command slots and writes each screenshot as a PPM; here they become PNGs in a
// made-up Screenshots folder and are read back as reports and pictures.

const test = require('node:test');
const assert = require('node:assert');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');
const { findLua } = require('../tools/lib/lua');
const png = require('../tools/live/png');

const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'pui-live-'));
process.env.LIVE_OUT = path.join(tmp, 'out');
const { receive, finish, envelope, decode } = require('../tools/live');

const COMMANDS = [
	['c1', `out("hello", 1 + 1)
local f = HarnessFrame()
check(shot("the frame", f), "no picture")
check(shot("screen"), "no picture")
out(audit(f, "tag"), tree(f))
out(...)
do local h, t = probe("p", f); out(h, t, menu("p", f, true, "menu")) end
-- Seven more over seven seconds: an earlier shot's 5 s timeout must not end a later one.
for i = 1, 7 do check(shot("s" .. i, f), "lost " .. i) end
check(false, "a failing check")
wait(0.2)
keep.n = 7
PolestarUILive.upgrade = HarnessSource() -- the next command runs in a new copy of Live.lua
x = 5
return { a = 1, b = { true, "two" } }`],
	['c2', 'out(keep.n, x, ("0123456789"):rep(1200))\nerror("boom")'],
	['c3', 'this is not lua'],
];

test('live: commands run in the addon and their reports and pictures read back', async () => {
	const slots = path.join(tmp, 'slots'), shots = path.join(tmp, 'Screenshots');
	fs.mkdirSync(shots, { recursive: true });
	COMMANDS.forEach(([id, src], i) => {
		const dir = path.join(slots, `PolestarUI_Live_0${i + 1}`);
		fs.mkdirSync(dir, { recursive: true });
		fs.writeFileSync(path.join(dir, 'Slot.lua'), `PolestarUILive.Exec(${envelope(id, src, 3600, i ? [] : ['bags', 'two "q" words'])})\n`);
	});
	// A stale command in a fourth slot (expired: the harness's clock is past 5) is not run.
	fs.mkdirSync(path.join(slots, 'PolestarUI_Live_04'), { recursive: true });
	fs.writeFileSync(path.join(slots, 'PolestarUI_Live_04', 'Slot.lua'), 'PolestarUILive.Exec({ id = "c4", expires = 5, src = [[out("stale")]] })\n');

	const r = spawnSync(findLua(), [path.join(__dirname, 'lua', 'live_harness.lua'), path.join(__dirname, '..', 'tools', 'live', 'PolestarUI_Live', 'Live.lua'), slots, shots, '4'], { encoding: 'utf8' });
	assert.strictEqual(r.status, 0, r.stderr + r.stdout);

	for (const name of fs.readdirSync(shots)) {
		const b = fs.readFileSync(path.join(shots, name));
		const head = b.toString('latin1', 0, 20).match(/^P6\n(\d+) (\d+)\n255\n/);
		const w = +head[1], h = +head[2];
		// As the client writes them: RGBA.
		const rgb = b.subarray(head[0].length), data = Buffer.alloc(w * h * 4, 255);
		for (let i = 0; i < w * h; i++) rgb.copy(data, i * 4, i * 3, i * 3 + 3);
		fs.writeFileSync(path.join(shots, name.replace('.ppm', '.png')), png.write({ w, h, bpp: 4, data }));
		fs.rmSync(path.join(shots, name));
	}
	// Someone else's screenshot in the same folder is left alone.
	fs.writeFileSync(path.join(shots, 'WoWScrnShot_010126_999999.png'), png.write({ w: 64, h: 64, bpp: 3, data: Buffer.alloc(64 * 64 * 3, 200) }));
	assert.strictEqual(decode(png.read(fs.readFileSync(path.join(shots, 'WoWScrnShot_010126_999999.png')))), null);

	const seen = new Set(), lines = [];
	const write = fs.writeSync;
	fs.writeSync = (fd, s) => (fd === 1 ? lines.push(String(s)) : write(fd, s)); // finish says its lines on stdout
	let got1, got2, got3, code1, code2, code3;
	try {
		got1 = await receive(shots, seen, 'c1', 5); code1 = finish('c1', got1, { timeout: 5 }, Date.now());
		got2 = await receive(shots, seen, 'c2', 5); code2 = finish('c2', got2, { timeout: 5 }, Date.now());
		got3 = await receive(shots, seen, 'c3', 5); code3 = finish('c3', got3, { timeout: 5 }, Date.now());
	} finally { fs.writeSync = write; }
	const said = lines.join('');

	const a = got1.report;
	assert.strictEqual(a.ok, true, said);
	assert.deepStrictEqual(a.out.slice(0, 1), ['hello 2']);
	assert.match(a.out[1], /^1 Frame HarnessFrame 20,280 100x50\n {2}FontString HarnessFrame\.Title 20,320 250x10 "A title that does not fit" TRUNCATED$/);
	assert.strictEqual(a.out[2], 'bags two "q" words');
	assert.strictEqual(a.out[3], '0 0 false', 'probe and menu run (nothing to hover, no button)');
	assert.strictEqual(a.out[4], '{"a":1,"b":[true,"two"]}');
	assert.deepStrictEqual(a.checks, ['tag: text outside the window by 0,0,148,0 (left, top, right, bottom): HarnessFrame.Title', 'a failing check']);
	assert.deepStrictEqual(a.notes, ['tag: text cut "A title that does not fit": HarnessFrame.Title']);
	assert.strictEqual(a.shots.length, 9);
	assert.deepStrictEqual(a.shots.slice(0, 2).map((s) => [s.label, s.ok, s.x, s.y, s.w, s.h]), [['the frame', true, 20, 280, 100, 50], ['screen', true, undefined, undefined, undefined, undefined]]);
	assert.strictEqual(code1, 1, 'a failed check is not a pass');
	assert.deepStrictEqual([a.slot, a.left, a.boot, a.from], [1, 3, 1, 'resize']);
	const cut = png.read(fs.readFileSync(path.join(tmp, 'out', 'latest', 'the-frame.png')));
	assert.deepStrictEqual([cut.w, cut.h, cut.data[0], cut.data[1], cut.data[2]], [100, 50, 30, 60, 90]);
	const whole = png.read(fs.readFileSync(path.join(tmp, 'out', 'latest', 'screen.png')));
	assert.deepStrictEqual([whole.w, whole.h], [320, 180]);

	const b = got2.report; // an error, after a report of three data frames; keep lasts, a command's globals do not
	assert.strictEqual(b.ok, false);
	assert.deepStrictEqual([b.slot, b.left, b.boot], [2, 2, 1], 'the upgraded copy carries on');
	assert.match(b.err, /boom/);
	assert.strictEqual(b.out[0], '7 nil ' + '0123456789'.repeat(1200));
	assert.strictEqual(code2, 1);
	assert.match(got3.report.err, /^syntax: /);
	assert.strictEqual(code3, 1);
	assert.match(said, /LIVE c1 ok/);
	assert.match(said, /LIVE c2 FAILED/);
	assert.match(said, /the-frame\.png {2}100x50 {2}~7 tokens/);

	// Ours are gone from the game's folder, the other one stays; the expired command never answered.
	assert.deepStrictEqual(fs.readdirSync(shots), ['WoWScrnShot_010126_999999.png']);
	fs.rmSync(tmp, { recursive: true, force: true });
});
