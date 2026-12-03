extends SceneTree
# Phase 49/50: one test for every game built on the shared framework. Run it with --game=<id>  (pulse, clock, lights, pipes, slicer, echo, flood, glide, mender, lift, sorter, flash, swap, mirror, runes, trail, blocks, orbit, cove, golf, bricks, sprites, rally, guard, maze, herd, lane, bumper, claw, pyramid, blend, bridges, dice).
# It checks the level data (all 50 levels), the rules, and plays the real game through its public functions.
const LevelData = preload("res://scripts/level_data.gd")
const Difficulty = preload("res://scripts/difficulty.gd")
const Registry = preload("res://scripts/game_registry.gd")
const PulseRules = preload("res://scripts/games/pulse_pop_rules.gd")
const ClockRules = preload("res://scripts/games/stop_the_clock_rules.gd")
const LightsRules = preload("res://scripts/games/lantern_lights_rules.gd")
const PipeRules = preload("res://scripts/games/pipe_flow_rules.gd")
const SlicerRules = preload("res://scripts/games/crystal_slicer_rules.gd")
const EchoRules = preload("res://scripts/games/echo_tiles_rules.gd")
const FloodRules = preload("res://scripts/games/paint_flood_rules.gd")
const GlideRules = preload("res://scripts/games/ice_glide_rules.gd")
const MenderRules = preload("res://scripts/games/meteor_mender_rules.gd")
const LiftRules = preload("res://scripts/games/lantern_lift_rules.gd")
const SorterRules = preload("res://scripts/games/gate_sorter_rules.gd")
const FlashRules = preload("res://scripts/games/flash_count_rules.gd")
const SwapRules = preload("res://scripts/games/crystal_swap_rules.gd")
const MirrorRules = preload("res://scripts/games/mirror_maze_rules.gd")
const RuneRules = preload("res://scripts/games/rune_squares_rules.gd")
const TrailRules = preload("res://scripts/games/number_trail_rules.gd")
const BlocksRules = preload("res://scripts/games/block_fit_rules.gd")
const OrbitRules = preload("res://scripts/games/orbit_shot_rules.gd")
const CoveRules = preload("res://scripts/games/cannon_cove_rules.gd")
const GolfRules = preload("res://scripts/games/meadow_golf_rules.gd")
const BricksRules = preload("res://scripts/games/bounce_bricks_rules.gd")
const SpritesRules = preload("res://scripts/games/sling_sprites_rules.gd")
const RallyRules = preload("res://scripts/games/ricochet_rally_rules.gd")
const GuardRules = preload("res://scripts/games/star_guard_rules.gd")
const MazeRules = preload("res://scripts/games/treasure_maze_rules.gd")
const HerdRules = preload("res://scripts/games/herd_home_rules.gd")
const LaneRules = preload("res://scripts/games/lane_defender_rules.gd")
const BumperRules = preload("res://scripts/games/bumper_bounce_rules.gd")
const ClawRules = preload("res://scripts/games/claw_grab_rules.gd")
const PyramidRules = preload("res://scripts/games/pair_pyramid_rules.gd")
const BlendRules = preload("res://scripts/games/color_blend_rules.gd")
const BridgesRules = preload("res://scripts/games/number_bridges_rules.gd")
const DiceRules = preload("res://scripts/games/dice_quest_rules.gd")

var results: Array = []
var game_id := ""
var failed := false

func _initialize() -> void:
    # 73.0: this test starts games that are for sale, so it owns every game.
    load("res://scripts/main.gd").every_game_owned = true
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
        failed = true
        quit(2)
        return false
    print("QA_PASS " + message)
    return true

func _on_finished(id: String, score: int, extra: Dictionary) -> void:
    results.append({"id": id, "score": score, "extra": extra})

func _ready_game(level: int):
    Difficulty.set_retry_level(game_id, level)
    results.clear()
    var holder := Control.new()
    holder.size = Vector2(540, 820)
    root.add_child(holder)
    var game = Registry.create(game_id)
    holder.add_child(game)
    game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    game.finished.connect(_on_finished)
    game.start_game()
    for i in range(3):
        await process_frame
    return game

func _run() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--game="):
            game_id = arg.trim_prefix("--game=")
    var directory := OS.get_user_data_dir().replace("\\", "/").to_lower()
    if not _check(directory.contains("phase_49_") or directory.contains("phase_50_") or directory.contains("phase_51_") or directory.contains("phase_52_") or directory.contains("phase_53_") or directory.contains("phase_54_") or directory.contains("phase_55_") or directory.contains("phase_56_") or directory.contains("phase_57_"), "isolated user-data directory"):
        return
    if not _check(Registry.has(game_id), "the game is in the registry"):
        return

    # ---- level data ----
    var problems: Array[String] = LevelData.validate(game_id)
    for problem in problems:
        print("QA_DETAIL " + problem)
    if not _check(problems.is_empty(), "%s level data passes validation (50 levels)" % game_id):
        return
    if not _check(LevelData.max_level(game_id) == 50 and LevelData.CONVERTED_GAMES.has(game_id), "the game allows 50 levels and is a converted game"):
        return
    var c1: Dictionary = LevelData.get_level(game_id, 1)
    var c50: Dictionary = LevelData.get_level(game_id, 50)
    if not _check(str(c1["tier"]) == "Tutorial" and str(c50["tier"]) == "Master" and int(c50["rewards"]["first_clear_coins"]) > int(c1["rewards"]["first_clear_coins"]), "level 1 is Tutorial, level 50 is Master and pays more"):
        return

    var game = await _ready_game(1)
    if not _check(game is Control and game.has_signal("finished") and game.has_signal("gameplay_sound") and game.has_method("start_game") and game.get_child_count() > 0, "the game builds and follows the game contract"):
        return
    if not _check(game.difficulty_level == 1 and game.running, "the game starts level 1 and is running"):
        return
    game.queue_free()
    match game_id:
        "pulse":
            await _test_pulse()
        "clock":
            await _test_clock()
        "lights":
            await _test_lights()
        "pipes":
            await _test_pipes()
        "slicer":
            await _test_slicer()
        "echo":
            await _test_echo()
        "flood":
            await _test_flood()
        "glide":
            await _test_glide()
        "mender":
            await _test_mender()
        "lift":
            await _test_lift()
        "sorter":
            await _test_sorter()
        "flash":
            await _test_flash()
        "swap":
            await _test_swap()
        "mirror":
            await _test_mirror()
        "runes":
            await _test_runes()
        "trail":
            await _test_trail()
        "blocks":
            await _test_blocks()
        "orbit":
            await _test_orbit()
        "cove":
            await _test_cove()
        "golf":
            await _test_golf()
        "bricks":
            await _test_bricks()
        "sprites":
            await _test_sprites()
        "rally":
            await _test_rally()
        "guard":
            await _test_guard()
        "maze":
            await _test_maze()
        "herd":
            await _test_herd()
        "lane":
            await _test_lane()
        "bumper":
            await _test_bumper()
        "claw":
            await _test_claw()
        "pyramid":
            await _test_pyramid()
        "blend":
            await _test_blend()
        "bridges":
            await _test_bridges()
        "dice":
            await _test_dice()
    if failed:
        return
    print("QA_ALL_PASS newgame_" + game_id)
    quit(0)

# every game must start cleanly on a few levels across the whole range
func _starts_on(levels: Array) -> bool:
    for lv in levels:
        var g = await _ready_game(int(lv))
        if not (g.difficulty_level == int(lv) and g.running):
            return false
        for i in range(10):
            if g.has_method("step"):
                g.step(0.2)
            await process_frame
        g.queue_free()
    return true

# ------------------------------------------------------------------ Pulse Pop
func _test_pulse() -> void:
    var R = PulseRules
    if not _check(is_equal_approx(R.ring_ratio(0.0, 1.5), 2.0) and is_equal_approx(R.ring_ratio(1.5, 1.5), 1.0) and R.ring_ratio(2.0, 1.5) < 1.0, "the ring starts at twice the bubble and meets its edge at shrink_time"):
        return
    if not _check(R.judge(1.0, 0.1, 0.25) == "perfect" and R.judge(1.2, 0.1, 0.25) == "good" and R.judge(0.85, 0.1, 0.25) == "good" and R.judge(1.6, 0.1, 0.25) == "early" and R.judge(0.6, 0.1, 0.25) == "late", "timing grades: perfect, good, early, late"):
        return
    if not _check(R.points("perfect", 0) == 30 and R.points("good", 0) == 15 and R.points("perfect", 3) == 36 and R.points("perfect", 99) == 50 and R.points("early", 5) == 0, "points and the combo bonus (capped)"):
        return
    if not _check(R.expired(R.lifetime(1.5, 0.25) + 0.01, 1.5, 0.25) and not R.expired(R.lifetime(1.5, 0.25) - 0.05, 1.5, 0.25), "a bubble fizzles once its ring is past the good window"):
        return
    if not _check(R.max_score(30.0, 1.5, 1.9, 0.30, 1) > R.max_score(20.0, 1.5, 1.9, 0.30, 1) and R.max_pops(30.0, 1.5, 1.9, 0.30, 1) >= 1, "a longer round allows a higher score"):
        return

    var g = await _ready_game(1)
    g.spawn_timer = 99.0
    g.bubbles.clear()
    if not _check(g.running and g.time_left > 0.0 and g.time_left <= g.round_seconds, "the round starts with a running clock"):
        return
    # a perfect pop: age the bubble to the moment the ring meets the edge, then tap its centre
    g.rng.seed = 7
    g._spawn()
    if not _check(g.bubbles.size() == 1, "a bubble appears"):
        return
    var pos: Vector2 = g.bubbles[0]["pos"]
    g.bubbles[0]["age"] = g.shrink_time
    var grade: String = g.tap_at(pos)
    if not _check(grade == "perfect" and g.score == 30 and g.combo == 1 and g.pops == 1 and g.bubbles.is_empty(), "a tap with the ring on the edge is a perfect pop worth 30"):
        return
    # the second perfect pop in a row earns the combo bonus
    g._spawn()
    pos = g.bubbles[0]["pos"]
    g.bubbles[0]["age"] = g.shrink_time
    g.bubbles[0]["decoy"] = false
    g.tap_at(pos)
    if not _check(g.score == 30 + 32 and g.combo == 2 and g.best_combo == 2, "the combo adds 2 points per earlier pop"):
        return
    # a tap too early breaks the combo
    g._spawn()
    pos = g.bubbles[0]["pos"]
    g.bubbles[0]["decoy"] = false
    grade = g.tap_at(pos)
    if not _check(grade == "early" and g.combo == 0 and g.misses == 1 and g.score == 62, "a tap while the ring is still far out is too soon: no points and the combo breaks"):
        return
    if not _check(g.tap_at(Vector2(2, 2)) == "" and g.misses == 1, "tapping empty space costs nothing"):
        return
    # a bubble that is never tapped fizzles and counts as a miss
    g._spawn()
    g.bubbles[0]["decoy"] = false
    g.bubbles[0]["age"] = PulseRules.lifetime(g.shrink_time, g.good_window) + 0.05
    g.spawn_timer = 99.0
    g.step(0.01)
    if not _check(g.bubbles.is_empty() and g.misses == 2, "a bubble nobody taps fizzles and counts as a miss"):
        return
    # decoys
    g.decoy_penalty = 20
    g._spawn()
    g.bubbles[0]["decoy"] = true
    pos = g.bubbles[0]["pos"]
    g.bubbles[0]["age"] = g.shrink_time
    grade = g.tap_at(pos)
    if not _check(grade == "decoy" and g.score == 42 and g.combo == 0, "tapping a decoy costs its penalty and breaks the combo"):
        return
    g._spawn()
    g.bubbles[0]["decoy"] = true
    g.bubbles[0]["age"] = PulseRules.lifetime(g.shrink_time, g.good_window) + 0.05
    var misses_before: int = g.misses
    g.step(0.01)
    if not _check(g.bubbles.is_empty() and g.misses == misses_before, "a decoy that fizzles away is not a miss"):
        return
    # the round ends once, with a result
    g.time_left = 0.01
    g.step(0.02)
    g.step(0.02)
    if not _check(not g.running and results.size() == 1 and str(results[0]["id"]) == "pulse" and int(results[0]["score"]) == 42 and bool(results[0]["extra"]["completed"]) == (42 >= int(g.goal)), "the round ends with one finished result carrying the score"):
        return
    if not _check(LevelData.stars_from_result("pulse", 1, {"score": int(c_goal(1))}) == 2 and LevelData.stars_from_result("pulse", 1, {"score": int(LevelData.get_level("pulse", 1)["stars"]["three_score"])}) == 3 and LevelData.stars_from_result("pulse", 1, {"score": 0}) == 1, "stars: goal = 2, the three-star score = 3, below the goal = 1"):
        return
    g.queue_free()
    # decoys and drifting bubbles on the hard levels
    var hard = await _ready_game(50)
    if not _check(hard.decoy_chance > 0.0 and hard.drift_speed > 0.0 and hard.max_active >= 3, "level 50 has decoys, drifting bubbles and a crowded field"):
        return
    hard.queue_free()
    if not _check(await _starts_on([1, 11, 25, 40, 50]), "the game starts and runs on levels 1, 11, 25, 40 and 50"):
        return

func c_goal(level: int) -> int:
    return LevelData.goal_score(game_id, level)

# ------------------------------------------------------------------ Stop the Clock
func _test_clock() -> void:
    var R = ClockRules
    if not _check(is_equal_approx(R.angle_distance(350.0, 10.0), 20.0) and is_equal_approx(R.angle_distance(10.0, 350.0), 20.0) and is_equal_approx(R.angle_distance(0.0, 180.0), 180.0), "angle distance wraps around the top of the dial"):
        return
    if not _check(R.judge(185.0, [0.0, 180.0], 40.0, 8.0) == "perfect" and R.judge(190.0, [0.0, 180.0], 40.0, 8.0) == "good" and R.judge(90.0, [0.0, 180.0], 40.0, 8.0) == "miss" and R.judge(355.0, [0.0], 40.0, 8.0) == "perfect", "perfect, good and miss, with two arcs and across 0 degrees"):
        return
    if not _check(R.points("perfect", 0) == 100 and R.points("good", 0) == 60 and R.points("perfect", 2) == 120 and R.points("perfect", 50) == 150 and R.points("miss", 3) == 0 and R.max_score(5) == 600, "points, the streak bonus (capped) and the best possible score"):
        return

    var g = await _ready_game(1)
    g.centres = [90.0]
    g.hand = 90.0
    g.cooldown = 0.0
    var grade: String = g.stop_hand()
    if not _check(grade == "perfect" and g.score == 100 and g.stops_done == 1 and g.streak == 1, "stopping on the centre of the arc is a perfect stop worth 100"):
        return
    if not _check(g.stop_hand() == "" and g.stops_done == 1, "a second tap straight away is ignored"):
        return
    g.cooldown = 0.0
    g.hand = float(g.centres[0]) + g.arc_width * 0.45
    grade = g.stop_hand()
    if not _check(grade == "good" and g.score == 100 + 70 and g.streak == 2, "stopping at the edge of the arc is a good stop (60 + streak bonus)"):
        return
    g.cooldown = 0.0
    g.hand = float(g.centres[0]) + 180.0
    grade = g.stop_hand()
    if not _check(grade == "miss" and g.strikes_used == 1 and g.streak == 0 and g.score == 170 and g.running, "stopping outside the arc is a strike and breaks the streak"):
        return
    # running out of strikes ends the run
    var allowed: int = g.strikes_allowed
    for i in range(allowed):
        g.cooldown = 0.0
        g.hand = float(g.centres[0]) + 180.0
        g.stop_hand()
    if not _check(not g.running and results.size() == 1 and str(results[0]["id"]) == "clock" and int(results[0]["score"]) == 170 and bool(results[0]["extra"]["completed"]) == (170 >= int(g.goal)), "running out of strikes ends the run with one result"):
        return
    g.queue_free()
    # finishing every stop
    var g2 = await _ready_game(1)
    var needed: int = g2.stops_needed
    for i in range(needed):
        g2.cooldown = 0.0
        g2.hand = float(g2.centres[0])
        g2.stop_hand()
    if not _check(not g2.running and g2.stops_done == needed and results.size() == 1 and int(results[0]["score"]) == R.max_score(needed), "stopping on every arc centre scores the flawless maximum and ends the run"):
        return
    if not _check(int(results[0]["score"]) >= c_goal(1) and LevelData.stars_from_result("clock", 1, {"score": int(results[0]["score"])}) == 3, "a flawless run clears level 1 with three stars"):
        return
    g2.queue_free()
    # a hand that speeds up and two arcs on the hard levels
    var hard = await _ready_game(50)
    if not _check(hard.arc_count == 2 and hard.centres.size() == 2 and hard.speed_gain > 0.0 and hard.strikes_allowed <= 2, "level 50 has two arcs, a hand that speeds up and few strikes"):
        return
    var before: float = hard.speed
    hard.cooldown = 0.0
    hard.hand = float(hard.centres[0])
    hard.stop_hand()
    if not _check(is_equal_approx(hard.speed, before + hard.speed_gain), "the hand speeds up after each good stop"):
        return
    hard.queue_free()
    if not _check(await _starts_on([1, 12, 26, 38, 50]), "the game starts and runs on levels 1, 12, 26, 38 and 50"):
        return

