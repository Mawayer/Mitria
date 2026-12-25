"""Plays Mitria's music out of notes: city, meadow, grove and drummer. Nothing here is a recording.
Run from the project folder: python tools/make_music.py [names]   (needs numpy; Blender packs the result as OGG).
A tune is written as "note:beats note:beats", bar by bar; the accompaniment comes from the chords."""
import glob
import os
import subprocess
import sys
import tempfile
import wave
import numpy as np

RATE = 44100
NOTE = {"c": 0, "d": 2, "e": 4, "f": 5, "g": 7, "a": 9, "b": 11}
KIND = {"": (0, 4, 7), "m": (0, 3, 7), "7": (0, 4, 10), "m7": (0, 3, 10)}


def pitch(name):
    """"f#5" -> how many half tones above c0."""
    return NOTE[name[0]] + (1 if "#" in name else -1 if "b" in name[1:] else 0) + 12 * int(name[-1])


def hz(n):
    return 440.0 * 2 ** ((n - pitch("a4")) / 12)


def chord(name):
    root = name[:2] if len(name) > 1 and name[1] in "#b" else name[0]
    return NOTE[root[0].lower()] + (1 if "#" in root else -1 if "b" in root[1:] else 0), KIND[name[len(root):]]


class Song:
    def __init__(self, bpm, beats, seed):
        self.beat = 60.0 / bpm
        self.long = int(round(beats * self.beat * RATE))
        self.dry = np.zeros((2, self.long))
        self.wet = np.zeros((2, self.long))
        self.rng = np.random.default_rng(seed)

    def put(self, at, x, loud, pan=0.0, room=0.25):
        """What rings on past the end comes in again at the start, so the piece can go round for ever."""
        i = int(round((at * self.beat + self.rng.normal(0, 0.004)) * RATE)) % self.long
        where = (i + np.arange(x.size)) % self.long
        a = (pan + 1) * np.pi / 4
        for side, g in ((0, np.cos(a)), (1, np.sin(a))):
            np.add.at(self.dry[side], where, x * loud * g)
            np.add.at(self.wet[side], where, x * loud * room * (0.5 + 0.5 * g))

    def done(self, name, long=1.7):
        t = np.arange(int(RATE * long)) / RATE
        out = []
        for side in range(2):
            ir = np.random.default_rng(40 + side).normal(size=t.size) * np.exp(-t * 6.9 / long)
            ir = np.convolve(ir, np.ones(6) / 6, "same")  # a soft hall, not a tiled one
            ir[:int(RATE * 0.012)] = 0
            ir /= np.sqrt((ir ** 2).sum())
            pad = np.zeros(self.long)
            pad[:ir.size] = ir
            out.append(self.dry[side] + np.fft.irfft(np.fft.rfft(self.wet[side]) * np.fft.rfft(pad), self.long))
        x = np.array(out)
        x -= x.mean(1, keepdims=True)
        x /= np.sqrt((x ** 2).mean())
        x = np.tanh(x * 0.36) / 0.36 * 0.115
        x *= min(1.0, 0.93 / np.abs(x).max())
        return name, x


# ---------------------------------------------------------------- the players
def env(n, rise, fall=0.03):
    t = np.arange(n) / RATE
    return np.minimum(1, t / rise) * np.minimum(1, np.maximum(0, (n / RATE - t) / fall))


def string(n, long, bright=0.5, seed=1):
    """A plucked string: a burst of noise going round and round, a little duller every time."""
    f = hz(n)
    size = max(int(RATE / f), 8)
    loop = np.random.default_rng(seed + int(n)).uniform(-1, 1, size)
    for _ in range(int(1 + 6 * (1 - bright))):
        loop = 0.5 * (loop + np.roll(loop, 1))
    count = int(RATE * long) // size + 2
    out = np.empty(count * size)
    keep = 0.996 if f < 300 else 0.992
    for k in range(count):
        out[k * size:(k + 1) * size] = loop
        loop = keep * 0.5 * (loop + np.roll(loop, 1))
    real = np.arange(int(RATE * long)) * (f * (size + 0.5) / RATE)  # back to the true pitch (the averaging adds half a step)
    x = np.interp(real, np.arange(out.size), out)
    return x / (np.abs(x).max() + 1e-9) * env(x.size, 0.002, 0.08)


