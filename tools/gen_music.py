#!/usr/bin/env python3
"""Makes MiniVerse's background music: light electronic loops, one for the menus and one per game type.

Run from the project folder:  python tools/gen_music.py          (all tracks, a few minutes, no extra packages)
                              python tools/gen_music.py puzzle   (only that track)

All music here is original, written as data in TRACKS below and synthesized from scratch (no samples).
It writes assets/music/<id>.wav: 32 kHz stereo, 16-bit, with a "smpl" loop chunk. Each file loops seamlessly:
the echoes and reverb that ring past the end are folded back onto the start.

Track ids match main.gd: "menu", then the Library's game types "arcade", "puzzle", "reflex" and "strategy".
Rhythm Rush has its own songs and plays no background music.
"""
import math, os, random, struct, sys, wave

RATE = 32000
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
OUT = os.path.join(ROOT, "assets", "music")
TARGET_RMS, PEAK = 0.13, 0.80
TAIL_SECONDS = 5.0
TAU = 2 * math.pi

SCALES = {
    "major": (0, 2, 4, 5, 7, 9, 11),
    "minor": (0, 2, 3, 5, 7, 8, 10),
    "dorian": (0, 2, 3, 5, 7, 9, 10),
}
CHORD_SHAPES = {"M": (0, 4, 7), "m": (0, 3, 7), "M7": (0, 4, 7, 11), "m7": (0, 3, 7, 10), "sus": (0, 5, 7), "add9": (0, 4, 7, 14)}


def hz(midi):
    return 440.0 * 2 ** ((midi - 69) / 12)


# ---------------------------------------------------------------- wavetables (band-limited, one cycle each)
TABLE = 4096
_tables = {}


