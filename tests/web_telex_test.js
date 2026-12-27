// The Vietnamese-typing filter of site/web_shell.html ("telex-filter"), run against fake events and a fake clock.
// Run:  node tests/web_telex_test.js        (tests/web_shell_check.py runs it too)
//
// Why it exists. UniKey, EVKey and OpenKey hook the keyboard below the browser. When a key changes the text being typed
// (Telex: W -> "ư", A then S -> "á", D then D -> "đ") they swallow the key press and send the new text instead, as
// synthetic Backspaces plus Unicode "packet" keys. The page then gets keydown {code: "", key: "ư", keyCode: 231}, so a game
// that listens for the W key hears nothing; only the real keyup {code: "KeyW"} still arrives.
//
// What it does. It keeps the text as the tool sees it, and when a burst of packets ends (12 ms) compares it with the text
// before, letter by letter with the marks written as Telex keys ("ứ" = u w s). The key that was added is the key that was
// pressed; it is pressed on the canvas with its proper code. Released by: the real keyup; the keyup of a key that was
// never seen pressed (the guess was wrong); losing the focus; silence of the last key, which would repeat if it were down.
// Special cases: a third press takes a mark back ("á" + S -> "as"); a wrong word is put back raw before a space or another
// key (plain letters: a marked text at that moment is a key pressed just before); a Backspace after a letter starts the next
// key's burst; a filler character (U+202F) sent before the Backspaces; plain packets without a Backspace come from an on-screen
// keyboard and are tapped; a real Backspace is delayed 40 ms, because at first it looks like a synthetic one.
const assert = require('assert');
const fs = require('fs');
const path = require('path');
const page = fs.readFileSync(path.join(__dirname, '..', 'site', 'web_shell.html'), 'utf8');
const m = page.match(/\/\* telex-filter[\s\S]*?\n\}\(\)\);\n/);
assert.ok(m, 'filter block not found');