def bars(n, long, soft=False):
    """Wood when soft (a marimba), steel when not (a music box)."""
    t = np.arange(int(RATE * long)) / RATE
    f = hz(n)
    parts = ((1, 1, 0.42), (3.98, 0.22, 0.10), (9.9, 0.06, 0.03)) if soft else ((1, 1, 0.9), (2.0, 0.22, 0.5), (5.4, 0.16, 0.16), (8.9, 0.05, 0.07))
    x = sum(a * np.sin(2 * np.pi * f * r * t) * np.exp(-t / (d * long * 0.6)) for r, a, d in parts if f * r < 16000)
    return x * env(x.size, 0.0015, 0.05)


def pipe(n, long, breath=0.05, wobble=5.2, slide=0.0):
    t = np.arange(int(RATE * (long + 0.10))) / RATE
    f = hz(n) * (1 + 0.006 * np.sin(2 * np.pi * wobble * t) * np.minimum(1, t / 0.35) - slide * np.exp(-t / 0.03))
    p = 2 * np.pi * np.cumsum(f) / RATE
    air = np.random.default_rng(int(n)).normal(size=t.size)
    air = np.convolve(air, np.ones(9) / 9, "same")
    x = np.sin(p) + 0.24 * np.sin(2 * p) + 0.09 * np.sin(3 * p) + 0.03 * np.sin(4 * p) + breath * air
    return x * np.minimum(1, t / 0.045) * np.where(t > long, np.exp(-(t - long) / 0.03), 1) * (0.86 + 0.14 * np.exp(-t / 0.25))


def reeds(n, long, tops=9, beat=2.6):
    """A squeeze box: two reeds not quite in tune."""
    t = np.arange(int(RATE * (long + 0.08))) / RATE
    x = np.zeros(t.size)
    for off in (-beat / 2, beat / 2):
        f = hz(n) + off
        for k in range(1, tops + 1):
            if f * k < 9000:
                x += np.sin(2 * np.pi * f * k * t + k * off) * (1.0 if k % 2 else 0.55) / k ** 1.25
    return x * np.minimum(1, t / 0.05) * np.where(t > long, np.exp(-(t - long) / 0.025), 1) * 0.5


def bows(n, long, rise=0.35, bright=1.45):
    t = np.arange(int(RATE * (long + 0.4))) / RATE
    x = np.zeros(t.size)
    for off, p in ((-0.0028, 0.3), (0.0, 1.1), (0.0031, 2.3)):
        f = hz(n) * (1 + off)
        for k in range(1, 14):
            if f * k < 7000:
                x += np.sin(2 * np.pi * f * k * t + p * k) / k ** bright
    return x * np.minimum(1, t / rise) * np.where(t > long, np.exp(-(t - long) / 0.13), 1) * 0.4


def horns(n, long):
    """Brass: the longer the breath, the more of the high notes come out."""
    t = np.arange(int(RATE * (long + 0.12))) / RATE
    f = hz(n) * (1 - 0.02 * np.exp(-t / 0.03) + 0.003 * np.sin(2 * np.pi * 5 * t) * np.minimum(1, t / 0.5))
    p = 2 * np.pi * np.cumsum(f) / RATE
    push = np.minimum(1, t / 0.06) * (0.72 + 0.28 * np.exp(-t / 0.2))
    x = np.zeros(t.size)
    for k in range(1, 12):
        if hz(n) * k < 7500:
            x += np.sin(k * p) * push ** (1 + k * 0.35) / k ** 0.95
    return x * np.where(t > long, np.exp(-(t - long) / 0.04), 1) * 0.42