# ------------------------------------------------------------------ Lantern Lights
func _test_lights() -> void:
    var R = LightsRules
    var a: Array = R.affected(3, "plus", 0)
    a.sort()
    if not _check(a == [0, 1, 3], "plus: a corner flips itself and two neighbours"):
        return
    var b: Array = R.affected(3, "plus", 4)
    b.sort()
    if not _check(b == [1, 3, 4, 5, 7], "plus: the centre flips five lanterns"):
        return
    var w: Array = R.affected(3, "ring", 0)
    w.sort()
    if not _check(w == [0, 1, 2, 3, 6], "wrap-around: a corner reaches the opposite edges"):
        return
    var x: Array = R.affected(3, "x", 0)
    x.sort()
    if not _check(x == [0, 4], "diagonal: a corner flips itself and one diagonal neighbour"):
        return
    if not _check(R.affected(3, "square", 4).size() == 9 and R.affected(3, "square", 0).size() == 4, "square: the centre flips nine, a corner four"):
        return
    var board: Array = [0, 0, 0, 0, 0, 0, 0, 0, 0]
    R.press(board, 3, "plus", 4)
    R.press(board, 3, "plus", 4)
    if not _check(R.is_solved(board), "pressing the same lantern twice puts everything back"):
        return
    for n in range(1, 51):
        var lv: Dictionary = LevelData.get_level("lights", n)
        var p: Dictionary = lv["params"]
        if not R.is_solved(R.apply_presses(p["start"], int(p["size"]), str(p["mode"]), p["solution"])):
            _check(false, "level %d stored solution solves the board" % n)
            return
    print("QA_PASS all 50 stored solutions put every lantern out")

    var lv1: Dictionary = LevelData.get_level("lights", 5)
    var g = await _ready_game(5)
    var sol: Array = []
    for v in lv1["params"]["solution"]:
        sol.append(int(v))
    var par: int = int(lv1["params"]["par"])
    if not _check(g.par == par and g.moves == 0 and not R.is_solved(g.board), "level 5 starts unsolved with its par"):
        return
    if not _check(g.tap_cell(-1) == false and g.tap_cell(99) == false and g.moves == 0, "taps off the board are ignored"):
        return
    g.show_hint()
    if not _check(g.hints_used == 1 and sol.has(g.hint_cell), "a hint points at a lantern from the solution"):
        return
    g.tap_cell(int(sol[0]))
    var after_hint: Array = R.hint_cells(sol, g.press_counts)
    if not _check(not after_hint.has(int(sol[0])) and after_hint.size() == sol.size() - 1, "after pressing one solution lantern, the hint list shrinks"):
        return
    g.reset_board()
    if not _check(g.moves == 0 and g.board == g.start_board and g.press_counts.is_empty(), "RESET restores the starting board and the move count"):
        return
    for i in range(sol.size()):
        g.tap_cell(int(sol[i]))
    if not _check(not g.running and results.size() == 1 and str(results[0]["id"]) == "lights" and bool(results[0]["extra"]["completed"]) and int(results[0]["extra"]["moves"]) == par and int(results[0]["extra"]["undos_used"]) == 1, "playing the stored solution finishes the level in par moves and records the hint"):
        return
    if not _check(LevelData.stars_from_result("lights", 5, results[0]["extra"]) == 2, "a hint caps the level at two stars"):
        return
    if not _check(LevelData.stars_from_result("lights", 5, {"moves": par, "undos_used": 0}) == 3 and LevelData.stars_from_result("lights", 5, {"moves": int(lv1["stars"]["two_moves"]), "undos_used": 0}) == 2 and LevelData.stars_from_result("lights", 5, {"moves": 500, "undos_used": 0}) == 1, "stars: par = 3, up to the two-star limit = 2, beyond = 1"):
        return
    if not _check(int(results[0]["score"]) == 500 - maxi(0, par - par) * 8, "a par solution scores the full 500"):
        return
    g.queue_free()
    var hard = await _ready_game(50)
    if not _check(hard.grid == 6 and hard.mode == "ring" and hard.board.size() == 36, "level 50 is a 6x6 wrap-around board"):
        return
    hard.queue_free()
    if not _check(await _starts_on([1, 8, 16, 27, 38, 50]), "the game starts on levels 1, 8, 16, 27, 38 and 50"):
        return

# ------------------------------------------------------------------ Pipe Flow
func _test_pipes() -> void:
    var R = PipeRules
    if not _check(R.rotate_mask(1) == 2 and R.rotate_mask(8) == 1 and R.rotate_mask(15) == 15 and R.rotated(3, 1) == 6 and R.rotated(5, 2) == 5 and R.rotated(1, 4) == 1, "a quarter turn moves each opening clockwise"):
        return
    if not _check(R.opposite(1) == 4 and R.opposite(2) == 8 and R.opposite(4) == 1 and R.opposite(8) == 2, "opposite sides"):
        return
    if not _check(R.neighbour(0, 1, 3, 3) == -1 and R.neighbour(0, 8, 3, 3) == -1 and R.neighbour(0, 2, 3, 3) == 1 and R.neighbour(0, 4, 3, 3) == 3 and R.neighbour(8, 2, 3, 3) == -1, "neighbours stop at the board edge"):
        return
    # a straight row of three tiles: water reaches all of them only when every pipe is horizontal
    var row: Array = [2, 10, 8]
    if not _check(R.is_solved(row, 3, 1, 0) and R.lit_count([2, 5, 8], 3, 1, 0) == 1 and R.lit_count([2, 10, 4], 3, 1, 0) == 2, "water flows only through pipes that open toward each other"):
        return
    for n in range(1, 51):
        var p: Dictionary = LevelData.get_level("pipes", n)["params"]
        if not R.is_solved(R.apply_clicks(p["tiles"], p["solution"]), int(p["cols"]), int(p["rows"]), int(p["source"])):
            _check(false, "level %d stored solution connects every tile" % n)
            return
    print("QA_PASS all 50 stored solutions connect every tile")

    var lv1: Dictionary = LevelData.get_level("pipes", 1)
    var g = await _ready_game(1)
    var sol: Array = lv1["params"]["solution"]
    var par: int = int(lv1["params"]["par"])
    if not _check(g.par == par and g.moves == 0 and not R.is_solved(g.tiles, g.cols, g.rows, g.source), "level 1 starts unsolved with its par"):
        return
    if not _check(g.turn_tile(-1) == false and g.turn_tile(99) == false and g.moves == 0, "taps off the board are ignored"):
        return
    g.show_hint()
    if not _check(g.hints_used == 1 and int(g.tiles[g.hint_cell]) != int(g.target_tiles[g.hint_cell]), "a hint points at a tile that is not yet right"):
        return
    g.turn_tile(int(g.hint_cell))
    g.reset_board()
    if not _check(g.moves == 0 and g.tiles == g.start_tiles, "RESET restores the starting tiles and the move count"):
        return
    for i in range(sol.size()):
        for k in range(int(sol[i])):
            g.turn_tile(i)
    if not _check(not g.running and results.size() == 1 and str(results[0]["id"]) == "pipes" and bool(results[0]["extra"]["completed"]) and int(results[0]["extra"]["moves"]) <= par, "playing the stored solution connects every tile within par turns"):
        return
    if not _check(LevelData.stars_from_result("pipes", 1, {"moves": par, "undos_used": 0}) == 3 and LevelData.stars_from_result("pipes", 1, results[0]["extra"]) == 2, "stars: par = 3 (2 when a hint was used)"):
        return
    g.queue_free()
    # pinned tiles
    var pinned = await _ready_game(25)
    var lock_list: Array = pinned.locked
    if not _check(not lock_list.is_empty(), "level 25 pins at least one tile"):
        return
    var before: int = int(pinned.tiles[int(lock_list[0])])
    var moves_before: int = pinned.moves
    pinned.turn_tile(int(lock_list[0]))
    if not _check(int(pinned.tiles[int(lock_list[0])]) == before and pinned.moves == moves_before, "a pinned tile does not turn"):
        return
    pinned.queue_free()
    var hard = await _ready_game(50)
    if not _check(hard.cols == 6 and hard.rows == 7 and hard.tiles.size() == 42, "level 50 is a 6x7 board"):
        return
    hard.queue_free()
    if not _check(await _starts_on([1, 8, 16, 27, 38, 50]), "the game starts on levels 1, 8, 16, 27, 38 and 50"):
        return

# ------------------------------------------------------------------ Crystal Slicer
func _crystal(pos: Vector2, kind: String) -> Dictionary:
    return {"pos": pos, "vel": Vector2.ZERO, "kind": kind, "rot": 0.0, "spin": 0.0, "color": 0}

func _test_slicer() -> void:
    var R = SlicerRules
    if not _check(is_equal_approx(R.apex(700.0, 800.0), 306.25) and is_equal_approx(R.flight_time(700.0, 800.0), 1.75), "apex and flight time follow the launch physics"):
        return
    if not _check(R.waves(30.0, 1.6) == 18 and R.max_score(30.0, 1.6, 1) == 180 and R.max_score(30.0, 1.6, 2) == 360, "the score ceiling counts every crystal of every wave"):
        return
    if not _check(R.points("crystal") == 10 and R.points("gold") == 30 and R.points("bomb") == 0, "crystal 10, gold 30, bomb 0"):
        return
    if not _check(R.swipe_bonus(0) == 0 and R.swipe_bonus(1) == 0 and R.swipe_bonus(2) == 10 and R.swipe_bonus(3) == 15, "slicing two or more in one swipe earns a bonus"):
        return
    if not _check(R.segment_hits(Vector2(0, 0), Vector2(100, 0), Vector2(50, 5), 10.0) and not R.segment_hits(Vector2(0, 0), Vector2(100, 0), Vector2(50, 30), 10.0) and R.segment_hits(Vector2(50, 0), Vector2(50, 0), Vector2(52, 0), 10.0), "a swipe hits a crystal it passes within the radius of (a single tap too)"):
        return

    var g = await _ready_game(1)
    g.spawn_timer = 99.0
    g.crystals.clear()
    if not _check(g.running and g.per_wave == 1 and g.bomb_chance == 0.0, "level 1: one crystal per wave and no bombs"):
        return
    g.spawn_wave()
    if not _check(g.crystals.size() == 1 and str(g.crystals[0]["kind"]) != "bomb", "a wave launches its crystals"):
        return
    for i in range(60):
        g.spawn_wave()
    var bombs := 0
    for c in g.crystals:
        if str(c["kind"]) == "bomb":
            bombs += 1
    if not _check(bombs == 0, "no bombs on level 1"):
        return
    g.crystals.clear()
    g.crystals.append(_crystal(Vector2(200, 200), "crystal"))
    if not _check(g.slice_segment(Vector2(100, 200), Vector2(300, 200)) == 1 and g.score == 10 and g.sliced == 1 and g.crystals.is_empty(), "slicing a crystal scores 10 and removes it"):
        return
    g.end_swipe()
    g.crystals.append(_crystal(Vector2(200, 200), "gold"))
    g.slice_segment(Vector2(100, 200), Vector2(300, 200))
    g.end_swipe()
    if not _check(g.score == 40, "a gold crystal is worth 30"):
        return
    g.crystals.append(_crystal(Vector2(400, 400), "crystal"))
    if not _check(g.slice_segment(Vector2(100, 200), Vector2(300, 200)) == 0 and g.crystals.size() == 1 and g.score == 40, "a swipe that misses slices nothing"):
        return
    g.crystals.clear()
    g.bomb_penalty = 20
    g.crystals.append(_crystal(Vector2(200, 200), "bomb"))
    g.slice_segment(Vector2(100, 200), Vector2(300, 200))
    if not _check(g.score == 20 and g.bombs_hit == 1 and g.sliced == 2, "a bomb costs its penalty and is not counted as sliced"):
        return
    g.end_swipe()
    g.crystals.append(_crystal(Vector2(100, 300), "crystal"))
    g.crystals.append(_crystal(Vector2(200, 300), "crystal"))
    var two: int = g.slice_segment(Vector2(50, 300), Vector2(250, 300))
    if not _check(two == 2 and g.swipe_count == 2 and g.score == 40, "one swipe can slice two crystals"):
        return
    g.end_swipe()
    if not _check(g.score == 50 and g.swipe_count == 0, "the swipe bonus is paid when the swipe ends"):
        return
    g.crystals.append({"pos": Vector2(200, 5000), "vel": Vector2(0, 100), "kind": "crystal", "rot": 0.0, "spin": 0.0, "color": 0})
    g.step(0.01)
    if not _check(g.crystals.is_empty() and g.missed == 1, "a crystal that falls away unsliced counts as missed"):
        return
    g.time_left = 0.01
    g.step(0.02)
    g.step(0.02)
    if not _check(not g.running and results.size() == 1 and str(results[0]["id"]) == "slicer" and int(results[0]["score"]) == 50 and bool(results[0]["extra"]["completed"]) == (50 >= int(g.goal)), "the round ends once with a result carrying the score"):
        return
    if not _check(LevelData.stars_from_result("slicer", 1, {"score": c_goal(1)}) == 2 and LevelData.stars_from_result("slicer", 1, {"score": int(LevelData.get_level("slicer", 1)["stars"]["three_score"])}) == 3 and LevelData.stars_from_result("slicer", 1, {"score": 0}) == 1, "stars: goal = 2, the three-star score = 3, below the goal = 1"):
        return
    g.queue_free()
    var hard = await _ready_game(50)
    hard.spawn_timer = 99.0
    hard.crystals.clear()
    hard.rng.seed = 11
    for i in range(40):
        hard.spawn_wave()
    var hard_bombs := 0
    for c in hard.crystals:
        if str(c["kind"]) == "bomb":
            hard_bombs += 1
    if not _check(hard.per_wave == 4 and hard.bomb_chance > 0.2 and hard_bombs > 0, "level 50 launches four at a time and mixes in bombs"):
        return
    hard.queue_free()
    if not _check(await _starts_on([1, 10, 25, 40, 50]), "the game starts and runs on levels 1, 10, 25, 40 and 50"):
        return

# ------------------------------------------------------------------ Echo Tiles
func _echo_to_input(g) -> bool:
    for i in range(600):
        if g.phase == "input":
            return true
        g.step(0.1)
    return false

func _echo_play_round(g) -> void:
    var round_len: int = g.round_now
    for pos in range(round_len):
        g.press_tile(EchoRules.expected(g.sequence, round_len, pos, g.reverse))

func _test_echo() -> void:
    var R = EchoRules
    var seq: Array = [3, 1, 2]
    if not _check(R.expected(seq, 3, 0, false) == 3 and R.expected(seq, 3, 2, false) == 2 and R.expected(seq, 3, 0, true) == 2 and R.expected(seq, 3, 2, true) == 3 and R.expected(seq, 2, 0, true) == 1, "the expected tile follows the sequence, or its reverse"):
        return
    if not _check(is_equal_approx(R.show_seconds(3, 0.6, 0.3), 2.7), "the watch part of a round lasts rounds x (show + gap)"):
        return
    var g = await _ready_game(1)
    if not _check(g.round_now == 1 and g.lives == 4 and g.sequence.size() == g.rounds and g.phase == "intro", "level 1 starts at round 1 with 4 lives, watching"):
        return
    if not _check(g.press_tile(0) == "" and g.lives == 4, "tiles do nothing while the pattern is being shown"):
        return
    var saw_lit := false
    for i in range(300):
        g.step(0.05)
        if g.phase == "show" and g.lit >= 0:
            saw_lit = true
        if g.phase == "input":
            break
    if not _check(saw_lit and g.phase == "input", "the pattern lights up, then it is the player's turn"):
        return
    if not _check(g.press_tile(-1) == "" and g.press_tile(99) == "", "taps off the board are ignored"):
        return
    var first: int = R.expected(g.sequence, 1, 0, g.reverse)
    if not _check(g.press_tile(first) == "ok" and g.round_now == 2 and g.phase == "intro" and g.rounds_cleared == 1, "repeating round 1 moves on to round 2"):
        return
    if not _check(_echo_to_input(g), "round 2 shows two tiles"):
        return
    var want: int = R.expected(g.sequence, 2, 0, g.reverse)
    var wrong: int = (want + 1) % g.tile_count
    if not _check(g.press_tile(wrong) == "wrong" and g.lives == 3 and g.mistakes == 1 and g.moves == 1 and g.round_now == 2 and g.phase == "intro", "a wrong tile costs a life and replays the same round"):
        return
    _echo_to_input(g)
    _echo_play_round(g)
    if not _check(g.round_now == 3 and g.phase == "intro", "the replayed round can be completed"):
        return
    _echo_to_input(g)
    _echo_play_round(g)
    if not _check(not g.running and results.size() == 1 and str(results[0]["id"]) == "echo" and bool(results[0]["extra"]["completed"]) and int(results[0]["extra"]["moves"]) == 1, "finishing the last round completes the level with one mistake"):
        return
    var expected_score: int = g.rounds * 40 + 3 * 30
    if not _check(int(results[0]["score"]) == expected_score, "score = 40 per round + 30 per life left"):
        return
    if not _check(LevelData.stars_from_result("echo", 1, {"moves": 0}) == 3 and LevelData.stars_from_result("echo", 1, {"moves": 1}) == 2 and LevelData.stars_from_result("echo", 1, {"moves": 4}) == 1, "stars: no mistakes = 3, a few = 2, many = 1"):
        return
    g.queue_free()
    # running out of lives
    var f = await _ready_game(1)
    for i in range(4):
        if not _echo_to_input(f):
            _check(false, "the pattern finishes showing")
            return
        var w: int = (R.expected(f.sequence, f.round_now, 0, f.reverse) + 1) % f.tile_count
        f.press_tile(w)
    if not _check(not f.running and f.lives == 0 and results.size() == 1 and not bool(results[0]["extra"]["completed"]), "losing every life ends the level unfinished"):
        return
    f.queue_free()
    # reverse levels
    var rv = await _ready_game(31)
    if not _check(rv.reverse and rv.tile_count == 9 and rv.lives == 2, "level 31 uses nine tiles, reverse order and two lives"):
        return
    rv.round_now = 3
    rv.sequence = [0, 1, 2] + rv.sequence.slice(3)
    rv._start_show()
    _echo_to_input(rv)
    if not _check(rv.press_tile(2) == "ok" and rv.press_tile(1) == "ok" and rv.press_tile(0) == "ok" and rv.round_now == 4, "reverse levels ask for the pattern last tile first"):
        return
    rv.queue_free()
    if not _check(await _starts_on([1, 12, 20, 31, 50]), "the game starts and runs on levels 1, 12, 20, 31 and 50"):
        return

