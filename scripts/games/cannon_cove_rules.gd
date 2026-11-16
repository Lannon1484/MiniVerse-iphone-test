extends RefCounted
# Phase 53: Cannon Cove rules. A shore cannon fires over the bay at ships sailing across. Balls fly in a parabola.
# Fixed 1/120 s steps with the same update order everywhere, so a ball's position after n steps has an exact formula.
const W := 360.0
const H := 480.0
const PIVOT_X := 30.0
const PIVOT_Y := 430.0
const G := 560.0
const VMAX := 600.0
const DRAG_MAX := 170.0
const DT := 1.0 / 120.0
const COOLDOWN := 0.35
const LANES := [250.0, 300.0, 350.0]
const HALF_H := 15.0

static func required_params() -> Array:
    return ["ships", "shots", "round_s"]

# x of the ship at time t; a ship is "out" before it spawns and after it has crossed the whole bay.
static func ship_x(sh: Dictionary, t: float) -> float:
    var dir: float = float(sh["dir"])
    var start: float = -float(sh["hw"]) if dir > 0.0 else W + float(sh["hw"])
    return start + dir * float(sh["speed"]) * (t - float(sh["t"]))

static func ship_active(sh: Dictionary, t: float) -> bool:
    if t < float(sh["t"]):
        return false
    var x: float = ship_x(sh, t)
    return x > -float(sh["hw"]) - 1.0 and x < W + float(sh["hw"]) + 1.0

static func lane_y(sh: Dictionary) -> float:
    return float(LANES[clampi(int(sh["lane"]), 0, LANES.size() - 1)])

# Where a ball launched with (vx, vy) is after n steps (semi-implicit Euler: speed first, then position).
static func ball_after(vx: float, vy: float, n: int) -> Vector2:
    var nf: float = float(n)
    return Vector2(PIVOT_X + vx * nf * DT, PIVOT_Y + vy * nf * DT + G * DT * DT * nf * (nf + 1.0) * 0.5)

# The launch velocity that puts the ball at (px, py) after n steps.
static func velocity_for(px: float, py: float, n: int) -> Vector2:
    var nf: float = float(n)
    var t: float = nf * DT
    return Vector2((px - PIVOT_X) / t, (py - PIVOT_Y - G * DT * DT * nf * (nf + 1.0) * 0.5) / t)

static func total_value(ships: Array) -> int:
    var n := 0
    for s in ships:
        n += int((s as Dictionary)["v"])
    return n

static func validate_level(lv: Dictionary, n: int, tag: String, state: Dictionary, errors: Array[String]) -> void:
    var p: Dictionary = lv.get("params", {})
    var ships = p.get("ships", [])
    var shots: int = int(p.get("shots", 0))
    var round_s: float = float(p.get("round_s", 0.0))
    if round_s < 25.0 or round_s > 75.0:
        errors.append(tag + ": round must last 25-75 s")
    if typeof(ships) != TYPE_ARRAY or (ships as Array).size() < 3 or (ships as Array).size() > 20:
        errors.append(tag + ": 3-20 ships")
        return
    var count: int = (ships as Array).size()
    if count < int(state.get("cc_count", 3)):
        errors.append(tag + ": the number of ships must never fall")
    if shots < int(ceil(float(count) * 1.2)) or shots > count * 3:
        errors.append(tag + ": shots must be 1.2-3 times the ship count")
    var min_hw := 999.0
    var max_speed := 0.0
    var last_end := 0.0
    for sh in ships:
        if typeof(sh) != TYPE_DICTIONARY:
            errors.append(tag + ": a ship is not an object")
            return
        var lane: int = int(sh.get("lane", -1))
        var dir: float = float(sh.get("dir", 0.0))
        var speed: float = float(sh.get("speed", 0.0))
        var hw: float = float(sh.get("hw", 0.0))
        var t0: float = float(sh.get("t", -1.0))
        var v: int = int(sh.get("v", 0))
        if lane < 0 or lane >= LANES.size() or (dir != 1.0 and dir != -1.0) or speed < 25.0 or speed > 150.0 or hw < 18.0 or hw > 40.0 or t0 < 0.0 or v < 10 or v > 40:
            errors.append(tag + ": a ship has a lane, direction, speed, size, start time or value out of range")
            return
        var crossing: float = (W + 2.0 * hw) / speed
        if t0 + crossing > round_s + 6.0:
            errors.append(tag + ": a ship would still be crossing long after the round ends")
            return
        last_end = maxf(last_end, t0 + crossing)
        min_hw = minf(min_hw, hw)
        max_speed = maxf(max_speed, speed)
    if min_hw > float(state.get("cc_hw", 999.0)) + 0.0001:
        errors.append(tag + ": ships must never get bigger")
    var best: int = total_value(ships)
    var goal: int = int(lv.get("goal_score", 0))
    var stars: Dictionary = lv.get("stars", {})
    var two: int = int(stars.get("two_score", -1))
    var three: int = int(stars.get("three_score", -1))
    if goal <= 0 or goal > int(best * 0.85):
        errors.append(tag + ": goal_score must be positive and at most 85 percent of all ships (%d)" % best)
    if two < goal or three <= two or three > best:
        errors.append(tag + ": need goal <= two_score < three_score <= every ship")
    state["cc_count"] = count
    state["cc_hw"] = min_hw
