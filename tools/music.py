#!/usr/bin/env python3
"""Composes Lifehunt's music and writes it to music/*.ogg.
Original tunes, played by the FluidR3 GM instruments (MIT licence, Frank Wen).
Needs: fluidsynth, ffmpeg, pip install mido numpy. Change a theme below and run again,
or give track names to rebuild only those."""
import os, subprocess, sys, tempfile, wave
import numpy as np
import mido

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "music")
SF2 = "/usr/share/sounds/sf2/FluidR3_GM.sf2"
TPB = 480

SCALES = {"minor": [0,2,3,5,7,8,10], "dorian": [0,2,3,5,7,9,10], "phrygian": [0,1,3,5,7,8,10],
          "hijaz": [0,1,4,5,7,8,10], "double": [0,1,4,5,7,8,11], "harmonic": [0,2,3,5,7,8,11],
          "mixo": [0,2,4,5,7,9,10], "major": [0,2,4,5,7,9,11]}

# General MIDI programs
HARP, NYLON, DULCIMER, SITAR, KOTO, PIZZ, MUSICBOX = 46, 24, 15, 104, 107, 45, 10
STRINGS, SLOW, TREMOLO, CHOIR, OOHS = 48, 49, 44, 52, 53
CELLO, BASS, FIDDLE, VIOLA = 42, 43, 110, 41
FLUTE, RECORDER, PANFLUTE, SHAKU, OBOE, CORANGLAIS, BASSOON = 73, 74, 75, 77, 68, 69, 70
HORN, BRASS, TROMBONE, TUBA, PIPES = 60, 61, 57, 58, 109
TIMPANI, TAIKO, TUBULAR = 47, 116, 14

