#!/usr/bin/env python3
"""Tests for tools/make_review_pack.py. Run: PYTHONIOENCODING=utf-8 python tests/review_pack_tests.py

Counts are re-derived here straight from the source files (independent of the tool's
collectors) and compared with what the tool produced.
"""
import hashlib
import importlib.util
import json
import os
import re
import sys
import time
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location("make_review_pack", ROOT / "tools" / "make_review_pack.py")
mrp = importlib.util.module_from_spec(spec)
sys.modules["make_review_pack"] = mrp
spec.loader.exec_module(mrp)


def J(p):
    return json.loads(Path(p).read_text(encoding="utf-8"))


def tree_hash(paths):
    h = hashlib.sha1()
    for p in sorted(paths):
        h.update(str(p).encode())
        h.update(Path(p).read_bytes())
    return h.hexdigest()


class ReviewPackTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.inputs = list((ROOT / "src" / "data").rglob("*.json")) + list((ROOT / "docs" / "research").glob("*.md"))
        cls.before = tree_hash(cls.inputs)
        t = time.time()
        cls.m1 = mrp.build()
        cls.elapsed = time.time() - t
        cls.m2 = mrp.build()
        cls.md = mrp.render_md(cls.m1)
        cls.html = mrp.render_html(cls.m1)
        cls.after = tree_hash(cls.inputs)

    def by_origin(self, o):
        return [i for i in self.m1["items"] if i["origin"] == o]

    def test_fast_and_read_only(self):
        self.assertLess(self.elapsed, 30)
        self.assertEqual(self.before, self.after, "source data changed while building")

    def test_deterministic(self):
        self.assertEqual(self.md, mrp.render_md(self.m2))
        self.assertEqual(self.html, mrp.render_html(self.m2))
        self.assertEqual(self.m1["fingerprint"], self.m2["fingerprint"])

    def test_no_pinned_needle_lost(self):
        self.assertEqual(self.m1["ctx"].warnings, [])
        for p in self.m1["pinned"]:
            self.assertTrue(p["vi"], p["id"] + " quotes nothing")

    def test_glossary_count(self):
        n = sum(1 for t in J(ROOT / "src/data/glossary.json")["terms"] if t.get("check"))
        self.assertEqual(n, len(self.by_origin("glossary")))

    def test_today_count(self):
        n = sum(1 for t in J(ROOT / "src/data/today.json")["events"] if t.get("check"))
        self.assertEqual(n, len(self.by_origin("today")))

    def test_cards_count(self):
        n = 0
        for f in (ROOT / "src/data/episodes").glob("ep*.json"):
            n += sum(1 for c in J(f).get("codex", []) if c.get("kind") in ("legend", "disputed"))
        self.assertEqual(n, len(self.by_origin("card")))

    def test_crossroads_and_uncertain_counts(self):
        n = sum(1 for s in J(ROOT / "src/data/crossroads.json")["scenarios"] if s.get("review"))
        self.assertEqual(n, len(self.by_origin("crossroads")))
        self.assertEqual(sum(1 for x in J(ROOT / "src/data/people.json")["people"] if x.get("uncertain")), len(self.by_origin("people")))
        self.assertEqual(sum(1 for x in J(ROOT / "src/data/places.json")["places"] if x.get("uncertain")), len(self.by_origin("place")))

    def test_dynasties_and_compare(self):
        self.assertEqual(len(J(ROOT / "src/data/dynasties.json")["periods"]), len(self.by_origin("dynasty")))
        self.assertEqual(len(J(ROOT / "src/data/compare.json")["pairs"]), len(self.by_origin("compare")))

    def test_every_human_check_line_is_captured(self):
        hits = 0
        for p in (ROOT / "docs/research").glob("*.md"):
            for ln in p.read_text(encoding="utf-8").splitlines():
                if "HUMAN CHECK" in ln and not ln.lstrip().startswith("#") and not ln.lstrip().startswith("|"):
                    hits += 1
        got = sum(1 for i in self.by_origin("research") if "HUMAN CHECK" in i["claim"])
        self.assertGreaterEqual(got, hits)
        self.assertGreater(hits, 0)

    def test_summary_table_adds_up(self):
        rows = mrp.counts_by_group(self.m1)
        self.assertEqual(sum(r["total"] for r in rows), len(self.m1["items"]))
        m = re.search(r"\| \*\*Cộng\*\* \| \*\*(\d+)\*\*", self.md)
        self.assertEqual(int(m.group(1)), len(self.m1["items"]))

    def test_every_item_has_checkboxes_and_unique_id(self):
        ids = [i["id"] for i in self.m1["items"]] + [p["id"] for p in self.m1["pinned"]]
        self.assertEqual(len(ids), len(set(ids)))
        full = [i for i in self.m1["items"] if not i["compact"]] + self.m1["pinned"]
        self.assertEqual(self.md.count("- [ ] Đúng"), len(full))
        self.assertEqual(self.md.count("- [ ] Cần sửa"), len(full))
        compact = [i for i in self.m1["items"] if i["compact"]]
        self.assertEqual(self.md.count("[ ] Đúng  [ ] Cần sửa  Ghi chú:"), len(compact))
        self.assertEqual(self.html.count("class='box'"), 2 * (len(full) + len(compact)))
        self.assertNotIn("�", self.md)

    def test_priority_section_leads_and_has_known_risks(self):
        self.assertLess(self.md.index("## Ưu tiên rà soát"), self.md.index("## Chi tiết theo tập"))
        pri = self.md[self.md.index("## Ưu tiên rà soát"): self.md.index("## Chi tiết theo tập")]
        for needle in ("39 ngày", "Dương Sàn", "ep05", "215.000"):
            self.assertIn(needle, pri)
        self.assertLess(pri.index("[P01]"), pri.index("[P02]"))

    def test_checklist_manual_part_preserved(self):
        text = (ROOT / "docs" / "review-checklist.md").read_text(encoding="utf-8")
        manual = mrp.split_block(text)[0]
        for needle in ("## Điểm yếu nguồn", "ep21: \"39 ngày\"", "## Pháp lý", "Hồ Nguyên Trừng"):
            self.assertIn(needle, manual)
        self.assertEqual(text.count(mrp.BLOCK_BEGIN), 1)

    def test_outputs_on_disk_utf8(self):
        for p in (mrp.OUT_MD, mrp.OUT_HTML):
            if p.exists():
                p.read_bytes().decode("utf-8")
        if os.environ.get("REVIEW_PACK_STRICT") == "1":
            self.assertEqual(mrp.OUT_MD.read_text(encoding="utf-8"), self.md)
            self.assertEqual(mrp.OUT_HTML.read_text(encoding="utf-8"), self.html)


if __name__ == "__main__":
    unittest.main(verbosity=2)