def low(n, long):
    t = np.arange(int(RATE * long)) / RATE
    f = hz(n)
    x = np.sin(2 * np.pi * f * t) + 0.40 * np.sin(4 * np.pi * f * t) * np.exp(-t / 0.25) + 0.16 * np.sin(6 * np.pi * f * t) * np.exp(-t / 0.12)
    return x * np.exp(-t / (long * 0.8)) * env(x.size, 0.006, 0.05)


def kick(deep=48, long=0.32):
    t = np.arange(int(RATE * long)) / RATE
    return np.sin(2 * np.pi * np.cumsum(deep + 110 * np.exp(-t / 0.020)) / RATE) * np.exp(-t / (long * 0.33)) * env(t.size, 0.001)


def hiss(long, dark, seed):
    t = np.arange(int(RATE * long)) / RATE
    x = np.random.default_rng(seed).normal(size=t.size)
    x -= np.convolve(x, np.ones(dark) / dark, "same")
    return x * np.exp(-t / (long * 0.28)) * env(t.size, 0.002) * 0.4


def block(f, long=0.09):
    t = np.arange(int(RATE * long)) / RATE
    return (np.sin(2 * np.pi * f * t) + 0.5 * np.sin(2 * np.pi * f * 2.71 * t)) * np.exp(-t / 0.016)


def drum(f, long, hard=1.0):
    t = np.arange(int(RATE * long)) / RATE
    bend = 1 + 0.7 * np.exp(-t / 0.028)
    x = sum(a * np.sin(2 * np.pi * np.cumsum(f * r * bend) / RATE) * np.exp(-t / (long * d)) for r, a, d in ((1, 1, 0.26), (1.594, 0.5, 0.14), (2.136, 0.3, 0.10), (2.92, 0.15, 0.06)))
    return x + hard * 0.35 * np.random.default_rng(int(f)).normal(size=t.size) * np.exp(-t / 0.010)


# ---------------------------------------------------------------- reading the notes
def tune(song, bars_, size, start, play, loud, pan=0.0, room=0.3, up=0, close=0.92):
    for b, bar in enumerate(bars_):
        at = start + b * size
        for word in bar.split():
            n, long = word.split(":")
            if n != "r":
                song.put(at, play(pitch(n) + up, float(long) * song.beat * close), loud * (1.0 + 0.10 * (at % size == 0)), pan, room)
            at += float(long)


def near(root, kind, floor):
    """The chord's notes, as close above `floor` as they lie."""
    return sorted(floor + (root + k - floor) % 12 for k in kind)