class Song:
    def __init__(self, bpm, root, scale, beats_bar=4, seed=1):
        self.bpm, self.root, self.scale, self.bar = bpm, root, SCALES[scale], beats_bar
        self.rng = np.random.default_rng(seed)
        self.parts = {}     # name: [channel, program, volume, pan, reverb, notes]
        self.bars = 0

    def part(self, name, program, vol=90, pan=64, verb=70, drums=False):
        if name not in self.parts:
            used = {p[0] for p in self.parts.values()}
            ch = 9 if drums else next(c for c in range(16) if c != 9 and c not in used)
            self.parts[name] = [ch, program, vol, pan, verb, []]
        return self.parts[name][5]

    def pitch(self, degree, octave=0):
        n = len(self.scale)
        return self.root + 12 * (octave + degree // n) + self.scale[degree % n]

    def note(self, part, at, dur, pitch, vel):
        human = self.rng.uniform(-0.012, 0.012)
        v = int(np.clip(vel + self.rng.integers(-6, 7), 1, 127))
        self.parts[part][5].append((max(0.0, at + human), dur, int(pitch), v))

    # ---- layers. `chords` is one scale degree per bar ----
    def pad(self, part, start, chords, octave=0, vel=62, spread=(0, 4, 9)):
        for i, c in enumerate(chords):
            for d in spread:
                self.note(part, (start + i) * self.bar, self.bar * 1.04, self.pitch(c + d, octave), vel)

    def bass(self, part, start, chords, pattern, octave=-2, vel=80):
        for i, c in enumerate(chords):
            for beat, dur, deg in pattern:
                self.note(part, (start + i) * self.bar + beat, dur, self.pitch(c + deg, octave), vel)

    def figure(self, part, start, chords, pattern, octave=0, vel=60):
        """A repeating figure that follows the chords. pattern: (beat, degree) pairs."""
        for i, c in enumerate(chords):
            for k, (beat, deg) in enumerate(pattern):
                self.note(part, (start + i) * self.bar + beat, 0.9, self.pitch(c + deg, octave), vel + (8 if k == 0 else 0))

    def tune(self, part, start, phrase, octave=1, vel=86, legato=0.96):
        """phrase: list of (degree or None for a rest, beats)."""
        at = start * self.bar
        for deg, dur in phrase:
            if deg is not None:
                accent = 8 if (at % self.bar) < 0.1 else 0
                self.note(part, at, dur * legato, self.pitch(deg, octave), vel + accent)
            at += dur

    def beat(self, part, start, bars, hits, fill_every=0):
        """hits: (beat, drum key or pitch, velocity)."""
        for i in range(bars):
            for beat, key, vel in hits:
                self.note(part, (start + i) * self.bar + beat, 0.3, key, vel)
            if fill_every and (i + 1) % fill_every == 0:
                for j in range(4):
                    self.note(part, (start + i + 1) * self.bar - 1 + j * 0.25, 0.25, hits[0][1], 60 + j * 14)

    # ---- output ----
    def midi(self, repeats, path):
        mid = mido.MidiFile(ticks_per_beat=TPB)
        meta = mido.MidiTrack(); mid.tracks.append(meta)
        meta.append(mido.MetaMessage("set_tempo", tempo=mido.bpm2tempo(self.bpm)))
        length = self.bars * self.bar
        for name, (ch, program, vol, pan, verb, notes) in self.parts.items():
            events = []
            for r in range(repeats):
                for at, dur, pitch, vel in notes:
                    a = int((at + r * length) * TPB); b = a + max(1, int(dur * TPB))
                    events.append((a, 1, pitch, vel)); events.append((b, 0, pitch, 0))
            end = int((repeats * length + 8) * TPB)
            events.append((end, 0, 0, 0))
            events.sort(key=lambda e: (e[0], e[1]))
            tr = mido.MidiTrack(); mid.tracks.append(tr)
            if ch != 9: tr.append(mido.Message("program_change", channel=ch, program=program))
            for cc, val in ((7, vol), (10, pan), (91, verb), (93, 20)):
                tr.append(mido.Message("control_change", channel=ch, control=cc, value=val))
            now = 0
            for tick, on, pitch, vel in events:
                tr.append(mido.Message("note_on" if on else "note_off", channel=ch, note=max(0, min(127, pitch)), velocity=vel, time=tick - now))
                now = tick
        mid.save(path)

def render(song, name, loop=True, level=0.16):
    with tempfile.TemporaryDirectory() as tmp:
        m, w = os.path.join(tmp, "a.mid"), os.path.join(tmp, "a.wav")
        song.midi(2 if loop else 1, m)
        subprocess.run(["fluidsynth", "-ni", "-q", "-g", "0.6", "-r", str(SR), "-o", "synth.reverb.room-size=0.75",
                        "-o", "synth.reverb.level=0.8", "-F", w, SF2, m], check=True, stdout=subprocess.DEVNULL)
        with wave.open(w) as f:
            a = np.frombuffer(f.readframes(f.getnframes()), "<i2").reshape(-1, 2).astype(float) / 32768
        if loop:
            # the second time through carries the echoes of the first, so it loops with no seam
            n = int(round(song.bars * song.bar * 60.0 / song.bpm * SR))
            a = a[n:2 * n]
        else:
            loud = np.nonzero(np.abs(a).max(axis=1) > 0.002)[0]
            a = a[:loud[-1] + 1]
        rms = np.sqrt(np.mean(a ** 2))
        a = a * (level / max(rms, 1e-6))
        a = np.tanh(a * 1.15) / 1.15 * 0.98      # soft limit the drum peaks
        with wave.open(w, "wb") as f:
            f.setnchannels(2); f.setsampwidth(2); f.setframerate(SR)
            f.writeframes((a * 32767).astype("<i2").tobytes())
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", w, "-c:a", "libvorbis", "-q:a", "2",
                        os.path.join(OUT, name + ".ogg")], check=True)
    print(name, round(len(a) / SR, 1), "s", flush=True)

