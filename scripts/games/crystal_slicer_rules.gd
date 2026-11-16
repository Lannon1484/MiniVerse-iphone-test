extends RefCounted
# Phase 50: Crystal Slicer rules. Crystals fly up in arcs; swipe through them. Bombs cost points.
const CRYSTAL_POINTS := 10
const GOLD_POINTS := 30
const SWIPE_BONUS := 5
const SLICE_PAD := 8.0

static func required_params() -> Array:
    return ["round_seconds", "spawn_gap", "launch_speed", "gravity", "crystal_size", "per_wave", "bomb_chance", "gold_chance", "bomb_penalty"]

static func apex(speed: float, gravity: float) -> float:
    return speed * speed / (2.0 * gravity)

static func flight_time(speed: float, gravity: float) -> float:
    return 2.0 * speed / gravity

static func waves(round_seconds: float, spawn_gap: float) -> int:
    return maxi(1, floori((round_seconds - 1.0) / spawn_gap))

# Every crystal of every wave sliced, no gold: the ceiling the goals are measured against.
static func max_score(round_seconds: float, spawn_gap: float, per_wave: int) -> int:
    return waves(round_seconds, spawn_gap) * per_wave * CRYSTAL_POINTS

static func points(kind: String) -> int:
    return GOLD_POINTS if kind == "gold" else (CRYSTAL_POINTS if kind == "crystal" else 0)

# Slicing several crystals in one swipe earns a bonus.
static func swipe_bonus(count: int) -> int:
    return 0 if count < 2 else SWIPE_BONUS * count

static func segment_hits(a: Vector2, b: Vector2, centre: Vector2, radius: float) -> bool:
    return Geometry2D.get_closest_point_to_segment(centre, a, b).distance_to(centre) <= radius

static func validate_level(lv: Dictionary, n: int, tag: String, state: Dictionary, errors: Array[String]) -> void:
    var p: Dictionary = lv.get("params", {})
    var round_s: float = float(p.get("round_seconds", 0.0))
    var gap: float = float(p.get("spawn_gap", 0.0))
    var speed: float = float(p.get("launch_speed", 0.0))
    var g: float = float(p.get("gravity", 0.0))
    var size: float = float(p.get("crystal_size", 0.0))
    var wave: int = int(p.get("per_wave", 0))
    var bomb: float = float(p.get("bomb_chance", -1.0))
    var gold: float = float(p.get("gold_chance", -1.0))
    var penalty: int = int(p.get("bomb_penalty", -1))
    if round_s < 15.0 or round_s > 40.0 or round_s > float(state.get("cs_round", 1000.0)) + 0.0001:
        errors.append(tag + ": round time must be 15-40 s and never grow")
    if gap < 0.45 or gap > 1.8 or gap > float(state.get("cs_gap", 1000.0)) + 0.0001:
        errors.append(tag + ": spawn gap must be 0.45-1.8 s and never grow")
    if speed < 520.0 or speed > 900.0 or g < 700.0 or g > 1400.0:
        errors.append(tag + ": launch speed or gravity out of range")
    elif apex(speed, g) < 260.0 or apex(speed, g) > 480.0 or flight_time(speed, g) < 1.3:
        errors.append(tag + ": crystals must rise 260-480 px and stay in the air at least 1.3 s")
    if size < 56.0 or size > 110.0 or size > float(state.get("cs_size", 1000.0)) + 0.0001:
        errors.append(tag + ": crystal size must be 56-110 px and never grow")
    if wave < 1 or wave > 4 or wave < int(state.get("cs_wave", 1)):
        errors.append(tag + ": per_wave must be 1-4 and never fall")
    if bomb < 0.0 or bomb > 0.35 or bomb < float(state.get("cs_bomb", 0.0)) - 0.0001:
        errors.append(tag + ": bomb chance must be 0-0.35 and never fall")
    if gold < 0.0 or gold > 0.2:
        errors.append(tag + ": gold chance must be 0-0.2")
    if penalty < 0 or penalty > 60 or (bomb > 0.0 and penalty < 1):
        errors.append(tag + ": bombs need a penalty of 1-60 points")
    var bound: int = max_score(round_s, gap, wave)
    var goal: int = int(lv.get("goal_score", 0))
    var stars: Dictionary = lv.get("stars", {})
    var two: int = int(stars.get("two_score", -1))
    var three: int = int(stars.get("three_score", -1))
    if goal <= 0 or goal > int(bound * 0.5):
        errors.append(tag + ": goal_score must be positive and at most 50 percent of slicing everything (%d)" % bound)
    if two < goal or three <= two or three > int(bound * 0.75):
        errors.append(tag + ": need goal <= two_score < three_score <= 75 percent of slicing everything")
    if goal < int(state.get("cs_goal", 0)):
        errors.append(tag + ": goal must never fall as levels get harder")
    state["cs_round"] = round_s
    state["cs_gap"] = gap
    state["cs_size"] = size
    state["cs_wave"] = wave
    state["cs_bomb"] = bomb
    state["cs_goal"] = goal
