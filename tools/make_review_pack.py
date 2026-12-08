#!/usr/bin/env python3
"""Teacher review pack generator for "Su Viet".

Collects every item that needs a human (teacher / historian) check and writes
  docs/teacher-review-pack.md    (consolidated, grouped by episode / era)
  docs/teacher-review-pack.html  (printable version of the same content)
and keeps an auto-generated block at the end of docs/review-checklist.md in sync
(the hand-written part of that file is never touched).

Read-only on the data (src/data/**, docs/research/*.md). Deterministic (no
timestamps, no randomness, sorted traversal), idempotent, UTF-8 everywhere.

Usage (Git Bash on Windows):
  PYTHONIOENCODING=utf-8 python tools/make_review_pack.py          # write files
  PYTHONIOENCODING=utf-8 python tools/make_review_pack.py --check  # exit 1 if stale
  python tools/make_review_pack.py --stats                         # counts only

Sources scanned (missing files are skipped):
  src/data/episodes/ep*.json   codex cards labelled legend / disputed
  src/data/glossary.json       entries with check:true
  src/data/today.json          entries with check:true
  src/data/dynasties.json      periods (file-level check:true)
  src/data/compare.json        pairs (file-level / pair-level check:true)
  src/data/tactics_codex.json  generic (check:true or kind legend/disputed)
  src/data/people.json, places.json   entries with uncertain:true
  src/data/crossroads.json     scenarios that carry a "review" note
  docs/research/*.md           lines marked HUMAN CHECK, single-source,
                               disputed / uncertain sections, legend labels
  docs/review-checklist.md     hand-written weak-point list (manual part only)

Risk tags are HEURISTICS on the text (regexes below). They help ranking; they
are not a verdict. The reviewer decides.
"""
from __future__ import annotations

import argparse
import datetime
import hashlib
import html
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / "src" / "data"
EPI_DIR = DATA / "episodes"
RES_DIR = ROOT / "docs" / "research"
CHECKLIST = ROOT / "docs" / "review-checklist.md"
OUT_MD = ROOT / "docs" / "teacher-review-pack.md"
OUT_HTML = ROOT / "docs" / "teacher-review-pack.html"

BLOCK_BEGIN = "<!-- review-pack:begin (tu sinh boi tools/make_review_pack.py, dung sua tay) -->"
BLOCK_END = "<!-- review-pack:end -->"

TAGS = ["single", "disputed", "number", "legend", "human", "ai"]
TABLE_TAGS = ["single", "disputed", "number", "legend", "human"]  # "ai" is true for every item, so not a column
TAG_NAME = {
    "single": "Một nguồn",
    "disputed": "Tranh cãi",
    "number": "Số / mốc",
    "legend": "Truyền thuyết",
    "human": "Cần người kiểm",
    "ai": "Nháp AI",
}
TAG_WHY = {
    "single": "Chỉ có một nguồn, hoặc nguồn thứ cấp không độc lập.",
    "disputed": "Các nguồn ghi khác nhau hoặc còn tranh luận.",
    "number": "Có con số / mốc ngày dễ sai.",
    "legend": "Truyền thuyết hoặc chưa kiểm chứng được.",
    "human": "Ghi chú nghiên cứu yêu cầu người thật đối chiếu (HUMAN CHECK / cần giáo viên duyệt).",
    "ai": "Bản nháp do AI soạn (check:true), chưa có người duyệt.",
}
WEIGHT = {"human": 4, "single": 3, "disputed": 3, "number": 2, "legend": 2, "ai": 1}
DERIVED_BONUS = 5
VISIBLE_BONUS = 2
OMITTED_PENALTY = 3
AUTO_PRIORITY_MIN = 9
AUTO_PRIORITY_MAX = 30

RE_HUMAN = re.compile(r"HUMAN CHECK|human check|human review|needs? (?:a )?teacher|teacher review|"
                      r"cần (?:người|giáo viên|thầy cô)|cần kiểm|cần đối chiếu|cần xác nhận|cần kiểm lại", re.I)
RE_SINGLE = re.compile(r"single[- ]source|one source|only one (?:source|study)|only (?:vi|en|zh)\.?\s?wiki|"
                       r"only (?:in )?(?:vi|en)\.?\s?wikipedia|only (?:found )?in |only from |"
                       r"not independent|chỉ (?:một|có một|từ|vi\.wiki|en\.wiki)|một nguồn|nguồn yếu|"
                       r"could not|not opened|not verified|unverified|không đọc được|không xác minh|chưa kiểm chứng", re.I)
RE_DISPUTED = re.compile(r"disput|differ|vs\b|uncertain|debated|unclear|varies|vary|"
                         r"tranh (?:luận|cãi)|khác nhau|còn tranh|không chắc|chưa rõ|dị bản", re.I)
RE_LEGEND = re.compile(r"\blegend|truyền thuyết|tương truyền|apocryph|\bmyth", re.I)
RE_NUMBER = re.compile(r"\d{1,3}(?:[.,]\d{3})+|\b\d{3,4}\b|\b\d{1,2}/\d{1,2}(?:/\d{2,4})?\b|"
                       r"\d+\s*(?:ngày|days?|km|người|quân|điều|khoa|năm|years?|tuổi|chiếc|tiến sĩ)", re.I)
RE_DERIVED = re.compile(r"phép tính|derived|computed|tự tính|do tác tử", re.I)
RE_OMITTED = re.compile(r"\bomitted\b|\bomit\b|not used|not included|không dùng|\bbỏ\b|không đưa|không nêu|not stated", re.I)
RE_IN_GAME = re.compile(r"\bgame (?:says|uses|gives|states|only says|just says|notes)|\bcodex\b|\bcard\b|"
                        r"\bc\d{2,3}[a-z]?_[a-z0-9_]+|\bthẻ\b|\bepisode (?:says|uses)", re.I)
RE_CARD_ID = re.compile(r"\bc\d{2,3}[a-z]?_[a-z0-9_]+")
RE_URL = re.compile(r"https?://[^\s)\]>`]+")
RE_FLAG_SECTION = re.compile(r"disputed|uncertain|needs teacher|human check|notes for human review|"
                             r"where vietnamese and us|unverified|ghi chú nghiên cứu|cần kiểm", re.I)
RE_SKIP_SECTION = re.compile(r"not included|rules followed|fiction|what the game says|^sources?$|row by row|"
                             r"curated pairs|episodes in the picker", re.I)
RE_LINE_KEYWORD = re.compile(r"HUMAN CHECK|human check|single[- ]source|one source|only (?:vi|en)\b|"
                             r"\bdisputed\b|\blegend\b|chỉ một nguồn|một nguồn", re.I)

