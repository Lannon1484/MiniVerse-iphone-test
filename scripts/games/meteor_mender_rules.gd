extends RefCounted
# Phase 51: Meteor Mender rules. Meteors fall toward the ground; tap each one to mend (destroy) it. Big ones take two taps.
const SMALL_POINTS := 10
const BIG_POINTS := 25
const TAP_PAD := 10.0
const BIG_SCALE := 1.35
const FIELD_HEIGHT := 560.0

static func required_params() -> Array:
    return ["round_seconds", "spawn_gap", "fall_speed", "meteor_size", "shields", "big_chance"]

static func spawns(round_seconds: float, spawn_gap: float) -> int:
    return maxi(1, floori((round_seconds - 1.5) / spawn_gap))

# Every meteor mended, none big: the ceiling the goals are measured against.
static func max_score(round_seconds: float, spawn_gap: float) -> int:
    return spawns(round_seconds, spawn_gap) * SMALL_POINTS

static func fall_time(speed: float) -> float:
    return FIELD_HEIGHT / speed

static func points(big: bool) -> int:
    return BIG_POINTS if big else SMALL_POINTS

static func hit(centre: Vector2, radius: float, p: Vector2) -> bool:
    return centre.distance_to(p) <= radius

static func validate_level(lv: Dictionary, n: int, tag: String, state: Dictionary, errors: Array[String]) -> void:
    var p: Dictionary = lv.get("params", {})
    var round_s: float = float(p.get("round_seconds", 0.0))
    var gap: float = float(p.get("spawn_gap", 0.0))
    var speed: float = float(p.get("fall_speed", 0.0))
    var size: float = float(p.get("meteor_size", 0.0))
    var shields: int = int(p.get("shields", 0))
    var big: float = float(p.get("big_chance", -1.0))
    if round_s < 15.0 or round_s > 40.0 or round_s > float(state.get("mm_round", 1000.0)) + 0.0001:
        errors.append(tag + ": round time must be 15-40 s and never grow")
    if gap < 0.4 or gap > 1.8 or gap > float(state.get("mm_gap", 1000.0)) + 0.0001:
        errors.append(tag + ": spawn gap must be 0.4-1.8 s and never grow")
    if speed < 90.0 or speed > 400.0 or speed < float(state.get("mm_speed", 0.0)) - 0.0001 or fall_time(maxf(speed, 1.0)) < 1.4:
        errors.append(tag + ": fall speed must be 90-400 px/s (at least 1.4 s to fall) and never drop")
    if size < 56.0 or size > 110.0 or size > float(state.get("mm_size", 1000.0)) + 0.0001:
        errors.append(tag + ": meteor size must be 56-110 px and never grow")
    if shields < 1 or shields > 5 or shields > int(state.get("mm_shields", 99)):
        errors.append(tag + ": shields must be 1-5 and never grow")
    if big < 0.0 or big > 0.4 or big < float(state.get("mm_big", 0.0)) - 0.0001:
        errors.append(tag + ": big-meteor chance must be 0-0.4 and never fall")
    var bound: int = max_score(round_s, gap)
    var goal: int = int(lv.get("goal_score", 0))
    var stars: Dictionary = lv.get("stars", {})
    var two: int = int(stars.get("two_score", -1))
    var three: int = int(stars.get("three_score", -1))
    if goal <= 0 or goal > int(bound * 0.65):
        errors.append(tag + ": goal_score must be positive and at most 65 percent of mending everything (%d)" % bound)
    if two < goal or three <= two or three > int(bound * 0.9):
        errors.append(tag + ": need goal <= two_score < three_score <= 90 percent of mending everything")
    if goal < int(state.get("mm_goal", 0)):
        errors.append(tag + ": goal must never fall as levels get harder")
    state["mm_round"] = round_s
    state["mm_gap"] = gap
    state["mm_speed"] = speed
    state["mm_size"] = size
    state["mm_shields"] = shields
    state["mm_big"] = big
    state["mm_goal"] = goal
