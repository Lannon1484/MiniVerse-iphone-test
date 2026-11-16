extends RefCounted
# Phase 54: Sling Sprites rules. A sprite is flung from the slingshot and flies in a parabola, popping every gem it touches.
# A fixed 1/120 s step (speed first, then position) means a stored shot always flies the same way.
# tools/gen_levels_batch_f.py has a line-for-line port of step() that the level generator uses to prove every level.
const W := 360.0
const H := 480.0
const PIVOT_X := 50.0
const PIVOT_Y := 400.0
const G := 560.0
const VMAX := 640.0
const DRAG_MAX := 150.0
const DT := 1.0 / 120.0
const BALL_R := 6.0
const GEM_R := 14.0
const MAX_STEPS := 1500

static func required_params() -> Array:
    return ["gems", "walls", "par", "max_shots", "solution"]

# A fresh sprite leaving the slingshot with velocity (vx, vy).
static func new_ball(vx: float, vy: float) -> Dictionary:
    var l: float = sqrt(vx * vx + vy * vy)
    if l > VMAX:
        vx = vx / l * VMAX
        vy = vy / l * VMAX
    return {"x": PIVOT_X, "y": PIVOT_Y, "vx": vx, "vy": vy, "alive": true, "steps": 0}

# gems: [[x, y], ...] and alive: a parallel list of bools. Returns how many gems this step popped.
static func step(b: Dictionary, gems: Array, alive: Array, walls: Array) -> int:
    if not bool(b["alive"]):
        return 0
    b["vy"] = float(b["vy"]) + G * DT
    b["x"] = float(b["x"]) + float(b["vx"]) * DT
    b["y"] = float(b["y"]) + float(b["vy"]) * DT
    b["steps"] = int(b["steps"]) + 1
    var x: float = float(b["x"])
    var y: float = float(b["y"])
    for w in walls:
        if x >= float(w[0]) - BALL_R and x <= float(w[0]) + float(w[2]) + BALL_R and y >= float(w[1]) - BALL_R and y <= float(w[1]) + float(w[3]) + BALL_R:
            b["alive"] = false
            return 0
    var popped := 0
    var reach: float = (GEM_R + BALL_R) * (GEM_R + BALL_R)
    for i in range(gems.size()):
        if not bool(alive[i]):
            continue
        var dx: float = x - float(gems[i][0])
        var dy: float = y - float(gems[i][1])
        if dx * dx + dy * dy <= reach:
            alive[i] = false
            popped += 1
    if y > H or x > W + 40.0 or x < -40.0 or int(b["steps"]) >= MAX_STEPS:
        b["alive"] = false
    return popped

# Flies one whole shot. Returns the number of gems it popped.
static func fly(vx: float, vy: float, gems: Array, alive: Array, walls: Array) -> int:
    var b: Dictionary = new_ball(vx, vy)
    var n := 0
    while bool(b["alive"]):
        n += step(b, gems, alive, walls)
    return n

# Shots needed to pop every gem with the given shots, or 0 if they do not (the position of the shot that finishes the job).
static func replay(gems: Array, walls: Array, shots: Array) -> int:
    var alive: Array = []
    for g in gems:
        alive.append(true)
    var left: int = gems.size()
    for k in range(shots.size()):
        left -= fly(float(shots[k][0]), float(shots[k][1]), gems, alive, walls)
        if left <= 0:
            return k + 1
    return 0

# The ball's position after n steps in free flight (no walls), used for the aiming dots.
static func ball_after(vx: float, vy: float, n: int) -> Vector2:
    var l: float = sqrt(vx * vx + vy * vy)
    if l > VMAX:
        vx = vx / l * VMAX
        vy = vy / l * VMAX
    var nf: float = float(n)
    return Vector2(PIVOT_X + vx * nf * DT, PIVOT_Y + vy * nf * DT + G * DT * DT * nf * (nf + 1.0) * 0.5)

static func _rect_ok(r) -> bool:
    if typeof(r) != TYPE_ARRAY or (r as Array).size() != 4:
        return false
    var x: float = float(r[0])
    var y: float = float(r[1])
    var w: float = float(r[2])
    var h: float = float(r[3])
    return w >= 16.0 and h >= 16.0 and x >= 0.0 and y >= 0.0 and x + w <= W and y + h <= H - 30.0

static func validate_level(lv: Dictionary, n: int, tag: String, state: Dictionary, errors: Array[String]) -> void:
    var p: Dictionary = lv.get("params", {})
    var gems = p.get("gems", [])
    var walls = p.get("walls", [])
    var sol = p.get("solution", [])
    var par: int = int(p.get("par", 0))
    if typeof(gems) != TYPE_ARRAY or typeof(walls) != TYPE_ARRAY or typeof(sol) != TYPE_ARRAY:
        errors.append(tag + ": gems, walls and solution must be lists")
        return
    if (gems as Array).size() < 1 or (gems as Array).size() > 12 or (walls as Array).size() > 8:
        errors.append(tag + ": 1-12 gems and at most 8 walls")
        return
    for g in gems:
        if typeof(g) != TYPE_ARRAY or (g as Array).size() != 2 or float(g[0]) < 70.0 or float(g[0]) > W - 20.0 or float(g[1]) < 24.0 or float(g[1]) > 420.0:
            errors.append(tag + ": a gem must be [x, y] inside the playfield")
            return
    for r in walls:
        if not _rect_ok(r):
            errors.append(tag + ": a wall is not a rectangle inside the playfield (at least 16 px thick)")
            return
    for w in walls:
        if float(w[0]) < PIVOT_X + 30.0 and float(w[1]) + float(w[3]) > PIVOT_Y - 60.0:
            errors.append(tag + ": a wall is too close to the slingshot")
            return
    if par < 1 or par > 3 or (sol as Array).size() != par:
        errors.append(tag + ": par must be 1-3 and equal the solution length")
        return
    if int(p.get("max_shots", 0)) != par + 3:
        errors.append(tag + ": max_shots must be par + 3")
    for shot in sol:
        if typeof(shot) != TYPE_ARRAY or (shot as Array).size() != 2 or sqrt(float(shot[0]) * float(shot[0]) + float(shot[1]) * float(shot[1])) > VMAX + 0.001:
            errors.append(tag + ": a stored shot must be [vx, vy] no faster than the slingshot's top speed")
            return
    var done_at: int = replay(gems, walls, sol)
    if done_at != par:
        errors.append(tag + ": the stored shots pop the last gem at shot %d, expected %d" % [done_at, par])
    var stars: Dictionary = lv.get("stars", {})
    var three: int = int(stars.get("three_moves", -1))
    var two: int = int(stars.get("two_moves", -1))
    if three != par or two < three:
        errors.append(tag + ": three_moves must equal par and two_moves must not be lower")
    if (gems as Array).size() < int(state.get("ss_gems", 1)):
        errors.append(tag + ": the number of gems must never fall")
    state["ss_gems"] = (gems as Array).size()