# ----------------------------------------------------------------- pinned
# Curated, riskiest-first. Each entry quotes the exact strings players see by
# searching for a verbatim needle in the given JSON file (walks every {"vi":...}).
# needle = (path relative to src/data, substring of the vi text). cards = card ids
# (searched in all episodes). A needle that no longer matches is reported as a
# warning, so edits to the data cannot silently orphan a pinned item.
PINNED = [
    {
        "key": "p-ep21-days", "ep": "ep21_quangtrung1789",
        "title": "ep21: \"khoảng 39 ngày\" (cả chiến dịch) và \"khoảng 5 ngày\" (chặng thần tốc)",
        "label": "true (số tự tính)",
        "claim": "Hai con số không có trong nguồn: do tác tử TỰ TÍNH từ mốc ngày. 22/12/1788 (Phú Xuân) đến 30/1/1789 = 39 ngày; "
                 "đêm 30 Tết 25/1 đến mùng 5 30/1 = 5 ngày. Phép trừ ngày khớp với mốc trong thẻ, nhưng chính các mốc "
                 "(ngày lên ngôi 25/11 âm lịch, quy đổi dương lịch, giờ vào Thăng Long) vẫn cần đối chiếu sách.",
        "tags": ["number", "single", "human"],
        "why": ["review-checklist: \"là phép tính của tác tử từ mốc ngày, cần kiểm lại\".",
                "docs/research/ep21_quangtrung1789.md dòng 13: \"Both stated as derived from source dates\"."],
        "sources": ["docs/research/ep21_quangtrung1789.md", "docs/review-checklist.md (ep21)"],
        "needles": [("episodes/ep21_quangtrung1789.json", "Cả chiến dịch kéo dài khoảng 39 ngày"),
                    ("episodes/ep21_quangtrung1789.json", "Cả chiến dịch từ Phú Xuân dài khoảng 39 ngày"),
                    ("ui/rule_than_toc.json", "khoảng 5 ngày")],
        "calc": ("22/12/1788 -> 30/1/1789", (datetime.date(1788, 12, 22), datetime.date(1789, 1, 30)),
                 "25/1/1789 -> 30/1/1789", (datetime.date(1789, 1, 25), datetime.date(1789, 1, 30))),
    },
    {
        "key": "p-ep05-sources", "ep": "ep05_batrieu",
        "title": "ep05: nguồn yếu nhất của cả game (Bà Triệu 248, Lục Dận, tuổi/năm sinh)",
        "label": "true / legend",
        "claim": "Ba thẻ dựa vào nguồn mỏng: c05_uprising_248 (Tam quốc chí không nêu tên người phụ nữ), c05_lu_yin, c05_who "
                 "(tên thật không rõ; sinh khoảng 226, mất lúc 21-23 tuổi \"không chắc\").",
        "tags": ["single", "disputed", "number", "human"],
        "why": ["review-checklist: \"ep05 (nguồn yếu nhất)\".",
                "docs/research/ep05_batrieu.md: tuổi, ngày mất (22/2 hay tháng 4), số quân Lục Dận (6.000/8.000) bỏ vì chưa chắc."],
        "sources": ["docs/research/ep05_batrieu.md", "docs/review-checklist.md (ep05)"],
        "cards": ["c05_uprising_248", "c05_lu_yin", "c05_who"],
        "needles": [],
    },
    {
        "key": "p-ep06-duongsan", "ep": "ep06_lynamde",
        "title": "ep06: Triệu Quang Phục giết Dương Sàn (c.550) và năm khởi nghĩa 541/542/543",
        "label": "true",
        "claim": "Cái chết của Dương Sàn khoảng năm 550 chỉ có vi.wikipedia nêu tên rõ; game dùng làm trùm cuối. Năm khởi nghĩa 542 "
                 "là lựa chọn theo sách giáo khoa (có sách ghi 541 hoặc 543).",
        "tags": ["single", "disputed", "number", "human"],
        "why": ["review-checklist: \"cái chết của Dương Sàn c.550 chỉ vi.wiki; năm khởi nghĩa 541/542/543\".",
                "docs/research/ep06_lynamde.md: \"only one source names Dương Sàn explicitly; flagged for human check\"."],
        "sources": ["docs/research/ep06_lynamde.md", "docs/review-checklist.md (ep06)"],
        "needles": [("episodes/ep06_lynamde.json", "Triệu Quang Phục phản công, đánh bại tướng Dương Sàn"),
                    ("episodes/ep06_lynamde.json", "Năm 542 ông nổi dậy chống nhà Lương")],
    },
    {
        "key": "p-ep17b-numbers", "ep": "ep17b_nhaho1400",
        "title": "ep17b: số quân nhà Minh (215.000 hay 800.000) và câu nói của Hồ Nguyên Trừng",
        "label": "disputed",
        "claim": "Game nêu cả hai số (Toàn thư 800.000, sử gia hiện đại ~215.000) và nói con số cũ có thể phóng đại. Câu của Hồ Nguyên Trừng "
                 "(năm 1405) chỉ kiểm qua trích dẫn thứ cấp, bản dịch khác nhau.",
        "tags": ["number", "disputed", "single", "human"],
        "why": ["review-checklist: \"đối chiếu Toàn thư bản in\"; \"số quân (215.000 / 800.000)\".",
                "docs/research/ep17b_nhaho1400.md: HUMAN CHECK against a printed Toàn thư."],
        "sources": ["docs/research/ep17b_nhaho1400.md", "docs/review-checklist.md (ep17b)"],
        "needles": [("episodes/ep17b_nhaho1400.json", "215.000"),
                    ("episodes/ep17b_nhaho1400.json", "Hồ Nguyên Trừng là con cả của Hồ Quý Ly, giữ chức Tả tướng quốc")],
    },
    {
        "key": "p-ep13-stakes", "ep": "ep13_lehoan981",
        "title": "ep13: cọc ngầm năm 981 (c13_stakes_disputed) và chi tiết \"giả hàng\"",
        "label": "legend / disputed",
        "claim": "Việc Lê Hoàn dùng lại bãi cọc của Ngô Quyền chỉ dựa vào một bài báo tóm tắt và đoạn trích tìm kiếm. "
                 "Chi tiết giả hàng theo sử Tống qua nguồn thứ cấp, địa điểm và ngày trận cuối còn tranh luận.",
        "tags": ["single", "disputed", "legend", "human"],
        "why": ["docs/research/ep13_lehoan981.md: \"based on a Dân Việt article summary and a search snippet, not read in full. HUMAN CHECK\".",
                "crossroads gia_hang_981 đánh dấu uncertain."],
        "sources": ["docs/research/ep13_lehoan981.md", "docs/review-checklist.md (ep13)"],
        "cards": ["c13_stakes_disputed"],
        "needles": [],
    },
    {
        "key": "p-ep25b-b52", "ep": "ep25b_1954_1973",
        "title": "ep25b: số B-52 bị bắn rơi (34 theo Việt Nam / 15 theo Mỹ) và số người chết",
        "label": "disputed",
        "claim": "Hai phía công bố hai con số khác nhau; game ghi cả hai. Thẻ số liệu dân thường và Khâm Thiên (278 đến 287) "
                 "cũng là khoảng giữa các nguồn.",
        "tags": ["number", "disputed", "human"],
        "why": ["docs/research/ep25b_1954_1973.md: nguồn Việt Nam và Hoa Kỳ khác nhau; \"Human check requested\" cho hai thẻ số liệu (c25b_numbers, c25b_civilians)."],
        "sources": ["docs/research/ep25b_1954_1973.md", "docs/review-checklist.md (ep25b)"],
        "needles": [("episodes/ep25b_1954_1973.json", "Số B-52 bị bắn rơi được ghi khác nhau: 34 chiếc")],
        "cards": ["c25b_numbers", "c25b_civilians"],
    },
    {
        "key": "p-ep23b-1930", "ep": "ep23b_1930",
        "title": "ep23b: ngày thành lập Đảng (3/2/1930) và số người chết 12/9/1930 (217 hay 140-200)",
        "label": "disputed",
        "claim": "Ngày 3/2 do Đại hội III (1960) chọn; các nguồn ghi ngày họp khác nhau (6/1 đến 7/2). Số người chết 12/9/1930 "
                 "nêu cả 217 và khoảng 140-200.",
        "tags": ["number", "disputed", "human"],
        "why": ["review-checklist: ngày thành lập Đảng và số người chết 12/9/1930 \"chỉ để trong thẻ còn tranh cãi\".",
                "docs/research/today.md: 3/2/1930 là ngày quy ước (nhãn legend)."],
        "sources": ["docs/research/ep23b_1930.md", "docs/research/today.md", "docs/review-checklist.md (ep23b)"],
        "needles": [("episodes/ep23b_1930.json", "217 người chết"),
                    ("today.json", "Ngày 3/2 được Đại hội III")],
    },
    {
        "key": "p-ep19-hongduc", "ep": "ep19_lethanhtong",
        "title": "ep19: Quốc triều hình luật \"khoảng 720 điều\" và \"12 khoa thi Hội, 501 tiến sĩ\"",
        "label": "true",
        "claim": "Hai số liệu chỉ nêu bằng cụm \"khoảng\" / \"theo nhiều tài liệu\"; năm ban hành (1483?) không nêu trong game.",
        "tags": ["number", "single", "human"],
        "why": ["review-checklist: \"năm ban hành Hồng Đức (1483?), ~720 điều; 501 tiến sĩ/12 khoa\"."],
        "sources": ["docs/research/ep19_lethanhtong.md", "docs/review-checklist.md (ep19)"],
        "needles": [("episodes/ep19_lethanhtong.json", "khoảng 720 điều"),
                    ("episodes/ep19_lethanhtong.json", "501 người đỗ tiến sĩ")],
    },
    {
        "key": "p-ep15-42days", "ep": "ep15_lythuongkiet1077",
        "title": "ep15: Ung Châu bị vây \"hơn bốn mươi ngày, thường nói là 42 ngày\" và lũy đất tre",
        "label": "true",
        "claim": "Số ngày vây thành và chi tiết lũy tre là điểm nguồn yếu; kết quả cuộc chiến (thắng / chưa phân thắng bại) các sách khác nhau.",
        "tags": ["number", "single", "disputed", "human"],
        "why": ["review-checklist: \"ep15: 42 ngày vây, lũy đất tre; kết quả không vượt được, giảng hòa\"."],
        "sources": ["docs/research/ep15_lythuongkiet1077.md", "docs/review-checklist.md (ep15)"],
        "needles": [("episodes/ep15_lythuongkiet1077.json", "thường nói là 42 ngày")],
    },
    {
        "key": "p-ep20-tratan", "ep": "ep20_taysonraygam",
        "title": "ep20: căn cứ Xiêm \"Trà Tân\" (một nguồn) và ngày trận Rạch Gầm 19 hay 20-1-1785",
        "label": "true",
        "claim": "Tên căn cứ Xiêm chỉ có một nguồn (giaoduc); có nguồn ghi Sa Đéc.",
        "tags": ["single", "disputed", "human"],
        "why": ["docs/research/ep20_taysonraygam.md: \"game uses Trà Tân (giaoduc, one source)\".",
                "review-checklist: căn cứ \"Trà Tân\" một nguồn."],
        "sources": ["docs/research/ep20_taysonraygam.md", "docs/review-checklist.md (ep20)"],
        "needles": [("episodes/ep20_taysonraygam.json", "lập căn cứ ở vùng Trà Tân")],
    },
    {
        "key": "p-ep24-hour", "ep": "ep24_cachmang1945",
        "title": "ep24: Tuyên ngôn Độc lập \"lúc 14 giờ\" ngày 2/9/1945",
        "label": "true",
        "claim": "Giờ 14:00 chỉ có một nguồn hiển thị đầy đủ; câu trích Tuyên ngôn cũng chỉ một nguồn.",
        "tags": ["single", "number", "human"],
        "why": ["review-checklist: \"ep24: câu trích Tuyên ngôn chỉ một nguồn hiển thị đầy đủ; giờ 14:00 một nguồn\"."],
        "sources": ["docs/research/ep24_cachmang1945.md", "docs/review-checklist.md (ep24)"],
        "needles": [("episodes/ep24_cachmang1945.json", "Lúc 14 giờ ngày 2/9/1945")],
    },
    {
        "key": "p-ep19b-hoanhson", "ep": "ep19b_trinhnguyen",
        "title": "ep19b: lời khuyên \"Hoành Sơn nhất đái\" (truyền thuyết) và năm kết thúc 1672 (có sách ghi 1673)",
        "label": "legend",
        "claim": "Thẻ đã gắn nhãn truyền thuyết (\"Tương truyền\"). Năm kết thúc chiến tranh Trịnh-Nguyễn: game dùng 1672.",
        "tags": ["legend", "disputed", "number", "human"],
        "why": ["review-checklist: \"lời khuyên Hoành Sơn nhất đái là truyền thuyết (đã gắn nhãn); năm kết thúc 1672 (vài sách ghi 1673)\"."],
        "sources": ["docs/research/ep19b_trinhnguyen.md", "docs/review-checklist.md (ep19b)"],
        "needles": [("episodes/ep19b_trinhnguyen.json", "Tương truyền, trước khi vào Nam, Nguyễn Hoàng")],
    },
    {
        "key": "p-ep10-tranbao", "ep": "ep10_duongdinhnghe931",
        "title": "ep10: tướng Nam Hán \"Trần Bảo\" làm trùm; mốc 931",
        "label": "true",
        "claim": "Tên tướng (Trần Bảo theo Toàn thư / Cương mục, Trình Bảo theo Tư trị thông giám) và mốc 931 (có chỗ ghi tháng 1/932 hoặc 3/931). "
                 "Hai trận (vây Đại La, viện binh) là trừu tượng hóa của game.",
        "tags": ["disputed", "number", "human"],
        "why": ["review-checklist: \"ep10: tên tướng Nam Hán Trần Bảo làm trùm; mốc 931\".",
                "docs/research/ep10_duongdinhnghe931.md: mục \"Items needing HUMAN CHECK\"."],
        "sources": ["docs/research/ep10_duongdinhnghe931.md", "docs/review-checklist.md (ep10)"],
        "needles": [("episodes/ep10_duongdinhnghe931.json", "Vua Nam Hán sai Trần Bảo đem quân sang cứu")],
    },
]

