extends SceneTree
# Phase 32: Neon Dodge - level data, goals, round length, aimed / drifting hazards, hazard walls, the real game.
const LevelData = preload("res://scripts/level_data.gd")
const Difficulty = preload("res://scripts/difficulty.gd")
const Dodge = preload("res://scripts/neon_dodge.gd")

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
    Difficulty.set_retry_level("dodge", level)
    results.clear()
    var holder := Control.new()
    holder.size = Vector2(540, 820)
    root.add_child(holder)
    var game = Dodge.new()
    holder.add_child(game)
    game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    game.finished.connect(_on_finished)
    game.start_game()
    for i in range(3):
        await process_frame
    game.set_process(false)      # the test drives the clock itself
    game.spawn_clock = 999.0
    return game

func _run() -> void:
    var problems: Array[String] = LevelData.validate("dodge")
    for problem in problems:
        print("QA_DETAIL " + problem)
    if not _check(problems.is_empty(), "dodge level data passes validation (50 levels)"):
        return
    if not _check(LevelData.max_level("dodge") == 50, "Neon Dodge allows 50 levels"):
        return
    var c1: Dictionary = LevelData.get_level("dodge", 1)
    var c50: Dictionary = LevelData.get_level("dodge", 50)
    var p1: Dictionary = c1["params"]
    var p50: Dictionary = c50["params"]
    if not _check(float(p1["round_length"]) < float(p50["round_length"]) and float(p1["speed_start"]) < float(p50["speed_start"]) and float(p1["spawn_min"]) > float(p50["spawn_min"]) and int(c1["goal_score"]) < int(c50["goal_score"]), "level 50 has a longer round, faster and denser hazards and a higher goal than level 1"):
        return
    if not _check(float(p1["aim_chance"]) == 0.0 and float(p1["drift_chance"]) == 0.0 and float(p1["wave_interval"]) == 0.0 and float(p50["aim_chance"]) > 0.0 and float(p50["drift_chance"]) > 0.0 and float(p50["wave_interval"]) > 0.0, "level 1 has plain hazards, level 50 has aimed, drifting and wall hazards"):
        return
    var prev_goal := 0
    for n in range(1, 51):
        var cfg: Dictionary = LevelData.get_level("dodge", n)
        if not _check(int(cfg["goal_score"]) >= prev_goal and int(cfg["goal_score"]) < int(cfg["params"]["round_length"]) and int(cfg["stars"]["three_score"]) == int(cfg["params"]["round_length"]), "level %d goal is below the round length and never lower than the level before" % n):
            return
        prev_goal = int(cfg["goal_score"])
    if not _check(LevelData.stars_from_result("dodge", 1, {"score": int(c1["goal_score"])}) == 2 and LevelData.stars_from_result("dodge", 1, {"score": int(p1["round_length"])}) == 3, "goal gives 2 stars, surviving the whole round gives 3"):
        return

    # ---------- the real game, level 1 ----------
    var g = await _ready_game(1)
    var goal1: int = int(c1["goal_score"])
    if not _check(g.goal == goal1 and absf(g.round_length - float(p1["round_length"])) < 0.01 and absf(g.speed_start - float(p1["speed_start"])) < 0.01, "level 1 loads goal, round length and speed"):
        return
    if not _check(g.hud.text.find("GOAL %d" % goal1) >= 0, "the HUD shows the goal"):
        return
    # reaching the goal does not end the run
    g.elapsed = float(goal1) - 0.5
    g._process(0.6)
    if not _check(g.goal_reached and g.running and results.is_empty() and g.score == goal1, "reaching the goal keeps the run going"):
        return
    # surviving the whole round ends it as cleared with 3-star score
    g.elapsed = g.round_length - 0.01
    g._process(0.02)
    if not _check(not g.running and results.size() == 1 and int(results[0]["score"]) == int(p1["round_length"]) and bool(results[0]["extra"]["completed"]) and bool(results[0]["extra"]["full"]), "surviving the round finishes as cleared, full"):
        return
    g.get_parent().queue_free()

    # hit before the goal: not cleared
    g = await _ready_game(1)
    g.elapsed = 2.0
    g.hazards.clear()
    g.hazards.append({"x": g.player_x, "y": 0.86})
    g._process(0.001)
    if not _check(not g.running and results.size() == 1 and not bool(results[0]["extra"]["completed"]) and int(results[0]["extra"]["goal"]) == goal1, "a hit before the goal reports not cleared"):
        return
    g.get_parent().queue_free()

    # a hit after the goal counts as cleared (score = seconds survived)
    g = await _ready_game(1)
    g.elapsed = float(goal1) + 1.2
    g.hazards.clear()
    g.hazards.append({"x": g.player_x, "y": 0.86})
    g._process(0.001)
    if not _check(results.size() == 1 and bool(results[0]["extra"]["completed"]) and int(results[0]["score"]) == goal1 + 1 and not bool(results[0]["extra"]["full"]), "a hit after the goal still counts as cleared, not full"):
        return
    g.get_parent().queue_free()

    # ---------- level 50: aimed, drifting hazards and walls ----------
    g = await _ready_game(50)
    if not _check(g.wave_interval > 0.0 and g.aim_chance > 0.4 and g.drift_chance > 0.3, "level 50 loads walls, aimed and drifting hazards"):
        return
    g.player_x = 0.2
    var aimed := 0
    var drifting := 0
    for i in range(300):
        g.hazards.clear()
        g._spawn_hazard()
        var h: Dictionary = g.hazards[0]
        if absf(float(h["x"]) - 0.2) <= g.aim_spread + 0.001:
            aimed += 1
        if absf(float(h.get("vx", 0.0))) > 0.0:
            drifting += 1
            if not _check(absf(absf(float(h["vx"])) - g.drift_speed) < 0.0001, "a drifting hazard slides at drift_speed"):
                return
    if not _check(aimed > 120 and drifting > 60 and drifting < 220, "many hazards are aimed at the orb and some drift sideways (%d aimed, %d drifting of 300)" % [aimed, drifting]):
        return
    g.hazards.clear()
    g.hazards.append({"x": 0.5, "y": 0.3, "vx": 0.1})
    g._process(0.5)
    if not _check(float(g.hazards[0]["x"]) > 0.54, "a drifting hazard moves sideways while it falls"):
        return
    # a wall: 7 slots, 1-2 missing in a row, no single hazards right after it
    g.hazards.clear()
    g.wave_clock = 0.0
    g.spawn_clock = 0.0
    g._process(0.01)
    var wall: Array = []
    for h2 in g.hazards:
        if float(h2["y"]) < 0.0:
            wall.append(h2)
    if not _check(wall.size() == 5 or wall.size() == 6, "a wall has 5 or 6 hazards (1 or 2 slots missing)"):
        return
    var slots: Array = []
    for h3 in wall:
        for k in range(7):
            if absf(float(h3["x"]) - float(g.SLOT_X[k])) < 0.001:
                slots.append(k)
    var missing: Array = []
    for k in range(7):
        if not slots.has(k):
            missing.append(k)
    var contiguous := true
    for i in range(1, missing.size()):
        if int(missing[i]) != int(missing[i - 1]) + 1:
            contiguous = false
    if not _check(slots.size() == wall.size() and contiguous, "the missing slots of a wall are neighbours"):
        return
    if not _check(g.spawn_clock >= 0.79 and g.wave_clock > g.wave_interval - 0.1, "no single hazard follows a wall for 0.8 s and the wall timer restarts"):
        return
    g.get_parent().queue_free()

    # ---------- no data: original rules ----------
    g = await _ready_game(1)
    g.level = 99
    g._load_level()
    if not _check(g.goal == 0 and absf(g.round_length - 35.0) < 0.01 and absf(g.spawn_min - 0.38) < 0.001 and g.wave_interval == 0.0, "a level without data falls back to the original rules"):
        return
    g.get_parent().queue_free()

    print("QA_ALL_PASS dodge_levels")
    quit(0)
