extends "res://scripts/games/mini_base.gd"
# Phase 55: Bumper Bounce. Drag back and let go to launch a ball up into the bumpers. Every bump scores. Score the target with the balls you have.
const Rules = preload("res://scripts/games/bumper_bounce_rules.gd")

var bumpers: Array = []
var balls_total := 4
var balls_left := 4
var ball: Dictionary = {}
var acc := 0.0
var drag_from := Vector2.ZERO
var drag_now := Vector2.ZERO
var dragging := false
var trail: Array = []
var flashes: Array = []
var launches: Array = []

func start_game() -> void:
    game_id = "bumper"
    _load_level()
    var b = params.get("bumpers", [])
    if typeof(b) == TYPE_ARRAY and (b as Array).size() > 0:
        bumpers = b
        balls_total = int(params.get("balls", 4))
    else:
        # No level data: four big bumpers.
        bumpers = [[110.0, 200.0, 30.0, 10], [250.0, 200.0, 30.0, 10], [180.0, 300.0, 30.0, 15], [180.0, 130.0, 26.0, 20]]
        balls_total = 4
        goal = 60
    balls_left = balls_total
    ball = {}
    score = 0
    _build_frame("BUMPER BOUNCE", "", 540.0)
    field.draw_cb = _draw_field
    field.input_cb = _on_input
    if is_instance_valid(hint_label):
        hint_label.text = "Level %d: drag back and let go to launch a ball. It bounces off the bumpers and scores. Reach %d points with %d balls." % [difficulty_level, goal, balls_total]
    running = true

func in_flight() -> bool:
    return not ball.is_empty() and bool(ball["alive"])

func _view() -> Dictionary:
    var s: Vector2 = field.size if is_instance_valid(field) else Vector2.ZERO
    if s.x < 60.0 or s.y < 60.0:
        s = Vector2(520.0, 540.0)
    var k: float = minf((s.x - 8.0) / Rules.W, (s.y - 34.0) / Rules.H)
    return {"k": k, "o": Vector2((s.x - Rules.W * k) * 0.5, 4.0)}

func _process(delta: float) -> void:
    if running and in_flight():
        acc += minf(delta, 0.1)
        while acc >= Rules.DT and running and in_flight():
            acc -= Rules.DT
            _step_once()
    for i in range(flashes.size() - 1, -1, -1):
        flashes[i]["life"] = float(flashes[i]["life"]) - delta
        if float(flashes[i]["life"]) <= 0.0:
            flashes.remove_at(i)
    _redraw()

func _step_once() -> void:
    var gained: int = Rules.step(ball, bumpers)
    if gained > 0:
        score += gained
        gameplay_sound.emit("collect")
        flashes.append({"x": float(ball["x"]), "y": float(ball["y"]), "life": 0.3})
    if int(ball["steps"]) % 4 == 0:
        trail.append([float(ball["x"]), float(ball["y"])])
        if trail.size() > 40:
            trail.remove_at(0)
    if not bool(ball["alive"]) and balls_left <= 0:
        _finish()

# Test helper: runs the flight for n steps (or until the ball is lost).
func advance(steps: int) -> void:
    var i := 0
    while i < steps and running and in_flight():
        _step_once()
        i += 1

# Launches a ball with velocity (vx, vy). Returns false when a launch is not allowed now.
func launch(vx: float, vy: float) -> bool:
    if not running or in_flight() or balls_left <= 0 or vy >= 0.0:
        return false
    ball = Rules.new_ball(vx, vy)
    trail = []
    acc = 0.0
    balls_left -= 1
    moves += 1
    launches.append([vx, vy])
    gameplay_sound.emit("connect")
    return true

func _on_input(event: InputEvent) -> void:
    var click := event as InputEventMouseButton
    var motion := event as InputEventMouseMotion
    if click != null and click.button_index == MOUSE_BUTTON_LEFT:
        if click.pressed:
            if running and not in_flight() and balls_left > 0:
                dragging = true
                drag_from = click.position
                drag_now = click.position
        elif dragging:
            dragging = false
            var shot: Dictionary = shot_from_drag(drag_from, click.position)
            if bool(shot["valid"]):
                launch(float(shot["vx"]), float(shot["vy"]))
    elif motion != null and dragging:
        drag_now = motion.position