# ---------------------------------------------------------------- the pieces
def city():
    """A market street after the rain: a squeeze box, a music box and somebody plucking along."""
    a = ["b4:1 d5:1 g5:2", "f#5:1 e5:1 b4:2", "c5:1 e5:1 g5:1 e5:1", "d5:3 r:1", "b4:1 d5:1 g5:1.5 a5:.5", "b5:1 a5:1 g5:1 e5:1", "c5:1 e5:1 d5:1 f#4:1", "g4:3 r:1"]
    b = ["e5:1.5 d5:.5 c5:1 e5:1", "f#5:1.5 e5:.5 d5:2", "d5:1 f#5:1 b5:1 a5:1", "g5:3 e5:1", "c5:1 e5:1 g5:1 c6:1", "b5:1 a5:1 f#5:2", "g5:1 d5:1 e5:1 c5:1", "d5:2 a4:1 d5:1"]
    ca = ["G", "Em", "C", "D", "G", "Em", "Am D", "G"]
    cb = ["C", "D", "Bm", "Em", "C", "D", "G C", "D"]
    chords = ca + ca + cb + ca
    s = Song(104, 128, 3)
    tune(s, a, 4, 0, lambda n, d: bars(n, max(d, 1.1)), 0.34, 0.15, 0.4, 12)
    tune(s, a, 4, 32, reeds, 0.22, -0.12, 0.3)
    tune(s, a, 4, 32, lambda n, d: bars(n, max(d, 1.1)), 0.13, 0.35, 0.45, 12)
    tune(s, b, 4, 64, lambda n, d: pipe(n, d, 0.04), 0.24, 0.10, 0.4)
    tune(s, a, 4, 96, reeds, 0.20, -0.12, 0.3)
    tune(s, a, 4, 96, lambda n, d: pipe(n, d, 0.04), 0.13, 0.25, 0.4, 12)
    for i, name in enumerate(chords):
        parts = name.split()
        for h in range(2):
            root, kind = chord(parts[h % len(parts)])
            at = i * 4 + h * 2
            fifth = h == 1 and len(parts) == 1
            s.put(at, low(24 + (root + (7 if fifth else 0)) % 12 + (12 if (root + (7 if fifth else 0)) % 12 < 4 else 0), 0.55), 0.46, -0.05, 0.10)
            for k, n in enumerate(near(root, kind, pitch("d4"))):
                s.put(at + 1 + 0.02 * k, string(n, 0.55, 0.45, 5), 0.20, -0.35 + 0.1 * k, 0.25)
                if i >= 16:
                    s.put(at + 1.5 + 0.02 * k, string(n, 0.35, 0.35, 9), 0.10, -0.35 + 0.1 * k, 0.25)
        root, kind = chord(parts[0])
        if i >= 8:
            up = near(root, kind, pitch("g4"))
            for k, j in enumerate((0, 1, 2, 1, 0, 1, 2, 1)):
                s.put(i * 4 + k * 0.5, string(up[j] + 12, 0.5, 0.65, 21), 0.055, 0.5, 0.5)
        if 16 <= i < 24:
            for n in near(root, kind, pitch("b3")):
                s.put(i * 4, bows(n, 3.8 * s.beat), 0.050, 0.0, 0.5)
        for k in range(8):
            s.put(i * 4 + k * 0.5 + (0.07 if k % 2 else 0), hiss(0.07, 5, 3 + k), (0.075, 0.035)[k % 2], 0.4, 0.15)
        for k in (0, 2):
            s.put(i * 4 + k, kick(52, 0.22), 0.30, 0, 0.05)
        for k in (1, 3):
            s.put(i * 4 + k, hiss(0.16, 14, 31 + k), 0.12, -0.15, 0.3)
        if i % 4 == 3:
            for k, f in ((3.0, 880), (3.25, 880), (3.5, 1170)):
                s.put(i * 4 + k, block(f), 0.13, 0.3, 0.4)
    return s.done("city", 1.3)


