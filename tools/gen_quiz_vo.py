"""Vietnamese read-aloud (TTS) for every quiz question -> assets/audio/vo/quiz/<question id>.mp3.

Each file reads the question, then the choices as "A: ..., B: ...". The choices are read in the
same fixed order the quiz panel shows them (see choice_order below and quiz_panel.gd), so the
letters a child hears match the letters on the buttons.

Skips files that already exist and whose spoken text has not changed (texts.json keeps the text
each file was made from, so editing a question regenerates only that file).
Usage: python tools/gen_quiz_vo.py [--dry]   (--dry prints the texts, calls no API)
"""
import json, sys, time, threading, concurrent.futures as cf
import ai

ED = ai.ROOT / "src" / "data" / "episodes"
OUT = ai.ROOT / "assets" / "audio" / "vo" / "quiz"
MANIFEST = OUT / "texts.json"
LETTERS = "ABCDEFGH"
VOICE = "quangminh.mp3"  # questions are asked by Ong Su / Ong Thay, both old men


def choice_order(qid, n):
    """Fixed per-question rotation of the choices. MUST match QuizPanel.choice_order in quiz_panel.gd.
    The data has the right answer first in ~40% of questions, so showing JSON order would teach
    'always pick A'; a rotation keyed on the id spreads the answer over A-D and stays stable."""
    k = sum(ord(ch) for ch in qid) % n if n else 0
    return [(k + i) % n for i in range(n)]


def _end(s):
    s = s.strip()
    return s if s[-1:] in ".?!…:" else s + "."


def spoken(q):
    parts = [_end(q["q"]["vi"])]
    for slot, i in enumerate(choice_order(q["id"], len(q["choices"]))):
        parts.append("%s: %s" % (LETTERS[slot], _end(q["choices"][i]["vi"])))
    return " ".join(parts)


def load_jobs():
    jobs = []
    for f in sorted(ED.glob("ep*.json")):
        d = json.loads(f.read_text(encoding="utf-8"))
        for q in d.get("quiz", []):
            jobs.append((q["id"], spoken(q)))
    return jobs


_lock = threading.Lock()
_manifest = {}


def run(job):
    qid, text = job
    out = OUT / (qid + ".mp3")
    if out.exists() and _manifest.get(qid, text) == text:
        return qid, "skip"
    err = None
    for a in range(5):
        try:
            ai.tts(text, out, voice=VOICE)
            if out.stat().st_size < 2000:  # an error page or empty body, not speech
                raise RuntimeError("tiny file %d bytes" % out.stat().st_size)
            with _lock:
                _manifest[qid] = text
            return qid, "ok"
        except Exception as e:  # network hiccups and rate limits: back off and retry
            err = e
            time.sleep(8 * (a + 1))
    if out.exists() and out.stat().st_size < 2000:
        out.unlink()
    return qid, "FAIL %s" % str(err)[:120]


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    jobs = load_jobs()
    if "--dry" in sys.argv:
        for qid, text in jobs:
            print(qid, "|", text)
        sys.exit(0)
    OUT.mkdir(parents=True, exist_ok=True)
    if MANIFEST.exists():
        _manifest.update(json.loads(MANIFEST.read_text(encoding="utf-8")))
    counts = {}
    try:
        with cf.ThreadPoolExecutor(max_workers=3) as ex:
            for n, st in ex.map(run, jobs):
                key = st.split()[0]
                counts[key] = counts.get(key, 0) + 1
                print(n, st, flush=True)
    finally:
        # files that existed before the manifest: remember their text so later edits are noticed
        for qid, text in jobs:
            if (OUT / (qid + ".mp3")).exists():
                _manifest.setdefault(qid, text)
        MANIFEST.write_text(json.dumps(_manifest, ensure_ascii=False, indent=1, sort_keys=True), encoding="utf-8")
    print("DONE", counts, "of", len(jobs))
