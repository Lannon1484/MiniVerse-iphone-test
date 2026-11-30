#!/usr/bin/env python3
"""Makes the Rhythm Rush instrument notes and full songs from data/rhythm_songs.json.

Run from the project folder:  python tools/gen_rhythm_songs.py      (about a minute, no extra packages)

The songs are original. The melody in the JSON file is also what the player taps out, so both always match.
It writes:
  assets/sfx/instruments/<instrument>_<midi>.wav   three notes for each instrument (the game shifts them to other pitches)
  assets/sfx/rhythm_<id>.wav                       the full song that plays after a win
Songs without "chords" are the five originals. Their sounds are never changed here.

Song format: 8 bars with 4 melody notes each. "melody" uses positions in "scale" (semitones above "tonic", a MIDI note).
"chords" has one chord per bar, such as "9m" (a minor chord 9 semitones above the tonic). "rhythm" has one pattern per bar.
"""
import json, math, os, random, struct, sys, wave

RATE = 22050
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SFX = os.path.join(ROOT, "assets", "sfx")
SAMPLE_NOTES = (61, 69, 77)         # covers MIDI 57-81 with shifts of 4 semitones or less
NOTE_SECONDS = 0.5
NOTE_RMS, NOTE_PEAK = 0.10, 0.36    # about as loud as the original melody_*.wav
SONG_RMS, SONG_PEAK = 0.055, 0.34   # about as loud as the original rhythm_song_*.wav
# How long each bar's four notes last, in beats.
PATTERNS = {
    "A": (1, 1, 1, 1), "B": (1.5, 0.5, 1, 1), "C": (0.5, 0.5, 1, 2), "D": (1, 0.5, 0.5, 2), "E": (1.5, 0.5, 0.5, 1.5),
    "F": (0.75, 0.75, 0.5, 2),
    "X": (1, 1, 0.5, 0.5), "Y": (1, 0.5, 0.5, 1), "Z": (0.5, 0.5, 1, 1),
}
TRIADS = {"M": (0, 4, 7), "m": (0, 3, 7)}


def hz(midi):
    return 440.0 * 2 ** ((midi - 69) / 12)


def partials(freq, seconds, parts, attack, decay):
    """Sine waves added together. parts = (multiple, level, how much faster it fades)."""
    out = [0.0] * int(seconds * RATE)
    for mult, level, fade in parts:
        f = freq * mult
        if f > RATE * 0.45:
            continue
        w = 2 * math.pi * f / RATE
        k = fade / decay / RATE
        for i in range(len(out)):
            out[i] += level * math.sin(w * i) * math.exp(-k * i)
    a = max(1, int(attack * RATE))
    for i in range(min(a, len(out))):
        out[i] *= i / a
    return out


def marimba(freq, seconds):
    return partials(freq, seconds, ((1, 1.0, 1), (3.93, 0.35, 4), (9.2, 0.08, 9)), 0.002, 0.17)


def musicbox(freq, seconds):
    return partials(freq, seconds, ((1, 1.0, 1), (2, 0.25, 1.5), (5.4, 0.22, 3), (8.9, 0.07, 6)), 0.001, 0.30)


def chip(freq, seconds):
    # A soft square wave: only odd multiples, with the high ones kept quiet.
    return partials(freq, seconds, tuple((n, 1.0 / n ** 1.25, 1 + n * 0.05) for n in (1, 3, 5, 7, 9)), 0.004, 0.26)


def flute(freq, seconds):
    out = []
    phase = 0.0
    for i in range(int(seconds * RATE)):
        t = i / RATE
        phase += 2 * math.pi * freq * (1 + 0.004 * min(1.0, t * 4) * math.sin(2 * math.pi * 5.2 * t)) / RATE
        env = min(1.0, t / 0.025) * math.exp(-t * 1.1)
        out.append(env * (math.sin(phase) + 0.28 * math.sin(2 * phase) + 0.10 * math.sin(3 * phase)))
    return out