def meadow():
    """Running through wet grass: a whistle, a marimba and a light foot."""
    a = ["a4:.5 d5:.5 f#5:1 e5:.5 d5:.5 e5:1", "c#5:1.5 a4:.5 e5:2", "d5:.5 f#5:.5 b5:1 a5:.5 f#5:.5 e5:1", "d5:1 b4:1 d5:2",
         "a4:.5 d5:.5 f#5:1 a5:.5 f#5:.5 a5:1", "b5:.5 a5:.5 e5:1 c#5:1 e5:1", "g5:1 f#5:.5 e5:.5 d5:1 b4:1", "a4:1 c#5:1 e5:2"]
    b = ["b5:1.5 a5:.5 g5:1 d5:1", "a5:1.5 g5:.5 e5:2", "a5:1 f#5:1 c#5:1 f#5:1", "f#5:2 d5:2",
         "g5:.5 a5:.5 b5:1 d6:1 b5:1", "c#6:1.5 b5:.5 a5:2", "f#5:1 e5:.5 d5:.5 a4:1 e5:1", "d5:3 r:1"]
    ca = ["D", "A", "Bm", "G", "D", "A", "G", "A"]
    cb = ["G", "A", "F#m", "Bm", "G", "A", "D", "D"]
    chords = ca[:4] + ca + ca + cb + cb + ca[4:]
    s = Song(120, 160, 5)
    tune(s, a, 4, 16, lambda n, d: pipe(n, d, 0.05, slide=0.04), 0.24, 0.08, 0.4)
    tune(s, a, 4, 48, lambda n, d: pipe(n, d, 0.05, slide=0.04), 0.22, 0.08, 0.4)
    tune(s, a, 4, 48, lambda n, d: string(n, max(d, 0.6), 0.7, 3), 0.13, -0.3, 0.3)
    tune(s, b, 4, 80, lambda n, d: string(n, max(d, 0.9), 0.75, 3), 0.27, -0.12, 0.35)
    tune(s, b, 4, 112, lambda n, d: pipe(n, d, 0.05, slide=0.04), 0.23, 0.08, 0.4)
    tune(s, b, 4, 112, lambda n, d: bars(n, max(d, 1.0)), 0.10, 0.4, 0.5, 12)
    step = (0, 2, 1, 2, 0, 2, 1, 2)
    for i, name in enumerate(chords):
        root, kind = chord(name)
        up = near(root, kind, pitch("a3"))
        for k in range(8):
            s.put(i * 4 + k * 0.5, bars(up[step[k]] + (12 if k in (3, 7) else 0), 0.5, True), 0.17 if k % 4 == 0 else 0.12, 0.35, 0.25)
        for k, off in ((0, 0), (1.5, 0), (2, 7), (3.5, 12)):
            n = 24 + root % 12 + (12 if root % 12 < 4 else 0) + off
            s.put(i * 4 + k, low(n if n < 45 else n - 12, 0.42), 0.42 if k in (0, 2) else 0.26, 0, 0.08)
        for k, n in enumerate(near(root, kind, pitch("f#4"))):
            for at in (1.0, 2.5, 3.0):
                s.put(i * 4 + at + 0.015 * k, string(n, 0.40, 0.6, 7), 0.085, -0.45, 0.25)
            if i >= 20:
                s.put(i * 4, bows(n - 12, 3.9 * s.beat), 0.040, -0.1, 0.5)
        if i >= 2:
            for k in (0, 2, 2.5):
                s.put(i * 4 + k, kick(50, 0.24), 0.34 if k != 2.5 else 0.18, 0, 0.05)
            for k in (1, 3):
                s.put(i * 4 + k, hiss(0.13, 20, 11 + k), 0.13, 0.1, 0.35)
                s.put(i * 4 + k, block(1480, 0.05), 0.05, 0.1, 0.4)
        for k in range(16):
            s.put(i * 4 + k * 0.25, hiss(0.045, 4, 50 + k), (0.060, 0.022, 0.040, 0.022)[k % 4], 0.45, 0.12)
    return s.done("meadow", 1.5)


