"""Make every indexed episode displayable without the image API:
- a missing battle background borrows an existing top-down arena that suits the setting (BG map below);
- missing cards, story-beat pictures and portraits are drawn with code (gen_procedural_art).
Safe to re-run. Usage: python tools/fill_missing_art.py"""
import json, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
import gen_procedural_art as G

ROOT = Path(__file__).resolve().parent.parent
EPS = ROOT / "src" / "data" / "episodes"
ART = ROOT / "assets" / "art"
# borrowed arenas, chosen by looking at each picture (nature scenes for modern episodes)
BG = {
    "ep00_tiensu_dongson": "ep01_hongbang_bg",
    "ep04b_champa": "ep13_lehoan981_bg",                # coast with jetties
    "ep04c_phunam_oceo": "ep06_lynamde_bg",             # river and marsh delta
    "ep19c_namtien": "ep13_lehoan981_bg",               # coast and frontier
    "ep21b_nhanguyen1802": "ep14_lythaito1010_bg",      # citadel by the river
    "ep23a_yenthe": "ep05_batrieu_bg",                  # hills and forest
    "ep24b_khangchien1946": "ep04_haibatrung_bg",       # village ground
    "ep26b_1976_1989": "ep06_lynamde_bg",               # fields and river
    "ep10_duongdinhnghe931": "ep08_khuc_bg",            # walled citadel (Dai La)
    "ep16_diephong_mongnguyen": "ep03_trieuda_bg",      # mountains and stream
    "ep17b_nhaho1400": "ep08_khuc_bg",                  # walled citadel
    "ep18_lamson1418": "ep05_batrieu_bg",               # forest
    "ep19_lethanhtong": "ep14_lythaito1010_bg",         # citadel wall by the river (Thang Long)
    "ep19b_trinhnguyen": "ep04_haibatrung_bg",          # village ground with bamboo
    "ep20_taysonraygam": "ep06_lynamde_bg",             # reed marsh river
    "ep21_quangtrung1789": "ep12_dinhbolinh_bg",        # wooden palisade fort
    "ep22_phapxamluoc1858": "ep13_lehoan981_bg",        # coast with jetties
    "ep23_yeunuoc_dautranh": "ep05_batrieu_bg",         # forest base
    "ep23b_1930": "ep04_haibatrung_bg",                 # village ground
    "ep24_cachmang1945": "ep04_haibatrung_bg",
    "ep25_dienbienphu1954": "ep03_trieuda_bg",          # mountain valley
    "ep25b_1954_1973": "ep03_trieuda_bg",               # mountain trail
    "ep26_thongnhat1975": "ep04_haibatrung_bg",
    "ep27_doimoi1986": "ep06_lynamde_bg",
}


def has(name):
    return (ART / f"{name}.webp").exists() or (ART / f"{name}.png").exists()


def main():
    made = 0
    for eid in json.loads((EPS / "index.json").read_text(encoding="utf-8")):
        p = EPS / f"{eid}.json"
        d = json.loads(p.read_text(encoding="utf-8"))
        art = d.setdefault("art", {})
        own_bg = f"{eid}_bg"
        if eid in BG and (not has(art.get("bg", "")) or art.get("bg") == own_bg and not has(own_bg) or art.get("bg") != BG[eid] and art.get("bg", "").endswith("_bg") and art.get("bg") != own_bg):
            art["bg"] = BG[eid]
            p.write_text(json.dumps(d, ensure_ascii=False, indent=1), encoding="utf-8")
        elif not has(art.get("bg", "")):
            print("NO BG MAPPING", eid)
        names = {art.get("card", "")}
        whos = set()
        for part in ("intro", "outro"):
            for b in d.get(part, []):
                names.add(b.get("art", ""))
                whos.add(b.get("who", ""))
        for lst in d.get("barks", {}).values():
            for b in lst:
                whos.add(b.get("who", ""))
        names |= {f"p_{w}" for w in whos if w}
        for n in sorted(x for x in names if x and not has(x)):
            im = G.portrait(n) if n.startswith("p_") else G.scene(n, "card" if n.endswith("_card") else "beat")
            im.save(ART / f"{n}.webp", quality=84, method=6)
            made += 1
    print("made", made)


if __name__ == "__main__":
    main()
