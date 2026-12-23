'use strict';
// The docs still match the files: CLAUDE.md stays small, docs/MAP.md names
// every loaded file, docs/api.md every Core export, and paths and links resolve.

const test = require('node:test');
const assert = require('node:assert');
const fs = require('node:fs');
const path = require('node:path');
const { dirFiles } = require('./helpers/lua');

const ROOT = path.join(__dirname, '..');
const read = (p) => fs.readFileSync(path.join(ROOT, p), 'utf8');
const exists = (p) => fs.existsSync(path.join(ROOT, p));
const posix = (p) => p.split(path.sep).join('/');
const docs = fs.readdirSync(path.join(ROOT, 'docs'), { recursive: true })
	.map((f) => 'docs/' + posix(f)).filter((f) => f.endsWith('.md'));

test('docs/MAP.md names every file the .toc loads', () => {
	const map = read('docs/MAP.md');
	const loaded = dirFiles(ROOT, 'PolestarUI').map((f) => posix(path.relative(ROOT, f)));
	assert.ok(loaded.length > 50, 'the .toc was not read');
	assert.deepStrictEqual(loaded.filter((f) => !map.includes('`' + f + '`')), []);
});

test('paths named in CLAUDE.md, MAP.md and api.md exist', () => {
	const missing = [];
	for (const doc of ['CLAUDE.md', 'docs/MAP.md', 'docs/api.md']) {
		// Not placeholders (<key>) or globs (*): the pattern stops at them.
		const re = /(?<![\w./\\-])(?:Core|Modules|Addons|docs|tools|tests)\/[\w./-]*\.[A-Za-z]+(?![\w<*])/g;
		for (const [p] of read(doc).matchAll(re)) if (!exists(p)) missing.push(`${doc}: ${p}`);
	}
	assert.deepStrictEqual(missing, []);
});

test('relative markdown links resolve', () => {
	const broken = [];
	for (const doc of ['CLAUDE.md', ...docs]) {
		const text = read(doc).replace(/```[\s\S]*?```/g, '').replace(/`[^`\n]*`/g, '');
		for (const [, link] of text.matchAll(/\]\(([^)\s]+)\)/g)) {
			const target = link.split('#')[0];
			if (!target || /^[a-z]+:|[<>]/i.test(target)) continue;
			if (!fs.existsSync(path.resolve(ROOT, path.dirname(doc), target))) broken.push(`${doc}: ${link}`);
		}
	}
	assert.deepStrictEqual(broken, []);
});

test('CLAUDE.md stays under 12,000 bytes', () => {
	const size = fs.statSync(path.join(ROOT, 'CLAUDE.md')).size;
	assert.ok(size < 12000, `${size} bytes: move reference to docs/`);
});

test('docs/api.md names every export of Core/', () => {
	const api = read('docs/api.md');
	const missing = new Set();
	for (const file of fs.readdirSync(path.join(ROOT, 'Core'))) {
		const code = read('Core/' + file).replace(/--.*$/gm, '');
		const names = [...code.matchAll(/\bfunction\s+ns[.:](\w+)/g)].map((m) => m[1]);
		for (const [left] of code.matchAll(/^[ \t]*ns\.\w+(?:[ \t]*,[ \t]*ns\.\w+)*[ \t]*=(?!=)/gm)) {
			names.push(...[...left.matchAll(/ns\.(\w+)/g)].map((m) => m[1]));
		}
		for (const n of names) if (!new RegExp(`\\bns\\.${n}\\b`).test(api)) missing.add(`${file}: ns.${n}`);
	}
	assert.deepStrictEqual([...missing], []);
});
