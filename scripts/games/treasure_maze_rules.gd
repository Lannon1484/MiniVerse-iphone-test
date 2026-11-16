extends RefCounted
# Phase 55: Treasure Maze rules. Walk the maze, pick up every treasure, then reach the exit in as few steps as you can.
# walls[i] is a bit mask for cell i = y * cols + x: 1 = wall on the north side, 2 = east, 4 = south, 8 = west.
# The generator (tools/gen_levels_batch_g.py) finds the shortest route with a search over (cell, treasures taken) and stores it
# as `solution` (a string of U, D, L, R). validate_level() replays that route inside Godot.
const N := 1
const E := 2
const S := 4
const W := 8

static func required_params() -> Array:
    return ["cols", "rows", "walls", "start", "exit", "treasures", "par", "solution"]

static func bit_for(dx: int, dy: int) -> int:
    if dy < 0:
        return N
    if dx > 0:
        return E
    if dy > 0:
        return S
    return W

# True when you can walk from (x, y) one step in direction (dx, dy).
static func can_move(cols: int, rows: int, walls: Array, x: int, y: int, dx: int, dy: int) -> bool:
    var nx: int = x + dx
    var ny: int = y + dy
    if nx < 0 or ny < 0 or nx >= cols or ny >= rows:
        return false
    return (int(walls[y * cols + x]) & bit_for(dx, dy)) == 0

static func dir_of(ch: String) -> Vector2i:
    match ch:
        "U":
            return Vector2i(0, -1)
        "D":
            return Vector2i(0, 1)
        "L":
            return Vector2i(-1, 0)
    return Vector2i(1, 0)

# Walks `path` and returns the step number (1-based) on which the level is finished, or 0 if it is not.
static func replay(p: Dictionary, path: String) -> int:
    var cols: int = int(p["cols"])
    var rows: int = int(p["rows"])
    var x: int = int(p["start"][0])
    var y: int = int(p["start"][1])
    var left: Dictionary = {}
    for t in p["treasures"]:
        left[int(t[1]) * cols + int(t[0])] = true
    for i in range(path.length()):
        var d: Vector2i = dir_of(path.substr(i, 1))
        if not can_move(cols, rows, p["walls"], x, y, d.x, d.y):
            return 0
        x += d.x
        y += d.y
        left.erase(y * cols + x)
        if left.is_empty() and x == int(p["exit"][0]) and y == int(p["exit"][1]):
            return i + 1
    return 0

static func validate_level(lv: Dictionary, n: int, tag: String, state: Dictionary, errors: Array[String]) -> void:
    var p: Dictionary = lv.get("params", {})
    var cols: int = int(p.get("cols", 0))
    var rows: int = int(p.get("rows", 0))
    var walls = p.get("walls", [])
    var start = p.get("start", [])
    var exit_c = p.get("exit", [])
    var tre = p.get("treasures", [])
    var par: int = int(p.get("par", 0))
    if cols < 4 or cols > 10 or rows < 4 or rows > 10:
        errors.append(tag + ": the maze must be 4-10 cells each way")
        return
    if typeof(walls) != TYPE_ARRAY or (walls as Array).size() != cols * rows or typeof(start) != TYPE_ARRAY or typeof(exit_c) != TYPE_ARRAY or typeof(tre) != TYPE_ARRAY:
        errors.append(tag + ": walls, start, exit and treasures are malformed")
        return
    for i in range(cols * rows):
        var m: int = int(walls[i])
        if m < 0 or m > 15:
            errors.append(tag + ": a wall mask is out of range")
            return
        var x: int = i % cols
        var y: int = int(floor(float(i) / float(cols)))
        if x + 1 < cols and ((m & E) != 0) != ((int(walls[i + 1]) & W) != 0):
            errors.append(tag + ": the wall between two cells is not the same from both sides")
            return
        if y + 1 < rows and ((m & S) != 0) != ((int(walls[i + cols]) & N) != 0):
            errors.append(tag + ": the wall between two cells is not the same from both sides")
            return
    var seen := {}
    var cells: Array = [start, exit_c]
    cells.append_array(tre)
    for c in cells:
        if typeof(c) != TYPE_ARRAY or (c as Array).size() != 2 or int(c[0]) < 0 or int(c[0]) >= cols or int(c[1]) < 0 or int(c[1]) >= rows:
            errors.append(tag + ": a start, exit or treasure is outside the maze")
            return
        var key: int = int(c[1]) * cols + int(c[0])
        if seen.has(key):
            errors.append(tag + ": the start, exit and treasures must be on different cells")
            return
        seen[key] = true
    if (tre as Array).size() < 1 or (tre as Array).size() > 6:
        errors.append(tag + ": 1-6 treasures")
        return
    var sol: String = str(p.get("solution", ""))
    if par < 4 or sol.length() != par or replay(p, sol) != par:
        errors.append(tag + ": the stored route must finish the level in exactly par steps")
    var stars: Dictionary = lv.get("stars", {})
    if int(stars.get("three_moves", -1)) != par or int(stars.get("two_moves", -1)) < par:
        errors.append(tag + ": three_moves must equal par and two_moves must not be lower")
    if cols * rows < int(state.get("tm_cells", 0)):
        errors.append(tag + ": the maze must never get smaller")
    if (tre as Array).size() < int(state.get("tm_tre", 1)):
        errors.append(tag + ": the number of treasures must never fall")
    state["tm_cells"] = cols * rows
    state["tm_tre"] = (tre as Array).size()
