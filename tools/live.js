'use strict';
// live <command> (docs/live.md): runs Lua in the running game through the PolestarUI_Live dev addon and reads the
// answer back, with no reload and no input sent to the game.
//   setup                 writes the command slots (tools/live/slots, gitignored) and links them and the addon
//   unlink                removes those links
//   run <file.lua>        runs the file in the game now; `eval "<lua>"` the same for a line
//   boot <file.lua>       runs it once after the next reload or login (waits for it); `boot -e "<lua>"`;
//                         `later`: queues it (7 days) and exits, the game may be shut; `collect` reads its report
//                         a running game shows its reload button meanwhile (note=<text> under it)
//   remind ["<text>"|off] shows the game's reload button (the player's click reloads), or hides it
//   upgrade               replaces the addon's running Live.lua with the file on disk (no reload)
//   signal                only the signal (the game loads its next slot)
//   decode <png>...       what a screenshot carries
// Options, without dashes through npm: timeout=<s> (run 60, boot 900), ttl=<s> a command stays valid (120, boot: the timeout),
// keep (leave our screenshots in the game's folder), nosignal (the user types /puilive), exe=<regex> (^wow).
// In: the command is written into every slot's Slot.lua; each slot is a load on demand addon the game reads from
// disk as it loads it, on the signal: the game window made 16 px narrower and put back (SetWindowPos), which the
// addon hears as DISPLAY_SIZE_CHANGED. Out: screenshots the addon takes, data as coloured cells (see Live.lua).
// Exit 1 when the command failed, a check failed, the client logged an error meanwhile, or no answer came.

const fs = require('node:fs');
const path = require('node:path');
const zlib = require('node:zlib');
const { spawnSync } = require('node:child_process');
const { findAddons } = require('./link.js');
const png = require('./live/png.js');

const ROOT = path.resolve(__dirname, '..');
const ADDON = path.join(__dirname, 'live', 'PolestarUI_Live');
const SLOTDIR = path.join(__dirname, 'live', 'slots');
const OUT = process.env.LIVE_OUT || path.join(ROOT, 'screenshots', 'game', 'live');
const PENDING = path.join(OUT, 'pending.json'); // a command queued with `boot ... later`
const SLOTS = 40, CELL = 4, MAGIC = [7, 0, 7, 0, 1, 2, 4, 7], HEAD = 18, RUNS_KEPT = 20;
const slotName = (i) => `PolestarUI_Live_${String(i).padStart(2, '0')}`;
const say = (s) => fs.writeSync(1, s + '\n');
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const rel = (p) => path.relative(ROOT, p).replace(/\\/g, '/');

// ---- reading a screenshot

function adler(buf) {
	let a = 1, b = 0;
	for (let i = 0; i < buf.length; i++) { a = (a + buf[i]) % 65521; b = (b + a) % 65521; }
	return (b * 65536 + a) >>> 0;
}

// Cells from..from+n of a grid `cols` wide, each 0..7 from the pixel at its middle.
function cells(img, cols, from, n) {
	const out = new Uint8Array(n);
	for (let k = 0; k < n; k++) {
		const i = from + k, x = (i % cols) * CELL + 2, y = Math.floor(i / cols) * CELL + 2;
		if (x >= img.w || y >= img.h) return null;
		const p = (y * img.w + x) * img.bpp;
		out[k] = (img.data[p] > 127 ? 1 : 0) | (img.data[p + 1] > 127 ? 2 : 0) | (img.data[p + 2] > 127 ? 4 : 0);
	}
	return out;
}

function bytes(c) {
	const out = Buffer.alloc((c.length / 8) * 3);
	for (let g = 0; g * 8 < c.length; g++) {
		let x = 0;
		for (let k = 0; k < 8; k++) x = x * 8 + c[g * 8 + k];
		out[g * 3] = x >> 16; out[g * 3 + 1] = (x >> 8) & 255; out[g * 3 + 2] = x & 255;
	}
	return out;
}

