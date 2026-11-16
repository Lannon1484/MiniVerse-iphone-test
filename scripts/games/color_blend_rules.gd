extends RefCounted
# Phase 57: Color Blend rules. A row of paint swatches; each colour is a mix of red (1), yellow (2) and blue (4).
# Tap two neighbours to blend them into one swatch that holds every paint of both (bitwise OR). Finish with exactly the target row.
# The generator (tools/gen_levels_batch_i.py) makes each level by blending a random row and stores those blends as `solution`
# (the left swatch of each blend, in order); validate_level() replays them inside Godot.

static func required_params() -> Array:
    return ["row", "target", "par", "solution"]

# Blends swatch i with swatch i + 1 in place. Returns false when i is out of range.
static func blend(row: Array, i: int) -> bool:
    if i < 0 or i + 1 >= row.size():
        return false
    row[i] = int(row[i]) | int(row[i + 1])
    row.remove_at(i + 1)
    return true

static func matches(row: Array, target: Array) -> bool:
    if row.size() != target.size():
        return false
    for i in range(row.size()):
        if int(row[i]) != int(target[i]):
            return false
    return true

static func replay(p: Dictionary) -> int:
    var row: Array = []
    for c in p["row"]:
        row.append(int(c))
    var steps := 0
    for i in p["solution"]:
        if not blend(row, int(i)):
            return 0
        steps += 1
    return steps if matches(row, p["target"]) else 0

static func validate_level(lv: Dictionary, n: int, tag: String, state: Dictionary, errors: Array[String]) -> void:
    var p: Dictionary = lv.get("params", {})
    var row = p.get("row", [])
    var target = p.get("target", [])
    var sol = p.get("solution", [])
    var par: int = int(p.get("par", 0))
    if typeof(row) != TYPE_ARRAY or typeof(target) != TYPE_ARRAY or typeof(sol) != TYPE_ARRAY or (row as Array).size() < 4 or (row as Array).size() > 10 or (target as Array).size() < 2:
        errors.append(tag + ": a row of 4-10 swatches and a target of at least 2")
        return
    for c in row:
        if int(c) < 1 or int(c) > 7:
            errors.append(tag + ": swatches are 1-7")
            return
    for c in target:
        if int(c) < 1 or int(c) > 7:
            errors.append(tag + ": target swatches are 1-7")
            return
    if par != (row as Array).size() - (target as Array).size() or par < 2 or (sol as Array).size() != par or replay(p) != par:
        errors.append(tag + ": the stored blends must reach the target in exactly par blends")
    var stars: Dictionary = lv.get("stars", {})
    if int(stars.get("three_moves", -1)) != par or int(stars.get("two_moves", -1)) < par:
        errors.append(tag + ": three_moves must equal par and two_moves must not be lower")
    if (row as Array).size() < int(state.get("cb_len", 4)):
        errors.append(tag + ": the row must never get shorter")
    state["cb_len"] = (row as Array).size()
