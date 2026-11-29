extends "res://scripts/games/mini_base.gd"
# Phase 54: Ricochet Rally. Drag back from anywhere and let go to fire the bolt. It bounces off walls and the edges. Collect every gem.
const Rules = preload("res://scripts/games/ricochet_rally_rules.gd")

var start_pos: Array = [180.0, 480.0]
var gems: Array = []
var alive: Array = []
var walls: Array = []
var bounce_limit := 5
var assist := 3
var par := 1
var max_shots := 3
var solution: Array = []
var ball: Dictionary = {}
var acc := 0.0
var drag_from := Vector2.ZERO
var drag_now := Vector2.ZERO
var dragging := false
var trail: Array = []
var bursts: Array = []

func start_game() -> void:
    game_id = "rally"
    _load_level()
    var g = params.get("gems", [])
    var s = params.get("start", [])
    if typeof(g) == TYPE_ARRAY and (g as Array).size() > 0 and typeof(s) == TYPE_ARRAY and (s as Array).size() == 2:
        start_pos = [float(s[0]), float(s[1])]
        gems = g
        walls = params.get("walls", []) if typeof(params.get("walls", [])) == TYPE_ARRAY else []
        bounce_limit = int(params.get("bounces", 5))
        assist = int(params.get("assist", 3))
        par = int(params.get("par", 1))
        max_shots = int(params.get("max_shots", par + 2))
        solution = params.get("solution", []) if typeof(params.get("solution", [])) == TYPE_ARRAY else []
    else:
        # No level data: two gems straight ahead.
        start_pos = [180.0, 480.0]
        gems = [[180.0, 300.0], [180.0, 160.0]]
        walls = []
        bounce_limit = 5
        assist = 3
        par = 1
        max_shots = 3
        solution = [[0.0, -1.0]]
    alive = []
    for i in range(gems.size()):
        alive.append(true)
    ball = {}
    moves = 0
    _build_frame("RICOCHET RALLY", "", 500.0)
    field.draw_cb = _draw_field
    field.input_cb = _on_input
    if is_instance_valid(hint_label):
        hint_label.text = "Level %d: drag back and let go to fire (the bolt goes the other way). Bounce it off the walls to collect all %d gems in %d shot%s." % [difficulty_level, gems.size(), par, "" if par == 1 else "s"]
    running = true

func gems_left() -> int:
    var n := 0
    for a in alive:
        if bool(a):
            n += 1
    return n

func in_flight() -> bool:
    return not ball.is_empty() and bool(ball["alive"])

func _view() -> Dictionary:
    var s: Vector2 = field.size if is_instance_valid(field) else Vector2.ZERO
    if s.x < 60.0 or s.y < 60.0:
        s = Vector2(520.0, 500.0)
    var k: float = minf((s.x - 12.0) / Rules.W, (s.y - 40.0) / Rules.H)
    return {"k": k, "o": Vector2((s.x - Rules.W * k) * 0.5, 8.0 + (s.y - 40.0 - Rules.H * k) * 0.5)}

func _process(delta: float) -> void:
    if running and in_flight():
        acc += minf(delta, 0.1)
        while acc >= Rules.DT and running and in_flight():
            acc -= Rules.DT
            _step_once()
    for i in range(bursts.size() - 1, -1, -1):
        bursts[i]["life"] = float(bursts[i]["life"]) - delta
        if float(bursts[i]["life"]) <= 0.0:
            bursts.remove_at(i)
    _redraw()

func _step_once() -> void:
    var before: Array = alive.duplicate()
    var bounces_before: int = int(ball["bounces"])
    var got: int = Rules.step(ball, walls, gems, alive, bounce_limit)
    if got > 0:
        gameplay_sound.emit("collect")
        for i in range(gems.size()):
            if bool(before[i]) and not bool(alive[i]):
                bursts.append({"x": float(gems[i][0]), "y": float(gems[i][1]), "life": 0.4})
    elif int(ball["bounces"]) > bounces_before:
        gameplay_sound.emit("connect")
    if int(ball["steps"]) % 4 == 0:
        trail.append([float(ball["x"]), float(ball["y"])])
        if trail.size() > 60:
            trail.remove_at(0)
    if gems_left() == 0:
        _finish(true)
    elif not bool(ball["alive"]) and moves >= max_shots:
        _finish(false)

# Test helper: runs the flight for n steps (or until the bolt is spent).
func advance(steps: int) -> void:
    var i := 0
    while i < steps and running and in_flight():
        _step_once()
        i += 1

