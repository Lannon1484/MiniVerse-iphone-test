extends SceneTree
# Phase 59.8: Sky Hopper players can always climb again after falling below a used crumbling platform.
# Every check runs, so one failure does not hide the others. Run through RUN_TESTS.bat (sandboxed user data).
const Probe = preload("res://tests/reward_probe_main.gd")
const Difficulty = preload("res://scripts/difficulty.gd")
const LevelData = preload("res://scripts/level_data.gd")
const STEP := 1.0 / 60.0
var failures := 0
var main

func _initialize() -> void:
    # 73.0: this test starts games that are for sale, so it owns every game.
    load("res://scripts/main.gd").every_game_owned = true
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

# A level 50 run with a fixed tower. Platform 2 crumbles; the others do not. Physics only moves when the test says so.
func _tower():
    main.home()
    await _frames(2)
    main.game_id = "hopper"
    Difficulty.set_retry_level("hopper", 50)
    main.launch("hopper")
    await _frames(4)
    var game = main.game_root
    game.set_physics_process(false)
    game._restart()
    game.stars.clear()
    for i in range(game.platforms.size()):
        game.platforms[i] = Vector2(180.0, 495.0 - 105.0 * i)
        game.plat_info[i] = {"kind": 2 if i == 2 else 0, "base_x": 180.0, "phase": 0.0, "broke_at": -1.0, "gone": false}
    return game

# Drops the player onto platform `index`, far enough along that the bounce has happened.
func _land(game, index: int) -> void:
    game.running = true
    game.player = Vector2(180.0, game.platforms[index].y - 40.0)
    game.camera_y = game.player.y - 260.0
    game.velocity = Vector2(0.0, 60.0)
    for i in range(30):
        game._physics_process(STEP)
        if game.velocity.y < 0.0:
            return

func _crumble(game) -> void:
    _land(game, 2)
    for i in range(20):
        game._physics_process(STEP)

func _run() -> void:
    var directory := OS.get_user_data_dir().replace("\\", "/").to_lower()
    if not directory.contains("phase_59_8_sandbox"):
        print("QA_FAIL not an isolated user-data directory; refusing to run")
        quit(2)
        return
    main = Probe.new()
    main.sound_enabled = false
    root.add_child(main)
    main.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    await _frames(4)
    main.seen_tutorials["hopper"] = true

    # Why a missing platform always blocks the way: no jump can cross two gaps.
    var game = await _tower()
    var jump: float = game.JUMP * game.JUMP / (2.0 * game.GRAVITY)
    var crossable: Array = []
    for level in range(1, LevelData.max_level("hopper") + 1):
        var params: Dictionary = LevelData.get_level("hopper", level).get("params", {})
        if float(params.get("crumble_chance", 0.0)) > 0.0 and 2.0 * (float(params["gap"]) - float(params["gap_jitter"])) <= jump:
            crossable.append(level)
    _check(crossable.is_empty(), "no jump (%.0f) can cross a missing platform on any level, except: %s" % [jump, crossable])

    _crumble(game)
    _check(bool(game.plat_info[2]["gone"]), "a crumbling platform still vanishes after one bounce")
    for i in range(20):
        game._physics_process(STEP)
    _check(bool(game.plat_info[2]["gone"]), "it does not come back while the player is in the air")
    _land(game, 3)
    _check(bool(game.plat_info[2]["gone"]), "it does not come back when the player climbs on")
    _land(game, 0)
    _check(bool(game.plat_info[2]["gone"]), "it does not come back while there is still a platform to climb to")
    _land(game, 1)
    _check(not bool(game.plat_info[2]["gone"]) and float(game.plat_info[2]["broke_at"]) < 0.0, "it comes back when the player lands just below the gap")

    # From there, the real physics must carry the player onto it and then past it.
    var reached := [false, false]
    for i in range(400):
        game._physics_process(STEP)
        if game.velocity.y < -500.0:
            if absf(game.player.y + 15.0 - game.platforms[2].y) < 12.0:
                reached[0] = true
            elif absf(game.player.y + 15.0 - game.platforms[3].y) < 12.0:
                reached[1] = true
    _check(reached[0] and reached[1], "the player can climb past the gap again %s" % [reached])
    _check(bool(game.plat_info[2]["gone"]), "the platform that came back crumbles again")

    # Coming back must only change that platform.
    game = await _tower()
    game.plat_info[5] = {"kind": 2, "base_x": 180.0, "phase": 0.0, "broke_at": 0.0, "gone": true}
    _crumble(game)
    var before: Array = game.platforms.duplicate()
    var score: int = game.score
    _land(game, 1)
    _check(bool(game.plat_info[5]["gone"]) and before == game.platforms and game.score == score, "only the platform just above comes back; nothing moves and no points are given")

    main.queue_free()
    await _frames(6)
    if failures > 0:
        print("QA_RESULT=FAIL %d checks failed" % failures)
        quit(2)
    else:
        print("QA_RESULT=PASS phase 59.8 checks")
        quit(0)
