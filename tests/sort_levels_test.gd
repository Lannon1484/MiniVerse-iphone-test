extends SceneTree
# Phase 27: Color Sort - level data, stored solutions, star rules, the real game.
const LevelData = preload("res://scripts/level_data.gd")
const Difficulty = preload("res://scripts/difficulty.gd")
const Sort = preload("res://scripts/color_sort.gd")
const Rules = preload("res://scripts/sort_rules.gd")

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
    Difficulty.set_retry_level("sort", level)
    var holder := Control.new()
    holder.size = Vector2(540, 820)
    root.add_child(holder)
    var game = Sort.new()
    holder.add_child(game)
    game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    game.finished.connect(_on_finished)
    game.start_game()
    for i in range(4):
        await process_frame
    return game

func _count_colors(tubes: Array) -> Dictionary:
    var counts := {}
    for tube in tubes:
        for c in tube:
            counts[int(c)] = int(counts.get(int(c), 0)) + 1
    return counts

func _run() -> void:
    # ---------- level data ----------
    var problems: Array[String] = LevelData.validate("sort")
    for problem in problems:
        print("QA_DETAIL " + problem)
    if not _check(problems.is_empty(), "sort level data passes validation (50 levels)"):
        return
    if not _check(LevelData.max_level("sort") == 50, "Color Sort allows 50 levels"):
        return

    # ---------- rules ----------
    var t: Array = [[0, 1], [1], [], [0, 0, 0, 0]]
    if not _check(Rules.can_pour(t, 0, 1), "can pour onto the same top colour"):
        return
    if not _check(not Rules.can_pour(t, 3, 0), "cannot pour onto a different colour"):
        return
    if not _check(Rules.can_pour(t, 0, 2), "can pour into an empty tube"):
        return
    if not _check(Rules.can_pour(t, 3, 2), "a full tube can pour into an empty one"):
        return
    if not _check(not Rules.can_pour(t, 2, 0), "an empty tube cannot pour"):
        return
    var run: Array = [[2, 5, 5, 5], [5]]
    Rules.pour(run, 0, 1)
    if not _check(run[0] == [2] and run[1] == [5, 5, 5, 5], "a pour moves the whole top run that fits"):
        return
    var full: Array = [[5, 5], [5, 5, 5]]
    Rules.pour(full, 0, 1)
    if not _check(full[1].size() == 4 and full[0] == [5], "a pour stops when the target is full"):
        return
    if not _check(Rules.is_solved([[1, 1, 1, 1], [], [0, 0, 0, 0]]), "solved layout is recognised"):
        return
    if not _check(not Rules.is_solved([[1, 1, 1], [1], []]), "a colour split over two tubes is not solved"):
        return

    # ---------- every level: layout shape, stored solution, stars ----------
    var prev_par := 0
    for lv in range(1, 51):
        var cfg: Dictionary = LevelData.get_level("sort", lv)
        var p: Dictionary = cfg["params"]
        var layout: Array = p["layout"]
        var counts: Dictionary = _count_colors(layout)
        if not _check(counts.size() == int(p["colors"]), "level %d has the stated number of colours" % lv):
            return
        for c in counts:
            if not _check(int(counts[c]) == 4, "level %d: colour %d appears exactly 4 times" % [lv, c]):
                return
        if not _check(layout.size() <= 10, "level %d fits in 10 tubes" % lv):
            return
        var solution: Array = p["solution"]
        if not _check(Rules.replay(layout, solution) == int(p["par"]), "level %d: stored solution solves it in par (%d) pours" % [lv, int(p["par"])]):
            return
        if not _check(not Rules.is_solved(layout), "level %d does not start solved" % lv):
            return
        if not _check(int(cfg["stars"]["three_moves"]) >= int(p["par"]), "level %d: 3 stars is reachable (par <= three_moves)" % lv):
            return
        prev_par = int(p["par"])

    # ---------- star thresholds ----------
    var c10: Dictionary = LevelData.get_level("sort", 10)
    var three: int = int(c10["stars"]["three_moves"])
    var two: int = int(c10["stars"]["two_moves"])
    if not _check(LevelData.stars_from_result("sort", 10, {"moves": three}) == 3, "moves at the 3-star limit give 3 stars"):
        return
    if not _check(LevelData.stars_from_result("sort", 10, {"moves": three + 1}) == 2 or three + 1 > two, "one more move gives 2 stars"):
        return
    if not _check(LevelData.stars_from_result("sort", 10, {"moves": two + 1}) == 1, "many moves still give 1 star"):
        return

    # ---------- the real game: level 1 (not shuffled), play the stored solution ----------
    var game = await _ready_game(1)
    var c1: Dictionary = LevelData.get_level("sort", 1)
    if not _check(game.tubes == Rules.copy_tubes(c1["params"]["layout"]) and game.buttons.size() == game.tubes.size(), "level 1 loads the shipped layout with one button per tube"):
        return
    if not _check(game.par_moves == int(c1["params"]["par"]), "level 1 knows its par"):
        return
    var sol: Array = c1["params"]["solution"]
    var first: Array = sol[0]
    game._pick(int(first[0]))
    game._pick(int(first[1]))
    if not _check(game.moves == 1 and game.animating, "a real pour counts one move"):
        return
    await create_timer(0.65).timeout
    game._undo()
    if not _check(game.moves == 0 and game.tubes == Rules.copy_tubes(c1["params"]["layout"]), "undo restores the layout and the move count"):
        return
    for step in sol:
        game._pick(int(step[0]))
        game._pick(int(step[1]))
        await create_timer(0.65).timeout
    if not _check(game.completed and results.size() == 1, "solving level 1 emits finished once"):
        return
    var r: Dictionary = results[0]
    if not _check(r["id"] == "sort" and int(r["extra"]["moves"]) == int(c1["params"]["par"]) and int(r["extra"]["par"]) == int(c1["params"]["par"]), "finished reports moves and par"):
        return
    if not _check(LevelData.stars_from_result("sort", 1, r["extra"]) == 3, "a par solution earns 3 stars"):
        return
    game.get_parent().queue_free()

    # ---------- levels 10 and 50 load correctly (colours are shuffled, the puzzle is not) ----------
    for lv in [10, 50]:
        var g = await _ready_game(lv)
        var cfg2: Dictionary = LevelData.get_level("sort", lv)
        var pp: Dictionary = cfg2["params"]
        if not _check(g.tubes.size() == int(pp["colors"]) + int(pp["empty"]), "level %d has %d tubes" % [lv, g.tubes.size()]):
            return
        if not _check(g.buttons.size() == g.tubes.size(), "level %d has one button per tube" % lv):
            return
        var gc: Dictionary = _count_colors(g.tubes)
        if not _check(gc.size() == int(pp["colors"]), "level %d shows %d colours" % [lv, int(pp["colors"])]):
            return
        if not _check(int(pp["colors"]) <= g.PALETTE.size(), "level %d: palette has enough colours" % lv):
            return
        if not _check(g.par_moves == int(pp["par"]) and g.three_star_moves == int(cfg2["stars"]["three_moves"]), "level %d par and 3-star limit are set" % lv):
            return
        g.get_parent().queue_free()

    if not _check(Sort.CAPACITY == 4, "tube capacity is 4"):
        return

    print("QA_ALL_PASS sort_levels")
    quit(0)