# ------------------------------------------------------------------ Paint Flood
func _test_flood() -> void:
    var R = FloodRules
    var grid: Array = [0, 1, 1, 0, 1, 2, 0, 0, 2]
    if not _check(R.region(grid, 3, 3).size() == 4 and not R.is_solved(grid) and R.is_solved([2, 2, 2, 2]), "the painted region is the cells joined to the corner with its colour"):
        return
    var b: Array = grid.duplicate()
    if not _check(R.flood(b, 3, 3, 1) and R.region(b, 3, 3).size() == 7 and not R.is_solved(b), "flooding with a touching colour swallows those cells"):
        return
    if not _check(R.flood(b, 3, 3, 2) and R.is_solved(b), "two moves finish the sample board"):
        return
    if not _check(not R.flood(b, 3, 3, 2), "repainting with the same colour is not a move"):
        return
    for n in range(1, 51):
        var p: Dictionary = LevelData.get_level("flood", n)["params"]
        var board: Array = []
        for v in p["grid"]:
            board.append(int(v))
        for c in p["solution"]:
            R.flood(board, int(p["cols"]), int(p["rows"]), int(c))
        if not R.is_solved(board):
            _check(false, "level %d stored solution floods the board" % n)
            return
    print("QA_PASS all 50 stored solutions flood the board")

    var lv1: Dictionary = LevelData.get_level("flood", 1)
    var sol: Array = lv1["params"]["solution"]
    var par: int = int(lv1["params"]["par"])
    var g = await _ready_game(1)
    if not _check(g.par == par and g.moves == 0 and g.move_limit == int(lv1["params"]["limit"]) and not R.is_solved(g.grid_cells), "level 1 starts unsolved with its par and move limit"):
        return
    if not _check(g.pick_color(int(g.grid_cells[0])) == false and g.pick_color(99) == false and g.pick_color(-1) == false and g.moves == 0, "repainting the same colour or an unknown colour is not a move"):
        return
    g.pick_color(int(sol[0]))
    if not _check(g.moves == 1 and g.running, "a move is counted"):
        return
    g.reset_board()
    if not _check(g.moves == 0 and g.grid_cells == g.start_grid, "RESET restores the board and the move count"):
        return
    for c in sol:
        g.pick_color(int(c))
    if not _check(not g.running and results.size() == 1 and str(results[0]["id"]) == "flood" and bool(results[0]["extra"]["completed"]) and int(results[0]["extra"]["moves"]) == par and int(results[0]["score"]) == 500, "playing the stored solution wins at par for 500 points"):
        return
    var stars: Dictionary = lv1["stars"]
    if not _check(LevelData.stars_from_result("flood", 1, {"moves": par}) == 3 and LevelData.stars_from_result("flood", 1, {"moves": int(stars["two_moves"])}) == 2 and LevelData.stars_from_result("flood", 1, {"moves": int(stars["two_moves"]) + 1}) == 1, "stars: par = 3, the move limit = 2, beyond it = 1"):
        return
    g.queue_free()
    # running out of moves
    var lose = await _ready_game(1)
    lose.move_limit = 1
    lose.pick_color(int(sol[0]))
    if not _check(not lose.running and results.size() == 1 and not bool(results[0]["extra"]["completed"]) and int(results[0]["score"]) == 25, "using the last move without finishing ends the level unfinished"):
        return
    lose.queue_free()
    var hard = await _ready_game(50)
    if not _check(hard.cols == 10 and hard.rows == 10 and hard.colors == 6 and hard.buttons.size() == 6, "level 50 is a 10x10 board with six colours"):
        return
    hard.queue_free()
    if not _check(await _starts_on([1, 8, 16, 27, 38, 50]), "the game starts on levels 1, 8, 16, 27, 38 and 50"):
        return

# ------------------------------------------------------------------ Ice Glide
func _test_glide() -> void:
    var R = GlideRules
    var none: Array = []
    var r1: Dictionary = R.slide(5, 5, none, 0, 1, 24)
    if not _check(int(r1["end"]) == 4 and bool(r1["moved"]) and not bool(r1["goal"]), "the penguin slides to the edge"):
        return
    if not _check(not bool(R.slide(5, 5, none, 0, 0, 24)["moved"]) and not bool(R.slide(5, 5, none, 0, 3, 24)["moved"]), "a slide against the edge goes nowhere"):
        return
    var rocks: Array = [2]
    if not _check(int(R.slide(5, 5, rocks, 0, 1, 24)["end"]) == 1, "a rock stops the slide in front of it"):
        return
    var rg: Dictionary = R.slide(5, 5, none, 0, 1, 3)
    if not _check(int(rg["end"]) == 3 and bool(rg["goal"]), "the goal stops the slide and wins"):
        return
    if not _check(R.shortest(5, 5, none, 0, 24) == 2 and R.shortest(3, 3, [1, 3], 0, 8) == -1, "the shortest route is found, or -1 when walled in"):
        return
    for n in range(1, 51):
        var p: Dictionary = LevelData.get_level("glide", n)["params"]
        var rk: Array = []
        for v in p["rocks"]:
            rk.append(int(v))
        var cur: int = int(p["start"])
        var won := false
        for d in p["solution"]:
            var res: Dictionary = R.slide(int(p["cols"]), int(p["rows"]), rk, cur, int(d), int(p["goal"]))
            cur = int(res["end"])
            won = bool(res["goal"])
        if not won or int(p["par"]) != R.shortest(int(p["cols"]), int(p["rows"]), rk, int(p["start"]), int(p["goal"])):
            _check(false, "level %d stored solution reaches the fish and par is the true shortest route" % n)
            return
    print("QA_PASS all 50 stored solutions reach the fish at the true shortest length")

    var lv1: Dictionary = LevelData.get_level("glide", 1)
    var sol: Array = lv1["params"]["solution"]
    var par: int = int(lv1["params"]["par"])
    var g = await _ready_game(1)
    if not _check(g.par == par and g.moves == 0 and g.player == int(lv1["params"]["start"]), "level 1 starts at the start cell with its par"):
        return
    if not _check(g.slide_dir(9) == false and g.slide_dir(-1) == false and g.moves == 0, "unknown directions are ignored"):
        return
    g.slide_dir(int(sol[0]))
    if not _check(g.moves == 1 and g.player != int(lv1["params"]["start"]), "a slide moves the penguin and counts"):
        return
    g.reset_board()
    if not _check(g.moves == 0 and g.player == int(lv1["params"]["start"]), "RESET puts the penguin back"):
        return
    for d in sol:
        g.slide_dir(int(d))
    if not _check(not g.running and results.size() == 1 and str(results[0]["id"]) == "glide" and bool(results[0]["extra"]["completed"]) and int(results[0]["extra"]["moves"]) == par and int(results[0]["score"]) == 500, "playing the stored route wins at par for 500 points"):
        return
    var stars: Dictionary = lv1["stars"]
    if not _check(LevelData.stars_from_result("glide", 1, {"moves": par}) == 3 and LevelData.stars_from_result("glide", 1, {"moves": int(stars["two_moves"])}) == 2 and LevelData.stars_from_result("glide", 1, {"moves": int(stars["two_moves"]) + 1}) == 1, "stars: par = 3, a few extra slides = 2, many = 1"):
        return
    g.queue_free()
    var hard = await _ready_game(50)
    if not _check(hard.cols == 10 and hard.rows == 10 and not hard.rocks.is_empty(), "level 50 is a 10x10 board with rocks"):
        return
    hard.queue_free()
    if not _check(await _starts_on([1, 8, 16, 27, 38, 50]), "the game starts on levels 1, 8, 16, 27, 38 and 50"):
        return

func _score_stars_ok(id: String) -> bool:
    var three: int = int(LevelData.get_level(id, 1)["stars"]["three_score"])
    return LevelData.stars_from_result(id, 1, {"score": c_goal(1)}) == 2 and LevelData.stars_from_result(id, 1, {"score": three}) == 3 and LevelData.stars_from_result(id, 1, {"score": 0}) == 1

# ------------------------------------------------------------------ Meteor Mender
func _meteor(pos: Vector2, big: bool) -> Dictionary:
    return {"pos": pos, "big": big, "hp": 2 if big else 1, "drift": 0.0, "size": 100.0 * (1.35 if big else 1.0)}

func _test_mender() -> void:
    var R = MenderRules
    if not _check(R.spawns(30.0, 1.5) == 19 and R.max_score(30.0, 1.5) == 190 and is_equal_approx(R.fall_time(280.0), 2.0), "the score ceiling and fall time follow the level numbers"):
        return
    if not _check(R.points(false) == 10 and R.points(true) == 25 and R.hit(Vector2(0, 0), 50.0, Vector2(30, 40)) and not R.hit(Vector2(0, 0), 50.0, Vector2(40, 40)), "points and the tap hit-test"):
        return
    var g = await _ready_game(1)
    g.spawn_timer = 99.0
    g.meteors.clear()
    if not _check(g.running and g.lives == 5 and g.big_chance == 0.0, "level 1 starts with five shields and no big meteors"):
        return
    g.spawn_meteor()
    if not _check(g.meteors.size() == 1 and not bool(g.meteors[0]["big"]), "a meteor appears"):
        return
    g.meteors.clear()
    g.meteors.append(_meteor(Vector2(200, 200), false))
    if not _check(g.tap_at(Vector2(500, 500)) == "" and g.meteors.size() == 1 and g.score == 0, "tapping empty sky does nothing"):
        return
    if not _check(g.tap_at(Vector2(210, 205)) == "mend" and g.score == 10 and g.mended == 1 and g.meteors.is_empty(), "tapping a meteor mends it for 10"):
        return
    g.meteors.append(_meteor(Vector2(200, 200), true))
    if not _check(g.tap_at(Vector2(200, 200)) == "crack" and g.score == 10 and g.meteors.size() == 1, "a big meteor survives its first tap"):
        return
    if not _check(g.tap_at(Vector2(200, 200)) == "mend" and g.score == 35, "its second tap mends it for 25"):
        return
    g.meteors.append(_meteor(Vector2(200, 200), false))
    g.meteors.append(_meteor(Vector2(200, 230), false))
    g.tap_at(Vector2(200, 215))
    if not _check(g.meteors.size() == 1 and float(g.meteors[0]["pos"].y) == 200.0, "overlapping meteors: the lowest one is mended first"):
        return
    g.meteors.clear()
    g.meteors.append(_meteor(Vector2(200, 5000), false))
    g.step(0.01)
    if not _check(g.meteors.is_empty() and g.lost == 1 and g.lives == 4 and g.running, "a meteor that lands costs a shield"):
        return
    g.lives = 1
    g.meteors.append(_meteor(Vector2(200, 5000), false))
    g.step(0.01)
    g.step(0.01)
    if not _check(not g.running and results.size() == 1 and str(results[0]["id"]) == "mender" and int(results[0]["score"]) == 45 and bool(results[0]["extra"]["completed"]) == (45 >= int(g.goal)), "losing the last shield ends the round with one result"):
        return
    if not _check(_score_stars_ok("mender"), "stars: goal = 2, the three-star score = 3, below the goal = 1"):
        return
    g.queue_free()
    var t = await _ready_game(1)
    t.spawn_timer = 99.0
    t.time_left = 0.01
    t.step(0.02)
    if not _check(not t.running and results.size() == 1, "the round also ends when time runs out"):
        return
    t.queue_free()
    var hard = await _ready_game(50)
    hard.spawn_timer = 99.0
    hard.meteors.clear()
    hard.rng.seed = 5
    for i in range(60):
        hard.spawn_meteor()
    var bigs := 0
    for m in hard.meteors:
        if bool(m["big"]):
            bigs += 1
    if not _check(hard.lives == 2 and bigs > 5, "level 50 has two shields and plenty of big meteors"):
        return
    hard.queue_free()
    if not _check(await _starts_on([1, 10, 25, 40, 50]), "the game starts and runs on levels 1, 10, 25, 40 and 50"):
        return

# ------------------------------------------------------------------ Lantern Lift
func _test_lift() -> void:
    var R = LiftRules
    if not _check(is_equal_approx(R.apex(400.0, 1000.0), 80.0) and R.max_score(8) == 80, "apex of one tap and the score ceiling"):
        return
    if not _check(R.in_gap(280.0, 17.0, 280.0, 100.0) and not R.in_gap(240.0, 17.0, 280.0, 100.0) and not R.in_gap(320.0, 17.0, 280.0, 100.0) and R.in_gap(296.0, 17.0, 280.0, 100.0), "the lantern fits a gap only when it is fully inside"):
        return
    var g = await _ready_game(1)
    var gates: int = g.gates
    if not _check(g.running and not g.started and g.passed == 0 and g.centers.size() == gates, "level 1 waits for the first tap"):
        return
    var y0: float = g.ly
    g.step(0.5)
    if not _check(g.ly == y0 and g.dist == 0.0, "nothing moves before the first tap"):
        return
    g.tap()
    if not _check(g.started and g.vy < 0.0, "a tap lifts the lantern and starts the flight"):
        return
    for i in range(4000):
        if not g.running:
            break
        g.ly = g.gate_center(g.passed)
        g.vy = 0.0
        g.step(0.02)
    if not _check(not g.running and g.passed == gates and g.score == gates * 10 and results.size() == 1 and bool(results[0]["extra"]["completed"]) and str(results[0]["id"]) == "lift", "flying through every gap clears the course for full score"):
        return
    if not _check(_score_stars_ok("lift"), "stars: goal = 2, the three-star score = 3, below the goal = 1"):
        return
    g.queue_free()
    var c = await _ready_game(1)
    c.tap()
    c.ly = 100000.0
    c.step(0.02)
    c.step(0.02)
    if not _check(not c.running and c.crashed and results.size() == 1 and not bool(results[0]["extra"]["completed"]), "hitting the ground ends the flight once, unfinished"):
        return
    c.queue_free()
    # a gate wall: hold the lantern far from the gap when the gate arrives
    var w = await _ready_game(1)
    w.tap()
    var target: float = w.gate_center(0) + w.gate_gap * 0.5 + 5.0
    for i in range(2000):
        if not w.running:
            break
        w.ly = minf(target, w._height() - 30.0)
        w.vy = 0.0
        w.step(0.02)
    if not _check(not w.running and w.crashed and w.passed == 0, "flying into a cloud gate ends the flight"):
        return
    w.queue_free()
    var hard = await _ready_game(50)
    if not _check(hard.gates >= 30 and hard.gate_gap < 170.0, "level 50 has many gates and narrow gaps"):
        return
    hard.queue_free()
    if not _check(await _starts_on([1, 10, 25, 40, 50]), "the game starts and runs on levels 1, 10, 25, 40 and 50"):
        return

# ------------------------------------------------------------------ Gate Sorter
func _test_sorter() -> void:
    var R = SorterRules
    if not _check(R.points(0) == 10 and R.points(3) == 16 and R.points(50) == 30 and R.max_score(12) == 250, "points and the streak bonus (capped)"):
        return
    var g = await _ready_game(1)
    g.spawn_timer = 99.0
    if not _check(g.running and g.sequence.size() == g.items_total and g.color_count == 2 and g.lives == 5, "level 1: two colours, five strikes"):
        return
    if not _check(g.sort_to(0) == "", "tapping a bin with nothing on the belt does nothing"):
        return
    g.spawn_item()
    g.spawn_item()
    var first: int = int(g.belt[0]["color"])
    var second: int = int(g.belt[1]["color"])
    if not _check(g.belt.size() == 2 and g.spawned == 2, "items join the belt in sequence order"):
        return
    if not _check(g.sort_to(first) == "ok" and g.score == 10 and g.streak == 1 and g.belt.size() == 1, "the right bin scores 10 and the front item leaves"):
        return
    if not _check(g.sort_to(99) == "" and g.sort_to(-1) == "", "unknown bins are ignored"):
        return
    if not _check(g.sort_to(second) == "ok" and g.score == 22, "the next right sort adds the streak bonus (12)"):
        return
    g.spawn_item()
    var wrong_bin: int = (int(g.belt[0]["color"]) + 1) % g.color_count
    if not _check(g.sort_to(wrong_bin) == "wrong" and g.lives == 4 and g.streak == 0 and g.wrong == 1 and g.score == 22, "a wrong bin costs a strike and the streak"):
        return
    g.spawn_item()
    g.belt[0]["age"] = g.item_time + 0.1
    g.step(0.01)
    if not _check(g.belt.is_empty() and g.lives == 3 and g.late == 1, "an item that reaches the end costs a strike"):
        return
    g.lives = 1
    g.spawn_item()
    g.sort_to((int(g.belt[0]["color"]) + 1) % g.color_count)
    if not _check(not g.running and results.size() == 1 and str(results[0]["id"]) == "sorter" and int(results[0]["score"]) == 22 and bool(results[0]["extra"]["completed"]) == (22 >= int(g.goal)), "the last strike ends the run with one result"):
        return
    if not _check(_score_stars_ok("sorter"), "stars: goal = 2, the three-star score = 3, below the goal = 1"):
        return
    g.queue_free()
    # sorting everything ends the level
    var all = await _ready_game(1)
    all.spawn_timer = 99.0
    for i in range(all.items_total):
        all.spawn_item()
        all.sort_to(int(all.belt[0]["color"]))
    if not _check(not all.running and results.size() == 1 and int(results[0]["score"]) == R.max_score(all.items_total) and bool(results[0]["extra"]["completed"]), "a perfect run scores the maximum and clears the level"):
        return
    all.queue_free()
    var hard = await _ready_game(50)
    if not _check(hard.color_count == 4 and hard.buttons.size() == 4 and hard.lives == 2 and hard.items_total == 50, "level 50 has four bins, two strikes and 50 items"):
        return
    hard.queue_free()
    if not _check(await _starts_on([1, 10, 25, 40, 50]), "the game starts and runs on levels 1, 10, 25, 40 and 50"):
        return

# ------------------------------------------------------------------ Flash Count
func _flash_to_ask(g) -> bool:
    for i in range(400):
        if g.phase == "ask":
            return true
        g.step(0.1)
    return false

func _test_flash() -> void:
    var R = FlashRules
    if not _check(R.points(0) == 20 and R.points(2) == 30 and R.points(40) == 45 and R.max_score(8) == 20 + 25 + 30 + 35 + 40 + 45 + 45 + 45, "points and the streak bonus (capped)"):
        return
    var ok := true
    for a in range(1, 13):
        for off in range(4):
            var set_: Array = R.choice_set(a, 4, off)
            ok = ok and set_.has(a) and set_.size() == 4 and int(set_[0]) >= 1
    if not _check(ok, "the answer buttons always include the right number and never go below 1"):
        return
    var g = await _ready_game(1)
    if not _check(g.running and g.round_now == 1 and g.phase == "ready" and g.lives == 4 and g.choice_values.has(g.current_answer), "level 1 starts with a ready phase and four lives"):
        return
    if not _check(g.answer(g.current_answer) == "", "answers are ignored until the dots have flashed"):
        return
    var saw_dots := false
    for i in range(400):
        g.step(0.05)
        if g.phase == "show" and g.dots.size() == g.current_answer:
            saw_dots = true
        if g.phase == "ask":
            break
    if not _check(saw_dots and g.phase == "ask", "the dots flash, then the answer buttons open"):
        return
    var right: int = g.current_answer
    if not _check(g.answer(right) == "ok" and g.score == 20 and g.streak == 1 and g.round_now == 2 and g.phase == "between", "the right number scores 20 and moves to round 2"):
        return
    _flash_to_ask(g)
    if not _check(g.dots.size() == int(g.counts[1]) and g.current_answer == int(g.counts[1]), "round 2 flashes its own number of dots"):
        return
    if not _check(g.answer(g.current_answer + 1) == "wrong" and g.lives == 3 and g.streak == 0 and g.score == 20, "a wrong number costs a life and the streak"):
        return
    while g.running:
        _flash_to_ask(g)
        g.answer(g.current_answer)
    if not _check(results.size() == 1 and str(results[0]["id"]) == "flash" and int(results[0]["extra"]["wrong"]) == 1 and bool(results[0]["extra"]["completed"]) == (int(results[0]["score"]) >= int(g.goal)), "answering every round ends the level with one result"):
        return
    if not _check(_score_stars_ok("flash"), "stars: goal = 2, the three-star score = 3, below the goal = 1"):
        return
    g.queue_free()
    var out = await _ready_game(50)
    if not _check(out.lives == 2 and out.max_dots >= 9, "level 50 has two lives and up to ten dots"):
        return
    for i in range(2):
        _flash_to_ask(out)
        out.answer(out.current_answer + 1 if out.current_answer < 12 else out.current_answer - 1)
    if not _check(not out.running and results.size() == 1 and not bool(results[0]["extra"]["completed"]), "running out of lives ends the level unfinished"):
        return
    out.queue_free()
    if not _check(await _starts_on([1, 10, 25, 40, 50]), "the game starts and runs on levels 1, 10, 25, 40 and 50"):
        return

