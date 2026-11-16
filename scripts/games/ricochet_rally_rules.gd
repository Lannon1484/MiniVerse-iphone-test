extends RefCounted
# Phase 54: Ricochet Rally rules. A bolt flies at a steady speed and bounces off walls and the edge of the board.
# Collect every gem before the bolt runs out of bounces. Plain floats and a fixed 1/120 s step, so a stored aim always
# flies the same way. tools/gen_levels_batch_f.py has a line-for-line port of step() that the level generator uses.
const W := 360.0
const H := 520.0
const BALL_R := 6.0
const GEM_R := 12.0
const SPEED := 420.0
const DT := 1.0 / 120.0
const MAX_STEPS := 2400
const START_Y := 480.0

static func required_params() -> Array:
    return ["start", "walls", "gems", "bounces", "assist", "par", "max_shots", "solution"]

# A fresh bolt leaving (x, y) in direction (dx, dy). The direction does not have to be a unit vector.
static func new_ball(x: float, y: float, dx: float, dy: float) -> Dictionary:
    var mag: float = sqrt(dx * dx + dy * dy)
    if mag < 0.000001:
        mag = 1.0
        dx = 0.0
        dy = -1.0
    return {"x": x, "y": y, "vx": dx / mag * SPEED, "vy": dy / mag * SPEED, "bounces": 0, "steps": 0, "alive": true}

static func _hits_wall(walls: Array, x: float, y: float) -> bool:
    for w in walls:
        if x > float(w[0]) - BALL_R and x < float(w[0]) + float(w[2]) + BALL_R and y > float(w[1]) - BALL_R and y < float(w[1]) + float(w[3]) + BALL_R:
            return true
    return false

# One fixed step. gems: [[x, y], ...] with a parallel `alive` list. Returns how many gems were collected this step.
static func step(b: Dictionary, walls: Array, gems: Array, alive: Array, max_bounces: int) -> int:
    if not bool(b["alive"]):
        return 0
    b["steps"] = int(b["steps"]) + 1
    var x: float = float(b["x"])
    var y: float = float(b["y"])
    var vx: float = float(b["vx"])
    var vy: float = float(b["vy"])
    var nx: float = x + vx * DT
    var hit_x := false
    if nx < BALL_R:
        nx = BALL_R
        hit_x = true
    elif nx > W - BALL_R:
        nx = W - BALL_R
        hit_x = true
    elif _hits_wall(walls, nx, y):
        nx = x
        hit_x = true
    if hit_x:
        vx = -vx
        b["bounces"] = int(b["bounces"]) + 1
    var ny: float = y + vy * DT
    var hit_y := false
    if ny < BALL_R:
        ny = BALL_R
        hit_y = true
    elif ny > H - BALL_R:
        ny = H - BALL_R
        hit_y = true
    elif _hits_wall(walls, nx, ny):
        ny = y
        hit_y = true
    if hit_y:
        vy = -vy
        b["bounces"] = int(b["bounces"]) + 1
    b["x"] = nx
    b["y"] = ny
    b["vx"] = vx
    b["vy"] = vy
    var got := 0
    var reach: float = (GEM_R + BALL_R) * (GEM_R + BALL_R)
    for i in range(gems.size()):
        if not bool(alive[i]):
            continue
        var dx: float = nx - float(gems[i][0])
        var dy: float = ny - float(gems[i][1])
        if dx * dx + dy * dy <= reach:
            alive[i] = false
            got += 1
    if int(b["bounces"]) > max_bounces or int(b["steps"]) >= MAX_STEPS:
        b["alive"] = false
    return got

# Flies one whole shot and returns the gems it collected.
static func fly(start: Array, dx: float, dy: float, walls: Array, gems: Array, alive: Array, max_bounces: int) -> int:
    var b: Dictionary = new_ball(float(start[0]), float(start[1]), dx, dy)
    var n := 0
    while bool(b["alive"]):
        n += step(b, walls, gems, alive, max_bounces)
    return n

# The shot number (1-based) that collects the last gem, or 0 when the shots do not collect them all.
static func replay(start: Array, walls: Array, gems: Array, max_bounces: int, shots: Array) -> int:
    var alive: Array = []
    for g in gems:
        alive.append(true)
    var left: int = gems.size()
    for k in range(shots.size()):
        left -= fly(start, float(shots[k][0]), float(shots[k][1]), walls, gems, alive, max_bounces)
        if left <= 0:
            return k + 1
    return 0

