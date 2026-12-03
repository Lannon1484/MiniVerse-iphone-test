extends SceneTree
# Phase 33: Tile Slide - level data, board sizes, stored solutions replayed on the real game, stars from moves.
const LevelData = preload("res://scripts/level_data.gd")
const Difficulty = preload("res://scripts/difficulty.gd")
const Slide = preload("res://scripts/tile_slide.gd")

var results: Array = []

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
        quit(2)
        return false
    print("QA_PASS " + message)
    return true

func _on_finished(id: String, score: int, extra: Dictionary) -> void:
    results.append({"id": id, "score": score, "extra": extra})

func _ready_game(level: int):
    Difficulty.set_retry_level("slide", level)
    results.clear()
    var holder := Control.new()
    holder.size = Vector2(540, 820)
    root.add_child(holder)
    var game = Slide.new()
    holder.add_child(game)
    game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    game.finished.connect(_on_finished)
    game.start_game()
    for i in range(2):
        await process_frame
    return game

func _same(a: Array, b: Array) -> bool:
    if a.size() != b.size():
        return false
    for i in range(a.size()):
        if int(a[i]) != int(b[i]):
            return false
    return true

# Plays the stored solution on the real game and checks the result.
func _play_level(n: int, cols: int, rows: int) -> bool:
    var cfg: Dictionary = LevelData.get_level("slide", n)
    var params: Dictionary = cfg["params"]
    var g = await _ready_game(n)
    if not _check(g.cols == cols and g.rows == rows and g.cells.size() == cols * rows and g.grid.columns == cols, "level %d builds a %dx%d board" % [n, cols, rows]):
        return false
    var tiles: Array = params["tiles"]
    var same := true
    for i in range(tiles.size()):
        if int(g.board[i]) != int(tiles[i]):
            same = false
    if not _check(same and g.par == int(params["par"]), "level %d loads its fixed puzzle and par" % n):
        return false
    var solution: Array = params["solution"]
    # a tile that is not next to the empty space does nothing
    var empty: int = g.board.find(0)
    var far := -1
    for i in range(g.board.size()):
        if i != empty and not g._neighbors(empty).has(i):
            far = i
            break
    g._tap(far)
    if not _check(g.moves == 0 and g.board.find(0) == empty, "tapping a far tile does nothing"):
        return false
    for i in range(solution.size()):
        if not _check(results.is_empty(), "the puzzle is not reported solved before the last move (level %d)" % n):
            return false
        g._tap(int(solution[i]))
    if not _check(results.size() == 1 and str(results[0]["id"]) == "slide" and bool(results[0]["extra"]["completed"]) and int(results[0]["extra"]["moves"]) == solution.size() and int(results[0]["extra"]["par"]) == solution.size() and int(results[0]["score"]) == 500, "level %d: the stored solution solves it in par moves for 500 points" % n):
        return false
    var star_input: Dictionary = (results[0]["extra"] as Dictionary).duplicate()
    star_input["score"] = int(results[0]["score"])
    if not _check(LevelData.stars_from_result("slide", n, star_input) == 3, "level %d: a par solution earns 3 stars" % n):
        return false
    g.get_parent().queue_free()
    return true

func _run() -> void:
    var problems: Array[String] = LevelData.validate("slide")
    for problem in problems:
        print("QA_DETAIL " + problem)
    if not _check(problems.is_empty(), "slide level data passes validation (50 levels)"):
        return
    if not _check(LevelData.max_level("slide") == 50, "Tile Slide allows 50 levels"):
        return
    var c1: Dictionary = LevelData.get_level("slide", 1)
    var c25: Dictionary = LevelData.get_level("slide", 25)
    var c50: Dictionary = LevelData.get_level("slide", 50)
    if not _check(int(c1["params"]["cols"]) == 3 and int(c1["params"]["rows"]) == 3 and int(c25["params"]["cols"]) == 3 and int(c25["params"]["rows"]) == 4 and int(c50["params"]["cols"]) == 4 and int(c50["params"]["rows"]) == 4, "boards grow: 3x3, then 3x4, then 4x4"):
        return
    if not _check(int(c1["params"]["par"]) < int(c50["params"]["par"]) and int(c1["params"]["par"]) <= 6 and int(c50["params"]["par"]) >= 40, "par grows from a few moves to 40+"):
        return
    var stars: Dictionary = c1["stars"]
    var par1: int = int(c1["params"]["par"])
    if not _check(LevelData.stars_from_result("slide", 1, {"moves": int(stars["three_moves"])}) == 3 and LevelData.stars_from_result("slide", 1, {"moves": int(stars["three_moves"]) + 1}) == 2 and LevelData.stars_from_result("slide", 1, {"moves": int(stars["two_moves"])}) == 2 and LevelData.stars_from_result("slide", 1, {"moves": int(stars["two_moves"]) + 1}) == 1 and int(stars["three_moves"]) > par1, "star thresholds: 3 up to three_moves, 2 up to two_moves, then 1"):
        return
    for n in range(1, 51):
        var cfg: Dictionary = LevelData.get_level("slide", n)
        if not _check((cfg["params"]["solution"] as Array).size() == int(cfg["params"]["par"]), "level %d par equals its stored solution length" % n):
            return

    # ---------- the real game ----------
    if not await _play_level(1, 3, 3):
        return
    if not await _play_level(25, 3, 4):
        return
    if not await _play_level(50, 4, 4):
        return

    # a longer solution scores less, and restart brings the same puzzle back
    var g = await _ready_game(1)
    var params: Dictionary = c1["params"]
    var start_board: Array = (params["tiles"] as Array).duplicate()
    var empty: int = g.board.find(0)
    var ns: Array = g._neighbors(empty)
    g._tap(int(ns[0]))
    g._tap(empty)         # undo the move
    if not _check(g.moves == 2 and _same(g.board, start_board), "sliding a tile and back leaves the board unchanged but counts 2 moves"):
        return
    g._new_puzzle()
    if not _check(g.moves == 0 and g.running and _same(g.board, start_board), "restart brings back the same puzzle with 0 moves"):
        return
    # solve with 2 extra moves: a slower score
    g._tap(int(ns[0]))
    g._tap(empty)
    for step in params["solution"]:
        g._tap(int(step))
    if not _check(results.size() == 1 and int(results[0]["score"]) == 500 - 16 and int(results[0]["extra"]["moves"]) == int(params["par"]) + 2, "two extra moves cost 16 points"):
        return
    g.get_parent().queue_free()

    # ---------- no data: original rules ----------
    Difficulty.set_retry_level("slide", 99)
    results.clear()
    var holder := Control.new()
    holder.size = Vector2(540, 820)
    root.add_child(holder)
    var legacy = Slide.new()
    holder.add_child(legacy)
    legacy.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    legacy.start_game()
    await process_frame
    if not _check(legacy.par == 0 and legacy.cols == 3 and legacy.rows == 3 and legacy.board.size() == 9 and legacy.cells.size() == 9, "a level without data falls back to the original random 3x3 puzzle"):
        return
    legacy.get_parent().queue_free()

    print("QA_ALL_PASS slide_levels")
    quit(0)
