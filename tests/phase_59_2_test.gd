extends SceneTree
# Phase 59.2: regression checks for the weekly key, pause-safe delays, late ad answers and display fixes.
# Every check runs, so one failure does not hide the others. Run through RUN_TESTS.bat (sandboxed user data).
const Probe = preload("res://tests/reward_probe_main.gd")
const LevelData = preload("res://scripts/level_data.gd")
const Difficulty = preload("res://scripts/difficulty.gd")
var failures := 0

# Answers when the test says so, like a real ad network.
class LateAds extends RefCounted:
    var pending: Callable
    func name() -> String:
        return "late ads"
    func show_rewarded(_placement: String, done: Callable) -> void:
        pending = done

func _initialize() -> void:
    # 73.0: this test starts games that are for sale, so it owns every game.
    load("res://scripts/main.gd").every_game_owned = true
    create_timer(120.0).timeout.connect(_watchdog)
    call_deferred("_run")

func _watchdog() -> void:
    print("QA_FAIL watchdog: the test did not finish (look for SCRIPT ERROR above)")
    quit(3)

func _check(ok: bool, message: String) -> void:
    if ok:
        print("QA_PASS " + message)
    else:
        failures += 1
        print("QA_FAIL " + message)

func _frames(n: int) -> void:
    for i in range(n):
        await process_frame

func _label_text(node: Node) -> String:
    var text := ""
    if node is Label:
        text += (node as Label).text + "|"
    for child in node.get_children():
        if not child.is_queued_for_deletion():
            text += _label_text(child)
    return text

func _open(main, id: String):
    main.seen_tutorials[id] = true
    main.launch(id)
    await _frames(8)
    return main.game_root

func _run() -> void:
    var directory := OS.get_user_data_dir().replace("\\", "/").to_lower()
    if not directory.contains("phase_59_2_sandbox"):
        print("QA_FAIL not an isolated user-data directory; refusing to run")
        quit(2)
        return
    var main = Probe.new()
    main.sound_enabled = false
    root.add_child(main)
    await _frames(4)
    await _weekly(main)
    await _memory(main)
    await _sort_and_stack(main)
    await _late_ad(main)
    await _display(main)
    main.queue_free()
    await _frames(6)
    if failures > 0:
        print("QA_RESULT=FAIL %d checks failed" % failures)
        quit(2)
    else:
        print("QA_RESULT=PASS phase 59.2 checks")
        quit(0)

func _weekly(main) -> void:
    if not main.has_method("_monday_of") or not main.has_method("_same_week_key"):
        _check(false, "weekly key is worked out from the calendar date alone")
        return
    var cases := {
        "2026-11-23": "2026-11-23", "2026-11-28": "2026-11-23", "2026-11-29": "2026-11-23", "2026-11-30": "2026-11-30",
        "2027-01-01": "2026-12-28", "2027-01-03": "2026-12-28", "2027-01-04": "2027-01-04",
        "2028-02-29": "2028-02-28", "2026-03-08": "2026-03-02", "2026-11-01": "2026-10-26"
    }
    for day in cases:
        _check(main._monday_of(day) == cases[day], "week of %s starts on Monday %s" % [day, cases[day]])
    var period: String = main._weekly_period_key()
    _check(period == main._monday_of(Time.get_date_string_from_system()), "the live key matches the local date")
    _check(main._monday_of(period) == period, "the live key is a Monday")

    var noon: int = int(Time.get_unix_time_from_datetime_string(period + "T12:00:00"))
    for offset in [-1, 0, 1]:
        main.weekly_key = Time.get_date_string_from_unix_time(noon + offset * 86400)
        main.weekly_progress = {"rounds": 14}
        main.weekly_claimed = {"wins": true}
        main.weekly_games = {"fast": true}
        main._save()
        var again = Probe.new()
        again._load_save()
        _check(again.weekly_key == period and int(again.weekly_progress.get("rounds", 0)) == 14 and again.weekly_claimed.has("wins") and again.weekly_games.has("fast"), "a save with the key %+d day keeps its progress and claims" % offset)
        again.free()
    for offset in [-8, -7, -6, 6, 7, 8]:
        main.weekly_key = Time.get_date_string_from_unix_time(noon + offset * 86400)
        main.weekly_progress = {"rounds": 14}
        main.weekly_claimed = {"wins": true}
        main._weekly_reset_if_needed()
        _check(main.weekly_key == period and main.weekly_progress.is_empty() and main.weekly_claimed.is_empty(), "a key %+d days away is another week and resets" % offset)
    main.weekly_key = ""
    main._weekly_reset_if_needed()
    _check(main.weekly_key == period, "a new save gets the current week")

func _memory(main) -> void:
    var preview: float = float(LevelData.get_level("memory", 1)["params"]["preview_seconds"])
    main.seen_tutorials.erase("memory")
    main.launch("memory")
    await _frames(4)
    var game = main.game_root
    await create_timer(preview + 0.8).timeout
    _check(is_instance_valid(main.tutorial_overlay) and game.lock_board, "memory: the preview waits for the tutorial")
    _check(game.grid.modulate.a == 0.0, "memory: cards are hidden behind the tutorial")
    main._dismiss_tutorial("memory")
    await _frames(4)
    _check(game.lock_board and game.grid.modulate.a == 1.0, "memory: the cards are shown for the preview after the tutorial")
    main._pause_game()
    await create_timer(preview + 0.8).timeout
    _check(game.lock_board and game.grid.modulate.a == 0.0, "memory: pausing stops the preview and hides the cards")
    main._resume_game()
    await create_timer(preview + 0.5).timeout
    _check(not game.lock_board and game.grid.modulate.a == 1.0, "memory: play starts once the preview has really run")

