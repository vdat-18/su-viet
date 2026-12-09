// Service worker of the published game. tools/make_site.py fills in FILES (name -> content hash) and writes the
// result over Godot's own index.service.worker.js in build/site/play/.
//  - first visit: only the small shell is stored up front; wasm, pck and voice.pck are stored as the page
//    downloads them (site/web_shell.html starts the game only once this worker is in control: no second download).
//  - update: the new version is completed in the background, reusing unchanged files, then takes over at the
//    next launch, so the files of two builds are never mixed on purpose.
'use strict';
const FILES = {"index.144x144.png": "cab13b55cf8d7da4", "index.180x180.png": "cd78b135fe9b7dbc", "index.512x512.png": "164ffee2630f398c", "index.apple-touch-icon.png": "01d4f63e525941e0", "index.audio.position.worklet.js": "be33985bc7160d6b", "index.audio.worklet.js": "5b476a9c9ce642c0", "index.html": "e9ce249a972e53a9", "index.icon.png": "ad3c35ad0facf487", "index.js": "33c94cb3175f3333", "index.manifest.json": "f0837263c11f7a40", "index.offline.html": "8e82c8dd4df8f37e", "index.pck": "d8b3ffd68ef4f74d", "index.png": "3cb4495c0b98dfbe", "index.wasm": "fc74679e3b97f768", "voice.pck": "60a3e6d270fcb417"};
const BIG = ["index.pck", "index.wasm", "voice.pck"];
const PREFIX = 'suviet-';
const CACHE = PREFIX + '1a012148eb20615a';
const HASHES = '__hashes.json';
const OFFLINE = 'index.offline.html';

const abs = (name) => new URL(name, self.registration.scope).href;
const fromNetwork = (name, mode) => fetch(abs(name), { cache: mode });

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
	for (const name of Object.keys(FILES)) {
		const kept = old ? await old.match(abs(name)) : undefined;
		if (kept && oldHashes[name] === FILES[name]) {
			await cache.put(abs(name), kept);
		} else if (!BIG.includes(name) || kept) {
			// big files are only fetched here when this device already had them (an update)
			const r = await fromNetwork(name, 'reload');
			if (!r.ok) { throw new Error('precache ' + name + ': ' + r.status); }
			await cache.put(abs(name), r);
		}
	}
	await cache.put(abs(HASHES), new Response(JSON.stringify(FILES)));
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
	if (event.data !== 'update') { return; }
	event.waitUntil(self.clients.matchAll({ type: 'window' }).then((all) => {
		if (all.length <= 1) { return self.skipWaiting(); }
		return undefined;
	}));
});