def grove():
    """Under tall trees where the light comes down green: a low pipe, a music box far off, water."""
    a = ["b4:2 e5:1", "g5:1.5 f#5:.5 e5:1", "d5:2 b4:1", "a4:3", "b4:2 e5:1", "g5:1 a5:1 g5:1", "e5:2 c5:1", "b4:3"]
    b = ["e5:1 g5:1 c6:1", "b5:2 g5:1", "a5:1.5 g5:.5 e5:1", "g5:3", "e5:1 d5:1 c5:1", "d5:1.5 e5:.5 f#5:1", "e5:3", "r:3"]
    ca = ["Em", "Em", "G", "D", "Em", "C", "Am", "Bm"]
    cb = ["C", "G", "Am", "Em", "C", "D", "Em", "Em"]
    chords = ca + ca + cb + cb
    s = Song(88, 96, 9)
    tune(s, a, 3, 0, lambda n, d: pipe(n, d, 0.10, 4.4), 0.28, -0.1, 0.6, -12)
    tune(s, a, 3, 24, lambda n, d: pipe(n, d, 0.08, 4.4), 0.24, -0.1, 0.6)
    tune(s, b, 3, 48, lambda n, d: bars(n, max(d, 1.8)), 0.26, 0.2, 0.7)
    tune(s, b, 3, 72, lambda n, d: pipe(n, d, 0.08, 4.4), 0.24, -0.1, 0.6)
    tune(s, b, 3, 72, lambda n, d: bars(n, max(d, 1.6)), 0.09, 0.4, 0.7, 12)
    for i, name in enumerate(chords):
        root, kind = chord(name)
        base = 24 + root % 12 + (12 if root % 12 < 4 else 0)
        s.put(i * 3, low(base, 1.5), 0.42, 0, 0.2)
        up = near(root, kind, pitch("e4"))
        for k, j in enumerate((0, 1, 2, 1, 2, 1)):
            s.put(i * 3 + k * 0.5, string(up[j], 1.0, 0.35, 13), 0.15 if k == 0 else 0.095, 0.35 - 0.12 * j, 0.45)
        for n in near(root, kind, pitch("g3")):
            s.put(i * 3, bows(n, 2.9 * s.beat, 0.7, 1.7), 0.075, -0.2, 0.6)
        if i % 2 == 0:
            s.put(i * 3, drum(70, 0.7, 0.3), 0.20, 0.0, 0.4)
        for k, f in ((1.0, 620), (2.5, 780)):
            if i % 4 in (1, 3):
                s.put(i * 3 + k, block(f), 0.07, 0.55, 0.7)
        if i % 4 == 2:  # drops
            for k in range(3):
                s.put(i * 3 + 1 + 0.33 * k, bars(pitch("e6") + (0, 7, 3)[k], 0.7), 0.05, 0.6 - 0.5 * k, 0.9)
    return s.done("grove", 2.4)