func _sort_and_stack(main) -> void:
    var sort = await _open(main, "sort")
    var poured := false
    for a in range(sort.tubes.size()):
        for b in range(sort.tubes.size()):
            if not poured and a != b and not sort.tubes[a].is_empty() and sort.SortRules.can_pour(sort.tubes, a, b):
                sort._pick(a)
                sort._pick(b)
                poured = true
    main._pause_game()
    await create_timer(0.9).timeout
    _check(poured and sort.animating, "sort: a pour waits while paused")
    main._resume_game()
    await create_timer(0.9).timeout
    _check(not sort.animating, "sort: the pour finishes after resuming")

    var stack = await _open(main, "stack")
    main.observed_results.clear()
    stack._end_round("test", false)
    main._pause_game()
    await create_timer(1.4).timeout
    _check(main.observed_results.is_empty(), "stack: results wait while paused")
    main._resume_game()
    await create_timer(1.4).timeout
    _check(main.observed_results.size() == 1, "stack: the result is reported once after resuming")

    stack = await _open(main, "stack")
    main.observed_results.clear()
    stack._end_round("test", false)
    main.home()
    await create_timer(1.4).timeout
    _check(main.observed_results.is_empty(), "stack: leaving during the fall reports nothing")

func _late_ad(main) -> void:
    var late := LateAds.new()
    var old_ads = main.billing.ads
    main.billing.ads = late
    for leave in [true, false]:
        for completed in [true, false]:
            main.ad_state = {}
            main.coins = 100
            main._results_page("fast", 100, 40, false, 10, 3, 1, 50, true)
            await _frames(4)
            var button: Button = main.find_child("ResultAdButton", true, false)
            button.pressed.emit()
            if leave:
                main.home()
                await _frames(4)
            late.pending.call({"ok": true, "completed": completed})
            await _frames(2)
            var where: String = "after leaving" if leave else "on the results screen"
            _check(main.coins == (140 if completed else 100), "late ad %s, %s: correct coins" % [where, "watched" if completed else "closed early"])
            if completed:
                _check(main.lobby_wallet_label.text == "140", "late ad %s: the coin total on screen is updated" % where)
                var again = Probe.new()
                again._load_save()
                _check(again.coins == 140 and int(again.ad_state.get("count", 0)) == 1, "late ad %s: coins and ad count are saved" % where)
                again.free()
    late.pending = Callable()
    main.billing.ads = old_ads

func _display(main) -> void:
    main.daily_feature_history = {"2026-11-28": {"game": "fast", "attempts": 2, "best": 30, "completed": true}}
    main.daily_game_history()
    await _frames(3)
    _check(not _label_text(main).contains("\\n"), "daily history shows no literal \\n")
    main.level_rounds = {"fast": {"1": 2, "2": 1}}
    main.level_records_page()
    await _frames(3)
    _check(not _label_text(main).contains("\\n"), "level records show no literal \\n")
    main._settings_page("about")
    await _frames(3)
    var version: String = str(ProjectSettings.get_setting("application/config/version", ""))
    _check(version != "" and _label_text(main).contains("Version " + version), "About shows a version number")
    _check(str(main.PROFILE_TITLES.back()["requirement"]).contains(str(main.GAMES.size())), "the master title names the real number of games")
    main.home()
    await _frames(4)
    var gear: Control = main.find_child("HeaderSettings", true, false)
    if gear == null:
        _check(false, "the header settings button is square and clear of the coins")
    else:
        _check(absf(gear.size.x - gear.size.y) < 2.0 and gear.global_position.x - main.lobby_wallet_label.get_global_rect().end.x >= 10.0, "the header settings button is square and clear of the coins")
    var forge = await _open(main, "forge")
    _check(forge.find_child("ForgeShade", false, false) != null or forge.get_children().any(func(c): return c.name == &"ForgeShade"), "forge text has a dark background")

    var too_small := 0
    var outside: Array = []
    var smallest := 1000.0
    for level in range(1, 51):
        Difficulty.set_retry_level("blocks", level)
        var game = await _open(main, "blocks")
        if not game.has_method("tray_cell"):
            _check(false, "block fit pieces scale to the space")
            return
        var size: float = game.tray_cell()
        smallest = minf(smallest, size)
        if size < 28.0:
            too_small += 1
        for slot in game.tray_slots():
            var r: Rect2 = slot["rect"]
            if r.end.x > game.field.size.x or r.end.y > game.field.size.y - 30.0:
                outside.append(level)
                break
    Difficulty.clear_retry_level("blocks")
    print("QA_INFO block fit: smallest tray square %.0f px, %d of 50 levels under 28 px, outside: %s" % [smallest, too_small, outside])
    _check(smallest > 20.0 and outside.is_empty(), "block fit pieces are bigger than before and stay on screen on all 50 levels")
