"""Makes the shop's sounds and music (assets/audio/sfx/*.wav, assets/audio/music/*.wav), all synthesised here so they are ours.
(The wind-up pieces' sounds come from tools/make_sounds.py.)

Sounds
  buzzer        the porch intercom when someone rings: a coarse electric buzz through a small speaker
  door_unlock   the electric strike letting go when you buzz them in: a short hum and a clack
  door_open     the shop door swinging in: the latch, then a dry creak of the hinges
  door_close    the door swinging shut: a soft thump and the latch catching
  bell          the brass bell on its spring over the door: struck a few times by its clapper as the door moves it
  voice_00..15  syllables of nonsense speech (formant vowels with a consonant in front); the game plays them as words are typed,
                pitched for each person
  click         a paper button
  page          a page turned (the ledger, the notes)
  till          the cash register: keys, the bell, the drawer
  found         the loupe finds something good: two soft celesta notes
  found_bad     ...or a flaw: two muted low notes, falling
  chain         the banker's lamp: the bead chain and the switch
  room          the shop's room tone, a loop: the stove ticking and crackling, the wind outside
Bench tools (made by `python tools/make_audio.py tools`, from their own dice, so the rest never changes when these do)
  tool_pick     a tool lifted off the leather roll: a soft wooden knock and a little slide
  tool_down     ...and laid back down on it
  tool_brush    the soft brush's bristles swept over a surface: a short airy swish
  tool_cloth    the polishing cloth rubbed on: a soft, low, papery hush
  tool_rust     the wire brush scrubbing: a bright, gritty scratch
  tool_screw    the precision screwdriver turning in a slot: a small metal tick
  tool_tweeze   the tweezers' tips meeting: a tiny steel tink
  tool_oil      the oiler's drop: a small wet tap
  mech_tick     a watch movement's tick
  mech_creak    a seized hinge being worked
  mech_pop      a watch back snapping open or shut
  mech_ratchet  winding against a click
  mech_match    a match struck for a lamp, flaring
  mech_crackle  a telephone's broken line
  mech_tone     ...and a clear one
  mech_shutter  a camera's leaf shutter
Music (originals)
  title         "Pinecrest, Winter 1956": a slow waltz in D minor on celesta and piano, strings under it (loops)
  shop          "Open Today": an easy folk tune in G for the shop day, clarinet and piano, pizzicato bass, brushes (loops)
  closing       "Closing Time": a short piano piece for the end of the day
  ending_good   "A Place in Town": the winter's warm ending
  ending_bad    "The Last Customer": the hard one, and the bell over the door one last time
Run:  python tools/make_audio.py   (needs numpy and scipy)
"""
import os, wave
import numpy as np
from scipy.signal import lfilter, butter

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SFX = os.path.join(ROOT, "assets", "audio", "sfx")
MUS = os.path.join(ROOT, "assets", "audio", "music")
SR = 22050
rng = np.random.default_rng(1956)


