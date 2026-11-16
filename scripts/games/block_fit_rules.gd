extends RefCounted
# Phase 53: Block Fit rules. Fit every piece onto the board so no free square is left. Pieces are never turned.
# A piece is a list of [dx, dy] squares whose smallest dx and dy are 0. The board grid holds -2 (blocked), -1 (free) or a piece number.
const BLOCKED := -2
const FREE := -1
const MAX_COLORS := 6

static func required_params() -> Array:
    return ["cols", "rows", "blocked", "pieces", "par", "solution"]

static func new_grid(cols: int, rows: int, blocked: Array) -> Array:
    var grid: Array = []
    for i in range(cols * rows):
        grid.append(FREE)
    for b in blocked:
        if int(b) >= 0 and int(b) < grid.size():
            grid[int(b)] = BLOCKED
    return grid

# The square a tap is anchored to: the first square of the piece in reading order (top row, leftmost).
static func anchor(cells: Array) -> Array:
    var best: Array = cells[0]
    for c in cells:
        var a: Array = c
        if int(a[1]) < int(best[1]) or (int(a[1]) == int(best[1]) and int(a[0]) < int(best[0])):
            best = a
    return [int(best[0]), int(best[1])]

# The board squares a piece would cover with its box corner at (ox, oy), or [] when any is off the board.
static func footprint(cols: int, rows: int, cells: Array, ox: int, oy: int) -> Array:
    var out: Array = []
    for c in cells:
        var x: int = ox + int((c as Array)[0])
        var y: int = oy + int((c as Array)[1])
        if x < 0 or y < 0 or x >= cols or y >= rows:
            return []
        out.append(y * cols + x)
    return out

static func can_place(grid: Array, cols: int, rows: int, cells: Array, ox: int, oy: int) -> bool:
    var fp: Array = footprint(cols, rows, cells, ox, oy)
    if fp.is_empty():
        return false
    for i in fp:
        if int(grid[int(i)]) != FREE:
            return false
    return true

static func place(grid: Array, cols: int, rows: int, cells: Array, ox: int, oy: int, piece: int) -> bool:
    if not can_place(grid, cols, rows, cells, ox, oy):
        return false
    for i in footprint(cols, rows, cells, ox, oy):
        grid[int(i)] = piece
    return true

static func remove_piece(grid: Array, piece: int) -> void:
    for i in range(grid.size()):
        if int(grid[i]) == piece:
            grid[i] = FREE

static func is_complete(grid: Array) -> bool:
    for v in grid:
        if int(v) == FREE:
            return false
    return true

static func free_count(grid: Array) -> int:
    var n := 0
    for v in grid:
        if int(v) == FREE:
            n += 1
    return n

static func normalized(cells: Variant) -> bool:
    if typeof(cells) != TYPE_ARRAY or (cells as Array).is_empty():
        return false
    var min_x := 999
    var min_y := 999
    for c in cells:
        if typeof(c) != TYPE_ARRAY or (c as Array).size() != 2:
            return false
        min_x = mini(min_x, int((c as Array)[0]))
        min_y = mini(min_y, int((c as Array)[1]))
    return min_x == 0 and min_y == 0

static func validate_level(lv: Dictionary, n: int, tag: String, state: Dictionary, errors: Array[String]) -> void:
    var p: Dictionary = lv.get("params", {})
    var cols: int = int(p.get("cols", 0))
    var rows: int = int(p.get("rows", 0))
    var blocked = p.get("blocked", [])
    var pieces = p.get("pieces", [])
    var solution = p.get("solution", [])
    var par: int = int(p.get("par", 0))
    if cols < 3 or rows < 3 or cols > 7 or rows > 7 or cols * rows < int(state.get("bf_area", 9)):
        errors.append(tag + ": board must be 3x3 to 7x7 and never shrink")
        return
    if typeof(blocked) != TYPE_ARRAY or typeof(pieces) != TYPE_ARRAY or typeof(solution) != TYPE_ARRAY:
        errors.append(tag + ": blocked, pieces and solution must be lists")
        return
    var count: int = (pieces as Array).size()
    if count < 3 or count > 10 or count < int(state.get("bf_pieces", 3)):
        errors.append(tag + ": 3-10 pieces, and never fewer than the level before")
        return
    var grid: Array = new_grid(cols, rows, blocked)
    var free: int = free_count(grid)
    var total := 0
    for pc in pieces:
        if typeof(pc) != TYPE_DICTIONARY or not normalized((pc as Dictionary).get("cells")):
            errors.append(tag + ": a piece is malformed (squares must start at 0, 0)")
            return
        var size: int = ((pc as Dictionary)["cells"] as Array).size()
        if size < 2 or size > 6:
            errors.append(tag + ": pieces have 2-6 squares")
            return
        var color: int = int((pc as Dictionary).get("color", -1))
        if color < 0 or color >= MAX_COLORS:
            errors.append(tag + ": a piece has a colour that does not exist")
            return
        total += size
    if total != free:
        errors.append(tag + ": the pieces cover %d squares but the board has %d free" % [total, free])
        return
    if (solution as Array).size() != count or par != count:
        errors.append(tag + ": par and the solution must have one placement per piece")
        return
    var used := {}
    for entry in solution:
        if typeof(entry) != TYPE_ARRAY or (entry as Array).size() != 3:
            errors.append(tag + ": a placement is [piece, x, y]")
            return
        var idx: int = int((entry as Array)[0])
        if idx < 0 or idx >= count or used.has(idx):
            errors.append(tag + ": a piece is placed twice or does not exist")
            return
        used[idx] = true
        if not place(grid, cols, rows, ((pieces as Array)[idx] as Dictionary)["cells"], int((entry as Array)[1]), int((entry as Array)[2]), idx):
            errors.append(tag + ": the stored solution has a piece that does not fit")
            return
    if not is_complete(grid):
        errors.append(tag + ": the stored solution leaves a free square")
    var stars: Dictionary = lv.get("stars", {})
    var three: int = int(stars.get("three_moves", -1))
    var two: int = int(stars.get("two_moves", -1))
    if three != par or two < three:
        errors.append(tag + ": three_moves must equal par and two_moves must not be lower")
    state["bf_area"] = cols * rows
    state["bf_pieces"] = count
