extends RefCounted
# Phase 49: Pipe Flow rules. A tile is a bitmask of the sides its pipe opens to: N=1, E=2, S=4, W=8.
# Tapping a tile turns it a quarter turn clockwise. Water starts at the source tile and flows into any neighbour whose
# pipe opens back toward it. The puzzle is solved when water reaches every tile.
const N := 1
const E := 2
const S := 4
const W := 8

static func required_params() -> Array:
    return ["cols", "rows", "tiles", "source", "solution", "par", "locked"]

static func rotate_mask(m: int) -> int:
    return ((m << 1) | (m >> 3)) & 15

static func rotated(m: int, times: int) -> int:
    var r: int = m
    for i in range(posmod(times, 4)):
        r = rotate_mask(r)
    return r

static func opposite(bit: int) -> int:
    match bit:
        1: return 4
        2: return 8
        4: return 1
    return 2

# Index of the neighbour in the direction `bit`, or -1 when that would leave the board.
static func neighbour(idx: int, bit: int, cols: int, rows: int) -> int:
    var x: int = idx % cols
    var y: int = floori(float(idx) / float(cols))
    match bit:
        1: y -= 1
        2: x += 1
        4: y += 1
        8: x -= 1
    if x < 0 or y < 0 or x >= cols or y >= rows:
        return -1
    return y * cols + x

# For every tile: does water reach it?
static func lit(tiles: Array, cols: int, rows: int, source: int) -> Array:
    var wet: Array = []
    for i in range(tiles.size()):
        wet.append(false)
    if source < 0 or source >= tiles.size():
        return wet
    wet[source] = true
    var queue: Array = [source]
    while not queue.is_empty():
        var cur: int = int(queue.pop_front())
        for bit in [1, 2, 4, 8]:
            if (int(tiles[cur]) & bit) == 0:
                continue
            var nb: int = neighbour(cur, bit, cols, rows)
            if nb < 0 or bool(wet[nb]):
                continue
            if (int(tiles[nb]) & opposite(bit)) != 0:
                wet[nb] = true
                queue.append(nb)
    return wet

static func lit_count(tiles: Array, cols: int, rows: int, source: int) -> int:
    var n: int = 0
    for v in lit(tiles, cols, rows, source):
        if bool(v):
            n += 1
    return n

static func is_solved(tiles: Array, cols: int, rows: int, source: int) -> bool:
    return lit_count(tiles, cols, rows, source) == tiles.size()

# Tiles after turning each one `clicks[i]` quarter turns.
static func apply_clicks(tiles: Array, clicks: Array) -> Array:
    var result: Array = []
    for i in range(tiles.size()):
        result.append(rotated(int(tiles[i]), int(clicks[i])))
    return result

static func open_sides(m: int) -> int:
    var n: int = 0
    for bit in [1, 2, 4, 8]:
        if (m & bit) != 0:
            n += 1
    return n

static func validate_level(lv: Dictionary, n: int, tag: String, state: Dictionary, errors: Array[String]) -> void:
    var p: Dictionary = lv.get("params", {})
    var cols: int = int(p.get("cols", 0))
    var rows: int = int(p.get("rows", 0))
    var tiles = p.get("tiles", [])
    var source: int = int(p.get("source", -1))
    var solution = p.get("solution", [])
    var locked = p.get("locked", [])
    var par: int = int(p.get("par", 0))
    if cols < 3 or rows < 3 or cols > 7 or rows > 7 or cols * rows < int(state.get("pf_area", 9)):
        errors.append(tag + ": board must be 3x3 to 7x7 and never shrink")
        return
    if typeof(tiles) != TYPE_ARRAY or (tiles as Array).size() != cols * rows:
        errors.append(tag + ": tiles must list cols x rows tiles")
        return
    for m in tiles:
        if int(m) < 1 or int(m) > 15:
            errors.append(tag + ": every tile needs at least one open side")
            return
    if source < 0 or source >= cols * rows:
        errors.append(tag + ": source is off the board")
        return
    if typeof(solution) != TYPE_ARRAY or (solution as Array).size() != cols * rows:
        errors.append(tag + ": solution must give one turn count per tile")
        return
    var total: int = 0
    for c in solution:
        if int(c) < 0 or int(c) > 3:
            errors.append(tag + ": turn counts must be 0-3")
            return
        total += int(c)
    for idx in locked:
        if int(idx) < 0 or int(idx) >= cols * rows or int((solution as Array)[int(idx)]) != 0:
            errors.append(tag + ": a locked tile must be on the board and already in place")
            return
    if is_solved(tiles, cols, rows, source):
        errors.append(tag + ": the puzzle starts already solved")
    if not is_solved(apply_clicks(tiles, solution), cols, rows, source):
        errors.append(tag + ": the stored solution does not connect every tile")
    if par != total or par < 1:
        errors.append(tag + ": par must equal the total turns in the stored solution")
    var stars: Dictionary = lv.get("stars", {})
    var three: int = int(stars.get("three_moves", -1))
    var two: int = int(stars.get("two_moves", -1))
    if three < par or two < three:
        errors.append(tag + ": star thresholds must satisfy par <= three <= two")
    state["pf_area"] = cols * rows
