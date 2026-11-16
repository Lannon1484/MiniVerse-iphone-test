extends SceneTree
# Phase 31: Rhythm Rush - level data, fixed charts, goals, timing windows, the real game.
const LevelData = preload("res://scripts/level_data.gd")
const Difficulty = preload("res://scripts/difficulty.gd")
const Rhythm = preload("res://scripts/rhythm_rush.gd")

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

func _ready_game(level: int):
    Difficulty.set_retry_level("rhythm", level)
    results.clear()
    var holder := Control.new()
    holder.size = Vector2(540, 820)
    root.add_child(holder)
    var game = Rhythm.new()
    holder.add_child(game)
    game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    game.finished.connect(_on_finished)
    game.start_game()
    for i in range(3):
        await process_frame
    return game

func _run() -> void:
    var problems: Array[String] = LevelData.validate("rhythm")
    for problem in problems:
        print("QA_DETAIL " + problem)
    if not _check(problems.is_empty(), "rhythm level data passes validation (50 levels)"):
        return
    if not _check(LevelData.max_level("rhythm") == 50, "Rhythm Rush allows 50 levels"):
        return
    if not _check(LevelData.rhythm_max_score(1) == 103 and LevelData.rhythm_max_score(30) == 4350, "perfect-run score follows the game's own scoring rule"):
        return
    var c1: Dictionary = LevelData.get_level("rhythm", 1)
    var c50: Dictionary = LevelData.get_level("rhythm", 50)
    var p1: Dictionary = c1["params"]
    var p50: Dictionary = c50["params"]
    if not _check(float(p1["beat_interval"]) > float(p50["beat_interval"]) and float(p1["hit_window"]) > float(p50["hit_window"]) and int(c1["goal_score"]) < int(c50["goal_score"]), "level 50 is faster, has tighter windows and a higher goal than level 1"):
        return
    if not _check(int(p1["lanes"]) == 2 and int(p50["lanes"]) == 4 and float(p1["chord_chance"]) == 0.0 and float(p50["chord_chance"]) > 0.0, "level 1 has 2 lanes and no chords, level 50 has 4 lanes and chords"):
        return
    # every level: legal chart, reachable goal
    var prev_goal := 0
    for n in range(1, 51):
        var cfg: Dictionary = LevelData.get_level("rhythm", n)
        if not _check(int(cfg["goal_score"]) >= prev_goal and int(cfg["goal_score"]) < int(cfg["params"]["max_score"]), "level %d goal is reachable and never lower than the level before" % n):
            return
        prev_goal = int(cfg["goal_score"])
    if not _check(LevelData.stars_from_result("rhythm", 1, {"score": int(c1["goal_score"])}) == 2 and LevelData.stars_from_result("rhythm", 1, {"score": int(c1["stars"]["three_score"])}) == 3, "goal gives 2 stars, the 3-star score gives 3"):
        return

    # ---------- the real game, level 3 ----------
    var cfg3: Dictionary = LevelData.get_level("rhythm", 3)
    var g = await _ready_game(3)
    if not _check(g.goal == int(cfg3["goal_score"]) and g.three_score == int(cfg3["stars"]["three_score"]), "level 3 loads goal and 3-star score"):
        return
    if not _check(g.notes.size() == (cfg3["params"]["chart"] as Array).size() and g.note_total == g.notes.size(), "the note list is built from the stored chart"):
        return
    if not _check(absf(g.hit_window - float(cfg3["params"]["hit_window"])) < 0.0001 and absf(g.beat_interval - float(cfg3["params"]["beat_interval"])) < 0.0001, "level 3 loads its timing windows"):
        return
    var first: Dictionary = g.notes[0]
    var t0: float = float(first["time"])
    var chart0: Array = cfg3["params"]["chart"][0]
    if not _check(absf(t0 - (2.6 + float(chart0[0]) * g.beat_interval)) < 0.0001 and int(first["lane"]) == int(chart0[1]), "first note time and lane come from the chart"):
        return
    # a perfect hit scores, a hit outside the window does not
    g.elapsed = t0 + g.hit_window + 0.05
    var before: int = g.score
    g._hit(int(first["lane"]))
    if not _check(g.hits == 0 and g.score == before, "a tap outside the hit window scores nothing"):
        return
    g.elapsed = t0
    g._hit(int(first["lane"]))
    if not _check(g.hits == 1 and g.score >= before + 100 and int(g.notes[0]["state"]) == 1, "a tap on the note scores a perfect hit"):
        return
    # a note left alone is counted as missed
    var second_time: float = float(g.notes[1]["time"])
    g.elapsed = second_time + g.hit_window + 0.01
    g._process(0.001)
    if not _check(g.misses >= 1 and int(g.notes[1]["state"]) == 2, "an unplayed note is counted as a miss"):
        return
    # play the whole chart perfectly: reaches the goal and the 3-star score, then the round ends
    g.get_parent().queue_free()
    g = await _ready_game(3)
    for i in range(g.notes.size()):
        g.elapsed = float(g.notes[i]["time"])
        g._hit(int(g.notes[i]["lane"]))
    if not _check(g.hits == g.notes.size() and g.score == int(cfg3["params"]["max_score"]), "a perfect run scores exactly max_score"):
        return
    g.elapsed = float(g.notes.back()["time"]) + g.hit_window + 0.5
    g._process(0.001)
    if not _check(results.size() == 1 and int(results[0]["score"]) >= g.three_score and int(results[0]["extra"]["goal"]) == g.goal, "a finished round reports score and goal"):
        return
    g.get_parent().queue_free()

    # a round with no taps ends below the goal
    g = await _ready_game(3)
    g.elapsed = float(g.notes.back()["time"]) + g.hit_window + 0.5
    g._process(0.001)
    if not _check(results.size() == 1 and int(results[0]["score"]) == 0 and int(results[0]["extra"]["hits"]) == 0, "a round with no taps scores 0"):
        return
    g.get_parent().queue_free()

    # ---------- level 50 ----------
    g = await _ready_game(50)
    if not _check(g.active_lanes == 4 and g.notes.size() >= 55 and absf(g.hit_window - float(p50["hit_window"])) < 0.0001, "level 50 loads 4 lanes, a long chart and tight windows"):
        return
    var chord_found := false
    for i in range(1, g.notes.size()):
        if absf(float(g.notes[i]["time"]) - float(g.notes[i - 1]["time"])) < 0.0001:
            chord_found = true
    if not _check(chord_found, "level 50 contains chords (two notes at the same time)"):
        return
    g.get_parent().queue_free()

    # ---------- no data: original rules ----------
    g = await _ready_game(1)
    g.level = 99
    g._restart()
    if not _check(g.goal == 0 and g.notes.size() > 0, "a level without data falls back to the original rules"):
        return
    g.get_parent().queue_free()

    print("QA_ALL_PASS rhythm_levels")
    quit(0)
