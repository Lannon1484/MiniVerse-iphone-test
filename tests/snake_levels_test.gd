extends SceneTree
# Phase 28: Neon Snake - level data, stones, goal/perfect-run rules, speed schedule, the real game.
const LevelData = preload("res://scripts/level_data.gd")
const Difficulty = preload("res://scripts/difficulty.gd")
const Snake = preload("res://scripts/neon_snake.gd")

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
    Difficulty.set_retry_level("snake", level)
    results.clear()
    var holder := Control.new()
    holder.size = Vector2(540, 820)
    root.add_child(holder)
    var game = Snake.new()
    holder.add_child(game)
    game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    game.finished.connect(_on_finished)
    game.start_game()
    for i in range(4):
        await process_frame
    game.set_process(false)       # the test drives the steps itself
    return game

# Puts a star right in front of the head and takes one step (eats it).
func _eat_one(g) -> void:
    g.food = g.snake[0] + g.direction
    g._step()

func _run() -> void:
    # ---------- level data ----------
    var problems: Array[String] = LevelData.validate("snake")
    for problem in problems:
        print("QA_DETAIL " + problem)
    if not _check(problems.is_empty(), "snake level data passes validation (50 levels)"):
        return
    if not _check(LevelData.max_level("snake") == 50, "Neon Snake allows 50 levels"):
        return
    if not _check(LevelData.snake_points(3) == 36, "points for 3 stars are 11 + 12 + 13"):
        return
    if not _check(LevelData.snake_points(1) == 11 and LevelData.snake_points(2) == 23, "points follow 10 + eaten for the first stars"):
        return
    var prev_goal := 0
    var prev_stones := 0
    for lv in range(1, 51):
        var cfg: Dictionary = LevelData.get_level("snake", lv)
        var p: Dictionary = cfg["params"]
        if not _check(int(p["goal"]) >= prev_goal and (p["stones"] as Array).size() >= prev_stones, "level %d: goal and stones never fall" % lv):
            return
        if lv <= 10 and not _check((p["stones"] as Array).is_empty(), "level %d has no stones (levels 1-10)" % lv):
            return
        # the arena must stay connected with the stones in it
        var blocked := {}
        for cell in p["stones"]:
            blocked[Vector2i(int(cell[0]), int(cell[1]))] = true
        var free := 0
        for y in range(15):
            for x in range(15):
                if not blocked.has(Vector2i(x, y)):
                    free += 1
        var seen := {Vector2i(0, 0): true}
        var queue: Array[Vector2i] = [Vector2i(0, 0)]
        while not queue.is_empty():
            var c: Vector2i = queue.pop_back()
            for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
                var n: Vector2i = c + d
                if n.x < 0 or n.y < 0 or n.x > 14 or n.y > 14 or blocked.has(n) or seen.has(n):
                    continue
                seen[n] = true
                queue.append(n)
        if not _check(seen.size() == free, "level %d: free cells are all connected" % lv):
            return
        if not _check(int(p["goal"]) + 3 < free, "level %d: the goal fits in the arena" % lv):
            return
        prev_goal = int(p["goal"])
        prev_stones = (p["stones"] as Array).size()

    # ---------- stars ----------
    var c1: Dictionary = LevelData.get_level("snake", 1)
    if not _check(LevelData.stars_from_result("snake", 1, {"score": int(c1["stars"]["three_score"])}) == 3, "reaching the perfect score gives 3 stars"):
        return
    if not _check(LevelData.stars_from_result("snake", 1, {"score": int(c1["goal_score"])}) == 2, "clearing the goal gives 2 stars"):
        return

    # ---------- the real game, level 1 ----------
    var g = await _ready_game(1)
    var p1: Dictionary = c1["params"]
    if not _check(g.goal == int(p1["goal"]) and g.three_eaten == int(p1["three_eaten"]) and g.stones.is_empty(), "level 1 loads goal, perfect target and no stones"):
        return
    if not _check(absf(g._step_time() - float(p1["step_start"])) < 0.0001, "level 1 starts at its own speed"):
        return
    _eat_one(g)
    var one_star_time: float = g._step_time()
    if not _check(g.eaten == 1 and g.score == 11 and one_star_time < float(p1["step_start"]), "eating a star scores 11 and speeds the snake up"):
        return
    for i in range(int(p1["goal"]) - 1):
        _eat_one(g)
    if not _check(g.eaten == int(p1["goal"]) and g.goal_reached and g.playing and results.is_empty(), "reaching the goal does not end the run"):
        return
    for i in range(int(p1["three_eaten"]) - int(p1["goal"])):
        _eat_one(g)
    if not _check(not g.playing and results.size() == 1, "eating the perfect number ends the run with one result"):
        return
    var r: Dictionary = results[0]
    if not _check(r["id"] == "snake" and bool(r["extra"]["completed"]) and int(r["score"]) == int(c1["stars"]["three_score"]), "perfect run reports completed with the 3-star score"):
        return
    g.get_parent().queue_free()

    # ---------- crash before / after the goal ----------
    g = await _ready_game(1)
    _eat_one(g)
    g.snake[0] = Vector2i(14, 7)
    g.direction = Vector2i.RIGHT
    g.next_direction = Vector2i.RIGHT
    g._step()
    if not _check(not g.playing and results.size() == 1 and not bool(results[0]["extra"]["completed"]), "crash before the goal reports not completed"):
        return
    g.get_parent().queue_free()
    g = await _ready_game(1)
    for i in range(int(p1["goal"])):
        _eat_one(g)
    g.snake[0] = Vector2i(14, 7)
    g.direction = Vector2i.RIGHT
    g.next_direction = Vector2i.RIGHT
    g._step()
    if not _check(results.size() == 1 and bool(results[0]["extra"]["completed"]), "crash after the goal still counts as cleared"):
        return
    g.get_parent().queue_free()

    # ---------- level 50: stones ----------
    g = await _ready_game(50)
    var c50: Dictionary = LevelData.get_level("snake", 50)
    if not _check(g.stones.size() == (c50["params"]["stones"] as Array).size() and g.board.stones.size() == g.stones.size() and g.stones.size() >= 10, "level 50 loads its stones into game and board"):
        return
    var ok_food := true
    for i in range(300):
        g._spawn_food()
        if g.stones.has(g.food) or g.snake.has(g.food):
            ok_food = false
    if not _check(ok_food, "stars never appear on a stone or on the snake"):
        return
    if not _check(g._step_time() <= float(c50["params"]["step_start"]) and g._step_time() >= float(c50["params"]["step_min"]), "level 50 speed is inside its range"):
        return
    g.eaten = 60
    if not _check(absf(g._step_time() - float(c50["params"]["step_min"])) < 0.0001, "speed never goes below the level's limit"):
        return
    g.eaten = 0
    var ahead: Vector2i = g.snake[0] + g.direction
    g.stones.append(ahead)
    g._step()
    if not _check(not g.playing, "hitting a stone ends the run"):
        return
    g.get_parent().queue_free()

    # ---------- no data: original endless rules ----------
    g = await _ready_game(1)
    g.difficulty_level = 99
    g._load_level()
    if not _check(g.goal == 0 and g.stones.is_empty() and absf(g._step_time() - 0.115) < 0.2, "a level without data falls back to the original rules"):
        return
    g.get_parent().queue_free()

    print("QA_ALL_PASS snake_levels")
    quit(0)
