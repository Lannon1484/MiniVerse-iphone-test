extends SceneTree
# Phase 75: background music. The menus play the menu track, each game plays its type's track (its Library
# category), Rhythm Rush plays none, and the MUSIC setting turns it off and is saved.
# Every check runs, so one failure does not hide the others.
# Run through RUN_TESTS.bat (sandboxed user data).
const Main = preload("res://scripts/main.gd")
const Music = preload("res://scripts/music.gd")
var failures := 0
var main


func _initialize() -> void:
    Main.every_game_owned = true
    Music.play_when_headless = true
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

# Waits for a crossfade to finish.
func _settle() -> void:
    await _frames(2)
    await create_timer(1.2).timeout
    await _frames(2)

# The players that can be heard (playing, and not faded out).
func _audible() -> Array:
    return main.music.players.filter(func(p): return p.playing and p.volume_db > Music.SILENT_DB + 1.0)

func _run() -> void:
    var directory := OS.get_user_data_dir().replace("\\", "/").to_lower()
    if not directory.contains("phase_75_sandbox"):
        print("QA_FAIL not an isolated user-data directory; refusing to run")
        quit(2)
        return

    # The tracks: stereo loops that repeat with no gap, long enough not to feel repetitive.
    var bad_tracks: Array = []
    for id in Music.TRACKS:
        var stream = load(str(Music.TRACKS[id]))
        if not stream is AudioStreamWAV:
            bad_tracks.append("%s: not a WAV" % id)
            continue
        var wav := stream as AudioStreamWAV
        var seconds: float = wav.get_length()
        var frames: int = int(round(seconds * wav.mix_rate))
        if wav.loop_mode != AudioStreamWAV.LOOP_FORWARD or wav.loop_begin != 0 or absi(wav.loop_end - frames) > 2:
            bad_tracks.append("%s: loop %d %d-%d of %d" % [id, wav.loop_mode, wav.loop_begin, wav.loop_end, frames])
        if not wav.stereo or seconds < 30.0 or seconds > 90.0:
            bad_tracks.append("%s: stereo %s, %.1f s" % [id, wav.stereo, seconds])
    _check(bad_tracks.is_empty() and Music.TRACKS.size() == 5, "5 tracks, each a stereo loop of 30-90 seconds: %s" % [bad_tracks])

    # Every game has a track: its category's, except Rhythm Rush, which has its own songs.
    var wrong: Array = []
    var used := {}
    for g in Main.GAMES:
        var id := str(g["id"])
        var track: String = Music.track_for_game(id, Main.GAME_CATEGORIES)
        var expected: String = "" if id == "rhythm" else str(Main.GAME_CATEGORIES[id]).to_lower()
        if track != expected:
            wrong.append("%s: %s" % [id, track])
        used[track] = true
    _check(wrong.is_empty(), "each game plays its type's music, and Rhythm Rush none: %s" % [wrong])
    _check(used.has("arcade") and used.has("puzzle") and used.has("reflex") and used.has("strategy") and not used.has("menu"), "all four game types have their own track")

    root.size = Vector2i(720, 1280)
    main = Main.new()
    main.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_child(main)
    await _frames(4)
    main.sound_enabled = false
    await _settle()
    var music_node = main.music
    _check(main.music_enabled and main.music.current == "menu" and _audible().size() == 1, "the menus play the menu music")
    main.library()
    await _settle()
    main.settings()
    await _settle()
    _check(main.music == music_node and is_instance_valid(music_node) and main.music.current == "menu" and _audible().size() == 1, "it keeps playing, without restarting, from page to page")

    # On the web, the first tap starts the track again (browsers keep sound off until then).
    var old_front: int = main.music.front
    main.music.restart()
    await _settle()
    _check(not main.music.waiting_for_first_tap and main.music.current == "menu" and main.music.front != old_front and _audible().size() == 1, "restart() plays the same track again from the start, fading in")

    # Each game type.
    var heard: Array = []
    for id in ["whack", "merge", "fast", "sort"]:
        main.launch(id)
        await _frames(3)
        main._close_tutorial_overlay()
        await _settle()
        heard.append("%s=%s/%d" % [id, main.music.current, _audible().size()])
        main.home()
        await _settle()
    _check(heard == ["whack=arcade/1", "merge=puzzle/1", "fast=reflex/1", "sort=strategy/1"], "each game plays its type's track: %s" % [heard])
    _check(main.music.current == "menu" and _audible().size() == 1, "leaving a game goes back to the menu music")

    # Changing tracks crossfades: both play for a moment, then only the new one.
    main.launch("whack")
    await _frames(3)
    await create_timer(0.3).timeout
    var both: int = main.music.players.filter(func(p): return p.playing).size()
    await _settle()
    _check(both == 2 and _audible().size() == 1 and main.music.current == "arcade", "tracks crossfade (%d playing mid-fade)" % both)

    # The results page keeps the game's music.
    main._results("whack", 5, 0, false, 0, 0, 1, 10, false)
    await _settle()
    _check(main.music.current == "arcade" and _audible().size() == 1, "the results page keeps the game's music")

    # Rhythm Rush: no background music (its own notes and songs play instead).
    main.launch("rhythm")
    await _frames(3)
    main._close_tutorial_overlay()
    await _settle()
    _check(main.music.current == "" and main.music.players.filter(func(p): return p.playing).is_empty(), "Rhythm Rush has no background music")
    main._results("rhythm", 5, 0, false, 0, 0, 1, 10, false)
    await _settle()
    _check(main.music.current == "", "nor on its results page, where its song plays")
    main.home()
    await _settle()
    _check(main.music.current == "menu", "and the menu music comes back after it")

    # The MUSIC setting.
    main.settings()
    await _frames(3)
    var texts := ""
    for node in main.content.find_children("*", "Label", true, false):
        texts += str(node.text) + "|"
    _check(texts.contains("MUSIC") and texts.contains("SOUND EFFECTS"), "Settings has a MUSIC switch next to SOUND EFFECTS")
    main._settings_toggle("music")
    await _settle()
    _check(not main.music_enabled and main.music.playing_track() == "" and main.music.players.filter(func(p): return p.playing).is_empty(), "turning it off stops the music")
    main.launch("merge")
    await _frames(3)
    main._close_tutorial_overlay()
    await _settle()
    _check(main.music.players.filter(func(p): return p.playing).is_empty(), "and it stays off in games")
    main.home()
    await _frames(3)
    var file := FileAccess.open("user://miniverse_save.json", FileAccess.READ)
    var saved = JSON.parse_string(file.get_as_text()) if file != null else {}
    _check(saved is Dictionary and saved.get("music_enabled", true) == false, "the setting is saved")
    main.queue_free()
    await _frames(3)
    main = Main.new()
    main.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_child(main)
    await _settle()
    _check(not main.music_enabled and main.music.playing_track() == "", "and still off after reopening")
    main.settings()
    await _frames(3)
    main._settings_toggle("music")
    await _settle()
    _check(main.music_enabled and main.music.current == "menu" and _audible().size() == 1, "turning it back on starts the menu music")
    # Stop the music and give the audio engine a moment to let go of it, so quitting reports no leak.
    main.music.set_enabled(false)
    await _settle()
    main.queue_free()
    await _frames(3)

    print("QA_RESULT=%s failures=%d" % ["PASS" if failures == 0 else "FAIL", failures])
    quit(0 if failures == 0 else 1)
