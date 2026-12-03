extends SceneTree
# Phase 49-52 (batches A to D): the sixteen new games inside the real app - listing, art, tutorial, launch, HUD, pause, results, stars, progress.
const Probe = preload("res://tests/reward_probe_main.gd")
const LibraryRules = preload("res://scripts/library_rules.gd")
const LevelData = preload("res://scripts/level_data.gd")
const Difficulty = preload("res://scripts/difficulty.gd")
const NEW_IDS := ["pulse", "clock", "lights", "pipes", "slicer", "echo", "flood", "glide", "mender", "lift", "sorter", "flash", "swap", "mirror", "runes", "trail", "blocks", "orbit", "cove", "golf", "bricks", "sprites", "rally", "guard", "maze", "herd", "lane", "bumper", "claw", "pyramid", "blend", "bridges", "dice"]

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

func _frames(n: int) -> void:
    for i in range(n):
        await process_frame

func _label(main: Node, node_name: String) -> Label:
    return main.find_child(node_name, true, false) as Label

func _press(main: Node, node_name: String) -> void:
    var b: Node = main.find_child(node_name, true, false)
    (b as Button).pressed.emit()
    await _frames(3)

func _run() -> void:
    var directory := OS.get_user_data_dir().replace("\\", "/").to_lower()
    if not _check(directory.contains("phase_49_main_sandbox"), "isolated user-data directory"):
        return
    var main = Probe.new()
    main.sound_enabled = false
    root.add_child(main)
    await _frames(4)

    # ---- listing, art, help text ----
    var ids: Array = []
    for g in main.GAMES:
        ids.append(str(g["id"]))
    var all_listed := true
    for id in NEW_IDS:
        all_listed = all_listed and ids.has(id)
    if not _check(all_listed and ids.size() == 50, "the thirty-three new games are listed (50 games in all)"):
        return
    if not _check(LibraryRules.coming_soon(main.GAMES.size()) == 0, "the Library has no games still to come"):
        return
    var art_ok := true
    for id in NEW_IDS:
        for path in ["res://assets/lobby/tile_%s.png", "res://assets/lobby/wide_card_%s.png", "res://assets/lobby/gameplay_backdrop_%s.png"]:
            art_ok = art_ok and ResourceLoader.exists(path % id)
    if not _check(art_ok, "every new game has a tile, a wide card and a gameplay backdrop"):
        return
    var info_ok := true
    for id in NEW_IDS:
        info_ok = info_ok and main.TutorialRules.has(id) and main.TutorialRules.page_count(id) == 2 and main.GAME_CATEGORIES.has(id) and not main._game_name(id).is_empty()
    if not _check(info_ok, "every new game has a tutorial and a category"):
        return

    # ---- the first-play tutorial shows for a new game ----
    main.launch("pulse")
    await _frames(4)
    if not _check(is_instance_valid(main.tutorial_overlay) and main.game_root != null, "a new game opens its tutorial first"):
        return
    main.tutorial_overlay.next()
    main.tutorial_overlay.next()
    await _frames(2)
    if not _check(main.tutorial_overlay == null and bool(main.seen_tutorials.get("pulse", false)) and main.game_root.process_mode == Node.PROCESS_MODE_INHERIT, "finishing the tutorial marks it seen and starts the game"):
        return

    # ---- launch, HUD and pause for every new game ----
    var shown := {"pulse": ["Value_SCORE", "Value_GOAL"], "clock": ["Value_SCORE", "Value_GOAL"], "lights": ["Value_MOVES"], "pipes": ["Value_MOVES"], "slicer": ["Value_SCORE", "Value_GOAL", "Value_TIME"], "echo": ["Value_ROUND", "Value_LIVES"], "flood": ["Value_MOVES"], "glide": ["Value_MOVES"], "mender": ["Value_SCORE", "Value_GOAL", "Value_LIVES"], "lift": ["Value_SCORE", "Value_GOAL"], "sorter": ["Value_SCORE", "Value_GOAL", "Value_LIVES"], "flash": ["Value_SCORE", "Value_GOAL", "Value_LIVES"], "swap": ["Value_MOVES"], "mirror": ["Value_MOVES"], "runes": ["Value_MOVES"], "trail": ["Value_MOVES"], "blocks": ["Value_MOVES"], "orbit": ["Value_SCORE", "Value_GOAL", "Value_SHOTS"], "cove": ["Value_SCORE", "Value_GOAL", "Value_SHOTS"], "golf": ["Value_MOVES"], "bricks": ["Value_SCORE", "Value_GOAL", "Value_LIVES"], "sprites": ["Value_MOVES"], "rally": ["Value_MOVES"], "guard": ["Value_SCORE", "Value_GOAL", "Value_LIVES"], "maze": ["Value_MOVES"], "herd": ["Value_MOVES"], "lane": ["Value_SCORE", "Value_GOAL", "Value_LIVES"], "bumper": ["Value_SCORE", "Value_GOAL", "Value_BALLS"], "claw": ["Value_SCORE", "Value_GOAL", "Value_DROPS"], "pyramid": ["Value_MOVES"], "blend": ["Value_MOVES"], "bridges": ["Value_MOVES"], "dice": ["Value_MOVES"]}
    for id in NEW_IDS:
        main.seen_tutorials[id] = true
        main.launch(id)
        await _frames(4)
        var script_path: String = str(main.game_root.get_script().resource_path)
        if not _check(script_path.begins_with("res://scripts/games/") and main.game_id == id, "%s launches its own game" % id):
            return
        main.find_child("GameHudStats", true, false).refresh()
        var labels_ok: bool = _label(main, "HudTitle").text == main._game_name(id).to_upper()
        for key in shown[id]:
            labels_ok = labels_ok and _label(main, key) != null
        if not _check(labels_ok and (_label(main, "Value_SCORE") == null) == (id in ["lights", "pipes", "echo", "flood", "glide", "swap", "mirror", "runes", "trail", "blocks", "golf", "sprites", "rally", "maze", "herd", "pyramid", "blend", "bridges", "dice"]), "%s HUD shows %s" % [id, str(shown[id])]):
            return
        await _press(main, "HudPause")
        if not _check(main.game_root.process_mode == Node.PROCESS_MODE_DISABLED and main.find_child("PauseOverlay", true, false) != null, "%s can be paused" % id):
            return
        await _press(main, "PauseResume")
        if not _check(main.game_root.process_mode == Node.PROCESS_MODE_INHERIT, "%s can be resumed" % id):
            return
    # RESTART builds the same game again
    await _press(main, "HudPause")
    var old_id: int = main.game_root.get_instance_id()
    await _press(main, "PauseRestart")
    await _frames(2)
    if not _check(is_instance_valid(main.game_root) and main.game_root.get_instance_id() != old_id and main.game_id == "dice", "RESTART LEVEL restarts a registry game"):
        return

    # ---- results: a score game (Pulse Pop) ----
    main.launch("pulse")
    await _frames(3)
    var goal: int = LevelData.goal_score("pulse", 1)
    var three: int = int(LevelData.get_level("pulse", 1)["stars"]["three_score"])
    main.game_root.finished.emit("pulse", goal - 1, {"completed": false})
    await _frames(3)
    var r: Dictionary = main.observed_results.back()
    if not _check(not bool(r["passed"]) and Difficulty.level("pulse") == 1 and int(r["goal"]) == goal, "below the goal Pulse Pop is not cleared and the level stays"):
        return
    var coins_before: int = main.coins
    main.launch("pulse")
    await _frames(3)
    main.game_root.finished.emit("pulse", three, {"completed": true})
    await _frames(3)
    r = main.observed_results.back()
    if not _check(bool(r["passed"]) and int(r["stars"]) == 3 and Difficulty.level("pulse") == 2, "reaching the three-star score clears level 1 with 3 stars and unlocks level 2"):
        return
    if not _check(main.coins >= coins_before + LevelData.first_clear_coins("pulse", 1), "the first clear pays its level coins"):
        return
    if not _check(main._level_stat(main.level_stars, "pulse", "1") == 3 and main._level_stat(main.level_wins, "pulse", "1") == 1, "stars and the win are saved for level 1"):
        return

    # ---- results: a timing game with two stars (Stop the Clock) ----
    main.launch("clock")
    await _frames(3)
    var clock_goal: int = LevelData.goal_score("clock", 1)
    main.game_root.finished.emit("clock", clock_goal, {"completed": true})
    await _frames(3)
    r = main.observed_results.back()
    if not _check(bool(r["passed"]) and int(r["stars"]) == 2, "reaching only the goal in Stop the Clock earns 2 stars"):
        return

    # ---- results: puzzle games clear by solving, with stars from moves ----
    for id in ["lights", "pipes", "flood", "glide", "swap", "mirror", "runes", "trail", "blocks", "golf", "sprites", "rally", "maze", "herd", "pyramid", "blend", "bridges", "dice"]:
        var lv: Dictionary = LevelData.get_level(id, 1)
        var par: int = int(lv["params"]["par"])
        main.launch(id)
        await _frames(3)
        main.game_root.finished.emit(id, 100, {"completed": false, "moves": 50})
        await _frames(3)
        r = main.observed_results.back()
        if not _check(not bool(r["passed"]) and Difficulty.level(id) == 1, "%s: giving up is not a clear" % id):
            return
        main.launch(id)
        await _frames(3)
        main.game_root.finished.emit(id, 500, {"won": true, "completed": true, "moves": par, "par": par, "undos_used": 0})
        await _frames(3)
        r = main.observed_results.back()
        if not _check(bool(r["passed"]) and int(r["stars"]) == 3 and Difficulty.level(id) == 2, "%s: solving in par moves clears the level with 3 stars" % id):
            return
        main.launch(id)
        await _frames(3)
        var lv2: Dictionary = LevelData.get_level(id, 2)
        main.game_root.finished.emit(id, 300, {"won": true, "completed": true, "moves": int(lv2["stars"]["two_moves"]), "par": int(lv2["params"]["par"]), "undos_used": 0})
        await _frames(3)
        r = main.observed_results.back()
        if not _check(bool(r["passed"]) and int(r["stars"]) == 2, "%s: a slower solve earns 2 stars" % id):
            return

    # ---- results: Crystal Slicer (score game) ----
    main.launch("slicer")
    await _frames(3)
    var sl_goal: int = LevelData.goal_score("slicer", 1)
    var sl_three: int = int(LevelData.get_level("slicer", 1)["stars"]["three_score"])
    main.game_root.finished.emit("slicer", sl_goal - 1, {"completed": false})
    await _frames(3)
    r = main.observed_results.back()
    if not _check(not bool(r["passed"]) and Difficulty.level("slicer") == 1, "below the goal Crystal Slicer is not cleared"):
        return
    main.launch("slicer")
    await _frames(3)
    main.game_root.finished.emit("slicer", sl_three, {"completed": true})
    await _frames(3)
    r = main.observed_results.back()
    if not _check(bool(r["passed"]) and int(r["stars"]) == 3 and Difficulty.level("slicer") == 2, "the three-star score clears Crystal Slicer level 1 with 3 stars"):
        return

    # ---- results: Echo Tiles (stars from mistakes) ----
    main.launch("echo")
    await _frames(3)
    main.game_root.finished.emit("echo", 25, {"won": false, "completed": false, "moves": 4})
    await _frames(3)
    r = main.observed_results.back()
    if not _check(not bool(r["passed"]) and Difficulty.level("echo") == 1, "Echo Tiles: losing every life is not a clear"):
        return
    main.launch("echo")
    await _frames(3)
    main.game_root.finished.emit("echo", 210, {"won": true, "completed": true, "moves": 0, "undos_used": 0})
    await _frames(3)
    r = main.observed_results.back()
    if not _check(bool(r["passed"]) and int(r["stars"]) == 3 and Difficulty.level("echo") == 2, "Echo Tiles: no mistakes clears the level with 3 stars"):
        return
    main.launch("echo")
    await _frames(3)
    main.game_root.finished.emit("echo", 150, {"won": true, "completed": true, "moves": int(LevelData.get_level("echo", 2)["stars"]["two_moves"]), "undos_used": 0})
    await _frames(3)
    r = main.observed_results.back()
    if not _check(bool(r["passed"]) and int(r["stars"]) == 2, "Echo Tiles: a few mistakes earn 2 stars"):
        return

    # ---- results: the reflex and aiming score games ----
    for id in ["mender", "lift", "sorter", "flash", "orbit", "cove", "bricks", "guard", "lane", "bumper", "claw"]:
        var rg: int = LevelData.goal_score(id, 1)
        var r3: int = int(LevelData.get_level(id, 1)["stars"]["three_score"])
        main.launch(id)
        await _frames(3)
        main.game_root.finished.emit(id, rg - 1, {"completed": false})
        await _frames(3)
        r = main.observed_results.back()
        if not _check(not bool(r["passed"]) and Difficulty.level(id) == 1, "%s: below the goal is not a clear" % id):
            return
        main.launch(id)
        await _frames(3)
        main.game_root.finished.emit(id, r3, {"completed": true})
        await _frames(3)
        r = main.observed_results.back()
        if not _check(bool(r["passed"]) and int(r["stars"]) == 3 and Difficulty.level(id) == 2, "%s: the three-star score clears level 1 with 3 stars" % id):
            return

    # ---- the games appear in the Library's list ----
    var listed: Array = LibraryRules.browse(main.GAMES, "ALL", "", "MOST PLAYED", main._library_context())
    var listed_ids: Array = []
    for g in listed:
        listed_ids.append(str(g["id"]))
    var all_in := true
    for id in NEW_IDS:
        all_in = all_in and listed_ids.has(id)
    if not _check(all_in and listed.size() == 50, "the Library's ALL list holds all 50 games"):
        return
    var puzzle_ids: Array = []
    for g in LibraryRules.browse(main.GAMES, "PUZZLE", "", "MOST PLAYED", main._library_context()):
        puzzle_ids.append(str(g["id"]))
    if not _check(puzzle_ids.has("lights") and puzzle_ids.has("pipes") and puzzle_ids.has("echo") and puzzle_ids.has("flood") and puzzle_ids.has("glide") and puzzle_ids.has("swap") and puzzle_ids.has("mirror") and puzzle_ids.has("runes") and puzzle_ids.has("trail") and puzzle_ids.has("blocks") and puzzle_ids.has("golf") and puzzle_ids.has("sprites") and puzzle_ids.has("rally") and puzzle_ids.has("maze") and puzzle_ids.has("herd") and puzzle_ids.has("pyramid") and puzzle_ids.has("blend") and puzzle_ids.has("bridges") and puzzle_ids.has("dice") and not puzzle_ids.has("lane") and not puzzle_ids.has("bumper") and not puzzle_ids.has("claw") and not puzzle_ids.has("bricks") and not puzzle_ids.has("guard") and not puzzle_ids.has("pulse") and not puzzle_ids.has("slicer"), "the logic and memory games are PUZZLE games; Pulse Pop and Crystal Slicer are not"):
        return
    print("QA_ALL_PASS newgames_main")
    quit(0)
