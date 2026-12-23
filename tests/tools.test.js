'use strict';
// tools/release.js's arguments (always with --dry-run: nothing here may release) and tools/new-window.js's
// lines in the .toc and docs/MAP.md, in a made-up repo in the temp folder.

const test = require('node:test');
const assert = require('node:assert');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');

const ROOT = path.join(__dirname, '..');
const node = (script, ...args) => spawnSync(process.execPath, [script, ...args], { encoding: 'utf8' });

test('release.js refuses unknown flags, extra arguments and a version that is not higher', () => {
	const release = (...args) => {
		const r = node(path.join(ROOT, 'tools', 'release.js'), '--dry-run', ...args);
		assert.strictEqual(r.status, 1, r.stdout);
		return r.stderr;
	};
	assert.match(release('--dryrun'), /unknown argument "--dryrun"/);
	assert.match(release('-push'), /unknown argument "-push"/);
	assert.match(release('patch', '9.9.9'), /unknown argument "9\.9\.9"/);
	assert.match(release('0.0.1'), /0\.0\.1 is not higher than/);
	const cur = fs.readFileSync(path.join(ROOT, 'PolestarUI.toc'), 'utf8').match(/^## Version: (\S+)/m)[1];
	assert.match(release(cur), /is not higher than/);
});

test('new-window.js adds one .toc line and one docs/MAP.md row, in the Windows table', () => {
	const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'pui-window-'));
	for (const d of ['tools', 'docs/windows', 'Modules', 'tests/lua', 'tests/scenes']) fs.mkdirSync(path.join(tmp, d), { recursive: true });
	for (const f of ['tools/new-window.js', 'docs/MAP.md', 'PolestarUI.toc']) fs.copyFileSync(path.join(ROOT, f), path.join(tmp, f));
	const make = () => {
		const r = node(path.join(tmp, 'tools', 'new-window.js'), 'barber', 'BarberShopFrame');
		assert.strictEqual(r.status, 0, r.stderr);
		return fs.readFileSync(path.join(tmp, 'docs', 'MAP.md'), 'utf8');
	};
	const map = make();
	const windows = map.split(/^## /m).find((s) => s.startsWith('Windows')).trimEnd().split(/\r?\n/);
	assert.match(windows.at(-1), /^\| `Modules\/Barber\.lua` \| barber \| .* \| `docs\/windows\/barber\.md` \| barber \|$/);
	assert.strictEqual(map.split(/\r?\n/).length, fs.readFileSync(path.join(ROOT, 'docs', 'MAP.md'), 'utf8').split(/\r?\n/).length + 1);
	// Made again (its files deleted, the row left): still one row and one .toc line.
	for (const f of ['Modules/Barber.lua', 'tests/lua/stub_barber.lua', 'tests/scenes/barber.lua']) fs.rmSync(path.join(tmp, f));
	assert.strictEqual(make(), map);
	assert.strictEqual(fs.readFileSync(path.join(tmp, 'PolestarUI.toc'), 'utf8').split('Barber.lua').length, 2);
	fs.rmSync(tmp, { recursive: true, force: true });
});
