extends SceneTree
# Phase 36: Rune Runner - level data, goals, golden runes, crystal walls, scoring, the real game.
const LevelData = preload("res://scripts/level_data.gd")
const Difficulty = preload("res://scripts/difficulty.gd")
const Runner = preload("res://scripts/rune_runner.gd")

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
    Difficulty.set_retry_level("runner", level)
    results.clear()
    var holder := Control.new()
    holder.size = Vector2(540, 820)
    root.add_child(holder)
    var game = Runner.new()
    holder.add_child(game)
    game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    game.finished.connect(_on_finished)
    game.start_game()
    for i in range(3):
        await process_frame
    game.set_process(false)      # the test drives the clock itself
    game.spawn_timer = 999.0
    return game

func _drop(g, lane: int, kind: String, value: int = 12) -> void:
    g.objects.clear()
    g.objects.append({"lane": lane, "y": 0.85, "type": kind, "hit": false, "value": value})

func _run() -> void:
    var problems: Array[String] = LevelData.validate("runner")
    for problem in problems:
        print("QA_DETAIL " + problem)
    if not _check(problems.is_empty(), "runner level data passes validation (50 levels)"):
        return
    if not _check(LevelData.max_level("runner") == 50, "Rune Runner allows 50 levels"):
        return
    var c1: Dictionary = LevelData.get_level("runner", 1)
    var c50: Dictionary = LevelData.get_level("runner", 50)
    var p1: Dictionary = c1["params"]
    var p50: Dictionary = c50["params"]
    if not _check(float(p1["round_length"]) < float(p50["round_length"]) and float(p1["speed_start"]) < float(p50["speed_start"]) and float(p1["spawn_min"]) > float(p50["spawn_min"]) and float(p1["hazard_chance"]) < float(p50["hazard_chance"]) and int(c1["goal_score"]) < int(c50["goal_score"]), "level 50 is longer, faster and denser with more crystals and a higher goal than level 1"):
        return
    if not _check(float(p1["wall_chance"]) == 0.0 and float(p1["gold_chance"]) == 0.0 and float(p50["wall_chance"]) > 0.0 and float(p50["gold_chance"]) > 0.0, "level 1 has single objects, level 50 has walls and golden runes"):
        return
    var prev_goal := 0
    for n in range(1, 51):
        var cfg: Dictionary = LevelData.get_level("runner", n)
        if not _check(int(cfg["goal_score"]) >= prev_goal and int(cfg["stars"]["three_score"]) > int(cfg["goal_score"]), "level %d goal never falls and 3 stars need more than the goal" % n):
            return
        prev_goal = int(cfg["goal_score"])
    if not _check(LevelData.stars_from_result("runner", 1, {"score": int(c1["goal_score"])}) == 2 and LevelData.stars_from_result("runner", 1, {"score": int(c1["stars"]["three_score"])}) == 3 and LevelData.stars_from_result("runner", 1, {"score": int(c1["goal_score"]) - 1}) == 1, "goal gives 2 stars, the 3-star score gives 3, below the goal 1"):
        return

    # ---------- the real game, level 1 ----------
    var g = await _ready_game(1)
    var goal1: int = int(c1["goal_score"])
    if not _check(g.data_mode and g.goal == goal1 and g.three_score == int(c1["stars"]["three_score"]) and absf(g.round_length - float(p1["round_length"])) < 0.01, "level 1 loads goal, 3-star score and run length"):
        return
    if not _check(g.hud.text.find("/ %d" % goal1) >= 0, "the HUD shows score / goal"):
        return
    _drop(g, 1, "rune")
    g._process(0.001)
    if not _check(g.score == 12 and g.rune_points == 12 and g.objects.is_empty(), "a rune in the player's lane scores 12"):
        return
    _drop(g, 1, "rune", 30)
    g._process(0.001)
    if not _check(g.rune_points == 42 and g.score == 42, "a golden rune scores its value"):
        return
    _drop(g, 0, "rune")
    g._process(0.001)
    if not _check(g.rune_points == 42, "a rune in another lane is not collected"):
        return
    _drop(g, 2, "hazard")
    g._process(0.001)
    if not _check(g.running, "a crystal in another lane does no harm"):
        return
    g.elapsed = 5.2
    g._process(0.001)
    if not _check(g.score == 42 + 5, "every second survived adds a point"):
        return
    # a crystal in the player's lane ends the run
    _drop(g, 1, "hazard")
    g._process(0.001)
    if not _check(not g.running and results.size() == 1 and str(results[0]["id"]) == "runner" and not bool(results[0]["extra"]["completed"]) and int(results[0]["extra"]["goal"]) == goal1, "a crystal ends the run, not cleared below the goal"):
        return
    g.get_parent().queue_free()

    # a crystal after the goal still counts as cleared
    g = await _ready_game(1)
    g.rune_points = goal1
    g.elapsed = 4.0
    _drop(g, 1, "hazard")
    g._process(0.001)
    if not _check(results.size() == 1 and bool(results[0]["extra"]["completed"]) and int(results[0]["score"]) >= goal1, "a crystal after the goal ends the run as cleared"):
        return
    g.get_parent().queue_free()

    # surviving the whole run
    g = await _ready_game(1)
    g.rune_points = 100
    g.elapsed = g.round_length - 0.01
    g._process(0.02)
    if not _check(not g.running and results.size() == 1 and int(results[0]["score"]) == 100 + int(g.round_length), "the run ends after round_length seconds with a point per second"):
        return
    g.get_parent().queue_free()

    # the first 3 seconds only bring runes
    g = await _ready_game(50)
    g.elapsed = 1.0
    var odd := 0
    for i in range(100):
        g.objects.clear()
        g._spawn_object()
        if g.objects.size() != 1 or str(g.objects[0]["type"]) != "rune":
            odd += 1
    if not _check(odd == 0, "during the first 3 seconds only single runes appear"):
        return

    # ---------- level 50: walls ----------
    g.elapsed = 10.0
    var walls := 0
    var golds := 0
    var adjacent := true
    for i in range(400):
        g.objects.clear()
        var before: int = g.last_free
        g._spawn_object()
        var hazards: Array = []
        var runes: Array = []
        for o in g.objects:
            if str(o["type"]) == "hazard":
                hazards.append(int(o["lane"]))
            else:
                runes.append(o)
                if int(o["value"]) > 12:
                    golds += 1
        if hazards.size() == 2:
            walls += 1
            if hazards[0] == hazards[1] or absi(int(g.last_free) - before) > 1:
                adjacent = false
            for r in runes:
                if int(r["lane"]) != int(g.last_free):
                    adjacent = false
            if hazards.has(int(g.last_free)):
                adjacent = false
    if not _check(adjacent, "a wall has crystals in two different lanes, a free lane next to the last free lane, and its rune only in the free lane"):
        return
    if not _check(walls > 400 * (g.wall_chance - 0.1) and walls < 400 * (g.wall_chance + 0.1) and golds > 5, "level 50 spawns the configured share of walls and some golden runes (%d walls, %d golden of 400)" % [walls, golds]):
        return
    g.get_parent().queue_free()

    # ---------- no data: original rules ----------
    g = await _ready_game(99)
    if not _check(not g.data_mode and g.three_score == 0 and absf(g.round_length - 40.0) < 0.01 and g.wall_chance == 0.0, "a level without data falls back to the original rules"):
        return
    g.get_parent().queue_free()

    print("QA_ALL_PASS runner_levels")
    quit(0)
