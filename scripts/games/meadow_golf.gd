extends "res://scripts/games/mini_base.gd"
# Phase 53: Meadow Golf. Drag back from anywhere and let go to putt. Sink the ball in as few strokes as you can.
const Rules = preload("res://scripts/games/meadow_golf_rules.gd")

var start_pos: Array = [180.0, 440.0]
var hole_pos: Array = [180.0, 80.0]
var walls: Array = []
var sand: Array = []
var par := 1
var max_strokes := 7
var solution: Array = []
var ball: Dictionary = {}
var acc := 0.0
var drag_from := Vector2.ZERO
var drag_now := Vector2.ZERO
var dragging := false
var last_rest: Array = []
var reset_button: Button

func start_game() -> void:
    game_id = "golf"
    _load_level()
    var s = params.get("start", [])
    var h = params.get("hole", [])
    if typeof(s) == TYPE_ARRAY and (s as Array).size() == 2 and typeof(h) == TYPE_ARRAY and (h as Array).size() == 2:
        start_pos = [float(s[0]), float(s[1])]
        hole_pos = [float(h[0]), float(h[1])]
        walls = params.get("walls", []) if typeof(params.get("walls", [])) == TYPE_ARRAY else []
        sand = params.get("sand", []) if typeof(params.get("sand", [])) == TYPE_ARRAY else []
        par = int(params.get("par", 1))
        max_strokes = int(params.get("max_strokes", par + 6))
        solution = params.get("solution", []) if typeof(params.get("solution", [])) == TYPE_ARRAY else []
    else:
        # No level data: an open straight putt.
        start_pos = [180.0, 440.0]
        hole_pos = [180.0, 100.0]
        walls = []
        sand = []
        par = 1
        max_strokes = 7
        solution = [[270.0, 62.0]]
    _new_ball()
    _build_frame("MEADOW GOLF", "", 500.0)
    field.draw_cb = _draw_field
    field.input_cb = _on_input
    reset_button = Button.new()
    reset_button.text = "RESTART HOLE"
    reset_button.custom_minimum_size = Vector2(0, 52)
    reset_button.pressed.connect(reset_hole)
    root_box.add_child(reset_button)
    if is_instance_valid(hint_label):
        hint_label.text = "Level %d: drag back and let go to putt (the ball goes the other way). Sink it in %d stroke%s for 3 stars." % [difficulty_level, par, "" if par == 1 else "s"]
    running = true

func _new_ball() -> void:
    ball = Rules.new_ball(float(start_pos[0]), float(start_pos[1]))
    last_rest = [float(start_pos[0]), float(start_pos[1])]
    acc = 0.0
    moves = 0
    dragging = false

func reset_hole() -> void:
    if not running:
        return
    _new_ball()
    gameplay_sound.emit("oops")
    _redraw()

# Course units to field pixels, and back.
func _view() -> Dictionary:
    var s: Vector2 = field.size if is_instance_valid(field) else Vector2.ZERO
    if s.x < 60.0 or s.y < 60.0:
        s = Vector2(520.0, 500.0)
    var k: float = minf((s.x - 12.0) / Rules.W, (s.y - 40.0) / Rules.H)
    return {"k": k, "o": Vector2((s.x - Rules.W * k) * 0.5, 8.0 + (s.y - 40.0 - Rules.H * k) * 0.5)}

func _to_course(p: Vector2) -> Vector2:
    var v: Dictionary = _view()
    return (p - Vector2(v["o"])) / float(v["k"])

func is_resting() -> bool:
    return not bool(ball["rolling"]) and not bool(ball["sunk"])

func _process(delta: float) -> void:
    if running and bool(ball["rolling"]):
        acc += minf(delta, 0.1)
        while acc >= Rules.DT and bool(ball["rolling"]):
            acc -= Rules.DT
            _step_once()
    _redraw()

func _step_once() -> void:
    Rules.step(ball, walls, sand, hole_pos)
    if bool(ball["sunk"]):
        _sunk()
    elif not bool(ball["rolling"]):
        last_rest = [float(ball["x"]), float(ball["y"])]
        if moves >= max_strokes:
            _finish(false)

# Test helper: runs the physics for n steps (or until the ball rests).
func advance(steps: int) -> void:
    var i := 0
    while i < steps and running and bool(ball["rolling"]):
        _step_once()
        i += 1

