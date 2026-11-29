extends "res://scripts/games/mini_base.gd"
# Phase 54: Sling Sprites. Drag back from anywhere and let go to fling the sprite. Pop every gem in as few shots as you can.
const Rules = preload("res://scripts/games/sling_sprites_rules.gd")

var gems: Array = []
var alive: Array = []
var walls: Array = []
var par := 1
var max_shots := 4
var solution: Array = []
var ball: Dictionary = {}
var acc := 0.0
var drag_from := Vector2.ZERO
var drag_now := Vector2.ZERO
var dragging := false
var trail: Array = []
var bursts: Array = []

func start_game() -> void:
    game_id = "sprites"
    _load_level()
    var g = params.get("gems", [])
    if typeof(g) == TYPE_ARRAY and (g as Array).size() > 0:
        gems = g
        walls = params.get("walls", []) if typeof(params.get("walls", [])) == TYPE_ARRAY else []
        par = int(params.get("par", 1))
        max_shots = int(params.get("max_shots", par + 3))
        solution = params.get("solution", []) if typeof(params.get("solution", [])) == TYPE_ARRAY else []
    else:
        # No level data: two gems on an easy arc.
        gems = [[150.0, 372.0], [220.0, 380.0]]
        walls = []
        par = 1
        max_shots = 4
        solution = [[300.0, -200.0]]
    alive = []
    for i in range(gems.size()):
        alive.append(true)
    ball = {}
    moves = 0
    _build_frame("SLING SPRITES", "", 500.0)
    field.draw_cb = _draw_field
    field.input_cb = _on_input
    if is_instance_valid(hint_label):
        hint_label.text = "Level %d: drag back and let go to fling the sprite. It pops every gem it touches. Pop all %d in %d shot%s for 3 stars." % [difficulty_level, gems.size(), par, "" if par == 1 else "s"]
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
    var popped: int = Rules.step(ball, gems, alive, walls)
    if popped > 0:
        gameplay_sound.emit("collect")
        for i in range(gems.size()):
            if bool(before[i]) and not bool(alive[i]):
                bursts.append({"x": float(gems[i][0]), "y": float(gems[i][1]), "life": 0.4})
    if int(ball["steps"]) % 5 == 0:
        trail.append([float(ball["x"]), float(ball["y"])])
        if trail.size() > 40:
            trail.remove_at(0)
    if gems_left() == 0:
        _finish(true)
    elif not bool(ball["alive"]) and moves >= max_shots:
        _finish(false)

# Test helper: runs the flight for n steps (or until the sprite lands).
func advance(steps: int) -> void:
    var i := 0
    while i < steps and running and in_flight():
        _step_once()
        i += 1

# One shot with launch velocity (vx, vy). Returns false when a shot is not allowed now.
func shoot(vx: float, vy: float) -> bool:
    if not running or in_flight() or moves >= max_shots:
        return false
    ball = Rules.new_ball(vx, vy)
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
            var shot: Dictionary = shot_from_drag(drag_from, click.position)
            if bool(shot["valid"]):
                shoot(float(shot["vx"]), float(shot["vy"]))
    elif motion != null and dragging:
        drag_now = motion.position

# A drag in field pixels as a shot. The sprite flies opposite to the drag, like a slingshot.
func shot_from_drag(from: Vector2, to: Vector2) -> Dictionary:
    var d: Vector2 = from - to
    var k: float = float(_view()["k"])
    var length: float = d.length() / maxf(k, 0.01)
    if length < 14.0:
        return {"valid": false, "vx": 0.0, "vy": 0.0}
    var ratio: float = minf(length, Rules.DRAG_MAX) / Rules.DRAG_MAX * Rules.VMAX / length
    return {"valid": true, "vx": d.x / maxf(k, 0.01) * ratio, "vy": d.y / maxf(k, 0.01) * ratio}

func _finish(won: bool) -> void:
    if not running:
        return
    running = false
    var points: int = 0
    if won:
        points = maxi(25, 500 - maxi(0, moves - par) * 60)
    finished.emit("sprites", points, {"won": won, "completed": won, "moves": moves, "par": par, "undos_used": 0})

