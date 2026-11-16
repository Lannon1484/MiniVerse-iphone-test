extends RefCounted
# Phase 55: Bumper Bounce rules. Launch balls into a field of round bumpers. Every bump scores; the ball falls under gravity.
# Plain floats and a fixed 1/120 s step, no trigonometry in a flight. tools/gen_levels_batch_g.py has a line-for-line port of step()
# that the generator uses to find the best launches (stored as `plan`, as velocities) and to set the goals.
const W := 360.0
const H := 520.0
const BALL_R := 7.0
const G := 420.0
const DT := 1.0 / 120.0
const LAUNCH_X := 180.0
const LAUNCH_Y := 500.0
const VMAX := 820.0
const REST := 0.9
const BUMP_REST := 1.0
const KICK := 60.0
const MAX_STEPS := 3000

static func required_params() -> Array:
    return ["bumpers", "balls", "plan", "best"]

static func new_ball(vx: float, vy: float) -> Dictionary:
    var l: float = sqrt(vx * vx + vy * vy)
    if l > VMAX:
        vx = vx / l * VMAX
        vy = vy / l * VMAX
    return {"x": LAUNCH_X, "y": LAUNCH_Y, "vx": vx, "vy": vy, "alive": true, "steps": 0}

# Launch velocity from an angle in degrees (90 = straight up) and a power 20-100.
static func velocity(angle_deg: float, power: float) -> Array:
    var a: float = deg_to_rad(angle_deg)
    var sp: float = clampf(power, 20.0, 100.0) / 100.0 * VMAX
    return [cos(a) * sp, -sin(a) * sp]

# One fixed step; returns the points scored. bumpers: [[x, y, r, value], ...]
static func step(b: Dictionary, bumpers: Array) -> int:
    if not bool(b["alive"]):
        return 0
    var vx: float = float(b["vx"])
    var vy: float = float(b["vy"]) + G * DT
    var x: float = float(b["x"]) + vx * DT
    var y: float = float(b["y"]) + vy * DT
    b["steps"] = int(b["steps"]) + 1
    if x < BALL_R:
        x = BALL_R
        vx = absf(vx) * REST
    elif x > W - BALL_R:
        x = W - BALL_R
        vx = -absf(vx) * REST
    if y < BALL_R:
        y = BALL_R
        vy = absf(vy) * REST
    var pts := 0
    for bm in bumpers:
        var dx: float = x - float(bm[0])
        var dy: float = y - float(bm[1])
        var reach: float = float(bm[2]) + BALL_R
        var d2: float = dx * dx + dy * dy
        if d2 >= reach * reach or d2 < 0.000001:
            continue
        var d: float = sqrt(d2)
        var nx: float = dx / d
        var ny: float = dy / d
        x = float(bm[0]) + nx * reach
        y = float(bm[1]) + ny * reach
        var vn: float = vx * nx + vy * ny
        if vn < 0.0:
            vx = vx - (1.0 + BUMP_REST) * vn * nx + nx * KICK
            vy = vy - (1.0 + BUMP_REST) * vn * ny + ny * KICK
            pts += int(bm[3])
    b["x"] = x
    b["y"] = y
    b["vx"] = vx
    b["vy"] = vy
    if y > H + BALL_R or int(b["steps"]) >= MAX_STEPS:
        b["alive"] = false
    return pts

# Flies one whole launch and returns its score.
static func fly(vx: float, vy: float, bumpers: Array) -> int:
    var b: Dictionary = new_ball(vx, vy)
    var total := 0
    while bool(b["alive"]):
        total += step(b, bumpers)
    return total

static func plan_total(bumpers: Array, plan: Array) -> int:
    var n := 0
    for l in plan:
        n += fly(float(l[0]), float(l[1]), bumpers)
    return n

# Position after n steps in free flight, for the aiming dots.
static func ball_after(vx: float, vy: float, n: int) -> Array:
    var nf: float = float(n)
    return [LAUNCH_X + vx * nf * DT, LAUNCH_Y + vy * nf * DT + G * DT * DT * nf * (nf + 1.0) * 0.5]

static func validate_level(lv: Dictionary, n: int, tag: String, state: Dictionary, errors: Array[String]) -> void:
    var p: Dictionary = lv.get("params", {})
    var bumpers = p.get("bumpers", [])
    var plan = p.get("plan", [])
    var balls: int = int(p.get("balls", 0))
    if typeof(bumpers) != TYPE_ARRAY or typeof(plan) != TYPE_ARRAY or (bumpers as Array).size() < 4 or (bumpers as Array).size() > 14:
        errors.append(tag + ": 4-14 bumpers")
        return
    if balls < 3 or balls > 6 or (plan as Array).size() != balls:
        errors.append(tag + ": 3-6 balls and one planned launch per ball")
        return
    for i in range((bumpers as Array).size()):
        var b = bumpers[i]
        if typeof(b) != TYPE_ARRAY or (b as Array).size() != 4:
            errors.append(tag + ": a bumper must be [x, y, radius, value]")
            return
        var r: float = float(b[2])
        if r < 14.0 or r > 36.0 or float(b[0]) < r + 10.0 or float(b[0]) > W - r - 10.0 or float(b[1]) < 60.0 or float(b[1]) > 420.0 or int(b[3]) < 5 or int(b[3]) > 50:
            errors.append(tag + ": a bumper is outside the field or has a bad size or value")
            return
        for j in range(i):
            var o = bumpers[j]
            if Vector2(float(b[0]), float(b[1])).distance_to(Vector2(float(o[0]), float(o[1]))) < r + float(o[2]) + 2.0 * BALL_R + 4.0:
                errors.append(tag + ": two bumpers are too close together for the ball to pass")
                return
    for l in plan:
        if typeof(l) != TYPE_ARRAY or (l as Array).size() != 2 or float(l[1]) >= 0.0 or sqrt(float(l[0]) * float(l[0]) + float(l[1]) * float(l[1])) > VMAX + 0.001:
            errors.append(tag + ": a planned launch must be [vx, vy] pointing up and no faster than the launcher's top speed")
            return
    var total: int = plan_total(bumpers, plan)
    if total != int(p.get("best", -1)):
        errors.append(tag + ": the planned launches score %d, not the stored best" % total)
    var goal: int = int(lv.get("goal_score", 0))
    var stars: Dictionary = lv.get("stars", {})
    var two: int = int(stars.get("two_score", -1))
    var three: int = int(stars.get("three_score", -1))
    if goal <= 0 or goal > int(total * 0.85):
        errors.append(tag + ": goal_score must be positive and at most 85 percent of the planned launches (%d)" % total)
    if two < goal or three <= two or three > total:
        errors.append(tag + ": need goal <= two_score < three_score <= the planned total")
    if balls > int(state.get("bu_balls", 9)):
        errors.append(tag + ": the number of balls must never rise")
    state["bu_balls"] = balls
