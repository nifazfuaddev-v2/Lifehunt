#!/usr/bin/env python3
"""Composes Lifehunt's music and writes it to music/*.ogg. Original tunes, synthesised
from scratch (needs numpy and ffmpeg). Change a theme below and run again."""
import os, subprocess, tempfile, wave
import numpy as np

SR = 32000
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "music")

def hz(semi):  # semitones above D3
    return 146.83 * 2 ** (semi / 12.0)

def env(n, attack, release):
    e = np.ones(n)
    a, r = min(n, int(attack * SR)), min(n, int(release * SR))
    if a: e[:a] = np.linspace(0, 1, a)
    if r: e[n - r:] *= np.linspace(1, 0, r)
    return e

def pluck(f, dur, rng, bright=0.5):
    """A plucked string (Karplus-Strong), like a dotara."""
    n, p = int(dur * SR), max(2, int(SR / f))
    buf = rng.uniform(-1, 1, p)
    buf = bright * buf + (1 - bright) * np.convolve(buf, np.ones(5) / 5, "same")
    out = np.empty(n)
    for start in range(0, n, p):
        m = min(p, n - start)
        out[start:start + m] = buf[:m]
        buf = 0.996 * 0.5 * (buf + np.roll(buf, 1))
    return out * env(n, 0.002, 0.08)

