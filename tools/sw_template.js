// Service worker of the published game. tools/make_site.py fills in FILES (name -> content hash) and writes the
// result over Godot's own index.service.worker.js in build/site/play/.
//  - first visit: only the small shell is stored up front. The page does not wait for this worker, so wasm and index.pck
//    (BIG, the core) come from the network; once the game runs the page sends 'fetch-big' and they are stored from the
//    browser's own cache (revalidated, no second download). Later visits: stored as the page asks for them.
//  - narration and picture packs (voice_<episode>.pck, voice.pck, art_<episode>.<hash>.pck: LAZY) are never fetched at install: each is stored when the
//    game asks for it (cache first, then network), so a played episode works offline and nothing else is downloaded.
//    On an update an unchanged pack is carried over from the old cache; a changed one is dropped and fetched again
//    when needed.
//  - update: the new version is completed in the background, reusing unchanged files, then takes over at the
//    next launch, so the files of two builds are never mixed on purpose.
//  - robustness: every download is retried; a small file that cannot be fetched at install time is skipped (it is
//    cached when the page asks for it) so one flaky request never blocks play; the shell and offline page are
//    required. A changed big file that cannot be fetched keeps the old version running.
//  - messages (reply on event.ports[0]): {type:'status'} -> what is stored; {type:'fetch-big'} -> download the big
//    files that are missing, then reply with the new status; 'update' -> take over (single tab only).
'use strict';
const FILES = /*FILES*/{};
const BIG = /*BIG*/[];
const LAZY = /^(voice|art)[\w.-]*\.pck$/;  // narration and picture packs: cached when fetched, never precached
const PREFIX = 'suviet-';
const CACHE = PREFIX + /*VERSION*/'dev';
const HASHES = '__hashes.json';
const OFFLINE = 'index.offline.html';
const REQUIRED = ['index.html', OFFLINE];  // install fails (and is retried by the browser) without these
const FAILED = '__failed.json';

const abs = (name) => new URL(name, self.registration.scope).href;
const fromNetwork = (name, mode) => fetch(abs(name), { cache: mode });
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

// fetch with up to 3 tries (1 s, then 3 s apart); returns an ok response or throws
async function fetchRetry(name, mode) {
	let err;
	for (let i = 0; i < 3; i++) {
		try {
			const r = await fromNetwork(name, mode);
			if (r.ok) { return r; }
			err = new Error('precache ' + name + ': ' + r.status);
		} catch (e) { err = e; }
		if (i < 2) { await sleep(i === 0 ? 1000 : 3000); }
	}
	throw err;
}

async function previousCache() {
	const keys = (await caches.keys()).filter((k) => k.startsWith(PREFIX) && k !== CACHE);
	return keys.length ? caches.open(keys[keys.length - 1]) : null;
}

async function install() {
	const old = await previousCache();
	const cache = await caches.open(CACHE);
	let oldHashes = {};
	if (old) {
		const r = await old.match(abs(HASHES));
		if (r) { oldHashes = await r.json(); }
	}
	const failed = [];
	for (const name of Object.keys(FILES)) {
		const kept = old ? await old.match(abs(name)) : undefined;
		if (kept && oldHashes[name] === FILES[name]) {
			await cache.put(abs(name), kept);
		} else if (LAZY.test(name)) {
			continue;  // fetched (and stored) only when the game asks for it
		} else if (!BIG.includes(name) || kept) {
			// big files are only fetched here when this device already had them (an update)
			try {
				await cache.put(abs(name), await fetchRetry(name, 'reload'));
			} catch (e) {
				// required files and big files of an update abort the install (the old version stays in charge);
				// anything else is skipped and cached later, on first use
				if (REQUIRED.includes(name) || BIG.includes(name)) { throw e; }
				failed.push(name);
			}
		}
	}
	await cache.put(abs(FAILED), new Response(JSON.stringify(failed)));
	await cache.put(abs(HASHES), new Response(JSON.stringify(FILES)));
}

// What is stored for this version: ok = all big files are in; missing = big files not stored yet.
async function status() {
	const cache = await caches.open(CACHE);
	const cached = [];
	const missing = [];
	for (const name of BIG) { ((await cache.match(abs(name))) ? cached : missing).push(name); }
	let failed = [];
	const f = await cache.match(abs(FAILED));
	if (f) { try { failed = await f.json(); } catch (e) { failed = []; } }
	return { type: 'status', version: CACHE, ok: missing.length === 0, big: BIG, cached, missing, failed };
}

async function fetchBig() {
	const cache = await caches.open(CACHE);
	for (const name of BIG) {
		if (await cache.match(abs(name))) { continue; }
		try { await cache.put(abs(name), await fetchRetry(name, 'no-cache')); } catch (e) { console.warn('not stored', name, e); }
	}
	return status();
}

self.addEventListener('install', (event) => event.waitUntil(install()));

self.addEventListener('activate', (event) => event.waitUntil((async () => {
	for (const k of await caches.keys()) {
		// also drop the caches of Godot's default worker; other sites on the same origin are left alone
		if ((k.startsWith(PREFIX) && k !== CACHE) || (k.startsWith('Sử Việt') && k.includes('-sw-cache-'))) {
			await caches.delete(k);
		}
	}
	if (self.registration.navigationPreload) { await self.registration.navigationPreload.disable(); }
	await self.clients.claim();
})()));

self.addEventListener('fetch', (event) => {
	const req = event.request;
	const url = req.url.split('#')[0].split('?')[0];
	const scope = self.registration.scope;
	if (req.method !== 'GET' || !url.startsWith(scope)) { return; }
	let name = url.slice(scope.length);
	if (req.mode === 'navigate' && name === '') { name = 'index.html'; }
	if (!Object.prototype.hasOwnProperty.call(FILES, name)) { return; }
	event.respondWith((async () => {
		const cache = await caches.open(CACHE);
		const hit = await cache.match(abs(name));
		if (hit) { return hit; }
		let res;
		try {
			res = await fromNetwork(name, 'no-cache');
		} catch (e) {
			const off = req.mode === 'navigate' ? await cache.match(abs(OFFLINE)) : undefined;
			if (off) { return off; }
			throw e;
		}
		if (res.status === 200) {
			// storage full or private mode: the game still runs, it just is not kept
			event.waitUntil(cache.put(abs(name), res.clone()).catch((e) => console.warn('not cached', name, e)));
		}
		return res;
	})());
});

// "update": take over now, but never under a second tab that is still playing the old version.
self.addEventListener('message', (event) => {
	const type = event.data && event.data.type;
	if (type === 'status' || type === 'fetch-big') {
		const reply = (v) => { if (event.ports && event.ports[0]) { event.ports[0].postMessage(v); } };
		event.waitUntil((type === 'status' ? status() : fetchBig()).then(reply, () => reply(null)));
		return;
	}
	if (event.data !== 'update') { return; }
	event.waitUntil(self.clients.matchAll({ type: 'window' }).then((all) => {
		if (all.length <= 1) { return self.skipWaiting(); }
		return undefined;
	}));
});