def drummer():
    """Gorogoro: great drums, low strings running, and a horn that will not share its umbrella."""
    a = ["a4:1.5 c5:.5 e5:2", "d5:.5 c5:.5 a4:1 e5:2", "f5:1.5 e5:.5 c5:2", "d5:1 b4:1 g4:2", "a4:1.5 c5:.5 e5:2", "a5:1 g5:.5 e5:.5 d5:1 c5:1", "c5:1 f5:1 a5:2", "g#5:2 e5:2"]
    b = ["c6:1.5 a5:.5 f5:2", "b5:1.5 g5:.5 d5:2", "g5:1 b5:1 e5:2", "c5:1 e5:1 a5:2", "f5:.5 g5:.5 a5:1 c6:2", "b5:1 a5:.5 g5:.5 d5:2", "e5:1 g#5:1 b5:1 d6:1", "c6:.5 b5:.5 g#5:1 e5:2"]
    ca = ["Am", "Am", "F", "G", "Am", "Am", "F", "E"]
    cb = ["F", "G", "Em", "Am", "F", "G", "E", "E"]
    chords = ["Am"] * 4 + ca + ca + cb + cb + ["Am", "G", "F", "E"]
    s = Song(148, 160, 11)
    tune(s, a, 4, 16, horns, 0.40, -0.1, 0.4, -12)
    tune(s, a, 4, 48, horns, 0.32, -0.1, 0.4, -12)
    tune(s, a, 4, 48, lambda n, d: pipe(n, d, 0.05), 0.25, 0.2, 0.4)
    tune(s, b, 4, 80, lambda n, d: bows(n, d, 0.05, 1.15), 0.30, 0.12, 0.45)
    tune(s, b, 4, 112, horns, 0.36, -0.1, 0.4, -12)
    tune(s, b, 4, 112, lambda n, d: bows(n, d, 0.05, 1.15), 0.22, 0.12, 0.45)
    for i, name in enumerate(chords):
        root, kind = chord(name)
        base = 24 + root % 12 + (12 if root % 12 < 4 else 0)
        run = (0, 0, 12, 0, 7, 0, 10 if kind[1] == 3 else 12, 7)
        for k in range(8):
            s.put(i * 4 + k * 0.5, low(base + run[k] - (12 if base + run[k] > 47 else 0), 0.26), 0.36 if k % 4 == 0 else 0.25, 0, 0.06)
            s.put(i * 4 + k * 0.5, string(base + 12 + run[k], 0.22, 0.8, 17), 0.16, 0.3, 0.12)
        if i >= 4:
            for n in near(root, kind, pitch("e4")):
                for k in (0, 1.5, 3):
                    s.put(i * 4 + k, bows(n, 0.35 * s.beat, 0.02, 1.2), 0.070, -0.35, 0.3)
        big = ((0, 1.0), (0.75, 0.45), (1.5, 0.8), (2.5, 0.9), (3, 0.5), (3.5, 0.65)) if i % 4 != 3 else ((0, 1.0), (0.5, 0.6), (1, 0.8), (1.5, 0.6), (2, 0.9), (2.5, 0.7), (3, 1.0), (3.25, 0.7), (3.5, 0.9), (3.75, 0.8))
        for k, g in big:
            s.put(i * 4 + k, drum(62 if k in (0, 2.5) else 84, 0.75), 0.50 * g, -0.15 if k in (0, 2.5) else 0.25, 0.30)
        for k in range(8):
            s.put(i * 4 + k * 0.5, block(1050 if k % 3 else 790, 0.06), 0.07 if k % 2 else 0.10, 0.5, 0.3)
        for k in (1, 3):
            s.put(i * 4 + k, hiss(0.20, 16, 71 + k), 0.13 if i >= 4 else 0.0, -0.1, 0.35)
        if i in (4, 20, 28):
            s.put(i * 4, hiss(2.2, 6, 90), 0.17, 0.0, 0.5)
    return s.done("drummer", 1.4)


PIECES = {"city": city, "meadow": meadow, "grove": grove, "drummer": drummer}
PACK = """import aud, sys
for a in sys.argv[sys.argv.index("--") + 1:]:
    aud.Sound(a).write(a[:-4] + ".ogg", 44100, aud.CHANNELS_STEREO, aud.FORMAT_S16, aud.CONTAINER_OGG, aud.CODEC_VORBIS, 128000)
"""

if __name__ == "__main__":
    blender = os.environ.get("BLENDER") or (sorted(glob.glob(r"C:\Program Files\Blender Foundation\*\blender.exe")) or ["blender"])[-1]
    with tempfile.TemporaryDirectory() as tmp:
        made = []
        for id_ in sys.argv[1:] or PIECES:
            name, x = PIECES[id_]()
            made.append(os.path.join(tmp, name + ".wav"))
            with wave.open(made[-1], "wb") as w:
                w.setnchannels(2)
                w.setsampwidth(2)
                w.setframerate(RATE)
                w.writeframes((x.T * 32767).astype("<i2").tobytes())
            print(name, "%.1f s, peak %.2f, loudness %.1f dB" % (x.shape[1] / RATE, np.abs(x).max(), 20 * np.log10(np.sqrt((x ** 2).mean()))))
        script = os.path.join(tmp, "pack.py")
        with open(script, "w") as f:
            f.write(PACK)
        subprocess.run([blender, "-b", "--factory-startup", "-P", script, "--", *made], check=True, stdout=subprocess.DEVNULL)
        os.makedirs("music", exist_ok=True)
        for wav in made:
            ogg = wav[:-4] + ".ogg"
            with open(ogg, "rb") as f, open("music/" + os.path.basename(ogg), "wb") as g:
                g.write(f.read())
            print("music/" + os.path.basename(ogg), os.path.getsize(ogg) // 1024, "KB")