func _par_stars_ok(id: String, par: int) -> bool:
    var stars: Dictionary = LevelData.get_level(id, 1)["stars"]
    return LevelData.stars_from_result(id, 1, {"moves": par, "undos_used": 0}) == 3 and LevelData.stars_from_result(id, 1, {"moves": int(stars["two_moves"]), "undos_used": 0}) == 2 and LevelData.stars_from_result(id, 1, {"moves": int(stars["two_moves"]) + 1, "undos_used": 0}) == 1

# ------------------------------------------------------------------ Crystal Swap
func _test_swap() -> void:
    var R = SwapRules
    if not _check(R.adjacent(3, 0, 1) and R.adjacent(3, 0, 3) and not R.adjacent(3, 2, 3) and not R.adjacent(3, 0, 4) and not R.adjacent(3, 0, 0), "neighbours are side by side or above and below (no wrapping)"):
        return
    var b: Array = [1, 0, 0, 2, 1, 2]
    if not _check(R.swap(b, 3, 0, 1) and b[0] == 0 and b[1] == 1, "a swap exchanges two neighbours"):
        return
    var same: Array = [1, 1, 0]
    if not _check(R.swap(same, 3, 0, 1) == false and R.swap(same, 3, 0, 2) == false and same == [1, 1, 0], "swapping equal colours or non-neighbours is not a move"):
        return
    if not _check(R.is_solved([0, 0, 1, 2]) and not R.is_solved([1, 0, 2]) and R.sorted_copy([2, 0, 1, 0]) == [0, 0, 1, 2], "solved means the colours never go down, row by row"):
        return
    for n in range(1, 51):
        var p: Dictionary = LevelData.get_level("swap", n)["params"]
        var board: Array = []
        for v in p["grid"]:
            board.append(int(v))
        for mv in p["solution"]:
            R.swap(board, int(p["cols"]), int(mv[0]), int(mv[1]))
        if not R.is_solved(board):
            _check(false, "level %d stored solution sorts the board" % n)
            return
    print("QA_PASS all 50 stored solutions sort their board")
    var lv1: Dictionary = LevelData.get_level("swap", 1)
    var sol: Array = lv1["params"]["solution"]
    var par: int = int(lv1["params"]["par"])
    var g = await _ready_game(1)
    if not _check(g.par == par and g.moves == 0 and not R.is_solved(g.grid_cells), "level 1 starts unsorted with its par"):
        return
    if not _check(g.select_cell(-1) == "" and g.swap_cells(0, 8) == false and g.moves == 0, "taps off the board and swaps of far cells are ignored"):
        return
    var a0: int = int(sol[0][0])
    var b0: int = int(sol[0][1])
    if not _check(g.select_cell(a0) == "selected" and g.select_cell(a0) == "deselected" and g.selected == -1, "tapping a selected crystal again deselects it"):
        return
    g.select_cell(a0)
    if not _check(g.select_cell(b0) == "swap" and g.moves == 1 and g.selected == -1, "tap a crystal, then its neighbour, to swap them"):
        return
    g.reset_board()
    if not _check(g.moves == 0 and g.grid_cells == g.start_grid, "RESET restores the board and the swap count"):
        return
    for mv in sol:
        g.select_cell(int(mv[0]))
        g.select_cell(int(mv[1]))
    if not _check(not g.running and results.size() == 1 and str(results[0]["id"]) == "swap" and bool(results[0]["extra"]["completed"]) and int(results[0]["extra"]["moves"]) == par and int(results[0]["score"]) == 500, "playing the stored solution sorts the board at par for 500 points"):
        return
    if not _check(_par_stars_ok("swap", par), "stars: par = 3, a few extra swaps = 2, many = 1"):
        return
    g.queue_free()
    var hard = await _ready_game(50)
    if not _check(hard.cols == 4 and hard.rows == 4 and hard.colors == 4, "level 50 is a 4x4 board with four colours"):
        return
    hard.queue_free()
    if not _check(await _starts_on([1, 8, 16, 27, 38, 50]), "the game starts on levels 1, 8, 16, 27, 38 and 50"):
        return

# ------------------------------------------------------------------ Mirror Maze
func _test_mirror() -> void:
    var R = MirrorRules
    if not _check(R.reflect(0, 1) == 0 and R.reflect(0, 0) == 1 and R.reflect(1, 1) == 2 and R.reflect(1, 0) == 3 and R.reflect(0, 2) == 3 and R.reflect(1, 3) == 0, "'/' and '\\' mirrors bounce the beam the right way"):
        return
    var none: Dictionary = {}
    if not _check(R.trace(5, 5, none, 0, 1) == [0, 1, 2, 3, 4], "with no mirrors the beam crosses the row"):
        return
    if not _check(R.trace(5, 5, {2: 0}, 0, 1) == [0, 1, 2] and R.trace(5, 5, {2: 1}, 0, 1) == [0, 1, 2, 7, 12, 17, 22], "a mirror turns the beam up or down"):
        return
    if not _check(R.lights_all(5, 5, {2: 1}, 0, 1, [22]) and not R.lights_all(5, 5, {2: 0}, 0, 1, [22]) and R.popcount(7) == 3 and R.popcount(0) == 0, "gems light only when the beam passes through them"):
        return
    for n in range(1, 51):
        var p: Dictionary = LevelData.get_level("mirror", n)["params"]
        var o: Dictionary = R.make_mirrors(p["mirror_cells"], p["mirror_start"])
        for c in p["solution"]:
            o[int(c)] = 1 - int(o[int(c)])
        if not R.lights_all(int(p["cols"]), int(p["rows"]), o, int(p["source"]), int(p["dir"]), p["targets"]):
            _check(false, "level %d stored solution lights every gem" % n)
            return
    print("QA_PASS all 50 stored solutions light every gem (par is checked as the true minimum by the level validator)")
    var lv1: Dictionary = LevelData.get_level("mirror", 1)
    var sol: Array = lv1["params"]["solution"]
    var par: int = int(lv1["params"]["par"])
    var g = await _ready_game(1)
    if not _check(g.par == par and g.moves == 0 and not R.lights_all(g.cols, g.rows, g.orient, g.source, g.dir, g.targets), "level 1 starts with the gems dark"):
        return
    var empty_cell := -1
    for c in range(g.cols * g.rows):
        if not g.orient.has(c):
            empty_cell = c
            break
    if not _check(g.toggle_mirror(empty_cell) == false and g.toggle_mirror(-1) == false and g.moves == 0, "tapping an empty cell does nothing"):
        return
    var first: int = int(sol[0])
    var before: int = int(g.orient[first])
    g.toggle_mirror(first)
    if not _check(g.moves == 1 and int(g.orient[first]) == 1 - before, "tapping a mirror turns it"):
        return
    g.reset_board()
    if not _check(g.moves == 0 and g.orient == g.start_orient, "RESET restores every mirror"):
        return
    for c in sol:
        g.toggle_mirror(int(c))
    if not _check(not g.running and results.size() == 1 and str(results[0]["id"]) == "mirror" and bool(results[0]["extra"]["completed"]) and int(results[0]["extra"]["moves"]) == par and int(results[0]["score"]) == 500, "turning the stored mirrors lights every gem at par for 500 points"):
        return
    if not _check(_par_stars_ok("mirror", par), "stars: par = 3, a few extra turns = 2, many = 1"):
        return
    g.queue_free()
    var hard = await _ready_game(50)
    if not _check(hard.cols == 8 and hard.orient.size() >= 9 and hard.targets.size() == 3, "level 50 is an 8x8 board with many mirrors and three gems"):
        return
    hard.queue_free()
    if not _check(await _starts_on([1, 8, 16, 27, 38, 50]), "the game starts on levels 1, 8, 16, 27, 38 and 50"):
        return

# ------------------------------------------------------------------ Rune Squares
func _test_runes() -> void:
    var R = RuneRules
    var sq: Array = [1, 2, 3, 4, 3, 4, 1, 2, 2, 1, 4, 3, 4, 3, 2, 1]
    if not _check(R.conflicts(sq, 4).is_empty() and R.is_solved(sq, 4), "a correct square has no repeats"):
        return
    var bad: Array = sq.duplicate()
    bad[1] = 1
    var cf: Array = R.conflicts(bad, 4)
    if not _check(cf.has(0) and cf.has(1) and not R.is_solved(bad, 4), "a repeated rune is flagged in both cells"):
        return
    var holey: Array = sq.duplicate()
    holey[5] = 0
    if not _check(not R.is_solved(holey, 4) and R.hint_cell(holey, sq, [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]) == 5 and R.hint_cell(holey, sq, [1, 1, 1, 1, 1, 0, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]) == 5 and R.hint_cell(sq, sq, [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]) == -1, "the hint points at the first blank or wrong cell that is not a given"):
        return
    var empty16: Array = []
    for i in range(16):
        empty16.append(0)
    if not _check(R.count_solutions(holey, 4, 2) == 1 and R.count_solutions(empty16, 4, 2) == 2, "the solution counter finds one answer, or stops at the limit"):
        return
    var lv1: Dictionary = LevelData.get_level("runes", 1)
    var par: int = int(lv1["params"]["par"])
    var g = await _ready_game(1)
    if not _check(g.par == par and g.moves == 0 and g.n_size == 4 and not R.is_solved(g.grid_cells, g.n_size), "level 1 starts unsolved with its blanks"):
        return
    var given_cell := -1
    var blank := -1
    for i in range(g.n_size * g.n_size):
        if int(g.givens[i]) != 0 and given_cell < 0:
            given_cell = i
        if int(g.givens[i]) == 0 and blank < 0:
            blank = i
    if not _check(g.select_cell(given_cell) == false and g.place_rune(1) == false, "given runes cannot be selected or changed"):
        return
    if not _check(g.select_cell(blank) == true, "a blank can be selected"):
        return
    var right: int = int(g.solution[blank])
    var wrong: int = right % g.n_size + 1
    if not _check(g.place_rune(wrong) == true and g.moves == 1 and int(g.grid_cells[blank]) == wrong, "a rune goes into the selected blank and counts as a move"):
        return
    if not _check(g.place_rune(wrong) == false and g.moves == 1, "placing the same rune again is not a move"):
        return
    if not _check(g.erase_selected() == true and int(g.grid_cells[blank]) == 0 and g.moves == 1, "ERASE empties the cell without counting a move"):
        return
    g.reset_board()
    if not _check(g.moves == 0 and g.grid_cells == g.givens, "RESET restores the starting square"):
        return
    g.show_hint()
    var hinted: int = R.hint_cell(g.givens, g.solution, g.givens)
    if not _check(g.hints_used == 1 and g.moves == 0 and int(g.grid_cells[hinted]) == int(g.solution[hinted]), "HINT fills one cell with its right rune and costs the third star"):
        return
    for i in range(g.n_size * g.n_size):
        if int(g.grid_cells[i]) != int(g.solution[i]):
            g.select_cell(i)
            g.place_rune(int(g.solution[i]))
    if not _check(not g.running and results.size() == 1 and str(results[0]["id"]) == "runes" and bool(results[0]["extra"]["completed"]) and int(results[0]["extra"]["undos_used"]) == 1, "filling every blank correctly finishes the level (the hint is recorded)"):
        return
    if not _check(LevelData.stars_from_result("runes", 1, {"moves": par, "undos_used": 0}) == 3 and LevelData.stars_from_result("runes", 1, results[0]["extra"]) == 2, "stars: par = 3 (2 when a hint was used)"):
        return
    g.queue_free()
    var hard = await _ready_game(50)
    if not _check(hard.n_size == 6 and hard.buttons.size() == 6, "level 50 is a 6x6 square with six runes"):
        return
    hard.queue_free()
    if not _check(await _starts_on([1, 8, 16, 27, 38, 50]), "the game starts on levels 1, 8, 16, 27, 38 and 50"):
        return

# ------------------------------------------------------------------ Number Trail
func _test_trail() -> void:
    var R = TrailRules
    if not _check(R.adjacent(4, 0, 1) and R.adjacent(4, 3, 7) and not R.adjacent(4, 3, 4) and not R.adjacent(4, 0, 0), "neighbours are side by side or above and below (no wrapping)"):
        return
    if not _check(R.numbers_hit([0, 1, 2], [0, 2, 5]) == 2 and R.numbers_hit([1, 0], [0, 2]) == 1, "numbers reached so far"):
        return
    var snake: Array = [0, 1, 2, 3, 7, 6, 5, 4, 8, 9, 10, 11, 15, 14, 13, 12]
    if not _check(R.can_extend(4, [], [0, 5, 12], 0) and not R.can_extend(4, [], [0, 5, 12], 1) and R.can_extend(4, [0], [0, 5, 12], 1) and not R.can_extend(4, [0, 1], [0, 2, 5], 5) and R.can_extend(4, [0, 1], [0, 2, 5], 2) and not R.can_extend(4, [0, 1], [0, 2, 5], 1), "the path starts on 1, stays adjacent, never repeats a cell and takes numbers in order"):
        return
    if not _check(R.is_complete(snake, 16, [0, 5, 12]) and not R.is_complete(snake, 16, [0, 5, 15]) and not R.is_complete(snake.slice(0, 15), 16, [0, 5, 12]), "complete = every cell, numbers in order, ending on the last number"):
        return
    for n in range(1, 51):
        var p: Dictionary = LevelData.get_level("trail", n)["params"]
        var path: Array = []
        for c in p["path"]:
            var cell: int = int(c)
            if not R.can_extend(int(p["cols"]), path, p["numbers"], cell):
                _check(false, "level %d stored path obeys the rules" % n)
                return
            path.append(cell)
        if not R.is_complete(path, int(p["cols"]) * int(p["rows"]), p["numbers"]):
            _check(false, "level %d stored path is complete" % n)
            return
    print("QA_PASS all 50 stored paths are legal and complete")
    var lv1: Dictionary = LevelData.get_level("trail", 1)
    var route: Array = lv1["params"]["path"]
    var par: int = int(lv1["params"]["par"])
    var g = await _ready_game(1)
    if not _check(g.par == par and g.path.is_empty() and g.moves == 0, "level 1 starts with an empty path"):
        return
    if not _check(g.visit(int(route[1])) == false and g.visit(-1) == false and g.path.is_empty(), "the path can only start on number 1"):
        return
    if not _check(g.visit(int(route[0])) and g.path.size() == 1 and g.moves == 0, "tapping number 1 starts the path"):
        return
    g.visit(int(route[1]))
    if not _check(g.path.size() == 2 and g.moves == 1, "an adjacent cell extends the path"):
        return
    if not _check(g.visit(int(route[0])) == true and g.path.size() == 1 and g.moves == 2, "tapping the previous cell steps back (and counts as a step)"):
        return
    var far_cell := -1
    for cell in range(g.cols * g.rows):
        if cell != int(route[0]) and not TrailRules.adjacent(g.cols, int(route[0]), cell):
            far_cell = cell
            break
    if not _check(far_cell >= 0 and g.visit(far_cell) == false and g.path.size() == 1, "a cell that is not a neighbour is ignored"):
        return
    g.reset_path()
    if not _check(g.path.is_empty() and g.moves == 0, "RESET clears the path and the steps"):
        return
    g.visit(int(route[0]))
    for i in range(1, route.size()):
        g.visit(int(route[i]))
    if not _check(not g.running and results.size() == 1 and str(results[0]["id"]) == "trail" and bool(results[0]["extra"]["completed"]) and int(results[0]["extra"]["moves"]) == par and int(results[0]["score"]) == 500, "drawing the stored path finishes at par for 500 points"):
        return
    if not _check(_par_stars_ok("trail", par), "stars: par = 3, a few extra steps = 2, many = 1"):
        return
    g.queue_free()
    var hard = await _ready_game(50)
    if not _check(hard.cols == 8 and hard.numbers.size() >= 8, "level 50 is an 8x8 board with many numbers"):
        return
    hard.queue_free()
    if not _check(await _starts_on([1, 8, 16, 27, 38, 50]), "the game starts on levels 1, 8, 16, 27, 38 and 50"):
        return

