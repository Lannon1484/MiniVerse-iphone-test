extends SceneTree
# Phase 73.2: on every Shop page except the Shop's front page, the back button stays under the header, so it can be seen
# however far down the page is scrolled.
# Every check runs, so one failure does not hide the others.
# Run through RUN_TESTS.bat (sandboxed user data).
const Main = preload("res://scripts/main.gd")
const ShopRules = preload("res://scripts/shop_rules.gd")
var failures := 0
var main


func _initialize() -> void:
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

func _pinned(name_or_text: String) -> Button:
    if not is_instance_valid(main.pinned_bar):
        return null
    for node in main.pinned_bar.find_children("*", "Button", true, false):
        if node.name == name_or_text or (node as Button).text == name_or_text:
            return node
    return null

# Scrolls to the bottom of the page, then says whether the button is fully on screen, under the header.
# long: the page must be long enough to scroll.
func _seen_at_bottom(button: Button, long: bool = true) -> String:
    main.lobby_scroll.scroll_vertical = 1000000
    await _frames(3)
    if button == null or not button.is_visible_in_tree():
        return "missing"
    var rect: Rect2 = button.get_global_rect()
    var scroll_top: float = main.lobby_scroll.get_global_rect().position.y
    if rect.position.y < 70.0 or rect.end.y > scroll_top + 1.0:
        return "off screen (%d-%d, page starts at %d)" % [int(rect.position.y), int(rect.end.y), int(scroll_top)]
    if long and main.lobby_scroll.scroll_vertical < 100:
        return "the page didn't scroll"
    return ""

func _run() -> void:
    var directory := OS.get_user_data_dir().replace("\\", "/").to_lower()
    if not directory.contains("phase_73_2_sandbox"):
        print("QA_FAIL not an isolated user-data directory; refusing to run")
        quit(2)
        return
    root.size = Vector2i(720, 1280)
    main = Main.new()
    main.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_child(main)
    await _frames(4)
    main.sound_enabled = false

    # The Shop's front page has no back button.
    main._open_shop_category("home")
    await _frames(3)
    _check(not main.pinned_bar.visible and _pinned("BACK TO SHOP") == null, "the Shop's front page has no back button")

    # Every category page, and the store.
    var problems: Array = []
    for category in ShopRules.CATEGORIES + ["store"]:
        main._open_shop_category(str(category))
        await _frames(3)
        var back := _pinned("BACK TO SHOP")
        var in_page: bool = false
        for node in main.content.find_children("*", "Button", true, false):
            in_page = in_page or (node as Button).text == "BACK TO SHOP"
        var seen: String = await _seen_at_bottom(back)
        if seen != "" or in_page:
            problems.append("%s: %s%s" % [category, seen, " (and a second one in the page)" if in_page else ""])
    _check(problems.is_empty(), "every Shop category page and the store keep BACK TO SHOP on screen at the bottom of the page: %s" % [problems])

    # It still goes back.
    main._open_shop_category("store")
    await _frames(3)
    main.lobby_scroll.scroll_vertical = 1000000
    await _frames(2)
    _pinned("BACK TO SHOP").pressed.emit()
    await _frames(3)
    _check(main.current_tab == "shop" and main.shop_category == "home" and not main.pinned_bar.visible, "BACK TO SHOP still opens the Shop's front page")

    # Previews opened from the Shop.
    main.theme_preview_page("sunset", "themes", 0)
    await _frames(3)
    var preview_back := _pinned("PreviewBack")
    var preview_seen: String = await _seen_at_bottom(preview_back, false)
    _check(preview_seen == "", "a preview opened from the Shop keeps BACK on screen %s" % preview_seen)
    if preview_back != null:
        preview_back.pressed.emit()
        await _frames(3)
        _check(main.current_tab == "shop" and main.shop_category == "themes", "and BACK returns to that Shop page")

    # Other menus are unchanged.
    main.avatar_preview_page("fox", "profile", 0)
    await _frames(3)
    _check(not main.pinned_bar.visible and main.content.find_child("PreviewBack", true, false) != null, "a preview opened from Profile keeps its BACK in the page, as before")
    for page in [["home", main.home], ["games", main.library], ["profile", main.player_profile], ["settings", main.settings]]:
        (page[1] as Callable).call()
        await _frames(3)
        _check(not main.pinned_bar.visible, "%s has no pinned strip" % page[0])

    print("QA_RESULT=%s failures=%d" % ["PASS" if failures == 0 else "FAIL", failures])
    quit(0 if failures == 0 else 1)
