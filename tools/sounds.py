#!/usr/bin/env python3
"""Makes Lifehunt's sound effects (sfx/*.ogg) and ambience loops (sfx/amb_*.ogg).
Everything is synthesised here; needs numpy, scipy and ffmpeg."""
import os, subprocess, tempfile, wave
import numpy as np
from scipy.signal import butter, sosfilt

SR = 32000
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "sfx")

def T(d): return np.arange(int(d * SR)) / SR
def noise(rng, d): return rng.uniform(-1, 1, int(d * SR))
def bp(x, lo, hi): return sosfilt(butter(2, [lo, hi], "bandpass", fs=SR, output="sos"), x)
def lp(x, f): return sosfilt(butter(2, f, "lowpass", fs=SR, output="sos"), x)
def hp(x, f): return sosfilt(butter(2, f, "highpass", fs=SR, output="sos"), x)
def decay(d, k): return np.exp(-T(d) * k)
def swell(d, peak=0.3, sharp=2.0):
    x = T(d) / d
    return np.where(x < peak, x / peak, np.clip(1 - (x - peak) / (1 - peak), 0, 1)) ** sharp
def sweep(d, a, b): return np.sin(2 * np.pi * np.cumsum(np.geomspace(a, b, int(d * SR))) / SR)

def mix(*layers):
    n = max(len(x) + int(at * SR) for at, x in layers)
    out = np.zeros(n)
    for at, x in layers:
        i = int(at * SR); out[i:i + len(x)] += x
    return out

def room(x, rng, length=0.35, wet=0.22):
    """A short stone-room echo."""
    ir = noise(rng, length) * decay(length, 14)
    ir[:int(0.012 * SR)] = 0
    tail = lp(np.convolve(x, ir), 3500)
    tail *= np.max(np.abs(x)) / max(1e-6, np.max(np.abs(tail)))
    out = tail * wet
    out[:len(x)] += x
    return out

def whoosh(rng, d, lo, hi, peak=0.45):
    n = int(d * SR); x = noise(rng, d); out = np.zeros(n)
    step = 256
    for i in range(0, n, step):
        k = i / n
        f = lo + (hi - lo) * np.sin(np.pi * k)
        out[i:i + step] = bp(x[max(0, i - 512):i + step], f * 0.7, f * 1.4)[-len(x[i:i + step]):]
    return out * swell(d, peak, 1.5)

def thud(f, d, k=22): return sweep(d, f * 2.2, f) * decay(d, k)
def crunch(rng, d, f, k=40): return bp(noise(rng, d), f * 0.6, f * 1.8) * decay(d, k)
def ping(f, d, k=9, partials=((1, 1), (2.76, 0.45), (5.4, 0.2), (8.9, 0.08))):
    return sum(v * np.sin(2 * np.pi * f * m * T(d)) * decay(d, k * (1 + 0.5 * m)) for m, v in partials if f * m < SR / 2)

def growl(rng, d, f, rough=30):
    t = T(d)
    pitch = f * (1 + 0.25 * np.exp(-t * 3)) * (1 + 0.04 * lp(noise(rng, d), 20) * 6)
    ph = 2 * np.pi * np.cumsum(pitch) / SR
    saw = sum(np.sin(k * ph) / k for k in range(1, 18))
    am = 0.65 + 0.35 * np.sin(2 * np.pi * rough * t + 3 * lp(noise(rng, d), 8))
    voice = bp(saw * am, 180, 700) * 1.6 + bp(saw, 900, 1600) * 0.5 + lp(noise(rng, d), 500) * 0.4
    return voice * swell(d, 0.18, 1.2)

def step(rng, kind):
    if kind == "snow":
        x = mix((0, crunch(rng, 0.09, 2600, 38)), (0.035, crunch(rng, 0.08, 1800, 45) * 0.8))
        return mix((0, x), (0, thud(70, 0.06, 60) * 0.35))
    if kind == "soft":
        return mix((0, lp(noise(rng, 0.09), 900) * decay(0.09, 45)), (0, thud(80, 0.07, 55) * 0.5))
    return mix((0, crunch(rng, 0.045, 1400, 110) * 0.8), (0, thud(110, 0.06, 70) * 0.6), (0.012, crunch(rng, 0.03, 4000, 130) * 0.25))

