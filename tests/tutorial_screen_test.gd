extends SceneTree
# Phase 52.2: the rewritten tutorial - page data, paging rules, the card itself, and how the app opens and closes it.
const Probe = preload("res://tests/reward_probe_main.gd")
const Rules = preload("res://scripts/tutorial_rules.gd")
const CardScript = preload("res://scripts/tutorial_panel.gd")

var closed_events: Array = []

func _initialize() -> void:
    # 73.0: this test starts games that are for sale, so it owns every game.
    load("res://scripts/main.gd").every_game_owned = true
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

func _on_closed(completed: bool) -> void:
    closed_events.append(completed)

func _button(node: Node, node_name: String) -> Button:
    return node.find_child(node_name, true, false) as Button

func _run() -> void:
    var directory := OS.get_user_data_dir().replace("\\", "/").to_lower()
    if not _check(directory.contains("phase_52_tutorial_sandbox"), "isolated user-data directory"):
        return
    var main = Probe.new()
    main.sound_enabled = false
    root.add_child(main)
    await _frames(3)

    # ---- data and rules ----
    var ids: Array = []
    for game in main.GAMES:
        ids.append(str(game["id"]))
    var problems: Array[String] = Rules.validate(ids)
    for problem in problems:
        print("QA_DETAIL " + problem)
    if not _check(problems.is_empty(), "every game (%d) has well-formed tutorial pages and nothing is left over" % ids.size()):
        return
    if not _check(Rules.validate(["fast", "no_such_game"]).size() >= 1 and Rules.validate(["fast"]).size() >= 1, "validation reports missing and extra tutorials"):
        return
    var unknown_pages: Array = Rules.pages("some_future_game")
    if not _check(unknown_pages.size() == 1 and not Rules.has("some_future_game") and not str(unknown_pages[0]["text"]).is_empty(), "an unknown game still gets one plain page"):
        return
    if not _check(Rules.clamp_page(-3, 3) == 0 and Rules.clamp_page(9, 3) == 2 and Rules.clamp_page(1, 0) == 0, "page numbers are clamped"):
        return
    var first: Dictionary = Rules.labels(0, 3)
    var middle: Dictionary = Rules.labels(1, 3)
    var last: Dictionary = Rules.labels(2, 3)
    var single: Dictionary = Rules.labels(0, 1)
    if not _check(first["next"] == "NEXT" and not first["show_back"] and first["show_skip"] and middle["show_back"] and last["next"] == "LET'S PLAY!" and not last["show_skip"] and single["next"] == "LET'S PLAY!" and not single["show_back"], "button labels per page"):
        return

    # ---- the card on its own ----
    var card = CardScript.new()
    root.add_child(card)
    card.setup({"id": "fast", "name": "Fast Fingers", "reduce_motion": false})
    card.finished.connect(_on_closed)
    await _frames(2)
    if not _check(card.page == 0 and card.page_total == 2 and _button(card, "TutorialBack").visible == false and _button(card, "TutorialSkip").visible and _button(card, "TutorialNext").text == "NEXT", "page 1: NEXT and SKIP, no BACK"):
        return
    card.next()
    await _frames(2)
    if not _check(card.page == 1 and _button(card, "TutorialBack").visible and not _button(card, "TutorialSkip").visible and _button(card, "TutorialNext").text == "LET'S PLAY!", "last page: BACK and LET'S PLAY!, no SKIP"):
        return
    card.back()
    if not _check(card.page == 0, "BACK returns to the first page"):
        return
    card.back()
    if not _check(card.page == 0, "BACK on the first page does nothing"):
        return
    card.next()
    card.next()
    card.next()
    card.skip()
    if not _check(closed_events == [true], "reaching the end closes the card once, as completed"):
        return
    var skipped = CardScript.new()
    root.add_child(skipped)
    skipped.setup({"id": "merge", "name": "Number Merge", "reduce_motion": true})
    skipped.finished.connect(_on_closed)
    closed_events.clear()
    skipped.skip()
    skipped.skip()
    skipped.next()
    if not _check(closed_events == [false], "SKIP closes the card once, as not completed"):
        return
    if not _check(skipped._text_label.modulate.a == 1.0, "with reduce motion the text is fully visible straight away"):
        return
    card.queue_free()
    skipped.queue_free()
    await _frames(3)

    # ---- inside the app ----
    main.seen_tutorials.clear()
    main.launch("pulse")
    await _frames(4)
    var overlay = main.tutorial_overlay
    if not _check(is_instance_valid(overlay) and overlay.game_id == "pulse" and main.game_root.process_mode == Node.PROCESS_MODE_DISABLED, "a new game opens its tutorial and freezes the game"):
        return
    if not _check(main.find_child("TutorialArt", true, false) != null, "the card shows the game's artwork"):
        return
    overlay.next()
    await _frames(2)
    if not _check(is_instance_valid(main.tutorial_overlay) and not bool(main.seen_tutorials.get("pulse", false)), "the tutorial stays open until the last page is done"):
        return
    overlay.next()
    await _frames(3)
    if not _check(main.tutorial_overlay == null and bool(main.seen_tutorials.get("pulse", false)) and main.game_root.process_mode == Node.PROCESS_MODE_INHERIT, "finishing marks it seen, closes the card and starts the game"):
        return
    main.launch("clock")
    await _frames(4)
    main.tutorial_overlay.skip()
    await _frames(3)
    if not _check(main.tutorial_overlay == null and bool(main.seen_tutorials.get("clock", false)) and main.game_root.process_mode == Node.PROCESS_MODE_INHERIT, "SKIP also marks it seen and starts the game"):
        return
    main.launch("clock")
    await _frames(4)
    if not _check(main.tutorial_overlay == null, "a game that was seen does not show its tutorial again"):
        return
    main._show_tutorial("clock")
    var first_card = main.tutorial_overlay
    main._show_tutorial("clock")
    await _frames(2)
    var cards: Array = []
    for child in main.get_children():
        if child.get_script() == CardScript and not child.is_queued_for_deletion():
            cards.append(child)
    if not _check(cards.size() == 1 and main.tutorial_overlay != first_card, "opening it twice never stacks two cards"):
        return
    main.tutorial_overlay.skip()
    await _frames(3)
    # every game's card can be built and closed
    for id in ids:
        main._show_tutorial(id)
        await _frames(1)
        if not _check(is_instance_valid(main.tutorial_overlay) and main.tutorial_overlay.page_total == Rules.page_count(id), "tutorial card builds for " + id):
            return
        main.tutorial_overlay.skip()
        await _frames(1)
    print("QA_ALL_PASS tutorial_screen")
    quit(0)
