// Hidden Chrome for tools/shot3d.sh:  node tools/shot3d.mjs URL OUTPREFIX WxH "steps"   (a height under 500 = a phone with touch)
// SHOT3D_STEP=1 in the environment: frames of equal length (see --stage=hold:N in src/view3d/dev_stage.gd).
// Steps, separated by spaces:
//   l            wait until the game is on the screen          w2000        wait 2000 ms
//   s:name       screenshot OUTPREFIX_name.png                 f:5000       frame rate, script time, draw calls over 5000 ms
//   c640,500     click or tap                                  m640,300     move the mouse
//   b1 / b0      left button down / up                         k:Enter      press a key
//   h:d  u:d     hold a key down / let it go                   e:EXPR       evaluate in the page and print (no spaces)
//   n:ARGS       open another battle in the same Chrome: ?args=ARGS (then l again)
//   g            what loading cost: shader programs built and frames over 100 ms, with the time since the page opened
import { spawn } from 'node:child_process'; import fs from 'node:fs'; import os from 'node:os'; import path from 'node:path';
const [, , URL_, OUT, SIZE, STEPS] = process.argv;
const [w, h] = SIZE.split('x').map(Number), phone = h < 500;
// the game follows the browser's language on a first visit: SHOT3D_LANG=en shows it in English
const LANG = process.env.SHOT3D_LANG || 'vi';
const sleep = ms => new Promise(r => setTimeout(r, ms));
const CHROME = process.env.CHROME || ['C:/Program Files/Google/Chrome/Application/chrome.exe', '/usr/bin/google-chrome', '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'].find(p => fs.existsSync(p));
const prof = fs.mkdtempSync(path.join(os.tmpdir(), 'shot3d-'));
const ch = spawn(CHROME, ['--headless=new', '--remote-debugging-port=0', '--user-data-dir=' + prof, '--no-first-run', '--mute-audio', '--lang=' + LANG, '--ignore-gpu-blocklist', `--window-size=${w},${h}`, 'about:blank'], { stdio: 'ignore' });
let port; for (let i = 0; i < 100 && !port; i++) { await sleep(150); try { port = fs.readFileSync(path.join(prof, 'DevToolsActivePort'), 'utf8').split('\n')[0]; } catch { } }
const ws = new WebSocket((await (await fetch(`http://127.0.0.1:${port}/json/version`)).json()).webSocketDebuggerUrl); await new Promise(r => ws.onopen = r);
let id = 0, session; const pend = new Map(), errs = [], prints = [];
ws.onmessage = e => {
	const m = JSON.parse(e.data);
	if (m.id) { const p = pend.get(m.id); pend.delete(m.id); m.error ? p[1](new Error(m.error.message)) : p[0](m.result); }
	else if (m.method === 'Runtime.consoleAPICalled') { const t = m.params.args.map(a => a.value ?? a.description ?? '').join(' '); (m.params.type === 'error' || m.params.type === 'warning' ? errs : prints).push(t.slice(0, 700)); }
	else if (m.method === 'Runtime.exceptionThrown') errs.push('EXCEPTION ' + m.params.exceptionDetails.text);
};
const send = (method, params = {}, sid = session) => new Promise((a, c) => { const i = ++id; pend.set(i, [a, c]); ws.send(JSON.stringify({ id: i, method, params, sessionId: sid })); });
const ev = async x => (await send('Runtime.evaluate', { expression: x, returnByValue: true, awaitPromise: true })).result.value;
const CODES = { Enter: 13, Space: 32, Escape: 27, ArrowLeft: 37, ArrowUp: 38, ArrowRight: 39, ArrowDown: 40, Shift: 16 };
const key = (type, k) => send('Input.dispatchKeyEvent', { type, key: k === 'Space' ? ' ' : k, code: CODES[k] ? k : 'Key' + k.toUpperCase(), windowsVirtualKeyCode: CODES[k] || k.toUpperCase().charCodeAt(0) });
let mx = w / 2, my = h / 2;
try {
	const { targetId } = await send('Target.createTarget', { url: 'about:blank' }, undefined);
	session = (await send('Target.attachToTarget', { targetId, flatten: true }, undefined)).sessionId;
	await send('Page.enable'); await send('Runtime.enable');
	await send('Emulation.setDeviceMetricsOverride', { width: w, height: h, deviceScaleFactor: 1, mobile: phone });
	if (phone) await send('Emulation.setTouchEmulationEnabled', { enabled: true });
	// what one frame costs: time inside the page's frame callback and the number of draw calls
	await send('Page.addScriptToEvaluateOnNewDocument', { source: `(()=>{window.__js=[];window.__dr=[];let d=0;const r=window.requestAnimationFrame.bind(window);
window.requestAnimationFrame=f=>r(t=>{const a=performance.now();const was=d;f(t);if(d>was){window.__js.push(performance.now()-a);window.__dr.push(d-was)}});
for(const n of ['drawElements','drawArrays','drawElementsInstanced','drawArraysInstanced']){const o=WebGL2RenderingContext.prototype[n];WebGL2RenderingContext.prototype[n]=function(...a){d++;return o.apply(this,a)}}
window.__pg=[];window.__slow=[];let lt=0;(function tick(){r(t=>{const n=performance.now();if(lt&&n-lt>100)window.__slow.push([Math.round(lt),Math.round(n-lt)]);lt=n;tick()})})();
const P=WebGL2RenderingContext.prototype,src=new WeakMap(),prog=new WeakMap(),ss=P.shaderSource,at=P.attachShader,gp=P.getProgramParameter,cs=P.compileShader,gs=P.getShaderParameter;let c0=0;
P.shaderSource=function(s,x){src.set(s,x);return ss.call(this,s,x)};P.attachShader=function(p,s){prog.set(p,(prog.get(p)||'')+(src.get(s)||''));return at.call(this,p,s)};
P.compileShader=function(s){const a=performance.now();cs.call(this,s);c0+=performance.now()-a};P.getShaderParameter=function(...a){const t=performance.now();const v=gs.apply(this,a);c0+=performance.now()-t;return v};
P.getProgramParameter=function(p,k){const a=performance.now();const v=gp.call(this,p,k);if(k===35714){const x=prog.get(p)||'';const nm=(x.match(/m_(ink_px|deep|turf|canvas|flow)\\b/)||[])[1]||(/INSTANCE_CUSTOM|instance_custom/.test(x)?'flat?':(x.match(/#define (MODE_\\w+|USE_\\w+)/)||[])[1]||'other');
window.__pg.push([Math.round(a),Math.round(performance.now()-a+c0),nm,x.length,(x.match(/#define \\w+/g)||[]).slice(0,14).map(q=>q.slice(8)).join(' ')]);c0=0}return v}})()` });
	// SHOT3D_STEP=1: every frame counts as 1/60 s, however long it took, so that --stage=hold:N shows the same moment each time
	if (process.env.SHOT3D_STEP) await send('Page.addScriptToEvaluateOnNewDocument', { source: `(()=>{let t=1000,n=0;const r=window.requestAnimationFrame.bind(window);performance.now=()=>(++n>5000?t+=1:0,t);Date.now=()=>1.8e12+t;
window.requestAnimationFrame=f=>r(()=>f(t));(function k(){r(()=>{t+=1000/60;n=0;k()})})()})()` });
	await send('Page.navigate', { url: URL_ });
	for (const t of STEPS.split(' ').filter(Boolean)) {
		const v = t.slice(1), a = v.replace(/^:/, '');
		switch (t[0]) {
			case 'w': await sleep(+v); break;
			case 'l': for (let i = 0; i < 240; i++) { await sleep(250); if (await ev(`(()=>{const e=document.getElementById('status');return (window.__dr||[]).length>5&&(!e||getComputedStyle(e).display==='none'||getComputedStyle(e).visibility==='hidden')})()`)) { console.log('loaded after', i / 4, 's'); break; } } break;
			case 's': { const { data } = await send('Page.captureScreenshot', { format: 'png' }); fs.writeFileSync(`${OUT}_${a}.png`, Buffer.from(data, 'base64')); console.log('shot', `${OUT}_${a}.png`); break; }
			case 'f': console.log('fps', a, 'ms:', await ev(`new Promise(r=>{window.__js=[];window.__dr=[];const g=[];let p=performance.now();const t0=p;(function n(){requestAnimationFrame(t=>{g.push(t-p);p=t;if(t-t0<${+a})n();else{g.shift();const s=[...g].sort((x,y)=>x-y);if(!window.__js.length){r('nothing drawn');return}r('frames '+g.length+'  median '+s[s.length>>1].toFixed(1)+' ms  p95 '+s[Math.floor(s.length*.95)].toFixed(1)+'  worst '+s[s.length-1].toFixed(1)+'  mean fps '+(1000*g.length/g.reduce((x,y)=>x+y,0)).toFixed(1)+((j,q)=>'  | script median '+j[j.length>>1].toFixed(1)+' ms p95 '+j[Math.floor(j.length*.95)].toFixed(1)+', draws '+q[q.length>>1])(window.__js.sort((x,y)=>x-y),window.__dr.sort((x,y)=>x-y)))}})})()})`)); break;
			case 'm': [mx, my] = v.split(',').map(Number); await send('Input.dispatchMouseEvent', { type: 'mouseMoved', x: mx, y: my, button: 'none' }); break;
			case 'b': await send('Input.dispatchMouseEvent', { type: v === '1' ? 'mousePressed' : 'mouseReleased', x: mx, y: my, button: 'left', clickCount: 1 }); break;
			case 'c': {
				const [x, y] = v.split(',').map(Number);
				if (phone) { await send('Input.dispatchTouchEvent', { type: 'touchStart', touchPoints: [{ x, y }] }); await sleep(90); await send('Input.dispatchTouchEvent', { type: 'touchEnd', touchPoints: [] }); }
				else { await send('Input.dispatchMouseEvent', { type: 'mouseMoved', x, y }); for (const type of ['mousePressed', 'mouseReleased']) { await send('Input.dispatchMouseEvent', { type, x, y, button: 'left', clickCount: 1 }); await sleep(80); } } break;
			}
			case 'n': await send('Page.navigate', { url: URL_.replace(/\/\?.*/, '/?args=' + a) }); await sleep(600); break;
			case 'k': await key('rawKeyDown', a); await sleep(90); await key('keyUp', a); break;
			case 'h': await key('rawKeyDown', a); break;
			case 'u': await key('keyUp', a); break;
			case 'g': { const r = await ev('({p:window.__pg,s:window.__slow,n:Math.round(performance.now())})'); console.log('programs', r.p.length, 'taking', r.p.reduce((x, y) => x + y[1], 0), 'ms; now', r.n, '\n' + r.p.filter(q => q[1] > 30).map(q => q.join(' ')).join('\n'), '\nlong frames [at, ms]:', JSON.stringify(r.s)); break; }
			case 'e': console.log(a, '=', JSON.stringify(await ev(a))); break;
			default: console.log('unknown step', t);
		}
	}
	if (process.env.SHOT3D_LOG) console.log(prints.join('\n'));
	const noise = errs.filter(x => /Failed to fetch/.test(x)).length; if (noise) { console.log('(no voice packs here: ' + noise + ' fetches failed, as expected)'); }
	const real = errs.filter(x => !/Failed to fetch/.test(x));
	console.log(real.length ? 'CONSOLE ERRORS\n' + [...new Set(real)].slice(0, 12).join('\n') : 'no console errors');
} finally { await send('Browser.close', {}, undefined).catch(() => { }); await sleep(700); ch.kill(); for (let i = 0; i < 8; i++) { try { fs.rmSync(prof, { recursive: true, force: true }); break; } catch { await sleep(500); } } }
process.exit(0);