// null: not one of ours. Else { kind (1 data, 2 picture), flags, cols, number, frame, frames, boot, payload }.
function decode(img) {
	const wide = Math.floor(img.w / CELL);
	const m = cells(img, wide, 0, MAGIC.length);
	if (!m || MAGIC.some((v, i) => m[i] !== v)) return null;
	const hc = cells(img, wide, MAGIC.length, (HEAD / 3) * 8);
	if (!hc) return null;
	const h = bytes(hc);
	if (h[0] !== 1) return null;
	const d = { kind: h[1], flags: h[2], cols: h.readUInt16BE(3), number: h.readUInt16BE(5), frame: h[7], frames: h[8], boot: h.readUInt16BE(16) };
	const len = h.readUIntBE(9, 3), sum = h.readUInt32BE(12);
	if (d.kind === 2) return len === 0 && sum === 1 ? d : null;
	if (d.kind !== 1 || !d.cols) return null;
	const pc = cells(img, d.cols, d.cols, Math.ceil(len / 3) * 8);
	if (!pc) throw new Error(`a data frame of ${len} bytes at ${d.cols} columns does not fit ${img.w}x${img.h}`);
	d.payload = bytes(pc).subarray(0, len);
	if (adler(d.payload) !== sum) throw new Error('a data frame read back wrong (checksum): is the screenshot scaled or drawn over?');
	return d;
}

function inflate(buf) {
	try { return zlib.inflateRawSync(buf); } catch { return zlib.inflateSync(buf); }
}

// ---- the game's folders

function gameRoot() {
	const addons = findAddons(process.env);
	if (!addons) throw new Error('No WoW Forever AddOns folder found (see npm run link).');
	return { addons, root: path.resolve(addons, '..', '..') };
}

const lstat = (p) => { try { return fs.lstatSync(p); } catch { return null; } };

function setup() {
	const { addons } = gameRoot();
	const boot = path.join(ADDON, 'Boot.lua');
	if (!fs.existsSync(boot)) fs.writeFileSync(boot, 'PolestarUILiveBoot = nil\n');
	const links = [['PolestarUI_Live', ADDON]];
	for (let i = 1; i <= SLOTS; i++) {
		const name = slotName(i), dir = path.join(SLOTDIR, name);
		fs.mkdirSync(dir, { recursive: true });
		fs.writeFileSync(path.join(dir, name + '.toc'), [
			'## Interface: 16001', `## Title: Polestar: UI Live slot ${String(i).padStart(2, '0')}`,
			'## Notes: A command slot of Polestar: UI Live (tools/live.js writes it). Not shipped.',
			'## Group: PolestarUI_Live', '## Dependencies: PolestarUI_Live', '## LoadOnDemand: 1', '', 'Slot.lua', '',
		].join('\n'));
		if (!fs.existsSync(path.join(dir, 'Slot.lua'))) fs.writeFileSync(path.join(dir, 'Slot.lua'), '-- no command\n');
		links.push([name, dir]);
	}
	let made = 0;
	for (const [name, target] of links) {
		const dest = path.join(addons, name), st = lstat(dest);
		if (st) {
			let same = false;
			try { same = st.isSymbolicLink() && fs.realpathSync(dest) === fs.realpathSync(target); } catch {}
			if (!same) throw new Error(`${dest} exists and is not a link to ${target}; remove it yourself first.`);
			continue;
		}
		fs.symlinkSync(target, dest, 'junction');
		made++;
	}
	say(`Linked ${made} new (${links.length} in all) into ${addons}`);
	if (made) say('New addon folders: quit the game fully and start it again (a /reload does not find them), with "Polestar: UI Live" enabled.');
	return 0;
}

function unlink() {
	const { addons } = gameRoot();
	let n = 0;
	for (const name of ['PolestarUI_Live', ...Array.from({ length: SLOTS }, (_, i) => slotName(i + 1))]) {
		const dest = path.join(addons, name), st = lstat(dest);
		if (st && st.isSymbolicLink()) { fs.unlinkSync(dest); n++; } // the junction itself, never its contents
		else if (st) say(`${dest} is a real folder, not a link; not removing it.`);
	}
	say(`Unlinked ${n}`);
	return 0;
}

