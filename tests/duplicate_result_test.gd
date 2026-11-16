extends SceneTree

const Probe = preload("res://tests/reward_probe_main.gd")
const Difficulty = preload("res://scripts/difficulty.gd")

class MockGame:
    extends Control
    signal finished(id: String, score: int, extra: Dictionary)

func _check(ok: bool, label: String) -> bool:
    if not ok:
        print("QA_FAIL " + label)
        quit(2)
        return false
    print("QA_PASS " + label)
    return true

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var directory := OS.get_user_data_dir().replace("\\", "/").to_lower()
    if not _check(directory.contains("phase_33_11_1_sandbox"), "isolated user-data directory"):
        return
    if not _check(not FileAccess.file_exists("user://miniverse_save.json") and not FileAccess.file_exists("user://miniverse_difficulty.cfg"), "fresh sandbox"):
        return
    var main = Probe.new()
    main.sound_enabled = false
    var count := 0
    for item in main.GAMES:
        var id: String = str(item["id"])
        var puzzle: bool = id in ["memory", "sort", "dots", "slide"]
        var extra: Dictionary = {"completed": true} if puzzle else {}
        var first = MockGame.new()
        main._connect_game_finished(first)
        var score: int = maxi(main._level_goal(id, 1), 1)
        var rounds_before: int = main.total_games_played
        first.finished.emit(id, score, extra)
        if not _check(main.total_games_played == rounds_before + 1, "%s first completion pays" % id):
            return
        var coins_after: int = main.coins
        var xp_after: int = main.xp
        var wins_after: int = main.total_wins
        var difficulty_after: int = Difficulty.level(id)
        first.finished.emit(id, score, extra)
        if not _check(main.total_games_played == rounds_before + 1 and main.coins == coins_after and main.xp == xp_after and main.total_wins == wins_after and Difficulty.level(id) == difficulty_after, "%s duplicate completion blocked" % id):
            return
        first.free()
        var second = MockGame.new()
        main._connect_game_finished(second)
        second.finished.emit(id, maxi(main._level_goal(id, difficulty_after), 1), extra)
        if not _check(main.total_games_played == rounds_before + 2 and main.coins > coins_after, "%s new game instance pays normally" % id):
            return
        second.free()
        count += 1
    var saved_rounds: int = main.total_games_played
    var saved_coins: int = main.coins
    main.free()
    var restored = Probe.new()
    restored._load_save()
    if not _check(restored.total_games_played == saved_rounds and restored.coins == saved_coins, "single-payment results persist after reload"):
        return
    restored.free()
    await process_frame
    await process_frame
    print("QA_RESULT=PASS %d games; duplicate signals blocked, legitimate new rounds rewarded" % count)
    quit(0)
