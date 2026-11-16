extends SceneTree
# Phase 34: Fruit Catch - level data, goals, golden fruit, swaying objects, catch width, bombs, the real game.
const LevelData = preload("res://scripts/level_data.gd")
const Difficulty = preload("res://scripts/difficulty.gd")
const Fruit = preload("res://scripts/fruit_catch.gd")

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
    Difficulty.set_retry_level("fruit", level)
    results.clear()
    var holder := Control.new()
    holder.size = Vector2(540, 820)
    root.add_child(holder)
    var game = Fruit.new()
    holder.add_child(game)
    game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    game.finished.connect(_on_finished)
    game.start_game()
    for i in range(3):
        await process_frame
    game.set_process(false)      # the test drives the clock itself
    game.spawn_timer = 999.0
    return game

func _drop(g, dx: float, bomb: bool, gold: bool = false) -> void:
    g.objects.clear()
    g.objects.append({"x": g.player_x + dx, "y": 0.87, "bomb": bomb, "gold": gold, "color": 0})

func _run() -> void:
    var problems: Array[String] = LevelData.validate("fruit")
    for problem in problems:
        print("QA_DETAIL " + problem)
    if not _check(problems.is_empty(), "fruit level data passes validation (50 levels)"):
        return
    if not _check(LevelData.max_level("fruit") == 50, "Fruit Catch allows 50 levels"):
        return
    var c1: Dictionary = LevelData.get_level("fruit", 1)
    var c10: Dictionary = LevelData.get_level("fruit", 10)
    var c50: Dictionary = LevelData.get_level("fruit", 50)
    var p1: Dictionary = c1["params"]
    var p50: Dictionary = c50["params"]
    if not _check(float(p1["round_length"]) < float(p50["round_length"]) and float(p1["speed_start"]) < float(p50["speed_start"]) and float(p1["spawn_min"]) > float(p50["spawn_min"]) and float(p1["catch_half"]) > float(p50["catch_half"]) and float(p1["bomb_max"]) < float(p50["bomb_max"]) and int(c1["goal_score"]) < int(c50["goal_score"]), "level 50 is longer, faster and denser with more bombs, a narrower basket and a higher goal than level 1"):
        return
    if not _check(float(p1["gold_chance"]) == 0.0 and float(p1["sway_chance"]) == 0.0 and float(p50["gold_chance"]) > 0.0 and float(p50["sway_chance"]) > 0.0, "level 1 has plain fruit, level 50 has golden and swaying fruit"):
        return
    var prev_goal := 0
    for n in range(1, 51):
        var cfg: Dictionary = LevelData.get_level("fruit", n)
        if not _check(int(cfg["goal_score"]) >= prev_goal and int(cfg["stars"]["three_score"]) > int(cfg["goal_score"]), "level %d goal never falls and 3 stars need more than the goal" % n):
            return
        prev_goal = int(cfg["goal_score"])
    if not _check(LevelData.stars_from_result("fruit", 1, {"score": int(c1["goal_score"])}) == 2 and LevelData.stars_from_result("fruit", 1, {"score": int(c1["stars"]["three_score"])}) == 3 and LevelData.stars_from_result("fruit", 1, {"score": int(c1["goal_score"]) - 10}) == 1, "goal gives 2 stars, the 3-star score gives 3, below the goal 1"):
        return

    # ---------- the real game, level 1 ----------
    var g = await _ready_game(1)
    var goal1: int = int(c1["goal_score"])
    if not _check(g.goal == goal1 and g.three_score == int(c1["stars"]["three_score"]) and absf(g.round_length - float(p1["round_length"])) < 0.01 and absf(g.catch_half - float(p1["catch_half"])) < 0.0001, "level 1 loads goal, 3-star score, round length and catch width"):
        return
    if not _check(g.hud.text.find("/ %d" % goal1) >= 0, "the HUD shows score / goal"):
        return
    g.player_x = 0.5
    _drop(g, 0.0, false)
    g._process(0.001)
    if not _check(g.score == 10 and g.fruit_caught == 1 and g.objects.is_empty(), "a plain fruit scores 10"):
        return
    # the catch width is the level's catch_half
    _drop(g, g.catch_half - 0.01, false)
    g._process(0.001)
    if not _check(g.fruit_caught == 2, "a fruit just inside the catch width is caught"):
        return
    _drop(g, g.catch_half + 0.02, false)
    g._process(0.001)
    if not _check(g.fruit_caught == 2 and g.objects.size() == 1, "a fruit just outside the catch width is missed"):
        return
    # reaching the goal does not end the round
    g.score = goal1 - 10
    _drop(g, 0.0, false)
    g._process(0.001)
    if not _check(g.goal_reached and g.running and results.is_empty() and g.score == goal1, "reaching the goal keeps the round going"):
        return
    # a bomb after the goal ends the round as cleared
    _drop(g, 0.0, true)
    g._process(0.001)
    if not _check(not g.running and results.size() == 1 and bool(results[0]["extra"]["completed"]) and int(results[0]["extra"]["goal"]) == goal1 and int(results[0]["score"]) == goal1, "a bomb after the goal ends the round as cleared"):
        return
    g.get_parent().queue_free()

    # a bomb before the goal: not cleared
    g = await _ready_game(1)
    _drop(g, 0.0, true)
    g._process(0.001)
    if not _check(not g.running and results.size() == 1 and not bool(results[0]["extra"]["completed"]) and int(results[0]["extra"]["bombs_hit"]) == 1, "a bomb before the goal ends the round, not cleared"):
        return
    g.get_parent().queue_free()

    # the round ends by the clock
    g = await _ready_game(1)
    g.score = goal1
    g.elapsed = g.round_length - 0.01
    g._process(0.02)
    if not _check(not g.running and results.size() == 1 and bool(results[0]["extra"]["completed"]), "the round ends when round_length is over"):
        return
    g.get_parent().queue_free()

    # ---------- level 10: golden fruit ----------
    g = await _ready_game(10)
    if not _check(g.gold_chance > 0.0 and g.gold_value == 30, "level 10 has golden fruit worth 30"):
        return
    g.player_x = 0.5
    _drop(g, 0.0, false, true)
    g._process(0.001)
    if not _check(g.score == 30, "a golden fruit scores its gold value"):
        return
    g.get_parent().queue_free()

    # ---------- level 50 ----------
    g = await _ready_game(50)
    var bombs := 0
    var golds := 0
    var sways := 0
    for i in range(600):
        g.objects.clear()
        g._spawn_object()
        var o: Dictionary = g.objects[0]
        bombs += 1 if bool(o["bomb"]) else 0
        golds += 1 if bool(o["gold"]) else 0
        sways += 1 if bool(o["sway"]) else 0
        if not _check(not (bool(o["bomb"]) and bool(o["gold"])), "a bomb is never golden"):
            return
    if not _check(bombs > 600 * (g.bomb_start - 0.07) and bombs < 600 * (g.bomb_start + 0.07) and golds > 20 and sways > 600 * 0.55 and sways < 600 * 0.85, "level 50 spawns the configured share of bombs, golden and swaying objects (%d bombs, %d golden, %d swaying of 600)" % [bombs, golds, sways]):
        return
    g.objects.clear()
    g.objects.append({"x": 0.5, "base": 0.5, "y": 0.3, "bomb": false, "gold": false, "sway": true, "phase": 0.0, "color": 0})
    g._process(0.3)
    var expected: float = 0.5 + g.SWAY_AMP * sin(0.0 + g.elapsed * g.SWAY_W)
    if not _check(absf(float(g.objects[0]["x"]) - expected) < 0.0001 and absf(float(g.objects[0]["x"]) - 0.5) > 0.01, "a swaying object swings around its base position"):
        return
    g.get_parent().queue_free()

    # ---------- no data: original rules ----------
    g = await _ready_game(1)
    g.level = 99
    g._load_level()
    if not _check(g.goal == 0 and absf(g.round_length - 40.0) < 0.01 and absf(g.catch_half - 0.115) < 0.0001 and g.gold_chance == 0.0 and g.sway_chance == 0.0, "a level without data falls back to the original rules"):
        return
    g.get_parent().queue_free()

    print("QA_ALL_PASS fruit_levels")
    quit(0)
