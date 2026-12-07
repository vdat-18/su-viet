"""Procedural SFX + music (numpy only). Output: assets/audio/*.wav, 16-bit mono 22050 Hz.
Music uses a pentatonic (Vietnamese-flavoured) scale with plucked-string and drum timbres."""
import wave
from pathlib import Path
import numpy as np

SR = 22050
OUT = Path(__file__).resolve().parent.parent / "assets" / "audio"
OUT.mkdir(parents=True, exist_ok=True)
rng = np.random.default_rng(7)


def save(name, x, peak=0.8):
    x = np.asarray(x, dtype=np.float64)
    m = np.max(np.abs(x)) or 1.0
    x = x / m * peak
    with wave.open(str(OUT / name), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())


def t(d): return np.arange(int(SR * d)) / SR
def env(n, a=0.005, d=0.1, s=0.0, r=0.05):
    e = np.ones(n)
    na, nd = int(SR * a), int(SR * d)
    e[:na] = np.linspace(0, 1, na) if na else 1
    e[na:na + nd] = np.linspace(1, s, nd)[: max(0, min(nd, n - na))] if nd else 1
    e[na + nd:] = s
    nr = int(SR * r)
    if nr and nr < n: e[-nr:] *= np.linspace(1, 0, nr)
    return e
def decay(n, k): return np.exp(-np.arange(n) / SR * k)
def noise(d): return rng.uniform(-1, 1, int(SR * d))
def lowpass(x, c):
    y = np.zeros_like(x); a = c
    for i in range(1, len(x)): y[i] = y[i - 1] + a * (x[i] - y[i - 1])
    return y
def sweep(f0, f1, d):
    tt = t(d); f = np.linspace(f0, f1, len(tt))
    return np.sin(2 * np.pi * np.cumsum(f) / SR)
def pluck(freq, d, bright=0.6):
    n = int(SR * d); tt = np.arange(n) / SR
    x = sum((1 / (k ** (1 + bright))) * np.sin(2 * np.pi * freq * k * tt) * np.exp(-tt * (3 + k * 2.5)) for k in range(1, 7))
    return x
def drum(f=90, d=0.35):
    n = int(SR * d); tt = np.arange(n) / SR
    return np.sin(2 * np.pi * (f + 90 * np.exp(-tt * 25)) * tt) * np.exp(-tt * 9) + 0.25 * lowpass(noise(d), 0.2) * np.exp(-tt * 30)


# ---------- SFX ----------
save("sfx_click.wav", np.sin(2 * np.pi * 900 * t(0.06)) * decay(int(SR * .06), 60))
save("sfx_horn.wav", (sweep(160, 200, 0.9) + 0.5 * sweep(320, 400, 0.9) + 0.25 * np.sin(2 * np.pi * 480 * t(0.9))) * env(int(SR * .9), .1, .2, .8, .3))
save("sfx_dash.wav", lowpass(noise(0.22), 0.35) * env(int(SR * .22), .01, .2, 0, .02))
save("sfx_shoot.wav", (sweep(900, 300, 0.12) * decay(int(SR * .12), 25) + .2 * noise(0.12) * decay(int(SR * .12), 40)))
save("sfx_swing.wav", lowpass(noise(0.16), 0.5) * np.sin(np.linspace(0, np.pi, int(SR * .16))))
save("sfx_stake.wav", (drum(110, .25) + .6 * lowpass(noise(.25), .1) * decay(int(SR * .25), 18)))
save("sfx_hit.wav", (sweep(260, 90, .12) * decay(int(SR * .12), 30) + .5 * noise(.12) * decay(int(SR * .12), 50)))
save("sfx_hurt.wav", (sweep(300, 120, .3) * decay(int(SR * .3), 8) + .3 * noise(.3) * decay(int(SR * .3), 20)))
save("sfx_boom.wav", (drum(55, .9) + lowpass(noise(.9), .08) * decay(int(SR * .9), 5)))
save("sfx_splash.wav", lowpass(noise(.5), .25) * env(int(SR * .5), .02, .45, 0, .02))
save("sfx_crack.wav", (noise(.18) * decay(int(SR * .18), 35) + .5 * sweep(500, 120, .18) * decay(int(SR * .18), 20)))
def arp(notes, step=.09, d=.25):
    out = np.zeros(int(SR * (step * len(notes) + d)))
    for i, f in enumerate(notes):
        p = pluck(f, d); s = int(SR * step * i); out[s:s + len(p)] += p
    return out
