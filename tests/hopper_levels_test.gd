extends SceneTree
# Phase 30: Sky Hopper - level data, reach rule, goals, moving / crumbling platforms, platform width, the real game.
const LevelData = preload("res://scripts/level_data.gd")
const Difficulty = preload("res://scripts/difficulty.gd")
const Hopper = preload("res://scripts/sky_hopper.gd")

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
    Difficulty.set_retry_level("hopper", level)
    results.clear()
    var holder := Control.new()
    holder.size = Vector2(540, 820)
    root.add_child(holder)
    var game = Hopper.new()
    holder.add_child(game)
    game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    game.finished.connect(_on_finished)
    game.start_game()
    for i in range(3):
        await process_frame
    game.set_physics_process(false)      # the test drives the physics itself
    return game

func _run() -> void:
    var problems: Array[String] = LevelData.validate("hopper")
    for problem in problems:
        print("QA_DETAIL " + problem)
    if not _check(problems.is_empty(), "hopper level data passes validation (50 levels)"):
        return
    if not _check(LevelData.max_level("hopper") == 50, "Sky Hopper allows 50 levels"):
        return
    if not _check(LevelData.hopper_reach(82.0, 49.0) > 200.0 and LevelData.hopper_reach(112.0, 31.0) < 200.0, "jump reach shrinks with gap and platform width"):
        return
    var c1: Dictionary = LevelData.get_level("hopper", 1)
    var c50: Dictionary = LevelData.get_level("hopper", 50)
    if not _check(float(c1["params"]["half"]) > float(c50["params"]["half"]) and int(c1["goal_score"]) < int(c50["goal_score"]), "level 50 has narrower platforms and a higher goal than level 1"):
        return
    if not _check(float(c1["params"]["mover_chance"]) == 0.0 and float(c1["params"]["crumble_chance"]) == 0.0 and float(c50["params"]["mover_chance"]) > 0.0 and float(c50["params"]["crumble_chance"]) > 0.0, "level 1 has plain platforms, level 50 has moving and crumbling ones"):
        return
    if not _check(LevelData.stars_from_result("hopper", 1, {"score": int(c1["goal_score"])}) == 2 and LevelData.stars_from_result("hopper", 1, {"score": int(c1["stars"]["three_score"])}) == 3, "goal gives 2 stars, the summit score 3"):
        return

    # ---------- the real game, level 1 ----------
    var g = await _ready_game(1)
    if not _check(g.goal == int(c1["goal_score"]) and g.three_score == int(c1["stars"]["three_score"]) and absf(g.half - 49.0) < 0.01, "level 1 loads goal, 3-star score and platform width"):
        return
    if not _check(g.platforms.size() >= 30 and g.plat_info.size() == g.platforms.size(), "platform list and platform info stay in step"):
        return
    # landing on the edge of a platform bounces, just outside it does not
    var plat: Vector2 = g.platforms[1]
    g.player = Vector2(plat.x + g.half - 2.0, plat.y - 20.0)
    g.velocity = Vector2(0, 300)
    g._physics_process(0.02)
    if not _check(g.velocity.y == g.JUMP, "landing inside the platform width bounces"):
        return
    g.player = Vector2(plat.x + g.half + 3.0, plat.y - 20.0)
    g.velocity = Vector2(0, 300)
    g._physics_process(0.02)
    if not _check(g.velocity.y > 0.0, "landing just outside the platform width does not bounce"):
        return
    # reaching the goal does not end the run
    g.stars.clear()            # random stars must not add to the score here
    g.star_points = 0
    g.camera_y = 0.0
    g.player = Vector2(180, 300)
    g.velocity = Vector2(0, -100)
    g.highest = 440.0 - float(g.goal) * 6.0 - 6.0
    g._physics_process(0.016)
    print("QA_DETAIL goal=%d three=%d score=%d reached=%s running=%s results=%d" % [g.goal, g.three_score, g.score, str(g.goal_reached), str(g.running), results.size()])
    if not _check(g.goal_reached and g.running and results.is_empty(), "reaching the goal keeps the run going"):
        return
    # reaching the 3-star score ends it by itself, as cleared
    g.highest = 440.0 - float(g.three_score) * 6.0 - 6.0
    g.player.y = 300.0
    g._physics_process(0.016)
    if not _check(not g.running and results.size() == 1 and bool(results[0]["extra"]["completed"]) and int(results[0]["score"]) >= g.three_score, "reaching the summit score ends the run as cleared"):
        return
    g.get_parent().queue_free()

    # fall before the goal: nothing is sent until FINISH, and then it is not cleared
    g = await _ready_game(1)
    g._game_over()
    if not _check(not g.running and results.is_empty(), "a fall does not leave the game"):
        return
    g._finish_run()
    if not _check(results.size() == 1 and not bool(results[0]["extra"]["completed"]), "finishing before the goal reports not cleared"):
        return
    g.get_parent().queue_free()

    # stars count for the new rule
    g = await _ready_game(1)
    var before: int = g.score
    g.stars.clear()
    g.stars.append(Vector2(g.player.x, g.player.y))
    g._physics_process(0.016)
    if not _check(g.star_points == g.star_value and g.score >= before + g.star_value, "a star adds its own value to the score"):
        return
    g.get_parent().queue_free()

    # ---------- level 50: moving and crumbling platforms ----------
    g = await _ready_game(50)
    for i in range(300):
        g._add_platform()
    var movers := 0
    var crumbles := 0
    var consecutive_crumbles := false
    for i in range(g.plat_info.size()):
        var kind: int = int(g.plat_info[i]["kind"])
        movers += 1 if kind == 1 else 0
        crumbles += 1 if kind == 2 else 0
        if i > 0 and kind == 2 and int(g.plat_info[i - 1]["kind"]) == 2:
            consecutive_crumbles = true
    if not _check(movers > 10 and crumbles > 10 and not consecutive_crumbles, "level 50 has moving and crumbling platforms, never two crumbling in a row"):
        return
    var mover_index := -1
    for i in range(g.plat_info.size()):
        if int(g.plat_info[i]["kind"]) == 1:
            mover_index = i
            break
    # Deterministic: phase 0 puts the platform on its base, phase PI/2 puts it a full swing away.
    g.clock = 0.0
    g.plat_info[mover_index]["phase"] = 0.0
    g._update_platforms()
    var x_before: float = g.platforms[mover_index].x
    g.plat_info[mover_index]["phase"] = PI / 2.0
    g._update_platforms()
    var x_after: float = g.platforms[mover_index].x
    var base_x: float = float(g.plat_info[mover_index]["base_x"])
    if not _check(absf(x_before - base_x) < 0.01 and absf(x_after - x_before) > 0.5 and absf(x_after - base_x) <= g.mover_amp + 0.01, "a moving platform slides around its base position"):
        return
    var crumble_index := -1
    for i in range(g.plat_info.size()):
        if int(g.plat_info[i]["kind"]) == 2:
            crumble_index = i
            break
    var cp: Vector2 = g.platforms[crumble_index]
    g.player = Vector2(cp.x, cp.y - 20.0)
    g.velocity = Vector2(0, 300)
    g._physics_process(0.02)
    if not _check(float(g.plat_info[crumble_index]["broke_at"]) >= 0.0 and not bool(g.plat_info[crumble_index]["gone"]), "bouncing on a crumbling platform starts it breaking"):
        return
    g.clock += 0.5
    g._update_platforms()
    if not _check(bool(g.plat_info[crumble_index]["gone"]), "a crumbling platform is gone shortly after the bounce"):
        return
    g.player = Vector2(cp.x, cp.y - 20.0)
    g.velocity = Vector2(0, 300)
    g._physics_process(0.02)
    if not _check(g.velocity.y > 0.0, "a broken platform no longer bounces"):
        return
    g.get_parent().queue_free()

    # ---------- no data: original rules ----------
    g = await _ready_game(1)
    g.difficulty_level = 99
    g._load_level()
    if not _check(g.goal == 0 and absf(g.half - 49.0) < 0.01 and g.mover_chance == 0.0, "a level without data falls back to the original rules"):
        return
    g.get_parent().queue_free()

    print("QA_ALL_PASS hopper_levels")
    quit(0)