# ------------------------------------------------------------------ Block Fit
func _test_blocks() -> void:
    var R = BlocksRules
    var board: Array = R.new_grid(3, 3, [4])
    if not _check(board.size() == 9 and board[4] == R.BLOCKED and R.free_count(board) == 8 and not R.is_complete(board), "the board has its blocked squares"):
        return
    var bar: Array = [[0, 0], [1, 0], [2, 0]]
    var hook: Array = [[0, 1], [1, 1], [1, 0]]
    if not _check(R.anchor(bar) == [0, 0] and R.anchor(hook) == [1, 0], "a piece is anchored on its first square in reading order"):
        return
    var open_board: Array = R.new_grid(3, 3, [])
    if not _check(R.place(open_board, 3, 3, bar, 0, 0, 0) and open_board[0] == 0 and open_board[2] == 0 and R.free_count(open_board) == 6, "a piece drops onto free squares"):
        return
    if not _check(not R.can_place(open_board, 3, 3, bar, 0, 0) and not R.can_place(open_board, 3, 3, bar, 1, 1) and not R.can_place(open_board, 3, 3, bar, 0, 3) and R.can_place(open_board, 3, 3, bar, 0, 1), "pieces cannot overlap or hang off the board"):
        return
    R.remove_piece(open_board, 0)
    if not _check(R.free_count(open_board) == 9, "lifting a piece frees its squares"):
        return
    for n in range(1, 51):
        var p: Dictionary = LevelData.get_level("blocks", n)["params"]
        var grid: Array = R.new_grid(int(p["cols"]), int(p["rows"]), p["blocked"])
        for entry in p["solution"]:
            var idx: int = int(entry[0])
            if not R.place(grid, int(p["cols"]), int(p["rows"]), p["pieces"][idx]["cells"], int(entry[1]), int(entry[2]), idx):
                _check(false, "level %d stored solution fits" % n)
                return
        if not R.is_complete(grid):
            _check(false, "level %d stored solution fills the board" % n)
            return
    print("QA_PASS all 50 stored solutions fill their board")
    var lv1: Dictionary = LevelData.get_level("blocks", 1)
    var sol: Array = lv1["params"]["solution"]
    var par: int = int(lv1["params"]["par"])
    var g = await _ready_game(1)
    if not _check(g.par == par and g.moves == 0 and g.pieces.size() == par and g.tray_slots().size() == par, "level 1 starts with every piece in the tray"):
        return
    if not _check(g.select_piece(-1) == false and g.tap_cell(0) == "" and g.moves == 0, "tapping the board with no piece chosen does nothing"):
        return
    var first: Dictionary = {"idx": int(sol[0][0]), "ox": int(sol[0][1]), "oy": int(sol[0][2])}
    var a: Array = R.anchor(g.piece_cells(first["idx"]))
    var first_cell: int = (int(first["oy"]) + int(a[1])) * g.cols + int(first["ox"]) + int(a[0])
    if not _check(g.select_piece(first["idx"]) and g.select_piece(first["idx"]) == true and g.selected == -1 and g.select_piece(first["idx"]) and g.selected == first["idx"], "tapping a piece chooses it, tapping again lets go"):
        return
    if not _check(g.tap_cell(first_cell) == "placed" and g.moves == 1 and g.is_placed(first["idx"]) and g.selected == -1, "tapping the board drops the chosen piece"):
        return
    if not _check(g.tap_cell(first_cell) == "lifted" and g.moves == 2 and not g.is_placed(first["idx"]) and g.selected == first["idx"], "tapping a placed piece lifts it back (and counts as a move)"):
        return
    g.reset_board()
    if not _check(g.moves == 0 and R.free_count(g.grid) == R.free_count(R.new_grid(g.cols, g.rows, g.blocked)) and g.selected == -1, "RESET empties the board and the move count"):
        return
    for entry in sol:
        var idx: int = int(entry[0])
        var anchor: Array = R.anchor(g.piece_cells(idx))
        g.select_piece(idx)
        g.tap_cell((int(entry[2]) + int(anchor[1])) * g.cols + int(entry[1]) + int(anchor[0]))
    if not _check(not g.running and results.size() == 1 and str(results[0]["id"]) == "blocks" and bool(results[0]["extra"]["completed"]) and int(results[0]["extra"]["moves"]) == par and int(results[0]["score"]) == 500, "placing every piece finishes the level at par for 500 points"):
        return
    if not _check(_par_stars_ok("blocks", par), "stars: par = 3, a few extra moves = 2, many = 1"):
        return
    g.queue_free()
    var hard = await _ready_game(50)
    if not _check(hard.cols == 6 and hard.rows == 6 and hard.pieces.size() == 10 and hard.blocked.size() == 4, "level 50 is a 6x6 board with ten pieces and four blocked squares"):
        return
    hard.queue_free()
    if not _check(await _starts_on([1, 8, 16, 27, 38, 50]), "the game starts on levels 1, 8, 16, 27, 38 and 50"):
        return

# ------------------------------------------------------------------ Orbit Shot
func _orbit_bot(g) -> void:
    var R = OrbitRules
    var guard := 0
    while g.running and guard < 20000:
        guard += 1
        if g.shots_left > 0 and g.cooldown <= 0.0:
            for t in g.targets:
                if bool(t["alive"]) and R.will_hit(g.ship_spin, g.bolt_speed, g.clock, t, 0.6):
                    g.fire()
                    break
        g.step_fixed()

func _test_orbit() -> void:
    var R = OrbitRules
    if not _check(is_equal_approx(R.wrap_angle(3.5), 3.5 - TAU) and is_equal_approx(R.wrap_angle(-3.5), TAU - 3.5) and is_equal_approx(R.wrap_angle(0.25), 0.25), "angles wrap to the shortest turn"):
        return
    if not _check(is_equal_approx(R.ship_angle(2.0, 1.0), R.SHIP_A0 + 2.0), "the ship turns at its spin"):
        return
    var still := {"r": 100.0, "a": R.SHIP_A0, "w": 0.0, "h": 18.0, "v": 10}
    var off := {"r": 100.0, "a": R.SHIP_A0 + 1.0, "w": 0.0, "h": 18.0, "v": 10}
    if not _check(R.will_hit(1.0, 400.0, 0.0, still, 1.0) and not R.will_hit(1.0, 400.0, 0.0, off, 1.0), "a bolt hits a target that is in line and misses one that is not"):
        return
    if not _check(R.total_value([still, off]) == 20, "total value adds up the targets"):
        return
    var g = await _ready_game(1)
    g.set_process(false)
    var shots: int = int(LevelData.get_level("orbit", 1)["params"]["shots"])
    if not _check(g.running and g.shots_left == shots and g.targets.size() == int(LevelData.get_level("orbit", 1)["params"]["targets"].size()) and g.score == 0, "level 1 starts with all its targets and shots"):
        return
    if not _check(g.fire() == true and g.shots_left == shots - 1 and g.bolts.size() == 1 and g.fire() == false and g.shots_left == shots - 1, "a tap fires one bolt, then the gun reloads"):
        return
    g.queue_free()
    var b1 = await _ready_game(1)
    b1.set_process(false)
    _orbit_bot(b1)
    var three: int = int(LevelData.get_level("orbit", 1)["stars"]["three_score"])
    if not _check(not b1.running and results.size() == 1 and str(results[0]["id"]) == "orbit" and b1.score >= three and bool(results[0]["extra"]["completed"]), "a bot that leads the targets clears level 1 with three stars of score"):
        return
    if not _check(_score_stars_ok("orbit"), "stars: goal = 2, the three-star score = 3, below the goal = 1"):
        return
    b1.queue_free()
    for lvl in [25, 50]:
        var bg = await _ready_game(lvl)
        bg.set_process(false)
        _orbit_bot(bg)
        if not _check(not bg.running and bg.score >= bg.goal and bool(results[0]["extra"]["completed"]), "the bot also clears level %d (the goal is reachable)" % lvl):
            return
        bg.queue_free()
    var e = await _ready_game(1)
    e.set_process(false)
    e.shots_left = 0
    e.step_fixed()
    if not _check(not e.running and results.size() == 1 and not bool(results[0]["extra"]["completed"]), "running out of shots ends the round, unfinished"):
        return
    e.queue_free()
    var hard = await _ready_game(50)
    if not _check(hard.targets.size() >= 14 and hard.targets[0]["h"] < 12.0, "level 50 has many small targets"):
        return
    hard.queue_free()
    if not _check(await _starts_on([1, 8, 16, 27, 38, 50]), "the game starts on levels 1, 8, 16, 27, 38 and 50"):
        return

# ------------------------------------------------------------------ Cannon Cove
func _cove_bot(g) -> void:
    var R = CoveRules
    var claimed := {}
    var guard := 0
    while g.running and guard < 12000:
        guard += 1
        if g.shots_left > 0 and g.cooldown <= 0.0:
            var done := false
            for i in range(g.ships.size()):
                var sh: Dictionary = g.ships[i]
                if not bool(sh["alive"]) or claimed.has(i) or not R.ship_active(sh, g.clock):
                    continue
                for n in range(70, 241, 6):
                    var when: float = g.clock + float(n) * R.DT
                    if not R.ship_active(sh, when):
                        continue
                    var px: float = R.ship_x(sh, when)
                    if px < 40.0 or px > R.W - 10.0:
                        continue
                    var v: Vector2 = R.velocity_for(px, R.lane_y(sh), n)
                    if v.length() <= R.VMAX * 0.97:
                        g.set_aim_velocity(v)
                        g.fire()
                        claimed[i] = true
                        done = true
                        break
                if done:
                    break
        g.step_fixed()

func _test_cove() -> void:
    var R = CoveRules
    var v0: Vector2 = R.velocity_for(200.0, 300.0, 90)
    var landed: Vector2 = R.ball_after(v0.x, v0.y, 90)
    if not _check(R.ball_after(0.0, 0.0, 0) == Vector2(R.PIVOT_X, R.PIVOT_Y) and landed.distance_to(Vector2(200.0, 300.0)) < 0.01, "the launch velocity lands the ball exactly where asked"):
        return
    var ship := {"t": 2.0, "lane": 1, "dir": -1.0, "speed": 40.0, "hw": 30.0, "v": 10}
    if not _check(is_equal_approx(R.ship_x(ship, 2.0), R.W + 30.0) and R.ship_x(ship, 3.0) < R.ship_x(ship, 2.0) and not R.ship_active(ship, 1.0) and R.ship_active(ship, 4.0) and not R.ship_active(ship, 40.0), "a ship sails in at its start time and out the other side"):
        return
    if not _check(R.lane_y(ship) == 300.0 and R.total_value([ship, ship]) == 20, "lanes and total value"):
        return
    var g = await _ready_game(1)
    g.set_process(false)
    var shots: int = int(LevelData.get_level("cove", 1)["params"]["shots"])
    if not _check(g.running and g.shots_left == shots and g.ships_left() == int(LevelData.get_level("cove", 1)["params"]["ships"].size()), "level 1 starts with all its ships and shots"):
        return
    g.aim_at_point(Vector2(R.PIVOT_X + 100.0, R.PIVOT_Y - 100.0))
    if not _check(g.aim.x > 0.0 and g.aim.y < 0.0 and g.aim.length() <= R.VMAX + 0.01, "dragging up and to the right aims up and to the right"):
        return
    g.aim_at_point(Vector2(R.PIVOT_X + 900.0, R.PIVOT_Y - 900.0))
    if not _check(is_equal_approx(g.aim.length(), R.VMAX), "a very long drag is capped at the cannon's top speed"):
        return
    if not _check(g.fire() == true and g.shots_left == shots - 1 and g.balls.size() == 1 and g.fire() == false, "a release fires one ball, then the cannon reloads"):
        return
    g.queue_free()
    var b1 = await _ready_game(1)
    b1.set_process(false)
    _cove_bot(b1)
    var three: int = int(LevelData.get_level("cove", 1)["stars"]["three_score"])
    if not _check(not b1.running and results.size() == 1 and str(results[0]["id"]) == "cove" and b1.score >= three and bool(results[0]["extra"]["completed"]), "a bot that leads the ships clears level 1 with three stars of score"):
        return
    if not _check(_score_stars_ok("cove"), "stars: goal = 2, the three-star score = 3, below the goal = 1"):
        return
    b1.queue_free()
    for lvl in [25, 50]:
        var bg = await _ready_game(lvl)
        bg.set_process(false)
        _cove_bot(bg)
        if not _check(not bg.running and bg.score >= bg.goal and bool(results[0]["extra"]["completed"]), "the bot also clears level %d (the goal is reachable)" % lvl):
            return
        bg.queue_free()
    var e = await _ready_game(1)
    e.set_process(false)
    e.shots_left = 0
    e.step_fixed()
    if not _check(not e.running and results.size() == 1 and not bool(results[0]["extra"]["completed"]), "running out of shots ends the round, unfinished"):
        return
    e.queue_free()
    var hard = await _ready_game(50)
    if not _check(hard.ships.size() >= 16 and hard.ships[0]["hw"] < 24.0, "level 50 has many small, fast ships"):
        return
    hard.queue_free()
    if not _check(await _starts_on([1, 8, 16, 27, 38, 50]), "the game starts on levels 1, 8, 16, 27, 38 and 50"):
        return

# ------------------------------------------------------------------ Meadow Golf
func _test_golf() -> void:
    var R = GolfRules
    var b: Dictionary = R.new_ball(100.0, 100.0)
    R.launch(b, 0.0, 50.0)
    if not _check(is_equal_approx(float(b["vx"]), 210.0) and absf(float(b["vy"])) < 0.001 and bool(b["rolling"]), "a stroke sets the ball rolling (power 50 is half of the top speed)"):
        return
    var hole_far: Array = [-500.0, -500.0]
    var rest: Dictionary = R.new_ball(180.0, 300.0)
    R.launch(rest, 0.0, 20.0)
    R.settle(rest, [], [], hole_far)
    if not _check(not bool(rest["rolling"]) and float(rest["x"]) > 195.0 and float(rest["x"]) < 215.0 and absf(float(rest["y"]) - 300.0) < 0.01, "friction stops the ball about where physics says"):
        return
    var slow: Dictionary = R.new_ball(180.0, 300.0)
    R.launch(slow, 0.0, 40.0)
    R.settle(slow, [], [[180.0, 280.0, 200.0, 40.0]], hole_far)
    var fast: Dictionary = R.new_ball(180.0, 300.0)
    R.launch(fast, 0.0, 40.0)
    R.settle(fast, [], [], hole_far)
    if not _check(float(slow["x"]) < float(fast["x"]) - 20.0, "sand slows the ball"):
        return
    var bounce: Dictionary = R.new_ball(150.0, 300.0)
    R.launch(bounce, 0.0, 60.0)
    R.settle(bounce, [[200.0, 280.0, 20.0, 40.0]], [], hole_far)
    if not _check(float(bounce["x"]) < 150.0, "a wall bounces the ball back"):
        return
    var edge: Dictionary = R.new_ball(30.0, 300.0)
    R.launch(edge, 180.0, 60.0)
    R.settle(edge, [], [], hole_far)
    if not _check(float(edge["x"]) >= R.BALL_R and float(edge["x"]) > 30.0, "the course edge bounces the ball too"):
        return
    var quick: Dictionary = {"x": 140.0, "y": 100.0, "vx": 400.0, "vy": 0.0, "rolling": true, "sunk": false}
    R.step(quick, [], [], [140.0, 100.0])
    var gentle: Dictionary = {"x": 140.0, "y": 100.0, "vx": 100.0, "vy": 0.0, "rolling": true, "sunk": false}
    R.step(gentle, [], [], [140.0, 100.0])
    if not _check(not bool(quick["sunk"]) and bool(gentle["sunk"]), "a fast ball rolls over the hole, a gentle one drops in"):
        return
    for n in range(1, 51):
        var p: Dictionary = LevelData.get_level("golf", n)["params"]
        if R.replay(p["start"], p["hole"], p["walls"], p["sand"], p["solution"]) != int(p["par"]):
            _check(false, "level %d stored strokes sink the ball at par" % n)
            return
    print("QA_PASS all 50 stored shots sink the ball at par")
    var lv1: Dictionary = LevelData.get_level("golf", 1)
    var sol: Array = lv1["params"]["solution"]
    var par: int = int(lv1["params"]["par"])
    var g = await _ready_game(1)
    g.set_process(false)
    if not _check(g.par == par and g.moves == 0 and g.is_resting() and g.walls.size() == 0, "level 1 starts at rest on an open course"):
        return
    var drag: Dictionary = g.shot_from_drag(Vector2(300.0, 300.0), Vector2(300.0, 400.0))
    if not _check(bool(drag["valid"]) and is_equal_approx(float(drag["angle"]), -90.0) and not bool(g.shot_from_drag(Vector2(300.0, 300.0), Vector2(302.0, 303.0))["valid"]), "dragging down shoots up; a tiny drag is ignored"):
        return
    if not _check(g.shoot(float(sol[0][0]), float(sol[0][1])) == true and g.moves == 1 and g.shoot(0.0, 50.0) == false and g.moves == 1, "a stroke counts, and you cannot hit a moving ball"):
        return
    g.advance(3000)
    if not _check(not g.running and results.size() == 1 and str(results[0]["id"]) == "golf" and bool(results[0]["extra"]["completed"]) and int(results[0]["extra"]["moves"]) == par and int(results[0]["score"]) == 500, "the stored stroke sinks the ball at par for 500 points"):
        return
    if not _check(_par_stars_ok("golf", par), "stars: par = 3, a few extra strokes = 2, many = 1"):
        return
    g.queue_free()
    var r = await _ready_game(1)
    r.set_process(false)
    r.max_strokes = 1
    r.shoot(90.0, 30.0)
    r.advance(3000)
    if not _check(not r.running and results.size() == 1 and not bool(results[0]["extra"]["completed"]), "using every stroke without sinking the ball ends the hole, unfinished"):
        return
    r.queue_free()
    var again = await _ready_game(1)
    again.set_process(false)
    again.shoot(90.0, 30.0)
    again.advance(3000)
    again.reset_hole()
    if not _check(again.moves == 0 and again.is_resting() and is_equal_approx(float(again.ball["x"]), float(again.start_pos[0])), "RESTART HOLE puts the ball back on the tee"):
        return
    again.queue_free()
    var hard = await _ready_game(50)
    if not _check(hard.walls.size() >= 8 and hard.par == 3 and hard.sand.size() >= 1, "level 50 has many walls, sand and a par of 3"):
        return
    hard.queue_free()
    if not _check(await _starts_on([1, 8, 16, 27, 38, 50]), "the game starts on levels 1, 8, 16, 27, 38 and 50"):
        return

# ------------------------------------------------------------------ Bounce Bricks
func _bricks_bot(g) -> void:
    var guard := 0
    while g.running and guard < 12000:
        guard += 1
        g.st["target"] = BricksRules.bot_target(g.st)
        g.step_fixed()

