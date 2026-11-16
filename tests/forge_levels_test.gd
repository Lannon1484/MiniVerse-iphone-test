extends SceneTree
# Phase 23: Forge Master 50-level data and the real game running on new levels.
const LevelData = preload("res://scripts/level_data.gd")
const Difficulty = preload("res://scripts/difficulty.gd")
const Forge = preload("res://scripts/forge_master.gd")
const Probe = preload("res://tests/reward_probe_main.gd")

var results: Array = []

func _initialize() -> void:
    # If a script error stops the test half-way, Godot would otherwise wait forever. Fail loudly after 3 minutes instead.
    create_timer(180.0).timeout.connect(_watchdog)
    call_deferred("_run")

func _watchdog() -> void:
    print("QA_FAIL watchdog: the test did not finish in 3 minutes (look for SCRIPT ERROR above)")
    push_error("QA_FAIL watchdog timeout")
    quit(3)

func _check(ok: bool, message: String) -> bool:
    if not ok:
        print("QA_FAIL " + message)
        push_error("QA_FAIL " + message)
        quit(2)
        return false
    print("QA_PASS " + message)
    return true

func _on_finished(id: String, score: int, extra: Dictionary) -> void:
    results.append({"id": id, "score": score, "extra": extra})

func _start(level: int):
    Difficulty.set_retry_level("forge", level)
    var holder := Control.new()
    root.add_child(holder)
    var game = Forge.new()
    holder.add_child(game)
    game.finished.connect(_on_finished)
    game.start_game()
    return game

func _run() -> void:
    var problems: Array[String] = LevelData.validate("forge")
    for problem in problems:
        print("QA_DETAIL " + problem)
    if not _check(problems.is_empty(), "forge level data passes validation (50 levels)"):
        return
    if not _check(LevelData.max_level("forge") == 50, "Forge Master allows 50 levels"):
        return
    # Levels 1-10 keep the shipped goals exactly.
    var old_goals := [275, 300, 325, 350, 375, 395, 415, 435, 455, 475]
    var same := true
    for i in range(10):
        same = same and LevelData.goal_score("forge", i + 1) == old_goals[i]
    if not _check(same, "levels 1-10 keep the original score goals"):
        return
    var probe = Probe.new()
    var goals_match := true
    for lv in [1, 10, 20, 35, 50]:
        goals_match = goals_match and probe._level_goal("forge", lv) == LevelData.goal_score("forge", lv)
    probe.free()
    if not _check(goals_match, "the shared results logic uses the data goals"):
        return
    # Every level's 3-star score is reachable and the rating mapping works.
    var stars_ok := true
    for lv in range(1, 51):
        var cfg: Dictionary = LevelData.get_level("forge", lv)
        var best: int = LevelData.forge_max_score(lv, int(cfg["params"]["strikes"]))
        stars_ok = stars_ok and LevelData.stars_from_result("forge", lv, {"score": best}) == 3
        stars_ok = stars_ok and LevelData.stars_from_result("forge", lv, {"score": int(cfg["goal_score"])}) == 2
    if not _check(stars_ok, "every level can reach 3 stars; the goal score earns 2 stars"):
        return

    # Real game: perfect play on early, mid, late and master levels.
    for level in [1, 12, 21, 35, 50]:
        results.clear()
        var game = _start(level)
        await process_frame
        var cfg: Dictionary = LevelData.get_level("forge", level)
        var strikes: int = int(cfg["params"]["strikes"])
        if not _check(game.difficulty_level == level and game.strikes_required == strikes and absf(game.speed - float(cfg["params"]["speed"])) < 0.01 and game.running, "forge level %d loads its data rules" % level):
            return
        for i in range(strikes):
            game.indicator = game.target_center
            game._strike()
        if not _check(results.size() == 1 and int(results[0]["score"]) == LevelData.forge_max_score(level, strikes), "forge level %d perfect run equals the maximum the data assumes" % level):
            return
        if not _check(int(results[0]["score"]) >= LevelData.goal_score("forge", level), "forge level %d goal is reachable with perfect play" % level):
            return
        game.get_parent().queue_free()
        await process_frame

    # Drifting targets (level 35 and later) actually move.
    results.clear()
    var drift_game = _start(35)
    await process_frame
    var first: float = drift_game.target_center
    var moved := false
    for step in range(6):
        await create_timer(0.3).timeout
        if absf(drift_game.target_center - first) > 0.5:
            moved = true
    if not _check(moved and drift_game.target_center >= 6.0 and drift_game.target_center <= 94.0, "level 35 target drifts and stays on the meter"):
        return
    # A strike far from the target is a MISS worth 10 points and does not crash.
    drift_game.indicator = clampf(drift_game.target_center + 45.0, 0.0, 100.0) if drift_game.target_center < 50.0 else clampf(drift_game.target_center - 45.0, 0.0, 100.0)
    drift_game._strike()
    if not _check(drift_game.score == 10 and drift_game.strikes_done == 1, "a missed strike scores 10 points"):
        return
    drift_game.get_parent().queue_free()
    # A legacy level never drifts.
    var steady = _start(10)
    await create_timer(0.5).timeout
    if not _check(is_equal_approx(steady.target_center, float(steady.pattern_targets[0])), "levels without drift keep a fixed target"):
        return
    steady.get_parent().queue_free()
    Difficulty.clear_retry_level("forge")
    await process_frame
    await process_frame
    print("QA_RESULT=PASS Forge Master 50-level data and rules")
    quit(0)