// ---- sending

function envelope(id, src, ttl, args = []) {
	let eq = '=';
	while (src.includes(']' + eq + ']')) eq += '=';
	const list = args.map((a) => JSON.stringify(String(a))).join(', '); // a JSON string of plain text reads as a Lua string
	return `{ id = "${id}", expires = ${Math.floor(Date.now() / 1000) + ttl}, args = { ${list} }, src = [${eq}[\n${src}\n]${eq}] }`;
}

function writeSlots(id, src, ttl, args) {
	if (!fs.existsSync(path.join(SLOTDIR, slotName(1)))) throw new Error('No command slots: run `npm run live setup` first.');
	const text = `PolestarUILive.Exec(${envelope(id, src, ttl, args)})\n`;
	for (let i = 1; i <= SLOTS; i++) fs.writeFileSync(path.join(SLOTDIR, slotName(i), 'Slot.lua'), text);
}

// The signal: the game window 16 px narrower, then as it was. One line: "SIG <w> <h>" or "NOGAME" / "MIN".
const PS = (exe) => ['-NoProfile', '-NonInteractive', '-EncodedCommand', Buffer.from(`
$ProgressPreference = 'SilentlyContinue'
Add-Type @"
using System; using System.Runtime.InteropServices;
public class LiveW {
	public struct R { public int l, t, r, b; }
	[DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
	[DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out R r);
	[DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
	[DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int w, int hh, uint flags);
}
"@
[void][LiveW]::SetProcessDPIAware()
$g = Get-Process | Where-Object { $_.ProcessName -match '${exe.replace(/'/g, "''")}' -and $_.MainWindowHandle -ne 0 } | Select-Object -First 1
if (-not $g) { [Console]::Out.WriteLine("NOGAME"); exit }
$h = $g.MainWindowHandle
if ([LiveW]::IsIconic($h)) { [Console]::Out.WriteLine("MIN"); exit }
$r = New-Object LiveW+R
[void][LiveW]::GetWindowRect($h, [ref]$r)
$w = $r.r - $r.l; $hh = $r.b - $r.t
[void][LiveW]::SetWindowPos($h, [IntPtr]::Zero, $r.l, $r.t, $w - 16, $hh, 0x14)
Start-Sleep -Milliseconds 300
[void][LiveW]::SetWindowPos($h, [IntPtr]::Zero, $r.l, $r.t, $w, $hh, 0x14)
[Console]::Out.WriteLine("SIG $w $hh")
`, 'utf16le').toString('base64')];

function signal(o) {
	const r = spawnSync('powershell', PS(o.exe || '^wow'), { encoding: 'utf8' });
	const line = String(r.stdout || '').trim().split(/\r?\n/).pop() || '';
	if (r.status !== 0 || !line) throw new Error('the signal helper (powershell) failed:\n' + String(r.stderr).split('\n').slice(0, 6).join('\n'));
	if (line === 'NOGAME') throw new Error('The game is not running (no window of a process matching ' + (o.exe || '^wow') + ').');
	if (line === 'MIN') throw new Error('The game window is minimised: it draws nothing. Restore it (it may stay behind other windows).');
	return line;
}

// ---- receiving

const shotNames = (dir) => { try { return fs.readdirSync(dir).filter((n) => /^WoWScrnShot_.*\.png$/i.test(n)); } catch { return []; } };

