extends SceneTree
# Phase 72.1: CLEAR in the game search works on phones. A tap on it used to close the keyboard, which moved the page
# under the finger, so the game got the tap in the wrong place. Now the web page catches the tap on CLEAR and tells the
# game. This covers the game's side and the page code. Only a real phone can show the whole thing.
# Every check runs, so one failure does not hide the others.
# Run through RUN_TESTS.bat (sandboxed user data).
const Main = preload("res://scripts/main.gd")
const PhoneTyping = preload("res://scripts/phone_typing.gd")
const TYPING := "res://scripts/phone_typing.gd"
var failures := 0
var main


func _initialize() -> void:
    create_timer(60.0).timeout.connect(_watchdog)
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

func _search() -> LineEdit:
    var fields: Array = main.content.find_children("*", "LineEdit", true, false).filter(func(f): return not f.is_queued_for_deletion())
    return fields[0] if not fields.is_empty() else null

func _typing(field: LineEdit):
    for child in field.get_children():
        if child.get_script() != null and child.get_script().resource_path == TYPING:
            return child
    return null

func _shares(area: Rect2) -> Rect2:
    return Rect2(area.position / Vector2(720, 1280), area.size / Vector2(720, 1280))

func _close(a: Rect2, b: Rect2) -> bool:
    return a.position.distance_to(b.position) < 0.002 and a.size.distance_to(b.size) < 0.002

func _games_listed() -> int:
    var grids: Array = main.library_dynamic.find_children("*", "GridContainer", true, false)
    return 0 if grids.is_empty() else grids[0].get_child_count()

func _run() -> void:
    var directory := OS.get_user_data_dir().replace("\\", "/").to_lower()
    if not directory.contains("phase_72_1_sandbox"):
        print("QA_FAIL not an isolated user-data directory; refusing to run")
        quit(2)
        return
    root.size = Vector2i(720, 1280)
    main = Main.new()
    main.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_child(main)
    await _frames(5)
    main.sound_enabled = false
    main.library_query = ""
    main.library()
    await _frames(5)
    var everything := _games_listed()
    var search := _search()
    var typing = _typing(search) if search != null else null
    var clear: Button = search.find_child("ClearSearch", true, false) if search != null else null
    _check(typing != null and clear != null, "the game search has the phone keyboard helper and CLEAR")
    if typing == null or clear == null:
        _finish()
        return
    _page_code()
    _check(not typing.button_area().has_area(), "with nothing typed, CLEAR is hidden and the page doesn't catch taps there")

    # Typing on a phone: the page sends the text.
    typing.started()
    await _frames(4)
    typing.typed("snake", 5)
    await _frames(3)
    _check(search.text == "snake" and clear.visible and _games_listed() < everything, "typed text filters the games and shows CLEAR (%d of %d)" % [_games_listed(), everything])
    var button: Rect2 = typing.button_area()
    _check(_close(button, _shares(clear.get_global_rect())), "the page knows exactly where CLEAR is (%s)" % button)
    _check(not typing.screen_area().intersects(button), "the phone's text box doesn't cover CLEAR, so CLEAR can be tapped")
    var code := FileAccess.get_file_as_string(TYPING)
    _check(code.contains('"button": _shares(button_area())') and typing._shares(button).size() == 4, "where CLEAR is goes to the page with the text box's place")

    # The page caught a tap on CLEAR.
    typing._on_page_event(["clear", "", 0, 0])
    await _frames(3)
    _check(search.text == "" and main.library_query == "" and not clear.visible, "a tap on CLEAR on a phone empties the search")
    _check(main.current_tab == "games" and _search() == search and _games_listed() == everything, "it stays on the Games page, with every game listed again (%s, %d)" % [main.current_tab, _games_listed()])
    _check(not typing.button_area().has_area(), "once the search is empty, the page stops catching taps where CLEAR was")
    typing.ended()

    # On a computer, CLEAR is pressed in the game, as before.
    typing.typed("dice", 4)
    await _frames(3)
    clear.pressed.emit()
    await _frames(3)
    _check(search.text == "" and main.library_query == "" and main.current_tab == "games", "CLEAR still works when pressed in the game")

    # Scrolled out of sight, the page doesn't catch taps there.
    typing.typed("orbit", 5)
    await _frames(3)
    main.lobby_scroll.scroll_vertical = 100000
    await _frames(3)
    var hidden: Rect2 = typing.button_area()
    var header_bottom: float = main.lobby_scroll.get_global_rect().position.y / 1280.0
    _check(not hidden.has_area() or hidden.position.y >= header_bottom - 0.001, "CLEAR scrolled under the header can't be tapped through it")
    main.lobby_scroll.scroll_vertical = 0
    await _frames(2)

    # The other text boxes have no button inside, so the page catches nothing for them.
    main.custom_player_name = "Player"
    main._open_profile_section("identity")
    await _frames(5)
    var others: Array = main.find_children("*", "LineEdit", true, false).filter(func(f): return not f.is_queued_for_deletion() and _typing(f) != null and f.name in ["NameInput", "MottoInput"])
    _check(others.size() == 2 and others.all(func(f): return not _typing(f).button_area().has_area()), "the name and motto boxes have nothing for the page to catch (%d boxes)" % others.size())
    _finish()

func _page_code() -> void:
    var code: String = PhoneTyping.PAGE_CODE
    _check(code.contains("document.addEventListener('touchstart'") and code.contains("capture: true"), "the page catches touches before the game does")
    _check(code.contains("hit.send('clear')") and code.contains("hit.el.value = ''"), "a tap on CLEAR empties the phone's text box and tells the game")
    _check(code.contains("['touchmove', 'touchend', 'touchcancel']"), "the rest of that touch is kept from the game, so it can't press anything else")

func _finish() -> void:
    print("QA_RESULT=%s failures=%d" % ["PASS" if failures == 0 else "FAIL", failures])
    quit(0 if failures == 0 else 1)
