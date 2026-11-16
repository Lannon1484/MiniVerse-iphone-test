extends RefCounted
# Phase 53: Meadow Golf rules. A tiny deterministic putting simulation on a fixed 360 x 520 course.
# Everything uses plain floats (not Vector2) and a fixed time step, so the same shot always ends in the same place.
# tools/gen_levels_batch_e.py has a line-for-line port of step() that the level generator uses to prove every level.
const W := 360.0
const H := 520.0
const BALL_R := 8.0
const HOLE_R := 13.0
const DT := 1.0 / 120.0
const DECEL := 150.0
const SAND_DECEL := 520.0
const STOP_SPEED := 10.0
const RESTITUTION := 0.75
const CAPTURE_SPEED := 140.0
const MAX_SPEED := 420.0
const MAX_STEPS := 2400
const MIN_POWER := 10.0
const MAX_POWER := 100.0

static func required_params() -> Array:
    return ["start", "hole", "walls", "sand", "par", "max_strokes", "solution"]

static func new_ball(x: float, y: float) -> Dictionary:
    return {"x": x, "y": y, "vx": 0.0, "vy": 0.0, "rolling": false, "sunk": false}

# angle in degrees (0 = right, 90 = down), power 10-100.
static func launch(b: Dictionary, angle_deg: float, power: float) -> void:
    var p: float = clampf(power, MIN_POWER, MAX_POWER)
    var speed: float = p / 100.0 * MAX_SPEED
    var a: float = deg_to_rad(angle_deg)
    b["vx"] = cos(a) * speed
    b["vy"] = sin(a) * speed
    b["rolling"] = true

static func _in_rect(r: Array, x: float, y: float) -> bool:
    return x >= float(r[0]) and x <= float(r[0]) + float(r[2]) and y >= float(r[1]) and y <= float(r[1]) + float(r[3])

static func _bounce(b: Dictionary, nx: float, ny: float) -> void:
    var vn: float = float(b["vx"]) * nx + float(b["vy"]) * ny
    if vn < 0.0:
        b["vx"] = float(b["vx"]) - (1.0 + RESTITUTION) * vn * nx
        b["vy"] = float(b["vy"]) - (1.0 + RESTITUTION) * vn * ny

static func _collide(b: Dictionary, w: Array) -> void:
    var wx: float = float(w[0])
    var wy: float = float(w[1])
    var ww: float = float(w[2])
    var wh: float = float(w[3])
    var x: float = float(b["x"])
    var y: float = float(b["y"])
    var cx: float = clampf(x, wx, wx + ww)
    var cy: float = clampf(y, wy, wy + wh)
    var dx: float = x - cx
    var dy: float = y - cy
    var d2: float = dx * dx + dy * dy
    if d2 >= BALL_R * BALL_R:
        return
    var nx := 0.0
    var ny := 0.0
    if d2 > 0.000001:
        var d: float = sqrt(d2)
        nx = dx / d
        ny = dy / d
        b["x"] = cx + nx * BALL_R
        b["y"] = cy + ny * BALL_R
    else:
        # The centre is inside the wall: leave by the nearest side.
        var left: float = x - wx
        var right: float = wx + ww - x
        var top: float = y - wy
        var bottom: float = wy + wh - y
        var m: float = minf(minf(left, right), minf(top, bottom))
        if m == left:
            nx = -1.0
            b["x"] = wx - BALL_R
        elif m == right:
            nx = 1.0
            b["x"] = wx + ww + BALL_R
        elif m == top:
            ny = -1.0
            b["y"] = wy - BALL_R
        else:
            ny = 1.0
            b["y"] = wy + wh + BALL_R
    _bounce(b, nx, ny)

# One fixed step. hole is [x, y].
static func step(b: Dictionary, walls: Array, sand: Array, hole: Array) -> void:
    if bool(b["sunk"]) or not bool(b["rolling"]):
        return
    var vx: float = float(b["vx"])
    var vy: float = float(b["vy"])
    var speed: float = sqrt(vx * vx + vy * vy)
    var dec: float = DECEL
    for s in sand:
        if _in_rect(s, float(b["x"]), float(b["y"])):
            dec = SAND_DECEL
            break
    var slower: float = speed - dec * DT
    if slower <= STOP_SPEED:
        b["vx"] = 0.0
        b["vy"] = 0.0
        b["rolling"] = false
        return
    var k: float = slower / speed
    vx *= k
    vy *= k
    b["vx"] = vx
    b["vy"] = vy
    b["x"] = float(b["x"]) + vx * DT
    b["y"] = float(b["y"]) + vy * DT
    if float(b["x"]) < BALL_R:
        b["x"] = BALL_R
        _bounce(b, 1.0, 0.0)
    elif float(b["x"]) > W - BALL_R:
        b["x"] = W - BALL_R
        _bounce(b, -1.0, 0.0)
    if float(b["y"]) < BALL_R:
        b["y"] = BALL_R
        _bounce(b, 0.0, 1.0)
    elif float(b["y"]) > H - BALL_R:
        b["y"] = H - BALL_R
        _bounce(b, 0.0, -1.0)
    for w in walls:
        _collide(b, w)
    var hx: float = float(b["x"]) - float(hole[0])
    var hy: float = float(b["y"]) - float(hole[1])
    var now: float = sqrt(float(b["vx"]) * float(b["vx"]) + float(b["vy"]) * float(b["vy"]))
    if hx * hx + hy * hy < HOLE_R * HOLE_R and now < CAPTURE_SPEED:
        b["sunk"] = true
        b["rolling"] = false
        b["vx"] = 0.0
        b["vy"] = 0.0

