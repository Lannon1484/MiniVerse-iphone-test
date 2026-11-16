extends RefCounted
# Phase 52: Mirror Maze rules. A beam of light enters at the source and bounces off mirrors. Turn mirrors ("/" or "\\")
# until the beam passes through every gem cell. Directions: 0 up, 1 right, 2 down, 3 left.
const DX := [0, 1, 0, -1]
const DY := [-1, 0, 1, 0]
const SLASH := [1, 0, 3, 2]       # orientation 0 "/"
const BACKSLASH := [3, 2, 1, 0]   # orientation 1 "\"

static func required_params() -> Array:
    return ["cols", "rows", "source", "dir", "mirror_cells", "mirror_start", "targets", "par", "solution"]

static func reflect(orient: int, dir: int) -> int:
    return int(BACKSLASH[dir]) if orient == 1 else int(SLASH[dir])

# Cells the beam passes through, in order, starting with the source cell. `mirrors` maps cell -> orientation (0 or 1).
static func trace(cols: int, rows: int, mirrors: Dictionary, source: int, dir: int) -> Array:
    var visited: Array = []
    var cell: int = source
    var d: int = dir
    for step in range(cols * rows * 4 + 8):
        if mirrors.has(cell):
            d = reflect(int(mirrors[cell]), d)
        visited.append(cell)
        var x: int = cell % cols + int(DX[d])
        var y: int = floori(float(cell) / float(cols)) + int(DY[d])
        if x < 0 or y < 0 or x >= cols or y >= rows:
            break
        cell = y * cols + x
    return visited

static func lights_all(cols: int, rows: int, mirrors: Dictionary, source: int, dir: int, targets: Array) -> bool:
    var seen: Dictionary = {}
    for c in trace(cols, rows, mirrors, source, dir):
        seen[int(c)] = true
    for t in targets:
        if not seen.has(int(t)):
            return false
    return true

static func make_mirrors(cells: Array, orients: Array) -> Dictionary:
    var out: Dictionary = {}
    for i in range(cells.size()):
        out[int(cells[i])] = int(orients[i])
    return out

static func popcount(x: int) -> int:
    var c: int = 0
    while x > 0:
        c += x & 1
        x >>= 1
    return c

static func validate_level(lv: Dictionary, n: int, tag: String, state: Dictionary, errors: Array[String]) -> void:
    var p: Dictionary = lv.get("params", {})
    var cols: int = int(p.get("cols", 0))
    var rows: int = int(p.get("rows", 0))
    var source: int = int(p.get("source", -1))
    var dir: int = int(p.get("dir", -1))
    var cells_raw = p.get("mirror_cells", [])
    var start_raw = p.get("mirror_start", [])
    var targets_raw = p.get("targets", [])
    var par: int = int(p.get("par", 0))
    var solution = p.get("solution", [])
    if cols < 5 or rows < 5 or cols > 8 or rows > 8 or cols * rows < int(state.get("mm2_area", 25)):
        errors.append(tag + ": board must be 5x5 to 8x8 and never shrink")
        return
    if source < 0 or source >= cols * rows or dir < 0 or dir > 3:
        errors.append(tag + ": the source cell or direction is invalid")
        return
    if typeof(cells_raw) != TYPE_ARRAY or typeof(start_raw) != TYPE_ARRAY or (cells_raw as Array).size() != (start_raw as Array).size():
        errors.append(tag + ": mirror_cells and mirror_start must be lists of the same length")
        return
    var cells: Array = []
    var orients: Array = []
    for i in range((cells_raw as Array).size()):
        var c: int = int((cells_raw as Array)[i])
        var o: int = int((start_raw as Array)[i])
        if c < 0 or c >= cols * rows or c == source or cells.has(c) or (o != 0 and o != 1):
            errors.append(tag + ": a mirror is off the board, on the source, repeated, or has a bad orientation")
            return
        cells.append(c)
        orients.append(o)
    var m: int = cells.size()
    if m < 3 or m > 12 or m < int(state.get("mm2_mirrors", 3)):
        errors.append(tag + ": 3-12 mirrors, never fewer than the level before")
        return
    var targets: Array = []
    if typeof(targets_raw) == TYPE_ARRAY:
        for t in targets_raw:
            var tc: int = int(t)
            if tc < 0 or tc >= cols * rows or tc == source or cells.has(tc) or targets.has(tc):
                errors.append(tag + ": a gem is off the board, on the source or a mirror, or repeated")
                return
            targets.append(tc)
    if targets.is_empty() or targets.size() > 3 or targets.size() < int(state.get("mm2_targets", 1)):
        errors.append(tag + ": 1-3 gems, never fewer than the level before")
        return
    var start: Dictionary = make_mirrors(cells, orients)
    if lights_all(cols, rows, start, source, dir, targets):
        errors.append(tag + ": the gems are already lit at the start")
    if typeof(solution) != TYPE_ARRAY or (solution as Array).size() != par or par < 1:
        errors.append(tag + ": par must equal the number of mirrors in the solution")
        return
    var fixed: Dictionary = start.duplicate()
    var used: Dictionary = {}
    for s in solution:
        var sc: int = int(s)
        if not fixed.has(sc) or used.has(sc):
            errors.append(tag + ": the stored solution turns a cell that is not a mirror, or turns one twice")
            return
        used[sc] = true
        fixed[sc] = 1 - int(fixed[sc])
    if not lights_all(cols, rows, fixed, source, dir, targets):
        errors.append(tag + ": the stored solution does not light every gem")
    # par is the true minimum: no smaller set of turned mirrors lights every gem
    for mask in range(1 << m):
        if popcount(mask) >= par:
            continue
        var cfg: Dictionary = start.duplicate()
        for i in range(m):
            if (mask >> i) & 1:
                cfg[cells[i]] = 1 - int(cfg[cells[i]])
        if lights_all(cols, rows, cfg, source, dir, targets):
            errors.append(tag + ": par is not the fewest mirror turns (%d turns also work)" % popcount(mask))
            break
    var stars: Dictionary = lv.get("stars", {})
    var three: int = int(stars.get("three_moves", -1))
    var two: int = int(stars.get("two_moves", -1))
    if three < par or two < three:
        errors.append(tag + ": star thresholds must satisfy par <= three <= two")
    state["mm2_area"] = cols * rows
    state["mm2_mirrors"] = m
    state["mm2_targets"] = targets.size()
