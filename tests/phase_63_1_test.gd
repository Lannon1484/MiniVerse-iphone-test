extends SceneTree
# Phase 63.1: the phone keyboard opens for every text box in the web version.
# This covers the game's side. Only a real phone can show that its keyboard opens.
# Every check runs, so one failure does not hide the others.
# Run through RUN_TESTS.bat (sandboxed user data).
const Main = preload("res://scripts/main.gd")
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

func _fields() -> Array:
    return main.find_children("*", "LineEdit", true, false).filter(func(f): return not f.is_queued_for_deletion())

func _typing(field: LineEdit):
    for child in field.get_children():
        if child.get_script() != null and child.get_script().resource_path == TYPING:
            return child
    return null

func _run() -> void:
    var directory := OS.get_user_data_dir().replace("\\", "/").to_lower()
    if not directory.contains("phase_63_1_sandbox"):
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
    var search: LineEdit = _fields()[0]
    var search_typing = _typing(search)
    var has_typing: bool = search_typing != null
    _check(has_typing, "the search box opens the phone keyboard")
    _check(search.size.y >= 88.0, "the search box is easy to tap (%d high)" % int(search.size.y))
    main._open_profile_section("identity")
    await _frames(5)
    for field in _fields():
        _check(_typing(field) != null, "%s opens the phone keyboard" % field.name)
        _check(field.size.y >= 88.0, "%s is easy to tap (%d high)" % [field.name, int(field.size.y)])
    _check(_fields().size() == 2, "the name and motto boxes were checked")
    # A text box added later must not be forgotten.
    var boxes := 0
    var attached := 0
    for file in DirAccess.get_files_at("res://scripts"):
        # Exported games list scripts as .gdc files, which can't be searched.
        if file.ends_with(".gd"):
            var code := FileAccess.get_file_as_string("res://scripts/" + file)
            boxes += code.count("LineEdit.new(") + code.count("TextEdit.new(")
            attached += code.count("PhoneTyping.attach(")
    _check(boxes == attached, "every text box opens the phone keyboard (%d of %d)" % [attached, boxes])
    if has_typing:
        await _search()
        await _identity()
    print("PHASE_63_1_TEST failures=%d" % failures)
    main.queue_free()
    await _frames(3)
    quit(1 if failures > 0 else 0)