func _test_bricks() -> void:
    var R = BricksRules
    var one: Dictionary = {"cols": 8, "bricks": [[3, 2, 1, 10], [4, 2, 2, 20]], "pw": 30.0, "speed": 300.0, "lives": 3, "round_s": 60.0}
    var s: Dictionary = R.new_state(one)
    for i in range(90):
        R.step(s)
    if not _check(float(s["vy"]) < 0.0 and float(s["y"]) < R.PADDLE_Y, "the ball is served upwards after a short wait"):
        return
    var w: Dictionary = R.new_state(one)
    w["serve"] = 0.0
    w["x"] = 8.0
    w["y"] = 300.0
    w["vx"] = -300.0
    w["vy"] = 10.0
    R.step(w)
    var t: Dictionary = R.new_state(one)
    t["serve"] = 0.0
    t["x"] = 200.0
    t["y"] = 8.0
    t["vx"] = 10.0
    t["vy"] = -300.0
    R.step(t)
    if not _check(float(w["vx"]) > 0.0 and float(w["x"]) >= R.BALL_R and float(t["vy"]) > 0.0 and float(t["y"]) >= R.BALL_R, "the ball bounces off the side and top walls"):
        return
    var mid: Dictionary = R.new_state(one)
    mid["serve"] = 0.0
    mid["x"] = float(mid["px"])
    mid["y"] = R.PADDLE_Y - R.BALL_R - 1.0
    mid["vx"] = 0.0
    mid["vy"] = 300.0
    R.step(mid)
    var edge: Dictionary = R.new_state(one)
    edge["serve"] = 0.0
    edge["x"] = float(edge["px"]) + 24.0
    edge["y"] = R.PADDLE_Y - R.BALL_R - 1.0
    edge["vx"] = 0.0
    edge["vy"] = 300.0
    R.step(edge)
    var left: Dictionary = R.new_state(one)
    left["serve"] = 0.0
    left["x"] = float(left["px"]) - 24.0
    left["y"] = R.PADDLE_Y - R.BALL_R - 1.0
    left["vx"] = 0.0
    left["vy"] = 300.0
    R.step(left)
    if not _check(float(mid["vy"]) < 0.0 and absf(float(mid["vx"])) < 0.001 and float(edge["vx"]) > 50.0 and float(left["vx"]) < -50.0 and int(mid["hits"]) == 1 and is_equal_approx(sqrt(float(edge["vx"]) * float(edge["vx"]) + float(edge["vy"]) * float(edge["vy"])), 300.0), "the paddle sends the ball up, to the side you hit it on, at the same speed"):
        return
    var brick: Dictionary = R.new_state({"cols": 8, "bricks": [[3, 2, 1, 10], [6, 4, 1, 10]], "pw": 30.0, "speed": 300.0, "lives": 3, "round_s": 60.0})
    brick["serve"] = 0.0
    brick["x"] = 160.0
    brick["y"] = 118.0
    brick["vx"] = 0.0
    brick["vy"] = -300.0
    R.step(brick)
    if not _check((brick["bricks"] as Array).size() == 1 and int(brick["score"]) == 10 and float(brick["vy"]) > 0.0, "hitting a brick breaks it, scores its value and bounces the ball back"):
        return
    var tough: Dictionary = R.new_state({"cols": 8, "bricks": [[4, 2, 2, 20], [6, 4, 1, 10]], "pw": 30.0, "speed": 300.0, "lives": 3, "round_s": 60.0})
    tough["serve"] = 0.0
    tough["x"] = 200.0
    tough["y"] = 118.0
    tough["vx"] = 0.0
    tough["vy"] = -300.0
    R.step(tough)
    var first_ok: bool = (tough["bricks"] as Array).size() == 2 and int((tough["bricks"][0] as Array)[2]) == 1 and int(tough["score"]) == 0
    tough["x"] = 200.0
    tough["y"] = 118.0
    tough["vy"] = -300.0
    R.step(tough)
    if not _check(first_ok and (tough["bricks"] as Array).size() == 1 and int(tough["score"]) == 20, "a tough brick takes two hits"):
        return
    var drop: Dictionary = R.new_state(one)
    drop["serve"] = 0.0
    drop["x"] = 100.0
    drop["y"] = R.H + R.BALL_R + 1.0
    drop["vx"] = 0.0
    drop["vy"] = 100.0
    R.step(drop)
    if not _check(int(drop["lives"]) == 2 and float(drop["serve"]) > 0.0 and str(drop["done"]) == "", "a lost ball costs a life and a new one is served"):
        return
    var g = await _ready_game(1)
    g.set_process(false)
    var lv1: Dictionary = LevelData.get_level("bricks", 1)
    if not _check(g.running and g.lives == int(lv1["params"]["lives"]) and g.bricks_left() == (lv1["params"]["bricks"] as Array).size() and g.score == 0, "level 1 starts with every brick and all the balls"):
        return
    g.set_target(-50.0)
    var low: float = float(g.st["target"])
    g.set_target(900.0)
    if not _check(low == 0.0 and float(g.st["target"]) == R.W, "the paddle target stays on the board"):
        return
    g.queue_free()
    var b1 = await _ready_game(1)
    b1.set_process(false)
    _bricks_bot(b1)
    var three: int = int(LevelData.get_level("bricks", 1)["stars"]["three_score"])
    if not _check(not b1.running and results.size() == 1 and str(results[0]["id"]) == "bricks" and b1.score >= three and bool(results[0]["extra"]["completed"]), "a bot that keeps the ball in play clears level 1 with three stars of score"):
        return
    if not _check(_score_stars_ok("bricks"), "stars: goal = 2, the three-star score = 3, below the goal = 1"):
        return
    b1.queue_free()
    for lvl in [25, 50]:
        var bg = await _ready_game(lvl)
        bg.set_process(false)
        _bricks_bot(bg)
        if not _check(not bg.running and bg.score >= bg.goal and bool(results[0]["extra"]["completed"]), "the bot also clears level %d (the goal is reachable)" % lvl):
            return
        bg.queue_free()
    var e = await _ready_game(1)
    e.set_process(false)
    e.st["serve"] = 0.0
    e.st["lives"] = 1
    e.st["y"] = R.H + 30.0
    e.st["vy"] = 100.0
    e.step_fixed()
    if not _check(not e.running and results.size() == 1 and not bool(results[0]["extra"]["completed"]), "losing the last ball ends the round, unfinished"):
        return
    e.queue_free()
    var hard = await _ready_game(50)
    if not _check(hard.bricks_left() >= 40 and float(hard.st["pw"]) <= 26.0 and int(hard.st["lives"]) == 3, "level 50 has a big wall, a narrow paddle and three balls"):
        return
    hard.queue_free()
    if not _check(await _starts_on([1, 8, 16, 27, 38, 50]), "the game starts on levels 1, 8, 16, 27, 38 and 50"):
        return

# ------------------------------------------------------------------ Sling Sprites
func _test_sprites() -> void:
    var R = SpritesRules
    var none: Array = []
    var b: Dictionary = R.new_ball(300.0, -250.0)
    for i in range(30):
        R.step(b, none, none, none)
    var want: Vector2 = R.ball_after(300.0, -250.0, 30)
    if not _check(absf(float(b["x"]) - want.x) < 0.001 and absf(float(b["y"]) - want.y) < 0.001, "free flight follows the parabola formula"):
        return
    var fast: Dictionary = R.new_ball(900.0, 0.0)
    if not _check(is_equal_approx(sqrt(float(fast["vx"]) * float(fast["vx"]) + float(fast["vy"]) * float(fast["vy"])), R.VMAX), "the slingshot has a top speed"):
        return
    var spot: Vector2 = R.ball_after(300.0, -250.0, 40)
    var gems: Array = [[spot.x, spot.y]]
    var alive: Array = [true]
    if not _check(R.fly(300.0, -250.0, gems, alive, none) == 1 and alive[0] == false, "a sprite pops the gem it flies through"):
        return
    var early: Vector2 = R.ball_after(300.0, -250.0, 20)
    var blocked_alive: Array = [true]
    var wall: Array = [[early.x - 10.0, early.y - 10.0, 20.0, 20.0]]
    if not _check(R.fly(300.0, -250.0, gems, blocked_alive, wall) == 0 and blocked_alive[0] == true, "a wall stops the sprite before it reaches the gem"):
        return
    var two: Array = [[spot.x, spot.y], [spot.x, spot.y - 200.0]]
    if not _check(R.replay(two, none, [[300.0, -250.0]]) == 0 and R.replay(two, none, [[300.0, -250.0], [0.0, -400.0]]) == 0 and R.replay(gems, none, [[300.0, -250.0]]) == 1, "replay reports the shot that pops the last gem (or 0)"):
        return
    for n in range(1, 51):
        var p: Dictionary = LevelData.get_level("sprites", n)["params"]
        if R.replay(p["gems"], p["walls"], p["solution"]) != int(p["par"]):
            _check(false, "level %d stored shots pop every gem at par" % n)
            return
    print("QA_PASS all 50 stored shot lists pop every gem at par")
    var lv1: Dictionary = LevelData.get_level("sprites", 1)
    var sol: Array = lv1["params"]["solution"]
    var par: int = int(lv1["params"]["par"])
    var g = await _ready_game(1)
    g.set_process(false)
    if not _check(g.par == par and g.moves == 0 and g.gems_left() == (lv1["params"]["gems"] as Array).size() and not g.in_flight() and g.walls.size() == 0, "level 1 starts with every gem and an empty slingshot"):
        return
    var drag: Dictionary = g.shot_from_drag(Vector2(300.0, 300.0), Vector2(250.0, 340.0))
    var huge: Dictionary = g.shot_from_drag(Vector2(300.0, 300.0), Vector2(-900.0, 900.0))
    if not _check(bool(drag["valid"]) and float(drag["vx"]) > 0.0 and float(drag["vy"]) < 0.0 and is_equal_approx(sqrt(float(huge["vx"]) * float(huge["vx"]) + float(huge["vy"]) * float(huge["vy"])), R.VMAX) and not bool(g.shot_from_drag(Vector2(300.0, 300.0), Vector2(302.0, 303.0))["valid"]), "dragging down-left flings up-right; a long drag is capped; a tiny drag is ignored"):
        return
    if not _check(g.shoot(float(sol[0][0]), float(sol[0][1])) == true and g.moves == 1 and g.in_flight() and g.shoot(10.0, -10.0) == false and g.moves == 1, "a shot counts, and you cannot fling while the sprite is flying"):
        return
    g.advance(3000)
    if not _check(not g.running and results.size() == 1 and str(results[0]["id"]) == "sprites" and bool(results[0]["extra"]["completed"]) and int(results[0]["extra"]["moves"]) == par and int(results[0]["score"]) == 500, "the stored shot pops every gem at par for 500 points"):
        return
    if not _check(_par_stars_ok("sprites", par), "stars: par = 3, a few extra shots = 2, many = 1"):
        return
    g.queue_free()
    var r = await _ready_game(1)
    r.set_process(false)
    for i in range(r.max_shots):
        r.shoot(10.0, 10.0)
        r.advance(3000)
    if not _check(not r.running and results.size() == 1 and not bool(results[0]["extra"]["completed"]) and r.moves == r.max_shots, "using every shot without popping the gems ends the level, unfinished"):
        return
    r.queue_free()
    var hard = await _ready_game(50)
    if not _check(hard.gems.size() >= 8 and hard.walls.size() >= 4 and hard.par == 3, "level 50 has many gems, several walls and a par of 3"):
        return
    hard.queue_free()
    if not _check(await _starts_on([1, 8, 16, 27, 38, 50]), "the game starts on levels 1, 8, 16, 27, 38 and 50"):
        return

# ------------------------------------------------------------------ Ricochet Rally
func _test_rally() -> void:
    var R = RallyRules
    var none: Array = []
    var a: Dictionary = R.new_ball(20.0, 300.0, -1.0, 0.0)
    for i in range(10):
        R.step(a, none, none, none, 5)
    if not _check(float(a["vx"]) > 0.0 and int(a["bounces"]) == 1 and float(a["x"]) >= R.BALL_R, "the bolt bounces off the edge of the board"):
        return
    var c: Dictionary = R.new_ball(100.0, 300.0, 1.0, 0.0)
    var wall: Array = [[140.0, 280.0, 20.0, 40.0]]
    var guard := 0
    while int(c["bounces"]) == 0 and guard < 200:
        R.step(c, wall, none, none, 5)
        guard += 1
    if not _check(float(c["vx"]) < 0.0 and float(c["x"]) < 140.0 and int(c["bounces"]) == 1, "the bolt bounces off a wall"):
        return
    var speed: float = sqrt(float(c["vx"]) * float(c["vx"]) + float(c["vy"]) * float(c["vy"]))
    var diag: Dictionary = R.new_ball(180.0, 300.0, 0.6, -0.8)
    for i in range(400):
        R.step(diag, none, none, none, 99)
    if not _check(is_equal_approx(speed, R.SPEED) and is_equal_approx(sqrt(float(diag["vx"]) * float(diag["vx"]) + float(diag["vy"]) * float(diag["vy"])), R.SPEED) and int(diag["bounces"]) >= 1, "bouncing never changes the bolt's speed"):
        return
    var gems: Array = [[200.0, 300.0]]
    var alive: Array = [true]
    if not _check(R.fly([100.0, 300.0], 1.0, 0.0, none, gems, alive, 5) == 1 and alive[0] == false, "the bolt collects a gem it passes through"):
        return
    var spent: Dictionary = R.new_ball(180.0, 300.0, 0.3, -1.0)
    guard = 0
    while bool(spent["alive"]) and guard < R.MAX_STEPS + 10:
        R.step(spent, none, none, none, 3)
        guard += 1
    if not _check(not bool(spent["alive"]) and int(spent["bounces"]) >= 4 and guard < R.MAX_STEPS, "the bolt is spent after its last bounce"):
        return
    var path: Array = R.trace([180.0, 480.0], 0.0, -1.0, none, 0, 4)
    var path3: Array = R.trace([180.0, 480.0], 0.3, -1.0, none, 3, 4)
    if not _check(path.size() > 5 and float((path[0] as Array)[0]) == 180.0 and path3.size() > path.size(), "the aiming path starts at the launcher and shows more bounces with more help"):
        return
    for n in range(1, 51):
        var p: Dictionary = LevelData.get_level("rally", n)["params"]
        if R.replay(p["start"], p["walls"], p["gems"], int(p["bounces"]), p["solution"]) != int(p["par"]):
            _check(false, "level %d stored shots collect every gem at par" % n)
            return
    print("QA_PASS all 50 stored shot lists collect every gem at par")
    var lv1: Dictionary = LevelData.get_level("rally", 1)
    var sol: Array = lv1["params"]["solution"]
    var par: int = int(lv1["params"]["par"])
    var g = await _ready_game(1)
    g.set_process(false)
    if not _check(g.par == par and g.moves == 0 and g.gems_left() == (lv1["params"]["gems"] as Array).size() and not g.in_flight() and g.assist == 3, "level 1 starts with every gem and plenty of aiming help"):
        return
    var drag: Dictionary = g.aim_from_drag(Vector2(300.0, 300.0), Vector2(300.0, 400.0))
    if not _check(bool(drag["valid"]) and float(drag["dy"]) < 0.0 and not bool(g.aim_from_drag(Vector2(300.0, 300.0), Vector2(302.0, 303.0))["valid"]), "dragging down fires up; a tiny drag is ignored"):
        return
    if not _check(g.shoot(float(sol[0][0]), float(sol[0][1])) == true and g.moves == 1 and g.in_flight() and g.shoot(0.0, -1.0) == false and g.moves == 1, "a shot counts, and you cannot fire while the bolt is flying"):
        return
    g.advance(4000)
    if not _check(not g.running and results.size() == 1 and str(results[0]["id"]) == "rally" and bool(results[0]["extra"]["completed"]) and int(results[0]["extra"]["moves"]) == par and int(results[0]["score"]) == 500, "the stored shot collects every gem at par for 500 points"):
        return
    if not _check(_par_stars_ok("rally", par), "stars: par = 3, a shot more = 2, many = 1"):
        return
    g.queue_free()
    var r = await _ready_game(1)
    r.set_process(false)
    var useless: Array = [0.0, -1.0]
    for deg in range(10, 171, 5):
        var test_alive: Array = []
        for q in r.gems:
            test_alive.append(true)
        var rad: float = deg_to_rad(float(deg))
        if R.fly(r.start_pos, cos(rad), -sin(rad), r.walls, r.gems, test_alive, r.bounce_limit) == 0:
            useless = [cos(rad), -sin(rad)]
            break
    for i in range(r.max_shots):
        r.shoot(float(useless[0]), float(useless[1]))
        r.advance(4000)
    if not _check(not r.running and results.size() == 1 and not bool(results[0]["extra"]["completed"]) and r.moves == r.max_shots, "using every shot without collecting the gems ends the level, unfinished"):
        return
    r.queue_free()
    var hard = await _ready_game(50)
    if not _check(hard.gems.size() >= 8 and hard.walls.size() >= 6 and hard.par == 3 and hard.assist == 0, "level 50 has many gems and walls, a par of 3 and no aiming help"):
        return
    hard.queue_free()
    if not _check(await _starts_on([1, 8, 16, 27, 38, 50]), "the game starts on levels 1, 8, 16, 27, 38 and 50"):
        return

# ------------------------------------------------------------------ Star Guard
func _guard_bot(g) -> void:
    var R = GuardRules
    var guard := 0
    while g.running and guard < 60000:
        guard += 1
        if float(g.st["cooldown"]) <= 0.0:
            var i: int = R.bot_pick(g.st)
            if i >= 0:
                var en: Dictionary = g.st["enemies"][i]
                g.tap_at(Vector2(float(en["x"]), float(en["y"])))
        g.step_fixed()