def sounds(name, rng):
    r = lambda a, b: rng.uniform(a, b)
    if name == "swing": return whoosh(rng, r(.16, .2), r(300, 450), r(2200, 3000))
    if name == "hit": return room(mix((0, thud(r(75, 100), .14, 26)), (0, crunch(rng, .09, r(900, 1600), 48) * 1.3), (0, crunch(rng, .02, 4500, 160) * 0.6)), rng, .2, .15)
    if name == "hurt": return mix((0, thud(r(60, 75), .25, 14)), (0, growl(rng, .22, r(120, 150), 55) * 0.6), (0, crunch(rng, .06, 700, 50) * 0.7))
    if name == "dodge": return mix((0, whoosh(rng, .24, 200, r(1400, 1800), .35)), (0.14, lp(noise(rng, .1), 700) * decay(.1, 35) * 0.6))
    if name == "pickup": return room(mix((0, ping(1568 * r(.99, 1.01), .35, 8)), (0.05, ping(2349, .3, 10) * 0.7)), rng, .3, .2)
    if name == "drop": return room(mix(*[(i * .07, ping(f, .7, 4)) for i, f in enumerate((1047, 1319, 1568, 2093))]), rng, .5, .3)
    if name == "flask":
        gulps = [(i * .11, sweep(.08, r(220, 300), r(520, 700)) * swell(.08, .3, 1)) for i in range(3)]
        return mix((0, crunch(rng, .04, 3000, 90) * 0.4), *gulps, (0.35, ping(880, .4, 7) * 0.25))
    if name == "level":
        chord = [(i * .09, ping(f, 1.4, 2.2, ((1, 1), (2, .5), (3, .25), (4.2, .1)))) for i, f in enumerate((294, 440, 587, 740, 880))]
        return room(mix(*chord, (0, whoosh(rng, .7, 500, 5000, .7) * 0.5), (0.36, thud(73, .9, 4) * 0.8)), rng, .8, .35)
    if name == "boss": return room(mix((0, growl(rng, 1.5, r(62, 72), 24) * 1.1), (0, thud(38, 1.2, 3.5)), (0.05, lp(noise(rng, 1.2), 160) * swell(1.2, .2) * 2)), rng, .9, .4)
    if name == "die": return room(mix((0, growl(rng, r(.3, .42), r(130, 210), r(35, 55)) * 0.9), (0.12, thud(65, .2, 20) * 0.8), (0.12, crunch(rng, .12, 800, 30) * 0.6)), rng, .3, .2)
    if name == "die_big": return room(mix((0, growl(rng, 1.3, r(75, 90), 28)), (0.7, thud(40, .8, 6) * 1.3), (0.7, crunch(rng, .5, 400, 9))), rng, 1.0, .4)
    if name == "slam": return room(mix((0, thud(42, .6, 7) * 1.4), (0, crunch(rng, .3, 500, 14)), (0.03, crunch(rng, .4, 1800, 11) * 0.45)), rng, .6, .3)
    if name == "cast_phys": return mix((0, whoosh(rng, .2, 500, 2500, .25)), (0, thud(150, .1, 35) * 0.6))
    if name == "cast_fire":
        crackle = hp(noise(rng, .55), 1500) * (rng.uniform(0, 1, int(.55 * SR)) > .985) * 3
        return room(mix((0, lp(noise(rng, .55), 1100) * swell(.55, .15, 1.3) * 1.8), (0, whoosh(rng, .4, 150, 900, .2)), (0.05, crackle * decay(.55, 6))), rng, .3, .2)
    if name == "cast_cold":
        shards = [(r(0, .18), ping(r(2200, 5200), .25, 18) * r(.2, .5)) for _ in range(9)]
        return room(mix((0, whoosh(rng, .35, 1500, 6000, .2) * 0.8), *shards), rng, .4, .35)
    if name == "cast_light":
        arcs = [(r(0, .14), hp(noise(rng, .03), 2500) * decay(.03, 90) * r(.6, 1.4)) for _ in range(10)]
        return room(mix((0, sweep(.18, 1800, 180) * decay(.18, 16) * 0.5), *arcs), rng, .3, .25)
    if name == "cast_chaos":
        t = T(.5)
        hum = np.sin(2 * np.pi * 98 * t + 4 * np.sin(2 * np.pi * 13 * t)) + 0.6 * np.sin(2 * np.pi * 147.5 * t + 3 * np.sin(2 * np.pi * 7 * t))
        return room(mix((0, hum * swell(.5, .2, 1.4) * 0.8), (0, whoosh(rng, .5, 200, 1200, .7) * 0.7)), rng, .5, .35)
    if name == "ui": return mix((0, crunch(rng, .02, 2500, 200)), (0, ping(1200, .06, 50) * 0.3))
    if name.startswith("step_"): return step(rng, name[5:])
    raise ValueError(name)

