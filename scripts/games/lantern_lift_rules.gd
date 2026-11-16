extends RefCounted
# Phase 51: Lantern Lift rules. Tap to lift a lantern through the gaps in a scrolling row of cloud gates.
const GATE_POINTS := 10
const FIELD_HEIGHT := 560.0

static func required_params() -> Array:
    return ["gates", "gate_gap", "spacing", "scroll_speed", "lift_speed", "gravity", "centers"]

static func apex(lift_speed: float, gravity: float) -> float:
    return lift_speed * lift_speed / (2.0 * gravity)

static func max_score(gates: int) -> int:
    return gates * GATE_POINTS

# True when a lantern of radius r at height py fits inside the gap centred on centre_y.
static func in_gap(py: float, r: float, centre_y: float, gap: float) -> bool:
    return py - r >= centre_y - gap * 0.5 and py + r <= centre_y + gap * 0.5

static func validate_level(lv: Dictionary, n: int, tag: String, state: Dictionary, errors: Array[String]) -> void:
    var p: Dictionary = lv.get("params", {})
    var gates: int = int(p.get("gates", 0))
    var gap: float = float(p.get("gate_gap", 0.0))
    var spacing: float = float(p.get("spacing", 0.0))
    var scroll: float = float(p.get("scroll_speed", 0.0))
    var lift: float = float(p.get("lift_speed", 0.0))
    var g: float = float(p.get("gravity", 0.0))
    var centers = p.get("centers", [])
    if gates < 6 or gates > 40 or gates < int(state.get("ll_gates", 6)):
        errors.append(tag + ": gates must be 6-40 and never fall")
    if gap < 130.0 or gap > 260.0 or gap > float(state.get("ll_gap", 1000.0)) + 0.0001:
        errors.append(tag + ": gap must be 130-260 px and never grow")
    if scroll < 140.0 or scroll > 280.0 or scroll < float(state.get("ll_scroll", 0.0)) - 0.0001:
        errors.append(tag + ": scroll speed must be 140-280 px/s and never drop")
    if spacing < 260.0 or spacing > 440.0 or spacing / maxf(scroll, 1.0) < 1.1:
        errors.append(tag + ": gates need 260-440 px between them and at least 1.1 s apart")
    if lift < 330.0 or lift > 480.0 or g < 900.0 or g > 1400.0:
        errors.append(tag + ": lift speed or gravity out of range")
    elif apex(lift, g) < 60.0 or apex(lift, g) > 140.0:
        errors.append(tag + ": one tap must lift the lantern 60-140 px")
    if typeof(centers) != TYPE_ARRAY or (centers as Array).size() != gates:
        errors.append(tag + ": centers must list one height per gate")
        return
    var prev: float = -1.0
    for c in centers:
        var f: float = float(c)
        if f < 0.3 or f > 0.7:
            errors.append(tag + ": a gate centre is outside 0.3-0.7 of the field height")
            return
        if prev >= 0.0 and absf(f - prev) > 0.35 + 0.0001:
            errors.append(tag + ": neighbouring gates are too far apart vertically")
            return
        prev = f
    var bound: int = max_score(gates)
    var goal: int = int(lv.get("goal_score", 0))
    var stars: Dictionary = lv.get("stars", {})
    var two: int = int(stars.get("two_score", -1))
    var three: int = int(stars.get("three_score", -1))
    if goal <= 0 or goal > int(bound * 0.85):
        errors.append(tag + ": goal_score must be positive and at most 85 percent of the gates (%d)" % bound)
    if two < goal or three <= two or three > bound:
        errors.append(tag + ": need goal <= two_score < three_score <= every gate")
    if goal < int(state.get("ll_goal", 0)):
        errors.append(tag + ": goal must never fall as levels get harder")
    state["ll_gates"] = gates
    state["ll_gap"] = gap
    state["ll_scroll"] = scroll
    state["ll_goal"] = goal
