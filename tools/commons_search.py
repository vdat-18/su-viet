"""Search Wikimedia Commons and list candidates with license info (no download).
Usage: python tools/commons_search.py "query" [n]"""
import re, sys, requests
API = "https://commons.wikimedia.org/w/api.php"
UA = {"User-Agent": "history-game-asset-research/0.1 (educational project)"}
OK = re.compile(r"^(public domain|pd|cc0|cc[ -]by [0-9.]+$|cc[ -]by [0-9.]+ )", re.I)

def search(q, n=8):
    r = requests.get(API, headers=UA, timeout=30, params={
        "action": "query", "format": "json", "generator": "search", "gsrnamespace": 6,
        "gsrsearch": q, "gsrlimit": n, "prop": "imageinfo", "iiprop": "url|size|extmetadata|mime",
        "iiurlwidth": 1280})
    pages = (r.json().get("query") or {}).get("pages", {})
    out = []
    for p in pages.values():
        ii = (p.get("imageinfo") or [{}])[0]
        md = ii.get("extmetadata", {})
        lic = md.get("LicenseShortName", {}).get("value", "?")
        art = re.sub("<[^>]+>", "", md.get("Artist", {}).get("value", "?"))[:60]
        out.append((p["title"], lic, art, ii.get("width"), ii.get("height"), ii.get("thumburl"), bool(OK.match(lic)), ii.get("mime")))
    return out

if __name__ == "__main__":
    for t in search(sys.argv[1], int(sys.argv[2]) if len(sys.argv) > 2 else 8):
        print(("OK  " if t[6] else "NO  "), t[0], "|", t[1], "|", t[2], "|", t[3], "x", t[4])