save("sfx_upgrade.wav", arp([523, 659, 784, 1047], .08, .35))
save("sfx_good.wav", arp([659, 880], .08, .3))
save("sfx_bad.wav", arp([330, 247], .12, .35))
save("sfx_win.wav", arp([392, 523, 659, 784, 1047, 784, 1047], .11, .6))
save("sfx_lose.wav", arp([392, 330, 262, 196], .22, .8))

# ---------- Music ----------
# pentatonic (do re mi sol la) around D
BASE = 146.83
def note(deg, octv=0):
    scale = [0, 2, 4, 7, 9]
    return BASE * 2 ** ((scale[deg % 5] + 12 * (deg // 5 + octv)) / 12)

def music(name, bpm, bars, melody, bass_pat, drum_pat, drone=True, density=1.0):
    beat = 60 / bpm; total = bars * 4 * beat
    out = np.zeros(int(SR * total) + SR)
    # drone
    if drone:
        tt = np.arange(len(out)) / SR
        out += 0.10 * np.sin(2 * np.pi * BASE / 2 * tt) + 0.05 * np.sin(2 * np.pi * BASE * 0.75 * tt)
    for i, deg in enumerate(melody):
        if deg is None: continue
        p = pluck(note(deg, 1), beat * 1.6)
        s = int(SR * i * beat * 0.5)
        if s >= len(out): continue
        e = min(len(out), s + len(p)); out[s:e] += 0.5 * p[: e - s]
    for i, deg in enumerate(bass_pat):
        if deg is None: continue
        p = pluck(note(deg, -1), beat * 2.0, 0.2)
        s = int(SR * i * beat)
        if s >= len(out): continue
        e = min(len(out), s + len(p)); out[s:e] += 0.55 * p[: e - s]
    for i, v in enumerate(drum_pat):
        if not v: continue
        p = drum(80 if v == 1 else 140, 0.3) * (0.7 if v == 1 else 0.35)
        s = int(SR * i * beat * 0.5)
        if s >= len(out): continue
        e = min(len(out), s + len(p)); out[s:e] += p[: e - s]
    out = out[: int(SR * total)]
    # soft fade the seam so the loop is clean
    n = int(SR * 0.02); out[:n] *= np.linspace(0, 1, n); out[-n:] *= np.linspace(1, 0, n)
    save("music_%s.wav" % name, out, 0.6)

N = None
music("menu", 70, 8,
      [4, N, 3, N, 2, N, 0, N, 3, N, 2, N, 0, N, N, N] * 4 + [2, N, 3, N, 4, N, 7, N, 4, N, 3, N, 2, N, N, N] * 4,
      [0, N, 0, N, 3, N, 2, N] * 4, [0] * 64, True)
music("story", 60, 8,
      [0, N, N, N, 2, N, N, N, 3, N, 2, N, 0, N, N, N] * 4 + [3, N, N, N, 4, N, N, N, 3, N, 2, N, 0, N, N, N] * 4,
      [0, N, N, N, 2, N, N, N] * 4, [0] * 64, True)
music("battle", 128, 8,
      [4, 3, 4, 7, 4, 3, 2, 0, 2, 3, 4, 3, 2, 0, 2, N] * 8,
      [0, 0, 2, 3] * 8,
      [1, 0, 2, 0, 1, 1, 2, 0] * 8, True)
print("audio done:", sorted(p.name for p in OUT.glob("*.wav")))
