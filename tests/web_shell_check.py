#!/usr/bin/env python3
"""Plain checks of the web shell, service worker template, size report and (if built) the generated site.
Run:  PYTHONIOENCODING=utf-8 python tests/web_shell_check.py [--strict-constants]
--strict-constants  also FAIL (not just warn) when src/core/data_saver.gd size constants differ from the build."""
import json
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import size_report  # noqa: E402

fails = []
warns = []


def check(cond, msg):
    if not cond:
        fails.append(msg)
        print("FAIL  " + msg)


def inline_scripts(html):
    return re.findall(r"<script>(.*?)</script>", html, re.S)


def node_check(js, label):
    node = shutil.which("node")
    if not node:
        warns.append("node not found: JS syntax of %s not checked" % label)
        return
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "x.js"
        f.write_text(js, encoding="utf-8")
        r = subprocess.run([node, "--check", str(f)], capture_output=True, text=True)
        check(r.returncode == 0, "%s has a JS syntax error: %s" % (label, r.stderr.strip()[:300]))


# ---------- web shell template ----------
shell = (ROOT / "site" / "web_shell.html").read_text(encoding="utf-8")
for ph in ("$GODOT_URL", "$GODOT_CONFIG", "$GODOT_THREADS_ENABLED", "$GODOT_PROJECT_NAME", "$GODOT_HEAD_INCLUDE"):
    check(ph in shell, "shell is missing the Godot placeholder " + ph)
vp = re.search(r'<meta name="viewport" content="([^"]*)"', shell)
check(vp is not None and "user-scalable" not in vp.group(1) and "maximum-scale" not in vp.group(1),
      "viewport meta must not block pinch zoom")
check("width=device-width" in (vp.group(1) if vp else ""), "viewport meta needs width=device-width")
check("#canvas { display: block; touch-action: none; }" in shell, "canvas must keep touch-action: none")
csp = re.search(r'Content-Security-Policy" content="([^"]*)"', shell)
check(csp is not None, "CSP meta missing")
if csp:
    for d in ("default-src 'self'", "'wasm-unsafe-eval'", "worker-src 'self' blob:", "object-src 'none'", "base-uri 'self'"):
        check(d in csp.group(1), "CSP lacks " + d)
    check("*" not in csp.group(1).replace("*/", ""), "CSP must not use wildcards")
    cs = re.search(r"connect-src ([^;]*)", csp.group(1))
    check(cs is not None and "https:" in cs.group(1).split() and "http:" in cs.group(1).split(),
          "connect-src must allow https: and http: (the AI helper address is a user setting)")
for needle, why in (("webglcontextlost", "WebGL context-loss handler"), ("navigator.storage", "storage API"),
                    ("st.persist()", "persistent storage request"), ("visibilitychange", "visibility handling"),
                    ("pagehide", "pagehide handling"), ("suspend()", "audio suspend"), ("resume()", "audio resume"),
                    ("reg.update()", "periodic update check"), ("__swWaiting", "new-version flag"),
                    ("update-go", "new-version hint button"), ("__swStatus", "offline status helper"),
                    ("updateViaCache", "register option"), ('id="reload"', "reload button")):
    check(needle in shell, "shell lacks %s (%s)" % (needle, why))
check(shell.index("class Tracked extends Native") < shell.index('<script src="$GODOT_URL">'),
      "AudioContext tracker must run before the engine script")
# persist must not be requested at load: only inside the input handler
body = shell.split("function persistLater()", 1)[1].split("\n}\n", 1)[0]
check("onInput" in body and body.index("st.persist()") > body.index("function onInput"),
      "persist() must only be called from the input handler")
check(len(shell.encode("utf-8")) < 20 * 1024 * 2, "shell template is unexpectedly large")
scripts = inline_scripts(shell)
check(len(scripts) >= 2, "expected the inline scripts in the shell")
for i, js in enumerate(scripts):
    node_check(js.replace("$GODOT_CONFIG", "{}").replace("$GODOT_THREADS_ENABLED", "false"), "shell script %d" % i)
# a rendered shell must stay under the size_report budget
rendered = (shell.replace("$GODOT_CONFIG", '{"args":[],"canvasResizePolicy":2,"ensureCrossOriginIsolationHeaders":false,'
                          '"executable":"index","experimentalVK":true,"fileSizes":{"index.pck":1,"index.wasm":1},'
                          '"focusCanvas":true,"gdextensionLibs":[],"serviceWorker":"index.service.worker.js"}')
            .replace("$GODOT_URL", "index.js").replace("$GODOT_PROJECT_NAME", "Su Viet").replace("$GODOT_HEAD_INCLUDE", "")
            .replace("$GODOT_THREADS_ENABLED", "false"))