def flute(f, dur, rng, slide=None):
    """A bamboo flute with breath, vibrato and a glide from the last note."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    pitch = np.full(n, f)
    if slide:
        g = min(n, int(0.09 * SR))
        pitch[:g] = np.linspace(slide, f, g)
    pitch *= 1 + 0.007 * np.sin(2 * np.pi * 5.2 * t) * np.clip(t * 2.5, 0, 1)
    ph = 2 * np.pi * np.cumsum(pitch) / SR
    tone = np.sin(ph) + 0.22 * np.sin(2 * ph) + 0.07 * np.sin(3 * ph)
    breath = np.convolve(rng.uniform(-1, 1, n), np.ones(12) / 12, "same") * np.sin(ph)
    return (tone + breath * 0.5) * env(n, 0.09, 0.18)

def drone(semi, dur):
    t = np.arange(int(dur * SR)) / SR
    out = np.zeros(len(t))
    for i, (s, v) in enumerate([(semi - 12, 1.0), (semi - 5, 0.55), (semi, 0.45)]):
        f = hz(s)
        for k in range(1, 7):
            swell = 0.6 + 0.4 * np.sin(2 * np.pi * (0.07 + 0.031 * k + 0.013 * i) * t + k * 1.7)
            out += v / k ** 1.5 * swell * np.sin(2 * np.pi * f * k * 1.001 ** i * t)
    return out / 3.0

def bell(f, dur):
    t = np.arange(int(dur * SR)) / SR
    out = sum(v * np.sin(2 * np.pi * f * m * t) * np.exp(-t * d) for m, v, d in
              [(1, 1, 1.6), (2.76, 0.5, 2.8), (5.4, 0.2, 5.0)])
    return out * env(len(t), 0.003, 0.1)

def drum(kind, rng):
    if kind == "low":   # the deep side of a dhol
        t = np.arange(int(0.45 * SR)) / SR
        return np.sin(2 * np.pi * np.cumsum(55 + 70 * np.exp(-t * 30)) / SR) * np.exp(-t * 9)
    if kind == "high":  # the stick side
        t = np.arange(int(0.18 * SR)) / SR
        return (0.5 * rng.uniform(-1, 1, len(t)) + np.sin(2 * np.pi * 330 * t)) * np.exp(-t * 32) * 0.7
    t = np.arange(int(0.07 * SR)) / SR  # shaker
    n = rng.uniform(-1, 1, len(t))
    return (n - np.roll(n, 1)) * np.exp(-t * 55) * 0.35

class Loop:
    def __init__(self, seconds):
        self.n = int(seconds * SR)
        self.a = np.zeros((self.n, 2))

    def add(self, at, sound, vol, pan=0.0):
        """Anything running past the end wraps to the start, so the loop has no seam."""
        i = (int(at * SR) + np.arange(len(sound))) % self.n
        np.add.at(self.a[:, 0], i, sound * vol * (1 - max(0, pan)))
        np.add.at(self.a[:, 1], i, sound * vol * (1 + min(0, pan)))

    def echo(self, delay, gain):
        for k in (1, 2, 3):
            self.a += np.roll(self.a[:, ::-1] if k % 2 else self.a, int(delay * k * SR), axis=0) * gain ** k

def melody(rng, scale, beats, start=0):
    """A phrase that wanders the scale in small steps and comes to rest."""
    notes, deg, left = [], start, beats
    while left > 0:
        d = min(left, float(rng.choice([0.5, 1, 1, 1.5, 2])))
        if left - d <= 0: deg = int(rng.choice([0, 0, len(scale) // 2 + 1]))
        notes.append((deg, d))
        left -= d
        deg = int(np.clip(deg + rng.choice([-2, -1, -1, 1, 1, 2, 3]), -3, len(scale) + 3))
    return notes

def note(scale, deg):
    return scale[deg % len(scale)] + 12 * (deg // len(scale))

def compose(name, seed, bpm, scale, bars=12, root=0, lead="flute", lead_vol=0.22, drone_vol=0.10,
            pluck_pattern=None, drums=None, bells=0.0, pluck_vol=0.16, echo=0.18):
    rng = np.random.default_rng(seed)
    beat = 60.0 / bpm
    loop = Loop(bars * 4 * beat)
    d = drone(root, loop.n / SR + 2.0)
    k = 2 * SR
    d[:k] = d[:k] * np.linspace(0, 1, k) + d[-k:] * np.linspace(1, 0, k)  # crossfade the seam
    loop.add(0, d[:loop.n], drone_vol)
    # question, answer, question, new answer: two bars each
    a = melody(rng, scale, 7)
    b = melody(rng, scale, 7, 2)
    c = melody(rng, scale, 7, len(scale))
    form = [a, b, a, c, b, a]
    last = None
    for i, phrase in enumerate(form[:bars // 2]):
        at = i * 8 * beat
        for deg, dur in phrase:
            f = hz(note(scale, deg) + root + 12)
            if lead == "flute":
                loop.add(at, flute(f, dur * beat * 1.05, rng, last), lead_vol, -0.2)
            else:
                loop.add(at, pluck(f, dur * beat + 0.5, rng, 0.7), lead_vol * 1.6, -0.2)
            last = f
            at += dur * beat
    for bar in range(bars):
        t = bar * 4 * beat
        shift = [0, 0, 0, 3, 1, 0][(bar // 2) % 6] if pluck_pattern else 0
        for when, deg in (pluck_pattern or []):
            loop.add(t + when * beat, pluck(hz(note(scale, deg + shift) + root), 1.2, rng), pluck_vol, 0.35)
        for when, kind, vol in (drums or []):
            loop.add(t + when * beat, drum(kind, rng), vol * rng.uniform(0.85, 1.0), 0.1 if kind == "high" else 0.0)
        if rng.random() < bells:
            loop.add(t + float(rng.integers(0, 8)) * beat / 2,
                     bell(hz(note(scale, int(rng.integers(0, 8))) + root + 24), 2.5), 0.07, float(rng.uniform(-0.6, 0.6)))
    loop.echo(beat * 0.75, echo)
    out = loop.a / np.max(np.abs(loop.a)) * 0.8
    with tempfile.NamedTemporaryFile(suffix=".wav") as tmp:
        with wave.open(tmp.name, "wb") as w:
            w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
            w.writeframes((out * 32767).astype("<i2").tobytes())
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp.name, "-c:a", "libvorbis", "-q:a", "2",
                        os.path.join(OUT, name + ".ogg")], check=True)
    print(name, round(loop.n / SR, 1), "s")

KHAMAJ = [0, 2, 4, 5, 7, 9, 10]
PENTA = [0, 2, 4, 7, 9]
KAFI = [0, 2, 3, 5, 7, 9, 10]
BHAIRAVI = [0, 1, 3, 5, 7, 8, 10]
BHAIRAV = [0, 1, 4, 5, 7, 8, 11]
BHUPALI = [0, 2, 4, 7, 9]

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    compose("village", 7, 84, KHAMAJ, lead="flute", pluck_pattern=[(0, 0), (1, 2), (1.5, 4), (2, 2), (3, 4)],
            drums=[(0, "low", .16), (2, "high", .07), (3, "low", .10)])
    compose("act1", 21, 66, PENTA, pluck_pattern=[(0, 0), (1.5, 2), (2.5, 3)], bells=0.15, echo=0.28)
    compose("act2", 34, 96, KAFI, root=2, lead="pluck", pluck_pattern=[(0, 0), (0.5, 0), (1.5, 4), (2, 2), (3, 4), (3.5, 2)],
            drums=[(0, "low", .2), (1.5, "high", .09), (2, "low", .12), (3, "high", .11), (3.5, "high", .06)])
    compose("act3", 55, 58, BHAIRAV, root=-3, bars=10, lead_vol=0.17, drone_vol=0.15, pluck_pattern=[(0, 0), (2, 4)],
            bells=0.55, echo=0.36, drums=[(0, "low", .11)])
    compose("act4", 89, 72, BHUPALI, root=5, lead_vol=0.2, bells=0.45, echo=0.34, pluck_pattern=[(0, 0), (1, 3), (2, 2)])
    compose("act5", 144, 70, BHAIRAVI, root=-4, drone_vol=0.17, lead_vol=0.2, pluck_pattern=[(0, 0), (0.75, 1), (2, 0), (2.75, 4)],
            drums=[(0, "low", .3), (0.75, "low", .18), (2, "low", .24), (3, "high", .08)], bells=0.2)
    compose("boss", 233, 138, BHAIRAVI, lead="flute", lead_vol=0.2, pluck_vol=0.2,
            pluck_pattern=[(0, 0), (0.5, 0), (1, 4), (1.5, 0), (2, 1), (2.5, 0), (3, 4), (3.5, 3)],
            drums=[(0, "low", .34), (0.75, "high", .12), (1.5, "low", .2), (2, "low", .3), (2.5, "high", .12),
                   (3, "high", .16), (3.5, "high", .12)] + [(i / 2, "shake", .14) for i in range(8)], echo=0.1)
    compose("hunt", 377, 100, KAFI, root=-2, lead_vol=0.18, pluck_pattern=[(0, 0), (1.5, 0), (2, 4), (3.5, 3)],
            drums=[(0, "low", .3), (0.5, "low", .14), (2, "high", .08)] + [(i / 2 + .25, "shake", .08) for i in range(8)],
            bells=0.15)