# ---------------------------------------------------------------- melody making
def motif(rng, beats, shape, rhythms):
    """A two-bar idea: a rhythm, filled with steps around a shape."""
    r = rhythms[rng.integers(len(rhythms))]
    out, d, t = [], shape[0], 0.0
    for i, dur in enumerate(r):
        target = shape[min(len(shape) - 1, int(t / beats * len(shape)))]
        if i:
            step = int(np.sign(target - d)) * int(rng.integers(1, 3)) if target != d else int(rng.choice([-1, 1]))
            d += step
        out.append((d if dur > 0 else None, abs(dur)))
        t += abs(dur)
    return out

def theme(rng, bar, rhythms, shapes):
    """Sixteen bars: idea, answer, idea again, a climb, idea, and home."""
    two = bar * 2
    a = motif(rng, two, shapes[0], rhythms)
    b = motif(rng, two, shapes[1], rhythms)
    c = motif(rng, two, shapes[2], rhythms)
    def end(m, deg):
        return m[:-1] + [(deg, m[-1][1])]
    def up(m, k):
        return [(None if d is None else d + k, t) for d, t in m]
    return end(a, 4) + end(b, 1) + end(a, 4) + end(b, 0) + end(c, 7) + end(up(c, -1), 4) + end(a, 2) + end(b, 0)

SLOWR = [[3, 1, 2, 2], [2, 2, 3, 1], [4, 2, 1, 1], [1.5, .5, 2, 4], [2, 1, 1, 4]]
MIDR = [[1, 1, 2, 1, 1, 2], [1.5, .5, 1, 1, 3, 1], [2, .5, .5, 1, 2, 2], [1, .5, .5, 2, 1.5, .5, 2]]
FASTR = [[.5, .5, 1, .5, .5, 1, 1, 1, 2], [1, .5, .5, 1, 1, .5, .5, 1, 2], [.75, .25, 1, .75, .25, 1, 2, 2]]
JIG = [[1, .5, 1, .5, 1, .5, 1.5], [.5, .5, .5, 1, .5, 1.5, 1.5], [1.5, 1, .5, .5, .5, .5, 1.5]]
SHAPES = [[2, 4, 3, 1], [4, 6, 4, 2], [7, 9, 8, 7]]
LOWSHAPES = [[0, 2, 4, 2], [4, 3, 2, 0], [4, 7, 6, 4]]

# ---------------------------------------------------------------- the pieces
P1 = [0, 0, 5, 6, 0, 3, 4, 0]; P2 = [0, 6, 5, 4, 0, 6, 3, 0]; P3 = [0, 1, 0, 1, 3, 1, 6, 0]; P4 = [0, 6, 0, 6, 2, 3, 6, 0]