EP_RE = re.compile(r"^ep(\d+[a-z]?)(?:_|$)")


# ------------------------------------------------------------------ utils
def rd(path: Path) -> str:
    return path.read_text(encoding="utf-8")


def load_json(path: Path):
    return json.loads(rd(path))


def rel(path: Path) -> str:
    return path.relative_to(ROOT).as_posix()


def short_ep(ep_id: str) -> str:
    m = EP_RE.match(ep_id)
    return "ep" + m.group(1) if m else ep_id


def one_line(s: str, limit: int = 0) -> str:
    s = re.sub(r"\s+", " ", s).strip()
    if limit and len(s) > limit:
        s = s[: limit - 1].rstrip() + "…"
    return s


def vi_of(x) -> str:
    if isinstance(x, dict):
        return str(x.get("vi", "") or "")
    return "" if x is None else str(x)


def walk_vi(obj, path=""):
    """Yield (pointer, vi_text) for every dict that has a string 'vi'."""
    if isinstance(obj, dict):
        v = obj.get("vi")
        if isinstance(v, str):
            yield (path + ".vi" if path else "vi"), v
        for k, val in obj.items():
            if k in ("vi", "en"):
                continue
            yield from walk_vi(val, f"{path}.{k}" if path else str(k))
    elif isinstance(obj, list):
        for i, val in enumerate(obj):
            yield from walk_vi(val, f"{path}[{i}]")


def tags_for(text: str, kind: str = "", ai: bool = False, numbers: bool = True) -> set:
    t = set()
    if RE_HUMAN.search(text):
        t.add("human")
    if RE_SINGLE.search(text):
        t.add("single")
    if RE_DISPUTED.search(text) or kind == "disputed":
        t.add("disputed")
    if RE_LEGEND.search(text) or kind == "legend":
        t.add("legend")
    if numbers and RE_NUMBER.search(text):
        t.add("number")
    if ai:
        t.add("ai")
    return t


def novis_text(it) -> str:
    if it["omitted"]:
        return "(đã bỏ khỏi game: người chơi không thấy chi tiết này)"
    return "(không có thẻ liên kết; chỉ nằm trong ghi chú nghiên cứu / checklist, hãy tìm trong tập xem chi tiết có xuất hiện không)"


def new_item(origin, ep, title, label="", vi=None, claim="", sources=None, why=None, tags=None,
             where="", compact=False, visible=True, omitted=False, derived=False, note=""):
    return {
        "origin": origin, "ep": ep, "title": title, "label": label,
        "vi": vi or [], "claim": claim, "sources": sources or [], "why": why or [],
        "tags": set(tags or []), "where": where, "compact": compact,
        "visible": visible and bool(vi), "omitted": omitted, "derived": derived, "note": note,
        "score": 0, "id": "", "order": 0,
    }


def score_item(it):
    s = sum(WEIGHT[t] for t in it["tags"])
    if it["visible"]:
        s += VISIBLE_BONUS
    if it["derived"]:
        s += DERIVED_BONUS
    if it["omitted"]:
        s -= OMITTED_PENALTY
    it["score"] = s


# ---------------------------------------------------------------- context
class Ctx:
    def __init__(self):
        self.episodes = []          # [(ep_id, dict)]
        self.cards = {}             # card id -> (ep_id, card)
        self.ep_text = {}           # ep_id -> lowercase concatenated vi
        self.warnings = []
        self.inputs = []            # paths for the fingerprint
        self.fiction_cards = 0
        self.legacy_note = ""