def save(folder, name, x, peak=0.85):
    x = np.asarray(x, dtype=np.float64)
    x = x / max(1e-9, np.max(np.abs(x))) * peak
    os.makedirs(folder, exist_ok=True)
    with wave.open(os.path.join(folder, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype(np.int16).tobytes())
    print("%-14s %.2fs" % (name, len(x) / SR))


def T(dur):
    return np.arange(int(dur * SR)) / SR


def midi(n):
    return 440.0 * 2 ** ((n - 69) / 12)


def noise(dur):
    return rng.uniform(-1, 1, int(dur * SR))


def bp(x, lo, hi, order=2):
    b, a = butter(order, [lo / (SR / 2), min(hi, SR / 2 - 100) / (SR / 2)], btype="band")
    return lfilter(b, a, x)


def lp(x, f, order=2):
    b, a = butter(order, f / (SR / 2))
    return lfilter(b, a, x)


def hp(x, f, order=2):
    b, a = butter(order, f / (SR / 2), btype="high")
    return lfilter(b, a, x)


def env(n, attack, release):
    e = np.ones(n)
    a, r = int(attack * SR), int(release * SR)
    if a > 0:
        e[:a] = np.linspace(0, 1, a)
    if r > 0:
        e[-r:] *= np.linspace(1, 0, r)
    return e


def place(buf, x, t):
    i = int(t * SR)
    if i >= len(buf):
        return
    n = min(len(x), len(buf) - i)
    buf[i:i + n] += x[:n]


def reverb(x, wet=0.25, size=1.0):
    """A small Schroeder room: four combs in parallel, two allpasses after them."""
    out = np.zeros_like(x)
    for d, g in ((1116, 0.84), (1188, 0.83), (1277, 0.82), (1356, 0.81)):
        d = int(d * size * SR / 44100)
        a = np.zeros(d + 1)
        a[0], a[d] = 1, -g
        out += lfilter([1], a, x)
    out /= 4
    for d, g in ((556, 0.5), (225, 0.5)):
        d = int(d * SR / 44100)
        b = np.zeros(d + 1)
        a = np.zeros(d + 1)
        b[0], b[d] = -g, 1
        a[0], a[d] = 1, -g
        out = lfilter(b, a, out)
    out = lp(out, 5000)
    return x * (1 - wet) + out * wet * 1.6


# ---- instruments -------------------------------------------------------------------------------------------------------------------

def piano(n, dur, vel=0.7):
    f = midi(n)
    tail = 1.2
    t = T(dur + tail)
    x = np.zeros_like(t)
    bright = 0.6 + vel * 0.6
    for k in range(1, 12):
        fk = f * k * np.sqrt(1 + 0.0004 * k * k)
        if fk > SR / 2 - 500:
            break
        amp = (1.0 / k ** (2.2 - bright)) * (1.0 if k == 1 else 0.8)
        dec = (0.7 + 0.45 * k) * (f / 261.6) ** 0.45
        for det in (-0.0006, 0.0006):                         ## two strings a hair apart: the slow beat of a real piano
            x += amp * 0.5 * np.sin(2 * np.pi * fk * (1 + det) * t) * np.exp(-t * dec)
    x += lp(noise(dur + tail), 2500) * np.exp(-t * 60) * 0.15 * vel  ## the hammer
    off = np.ones_like(t)
    i = int(dur * SR)
    off[i:] = np.exp(-(t[i:] - dur) * 7)                       ## the damper comes down
    x *= off * np.minimum(1, t / 0.003)
    return x * vel


def celesta(n, dur, vel=0.7):
    f = midi(n)
    t = T(dur + 1.5)
    x = np.zeros_like(t)
    for mult, amp, d in ((1.0, 1.0, 1.4), (2.0, 0.08, 3.0), (3.0, 0.18, 4.5), (4.2, 0.06, 8.0)):
        x += amp * np.sin(2 * np.pi * f * mult * t) * np.exp(-t * d)
    return x * np.minimum(1, t / 0.002) * vel * 0.8


def clarinet(n, dur, vel=0.6):
    f = midi(n)
    t = T(dur + 0.15)
    vib = 1 + 0.004 * np.sin(2 * np.pi * 5.2 * t) * np.minimum(1, t / 0.5)
    ph = 2 * np.pi * f * np.cumsum(vib) / SR
    x = np.zeros_like(t)
    for k, amp in ((1, 1.0), (3, 0.45), (5, 0.22), (7, 0.1), (9, 0.05), (2, 0.07), (4, 0.04)):
        x += amp * np.sin(k * ph)
    x += lp(noise(dur + 0.15), 3000) * 0.025                    ## breath
    e = env(len(t), 0.06, 0.18)
    return lp(x, 3200) * e * vel * 0.55


def strings(notes, dur, vel=0.35):
    t = T(dur + 0.6)
    x = np.zeros_like(t)
    for n in notes:
        f = midi(n)
        for det in (-0.003, 0.0, 0.0035):
            vib = 1 + 0.0025 * np.sin(2 * np.pi * (4.6 + det * 100) * t + det * 900)
            ph = 2 * np.pi * f * (1 + det) * np.cumsum(vib) / SR
            for k in range(1, 9):
                if f * k > SR / 2 - 500:
                    break
                x += np.sin(k * ph) / k * 0.33
    e = env(len(t), 0.45, 0.6)
    return lp(x, 1600) * e * vel / max(1, len(notes))


def pizz(n, dur, vel=0.8):
    f = midi(n)
    t = T(dur + 0.6)
    x = np.sin(2 * np.pi * f * t) + 0.45 * np.sin(4 * np.pi * f * t) * np.exp(-t * 4) + 0.15 * np.sin(6 * np.pi * f * t) * np.exp(-t * 8)
    x *= np.exp(-t * 3.2) * np.minimum(1, t / 0.004)
    x += lp(noise(dur + 0.6), 600) * np.exp(-t * 80) * 0.4         ## the finger on the string
    return x * vel


def brush(dur, vel=0.3):
    t = T(dur)
    return bp(noise(dur), 2500, 9000) * np.exp(-t * 18) * vel


# ---- writing music down ----------------------------------------------------------------------------------------------------------
# A melody is bars of (beats, midi note or None for a rest); a chord chart is a chord per bar (or two, split evenly).

CH = {
    "Dm": [50, 57, 62, 65], "Gm": [43, 55, 58, 62], "C": [48, 55, 60, 64], "F": [41, 57, 60, 65], "Bb": [46, 58, 62, 65],
    "A7": [45, 57, 61, 67], "Am": [45, 57, 60, 64], "Gm6": [40, 55, 58, 64], "G": [43, 55, 59, 62], "Em": [40, 55, 59, 64],
    "D": [50, 54, 57, 62], "D7": [50, 54, 57, 60], "Am7": [45, 55, 60, 64], "G/B": [47, 55, 59, 62], "E": [40, 56, 59, 64],
    "C/E": [40, 55, 60, 64], "F/C": [48, 57, 60, 65], "C7": [48, 58, 60, 64], "Bbmaj": [46, 57, 62, 65],
}


def melody_events(bars, beats_per_bar):
    out, t = [], 0.0
    for b, bar in enumerate(bars):
        t = b * beats_per_bar
        for d, n in bar:
            if n is not None:
                out.append((t, d, n))
            t += d
    return out


def render(total_beats, bpm, parts, tail=3.0, loop=False):
    """parts: list of (instrument function(beat_seconds) -> list of (seconds, signal)). A loop is rendered twice over and the
    second pass kept, so the reverb's and notes' tails from the end ring on into the start."""
    spb = 60.0 / bpm
    length = total_beats * spb
    buf = np.zeros(int((length * (2 if loop else 1) + tail) * SR))
    for rep in range(2 if loop else 1):
        for part in parts:
            for start, sig in part(spb):
                place(buf, sig, start + rep * length)
    if loop:
        buf = reverb(buf, 0.22)
        i = int(length * SR)
        out = buf[i:i + int(length * SR)].copy()
        return out
    return reverb(buf, 0.25)


# ---- the title waltz -------------------------------------------------------------------------------------------------------------

def title():
    A = [[(1, 69), (1, 74), (1, 77)], [(2, 79), (1, 77)], [(1, 76), (1, 72), (1, 76)], [(3, 77)],
         [(1, 74), (1, 77), (1, 82)], [(1.5, 81), (0.5, 79), (1, 77)], [(1, 76), (1, 73), (1, 76)], [(3, 74)]]
    A2 = A[:4] + [[(1, 74), (1, 77), (1, 82)], [(1.5, 86), (0.5, 82), (1, 79)], [(1, 81), (1, 79), (1, 76)], [(2, 74), (1, None)]]
    B = [[(2, 84), (1, 81)], [(2, 79), (1, 76)], [(1, 77), (1, 81), (1, 86)], [(3, 84)],
         [(1, 82), (1, 81), (1, 79)], [(2, 81), (1, 77)], [(1, 79), (1, 82), (1, 74)], [(1, 73), (1, 76), (1, 81)]]
    chords = ["Dm", "Gm", "C", "F", "Bb", "Gm", "A7", "Dm"] + ["Dm", "Gm", "C", "F", "Bb", "Gm6", "A7", "Dm"] + \
             ["F", "C", "Dm", "Am", "Bb", "F", "Gm", "A7"] + ["Dm", "Gm", "C", "F", "Bb", "Gm", "A7", "Dm"]
    mel_cel = melody_events(A + A2 + [[]] * 8 + A, 3)
    mel_pno = [(t + 48, d, n) for t, d, n in melody_events(B, 3)]

    def lead(spb):
        out = [(t * spb, celesta(n, d * spb, 0.75)) for t, d, n in mel_cel if t < 48 or t >= 72]
        out += [(t * spb, celesta(n + 12, d * spb, 0.25)) for t, d, n in mel_cel if t >= 72]   ## the last time round, an octave of shimmer
        out += [(t * spb, piano(n, d * spb, 0.6)) for t, d, n in mel_pno]
        return out

    def comp(spb):
        out = []
        for b, c in enumerate(chords):
            notes = CH[c]
            out.append(((b * 3) * spb, piano(notes[0] - 12 if notes[0] > 47 else notes[0], 2.6 * spb, 0.5)))
            for beat in (1, 2):
                for n in notes[1:]:
                    out.append(((b * 3 + beat) * spb, piano(n, 0.8 * spb, 0.22)))
        return out

    def pad(spb):
        return [((b * 3) * spb, strings([n + 12 for n in CH[c][1:]], 3 * spb, 0.3)) for b, c in enumerate(chords)]

    save(MUS, "title", render(96, 80, [lead, comp, pad], loop=True), 0.8)


# ---- the shop day ----------------------------------------------------------------------------------------------------------------

def shop():
    A = [[(1.5, 74), (0.5, 71), (1, 67), (1, 71)], [(2, 76), (1, 74), (1, 71)], [(1.5, 72), (0.5, 76), (1, 79), (1, 76)], [(3, 74), (1, None)],
         [(1.5, 74), (0.5, 71), (1, 67), (1, 71)], [(2, 79), (1, 78), (1, 76)], [(1, 72), (1, 76), (1, 81), (1, 79)], [(3, 78), (1, None)],
         [(2, 76), (1, 79), (1, 76)], [(2, 74), (2, 71)], [(1, 72), (1, 69), (1, 72), (1, 76)], [(3, 74), (1, None)],
         [(1, 71), (1, 74), (1, 79), (1, 83)], [(1.5, 81), (0.5, 79), (2, 76)], [(1, 76), (1, 79), (1, 78), (1, 81)], [(3, 79), (1, None)]]
    B = [[(1, 71), (1, 76), (1, 79), (1, 83)], [(2, 81), (1, 79), (1, 76)], [(2, 74), (2, 79)], [(2, 78), (1, 81), (1, 78)],
         [(1, 79), (1, 78), (1, 76), (1, 71)], [(2, 72), (2, 76)], [(1, 69), (1, 72), (1, 76), (1, 81)], [(1, 78), (1, 76), (1, 74), (1, 72)]]
    chords = [["G"], ["Em"], ["C"], ["D"], ["G"], ["Em"], ["Am7"], ["D7"], ["C"], ["G/B"], ["Am"], ["D"], ["G"], ["Em"], ["C", "D"], ["G"],
              ["Em"], ["C"], ["G"], ["D"], ["Em"], ["C"], ["Am"], ["D7"]]
    BARS = len(chords) + 2                                                  ## two quiet bars of just the band before it comes round

    def lead(spb):
        out = [(t * spb, clarinet(n, d * spb * 0.95, 0.6)) for t, d, n in melody_events(A, 4)]
        out += [((t + 64) * spb, piano(n, d * spb, 0.55)) for t, d, n in melody_events(B, 4)]
        out += [((t + 64) * spb, clarinet(n - 12, d * spb * 0.95, 0.25)) for t, d, n in melody_events(B, 4)]
        return out

    def comp(spb):
        out = []
        for b in range(BARS):
            cs = chords[b] if b < len(chords) else ["G"]
            for half, c in enumerate(cs):
                beat0 = b * 4 + half * (4 // len(cs))
                notes = CH[c]
                span = 4 // len(cs)
                for k in range(span):
                    if k % 2 == 1:
                        for n in notes[1:]:
                            out.append(((beat0 + k) * spb, piano(n, 0.6 * spb, 0.2)))
                    root = notes[0] if k == 0 else notes[0] + 7
                    out.append(((beat0 + k) * spb, pizz(root - 12 if root > 47 else root, 0.9 * spb, 0.55)))
        return out

    def kit(spb):
        out = []
        for b in range(BARS * 4):
            out.append((b * spb, brush(0.25, 0.22 if b % 2 else 0.12)))
            out.append(((b + 0.5) * spb, brush(0.12, 0.06)))
        return out

    save(MUS, "shop", render(BARS * 4, 76, [lead, comp, kit], loop=True), 0.75)


def closing():
    mel = [[(1, 76), (1, 74), (1, 72), (1, 67)], [(1, 69), (1, 72), (1.5, 76), (0.5, 74)], [(1, 72), (1, 69), (1, 71), (1, 74)], [(4, 72)]]
    chords = [["C"], ["Am"], ["F", "G"], ["C"]]

    def lead(spb):
        out = [(t * spb, piano(n, d * spb, 0.6)) for t, d, n in melody_events(mel, 4)]
        out += [((12 + 0.5 * k) * spb, celesta(n, 3 * spb, 0.35)) for k, n in enumerate([72, 76, 79, 84])]
        return out

    def comp(spb):
        out = []
        for b, cs in enumerate(chords):
            for half, c in enumerate(cs):
                notes = CH[c]
                beat0 = b * 4 + half * (4 // len(cs))
                for k, n in enumerate(notes):                                 ## rolled, slowly
                    out.append(((beat0 + k * 0.25) * spb, piano(n if k else n - 12, (4 // len(cs)) * spb, 0.3)))
        return out

    save(MUS, "closing", render(16, 66, [lead, comp], tail=4.0), 0.75)


def ending_good():
    mel = [[(1, 72), (1, 77), (2, 81)], [(2, 79), (1, 76), (1, 72)], [(1, 74), (1, 77), (1, 81), (1, 86)], [(2, 84), (1, 82), (1, 81)],
           [(2, 81), (2, 84)], [(1, 82), (1, 81), (1, 79), (1, 76)], [(4, 77)]]
    chords = ["F", "C/E", "Dm", "Bb", "F/C", "C7", "F"]

    def lead(spb):
        out = [(t * spb, piano(n, d * spb, 0.65)) for t, d, n in melody_events(mel, 4)]
        out += [(t * spb, celesta(n + 12, d * spb, 0.2)) for t, d, n in melody_events(mel, 4) if t >= 16]
        return out

    def comp(spb):
        out = []
        for b, c in enumerate(chords):
            notes = CH[c]
            out.append(((b * 4) * spb, piano(notes[0] - 12 if notes[0] > 47 else notes[0], 3.8 * spb, 0.45)))
            for k in (1, 2, 3):
                for n in notes[1:]:
                    out.append(((b * 4 + k) * spb, piano(n, 0.8 * spb, 0.16)))
            out.append(((b * 4) * spb, strings([n + 12 for n in notes[1:]], 4 * spb, 0.35)))
        return out

    save(MUS, "ending_good", render(28, 72, [lead, comp], tail=4.5), 0.8)


def ending_bad():
    mel = [[(2, 76), (2, 72)], [(2, 69), (1, 72), (1, 71)], [(2, 74), (1, 77), (1, 76)], [(2, 71), (2, 68)], [(4, 69)]]
    chords = ["Am", "F", "Dm", "E", "Am"]

    def lead(spb):
        return [(t * spb, piano(n, d * spb, 0.55)) for t, d, n in melody_events(mel, 4)]

    def comp(spb):
        out = []
        for b, c in enumerate(chords):
            notes = CH[c]
            out.append(((b * 4) * spb, piano(notes[0] - 12 if notes[0] > 47 else notes[0], 3.9 * spb, 0.4)))
            out.append(((b * 4 + 2) * spb, piano(notes[2], 1.9 * spb, 0.15)))
            out.append(((b * 4) * spb, strings([notes[1], notes[3]], 4 * spb, 0.22)))
        return out

    spb = 60 / 56
    x = render(20, 56, [lead, comp], tail=6.0)
    b = bell_sound(0.25)
    place(x, b, 20 * spb + 1.6)                          ## the bell over the door, the last time
    save(MUS, "ending_bad", x, 0.75)


# ---- sounds ----------------------------------------------------------------------------------------------------------------------

def buzzer():
    t = T(0.75)
    f = 118
    raw = np.sign(np.sin(2 * np.pi * f * t)) * 0.6 + np.sign(np.sin(2 * np.pi * f * 2.01 * t)) * 0.25
    raw *= 1 + 0.35 * np.sign(np.sin(2 * np.pi * 59 * t))          ## the armature rattling against its stop
    x = bp(raw, 350, 3400, 2)                                      ## a little speaker
    x += bp(noise(0.75), 1500, 5000) * 0.05
    save(SFX, "buzzer", x * env(len(t), 0.01, 0.06), 0.6)


def clack(dur=0.12, f=900, vel=1.0):
    t = T(dur)
    x = bp(noise(dur), 600, 4000) * np.exp(-t * 90)
    x += np.sin(2 * np.pi * f * t) * np.exp(-t * 55) * 0.6 + np.sin(2 * np.pi * f * 2.7 * t) * np.exp(-t * 80) * 0.3
    return x * vel


def door_unlock():
    t = T(0.55)
    hum = np.sign(np.sin(2 * np.pi * 60 * t)) * 0.5 + np.sin(2 * np.pi * 120 * t) * 0.5
    hum = lp(hum, 1800) * env(len(t), 0.01, 0.04)
    hum[int(0.38 * SR):] = 0
    x = hum * 0.35
    place(x, clack(0.15, 820, 1.0), 0.36)
    save(SFX, "door_unlock", x, 0.6)


def creak(dur, f0, f1):
    t = T(dur)
    f = np.linspace(f0, f1, len(t)) * (1 + 0.04 * np.sin(2 * np.pi * 7 * t))
    ph = np.cumsum(f) / SR
    # stick-slip: a train of small pulses, each a little irregular
    pulses = (np.diff(np.floor(ph + rng.uniform(0, 0.25, len(t)) * 0.05), prepend=0) > 0).astype(float)
    x = lfilter([1], [1, -0.6], pulses)
    x = bp(x, 400, 3500) + bp(noise(dur), 900, 2500) * 0.08
    return x * env(len(t), 0.08, 0.15) * np.sin(np.pi * np.minimum(1, t / dur)) ** 0.5


def door_open():
    x = np.zeros(int(1.1 * SR))
    place(x, clack(0.1, 1300, 0.5), 0.0)
    place(x, creak(0.8, 210, 160) * 0.5, 0.15)
    save(SFX, "door_open", reverb(x, 0.15), 0.55)


def door_close():
    x = np.zeros(int(0.8 * SR))
    t = T(0.3)
    thump = np.sin(2 * np.pi * 72 * t) * np.exp(-t * 18) + lp(noise(0.3), 400) * np.exp(-t * 25) * 0.6
    place(x, creak(0.25, 180, 150) * 0.25, 0.0)
    place(x, thump, 0.22)
    place(x, clack(0.12, 1100, 0.7), 0.26)
    save(SFX, "door_close", reverb(x, 0.15), 0.7)


def bell_sound(vel=1.0):
    """A brass shop bell on a spring: struck by its clapper four or five times as it swings, two bells a little apart."""
    out = np.zeros(int(2.8 * SR))
    for f, delay in ((1568.0, 0.0), (2093.0, 0.045)):
        for k, (tt, a) in enumerate(((0.0, 1.0), (0.13, 0.7), (0.29, 0.55), (0.47, 0.35), (0.7, 0.2))):
            t = T(2.3)
            x = np.zeros_like(t)
            for mult, amp, d in ((1.0, 1.0, 2.2), (2.32, 0.5, 4.0), (4.25, 0.25, 7.0), (6.63, 0.12, 11.0)):
                x += amp * np.sin(2 * np.pi * f * mult * (1 + rng.uniform(-0.002, 0.002)) * t + rng.uniform(0, 6.28)) * np.exp(-t * d)
            x *= np.minimum(1, t / 0.0015)
            place(out, x * a * (0.8 if delay else 1.0), tt + delay + rng.uniform(0, 0.02))
    return reverb(out, 0.2) * vel


def voices():
    """Nonsense syllables: a consonant, then a vowel sung through its formants, the pitch falling a little."""
    vowels = {"a": (750, 1200, 2500), "e": (500, 1800, 2500), "i": (320, 2300, 3000), "o": (480, 850, 2400), "u": (360, 800, 2300)}
    cons = ["t", "k", "p", "s", "m", "b", "", "l"]
    k = 0
    vs = list(vowels)
    for c in cons:
        for v in (vs[k % 5], vs[(k + 2) % 5]):
            dur = 0.075 + 0.02 * ((k * 7) % 3)
            t = T(dur)
            f0 = 160 * (1 + 0.08 * np.sin(np.pi * t / dur + k)) * np.linspace(1.04, 0.94, len(t))
            ph = np.cumsum(f0) / SR
            src = (ph % 1.0) * 2 - 1                                  ## a buzzy glottis
            src = src - lfilter([1], [1, -0.97], src) * 0.03
            x = np.zeros_like(t)
            for i, (fm, g) in enumerate(zip(vowels[v], (1.0, 0.6, 0.25))):
                x += bp(src, fm * 0.85, fm * 1.15, 1) * g
            x *= env(len(t), 0.012, 0.03)
            pre = np.zeros(0)
            if c and c in "tkp":
                pre = bp(noise(0.018), {"t": 3000, "k": 1500, "p": 600}[c], 7000) * np.exp(-T(0.018) * 120) * 0.6
            elif c == "s":
                pre = bp(noise(0.04), 4000, 9000) * env(int(0.04 * SR), 0.01, 0.01) * 0.25
            elif c and c in "mbl":
                tm = T(0.025)
                pre = np.sin(2 * np.pi * 160 * tm) * env(len(tm), 0.005, 0.005) * 0.4
            y = np.concatenate([pre, x])
            save(SFX, "voice_%02d" % k, y, 0.5)
            k += 1


def click():
    t = T(0.05)
    x = bp(noise(0.05), 1200, 6000) * np.exp(-t * 160) + np.sin(2 * np.pi * 1800 * t) * np.exp(-t * 200) * 0.3
    save(SFX, "click", x, 0.35)


def page():
    t = T(0.36)
    sweep = np.sin(np.pi * t / 0.36) ** 2
    x = bp(noise(0.36), 1500, 8000) * sweep * (1 + 0.5 * np.sin(2 * np.pi * 23 * t))
    save(SFX, "page", x, 0.4)


def till():
    x = np.zeros(int(1.6 * SR))
    for i, tt in enumerate((0.0, 0.09, 0.17)):
        place(x, clack(0.08, 600 + 120 * i, 0.5), tt)
    t = T(1.3)
    ding = sum(a * np.sin(2 * np.pi * 2350 * m * t) * np.exp(-t * d) for m, a, d in ((1, 1, 3), (2.7, 0.3, 6), (5.1, 0.1, 10)))
    place(x, ding * 0.7, 0.26)
    t2 = T(0.35)
    place(x, lp(noise(0.35), 900) * np.sin(np.pi * t2 / 0.35) * 0.6, 0.3)          ## the drawer runs out
    place(x, clack(0.1, 300, 0.6), 0.62)                                              ## and hits its stop
    save(SFX, "till", reverb(x, 0.15), 0.6)


def found():
    x = np.zeros(int(1.4 * SR))
    place(x, celesta(88, 0.3, 0.6), 0.0)
    place(x, celesta(95, 0.6, 0.6), 0.09)
    save(SFX, "found", reverb(x, 0.25), 0.45)


def found_bad():
    x = np.zeros(int(1.3 * SR))
    place(x, lp(piano(57, 0.25, 0.6), 1200), 0.0)
    place(x, lp(piano(53, 0.6, 0.6), 1200), 0.16)
    save(SFX, "found_bad", reverb(x, 0.2), 0.45)


def chain():
    x = np.zeros(int(0.5 * SR))
    for k in range(9):
        t = T(0.03)
        bead = np.sin(2 * np.pi * rng.uniform(4000, 6500) * t) * np.exp(-t * 200)
        place(x, bead * rng.uniform(0.2, 0.5), 0.01 + k * 0.012 + rng.uniform(0, 0.006))
    place(x, clack(0.08, 1500, 0.8), 0.16)
    save(SFX, "chain", x, 0.5)


def room():
    dur = 30.0
    n = int(dur * SR)
    t = T(dur)
    # wind outside, through the walls: low noise swelling and easing
    w = lp(noise(dur), 500, 2)
    swell = 0.55 + 0.45 * np.sin(2 * np.pi * t / 15 + 1.0) * np.sin(2 * np.pi * t / 6.0 + 0.3) ** 2
    wind = bp(w * swell, 80, 600) * 0.6 + bp(noise(dur), 300, 900) * swell ** 3 * 0.05
    # the stove: small crackles, now and then a pop
    fire = lp(noise(dur), 1200) * 0.03
    for _ in range(int(dur * 7)):
        tt = rng.uniform(0, dur - 0.05)
        c = bp(noise(0.01), 1500, 7000) * np.exp(-T(0.01) * 500) * rng.uniform(0.05, 0.3)
        place(fire, c, tt)
    for _ in range(int(dur * 0.4)):
        tt = rng.uniform(0, dur - 0.1)
        c = bp(noise(0.05), 300, 3000) * np.exp(-T(0.05) * 90) * rng.uniform(0.4, 0.8)
        place(fire, c, tt)
    x = wind + fire
    f = int(2.0 * SR)                                                  ## seamless: the end crossfades into the start
    x[:f] = x[:f] * np.linspace(0, 1, f) + x[-f:] * np.linspace(1, 0, f)
    x = x[:-f]
    save(SFX, "room", x, 0.5)


# ---- the bench's tools (their own dice: tools() can be rerun on its own without changing a single other sound) -------------------

trng = np.random.default_rng(1957)


def tnoise(dur):
    return trng.uniform(-1, 1, int(dur * SR))


def tool_knock(dur, f, vel):
    t = T(dur)
    x = bp(tnoise(dur), 300, 2500) * np.exp(-t * 70)
    x += np.sin(2 * np.pi * f * t) * np.exp(-t * 45) * 0.5 + np.sin(2 * np.pi * f * 2.3 * t) * np.exp(-t * 70) * 0.25
    return x * vel


def tools():
    # lifted: a slide on the leather, then the knock of the handle leaving it
    x = np.zeros(int(0.3 * SR))
    t = T(0.12)
    place(x, bp(tnoise(0.12), 400, 2500) * np.sin(np.pi * t / 0.12) * 0.25, 0.0)
    place(x, tool_knock(0.12, 520, 0.6), 0.08)
    save(SFX, "tool_pick", x, 0.35)
    # laid down: the knock first, a smaller one as it settles
    x = np.zeros(int(0.32 * SR))
    place(x, tool_knock(0.12, 430, 0.8), 0.0)
    place(x, tool_knock(0.1, 470, 0.3), 0.07)
    save(SFX, "tool_down", x, 0.4)
    # the soft brush: an airy swish that rises and falls
    t = T(0.22)
    sw = np.sin(np.pi * t / 0.22) ** 1.5
    x = bp(tnoise(0.22), 2500, 9000) * sw * (1 + 0.3 * np.sin(2 * np.pi * 37 * t))
    save(SFX, "tool_brush", x, 0.3)
    # the cloth: lower and softer, a hush
    t = T(0.3)
    sw = np.sin(np.pi * t / 0.3) ** 2
    x = bp(tnoise(0.3), 500, 2600) * sw
    save(SFX, "tool_cloth", x, 0.28)
    # the wire brush: many tiny scratches over a gritty band
    t = T(0.2)
    x = bp(tnoise(0.2), 3000, 10000) * np.sin(np.pi * t / 0.2) * 0.4
    for _ in range(40):
        c = bp(tnoise(0.004), 4000, 10000) * np.exp(-T(0.004) * 900) * trng.uniform(0.3, 1.0)
        place(x, c, trng.uniform(0.0, 0.19))
    save(SFX, "tool_rust", x, 0.32)
    # the screwdriver: a small tick of steel on brass
    t = T(0.06)
    x = bp(tnoise(0.06), 2000, 8000) * np.exp(-t * 220) + np.sin(2 * np.pi * 3200 * t) * np.exp(-t * 160) * 0.4
    save(SFX, "tool_screw", x, 0.3)
    # the tweezers: a tiny bright tink, two partials ringing briefly
    t = T(0.12)
    x = (np.sin(2 * np.pi * 5200 * t) + 0.5 * np.sin(2 * np.pi * 7900 * t)) * np.exp(-t * 60)
    x += bp(tnoise(0.12), 4000, 9000) * np.exp(-t * 300) * 0.3
    save(SFX, "tool_tweeze", x, 0.22)
    # the oil drop: a falling pitch, a small wet tap
    t = T(0.14)
    f = 1400 * np.exp(-t * 18) + 500
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 35)
    x += lp(tnoise(0.14), 1500) * np.exp(-t * 80) * 0.3
    save(SFX, "tool_oil", x, 0.3)
    # (the mechanisms' sounds come after the tools', so the tools' dice stay as they were)
    # a watch's tick: a small hard click with a little ring
    t = T(0.05)
    x = bp(tnoise(0.05), 2500, 9000) * np.exp(-t * 400) + np.sin(2 * np.pi * 4100 * t) * np.exp(-t * 220) * 0.35
    save(SFX, "mech_tick", x, 0.25)
    # a seized hinge worked: a dry grating creak
    t = T(0.45)
    f = 180 + 60 * np.sin(2 * np.pi * 3 * t)
    saw = 2 * ((np.cumsum(f) / SR) % 1.0) - 1
    x = bp(saw * (0.6 + 0.4 * np.sign(np.sin(2 * np.pi * 23 * t))), 400, 3500) * np.sin(np.pi * t / 0.45) ** 0.5
    save(SFX, "mech_creak", x, 0.3)
    # a watch back snapping open (or shut): a small bright pop
    t = T(0.1)
    x = bp(tnoise(0.1), 1500, 7000) * np.exp(-t * 120) + np.sin(2 * np.pi * 2300 * t) * np.exp(-t * 90) * 0.5
    save(SFX, "mech_pop", x, 0.35)
    # winding against a click: a quick run of ratchet ticks
    x = np.zeros(int(0.5 * SR))
    for k in range(9):
        t = T(0.03)
        c = bp(tnoise(0.03), 2000, 8000) * np.exp(-t * 300) + np.sin(2 * np.pi * 3600 * t) * np.exp(-t * 250) * 0.3
        place(x, c * trng.uniform(0.6, 1.0), k * 0.05)
    save(SFX, "mech_ratchet", x, 0.3)
    # a match struck on its box, and the little flare as it catches
    x = np.zeros(int(0.9 * SR))
    t = T(0.14)
    place(x, bp(tnoise(0.14), 2500, 9500) * np.sin(np.pi * t / 0.14) ** 0.5 * (0.5 + 0.5 * np.abs(np.sin(2 * np.pi * 70 * t))), 0.0)
    t = T(0.7)
    place(x, bp(tnoise(0.7), 250, 2200) * np.minimum(t / 0.06, 1.0) * np.exp(-t * 5.5) * 0.7, 0.13)
    save(SFX, "mech_match", x, 0.32)
    # a bad telephone line: hiss that cuts in and out, and sharp little crackles
    t = T(2.0)
    gate = (np.sin(2 * np.pi * 2.3 * t) + np.sin(2 * np.pi * 5.1 * t) > -0.2).astype(float)
    x = bp(tnoise(2.0), 600, 3200) * 0.18 * (0.4 + 0.6 * gate)
    for _ in range(55):
        c = bp(tnoise(0.008), 1500, 6000) * np.exp(-T(0.008) * 500) * trng.uniform(0.3, 1.0)
        place(x, c, trng.uniform(0.0, 1.9))
    x *= np.minimum(1.0, np.minimum(t / 0.03, (2.0 - t) / 0.2))
    save(SFX, "mech_crackle", x, 0.3)
    # a clear line: the exchange's steady two-note hum through a small earpiece
    t = T(1.6)
    x = np.sin(2 * np.pi * 350 * t) + np.sin(2 * np.pi * 440 * t)
    x = bp(x, 250, 2500) * np.minimum(1.0, np.minimum(t / 0.05, (1.6 - t) / 0.25))
    x += bp(tnoise(1.6), 800, 3000) * 0.03
    save(SFX, "mech_tone", x, 0.22)
    # a leaf shutter: the blades snap open, a short hush, and snap shut
    x = np.zeros(int(0.35 * SR))
    for at, vel in ((0.0, 1.0), (0.12, 0.75)):
        t = T(0.05)
        c = bp(tnoise(0.05), 1800, 8000) * np.exp(-t * 170) + np.sin(2 * np.pi * 2700 * t) * np.exp(-t * 130) * 0.4
        place(x, c * vel, at)
    save(SFX, "mech_shutter", x, 0.35)


if __name__ == "__main__":
    import sys
    if sys.argv[1:] == ["tools"]:
        tools()
        sys.exit(0)
    buzzer()
    door_unlock()
    door_open()
    door_close()
    save(SFX, "bell", bell_sound(), 0.6)
    voices()
    click()
    page()
    till()
    found()
    found_bad()
    chain()
    room()
    title()
    shop()
    closing()
    ending_good()
    ending_bad()
    tools()