// Waits for the report of command `id` among the screenshots that appear in dir after `seen` was listed.
async function receive(dir, seen, id, timeout) {
	const sizes = new Map(), streams = new Map(), pictures = new Map(), mine = [];
	const end = Date.now() + timeout * 1000;
	while (Date.now() < end) {
		await sleep(250);
		for (const name of shotNames(dir)) {
			if (seen.has(name)) continue;
			const file = path.join(dir, name);
			let size = 0;
			try { size = fs.statSync(file).size; } catch { continue; }
			if (!size || sizes.get(name) !== size) { sizes.set(name, size); continue; } // still being written
			let img;
			try { img = png.read(fs.readFileSync(file)); } catch { sizes.set(name, -1); continue; } // not whole yet: again next round
			seen.add(name);
			const d = decode(img);
			if (!d) continue; // someone else's screenshot
			mine.push(file);
			if (d.kind === 2) { pictures.set(d.number, file); continue; }
			const key = d.boot + ':' + d.number;
			const s = streams.get(key) || streams.set(key, { parts: [], flags: d.flags, frames: d.frames }).get(key);
			s.parts[d.frame] = d.payload;
			if (s.parts.filter(Boolean).length < s.frames) continue;
			streams.delete(key);
			const body = Buffer.concat(s.parts);
			const report = JSON.parse((s.flags & 1 ? inflate(body) : body).toString('utf8'));
			if (report.id === id) return { report, pictures, mine };
			say(`  (a report of another command, ${report.id}: skipped)`);
		}
	}
	return { report: null, pictures, mine };
}

const safe = (s) => String(s).replace(/[^\w.-]+/g, '-').replace(/^-+|-+$/g, '') || 'shot';
const tokens = (w, h) => Math.round((w * h) / 750);

function finish(id, got, o, t0) {
	const { report: r, pictures, mine } = got;
	if (!r) {
		for (const f of o.keep ? [] : mine) fs.rmSync(f, { force: true });
		say(`LIVE ${id} NO ANSWER in ${o.timeout} s. Is the game running with "Polestar: UI Live" loaded, its window not minimised?`
			+ ' If the signal is not heard, type /puilive in game (then tell Claude: the signal needs another way).');
		return 1;
	}
	const dir = path.join(OUT, id), latest = path.join(OUT, 'latest');
	fs.mkdirSync(dir, { recursive: true });
	fs.mkdirSync(latest, { recursive: true });
	const errors = r.errors || [], checks = r.checks || [], shots = r.shots || [], notes = r.notes || [];
	say(`LIVE ${id} ${r.ok ? 'ok' : 'FAILED'}  ${((Date.now() - t0) / 1000).toFixed(1)} s  slot ${r.slot} (${r.left} left)  UI load ${r.boot}`
		+ `  ${r.screen ? r.screen[0] + 'x' + r.screen[1] : ''}${r.combat ? '  IN COMBAT' : ''}${r.grabber ? '' : '  (no BugGrabber: client errors unseen)'}`);
	if (!r.ok) say(`error: ${r.err}\n${String(r.stack || '').trim().split('\n').map((l) => '  ' + l).join('\n')}`);
	if ((r.out || []).length) say('out:\n' + r.out.map((l) => '  ' + String(l).replace(/\n/g, '\n  ')).join('\n'));
	if (checks.length) say(`checks failed (${checks.length}):\n` + checks.map((l) => '  ' + l).join('\n'));
	if (notes.length) say(`notes (${notes.length}):\n` + notes.map((l) => '  ' + l).join('\n'));
	if (errors.length) say(`client errors during the command (${errors.length}):\n` + errors.map((e) => `  [${e.kind}] ${String(e.msg).replace(/\n/g, '\n    ')}`).join('\n'));
	if (shots.length) say('shots:');
	for (const s of shots) {
		const file = pictures.get(s.seq);
		if (!s.ok || !file) { say(`  ${s.label}: no picture (${s.ok ? 'file not found' : 'the client failed the screenshot ' + (s.tries || 1) + ' times'})`); continue; }
		const img = png.read(fs.readFileSync(file));
		const cut = s.w > 0 && s.h > 0 ? png.crop(img, s.x, s.y, s.w, s.h) : png.half(img);
		const name = safe(s.label) + '.png', buf = png.write(cut);
		fs.writeFileSync(path.join(dir, name), buf);
		fs.writeFileSync(path.join(latest, name), buf);
		say(`  ${rel(path.join(latest, name))}  ${cut.w}x${cut.h}${s.w > 0 ? '' : ' (the screen, half size)'}  ~${tokens(cut.w, cut.h)} tokens`);
	}
	fs.writeFileSync(path.join(dir, 'report.json'), JSON.stringify(r, null, 1));
	if (!o.keep) for (const f of mine) fs.rmSync(f, { force: true }); // our own screenshots, known by their header
	const runs = fs.readdirSync(OUT).filter((n) => n !== 'latest').map((n) => ({ n, t: fs.statSync(path.join(OUT, n)).mtimeMs })).sort((a, b) => b.t - a.t);
	for (const old of runs.slice(RUNS_KEPT)) fs.rmSync(path.join(OUT, old.n), { recursive: true, force: true });
	return r.ok && !checks.length && !errors.length ? 0 : 1;
}