# One stroke. angle in degrees (0 = right, 90 = down), power 10-100. Returns false when a stroke is not allowed now.
func shoot(angle_deg: float, power: float) -> bool:
    if not running or not is_resting():
        return false
    Rules.launch(ball, angle_deg, power)
    moves += 1
    gameplay_sound.emit("connect")
    return true

func _on_input(event: InputEvent) -> void:
    var click := event as InputEventMouseButton
    var motion := event as InputEventMouseMotion
    if click != null and click.button_index == MOUSE_BUTTON_LEFT:
        if click.pressed:
            if is_resting() and running:
                dragging = true
                drag_from = click.position
                drag_now = click.position
        elif dragging:
            dragging = false
            var shot: Dictionary = shot_from_drag(drag_from, click.position)
            if bool(shot["valid"]):
                shoot(float(shot["angle"]), float(shot["power"]))
    elif motion != null and dragging:
        drag_now = motion.position

# A drag in field pixels as a shot. The ball goes opposite to the drag, like a slingshot.
func shot_from_drag(from: Vector2, to: Vector2) -> Dictionary:
    var d: Vector2 = from - to
    var k: float = float(_view()["k"])
    var length: float = d.length() / maxf(k, 0.01)
    if length < 14.0:
        return {"valid": false, "angle": 0.0, "power": 0.0}
    var power: float = clampf(length / 150.0 * 100.0, Rules.MIN_POWER, Rules.MAX_POWER)
    return {"valid": true, "angle": rad_to_deg(d.angle()), "power": power}

func _sunk() -> void:
    gameplay_sound.emit("collect")
    _finish(true)

func _finish(won: bool) -> void:
    if not running:
        return
    running = false
    var points: int = 0
    if won:
        points = maxi(25, 500 - maxi(0, moves - par) * 60)
    finished.emit("golf", points, {"won": won, "completed": won, "moves": moves, "par": par, "undos_used": 0})

func _draw_field(f: Control) -> void:
    var v: Dictionary = _view()
    var k: float = float(v["k"])
    var o: Vector2 = v["o"]
    f.draw_rect(Rect2(o, Vector2(Rules.W, Rules.H) * k), Color("#3f9e57"))
    f.draw_rect(Rect2(o, Vector2(Rules.W, Rules.H) * k), Color("#1d5b32"), false, 4.0)
    for s in sand:
        f.draw_rect(Rect2(o + Vector2(float(s[0]), float(s[1])) * k, Vector2(float(s[2]), float(s[3])) * k), Color("#e6cf8a"))
    # All the edges, then all the wood, so walls that touch look like one wall.
    for layer in [[1.0, Color("#4a2e17")], [-1.0, Color("#8a5a35")]]:
        for w in walls:
            var r := Rect2(o + Vector2(float(w[0]), float(w[1])) * k, Vector2(float(w[2]), float(w[3])) * k)
            f.draw_rect(r.grow(layer[0]), layer[1])
    var hp: Vector2 = o + Vector2(float(hole_pos[0]), float(hole_pos[1])) * k
    f.draw_circle(hp, Rules.HOLE_R * k, Color("#12091f"))
    f.draw_line(hp, hp + Vector2(0, -34.0 * k), Color("#f5f0e6"), 2.0)
    f.draw_colored_polygon(PackedVector2Array([hp + Vector2(0, -34.0 * k), hp + Vector2(18.0 * k, -28.0 * k), hp + Vector2(0, -22.0 * k)]), Color("#ff5a6e"))
    if not bool(ball["sunk"]):
        var bp: Vector2 = o + Vector2(float(ball["x"]), float(ball["y"])) * k
        f.draw_circle(bp + Vector2(2, 3) * k, Rules.BALL_R * k, Color(0, 0, 0, 0.25))
        f.draw_circle(bp, Rules.BALL_R * k, Color("#ffffff"))
        if dragging:
            var shot: Dictionary = shot_from_drag(drag_from, drag_now)
            if bool(shot["valid"]):
                var dir := Vector2.from_angle(deg_to_rad(float(shot["angle"])))
                var reach: float = (28.0 + float(shot["power"]) * 1.6) * k
                for i in range(1, 7):
                    f.draw_circle(bp + dir * reach * float(i) / 6.0, 3.0 * k + 1.0, Color("#fef08a"))
    _status(Vector2(f.size.x * 0.5, f.size.y - 10.0), "STROKES %d     PAR %d" % [moves, par], 20, Color("#e8ecff"), 400.0)