# Runs until the ball stops, sinks, or MAX_STEPS pass. Returns the number of steps used.
static func settle(b: Dictionary, walls: Array, sand: Array, hole: Array) -> int:
    var n := 0
    while bool(b["rolling"]) and not bool(b["sunk"]) and n < MAX_STEPS:
        step(b, walls, sand, hole)
        n += 1
    return n

# Plays a list of [angle, power] strokes from the start. Returns the stroke number that sank the ball, or 0.
static func replay(start: Array, hole: Array, walls: Array, sand: Array, solution: Array) -> int:
    var b: Dictionary = new_ball(float(start[0]), float(start[1]))
    var k := 0
    for shot in solution:
        k += 1
        launch(b, float((shot as Array)[0]), float((shot as Array)[1]))
        settle(b, walls, sand, hole)
        if bool(b["sunk"]):
            return k
    return 0

static func _rect_ok(r: Variant) -> bool:
    if typeof(r) != TYPE_ARRAY or (r as Array).size() != 4:
        return false
    var a: Array = r
    return float(a[2]) >= 16.0 and float(a[3]) >= 16.0 and float(a[0]) >= 0.0 and float(a[1]) >= 0.0 and float(a[0]) + float(a[2]) <= W and float(a[1]) + float(a[3]) <= H

static func validate_level(lv: Dictionary, n: int, tag: String, state: Dictionary, errors: Array[String]) -> void:
    var p: Dictionary = lv.get("params", {})
    var start = p.get("start", [])
    var hole = p.get("hole", [])
    var walls = p.get("walls", [])
    var sand = p.get("sand", [])
    var sol = p.get("solution", [])
    var par: int = int(p.get("par", 0))
    if typeof(start) != TYPE_ARRAY or (start as Array).size() != 2 or typeof(hole) != TYPE_ARRAY or (hole as Array).size() != 2:
        errors.append(tag + ": start and hole must be [x, y]")
        return
    if typeof(walls) != TYPE_ARRAY or typeof(sand) != TYPE_ARRAY or typeof(sol) != TYPE_ARRAY:
        errors.append(tag + ": walls, sand and solution must be lists")
        return
    if (walls as Array).size() > 12 or (sand as Array).size() > 4:
        errors.append(tag + ": at most 12 walls and 4 sand patches")
        return
    for r in walls:
        if not _rect_ok(r):
            errors.append(tag + ": a wall is not a rectangle inside the course (at least 16 px thick)")
            return
    for r in sand:
        if not _rect_ok(r):
            errors.append(tag + ": a sand patch is not a rectangle inside the course")
            return
    var sx: float = float((start as Array)[0])
    var sy: float = float((start as Array)[1])
    var hx: float = float((hole as Array)[0])
    var hy: float = float((hole as Array)[1])
    if sx < 30.0 or sx > W - 30.0 or sy < 30.0 or sy > H - 30.0 or hx < 30.0 or hx > W - 30.0 or hy < 30.0 or hy > H - 30.0:
        errors.append(tag + ": start and hole must be at least 30 px from the edge")
        return
    for w in walls:
        var cl_s := Vector2(clampf(sx, float(w[0]), float(w[0]) + float(w[2])), clampf(sy, float(w[1]), float(w[1]) + float(w[3])))
        var cl_h := Vector2(clampf(hx, float(w[0]), float(w[0]) + float(w[2])), clampf(hy, float(w[1]), float(w[1]) + float(w[3])))
        if cl_s.distance_to(Vector2(sx, sy)) < BALL_R + 6.0 or cl_h.distance_to(Vector2(hx, hy)) < HOLE_R + BALL_R + 6.0:
            errors.append(tag + ": the start or the hole touches a wall")
            return
    if par < 1 or par > 3 or (sol as Array).size() != par:
        errors.append(tag + ": par must be 1-3 and equal the solution length")
        return
    if int(p.get("max_strokes", 0)) != par + 6:
        errors.append(tag + ": max_strokes must be par + 6")
    for shot in sol:
        if typeof(shot) != TYPE_ARRAY or (shot as Array).size() != 2 or float((shot as Array)[1]) < MIN_POWER or float((shot as Array)[1]) > MAX_POWER:
            errors.append(tag + ": a stored stroke must be [angle, power 10-100]")
            return
    var sunk_at: int = replay(start, hole, walls, sand, sol)
    if sunk_at != par:
        errors.append(tag + ": the stored strokes sink the ball at stroke %d, expected %d" % [sunk_at, par])
    var stars: Dictionary = lv.get("stars", {})
    var three: int = int(stars.get("three_moves", -1))
    var two: int = int(stars.get("two_moves", -1))
    if three != par or two < three:
        errors.append(tag + ": three_moves must equal par and two_moves must not be lower")
    var count: int = (walls as Array).size()
    if count < int(state.get("mg_walls", 0)):
        errors.append(tag + ": the number of walls must never fall")
    state["mg_walls"] = count
