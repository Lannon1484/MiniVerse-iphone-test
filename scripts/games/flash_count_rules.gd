extends RefCounted
# Phase 51: Flash Count rules. Dots flash on screen for a moment; pick how many there were.

static func required_params() -> Array:
    return ["rounds", "counts", "max_dots", "show_time", "lives", "choices"]

static func points(streak: int) -> int:
    return 20 + mini(streak, 5) * 5

static func max_score(rounds: int) -> int:
    var total: int = 0
    for i in range(rounds):
        total += points(i)
    return total

# The answer buttons: `count` consecutive numbers that always include the answer; `offset` (0 .. count-1) sets where it sits.
static func choice_set(answer: int, count: int, offset: int) -> Array:
    var lo: int = maxi(1, answer - clampi(offset, 0, count - 1))
    var out: Array = []
    for i in range(count):
        out.append(lo + i)
    return out

static func validate_level(lv: Dictionary, n: int, tag: String, state: Dictionary, errors: Array[String]) -> void:
    var p: Dictionary = lv.get("params", {})
    var rounds: int = int(p.get("rounds", 0))
    var counts = p.get("counts", [])
    var max_dots: int = int(p.get("max_dots", 0))
    var show: float = float(p.get("show_time", 0.0))
    var lives: int = int(p.get("lives", 0))
    var choices: int = int(p.get("choices", 0))
    if rounds < 6 or rounds > 20 or rounds < int(state.get("fc_rounds", 6)):
        errors.append(tag + ": rounds must be 6-20 and never fall")
    if max_dots < 3 or max_dots > 12 or max_dots < int(state.get("fc_dots", 3)):
        errors.append(tag + ": max dots must be 3-12 and never fall")
    if show < 0.25 or show > 1.5 or show > float(state.get("fc_show", 1000.0)) + 0.0001 or show < 0.05 * float(max_dots) + 0.1 - 0.0001:
        errors.append(tag + ": show time must be 0.25-1.5 s, never grow, and give at least 0.05 s per dot plus 0.1 s")
    if lives < 1 or lives > 4 or lives > int(state.get("fc_lives", 99)):
        errors.append(tag + ": lives must be 1-4 and never grow")
    if choices < 3 or choices > 5:
        errors.append(tag + ": choices must be 3-5")
    if typeof(counts) != TYPE_ARRAY or (counts as Array).size() != rounds:
        errors.append(tag + ": counts must list one number per round")
        return
    for v in counts:
        if int(v) < 1 or int(v) > max_dots:
            errors.append(tag + ": a round shows a number of dots outside 1..max_dots")
            return
    var bound: int = max_score(rounds)
    var goal: int = int(lv.get("goal_score", 0))
    var stars: Dictionary = lv.get("stars", {})
    var two: int = int(stars.get("two_score", -1))
    var three: int = int(stars.get("three_score", -1))
    if goal <= 0 or goal > int(bound * 0.75):
        errors.append(tag + ": goal_score must be positive and at most 75 percent of a perfect run (%d)" % bound)
    if two < goal or three <= two or three > int(bound * 0.92):
        errors.append(tag + ": need goal <= two_score < three_score <= 92 percent of a perfect run")
    if goal < int(state.get("fc_goal", 0)):
        errors.append(tag + ": goal must never fall as levels get harder")
    state["fc_rounds"] = rounds
    state["fc_dots"] = max_dots
    state["fc_show"] = show
    state["fc_lives"] = lives
    state["fc_goal"] = goal
