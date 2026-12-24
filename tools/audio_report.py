"""Peak / RMS report of every shipped sound in assets/audio (numpy only).
WAV is read directly; MP3 narration is decoded by headless Godot (tools/godot.sh), no extra decoder needed.
Run: python tools/audio_report.py [--all] [--no-mp3]
Flags: CLIP (3+ full-scale samples in a row), SILENT (peak below -40 dBFS), LOUD / QUIET (loudest 100 ms
differs from the median of its group by more than 9 dB). Exit code 1 when a WAV clips or is silent."""
import os
import shutil
import subprocess
import sys
import tempfile
import wave
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parent.parent
AUDIO = ROOT / "assets" / "audio"
FULL = 32766 / 32768.0
SPREAD_DB = 9.0

# Prints one tab-separated line per MP3: name, peak, rms, loudest window, longest full-scale run.
DECODER = r'''extends SceneTree

func _initialize() -> void:
	var rate := int(AudioServer.get_mix_rate())
	for path: String in FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]).split("\n", false):
		var s := AudioStreamMP3.load_from_file(path)
		if s == null:
			print("MP3\t%s\tERR" % path)
			continue
		var pb := s.instantiate_playback()
		pb.start()
		var left := int(s.get_length() * rate)
		var win := rate / 10
		var peak := 0.0
		var total := 0.0
		var count := 0
		var loud := 0.0
		var run := 0
		var longest := 0
		while left > 0:
			var buf := pb.mix_audio(1.0, mini(win, left))
			if buf.is_empty():
				break
			left -= buf.size()
			var sq := 0.0
			for f: Vector2 in buf:
				var v := (f.x + f.y) * 0.5
				var a := absf(v)
				peak = maxf(peak, a)
				sq += v * v
				run = run + 1 if a >= 0.99993 else 0
				longest = maxi(longest, run)
			total += sq
			count += buf.size()
			loud = maxf(loud, sq / win)
		print("MP3\t%s\t%f\t%f\t%f\t%d" % [path, peak, sqrt(total / maxi(count, 1)), sqrt(loud), longest])
	quit(0)
'''


def db(x):
    return 20 * np.log10(max(x, 1e-6))


def measure_wav(path):
    with wave.open(str(path), "rb") as w:
        if w.getsampwidth() != 2:
            raise ValueError("%s: only 16-bit WAV is expected" % path)
        sr, ch = w.getframerate(), w.getnchannels()
        x = np.frombuffer(w.readframes(w.getnframes()), "<i2").astype(np.float64) / 32768.0
    hot = np.abs(x) >= FULL
    longest = run = 0
    if hot.any():
        for h in hot:
            run = run + 1 if h else 0
            longest = max(longest, run)
    win = sr * ch // 10
    sq = np.concatenate([[0.0], np.cumsum(x * x)])
    loud = (sq[win:] - sq[:-win]).max() / win if len(x) > win else sq[-1] / win
    return np.abs(x).max(initial=0.0), np.sqrt(sq[-1] / max(len(x), 1)), np.sqrt(loud), longest


def measure_mp3(paths):
    bash = shutil.which("bash")
    with tempfile.TemporaryDirectory() as tmp:
        script, listing = Path(tmp) / "decode.gd", Path(tmp) / "files.txt"
        script.write_text(DECODER, encoding="utf-8")
        listing.write_bytes("\n".join(p.as_posix() for p in paths).encode("utf-8"))  # no CRLF
        env = dict(os.environ, APPDATA=tmp)  # never touch the player's save
        out = subprocess.run([bash, "tools/godot.sh", "--headless", "--path", ".", "-s", script.as_posix(),
                              "--quit-after", "600", "--", listing.as_posix()],
                             cwd=ROOT, env=env, capture_output=True, text=True, encoding="utf-8",
                             errors="replace", timeout=900).stdout
    res = {}
    for ln in out.splitlines():
        f = ln.split("\t")
        if f[0] == "MP3" and len(f) == 6:
            res[Path(f[1])] = (float(f[2]), float(f[3]), float(f[4]), int(f[5]))
    return res


def group(path):
    rel = path.relative_to(AUDIO)
    if rel.parent.name:
        return rel.parent.as_posix()
    return rel.name.split("_")[0]


def main():
    wavs = sorted(AUDIO.rglob("*.wav"))
    rows = {p: measure_wav(p) for p in wavs}
    missing = []
    if "--no-mp3" not in sys.argv:
        mp3s = sorted(AUDIO.rglob("*.mp3"))
        got = measure_mp3(mp3s)
        rows.update(got)
        missing = [p for p in mp3s if p not in got]
    groups = {}
    for p, m in rows.items():
        groups.setdefault(group(p), []).append(db(m[2]))
    medians = {g: float(np.median(v)) for g, v in groups.items()}
    bad = 0
    print("%-34s %7s %7s %7s  %s" % ("file", "peak", "rms", "loud", "flags (dBFS)"))
    for p, (peak, rms, loud, run) in sorted(rows.items()):
        flags = []
        if run >= 3:
            flags.append("CLIP")
        if db(peak) < -40:
            flags.append("SILENT")
        diff = db(loud) - medians[group(p)]
        if abs(diff) > SPREAD_DB:
            flags.append("%s %+.1f" % ("LOUD" if diff > 0 else "QUIET", diff))
        if p.suffix == ".wav" and ("CLIP" in flags or "SILENT" in flags):
            bad += 1
        if flags or "--all" in sys.argv or group(p) == "sfx":
            print("%-34s %7.1f %7.1f %7.1f  %s" % (p.relative_to(AUDIO).as_posix(), db(peak), db(rms), db(loud),
                                                   " ".join(flags)))
    print()
    for g, v in sorted(groups.items()):
        print("group %-6s %4d files, loudest-100ms median %.1f, range %.1f .. %.1f" % (g, len(v), medians[g], min(v), max(v)))
    for p in missing:
        print("NOT DECODED", p.relative_to(AUDIO).as_posix())
    return 1 if bad or missing else 0


if __name__ == "__main__":
    sys.exit(main())
