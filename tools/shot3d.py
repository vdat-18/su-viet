"""Helpers of tools/shot3d.sh.
  pack  <base.pck> <out.pck> <tree>   copy of the pack with the scripts, shaders and data files of <tree> as plain text
  serve <web folder> <run folder> <port>   the web build, with index.pck from the run folder; writes the port it got there"""
import functools
import http.server
import os
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import size_report  # noqa: E402


def pack(base, out, tree):
    header, version, files = size_report.read_pck(base)
    fresh = {}
    for p in (Path(tree) / "src").rglob("*"):
        if p.suffix in (".gd", ".gdshader", ".json") and p.is_file():
            fresh["src/" + p.relative_to(Path(tree) / "src").as_posix()] = p.read_bytes()
    keep, prefix = [], ""
    for f in files:
        name = f[0].rstrip(b"\0").decode("utf-8")
        if name.startswith("res://"):
            prefix = "res://"
        bare = name.replace("res://", "", 1)
        if bare.startswith("src/") and (bare.endswith((".gd.remap", ".gdc")) or bare in fresh):
            continue  # the compiled script and the note that points at it
        if ".gdshader" in bare and bare.startswith("src/"):
            continue
        keep.append(f)
    for name, blob in sorted(fresh.items()):
        raw = (prefix + name).encode("utf-8")
        keep.append([raw + bytes(-len(raw) % 4), blob, 0])
    size_report.write_pck(out, header, version, keep)
    print("pack: %d of %d files are this tree's own, %.1f MB" % (len(fresh), len(keep), os.path.getsize(out) / 1e6))


class Handler(http.server.SimpleHTTPRequestHandler):
    run = ""

    def translate_path(self, path):
        if path.split("?")[0] == "/index.pck":
            return str(Path(self.run) / "index.pck")
        return super().translate_path(path)

    def end_headers(self):
        self.send_header("Cache-Control", "no-store")
        super().end_headers()

    def log_message(self, *args):
        pass


def serve(web, run, port):
    Handler.run = run
    srv = http.server.ThreadingHTTPServer(("127.0.0.1", int(port)), functools.partial(Handler, directory=web))
    Path(run, "port").write_text(str(srv.server_address[1]))
    srv.serve_forever()


if __name__ == "__main__":
    {"pack": pack, "serve": serve}[sys.argv[1]](*sys.argv[2:])
