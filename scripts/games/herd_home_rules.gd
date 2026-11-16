extends RefCounted
# Phase 55: Herd Home rules. You are the shepherd: walk into a sheep to push it one square. Get every sheep into a pen.
# Cells are numbered i = y * cols + x. A sheep can only be pushed onto an empty square (no wall, no other sheep) and never pulled.
# The generator (tools/gen_levels_batch_g.py) finds the fewest steps with a breadth-first search over (shepherd, sheep) and stores that
# route as `solution` (U, D, L, R). validate_level() replays it inside Godot.

static func required_params() -> Array:
    return ["cols", "rows", "walls", "sheep", "pens", "start", "par", "solution"]

static func dir_of(ch: String) -> Vector2i:
    match ch:
        "U":
            return Vector2i(0, -1)
        "D":
            return Vector2i(0, 1)
        "L":
            return Vector2i(-1, 0)
    return Vector2i(1, 0)

# One step. player is [x, y] and is changed in place, as is the sheep list (cell numbers). Returns 0 = blocked, 1 = walked, 2 = pushed a sheep.
static func step(cols: int, rows: int, walls: Array, sheep: Array, player: Array, dx: int, dy: int) -> int:
    var nx: int = int(player[0]) + dx
    var ny: int = int(player[1]) + dy
    if nx < 0 or ny < 0 or nx >= cols or ny >= rows:
        return 0
    var cell: int = ny * cols + nx
    if walls.has(cell):
        return 0
    var at: int = sheep.find(cell)
    if at >= 0:
        var bx: int = nx + dx
        var by: int = ny + dy
        if bx < 0 or by < 0 or bx >= cols or by >= rows:
            return 0
        var beyond: int = by * cols + bx
        if walls.has(beyond) or sheep.has(beyond):
            return 0
        sheep[at] = beyond
        player[0] = nx
        player[1] = ny
        return 2
    player[0] = nx
    player[1] = ny
    return 1

static func is_won(sheep: Array, pens: Array) -> bool:
    for s in sheep:
        if not pens.has(s):
            return false
    return true

# Walks `path` and returns the step number on which every sheep is in a pen, or 0.
static func replay(p: Dictionary, path: String) -> int:
    var cols: int = int(p["cols"])
    var rows: int = int(p["rows"])
    var sheep: Array = []
    for s in p["sheep"]:
        sheep.append(int(s))
    var pens: Array = []
    for s in p["pens"]:
        pens.append(int(s))
    var walls: Array = []
    for s in p["walls"]:
        walls.append(int(s))
    var player: Array = [int(p["start"][0]), int(p["start"][1])]
    for i in range(path.length()):
        var d: Vector2i = dir_of(path.substr(i, 1))
        if step(cols, rows, walls, sheep, player, d.x, d.y) == 0:
            return 0
        if is_won(sheep, pens):
            return i + 1
    return 0

static func validate_level(lv: Dictionary, n: int, tag: String, state: Dictionary, errors: Array[String]) -> void:
    var p: Dictionary = lv.get("params", {})
    var cols: int = int(p.get("cols", 0))
    var rows: int = int(p.get("rows", 0))
    var walls = p.get("walls", [])
    var sheep = p.get("sheep", [])
    var pens = p.get("pens", [])
    var start = p.get("start", [])
    var par: int = int(p.get("par", 0))
    if cols < 4 or cols > 8 or rows < 4 or rows > 8:
        errors.append(tag + ": the field must be 4-8 squares each way")
        return
    if typeof(walls) != TYPE_ARRAY or typeof(sheep) != TYPE_ARRAY or typeof(pens) != TYPE_ARRAY or typeof(start) != TYPE_ARRAY or (start as Array).size() != 2:
        errors.append(tag + ": walls, sheep, pens and start are malformed")
        return
    var count: int = (sheep as Array).size()
    if count < 1 or count > 5 or (pens as Array).size() != count:
        errors.append(tag + ": 1-5 sheep and exactly as many pens")
        return
    var used := {}
    var all_cells: Array = []
    all_cells.append_array(walls)
    all_cells.append_array(sheep)
    all_cells.append(int(start[1]) * cols + int(start[0]))
    for c in all_cells:
        var ci: int = int(c)
        if ci < 0 or ci >= cols * rows or used.has(ci):
            errors.append(tag + ": walls, sheep and the shepherd must be on different squares inside the field")
            return
        used[ci] = true
    for c in pens:
        var ci2: int = int(c)
        if ci2 < 0 or ci2 >= cols * rows or walls.has(ci2) or (pens as Array).count(c) != 1:
            errors.append(tag + ": a pen is outside the field, on a wall, or repeated")
            return
    if is_won(sheep, pens):
        errors.append(tag + ": the level starts already solved")
    var sol: String = str(p.get("solution", ""))
    if par < 2 or sol.length() != par or replay(p, sol) != par:
        errors.append(tag + ": the stored route must finish the level in exactly par steps")
    var stars: Dictionary = lv.get("stars", {})
    if int(stars.get("three_moves", -1)) != par or int(stars.get("two_moves", -1)) < par:
        errors.append(tag + ": three_moves must equal par and two_moves must not be lower")
    if count < int(state.get("hh_sheep", 1)):
        errors.append(tag + ": the number of sheep must never fall")
    state["hh_sheep"] = count