def table(shape, harmonics):
    key = (shape, harmonics)
    if key not in _tables:
        t = [0.0] * TABLE
        for n in range(1, harmonics + 1):
            if shape == "saw":
                level = 1.0 / n
            elif shape == "square":
                level = 1.0 / n if n % 2 else 0.0
            elif shape == "triangle":
                level = (1.0 / (n * n)) * (1 if (n // 2) % 2 == 0 else -1) if n % 2 else 0.0
            else:
                level = 1.0 if n == 1 else 0.0
            if level:
                w = TAU * n / TABLE
                for i in range(TABLE):
                    t[i] += level * math.sin(w * i)
        peak = max(abs(v) for v in t) or 1.0
        _tables[key] = [v / peak for v in t]
    return _tables[key]


def band_table(shape, freq):
    for h in (64, 48, 32, 24, 16, 12, 8, 6, 4, 3, 2, 1):
        if freq * h < RATE * 0.42:
            return table(shape, h)
    return table(shape, 1)


def osc(shape, freq, n, detune_cents=0.0, phase=0.0):
    tab = band_table(shape, freq)
    step = freq * 2 ** (detune_cents / 1200) * TABLE / RATE
    pos = phase * TABLE
    out = [0.0] * n
    for i in range(n):
        out[i] = tab[int(pos) & 4095]
        pos += step
    return out


def lowpass(x, cutoff_start, cutoff_end=None, glide=0.1):
    """One-pole low-pass whose cutoff glides exponentially from start to end over `glide` seconds."""
    if cutoff_end is None:
        cutoff_end = cutoff_start
    y = 0.0
    out = [0.0] * len(x)
    k = math.exp(-1.0 / max(1, glide * RATE))
    c = cutoff_start
    for i, v in enumerate(x):
        a = min(1.0, TAU * c / RATE)
        y += a * (v - y)
        out[i] = y
        c = cutoff_end + (c - cutoff_end) * k
    return out


def envelope(n, attack, decay, sustain, release, hold):
    """Attack, decay to sustain, hold until `hold` seconds, then release."""
    out = [0.0] * n
    a, d, r, h = attack * RATE, decay * RATE, release * RATE, hold * RATE
    for i in range(n):
        if i < a:
            v = i / a
        elif i < h:
            v = sustain + (1 - sustain) * math.exp(-(i - a) / max(1, d))
        else:
            at_hold = sustain + (1 - sustain) * math.exp(-max(0, h - a) / max(1, d))
            v = at_hold * math.exp(-(i - h) / max(1, r))
        out[i] = v
    return out


def mul(x, y):
    return [a * b for a, b in zip(x, y)]


# ---------------------------------------------------------------- instruments. Each returns a mono list.
_cache = {}


def instrument(name, midi, seconds):
    key = (name, midi if not isinstance(midi, tuple) else tuple(midi), round(seconds, 3))
    if key not in _cache:
        _cache[key] = INSTRUMENTS[name](midi, seconds)
    return _cache[key]


def pluck(midi, seconds):
    f = hz(midi)
    n = int((seconds + 0.35) * RATE)
    a = osc("saw", f, n)
    b = osc("square", f, n, 6)
    x = [0.6 * p + 0.4 * q for p, q in zip(a, b)]
    x = lowpass(x, 5200, 700, 0.10)
    return mul(x, envelope(n, 0.002, 0.18, 0.0, 0.12, seconds))


def bell(midi, seconds):
    f = hz(midi)
    n = int((seconds + 1.2) * RATE)
    out = [0.0] * n
    w, wm = TAU * f / RATE, TAU * f * 3.5 / RATE
    for i in range(n):
        t = i / RATE
        index = 2.2 * math.exp(-t / 0.18)
        out[i] = math.sin(w * i + index * math.sin(wm * i)) * math.exp(-t / 0.55) * min(1.0, i / 40)
    return out


def mallet(midi, seconds):
    f = hz(midi)
    n = int((seconds + 0.6) * RATE)
    out = [0.0] * n
    w = TAU * f / RATE
    for i in range(n):
        t = i / RATE
        out[i] = (math.sin(w * i) * math.exp(-t / 0.35) + 0.35 * math.sin(4.0 * w * i) * math.exp(-t / 0.06)) * min(1.0, i / 30)
    return out


def chip(midi, seconds):
    f = hz(midi)
    n = int((seconds + 0.08) * RATE)
    tab = band_table("square", f)
    out = [0.0] * n
    pos = 0.0
    base = f * TABLE / RATE
    for i in range(n):
        t = i / RATE
        vib = 1.0 + (0.004 * math.sin(TAU * 5.5 * t) if t > 0.18 else 0.0)
        out[i] = tab[int(pos) & 4095]
        pos += base * vib
    out = lowpass(out, 6000)
    return mul(out, envelope(n, 0.004, 0.12, 0.55, 0.04, seconds))


def lead(midi, seconds):
    f = hz(midi)
    n = int((seconds + 0.15) * RATE)
    a = osc("saw", f, n, -5)
    b = osc("saw", f, n, 5, 0.3)
    x = lowpass([0.5 * (p + q) for p, q in zip(a, b)], 4200, 1800, 0.25)
    return mul(x, envelope(n, 0.01, 0.2, 0.6, 0.08, seconds))


def pad(chord, seconds):
    n = int((seconds + 0.9) * RATE)
    x = [0.0] * n
    for k, midi in enumerate(chord):
        for cents, ph in ((-8, 0.0), (7, 0.37)):
            wave_ = osc("saw", hz(midi), n, cents, ph + 0.11 * k)
            for i in range(n):
                x[i] += wave_[i]
    x = lowpass(x, 1500)
    env = envelope(n, 0.45, 1.0, 0.85, 0.35, seconds)
    s = 1.0 / (2 * len(chord))
    return [v * e * s for v, e in zip(x, env)]


def bass(midi, seconds):
    f = hz(midi)
    n = int((seconds + 0.06) * RATE)
    x = osc("saw", f, n)
    sub = osc("sine", f, n)
    x = lowpass(x, 1400, 260, 0.08)
    x = [0.55 * p + 0.6 * q for p, q in zip(x, sub)]
    return mul(x, envelope(n, 0.003, 0.15, 0.75, 0.03, seconds))


def bass_chip(midi, seconds):
    f = hz(midi)
    n = int((seconds + 0.04) * RATE)
    x = lowpass(osc("square", f, n), 1800)
    sub = osc("sine", f, n)
    x = [0.45 * p + 0.6 * q for p, q in zip(x, sub)]
    return mul(x, envelope(n, 0.003, 0.08, 0.7, 0.02, seconds))


def bass_soft(midi, seconds):
    f = hz(midi)
    n = int((seconds + 0.2) * RATE)
    x = osc("triangle", f, n)
    return mul(x, envelope(n, 0.03, 0.6, 0.7, 0.12, seconds))


_noise = random.Random(7)


def noise(n):
    return [_noise.uniform(-1, 1) for _ in range(n)]


def highpass(x, cutoff):
    low = lowpass(x, cutoff)
    return [a - b for a, b in zip(x, low)]


def kick(_midi, _seconds):
    n = int(0.36 * RATE)
    out = [0.0] * n
    phase = 0.0
    for i in range(n):
        t = i / RATE
        phase += TAU * (44 + 95 * math.exp(-t / 0.028)) / RATE
        out[i] = math.sin(phase) * math.exp(-t / 0.13)
    for i in range(int(0.003 * RATE)):
        out[i] += 0.25 * _noise.uniform(-1, 1)
    return out


def soft_kick(_midi, _seconds):
    return [v * 0.8 for v in lowpass(kick(0, 0), 900)]


def clap(_midi, _seconds):
    n = int(0.25 * RATE)
    x = lowpass(highpass(noise(n), 900), 5200)
    out = [0.0] * n
    for i in range(n):
        t = i / RATE
        bursts = max(math.exp(-(t - s) / 0.006) if t >= s else 0.0 for s in (0.0, 0.011, 0.022))
        out[i] = x[i] * max(bursts, 0.8 * math.exp(-max(0.0, t - 0.022) / 0.09) if t >= 0.022 else 0.0)
    return out


def hat(_midi, _seconds):
    n = int(0.08 * RATE)
    x = highpass(noise(n), 7000)
    return [v * math.exp(-i / RATE / 0.022) for i, v in enumerate(x)]


def open_hat(_midi, _seconds):
    n = int(0.3 * RATE)
    x = highpass(noise(n), 6500)
    return [v * math.exp(-i / RATE / 0.11) for i, v in enumerate(x)]


def shaker(_midi, _seconds):
    n = int(0.1 * RATE)
    x = lowpass(highpass(noise(n), 4500), 9000)
    return [v * math.sin(math.pi * min(1.0, i / (0.1 * RATE))) ** 2 for i, v in enumerate(x)]


def rim(_midi, _seconds):
    n = int(0.08 * RATE)
    out = [0.0] * n
    w = TAU * 1700 / RATE
    for i in range(n):
        out[i] = (math.sin(w * i) * 0.6 + _noise.uniform(-0.4, 0.4)) * math.exp(-i / RATE / 0.012)
    return out


INSTRUMENTS = {
    "pluck": pluck, "bell": bell, "mallet": mallet, "chip": chip, "lead": lead, "pad": pad,
    "bass": bass, "bass_chip": bass_chip, "bass_soft": bass_soft,
    "kick": kick, "soft_kick": soft_kick, "clap": clap, "hat": hat, "open_hat": open_hat, "shaker": shaker, "rim": rim,
}


# ---------------------------------------------------------------- the music, as data
# Chords are (semitones above the tonic, shape). Patterns are in 16th notes: 16 steps per bar.
# Melodies are written out: "note:beats" ("r" is a rest), with | between bars. "main" is 8 bars and "break" is 4.

TRACKS = {
    # Menus: bright, relaxed and friendly. F major.
    "menu": {
        "bpm": 100, "tonic": 65, "scale": "major", "seed": 11,
        "chords": [(0, "add9"), (9, "m7"), (5, "M7"), (7, "sus"), (0, "add9"), (4, "m7"), (5, "M7"), (7, "M")],
        "sections": ["intro"] * 4 + ["main"] * 8 + ["break"] * 4 + ["main"] * 8,
        "melody": {"inst": "bell", "gain": 0.30, "pan": 0.1,
                   "main": "A5:1.5 C6:.5 G5:1 F5:1 | A5:1.5 D6:.5 C6:2 | D6:1 C6:.5 A#5:.5 A5:1 F5:1 | G5:3 r:1 | A5:1.5 C6:.5 G5:1 F5:1 | E6:1.5 D6:.5 C6:2 | D6:1 F6:1 E6:.5 D6:.5 C6:1 | C6:1.5 A#5:.5 A5:1 G5:1",
                   "break": "F5:2 A5:2 | E5:2 C6:2 | D6:3 C6:1 | G5:4"},
        "arp": {"inst": "pluck", "every": 2, "order": [0, 1, 2, 3, 2, 1, 0, 2], "octave": 12, "gain": 0.13, "pan": -0.35},
        "bass": {"inst": "bass", "steps": [(0, 6, 0), (6, 2, 12), (8, 6, 0), (14, 2, 7)], "gain": 0.34},
        "pad": {"gain": 0.22},
        "drums": {"soft_kick": ([0, 8], 0.55), "clap": ([], 0.0), "shaker": ([2, 6, 10, 14], 0.10), "hat": ([4, 12], 0.07)},
        "layers": {"intro": ["pad", "arp", "shaker"], "main": "all", "break": ["pad", "melody", "hat"]},
        "duck": 0.25,
    },
    # Arcade: bouncy chiptune. C major.
    "arcade": {
        "bpm": 124, "tonic": 60, "scale": "major", "seed": 23,
        "chords": [(0, "M"), (7, "M"), (9, "m"), (5, "M"), (2, "m"), (5, "M"), (7, "M"), (7, "sus")],
        "sections": ["intro"] * 4 + ["main"] * 8 + ["break"] * 4 + ["main"] * 8,
        "melody": {"inst": "chip", "gain": 0.20, "pan": 0.0,
                   "main": "E5:.5 G5:.5 C6:.5 G5:.5 E5:.5 G5:.5 C6:1 | B5:.5 D6:.5 B5:.5 G5:.5 D5:1 r:1 | C6:.5 E6:.5 C6:.5 A5:.5 E5:.5 A5:.5 C6:1 | A5:.5 C6:.5 A5:.5 F5:.5 C6:1.5 r:.5 | D6:.75 D6:.75 F6:.5 E6:.5 D6:.5 C6:1 | A5:.5 C6:.5 F6:1 E6:.5 D6:.5 C6:1 | B5:.5 C6:.5 D6:.5 G6:.5 F6:.5 E6:.5 D6:1 | C6:.5 D6:.5 G5:1 r:2",
                   "break": "F5:1.5 A5:1.5 D6:1 | C6:1.5 A5:1.5 F5:1 | G5:1.5 B5:1.5 D6:1 | D6:2 r:2"},
        "arp": {"inst": "chip", "every": 2, "order": [0, 2, 1, 2, 0, 2, 1, 2], "octave": 0, "gain": 0.07, "pan": 0.45},
        "bass": {"inst": "bass_chip", "steps": [(0, 2, 0), (2, 2, 12), (4, 2, 0), (6, 2, 12), (8, 2, 0), (10, 2, 12), (12, 2, 7), (14, 2, 12)], "gain": 0.28},
        "pad": {"gain": 0.12},
        "drums": {"kick": ([0, 4, 8, 12], 0.62), "clap": ([4, 12], 0.30), "hat": ([2, 6, 10, 14], 0.14), "open_hat": ([], 0.0)},
        "layers": {"intro": ["bass", "kick", "hat", "arp"], "main": "all", "break": ["pad", "arp", "melody", "hat"]},
        "duck": 0.35,
    },
    # Puzzle: calm and airy, for thinking. D major.
    "puzzle": {
        "bpm": 88, "tonic": 62, "scale": "major", "seed": 5,
        "chords": [(0, "M7"), (7, "add9"), (9, "m7"), (5, "M7"), (0, "M7"), (4, "m7"), (5, "add9"), (7, "sus")],
        "sections": ["intro"] * 4 + ["main"] * 8 + ["break"] * 4 + ["main"] * 8,
        "melody": {"inst": "bell", "gain": 0.24, "pan": -0.15,
                   "main": "F#5:2 A5:1 C#6:1 | B5:3 r:1 | D6:1.5 C#6:.5 B5:1 F#5:1 | A5:3 r:1 | F#5:2 A5:1 E6:1 | C#6:3 r:1 | B5:1.5 A5:.5 G5:1 F#5:1 | E5:4",
                   "break": "A5:4 | r:2 C#6:2 | B5:2 D6:2 | E6:3 r:1"},
        "arp": {"inst": "mallet", "every": 2, "order": [0, 2, 1, 3, 2, 0, 3, 1], "octave": 12, "gain": 0.12, "pan": 0.35},
        "bass": {"inst": "bass_soft", "steps": [(0, 12, 0), (12, 4, 7)], "gain": 0.30},
        "pad": {"gain": 0.24},
        "drums": {"soft_kick": ([0], 0.35), "rim": ([6, 14], 0.07), "shaker": ([4, 12], 0.07)},
        "layers": {"intro": ["pad", "arp"], "main": "all", "break": ["pad", "melody", "bass"]},
        "duck": 0.0,
    },
    # Reflex: fast and driving. A minor.
    "reflex": {
        "bpm": 138, "tonic": 57, "scale": "minor", "seed": 31,
        "chords": [(0, "m"), (8, "M"), (3, "M"), (10, "M"), (0, "m"), (8, "M"), (5, "m"), (7, "M")],
        "sections": ["intro"] * 4 + ["main"] * 8 + ["break"] * 4 + ["main"] * 8,
        "melody": {"inst": "lead", "gain": 0.16, "pan": 0.0,
                   "main": "A4:.5 C5:.5 E5:.5 A5:1 G5:.5 E5:1 | F5:.5 E5:.5 C5:.5 A4:1 C5:.5 F5:1 | G5:.5 E5:.5 C5:.5 G5:1 A5:.5 G5:1 | D5:.5 G5:.5 B5:.5 D6:1 B5:.5 G5:1 | A5:.75 A5:.75 C6:.5 B5:.5 A5:.5 E5:1 | F5:.75 F5:.75 A5:.5 G5:.5 F5:.5 C5:1 | D5:.5 F5:.5 A5:.5 D6:.5 C6:.5 A5:.5 F5:1 | G#5:1 B5:1 E6:1 E5:1",
                   "break": "A5:2 E5:2 | F5:2 C6:2 | D6:2 A5:2 | B5:2 G#5:2"},
        "arp": {"inst": "pluck", "every": 1, "order": [0, 1, 2, 1], "octave": 12, "gain": 0.10, "pan": -0.4},
        "bass": {"inst": "bass", "steps": [(s, 1, 0 if s % 4 else 12) for s in range(2, 16, 2)] + [(0, 1, 0)], "gain": 0.30},
        "pad": {"gain": 0.14},
        "drums": {"kick": ([0, 4, 8, 12], 0.66), "clap": ([4, 12], 0.32), "hat": (list(range(0, 16, 1)), 0.07), "open_hat": ([2, 6, 10, 14], 0.07)},
        "layers": {"intro": ["kick", "hat", "bass", "arp"], "main": "all", "break": ["pad", "arp", "melody", "hat"]},
        "duck": 0.45,
    },
    # Strategy: steady and thoughtful. E dorian.
    "strategy": {
        "bpm": 108, "tonic": 64, "scale": "dorian", "seed": 47,
        "chords": [(0, "m7"), (5, "M"), (0, "m7"), (10, "M"), (8, "M7"), (10, "M"), (0, "m7"), (7, "m")],
        "sections": ["intro"] * 4 + ["main"] * 8 + ["break"] * 4 + ["main"] * 8,
        "melody": {"inst": "mallet", "gain": 0.28, "pan": 0.15,
                   "main": "E5:.75 G5:.75 B5:.5 D6:1 B5:1 | C#6:.75 A5:.75 E5:.5 F#5:1 A5:1 | G5:.75 B5:.75 E6:.5 D6:1 B5:1 | A5:1.5 F#5:.5 D5:2 | E5:.75 G5:.75 B5:.5 C6:1 B5:1 | A5:.75 F#5:.75 D6:.5 C#6:1 A5:1 | B5:1 G5:.5 E5:.5 F#5:1 G5:1 | F#5:3 r:1",
                   "break": "G5:2 E5:2 | F#5:2 A5:2 | B5:3 G5:1 | F#5:4"},
        "arp": {"inst": "pluck", "every": 2, "order": [0, 2, 3, 2, 1, 2, 3, 2], "octave": 0, "gain": 0.09, "pan": -0.4},
        "bass": {"inst": "bass", "steps": [(0, 3, 0), (3, 3, 0), (6, 2, 12), (10, 2, 0), (12, 4, 10)], "gain": 0.32},
        "pad": {"gain": 0.18},
        "drums": {"kick": ([0, 6, 10], 0.52), "rim": ([4, 12], 0.12), "hat": ([2, 6, 10, 14], 0.09), "shaker": ([1, 3, 5, 7, 9, 11, 13, 15], 0.04)},
        "layers": {"intro": ["pad", "arp", "hat", "shaker"], "main": "all", "break": ["pad", "melody", "rim", "bass"]},
        "duck": 0.25,
    },
}


def chord_notes(tonic, chord, base_octave=0):
    root, shape = chord
    return [tonic + base_octave + root + s for s in CHORD_SHAPES[shape]]


def scale_notes(tonic, scale, low, high):
    return [m for m in range(low, high + 1) if (m - tonic) % 12 in SCALES[scale]]


NOTE_NAMES = {"C": 0, "C#": 1, "D": 2, "D#": 3, "E": 4, "F": 5, "F#": 6, "G": 7, "G#": 8, "A": 9, "A#": 10, "B": 11}


def parse_melody(text, bars):
    """Returns [(16th step from the start, length in 16ths, midi or None)]. Each bar must add up to 4 beats."""
    out, step = [], 0
    written = [b.split() for b in text.split("|")]
    assert len(written) == bars, "expected %d bars: %s" % (bars, text)
    for i, bar in enumerate(written):
        beats = 0.0
        for token in bar:
            name, length = token.split(":")
            sixteenths = int(round(float(length) * 4))
            if name != "r":
                out.append((step, sixteenths, 12 * (int(name[-1]) + 1) + NOTE_NAMES[name[:-1]]))
            step += sixteenths
            beats += float(length)
        assert abs(beats - 4) < 1e-6, "bar %d has %s beats: %s" % (i + 1, beats, text)
    return out


def melody_for(track):
    """The melody for the whole song: "main" in each main section (repeating every 8 bars), "break" in the break."""
    spec = track["melody"]
    parts = {"main": parse_melody(spec["main"], 8), "break": parse_melody(spec["break"], 4)}
    events = []   # (bar, 16th step in the bar, length in 16ths, midi)
    sections = track["sections"]
    bar = 0
    while bar < len(sections):
        name = sections[bar]
        run = bar
        while run < len(sections) and sections[run] == name:
            run += 1
        if name in parts:
            span = 8 if name == "main" else 4
            for offset in range(0, run - bar, span):
                for step, length, midi in parts[name]:
                    if midi is not None and offset + step // 16 < run - bar:
                        events.append((bar + offset + step // 16, step % 16, length, midi))
        bar = run
    return events


# ---------------------------------------------------------------- rendering
def add(bus, sound, start, gain, pan=0.0):
    if start >= len(bus[0]):
        return
    left_gain = gain * math.cos((pan + 1) * math.pi / 4)
    right_gain = gain * math.sin((pan + 1) * math.pi / 4)
    left, right = bus
    end = min(len(left), start + len(sound))
    for i in range(start, end):
        v = sound[i - start]
        left[i] += v * left_gain
        right[i] += v * right_gain


def comb(x, delay, feedback, damp):
    out = [0.0] * len(x)
    buf = [0.0] * delay
    j, store = 0, 0.0
    for i, v in enumerate(x):
        y = buf[j]
        store = y * (1 - damp) + store * damp
        buf[j] = v + store * feedback
        out[i] = y
        j = (j + 1) % delay
    return out


def allpass(x, delay, g=0.5):
    out = [0.0] * len(x)
    buf = [0.0] * delay
    j = 0
    for i, v in enumerate(x):
        b = buf[j]
        y = -v + b
        buf[j] = v + b * g
        out[i] = y
        j = (j + 1) % delay
    return out


def reverb(mono):
    scale = RATE / 44100
    wet = [0.0] * len(mono)
    for d in (1116, 1188, 1277, 1356):
        c = comb(mono, int(d * scale), 0.80, 0.3)
        for i, v in enumerate(c):
            wet[i] += v * 0.25
    left = allpass(allpass(wet, int(556 * scale)), int(441 * scale))
    right = allpass(allpass(wet, int(579 * scale)), int(464 * scale))
    return left, right


def ping_pong(mono, delay, feedback=0.42):
    n = len(mono)
    left, right = [0.0] * n, [0.0] * n
    for i in range(n):
        if i >= delay:
            left[i] = mono[i - delay] + right[i - delay] * feedback
            right[i] = left[i - delay] * feedback
    return left, right


def render(track_id):
    track = TRACKS[track_id]
    beat = 60.0 / track["bpm"]
    sixteenth = beat / 4
    bars = len(track["sections"])
    length = int(round(bars * 4 * beat * RATE))
    total = length + int(TAIL_SECONDS * RATE)
    dry = ([0.0] * total, [0.0] * total)
    ducked = ([0.0] * total, [0.0] * total)
    echo_send = [0.0] * total
    verb_send = [0.0] * total
    kicks = []

    def at(bar, step):
        return int(round((bar * 16 + step) * sixteenth * RATE))

    def on(section, layer):
        chosen = track["layers"][section]
        return chosen == "all" or layer in chosen

    def send(buffer, sound, start, gain):
        end = min(total, start + len(sound))
        for i in range(start, end):
            buffer[i] += sound[i - start] * gain

    melody = melody_for(track)
    for bar in range(bars):
        section = track["sections"][bar]
        chord = track["chords"][bar % len(track["chords"])]
        tonic = track["tonic"]
        if on(section, "pad"):
            notes = chord_notes(tonic, chord, -12)
            sound = instrument("pad", tuple(notes), 4 * beat)
            add(ducked, sound, at(bar, 0), track["pad"]["gain"], 0.0)
            send(verb_send, sound, at(bar, 0), track["pad"]["gain"] * 0.5)
        if on(section, "bass"):
            spec = track["bass"]
            root = tonic + chord[0] - 24
            if root < 33:
                root += 12
            for step, length16, offset in spec["steps"]:
                note = root + offset
                if offset == 7 and 7 not in CHORD_SHAPES[chord[1]]:
                    note = root + 5
                sound = instrument(spec["inst"], note, length16 * sixteenth * 0.92)
                add(ducked, sound, at(bar, step), spec["gain"], 0.0)
        if on(section, "arp"):
            spec = track["arp"]
            tones = chord_notes(tonic, chord, spec["octave"] - 12)
            for k, step in enumerate(range(0, 16, spec["every"])):
                note = tones[spec["order"][k % len(spec["order"])] % len(tones)]
                sound = instrument(spec["inst"], note, spec["every"] * sixteenth * 0.8)
                accent = 1.0 if step % 4 == 0 else 0.8
                add(dry, sound, at(bar, step), spec["gain"] * accent, spec["pan"])
                send(echo_send, sound, at(bar, step), spec["gain"] * 0.35)
        for name, (steps, gain) in track["drums"].items():
            if not gain or not on(section, name):
                continue
            sound = instrument(name, 0, 0)
            for step in steps:
                swing = int(0.012 * RATE) if step % 2 and name in ("hat", "shaker") else 0
                pan = {"hat": 0.25, "open_hat": 0.3, "shaker": -0.3, "rim": 0.2}.get(name, 0.0)
                accent = 1.0 if step % 4 == 0 else 0.75
                add(dry, sound, at(bar, step) + swing, gain * accent, pan)
                if name in ("kick", "soft_kick"):
                    kicks.append(at(bar, step))
                if name in ("clap", "rim"):
                    send(verb_send, sound, at(bar, step), gain * 0.4)
    spec = track["melody"]
    for bar, step, length16, note in melody:
        if not on(track["sections"][bar], "melody"):
            continue
        sound = instrument(spec["inst"], note, length16 * sixteenth * 0.9)
        add(dry, sound, at(bar, step), spec["gain"], spec["pan"])
        send(echo_send, sound, at(bar, step), spec["gain"] * 0.3)
        send(verb_send, sound, at(bar, step), spec["gain"] * 0.35)

    # Sidechain: the pad and bass dip a little under each kick, for that electronic "breathing".
    depth = track["duck"]
    duck = [1.0] * total
    if depth:
        span = int(0.22 * RATE)
        for k in kicks:
            for i in range(k, min(total, k + span)):
                t = (i - k) / RATE
                duck[i] = min(duck[i], 1.0 - depth * math.exp(-t / 0.07))
    left = [a + b * d for a, b, d in zip(dry[0], ducked[0], duck)]
    right = [a + b * d for a, b, d in zip(dry[1], ducked[1], duck)]
    echo_l, echo_r = ping_pong(echo_send, int(round(3 * sixteenth * RATE)))
    verb_l, verb_r = reverb(verb_send)
    left = [a + 0.55 * e + 0.5 * v for a, e, v in zip(left, echo_l, verb_l)]
    right = [a + 0.55 * e + 0.5 * v for a, e, v in zip(right, echo_r, verb_r)]

    # Fold the tail onto the start, so the loop is seamless.
    for i in range(total - length):
        left[i] += left[length + i]
        right[i] += right[length + i]
    left, right = left[:length], right[:length]

    rms = math.sqrt(sum(v * v for v in left + right) / (2 * length)) or 1.0
    gain = TARGET_RMS / rms
    out = []
    for a, b in zip(left, right):
        out.append(PEAK * math.tanh(a * gain / PEAK))
        out.append(PEAK * math.tanh(b * gain / PEAK))
    return out, length


def write_wav(path, samples, frames):
    data = b"".join(struct.pack("<h", int(max(-1.0, min(1.0, v)) * 32767)) for v in samples)
    # "smpl" chunk: one forward loop over the whole file, so Godot loops it with no gap.
    smpl = struct.pack("<9I", 0, 0, int(1e9 / RATE), 60, 0, 0, 0, 1, 0) + struct.pack("<6I", 0, 0, 0, frames - 1, 0, 0)
    fmt = struct.pack("<HHIIHH", 1, 2, RATE, RATE * 4, 4, 16)
    body = b"WAVE" + b"fmt " + struct.pack("<I", len(fmt)) + fmt + b"data" + struct.pack("<I", len(data)) + data
    body += b"smpl" + struct.pack("<I", len(smpl)) + smpl
    with open(path, "wb") as f:
        f.write(b"RIFF" + struct.pack("<I", len(body)) + body)


def main():
    os.makedirs(OUT, exist_ok=True)
    wanted = sys.argv[1:] or list(TRACKS)
    for track_id in wanted:
        samples, frames = render(track_id)
        path = os.path.join(OUT, track_id + ".wav")
        write_wav(path, samples, frames)
        print("%-9s %5.1f s  %s" % (track_id, frames / RATE, os.path.relpath(path, ROOT)))


if __name__ == "__main__":
    main()
