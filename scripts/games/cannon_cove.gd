extends "res://scripts/games/mini_base.gd"
# Phase 53: Cannon Cove. Drag from the cannon to aim (the dotted arc shows the shot), let go to fire. Sink the ships.
const Rules = preload("res://scripts/games/cannon_cove_rules.gd")

var ships: Array = []
var balls: Array = []
var shots_left := 10
var round_s := 45.0
var clock := 0.0
var cooldown := 0.0
var acc := 0.0
var aim := Vector2(300.0, -300.0)
var dragging := false
var splashes: Array = []

func start_game() -> void:
    game_id = "cove"
    _load_level()
    shots_left = int(params.get("shots", 10))
    round_s = float(params.get("round_s", 45.0))
    ships = []
    var given = params.get("ships", [])
    if typeof(given) == TYPE_ARRAY:
        for s in given:
            var d: Dictionary = s
            ships.append({"t": float(d["t"]), "lane": int(d["lane"]), "dir": float(d["dir"]), "speed": float(d["speed"]), "hw": float(d["hw"]), "v": int(d["v"]), "alive": true})
    if ships.is_empty():
        # No level data: three slow ships.
        shots_left = 8
        round_s = 45.0
        for i in range(3):
            ships.append({"t": 1.0 + 6.0 * float(i), "lane": i, "dir": -1.0, "speed": 40.0, "hw": 34.0, "v": 10, "alive": true})
        goal = 20
    time_left = round_s
    _build_frame("CANNON COVE", "", 540.0)
    field.draw_cb = _draw_field
    field.input_cb = _on_input
    if is_instance_valid(hint_label):
        hint_label.text = "Level %d: drag from the cannon to aim, let go to fire. Lead the ships. Score %d points." % [difficulty_level, goal]
    running = true

func ships_left() -> int:
    var n := 0
    for s in ships:
        if bool(s["alive"]):
            n += 1
    return n

func _process(delta: float) -> void:
    if running:
        acc += minf(delta, 0.1)
        while acc >= Rules.DT and running:
            acc -= Rules.DT
            step_fixed()
    _redraw()

func _view() -> Dictionary:
    var s: Vector2 = field.size if is_instance_valid(field) else Vector2.ZERO
    if s.x < 60.0 or s.y < 60.0:
        s = Vector2(520.0, 540.0)
    var k: float = minf(s.x / Rules.W, (s.y - 34.0) / Rules.H)
    return {"k": k, "o": Vector2((s.x - Rules.W * k) * 0.5, 4.0)}

func _on_input(event: InputEvent) -> void:
    var click := event as InputEventMouseButton
    var motion := event as InputEventMouseMotion
    var v: Dictionary = _view()
    var k: float = float(v["k"])
    var o: Vector2 = v["o"]
    if click != null and click.button_index == MOUSE_BUTTON_LEFT:
        if click.pressed:
            dragging = true
            aim_at_point((click.position - o) / k)
        elif dragging:
            dragging = false
            aim_at_point((click.position - o) / k)
            if (click.position - o) / k != Vector2(Rules.PIVOT_X, Rules.PIVOT_Y):
                fire()
    elif motion != null and dragging:
        aim_at_point((motion.position - o) / k)

# Sets the aim from a point in course units: the direction is towards the point, the speed grows with the distance.
func aim_at_point(p: Vector2) -> void:
    var d: Vector2 = p - Vector2(Rules.PIVOT_X, Rules.PIVOT_Y)
    var length: float = d.length()
    if length < 1.0:
        return
    aim = d / length * clampf(length / Rules.DRAG_MAX, 0.2, 1.0) * Rules.VMAX

# Sets the launch velocity directly (used by the tests). Clamped to the cannon's top speed.
func set_aim_velocity(v: Vector2) -> void:
    aim = v.limit_length(Rules.VMAX)

# Fires one ball. Returns false when out of shots or still reloading.
func fire() -> bool:
    if not running or shots_left <= 0 or cooldown > 0.0:
        return false
    shots_left -= 1
    cooldown = Rules.COOLDOWN
    balls.append({"vx": aim.x, "vy": aim.y, "n": 0, "x": Rules.PIVOT_X, "y": Rules.PIVOT_Y})
    gameplay_sound.emit("connect")
    return true

func step_fixed() -> void:
    if not running:
        return
    clock += Rules.DT
    time_left = maxf(0.0, round_s - clock)
    cooldown = maxf(0.0, cooldown - Rules.DT)
    for i in range(balls.size() - 1, -1, -1):
        var b: Dictionary = balls[i]
        b["vy"] = float(b["vy"]) + Rules.G * Rules.DT
        b["x"] = float(b["x"]) + float(b["vx"]) * Rules.DT
        b["y"] = float(b["y"]) + float(b["vy"]) * Rules.DT
        var gone := false
        for s in ships:
            if not bool(s["alive"]) or not Rules.ship_active(s, clock):
                continue
            if absf(float(b["x"]) - Rules.ship_x(s, clock)) <= float(s["hw"]) and absf(float(b["y"]) - Rules.lane_y(s)) <= Rules.HALF_H:
                s["alive"] = false
                score += int(s["v"])
                splashes.append({"x": float(b["x"]), "y": float(b["y"]), "life": 0.5})
                gameplay_sound.emit("collect")
                gone = true
                break
        if gone or float(b["y"]) > Rules.H or float(b["x"]) > Rules.W + 40.0 or float(b["x"]) < -40.0:
            balls.remove_at(i)
    for i in range(splashes.size() - 1, -1, -1):
        splashes[i]["life"] = float(splashes[i]["life"]) - Rules.DT
        if float(splashes[i]["life"]) <= 0.0:
            splashes.remove_at(i)
    var any_left := false
    for s in ships:
        if bool(s["alive"]) and (clock < float(s["t"]) or Rules.ship_active(s, clock)):
            any_left = true
            break
    if not any_left or clock >= round_s or (shots_left <= 0 and balls.is_empty()):
        _finish()