func _test_guard() -> void:
    var R = GuardRules
    var p: Dictionary = {"enemies": [{"t": 0.0, "x": 100.0, "speed": 100.0, "hp": 2, "v": 25, "f": 0}, {"t": 0.0, "x": 250.0, "speed": 100.0, "hp": 1, "v": 10, "f": 1}, {"t": 0.0, "x": 40.0, "speed": 100.0, "hp": 1, "v": 10, "f": 0}], "lives": 2, "cool": 0.2}
    var s: Dictionary = R.new_state(p)
    for i in range(10):
        R.step(s)
    var early: String = R.tap(s, 100.0, 0.0)
    for i in range(40):
        R.step(s)
    var tough: Dictionary = s["enemies"][0]
    var first: String = R.tap(s, float(tough["x"]), float(tough["y"]))
    var blocked: String = R.tap(s, float(tough["x"]), float(tough["y"]))
    if not _check(early == "miss" and first == "hit" and blocked == "" and int(tough["hp"]) == 1 and int(s["score"]) == 0, "a tap below the sky misses, a tough raider takes a hit, and you must wait between taps"):
        return
    for i in range(30):
        R.step(s)
    var second: String = R.tap(s, float(tough["x"]), float(tough["y"]))
    if not _check(second == "kill" and int(s["score"]) == 25 and int(s["kills"]) == 1 and not bool(tough["alive"]), "the second tap destroys it and scores its value"):
        return
    for i in range(30):
        R.step(s)
    var friend: Dictionary = s["enemies"][1]
    var oops: String = R.tap(s, float(friend["x"]), float(friend["y"]))
    if not _check(oops == "friend" and int(s["score"]) == 10 and not bool(friend["alive"]) and int(s["lives"]) == 2, "tapping a friendly pod costs points but not a life"):
        return
    var guard := 0
    while str(s["done"]) == "" and guard < 2000:
        R.step(s)
        guard += 1
    if not _check(str(s["done"]) == "cleared" and int(s["lives"]) == 1, "a raider that reaches the base costs a life, and the round ends when nothing is left"):
        return
    var doomed: Dictionary = R.new_state({"enemies": [{"t": 0.0, "x": 100.0, "speed": 160.0, "hp": 1, "v": 10, "f": 0}, {"t": 0.0, "x": 200.0, "speed": 160.0, "hp": 1, "v": 10, "f": 0}], "lives": 1, "cool": 0.2})
    guard = 0
    while str(doomed["done"]) == "" and guard < 2000:
        R.step(doomed)
        guard += 1
    if not _check(str(doomed["done"]) == "lost" and int(doomed["lives"]) == 0, "losing the last life ends the round"):
        return
    for n in range(1, 51):
        var lv: Dictionary = LevelData.get_level("guard", n)
        var raiders := 0
        for en in lv["params"]["enemies"]:
            if int(en["f"]) == 0:
                raiders += 1
        if raiders < 6:
            _check(false, "level %d has at least six raiders" % n)
            return
    print("QA_PASS every guard level has at least six raiders")
    var g = await _ready_game(1)
    g.set_process(false)
    var lv1: Dictionary = LevelData.get_level("guard", 1)
    if not _check(g.running and g.lives == int(lv1["params"]["lives"]) and g.raiders_left() == (lv1["params"]["enemies"] as Array).size() and g.score == 0, "level 1 starts with every raider and the base's lives"):
        return
    if not _check(g.tap_at(Vector2(10.0, 10.0)) == "miss" and g.tap_at(Vector2(10.0, 10.0)) == "", "a tap on empty sky is a miss and starts the cooldown"):
        return
    g.queue_free()
    var b1 = await _ready_game(1)
    b1.set_process(false)
    _guard_bot(b1)
    var three: int = int(LevelData.get_level("guard", 1)["stars"]["three_score"])
    if not _check(not b1.running and results.size() == 1 and str(results[0]["id"]) == "guard" and b1.score >= three and bool(results[0]["extra"]["completed"]), "a bot that zaps the lowest raider clears level 1 with three stars of score"):
        return
    if not _check(_score_stars_ok("guard"), "stars: goal = 2, the three-star score = 3, below the goal = 1"):
        return
    b1.queue_free()
    for lvl in [25, 50]:
        var bg = await _ready_game(lvl)
        bg.set_process(false)
        _guard_bot(bg)
        if not _check(not bg.running and bg.score >= bg.goal and bool(results[0]["extra"]["completed"]), "the bot also clears level %d (the goal is reachable)" % lvl):
            return
        bg.queue_free()
    var e = await _ready_game(1)
    e.set_process(false)
    e.st["lives"] = 1
    e.st["clock"] = 5.0
    var first_raider: Dictionary = e.st["enemies"][0]
    first_raider["t"] = 0.0
    first_raider["speed"] = 1000.0
    e.step_fixed()
    if not _check(not e.running and results.size() == 1 and not bool(results[0]["extra"]["completed"]), "losing the last life ends the round, unfinished"):
        return
    e.queue_free()
    var hard = await _ready_game(50)
    var tough_count := 0
    var friend_count := 0
    for en in hard.st["enemies"]:
        if int(en["hp"]) >= 2 and int(en["f"]) == 0:
            tough_count += 1
        if int(en["f"]) == 1:
            friend_count += 1
    if not _check(tough_count >= 3 and friend_count >= 2 and hard.lives == 3, "level 50 has tough raiders, friendly pods and three lives"):
        return
    hard.queue_free()
    if not _check(await _starts_on([1, 8, 16, 27, 38, 50]), "the game starts on levels 1, 8, 16, 27, 38 and 50"):
        return

# ------------------------------------------------------------------ Treasure Maze
func _play_path(g, path: String) -> void:
    for i in range(path.length()):
        g.step_dir(path.substr(i, 1))

func _test_maze() -> void:
    var R = MazeRules
    # A 4x4 field with only the outer wall, one treasure at (3, 0) and the exit at (3, 3).
    var open: Array = []
    for i in range(16):
        var m := 0
        if i % 4 == 0:
            m |= 8
        if i % 4 == 3:
            m |= 2
        if i < 4:
            m |= 1
        if i >= 12:
            m |= 4
        open.append(m)
    var p: Dictionary = {"cols": 4, "rows": 4, "walls": open, "start": [0, 0], "exit": [3, 3], "treasures": [[3, 0]]}
    if not _check(R.can_move(4, 4, open, 0, 0, 1, 0) and not R.can_move(4, 4, open, 0, 0, -1, 0) and not R.can_move(4, 4, open, 0, 0, 0, -1) and not R.can_move(4, 4, open, 3, 3, 1, 0), "steps stop at the outer wall"):
        return
    if not _check(R.replay(p, "RRRDDD") == 6 and R.replay(p, "DDDRRR") == 0 and R.replay(p, "RRRDDDL") == 6 and R.replay(p, "LRRRDDD") == 0, "a route only finishes after the treasure and at the exit"):
        return
    var walled: Array = open.duplicate()
    walled[0] = int(walled[0]) | 2
    walled[1] = int(walled[1]) | 8
    if not _check(not R.can_move(4, 4, walled, 0, 0, 1, 0) and not R.can_move(4, 4, walled, 1, 0, -1, 0) and R.replay({"cols": 4, "rows": 4, "walls": walled, "start": [0, 0], "exit": [3, 3], "treasures": [[3, 0]]}, "RRRDDD") == 0, "an inner wall blocks a step from both sides"):
        return
    for n in range(1, 51):
        var lp: Dictionary = LevelData.get_level("maze", n)["params"]
        if not _check(R.replay(lp, str(lp["solution"])) == int(lp["par"]), "level %d: the stored route finishes in par steps" % n):
            return
    print("QA_PASS every maze level's stored route finishes in exactly par steps")
    var g = await _ready_game(1)
    var par: int = int(LevelData.get_level("maze", 1)["params"]["par"])
    var sol: String = str(LevelData.get_level("maze", 1)["params"]["solution"])
    if not _check(g.running and g.moves == 0 and g.treasures_left() == (LevelData.get_level("maze", 1)["params"]["treasures"] as Array).size(), "level 1 starts at the start with every treasure on the board"):
        return
    g.px = 0
    g.py = 0
    if not _check(g.step_dir("U") == false and g.moves == 0, "walking into a wall is not a step"):
        return
    g.reset_board()
    var sx: int = g.px
    var sy: int = g.py
    g.step_dir(sol.substr(0, 1))
    if not _check(g.moves == 1 and g.undo_step() and g.moves == 0 and g.px == sx and g.py == sy, "UNDO takes the last step back"):
        return
    _play_path(g, sol)
    if not _check(not g.running and results.size() == 1 and str(results[0]["id"]) == "maze" and bool(results[0]["extra"]["completed"]) and int(results[0]["extra"]["moves"]) == par, "walking the stored route clears level 1 in par steps"):
        return
    if not _check(_par_stars_ok("maze", par), "stars: par = 3, two_moves = 2, more = 1"):
        return
    g.queue_free()
    for lvl in [25, 50]:
        var gl = await _ready_game(lvl)
        _play_path(gl, str(LevelData.get_level("maze", lvl)["params"]["solution"]))
        if not _check(not gl.running and results.size() == 1 and bool(results[0]["extra"]["completed"]), "the stored route clears level %d" % lvl):
            return
        gl.queue_free()
    # the exit does not end the level while a treasure is left
    var e = await _ready_game(10)
    var ep: Dictionary = LevelData.get_level("maze", 10)["params"]
    e.px = int(ep["exit"][0])
    e.py = int(ep["exit"][1])
    var any_move := ""
    for ch in ["U", "D", "L", "R"]:
        var dd: Vector2i = R.dir_of(ch)
        if R.can_move(e.cols, e.rows, e.walls, e.px, e.py, dd.x, dd.y):
            any_move = ch
            break
    e.step_dir(any_move)
    var back := {"U": "D", "D": "U", "L": "R", "R": "L"}
    e.step_dir(str(back[any_move]))
    if not _check(e.running and e.treasures_left() > 0 and results.is_empty(), "standing on the exit with treasure left does not finish the level"):
        return
    e.queue_free()
    if not _check(await _starts_on([1, 8, 16, 27, 38, 50]), "the game starts on levels 1, 8, 16, 27, 38 and 50"):
        return

# ------------------------------------------------------------------ Herd Home
func _test_herd() -> void:
    var R = HerdRules
    var sheep: Array = [7]
    var player: Array = [1, 1]
    # 4x4 field, cell = y * 4 + x. Sheep at (3, 1) = 7, wall at (0, 3) = 12
    if not _check(R.step(4, 4, [12], sheep, player, 1, 0) == 1 and player == [2, 1] and sheep == [7], "walking onto an empty square is a step"):
        return
    if not _check(R.step(4, 4, [12], sheep, player, 1, 0) == 0 and player == [2, 1] and sheep == [7], "a sheep against the edge cannot be pushed"):
        return
    sheep = [6]
    player = [0, 1]
    if not _check(R.step(4, 4, [12], sheep, player, 1, 0) == 1 and R.step(4, 4, [12], sheep, player, 1, 0) == 2 and sheep == [7] and player == [2, 1], "walking into a sheep pushes it one square"):
        return
    sheep = [5, 6]
    player = [0, 1]
    if not _check(R.step(4, 4, [], sheep, player, 1, 0) == 0 and sheep == [5, 6] and player == [0, 1], "a sheep cannot be pushed into another sheep"):
        return
    sheep = [5]
    player = [0, 1]
    if not _check(R.step(4, 4, [6], sheep, player, 1, 0) == 0 and sheep == [5], "a sheep cannot be pushed into a wall"):
        return
    if not _check(R.is_won([2, 3], [3, 2]) and not R.is_won([2, 4], [3, 2]), "won means every sheep is on a pen"):
        return
    for n in range(1, 51):
        var lp: Dictionary = LevelData.get_level("herd", n)["params"]
        if not _check(R.replay(lp, str(lp["solution"])) == int(lp["par"]), "level %d: the stored route herds every sheep in par steps" % n):
            return
    print("QA_PASS every herd level's stored route finishes in exactly par steps")
    var g = await _ready_game(1)
    var par: int = int(LevelData.get_level("herd", 1)["params"]["par"])
    var sol: String = str(LevelData.get_level("herd", 1)["params"]["solution"])
    if not _check(g.running and g.moves == 0 and g.sheep_home() < g.sheep.size(), "level 1 starts with the sheep out in the field"):
        return
    g.step_dir(sol.substr(0, 1))
    if not _check(g.moves == 1 and g.undo_step() and g.moves == 0, "UNDO takes the last step back"):
        return
    _play_path(g, sol)
    if not _check(not g.running and results.size() == 1 and str(results[0]["id"]) == "herd" and bool(results[0]["extra"]["completed"]) and int(results[0]["extra"]["moves"]) == par, "the stored route clears level 1 in par steps"):
        return
    if not _check(_par_stars_ok("herd", par), "stars: par = 3, two_moves = 2, more = 1"):
        return
    g.queue_free()
    for lvl in [25, 50]:
        var gl = await _ready_game(lvl)
        _play_path(gl, str(LevelData.get_level("herd", lvl)["params"]["solution"]))
        if not _check(not gl.running and results.size() == 1 and bool(results[0]["extra"]["completed"]), "the stored route clears level %d" % lvl):
            return
        gl.queue_free()
    if not _check(await _starts_on([1, 8, 16, 27, 38, 50]), "the game starts on levels 1, 8, 16, 27, 38 and 50"):
        return

# ------------------------------------------------------------------ Lane Defender
func _lane_bot(g) -> void:
    var R = LaneRules
    var guard := 0
    while g.running and guard < 200000:
        guard += 1
        var c: Array = R.bot_choice(g.st)
        if not c.is_empty():
            g.tap_at(Vector2(float(R.SLOTS[int(c[1])]), R.lane_y(int(c[0]))))
        g.step_fixed()

func _test_lane() -> void:
    var R = LaneRules
    var one: Array = [{"t": 0.0, "lane": 0, "speed": 40.0, "hp": 1, "v": 10}, {"t": 30.0, "lane": 1, "speed": 40.0, "hp": 1, "v": 10}]
    var s: Dictionary = R.new_state({"lanes": 3, "enemies": one, "energy": 60.0, "rate": 10.0, "cost": 50.0, "lives": 2})
    if not _check(R.place(s, 0, 0) and is_equal_approx(float(s["energy"]), 10.0) and not R.place(s, 0, 0) and not R.place(s, 1, 1) and not R.place(s, 5, 0), "a turret costs energy; a taken slot, too little energy or a missing lane is refused"):
        return
    var guard := 0
    while int(s["score"]) == 0 and guard < 4000:
        R.step(s)
        guard += 1
    if not _check(int(s["score"]) == 10 and guard < 4000, "a turret shoots the raider in its lane"):
        return
    var bare: Dictionary = R.new_state({"lanes": 3, "enemies": one, "energy": 0.0, "rate": 0.0, "cost": 50.0, "lives": 2})
    guard = 0
    while int(bare["lives"]) == 2 and guard < 4000:
        R.step(bare)
        guard += 1
    if not _check(int(bare["lives"]) == 1 and guard < 4000, "a raider that reaches the base costs a life"):
        return
    guard = 0
    while str(bare["done"]) == "" and guard < 8000:
        R.step(bare)
        guard += 1
    if not _check(str(bare["done"]) == "lost", "losing the last life ends the round"):
        return
    var tough: Dictionary = R.new_state({"lanes": 3, "enemies": [{"t": 0.0, "lane": 2, "speed": 20.0, "hp": 9, "v": 60}, {"t": 0.0, "lane": 2, "speed": 20.0, "hp": 9, "v": 60}], "energy": 150.0, "rate": 0.0, "cost": 50.0, "lives": 3})
    R.place(tough, 2, 2)
    guard = 0
    while (tough["turrets"] as Array).size() > 0 and guard < 6000:
        R.step(tough)
        guard += 1
    if not _check((tough["turrets"] as Array).size() == 0 and guard < 6000, "a raider that reaches a turret destroys it"):
        return
    for n in range(1, 51):
        var lv: Dictionary = LevelData.get_level("lane", n)
        var lanes: int = int(lv["params"]["lanes"])
        var ok := true
        for en in lv["params"]["enemies"]:
            ok = ok and int(en["lane"]) < lanes
        if not _check(ok and (lv["params"]["enemies"] as Array).size() >= 10, "level %d has raiders only in its lanes" % n):
            return
    print("QA_PASS every lane level keeps raiders inside its lanes")
    var g = await _ready_game(1)
    g.set_process(false)
    var lv1: Dictionary = LevelData.get_level("lane", 1)
    if not _check(g.running and g.lives == int(lv1["params"]["lives"]) and g.score == 0, "level 1 starts with the base's lives and no score"):
        return
    if not _check(g.tap_at(Vector2(60.0, R.lane_y(0))) and not g.tap_at(Vector2(60.0, R.lane_y(0))) and not g.tap_at(Vector2(60.0, 10.0)), "a tap on a slot builds a turret; the same slot, or off the lanes, does not"):
        return
    g.queue_free()
    var b1 = await _ready_game(1)
    b1.set_process(false)
    _lane_bot(b1)
    var three: int = int(LevelData.get_level("lane", 1)["stars"]["three_score"])
    if not _check(not b1.running and results.size() == 1 and str(results[0]["id"]) == "lane" and b1.score >= three and bool(results[0]["extra"]["completed"]), "a bot that defends the busiest lane clears level 1 with three stars of score"):
        return
    if not _check(_score_stars_ok("lane"), "stars: goal = 2, the three-star score = 3, below the goal = 1"):
        return
    b1.queue_free()
    for lvl in [25, 50]:
        var bg = await _ready_game(lvl)
        bg.set_process(false)
        _lane_bot(bg)
        if not _check(not bg.running and bg.score >= bg.goal and bool(results[0]["extra"]["completed"]), "the bot also clears level %d (the goal is reachable)" % lvl):
            return
        bg.queue_free()
    if not _check(await _starts_on([1, 8, 16, 27, 38, 50]), "the game starts on levels 1, 8, 16, 27, 38 and 50"):
        return