// ---- commands

// The Lua that shows the game's reload button with `why` under it, or hides it (why === false).
function remindLua(why) {
	return `if PolestarUILive.NeedReload then PolestarUILive.NeedReload(${why === false ? 'false' : JSON.stringify(String(why || 'A check waits for a reload.'))})`
		+ ` else print("Polestar: UI Live is older than its reload button: npm run live upgrade") end`;
}

// Before a boot command waits: the running game shows its reload button (the player's click is the reload).
// No game answering: the reload is typed as before.
async function remind(o, dir, seen, why) {
	const id = 'r' + Date.now().toString(36);
	writeSlots(id, remindLua(why), 60, []);
	try { signal(o); } catch (e) { say(`LIVE no reload button shown: ${String(e.message || e)}`); return; }
	const got = await receive(dir, seen, id, 15);
	for (const f of o.keep ? [] : got.mine) fs.rmSync(f, { force: true });
	say(got.report && got.report.ok ? `LIVE the game shows its reload button: "${why}"` : 'LIVE no game answered: no reload button shown (type /reload).');
}

// Only these are options: anything else with a "=" is Lua or an argument of the file.
function parse(argv) {
	const o = { _: [] };
	for (let i = 0; i < argv.length; i++) {
		const a = argv[i];
		if (a === '-e') o.e = argv[++i];
		else if (/^(--)?(timeout|ttl|exe|note)=/.test(a)) { const [k, ...v] = a.replace(/^--/, '').split('='); o[k] = v.join('='); }
		else if (/^(--)?(keep|nosignal|later)$/.test(a)) o[a.replace(/^--/, '')] = true;
		else o._.push(a);
	}
	return o;
}

function source(o, cmd) {
	if (cmd === 'eval') {
		const lua = o._.join(' ');
		if (!lua.trim()) throw new Error('usage: live eval "<lua>"');
		return lua;
	}
	if (cmd === 'upgrade') {
		const lua = fs.readFileSync(path.join(ADDON, 'Live.lua'), 'utf8');
		let eq = '=';
		while (lua.includes(']' + eq + ']')) eq += '=';
		return `PolestarUILive.upgrade = [${eq}[\n${lua}]${eq}]\nout("the new Live.lua takes over after this report")`;
	}
	if (o.e !== undefined) return o.e;
	if (!o._[0]) throw new Error(`usage: live ${cmd} <file.lua> | -e "<lua>"`);
	return fs.readFileSync(o._[0], 'utf8');
}