# A drag in field pixels as a launch. The ball flies opposite to the drag, like a slingshot; longer drag = faster.
func shot_from_drag(from: Vector2, to: Vector2) -> Dictionary:
    var d: Vector2 = from - to
    var k: float = float(_view()["k"])
    var length: float = d.length() / maxf(k, 0.01)
    if length < 14.0 or d.y >= 0.0:
        return {"valid": false, "vx": 0.0, "vy": 0.0}
    var ratio: float = minf(length, 130.0) / 130.0 * Rules.VMAX / length
    return {"valid": true, "vx": d.x / maxf(k, 0.01) * ratio, "vy": d.y / maxf(k, 0.01) * ratio}

func _finish() -> void:
    if not running:
        return
    running = false
    finished.emit("bumper", score, {"completed": score >= goal, "goal": goal, "balls_left": balls_left})

func _draw_field(f: Control) -> void:
    var v: Dictionary = _view()
    var k: float = float(v["k"])
    var o: Vector2 = v["o"]
    f.draw_rect(Rect2(o, Vector2(Rules.W, Rules.H) * k), Color("#1d1a45"))
    f.draw_rect(Rect2(o, Vector2(Rules.W, Rules.H) * k), Color("#6ee7ff"), false, 3.0)
    for bm in bumpers:
        var c: Vector2 = o + Vector2(float(bm[0]), float(bm[1])) * k
        var r: float = float(bm[2]) * k
        var val: int = int(bm[3])
        var col := Color("#ff6b8a") if val <= 10 else (Color("#ffb54d") if val <= 20 else Color("#9b80ff"))
        f.draw_circle(c, r, col)
        f.draw_circle(c, r * 0.7, col.lightened(0.25))
        f.draw_arc(c, r, 0.0, TAU, 28, Color(1, 1, 1, 0.6), 2.0)
        _text(c + Vector2(0, 6.0), str(val), int(clampf(r * 0.8, 12.0, 22.0)), Color("#2a1030"), 60.0)
    for t in trail:
        f.draw_circle(o + Vector2(float(t[0]), float(t[1])) * k, 2.2 * k + 0.4, Color(1, 1, 1, 0.4))
    var lp: Vector2 = o + Vector2(Rules.LAUNCH_X, Rules.LAUNCH_Y) * k
    f.draw_circle(lp, 14.0 * k, Color("#4a3c70"))
    f.draw_circle(lp, 9.0 * k, Color("#9b80ff"))
    if dragging:
        var shot: Dictionary = shot_from_drag(drag_from, drag_now)
        if bool(shot["valid"]):
            for n in range(3, 40, 6):
                var pos: Array = Rules.ball_after(float(shot["vx"]), float(shot["vy"]), n)
                f.draw_circle(o + Vector2(float(pos[0]), float(pos[1])) * k, 2.6 * k + 0.5, Color("#fef08a"))
    if in_flight():
        var bp: Vector2 = o + Vector2(float(ball["x"]), float(ball["y"])) * k
        f.draw_circle(bp, Rules.BALL_R * k + 3.0, Color(1, 1, 1, 0.2))
        f.draw_circle(bp, Rules.BALL_R * k, Color("#ffffff"))
    elif running and balls_left > 0:
        f.draw_circle(lp, Rules.BALL_R * k, Color("#ffffff"))
    for fl in flashes:
        var life: float = float(fl["life"]) / 0.3
        f.draw_arc(o + Vector2(float(fl["x"]), float(fl["y"])) * k, (1.0 - life) * 24.0 * k + 6.0, 0.0, TAU, 16, Color(1, 1, 0.7, life), 3.0)
    _status(Vector2(f.size.x * 0.5, f.size.y - 8.0), "BALLS %d     SCORE %d / %d" % [balls_left, score, goal], 20, Color("#e8ecff"), 420.0)
