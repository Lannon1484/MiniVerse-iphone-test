extends RefCounted
# Phase 52: Rune Squares rules. Fill the square so every rune (1..size) appears exactly once in each row and column.
# Every level has exactly one solution.

static func required_params() -> Array:
    return ["size", "grid", "solution", "par"]

# Cells whose rune also appears elsewhere in their row or column.
static func conflicts(grid: Array, n: int) -> Array:
    var out: Array = []
    for i in range(n * n):
        var v: int = int(grid[i])
        if v == 0:
            continue
        var r: int = floori(float(i) / float(n))
        var c: int = i % n
        for k in range(n):
            if (k != c and int(grid[r * n + k]) == v) or (k != r and int(grid[k * n + c]) == v):
                out.append(i)
                break
    return out

static func is_solved(grid: Array, n: int) -> bool:
    for v in grid:
        if int(v) == 0:
            return false
    return conflicts(grid, n).is_empty()

# The first blank (or wrong) cell that is not a given, for the hint. -1 when nothing is left.
static func hint_cell(grid: Array, solution: Array, givens: Array) -> int:
    for i in range(grid.size()):
        if int(givens[i]) == 0 and int(grid[i]) != int(solution[i]):
            return i
    return -1

# How many solutions the puzzle has, counting up to `limit`.
static func count_solutions(grid: Array, n: int, limit: int = 2) -> int:
    var g: Array = []
    var rows: Array = []
    var cols: Array = []
    for i in range(n):
        rows.append(0)
        cols.append(0)
    for i in range(n * n):
        g.append(int(grid[i]))
        if int(grid[i]) != 0:
            rows[floori(float(i) / float(n))] = int(rows[floori(float(i) / float(n))]) | (1 << int(grid[i]))
            cols[i % n] = int(cols[i % n]) | (1 << int(grid[i]))
    var found: Array = [0]
    _solve(g, rows, cols, n, found, limit)
    return int(found[0])

static func _solve(g: Array, rows: Array, cols: Array, n: int, found: Array, limit: int) -> void:
    var best: int = -1
    var best_opts: Array = []
    for i in range(n * n):
        if int(g[i]) == 0:
            var used: int = int(rows[floori(float(i) / float(n))]) | int(cols[i % n])
            var opts: Array = []
            for v in range(1, n + 1):
                if (used >> v) & 1 == 0:
                    opts.append(v)
            if opts.is_empty():
                return
            if best < 0 or opts.size() < best_opts.size():
                best = i
                best_opts = opts
    if best < 0:
        found[0] = int(found[0]) + 1
        return
    for v in best_opts:
        g[best] = v
        rows[floori(float(best) / float(n))] = int(rows[floori(float(best) / float(n))]) | (1 << int(v))
        cols[best % n] = int(cols[best % n]) | (1 << int(v))
        _solve(g, rows, cols, n, found, limit)
        g[best] = 0
        rows[floori(float(best) / float(n))] = int(rows[floori(float(best) / float(n))]) & ~(1 << int(v))
        cols[best % n] = int(cols[best % n]) & ~(1 << int(v))
        if int(found[0]) >= limit:
            return

static func validate_level(lv: Dictionary, n: int, tag: String, state: Dictionary, errors: Array[String]) -> void:
    var p: Dictionary = lv.get("params", {})
    var size: int = int(p.get("size", 0))
    var grid = p.get("grid", [])
    var solution = p.get("solution", [])
    var par: int = int(p.get("par", 0))
    if size < 4 or size > 6 or size < int(state.get("rs_size", 4)):
        errors.append(tag + ": size must be 4-6 and never shrink")
        return
    if typeof(grid) != TYPE_ARRAY or typeof(solution) != TYPE_ARRAY or (grid as Array).size() != size * size or (solution as Array).size() != size * size:
        errors.append(tag + ": grid and solution must list size x size cells")
        return
    var g: Array = []
    var s: Array = []
    var blanks: int = 0
    for i in range(size * size):
        var gv: int = int((grid as Array)[i])
        var sv: int = int((solution as Array)[i])
        if sv < 1 or sv > size or gv < 0 or gv > size or (gv != 0 and gv != sv):
            errors.append(tag + ": a cell holds an invalid rune or a given that disagrees with the solution")
            return
        if gv == 0:
            blanks += 1
        g.append(gv)
        s.append(sv)
    if not conflicts(s, size).is_empty():
        errors.append(tag + ": the stored solution repeats a rune in a row or column")
        return
    if par != blanks or blanks < 3:
        errors.append(tag + ": par must equal the number of blanks (at least 3)")
    if count_solutions(g, size, 2) != 1:
        errors.append(tag + ": the puzzle must have exactly one solution")
    var stars: Dictionary = lv.get("stars", {})
    var three: int = int(stars.get("three_moves", -1))
    var two: int = int(stars.get("two_moves", -1))
    if three < par or two < three:
        errors.append(tag + ": star thresholds must satisfy par <= three <= two")
    state["rs_size"] = size
