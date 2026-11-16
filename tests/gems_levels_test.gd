extends SceneTree
# Phase 37: Gem Blocks - level data, start boards, shape offers, goals, the round going on after the goal, the real game.
const LevelData = preload("res://scripts/level_data.gd")
const Difficulty = preload("res://scripts/difficulty.gd")
const Gems = preload("res://scripts/gem_blocks.gd")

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
    Difficulty.set_retry_level("gems", level)
    results.clear()
    var holder := Control.new()
    holder.size = Vector2(540, 820)
    root.add_child(holder)
    var game = Gems.new()
    holder.add_child(game)
    game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    game.finished.connect(_on_finished)
    game.start_game()
    for i in range(3):
        await process_frame
    return game

func _set_offers(g, a: int, b: int, c: int) -> void:
    g.offers.clear()          # offers is a typed array in the game: never assign a literal to it
    g.offers.append(a)
    g.offers.append(b)
    g.offers.append(c)

func _empty_board(g) -> void:
    for y in range(8):
        for x in range(8):
            g.board[y][x] = -1

# Every row and column keeps an empty cell, so nothing clears, and no three empty cells touch in a line, so no 3-in-a-line shape fits.
# Empty cells: the diagonal, plus (0,2) and (2,0). After the 1-cell gem goes into (0,0) nothing else can be placed.
func _crowd(g) -> void:
    for y in range(8):
        for x in range(8):
            g.board[y][x] = 3
    for i in range(8):
        g.board[i][i] = -1
    g.board[0][2] = -1
    g.board[2][0] = -1

func _filled(g) -> int:
    var n := 0
    for y in range(8):
        for x in range(8):
            if int(g.board[y][x]) >= 0:
                n += 1
    return n