def load_context() -> Ctx:
    c = Ctx()
    idx_path = EPI_DIR / "index.json"
    order = load_json(idx_path) if idx_path.exists() else []
    files = sorted(p for p in EPI_DIR.glob("ep*.json"))
    stems = {p.stem: p for p in files}
    ordered = [s for s in order if s in stems] + sorted(s for s in stems if s not in order)
    c.inputs.append(idx_path) if idx_path.exists() else None
    for stem in ordered:
        p = stems[stem]
        c.inputs.append(p)
        d = load_json(p)
        c.episodes.append((stem, d))
        parts = []
        for _ptr, txt in walk_vi(d):
            parts.append(txt.lower())
        c.ep_text[stem] = "\n".join(parts)
        for card in d.get("codex", []) or []:
            if isinstance(card, dict) and "id" in card:
                c.cards[card["id"]] = (stem, card)
    return c


def ep_label(c: Ctx, ep_id: str) -> str:
    for stem, d in c.episodes:
        if stem == ep_id:
            title = vi_of(d.get("title"))
            era = vi_of(d.get("era"))
            year = vi_of(d.get("year")) or str(d.get("year", ""))
            bits = [b for b in (era, year) if b]
            return f"{short_ep(stem)} - {title}" + (f" ({'; '.join(bits)})" if bits else "")
    return ep_id


GLOBAL_GROUPS = [
    ("_cmp", "Dữ liệu chung - So sánh hai sự kiện (compare.json, tactics_codex.json)"),
    ("_dyn", "Dữ liệu chung - Gia phả triều đại (dynasties.json)"),
    ("_today", "Dữ liệu chung - Hôm nay trong lịch sử (ghi chú nghiên cứu)"),
    ("_misc", "Dữ liệu chung - Khác"),
]


# -------------------------------------------------------------- collectors
def collect_cards(c: Ctx):
    items = []
    for stem, d in c.episodes:
        for i, card in enumerate(d.get("codex", []) or []):
            kind = card.get("kind", "")
            if kind == "fiction":
                c.fiction_cards += 1
                continue
            if kind not in ("legend", "disputed"):
                continue
            body = vi_of(card.get("body"))
            title = vi_of(card.get("title"))
            src = str(card.get("source", "") or "")
            tags = tags_for(body, kind)
            tags.add("ai")
            tags.add("single") if src and not re.search(r"[;,]| và | and |/", src) and len(src) < 70 else None
            why = [f"Thẻ Codex gắn nhãn \"{kind}\" trong dữ liệu tập (episode đang ở trạng thái draft)."]
            it = new_item("card", stem, f"{card['id']}: {title}", kind,
                          vi=[(f"codex[{i}].body.vi", body)],
                          claim=f"Thẻ khẳng định đúng như chữ ở trên và gắn nhãn \"{kind}\". Kiểm: nhãn có hợp lý, lời lẽ có đủ dè dặt, nguồn có đủ vững.",
                          sources=[src] if src else ["(thẻ không ghi nguồn)"],
                          why=why, tags=tags, where=f"{rel(EPI_DIR / (stem + '.json'))} codex[{i}]")
            items.append(it)
    return items


def collect_glossary(c: Ctx):
    p = DATA / "glossary.json"
    if not p.exists():
        return []
    c.inputs.append(p)
    d = load_json(p)
    items = []
    for t in d.get("terms", []):
        if not t.get("check"):
            continue
        term = t.get("vi", "")
        needle = str(term).lower()
        home = "_misc"
        for stem, _ in c.episodes:
            if needle and needle in c.ep_text.get(stem, ""):
                home = stem
                break
        it = new_item("glossary", home, f"{term} ({t.get('id','')})", "nháp AI",
                      vi=[("def.vi", vi_of(t.get("def")))],
                      claim=one_line(vi_of(t.get("def")), 300),
                      sources=["src/data/glossary.json (không ghi nguồn từng mục)"],
                      why=["Giải nghĩa do AI soạn, check:true cho đến khi thầy cô duyệt (ghi chú đầu glossary.json)."],
                      tags={"ai"}, where=f"src/data/glossary.json id={t.get('id','')}", compact=True)
        it["tags"] |= tags_for(vi_of(t.get("def")), numbers=False) - {"disputed"}
        items.append(it)
    return items


def collect_today(c: Ctx):
    p = DATA / "today.json"
    if not p.exists():
        return []
    c.inputs.append(p)
    d = load_json(p)
    items = []
    for e in d.get("events", []):
        if not e.get("check"):
            continue
        ep = e.get("episode") or "_misc"
        text = vi_of(e.get("text"))
        kind = e.get("kind", "")
        date = f"{e.get('d')}/{e.get('m')}/{e.get('y')}"
        tags = tags_for(text, kind)
        tags |= {"ai", "number"}
        why = ["Mục \"Hôm nay trong lịch sử\" do AI soạn (check:true); chỉ dùng dương lịch."]
        if kind == "legend":
            why.append("Nhãn legend: ngày mang tính quy ước hoặc còn tranh luận.")
        nv = vi_of(e.get("note"))
        if nv:
            why.append("Ghi chú trong dữ liệu: " + one_line(nv, 200))
        it = new_item("today", ep, f"{date}: {vi_of(e.get('title'))}", kind,
                      vi=[("text.vi", text)], claim=f"Ngày {date}. " + one_line(text, 260),
                      sources=[str(e.get("source", "") or "(không ghi nguồn)")], why=why, tags=tags,
                      where=f"src/data/today.json id={e.get('id','')}")
        items.append(it)
    return items


def collect_dynasties(c: Ctx):
    p = DATA / "dynasties.json"
    if not p.exists():
        return []
    c.inputs.append(p)
    d = load_json(p)
    file_check = bool(d.get("check"))
    items = []
    for per in d.get("periods", []):
        if not (file_check or per.get("check")):
            continue
        kind = per.get("kind", "")
        years = vi_of(per.get("years"))
        nv = vi_of(per.get("note"))
        vi = [("years.vi", years), ("summary.vi", vi_of(per.get("summary")))]
        if nv:
            vi.append(("note.vi", nv))
        tags = {"ai", "number"}
        if kind == "disputed":
            tags.add("disputed")
        if kind == "legend":
            tags.add("legend")
        why = ["Hàng biểu đồ triều đại do AI soạn từ nguồn thứ cấp (check:true ở cấp tệp); đã truy từng hàng trong docs/research/dynasties.md."]
        if kind in ("disputed", "legend"):
            why.append(f"Nhãn \"{kind}\": mốc thời gian khác nhau giữa các sách.")
        items.append(new_item("dynasty", "_dyn", f"{vi_of(per.get('name'))} [{years}]", kind,
                              vi=vi, claim=one_line(years + (" - " + nv if nv else ""), 300),
                              sources=["docs/research/dynasties.md (Wikipedia vi/en, ghi chú các tập)"],
                              why=why, tags=tags, where=f"src/data/dynasties.json id={per.get('id','')}",
                              compact=(kind == "true")))
    return items


def collect_compare(c: Ctx):
    p = DATA / "compare.json"
    if not p.exists():
        return []
    c.inputs.append(p)
    d = load_json(p)
    file_check = bool(d.get("check"))
    items = []
    for pr in d.get("pairs", []):
        if not (file_check or pr.get("check")):
            continue
        a, b = pr.get("a", ""), pr.get("b", "")
        vi = []
        for k in ("same", "diff"):
            for i, ln in enumerate(pr.get(k, []) or []):
                vi.append((f"{k}[{i}].vi", vi_of(ln)))
        body = " ".join(t for _, t in vi)
        tags = tags_for(body) | {"ai"}
        items.append(new_item("compare", "_cmp", f"{short_ep(a)} so với {short_ep(b)}", pr.get("status", ""),
                              vi=vi, claim="Các dòng \"giống / khác\" viết tay cho cặp này; không có khẳng định mới ngoài thẻ nguồn.",
                              sources=["docs/research/compare.md; thẻ: " + ", ".join(pr.get("src", []))],
                              why=["So sánh do AI soạn, mọi ô và dòng truy về thẻ Codex (check:true); cần giáo viên đối chiếu từng cặp."],
                              tags=tags, where=f"src/data/compare.json pair {a} / {b}"))
    return items


