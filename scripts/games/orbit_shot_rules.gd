extends RefCounted
# Phase 53: Orbit Shot rules. A ship circles a planet. Tap to fire a bolt straight out from where the ship is.
# Targets circle on their own rings, so the shot has to lead them. Plain floats and a fixed step keep the maths exact.
const W := 360.0
const H := 520.0
const CX := 180.0
const CY := 260.0
const SHIP_R := 62.0
const SHIP_A0 := -1.5707963267948966
const DT := 1.0 / 120.0
const COOLDOWN := 0.22
const MIN_SPIN_GAP := 0.45
const TAU_VALUE := 10

static func required_params() -> Array:
    return ["ship_spin", "bolt_speed", "shots", "round_s", "targets"]

static func wrap_angle(a: float) -> float:
    var r: float = fposmod(a + PI, TAU) - PI
    return r

static func ship_angle(spin: float, t: float) -> float:
    return SHIP_A0 + spin * t

static func target_angle(tg: Dictionary, t: float) -> float:
    return float(tg["a"]) + float(tg["w"]) * t

# True when a bolt fired at time t_fire would pass through the target (margin < 1 asks for a safer, more central hit).
static func will_hit(spin: float, bolt_speed: float, t_fire: float, tg: Dictionary, margin: float) -> bool:
    var tau: float = (float(tg["r"]) - SHIP_R) / bolt_speed
    var d: float = wrap_angle(target_angle(tg, t_fire + tau) - ship_angle(spin, t_fire))
    return absf(d) * float(tg["r"]) <= float(tg["h"]) * margin

static func total_value(targets: Array) -> int:
    var n := 0
    for t in targets:
        n += int((t as Dictionary)["v"])
    return n

static func validate_level(lv: Dictionary, n: int, tag: String, state: Dictionary, errors: Array[String]) -> void:
    var p: Dictionary = lv.get("params", {})
    var spin: float = float(p.get("ship_spin", 0.0))
    var speed: float = float(p.get("bolt_speed", 0.0))
    var shots: int = int(p.get("shots", 0))
    var round_s: float = float(p.get("round_s", 0.0))
    var targets = p.get("targets", [])
    if absf(spin) < 0.6 or absf(spin) > 2.4:
        errors.append(tag + ": ship spin must be 0.6-2.4 rad/s either way")
    if speed < 280.0 or speed > 560.0:
        errors.append(tag + ": bolt speed must be 280-560 px/s")
    if round_s < 25.0 or round_s > 75.0:
        errors.append(tag + ": round must last 25-75 s")
    if typeof(targets) != TYPE_ARRAY or (targets as Array).size() < 3 or (targets as Array).size() > 18:
        errors.append(tag + ": 3-18 targets")
        return
    var count: int = (targets as Array).size()
    if count < int(state.get("os_count", 3)):
        errors.append(tag + ": the number of targets must never fall")
    if shots < int(ceil(float(count) * 1.2)) or shots > count * 3:
        errors.append(tag + ": shots must be 1.2-3 times the target count")
    var min_h := 999.0
    for tg in targets:
        if typeof(tg) != TYPE_DICTIONARY:
            errors.append(tag + ": a target is not an object")
            return
        var r: float = float(tg.get("r", 0.0))
        var h: float = float(tg.get("h", 0.0))
        var w: float = float(tg.get("w", 0.0))
        var v: int = int(tg.get("v", 0))
        if r < 95.0 or r > 168.0 or h < 9.0 or h > 24.0 or v < 10 or v > 40 or absf(w) < 0.1 or absf(w) > 2.6:
            errors.append(tag + ": a target has a ring, size, spin or value out of range")
            return
        if absf(w - spin) < MIN_SPIN_GAP:
            errors.append(tag + ": a target turns at almost the ship's speed and could stay out of reach")
            return
        min_h = minf(min_h, h)
    if min_h > float(state.get("os_h", 999.0)) + 0.0001:
        errors.append(tag + ": targets must never get bigger")
    var best: int = total_value(targets)
    var goal: int = int(lv.get("goal_score", 0))
    var stars: Dictionary = lv.get("stars", {})
    var two: int = int(stars.get("two_score", -1))
    var three: int = int(stars.get("three_score", -1))
    if goal <= 0 or goal > int(best * 0.85):
        errors.append(tag + ": goal_score must be positive and at most 85 percent of all targets (%d)" % best)
    if two < goal or three <= two or three > best:
        errors.append(tag + ": need goal <= two_score < three_score <= every target")
    state["os_count"] = count
    state["os_h"] = min_h
