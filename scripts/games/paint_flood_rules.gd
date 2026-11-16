extends RefCounted
# Phase 50: Paint Flood rules. The paint starts in the top-left cell. Each move recolours the whole painted region,
# which swallows every touching cell of the new colour. Paint the whole board one colour within the move limit.

static func required_params() -> Array:
    return ["cols", "rows", "colors", "grid", "limit", "par", "solution"]

# Recolours the painted region (everything joined to cell 0 with cell 0's colour). Returns false when nothing changes.
static func flood(grid: Array, cols: int, rows: int, color: int) -> bool:
    var old: int = int(grid[0])
    if old == color:
        return false
    for i in region(grid, cols, rows):
        grid[i] = color
    return true

# Indexes of the painted region.
static func region(grid: Array, cols: int, rows: int) -> Array:
    var old: int = int(grid[0])
    var seen: Dictionary = {0: true}
    var queue: Array = [0]
    var out: Array = []
    while not queue.is_empty():
        var cur: int = int(queue.pop_back())
        out.append(cur)
        var x: int = cur % cols
        var y: int = floori(float(cur) / float(cols))
        for step in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
            var nx: int = x + step.x
            var ny: int = y + step.y
            if nx < 0 or ny < 0 or nx >= cols or ny >= rows:
                continue
            var idx: int = ny * cols + nx
            if not seen.has(idx) and int(grid[idx]) == old:
                seen[idx] = true
                queue.append(idx)
    return out

static func is_solved(grid: Array) -> bool:
    for v in grid:
        if int(v) != int(grid[0]):
            return false
    return true

static func validate_level(lv: Dictionary, n: int, tag: String, state: Dictionary, errors: Array[String]) -> void:
    var p: Dictionary = lv.get("params", {})
    var cols: int = int(p.get("cols", 0))
    var rows: int = int(p.get("rows", 0))
    var colors: int = int(p.get("colors", 0))
    var grid = p.get("grid", [])
    var solution = p.get("solution", [])
    var limit: int = int(p.get("limit", 0))
    var par: int = int(p.get("par", 0))
    if cols < 4 or rows < 4 or cols > 10 or rows > 10 or cols * rows < int(state.get("pfl_area", 16)):
        errors.append(tag + ": board must be 4x4 to 10x10 and never shrink")
        return
    if colors < 3 or colors > 6 or colors < int(state.get("pfl_colors", 3)):
        errors.append(tag + ": colors must be 3-6 and never fall")
        return
    if typeof(grid) != TYPE_ARRAY or (grid as Array).size() != cols * rows:
        errors.append(tag + ": grid must list cols x rows cells")
        return
    for v in grid:
        if int(v) < 0 or int(v) >= colors:
            errors.append(tag + ": a cell holds a colour that does not exist")
            return
    if typeof(solution) != TYPE_ARRAY or (solution as Array).is_empty():
        errors.append(tag + ": solution missing")
        return
    var board: Array = (grid as Array).duplicate()
    if is_solved(board):
        errors.append(tag + ": the board starts already one colour")
    for c in solution:
        if int(c) < 0 or int(c) >= colors or not flood(board, cols, rows, int(c)):
            errors.append(tag + ": the stored solution has an invalid or wasted move")
            return
    if not is_solved(board):
        errors.append(tag + ": the stored solution does not finish the board")
    if par != (solution as Array).size() or limit < par:
        errors.append(tag + ": par must equal the solution length and the limit must be at least par")
    var stars: Dictionary = lv.get("stars", {})
    var three: int = int(stars.get("three_moves", -1))
    var two: int = int(stars.get("two_moves", -1))
    if three < par or two < three or two > limit:
        errors.append(tag + ": star thresholds must satisfy par <= three <= two <= limit")
    state["pfl_area"] = cols * rows
    state["pfl_colors"] = colors