def collect_generic(c: Ctx, name: str):
    """tactics_codex.json (or any future file): entries with check:true or legend/disputed kind."""
    p = DATA / name
    if not p.exists():
        return []
    c.inputs.append(p)
    d = load_json(p)
    file_check = bool(d.get("check")) if isinstance(d, dict) else False
    entries = []
    if isinstance(d, dict):
        for k, v in d.items():
            if isinstance(v, list) and v and all(isinstance(x, dict) for x in v):
                entries += [(f"{k}[{i}]", x) for i, x in enumerate(v)]
            elif isinstance(v, dict) and v and all(isinstance(x, dict) for x in v.values()):
                entries += [(f"{k}.{kk}", x) for kk, x in v.items()]
    elif isinstance(d, list):
        entries = [(f"[{i}]", x) for i, x in enumerate(d) if isinstance(x, dict)]
    items = []
    for ptr, e in entries:
        kind = str(e.get("kind", ""))
        if not (file_check or e.get("check") or kind in ("legend", "disputed")):
            continue
        vi = list(walk_vi(e))[:6]
        body = " ".join(t for _, t in vi)
        tags = tags_for(body, kind) | {"ai"}
        ep = e.get("episode") or "_cmp"
        items.append(new_item("generic", ep if ep != "_cmp" and any(s == ep for s, _ in c.episodes) else "_cmp",
                              f"{name} {e.get('id', ptr)}", kind, vi=vi, claim=one_line(body, 300),
                              sources=[str(e.get("source") or f"docs/research/{Path(name).stem}.md")],
                              why=[f"Mục trong {name} gắn check:true hoặc nhãn {kind or 'draft'}."], tags=tags,
                              where=f"src/data/{name} {ptr}"))
    return items


def collect_people_places(c: Ctx):
    items = []
    p = DATA / "people.json"
    if p.exists():
        c.inputs.append(p)
        for x in load_json(p).get("people", []):
            if not x.get("uncertain"):
                continue
            line = x.get("line", {}) or {}
            vi = [("line.vi", vi_of(line))] if vi_of(line) else []
            vi.append(("event.vi", vi_of(x.get("event"))))
            tags = tags_for(" ".join(t for _, t in vi)) | {"disputed", "ai"}
            items.append(new_item("people", x.get("episode") or "_misc", f"Nhân vật: {vi_of(x.get('name'))}",
                                  "uncertain", vi=vi, claim="Đánh dấu uncertain:true (năm sinh/mất hoặc vai trò không chắc). Năm: " + (vi_of(x.get("years")) or "không nêu"),
                                  sources=["thẻ: " + ", ".join(x.get("cards", [])) + " (xem nguồn trong thẻ)"],
                                  why=["people.json đánh dấu uncertain:true."], tags=tags,
                                  where=f"src/data/people.json id={x.get('id','')}"))
    p = DATA / "places.json"
    if p.exists():
        c.inputs.append(p)
        for x in load_json(p).get("places", []):
            if not x.get("uncertain"):
                continue
            eps = x.get("episodes") or []
            vi = [("clue.vi", vi_of(x.get("clue")))]
            tags = tags_for(vi_of(x.get("clue"))) | {"disputed", "ai"}
            items.append(new_item("place", eps[0] if eps else "_misc", f"Địa danh: {vi_of(x.get('name'))}",
                                  "uncertain", vi=vi,
                                  claim=f"Tọa độ gần đúng ({x.get('lat')}, {x.get('lon')}); vị trí đánh dấu uncertain:true (khó xác định hoặc theo truyền thống).",
                                  sources=["thẻ: " + ", ".join(x.get("cards", [])) + "; ghi chú đầu places.json"],
                                  why=["places.json đánh dấu uncertain:true: vị trí chỉ là phác họa."], tags=tags,
                                  where=f"src/data/places.json id={x.get('id','')}"))
    return items


def collect_crossroads(c: Ctx):
    p = DATA / "crossroads.json"
    if not p.exists():
        return []
    c.inputs.append(p)
    items = []
    for s in load_json(p).get("scenarios", []):
        rv = s.get("review")
        if not rv:
            continue
        vi = [("situation.vi", vi_of(s.get("situation"))), ("did.vi", vi_of(s.get("did")))]
        srcs = []
        for q in s.get("sources", []) or []:
            if isinstance(q, dict):
                srcs.append(f"{q.get('where', '')}")
            else:
                srcs.append(one_line(str(q), 100))
        tags = tags_for(rv + " " + " ".join(t for _, t in vi)) | {"ai", "human"}
        if s.get("uncertain"):
            tags.add("disputed")
        if RE_DERIVED.search(rv):
            tags.add("number")
        items.append(new_item("crossroads", s.get("episode", "_misc"), f"Ngã rẽ lịch sử: {s.get('id')} ({vi_of(s.get('title'))})",
                              "uncertain" if s.get("uncertain") else "draft", vi=vi,
                              claim="Ghi chú rà soát của tác tử: " + one_line(rv, 700),
                              sources=(["trích nguyên văn từ tập: " + "; ".join(srcs)] if srcs else ["(xem sources trong crossroads.json)"]),
                              why=["Kịch bản \"ngã rẽ\" có trường review: tác tử tự báo điểm cần người kiểm. Các phương án A/C thường là giả định của game, không phải lịch sử."],
                              tags=tags, where=f"src/data/crossroads.json id={s.get('id')}", derived=bool(RE_DERIVED.search(rv))))
    return items


def collect_research(c: Ctx):
    items = []
    if not RES_DIR.exists():
        return items
    known_eps = {s for s, _ in c.episodes}
    global_map = {"dynasties": "_dyn", "compare": "_cmp", "tactics_codex": "_cmp", "today": "_today"}
    for p in sorted(RES_DIR.glob("*.md")):
        c.inputs.append(p)
        stem = p.stem
        ep = stem if stem in known_eps else global_map.get(stem, "_misc")
        heading = ""
        prev = None
        for ln_no, raw in enumerate(rd(p).splitlines(), start=1):
            line = raw.rstrip()
            if not line.strip():
                prev = None
                continue
            if line.lstrip().startswith("#"):
                heading = line.lstrip("# ").strip()
                prev = None
                continue
            if line.lstrip().startswith("|"):
                prev = None
                continue
            bullet = re.match(r"^\s*(?:[-*]|\d+[.)])\s+(.*)$", line)
            if not bullet and raw.startswith(("  ", "\t")) and prev is not None:
                prev["claim"] += " " + line.strip()
                continue
            text = (bullet.group(1) if bullet else line.strip())
            in_skip = bool(RE_SKIP_SECTION.search(heading))
            in_flag = bool(RE_FLAG_SECTION.search(heading))
            kw = bool(RE_LINE_KEYWORD.search(text)) or bool(RE_HUMAN.search(text))
            if in_skip and not RE_HUMAN.search(text):
                prev = None
                continue
            if not (in_flag or kw):
                prev = None
                continue
            tags = tags_for(text)
            tags.add("ai")
            card_ids = []
            for m in RE_CARD_ID.findall(text):
                if m in c.cards and m not in card_ids:
                    card_ids.append(m)
            vi = []
            for cid in card_ids[:3]:
                stem_c, card = c.cards[cid]
                vi.append((f"{cid} ({stem_c}).body.vi", vi_of(card.get("title")) + ": " + vi_of(card.get("body"))))
            omitted = bool(RE_OMITTED.search(text)) and not RE_IN_GAME.search(text)
            urls = RE_URL.findall(text)
            src = [u.rstrip(".,;") for u in urls[:4]] or []
            src.append(f"{rel(p)}:{ln_no} (mục: {one_line(heading, 70) or 'đầu tệp'})")
            why = []
            if in_flag:
                why.append(f"Nằm trong mục \"{one_line(heading, 70)}\" của ghi chú nghiên cứu.")
            if kw:
                why.append("Ghi chú nghiên cứu chứa từ khóa HUMAN CHECK / single-source / disputed / legend.")
            if omitted:
                why.append("Tác tử đã BỎ chi tiết này khỏi game (chỉ để người duyệt biết lý do); không cần sửa chữ trong game.")
            it = new_item("research", ep, one_line(text, 90), "ghi chú nghiên cứu", vi=vi, claim=text,
                          sources=src, why=why, tags=tags, where=f"{rel(p)}:{ln_no}",
                          compact=omitted and not vi, omitted=omitted, derived=bool(RE_DERIVED.search(text)))
            items.append(it)
            prev = it
    return items