func _search() -> void:
    main.library()
    await _frames(5)
    var search: LineEdit = _fields()[0]
    var typing = _typing(search)
    var scroll: ScrollContainer = main.lobby_scroll
    var clear: Button = search.find_child("ClearSearch", true, false)

    # The phone's text box sits exactly over the game's, as a share of the screen.
    var area: Rect2 = typing.screen_area()
    var want := Rect2(search.get_global_rect().position / Vector2(720, 1280), search.size / Vector2(720, 1280))
    _check(area.position.distance_to(want.position) < 0.002 and area.size.distance_to(want.size) < 0.002, "the phone's text box covers the search box (%s, want %s)" % [area, want])
    _check(clear != null and not clear.visible, "CLEAR is hidden while the search is empty")

    # Swiping from the search box still scrolls the page.
    typing.swiped(120.0 / 1280.0)
    await _frames(2)
    _check(absi(scroll.scroll_vertical - 120) <= 1, "swiping up from the search box scrolls the page (%d, want 120)" % scroll.scroll_vertical)
    typing.swiped(-1.0)
    await _frames(2)
    _check(scroll.scroll_vertical == 0, "swiping down scrolls back")

    # Scrolled out of sight, it must not catch taps meant for the header.
    scroll.scroll_vertical = int(search.global_position.y - scroll.global_position.y + search.size.y + 30)
    await _frames(2)
    _check(not typing.screen_area().has_area(), "the phone's text box is off when the search box is out of sight")
    scroll.scroll_vertical = int(search.position.y + 20)
    await _frames(2)
    var partly: Rect2 = typing.screen_area()
    _check(partly.position.y * 1280.0 >= scroll.global_position.y - 1.0, "a partly hidden text box doesn't cover the header")
    scroll.scroll_vertical = 0
    await _frames(2)

    # Typing brings the box to the top, so the keyboard doesn't cover it or the first results.
    typing.started()
    await _frames(4)
    var top := search.global_position.y - scroll.global_position.y
    _check(absf(top) <= 20.0, "typing moves the search box to the top (%d from the top)" % int(top))
    for part in ["f", "fl", "flood"]:
        typing.typed(part, part.length())
        await _frames(2)
    _check(search.text == "flood" and main.library_query == "flood", "typed text reaches the search")
    _check(search.caret_column == 5, "the cursor follows the typed text")
    _check(typing.is_inside_tree() and is_instance_valid(search), "the search box stays while results change")
    _check(main.library_dynamic.find_children("*", "GridContainer", true, false).size() == 1, "results are shown while typing")
    top = search.global_position.y - scroll.global_position.y
    _check(absf(top) <= 20.0, "the search box stays at the top when there are few results (%d)" % int(top))
    _check(clear.visible and clear.size.x >= 88.0 and clear.size.y >= 88.0 - 12.0, "CLEAR appears and is easy to tap (%s)" % clear.size)
    var right: float = typing.screen_area().end.x * 720.0
    _check(right <= clear.get_global_rect().position.x + 1.0, "the phone's text box doesn't cover CLEAR")
    _check(clear.get_global_rect().end.x <= search.get_global_rect().end.x + 0.5, "CLEAR fits in the search box")

    # A tap on a result closes the keyboard first. If the page moved then, the tap would miss.
    var before := search.global_position.y
    typing.ended()
    await _frames(4)
    _check(absf(search.global_position.y - before) < 1.0, "nothing moves when the keyboard closes, so the next tap lands")
    scroll.scroll_vertical = 0
    await _frames(4)
    _check(main.content.find_child("TypingSpace", false, false) == null, "the extra space goes away once it isn't needed")

    # No matches, then CLEAR.
    typing.started()
    typing.typed("zzzz", 4)
    await _frames(3)
    _check(main.library_dynamic.find_children("*", "GridContainer", true, false).is_empty(), "a search with no matches works")
    clear.pressed.emit()
    await _frames(3)
    _check(search.text == "" and main.library_query == "" and not clear.visible, "CLEAR empties the search")
    _check(main.library_dynamic.find_children("*", "GridContainer", true, false).size() == 1, "every game is listed again")
    typing.ended()

    # Leaving and coming back while typing.
    typing.started()
    typing.typed("snake", 5)
    main.home()
    await _frames(4)
    main.library()
    await _frames(5)
    var again: LineEdit = _fields()[0]
    _check(again.text == "snake" and again.find_child("ClearSearch", true, false).visible, "the search is kept, with CLEAR showing")
    _check(main.find_child("TypingSpace", true, false) == null, "a new page starts without extra space")
    main.library_query = ""

func _identity() -> void:
    main._open_profile_section("identity")
    await _frames(5)
    var name_box: LineEdit = main.find_child("NameInput", true, false)
    var motto_box: LineEdit = main.find_child("MottoInput", true, false)
    var typing = _typing(name_box)
    var motto_typing = _typing(motto_box)
    typing.started()
    typing.typed("Star Player", 4)
    await _frames(3)
    _check(name_box.text == "Star Player" and name_box.caret_column == 4, "the name can be typed, with the cursor in the middle")
    typing.typed("12345678901234567890", 20)
    _check(name_box.text == "123456789012345678", "the name stops at 18 characters (%s)" % name_box.text)
    typing.typed("Star Player", 11)
    # The phone can move straight to the next box, in either order.
    motto_typing.started()
    typing.ended()
    motto_typing.typed("Play every day", 14)
    await _frames(4)
    var top: float = motto_box.global_position.y - main.lobby_scroll.global_position.y
    _check(top >= -1.0 and top <= 60.0, "the motto box moves to the top for typing (%d)" % int(top))
    var motto_label: Control = motto_box.get_parent().get_child(motto_box.get_index() - 1)
    _check(motto_label is Label and motto_label.global_position.y >= main.lobby_scroll.global_position.y - 1.0, "its label stays visible while typing")
    _check(main.content.find_children("TypingSpace*", "", false, false).size() == 1, "moving between boxes adds the extra space only once")
    motto_typing.ended()
    await _frames(2)
    main._save_player_identity(name_box.text, motto_box.text)
    await _frames(3)
    _check(main.custom_player_name == "Star Player" and main.custom_player_motto == "Play every day", "the typed name and motto are saved")
