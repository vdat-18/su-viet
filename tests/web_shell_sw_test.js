// Behaviour test of tools/sw_template.js with a mocked browser (run by tests/web_shell_check.py; needs node).
'use strict';
const fs = require('fs');
const vm = require('vm');
const path = require('path');
const assert = require('assert');

const src0 = fs.readFileSync(path.join(__dirname, '..', 'tools', 'sw_template.js'), 'utf8');
const FILES = { 'index.html': 'h1', 'index.offline.html': 'h2', 'x.js': 'h3', 'big.pck': 'h4', 'voice_manifest.json': 'h5', 'voice_ep01.pck': 'h6', 'voice.pck': 'h7', 'art_ep02.0000abcd.pck': 'h8' };

function makeEnv(failing) {
	// failing: {name: number of failures left, Infinity = always}
	const store = new Map();   // cache name -> Map(url -> response)
	const listeners = {};
	const calls = {};
	class Response {
		constructor(body) { this.body = body; this.ok = true; this.status = 200; }
		async json() { return JSON.parse(this.body); }
		clone() { return this; }
	}
	const caches = {
		async open(n) {
			if (!store.has(n)) { store.set(n, new Map()); }
			const m = store.get(n);
			return { async put(u, r) { m.set(u, r); }, async match(u) { return m.get(u); } };
		},
		async keys() { return [...store.keys()]; },
		async delete(n) { return store.delete(n); },
	};
	const fetchMock = async (url) => {
		const name = url.replace('http://t/', '');
		calls[name] = (calls[name] || 0) + 1;
		if ((failing[name] || 0) > 0) { failing[name]--; return { ok: false, status: 503 }; }
		const r = new Response('data:' + name); r.url = url; return r;
	};
	const self = {
		registration: { scope: 'http://t/' },
		addEventListener(t, f) { listeners[t] = f; },
		clients: { matchAll: async () => [], claim: async () => {} },
		skipWaiting: async () => {},
	};
	const src = src0.replace('/*FILES*/{}', JSON.stringify(FILES)).replace('/*BIG*/[]', '["big.pck"]').replace("/*VERSION*/'dev'", "'t1'");
	const ctx = vm.createContext({ self, caches, fetch: fetchMock, Response, URL, console: { warn() {}, error() {}, log() {} }, setTimeout: (f) => { f(); return 0; } });
	vm.runInContext(src, ctx);
	return { listeners, calls, store, fetchMock, ctx };
}

async function run(listeners, type, extra) {
	let p;
	const ev = Object.assign({ waitUntil(x) { p = x; } }, extra || {});
	listeners[type](ev);
	return p;
}

(async () => {
	// A: a small non-required file that always fails is skipped; install still succeeds and records it
	let e = makeEnv({ 'x.js': Infinity });
	await run(e.listeners, 'install');
	let got;
	await run(e.listeners, 'message', { data: { type: 'status' }, ports: [{ postMessage(v) { got = v; } }] });
	assert.strictEqual(got.ok, false);
	assert.strictEqual(JSON.stringify(got.missing), JSON.stringify(['big.pck']));
	assert.strictEqual(JSON.stringify(got.failed), JSON.stringify(['x.js']));
	assert.strictEqual(e.calls['x.js'], 3, 'three tries');
	assert.strictEqual(e.calls['big.pck'], undefined, 'big files are not fetched on a first install');

	// B: a flaky required file succeeds on the 3rd try
	e = makeEnv({ 'index.html': 2 });
	await run(e.listeners, 'install');
	assert.strictEqual(e.calls['index.html'], 3);

	// C: a required file that never loads aborts the install
	e = makeEnv({ 'index.offline.html': Infinity });
	await assert.rejects(run(e.listeners, 'install'));

	// D: fetch-big stores the big files and reports ok; a failing one is reported missing, not thrown
	e = makeEnv({});
	await run(e.listeners, 'install');
	await run(e.listeners, 'message', { data: { type: 'fetch-big' }, ports: [{ postMessage(v) { got = v; } }] });
	assert.strictEqual(got.ok, true);
	assert.strictEqual(JSON.stringify(got.cached), JSON.stringify(['big.pck']));
	e = makeEnv({ 'big.pck': Infinity });
	await run(e.listeners, 'install');
	await run(e.listeners, 'message', { data: { type: 'fetch-big' }, ports: [{ postMessage(v) { got = v; } }] });
	assert.strictEqual(got.ok, false);

	// E: the plain 'update' message still works and unknown messages are ignored
	await run(e.listeners, 'message', { data: 'update', ports: [] });
	e.listeners.message({ data: 'nonsense', waitUntil() { throw new Error('should not wait'); } });
	// F: narration packs are LAZY: not fetched at install, not part of status; the small manifest is precached
	e = makeEnv({});
	await run(e.listeners, 'install');
	assert.strictEqual(e.calls['voice_ep01.pck'], undefined, 'voice pack must not be precached');
	assert.strictEqual(e.calls['voice.pck'], undefined, 'legacy voice.pck must not be precached');
	assert.strictEqual(e.calls['voice_manifest.json'], 1, 'manifest is precached');
	await run(e.listeners, 'message', { data: { type: 'fetch-big' }, ports: [{ postMessage(v) { got = v; } }] });
	assert.strictEqual(got.ok, true);
	assert.strictEqual(e.calls['voice_ep01.pck'], undefined, 'fetch-big must not fetch voice packs');
	// first request: network then stored; second: from the cache without the network
	const ask = async (n) => { let r; const ev = { request: { url: 'http://t/' + n, method: 'GET', mode: 'cors' }, respondWith(p) { r = p; }, waitUntil(p) { ev.w = p; } }; e.listeners.fetch(ev); const res = await r; if (ev.w) { await ev.w; } return res; };
	await ask('voice_ep01.pck');
	assert.strictEqual(e.calls['voice_ep01.pck'], 1);
	assert.strictEqual(e.calls['art_ep02.0000abcd.pck'], undefined, 'picture packs are not fetched ahead');
	await ask('art_ep02.0000abcd.pck');
	await ask('art_ep02.0000abcd.pck');
	assert.strictEqual(e.calls['art_ep02.0000abcd.pck'], 1, 'a fetched picture pack is served from the cache');
	await ask('voice_ep01.pck');
	assert.strictEqual(e.calls['voice_ep01.pck'], 1, 'a played episode is served from the cache (offline play)');

	// G: an update keeps an unchanged cached pack, drops nothing it did not have, never precaches a changed one
	const e1 = makeEnv({});
	await run(e1.listeners, 'install');
	const cacheName = [...e1.store.keys()][0];
	const old = e1.store.get(cacheName);
	old.set('http://t/voice_ep01.pck', { body: 'cached-old', ok: true, status: 200 });
	const e2 = makeEnv({});
	e2.store.set('suviet-old', old);
	await run(e2.listeners, 'install');
	assert.strictEqual(e2.calls['voice_ep01.pck'], undefined);
	assert.strictEqual(e2.store.get('suviet-t1').get('http://t/voice_ep01.pck').body, 'cached-old', 'unchanged pack carried over');
	console.log('SW_TEST PASS');
})().catch((err) => { console.error(err); process.exit(1); });
