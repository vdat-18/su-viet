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
const FILES = {"art_ep01.1e3a007c.pck": "1e3a007c675b7aac", "art_ep02.1cec1986.pck": "1cec19868b26230c", "art_ep03.1f23d2f1.pck": "1f23d2f1500e4c7b", "art_ep04.588a0e53.pck": "588a0e53ed3d2f0a", "art_ep04b.d4cdc039.pck": "d4cdc0395ec85e3d", "art_ep04c.2770f767.pck": "2770f7679c67cf6f", "art_ep05.33735f6f.pck": "33735f6f4432bebe", "art_ep06.b4713d30.pck": "b4713d3034f1c106", "art_ep07.bc4a75b1.pck": "bc4a75b152e10718", "art_ep08.9bbde573.pck": "9bbde5731a6442d6", "art_ep10.8c1cb7b3.pck": "8c1cb7b3b53f7510", "art_ep12.fbfa9911.pck": "fbfa9911e6662cb0", "art_ep13.e7431ce5.pck": "e7431ce51a9e8aca", "art_ep14.0ce2b0e6.pck": "0ce2b0e6e467cc17", "art_ep15.27d5dc55.pck": "27d5dc552d58ff8d", "art_ep16.8a038852.pck": "8a0388528fde1556", "art_ep17.9c795a63.pck": "9c795a63ad33d422", "art_ep17b.0e0d6729.pck": "0e0d6729bd3f8e8c", "art_ep18.d63106c4.pck": "d63106c46fbcb87e", "art_ep19.3a4968d2.pck": "3a4968d287c9c0bb", "art_ep19b.ac578150.pck": "ac5781507813bcdd", "art_ep19c.71c75629.pck": "71c756296b8fc7f5", "art_ep20.c77a350f.pck": "c77a350fb4c8fe99", "art_ep21.80c8410a.pck": "80c8410aaea9bcd3", "art_ep21b.858ec354.pck": "858ec3541ccd14c9", "art_ep22.f8dfd52f.pck": "f8dfd52f7bc1f6d9", "art_ep23.03a270a8.pck": "03a270a8d34fd2e4", "art_ep23a.83f01bfb.pck": "83f01bfb3af0b5b6", "art_ep23b.c0a68084.pck": "c0a68084e32a01f6", "art_ep24.331e0b33.pck": "331e0b33a8567052", "art_ep24b.d76d3c74.pck": "d76d3c74c2531d11", "art_ep25.1e0dca69.pck": "1e0dca695ec8adaa", "art_ep25b.c0d70b34.pck": "c0d70b34689810b3", "art_ep26.c57ac61b.pck": "c57ac61b9737b770", "art_ep26b.82ffa01e.pck": "82ffa01ed054b358", "art_ep27.3324f8f5.pck": "3324f8f5b37942bc", "art_more.a10475e1.pck": "a10475e1c777a010", "art_people.872a7d77.pck": "872a7d77e4535546", "art_view3d.ec12dd6b.pck": "ec12dd6befa08a3f", "build_sizes.json": "15791bc7ef7d463e", "index.144x144.png": "cab13b55cf8d7da4", "index.180x180.png": "cd78b135fe9b7dbc", "index.512x512.png": "164ffee2630f398c", "index.apple-touch-icon.png": "01d4f63e525941e0", "index.audio.position.worklet.js": "be33985bc7160d6b", "index.audio.worklet.js": "5b476a9c9ce642c0", "index.html": "dd5f8ef3bf70d962", "index.icon.png": "ad3c35ad0facf487", "index.js": "33c94cb3175f3333", "index.manifest.json": "f0837263c11f7a40", "index.offline.html": "8e82c8dd4df8f37e", "index.pck": "d00a199634a7b85c", "index.png": "3cb4495c0b98dfbe", "index.wasm": "fc74679e3b97f768", "voice_ep00.pck": "2e77cf9cb77a9177", "voice_ep01.pck": "c51756c7ab258266", "voice_ep02.pck": "08fd33d1c49c4d6e", "voice_ep03.pck": "d2507cba34a87e12", "voice_ep04.pck": "e680040ac7d90450", "voice_ep04b.pck": "dea382233ff9753a", "voice_ep04c.pck": "88c4949d8eaa9bd7", "voice_ep05.pck": "7533610a8864675b", "voice_ep06.pck": "7ac0c495e41c6e91", "voice_ep07.pck": "258d247fc2033a38", "voice_ep08.pck": "71b4f0862b36bb81", "voice_ep10.pck": "447d69b57ba8f2d5", "voice_ep11.pck": "4b355fd209a41f87", "voice_ep12.pck": "1289b27c1671a67e", "voice_ep13.pck": "aa05fb3e56018f07", "voice_ep14.pck": "8a48f1766a8dd1ff", "voice_ep15.pck": "c17998075f103e66", "voice_ep16.pck": "4542a851477798fd", "voice_ep17.pck": "d87f025ab303ea89", "voice_ep17b.pck": "5d1aecf7df3a586e", "voice_ep18.pck": "1fb520ed6cecb336", "voice_ep19.pck": "9e0408e639166e6a", "voice_ep19b.pck": "0a4e8eeb2826c26c", "voice_ep19c.pck": "95d07593f2ecce44", "voice_ep20.pck": "6eb8f6092588d506", "voice_ep21.pck": "c6c20821180878fe", "voice_ep21b.pck": "87d32c62fb225108", "voice_ep22.pck": "aa601378be013b1a", "voice_ep23.pck": "cd35b2448351abe8", "voice_ep23a.pck": "1a7b3d2ebae3552d", "voice_ep23b.pck": "8c443f6695051f51", "voice_ep24.pck": "853223321c957d70", "voice_ep24b.pck": "f33bc0d5d275608d", "voice_ep25.pck": "a3c1fa36309ef4bd", "voice_ep25b.pck": "ed3c681a9bd6406f", "voice_ep26.pck": "6ca2e240cc3230e5", "voice_ep26b.pck": "d69b033bdf9e6ee1", "voice_ep27.pck": "55325f5833887b2d", "voice_guide.pck": "c3e597e622ad0e5d", "voice_manifest.json": "173bb63799f65ad7", "warm_3d.json": "9cff23aa2686a523", "warm_shaders.js": "b16ca29b59b0e4b2", "warm_shaders.json": "9c032cc716d93699"};
const BIG = ["index.pck", "index.wasm"];
const LAZY = /^(voice|art)[\w.-]*\.pck$/;  // narration and picture packs: cached when fetched, never precached
const PREFIX = 'suviet-';
const CACHE = PREFIX + '121c7847fe72c9f5';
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
