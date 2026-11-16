extends RefCounted
# Phase 51: Gate Sorter rules. Items ride a belt; tap the bin that matches the oldest item's colour before it reaches the end.

static func required_params() -> Array:
    return ["items", "colors", "sequence", "item_time", "spawn_gap", "strikes"]

# A correct sort is worth 10 plus 2 per sort already in the streak (the streak bonus stops at 10).
static func points(streak: int) -> int:
    return 10 + mini(streak, 10) * 2

static func max_score(items: int) -> int:
    var total: int = 0
    for i in range(items):
        total += points(i)
    return total

static func validate_level(lv: Dictionary, n: int, tag: String, state: Dictionary, errors: Array[String]) -> void:
    var p: Dictionary = lv.get("params", {})
    var items: int = int(p.get("items", 0))
    var colors: int = int(p.get("colors", 0))
    var seq = p.get("sequence", [])
    var item_time: float = float(p.get("item_time", 0.0))
    var gap: float = float(p.get("spawn_gap", 0.0))
    var strikes: int = int(p.get("strikes", 0))
    if items < 12 or items > 60 or items < int(state.get("gs_items", 12)):
        errors.append(tag + ": items must be 12-60 and never fall")
    if colors < 2 or colors > 4 or colors < int(state.get("gs_colors", 2)):
        errors.append(tag + ": colours must be 2-4 and never fall")
        return
    if item_time < 1.0 or item_time > 3.4 or item_time > float(state.get("gs_time", 1000.0)) + 0.0001:
        errors.append(tag + ": item time must be 1.0-3.4 s and never grow")
    if gap < 0.45 or gap > 2.2 or gap > float(state.get("gs_gap", 1000.0)) + 0.0001:
        errors.append(tag + ": spawn gap must be 0.45-2.2 s and never grow")
    if gap > 0.0 and item_time / gap > 4.0:
        errors.append(tag + ": no more than four items may be on the belt at once")
    if strikes < 1 or strikes > 5 or strikes > int(state.get("gs_strikes", 99)):
        errors.append(tag + ": strikes must be 1-5 and never grow")
    if typeof(seq) != TYPE_ARRAY or (seq as Array).size() != items:
        errors.append(tag + ": the sequence must list one colour per item")
        return
    var distinct: Dictionary = {}
    var run: int = 0
    var last: int = -1
    for v in seq:
        var c: int = int(v)
        if c < 0 or c >= colors:
            errors.append(tag + ": the sequence holds a colour that does not exist")
            return
        distinct[c] = true
        run = run + 1 if c == last else 1
        last = c
        if run > 3:
            errors.append(tag + ": the same colour may not appear more than three times in a row")
            return
    if distinct.size() != colors:
        errors.append(tag + ": every colour must appear in the sequence")
    var bound: int = max_score(items)
    var goal: int = int(lv.get("goal_score", 0))
    var stars: Dictionary = lv.get("stars", {})
    var two: int = int(stars.get("two_score", -1))
    var three: int = int(stars.get("three_score", -1))
    if goal <= 0 or goal > int(bound * 0.75):
        errors.append(tag + ": goal_score must be positive and at most 75 percent of sorting everything (%d)" % bound)
    if two < goal or three <= two or three > int(bound * 0.92):
        errors.append(tag + ": need goal <= two_score < three_score <= 92 percent of sorting everything")
    if goal < int(state.get("gs_goal", 0)):
        errors.append(tag + ": goal must never fall as levels get harder")
    state["gs_items"] = items
    state["gs_colors"] = colors
    state["gs_time"] = item_time
    state["gs_gap"] = gap
    state["gs_strikes"] = strikes
    state["gs_goal"] = goal
