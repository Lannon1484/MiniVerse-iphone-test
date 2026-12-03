extends SceneTree
# Phase 59.7: checks for the visual problems found in the full playtest.
# Every check runs, so one failure does not hide the others. Run through RUN_TESTS.bat (sandboxed user data).
const Probe = preload("res://tests/reward_probe_main.gd")
const Difficulty = preload("res://scripts/difficulty.gd")
const LevelData = preload("res://scripts/level_data.gd")
const GameRegistry = preload("res://scripts/game_registry.gd")
const FOOTER := 30.0
var failures := 0
var main
var draw_errors := DrawErrors.new()

# Counts engine errors, such as a shape that is too small to draw.
class DrawErrors extends Logger:
    var count := 0
    func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String, _editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
        if error_type != ERROR_TYPE_WARNING:
            count += 1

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

func _open(id: String, level: int):
    main.home()
    await _frames(2)
    main.game_id = id
    Difficulty.set_retry_level(id, level)
    main.launch(id)
    await _frames(6)
    return main.game_root

func _label_text(node: Node) -> String:
    var text := ""
    if node is Label:
        text += (node as Label).text + "|"
    for child in node.get_children():
        if not child.is_queued_for_deletion():
            text += _label_text(child)
    return text

func _run() -> void:
    var directory := OS.get_user_data_dir().replace("\\", "/").to_lower()
    if not directory.contains("phase_59_7_sandbox"):
        print("QA_FAIL not an isolated user-data directory; refusing to run")
        quit(2)
        return
    main = Probe.new()
    main.sound_enabled = false
    root.add_child(main)
    main.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    await _frames(6)
    for game in main.GAMES:
        main.seen_tutorials[game.id] = true
    await _results()
    await _snake()
    await _edges()
    await _buttons()
    await _boards()
    await _claw_values()
    await _small_fixes()
    main.queue_free()
    await _frames(6)
    if failures > 0:
        print("QA_RESULT=FAIL %d checks failed" % failures)
        quit(2)
    else:
        print("QA_RESULT=PASS phase 59.7 checks")
        quit(0)

# Puzzles have no score goal, so their results must not invent one.
func _results() -> void:
    var wrong: Array = []
    for game in main.GAMES:
        var id: String = str(game.id)
        var puzzle: bool = id in ["memory", "sort", "dots", "slide"] or GameRegistry.is_puzzle(id)
        main._results_page(id, 500, 10, false, 10, 3, 45, main._level_goal(id, 45), true)
        await _frames(1)
        var text := _label_text(main.find_child("ResultHero", true, false))
        var shows_goal: bool = text.contains("GOAL ") or text.contains("% of level goal") or main.find_child("GoalMeter", true, false) != null
        if shows_goal == puzzle or not text.contains("SCORE  500"):
            wrong.append(id)
        await _frames(1)
    _check(wrong.is_empty(), "results: goals are shown for score games and never for puzzles, wrong: %s" % [wrong])

func _snake() -> void:
    var game = await _open("snake", 45)
    game.eaten = 3
    game.score = 36
    await _frames(12)
    for stats in main.find_children("GameHudStats", "", true, false):
        stats.refresh()
    var stars = main.find_child("Value_STARS", true, false)
    _check(stars != null and stars.text == "3 / 31" and main.find_child("Value_GOAL", true, false) == null, "Neon Snake: the status bar counts stars against the star goal")
    game.playing = false
    game.board.old_food = Vector2i(4, 4)
    OS.add_logger(draw_errors)
    draw_errors.count = 0
    for step in [0.5, 0.9, 0.99, 0.998, 0.9995, 0.99999, 1.0]:
        game.board.t = step
        game.board.queue_redraw()
        await _frames(2)
    OS.remove_logger(draw_errors)
    _check(draw_errors.count == 0, "Neon Snake: a shrinking star draws without errors (%d errors)" % draw_errors.count)

