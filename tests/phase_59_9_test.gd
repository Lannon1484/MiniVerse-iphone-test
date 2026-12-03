extends SceneTree
# Phase 59.9: text is big enough to read on a phone, everything still fits, and the play areas keep their size.
# Every check runs, so one failure does not hide the others. Run through RUN_TESTS.bat (sandboxed user data).
const Probe = preload("res://tests/reward_probe_main.gd")
const Difficulty = preload("res://scripts/difficulty.gd")
const TutorialRules = preload("res://scripts/tutorial_rules.gd")
const MIN_SIZE := 22
const SCREEN := Vector2(720, 1280)
# Level 45 play-area heights from 59.8, for games whose speed or physics depends on them.
const AREAS := {"fast": 643, "stack": 575, "rhythm": 561, "dodge": 628, "fruit": 636, "runner": 655, "hopper": 589,
    "lift": 743, "mender": 718, "slicer": 718, "pulse": 718, "sorter": 636}
var failures := 0
var main
var small := {}

func _initialize() -> void:
    # 73.0: this test starts games that are for sale, so it owns every game.
    load("res://scripts/main.gd").every_game_owned = true
    create_timer(150.0).timeout.connect(_watchdog)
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

func _find_small(node: Node, screen: String) -> void:
    if node is CanvasItem and not (node as CanvasItem).is_visible_in_tree():
        return
    var text := ""
    if node is Label:
        text = (node as Label).text
    elif node is Button:
        text = (node as Button).text
    elif node is LineEdit:
        text = (node as LineEdit).placeholder_text + (node as LineEdit).text
    if text.strip_edges() != "" and (node as Control).get_theme_font_size("font_size") < MIN_SIZE:
        small["%s '%s' %d" % [screen, text.replace("\n", " ").left(24), (node as Control).get_theme_font_size("font_size")]] = true
    for child in node.get_children():
        _find_small(child, screen)

# The bottom of the lowest visible button or label, including ones that hang out of their game.
func _lowest(node: Node) -> float:
    if node is CanvasItem and not (node as CanvasItem).is_visible_in_tree():
        return 0.0
    var low := 0.0
    if node is Button or node is Label:
        low = (node as Control).get_global_rect().end.y
    for child in node.get_children():
        low = maxf(low, _lowest(child))
    return low

func _run() -> void:
    var directory := OS.get_user_data_dir().replace("\\", "/").to_lower()
    if not directory.contains("phase_59_9_sandbox"):
        print("QA_FAIL not an isolated user-data directory; refusing to run")
        quit(2)
        return
    main = Probe.new()
    main.sound_enabled = false
    main.coins = 12480
    root.add_child(main)
    main.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    await _frames(6)
    for game in main.GAMES:
        main.seen_tutorials[game.id] = true
    if ResourceLoader.exists("res://scripts/text_size.gd"):
        var sizes = load("res://scripts/text_size.gd")
        var ordered := true
        for size in range(8, 60):
            ordered = ordered and sizes.px(size) >= MIN_SIZE and sizes.px(size) >= size and sizes.px(size + 1) >= sizes.px(size)
        _check(ordered and sizes.px(30) == 30 and sizes.px(54) == 54, "sizes never shrink, keep their order, start at %d and leave large text alone" % MIN_SIZE)
    else:
        _check(false, "one shared place sets the text size")
    await _menus()
    await _tutorials()
    await _games()
    main.queue_free()
    await _frames(6)
    if failures > 0:
        print("QA_RESULT=FAIL %d checks failed" % failures)
        quit(2)
    else:
        print("QA_RESULT=PASS phase 59.9 checks")
        quit(0)

func _menus() -> void:
    var wide: Array = []
    var screens := {
        "home": main.home, "library": main.library, "game page": main.library_game_page.bind("dice"), "earn": main._rewards_hub,
        "shop": main.shop, "favorites": main.favorites if main.has_method("favorites") else main.home,
        "achievements": main.achievements, "history": main.daily_game_history, "weekly": main.weekly_challenges, "missions": main.daily_missions,
        "results puzzle": main._results_page.bind("dice", 500, 45, true, 66, 3, 1, 1, true),
        "results score": main._results_page.bind("fast", 120, 25, false, 36, 1, 1, 300, false),
    }
    for section in ["general", "look", "data", "about"]:
        screens["settings " + section] = main._settings_page.bind(section)
    small.clear()
    for screen in screens:
        screens[screen].call()
        await _frames(5)
        _find_small(main, screen)
        if main.content.get_combined_minimum_size().x > main.lobby_scroll.size.x + 1.0:
            wide.append(screen)
    _check(small.is_empty(), "menus: no text is smaller than %d (%d are): %s" % [MIN_SIZE, small.size(), small.keys().slice(0, 4)])
    _check(wide.is_empty(), "menus: nothing is wider than the screen: %s" % [wide])

