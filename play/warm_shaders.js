// Shader warm-up, loaded by site/web_shell.html in Chrome / Edge on Windows only. The engine compiles two 3D scene
// shaders at start-up although this game is 2D; ANGLE needs 4-5 s for each, once per browser, with the page frozen.
// The browser's shader cache is keyed by source, attributes and enabled extensions, so compiling exactly the same
// programs on a hidden canvas while the files download makes the engine's own compile a cache hit.
// Data: warm_shaders.json, captured from the running engine by tools/capture_warm_shaders.mjs; tools/web_page.py only
// ships it when it belongs to the engine (index.wasm) of the build. The promise never rejects.
'use strict';
window.__warmShaders = async function () {
	const info = window.__warmInfo = { ok: false, ms: 0 };  // for measuring
	const t0 = performance.now();
	try {
		const r = await fetch('warm_shaders.json');
		if (!r.ok) { return; }
		const d = await r.json();
		if (d.format !== 1) { return; }
		const gl = document.createElement('canvas').getContext('webgl2', d.attributes);
		if (!gl) { return; }
		d.extensions.forEach((e) => gl.getExtension(e));
		const par = gl.getExtension('KHR_parallel_shader_compile');
		if (!par) { return; }  // the compile would block the page
		const progs = d.programs.map((p) => {
			const prog = gl.createProgram();
			for (const s of p.shaders) {
				const sh = gl.createShader(s.type);
				gl.shaderSource(sh, s.lines.map((i) => d.lines[i]).join('\n'));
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
};