func _edges() -> void:
    var open_edges: Array = []
    for id in ["hopper", "fruit", "runner", "dodge", "rhythm"]:
        var game = await _open(id, 45)
        if not game.arena.clip_contents:
            open_edges.append(id)
    _check(open_edges.is_empty(), "moving objects stay inside the play area, not in: %s" % [open_edges])
    var game = await _open("cove", 45)
    var water: Rect2 = game._water_rect() if game.has_method("_water_rect") else Rect2()
    _check(water.position.x <= 0.0 and water.end.x >= game.field.size.x, "Cannon Cove: water reaches both edges, so ships are never beside it")

func _luminance(color: Color) -> float:
    var c := color.srgb_to_linear()
    return 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b

func _contrast(a: Color, b: Color) -> float:
    var la := _luminance(a)
    var lb := _luminance(b)
    return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)

# [state, text colour, background] for every way a button can look. Focus is drawn over the normal background.
func _state_contrast(button: Button, text_name: String, box_name: String) -> float:
    var box := button.get_theme_stylebox(box_name) as StyleBoxFlat
    if text_name == "font_focus_color":
        var focus := button.get_theme_stylebox("focus") as StyleBoxFlat
        if focus != null and focus.draw_center and focus.bg_color.a > 0.9:
            box = focus
    if box == null or box.bg_color.a < 0.9:
        return -1.0
    return _contrast(button.get_theme_color(text_name), box.bg_color)

func _buttons() -> void:
    var faded := {}
    for game_info in main.GAMES:
        var id: String = str(game_info.id)
        for level in [1, 45]:
            var game = await _open(id, level)
            for node in game.find_children("*", "Button", true, false):
                var button := node as Button
                if button.text.strip_edges() == "" or not button.is_visible_in_tree():
                    continue
                var normal := _state_contrast(button, "font_color", "normal")
                for state in [["font_hover_color", "hover"], ["font_pressed_color", "pressed"], ["font_focus_color", "normal"]]:
                    var value := _state_contrast(button, state[0], state[1])
                    if value >= 0.0 and value < minf(3.0, maxf(normal, 1.0) * 0.75):
                        faded["%s '%s' %s %.1f" % [id, button.text.replace("\n", " "), state[0], value]] = true
    _check(faded.is_empty(), "button labels stay readable when highlighted, pressed or focused, faded: %s" % [faded.keys().slice(0, 12)])
    var game = await _open("rhythm", 45)
    var weak: Array = []
    for node in game.find_children("*", "Button", true, false):
        var button := node as Button
        if button.text in ["PINK", "BLUE", "GOLD", "PURPLE"] and (button.get_theme_font_size("font_size") < 18 or _state_contrast(button, "font_color", "normal") < 4.5 or _state_contrast(button, "font_focus_color", "normal") < 4.5):
            weak.append(button.text)
    _check(weak.is_empty(), "Rhythm Rush: lane labels are large with strong contrast, weak: %s" % [weak])
    game = await _open("flash", 45)
    weak.clear()
    for button in game.buttons:
        if _state_contrast(button, "font_color", "normal") < 4.5 or _state_contrast(button, "font_disabled_color", "disabled") < 4.5:
            weak.append(button.text)
    _check(weak.is_empty(), "Flash Count: number buttons are clear, even while waiting, weak: %s" % [weak])

