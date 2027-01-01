// Records the slow start-up shaders of the exported engine for the warm-up of the web page.
//   node tools/capture_warm_shaders.mjs [play folder = build/web] [out = site/warm/warm_shaders.json]
// Run it on Windows after an engine or export template update (tools/web_page.py says when). Needs node 22+ and Chrome;
// Chrome runs headless with a fresh profile (so its shader cache is empty) on a throwaway local server.
//   node tools/capture_warm_shaders.mjs --3d [play folder] [out = site/warm/warm_3d.json]
// The programs of the 3D battle (src/view3d/shaders), for whoever opens it. Run it again after every change of those shaders.
// Kept: every program that takes longer than SLOW_MS to link, as line numbers into one shared table of lines.
import { spawn } from 'node:child_process';
import crypto from 'node:crypto';
import fs from 'node:fs';
import http from 'node:http';
import os from 'node:os';
import path from 'node:path';

const ROOT = path.resolve(import.meta.dirname, '..');
const IN_3D = process.argv[2] === '--3d';
if (IN_3D) { process.argv.splice(2, 1); }
const PLAY = path.resolve(process.argv[2] || path.join(ROOT, 'build', 'web'));
const OUT = path.resolve(process.argv[3] || path.join(ROOT, 'site', 'warm', IN_3D ? 'warm_3d.json' : 'warm_shaders.json'));
const CHROME = process.env.CHROME || 'C:/Program Files/Google/Chrome/Application/chrome.exe';
const SLOW_MS = 1000;
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

// runs in the page before the engine
const HOOK = `(() => {
	const C = HTMLCanvasElement.prototype, P = WebGL2RenderingContext.prototype, o = {};
	for (const k of ['getExtension', 'createShader', 'shaderSource', 'attachShader', 'bindAttribLocation', 'transformFeedbackVaryings', 'linkProgram', 'getProgramParameter']) { o[k] = P[k]; }
	const W = window.__rec = { attributes: null, extensions: [], programs: [] };
	const sh = new WeakMap(), pr = new WeakMap(), main = (gl) => gl.canvas.id === 'canvas';
	const of = (p) => { let r = pr.get(p); if (!r) { pr.set(p, r = { ms: 0, shaders: [], attributes: [], feedback: null }); } return r; };
	const gc = C.getContext;
	C.getContext = function (t, a) { if (this.id === 'canvas' && t === 'webgl2' && !W.attributes) { W.attributes = Object.assign({}, a); } return gc.call(this, t, a); };
	P.getExtension = function (n) { const r = o.getExtension.call(this, n); if (main(this) && !W.extensions.includes(n)) { W.extensions.push(n); } return r; };
	P.createShader = function (t) { const s = o.createShader.call(this, t); sh.set(s, { type: t }); return s; };
	P.shaderSource = function (s, x) { sh.get(s).src = x; o.shaderSource.call(this, s, x); };
	P.attachShader = function (p, s) { of(p).shaders.push(sh.get(s)); o.attachShader.call(this, p, s); };
	P.bindAttribLocation = function (p, i, n) { of(p).attributes.push([i, n]); o.bindAttribLocation.call(this, p, i, n); };
	P.transformFeedbackVaryings = function (p, v, m) { of(p).feedback = [v, m]; o.transformFeedbackVaryings.call(this, p, v, m); };
	const timed = (f, p, gl, a) => { const t = performance.now(); const r = f.apply(gl, a); if (pr.has(p)) { pr.get(p).ms += performance.now() - t; } return r; };
	P.linkProgram = function (p) { if (main(this)) { W.programs.push(of(p)); } return timed(o.linkProgram, p, this, arguments); };
	P.getProgramParameter = function (p) { return timed(o.getProgramParameter, p, this, arguments); };
})()`;

// [5, 6, 7, 2] -> [5, 3, 2, 1]
function runs(list) {
	const out = [];
	for (const i of list) { if (out.length && out.at(-2) + out.at(-1) === i) { out[out.length - 1]++; } else { out.push(i, 1); } }
	return out;
}
// the same sum as in tools/web_page.py: says whether the file still belongs to the shaders of the tree
function shaderHash() {
	const dir = path.join(ROOT, 'src', 'view3d', 'shaders'), h = crypto.createHash('sha256');
	for (const f of fs.readdirSync(dir).filter((n) => n.endsWith('.gdshader')).sort()) { h.update(fs.readFileSync(path.join(dir, f), 'utf8').replace(/\r/g, '')); }
	return h.digest('hex').slice(0, 16);
}

