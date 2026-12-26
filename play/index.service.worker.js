// Service worker of the published game. tools/make_site.py fills in FILES (name -> content hash) and writes the
// result over Godot's own index.service.worker.js in build/site/play/.
//  - first visit: only the small shell is stored up front. The page does not wait for this worker, so wasm and index.pck
//    (BIG, the core) come from the network; once the game runs the page sends 'fetch-big' and they are stored from the
//    browser's own cache (revalidated, no second download). Later visits: stored as the page asks for them.
//  - narration packs (voice_<episode>.pck, voice.pck: LAZY) are never fetched at install: each is stored when the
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
const FILES = {"build_sizes.json": "9c3e4a495c864f7f", "index.144x144.png": "cab13b55cf8d7da4", "index.180x180.png": "cd78b135fe9b7dbc", "index.512x512.png": "164ffee2630f398c", "index.apple-touch-icon.png": "01d4f63e525941e0", "index.audio.position.worklet.js": "be33985bc7160d6b", "index.audio.worklet.js": "5b476a9c9ce642c0", "index.html": "1cdf67c7e86dcca0", "index.icon.png": "ad3c35ad0facf487", "index.js": "33c94cb3175f3333", "index.manifest.json": "f0837263c11f7a40", "index.offline.html": "8e82c8dd4df8f37e", "index.pck": "e2619ccbd4bd11c6", "index.png": "3cb4495c0b98dfbe", "index.wasm": "fc74679e3b97f768", "voice_ep00.pck": "2e77cf9cb77a9177", "voice_ep01.pck": "c51756c7ab258266", "voice_ep02.pck": "08fd33d1c49c4d6e", "voice_ep03.pck": "d2507cba34a87e12", "voice_ep04.pck": "e680040ac7d90450", "voice_ep04b.pck": "dea382233ff9753a", "voice_ep04c.pck": "88c4949d8eaa9bd7", "voice_ep05.pck": "7533610a8864675b", "voice_ep06.pck": "7ac0c495e41c6e91", "voice_ep07.pck": "258d247fc2033a38", "voice_ep08.pck": "71b4f0862b36bb81", "voice_ep10.pck": "447d69b57ba8f2d5", "voice_ep11.pck": "4b355fd209a41f87", "voice_ep12.pck": "1289b27c1671a67e", "voice_ep13.pck": "aa05fb3e56018f07", "voice_ep14.pck": "8a48f1766a8dd1ff", "voice_ep15.pck": "c17998075f103e66", "voice_ep16.pck": "4542a851477798fd", "voice_ep17.pck": "d87f025ab303ea89", "voice_ep17b.pck": "5d1aecf7df3a586e", "voice_ep18.pck": "1fb520ed6cecb336", "voice_ep19.pck": "9e0408e639166e6a", "voice_ep19b.pck": "0a4e8eeb2826c26c", "voice_ep19c.pck": "95d07593f2ecce44", "voice_ep20.pck": "6eb8f6092588d506", "voice_ep21.pck": "c6c20821180878fe", "voice_ep21b.pck": "87d32c62fb225108", "voice_ep22.pck": "aa601378be013b1a", "voice_ep23.pck": "cd35b2448351abe8", "voice_ep23a.pck": "1a7b3d2ebae3552d", "voice_ep23b.pck": "8c443f6695051f51", "voice_ep24.pck": "853223321c957d70", "voice_ep24b.pck": "f33bc0d5d275608d", "voice_ep25.pck": "a3c1fa36309ef4bd", "voice_ep25b.pck": "ed3c681a9bd6406f", "voice_ep26.pck": "6ca2e240cc3230e5", "voice_ep26b.pck": "d69b033bdf9e6ee1", "voice_ep27.pck": "55325f5833887b2d", "voice_guide.pck": "c3e597e622ad0e5d", "voice_manifest.json": "173bb63799f65ad7", "warm_shaders.js": "b6613e09137e1818", "warm_shaders.json": "9c032cc716d93699"};
const BIG = ["index.pck", "index.wasm"];
const LAZY = /^voice[\w.-]*\.pck$/;  // narration packs: cached when fetched, never precached
const PREFIX = 'suviet-';
const CACHE = PREFIX + '2b2ffb4e29cd41f3';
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
