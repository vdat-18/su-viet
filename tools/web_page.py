#!/usr/bin/env python3
"""Steps of tools/build_web.sh for the start page of the web build.

  python tools/web_page.py warm build/web     add the shader warm-up files (site/warm/) when they belong to this engine;
                                              otherwise leave them out with a warning: the page works without them
  python tools/web_page.py check build/web    fail (exit 1) unless the page answers the engine's per-frame WebGL query itself
                                              (gl-scissor-shim in site/web_shell.html) and the shim behaves (needs node)"""
import hashlib
import json
import re
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
WARM = ("warm_shaders.js", "warm_shaders.json")
WARM_3D = "warm_3d.json"   # the programs of the 3D battle (src/view3d/shaders)
SHIM = "gl-scissor-shim"

# Runs the page's own shim against a fake context: the query must never reach the real getParameter.
SHIM_TEST = r"""
const assert = require('assert');
const calls = [];
class WebGL2RenderingContext {
	constructor() { this.canvas = { on: {}, addEventListener(t, f) { this.on[t] = f; } }; }
	enable(c) { calls.push(['enable', c]); }
	disable(c) { calls.push(['disable', c]); }
	getParameter(p) { calls.push(['get', p]); return 'native' + p; }
}
const window = { WebGL2RenderingContext };
SHIM_SOURCE
const a = new WebGL2RenderingContext(), b = new WebGL2RenderingContext();
assert.strictEqual(a.getParameter(3089), false, 'off at the start');
a.enable(3042); assert.strictEqual(a.getParameter(3089), false, 'other capabilities do not count');
a.enable(3089); assert.strictEqual(a.getParameter(3089), true, 'after enable');
assert.strictEqual(b.getParameter(3089), false, 'one flag per context');
a.disable(3089); assert.strictEqual(a.getParameter(3089), false, 'after disable');
a.enable(3089); a.canvas.on.webglcontextrestored(); assert.strictEqual(a.getParameter(3089), false, 'reset when the context is restored');
assert.strictEqual(a.getParameter(36006), 'native36006', 'other queries pass through');
assert.ok(!calls.some((c) => c[0] === 'get' && c[1] === 3089), 'the slow query must not reach the browser');
assert.deepStrictEqual(calls.filter((c) => c[0] !== 'get').map((c) => c.join()), ['enable,3042', 'enable,3089', 'disable,3089', 'enable,3089'], 'calls still reach the browser');
"""


def warm(web):
    for n in WARM + (WARM_3D,):
        (web / n).unlink(missing_ok=True)
    src = ROOT / "site" / "warm"
    have = hashlib.sha256((web / "index.wasm").read_bytes()).hexdigest()[:16]
    try:
        want = json.loads((src / WARM[1]).read_text(encoding="utf-8"))["engine_wasm"]
    except (OSError, ValueError, KeyError) as e:
        want = "unreadable: %s" % e
    if want != have:
        print("WARNING: site/warm/warm_shaders.json is for another engine build (%s, this one is %s): shader warm-up left out,\n"
              "  so a first visit in Chrome on Windows freezes about 10 s longer. Refresh it with:\n"
              "  node tools/capture_warm_shaders.mjs %s   and build again." % (want, have, web.as_posix()))
        return 0
    for n in WARM:
        shutil.copyfile(src / n, web / n)
    warm_3d(web, src, have)
    print("Shader warm-up added (%d KB)." % (sum((web / n).stat().st_size for n in WARM) // 1024))
    return 0


def warm_3d(web, src, have):
    h = hashlib.sha256()
    for f in sorted((ROOT / "src" / "view3d" / "shaders").glob("*.gdshader")):
        h.update(f.read_text(encoding="utf-8").encode("utf-8"))
    try:
        d = json.loads((src / WARM_3D).read_text(encoding="utf-8"))
        fits = d["engine_wasm"] == have and d["shaders"] == h.hexdigest()[:16]
    except (OSError, ValueError, KeyError):
        fits = False
    if fits:
        shutil.copyfile(src / WARM_3D, web / WARM_3D)
    else:
        print("WARNING: site/warm/warm_3d.json does not belong to the 3D shaders of this tree: left out, so the 3D battle takes\n"
              "  2-4 s longer to open the first time in Chrome on Windows. Refresh it with:\n"
              "  node tools/capture_warm_shaders.mjs --3d %s   and build again." % web.as_posix())


def check(web):
    html = (web / "index.html").read_text(encoding="utf-8")
    bad = []
    shims = [m for m in re.finditer(r"<script>(.*?)</script>", html, re.S) if SHIM in m.group(1)]
    engine = html.find('<script src="index.js">')
    if len(shims) != 1:
        bad.append("the page has %d scripts marked '%s', expected 1" % (len(shims), SHIM))
    elif engine < 0 or shims[0].start() > engine:
        bad.append("the shim must come before the engine script index.js")
    else:
        node = shutil.which("node")
        part = re.search(r"/\* %s.*?\n\(function \(\) \{\n.*?\n\}\(\)\);\n" % SHIM, shims[0].group(1), re.S)
        if not part:
            bad.append("the shim block could not be read")
        elif not node:
            print("WARNING: node not found, the shim's behaviour was not tested")
        else:
            r = subprocess.run([node, "-"], input=SHIM_TEST.replace("SHIM_SOURCE", part.group(0)), capture_output=True,
                               text=True, encoding="utf-8")
            if r.returncode != 0:
                bad.append("the shim misbehaves:\n" + r.stderr.strip()[:800])
    js = (web / "index.js").read_text(encoding="utf-8")
    if "getParameter(3089)" not in js:
        print("Note: this engine no longer asks for SCISSOR_TEST by that call; see whether the shim is still needed.")
    for b in bad:
        print("ERROR: %s: %s" % (web / "index.html", b))
    if not bad:
        print("Start page OK: per-frame WebGL query answered by the page (%s)." % web.as_posix())
    return 1 if bad else 0


if __name__ == "__main__":
    if len(sys.argv) != 3 or sys.argv[1] not in ("warm", "check"):
        sys.exit(__doc__)
    sys.exit({"warm": warm, "check": check}[sys.argv[1]](Path(sys.argv[2])))
