extends RefCounted
# Phase 49: Stop the Clock rules. Angles are in degrees, 0 = straight up, increasing clockwise.
const PERFECT_POINTS := 100
const GOOD_POINTS := 60
const STREAK_STEP := 10
const STREAK_CAP := 5
const MAX_FINAL_SPEED := 320.0

static func required_params() -> Array:
    return ["stops", "speed", "speed_gain", "arc_width", "perfect_half", "arcs", "strikes", "reverse_chance", "arc_drift"]

static func angle_distance(a: float, b: float) -> float:
    var d: float = fposmod(a - b, 360.0)
    return minf(d, 360.0 - d)

# Distance from the hand to the nearest arc centre.
static func nearest_distance(hand: float, centres: Array) -> float:
    var best: float = 360.0
    for c in centres:
        best = minf(best, angle_distance(hand, float(c)))
    return best

# "perfect", "good" or "miss".
static func judge(hand: float, centres: Array, arc_width: float, perfect_half: float) -> String:
    var d: float = nearest_distance(hand, centres)
    if d <= perfect_half:
        return "perfect"
    if d <= arc_width * 0.5:
        return "good"
    return "miss"

# `streak` = successful stops in a row before this one.
static func points(grade: String, streak: int) -> int:
    var base: int = PERFECT_POINTS if grade == "perfect" else (GOOD_POINTS if grade == "good" else 0)
    if base == 0:
        return 0
    return base + mini(streak, STREAK_CAP) * STREAK_STEP

static func max_score(stops: int) -> int:
    var total: int = 0
    for i in range(stops):
        total += PERFECT_POINTS + mini(i, STREAK_CAP) * STREAK_STEP
    return total

static func final_speed(speed: float, gain: float, stops: int) -> float:
    return speed + gain * float(maxi(0, stops - 1))

static func validate_level(lv: Dictionary, n: int, tag: String, state: Dictionary, errors: Array[String]) -> void:
    var p: Dictionary = lv.get("params", {})
    var stops: int = int(p.get("stops", 0))
    var speed: float = float(p.get("speed", 0.0))
    var gain: float = float(p.get("speed_gain", -1.0))
    var width: float = float(p.get("arc_width", 0.0))
    var perfect: float = float(p.get("perfect_half", 0.0))
    var arcs: int = int(p.get("arcs", 0))
    var strikes: int = int(p.get("strikes", 0))
    var reverse: float = float(p.get("reverse_chance", -1.0))
    var drift: float = float(p.get("arc_drift", -1.0))
    if stops < 4 or stops > 14 or stops < int(state.get("sc_stops", 0)):
        errors.append(tag + ": stops must be 4-14 and never fall")
    if speed < 80.0 or speed > 340.0 or speed < float(state.get("sc_speed", 0.0)) - 0.0001:
        errors.append(tag + ": speed must be 80-340 degrees per second and never fall")
    if gain < 0.0 or gain > 24.0 or gain < float(state.get("sc_gain", 0.0)) - 0.0001:
        errors.append(tag + ": speed gain must be 0-24 and never fall")
    var top_speed: float = final_speed(speed, gain, stops)
    if top_speed > MAX_FINAL_SPEED:
        errors.append(tag + ": the hand ends faster than %d degrees per second" % int(MAX_FINAL_SPEED))
    if width < 30.0 or width > 80.0 or width > float(state.get("sc_width", 1000.0)) + 0.0001:
        errors.append(tag + ": arc width must be 30-80 degrees and never grow")
    if perfect < 6.0 or perfect > width * 0.35 or perfect > float(state.get("sc_perfect", 1000.0)) + 0.0001:
        errors.append(tag + ": perfect zone must be at least 6 degrees, at most 35 percent of the arc, and never grow")
    if top_speed > 0.0 and (2.0 * perfect / top_speed < 0.05 or width / top_speed < 0.1):
        errors.append(tag + ": the zones pass too quickly at the top speed (perfect needs 0.05 s, the arc 0.10 s)")
    if arcs < 1 or arcs > 2 or arcs < int(state.get("sc_arcs", 1)):
        errors.append(tag + ": arcs must be 1-2 and never fall")
    if strikes < 1 or strikes > 4 or strikes > int(state.get("sc_strikes", 99)):
        errors.append(tag + ": strikes must be 1-4 and never grow")
    if reverse < 0.0 or reverse > 0.5 or reverse < float(state.get("sc_reverse", 0.0)) - 0.0001:
        errors.append(tag + ": reverse chance must be 0-0.5 and never fall")
    if drift < 0.0 or drift > 40.0 or drift < float(state.get("sc_drift", 0.0)) - 0.0001:
        errors.append(tag + ": arc drift must be 0-40 and never fall")
    var bound: int = max_score(stops)
    var goal: int = int(lv.get("goal_score", 0))
    var stars: Dictionary = lv.get("stars", {})
    var two: int = int(stars.get("two_score", -1))
    var three: int = int(stars.get("three_score", -1))
    if goal <= 0 or goal > int(bound * 0.8):
        errors.append(tag + ": goal_score must be positive and at most 80 percent of a flawless run (%d)" % bound)
    if two < goal or three <= two or three > int(bound * 0.95):
        errors.append(tag + ": need goal <= two_score < three_score <= 95 percent of a flawless run")
    if goal < int(state.get("sc_goal", 0)):
        errors.append(tag + ": goal must never fall as levels get harder")
    state["sc_stops"] = stops
    state["sc_speed"] = speed
    state["sc_gain"] = gain
    state["sc_width"] = width
    state["sc_perfect"] = perfect
    state["sc_arcs"] = arcs
    state["sc_strikes"] = strikes
    state["sc_reverse"] = reverse
    state["sc_drift"] = drift
    state["sc_goal"] = goal
