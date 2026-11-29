extends "res://scripts/games/mini_base.gd"
# Phase 51: Lantern Lift. Tap to lift the lantern; let it sink between taps. Float through the gap in every cloud gate.
const Rules = preload("res://scripts/games/lantern_lift_rules.gd")
const FALLBACK_AREA := Vector2(520.0, 560.0)
const LANTERN_X := 110.0
const FIRST_OFFSET := 280.0
const GATE_W := 64.0
const RADIUS := 17.0

var gates := 8
var gate_gap := 250.0
var spacing := 400.0
var scroll_speed := 150.0
var lift_speed := 400.0
var gravity := 1000.0
var centers: Array = []
var ly := 280.0
var vy := 0.0
var dist := 0.0
var passed := 0
var started := false
var crashed := false
var clock := 0.0

func start_game() -> void:
    game_id = "lift"
    _load_level()
    gates = int(params.get("gates", gates))
    gate_gap = float(params.get("gate_gap", gate_gap))
    spacing = float(params.get("spacing", spacing))
    scroll_speed = float(params.get("scroll_speed", scroll_speed))
    lift_speed = float(params.get("lift_speed", lift_speed))
    gravity = float(params.get("gravity", gravity))
    centers = []
    for c in params.get("centers", []):
        centers.append(float(c))
    if centers.size() != gates:
        # No level data: a short straight course.
        gates = 6
        centers = [0.5, 0.5, 0.5, 0.5, 0.5, 0.5]
    _build_frame("LANTERN LIFT", "Level %d: tap to lift the lantern through the gaps. Pass %d gates to clear the level (%d in all)." % [difficulty_level, int(ceil(float(goal) / 10.0)), gates], 560.0)
    field.draw_cb = _draw_field
    field.input_cb = _on_input
    field.resized.connect(_center_lantern)
    _center_lantern()
    running = true

# The field gets its real height after start_game(), so the lantern is centred again when its size changes.
func _center_lantern() -> void:
    if not started:
        ly = _height() * 0.5

func _process(delta: float) -> void:
    clock += delta
    if running:
        step(delta)
    _redraw()

func _height() -> float:
    var s: Vector2 = field.size if is_instance_valid(field) else Vector2.ZERO
    return FALLBACK_AREA.y if s.y < 200.0 else s.y

func gate_x(i: int) -> float:
    return LANTERN_X + FIRST_OFFSET + float(i) * spacing - dist

func gate_center(i: int) -> float:
    return float(centers[i]) * _height()

func _on_input(event: InputEvent) -> void:
    var p: Vector2 = _tap_position(event)
    if p.x < 0.0:
        return
    tap()

# Lifts the lantern (the first tap also starts the flight).
func tap() -> void:
    if not running:
        return
    started = true
    vy = -lift_speed
    gameplay_sound.emit("connect")

func step(delta: float) -> void:
    if not running or not started:
        return
    vy += gravity * delta
    ly += vy * delta
    dist += scroll_speed * delta
    var h: float = _height()
    if ly - RADIUS < 0.0 or ly + RADIUS > h:
        _crash()
        return
    if passed < gates:
        var gx: float = gate_x(passed)
        if absf(gx - LANTERN_X) < GATE_W * 0.5 + RADIUS and not Rules.in_gap(ly, RADIUS, gate_center(passed), gate_gap):
            _crash()
            return
        if gx + GATE_W * 0.5 < LANTERN_X - RADIUS:
            passed += 1
            score += Rules.GATE_POINTS
            gameplay_sound.emit("collect")
    if passed >= gates:
        _finish()

func _crash() -> void:
    if not running:
        return
    crashed = true
    gameplay_sound.emit("oops")
    _finish()

func _finish() -> void:
    if not running:
        return
    running = false
    finished.emit("lift", score, {"completed": score >= goal, "goal": goal, "gates": passed, "crashed": crashed})

func _draw_field(f: Control) -> void:
    var s: Vector2 = f.size
    for i in range(passed, gates):
        var gx: float = gate_x(i)
        if gx < -GATE_W or gx > s.x + GATE_W:
            continue
        var c: float = gate_center(i)
        var top := Rect2(gx - GATE_W * 0.5, -10.0, GATE_W, c - gate_gap * 0.5 + 10.0)
        var bottom := Rect2(gx - GATE_W * 0.5, c + gate_gap * 0.5, GATE_W, s.y - (c + gate_gap * 0.5) + 10.0)
        f.draw_rect(top, Color("#dfe6ff"))
        f.draw_rect(bottom, Color("#dfe6ff"))
        f.draw_rect(Rect2(top.position.x - 5.0, top.end.y - 14.0, GATE_W + 10.0, 14.0), Color("#b8c4f0"))
        f.draw_rect(Rect2(bottom.position.x - 5.0, bottom.position.y, GATE_W + 10.0, 14.0), Color("#b8c4f0"))
    var p := Vector2(LANTERN_X, ly)
    f.draw_circle(p, RADIUS + 10.0, Color(1.0, 0.75, 0.3, 0.25))
    f.draw_circle(p, RADIUS, Color("#ffcf4d"))
    f.draw_circle(p, RADIUS * 0.55, Color("#fff6c0"))
    f.draw_line(p + Vector2(0, -RADIUS), p + Vector2(0, -RADIUS - 8.0), Color("#c9962e"), 3.0)
    if not started:
        _text(Vector2(s.x * 0.5, s.y * 0.25), "TAP TO FLY", 28, Color("#fef08a"), 360.0)
    _text(Vector2(s.x - 80.0, 30.0), "GATES %d / %d" % [passed, gates], 20, Color("#e8ecff"), 160.0)