let now, timers, listeners, sent, boxShown;
function make() {
	now = 0; timers = new Map(); listeners = {}; sent = []; boxShown = 0;
	let id = 0;
	const canvas = { addEventListener(t, f) { (listeners['cv' + t] = listeners['cv' + t] || []).push(f); },
		dispatchEvent(e) { assert.ok(!e.isTrusted); sent.push((e.type === 'keydown' ? '+' : '-') + e.code); } };
	const box = { lastElementChild: {}, set className(v) { if (v === 'on') { boxShown++; } } };
	const store = {};
	const env = {
		$id: (n) => ({ canvas, ime: box }[n]),
		window: { addEventListener(t, f) { (listeners[t] = listeners[t] || []).push(f); } },
		KeyboardEvent: class { constructor(type, o) { Object.assign(this, o, { type, isTrusted: false }); } },
		localStorage: store,
		setTimeout(f, ms, ...a) { timers.set(++id, { at: now + ms, f: () => f(...a) }); return id; },
		clearTimeout(i) { timers.delete(i); },
	};
	new Function(...Object.keys(env), m[0])(...Object.values(env));
	env.canvas = canvas;
	return env;
}
function run(ms) {
	const end = now + ms;
	for (;;) {
		let next = null;
		for (const [i, t] of timers) { if (t.at <= end && (!next || t.at < next[1].at)) { next = [i, t]; } }
		if (!next) { break; }
		timers.delete(next[0]);
		now = Math.max(now, next[1].at);
		next[1].f();
	}
	now = end;
}
let env;
function fire(type, o, target) {
	const e = Object.assign({ type, isTrusted: true, target: target || env.canvas, code: '', key: '', keyCode: 0, repeat: false,
		stopped: false, preventDefault() {}, stopImmediatePropagation() { this.stopped = true; } }, o);
	for (const f of listeners[type] || []) { f(e); }
	if (!e.stopped && type !== 'keypress') { sent.push((type === 'keydown' ? '+' : '-') + (e.code || 'packet ' + e.key)); }
}
const real = (k, rep) => fire('keydown', { code: 'Key' + k, key: k.toLowerCase(), keyCode: k.charCodeAt(0), repeat: !!rep });
const lift = (k) => fire('keyup', { code: 'Key' + k, key: k.toLowerCase(), keyCode: k.charCodeAt(0) });
const packet = (c) => { fire('keydown', { key: c, keyCode: 231 }); fire('keyup', { key: c, keyCode: 231 }); };
const back = () => { fire('keydown', { code: 'Backspace', key: 'Backspace', keyCode: 8 }); fire('keyup', { code: 'Backspace', key: 'Backspace', keyCode: 8 }); };
const rewrite = (n, t) => { for (let i = 0; i < n; i++) { back(); } for (const c of t) { packet(c); } run(20); };
const log = () => { const s = sent.join(' '); sent = []; return s; };
const tests = {
	'W alone, held with its repeats, then let go'() {
		rewrite(0, 'ư'); assert.strictEqual(log(), '+KeyW');
		run(400); rewrite(1, 'w'); assert.strictEqual(log(), '', 'the repeat takes the mark back');
		for (let i = 0; i < 60; i++) { run(33); real('W', i > 0); }
		assert.strictEqual(log(), '', 'real repeats of a pressed key are not pressed again');
		lift('W'); assert.strictEqual(log(), '-KeyW'); run(20000); assert.strictEqual(log(), '');
	},
	'S, F, R, X, J after a vowel'() {
		for (const [c, k] of ['áS', 'àF', 'ảR', 'ãX', 'ạJ'].map((x) => [x[0], x[1]])) {
			env = make(); real('A'); log(); rewrite(1, c); assert.strictEqual(log(), '+Key' + k); lift(k); assert.strictEqual(log(), '-Key' + k);
		}
	},
	'tones on letters that already have a mark, and moved tones'() {
		rewrite(0, 'ư'); real('A'); log(); rewrite(2, 'ứa'); assert.strictEqual(log(), '+KeyS');
		lift('S'); lift('W'); log(); rewrite(2, 'ựa'); assert.strictEqual(log(), '+KeyJ', 'one tone replaces another');
		env = make(); for (const c of 'HOA') { real(c); } log(); rewrite(2, 'òa'); assert.strictEqual(log(), '+KeyF');
		rewrite(2, 'oàn'); assert.strictEqual(log(), '+KeyN', 'a new letter moves the tone');
	},
	'D and A twice, E and O twice'() {
		for (const [k, c] of [['D', 'đ'], ['A', 'â'], ['E', 'ê'], ['O', 'ô']]) {
			env = make(); real(k); lift(k); log(); rewrite(1, c); assert.strictEqual(log(), '+Key' + k); lift(k); assert.strictEqual(log(), '-Key' + k);
			rewrite(1, k.toLowerCase() + k.toLowerCase()); assert.strictEqual(log(), '+Key' + k, 'third press'); lift(k); log();
		}
	},
	'D held: its repeats press nothing twice'() {
		real('D'); log(); rewrite(1, 'đ'); rewrite(1, 'dd'); assert.strictEqual(log(), ''); lift('D'); assert.strictEqual(log(), '-KeyD');
	},
	'a mark taken back presses its key'() {
		real('A'); lift('A'); rewrite(1, 'á'); lift('S'); log(); rewrite(1, 'as'); assert.strictEqual(log(), '+KeyS');
	},
	'capitals while Shift is down'() {
		fire('keydown', { code: 'ShiftLeft', key: 'Shift', keyCode: 16 }); log(); rewrite(0, 'Ư'); assert.strictEqual(log(), '+KeyW');
		fire('keydown', { code: 'KeyA', key: 'A', keyCode: 65 }); log(); rewrite(1, 'Á'); // after "Ưa"
		assert.strictEqual(log(), '+KeyS');
	},
	'filler character before the Backspaces'() {
		real('A'); log(); packet('\u202f'); back(); back(); packet('á'); run(20); assert.strictEqual(log(), '+KeyS');
	},
	'text that only comes with keypress'() {
		fire('keydown', { key: 'Unidentified', keyCode: 231 }); assert.strictEqual(log(), '');
		fire('keypress', { key: 'ư' }); run(20); assert.strictEqual(log(), '+KeyW');
	},
	'a raw word put back before Space or an arrow is no key'() {
		rewrite(0, 'ư'); real('A'); rewrite(2, 'ứa'); lift('S'); lift('W'); lift('A'); log();
		rewrite(2, 'uwas '); assert.strictEqual(log(), '+Space'); fire('keyup', { code: 'Space', key: ' ' }); assert.strictEqual(log(), '-Space');
		real('A'); lift('A'); rewrite(1, 'á'); lift('S'); log(); back(); packet('a'); packet('s');
		fire('keydown', { code: 'ArrowLeft', key: 'ArrowLeft', keyCode: 37 }); run(50); assert.strictEqual(log(), '+ArrowLeft');
	},
	'never stuck: lost keyup, blur, wrong guess'() {
		rewrite(0, 'ư'); log(); run(1700); assert.strictEqual(log(), '-KeyW', 'silence');
		rewrite(0, 'ư'); log(); listeners.blur.forEach((f) => f()); assert.strictEqual(log(), '-KeyW', 'window left');
		rewrite(0, 'ư'); log(); lift('F'); assert.ok(log().includes('-KeyW'), 'keyup of a key never seen pressed');
		run(20000); assert.strictEqual(log(), '');
	},
	'W stays down while another key comes and goes'() {
		rewrite(0, 'ư'); log(); run(300); real('A'); run(300); lift('A'); log(); run(6000); assert.strictEqual(log(), '');
		lift('W'); assert.strictEqual(log(), '-KeyW');
	},
	'a dash with Shift does not stop a held W'() {
		rewrite(0, 'ư'); log(); run(300); fire('keydown', { code: 'ShiftLeft', key: 'Shift', keyCode: 16 });
		fire('keyup', { code: 'ShiftLeft', key: 'Shift', keyCode: 16 }); log(); run(6000); assert.strictEqual(log(), '');
		lift('W'); assert.strictEqual(log(), '-KeyW');
		rewrite(0, 'ư'); fire('keydown', { code: 'ShiftLeft', key: 'Shift' }); log(); run(16000); assert.strictEqual(log(), '-KeyW', 'a lost keyup still ends');
	},
	'two keys within the 12 ms of one burst'() {
		packet('ư'); run(5); back(); rewrite(0, 'ứ'); assert.strictEqual(log(), '+KeyW +KeyS');
		env = make(); packet('ư'); run(5); fire('keydown', { code: 'Space', key: ' ' }); assert.strictEqual(log(), '+KeyW +Space');
		env = make(); packet('ư'); run(5); fire('keydown', { code: 'ArrowLeft', key: 'ArrowLeft' }); assert.strictEqual(log(), '+KeyW +ArrowLeft');
	},
	'keyup right behind the packets'() {
		packet('ư'); lift('W'); assert.strictEqual(log(), '+KeyW -KeyW');
	},
	'an ordinary keyboard is left alone'() {
		const seq = 'WWASDJEKSSA'; for (const c of seq) { real(c); assert.strictEqual(log(), '+Key' + c); lift(c); assert.strictEqual(log(), '-Key' + c); }
		for (const code of ['ArrowUp', 'Space', 'Enter', 'ShiftLeft', 'Digit1', 'Escape']) {
			fire('keydown', { code, key: code === 'Space' ? ' ' : code === 'Digit1' ? '1' : code.replace('Left', '') }); assert.strictEqual(log(), '+' + code);
			fire('keyup', { code, key: code }); assert.strictEqual(log(), '-' + code);
		}
		assert.strictEqual(boxShown, 0);
	},
	'a real Backspace still works'() {
		back(); assert.strictEqual(log(), '+Backspace -Backspace'); real('A'); log();
		back(); run(60); assert.strictEqual(log(), '+Backspace -Backspace');
		real('A'); log(); fire('keydown', { code: 'Backspace', key: 'Backspace' }); run(60); assert.strictEqual(log(), '+Backspace');
		fire('keyup', { code: 'Backspace', key: 'Backspace' }); assert.strictEqual(log(), '-Backspace');
	},
	'on-screen keyboard: a tap'() {
		packet('d'); run(20); assert.strictEqual(log(), '+KeyD'); run(130); assert.strictEqual(log(), '-KeyD'); assert.strictEqual(boxShown, 0);
	},
	'text fields are not touched'() {
		const ime = {}; fire('keydown', { key: 'ư', keyCode: 231 }, ime); assert.strictEqual(log(), '+packet ư');
		fire('keydown', { code: 'Backspace', key: 'Backspace' }, ime); assert.strictEqual(log(), '+Backspace');
	},
	'one hint, once'() {
		rewrite(0, 'ư'); lift('W'); rewrite(1, 'w'); lift('W'); assert.strictEqual(boxShown, 1);
	},
};
let bad = 0;
for (const [name, f] of Object.entries(tests)) {
	env = make();
	try { f(); } catch (e) { bad++; console.log('FAIL  ' + name + ': ' + e.message.split('\n').slice(0, 6).join(' | ')); }
}
console.log(bad ? 'TELEX_TEST FAIL ' + bad : 'TELEX_TEST PASS (' + Object.keys(tests).length + ')');
process.exit(bad ? 1 : 0);
