extends SceneTree
# Phase 25: Number Merge (sliding redesign) - level data, slide rules, undo, win and loss on the real game.
const LevelData = preload("res://scripts/level_data.gd")
const Difficulty = preload("res://scripts/difficulty.gd")
const Merge = preload("res://scripts/number_merge.gd")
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

func _start(level: int):
    Difficulty.set_retry_level("merge", level)
    var holder := Control.new()
    holder.size = Vector2(540, 820)
    root.add_child(holder)
    var game = Merge.new()
    holder.add_child(game)
    game.finished.connect(_on_finished)
    game.start_game()
    return game

func _empty() -> Array:
    var b: Array = []
    for y in range(4):
        b.append([0, 0, 0, 0])
    return b

func _tiles(b: Array) -> int:
    var n := 0
    for row in b:
        for v in row:
            if int(v) > 0:
                n += 1
    return n

func _run() -> void:
    var problems: Array[String] = LevelData.validate("merge")
    for problem in problems:
        print("QA_DETAIL " + problem)
    if not _check(problems.is_empty(), "merge level data passes validation (50 levels)"):
        return
    if not _check(LevelData.max_level("merge") == 50, "Number Merge allows 50 levels"):
        return
    var probe = Probe.new()
    var goals_ok := true
    var previous := 0
    for lv in range(1, 51):
        var goal: int = LevelData.goal_score("merge", lv)
        goals_ok = goals_ok and goal > previous and probe._level_goal("merge", lv) == goal
        previous = goal
    probe.free()
    if not _check(goals_ok, "goals rise every level and the shared results logic uses them"):
        return
    var stars_ok := true
    for lv in range(1, 51):
        var st: Dictionary = LevelData.get_level("merge", lv)["stars"]
        var undos: int = int(LevelData.get_level("merge", lv)["params"]["undos"])
        stars_ok = stars_ok and LevelData.stars_from_result("merge", lv, {"moves": int(st["three_moves"]), "undos_used": 0}) == 3
        stars_ok = stars_ok and LevelData.stars_from_result("merge", lv, {"moves": int(st["three_moves"]), "undos_used": 1}) == (2 if undos > 0 else 3)
        stars_ok = stars_ok and LevelData.stars_from_result("merge", lv, {"moves": int(st["two_moves"]), "undos_used": 0}) >= 2
        stars_ok = stars_ok and LevelData.stars_from_result("merge", lv, {"moves": int(st["two_moves"]) + 1, "undos_used": 0}) == 1
    if not _check(stars_ok, "stars: fewer moves is better, and an undo costs the third star"):
        return

    var g = _start(1)
    await process_frame
    if not _check(g.target_score == LevelData.goal_score("merge", 1) and g.undos_left == 5 and _tiles(g.board) == 3, "level 1 loads its target, undos and 3 starting tiles"):
        return

    # --- pure slide rules (no spawn involved) ---
    var b := _empty()
    b[0] = [2, 2, 4, 0]
    var r: Dictionary = g._apply_slide(b, Vector2i.LEFT)
    if not _check(r["board"][0] == [4, 4, 0, 0] and r["gain"] == 4 and r["changed"], "left: 2,2,4 becomes 4,4 and the new 4 does not merge again"):
        return
    b = _empty()
    b[1] = [2, 2, 2, 2]
    r = g._apply_slide(b, Vector2i.LEFT)
    if not _check(r["board"][1] == [4, 4, 0, 0] and r["gain"] == 8, "left: 2,2,2,2 becomes 4,4 (each tile merges once)"):
        return
    b = _empty()
    b[2] = [4, 2, 2, 0]
    r = g._apply_slide(b, Vector2i.LEFT)
    if not _check(r["board"][2] == [4, 4, 0, 0] and r["gain"] == 4, "left: 4,2,2 becomes 4,4"):
        return
    b = _empty()
    b[3] = [2, 2, 0, 4]
    r = g._apply_slide(b, Vector2i.RIGHT)
    if not _check(r["board"][3] == [0, 0, 4, 4] and r["gain"] == 4, "right: the tile nearest the edge merges first"):
        return
    b = _empty()
    b[0][0] = 2
    b[1][0] = 2
    b[3][0] = 4
    r = g._apply_slide(b, Vector2i.UP)
    if not _check(r["board"][0][0] == 4 and r["board"][1][0] == 4 and r["board"][2][0] == 0 and r["board"][3][0] == 0, "up: columns slide and merge"):
        return
    r = g._apply_slide(b, Vector2i.DOWN)
    if not _check(r["board"][3][0] == 4 and r["board"][2][0] == 4 and r["board"][1][0] == 0, "down: columns slide and merge"):
        return
    b = _empty()
    b[0] = [2, 4, 0, 0]
    r = g._apply_slide(b, Vector2i.LEFT)
    if not _check(not r["changed"] and r["gain"] == 0, "a swipe that moves nothing is reported as unchanged"):
        return

    # --- a real move: score, move count, one new tile ---
    g.board = _empty()
    g.board[0] = [2, 2, 0, 0]
    g.board[3][3] = 8
    g.score = 0
    g.moves = 0
    g.target_score = 9999
    var moved: bool = g._slide(Vector2i.LEFT)
    if not _check(moved and g.score == 4 and g.moves == 1 and g.board[0][0] == 4 and _tiles(g.board) == 3, "a move merges, scores, counts and spawns exactly one tile"):
        return
    g.board = _empty()
    g.board[0] = [2, 4, 0, 0]
    g.moves = 5
    var no_change: bool = g._slide(Vector2i.LEFT)
    if not _check(not no_change and g.moves == 5 and _tiles(g.board) == 2, "a swipe that changes nothing spawns nothing and costs no move"):
        return

    # --- undo ---
    g.board = _empty()
    g.board[0] = [2, 2, 0, 0]
    g.score = 10
    g.moves = 3
    g.undos_left = 2
    g.undos_used = 0
    g.last_state = {}
    var saved: Array = g._copy_board(g.board)
    g._slide(Vector2i.LEFT)
    g._undo()
    if not _check(g.board == saved and g.score == 10 and g.moves == 3 and g.undos_left == 1 and g.undos_used == 1, "undo restores board, score and moves and uses one undo"):
        return
    g._undo()
    if not _check(g.undos_left == 1 and g.undos_used == 1, "a second undo with nothing to take back does nothing"):
        return
    g.get_parent().queue_free()
    results.clear()
    await process_frame

    # --- win: reaching the target ends the round once ---
    var w = _start(1)
    await process_frame
    w.board = _empty()
    w.board[0] = [2, 2, 0, 0]
    w.score = w.target_score - 4
    w._slide(Vector2i.LEFT)
    if not _check(results.size() == 1 and results[0]["score"] >= w.target_score and results[0]["extra"]["moves"] == 1 and results[0]["extra"]["undos_used"] == 0 and not w.running, "reaching the target finishes the level with moves and undo count"):
        return
    var again: bool = w._slide(Vector2i.RIGHT)
    if not _check(not again and results.size() == 1, "no more moves after the level ends"):
        return
    w.get_parent().queue_free()
    results.clear()
    await process_frame

    # --- loss: a locked board ends the round (or waits for an undo) ---
    var lock = _start(30)
    await process_frame
    lock.target_score = 100000
    var locked_board: Array = []
    for y in range(4):
        var row: Array = []
        for x in range(4):
            row.append(2 if (x + y) % 2 == 0 else 4)
        locked_board.append(row)
    lock.board = locked_board
    lock.score = 123
    lock.moves = 40
    if not _check(not lock._can_move(), "a full board with no equal neighbours is locked"):
        return
    lock.undos_left = 1
    lock.last_state = {"board": lock._copy_board(locked_board), "score": 100, "moves": 39}
    lock._after_move_checks()
    if not _check(results.is_empty() and lock.running, "a locked board with an undo left does not end the round yet"):
        return
    lock.undos_left = 0
    lock._after_move_checks()
    if not _check(results.size() == 1 and results[0]["score"] == 123 and results[0]["extra"]["reason"] == "board locked" and not lock.running, "a locked board with no undo ends the round as a loss"):
        return
    lock.get_parent().queue_free()
    results.clear()
    await process_frame

    # --- spawn mix and level settings (level 50) ---
    var last = _start(50)
    await process_frame
    var p50: Dictionary = LevelData.get_level("merge", 50)["params"]
    if not _check(absf(last.spawn_four - float(p50["spawn_four"])) < 0.0001 and last.undos_left == int(p50["undos"]) and last.target_score == LevelData.goal_score("merge", 50), "level 50 loads its rules"):
        return
    var fours := 0
    for i in range(600):
        last.board = _empty()
        last._spawn_tile()
        if last.board[last.spawned_cell.y][last.spawned_cell.x] == 4:
            fours += 1
    var share: float = float(fours) / 600.0
    if not _check(share > last.spawn_four * 0.5 and share < last.spawn_four * 1.8 and fours < 600, "new tiles are 2s with about the level's share of 4s"):
        return
    last.get_parent().queue_free()
    Difficulty.clear_retry_level("merge")
    await process_frame
    await process_frame
    print("QA_RESULT=PASS Number Merge sliding rules and 50-level data")
    quit(0)