# ------------------------------------------------------------------ Bumper Bounce
func _test_bumper() -> void:
    var R = BumperRules
    var empty: Dictionary = R.new_ball(0.0, -500.0)
    var guard := 0
    while bool(empty["alive"]) and guard < R.MAX_STEPS + 10:
        R.step(empty, [])
        guard += 1
    if not _check(not bool(empty["alive"]) and guard < R.MAX_STEPS and float(empty["y"]) > R.H, "with nothing to hit, a ball falls back out of the bottom"):
        return
    var fast: Dictionary = R.new_ball(900.0, -900.0)
    if not _check(sqrt(float(fast["vx"]) * float(fast["vx"]) + float(fast["vy"]) * float(fast["vy"])) <= R.VMAX + 0.001, "a launch is limited to the top speed"):
        return
    var bm: Array = [[180.0, 300.0, 20.0, 10]]
    var pts: int = R.fly(0.0, -500.0, bm)
    if not _check(pts >= 10 and pts % 10 == 0, "a ball launched straight at a bumper scores its value"):
        return
    if not _check(R.fly(0.0, -500.0, [[60.0, 300.0, 20.0, 10]]) == 0, "a ball that misses every bumper scores nothing"):
        return
    var wall: Dictionary = R.new_ball(-400.0, -300.0)
    var hit_wall := false
    guard = 0
    while bool(wall["alive"]) and guard < 600:
        R.step(wall, [])
        guard += 1
        if float(wall["vx"]) > 0.0:
            hit_wall = true
            break
    if not _check(hit_wall, "a ball bounces off the side wall"):
        return
    for n in range(1, 51):
        var lp: Dictionary = LevelData.get_level("bumper", n)["params"]
        if not _check(R.plan_total(lp["bumpers"], lp["plan"]) == int(lp["best"]), "level %d: the planned launches score the stored best" % n):
            return
    print("QA_PASS every bumper level's planned launches score the stored best")
    var g = await _ready_game(1)
    g.set_process(false)
    var lv1: Dictionary = LevelData.get_level("bumper", 1)
    if not _check(g.running and g.balls_left == int(lv1["params"]["balls"]) and g.score == 0, "level 1 starts with every ball and no score"):
        return
    if not _check(not g.launch(100.0, 50.0) and g.balls_left == int(lv1["params"]["balls"]), "a launch that points downwards is refused"):
        return
    var plan: Array = lv1["params"]["plan"]
    if not _check(g.launch(float(plan[0][0]), float(plan[0][1])) and not g.launch(float(plan[1][0]), float(plan[1][1])), "one ball flies at a time"):
        return
    g.queue_free()
    for lvl in [1, 25, 50]:
        var gp = await _ready_game(lvl)
        gp.set_process(false)
        var lp: Dictionary = LevelData.get_level("bumper", lvl)
        for l in lp["params"]["plan"]:
            gp.launch(float(l[0]), float(l[1]))
            gp.advance(R.MAX_STEPS + 10)
        if not _check(not gp.running and results.size() == 1 and str(results[0]["id"]) == "bumper" and gp.score == int(lp["params"]["best"]) and gp.score >= int(lp["stars"]["three_score"]) and bool(results[0]["extra"]["completed"]), "the planned launches clear level %d with three stars of score" % lvl):
            return
        if lvl == 1 and not _check(_score_stars_ok("bumper"), "stars: goal = 2, the three-star score = 3, below the goal = 1"):
            return
        gp.queue_free()
    if not _check(await _starts_on([1, 8, 16, 27, 38, 50]), "the game starts on levels 1, 8, 16, 27, 38 and 50"):
        return

# ------------------------------------------------------------------ Claw Grab
func _claw_play(g, plan: Array) -> void:
    var R = ClawRules
    for d in plan:
        for i in range(int(d)):
            g.step_fixed()
        g.tap_drop()
        for i in range(R.CYCLE):
            g.step_fixed()

func _test_claw() -> void:
    var R = ClawRules
    if not _check(is_equal_approx(R.tri(0.0), 20.0) and is_equal_approx(R.tri(100.0), 120.0) and is_equal_approx(R.tri(320.0), 340.0) and is_equal_approx(R.tri(420.0), 240.0) and is_equal_approx(R.tri(640.0), 20.0), "positions bounce back and forth along the rail"):
        return
    var p: Dictionary = {"prizes": [{"x": 100.0, "speed": 0.0, "v": 10}, {"x": 108.0, "speed": 0.0, "v": 30}, {"x": 300.0, "speed": 0.0, "v": 20}], "claw_speed": 60.0, "gw": 12.0, "drops": 2}
    var s: Dictionary = R.new_state(p)
    # the claw starts at x = 20 and moves 60 per second: it is over x = 100 after 80/60 s = 160 steps
    for i in range(160):
        R.step(s)
    if not _check(R.drop(s) and not R.drop(s) and int(s["drops_left"]) == 1, "a drop is refused while the claw is busy"):
        return
    var guard := 0
    while int(s["drop_k"]) >= 0 and guard < 1000:
        R.step(s)
        guard += 1
    if not _check(str(s["last"]) == "grab" and int(s["score"]) == 10, "the claw grabs a prize under it"):
        return
    var miss: Dictionary = R.new_state(p)
    R.drop(miss)
    guard = 0
    while int(miss["drop_k"]) >= 0 and guard < 1000:
        R.step(miss)
        guard += 1
    if not _check(str(miss["last"]) == "miss" and int(miss["score"]) == 0 and int(miss["drops_left"]) == 1, "a drop over nothing grabs nothing"):
        return
    var rest: Dictionary = R.new_state({"prizes": [{"x": 20.0, "speed": 0.0, "v": 10}], "claw_speed": 60.0, "gw": 12.0, "drops": 1})
    R.drop(rest)
    guard = 0
    while str(rest["done"]) == "" and guard < 1000:
        R.step(rest)
        guard += 1
    if not _check(str(rest["done"]) == "finished" and int(rest["score"]) == 10, "the round ends when the last drop is done"):
        return
    for n in range(1, 51):
        var lp: Dictionary = LevelData.get_level("claw", n)["params"]
        if not _check(R.run_plan(lp, lp["plan"]) == int(lp["best"]), "level %d: the planned drops score the stored best" % n):
            return
    print("QA_PASS every claw level's planned drops score the stored best")
    for lvl in [1, 25, 50]:
        var g = await _ready_game(lvl)
        g.set_process(false)
        var lv: Dictionary = LevelData.get_level("claw", lvl)
        if lvl == 1 and not _check(g.running and g.drops_left == int(lv["params"]["drops"]) and g.score == 0, "level 1 starts with every drop and no score"):
            return
        _claw_play(g, lv["params"]["plan"])
        if not _check(not g.running and results.size() == 1 and str(results[0]["id"]) == "claw" and g.score == int(lv["params"]["best"]) and g.score >= int(lv["stars"]["three_score"]) and bool(results[0]["extra"]["completed"]), "the planned drops clear level %d with three stars of score" % lvl):
            return
        if lvl == 1 and not _check(_score_stars_ok("claw"), "stars: goal = 2, the three-star score = 3, below the goal = 1"):
            return
        g.queue_free()
    if not _check(await _starts_on([1, 8, 16, 27, 38, 50]), "the game starts on levels 1, 8, 16, 27, 38 and 50"):
        return

# ------------------------------------------------------------------ Pair Pyramid
func _test_pyramid() -> void:
    var R = PyramidRules
    if not _check(R.card_count(4) == 10 and R.row_of(0) == 0 and R.row_of(2) == 1 and R.row_of(3) == 2 and R.col_of(4) == 1 and R.index_of(2, 2) == 5, "the pyramid layout numbers cards row by row"):
        return
    # 3 rows: card 0 on top, 1-2 in the middle, 3-5 on the bottom
    var cards: Array = [13, 6, 4, 7, 9, 1]
    var removed: Array = [false, false, false, false, false, false]
    if not _check(R.is_free(3, removed, 3) and R.is_free(3, removed, 5) and not R.is_free(3, removed, 1) and not R.is_free(3, removed, 0), "only the bottom row is free at the start"):
        return
    if not _check(not R.take(3, cards, removed, 1, 3) and R.take(3, cards, removed, 3, 5) == false, "a covered card, or two cards that do not add up to 13, are refused"):
        return
    if not _check(R.take(3, cards, removed, 3, 4) == false and R.take(3, cards, removed, 4, 3) == false, "9 + 7 is not 13"):
        return
    cards = [13, 6, 4, 7, 6, 9]
    removed = [false, false, false, false, false, false]
    if not _check(R.take(3, cards, removed, 3, 4) and bool(removed[3]) and bool(removed[4]) and R.is_free(3, removed, 1), "7 + 6 removes both and frees the card above"):
        return
    if not _check(not R.has_move(3, cards, removed) and R.has_move(3, [13, 6, 4, 7, 6, 9], [false, false, false, false, false, false]), "has_move sees whether a legal removal is left"):
        return
    for n in range(1, 51):
        var lp: Dictionary = LevelData.get_level("pyramid", n)["params"]
        if not _check(R.replay(lp) == int(lp["par"]), "level %d: the stored removals clear the pyramid in par removals" % n):
            return
    print("QA_PASS every pyramid level's stored removals clear it in exactly par removals")
    var g = await _ready_game(1)
    var par: int = int(LevelData.get_level("pyramid", 1)["params"]["par"])
    if not _check(g.running and g.moves == 0 and g.cards_left() == g.cards.size(), "level 1 starts with every card in place"):
        return
    _pyramid_play(g, LevelData.get_level("pyramid", 1)["params"]["solution"])
    if not _check(not g.running and results.size() == 1 and str(results[0]["id"]) == "pyramid" and bool(results[0]["extra"]["completed"]) and int(results[0]["extra"]["moves"]) == par, "the stored removals clear level 1 in par moves"):
        return
    if not _check(_par_stars_ok("pyramid", par), "stars: par = 3, two_moves = 2, more = 1"):
        return
    g.queue_free()
    var u = await _ready_game(1)
    var sol: Array = LevelData.get_level("pyramid", 1)["params"]["solution"]
    _pyramid_play(u, [sol[0]])
    if not _check(u.undo_step() and u.cards_left() == u.cards.size() and u.moves == 2 and u.undos == 1, "UNDO puts the cards back and costs a move"):
        return
    u.queue_free()
    for lvl in [25, 50]:
        var gl = await _ready_game(lvl)
        _pyramid_play(gl, LevelData.get_level("pyramid", lvl)["params"]["solution"])
        if not _check(not gl.running and results.size() == 1 and bool(results[0]["extra"]["completed"]), "the stored removals clear level %d" % lvl):
            return
        gl.queue_free()
    if not _check(await _starts_on([1, 8, 16, 27, 38, 50]), "the game starts on levels 1, 8, 16, 27, 38 and 50"):
        return

func _pyramid_play(g, steps: Array) -> void:
    for st in steps:
        g.tap_card(int(st[0]))
        if (st as Array).size() > 1:
            g.tap_card(int(st[1]))

# ------------------------------------------------------------------ Color Blend
func _test_blend() -> void:
    var R = BlendRules
    var row: Array = [1, 2, 4, 4]
    if not _check(R.blend(row, 0) and row == [3, 4, 4] and R.blend(row, 1) and row == [3, 4] and not R.blend(row, 1) and not R.blend(row, -1), "blending mixes the paints of two neighbours (red + yellow = 3)"):
        return
    var row2: Array = [1, 4, 2]
    R.blend(row2, 0)
    R.blend(row2, 0)
    if not _check(row2 == [7] and R.matches([7], [7]) and not R.matches([7], [3]) and not R.matches([1, 2], [1]), "blends keep every paint, and rows match only when equal"):
        return
    for n in range(1, 51):
        var lp: Dictionary = LevelData.get_level("blend", n)["params"]
        if not _check(R.replay(lp) == int(lp["par"]), "level %d: the stored blends reach the target in par blends" % n):
            return
    print("QA_PASS every blend level's stored blends reach the target in exactly par blends")
    var g = await _ready_game(1)
    var par: int = int(LevelData.get_level("blend", 1)["params"]["par"])
    _blend_play(g, LevelData.get_level("blend", 1)["params"]["solution"])
    if not _check(not g.running and results.size() == 1 and str(results[0]["id"]) == "blend" and bool(results[0]["extra"]["completed"]) and int(results[0]["extra"]["moves"]) == par, "the stored blends clear level 1 in par moves"):
        return
    if not _check(_par_stars_ok("blend", par), "stars: par = 3, two_moves = 2, more = 1"):
        return
    g.queue_free()
    var u = await _ready_game(1)
    var first: int = int(LevelData.get_level("blend", 1)["params"]["solution"][0])
    u.tap_swatch(first)
    u.tap_swatch(first + 1)
    if not _check(u.row.size() == u.start_row.size() - 1 and u.undo_step() and u.row.size() == u.start_row.size() and u.moves == 2, "UNDO restores the row and costs a move"):
        return
    if not _check(u.tap_swatch(0) == false and u.tap_swatch(2) == false and u.selected == 2, "tapping two swatches that are not neighbours blends nothing"):
        return
    u.queue_free()
    for lvl in [25, 50]:
        var gl = await _ready_game(lvl)
        _blend_play(gl, LevelData.get_level("blend", lvl)["params"]["solution"])
        if not _check(not gl.running and results.size() == 1 and bool(results[0]["extra"]["completed"]), "the stored blends clear level %d" % lvl):
            return
        gl.queue_free()
    if not _check(await _starts_on([1, 8, 16, 27, 38, 50]), "the game starts on levels 1, 8, 16, 27, 38 and 50"):
        return

func _blend_play(g, sol: Array) -> void:
    for i in sol:
        g.tap_swatch(int(i))
        g.tap_swatch(int(i) + 1)

# ------------------------------------------------------------------ Number Bridges
func _test_bridges() -> void:
    var R = BridgesRules
    # three islands in a row on y = 0 (x = 0, 2, 4) and one at (2, 3)
    var isl: Array = [[0, 0, 1], [2, 0, 3], [4, 0, 1], [2, 3, 1]]
    if not _check(R.link_ok(isl, 0, 1) and R.link_ok(isl, 1, 3) and not R.link_ok(isl, 0, 2) and not R.link_ok(isl, 0, 3) and not R.link_ok(isl, 1, 1), "islands join only in a straight line with nothing between"):
        return
    var br: Dictionary = {}
    if not _check(R.cycle(isl, br, 0, 1) == 1 and R.cycle(isl, br, 1, 0) == 2 and R.cycle(isl, br, 0, 1) == 0 and br.is_empty(), "tapping a pair builds one bridge, two, then removes them"):
        return
    if not _check(R.cycle(isl, br, 0, 2) == -1, "a pair with an island between cannot be joined"):
        return
    var cross: Array = [[0, 2, 1], [4, 2, 1], [2, 0, 1], [2, 4, 1]]
    var b2: Dictionary = {}
    R.cycle(cross, b2, 0, 1)
    if not _check(R.crosses(cross, b2, 2, 3) and R.cycle(cross, b2, 2, 3) == -1 and not R.crosses(cross, {}, 2, 3), "bridges cannot cross"):
        return
    var done_i: Array = [[0, 0, 1], [3, 0, 1]]
    var b3: Dictionary = {}
    R.cycle(done_i, b3, 0, 1)
    if not _check(R.is_solved(done_i, b3) and R.degree(b3, 0) == 1 and R.connected(done_i, b3) and not R.is_solved(done_i, {}), "an island pair with the right bridge is solved"):
        return
    for n in range(1, 51):
        var lp: Dictionary = LevelData.get_level("bridges", n)["params"]
        if not _check(R.replay(lp) == int(lp["par"]), "level %d: the stored bridges solve it with par bridges" % n):
            return
    print("QA_PASS every bridges level's stored bridges solve it with exactly par bridges")
    var g = await _ready_game(1)
    var par: int = int(LevelData.get_level("bridges", 1)["params"]["par"])
    _bridges_play(g, LevelData.get_level("bridges", 1)["params"]["solution"])
    if not _check(not g.running and results.size() == 1 and str(results[0]["id"]) == "bridges" and bool(results[0]["extra"]["completed"]) and int(results[0]["extra"]["moves"]) == par, "the stored bridges clear level 1 in par taps"):
        return
    if not _check(_par_stars_ok("bridges", par), "stars: par = 3, two_moves = 2, more = 1"):
        return
    g.queue_free()
    for lvl in [25, 50]:
        var gl = await _ready_game(lvl)
        _bridges_play(gl, LevelData.get_level("bridges", lvl)["params"]["solution"])
        if not _check(not gl.running and results.size() == 1 and bool(results[0]["extra"]["completed"]), "the stored bridges clear level %d" % lvl):
            return
        gl.queue_free()
    if not _check(await _starts_on([1, 8, 16, 27, 38, 50]), "the game starts on levels 1, 8, 16, 27, 38 and 50"):
        return

func _bridges_play(g, sol: Array) -> void:
    for e in sol:
        for k in range(int(e[2])):
            g.tap_island(int(e[0]))
            g.tap_island(int(e[1]))

# ------------------------------------------------------------------ Dice Quest
func _test_dice() -> void:
    var R = DiceRules
    var d0: Array = R.start_die()
    if not _check(R.rolled(d0, 1, 0) == [4, 2, 1] and R.rolled(d0, -1, 0) == [3, 2, 6] and R.rolled(d0, 0, -1) == [5, 1, 3] and R.rolled(d0, 0, 1) == [2, 6, 3], "rolling east, west, north and south turns the die over the right edge"):
        return
    var back: Array = R.rolled(R.rolled(d0, 1, 0), -1, 0)
    if not _check(back == d0 and R.rolled(R.rolled(R.rolled(R.rolled(d0, 1, 0), 1, 0), 1, 0), 1, 0) == d0, "rolling back undoes a roll, and four rolls the same way come full circle"):
        return
    if not _check(R.try_roll(4, 4, [], [], 0, 0, d0, "L").is_empty() and R.try_roll(4, 4, [1], [], 0, 0, d0, "R").is_empty() and not R.try_roll(4, 4, [], [], 0, 0, d0, "R").is_empty(), "the edge and walls block a roll"):
        return
    if not _check(R.try_roll(4, 4, [], [[1, 4]], 0, 0, d0, "R").size() == 5 and R.try_roll(4, 4, [], [[1, 5]], 0, 0, d0, "R").is_empty(), "a numbered square needs that number on top after the roll"):
        return
    for n in range(1, 51):
        var lp: Dictionary = LevelData.get_level("dice", n)["params"]
        if not _check(R.replay(lp) == int(lp["par"]), "level %d: the stored route reaches the exit in par rolls" % n):
            return
    print("QA_PASS every dice level's stored route reaches the exit in exactly par rolls")
    var g = await _ready_game(1)
    var par: int = int(LevelData.get_level("dice", 1)["params"]["par"])
    var sol: String = str(LevelData.get_level("dice", 1)["params"]["solution"])
    g.roll(sol.substr(0, 1))
    if not _check(g.moves == 1 and g.undo_step() and g.moves == 0 and g.die == R.start_die(), "UNDO takes the last roll back"):
        return
    _roll_path(g, sol)
    if not _check(not g.running and results.size() == 1 and str(results[0]["id"]) == "dice" and bool(results[0]["extra"]["completed"]) and int(results[0]["extra"]["moves"]) == par, "the stored route clears level 1 in par rolls"):
        return
    if not _check(_par_stars_ok("dice", par), "stars: par = 3, two_moves = 2, more = 1"):
        return
    g.queue_free()
    for lvl in [25, 50]:
        var gl = await _ready_game(lvl)
        _roll_path(gl, str(LevelData.get_level("dice", lvl)["params"]["solution"]))
        if not _check(not gl.running and results.size() == 1 and bool(results[0]["extra"]["completed"]), "the stored route clears level %d" % lvl):
            return
        gl.queue_free()
    if not _check(await _starts_on([1, 8, 16, 27, 38, 50]), "the game starts on levels 1, 8, 16, 27, 38 and 50"):
        return

func _roll_path(g, path: String) -> void:
    for i in range(path.length()):
        g.roll(path.substr(i, 1))
