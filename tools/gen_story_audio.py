"""Story-scene ambience loops and era music cues, synthesized with numpy only.
Output: assets/audio/amb_*.wav (11025 Hz loops) and cue_*.wav (22050 Hz one-shots), 16-bit mono."""
import wave
from pathlib import Path

import numpy as np

OUT = Path(__file__).resolve().parent.parent / "assets" / "audio"
rng = np.random.default_rng(938)
LOW, HI = 11025, 22050


def save(name, x, sr, peak):
    x = x / (np.max(np.abs(x)) or 1.0) * peak
    with wave.open(str(OUT / name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(sr)
        w.writeframes((x * 32767).astype("<i2").tobytes())


def band(n, sr, lo, hi, tilt=0.0):
    """Noise limited to lo..hi Hz. FFT based, so it is periodic and loops without a seam."""
    f = np.fft.rfftfreq(n, 1 / sr)
    mask = (1 / (1 + (lo / np.maximum(f, 1)) ** 4)) * (1 / (1 + (f / hi) ** 4))
    mask *= (np.maximum(f, 20) / 200.0) ** -tilt
    x = np.fft.irfft(np.fft.rfft(rng.standard_normal(n)) * mask, n)
    return x / np.max(np.abs(x))


def add(buf, x, at):
    """Mix x into buf at sample 'at', wrapping round the end (keeps loops seamless)."""
    idx = (np.arange(len(x)) + at) % len(buf)
    np.add.at(buf, idx, x)


def swell(n, cycles, depth, phase=0.0):
    return 1 - depth + depth * (0.5 + 0.5 * np.sin(2 * np.pi * cycles * np.arange(n) / n + phase))


# ---------- ambience loops (8 s) ----------
SECONDS = 8
N = LOW * SECONDS


def chirp(f0, f1, d):
    n = int(LOW * d)
    f = np.linspace(f0, f1, n)
    return np.sin(2 * np.pi * np.cumsum(f) / LOW) * np.sin(np.linspace(0, np.pi, n)) ** 2


# village / forest: rustling breeze and a few birds
x = band(N, LOW, 200, 1800, 0.5) * swell(N, 3, 0.7) * 0.5
for start in (1.1, 4.3, 6.4):
    for k in range(int(rng.integers(2, 5))):
        add(x, chirp(2600, 3500 + 200 * rng.random(), 0.09) * 0.22, int(LOW * (start + 0.14 * k)))
save("amb_leaves.wav", x, LOW, 0.45)

# river / swamp: slow lapping water and wind
x = band(N, LOW, 100, 700, 0.6) * swell(N, 2, 0.5) * 0.7 + band(N, LOW, 300, 1500, 0.3) * swell(N, 5, 0.9, 1.0) ** 3 * 0.45
for _ in range(14):
    f = 350 + 300 * rng.random()
    add(x, chirp(f, f * 1.7, 0.07) * 0.12, int(rng.integers(N)))
save("amb_mist.wav", x, LOW, 0.45)

# fire: low roar and crackles
x = band(N, LOW, 50, 400, 0.8) * swell(N, 7, 0.3) * 0.55
for _ in range(130):
    n = int(LOW * (0.004 + 0.012 * rng.random()))
    add(x, rng.standard_normal(n) * np.exp(-np.linspace(0, 6, n)) * rng.random() ** 2 * 0.6, int(rng.integers(N)))
save("amb_embers.wav", x, LOW, 0.45)

# rain
x = band(N, LOW, 600, 4500, 0.2) * swell(N, 2, 0.25) * 0.6
for _ in range(260):
    n = int(LOW * 0.012)
    add(x, chirp(1800 + 1500 * rng.random(), 900, 0.012)[:n] * rng.random() * 0.25, int(rng.integers(N)))
save("amb_rain.wav", x, LOW, 0.4)


# ---------- era cues ----------
def tt(d):
    return np.arange(int(HI * d)) / HI


def bronze(f, d=2.2):
    """Bronze drum: inharmonic partials over a soft mallet thump."""
    t = tt(d)
    x = sum(a * np.sin(2 * np.pi * f * r * t) * np.exp(-t * k)
            for r, a, k in ((1, 1, 1.8), (1.48, 0.55, 2.6), (2.09, 0.4, 3.2), (2.76, 0.25, 4.5), (3.9, 0.12, 6)))
    return x * np.minimum(t / 0.004, 1)


def skin(f, d=0.7):
    """War drum: deep hide drum with a pitch drop and a slap."""
    t = tt(d)
    body = np.sin(2 * np.pi * np.cumsum(f * (1 + 0.8 * np.exp(-t * 30))) / HI) * np.exp(-t * 7)
    return body + 0.3 * band(len(t), HI, 200, 2000) * np.exp(-t * 45)


def flute(f, d):
    """Bamboo flute (sao): breathy sine with delayed vibrato."""
    t = tt(d)
    vib = 0.006 * np.sin(2 * np.pi * 5.2 * t) * np.clip((t - 0.2) / 0.3, 0, 1)
    ph = 2 * np.pi * np.cumsum(f * (1 + vib)) / HI
    x = np.sin(ph) + 0.22 * np.sin(2 * ph) + 0.07 * np.sin(3 * ph) + 0.05 * band(len(t), HI, f, f * 3)
    return x * np.minimum(t / 0.08, 1) * np.minimum((d - t) / 0.18, 1)


def pluck(f, d=1.4):
    t = tt(d)
    return sum(np.sin(2 * np.pi * f * k * t) * np.exp(-t * (2 + 2 * k)) / k ** 1.5 for k in range(1, 7)) * np.minimum(t / 0.003, 1)


def line(length, events):
    out = np.zeros(int(HI * length))
    for at, x in events:
        s = int(HI * at)
        e = min(len(out), s + len(x))
        out[s:e] += x[: e - s]
    out[-int(HI * 0.1):] *= np.linspace(1, 0, int(HI * 0.1))
    return out


D4, E4, G4, A4, B4, D5 = 293.66, 329.63, 392.0, 440.0, 493.88, 587.33
save("cue_drum.wav", line(3.4, [(0.0, bronze(130)), (0.7, bronze(130) * 0.6), (1.2, bronze(174) * 0.8)]), HI, 0.7)
save("cue_flute.wav", line(3.6, [(0.0, flute(A4, 0.55)), (0.5, flute(B4, 0.3)), (0.78, flute(D5, 0.9)),
                                 (1.65, flute(B4, 0.4)), (2.0, flute(A4, 1.5))]), HI, 0.5)
beats = [(0.0, 1.0), (0.45, 0.7), (0.9, 1.0), (1.12, 0.6), (1.35, 0.8), (1.8, 1.2)]
save("cue_war.wav", line(2.7, [(at, skin(72) * v) for at, v in beats]), HI, 0.75)
save("cue_modern.wav", line(3.2, [(i * 0.28, pluck(f)) for i, f in enumerate((D4, G4, A4, B4, D5))]
                            + [(1.55, pluck(G4, 1.6) * 0.8)]), HI, 0.55)

for p in sorted(OUT.glob("amb_*.wav")) + sorted(OUT.glob("cue_*.wav")):
    print(p.name, p.stat().st_size)