const TYPES = { '.html': 'text/html; charset=utf-8', '.js': 'application/javascript', '.wasm': 'application/wasm', '.json': 'application/json', '.png': 'image/png' };
const server = http.createServer((q, r) => {
	const name = path.basename(decodeURIComponent(q.url.split('?')[0])) || 'index.html';
	const f = path.join(PLAY, name);
	// no warm-up while recording: it would hide the slow programs
	if (/^warm_/.test(name) || !fs.existsSync(f)) { r.writeHead(404); r.end(); return; }
	r.writeHead(200, { 'Content-Type': TYPES[path.extname(f)] || 'application/octet-stream' });
	fs.createReadStream(f).pipe(r);
});
await new Promise((r) => server.listen(0, '127.0.0.1', r));
const profile = fs.mkdtempSync(path.join(os.tmpdir(), 'suviet-warm-'));
const chrome = spawn(CHROME, ['--headless=new', '--remote-debugging-port=0', '--user-data-dir=' + profile, '--no-first-run',
	'--mute-audio', '--enable-gpu', '--use-angle=d3d11', '--ignore-gpu-blocklist', '--window-size=1280,720', 'about:blank'], { stdio: 'ignore' });
let code = 1;
try {
	const portFile = path.join(profile, 'DevToolsActivePort');
	for (let i = 0; i < 100 && !fs.existsSync(portFile); i++) { await sleep(200); }
	const [port] = fs.readFileSync(portFile, 'utf8').split('\n');
	const tabs = await (await fetch(`http://127.0.0.1:${port}/json/list`)).json();
	const ws = new WebSocket(tabs.find((t) => t.type === 'page').webSocketDebuggerUrl);
	await new Promise((r) => { ws.onopen = r; });
	let id = 0;
	const waiting = new Map();
	ws.onmessage = (e) => { const m = JSON.parse(e.data); if (m.id) { waiting.get(m.id)(m.result); waiting.delete(m.id); } };
	const send = (method, params = {}) => new Promise((r) => { waiting.set(++id, r); ws.send(JSON.stringify({ id, method, params })); });
	const ev = async (expression) => (await send('Runtime.evaluate', { expression, returnByValue: true })).result.value;
	await send('Page.enable');
	await send('Page.addScriptToEvaluateOnNewDocument', { source: HOOK });
	await send('Page.navigate', { url: `http://127.0.0.1:${server.address().port}/index.html${IN_3D ? '?3d=1' : ''}` });
	let shown = false;
	for (let i = 0; i < 900 && !shown; i++) { await sleep(200); shown = await ev("(document.getElementById('status') || { style: {} }).style.display === 'none'"); }
	if (!shown) { throw new Error('the game did not start'); }
	for (let n = -1, still = 0; IN_3D && still < 20; still++) {   // the battle opens after the page: until no program is new for 10 s
		const now = await ev('window.__rec.programs.length');
		if (now !== n) { n = now; still = 0; }
		await sleep(500);
	}
	const rec = JSON.parse(await ev('JSON.stringify(window.__rec)'));
	const ours = (p) => p.shaders.some((s) => s.src.includes('MAX_FORWARD_LIGHTS') && /(VERTEX|FRAGMENT)_CODE_USED/.test(s.src));
	const slow = rec.programs.filter((p) => IN_3D ? ours(p) : p.ms > SLOW_MS);
	console.log(`${rec.programs.length} programs, ${slow.length} slow: ${slow.map((p) => Math.round(p.ms) + ' ms').join(', ')}`);
	if (!slow.length) { throw new Error('no slow program found: nothing to warm up on this machine (or the shader cache was not empty)'); }
	const lines = [];
	const index = new Map();
	const pack = (src) => src.split('\n').map((l) => { if (!index.has(l)) { index.set(l, lines.length); lines.push(l); } return index.get(l); });
	const js = fs.readFileSync(path.join(PLAY, 'index.js'), 'utf8');
	// every extension the engine asks for when a device has it, not only those of this device
	const table = JSON.parse(js.match(/getEmscriptenSupportedExtensions=ctx=>\{var supportedExtensions=(\[[^\]]*\])/)[1])
		.filter((n) => !/lose_context|debug/.test(n));
	const data = {
		format: IN_3D ? 2 : 1,
		shaders: IN_3D ? shaderHash() : undefined,
		engine_wasm: crypto.createHash('sha256').update(fs.readFileSync(path.join(PLAY, 'index.wasm'))).digest('hex').slice(0, 16),
		attributes: rec.attributes,
		extensions: [...new Set([...rec.extensions, ...table])],
		programs: slow.map((p) => ({ attributes: p.attributes, feedback: p.feedback, shaders: p.shaders.map((s) => ({ type: s.type, lines: IN_3D ? runs(pack(s.src)) : pack(s.src) })) })),
		lines,
	};
	fs.mkdirSync(path.dirname(OUT), { recursive: true });
	fs.writeFileSync(OUT, JSON.stringify(data) + '\n');
	console.log('wrote', OUT, fs.statSync(OUT).size, 'bytes, extensions seen:', rec.extensions.join(' '));
	code = 0;
	send('Browser.close');  // no answer once the browser is gone
} catch (e) {
	console.error('ERROR:', e.message);
} finally {
	await sleep(500);
	chrome.kill();
	server.close();
	for (let i = 0; i < 8; i++) { try { fs.rmSync(profile, { recursive: true, force: true }); break; } catch { await sleep(500); } }
}
process.exit(code);