# One shot in direction (dx, dy). Returns false when a shot is not allowed now.
func shoot(dx: float, dy: float) -> bool:
    if not running or in_flight() or moves >= max_shots:
        return false
    ball = Rules.new_ball(float(start_pos[0]), float(start_pos[1]), dx, dy)
    trail = []
    acc = 0.0
    moves += 1
    gameplay_sound.emit("connect")
    return true

func _on_input(event: InputEvent) -> void:
    var click := event as InputEventMouseButton
    var motion := event as InputEventMouseMotion
    if click != null and click.button_index == MOUSE_BUTTON_LEFT:
        if click.pressed:
            if running and not in_flight():
                dragging = true
                drag_from = click.position
                drag_now = click.position
        elif dragging:
            dragging = false
            var aim: Dictionary = aim_from_drag(drag_from, click.position)
            if bool(aim["valid"]):
                shoot(float(aim["dx"]), float(aim["dy"]))
    elif motion != null and dragging:
        drag_now = motion.position

# A drag in field pixels as a direction. The bolt goes opposite to the drag, like a slingshot.
func aim_from_drag(from: Vector2, to: Vector2) -> Dictionary:
    var d: Vector2 = from - to
    var k: float = float(_view()["k"])
    if d.length() / maxf(k, 0.01) < 20.0:
        return {"valid": false, "dx": 0.0, "dy": -1.0}
    return {"valid": true, "dx": d.x, "dy": d.y}

func _finish(won: bool) -> void:
    if not running:
        return
    running = false
    var points: int = 0
    if won:
        points = maxi(25, 500 - maxi(0, moves - par) * 60)
    finished.emit("rally", points, {"won": won, "completed": won, "moves": moves, "par": par, "undos_used": 0})

func _draw_field(f: Control) -> void:
    var v: Dictionary = _view()
    var k: float = float(v["k"])
    var o: Vector2 = v["o"]
    f.draw_rect(Rect2(o, Vector2(Rules.W, Rules.H) * k), Color("#162a52"))
    f.draw_rect(Rect2(o, Vector2(Rules.W, Rules.H) * k), Color("#6ee7ff"), false, 4.0)
    for w in walls:
        var r := Rect2(o + Vector2(float(w[0]), float(w[1])) * k, Vector2(float(w[2]), float(w[3])) * k)
        f.draw_rect(r, Color("#7c5cc4"))
        f.draw_rect(r, Color("#c9b8ff"), false, 2.0)
    for i in range(gems.size()):
        if not bool(alive[i]):
            continue
        var c: Vector2 = o + Vector2(float(gems[i][0]), float(gems[i][1])) * k
        var r2: float = Rules.GEM_R * k
        f.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r2), c + Vector2(r2, 0), c + Vector2(0, r2), c + Vector2(-r2, 0)]), Color("#ffd166"))
        f.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r2), c + Vector2(r2 * 0.5, -r2 * 0.1), c, c + Vector2(-r2 * 0.5, -r2 * 0.1)]), Color("#fff1b8"))
    for t in trail:
        f.draw_circle(o + Vector2(float(t[0]), float(t[1])) * k, 2.4 * k + 0.4, Color(1, 1, 1, 0.45))
    var lp: Vector2 = o + Vector2(float(start_pos[0]), float(start_pos[1])) * k
    f.draw_circle(lp, 13.0 * k, Color("#4a3c70"))
    f.draw_circle(lp, 9.0 * k, Color("#9b80ff"))
    if dragging:
        var aim: Dictionary = aim_from_drag(drag_from, drag_now)
        if bool(aim["valid"]):
            var pts: Array = Rules.trace(start_pos, float(aim["dx"]), float(aim["dy"]), walls, assist, 5)
            for p in pts:
                f.draw_circle(o + Vector2(float(p[0]), float(p[1])) * k, 2.4 * k + 0.5, Color("#fef08a"))
    var bp: Vector2 = lp
    if in_flight():
        bp = o + Vector2(float(ball["x"]), float(ball["y"])) * k
    if in_flight() or running:
        f.draw_circle(bp, (Rules.BALL_R + 1.0) * k, Color("#ffffff"))
    for b in bursts:
        var life: float = float(b["life"]) / 0.4
        f.draw_arc(o + Vector2(float(b["x"]), float(b["y"])) * k, (1.0 - life) * 26.0 * k + 6.0, 0.0, TAU, 18, Color(1, 1, 0.7, life), 3.0)
    var left_b: int = bounce_limit - int(ball["bounces"]) if in_flight() else bounce_limit
    _status(Vector2(f.size.x * 0.5, f.size.y - 10.0), "SHOTS %d / %d     GEMS %d     BOUNCES %d" % [moves, max_shots, gems_left(), maxi(0, left_b)], 18, Color("#e8ecff"), 480.0)
