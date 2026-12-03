extends SceneTree
# Phase 48: the in-game HUD - rules, the HUD bar, live stats, the pause menu, restart, help and quit.
const Probe = preload("res://tests/reward_probe_main.gd")
const Rules = preload("res://scripts/hud_rules.gd")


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

func _collect(node: Node, out: Array, type_name: String) -> void:
    if node.is_class(type_name):
        out.append(node)
    for child in node.get_children():
        _collect(child, out, type_name)

func _texts(node: Node) -> Array:
    var labels: Array = []
    var buttons: Array = []
    _collect(node, labels, "Label")
    _collect(node, buttons, "Button")
    var texts: Array = []
    for l in labels:
        texts.append(str((l as Label).text))
    for b in buttons:
        texts.append(str((b as Button).text))
    return texts

func _button(node: Node, text: String) -> Button:
    var buttons: Array = []
    _collect(node, buttons, "Button")
    for b in buttons:
        if (b as Button).text == text:
            return b
    return null

func _frames(n: int) -> void:
    for i in range(n):
        await process_frame

func _has(main: Node, needle: String) -> bool:
    for t in _texts(main):
        if str(t).contains(needle):
            return true
    return false

func _label(main: Node, node_name: String) -> Label:
    return main.find_child(node_name, true, false) as Label

func _press(main: Node, node_name: String) -> void:
    var b: Node = main.find_child(node_name, true, false)
    (b as Button).pressed.emit()
    await _frames(3)

func _count(main: Node, node_name: String) -> int:
    var found: Array = []
    _find_all(main, node_name, found)
    return found.size()

func _find_all(node: Node, node_name: String, out: Array) -> void:
    if node.name == node_name and not node.is_queued_for_deletion():
        out.append(node)
    for c in node.get_children():
        _find_all(c, node_name, out)

