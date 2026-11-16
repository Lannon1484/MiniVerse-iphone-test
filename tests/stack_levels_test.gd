extends SceneTree
# Phase 26 (balance redesign): Perfect Stack - level data, balance rules, the real game, camera scroll.
const LevelData = preload("res://scripts/level_data.gd")
const Difficulty = preload("res://scripts/difficulty.gd")
const Stack = preload("res://scripts/perfect_stack.gd")
const Rules = preload("res://scripts/stack_rules.gd")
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

func _ready_game(level: int):
    Difficulty.set_retry_level("stack", level)
    var holder := Control.new()
    holder.size = Vector2(540, 820)
    root.add_child(holder)
    var game = Stack.new()
    holder.add_child(game)
    # The real host gives the game the full width; without this the playfield would only be 280 px wide.
    game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    game.finished.connect(_on_finished)
    game.topple_delay = 0.0
    game.start_game()
    for i in range(6):
        await process_frame
    game.set_process(false)
    return game

func _set_block(g, w: float, h: float, heavy: bool) -> void:
    g.current = {"w": w, "h": h, "heavy": heavy, "m": Rules.block_mass(w, h, heavy)}

func _table() -> Array:
    return [Rules.make_table(540.0, 200.0)]      # table spans x 170..370

func _put(t: Array, x: float, w: float, h: float, heavy: bool) -> int:
    return Rules.place(t, x, w, h, Rules.block_mass(w, h, heavy), heavy)