check(len(rendered.encode("utf-8")) < 20 * 1024, "rendered shell over 20 KiB (%d bytes)" % len(rendered.encode("utf-8")))

# ---------- service worker template ----------
sw = (ROOT / "tools" / "sw_template.js").read_text(encoding="utf-8")
for mark in ("/*FILES*/{}", "/*BIG*/[]", "/*VERSION*/'dev'"):
    check(mark in sw, "sw_template.js lacks marker " + mark)
node_check(sw, "tools/sw_template.js")
check("const LAZY = " in sw and "LAZY.test(name)" in sw, "sw_template.js must treat voice packs as lazy")
node = shutil.which("node")
if node:
    r = subprocess.run([node, str(ROOT / "tests" / "web_shell_sw_test.js")], capture_output=True, text=True)
    check(r.returncode == 0 and "SW_TEST PASS" in r.stdout, "service worker behaviour test failed:\n" + r.stdout + r.stderr)
    r = subprocess.run([node, str(ROOT / "tests" / "web_telex_test.js")], capture_output=True, text=True, encoding="utf-8")
    check(r.returncode == 0 and "TELEX_TEST PASS" in r.stdout, "Vietnamese typing filter test failed:\n" + r.stdout + r.stderr)
else:
    warns.append("node not found: service worker behaviour test skipped")

# ---------- size_report ----------
with tempfile.TemporaryDirectory() as d:
    p = Path(d)
    (p / "index.html").write_bytes(b"x" * 100)
    (p / "index.wasm").write_bytes(b"\0" * 5000)
    (p / "index.pck").write_bytes(b"y" * 3000)
    files = size_report.measure(p)
    check(files["index.wasm"]["gzip"] < 200 and files["index.pck"]["gzip"] is None, "size_report gzip measurement")
    check(size_report.check_budgets(files) == [], "size_report: small build must pass the budgets")
    files["index.pck"]["raw"] = 15 * 1048576
    files["index.html"]["raw"] = 21 * 1024
    check(len(size_report.check_budgets(files)) == 2, "size_report: budgets must catch a big pck and shell")
    check(size_report.summary(files)["pck"] == 15 * 1048576, "size_report summary")

# ---------- narration packs: size_report numbers and the split ----------
with tempfile.TemporaryDirectory() as d:
    p = Path(d)
    for n, size in (("index.wasm", 5000), ("index.pck", 3000), ("voice_ep01.pck", 700), ("voice_ep02.pck", 900)):
        (p / n).write_bytes(b"\0" * size)
    (p / "voice_manifest.json").write_bytes(b"{}")
    (p / "art_ep02.0000abcd.pck").write_bytes(b"\0" * 800)
    sm = size_report.summary(size_report.measure(p))
    check(sm["first_visit"] == 8000, "first visit with a manifest = wasm + index.pck only (got %s)" % sm["first_visit"])
    check(sm["voice"] == 1600 and sm["voice_packs"] == 2 and sm["voice_pack_max"] == 900, "size_report voice pack numbers")
    check(sm["art_packs"] == 1 and sm["art_pack_max"] == 800, "size_report picture pack numbers")
    (p / "voice_big.pck").write_bytes(b"\0" * (5 * 1048576))
    check(any("voice_big.pck" in b for b in size_report.check_budgets(size_report.measure(p))), "a 5 MiB voice pack must miss its budget")
    (p / "voice_big.pck").unlink()
    (p / "voice_manifest.json").unlink()
    (p / "voice.pck").write_bytes(b"\0" * 1000)
    check(size_report.summary(size_report.measure(p))["first_visit"] == 9000, "legacy voice.pck counts in the first visit")
import split_voice  # noqa: E402
_g, _problems = split_voice.check()
check(not _problems, "voice split: " + "; ".join(_problems[:3]))
check(split_voice.group_of("ep04b_x_y_intro0.mp3") == "ep04b" and split_voice.group_of("quiz/q04b_03.mp3") == "ep04b"
      and split_voice.group_of("guide_prologue0.mp3") == "guide" and split_voice.group_of("zzz.mp3") is None,
      "split_voice.group_of rules")

