extends SceneTree
# Phase 22: per-level stars, first-clear bonus (never repeated), 50-level cap, save round-trip.
const Probe = preload("res://tests/reward_probe_main.gd")
const Difficulty = preload("res://scripts/difficulty.gd")

func _initialize() -> void:
    call_deferred("_run")

func _check(ok: bool, message: String) -> bool:
    if not ok:
        print("QA_FAIL " + message)
        push_error("QA_FAIL " + message)
        quit(2)
        return false
    print("QA_PASS " + message)
    return true

func _run() -> void:
    var dir := OS.get_user_data_dir().replace("\\", "/").to_lower()
    print("QA_SANDBOX_DIR=" + dir)
    if not _check(dir.contains("phase_22_levels_sandbox"), "isolated save directory"):
        return
    if not _check(not FileAccess.file_exists("user://miniverse_save.json") and not FileAccess.file_exists("user://miniverse_difficulty.cfg"), "clean sandbox"):
        return
    var game = Probe.new()
    game.sound_enabled = false

    # Level 1 first clear: 3 stars, recorded per level, bonus paid once.
    var coins_before: int = game.coins
    game._finished("memory", 200, {"moves": 4, "pairs": 3, "completed": true})
    if not _check(bool(game.observed_results[-1]["passed"]) and int(game.observed_results[-1]["stars"]) == 3, "level 1 cleared with 3 stars from the move count"):
        return
    if not _check(int(game.level_stars["memory"]["1"]) == 3, "per-level star rating is stored"):
        return
    if not _check(game.replay_notice.contains("FIRST CLEAR"), "first clear is announced"):
        return
    var gained: int = game.coins - coins_before
    if not _check(Difficulty.level("memory") == 2, "clearing level 1 unlocks level 2"):
        return

    # Replaying level 1 must not pay the first-clear bonus again, and stars never decrease.
    Difficulty.set_retry_level("memory", 1)
    var coins_replay: int = game.coins
    game._finished("memory", 100, {"moves": 9, "pairs": 3, "completed": true})
    if not _check(not game.replay_notice.contains("FIRST CLEAR"), "replay does not repeat the first-clear bonus"):
        return
    if not _check(int(game.level_stars["memory"]["1"]) == 3, "a worse replay does not lower the saved stars"):
        return
    if not _check(game.coins - coins_replay < gained, "replay pays less than the first clear"):
        return
    if not _check(Difficulty.level("memory") == 2, "replaying an old level does not advance progress"):
        return

    # A failed level gives no first-clear bonus and no star record.
    var coins_fail: int = game.coins
    game._finished("memory", 0, {"moves": 30, "pairs": 3, "completed": false, "reason": "moves"})
    if not _check(not bool(game.observed_results[-1]["passed"]) and not game.level_stars["memory"].has("2"), "failed level is not recorded as cleared"):
        return
    if not _check(not game.replay_notice.contains("FIRST CLEAR") and Difficulty.level("memory") == 2, "failure unlocks nothing and gives no bonus"):
        return

    # Levels cleared before per-level stars existed count as already cleared.
    game.level_wins["memory"] = {"2": 1}
    game._finished("memory", 300, {"moves": 5, "pairs": 4, "completed": true})
    if not _check(not game.replay_notice.contains("FIRST CLEAR"), "legacy clears do not receive a retroactive first-clear bonus"):
        return

    # Save round trip.
    game._save()
    var restored = Probe.new()
    restored._load_save()
    if not _check(int(restored.level_stars.get("memory", {}).get("1", 0)) == 3, "per-level stars survive save and reload"):
        return

    # Level cap: games with level data reach 50, a game without data stays at 20.
    Difficulty.clear_retry_level("memory")
    for i in range(70):
        Difficulty.complete("memory")
        Difficulty.complete("no_such_game")
    if not _check(Difficulty.level("memory") == 50, "Memory Match progression reaches level 50 and stops"):
        return
    if not _check(Difficulty.level("no_such_game") == 20, "a game without level data keeps the original 20-level cap"):
        return
    game.free()
    restored.free()
    await process_frame
    await process_frame
    print("QA_RESULT=PASS per-level progression checks")
    quit(0)
