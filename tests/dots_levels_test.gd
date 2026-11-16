extends SceneTree
# Phase 29: Connect Dots - level data, stored solutions, 3-star rule (full board), the real game.
const LevelData = preload("res://scripts/level_data.gd")
const Difficulty = preload("res://scripts/difficulty.gd")
const Dots = preload("res://scripts/connect_dots.gd")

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
    Difficulty.set_retry_level("dots", level)
    results.clear()
    var holder := Control.new()
    holder.size = Vector2(540, 820)
    root.add_child(holder)
    var game = Dots.new()
    holder.add_child(game)
    game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    game.finished.connect(_on_finished)
    game.start_game()
    for i in range(3):
        await process_frame
    return game

# Draws one pair along a stored path with the same calls the board makes while dragging.
func _draw_path(g, path: Array) -> void:
    g._touch_cell(Vector2i(int(path[0][0]), int(path[0][1])), true)
    for k in range(1, path.size()):
        g._touch_cell(Vector2i(int(path[k][0]), int(path[k][1])), false)
    g._end_drag()

func _run() -> void:
    var problems: Array[String] = LevelData.validate("dots")
    for problem in problems:
        print("QA_DETAIL " + problem)
    if not _check(problems.is_empty(), "dots level data passes validation (50 levels)"):
        return
    if not _check(LevelData.max_level("dots") == 50, "Connect Dots allows 50 levels"):
        return
    # stars
    if not _check(LevelData.stars_from_result("dots", 1, {"full": true}) == 3, "a full board gives 3 stars"):
        return
    if not _check(LevelData.stars_from_result("dots", 1, {"full": false}) == 2, "joined but not full gives 2 stars"):
        return
    # shape per level
    var prev_cells := 0
    for lv in range(1, 51):
        var p: Dictionary = LevelData.get_level("dots", lv)["params"]
        var cells: int = int(p["grid"]) * int(p["grid"])
        if not _check(cells >= prev_cells, "level %d: board never shrinks" % lv):
            return
        if not _check(int(p["pairs"]) <= Dots.COLORS.size(), "level %d: enough pair colours" % lv):
            return
        prev_cells = cells

    # real game, level 1: draw the stored solution, expect a perfect result
    var g = await _ready_game(1)
    var p1: Dictionary = LevelData.get_level("dots", 1)["params"]
    if not _check(g.grid_size == int(p1["grid"]) and g.pair_count == int(p1["pairs"]) and g.board.grid_size == g.grid_size, "level 1 loads its board size and pairs"):
        return
    if not _check(g._connected_count() == 0 and g._covered_cells() == 2 * g.pair_count, "at the start only the dots are covered"):
        return
    var sol: Array = p1["solution"]
    for i in range(sol.size()):
        _draw_path(g, sol[i])
        if i < sol.size() - 1 and not _check(g._connected_count() == i + 1 and not g.won, "pair %d joined, the level goes on" % (i + 1)):
            return
    await process_frame
    await process_frame
    if not _check(g.won and g._connected_count() == g.pair_count and g._covered_cells() == g.grid_size * g.grid_size, "joining every pair along the stored solution fills the board"):
        return
    if not _check(results.size() == 1 and bool(results[0]["extra"]["full"]) and LevelData.stars_from_result("dots", 1, results[0]["extra"]) == 3, "the result reports a full board and earns 3 stars"):
        return
    g.get_parent().queue_free()

    # a crafted puzzle: join the pairs without filling the board -> 2 stars
    g = await _ready_game(1)
    g._load_puzzle(5, [[0, 0, 2, 0], [0, 1, 2, 1], [0, 2, 2, 2]])
    g._refresh()
    _draw_path(g, [[0, 0], [1, 0], [2, 0]])
    _draw_path(g, [[0, 1], [1, 1], [2, 1]])
    if not _check(not g.won, "two of three pairs joined does not win"):
        return
    # illegal: crossing another path
    g._touch_cell(Vector2i(0, 2), true)
    g._touch_cell(Vector2i(1, 2), false)
    g._touch_cell(Vector2i(1, 1), false)
    if not _check(not (g.paths[2] as Array).has(Vector2i(1, 1)), "a path cannot cross another path"):
        return
    g._end_drag()
    g._touch_cell(Vector2i(0, 2), true)
    g._touch_cell(Vector2i(1, 2), false)
    g._touch_cell(Vector2i(2, 2), false)
    await process_frame
    await process_frame
    if not _check(g.won and results.size() == 1 and not bool(results[0]["extra"]["full"]), "joining all pairs wins but is not full"):
        return
    if not _check(LevelData.stars_from_result("dots", 1, results[0]["extra"]) == 2, "a non-full win earns 2 stars"):
        return
    g.get_parent().queue_free()

    # levels 25 and 50 load their boards
    for lv in [25, 50]:
        g = await _ready_game(lv)
        var pp: Dictionary = LevelData.get_level("dots", lv)["params"]
        if not _check(g.grid_size == int(pp["grid"]) and g.pair_count == int(pp["pairs"]) and g.paths.size() == g.pair_count, "level %d loads a %dx%d board with %d pairs" % [lv, int(pp["grid"]), int(pp["grid"]), int(pp["pairs"])]):
            return
        var solp: Array = pp["solution"]
        for path in solp:
            _draw_path(g, path)
        await process_frame
        await process_frame
        if not _check(g.won and results.size() == 1 and bool(results[0]["extra"]["full"]), "level %d is solved by its stored solution" % lv):
            return
        g.get_parent().queue_free()

    # without data: the original generator still works
    g = await _ready_game(1)
    g.level = 70
    g._setup_level()
    if not _check(g.grid_size == 5 and g.pair_count == 4, "a level without data falls back to the original 5x5 puzzle"):
        return
    g.get_parent().queue_free()

    print("QA_ALL_PASS dots_levels")
    quit(0)
