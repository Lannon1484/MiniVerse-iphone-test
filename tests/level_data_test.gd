extends SceneTree
# Phase 22: level data validation plus real Memory Match behaviour on the new levels.
const LevelData = preload("res://scripts/level_data.gd")
const Difficulty = preload("res://scripts/difficulty.gd")
const Memory = preload("res://scripts/memory_match.gd")

var results: Array = []

func _initialize() -> void:
    call_deferred("_run")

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

func _start(level: int) -> Control:
    Difficulty.set_retry_level("memory", level)
    var game = Memory.new()
    game.finished.connect(_on_finished)
    var holder := Control.new()
    holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_child(holder)
    holder.add_child(game)
    game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    game.start_game()
    return game

func _run() -> void:
    # ---- data checks ----
    var problems: Array[String] = LevelData.validate("memory")
    for problem in problems:
        print("QA_DETAIL " + problem)
    if not _check(problems.is_empty(), "memory level data passes validation (50 levels)"):
        return
    if not _check(LevelData.max_level("memory") == 50 and LevelData.max_level("no_such_game") == 20, "a game with level data allows 50 levels, a game without keeps 20"):
        return
    if not _check(not LevelData.has_levels("no_such_game") and LevelData.get_level("no_such_game", 1).is_empty(), "a game without level data has none"):
        return
    var legacy_ok := true
    for lv in range(1, 11):
        var params: Dictionary = LevelData.get_level("memory", lv)["params"]
        legacy_ok = legacy_ok and int(params["pairs"]) == mini(8, 2 + lv)
        legacy_ok = legacy_ok and absf(float(params["preview_seconds"]) - maxf(2.5, 5.0 - 0.35 * float(lv - 1))) < 0.001
        legacy_ok = legacy_ok and int(params["move_limit"]) == 0
    if not _check(legacy_ok, "levels 1-10 reproduce the original Memory Match rules exactly"):
        return
    var master: Dictionary = LevelData.get_level("memory", 50)
    if not _check(str(master["tier"]) == "Master" and int(master["params"]["shuffle_every_mistakes"]) > 0, "level 50 is a distinct Master challenge"):
        return
    var st: Dictionary = LevelData.get_level("memory", 1)["stars"]
    if not _check(LevelData.stars_from_result("memory", 1, {"moves": int(st["three_moves"])}) == 3 and LevelData.stars_from_result("memory", 1, {"moves": int(st["two_moves"])}) == 2 and LevelData.stars_from_result("memory", 1, {"moves": 999}) == 1 and LevelData.stars_from_result("memory", 1, {}) == 0, "star thresholds map moves to 1-3 stars"):
        return

    # ---- real game: level 50 ----
    var game = _start(50)
    await create_timer(2.0).timeout        # let the 1.5s memorize preview finish
    if not _check(game.move_limit == int(master["params"]["move_limit"]) and game.shuffle_every == 3 and game.cards.size() == 16, "level 50 rules are applied to the board"):
        return
    # three deliberate mistakes must trigger exactly one reshuffle
    var before: Array = game.cards.duplicate()
    for n in range(3):
        var a := -1
        var b := -1
        for i in range(game.cards.size()):
            if game.matched[i]:
                continue
            if a == -1:
                a = i
            elif game.cards[i] != game.cards[a]:
                b = i
                break
        game._pick(a)
        game._pick(b)
        await create_timer(0.6).timeout
    if not _check(game.mistakes == 3 and game.moves == 3 and game.pairs_found == 0, "mistakes and moves are counted"):
        return
    var sorted_before: Array = before.duplicate()
    var sorted_after: Array = game.cards.duplicate()
    sorted_before.sort()
    sorted_after.sort()
    if not _check(sorted_before == sorted_after and before != game.cards, "third mistake reshuffled the cards without changing the deck"):
        return
    if not _check(results.is_empty(), "no result was emitted mid-round"):
        return
    # now play perfectly to a win
    var done := {}
    for i in range(game.cards.size()):
        if game.matched[i] or done.has(i):
            continue
        for j in range(i + 1, game.cards.size()):
            if game.cards[j] == game.cards[i] and not game.matched[j]:
                done[i] = true
                done[j] = true
                game._pick(i)
                game._pick(j)
                break
    await process_frame
    if not _check(results.size() == 1 and bool(results[0]["extra"].get("completed", true)) and int(results[0]["extra"]["moves"]) == 11, "perfect play after 3 mistakes wins in 11 moves"):
        return
    if not _check(LevelData.stars_from_result("memory", 50, results[0]["extra"]) == 3, "winning in 11 moves earns 3 stars on level 50"):
        return
    game.get_parent().queue_free()

    # ---- failure by moves ----
    results.clear()
    var game2 = _start(20)
    await create_timer(2.8).timeout
    game2.moves = game2.move_limit - 1
    var x := -1
    var y := -1
    for i in range(game2.cards.size()):
        if x == -1:
            x = i
        elif game2.cards[i] != game2.cards[x]:
            y = i
            break
    game2._pick(x)
    game2._pick(y)
    await create_timer(1.0).timeout
    if not _check(results.size() == 1 and results[0]["extra"].get("completed", true) == false and results[0]["extra"].get("reason") == "moves", "using the last allowed move on a mistake fails the level"):
        return
    game2.get_parent().queue_free()

    # ---- failure by time ----
    results.clear()
    var game3 = _start(30)
    await create_timer(2.3).timeout
    if not _check(game3.time_limit > 0.0 and game3.timer_active, "level 30 has a running time limit"):
        return
    game3.time_left = 0.05
    await create_timer(0.4).timeout
    if not _check(results.size() == 1 and results[0]["extra"].get("reason") == "time" and results[0]["extra"].get("completed", true) == false, "running out of time fails the level"):
        return
    game3.get_parent().queue_free()
    Difficulty.clear_retry_level("memory")
    await process_frame
    await process_frame
    print("QA_RESULT=PASS level data and Memory Match level rules")
    quit(0)