# ---------- generated site (only if built) ----------
play = ROOT / "build" / "site" / "play"
if (play / "index.service.worker.js").exists():
    gen = (play / "index.service.worker.js").read_text(encoding="utf-8")
    m = re.search(r"const FILES = (\{.*?\});\n", gen)
    big = re.search(r"const BIG = (\[.*?\]);\n", gen)
    check(m is not None and big is not None, "generated worker: FILES/BIG not filled in")
    if m and big:
        listed = json.loads(m.group(1))
        on_disk = {f.name for f in play.iterdir() if f.is_file() and f.name != "index.service.worker.js"}
        check(set(listed) == on_disk, "worker FILES differ from play/: %s" % sorted(set(listed) ^ on_disk))
        check({"index.html", "index.offline.html", "index.js", "index.wasm", "index.pck"} <= set(listed),
              "worker FILES lacks core files")
        check(sorted(json.loads(big.group(1))) == ["index.pck", "index.wasm"],
              "worker BIG should hold exactly the core: index.wasm and index.pck (narration packs are lazy)")
        check(any(n.startswith("art_") for n in listed), "worker FILES lacks the picture packs (tools/split_art.py)")
        check("/*" not in gen.split("'use strict'", 1)[1].split("const PREFIX", 1)[0], "worker marker left unfilled")
    mf = json.loads((play / "index.manifest.json").read_text(encoding="utf-8"))
    for k in ("name", "start_url", "display", "icons", "scope", "id", "lang", "theme_color"):
        check(k in mf, "manifest lacks " + k)
    check(all((play / i["src"]).exists() for i in mf.get("icons", [])), "manifest icon missing on disk")
    node_check(gen, "generated service worker")
    sizes_file = play / "build_sizes.json"
    check(sizes_file.exists(), "play/build_sizes.json missing (run tools/make_site.py)")
    if sizes_file.exists():
        sizes = json.loads(sizes_file.read_text(encoding="utf-8"))
        check(sizes["pck"] == (play / "index.pck").stat().st_size, "build_sizes.json pck differs from the file")
        check(sizes["voice"] == (play / "voice.pck").stat().st_size if (play / "voice.pck").exists() else True,
              "build_sizes.json voice differs from the file")
        # game constants (GDScript, owned by the game code) against the real build
        gd = (ROOT / "src" / "core" / "data_saver.gd").read_text(encoding="utf-8")
        for const, key in (("VOICE_MB", "voice"), ("CORE_MB", "pck")):
            mm = re.search(r"const %s := (\d+)" % const, gd)
            if mm:
                real = sizes[key] / 1e6
                if abs(int(mm.group(1)) - real) > 2.5:
                    msg = "data_saver.gd %s = %s but the build has %.1f MB" % (const, mm.group(1), real)
                    if "--strict-constants" in sys.argv:
                        check(False, msg)
                    else:
                        warns.append(msg)
    mp = play / "voice_manifest.json"
    if mp.exists():
        man = json.loads(mp.read_text(encoding="utf-8"))
        check(man.get("version") == 1 and man.get("groups"), "voice_manifest.json: version/groups")
        for code, g in man.get("groups", {}).items():
            f = play / g["name"]
            check(f.exists() and f.stat().st_size == g["bytes"], "voice pack %s missing or its size differs from the manifest" % g["name"])
        have = {f.name for f in play.glob("voice_*.pck")}
        check(have == {g["name"] for g in man["groups"].values()}, "voice packs on disk differ from the manifest")
        check(set(man["groups"]) == set(_g), "manifest groups differ from the vo folder groups")
        check(sum(g["files"] for g in man["groups"].values()) == sum(len(v) for v in _g.values()), "manifest file count differs from the vo files")
    check((ROOT / "build" / "site" / "_headers").exists(), "build/site/_headers missing")
    hd = (ROOT / "build" / "site" / "_headers").read_text(encoding="utf-8") if (ROOT / "build/site/_headers").exists() else ""
    check("immutable" not in hd, "_headers must not mark fixed-name files immutable")
else:
    warns.append("build/site/play not built: generated-site checks skipped")

for w in warns:
    print("WARN  " + w)
if fails:
    print("WEB_SHELL_CHECK FAIL (%d)" % len(fails))
    sys.exit(1)
print("WEB_SHELL_CHECK PASS")