func _finish() -> void:
    if not running:
        return
    running = false
    finished.emit("cove", score, {"completed": score >= goal, "goal": goal, "shots_left": shots_left})

# The sea reaches both edges of the screen, because ships sail in and out past the sides of the course.
func _water_rect() -> Rect2:
    var v: Dictionary = _view()
    var top: float = (v["o"] as Vector2).y + 225.0 * float(v["k"])
    return Rect2(0.0, top, field.size.x, (Rules.H - 225.0) * float(v["k"]))

func _draw_field(f: Control) -> void:
    var v: Dictionary = _view()
    var k: float = float(v["k"])
    var o: Vector2 = v["o"]
    var water: Rect2 = _water_rect()
    var sky := Rect2(0.0, o.y, water.size.x, water.position.y - o.y)
    f.draw_rect(sky, Color("#2f4f9e"))
    f.draw_rect(Rect2(0.0, sky.end.y - 50.0 * k, sky.size.x, 50.0 * k), Color("#4a74c4"))
    f.draw_circle(Vector2(sky.size.x * 0.8, sky.position.y + 60.0 * k), 24.0 * k, Color("#ffe9a8"))
    for cloud in [Vector2(0.2, 46.0), Vector2(0.52, 96.0)]:
        for puff in [Vector3(-22, 4, 13), Vector3(0, -4, 18), Vector3(22, 4, 14)]:
            f.draw_circle(Vector2(sky.size.x * cloud.x, sky.position.y + cloud.y * k) + Vector2(puff.x, puff.y) * k, puff.z * k, Color("#7f9fe0"))
    f.draw_rect(water, Color("#2a7fb5"))
    for i in range(6):
        var wy: float = o.y + (232.0 + float(i) * 38.0) * k
        var wx: float = 16.0 + float(i % 2) * 34.0
        while wx < water.size.x - 20.0:
            f.draw_line(Vector2(wx, wy), Vector2(minf(wx + 44.0, water.size.x - 8.0), wy), Color(1, 1, 1, 0.2), 2.0)
            wx += 68.0
    f.draw_rect(Rect2(0.0, o.y + 408.0 * k, o.x + 70.0 * k, 72.0 * k), Color("#c9a56a"))
    f.draw_rect(Rect2(0.0, o.y + 408.0 * k, o.x + 70.0 * k, 5.0 * k), Color("#e6cf8a"))
    for s in ships:
        if not bool(s["alive"]) or not Rules.ship_active(s, clock):
            continue
        var c: Vector2 = o + Vector2(Rules.ship_x(s, clock), Rules.lane_y(s)) * k
        var hw: float = float(s["hw"]) * k
        var gold: bool = int(s["v"]) > 10
        f.draw_colored_polygon(PackedVector2Array([c + Vector2(-hw, -4.0 * k), c + Vector2(hw, -4.0 * k), c + Vector2(hw * 0.7, Rules.HALF_H * k), c + Vector2(-hw * 0.7, Rules.HALF_H * k)]), Color("#ffd166") if gold else Color("#8a5a35"))
        f.draw_line(c + Vector2(0, -4.0 * k), c + Vector2(0, -26.0 * k), Color("#e8dcc0"), 3.0)
        f.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -26.0 * k), c + Vector2(hw * 0.6, -14.0 * k), c + Vector2(0, -8.0 * k)]), Color("#ffffff"))
    for b in balls:
        f.draw_circle(o + Vector2(float(b["x"]), float(b["y"])) * k, 5.0 * k + 1.0, Color("#2b2b2b"))
    for sp in splashes:
        f.draw_arc(o + Vector2(float(sp["x"]), float(sp["y"])) * k, (1.0 - float(sp["life"]) / 0.5) * 30.0 * k + 6.0, 0.0, TAU, 20, Color(1, 1, 0.7, float(sp["life"]) / 0.5), 3.0)
    var pv: Vector2 = o + Vector2(Rules.PIVOT_X, Rules.PIVOT_Y) * k
    var ang: float = aim.angle()
    f.draw_circle(pv, 16.0 * k, Color("#4a3c70"))
    f.draw_line(pv, pv + Vector2.from_angle(ang) * 30.0 * k, Color("#1a1330"), 9.0 * k)
    if dragging:
        for i in range(2, 70, 4):
            var pos: Vector2 = Rules.ball_after(aim.x, aim.y, i * 3)
            f.draw_circle(o + pos * k, 2.5 * k + 0.5, Color(1, 1, 1, 0.65))
    _status(Vector2(f.size.x * 0.5, f.size.y - 8.0), "SHOTS %d     TIME %d s" % [shots_left, int(ceil(time_left))], 20, Color("#e8ecff"), 420.0)