#  name: (variations, loudness)
SFX = {"swing": (3, .45), "hit": (4, .75), "hurt": (3, .8), "dodge": (2, .45), "pickup": (1, .4), "drop": (1, .5), "flask": (1, .55),
       "level": (1, .8), "boss": (2, .9), "die": (4, .55), "die_big": (1, .95), "slam": (3, .9), "cast_phys": (2, .5), "cast_fire": (2, .65),
       "cast_cold": (2, .5), "cast_light": (2, .55), "cast_chaos": (2, .55), "ui": (1, .3), "step_stone": (4, .28), "step_snow": (4, .28), "step_soft": (4, .3)}

# ---------- ambience: long quiet loops ----------
def loop_noise(rng, secs, lo, hi):
    n = int(secs * SR); f = np.fft.rfftfreq(n, 1 / SR)
    shape = 1 / (1 + (lo / np.maximum(f, 1)) ** 4) / (1 + (f / hi) ** 4)
    x = np.fft.irfft(shape * np.exp(2j * np.pi * rng.uniform(0, 1, len(f))), n)
    return x / np.max(np.abs(x))

def slow(rng, secs, rate):
    """A wandering 0..1 curve that loops."""
    n = int(secs * SR); t = np.arange(n) / n
    y = sum(np.sin(2 * np.pi * (k * t + rng.uniform())) / k ** 0.5 for k in range(1, int(secs * rate) + 2))
    return (y - y.min()) / (y.max() - y.min())

def scatter(out, rng, count, make):
    for _ in range(count):
        x = make(); i = rng.integers(0, len(out))
        np.add.at(out, (i + np.arange(len(x))) % len(out), x)

def ambience(kind, rng):
    s = 24.0
    r = lambda a, b: rng.uniform(a, b)
    if kind == "wind":
        x = loop_noise(rng, s, 150, 600) * (0.25 + slow(rng, s, .2) ** 2) + loop_noise(rng, s, 700, 1400) * slow(rng, s, .3) ** 4 * 0.5
    elif kind == "cave":
        x = loop_noise(rng, s, 40, 180) * 0.5 * (0.5 + slow(rng, s, .15))
        scatter(x, rng, 16, lambda: room(sweep(.07, r(700, 1200), r(1500, 2400)) * decay(.07, 45) * r(.15, .5), rng, .9, .9))
    elif kind == "fire":
        x = loop_noise(rng, s, 60, 400) * (0.45 + slow(rng, s, .4) * 0.6)
        scatter(x, rng, 260, lambda: hp(noise(rng, .012), 1200) * decay(.012, 260) * r(.1, .7) ** 1.5)
    elif kind == "water":
        x = loop_noise(rng, s, 300, 1800) * (0.3 + slow(rng, s, .5) * 0.4) * 0.6 + loop_noise(rng, s, 60, 200) * 0.3
        scatter(x, rng, 90, lambda: sweep(.05, r(300, 700), r(800, 1600)) * swell(.05, .3, 1) * r(.03, .12))
    elif kind == "night":
        x = loop_noise(rng, s, 120, 500) * (0.2 + slow(rng, s, .2) ** 2 * 0.7)
        hoot = lambda: mix((0, sweep(.35, 420, 390) * swell(.35, .3, 1) * .2), (.5, sweep(.6, 400, 360) * swell(.6, .2, 1) * .22))
        scatter(x, rng, 3, lambda: room(hoot(), rng, 1.0, .8))
        scatter(x, rng, 40, lambda: mix(*[(i * .05, ping(4200, .03, 60, ((1, 1),)) * .05) for i in range(4)]))
    return x

def save(x, name, peak, q=2):
    x = x / max(1e-6, np.max(np.abs(x))) * peak
    with tempfile.NamedTemporaryFile(suffix=".wav") as tmp:
        with wave.open(tmp.name, "wb") as w:
            w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
            w.writeframes((x * 32000).astype("<i2").tobytes())
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp.name, "-c:a", "libvorbis", "-q:a", str(q),
                        os.path.join(OUT, name + ".ogg")], check=True)

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for i, (name, (count, vol)) in enumerate(SFX.items()):
        for k in range(count):
            x = sounds(name, np.random.default_rng(i * 100 + k + 1))
            fade = min(len(x), int(.01 * SR)); x[-fade:] *= np.linspace(1, 0, fade)
            save(x, "%s_%d" % (name, k), vol, 4)
    for i, kind in enumerate(("wind", "cave", "fire", "water", "night")):
        save(ambience(kind, np.random.default_rng(900 + i)), "amb_" + kind, 0.5)
    print("done", len(os.listdir(OUT)))
