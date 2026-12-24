"""Combat feedback SFX (numpy only), same format as gen_audio.py; kept apart so existing files are not rewritten.
Output: assets/audio/sfx_<id>.wav, 16-bit mono 22050 Hz. Run: python tools/gen_sfx_combat.py"""
import wave
from pathlib import Path
import numpy as np

SR = 22050
OUT = Path(__file__).resolve().parent.parent / "assets" / "audio"
rng = np.random.default_rng(11)


def t(d): return np.arange(int(SR * d)) / SR
def noise(d): return rng.uniform(-1, 1, len(t(d)))
def decay(d, k): return np.exp(-t(d) * k)
def swell(d): return np.sin(np.linspace(0, np.pi, len(t(d))))
def sweep(f0, f1, d): return np.sin(2 * np.pi * np.cumsum(np.linspace(f0, f1, len(t(d)))) / SR)
def tone(f, d): return np.sin(2 * np.pi * f * t(d))


def lowpass(x, c):
    y = np.zeros_like(x)
    for i in range(1, len(x)):
        y[i] = y[i - 1] + c * (x[i] - y[i - 1])
    return y


def mix(d, *parts):
    """parts: (start seconds, samples)"""
    out = np.zeros(len(t(d)))
    for at, x in parts:
        s = int(SR * at)
        e = min(len(out), s + len(x))
        out[s:e] += x[: e - s]
    return out


def bell(f, d, k=9.0): return (tone(f, d) + 0.35 * tone(f * 2.76, d)) * decay(d, k)


def drum(f, d):
    tt = t(d)
    return np.sin(2 * np.pi * (f + 90 * np.exp(-tt * 25)) * tt) * np.exp(-tt * 9)


def save(name, x, peak=0.8):
    fade = int(SR * 0.004)  # no click at either end
    x = np.array(x, dtype=np.float64)
    x[:fade] *= np.linspace(0, 1, fade)
    x[-fade:] *= np.linspace(1, 0, fade)
    x = x / (np.max(np.abs(x)) or 1.0) * peak
    with wave.open(str(OUT / ("sfx_%s.wav" % name)), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())


# heavy blow with a short metal ring
save("finisher", mix(0.4, (0, drum(70, 0.4)), (0, 0.5 * noise(0.08) * decay(0.08, 45)), (0.02, 0.3 * bell(740, 0.3, 12))))
# two rising chimes
save("special_ready", mix(0.5, (0, bell(784, 0.3)), (0.12, bell(1175, 0.38))), 0.7)
# many thin whistles falling one after another
save("arrow_rain", mix(0.6, *[(i * 0.045, (sweep(2200 - i * 90, 700, 0.18) * 0.5 + noise(0.18) * 0.3) * swell(0.18)) for i in range(9)]), 0.7)
# rising rush, then the point lands
save("spear_charge", mix(0.45, (0, lowpass(noise(0.3), 0.3) * np.linspace(0, 1, len(t(0.3))) * 2.0), (0, 0.4 * sweep(140, 520, 0.3) * swell(0.3)), (0.27, drum(120, 0.18))))
# wide low whoosh through water
save("oar_sweep", mix(0.55, (0, lowpass(noise(0.5), 0.12) * swell(0.5) * 3.0), (0.05, 0.4 * sweep(220, 90, 0.4) * swell(0.4)), (0.25, 0.5 * lowpass(noise(0.3), 0.5) * decay(0.3, 12))))
# bright glint
save("perfect_dodge", mix(0.35, (0, bell(1568, 0.2, 16)), (0.05, bell(2093, 0.28, 14)), (0, 0.15 * sweep(600, 2400, 0.12) * swell(0.12))), 0.6)
# two short low-mid pulses: "watch out"
save("windup", mix(0.26, *[(at, (tone(330, 0.09) + 0.4 * tone(660, 0.09)) * swell(0.09)) for at in (0.0, 0.14)]), 0.6)
# war drum roll into a low gong
save("boss_phase", mix(1.2, (0, drum(80, 0.25)), (0.16, drum(80, 0.25)), (0.32, drum(60, 0.5)),
     (0.32, 0.6 * (tone(98, 0.88) + 0.6 * tone(147.5, 0.88) + 0.3 * tone(233, 0.88)) * decay(0.88, 3.5))), 0.85)
# pentatonic fanfare
save("mastery", mix(0.95, *[(i * 0.1, bell(f, 0.55 if i == 4 else 0.3, 6)) for i, f in enumerate([523, 587, 784, 880, 1047])]), 0.7)
print("combat sfx done")
