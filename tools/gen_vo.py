"""Vietnamese narration (TTS) for every story beat -> assets/audio/vo/<ep>_<kind><i>.mp3. Skips existing."""
import json, sys, time, concurrent.futures as cf
from pathlib import Path
import ai

ED = ai.ROOT / "src" / "data"
OUT = ai.ROOT / "assets" / "audio" / "vo"
jobs = []
g = json.loads((ED / "guide.json").read_text(encoding="utf-8"))
for i, b in enumerate(g.get("prologue", [])):
    jobs.append(("guide_prologue%d" % i, b))
for f in sorted((ED / "episodes").glob("ep*.json")):
    d = json.loads(f.read_text(encoding="utf-8"))
    for kind in ("intro", "outro"):
        for i, b in enumerate(d.get(kind, [])):
            jobs.append(("%s_%s%d" % (d["id"], kind, i), b))


def run(job):
    name, b = job
    out = OUT / (name + ".mp3")
    if out.exists():
        return name, "skip"
    voice = "quangminh.mp3" if b.get("who", "ong_su") == "ong_su" else "hamy.mp3"
    for a in range(5):
        try:
            ai.tts(b["text"]["vi"], out, voice=voice)
            return name, "ok"
        except Exception as e:
            err = e
            time.sleep(8 * (a + 1))
    return name, "FAIL %s" % err


if __name__ == "__main__":
    with cf.ThreadPoolExecutor(max_workers=3) as ex:
        for n, st in ex.map(run, jobs):
            print(n, st, flush=True)