func _draw_field(f: Control) -> void:
    var v: Dictionary = _view()
    var k: float = float(v["k"])
    var o: Vector2 = v["o"]
    f.draw_rect(Rect2(o, Vector2(Rules.W, Rules.H) * k), Color("#4aa3df"))
    f.draw_rect(Rect2(o + Vector2(0, 280.0) * k, Vector2(Rules.W, 200.0) * k), Color("#7cc4ea"))
    f.draw_rect(Rect2(o + Vector2(0, 440.0) * k, Vector2(Rules.W, 40.0) * k), Color("#4f9e4a"))
    f.draw_rect(Rect2(o, Vector2(Rules.W, Rules.H) * k), Color("#1d4a7a"), false, 4.0)
    for w in walls:
        var r := Rect2(o + Vector2(float(w[0]), float(w[1])) * k, Vector2(float(w[2]), float(w[3])) * k)
        f.draw_rect(r, Color("#8b8f9c"))
        f.draw_rect(r, Color("#454a5a"), false, 2.0)
    for i in range(gems.size()):
        if not bool(alive[i]):
            continue
        var c: Vector2 = o + Vector2(float(gems[i][0]), float(gems[i][1])) * k
        var r2: float = Rules.GEM_R * k
        f.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r2), c + Vector2(r2, 0), c + Vector2(0, r2), c + Vector2(-r2, 0)]), Color("#ff5aa5"))
        f.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r2), c + Vector2(r2 * 0.5, -r2 * 0.1), c, c + Vector2(-r2 * 0.5, -r2 * 0.1)]), Color("#ffb3d6"))
    var pv: Vector2 = o + Vector2(Rules.PIVOT_X, Rules.PIVOT_Y) * k
    f.draw_line(pv + Vector2(0, 40.0 * k), pv + Vector2(0, 6.0 * k), Color("#6b4423"), 7.0 * k)
    f.draw_line(pv + Vector2(0, 8.0 * k), pv + Vector2(-14.0 * k, -14.0 * k), Color("#6b4423"), 6.0 * k)
    f.draw_line(pv + Vector2(0, 8.0 * k), pv + Vector2(14.0 * k, -14.0 * k), Color("#6b4423"), 6.0 * k)
    for t in trail:
        f.draw_circle(o + Vector2(float(t[0]), float(t[1])) * k, 2.4 * k + 0.4, Color(1, 1, 1, 0.55))
    var bp: Vector2 = pv
    if in_flight():
        bp = o + Vector2(float(ball["x"]), float(ball["y"])) * k
    if dragging:
        var shot: Dictionary = shot_from_drag(drag_from, drag_now)
        if bool(shot["valid"]):
            for n in range(3, 46, 6):
                var pos: Vector2 = Rules.ball_after(float(shot["vx"]), float(shot["vy"]), n)
                f.draw_circle(o + pos * k, 2.6 * k + 0.5, Color("#fef08a"))
    if running or in_flight():
        f.draw_circle(bp + Vector2(1.5, 2.5) * k, (Rules.BALL_R + 2.0) * k, Color(0, 0, 0, 0.25))
        f.draw_circle(bp, (Rules.BALL_R + 2.0) * k, Color("#ffd166"))
        f.draw_circle(bp + Vector2(-2.0, -1.5) * k, 1.6 * k + 0.3, Color("#2b2b2b"))
        f.draw_circle(bp + Vector2(2.5, -1.5) * k, 1.6 * k + 0.3, Color("#2b2b2b"))
    for b in bursts:
        var life: float = float(b["life"]) / 0.4
        f.draw_arc(o + Vector2(float(b["x"]), float(b["y"])) * k, (1.0 - life) * 28.0 * k + 6.0, 0.0, TAU, 18, Color(1, 1, 0.7, life), 3.0)
    _status(Vector2(f.size.x * 0.5, f.size.y - 10.0), "SHOTS %d / %d     GEMS %d     PAR %d" % [moves, max_shots, gems_left(), par], 18, Color("#e8ecff"), 480.0)
