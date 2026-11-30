extends SceneTree
# Phase 63: Rhythm Rush has 20 songs. The levels' notes, timing and goals are unchanged.
# Plays the real game and results code. Every check runs, so one failure does not hide the others.
# Run through RUN_TESTS.bat (sandboxed user data).
const Main = preload("res://scripts/main.gd")
const Rhythm = preload("res://scripts/rhythm_rush.gd")
const Difficulty = preload("res://scripts/difficulty.gd")
const LevelData = preload("res://scripts/level_data.gd")
const TextSize = preload("res://scripts/text_size.gd")
const OLD_NAMES := ["First Steps", "Little Lanterns", "Cloud Parade", "Starlight Dance", "Sky Festival"]
# The notes the first five levels started with in 62.0.
const OLD_STARTS := [[0, 2, 3, 2, 0, 2, 3, 0], [0, 1, 2, 3, 2, 1, 0, 3], [0, 2, 4, 3, 2, 1, 3, 2], [2, 3, 5, 3, 4, 3, 2, 1], [0, 2, 3, 5, 4, 3, 2, 0]]
# Gaps between two notes, in semitones within one octave, that sound good together.
const PLEASANT := [3, 4, 5, 7, 8, 9]
var failures := 0
var main

func _initialize() -> void:
    create_timer(120.0).timeout.connect(_watchdog)
    call_deferred("_run")

func _watchdog() -> void:
    print("QA_FAIL watchdog: the test did not finish (look for SCRIPT ERROR above)")
    quit(3)

func _check(ok: bool, message: String) -> void:
    if ok:
        print("QA_PASS " + message)
    else:
        failures += 1
        print("QA_FAIL " + message)

func _frames(n: int) -> void:
    for i in range(n):
        await process_frame

func _open(level: int, sound := true):
    Difficulty.set_retry_level("rhythm", level)
    var holder := Control.new()
    holder.size = Vector2(672, 900)
    # The same text size as in the app.
    holder.theme = TextSize.default_theme()
    root.add_child(holder)
    var game = Rhythm.new()
    game.sound_enabled = sound
    holder.add_child(game)
    game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    game.start_game()
    game.set_process(false)
    await _frames(2)
    return game

func _close(game) -> void:
    for player in game.note_players:
        player.stop()
    game.get_parent().queue_free()
    await _frames(2)

# The MIDI note a player will sound: the recorded note, shifted by its speed.
func _sounding(player: AudioStreamPlayer) -> float:
    var file: String = player.stream.resource_path.get_file().get_basename()
    var number: int = int(file.get_slice("_", file.get_slice_count("_") - 1))
    var recorded: int = [60, 62, 64, 67, 69, 72, 74, 76][number] if file.begins_with("melody_") else number
    return recorded + 12.0 * log(player.pitch_scale) / log(2.0)

func _run() -> void:
    var directory := OS.get_user_data_dir().replace("\\", "/").to_lower()
    if not directory.contains("phase_63_sandbox"):
        print("QA_FAIL not an isolated user-data directory; refusing to run")
        quit(2)
        return
    await _levels()
    if ResourceLoader.exists("res://scripts/rhythm_songs.gd"):
        _catalog(load("res://scripts/rhythm_songs.gd"))
    else:
        _check(false, "the song list exists")
    await _results()
    print("QA_RESULT=" + ("PASS" if failures == 0 else "FAIL"))
    quit(0 if failures == 0 else 1)