async function main(argv) {
	let cmd = argv[0];
	const o = parse(argv.slice(1));
	if (cmd === 'setup') return setup();
	if (cmd === 'unlink') return unlink();
	if (cmd === 'signal') { say(signal(o)); return 0; }
	if (cmd === 'collect') {
		// The queued command's report among the screenshots taken since it was queued (waits up to timeout= s).
		let p;
		try { p = JSON.parse(fs.readFileSync(PENDING, 'utf8')); } catch { say('Nothing queued (npm run live boot <file> later).'); return 1; }
		const { root } = gameRoot();
		const dir = path.join(root, 'Screenshots');
		const seen = new Set(shotNames(dir).filter((n) => { try { return fs.statSync(path.join(dir, n)).mtimeMs < p.since; } catch { return true; } }));
		o.timeout = Number(o.timeout) || 30;
		const code = finish(p.id, await receive(dir, seen, p.id, o.timeout), o, Date.now());
		if (code !== 1 || fs.existsSync(path.join(OUT, p.id, 'report.json'))) {
			fs.rmSync(PENDING, { force: true });
			fs.writeFileSync(path.join(ADDON, 'Boot.lua'), 'PolestarUILiveBoot = nil\n');
		}
		return code;
	}
	if (cmd === 'decode') {
		for (const f of o._) {
			const d = decode(png.read(fs.readFileSync(f)));
			say(`${f}: ${!d ? 'not ours' : d.kind === 2 ? `picture ${d.number} (UI load ${d.boot})` : `data frame ${d.frame + 1}/${d.frames} of stream ${d.number}, ${d.payload.length} bytes${d.flags & 1 ? ' deflated' : ''}`}`);
		}
		return 0;
	}
	if (cmd === 'remind') {
		const what = o._[0];
		o._ = [remindLua(what === 'off' ? false : what || o.note)];
		cmd = 'eval';
	}
	if (cmd !== 'run' && cmd !== 'eval' && cmd !== 'boot' && cmd !== 'upgrade') { say('usage: live setup | unlink | run <file.lua> | eval "<lua>" | boot <file.lua> | remind ["<text>"|off] | signal | decode <png>'); return 2; }

	const src = source(o, cmd), boot = cmd === 'boot';
	const args = cmd === 'eval' || cmd === 'upgrade' ? [] : o.e !== undefined ? o._ : o._.slice(1); // what follows the file: the chunk's `...`
	const { root } = gameRoot();
	const dir = path.join(root, 'Screenshots');
	const id = 'c' + Date.now().toString(36) + Math.floor(Math.random() * 1296).toString(36);
	o.timeout = Number(o.timeout) || (boot ? 900 : 60);
	// A boot command stays valid as long as the tool waits for it (a stale one does nothing after the reload).
	const ttl = Number(o.ttl) || (boot ? Math.max(900, o.timeout + 60) : 120);
	const seen = new Set(shotNames(dir)), t0 = Date.now();
	const bootFile = path.join(ADDON, 'Boot.lua');
	if (boot && o.later) {
		const days = Number(o.ttl) || 7 * 86400;
		fs.writeFileSync(bootFile, `PolestarUILiveBoot = ${envelope(id, src, days, args)}\n`);
		fs.mkdirSync(OUT, { recursive: true });
		fs.writeFileSync(PENDING, JSON.stringify({ id, since: Date.now() }));
		say(`LIVE ${id} queued: it runs about 3 s after the next login or reload (for ${Math.round(days / 86400)} days). Then: npm run live collect`);
		return 0;
	}
	try {
		if (boot) {
			fs.writeFileSync(bootFile, `PolestarUILiveBoot = ${envelope(id, src, ttl, args)}\n`);
			say(`LIVE ${id} waits for a reload or login (${o.timeout} s): /reload in game.`);
			if (!o.nosignal) await remind(o, dir, seen, o.note || `A check waits: ${o.e !== undefined ? 'a line' : path.basename(String(o._[0] || ''))}`);
		} else {
			writeSlots(id, src, ttl, args);
			if (o.nosignal) say(`LIVE ${id} waits for /puilive in game (${o.timeout} s).`);
			else signal(o);
		}
		return finish(id, await receive(dir, seen, id, o.timeout), o, t0);
	} finally {
		if (boot) fs.writeFileSync(bootFile, 'PolestarUILiveBoot = nil\n');
	}
}

if (require.main === module) {
	main(process.argv.slice(2)).then((code) => { process.exitCode = code; }, (e) => { console.error(String(e.message || e)); process.exitCode = 1; });
}
module.exports = { decode, receive, finish, envelope, adler, parse, source };