def harp(freq, seconds):
    # A plucked string: its starting shape goes round a loop that slowly softens it. (Starting with noise sounded scratchy.)
    period = RATE / freq
    size = int(period - 0.5)
    part = period - 0.5 - size
    pluck = max(2, size // 4)
    line = [i / pluck if i < pluck else (size - i) / (size - pluck) for i in range(size)]
    for _ in range(2):
        line = [(line[i] + line[i - 1]) / 2 for i in range(size)]
    mean = sum(line) / size
    line = [v - mean for v in line]
    # An all-pass filter makes up the part of a sample that the loop length can't, so the note is in tune.
    c = (1 - part) / (1 + part)
    out, pos, last, ap_in, ap_out = [], 0, 0.0, 0.0, 0.0
    for _ in range(int(seconds * RATE)):
        v = line[pos]
        low = 0.997 * 0.5 * (v + last)
        last = v
        ap = c * low + ap_in - c * ap_out
        ap_in, ap_out = low, ap
        line[pos] = ap
        pos = (pos + 1) % size
        out.append(v)
    return out


INSTRUMENTS = {"marimba": marimba, "musicbox": musicbox, "chip": chip, "flute": flute, "harp": harp}


def fade_ends(x, start=0.002, end=0.06):
    a, b = int(start * RATE), int(end * RATE)
    for i in range(min(a, len(x))):
        x[i] *= i / a
    for i in range(min(b, len(x))):
        x[-1 - i] *= i / b
    return x


def level(x, rms_target, peak_limit):
    rms = math.sqrt(sum(v * v for v in x) / len(x))
    peak = max(abs(v) for v in x)
    gain = min(rms_target / rms, peak_limit / peak)
    return [v * gain for v in x]


def save(path, x):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    data = struct.pack("<%dh" % len(x), *(int(round(max(-1.0, min(1.0, v)) * 32767)) for v in x))
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(data)


def mix(out, sound, at, gain):
    start = int(at * RATE)
    for i in range(min(len(sound), len(out) - start)):
        out[start + i] += sound[i] * gain


def chord_of(text):
    root, kind = int(text[:-1]), text[-1]
    return root, tuple((root + step) % 12 for step in TRIADS[kind])


def problems(song):
    """Anything that would make the song sound wrong."""
    bad = []
    bars = song["rhythm"].replace(" ", "")
    if not (len(bars) == len(song["chords"]) == 8 and len(song["melody"]) == 32 and len(song["scale"]) == 8):
        return ["needs 8 bars, 8 chords, 32 notes and 8 scale notes"]
    for n, name in enumerate(bars):
        if sum(PATTERNS[name]) != song["meter"]:
            bad.append("bar %d has the wrong number of beats" % (n + 1))
        note = song["scale"][song["melody"][n * 4]] % 12
        if note not in chord_of(song["chords"][n])[1]:
            bad.append("bar %d starts on a note outside its chord" % (n + 1))
    for step in (0, 7):
        if not 57 <= song["tonic"] + song["scale"][step] <= 81:
            bad.append("goes outside the notes the instruments cover")
    if song["scale"][song["melody"][-1]] % 12 != 0 or chord_of(song["chords"][-1])[0] != 0:
        bad.append("doesn't end on the home note and chord")
    return bad


def render(song):
    beat = 60.0 / song["bpm"]
    meter = song["meter"]
    total = 8 * meter * beat + 1.6
    out = [0.0] * int(total * RATE)
    play = INSTRUMENTS[song["instrument"]]
    rnd = random.Random(song["id"])
    tonic = song["tonic"]
    # Melody.
    at, i, made = 0.0, 0, {}
    for name in song["rhythm"].replace(" ", ""):
        for beats in PATTERNS[name]:
            midi = tonic + song["scale"][song["melody"][i]]
            length = max(0.35, min(1.4, beats * beat * 1.25)) if i < 31 else 1.5
            key = (midi, round(length, 3))
            if key not in made:
                made[key] = level(fade_ends(play(hz(midi), length)), 0.12, 0.5)
            mix(out, made[key], at, 1.0)
            at += beats * beat
            i += 1
    # Bass on the strong beats, soft chords, and light drums.
    hat = fade_ends([rnd.uniform(-1, 1) * math.exp(-k / (0.018 * RATE)) for k in range(int(0.07 * RATE))], 0.001, 0.02)
    hat = [hat[k] - hat[k - 1] if k else 0.0 for k in range(len(hat))]
    kick, phase = [], 0.0
    for k in range(int(0.16 * RATE)):
        t = k / RATE
        phase += 2 * math.pi * (62 + 80 * math.exp(-t * 38)) / RATE
        kick.append(math.sin(phase) * math.exp(-t * 20))
    kick = fade_ends(kick, 0.001, 0.02)
    calm = song["bpm"] < 110
    for bar, text in enumerate(song["chords"]):
        start = bar * meter * beat
        root, tones = chord_of(text)
        low = tonic + root - 12
        while low > 57:
            low -= 12
        while low < 46:
            low += 12
        for b in ([0] if meter == 3 else [0, 2]):
            tone = fade_ends(partials(hz(low), beat * (meter if meter == 3 else 2) * 0.95, ((1, 1.0, 1), (2, 0.5, 1.4), (3, 0.2, 2)), 0.008, 0.55))
            mix(out, tone, start + b * beat, 0.15)
        # Chord notes just above the bass, kept below most of the melody.
        voices = sorted(52 + (tonic + t - 52) % 12 for t in tones)
        for b in (range(1, meter) if meter == 3 else (1, 3)):
            for v in voices:
                tone = fade_ends(partials(hz(v), beat * 0.9, ((1, 1.0, 1), (2, 0.18, 1.5)), 0.012, 0.28))
                mix(out, tone, start + b * beat, 0.055)
        if not calm:
            mix(out, kick, start, 0.20)
            if meter == 4:
                mix(out, kick, start + 2 * beat, 0.16)
            for b in range(meter):
                mix(out, hat, start + (b + (0.5 if meter == 4 else 0)) * beat, 0.035)
    # A last chord under the final note.
    end = 8 * meter * beat
    for v in (tonic - 12, tonic - 12 + chord_of(song["chords"][-1])[1][1], tonic - 5):
        mix(out, fade_ends(partials(hz(v), 1.5, ((1, 1.0, 1), (2, 0.2, 1.5)), 0.015, 0.6)), end, 0.07)
    return level(fade_ends(out, 0.002, 0.35), SONG_RMS, SONG_PEAK)


def main():
    with open(os.path.join(ROOT, "data", "rhythm_songs.json"), encoding="utf-8") as f:
        songs = [s for s in json.load(f)["songs"] if "chords" in s]
    bad = ["%s: %s" % (s["id"], p) for s in songs for p in problems(s)]
    if bad:
        sys.exit("\n".join(bad))
    for name, play in INSTRUMENTS.items():
        for midi in SAMPLE_NOTES:
            note = level(fade_ends(play(hz(midi), NOTE_SECONDS)), NOTE_RMS, NOTE_PEAK)
            save(os.path.join(SFX, "instruments", "%s_%d.wav" % (name, midi)), note)
    for song in songs:
        sound = render(song)
        save(os.path.join(SFX, "rhythm_%s.wav" % song["id"]), sound)
        print("%-20s %5.1f s" % (song["name"], len(sound) / RATE))


if __name__ == "__main__":
    main()