func _levels() -> void:
    var songs := {}
    var moved: Array = []
    var clashes: Array = []
    var skipped: Array = []
    var silent: Array = []
    var too_wide: Array = []
    var old: Array = []
    var instruments: Array = []
    var chords := 0
    var widest := 0.0
    for level in range(1, 51):
        var game = await _open(level)
        songs[game.song_name] = int(songs.get(game.song_name, 0)) + 1
        var cfg: Dictionary = LevelData.get_level("rhythm", level)
        var chart: Array = cfg["params"]["chart"]
        # Notes, timing and goals come from the level file, exactly as before.
        if game.notes.size() != chart.size() or game.goal != int(cfg["goal_score"]) or not is_equal_approx(game.hit_window, float(cfg["params"]["hit_window"])):
            moved.append(level)
        for i in range(mini(chart.size(), game.notes.size())):
            if int(game.notes[i]["lane"]) != int(chart[i][1]) or not is_equal_approx(float(game.notes[i]["time"]), 2.6 + float(chart[i][0]) * float(cfg["params"]["beat_interval"])):
                moved.append(level)
                break
        # Two notes at once: one is the melody, the other goes with it. The melody moves on once for each beat.
        var melody: Array = game.song["melody"] if "song" in game else []
        var step := -1
        for i in range(game.notes.size()):
            var pitch: int = int(game.notes[i]["pitch"])
            if pitch < 0 or pitch >= game.note_players.size() or game.note_players[pitch].stream == null:
                silent.append(level)
                break
            if i > 0 and is_equal_approx(float(game.notes[i]["time"]), float(game.notes[i - 1]["time"])):
                chords += 1
                var gap: int = roundi(absf(_sounding(game.note_players[pitch]) - _sounding(game.note_players[int(game.notes[i - 1]["pitch"])]))) % 12
                if not PLEASANT.has(gap):
                    clashes.append("%d (%d)" % [level, gap])
            else:
                step += 1
                if melody.is_empty() or pitch != int(melody[step % melody.size()]):
                    skipped.append(level)
        # What you hear is the song's own key, scale and instrument.
        if "song" in game:
            for i in range(8):
                if absf(_sounding(game.note_players[i]) - (int(game.song["tonic"]) + int(game.song["scale"][i]))) > 0.01:
                    silent.append("%d wrong note" % level)
                    break
            if game.song_name not in OLD_NAMES and (instruments.is_empty() or instruments.back()[0] != game.song_name):
                instruments.append([game.song_name, str(game.song["instrument"])])
        if level <= 5:
            var starts: Array = game.notes.slice(0, 8).map(func(note): return int(note["pitch"]))
            if game.song_name != OLD_NAMES[level - 1] or starts != OLD_STARTS[level - 1]:
                old.append(level)
        # The longest text each label will show. Only real overflow counts, so measure the words themselves.
        game.score = game.goal + 999
        game.combo = game.notes.size()
        game.hits = game.notes.size()
        game._refresh()
        for label in [game.stats, game.feedback]:
            var width: float = label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x
            widest = maxf(widest, width)
            if width > 672.0:
                too_wide.append("%d: %s" % [level, label.text])
        if not str(game.feedback.text).contains(game.song_name):
            too_wide.append("%d doesn't show its song" % level)
        await _close(game)
    _check(songs.size() >= 20, "there are at least 20 songs (%d)" % songs.size())
    var most := 0
    for name in songs:
        most = maxi(most, int(songs[name]))
    _check(most <= 3, "no song plays for more than 3 levels (%d)" % most)
    _check(old.is_empty(), "levels 1-5 keep their songs and melodies: %s" % [old])
    _check(moved.is_empty(), "every level has the same notes, timing and goal as its level file: %s" % [moved])
    _check(chords > 50 and clashes.is_empty(), "two notes at once always sound good together (%d pairs): %s" % [chords, clashes.slice(0, 8)])
    _check(skipped.is_empty(), "the melody never skips a note: levels %s" % [skipped.slice(0, 8)])
    _check(silent.is_empty(), "every note plays the right sound: %s" % [silent.slice(0, 8)])
    var same_next: Array = []
    for i in range(1, instruments.size()):
        if instruments[i][1] == instruments[i - 1][1]:
            same_next.append(instruments[i][0])
    _check(instruments.size() >= 15 and same_next.is_empty(), "one new song never has the same instrument as the one before: %s" % [same_next])
    _check(too_wide.is_empty(), "each level shows its song's name, and both lines fit (widest %d of 672): %s" % [int(widest), too_wide.slice(0, 4)])
    # A correct tap plays that note, and sound off stays silent.
    var game = await _open(30)
    var note: Dictionary = game.notes[0]
    game.elapsed = float(note["time"])
    game._hit(int(note["lane"]))
    _check(game.hits == 1 and game.note_players[int(note["pitch"])].playing, "a correct tap plays its note")
    await _close(game)
    game = await _open(30, false)
    game.elapsed = float(game.notes[0]["time"])
    game._hit(int(game.notes[0]["lane"]))
    _check(game.hits == 1 and not game.note_players.any(func(player): return player.playing), "with sound off, nothing plays")
    await _close(game)
    # Changing level keeps one set of players.
    game = await _open(1)
    game.level = 20
    game._restart()
    _check(game.song_name != "First Steps" and game.note_players.size() == 8, "changing level changes the song")
    game.level = 99
    game._restart()
    _check(game.notes.size() > 0 and game.song_name != "", "a level without data still has a song")
    await _close(game)
    Difficulty.clear_retry_level("rhythm")

