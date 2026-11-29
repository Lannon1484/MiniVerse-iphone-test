extends "res://scripts/games/mini_base.gd"
# Phase 51: Flash Count. Dots flash on screen for a moment. Count them and tap the right number.
const FantasyObjects = preload("res://scripts/fantasy_arcade_objects.gd")
const Rules = preload("res://scripts/games/flash_count_rules.gd")
const FALLBACK_AREA := Vector2(520.0, 440.0)

var rounds := 6
var counts: Array = []
var max_dots := 3
var show_time := 1.4
var lives := 4
var choices := 4
var round_now := 1
var phase := "ready"
var phase_time := 0.0
var dots: Array = []
var current_answer := 0
var choice_values: Array = []
var buttons: Array = []
var streak := 0
var best_streak := 0
var correct := 0
var wrong := 0
var verdict := ""
var clock := 0.0
var rng := RandomNumberGenerator.new()

func start_game() -> void:
    game_id = "flash"
    _load_level()
    rng.randomize()
    rounds = int(params.get("rounds", rounds))
    max_dots = int(params.get("max_dots", max_dots))
    show_time = float(params.get("show_time", show_time))
    lives = int(params.get("lives", lives))
    choices = clampi(int(params.get("choices", choices)), 3, 5)
    counts = []
    for v in params.get("counts", []):
        counts.append(int(v))
    if counts.size() != rounds or counts.is_empty():
        # No level data: a short fixed run.
        rounds = 6
        max_dots = 3
        counts = [1, 2, 3, 2, 1, 3]
    _build_frame("FLASH COUNT", "Level %d: the dots flash for %.1f seconds. Count them, then tap the number. %d lives." % [difficulty_level, show_time, lives], 400.0)
    field.draw_cb = _draw_field
    var bar := HBoxContainer.new()
    bar.add_theme_constant_override("separation", 8)
    root_box.add_child(bar)
    for i in range(choices):
        var b := Button.new()
        FantasyObjects.style_button(b, true)
        b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
        b.add_theme_stylebox_override("normal", FantasyObjects.surface(Color("#1f66d6")))
        b.add_theme_stylebox_override("disabled", FantasyObjects.surface(Color("#2b2558")))
        b.add_theme_color_override("font_disabled_color", Color("#c3bde6"))
        b.custom_minimum_size = Vector2(0, 72)
        b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        b.add_theme_font_size_override("font_size", TextSize.px(30))
        b.pressed.connect(_on_choice.bind(i))
        bar.add_child(b)
        buttons.append(b)
    _begin_round()
    running = true

func _process(delta: float) -> void:
    clock += delta
    if running:
        step(delta)
    _redraw()

func _area() -> Vector2:
    var s: Vector2 = field.size if is_instance_valid(field) else Vector2.ZERO
    return FALLBACK_AREA if (s.x < 200.0 or s.y < 200.0) else s

func _begin_round() -> void:
    phase = "ready"
    phase_time = 0.0
    verdict = ""
    current_answer = int(counts[round_now - 1])
    var area: Vector2 = _area()
    dots = []
    var tries := 0
    while dots.size() < current_answer and tries < 800:
        tries += 1
        var p := Vector2(rng.randf_range(40.0, area.x - 40.0), rng.randf_range(60.0, area.y - 40.0))
        var ok := true
        for d in dots:
            if (d as Vector2).distance_to(p) < 52.0:
                ok = false
                break
        if ok:
            dots.append(p)
    while dots.size() < current_answer:
        dots.append(Vector2(40.0 + 30.0 * float(dots.size()), 80.0))
    choice_values = Rules.choice_set(current_answer, choices, rng.randi_range(0, choices - 1))
    for i in range(buttons.size()):
        (buttons[i] as Button).text = str(int(choice_values[i]))
        (buttons[i] as Button).disabled = true

func step(delta: float) -> void:
    if not running:
        return
    phase_time += delta
    if phase == "ready" and phase_time >= 0.7:
        phase = "show"
        phase_time = 0.0
    elif phase == "show" and phase_time >= show_time:
        phase = "ask"
        phase_time = 0.0
        for b in buttons:
            (b as Button).disabled = false
    elif phase == "between" and phase_time >= 0.6:
        _begin_round()

func _on_choice(i: int) -> void:
    if i >= 0 and i < choice_values.size():
        answer(int(choice_values[i]))

# The player picks a number. Returns "ok", "wrong" or "" when no answer is expected.
func answer(n: int) -> String:
    if not running or phase != "ask":
        return ""
    var result: String
    if n == current_answer:
        score += Rules.points(streak)
        streak += 1
        best_streak = maxi(best_streak, streak)
        correct += 1
        verdict = "CORRECT"
        gameplay_sound.emit("collect")
        result = "ok"
    else:
        wrong += 1
        lives -= 1
        streak = 0
        verdict = "IT WAS %d" % current_answer
        gameplay_sound.emit("oops")
        result = "wrong"
    for b in buttons:
        (b as Button).disabled = true
    if lives <= 0 or round_now >= rounds:
        _finish()
    else:
        round_now += 1
        phase = "between"
        phase_time = 0.0
    return result

func _finish() -> void:
    if not running:
        return
    running = false
    phase = "done"
    finished.emit("flash", score, {"completed": score >= goal, "goal": goal, "correct": correct, "wrong": wrong, "best_streak": best_streak})

func _draw_field(f: Control) -> void:
    var s: Vector2 = f.size
    # A plain background: the specks in the picture look like dots to count.
    f.draw_rect(Rect2(Vector2.ZERO, s), Color("#1b1740"))
    f.draw_rect(Rect2(Vector2.ZERO, s).grow(-2.0), PANEL_EDGE, false, 3.0)
    _status(Vector2(s.x * 0.5, 34.0), "ROUND %d / %d     LIVES %d" % [round_now, rounds, maxi(lives, 0)], 20, Color("#e8ecff"), 420.0)
    if phase == "ready":
        _status(Vector2(s.x * 0.5, s.y * 0.5), "GET READY", 34, Color("#fef08a"), 360.0)
    elif phase == "show":
        for d in dots:
            f.draw_circle(d, 17.0, Color("#ffd166"))
            f.draw_circle((d as Vector2) + Vector2(-5, -5), 5.0, Color("#fff6c0"))
    elif phase == "ask":
        _status(Vector2(s.x * 0.5, s.y * 0.5), "HOW MANY?", 36, Color("#fef08a"), 360.0)
    else:
        _status(Vector2(s.x * 0.5, s.y * 0.5), verdict, 34, Color("#e8ecff"), 400.0)
