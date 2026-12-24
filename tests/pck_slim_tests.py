#!/usr/bin/env python3
"""Tests of the .pck rewriting in tools/size_report.py. Usage: python tests/pck_slim_tests.py"""
import hashlib
import json
import struct
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "tools"))
import size_report  # noqa: E402

failed = 0


def check(ok, what):
    global failed
    if not ok:
        failed += 1
        print("FAIL " + what)


doc = '{\n  "vi": "Sử  Việt \\"a b\\" \\\\",\n  "n": [1.0, 2e3, true, null]\n}\n'.encode("utf-8")
small = size_report.minify_json(doc)
check(json.loads(small) == json.loads(doc) and len(small) < len(doc), "minify keeps the values")
check("Sử  Việt".encode("utf-8") in small and b"2e3" in small, "strings and numbers untouched")

with tempfile.TemporaryDirectory() as d:
    pck = Path(d) / "index.pck"
    header = bytearray(112)
    header[:4] = b"GDPC"
    struct.pack_into("<5I", header, 4, 3, 4, 7, 2, 2)
    struct.pack_into("<Q", header, 24, 112)
    files = [[b"src/a.json\0\0", doc, 0], [b"b.bin\0\0\0", b"  \n keep \n  ", 0]]
    size_report.write_pck(pck, bytes(header), 3, files)
    size = pck.stat().st_size
    (Path(d) / "index.html").write_text('{"fileSizes":{"index.pck":%d}}' % size)
    size_report.slim(d)
    got = size_report.read_pck(pck)[2]
    check(got[0][1] == small and got[1][1] == files[1][1], "only .json changes")
    check(hashlib.md5(got[0][1]).digest() in pck.read_bytes(), "md5 updated")
    check(str(pck.stat().st_size) in (Path(d) / "index.html").read_text(), "page size updated")

print("%d failed" % failed)
sys.exit(1 if failed else 0)
