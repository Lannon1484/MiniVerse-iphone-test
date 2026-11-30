extends RefCounted
# Phase 63: the Rhythm Rush songs. They are listed in data/rhythm_songs.json, and tools/gen_rhythm_songs.py makes their sounds.
# A song plays from its "first_level" until the next song starts. Each "melody" number is a position in "scale", which is
# in semitones above "tonic" (a MIDI note). Songs don't change a level's notes, timing or goal.
const SONGS_PATH := "res://data/rhythm_songs.json"
# Used only if the song list can't be read, so the game still works.
const FALLBACK := {"id": "song_1", "name": "First Steps", "first_level": 1, "instrument": "bell", "tonic": 60, "scale": [0, 2, 4, 7, 9, 12, 14, 16], "melody": [0, 2, 3, 2, 0, 2, 3, 0]}
# Recorded notes for each instrument, by MIDI note. Other notes are made by playing the nearest one faster or slower.
const SAMPLES := {
    "bell": {60: "melody_0", 62: "melody_1", 64: "melody_2", 67: "melody_3", 69: "melody_4", 72: "melody_5", 74: "melody_6", 76: "melody_7"},
    "marimba": {61: "instruments/marimba_61", 69: "instruments/marimba_69", 77: "instruments/marimba_77"},
    "musicbox": {61: "instruments/musicbox_61", 69: "instruments/musicbox_69", 77: "instruments/musicbox_77"},
    "chip": {61: "instruments/chip_61", 69: "instruments/chip_69", 77: "instruments/chip_77"},
    "flute": {61: "instruments/flute_61", 69: "instruments/flute_69", 77: "instruments/flute_77"},
    "harp": {61: "instruments/harp_61", 69: "instruments/harp_69", 77: "instruments/harp_77"}
}
static var songs: Array = []


static func all() -> Array:
    if songs.is_empty():
        var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(SONGS_PATH))
        if typeof(data) == TYPE_DICTIONARY and typeof(data.get("songs")) == TYPE_ARRAY:
            songs = data["songs"]
        if songs.is_empty():
            push_warning("MiniVerse: the Rhythm Rush song list could not be read.")
            songs = [FALLBACK]
    return songs


static func for_level(level: int) -> Dictionary:
    var found: Dictionary = all()[0]
    for song in all():
        if int(song["first_level"]) <= level:
            found = song
    return found


# The song that starts at exactly this level, or {}.
static func starting_at(level: int) -> Dictionary:
    for song in all():
        if int(song["first_level"]) == level:
            return song
    return {}


# The recorded note nearest to this one, and how fast to play it: {"stream", "pitch"}.
static func sample_for(instrument: String, midi: int) -> Dictionary:
    var recorded: Dictionary = SAMPLES.get(instrument, SAMPLES["bell"])
    var nearest: int = int(recorded.keys()[0])
    for note in recorded:
        if absi(int(note) - midi) < absi(nearest - midi):
            nearest = int(note)
    return {"stream": load("res://assets/sfx/%s.wav" % recorded[nearest]), "pitch": pow(2.0, (midi - nearest) / 12.0)}


# The full version, played after a win. Loaded only when needed.
static func full_song(song: Dictionary) -> AudioStream:
    var path := "res://assets/sfx/rhythm_%s.wav" % str(song["id"])
    return load(path) as AudioStream if ResourceLoader.exists(path) else null


# The pitch (0-7) of each note. The melody moves on once for each beat. When two notes come together, the second is two
# scale steps away from the first. In every song's scale, those two notes sound good together.
static func pitches(song: Dictionary, times: Array) -> Array[int]:
    var melody: Array = song["melody"]
    var result: Array[int] = []
    var step := -1
    for i in range(times.size()):
        if i > 0 and is_equal_approx(float(times[i]), float(times[i - 1])):
            result.append(result[i - 1] - 2 if result[i - 1] >= 2 else result[i - 1] + 2)
        else:
            step += 1
            result.append(int(melody[step % melody.size()]))
    return result