func _tutorials() -> void:
    var bad: Array = []
    var narrow: Array = []
    main.launch("dice")
    await _frames(4)
    for game in main.GAMES:
        var id: String = str(game.id)
        main._show_tutorial(id)
        await _frames(2)
        var panel = main.tutorial_overlay
        for page in range(TutorialRules.pages(id).size()):
            panel._show_page(page)
            await _frames(2)
            var card: Control = panel._skip_button.get_parent().get_parent().get_parent()
            var rect := card.get_global_rect()
            if rect.position.x < 0.0 or rect.position.y < 0.0 or rect.end.x > SCREEN.x or rect.end.y > SCREEN.y:
                bad.append("%s page %d" % [id, page + 1])
            if rect.size.x < 600.0 or panel._text_label.get_theme_font_size("font_size") < 28:
                narrow.append(id)
        main._dismiss_tutorial(id)
        await _frames(1)
    _check(bad.is_empty(), "tutorials: every page of all %d games fits on screen: %s" % [main.GAMES.size(), bad])
    _check(narrow.is_empty(), "tutorials: the card is wide and its text is large (%d are not)" % narrow.size())
    var words := ""
    for page in TutorialRules.pages("dice"):
        words += str(page["text"]).to_lower()
    _check(words.contains("red") and words.contains("blue") and words.contains("green") and not words.contains("small ones"), "Dice Quest's tutorial explains the die's colours")
    main._pause_game()
    await _frames(3)
    small.clear()
    _find_small(main.pause_overlay, "pause")
    _check(small.is_empty() and main.find_child("PauseResume", true, false).size.x >= 400.0, "the pause menu is wide and easy to read: %s" % [small.keys()])
    main._close_pause()

func _games() -> void:
    small.clear()
    var hidden: Array = []
    var moved: Array = []
    var tight: Array = []
    for game_info in main.GAMES:
        var id: String = str(game_info.id)
        for level in [1, 45, 50]:
            main.home()
            await _frames(2)
            main.game_id = id
            Difficulty.set_retry_level(id, level)
            main.launch(id)
            await _frames(6)
            var game = main.game_root
            _find_small(main, id)
            var over: float = _lowest(game) - main.lobby_scroll.get_global_rect().end.y
            if over > 1.0:
                hidden.append("%s L%d by %.0f px" % [id, level, over])
            if level == 45 and AREAS.has(id):
                var play = game.field if "field" in game else (game.arena if "arena" in game else game.area)
                if absf(play.size.y - float(AREAS[id])) > 20.0:
                    moved.append("%s %.0f, was %d" % [id, play.size.y, AREAS[id]])
            if id == "dice":
                # The longest counter in the game, with big numbers.
                var line := "ROLLS 888     BEST 88     RED = TOP   BLUE = NORTH   GREEN = EAST"
                var fitted: Array = game._fit_status(line, 17) if game.has_method("_fit_status") else [line, 17]
                var width: float = ThemeDB.fallback_font.get_string_size(fitted[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fitted[1]).x
                if width > game.field.size.x or int(fitted[1]) < 20:
                    tight.append("size %d, width %.0f of %.0f" % [fitted[1], width, game.field.size.x])
    _check(small.is_empty(), "games: no label or button is smaller than %d (%d are): %s" % [MIN_SIZE, small.size(), small.keys().slice(0, 4)])
    _check(hidden.is_empty(), "games: every button and label is above the bottom menu: %s" % [hidden])
    _check(moved.is_empty(), "games: play areas stay within 20 px of 59.8: %s" % [moved])
    _check(tight.is_empty(), "games: the longest counter fits and is at least size 20: %s" % [tight])
