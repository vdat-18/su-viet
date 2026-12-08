"""Validate drafts in src/data/episodes/_drafts and publish them into the game.
Usage: python tools/import_episodes.py [--apply]
Order in index.json follows ORDER (chronological). ep11_bachdang938 stays where it belongs."""
import json, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ED = ROOT / "src" / "data" / "episodes"
DR = ED / "_drafts"
ORDER = ["ep01_hongbang", "ep02_aduongvuong", "ep03_trieuda", "ep04_haibatrung", "ep05_batrieu", "ep06_lynamde", "ep07_maithucloan_phunghung", "ep08_khuc", "ep10_duongdinhnghe931", "ep11_bachdang938", "ep12_dinhbolinh", "ep13_lehoan981", "ep14_lythaito1010", "ep15_lythuongkiet1077", "ep16_diephong_mongnguyen", "ep17_bachdang1288", "ep17b_nhaho1400", "ep18_lamson1418", "ep19_lethanhtong", "ep19b_trinhnguyen", "ep20_taysonraygam", "ep21_quangtrung1789", "ep22_phapxamluoc1858", "ep23_yeunuoc_dautranh", "ep23b_1930", "ep24_cachmang1945", "ep25_dienbienphu1954", "ep25b_1954_1973", "ep26_thongnhat1975", "ep27_doimoi1986"]


def bi(x, where, errs):
    if not (isinstance(x, dict) and x.get("vi") and x.get("en")):
        errs.append("missing vi/en at " + where)


def validate(d):
    errs = []
    for k in ("id", "era", "year", "title", "blurb", "objective", "art", "mode", "intro", "outro", "codex", "quiz"):
        if k not in d:
            errs.append("missing key " + k)
    if errs:
        return errs
    for k in ("era", "title", "blurb", "objective"):
        bi(d[k], k, errs)
    ids = {c["id"] for c in d["codex"]}
    for c in d["codex"]:
        bi(c["title"], c["id"] + ".title", errs); bi(c["body"], c["id"] + ".body", errs)
        if c.get("kind") not in ("true", "legend", "fiction"):
            errs.append("bad kind " + c["id"])
        if not c.get("source"):
            errs.append("no source " + c["id"])
    for i, b in enumerate(d["intro"] + d["outro"]):
        bi(b.get("text"), "beat%d" % i, errs)
        for u in b.get("unlock", []):
            if u not in ids:
                errs.append("unknown unlock " + u)
    for q in d["quiz"]:
        bi(q["q"], q["id"], errs)
        if len(q["choices"]) != 4 or not 0 <= int(q["answer"]) < 4:
            errs.append("bad quiz " + q["id"])
        for ch in q["choices"]:
            bi(ch, q["id"] + ".choice", errs)
        bi(q.get("explain"), q["id"] + ".explain", errs)
    m = d["mode"]
    if m.get("type") != "waves" and d["id"] != "ep11_bachdang938":
        errs.append("mode type must be waves")
    if len(m.get("waves", [])) < 1 or "boss" not in m:
        errs.append("mode needs waves + boss")
    return errs


def main():
    apply = "--apply" in sys.argv
    index = json.loads((ED / "index.json").read_text(encoding="utf-8"))
    have = set(index)
    new = []
    for f in sorted(DR.glob("ep*.json")):
        if f.name.endswith(".art.json"):
            continue
        try:
            d = json.loads(f.read_text(encoding="utf-8"))
        except Exception as e:
            print("BAD JSON", f.name, e); continue
        errs = validate(d)
        print(("OK   " if not errs else "FAIL ") + d.get("id", f.stem), errs[:6])
        if not errs:
            new.append((d["id"], f))
    if apply:
        for eid, f in new:
            (ED / (eid + ".json")).write_text(f.read_text(encoding="utf-8"), encoding="utf-8")
            have.add(eid)
        final = [e for e in ORDER if e in have] + [e for e in have if e not in ORDER]
        (ED / "index.json").write_text(json.dumps(final, indent=1), encoding="utf-8")
        print("index:", final)


if __name__ == "__main__":
    main()
