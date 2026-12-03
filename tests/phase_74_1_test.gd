extends SceneTree
# Phase 74.1: the Shop tab along the bottom always opens the Shop's front page, at the top, from anywhere.
# Every check runs, so one failure does not hide the others.
# Run through RUN_TESTS.bat (sandboxed user data).
const Main = preload("res://scripts/main.gd")
const ShopRules = preload("res://scripts/shop_rules.gd")
var failures := 0
var main


func _initialize() -> void:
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

# The Shop button along the bottom.
func _shop_tab() -> Button:
    for node in main.find_children("*", "Button", true, false):
        if (node as Button).text == "Shop" and not node.is_queued_for_deletion() and not main.content.is_ancestor_of(node):
            return node
    return null

# Taps the Shop tab, then says what's wrong, if anything.
func _tap_shop() -> String:
    main.lobby_scroll.scroll_vertical = 800
    await _frames(2)
    _shop_tab().pressed.emit()
    await _frames(8)
    var problems: Array = []
    if main.current_tab != "shop" or main.shop_category != "home":
        problems.append("opened %s/%s" % [main.current_tab, main.shop_category])
    if main.lobby_scroll.scroll_vertical != 0:
        problems.append("scrolled to %d" % main.lobby_scroll.scroll_vertical)
    if main.content.find_child("StoreTiles", true, false) == null:
        problems.append("no front page")
    return ", ".join(problems)

func _run() -> void:
    var directory := OS.get_user_data_dir().replace("\\", "/").to_lower()
    if not directory.contains("phase_74_1_sandbox"):
        print("QA_FAIL not an isolated user-data directory; refusing to run")
        quit(2)
        return
    root.size = Vector2i(720, 1280)
    main = Main.new()
    main.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_child(main)
    await _frames(4)
    main.sound_enabled = false

    var wrong: Array = []
    for page in ShopRules.CATEGORIES + main.STORE_PAGES.keys():
        main._open_shop_category(str(page))
        await _frames(4)
        var problem: String = await _tap_shop()
        if problem != "":
            wrong.append("%s: %s" % [page, problem])
    _check(wrong.is_empty(), "from every Shop page and Store page, the Shop tab opens the Shop's front page at the top: %s" % [wrong])

    main._open_shop_category("themes")
    await _frames(4)
    main.theme_preview_page("sunset", "themes", 600)
    await _frames(4)
    var from_preview: String = await _tap_shop()
    _check(from_preview == "", "from a preview too %s" % from_preview)

    main._open_shop_category("avatars")
    await _frames(4)
    main.home()
    await _frames(4)
    var from_home: String = await _tap_shop()
    _check(from_home == "", "and from another tab, even if the Shop was last on another page %s" % from_home)

    var from_front: String = await _tap_shop()
    _check(from_front == "", "on the front page itself, it goes back to the top %s" % from_front)

    print("QA_RESULT=%s failures=%d" % ["PASS" if failures == 0 else "FAIL", failures])
    quit(0 if failures == 0 else 1)
