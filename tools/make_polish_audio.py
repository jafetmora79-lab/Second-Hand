"""The quiet shop sounds (clue noted, a doubtful clue, concentrating, pencil, finishing clink) and a small bank of nonverbal syllables
for each caller, all synthesised here: nothing recorded, nobody imitated. python tools/make_polish_audio.py (from the project folder).
A syllable is a voice's buzz (harmonics falling away) through three resonances (a vowel), with some breath, shaped by an envelope."""
import wave, os
import numpy as np

RATE = 22050
OUT = "assets/audio/sfx/"

def save(name, x, peak):
    x = x / max(1e-9, np.max(np.abs(x))) * peak
    fade = int(RATE * 0.004)
    x[:fade] *= np.linspace(0, 1, fade)
    x[-fade:] *= np.linspace(1, 0, fade)
    with wave.open(OUT + name + ".wav", "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE)
        w.writeframes((x * 32767).astype("<i2").tobytes())

def t(sec):
    return np.arange(int(RATE * sec)) / RATE

def lowpass(x, cut):
    a = np.exp(-2 * np.pi * cut / RATE)
    y = np.empty_like(x); s = 0.0
    for i, v in enumerate(x):
        s = (1 - a) * v + a * s
        y[i] = s
    return y

def resonate(x, freq, width):
    r = np.exp(-np.pi * width / RATE)
    b1, b2 = 2 * r * np.cos(2 * np.pi * freq / RATE), -r * r
    y = np.empty_like(x); y1 = y2 = 0.0
    g = 1 - r
    for i, v in enumerate(x):
        s = g * v + b1 * y1 + b2 * y2
        y[i] = s; y2 = y1; y1 = s
    return y

def tone(freqs, sec, decay, attack=0.015):
    x = t(sec)
    y = sum(a * np.sin(2 * np.pi * f * x) for f, a in freqs)
    return y * np.minimum(1, x / attack) * np.exp(-x / decay)

rng = np.random.default_rng(1956)

# ---- the shop's sounds -------------------------------------------------------------------------------------------------------------
a = tone([(392, 1.0), (587.3, 0.35), (784, 0.08)], 0.55, 0.16)
b = np.concatenate([np.zeros(int(RATE * 0.07)), tone([(523.3, 0.55), (784, 0.12)], 0.48, 0.15)])
save("clue", lowpass(a[:len(b)] + b[:len(a)], 2400), 0.34)
a = tone([(311.1, 1.0), (370, 0.45), (622, 0.08)], 0.7, 0.22, 0.03)
save("clue_low", lowpass(a, 1700), 0.32)
x = t(1.1)
swell = np.sin(np.pi * np.minimum(1, x / 1.1)) ** 1.5
save("concentrate", lowpass((np.sin(2*np.pi*110*x) + 0.5*np.sin(2*np.pi*165.2*x) + 0.2*np.sin(2*np.pi*220.5*x)) * swell, 700), 0.28)
# pencil: three short scratches of filtered noise
parts = []
for dur, gap in ((0.07, 0.03), (0.05, 0.025), (0.09, 0.0)):
    n = rng.standard_normal(int(RATE * dur))
    n = n - lowpass(n, 1500)
    env = np.sin(np.pi * np.linspace(0, 1, len(n))) * (0.7 + 0.3 * np.sin(np.linspace(0, 60, len(n))))
    parts += [lowpass(n * env, 4200), np.zeros(int(RATE * gap))]
save("pencil", np.concatenate(parts), 0.16)
save("clink", lowpass(tone([(1244, 1.0), (1865, 0.4), (2489, 0.15)], 0.32, 0.06, 0.002) +
     np.concatenate([rng.standard_normal(200) * np.linspace(1, 0, 200) * 0.5, np.zeros(len(t(0.32)) - 200)]), 3200), 0.28)

# ---- voices --------------------------------------------------------------------------------------------------------------------------
VOWELS = {"a": (730, 1090, 2440), "e": (530, 1840, 2480), "i": (390, 1990, 2550), "o": (570, 840, 2410), "u": (440, 1020, 2240), "er": (490, 1350, 1690)}
#            pitch Hz, formant scale, syllable s, breath, harmonic fall, wobble, nasal, top Hz
VOICES = {
    "trapper":      (88,  0.90, 0.20, 0.16, 1.15, 0.045, 0.0, 2200),   # deep, gravelly, slow
    "collector":    (196, 1.12, 0.17, 0.05, 1.45, 0.006, 0.0, 3600),   # clear, refined
    "widow":        (178, 1.08, 0.19, 0.14, 1.60, 0.012, 0.0, 2800),   # mature, warm, soft
    "kid":          (262, 1.28, 0.11, 0.07, 1.35, 0.010, 0.0, 3800),   # youthful, quick
    "drifter":      (102, 0.95, 0.12, 0.12, 1.60, 0.020, 0.0, 1400),   # low, muffled
    "collector_b":  (132, 1.04, 0.16, 0.05, 1.30, 0.008, 0.55, 3000),  # nasal, educated
    "decorator":    (214, 1.14, 0.14, 0.08, 1.30, 0.012, 0.0, 3600),   # bright, friendly
    "sheriff":      (96,  0.93, 0.18, 0.05, 1.30, 0.008, 0.0, 2300),   # deep, composed
    "mercer":       (118, 1.00, 0.19, 0.07, 1.50, 0.004, 0.0, 2700),   # smooth
    "hiker":        (134, 1.02, 0.15, 0.24, 1.40, 0.012, 0.0, 3000),   # relaxed, breathy
    "peddler":      (150, 1.00, 0.13, 0.05, 1.10, 0.022, 0.35, 3300),  # lively, resonant
    "craftswoman":  (170, 1.06, 0.14, 0.04, 1.25, 0.006, 0.0, 3100),   # firm, clear
    "oldwoman":     (200, 1.10, 0.21, 0.20, 1.55, 0.050, 0.0, 2600),   # soft, trembling
    "youngman":     (150, 1.07, 0.12, 0.11, 1.15, 0.025, 0.0, 3200),   # youthful, rough
    "robber":       (80,  0.88, 0.11, 0.22, 1.35, 0.030, 0.0, 1100),   # low, muffled, abrupt
}
SYLLABLES = ["a", "e", "o", "u", "er", "i"]

for npc, (f0, scale, dur, breath, fall, wobble, nasal, top) in VOICES.items():
    for n, vowel in enumerate(SYLLABLES):
        d = dur * rng.uniform(0.85, 1.15)
        x = t(d)
        glide = rng.uniform(-0.10, 0.10)
        f = f0 * rng.uniform(0.93, 1.09) * (1 + glide * x / d) * (1 + wobble * np.sin(2*np.pi*6.5*x + n) + wobble * 0.5 * lowpass(rng.standard_normal(len(x)), 30))
        phase = 2 * np.pi * np.cumsum(f) / RATE
        buzz = sum(np.sin(k * phase) / k ** fall for k in range(1, 22) if k * f0 < RATE * 0.42)
        air = rng.standard_normal(len(x)); air = air - lowpass(air, 900)
        src = buzz + breath * 1.6 * air
        out = sum(g * resonate(src, fr * scale, w) for g, fr, w in zip((1.0, 0.55, 0.2), VOWELS[vowel], (90, 120, 180)))
        if nasal:
            out = out + nasal * resonate(src, 1150 * scale, 90) - nasal * 0.3 * lowpass(out, 500)
        out = lowpass(lowpass(out, top), top)
        env = np.minimum(1, x / 0.018) * np.minimum(1, (d - x) / (d * 0.45)) ** 1.2
        if npc in ("trapper", "youngman"):
            env = env * (1 - 0.25 * (np.sin(2*np.pi*34*x) > 0.4))       # a rasp
        save("voice_%s_%d" % (npc, n), out * env, 0.30)
print("made", len(VOICES) * len(SYLLABLES), "syllables and 5 sounds")