func _run() -> void:
    var problems: Array[String] = LevelData.validate("gems")
    for problem in problems:
        print("QA_DETAIL " + problem)
    if not _check(problems.is_empty(), "gems level data passes validation (50 levels)"):
        return
    if not _check(LevelData.max_level("gems") == 50, "Gem Blocks allows 50 levels"):
        return
    var c1: Dictionary = LevelData.get_level("gems", 1)
    var c50: Dictionary = LevelData.get_level("gems", 50)
    var p1: Dictionary = c1["params"]
    var p50: Dictionary = c50["params"]
    var fill1 := 0
    var fill50 := 0
    for row in p1["start"]:
        fill1 += str(row).count("#")
    for row in p50["start"]:
        fill50 += str(row).count("#")
    if not _check(fill1 < fill50 and float(p1["single_chance"]) > float(p50["single_chance"]) and float(p1["big_bias"]) < float(p50["big_bias"]) and int(c1["goal_score"]) < int(c50["goal_score"]), "level 50 starts fuller, offers the single gem less often and bigger shapes more often, with a higher goal than level 1"):
        return
    var prev_goal := 0
    var prev_fill := 0
    for n in range(1, 51):
        var cfg: Dictionary = LevelData.get_level("gems", n)
        var fill := 0
        for row in cfg["params"]["start"]:
            fill += str(row).count("#")
        if not _check(int(cfg["goal_score"]) >= prev_goal and int(cfg["stars"]["three_score"]) > int(cfg["goal_score"]) and fill >= prev_fill, "level %d goal and start gems never fall, 3 stars need more than the goal" % n):
            return
        prev_goal = int(cfg["goal_score"])
        prev_fill = fill
    if not _check(LevelData.stars_from_result("gems", 1, {"score": int(c1["goal_score"])}) == 2 and LevelData.stars_from_result("gems", 1, {"score": int(c1["stars"]["three_score"])}) == 3 and LevelData.stars_from_result("gems", 1, {"score": int(c1["goal_score"]) - 1}) == 1, "goal gives 2 stars, the 3-star score gives 3, below the goal 1"):
        return

    # ---------- the real game, level 1 ----------
    var g = await _ready_game(1)
    var goal1: int = int(c1["goal_score"])
    var three1: int = int(c1["stars"]["three_score"])
    if not _check(g.data_mode and g.goal == goal1 and g.three_score == three1 and _filled(g) == fill1, "level 1 loads goal, 3-star score and the start board"):
        return
    if not _check(g.score_label.text.find("/ %d" % goal1) >= 0 and g.score_label.text.find(str(three1)) >= 0, "the HUD shows score / goal and the 3-star score"):
        return
    # a single gem scores 5
    _empty_board(g)
    _set_offers(g, 0, 1, 4)
    g.selected = 0
    g._place(3, 3)
    if not _check(g.score == 5 and int(g.board[3][3]) >= 0 and g.offers[0] == -1, "placing the 1-cell gem scores 5"):
        return
    # a full row clears and gives +40
    _empty_board(g)
    g.score = 0
    for x in range(7):
        g.board[2][x] = 1
    _set_offers(g, 0, 1, 4)
    g.selected = 0
    g._place(7, 2)
    var row_empty := true
    for x in range(8):
        if int(g.board[2][x]) >= 0:
            row_empty = false
    if not _check(g.score == 5 + 40 and row_empty, "completing a row clears it for +40"):
        return
    # a row and a column together
    _empty_board(g)
    g.score = 0
    for x in range(7):
        g.board[0][x] = 2
    for y in range(1, 8):
        g.board[y][7] = 2
    _set_offers(g, 0, 4, 4)
    g.selected = 0
    g._place(7, 0)
    var empty_left := _filled(g) == 0
    if not _check(g.score == 5 + 2 * 40 and empty_left, "a row and a column cleared together give +80"):
        return
    # a shape that does not fit changes nothing
    _empty_board(g)
    g.score = 0
    g.board[0][1] = 3
    _set_offers(g, 0, 1, 4)
    g.selected = 1
    g._place(0, 0)
    if not _check(g.score == 0 and g.offers[1] == 1, "a shape that does not fit is refused"):
        return
    # reaching the goal does NOT end the round
    _empty_board(g)
    g.score = goal1 - 5
    _set_offers(g, 0, 1, 4)
    g.selected = 0
    g._place(0, 0)
    if not _check(g.running and g.goal_reached and results.is_empty(), "reaching the goal keeps the round going"):
        return
    # the 3-star score ends it, cleared
    g.score = three1 - 5
    g.selected = 1
    g._place(4, 4)
    if not _check(not g.running and results.size() == 1 and str(results[0]["id"]) == "gems" and bool(results[0]["extra"]["completed"]) and int(results[0]["score"]) >= three1 and int(results[0]["extra"]["three"]) == three1, "the 3-star score ends the round as cleared (3-argument signal)"):
        return
    g.get_parent().queue_free()

    # no room left after the goal: cleared with 2 stars; below the goal: not cleared
    g = await _ready_game(1)
    _crowd(g)
    g.score = goal1
    _set_offers(g, 0, 4, 4)
    g.selected = 0
    g._place(0, 0)
    var stuck_cleared: bool = (not g.running) and results.size() == 1 and bool(results[0]["extra"]["completed"]) and int(results[0]["score"]) < three1
    if not _check(stuck_cleared, "no legal move left after the goal ends the round as cleared"):
        return
    g.get_parent().queue_free()
    g = await _ready_game(1)
    _crowd(g)
    g.score = 0
    _set_offers(g, 0, 4, 4)
    g.selected = 0
    g._place(0, 0)
    if not _check(not g.running and results.size() == 1 and not bool(results[0]["extra"]["completed"]), "no legal move left below the goal ends the round, not cleared"):
        return
    g.get_parent().queue_free()

    # ---------- offers ----------
    g = await _ready_game(1)
    g.single_chance = 1.0
    var ok_single := true
    for i in range(100):
        g._refill_offers()
        if not g.offers.has(0):
            ok_single = false
    if not _check(ok_single, "with single_chance 1.0 every set contains the 1-cell gem"):
        return
    g.single_chance = 0.0
    g.big_bias = 1.0
    var only_big := true
    for i in range(100):
        g._refill_offers()
        for o in g.offers:
            if int(o) < 4 or int(o) > 7:
                only_big = false
    if not _check(only_big, "with single_chance 0 and big_bias 1 every shape is a big one"):
        return
    g.big_bias = 0.0
    var only_small := true
    for i in range(100):
        g._refill_offers()
        for o in g.offers:
            if not [1, 2, 3, 8].has(int(o)):
                only_small = false
    if not _check(only_small, "with single_chance 0 and big_bias 0 every shape is a small one (never the single)"):
        return
    g.get_parent().queue_free()

    # ---------- level 50 ----------
    g = await _ready_game(50)
    if not _check(_filled(g) == fill50 and g.goal == int(c50["goal_score"]) and absf(g.single_chance - float(p50["single_chance"])) < 0.001, "level 50 loads its crowded start board and settings"):
        return
    var legal := true
    for i in range(30):
        g._refill_offers()
        var tries := 0
        while not g._has_moves() and tries < 20:
            g._refill_offers()
            tries += 1
        if not g._has_moves():
            legal = false
    if not _check(legal, "level 50 offers a set with a legal move (re-rolled when needed)"):
        return
    g.get_parent().queue_free()

    # ---------- no data: original rules ----------
    g = await _ready_game(99)
    if not _check(not g.data_mode and g.three_score == 0 and g.single_chance == 1.0 and _filled(g) == 0, "a level without data falls back to the original rules"):
        return
    g.get_parent().queue_free()

    print("QA_ALL_PASS gems_levels")
    quit(0)
