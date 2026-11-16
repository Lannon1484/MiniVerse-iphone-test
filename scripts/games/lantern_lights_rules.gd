extends RefCounted
# Phase 49: Lantern Lights rules (a "lights out" puzzle). The board is a flat Array of 0 (dark) and 1 (lit), row by row.
# Pressing a lantern flips it and its neighbours; the puzzle is solved when every lantern is dark.
const MODES := ["plus", "x", "square", "ring"]
const MODE_TEXT := {
    "plus": "Tap a lantern: it and the 4 lanterns beside it flip.",
    "x": "Tap a lantern: it and the 4 lanterns on its diagonals flip.",
    "square": "Tap a lantern: it and all 8 lanterns around it flip.",
    "ring": "Tap a lantern: it and the 4 beside it flip. The edges wrap around."
}

static func required_params() -> Array:
    return ["size", "mode", "start", "solution", "par"]

# Indexes that flip when `idx` is pressed.
static func affected(size: int, mode: String, idx: int) -> Array:
    var x: int = idx % size
    var y: int = floori(float(idx) / float(size))
    var offsets: Array = []
    match mode:
        "x":
            offsets = [Vector2i(0, 0), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]
        "square":
            for dy in range(-1, 2):
                for dx in range(-1, 2):
                    offsets.append(Vector2i(dx, dy))
        _:
            offsets = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
    var result: Array = []
    for o in offsets:
        var nx: int = x + o.x
        var ny: int = y + o.y
        if mode == "ring":
            nx = posmod(nx, size)
            ny = posmod(ny, size)
        elif nx < 0 or ny < 0 or nx >= size or ny >= size:
            continue
        var target: int = ny * size + nx
        if not result.has(target):
            result.append(target)
    return result

static func press(board: Array, size: int, mode: String, idx: int) -> void:
    for i in affected(size, mode, idx):
        board[i] = 1 - int(board[i])

static func is_solved(board: Array) -> bool:
    for v in board:
        if int(v) != 0:
            return false
    return true

# Board after pressing every index of `presses` once.
static func apply_presses(start: Array, size: int, mode: String, presses: Array) -> Array:
    var board: Array = start.duplicate()
    for idx in presses:
        press(board, size, mode, int(idx))
    return board

# Indexes still worth pressing: the stored solution XOR what the player has pressed an odd number of times.
static func hint_cells(solution: Array, press_counts: Dictionary) -> Array:
    var result: Array = []
    var wanted: Dictionary = {}
    for i in solution:
        wanted[int(i)] = true
        if int(press_counts.get(int(i), 0)) % 2 == 0:
            result.append(int(i))
    for k in press_counts.keys():
        if int(press_counts[k]) % 2 == 1 and not wanted.has(int(k)):
            result.append(int(k))
    return result

static func validate_level(lv: Dictionary, n: int, tag: String, state: Dictionary, errors: Array[String]) -> void:
    var p: Dictionary = lv.get("params", {})
    var size: int = int(p.get("size", 0))
    var mode: String = str(p.get("mode", ""))
    var start = p.get("start", [])
    var solution = p.get("solution", [])
    var par: int = int(p.get("par", 0))
    if size < 3 or size > 6 or size < int(state.get("ll_size", 3)):
        errors.append(tag + ": size must be 3-6 and never shrink")
        return
    if not MODES.has(mode):
        errors.append(tag + ": unknown mode " + mode)
        return
    if typeof(start) != TYPE_ARRAY or (start as Array).size() != size * size:
        errors.append(tag + ": start must list size x size lanterns")
        return
    var lit: int = 0
    for v in start:
        if int(v) != 0 and int(v) != 1:
            errors.append(tag + ": start holds a value other than 0 or 1")
            return
        lit += int(v)
    if lit == 0:
        errors.append(tag + ": the puzzle starts already solved")
    if typeof(solution) != TYPE_ARRAY or (solution as Array).is_empty():
        errors.append(tag + ": solution missing")
        return
    var seen: Dictionary = {}
    for idx in solution:
        if int(idx) < 0 or int(idx) >= size * size or seen.has(int(idx)):
            errors.append(tag + ": solution must list each lantern at most once, all on the board")
            return
        seen[int(idx)] = true
    if not is_solved(apply_presses(start, size, mode, solution)):
        errors.append(tag + ": the stored solution does not light-out the board")
    if par != (solution as Array).size():
        errors.append(tag + ": par must equal the length of the stored solution")
    var stars: Dictionary = lv.get("stars", {})
    var three: int = int(stars.get("three_moves", -1))
    var two: int = int(stars.get("two_moves", -1))
    if three < par or two < three:
        errors.append(tag + ": star thresholds must satisfy par <= three <= two")
    state["ll_size"] = size
