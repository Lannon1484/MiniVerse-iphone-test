extends SceneTree
# Phase 35: Bubble Burst - level data, fixed start boards, scoring rules, new rows, round end, the real game.
const LevelData = preload("res://scripts/level_data.gd")
const Difficulty = preload("res://scripts/difficulty.gd")
const Bubble = preload("res://scripts/bubble_burst.gd")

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
    Difficulty.set_retry_level("bubble", level)
    results.clear()
    var holder := Control.new()
    holder.size = Vector2(540, 820)
    root.add_child(holder)
    var game = Bubble.new()
    holder.add_child(game)
    game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    game.finished.connect(_on_finished)
    game.start_game()
    for i in range(2):
        await process_frame
    return game

func _clear(g) -> void:
    for r in range(9):
        for c in range(7):
            g.board[r][c] = -1

func _filled_rows(g) -> int:
    var rows := 0
    for r in range(9):
        for c in range(7):
            if int(g.board[r][c]) >= 0:
                rows += 1
                break
    return rows

func _run() -> void:
    var problems: Array[String] = LevelData.validate("bubble")
    for problem in problems:
        print("QA_DETAIL " + problem)
    if not _check(problems.is_empty(), "bubble level data passes validation (50 levels)"):
        return
    if not _check(LevelData.max_level("bubble") == 50, "Bubble Burst allows 50 levels"):
        return
    var c1: Dictionary = LevelData.get_level("bubble", 1)
    var c25: Dictionary = LevelData.get_level("bubble", 25)
    var c50: Dictionary = LevelData.get_level("bubble", 50)
    if not _check(int(c1["params"]["colors"]) == 3 and int(c50["params"]["colors"]) == 5 and (c1["params"]["layout"] as Array).size() < (c50["params"]["layout"] as Array).size() and int(c1["goal_score"]) < int(c50["goal_score"]), "level 50 has more colours, more start rows and a higher goal than level 1"):
        return
    if not _check(int(c1["params"]["push_every"]) == 0 and int(c25["params"]["push_every"]) > 0 and int(c50["params"]["push_every"]) > 0 and int(c50["params"]["push_every"]) <= int(c25["params"]["push_every"]), "new rows start at level 21 and get more frequent"):
        return
    if not _check(LevelData.stars_from_result("bubble", 1, {"score": int(c1["goal_score"])}) == 2 and LevelData.stars_from_result("bubble", 1, {"score": int(c1["stars"]["three_score"])}) == 3 and LevelData.stars_from_result("bubble", 1, {"score": int(c1["goal_score"]) - 5}) == 1, "goal gives 2 stars, the 3-star score gives 3, below the goal 1"):
        return

    # ---------- the real game, level 1 ----------
    var g = await _ready_game(1)
    var layout: Array = c1["params"]["layout"]
    var same := true
    for r in range(9):
        for c in range(7):
            var want: int = int((layout[r] as Array)[c]) if r < layout.size() else -1
            if int(g.board[r][c]) != want:
                same = false
    if not _check(same, "level 1 loads its fixed start board"):
        return
    if not _check(g.goal == int(c1["goal_score"]) and g.three_score == int(c1["stars"]["three_score"]) and g.shots_left == int(c1["params"]["shots"]) and g.colors == 3 and g.push_every == 0, "level 1 loads goal, 3-star score, shots and colours"):
        return
    if not _check(g.status.text.find("/ %d" % g.goal) >= 0, "the status line shows score / goal"):
        return
    # a match of three
    _clear(g)
    g.board[0][0] = 1
    g.board[0][1] = 1
    g.next_color = 1
    var shots_before: int = g.shots_left
    g._shoot(2)
    if not _check(g.score == 45 and g.shots_left == shots_before - 1 and int(g.board[0][0]) == -1, "three bubbles pop for 45 points"):
        return
    # a match of four scores the extra 5, and floating bubbles fall for 10 each
    _clear(g)
    g.score = 0
    g.board[0][0] = 1
    g.board[0][1] = 1
    g.board[0][2] = 1
    g.board[1][0] = 2          # hangs from the popped bubble
    g.board[5][5] = 3          # not connected to the ceiling at all
    g.next_color = 1
    g._shoot(3)
    if not _check(g.score == 4 * 15 + 5 + 20 and int(g.board[1][0]) == -1 and int(g.board[5][5]) == -1, "four bubbles pop for 65 and two floating bubbles fall for 20"):
        return
    # a miss changes nothing but the shot count
    _clear(g)
    g.score = 0
    g.board[0][0] = 0
    g.next_color = 1
    shots_before = g.shots_left
    g._shoot(0)
    if not _check(g.score == 0 and g.shots_left == shots_before - 1 and int(g.board[1][0]) == 1, "a non-matching bubble sticks below the lane's last bubble"):
        return
    # a full lane refuses the shot
    _clear(g)
    for r in range(9):
        g.board[r][4] = r % 2
    shots_before = g.shots_left
    g.next_color = 1
    g._shoot(4)
    if not _check(g.shots_left == shots_before and g.running, "a full lane does not use a shot"):
        return
    # the round ends when the shots run out, below the goal: not cleared
    _clear(g)
    g.score = 0
    g.board[0][0] = 0
    g.next_color = 1
    g.shots_left = 1
    g._shoot(0)
    if not _check(not g.running and results.size() == 1 and str(results[0]["id"]) == "bubble" and not bool(results[0]["extra"]["completed"]) and int(results[0]["extra"]["goal"]) == g.goal, "running out of shots below the goal ends the round, not cleared"):
        return
    g.get_parent().queue_free()

    # reaching the goal does not end the round; reaching the 3-star score does
    g = await _ready_game(1)
    _clear(g)
    g.board[0][0] = 1
    g.board[0][1] = 1
    g.next_color = 1
    g.score = g.goal - 10
    g._shoot(2)
    if not _check(g.score >= g.goal and g.running and results.is_empty(), "reaching the goal keeps the round going"):
        return
    _clear(g)
    g.board[0][0] = 1
    g.board[0][1] = 1
    g.next_color = 1
    g.score = g.three_score - 10
    g._shoot(2)
    if not _check(not g.running and results.size() == 1 and bool(results[0]["extra"]["completed"]) and int(results[0]["score"]) >= g.three_score, "reaching the 3-star score ends the round as cleared"):
        return
    g.get_parent().queue_free()

    # ---------- level 25: a new row every few shots ----------
    g = await _ready_game(25)
    var every: int = int(c25["params"]["push_every"])
    if not _check(g.push_every == every and g.colors == 5, "level 25 loads its new-row timer and 5 colours"):
        return
    _clear(g)
    for c in range(7):
        g.board[0][c] = (c % 2)
    g.shots_taken = every - 1
    g.next_color = 2
    g._shoot(0)          # lands below column 0, no match
    var pushed := true
    for c in range(7):
        if int(g.board[0][c]) < 0:
            pushed = false
        if c > 0 and int(g.board[1][c]) != (c % 2):
            pushed = false
    if not _check(pushed and int(g.board[1][0]) == 0 and int(g.board[2][0]) == 2, "every %d shots a new row appears at the ceiling and pushes the board down" % every):
        return
    g.get_parent().queue_free()

    # ---------- no data: original rules ----------
    g = await _ready_game(99)
    if not _check(g.three_score == 0 and g.push_every == 0 and _filled_rows(g) == 3 and g.colors == 5, "a level without data falls back to the original random board"):
        return
    g.get_parent().queue_free()

    print("QA_ALL_PASS bubble_levels")
    quit(0)