def collect_checklist(c: Ctx):
    if not CHECKLIST.exists():
        return [], ""
    full = rd(CHECKLIST)
    manual = split_block(full)[0]
    items = []
    for ln_no, raw in enumerate(manual.splitlines(), start=1):
        m = re.match(r"^- (ep\d+[a-z]?)\b[^:]*:\s*(.*)$", raw)
        if not m:
            m2 = re.match(r"^- (ep\d+[a-z]?)\s*\(([^)]*)\):\s*(.*)$", raw)
            if not m2:
                continue
            code, text = m2.group(1), m2.group(2) + ": " + m2.group(3)
        else:
            code, text = m.group(1), m.group(2)
        ep = next((s for s, _ in c.episodes if s.startswith(code + "_")), "_misc")
        tags = tags_for(text) | {"ai", "human"}
        items.append(new_item("checklist", ep, f"Checklist {code}: " + one_line(text, 70), "điểm yếu nguồn (tự báo)",
                              claim=text.strip(), sources=[f"docs/review-checklist.md:{ln_no}"],
                              why=["Điểm yếu nguồn do các tác tử tự báo trong docs/review-checklist.md."],
                              tags=tags, where=f"docs/review-checklist.md:{ln_no}",
                              visible=False, derived=bool(RE_DERIVED.search(text)), compact=False))
    return items, manual


def split_block(text: str):
    """Return (manual_part, block_or_empty)."""
    i = text.find(BLOCK_BEGIN)
    if i < 0:
        return text, ""
    j = text.find(BLOCK_END, i)
    if j < 0:
        return text[:i], text[i:]
    return text[:i].rstrip() + "\n", text[i: j + len(BLOCK_END)]


# ------------------------------------------------------------------ pinned
def resolve_pinned(c: Ctx):
    out = []
    for n, pin in enumerate(PINNED, start=1):
        vi = []
        for rel_path, needle in pin.get("needles", []):
            f = DATA / rel_path
            if not f.exists():
                c.warnings.append(f"{pin['key']}: thiếu tệp {rel_path}")
                continue
            c.inputs.append(f)
            found = False
            for ptr, txt in walk_vi(load_json(f)):
                if needle in txt:
                    vi.append((f"{rel_path} :: {ptr}", txt))
                    found = True
                    break
            if not found:
                c.warnings.append(f"{pin['key']}: không tìm thấy \"{needle}\" trong {rel_path}")
        for cid in pin.get("cards", []):
            if cid in c.cards:
                stem_c, card = c.cards[cid]
                vi.append((f"episodes/{stem_c}.json :: codex {cid} [{card.get('kind')}]",
                           vi_of(card.get("title")) + ": " + vi_of(card.get("body"))))
            else:
                c.warnings.append(f"{pin['key']}: không có thẻ {cid}")
        claim = pin["claim"]
        if pin.get("calc"):
            la, (a1, a2), lb, (b1, b2) = pin["calc"]
            claim += f" [Kiểm tra số học tự động: {la} = {(a2 - a1).days} ngày; {lb} = {(b2 - b1).days} ngày.]"
        it = new_item("priority", pin["ep"], pin["title"], pin["label"], vi=vi, claim=claim,
                      sources=pin["sources"], why=pin["why"], tags=pin["tags"],
                      where="mục ghim trong tools/make_review_pack.py", derived=pin["key"] == "p-ep21-days")
        it["pin_no"] = n
        it["note"] = ""
        it["score"] = 1000 - n
        it["id"] = f"P{n:02d}"
        out.append(it)
    return out


# ------------------------------------------------------------------ build
def build():
    c = load_context()
    items = []
    items += collect_cards(c)
    items += collect_glossary(c)
    items += collect_today(c)
    items += collect_dynasties(c)
    items += collect_compare(c)
    items += collect_generic(c, "tactics_codex.json")
    items += collect_people_places(c)
    items += collect_crossroads(c)
    items += collect_research(c)
    cl, manual = collect_checklist(c)
    items += cl
    pinned = resolve_pinned(c)
    for it in items:
        score_item(it)

    # deterministic order inside each group: score desc, then origin rank, then where
    origin_rank = {o: i for i, o in enumerate(
        ["checklist", "research", "crossroads", "card", "today", "people", "place", "compare", "generic", "dynasty", "glossary"])}
    group_ids = [s for s, _ in c.episodes] + [g for g, _ in GLOBAL_GROUPS]
    groups = {g: [] for g in group_ids}
    for it in items:
        groups.setdefault(it["ep"] if it["ep"] in groups else "_misc", []).append(it)
    for g, lst in groups.items():
        lst.sort(key=lambda x: (-x["score"], origin_rank.get(x["origin"], 99), x["where"], x["title"]))
        for n, it in enumerate(lst, start=1):
            it["id"] = f"{short_ep(g) if not g.startswith('_') else g[1:]}-{n:03d}"
            it["order"] = n

    auto = sorted((it for it in items if it["score"] >= AUTO_PRIORITY_MIN and not it["omitted"] and it["origin"] not in ("glossary",)),
                  key=lambda x: (-x["score"], x["id"]))[:AUTO_PRIORITY_MAX]
    return {"ctx": c, "items": items, "groups": groups, "pinned": pinned, "auto": auto,
            "manual_checklist": manual, "fingerprint": fingerprint(c)}


def fingerprint(c: Ctx) -> str:
    h = hashlib.sha1()
    seen = []
    for p in c.inputs:
        if p not in seen:
            seen.append(p)
    for p in sorted(seen, key=lambda q: rel(q)):
        if p == CHECKLIST:
            continue
        h.update(rel(p).encode("utf-8"))
        h.update(p.read_bytes())
    if CHECKLIST.exists():
        h.update(b"checklist-manual")
        h.update(split_block(rd(CHECKLIST))[0].encode("utf-8"))
    return h.hexdigest()[:12]


def counts_by_group(model):
    rows = []
    for g, lst in model["groups"].items():
        if not lst:
            continue
        row = {"g": g, "total": len(lst)}
        for t in TAGS:
            row[t] = sum(1 for it in lst if t in it["tags"])
        rows.append(row)
    return rows


def group_title(model, g):
    for gid, title in GLOBAL_GROUPS:
        if gid == g:
            return title
    return ep_label(model["ctx"], g)


# ---------------------------------------------------------------- markdown
def md_item(it, level="####"):
    out = []
    risk = ", ".join(TAG_NAME[t] for t in TAGS if t in it["tags"]) or "-"
    out.append(f"{level} [{it['id']}] {it['title']}")
    out.append("")
    out.append(f"- **Nhãn:** {it['label'] or '-'}  |  **Rủi ro (heuristic):** {risk}  |  **Điểm:** {'ghim' if it.get('pin_no') else it['score']}")
    if it["vi"]:
        out.append("- **Người chơi thấy (vi):**")
        for where, txt in it["vi"]:
            out.append(f"  > {txt}")
            out.append(f"  > <sub>{where}</sub>")
    else:
        out.append("- **Người chơi thấy (vi):** " + novis_text(it))
    out.append(f"- **Nhận định cần kiểm:** {it['claim']}")
    out.append("- **Nguồn:** " + "; ".join(it["sources"]))
    why = list(it["why"]) + [TAG_WHY[t] for t in TAGS if t in it["tags"] and t != "ai"]
    out.append("- **Lý do gắn cờ:** " + " ".join(why))
    out.append(f"- **Vị trí:** `{it['where']}`")
    out.append("- [ ] Đúng")
    out.append("- [ ] Cần sửa")
    out.append("- Ghi chú: ")
    out.append("")
    return out


def md_compact(it):
    t = it["title"].replace("|", "/")
    claim = one_line(it["claim"], 260).replace("|", "/")
    risk = ",".join(t_ for t_ in TAGS if t_ in it["tags"])
    return f"| {it['id']} | {t} | {claim} | {risk} | [ ] Đúng  [ ] Cần sửa  Ghi chú: |"