# The path a bolt would take, as points every `every` steps, until it has bounced more than `show_bounces` times.
static func trace(start: Array, dx: float, dy: float, walls: Array, show_bounces: int, every: int) -> Array:
    var b: Dictionary = new_ball(float(start[0]), float(start[1]), dx, dy)
    var no_gems: Array = []
    var points: Array = [[float(b["x"]), float(b["y"])]]
    var n := 0
    while bool(b["alive"]) and int(b["bounces"]) <= show_bounces and n < 900:
        step(b, walls, no_gems, no_gems, 99)
        n += 1
        if n % every == 0 or int(b["bounces"]) > show_bounces:
            points.append([float(b["x"]), float(b["y"])])
    return points

static func _rect_ok(r) -> bool:
    if typeof(r) != TYPE_ARRAY or (r as Array).size() != 4:
        return false
    var x: float = float(r[0])
    var y: float = float(r[1])
    var w: float = float(r[2])
    var h: float = float(r[3])
    return w >= 14.0 and h >= 14.0 and x >= 8.0 and y >= 8.0 and x + w <= W - 8.0 and y + h <= H - 8.0

static func validate_level(lv: Dictionary, n: int, tag: String, state: Dictionary, errors: Array[String]) -> void:
    var p: Dictionary = lv.get("params", {})
    var start = p.get("start", [])
    var walls = p.get("walls", [])
    var gems = p.get("gems", [])
    var sol = p.get("solution", [])
    var par: int = int(p.get("par", 0))
    var bounces: int = int(p.get("bounces", 0))
    var assist: int = int(p.get("assist", -1))
    if typeof(start) != TYPE_ARRAY or (start as Array).size() != 2 or typeof(walls) != TYPE_ARRAY or typeof(gems) != TYPE_ARRAY or typeof(sol) != TYPE_ARRAY:
        errors.append(tag + ": start, walls, gems and solution must be lists")
        return
    if float(start[0]) < 40.0 or float(start[0]) > W - 40.0 or float(start[1]) != START_Y:
        errors.append(tag + ": the launcher sits on the bottom row, 40 px from each side")
        return
    if (gems as Array).size() < 2 or (gems as Array).size() > 10 or (walls as Array).size() > 8:
        errors.append(tag + ": 2-10 gems and at most 8 walls")
        return
    for r in walls:
        if not _rect_ok(r):
            errors.append(tag + ": a wall is not a rectangle inside the board (at least 14 px thick)")
            return
        if float(r[1]) + float(r[3]) > START_Y - 40.0 and absf(float(r[0]) + float(r[2]) * 0.5 - float(start[0])) < float(r[2]) * 0.5 + 40.0:
            errors.append(tag + ": a wall sits on top of the launcher")
            return
    for g in gems:
        if typeof(g) != TYPE_ARRAY or (g as Array).size() != 2 or float(g[0]) < 30.0 or float(g[0]) > W - 30.0 or float(g[1]) < 30.0 or float(g[1]) > H - 40.0:
            errors.append(tag + ": a gem must be [x, y] inside the board")
            return
        for w in walls:
            if float(g[0]) > float(w[0]) - GEM_R - BALL_R and float(g[0]) < float(w[0]) + float(w[2]) + GEM_R + BALL_R and float(g[1]) > float(w[1]) - GEM_R - BALL_R and float(g[1]) < float(w[1]) + float(w[3]) + GEM_R + BALL_R:
                errors.append(tag + ": a gem is inside or touching a wall")
                return
    if bounces < 3 or bounces > 12 or assist < 0 or assist > 3:
        errors.append(tag + ": bounces must be 3-12 and assist 0-3")
        return
    if par < 1 or par > 3 or (sol as Array).size() != par:
        errors.append(tag + ": par must be 1-3 and equal the solution length")
        return
    if int(p.get("max_shots", 0)) != par + 2:
        errors.append(tag + ": max_shots must be par + 2")
    for shot in sol:
        if typeof(shot) != TYPE_ARRAY or (shot as Array).size() != 2 or float(shot[1]) >= 0.0:
            errors.append(tag + ": a stored shot must be a direction [dx, dy] that points up")
            return
    var done_at: int = replay(start, walls, gems, bounces, sol)
    if done_at != par:
        errors.append(tag + ": the stored shots collect the last gem at shot %d, expected %d" % [done_at, par])
    var stars: Dictionary = lv.get("stars", {})
    var three: int = int(stars.get("three_moves", -1))
    var two: int = int(stars.get("two_moves", -1))
    if three != par or two < three:
        errors.append(tag + ": three_moves must equal par and two_moves must not be lower")
    if (gems as Array).size() < int(state.get("rr_gems", 2)):
        errors.append(tag + ": the number of gems must never fall")
    if assist > int(state.get("rr_assist", 3)):
        errors.append(tag + ": the aiming help must never grow")
    state["rr_gems"] = (gems as Array).size()
    state["rr_assist"] = assist
