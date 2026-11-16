extends SceneTree
# Phase 24: Fast Fingers and Whack-a-Mole 50-level data, and the real games running on new levels.
const LevelData = preload("res://scripts/level_data.gd")
const Difficulty = preload("res://scripts/difficulty.gd")
const Fast = preload("res://scripts/fast_fingers.gd")
const Whack = preload("res://scripts/whack_a_mole.gd")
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

func _start(game_id: String, level: int):
    Difficulty.set_retry_level(game_id, level)
    var holder := Control.new()
    holder.size = Vector2(540, 800)
    root.add_child(holder)
    var game = Fast.new() if game_id == "fast" else Whack.new()
    holder.add_child(game)
    game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    game.finished.connect(_on_finished)
    game.start_game()
    game.set_process(false)          # the tests advance time by calling _process() themselves
    return game

func _fast_points(hit_count: int) -> int:
    var total := 0
    for i in range(hit_count):
        total += 10 + mini(i, 10) * 2
    return total

func _run() -> void:
    # ---------- data ----------
    for game_id in ["fast", "whack"]:
        var problems: Array[String] = LevelData.validate(game_id)
        for problem in problems:
            print("QA_DETAIL " + problem)
        if not _check(problems.is_empty(), "%s level data passes validation (50 levels)" % game_id):
            return
        if not _check(LevelData.max_level(game_id) == 50, "%s allows 50 levels" % game_id):
            return
    var fast_goals := [30, 50, 75, 105, 135, 149, 162, 176, 189, 203]
    var whack_goals := [35, 50, 65, 85, 105, 116, 126, 137, 147, 158]
    var same := true
    for i in range(10):
        same = same and LevelData.goal_score("fast", i + 1) == fast_goals[i] and LevelData.goal_score("whack", i + 1) == whack_goals[i]
        same = same and LevelData.get_level("fast", i + 1)["stars"]["three_score"] == int(ceil(float(fast_goals[i]) * 1.6))
        same = same and LevelData.get_level("whack", i + 1)["stars"]["three_score"] == int(ceil(float(whack_goals[i]) * 1.6))
    if not _check(same, "levels 1-10 keep the shipped goals and the 160 percent 3-star rule"):
        return
    var times := [27.0, 25.0, 24.0, 22.0, 21.0]
    var sizes := [124.0, 112.0, 101.0, 92.0, 84.0]
    var legacy_fast := true
    for i in range(10):
        var p: Dictionary = LevelData.get_level("fast", i + 1)["params"]
        var want_time: float = times[i] if i < 5 else 20.0
        var want_size: float = sizes[i] if i < 5 else 84.0 - float(i + 1 - 5) * 1.5
        legacy_fast = legacy_fast and absf(float(p["round_seconds"]) - want_time) < 0.001 and absf(float(p["target_size"]) - want_size) < 0.001
        legacy_fast = legacy_fast and float(p["lifetime"]) == 0.0 and float(p["decoy_chance"]) == 0.0 and float(p["move_speed"]) == 0.0
    if not _check(legacy_fast, "Fast Fingers levels 1-10 keep the original time and target size, no new mechanics"):
        return
    var legacy_whack := true
    var snakes := [0.0, 0.04, 0.07, 0.10, 0.13]
    var visibility := [2.0, 1.85, 1.7, 1.55, 1.4]
    for i in range(10):
        var p: Dictionary = LevelData.get_level("whack", i + 1)["params"]
        var want_snake: float = snakes[i] if i < 5 else minf(0.29, 0.13 + float(i + 1 - 5) * 0.015)
        var want_vis: float = visibility[i] if i < 5 else 1.4 - float(i + 1 - 5) * 0.05
        legacy_whack = legacy_whack and absf(float(p["snake_chance"]) - want_snake) < 0.0005 and absf(float(p["visible_base"]) - want_vis) < 0.0005
        legacy_whack = legacy_whack and int(p["max_active"]) == 1 and absf(float(p["spawn_gap"]) - 0.15) < 0.0001 and int(p["snake_penalty"]) == 25
    if not _check(legacy_whack, "Whack-a-Mole levels 1-10 keep the original snake chance, visibility, gap and penalty"):
        return
    var probe = Probe.new()
    var goals_match := true
    for game_id in ["fast", "whack"]:
        for lv in [1, 10, 20, 35, 50]:
            goals_match = goals_match and probe._level_goal(game_id, lv) == LevelData.goal_score(game_id, lv)
    probe.free()
    if not _check(goals_match, "the shared results logic uses the data goals for both games"):
        return
    var stars_ok := true
    for game_id in ["fast", "whack"]:
        for lv in range(1, 51):
            var cfg: Dictionary = LevelData.get_level(game_id, lv)
            stars_ok = stars_ok and LevelData.stars_from_result(game_id, lv, {"score": int(cfg["stars"]["three_score"])}) == 3
            stars_ok = stars_ok and LevelData.stars_from_result(game_id, lv, {"score": int(cfg["goal_score"])}) == 2
            stars_ok = stars_ok and LevelData.stars_from_result(game_id, lv, {"score": int(cfg["goal_score"]) - 1}) == 1
    if not _check(stars_ok, "goal earns 2 stars, the 3-star score earns 3, below goal is 1 (both games, all levels)"):
        return
    var bounds_ok := true
    for lv in range(1, 51):
        bounds_ok = bounds_ok and LevelData.goal_score("fast", lv) <= int(LevelData.fast_max_score(float(LevelData.get_level("fast", lv)["params"]["round_seconds"])) * 0.85)
        bounds_ok = bounds_ok and LevelData.goal_score("whack", lv) <= int(LevelData.whack_max_score(20.0) * 0.85)
    if not _check(bounds_ok, "no goal needs more than 85 percent of the practical maximum"):
        return

    # ---------- Fast Fingers: real game ----------
    var fast = _start("fast", 1)
    await process_frame
    var fp: Dictionary = LevelData.get_level("fast", 1)["params"]
    if not _check(fast.difficulty_level == 1 and absf(fast.time_left - 27.0) < 0.01 and absf(fast.base_target_size - 124.0) < 0.01 and fast.lifetime == 0.0, "fast level 1 loads its data rules"):
        return
    for i in range(12):
        fast._hit()
    if not _check(fast.score == _fast_points(12) and fast.combo == 12 and fast.hits == 12, "fast combo scoring is unchanged (12 hits = %d points)" % _fast_points(12)):
        return
    fast.time_left = 0.001
    fast._process(0.1)
    if not _check(results.size() == 1 and results[0]["id"] == "fast" and int(results[0]["score"]) == _fast_points(12) and int(results[0]["extra"]["hits"]) == 12, "fast round end reports score, hits and misses"):
        return
    fast.get_parent().queue_free()
    results.clear()
    await process_frame

    # vanishing targets (level 25)
    var vanish = _start("fast", 25)
    await process_frame
    var vp: Dictionary = LevelData.get_level("fast", 25)["params"]
    if not _check(absf(vanish.lifetime - float(vp["lifetime"])) < 0.001 and vanish.lifetime > 0.0 and absf(vanish.time_left - 20.0) < 0.01, "fast level 25 loads a target lifetime"):
        return
    vanish._hit()
    vanish._hit()
    vanish._hit()
    var old_target = vanish.target
    vanish._process(vanish.lifetime * 0.5)
    if not _check(vanish.combo == 3 and vanish.target == old_target, "a target that has not expired stays and keeps the combo"):
        return
    vanish._process(vanish.lifetime * 0.6)
    if not _check(vanish.combo == 0 and vanish.misses == 1 and vanish.target != old_target and vanish.target_age == 0.0, "an expired target breaks the combo, counts a miss and respawns"):
        return
    vanish.get_parent().queue_free()
    await process_frame

    # decoys (level 35)
    var decoys = _start("fast", 35)
    await process_frame
    var dp: Dictionary = LevelData.get_level("fast", 35)["params"]
    if not _check(decoys.decoy_chance > 0.0 and decoys.decoy_penalty == int(dp["decoy_penalty"]), "fast level 35 loads decoy rules"):
        return
    for i in range(5):
        decoys._hit()
    var before_score: int = decoys.score
    decoys._spawn_decoy()
    decoys._decoy_hit()
    if not _check(decoys.combo == 0 and decoys.score == maxi(0, before_score - decoys.decoy_penalty) and decoys.misses == 1, "tapping a decoy costs points and breaks the combo"):
        return
    decoys.score = 3
    decoys._spawn_decoy()
    decoys._decoy_hit()
    if not _check(decoys.score == 0, "a decoy never pushes the score below zero"):
        return
    decoys.get_parent().queue_free()
    await process_frame

    # moving targets (level 45)
    var mover = _start("fast", 45)
    await process_frame
    await process_frame
    var mp: Dictionary = LevelData.get_level("fast", 45)["params"]
    if not _check(absf(mover.move_speed - float(mp["move_speed"])) < 0.01 and mover.move_speed > 0.0 and mover.target_velocity.length() > 1.0, "fast level 45 targets get a velocity"):
        return
    if mover.area.size.x > mover.base_target_size * 2.0 and mover.area.size.y > mover.base_target_size * 2.0:
        mover.target.position = Vector2(10, 10)
        var start_pos: Vector2 = mover.target.position
        for i in range(10):
            mover._process(0.05)
            mover.target_age = 0.0          # keep the target alive; only movement is under test
        var moved: bool = mover.target.position.distance_to(start_pos) > 1.0
        var inside: bool = mover.target.position.x >= 0.0 and mover.target.position.y >= 0.0 and mover.target.position.x <= mover.area.size.x and mover.target.position.y <= mover.area.size.y
        if not _check(moved and inside, "moving targets drift and stay inside the play area"):
            return
    else:
        print("QA_NOTE play area was not laid out in this run; movement check skipped")
    mover.get_parent().queue_free()
    await process_frame

    # ---------- Whack-a-Mole: real game ----------
    var whack = _start("whack", 1)
    await process_frame
    if not _check(whack.max_active == 1 and whack.snake_penalty == 25 and absf(whack.seconds_left - 20.0) < 0.01 and whack.data_rules, "whack level 1 loads its data rules"):
        return
    whack.next_spawn = 0.0
    whack._process(0.016)
    if not _check(whack._live_count() == 1 and whack.active_slot >= 0, "one mole spawns when the countdown ends"):
        return
    var slot: int = whack.active_slot
    whack.slot_decoy[slot] = false
    whack._tap(slot)
    if not _check(whack.hits == 1 and whack.score == 12 and whack._live_count() == 0 and whack.active_slot == -1 and absf(whack.next_spawn - 0.15) < 0.001, "hitting a mole scores 12, clears the hole and waits 0.15 s"):
        return
    whack._tap((slot + 1) % 9)
    if not _check(whack.combo == 0 and whack.misses == 1, "tapping an empty hole breaks the combo"):
        return
    whack.get_parent().queue_free()
    await process_frame

    # snake penalty and expiry on a new single-mole level (25)
    var quick = _start("whack", 25)
    await process_frame
    var qp: Dictionary = LevelData.get_level("whack", 25)["params"]
    if not _check(quick.snake_penalty == int(qp["snake_penalty"]) and quick.snake_penalty >= 25 and absf(quick.visible_min - float(qp["visible_min"])) < 0.001, "whack level 25 loads its data rules"):
        return
    quick.next_spawn = 0.0
    quick._process(0.016)
    var qs: int = quick.active_slot
    quick.slot_decoy[qs] = true
    quick.score = 100
    quick._tap(qs)
    if not _check(quick.score == 100 - quick.snake_penalty and quick.combo == 0, "a snake costs the level's penalty (%d)" % quick.snake_penalty):
        return
    quick.next_spawn = 0.0
    quick._process(0.016)
    qs = quick.active_slot
    quick.slot_decoy[qs] = false
    quick.combo = 4
    quick.slot_timer[qs] = 0.01
    quick._process(0.05)
    if not _check(quick._live_count() == 0 and quick.combo == 0 and quick.misses == 1, "a mole that leaves unhit breaks the combo"):
        return
    quick.get_parent().queue_free()
    await process_frame

    # several moles at once (level 35: two, level 50: three)
    for pair in [[35, 2], [50, 3]]:
        var level: int = pair[0]
        var want: int = pair[1]
        var multi = _start("whack", level)
        await process_frame
        var cfg: Dictionary = LevelData.get_level("whack", level)["params"]
        if not _check(multi.max_active == want and int(cfg["max_active"]) == want, "whack level %d allows %d moles at once" % [level, want]):
            return
        for i in range(want):
            multi.next_spawn = 0.0
            multi._process(0.016)
        if not _check(multi._live_count() == want, "whack level %d shows %d moles together" % [level, want]):
            return
        multi.next_spawn = 0.0
        multi._process(0.016)
        if not _check(multi._live_count() == want, "whack level %d never shows more than %d moles" % [level, want]):
            return
        var expected_time: float = maxf(float(cfg["visible_min"]), float(cfg["visible_base"]))
        var timers_ok := true
        for i in range(9):
            if multi.slot_live[i]:
                timers_ok = timers_ok and absf(multi.slot_timer[i] - expected_time) < 0.08
        if not _check(timers_ok, "whack level %d moles use the level's visibility time" % level):
            return
        var first_slot: int = multi.active_slot
        multi.slot_decoy[first_slot] = false
        multi._tap(first_slot)
        if not _check(multi._live_count() == want - 1 and multi.hits == 1, "hitting one mole leaves the others up"):
            return
        multi.get_parent().queue_free()
        await process_frame

    Difficulty.clear_retry_level("fast")
    Difficulty.clear_retry_level("whack")
    await process_frame
    await process_frame
    print("QA_RESULT=PASS Fast Fingers and Whack-a-Mole 50-level data and rules")
    quit(0)