def render_md(model) -> str:
    c = model["ctx"]
    rows = counts_by_group(model)
    n_items = len(model["items"])
    L = []
    L.append("# Gói rà soát dành cho giáo viên / chuyên gia sử học")
    L.append("")
    L.append("Tệp này do `tools/make_review_pack.py` tự sinh (không sửa tay; chạy lại để cập nhật). "
             "Bản in được: `docs/teacher-review-pack.html`.")
    L.append("")
    L.append(f"- Dấu vân tay dữ liệu: `{model['fingerprint']}` (đổi khi dữ liệu nguồn đổi).")
    L.append(f"- Tổng số mục cần rà: **{n_items}** (không tính {len(model['pinned'])} mục ghim ở phần Ưu tiên; chúng trích lại mục đã có).")
    L.append(f"- Toàn bộ {len(c.episodes)} tập đang ở trạng thái \"draft\": nội dung do AI soạn từ nguồn web (Wikipedia vi/en, báo, tóm tắt sách giáo khoa). "
             "Chưa đọc nguyên văn Toàn thư, Cương mục, Tư trị thông giám. Thẻ hư cấu "
             f"({c.fiction_cards} thẻ, nhãn fiction) không phải khẳng định lịch sử nên không đưa vào danh sách.")
    L.append("- Cột rủi ro là suy đoán tự động từ chữ trong nguồn (regex), chỉ để xếp thứ tự ưu tiên; một mục có thể có nhiều nhãn. "
             "Người duyệt là người quyết định.")
    L.append("")
    L.append("## Cách dùng")
    L.append("")
    L.append("1. Đọc phần **Ưu tiên rà soát** trước (rủi ro cao nhất).")
    L.append("2. Với mỗi mục: so \"Người chơi thấy\" với nguồn; tích **Đúng** hoặc **Cần sửa**, ghi chú ngắn nếu cần.")
    L.append("3. Sửa dữ liệu ở tệp nêu trong mục Vị trí, rồi bỏ nhãn draft / check:true khi đã duyệt xong.")
    L.append("")
    L.append("## Bảng tóm tắt (số mục theo tập và theo loại rủi ro)")
    L.append("")
    L.append("| Tập / nhóm | Tổng | " + " | ".join(TAG_NAME[t] for t in TABLE_TAGS) + " |")
    L.append("|---|---:|" + "---:|" * len(TABLE_TAGS))
    tot = {"total": 0, **{t: 0 for t in TAGS}}
    for r in rows:
        L.append(f"| {group_title(model, r['g'])} | {r['total']} | " + " | ".join(str(r[t]) for t in TABLE_TAGS) + " |")
        tot["total"] += r["total"]
        for t in TAGS:
            tot[t] += r[t]
    L.append(f"| **Cộng** | **{tot['total']}** | " + " | ".join(f"**{tot[t]}**" for t in TABLE_TAGS) + " |")
    L.append("")
    srcs = {}
    for it in model["items"]:
        srcs[it["origin"]] = srcs.get(it["origin"], 0) + 1
    names = {"card": "Thẻ Codex legend/disputed", "glossary": "Từ điển (check:true)", "today": "Hôm nay trong lịch sử (check:true)",
             "dynasty": "Gia phả triều đại", "compare": "So sánh hai sự kiện", "generic": "tactics_codex.json",
             "people": "Nhân vật uncertain", "place": "Địa danh uncertain", "crossroads": "Ngã rẽ lịch sử (review)",
             "research": "Dòng ghi chú nghiên cứu", "checklist": "Dòng review-checklist"}
    L.append("Theo nguồn: " + "; ".join(f"{names[k]} {srcs[k]}" for k in names if k in srcs) + ".")
    L.append("")
    if c.warnings:
        L.append("### Cảnh báo của công cụ")
        L.append("")
        for w in c.warnings:
            L.append(f"- {w}")
        L.append("")

    # priority
    L.append("## Ưu tiên rà soát")
    L.append("")
    L.append("Phần A: mục ghim, chọn tay theo review-checklist và ghi chú nghiên cứu (rủi ro cao nhất trước). "
             "Phần B: các mục điểm cao nhất tự xếp (điểm = tổng trọng số nhãn, cộng khi người chơi nhìn thấy chữ, trừ khi đã bỏ khỏi game).")
    L.append("")
    L.append("### A. Mục ghim")
    L.append("")
    for it in model["pinned"]:
        L += md_item(it, "####")
    L.append("### B. Tự xếp theo điểm")
    L.append("")
    for it in model["auto"]:
        L.append(f"#### [{it['id']}] {it['title']} (điểm {it['score']})")
        L.append("")
        L.append(f"Chi tiết đầy đủ ở phần tập \"{group_title(model, it['ep'])}\"; tích kết quả ở đó. Rủi ro: "
                 + ", ".join(TAG_NAME[t] for t in TAGS if t in it["tags"]) + ".")
        L.append("")
    shown = {it["id"] for it in model["auto"]}

    L.append("## Chi tiết theo tập / thời kỳ")
    L.append("")
    for g, lst in model["groups"].items():
        if not lst:
            continue
        L.append(f"### {group_title(model, g)}")
        L.append("")
        compact = []
        for it in lst:
            if it["compact"]:
                compact.append(it)
            else:
                L += md_item(it, "####")
        if compact:
            L.append("Mục gọn (bản nháp AI hoặc đã bỏ khỏi game):")
            L.append("")
            L.append("| Mã | Mục | Nhận định | Rủi ro | Rà soát |")
            L.append("|---|---|---|---|---|")
            for it in compact:
                L.append(md_compact(it))
            L.append("")
    L.append("---")
    L.append("Hết. Gắn nhãn \"bản nháp\" chỉ nên bỏ sau khi mọi mục trong gói này được tích Đúng hoặc sửa xong.")
    L.append("")
    return "\n".join(L)


# -------------------------------------------------------------------- html
CSS = """
body{font-family:Georgia,'Times New Roman',serif;max-width:960px;margin:24px auto;padding:0 16px;color:#111;line-height:1.45}
h1{font-size:26px} h2{font-size:21px;border-bottom:2px solid #333;margin-top:34px;padding-bottom:3px}
h3{font-size:17px;margin-top:26px;background:#eee;padding:4px 8px} h4{font-size:15px;margin:0 0 6px}
table{border-collapse:collapse;width:100%;font-size:13px} th,td{border:1px solid #999;padding:3px 6px;vertical-align:top}
th{background:#ddd} td.n{text-align:right}
article.item{border:1px solid #888;border-radius:4px;padding:8px 12px;margin:10px 0;page-break-inside:avoid}
article.pin{border-left:6px solid #b00}
blockquote{margin:4px 0 4px 12px;padding:2px 10px;border-left:3px solid #999;background:#f6f6f6;font-size:14px}
blockquote small{color:#666;display:block;font-size:11px}
.meta{font-size:12px;color:#444} .box{display:inline-block;width:13px;height:13px;border:1.5px solid #000;vertical-align:-2px;margin:0 4px 0 12px}
.rev{margin-top:6px;padding-top:6px;border-top:1px dashed #999} .note{display:inline-block;min-width:380px;border-bottom:1px solid #000}
code{font-size:12px;background:#eee;padding:0 3px} .warn{color:#900}
@media print{body{max-width:none;margin:0;font-size:11pt} h2{page-break-before:always} h3{page-break-after:avoid}}
"""


def e(s) -> str:
    return html.escape(str(s), quote=False)


