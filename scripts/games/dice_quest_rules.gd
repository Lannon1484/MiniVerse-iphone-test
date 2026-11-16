extends RefCounted
# Phase 57: Dice Quest rules. Roll a die across the board (one square per move). Numbered squares only let the die in when the number
# on its top face after the roll matches. Roll it onto the exit. A die is [top, north, east]; opposite faces add up to 7.
# The generator (tools/gen_levels_batch_i.py) finds the shortest route with a search over (square, die) and stores it as `solution`.

static func required_params() -> Array:
    return ["cols", "rows", "walls", "tiles", "start", "exit", "par", "solution"]

static func start_die() -> Array:
    return [1, 2, 3]

static func dir_of(ch: String) -> Vector2i:
    match ch:
        "U":
            return Vector2i(0, -1)
        "D":
            return Vector2i(0, 1)
        "L":
            return Vector2i(-1, 0)
    return Vector2i(1, 0)

# The die after rolling one square in direction (dx, dy).
static func rolled(die: Array, dx: int, dy: int) -> Array:
    var t: int = int(die[0])
    var nn: int = int(die[1])
    var e: int = int(die[2])
    if dx > 0:
        return [7 - e, nn, t]
    if dx < 0:
        return [e, nn, 7 - t]
    if dy < 0:
        return [7 - nn, t, e]
    return [nn, 7 - t, e]

# Number needed to enter square `cell`, or 0 when any die may enter.
static func need_at(tiles: Array, cell: int) -> int:
    for t in tiles:
        if int(t[0]) == cell:
            return int(t[1])
    return 0

# Rolls the die from (x, y) in direction ch. Returns [x, y, top, north, east] or [] when the roll is not allowed.
static func try_roll(cols: int, rows: int, walls: Array, tiles: Array, x: int, y: int, die: Array, ch: String) -> Array:
    var d: Vector2i = dir_of(ch)
    var nx: int = x + d.x
    var ny: int = y + d.y
    if nx < 0 or ny < 0 or nx >= cols or ny >= rows:
        return []
    var cell: int = ny * cols + nx
    if walls.has(cell):
        return []
    var nd: Array = rolled(die, d.x, d.y)
    var need: int = need_at(tiles, cell)
    if need != 0 and int(nd[0]) != need:
        return []
    return [nx, ny, nd[0], nd[1], nd[2]]

static func replay(p: Dictionary) -> int:
    var cols: int = int(p["cols"])
    var rows: int = int(p["rows"])
    var walls: Array = []
    for w in p["walls"]:
        walls.append(int(w))
    var tiles: Array = []
    for t in p["tiles"]:
        tiles.append([int(t[0]), int(t[1])])
    var x: int = int(p["start"][0])
    var y: int = int(p["start"][1])
    var die: Array = start_die()
    var sol: String = str(p["solution"])
    for i in range(sol.length()):
        var r: Array = try_roll(cols, rows, walls, tiles, x, y, die, sol.substr(i, 1))
        if r.is_empty():
            return 0
        x = int(r[0])
        y = int(r[1])
        die = [r[2], r[3], r[4]]
        if x == int(p["exit"][0]) and y == int(p["exit"][1]):
            return i + 1
    return 0

static func validate_level(lv: Dictionary, n: int, tag: String, state: Dictionary, errors: Array[String]) -> void:
    var p: Dictionary = lv.get("params", {})
    var cols: int = int(p.get("cols", 0))
    var rows: int = int(p.get("rows", 0))
    var walls = p.get("walls", [])
    var tiles = p.get("tiles", [])
    var start = p.get("start", [])
    var exit_c = p.get("exit", [])
    var par: int = int(p.get("par", 0))
    if cols < 4 or cols > 8 or rows < 4 or rows > 8 or typeof(walls) != TYPE_ARRAY or typeof(tiles) != TYPE_ARRAY or typeof(start) != TYPE_ARRAY or typeof(exit_c) != TYPE_ARRAY or (start as Array).size() != 2 or (exit_c as Array).size() != 2:
        errors.append(tag + ": a 4-8 square field with walls, tiles, start and exit")
        return
    var s_cell: int = int(start[1]) * cols + int(start[0])
    var e_cell: int = int(exit_c[1]) * cols + int(exit_c[0])
    if int(start[0]) < 0 or int(start[0]) >= cols or int(start[1]) < 0 or int(start[1]) >= rows or int(exit_c[0]) < 0 or int(exit_c[0]) >= cols or int(exit_c[1]) < 0 or int(exit_c[1]) >= rows or s_cell == e_cell:
        errors.append(tag + ": start and exit must be different squares inside the field")
        return
    for w in walls:
        var wi: int = int(w)
        if wi < 0 or wi >= cols * rows or wi == s_cell or wi == e_cell:
            errors.append(tag + ": a wall is outside the field or on the start or exit")
            return
    var seen := {}
    for t in tiles:
        var ti: int = int(t[0])
        if typeof(t) != TYPE_ARRAY or (t as Array).size() != 2 or ti < 0 or ti >= cols * rows or int(t[1]) < 1 or int(t[1]) > 6 or ti == s_cell or ti == e_cell or walls.has(ti) or seen.has(ti):
            errors.append(tag + ": a numbered square is [square, 1-6] on a free square, once")
            return
        seen[ti] = true
    if par < 4 or str(p.get("solution", "")).length() != par or replay(p) != par:
        errors.append(tag + ": the stored route must reach the exit in exactly par rolls")
    var stars: Dictionary = lv.get("stars", {})
    if int(stars.get("three_moves", -1)) != par or int(stars.get("two_moves", -1)) < par:
        errors.append(tag + ": three_moves must equal par and two_moves must not be lower")
    if cols * rows < int(state.get("dq_cells", 0)):
        errors.append(tag + ": the board must never get smaller")
    state["dq_cells"] = cols * rows