func _run() -> void:
    # ---------- level data ----------
    var problems: Array[String] = LevelData.validate("stack")
    for problem in problems:
        print("QA_DETAIL " + problem)
    if not _check(problems.is_empty(), "stack level data passes validation (50 levels)"):
        return
    if not _check(LevelData.max_level("stack") == 50, "Perfect Stack allows 50 levels"):
        return
    var probe = Probe.new()
    var goals_ok := true
    var previous := 0
    for lv in range(1, 51):
        var goal: int = LevelData.goal_score("stack", lv)
        goals_ok = goals_ok and goal >= previous and probe._level_goal("stack", lv) == goal
        previous = goal
    probe.free()
    if not _check(goals_ok, "goals never fall and the shared results logic uses them"):
        return
    var easy_ok := true
    for lv in range(1, 11):
        easy_ok = easy_ok and float(LevelData.get_level("stack", lv)["params"]["heavy_chance"]) == 0.0
    easy_ok = easy_ok and float(LevelData.get_level("stack", 50)["params"]["heavy_chance"]) > 0.2
    if not _check(easy_ok, "heavy blocks stay out of levels 1-10 and are common on level 50"):
        return
    var stars_ok := true
    for lv in range(1, 51):
        var goal2: int = LevelData.goal_score("stack", lv)
        var three: int = int(LevelData.get_level("stack", lv)["stars"]["three_score"])
        stars_ok = stars_ok and LevelData.stars_from_result("stack", lv, {"score": three}) == 3
        stars_ok = stars_ok and LevelData.stars_from_result("stack", lv, {"score": goal2}) == 2
        stars_ok = stars_ok and LevelData.stars_from_result("stack", lv, {"score": goal2 - 1}) == 1
    if not _check(stars_ok, "stars: goal = 2 stars, the 3-star line is above it"):
        return

    # ---------- balance rules (pure) ----------
    var t: Array = _table()
    var i1: int = _put(t, 220.0, 100.0, 30.0, false)
    if not _check(i1 == 1 and is_equal_approx(float(t[1]["y"]), 24.0) and int(t[1]["parent"]) == 0, "a block lands on the table and rests on its top"):
        return
    if not _check(Rules.first_unstable(t, 0.0) == -1 and Rules.tower_margin(t, 0.0) > 40.0, "a centred block is stable with a wide margin"):
        return
    t = _table()
    if not _check(_put(t, 0.0, 100.0, 30.0, false) == -1 and t.size() == 1, "a block that misses the whole tower is rejected and the tower is unchanged"):
        return
    t = _table()
    _put(t, 330.0, 100.0, 30.0, false)          # support 330..370, centre of mass 380: 10 px past the edge
    if not _check(Rules.first_unstable(t, 4.0) == 1 and Rules.first_unstable(t, 12.0) == -1, "overhang: falls with 4 px of grip, holds with 12 px"):
        return
    t = _table()
    _put(t, 220.0, 100.0, 30.0, false)          # B1 centred on the table, x 220..320
    var heavy_idx: int = _put(t, 290.0, 100.0, 30.0, true)   # heavy B2 mostly beyond B1: COM 340, edge 320
    if not _check(heavy_idx == 2 and Rules.first_unstable(t, 5.0) == 2 and Rules.falling_set(t, 2) == [2], "a heavy block hanging past its support makes that block fall"):
        return
    t = _table()
    _put(t, 320.0, 60.0, 30.0, false)           # B1 near the table edge, COM 350 (table ends at 370)
    _put(t, 330.0, 100.0, 30.0, true)           # heavy B2: its own COM 380 is on B1's edge, but it loads B1 past the table edge
    if not _check(Rules.first_unstable(t, 0.0) == 1 and Rules.falling_set(t, 1) == [1, 2], "the load above makes a LOWER block fall, and everything above goes with it"):
        return
    t = _table()
    _put(t, 200.0, 60.0, 60.0, false)           # tall block, top at 84
    var bridge: int = _put(t, 150.0, 120.0, 30.0, false)   # spans the table (170..) and the tall block (200..260)
    if not _check(bridge == 2 and int(t[2]["parent"]) == 1 and is_equal_approx(float(t[2]["y"]), 84.0), "a block lands on the HIGHEST block it overlaps"):
        return
    t = _table()
    _put(t, 220.0, 100.0, 30.0, false)
    var m_light: float = Rules.tower_margin(t, 0.0)
    _put(t, 220.0, 100.0, 30.0, false)
    if not _check(Rules.block_mass(100.0, 30.0, true) == 2.0 * Rules.block_mass(100.0, 30.0, false) and Rules.tower_margin(t, 0.0) > 0.0 and m_light > 0.0, "a heavy block weighs twice as much as a normal one of the same size"):
        return

    # ---------- the real game, level 1 ----------
    var g = await _ready_game(1)
    var cfg: Dictionary = LevelData.get_level("stack", 1)["params"]
    if not _check(g.area.size.x > 0.0 and g.tower.size() == 1 and g.target_height == LevelData.goal_score("stack", 1) and is_equal_approx(g.grip, float(cfg["grip"])), "level 1 loads: table, goal and grip from the level file"):
        return
    if not _check(not g.current.is_empty() and not g.next_block.is_empty() and float(g.current["w"]) >= float(cfg["min_w"]) and float(g.current["w"]) <= float(cfg["max_w"]), "the current and next blocks exist and respect the level's width range"):
        return
    var seen_heavy := false
    var widths_ok := true
    for k in range(200):
        var blk: Dictionary = g._draw_block()
        seen_heavy = seen_heavy or bool(blk["heavy"])
        widths_ok = widths_ok and float(blk["w"]) >= float(cfg["min_w"]) and float(blk["w"]) <= float(cfg["max_w"]) and float(blk["h"]) >= 24.0 and float(blk["h"]) <= float(cfg["max_h"])
    if not _check(widths_ok and not seen_heavy, "200 drawn blocks stay inside the size ranges and level 1 has no heavy blocks"):
        return
    _set_block(g, 100.0, 30.0, false)
    g.block_x = 0.0
    g._drop()
    var base: Dictionary = g.tower[0]
    var first: Dictionary = g.tower[1]
    if not _check(g.score == 1 and g.tower.size() == 2 and absf((float(first["x"]) + 50.0) - (float(base["x"]) + float(base["w"]) * 0.5)) < 0.01, "the first block always lands centred on the table, wherever the moving block was"):
        return
    if not _check(not g.current.is_empty() and not g.next_block.is_empty() and g.running, "after a drop the next block becomes the current one"):
        return
    _set_block(g, 100.0, 30.0, false)
    g.block_x = float(first["x"]) + 12.0
    var speed_before: float = g.speed
    g._drop()
    if not _check(g.score == 2 and g.tower.size() == 3 and g.running and g.speed >= speed_before and g.speed <= g.speed_cap + 0.001, "a slightly off-centre block stays on, scores, and speed rises but never above the cap"):
        return
    # topple: a block with its centre of mass far past the top block's edge
    var top: Dictionary = g.tower[g.tower.size() - 1]
    _set_block(g, 100.0, 30.0, false)
    g.block_x = float(top["x"]) + float(top["w"]) - 25.0         # overlaps by 25 px, COM about 25 px past the edge
    results.clear()
    g._drop()
    if not _check(not g.running and g.score == 2 and results.size() == 1 and results[0]["id"] == "stack" and int(results[0]["score"]) == 2 and bool(results[0]["extra"]["toppled"]), "an overhanging block topples the tower: round ends, score = blocks held"):
        return
    if not _check(not g.area.fall_indices.is_empty(), "the playfield is told which blocks fall"):
        return
    # miss
    results.clear()
    g = await _ready_game(1)
    _set_block(g, 80.0, 30.0, false)
    g._drop()
    _set_block(g, 80.0, 30.0, false)
    g.block_x = 0.0
    g._drop()
    if not _check(not g.running and g.score == 1 and results.size() == 1 and int(results[0]["score"]) == 1, "a block that misses the tower ends the round with the blocks already held"):
        return
    # tower cap
    results.clear()
    g = await _ready_game(1)
    g.score = g.max_height - 1
    _set_block(g, 100.0, 30.0, false)
    g.block_x = float(g.tower[0]["x"]) + float(g.tower[0]["w"]) * 0.5 - 50.0
    g._drop()
    if not _check(g.score == g.max_height and not g.running and results.size() == 1 and bool(results[0]["extra"]["completed_tower"]), "reaching the tower cap completes the tower"):
        return
    # restart
    g._restart()
    if not _check(g.tower.size() == 1 and g.score == 0 and g.running and not g.current.is_empty(), "restart builds a fresh table and new blocks"):
        return
    # high level uses harder rules
    g = await _ready_game(50)
    var hard: Dictionary = LevelData.get_level("stack", 50)["params"]
    if not _check(is_equal_approx(g.grip, float(hard["grip"])) and g.grip < 5.0 and g.heavy_chance > 0.2 and g.target_height == LevelData.goal_score("stack", 50), "level 50 loads tight grip and heavy blocks"):
        return

    # ---------- camera ----------
    var field = g.area
    var tall: Array = [Rules.make_table(540.0, 200.0)]
    for i in range(30):
        tall.append({"x": 200.0, "y": 24.0 + 30.0 * float(i), "w": 140.0, "h": 30.0, "m": 4.0, "parent": i, "heavy": false, "fixed": false})
    field.tower = tall
    field.moving = {"x": 100.0, "w": 100.0, "h": 40.0, "heavy": false}
    var scroll: float = field.target_scroll()
    var moving_top: float = field.size.y - 10.0 - (Rules.top_of(tall) + 14.0 + 40.0) + scroll
    if not _check(scroll > 0.0 and moving_top >= 0.0 and moving_top < field.size.y, "a 30-block tower scrolls the camera so the moving block stays on screen"):
        return
    field.tower = [Rules.make_table(540.0, 200.0)]
    if not _check(field.target_scroll() == 0.0, "a bare table does not scroll the camera"):
        return
    print("QA_DONE stack_levels")
    quit(0)
