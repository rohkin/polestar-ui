#!/usr/bin/env node
'use strict';
// npm test: every test, the scenes split over several processes (one process
// renders them one after another, minutes in all). Each shard is
// tests/preview.test.js with SHARD=i/n; the other test files run in one more.
//
//   node tools/test.js        SHARDS=n sets the number (default: half the cores, 1 to 8)

const os = require('node:os');
const fs = require('node:fs');
const path = require('node:path');
const { spawn } = require('node:child_process');

const ROOT = path.resolve(__dirname, '..');
const n = Number(process.env.SHARDS) || Math.min(8, Math.max(1, Math.floor(os.cpus().length / 2)));
const PREVIEW = 'preview.test.js';
const others = fs.readdirSync(path.join(ROOT, 'tests')).filter((f) => f.endsWith('.test.js') && f !== PREVIEW).map((f) => 'tests/' + f);

function run(label, files, env) {
	return new Promise((resolve) => {
		const p = spawn(process.execPath, ['--test', '--test-reporter=tap', ...files], { cwd: ROOT, env: { ...process.env, ...env } });
		let out = '';
		p.stdout.on('data', (d) => { out += d; });
		p.stderr.on('data', (d) => { out += d; });
		p.on('close', (code) => {
			const count = (k) => Number((new RegExp(`^# ${k} (\\d+)`, 'm').exec(out) || [])[1] || 0);
			resolve({ label, code, out, tests: count('tests'), fail: count('fail') });
		});
	});
}

(async () => {
	const jobs = [run('other tests', others, {})];
	for (let i = 0; i < n; i++) jobs.push(run(`scenes ${i + 1}/${n}`, ['tests/' + PREVIEW], { SHARD: `${i}/${n}` }));
	const done = await Promise.all(jobs);
	const bad = done.filter((r) => r.code !== 0);
	for (const r of bad) {
		// Only the failing tests: each "not ok" line with its details block.
		const found = r.out.match(/^\s*not ok [\s\S]*?^\s*\.\.\.$/gm);
		console.log(`\n${r.label}:\n${found ? found.join('\n') : r.out}`);
	}
	const sum = (k) => done.reduce((a, r) => a + r[k], 0);
	console.log(`${sum('tests')} tests, ${sum('fail')} failed`);
	process.exit(bad.length ? 1 : 0);
})();
