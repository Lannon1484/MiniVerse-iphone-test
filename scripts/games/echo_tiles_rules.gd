extends RefCounted
# Phase 50: Echo Tiles rules (a memory game). Tiles light up in a sequence; the player repeats it, one more tile each round.
const LAYOUTS := {4: [2, 2], 6: [3, 2], 9: [3, 3]}

static func required_params() -> Array:
    return ["tiles", "cols", "rows", "rounds", "sequence", "show_time", "gap", "lives", "reverse"]

# The tile the player must press next. In round `round_now` the first round_now tiles are shown;
# with `reverse` the player repeats them last to first.
static func expected(sequence: Array, round_now: int, pos: int, reverse: bool) -> int:
    return int(sequence[round_now - 1 - pos]) if reverse else int(sequence[pos])

# Seconds the "watch" part of a round takes.
static func show_seconds(round_now: int, show_time: float, gap: float) -> float:
    return float(round_now) * (show_time + gap)

static func validate_level(lv: Dictionary, n: int, tag: String, state: Dictionary, errors: Array[String]) -> void:
    var p: Dictionary = lv.get("params", {})
    var tiles: int = int(p.get("tiles", 0))
    var cols: int = int(p.get("cols", 0))
    var rows: int = int(p.get("rows", 0))
    var rounds: int = int(p.get("rounds", 0))
    var seq = p.get("sequence", [])
    var show: float = float(p.get("show_time", 0.0))
    var gap: float = float(p.get("gap", 0.0))
    var lives: int = int(p.get("lives", 0))
    var reverse: int = int(p.get("reverse", -1))
    if not LAYOUTS.has(tiles) or int((LAYOUTS[tiles] as Array)[0]) != cols or int((LAYOUTS[tiles] as Array)[1]) != rows or tiles < int(state.get("et_tiles", 4)):
        errors.append(tag + ": tiles must be 4 (2x2), 6 (3x2) or 9 (3x3) and never fall")
        return
    if rounds < 3 or rounds > 16 or rounds < int(state.get("et_rounds", 3)):
        errors.append(tag + ": rounds must be 3-16 and never fall")
    if typeof(seq) != TYPE_ARRAY or (seq as Array).size() != rounds:
        errors.append(tag + ": the sequence must have one tile per round")
        return
    var distinct: Dictionary = {}
    for v in seq:
        if int(v) < 0 or int(v) >= tiles:
            errors.append(tag + ": sequence holds a tile that does not exist")
            return
        distinct[int(v)] = true
    if distinct.size() < 2:
        errors.append(tag + ": the sequence needs at least two different tiles")
    if show < 0.25 or show > 0.9 or show > float(state.get("et_show", 1000.0)) + 0.0001:
        errors.append(tag + ": show time must be 0.25-0.9 s and never grow")
    if gap < 0.1 or gap > 0.5 or gap > float(state.get("et_gap", 1000.0)) + 0.0001:
        errors.append(tag + ": gap must be 0.1-0.5 s and never grow")
    if lives < 1 or lives > 4 or lives > int(state.get("et_lives", 99)):
        errors.append(tag + ": lives must be 1-4 and never grow")
    if (reverse != 0 and reverse != 1) or reverse < int(state.get("et_reverse", 0)):
        errors.append(tag + ": reverse must be 0 or 1 and never switch back off")
    var stars: Dictionary = lv.get("stars", {})
    var three: int = int(stars.get("three_moves", -1))
    var two: int = int(stars.get("two_moves", -1))
    if three != 0 or two < three or two > lives:
        errors.append(tag + ": three stars need zero mistakes; the two-star limit must be between 0 and the lives")
    state["et_tiles"] = tiles
    state["et_rounds"] = rounds
    state["et_show"] = show
    state["et_gap"] = gap
    state["et_lives"] = lives
    state["et_reverse"] = reverse