func _boards() -> void:
    var covered: Array = []
    var small: Array = []
    for id in ["flood", "runes", "blend"]:
        for level in range(1, LevelData.max_level(id) + 1):
            var game = await _open(id, level)
            var size: Vector2 = game.field.size
            if id == "blend":
                var rects: Array = []
                var row_top: float = game.ROW_TOP if "ROW_TOP" in game else 190.0
                var target_top: float = game.TARGET_TOP if "TARGET_TOP" in game else 56.0
                for i in range(game.target.size()):
                    rects.append([game._swatch_rect(i, game.target.size(), target_top, size.x, true), 60.0])
                for i in range(game.row.size()):
                    rects.append([game._swatch_rect(i, game.row.size(), row_top, size.x, false), 60.0])
                for k in range(rects.size()):
                    var r: Rect2 = rects[k][0]
                    if r.size.x < rects[k][1]:
                        small.append("L%d %.0f px" % [level, r.size.x])
                    if r.position.x < 0.0 or r.end.x > size.x or r.end.y > size.y - FOOTER or (k > 0 and r.intersects(rects[k - 1][0])):
                        covered.append("blend L%d" % level)
            else:
                var layout: Dictionary = game._layout()
                var rows: int = game.rows if id == "flood" else game.n_size
                if float((layout["origin"] as Vector2).y) + float(layout["cell"]) * rows > size.y - FOOTER + 0.1:
                    covered.append("%s L%d" % [id, level])
    _check(covered.is_empty(), "boards never cover the counters below them: %s" % [covered.slice(0, 5)])
    _check(small.is_empty(), "Color Blend: every swatch is easy to see and tap (%d too small): %s" % [small.size(), small.slice(0, 3)])

# Prize values must not overlap, whatever the prizes do.
func _claw_values() -> void:
    var bad: Array = []
    for level in range(1, LevelData.max_level("claw") + 1):
        var game = await _open("claw", level)
        game.running = false
        if not game.has_method("_value_spots"):
            bad.append(level)
            continue
        for tick in range(60):
            game.st["clock"] = tick * 0.5
            var spots: Array = game._value_spots()
            for a in range(spots.size()):
                for b in range(a):
                    var gap: Vector2 = ((spots[a]["at"] as Vector2) - (spots[b]["at"] as Vector2)).abs()
                    if gap.x < game.VALUE_W - 0.1 and gap.y < game.VALUE_H - 0.1 and not bad.has(level):
                        bad.append(level)
    _check(bad.is_empty(), "Claw Grab: prize values never overlap on all 50 levels, overlapping: %s" % [bad.slice(0, 8)])

func _small_fixes() -> void:
    var game = await _open("echo", 45)
    _check(game.reverse and not game.hint_label.text.contains("REVERSE the") and game.hint_label.text.to_lower().contains("reverse order"), "Echo Tiles: the reverse instructions read properly: " + game.hint_label.text)
    game = await _open("slicer", 45)
    game.running = false
    for i in range(5):
        game._effect(Vector2(300, 300 + i * 4), "+10", Color.WHITE)
    game._effect(Vector2(300, 60), "SWIPE +10", Color.WHITE)
    game._effect(Vector2(300, 64), "+10", Color.WHITE)
    var overlaps := 0
    for a in range(game.effects.size()):
        for b in range(a):
            var gap: Vector2 = ((game.effects[a]["pos"] as Vector2) - (game.effects[b]["pos"] as Vector2)).abs()
            if gap.x < 100.0 and gap.y < 26.0:
                overlaps += 1
    _check(overlaps == 0, "Crystal Slicer: score messages do not cover each other (%d overlaps)" % overlaps)
    game = await _open("bubble", 45)
    _check((game.column_buttons.get_child(0) as Control).size.y >= 60.0, "Bubble Burst: launch buttons are tall enough to tap")
    var too_tall: Array = []
    for id in ["hopper", "gems", "bubble", "whack", "slide", "rhythm", "flash", "blend", "runes"]:
        for level in [1, 45, 50]:
            game = await _open(id, level)
            var bottom: float = game.get_global_rect().end.y
            if bottom > main.lobby_scroll.get_global_rect().end.y + 1.0:
                too_tall.append("%s L%d by %.0f px" % [id, level, bottom - main.lobby_scroll.get_global_rect().end.y])
    _check(too_tall.is_empty(), "changed games still fit on screen without scrolling: %s" % [too_tall])
