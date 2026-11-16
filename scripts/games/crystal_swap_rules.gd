extends RefCounted
# Phase 52: Crystal Swap rules. Swap neighbouring crystals of different colours until the board reads in colour order,
# row by row (colour 0 first, then colour 1, ...). The goal is the unique sorted order, so "solved" means "never goes down".

static func required_params() -> Array:
    return ["cols", "rows", "colors", "grid", "par", "solution"]

static func adjacent(cols: int, a: int, b: int) -> bool:
    if a < 0 or b < 0 or a == b:
        return false
    return (absi(a - b) == 1 and floori(float(a) / float(cols)) == floori(float(b) / float(cols))) or absi(a - b) == cols

# Swaps cells a and b. Returns false (and changes nothing) when they are not neighbours or hold the same colour.
static func swap(grid: Array, cols: int, a: int, b: int) -> bool:
    if a >= grid.size() or b >= grid.size() or not adjacent(cols, a, b) or int(grid[a]) == int(grid[b]):
        return false
    var t = grid[a]
    grid[a] = grid[b]
    grid[b] = t
    return true

static func is_solved(grid: Array) -> bool:
    for i in range(1, grid.size()):
        if int(grid[i]) < int(grid[i - 1]):
            return false
    return true

# The solved board for these colour counts.
static func sorted_copy(grid: Array) -> Array:
    var out: Array = []
    for v in grid:
        out.append(int(v))
    out.sort()
    return out

static func validate_level(lv: Dictionary, n: int, tag: String, state: Dictionary, errors: Array[String]) -> void:
    var p: Dictionary = lv.get("params", {})
    var cols: int = int(p.get("cols", 0))
    var rows: int = int(p.get("rows", 0))
    var colors: int = int(p.get("colors", 0))
    var grid = p.get("grid", [])
    var solution = p.get("solution", [])
    var par: int = int(p.get("par", 0))
    if cols < 3 or rows < 3 or cols > 5 or rows > 5 or cols * rows < int(state.get("cs2_area", 9)):
        errors.append(tag + ": board must be 3x3 to 5x5 and never shrink")
        return
    if colors < 3 or colors > 4 or colors < int(state.get("cs2_colors", 3)):
        errors.append(tag + ": colours must be 3-4 and never fall")
        return
    if typeof(grid) != TYPE_ARRAY or (grid as Array).size() != cols * rows:
        errors.append(tag + ": grid must list cols x rows crystals")
        return
    var board: Array = []
    for v in grid:
        if int(v) < 0 or int(v) >= colors:
            errors.append(tag + ": a crystal has a colour that does not exist")
            return
        board.append(int(v))
    if is_solved(board):
        errors.append(tag + ": the board starts already sorted")
    if typeof(solution) != TYPE_ARRAY or (solution as Array).is_empty():
        errors.append(tag + ": solution missing")
        return
    for mv in solution:
        if typeof(mv) != TYPE_ARRAY or (mv as Array).size() != 2 or not swap(board, cols, int((mv as Array)[0]), int((mv as Array)[1])):
            errors.append(tag + ": the stored solution has an invalid or wasted swap")
            return
    if not is_solved(board):
        errors.append(tag + ": the stored solution does not sort the board")
    if par != (solution as Array).size():
        errors.append(tag + ": par must equal the solution length")
    var stars: Dictionary = lv.get("stars", {})
    var three: int = int(stars.get("three_moves", -1))
    var two: int = int(stars.get("two_moves", -1))
    if three < par or two < three:
        errors.append(tag + ": star thresholds must satisfy par <= three <= two")
    state["cs2_area"] = cols * rows
    state["cs2_colors"] = colors
