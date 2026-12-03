extends SceneTree
# Phase 72.3: swiping over a game card scrolls the page. It used to open the game, because the page moved with the
# finger, so the finger was still over the button when it lifted. Taps still work.
# Fingers are pretend touches sent through Godot's input, like a phone's.
# Every check runs, so one failure does not hide the others.
# Run through RUN_TESTS.bat (sandboxed user data).
const Main = preload("res://scripts/main.gd")
const SETTLE := 8
var failures := 0
var main
var next_touch := 0


func _initialize() -> void:
    # 73.0: the PLAY buttons on screen belong to games that are for sale, so this test owns every game.
    load("res://scripts/main.gd").every_game_owned = true
    create_timer(90.0).timeout.connect(_watchdog)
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

func _touch(at: Vector2, pressed: bool) -> void:
    var touch := InputEventScreenTouch.new()
    touch.index = 0
    touch.position = at
    touch.pressed = pressed
    Input.parse_input_event(touch)
    await _frames(2)

# A finger goes down, moves by `by` in steps, then lifts.
func _swipe(at: Vector2, by: Vector2, steps: int = 6) -> void:
    await _touch(at, true)
    var now := at
    for i in range(steps):
        var step := by / steps
        now += step
        var drag := InputEventScreenDrag.new()
        drag.index = 0
        drag.position = now
        drag.relative = step
        Input.parse_input_event(drag)
        await _frames(1)
    await _touch(now, false)
    await _frames(3)

func _tap(at: Vector2) -> void:
    await _swipe(at, Vector2.ZERO, 0)

func _library() -> void:
    main.library_query = ""
    main.library()
    await _frames(SETTLE)
    main.lobby_scroll.scroll_vertical = 0
    await _frames(2)

func _card_picture() -> TextureButton:
    for node in main.content.find_children("*", "TextureButton", true, false):
        if not node.is_queued_for_deletion() and node.is_visible_in_tree() and node.get_global_rect().get_center().y > 500 and node.get_global_rect().get_center().y < 1000:
            return node
    return null

func _play_button() -> Button:
    for node in main.content.find_children("*", "Button", true, false):
        if not node.is_queued_for_deletion() and (node as Button).text == "▶ PLAY" and node.get_global_rect().get_center().y > 500 and node.get_global_rect().get_center().y < 1100:
            return node
    return null

func _on_library() -> bool:
    return main.current_tab == "games" and main.library_detail_id == "" and not is_instance_valid(main.game_root)

func _run() -> void:
    var directory := OS.get_user_data_dir().replace("\\", "/").to_lower()
    if not directory.contains("phase_72_3_sandbox"):
        print("QA_FAIL not an isolated user-data directory; refusing to run")
        quit(2)
        return
    root.size = Vector2i(720, 1280)
    main = Main.new()
    main.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_child(main)
    await _frames(4)
    main.sound_enabled = false

    # Swiping up from a game's picture scrolls, and doesn't open it.
    await _library()
    var picture := _card_picture()
    _check(picture != null, "the Games page has game pictures to swipe over")
    if picture != null:
        var before: int = main.lobby_scroll.scroll_vertical
        await _swipe(picture.get_global_rect().get_center(), Vector2(0, -200))
        _check(_on_library(), "swiping up from a game's picture doesn't open the game (%s, %s)" % [main.current_tab, main.library_detail_id])
        _check(main.lobby_scroll.scroll_vertical - before >= 150, "and it scrolls the page (%d)" % (main.lobby_scroll.scroll_vertical - before))

    # Swiping from PLAY doesn't start the game.
    await _library()
    var play := _play_button()
    _check(play != null, "the Games page has PLAY buttons to swipe over")
    if play != null:
        await _swipe(play.get_global_rect().get_center(), Vector2(0, -160))
        _check(_on_library(), "swiping from PLAY doesn't start the game")

    # Swiping down, and sideways a little, are scrolls too.
    await _library()
    main.lobby_scroll.scroll_vertical = 400
    await _frames(2)
    picture = _card_picture()
    if picture != null:
        await _swipe(picture.get_global_rect().get_center(), Vector2(30, 120))
        _check(_on_library(), "swiping down over a game doesn't open it either")

    # A tap still opens a game's page, and a tap on PLAY still starts it, even if the finger wobbles a little.
    await _library()
    picture = _card_picture()
    if picture != null:
        await _swipe(picture.get_global_rect().get_center(), Vector2(4, 6), 2)
        _check(main.library_detail_id != "", "a tap on a game's picture still opens its page, even with a small wobble")
    await _library()
    play = _play_button()
    if play != null:
        await _tap(play.get_global_rect().get_center())
        _check(is_instance_valid(main.game_root) or main.current_tab != "games", "a tap on PLAY still starts the game")

    # The same goes for other pages: a swipe on Home's buttons scrolls.
    main.home()
    await _frames(SETTLE)
    main.lobby_scroll.scroll_vertical = 0
    await _frames(2)
    var tiles: Array = main.content.find_children("*", "TextureButton", true, false).filter(func(b): return b.is_visible_in_tree() and b.get_global_rect().get_center().y > 400 and b.get_global_rect().get_center().y < 1000)
    if not tiles.is_empty():
        await _swipe(tiles[0].get_global_rect().get_center(), Vector2(0, -200))
        _check(main.current_tab == "home", "swiping over Home's buttons scrolls instead of opening them (%s)" % main.current_tab)

    # A mouse on a computer is unaffected: a click opens the game's page.
    await _library()
    picture = _card_picture()
    if picture != null:
        var at := picture.get_global_rect().get_center()
        for pressed in [true, false]:
            var click := InputEventMouseButton.new()
            click.button_index = MOUSE_BUTTON_LEFT
            click.pressed = pressed
            click.position = at
            click.global_position = at
            Input.parse_input_event(click)
            await _frames(2)
        await _frames(3)
        _check(main.library_detail_id != "", "a mouse click still opens a game's page")

    print("QA_RESULT=%s failures=%d" % ["PASS" if failures == 0 else "FAIL", failures])
    quit(0 if failures == 0 else 1)
