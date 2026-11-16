extends SceneTree
# Phase 47: the redesigned results screen - rules, hero card, stars, goal meter, action buttons first, notices.
const Probe = preload("res://tests/reward_probe_main.gd")
const Rules = preload("res://scripts/results_rules.gd")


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

func _node_index(main: Node, node_name: String) -> int:
    var n: Node = main.find_child(node_name, true, false)
    if n == null:
        return -1
    # climb to the direct child of the page content
    while n.get_parent() != main.content and n.get_parent() != null:
        n = n.get_parent()
    return n.get_index()

func _run() -> void:
    var directory := OS.get_user_data_dir().replace("\\", "/").to_lower()
    if not _check(directory.contains("phase_47_results_sandbox"), "isolated user-data directory"):
        return

    # ---- rules ----
    if not _check(Rules.headline(true) == "VICTORY!" and Rules.headline(false) == "KEEP GOING!", "headlines"):
        return
    if not _check(Rules.subtitle(3, true) == "Level 3  •  Goal reached!" and Rules.subtitle(3, false).contains("retry"), "subtitles"):
        return
    if not _check(not Rules.has_goal_meter("memory") and not Rules.has_goal_meter("sort") and not Rules.has_goal_meter("dots") and Rules.has_goal_meter("fast"), "puzzle games have no goal meter"):
        return
    if not _check(Rules.goal_percent(250, 500) == 50 and Rules.goal_percent(750, 500) == 150 and Rules.goal_percent(5, 0) == 500, "goal percent (goal 0 never divides by zero)"):
        return
    if not _check(Rules.meter_value(750, 500) == 100.0 and Rules.meter_value(250, 500) == 50.0 and Rules.meter_value(-5, 500) == 0.0, "the meter stays between 0 and 100"):
        return
    if not _check(Rules.star_earned(0, 2) and Rules.star_earned(1, 2) and not Rules.star_earned(2, 2) and not Rules.star_earned(0, 0), "stars earned"):
        return
    if not _check(Rules.actions(true, "fast") == ["next", "retry", "home"] and Rules.actions(false, "fast") == ["retry", "home"] and Rules.actions(true, "rhythm") == ["next", "song", "retry", "home"] and Rules.actions(false, "rhythm") == ["retry", "home"], "action buttons per outcome"):
        return

    var main = Probe.new()
    main.sound_enabled = false
    root.add_child(main)
    await _frames(4)

    # ---- a win with three stars, a record, a level-up and an achievement ----
    main.level_up_notice = "LEVEL UP! test"
    main.achievement_new.clear()
    main.achievement_new.append("First Steps")
    main._results_page("fast", 520, 40, true, 45, 3, 4, 500, true)
    await _frames(3)
    if not _check(main.find_child("ResultHero", true, false) != null and _has(main, "VICTORY!") and main.find_child("BestChip", true, false) != null, "a win shows the hero card, VICTORY! and the personal-best chip"):
        return
    var filled := 0
    for i in range(3):
        var star: TextureRect = main.find_child("ResultStar_%d" % i, true, false)
        if star != null and str(star.texture.resource_path).contains("star_filled"):
            filled += 1
    if not _check(filled == 3, "three filled stars"):
        return
    if not _check(_has(main, "SCORE  520  /  GOAL 500") and main.find_child("GoalMeter", true, false) != null and _has(main, "104% of level goal"), "score, goal and goal meter"):
        return
    if not _check(_has(main, "+40") and _has(main, "+45 XP") and main.find_child("ResultRewards", true, false) != null, "coin and XP rewards are shown"):
        return
    if not _check(main.find_child("NextButton", true, false) != null and main.find_child("RetryButton", true, false) != null and main.find_child("HomeButton", true, false) != null and _has(main, "RETRY LEVEL 4"), "NEXT LEVEL, RETRY and HOME buttons"):
        return
    var next_index: int = _node_index(main, "NextButton")
    var hero_index: int = _node_index(main, "ResultHero")
    if not _check(hero_index >= 0 and next_index == hero_index + 1, "the action buttons come right after the hero card"):
        return
    if not _check(_has(main, "NEW PLAYER LEVEL!") and _has(main, "NEW ACHIEVEMENT!") and main.level_up_notice == "", "notices appear as cards and are used up"):
        return
    if not _check(_node_index(main, "HomeButton") < main.content.get_child_count() - 1, "notice cards come after the buttons"):
        return

    # ---- a miss on a puzzle game ----
    main.achievement_new.clear()
    main._results_page("memory", 3, 5, false, 6, 1, 2, 10, false)
    await _frames(3)
    if not _check(_has(main, "KEEP GOING!") and main.find_child("BestChip", true, false) == null and main.find_child("GoalMeter", true, false) == null and main.find_child("NextButton", true, false) == null, "a miss: KEEP GOING!, no best chip, no meter (puzzle), no NEXT LEVEL"):
        return
    var first: TextureRect = main.find_child("ResultStar_0", true, false)
    var second: TextureRect = main.find_child("ResultStar_1", true, false)
    if not _check(str(first.texture.resource_path).contains("star_filled") and str(second.texture.resource_path).contains("star_empty"), "one filled star and two empty ones"):
        return
    if not _check(_has(main, "RETRY LEVEL 2") and main.find_child("HomeButton", true, false) != null, "retry and home are offered after a miss"):
        return

    # ---- challenge alert ----
    main.challenge_ready_notice = "2 challenge rewards are ready."
    main._results_page("fast", 100, 10, false, 10, 1, 1, 100, true)
    await _frames(3)
    var collect: Button = main.find_child("CollectButton", true, false)
    if not _check(collect != null and _has(main, "CHALLENGE REWARD READY!") and main.challenge_ready_notice == "", "a challenge alert has a COLLECT REWARDS button and is used up"):
        return
    collect.pressed.emit()
    await _frames(3)
    if not _check(main.current_tab == "rewards", "COLLECT REWARDS opens the Earn tab"):
        return

    # ---- reduce motion ----
    main.reduce_motion = true
    main._results_page("fast", 500, 40, false, 45, 2, 5, 500, true)
    await _frames(3)
    if not _check(main.find_child("ResultHero", true, false) != null and (main.find_child("ResultHero", true, false) as Control).modulate.a == 1.0, "with reduce motion the hero is fully visible straight away"):
        return
    main.reduce_motion = false

    # ---- home button ----
    (main.find_child("HomeButton", true, false) as Button).pressed.emit()
    await _frames(3)
    if not _check(main.current_tab == "home", "BACK TO MINIVERSE goes home"):
        return
    print("QA_ALL_PASS results_screen")
    quit(0)
