extends RefCounted
# Phase 49: Pulse Pop rules. Pure functions, no UI, so tests can run them without a scene.
#
# Each bubble has a ring that shrinks toward its edge. The ring ratio is ring radius / bubble radius:
# it starts at RING_START, is exactly 1.0 when ring and bubble edge meet, and keeps shrinking until the bubble fizzles.
const RING_START := 2.0
const PERFECT_POINTS := 30
const GOOD_POINTS := 15
const COMBO_STEP := 2
const COMBO_CAP := 10
const FIRST_SPAWN := 0.3

static func required_params() -> Array:
    return ["round_seconds", "shrink_time", "max_active", "spawn_gap", "bubble_size", "good_window", "perfect_window", "decoy_chance", "decoy_penalty", "drift_speed"]

static func ring_ratio(age: float, shrink_time: float) -> float:
    return RING_START - (RING_START - 1.0) * age / shrink_time

# "perfect", "good", "early" (ring still far out) or "late" (ring already past the edge).
static func judge(ratio: float, perfect: float, good: float) -> String:
    var d: float = absf(ratio - 1.0)
    if d <= perfect:
        return "perfect"
    if d <= good:
        return "good"
    return "early" if ratio > 1.0 else "late"

static func points(grade: String, combo: int) -> int:
    var base: int = PERFECT_POINTS if grade == "perfect" else (GOOD_POINTS if grade == "good" else 0)
    if base == 0:
        return 0
    return base + mini(combo, COMBO_CAP) * COMBO_STEP

# The age at which a bubble fizzles because its ring went past the late edge of the good window.
static func lifetime(shrink_time: float, good: float) -> float:
    return shrink_time * (1.0 + good)

static func expired(age: float, shrink_time: float, good: float) -> bool:
    return ring_ratio(age, shrink_time) < 1.0 - good

# Seconds between bubbles once the field is as busy as it is allowed to get.
static func effective_gap(spawn_gap: float, shrink_time: float, good: float, max_active: int) -> float:
    return maxf(spawn_gap, lifetime(shrink_time, good) / float(maxi(1, max_active)))

static func max_pops(round_seconds: float, spawn_gap: float, shrink_time: float, good: float, max_active: int) -> int:
    var gap: float = effective_gap(spawn_gap, shrink_time, good, max_active)
    return maxi(1, floori(maxf(0.0, round_seconds - FIRST_SPAWN - shrink_time) / gap) + 1)

# Highest score a flawless round could reach: every bubble popped perfectly in one unbroken combo.
static func max_score(round_seconds: float, spawn_gap: float, shrink_time: float, good: float, max_active: int) -> int:
    var total: int = 0
    for i in range(max_pops(round_seconds, spawn_gap, shrink_time, good, max_active)):
        total += PERFECT_POINTS + mini(i, COMBO_CAP) * COMBO_STEP
    return total

static func validate_level(lv: Dictionary, n: int, tag: String, state: Dictionary, errors: Array[String]) -> void:
    var p: Dictionary = lv.get("params", {})
    var round_s: float = float(p.get("round_seconds", 0.0))
    var shrink: float = float(p.get("shrink_time", 0.0))
    var active: int = int(p.get("max_active", 0))
    var gap: float = float(p.get("spawn_gap", 0.0))
    var size: float = float(p.get("bubble_size", 0.0))
    var good: float = float(p.get("good_window", 0.0))
    var perfect: float = float(p.get("perfect_window", 0.0))
    var decoy: float = float(p.get("decoy_chance", -1.0))
    var penalty: int = int(p.get("decoy_penalty", -1))
    var drift: float = float(p.get("drift_speed", -1.0))
    if round_s < 12.0 or round_s > 40.0 or round_s > float(state.get("pp_round", 1000.0)) + 0.0001:
        errors.append(tag + ": round time must be 12-40 s and never grow")
    if shrink < 0.6 or shrink > 2.4 or shrink > float(state.get("pp_shrink", 1000.0)) + 0.0001:
        errors.append(tag + ": ring time must be 0.6-2.4 s and never grow")
    if active < 1 or active > 5 or active < int(state.get("pp_active", 1)):
        errors.append(tag + ": max_active must be 1-5 and never fall")
    if gap < 0.35 or gap > 2.0 or gap > float(state.get("pp_gap", 1000.0)) + 0.0001:
        errors.append(tag + ": spawn gap must be 0.35-2.0 s and never grow")
    if size < 56.0 or size > 120.0 or size > float(state.get("pp_size", 1000.0)) + 0.0001:
        errors.append(tag + ": bubble size must be 56-120 px (finger friendly) and never grow")
    if good < 0.08 or good > 0.35 or good > float(state.get("pp_good", 1000.0)) + 0.0001:
        errors.append(tag + ": good window must be 0.08-0.35 and never widen")
    if perfect < 0.03 or perfect > good * 0.7 or perfect > float(state.get("pp_perfect", 1000.0)) + 0.0001:
        errors.append(tag + ": perfect window must be 0.03 up to 70 percent of the good window and never widen")
    if perfect * shrink < 0.05 or good * shrink < 0.12:
        errors.append(tag + ": the windows are too short in real time (perfect needs 0.05 s, good needs 0.12 s)")
    if decoy < 0.0 or decoy > 0.4 or decoy < float(state.get("pp_decoy", 0.0)) - 0.0001:
        errors.append(tag + ": decoy chance must be 0-0.4 and never fall")
    if penalty < 0 or penalty > 40 or (decoy > 0.0 and penalty < 1):
        errors.append(tag + ": decoys need a penalty of 1-40 points")
    if drift < 0.0 or drift > 70.0 or drift < float(state.get("pp_drift", 0.0)) - 0.0001:
        errors.append(tag + ": drift speed must be 0-70 and never fall")
    var bound: int = max_score(round_s, gap, shrink, good, active)
    var goal: int = int(lv.get("goal_score", 0))
    var stars: Dictionary = lv.get("stars", {})
    var two: int = int(stars.get("two_score", -1))
    var three: int = int(stars.get("three_score", -1))
    if goal <= 0 or goal > int(bound * 0.55):
        errors.append(tag + ": goal_score must be positive and at most 55 percent of a flawless round (%d)" % bound)
    if two < goal or three <= two or three > int(bound * 0.8):
        errors.append(tag + ": need goal <= two_score < three_score <= 80 percent of a flawless round")
    if goal < int(state.get("pp_goal", 0)):
        errors.append(tag + ": goal must never fall as levels get harder")
    state["pp_round"] = round_s
    state["pp_shrink"] = shrink
    state["pp_active"] = active
    state["pp_gap"] = gap
    state["pp_size"] = size
    state["pp_good"] = good
    state["pp_perfect"] = perfect
    state["pp_decoy"] = decoy
    state["pp_drift"] = drift
    state["pp_goal"] = goal