def explore(seed, bpm, root, scale, chords, lead, lead2, plucked, fig, drums, pad=SLOW, shapes=SHAPES, rhythms=MIDR,
            lead_oct=1, bassline=((0, 3.8, 0),), bar=4, drone=True, bells=False, lead_vel=82):
    s = Song(bpm, root, scale, bar, seed)
    s.bars = 32
    s.part("pad", pad, 62, 64, 90); s.part("bass", CELLO, 74, 56, 60); s.part("pluck", plucked, 82, 86, 70)
    s.part("lead", lead, 100, 44, 85); s.part("lead2", lead2, 86, 80, 85); s.part("choir", CHOIR, 52, 64, 110)
    s.part("drum", 0, 78, 64, 55, True)
    ch = chords * 4
    t = theme(s.rng, bar, rhythms, shapes)
    s.pad("pad", 0, ch, 0, 54)
    s.bass("bass", 0, ch, bassline, -2, 74)
    if drone:
        s.part("drone", BASS, 60, 64, 60)
        s.pad("drone", 0, [0] * 32, -2, 46, (0, 4))
    # 1-8 the harp alone, 9-24 the theme, 25-32 the second voice with choir
    s.figure("pluck", 0, ch, fig, 0, 58)
    s.tune("lead", 8, t, lead_oct, lead_vel)
    s.tune("lead2", 24, t[:len(t) // 2], lead_oct, lead_vel - 6)
    s.pad("choir", 24, ch[24:], 1, 40, (0, 4))
    if drums:
        s.beat("drum", 8, 24, drums, 8)
    if bells:
        s.part("bell", TUBULAR, 58, 90, 120)
        for b in range(0, 32, 4): s.note("bell", b * bar, bar, s.pitch(ch[b], 1), 52)
    return s

def battle(seed, bpm, root, scale, chords, lead, fig_inst, extra=CHOIR, drum_key=36, snare=41, bar=4, final=False):
    s = Song(bpm, root, scale, bar, seed)
    s.bars = 24 if not final else 32
    s.part("str", STRINGS, 92, 46, 50); s.part("low", BASS, 96, 64, 40); s.part("fig", fig_inst, 80, 84, 50)
    s.part("lead", lead, 108, 52, 70); s.part("brass", BRASS, 82, 76, 70); s.part("choir", extra, 74, 64, 100)
    s.part("taiko", TAIKO, 112, 64, 45); s.part("timp", TIMPANI, 104, 60, 55); s.part("drum", 0, 82, 64, 30, True)
    ch = (chords * 4)[:s.bars]
    stab = [(0, 0.3, 0), (0.5, 0.3, 0), (1, 0.3, 0), (1.5, 0.3, 4), (2, 0.3, 0), (2.5, 0.3, 0), (3, 0.3, 2), (3.5, 0.3, 1)]
    stab = [x for x in stab if x[0] < bar]
    s.bass("str", 0, ch, stab, -1, 84)
    s.bass("low", 0, ch, [(0, 1.4, 0), (1.5, 1.4, 0), (3, 0.9, 0)] if bar == 4 else [(0, 1.4, 0), (1.5, 1.4, 4)], -2, 96)
    s.figure("fig", 8, ch[8:], [(i * 0.5, d) for i, d in enumerate([0, 4, 7, 4, 2, 4, 7, 9][:bar * 2])], 0, 56)
    t = theme(s.rng, bar, FASTR if bar == 4 else JIG, SHAPES)
    s.tune("lead", 4, t[:len(t) if final else len(t)], 1, 98, 0.92) if s.bars >= 20 else None
    for i in range(0, s.bars, 2):     # brass punches on the change
        for d in (0, 4): s.note("brass", i * bar, 0.8, s.pitch(ch[i] + d, -1), 92)
    s.pad("choir", 8, ch[8:], 0, 70, (0, 4, 7))
    for i in range(s.bars):
        t0 = i * bar
        for beat, v in ((0, 118), (0.75, 70), (1.5, 96), (2, 108), (3, 92), (3.5, 74)):
            if beat < bar: s.note("taiko", t0 + beat, 0.4, s.pitch(0, -2), v)
        if i % 4 == 3:
            for j in range(8): s.note("timp", t0 + bar - 2 + j * 0.25, 0.25, s.pitch(ch[i], -2), 58 + j * 9)
        for j in range(int(bar * 2)):
            s.note("drum", t0 + j * 0.5, 0.2, 70, 44 if j % 2 else 66)   # shaker
        for beat in (1, 3):
            if beat < bar: s.note("drum", t0 + beat, 0.2, snare, 80)
    if final:
        s.part("bell", TUBULAR, 76, 64, 110)
        for i in range(0, s.bars, 2): s.note("bell", i * bar, bar, s.pitch(ch[i], 0), 84)
        s.tune("brass", 16, t[:len(t)], 0, 80)
    return s

ARP = [(0, 0), (0.5, 4), (1, 7), (1.5, 9), (2, 7), (2.5, 4), (3, 2), (3.5, 4)]
SPARSE = [(0, 0), (1.5, 4), (2, 7), (3.5, 2)]
OUD = [(0, 0), (0.75, 1), (1.5, 2), (2, 4), (2.75, 2), (3.5, 1)]
ROLL = [(0, 0), (0.5, 2), (1, 4), (1.5, 7), (2, 4), (2.5, 2)]
DRIVE = [(0, 0), (0.5, 0), (1, 4), (1.5, 0), (2, 2), (2.5, 0), (3, 4), (3.5, 2)]
FRAME = [(0, 41, 84), (1.5, 45, 56), (2, 41, 70), (3, 45, 62), (3.5, 45, 40)]
DARBUKA = [(0, 64, 92), (0.5, 60, 56), (1, 60, 50), (1.5, 64, 70), (2, 61, 66), (2.5, 60, 44), (3, 61, 72), (3.5, 54, 50)]
BODHRAN = [(0, 41, 90), (0.5, 45, 44), (1, 45, 52), (1.5, 41, 72), (2, 45, 44), (2.5, 45, 56)]
WAR = [(0, 36, 96), (0.75, 36, 56), (2, 41, 84), (3, 45, 64), (3.5, 45, 48)]
SOFT = [(0, 41, 52), (2, 45, 36)]

def title():
    s = Song(58, 50, "minor", 4, 5); s.bars = 24
    s.part("pad", SLOW, 84, 64, 100); s.part("choir", CHOIR, 74, 64, 120); s.part("harp", HARP, 80, 84, 90)
    s.part("horn", HORN, 92, 46, 100); s.part("solo", CELLO, 104, 60, 90); s.part("bass", BASS, 80, 64, 70)
    s.part("timp", TIMPANI, 90, 64, 90)
    ch = [0, 0, 5, 3, 0, 6, 5, 4] * 3
    s.pad("pad", 0, ch, 0, 58); s.bass("bass", 0, ch, [(0, 4, 0)], -2, 70)
    main = [(0, 3), (1, 1), (2, 2), (4, 2), (3, 3), (2, 1), (1, 4), (None, 0), (0, 3), (2, 1), (5, 4), (4, 4),
            (7, 3), (6, 1), (5, 2), (3, 2), (4, 6), (2, 2), (1, 2), (2, 1), (1, 1), (0, 4)]
    s.tune("solo", 0, main[:12], 0, 84, 1.0)
    s.figure("harp", 8, ch[8:], [(i * 0.5, d) for i, d in enumerate([0, 4, 7, 9, 11, 9, 7, 4])], 0, 48)
    s.tune("horn", 8, main, 0, 82, 1.0)
    s.pad("choir", 16, ch[16:], 0, 66, (0, 4, 7))
    s.tune("solo", 16, main[:12], 1, 74, 1.0)
    for i in range(8, 24, 4): s.note("timp", i * 4, 2, s.pitch(0, -2), 84)
    return s

def village():
    s = explore(7, 84, 50, "mixo", [0, 0, 3, 0, 6, 3, 4, 0], FLUTE, FIDDLE, NYLON, ARP, SOFT, STRINGS, rhythms=MIDR, drone=False)
    return s

def sting(kind):
    if kind == "victory":
        s = Song(96, 50, "major", 4, 3); s.bars = 2
        s.part("brass", BRASS, 100, 56, 90); s.part("str", STRINGS, 90, 74, 90); s.part("timp", TIMPANI, 100, 64, 80); s.part("harp", HARP, 90, 84, 90)
        s.tune("brass", 0, [(0, .5), (0, .25), (2, .25), (4, 1), (3, .5), (4, .5), (7, 4)], 0, 100)
        s.pad("str", 0, [0, 0], 0, 68, (0, 2, 4))
        for i, d in enumerate([0, 2, 4, 7, 9, 11, 14]): s.note("harp", 3 + i * 0.14, 2, s.pitch(d, 0), 74)
        for at, v in ((0, 100), (1, 70), (2, 80), (3, 112)): s.note("timp", at, 1.5, s.pitch(0, -2), v)
    else:
        s = Song(56, 48, "phrygian", 4, 4); s.bars = 2
        s.part("choir", CHOIR, 90, 64, 120); s.part("cello", CELLO, 104, 56, 100); s.part("bell", TUBULAR, 80, 72, 120); s.part("timp", TIMPANI, 96, 64, 90)
        s.pad("choir", 0, [0], -0, 70, (0, 2, 4))
        s.tune("cello", 0, [(4, 1), (3, 1), (1, 1), (0, 3)], -1, 92, 1.0)
        s.note("bell", 0, 4, s.pitch(0, 0), 84); s.note("timp", 0, 3, s.pitch(0, -2), 96)
    return s

def hunt():
    s = explore(377, 100, 48, "dorian", [0, 0, 6, 0, 3, 0, 6, 4], CORANGLAIS, HORN, PIZZ, DRIVE, WAR, TREMOLO, LOWSHAPES, lead_oct=0)
    return s

PIECES = {
    "title": title, "village": village, "hunt": hunt,
    # Act 1, the Greek underworld: lyre and reed pipe
    "act1": lambda: explore(21, 66, 52, "phrygian", P3, OBOE, CORANGLAIS, HARP, SPARSE, None, rhythms=SLOWR, bells=True),
    "act1b": lambda: explore(22, 74, 50, "dorian", P4, PANFLUTE, OBOE, HARP, ARP, SOFT, shapes=SHAPES),
    # Act 2, the frozen north: horns, cellos and hand drums
    "act2": lambda: explore(34, 72, 47, "minor", P1, HORN, VIOLA, NYLON, SPARSE, FRAME, shapes=LOWSHAPES, rhythms=SLOWR, lead_oct=0, lead_vel=90),
    "act2b": lambda: explore(35, 88, 45, "dorian", P2, CELLO, HORN, DULCIMER, DRIVE, FRAME, TREMOLO, LOWSHAPES, lead_oct=1, lead_vel=92),
    # Act 3, the Duat: ney, oud and darbuka
    "act3": lambda: explore(55, 84, 50, "hijaz", P3, SHAKU, SITAR, NYLON, OUD, DARBUKA),
    "act3b": lambda: explore(56, 70, 47, "double", P3, PANFLUTE, CORANGLAIS, KOTO, OUD, DARBUKA, TREMOLO, rhythms=SLOWR),
    # Act 4, the Otherworld: whistle, fiddle and harp in six-eight
    "act4": lambda: explore(89, 132, 50, "dorian", P4, RECORDER, FIDDLE, HARP, ROLL, BODHRAN, rhythms=JIG, bar=3, bassline=((0, 2.8, 0),)),
    "act4b": lambda: explore(90, 104, 52, "minor", P2, FIDDLE, PIPES, HARP, ROLL, BODHRAN, rhythms=JIG, bar=3, bassline=((0, 2.8, 0),), bells=True),
    # Act 5, Ragnarok: brass, choir and war drums
    "act5": lambda: explore(144, 76, 44, "phrygian", P3, TROMBONE, HORN, PIZZ, DRIVE, WAR, TREMOLO, LOWSHAPES, lead_oct=1, lead_vel=90),
    "act5b": lambda: explore(145, 90, 46, "harmonic", P1, HORN, BRASS, DULCIMER, DRIVE, WAR, STRINGS, lead_oct=0, lead_vel=92, bells=True),
    "boss1": lambda: battle(233, 132, 50, "phrygian", P3, OBOE, HARP),
    "boss2": lambda: battle(234, 126, 47, "minor", P1, HORN, VIOLA, snare=45),
    "boss3": lambda: battle(235, 138, 50, "hijaz", P3, SITAR, NYLON, OOHS, snare=61),
    "boss4": lambda: battle(236, 168, 50, "dorian", P4, FIDDLE, HARP, bar=3),
    "boss5": lambda: battle(237, 144, 45, "harmonic", P2, TROMBONE, TREMOLO),
    "final": lambda: battle(999, 150, 45, "harmonic", P1, BRASS, TREMOLO, final=True),
}
ONCE = {"victory": lambda: sting("victory"), "death": lambda: sting("death")}

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for n in sys.argv[1:] or list(PIECES) + list(ONCE):
        if n in PIECES: render(PIECES[n](), n, True, 0.13 if n.startswith(("act", "village", "title")) else 0.16)
        else: render(ONCE[n](), n, False, 0.13)
