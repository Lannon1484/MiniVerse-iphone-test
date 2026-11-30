extends SceneTree
# Phase 65.1: every theme mixes clearly different colors, as Coral Kingdom always has, so menus don't look washed out.
# phase_64_test checks that text is readable, and phase_65_test checks how the scenes are drawn.
# Every check runs, so one failure does not hide the others.
# Run through RUN_TESTS.bat (sandboxed user data).
const Main = preload("res://scripts/main.gd")
const Looks = preload("res://scripts/theme_looks.gd")
const Fantasy = preload("res://ui/fantasy_theme.gd")
# How far apart two colors are around the color wheel, in degrees. Opposite colors are 180 apart.
const COLOR_GAP := 60.0
# How different two themes are, on average (Lab color distance). In 65.0 the closest pair scored 7.
const THEME_GAP := 20.0
const CORAL := {"panel": "#0e3c63", "navy": "#051b33", "trim": "#ffb8a0", "glow": "#8ff7f0", "primary": "#b04a5c", "button": "#23628c"}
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

func _gap(one: Color, two: Color) -> float:
    var apart := absf(one.h - two.h) * 360.0
    return minf(apart, 360.0 - apart)

func _curve(value: float) -> float:
    return pow(value, 1.0 / 3.0) if value > 0.008856 else 7.787 * value + 16.0 / 116.0

func _lab(color: Color) -> Vector3:
    var c := color.srgb_to_linear()
    var x := _curve((0.4124 * c.r + 0.3576 * c.g + 0.1805 * c.b) / 0.95047)
    var y := _curve(0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b)
    var z := _curve((0.0193 * c.r + 0.1192 * c.g + 0.9505 * c.b) / 1.08883)
    return Vector3(116.0 * y - 16.0, 500.0 * (x - y), 200.0 * (y - z))

func _run() -> void:
    var directory := OS.get_user_data_dir().replace("\\", "/").to_lower()
    if not directory.contains("phase_65_1_sandbox"):
        print("QA_FAIL not an isolated user-data directory; refusing to run")
        quit(2)
        return
    root.size = Vector2i(720, 1280)
    main = Main.new()
    main.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_child(main)
    for i in range(4):
        await process_frame
    main.sound_enabled = false
    var dull := {"Play buttons": [], "borders": [], "selected tabs": []}
    var gray: Array = []
    var colors: Dictionary = {}
    for item in main.SHOP_THEMES:
        var id: String = str(item["id"])
        if id == "classic":
            continue
        main.equipped_theme = id
        main.home()
        # The colors the menu really uses.
        var card := Color(Fantasy.panel_style().bg_color, 1.0)
        var parts := {"Play buttons": Fantasy.BLUE, "borders": Fantasy.panel_style().border_color, "selected tabs": main._theme_color()}
        for part in parts:
            var color: Color = parts[part]
            if _gap(card, color) < COLOR_GAP:
                dull[part].append("%s %d" % [id, roundi(_gap(card, color))])
            # Grays have no real color, so their place on the color wheel means nothing.
            if color.s < 0.2:
                gray.append("%s %s" % [id, part])
        if card.s < 0.2:
            gray.append(id + " cards")
        colors[id] = [card, Fantasy.NAVY, Fantasy.GOLD, Fantasy.BLUE, Fantasy.BUTTON, main._theme_color()]
        await process_frame
    for part in dull:
        _check(dull[part].is_empty(), "%s are a different color from the cards in every theme: %s" % [part, dull[part]])
    _check(gray.is_empty(), "none of those colors is nearly gray: %s" % [gray])

    var alike: Array = []
    var closest := 1000.0
    var ids: Array = colors.keys()
    for i in range(ids.size()):
        for j in range(i + 1, ids.size()):
            var total := 0.0
            for k in range(6):
                var one: Color = colors[ids[i]][k]
                var two: Color = colors[ids[j]][k]
                total += _lab(one).distance_to(_lab(two))
            closest = minf(closest, total / 6.0)
            if total / 6.0 < THEME_GAP:
                alike.append("%s and %s %d" % [ids[i], ids[j], roundi(total / 6.0)])
    _check(alike.is_empty(), "no two themes look too alike (the closest pair scores %d): %s" % [roundi(closest), alike])

    var changed: Array = []
    for key in CORAL:
        if str(Looks.LOOKS["coral"][key]) != str(CORAL[key]):
            changed.append(key)
    main.equipped_theme = "coral"
    _check(changed.is_empty() and main._theme_color() == Color("#ff9c8f"), "Coral Kingdom keeps the colors players like: %s" % [changed])
    main.equipped_theme = "classic"
    main.home()
    _check(Fantasy.PANEL == Color("#36265f") and Fantasy.BLUE == Color("#287bff"), "Classic keeps its original colors")
    main.queue_free()
    for i in range(4):
        await process_frame
    print("PHASE_65_1_TEST failures=%d" % failures)
    quit(1 if failures > 0 else 0)