func _catalog(songs_script) -> void:
    var all: Array = songs_script.all()
    var problems: Array = []
    var names := {}
    var melodies := {}
    var next_level := 1
    for song in all:
        var id := str(song["id"])
        if names.has(song["name"]) or melodies.has(str(song["melody"]) + str(song["scale"])):
            problems.append(id + " is a repeat")
        names[song["name"]] = true
        melodies[str(song["melody"]) + str(song["scale"])] = true
        if int(song["first_level"]) < next_level or int(song["first_level"]) > 50:
            problems.append(id + " is out of order")
        next_level = int(song["first_level"]) + 1
        if (song["scale"] as Array).size() != 8 or (song["melody"] as Array).any(func(step): return int(step) < 0 or int(step) > 7):
            problems.append(id + " has a note outside its scale")
        if not songs_script.SAMPLES.has(str(song["instrument"])):
            problems.append(id + " has no instrument")
        for step in song["scale"]:
            var sample: Dictionary = songs_script.sample_for(str(song["instrument"]), int(song["tonic"]) + int(step))
            if sample.is_empty() or sample["stream"] == null or float(sample["pitch"]) < 0.79 or float(sample["pitch"]) > 1.27:
                problems.append("%s note %s is missing or shifted too far" % [id, step])
        # The full song: the right length, with sound in it.
        var full: AudioStream = songs_script.full_song(song)
        if full == null or full.get_length() < 11.5 or full.get_length() > 25.0:
            problems.append("%s has a bad full song (%.1f s)" % [id, 0.0 if full == null else full.get_length()])
    _check(all.size() == 20 and problems.is_empty(), "all 20 songs are complete, different and in order: %s" % [problems.slice(0, 6)])
    _check(songs_script.for_level(0)["id"] == "song_1" and songs_script.for_level(999)["id"] == all.back()["id"] and songs_script.for_level(8)["id"] == songs_script.for_level(6)["id"] and songs_script.for_level(9)["id"] != songs_script.for_level(8)["id"], "each level finds its song, including levels outside 1-50")

func _song_players() -> Array:
    return main.content.find_children("*", "AudioStreamPlayer", true, false).filter(func(player): return not player.is_queued_for_deletion() and player.playing)

func _results() -> void:
    main = Main.new()
    root.add_child(main)
    main.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    await _frames(5)
    main.sound_enabled = true
    main.reduce_motion = true
    for game in main.GAMES:
        main.seen_tutorials[str(game.id)] = true
    var heard := {}
    for level in range(1, 51):
        main._play_completed_rhythm_song(level)
        await _frames(1)
        var playing := _song_players()
        if playing.size() == 1:
            heard[playing[0].stream.resource_path] = true
    _check(heard.size() >= 20, "each song has its own full version (%d)" % heard.size())
    for i in range(3):
        main._play_completed_rhythm_song(10)
    await _frames(2)
    _check(_song_players().size() == 1, "playing the song again doesn't play it over itself (%d playing)" % _song_players().size())
    main.home()
    await _frames(3)
    _check(_song_players().is_empty(), "the song stops when you leave the results")
    main.sound_enabled = false
    main._play_completed_rhythm_song(10)
    await _frames(2)
    _check(_song_players().is_empty(), "with sound off, the full song doesn't play")
    # Clearing the last level of a song announces the next one, once.
    var first := await _finish(8, true)
    _check(first.contains("NEW SONG UNLOCKED!") and first.contains("Puddle Jump") and first.contains("level 9"), "clearing level 8 announces the song that starts at level 9")
    _check(not (await _finish(8, true)).contains("NEW SONG UNLOCKED!"), "a replay doesn't announce it again")
    _check(not (await _finish(9, true)).contains("NEW SONG UNLOCKED!"), "nothing is announced when the song stays the same")
    _check(not (await _finish(11, false)).contains("NEW SONG UNLOCKED!"), "a lost round announces nothing")
    _check(not (await _finish(50, true)).contains("NEW SONG UNLOCKED!"), "level 50 announces nothing, as there is no next song")
    main.queue_free()
    await _frames(5)

func _finish(level: int, win: bool) -> String:
    Difficulty.set_retry_level("rhythm", level)
    main._finished("rhythm", int(LevelData.get_level("rhythm", level)["goal_score"]) if win else 0, {})
    Difficulty.clear_retry_level("rhythm")
    await _frames(2)
    var text := ""
    for label in main.content.find_children("*", "Label", true, false):
        text += (label as Label).text + "|"
    return text