func _run() -> void:
    var directory := OS.get_user_data_dir().replace("\\", "/").to_lower()
    if not _check(directory.contains("phase_48_hud_sandbox"), "isolated user-data directory"):
        return

    # ---- rules ----
    var fast_labels := []
    for d in Rules.stat_defs("fast"):
        fast_labels.append(d["label"])
    var hopper_labels := []
    for d in Rules.stat_defs("hopper"):
        hopper_labels.append(d["label"])
    var sort_labels := []
    for d in Rules.stat_defs("sort"):
        sort_labels.append(d["label"])
    if not _check(fast_labels == ["SCORE", "TIME"] and hopper_labels == ["SCORE", "GOAL"] and sort_labels == ["MOVES"], "each game shows its own stats"):
        return
    var unknown: Array = Rules.stat_defs("some_future_game")
    if not _check(unknown.size() == 1 and unknown[0]["label"] == "SCORE", "an unknown (future) game gets a plain SCORE pill"):
        return
    var max_stats := 0
    for id in ["fast", "merge", "stack", "memory", "whack", "sort", "snake", "dots", "hopper", "rhythm", "dodge", "slide", "fruit", "bubble", "runner", "gems", "forge"]:
        max_stats = maxi(max_stats, Rules.stat_defs(id).size())
    if not _check(max_stats <= 3 and max_stats >= 1, "no game shows more than three stats"):
        return
    if not _check(Rules.value_text("int", 12) == "12" and Rules.value_text("int", 12.7) == "12" and Rules.value_text("time", 7.2) == "8 s" and Rules.value_text("time", -1.0) == "0 s" and Rules.value_text("goal", 0) == "—" and Rules.value_text("goal", 500) == "500" and Rules.value_text("pair", 2, 5) == "2 / 5", "value formatting"):
        return
    if not _check(Rules.level_line(4, 120) == "LEVEL 4  •  BEST 120" and Rules.pause_actions() == ["resume", "help", "restart", "quit"], "level line and pause actions"):
        return

    var main = Probe.new()
    main.sound_enabled = false
    root.add_child(main)
    await _frames(4)
    for id in ["fast", "hopper", "forge", "sort"]:
        main.seen_tutorials[id] = true

    # ---- the HUD bar on a score + timer game ----
    main.launch("fast")
    await _frames(4)
    if not _check(main.find_child("GameHud", true, false) != null and main.find_child("HudBack", true, false) != null and main.find_child("HudPause", true, false) != null, "the HUD has a back and a pause button"):
        return
    if not _check(_label(main, "HudTitle").text == main._game_name("fast").to_upper() and _label(main, "HudLevelLine").text.begins_with("LEVEL 1"), "the HUD shows the game name and level"):
        return
    if not _check(_label(main, "Value_SCORE") != null and _label(main, "Value_TIME") != null and _label(main, "Value_GOAL") == null, "Fast Fingers shows SCORE and TIME"):
        return
    main.game_root.score = 12
    main.game_root.time_left = 7.2
    (main.find_child("GameHudStats", true, false)).refresh()
    if not _check(_label(main, "Value_SCORE").text == "12" and _label(main, "Value_TIME").text == "8 s", "the HUD follows the game's score and time"):
        return

    # ---- pause / resume ----
    await _press(main, "HudPause")
    if not _check(main.find_child("PauseOverlay", true, false) != null and main.game_root.process_mode == Node.PROCESS_MODE_DISABLED and _has(main, "PAUSED"), "pausing freezes the game and shows the menu"):
        return
    await _press(main, "HudPause")
    if not _check(_count(main, "PauseOverlay") == 1, "pressing pause twice does not stack menus"):
        return
    await _press(main, "PauseResume")
    if not _check(main.game_root.process_mode == Node.PROCESS_MODE_INHERIT and main.pause_overlay == null and _count(main, "PauseOverlay") == 0, "RESUME unfreezes the game and closes the menu"):
        return

    # ---- help ----
    await _press(main, "HudPause")
    await _press(main, "PauseHelp")
    if not _check(main.pause_overlay == null and is_instance_valid(main.tutorial_overlay) and _has(main, "HOW TO PLAY"), "HOW TO PLAY from the pause menu reopens the tutorial"):
        return
    main.tutorial_overlay.skip()
    await _frames(3)
    if not _check(main.game_root.process_mode == Node.PROCESS_MODE_INHERIT, "closing the tutorial resumes the game"):
        return

    # ---- restart ----
    var old_id: int = main.game_root.get_instance_id()
    await _press(main, "HudPause")
    await _press(main, "PauseRestart")
    await _frames(2)
    if not _check(is_instance_valid(main.game_root) and main.game_root.get_instance_id() != old_id and main.find_child("PauseOverlay", true, false) == null and main.find_child("GameHud", true, false) != null, "RESTART LEVEL starts a fresh game with a fresh HUD"):
        return

    # ---- other games ----
    main.launch("hopper")
    await _frames(4)
    (main.find_child("GameHudStats", true, false)).refresh()
    if not _check(_label(main, "Value_GOAL") != null and _label(main, "Value_GOAL").text != "—" and _label(main, "Value_SCORE") != null, "Sky Hopper shows SCORE and its level GOAL"):
        return
    main.launch("forge")
    await _frames(4)
    if not _check(_label(main, "Value_STRIKES") != null and _label(main, "Value_STRIKES").text.contains(" / "), "Forge Master shows STRIKES as done / needed"):
        return
    main.launch("sort")
    await _frames(4)
    if not _check(_label(main, "Value_MOVES") != null and _label(main, "Value_SCORE") == null, "Color Sort shows only MOVES"):
        return

    # ---- back and quit ----
    await _press(main, "HudBack")
    if not _check(main.current_tab == "home" and main.find_child("GameHud", true, false) == null, "the back button returns home"):
        return
    main.launch("fast")
    await _frames(4)
    await _press(main, "HudPause")
    await _press(main, "PauseQuit")
    if not _check(main.current_tab == "home" and main.pause_overlay == null, "QUIT TO LOBBY returns home and clears the pause menu"):
        return
    print("QA_ALL_PASS hud_screen")
    quit(0)

func _button_named(main: Node, text: String) -> Button:
    return _button(main, text)