def html_item(it, pin=False):
    risk = ", ".join(TAG_NAME[t] for t in TAGS if t in it["tags"]) or "-"
    out = [f"<article class='item{' pin' if pin else ''}' id='{e(it['id'])}'>",
           f"<h4>[{e(it['id'])}] {e(it['title'])}</h4>",
           f"<div class='meta'>Nhãn: <b>{e(it['label'] or '-')}</b> | Rủi ro (heuristic): {e(risk)}</div>"]
    if it["vi"]:
        out.append("<div><b>Người chơi thấy (vi):</b>")
        for where, txt in it["vi"]:
            out.append(f"<blockquote>{e(txt)}<small>{e(where)}</small></blockquote>")
        out.append("</div>")
    else:
        out.append("<div><b>Người chơi thấy (vi):</b> " + e(novis_text(it)) + "</div>")
    out.append(f"<div><b>Nhận định cần kiểm:</b> {e(it['claim'])}</div>")
    out.append(f"<div><b>Nguồn:</b> {e('; '.join(it['sources']))}</div>")
    why = list(it["why"]) + [TAG_WHY[t] for t in TAGS if t in it["tags"] and t != "ai"]
    out.append(f"<div><b>Lý do gắn cờ:</b> {e(' '.join(why))}</div>")
    out.append(f"<div class='meta'>Vị trí: <code>{e(it['where'])}</code></div>")
    out.append("<div class='rev'><span class='box'></span>Đúng <span class='box'></span>Cần sửa "
               "&nbsp;&nbsp;Ghi chú: <span class='note'></span></div></article>")
    return "\n".join(out)


def render_html(model) -> str:
    c = model["ctx"]
    rows = counts_by_group(model)
    H = ["<!DOCTYPE html>", "<html lang='vi'><head><meta charset='utf-8'>",
         "<title>Gói rà soát dành cho giáo viên - Sử Việt</title>", f"<style>{CSS}</style></head><body>",
         "<h1>Gói rà soát dành cho giáo viên / chuyên gia sử học</h1>",
         f"<p class='meta'>Tự sinh bởi <code>tools/make_review_pack.py</code>. Dấu vân tay dữ liệu: <code>{e(model['fingerprint'])}</code>. "
         f"Tổng số mục: <b>{len(model['items'])}</b> (không tính {len(model['pinned'])} mục ghim, trích lại mục đã có). "
         f"Cả {len(c.episodes)} tập đang là bản nháp do AI soạn. Cột rủi ro là suy đoán tự động từ chữ trong nguồn.</p>",
         "<h2>Bảng tóm tắt</h2>", "<table><tr><th>Tập / nhóm</th><th>Tổng</th>" + "".join(f"<th>{e(TAG_NAME[t])}</th>" for t in TABLE_TAGS) + "</tr>"]
    tot = {"total": 0, **{t: 0 for t in TAGS}}
    for r in rows:
        H.append(f"<tr><td>{e(group_title(model, r['g']))}</td><td class='n'>{r['total']}</td>" +
                 "".join(f"<td class='n'>{r[t]}</td>" for t in TABLE_TAGS) + "</tr>")
        tot["total"] += r["total"]
        for t in TAGS:
            tot[t] += r[t]
    H.append(f"<tr><th>Cộng</th><th class='n'>{tot['total']}</th>" + "".join(f"<th class='n'>{tot[t]}</th>" for t in TABLE_TAGS) + "</tr></table>")
    if c.warnings:
        H.append("<h3 class='warn'>Cảnh báo của công cụ</h3><ul>" + "".join(f"<li>{e(w)}</li>" for w in c.warnings) + "</ul>")
    H.append("<h2>Ưu tiên rà soát</h2><h3>A. Mục ghim (rủi ro cao nhất trước)</h3>")
    for it in model["pinned"]:
        H.append(html_item(it, pin=True))
    H.append("<h3>B. Tự xếp theo điểm</h3><ul>")
    for it in model["auto"]:
        H.append(f"<li><a href='#{e(it['id'])}'>[{e(it['id'])}]</a> {e(it['title'])} (điểm {it['score']}; "
                 f"{e(', '.join(TAG_NAME[t] for t in TAGS if t in it['tags']))})</li>")
    H.append("</ul><h2>Chi tiết theo tập / thời kỳ</h2>")
    for g, lst in model["groups"].items():
        if not lst:
            continue
        H.append(f"<h3>{e(group_title(model, g))}</h3>")
        compact = [it for it in lst if it["compact"]]
        for it in lst:
            if not it["compact"]:
                H.append(html_item(it))
        if compact:
            H.append("<table><tr><th>Mã</th><th>Mục</th><th>Nhận định</th><th>Rà soát</th></tr>")
            for it in compact:
                H.append(f"<tr id='{e(it['id'])}'><td>{e(it['id'])}</td><td>{e(it['title'])}</td><td>{e(one_line(it['claim'], 260))}</td>"
                         "<td><span class='box'></span>Đúng <span class='box'></span>Sửa Ghi chú:</td></tr>")
            H.append("</table>")
    H.append("</body></html>")
    return "\n".join(H) + "\n"


# --------------------------------------------------------------- checklist
def render_block(model) -> str:
    rows = counts_by_group(model)
    manual = model["manual_checklist"]
    L = [BLOCK_BEGIN, "## Gói rà soát tự sinh (đồng bộ với danh sách tay phía trên)", "",
         "Chạy `PYTHONIOENCODING=utf-8 python tools/make_review_pack.py` để tạo lại. Chi tiết từng mục, có ô Đúng / Cần sửa / Ghi chú: "
         "`docs/teacher-review-pack.md` (bản in: `docs/teacher-review-pack.html`). Phần tự sinh này không thay thế danh sách tay.", "",
         f"- Dấu vân tay dữ liệu: `{model['fingerprint']}`; tổng số mục cần rà: {len(model['items'])}; mục ghim: {len(model['pinned'])}.", "",
         "| Tập / nhóm | Tổng | Một nguồn | Tranh cãi | Số / mốc | Truyền thuyết | Cần người kiểm |", "|---|---:|---:|---:|---:|---:|---:|"]
    for r in rows:
        L.append(f"| {r['g'][1:] if r['g'].startswith('_') else short_ep(r['g'])} | {r['total']} | {r['single']} | {r['disputed']} | {r['number']} | {r['legend']} | {r['human']} |")
    L.append("")
    missing = []
    for r in rows:
        g = r["g"]
        if g.startswith("_"):
            continue
        code = short_ep(g)
        if not re.search(rf"\b{re.escape(code)}\b", manual):
            missing.append(code)
    if missing:
        L.append("Tập có mục cần rà (từ dữ liệu / ghi chú nghiên cứu) nhưng CHƯA được nhắc trong danh sách tay phía trên: "
                 + ", ".join(missing) + ".")
    else:
        L.append("Mọi tập có mục cần rà đều đã được nhắc trong danh sách tay phía trên.")
    L.append("")
    L.append(BLOCK_END)
    return "\n".join(L)


def sync_checklist_text(model) -> str:
    full = rd(CHECKLIST)
    manual = split_block(full)[0]
    return manual.rstrip() + "\n\n" + render_block(model) + "\n"


# -------------------------------------------------------------------- main
def write_text(path: Path, text: str):
    path.write_text(text, encoding="utf-8", newline="\n")


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--check", action="store_true", help="do not write; exit 1 if outputs are stale")
    ap.add_argument("--stats", action="store_true", help="print counts only")
    ap.add_argument("--no-checklist", action="store_true", help="do not sync docs/review-checklist.md")
    args = ap.parse_args(argv)

    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
        sys.stderr.reconfigure(encoding="utf-8")
    model = build()
    md, hh = render_md(model), render_html(model)
    chk = sync_checklist_text(model) if (CHECKLIST.exists() and not args.no_checklist) else None

    for w in model["ctx"].warnings:
        print("WARNING:", w, file=sys.stderr)
    rows = counts_by_group(model)
    print(f"items={len(model['items'])} pinned={len(model['pinned'])} auto_priority={len(model['auto'])} "
          f"groups={len(rows)} fingerprint={model['fingerprint']}")
    if args.stats:
        for r in rows:
            print(f"  {r['g']:30s} total={r['total']:3d} " + " ".join(f"{t}={r[t]}" for t in TAGS))
        return 0

    targets = [(OUT_MD, md), (OUT_HTML, hh)] + ([(CHECKLIST, chk)] if chk is not None else [])
    stale = [p for p, txt in targets if not p.exists() or rd(p) != txt]
    if args.check:
        if stale:
            print("STALE:", ", ".join(rel(p) for p in stale))
            return 1
        print("up to date")
        return 0
    for p, txt in targets:
        if p in stale:
            write_text(p, txt)
            print("wrote", rel(p))
        else:
            print("unchanged", rel(p))
    return 0


if __name__ == "__main__":
    sys.exit(main())
