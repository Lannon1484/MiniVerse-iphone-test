extends SceneTree
# Phase 61.1: disabled menu buttons are readable, and World Explorer says how many games it needs.
# Uses the real screens and buttons. Every check runs, so one failure does not hide the others.
# Run through RUN_TESTS.bat (sandboxed user data).
const Main = preload("res://scripts/main.gd")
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

func _luminance(color: Color) -> float:
    var c := color.srgb_to_linear()
    return 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b

# 0 means the background is missing or see-through, so the text has nothing solid behind it.
func _disabled_contrast(button: Button) -> float:
    var box := button.get_theme_stylebox("disabled") as StyleBoxFlat
    if box == null or box.bg_color.a < 0.99:
        return 0.0
    var a := _luminance(button.get_theme_color("font_disabled_color"))
    var b := _luminance(box.bg_color)
    return (maxf(a, b) + 0.05) / (minf(a, b) + 0.05)

func _open_page(page: String) -> void:
    var parts := page.split("/")
    match parts[0]:
        "shop": main._open_shop_category(parts[1])
        "profile": main._open_profile_section(parts[1])
        "settings": main._settings_page(parts[1])

func _run() -> void:
    var directory := OS.get_user_data_dir().replace("\\", "/").to_lower()
    if not directory.contains("phase_61_1_sandbox"):
        print("QA_FAIL not an isolated user-data directory; refusing to run")
        quit(2)
        return
    main = Main.new()
    root.add_child(main)
    main.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    await _frames(5)
    main.sound_enabled = false
    await _pages()
    await _every_colour()
    await _same_size()
    _world_explorer()
    main.queue_free()
    await _frames(5)
    print("QA_RESULT=" + ("PASS" if failures == 0 else "FAIL"))
    quit(0 if failures == 0 else 1)

# Every disabled button on the pages with locked, owned or equipped items, in several themes.
func _pages() -> void:
    main.owned_themes["rose"] = true
    main.purchase_ledger = []
    for theme in ["classic", "rose", "champion"]:
        main.equipped_theme = theme
        for page in ["shop/themes", "shop/avatars", "shop/frames", "shop/name_styles", "shop/banners", "shop/decorations", "shop/effects", "shop/backgrounds", "shop/store", "profile/frames", "profile/name_styles", "profile/decorations", "profile/banners", "profile/badges", "profile/showcase", "settings/backgrounds"]:
            _open_page(page)
            await _frames(4)
            var bad: Array = []
            var count := 0
            for node in main.content.find_children("*", "Button", true, false):
                var button := node as Button
                if not button.disabled or button.text.strip_edges() == "":
                    continue
                count += 1
                var value := _disabled_contrast(button)
                if value < 4.5:
                    bad.append("%s %.1f" % [button.text, value])
            print("INFO %s %s: %d disabled buttons" % [theme, page, count])
            _check(bad.is_empty(), "%s, %s theme: disabled buttons are readable: %s" % [page, theme, bad])
            if page in ["shop/themes", "profile/frames", "profile/badges"]:
                _check(count > 0, "%s, %s theme: the page has disabled buttons to check" % [page, theme])
    main.equipped_theme = "classic"

func _every_colour() -> void:
    var bad: Array = []
    for hex in ["#ffffff", "#ffd36e", "#f472b6", "#22d3ee", "#34d399", "#f97316", "#8b5cf6", "#344a76", "#2b2558", "#101827", "#000000"]:
        var button: Button = main._button("LOCKED", func(): pass, Color(hex))
        var value := _disabled_contrast(button)
        if value < 4.5:
            bad.append("%s %.1f" % [hex, value])
        var disabled_box := button.get_theme_stylebox("disabled") as StyleBoxFlat
        var normal_box := button.get_theme_stylebox("normal") as StyleBoxFlat
        if disabled_box.border_color == normal_box.border_color or disabled_box.shadow_size > 0:
            bad.append(hex + " looks like a button you can tap")
        button.free()
    _check(bad.is_empty(), "a disabled button is readable and looks disabled for any button colour: %s" % [bad])

func _same_size() -> void:
    var button: Button = main._button("+10 BONUS COINS ADDED", func(): pass, Color("#344a9b"), 52)
    main.content.add_child(button)
    await _frames(3)
    var before := button.get_combined_minimum_size()
    button.disabled = true
    await _frames(3)
    _check(button.get_combined_minimum_size() == before, "a button keeps its size when it becomes disabled")
    button.queue_free()

func _world_explorer() -> void:
    var text := ""
    for item in main.ACHIEVEMENT_INFO:
        if str(item["id"]) == "explorer":
            text = str(item["desc"])
    var needed := 0
    main.game_play_counts = {}
    for game in main.GAMES:
        main.game_play_counts[str(game.id)] = 1
        needed += 1
        if main._achievement_unlocked("explorer"):
            break
    _check(needed == 10, "World Explorer still needs 10 different games, so it is not harder: %d" % needed)
    _check(text == "Try %d different mini-games." % needed, "World Explorer says how many games it needs: %s" % text)
    main.game_play_counts = {"dice": 99}
    _check(not main._achievement_unlocked("explorer"), "playing one game many times does not unlock World Explorer")
