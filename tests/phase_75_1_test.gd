extends SceneTree
# Phase 75.1: the music plays at 60% of 75.0's loudness (-13 dB then), under the sound effects, and the menu
# music starts at full level as the game loads (no fade-in, no restart on the first tap).
# Every check runs, so one failure does not hide the others.
# Run through RUN_TESTS.bat (sandboxed user data).
const Main = preload("res://scripts/main.gd")
const Music = preload("res://scripts/music.gd")
var failures := 0
var main


func _initialize() -> void:
    Music.play_when_headless = true
    create_timer(60.0).timeout.connect(_watchdog)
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

func _run() -> void:
    var directory := OS.get_user_data_dir().replace("\\", "/").to_lower()
    if not directory.contains("phase_75_1_sandbox"):
        print("QA_FAIL not an isolated user-data directory; refusing to run")
        quit(2)
        return
    var ratio: float = db_to_linear(Music.VOLUME_DB) / db_to_linear(-13.0)
    _check(absf(ratio - 0.6) < 0.01, "the music is at 60%% of 75.0's loudness (%.3f)" % ratio)

    root.size = Vector2i(720, 1280)
    main = Main.new()
    main.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_child(main)
    await _frames(4)
    main.sound_enabled = false
    var first: AudioStreamPlayer = main.music.players[main.music.front]
    _check(main.music.current == "menu" and first.playing and absf(first.volume_db - Music.VOLUME_DB) < 0.05, "the menu music starts at full level as the game loads, with no fade-in (%.2f dB)" % first.volume_db)
    _check(Music.VOLUME_DB < main.sound_player.volume_db, "it is quieter than the sound effects (%.1f dB against %.1f dB)" % [Music.VOLUME_DB, main.sound_player.volume_db])
    await create_timer(1.5).timeout
    var front: AudioStreamPlayer = main.music.players[main.music.front]
    _check(main.music.current == "menu" and front.playing and absf(front.volume_db - Music.VOLUME_DB) < 0.05, "and stays at that level (%.2f dB)" % front.volume_db)

    # Later tracks still fade in.
    Main.every_game_owned = true
    main.launch("whack")
    await _frames(3)
    var game_player: AudioStreamPlayer = main.music.players[main.music.front]
    var early: float = game_player.volume_db
    await create_timer(1.3).timeout
    _check(main.music.current == "arcade" and early < Music.VOLUME_DB - 6.0 and absf(game_player.volume_db - Music.VOLUME_DB) < 0.05, "a game's music still fades in (%.1f dB, then %.1f dB)" % [early, game_player.volume_db])

    main.music.set_enabled(false)
    await create_timer(1.2).timeout
    main.queue_free()
    await _frames(3)
    print("QA_RESULT=%s failures=%d" % ["PASS" if failures == 0 else "FAIL", failures])
    quit(0 if failures == 0 else 1)
