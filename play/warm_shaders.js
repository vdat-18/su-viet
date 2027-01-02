// Shader warm-up, loaded by site/web_shell.html in Chrome / Edge on Windows only. The engine compiles two 3D scene
// shaders at start-up although this game is 2D; ANGLE needs 4-5 s for each, once per browser, with the page frozen.
// The browser's shader cache is keyed by source, attributes and enabled extensions, so compiling exactly the same
// programs on a hidden canvas while the files download makes the engine's own compile a cache hit.
// Data: warm_shaders.json, captured from the running engine by tools/capture_warm_shaders.mjs; tools/web_page.py only
// ships it when it belongs to the engine (index.wasm) of the build. The promise never rejects.
//
// The 3D version of a battle has programs of its own: warm_3d.json, fetched only by who may open it, at ?3d=1 at once,
// from the card of the battle when it is shown (__warm3D, src/core/warmup.gd). They take 2-4 s behind the cover otherwise.
// A line list is [first, how many, first, how many, ...] there (format 2).
'use strict';
window.__warmFile = async function (file) {
	const info = { ok: false, ms: 0 };  // for measuring
	const t0 = performance.now();
	try {
		const r = await fetch(file);
		if (!r.ok) { return info; }
		const d = await r.json();
		if (d.format !== 1 && d.format !== 2) { return info; }
		const text = (l) => d.format === 1 ? l.map((i) => d.lines[i]).join('\n')
			: l.filter((_, i) => i % 2 === 0).map((from, i) => d.lines.slice(from, from + l[2 * i + 1]).join('\n')).join('\n');
		const gl = document.createElement('canvas').getContext('webgl2', d.attributes);
		if (!gl) { return info; }
		d.extensions.forEach((e) => gl.getExtension(e));
		const par = gl.getExtension('KHR_parallel_shader_compile');
		if (!par) { return info; }  // the compile would block the page
		const progs = d.programs.map((p) => {
			const prog = gl.createProgram();
			for (const s of p.shaders) {
				const sh = gl.createShader(s.type);
				gl.shaderSource(sh, text(s.lines));
				gl.compileShader(sh);
				gl.attachShader(prog, sh);
			}
			for (const a of p.attributes) { gl.bindAttribLocation(prog, a[0], a[1]); }
			if (p.feedback) { gl.transformFeedbackVaryings(prog, p.feedback[0], p.feedback[1]); }
			gl.linkProgram(prog);
			return prog;
		});
		gl.flush();
		while (!gl.isContextLost() && !progs.every((p) => gl.getProgramParameter(p, par.COMPLETION_STATUS_KHR))) {
			await new Promise((resolve) => setTimeout(resolve, 50));
		}
		info.ok = progs.every((p) => gl.getProgramParameter(p, gl.LINK_STATUS));
		// give the second context back; the compiled programs stay in the browser's cache
		const lose = gl.getExtension('WEBGL_lose_context');
		if (lose) { lose.loseContext(); }
	} catch (e) {
		console.warn('shader warm-up skipped', e);
	} finally {
		info.ms = Math.round(performance.now() - t0);
	}
	return info;
};
window.__warm3D = function () {
	return window.__warm3DInfo = window.__warm3DInfo || window.__warmFile('warm_3d.json');
};
window.__warmShaders = async function () {
	const main = window.__warmFile('warm_shaders.json');
	if (/[?&]3d=(1|true|yes)/.test(location.search)) { setTimeout(window.__warm3D, 400); }  // the engine's own come first
	window.__warmInfo = await main;
};
