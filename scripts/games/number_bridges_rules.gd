extends RefCounted
# Phase 57: Number Bridges rules. Islands show how many bridges must touch them. Join two islands in a straight line (nothing between)
# with one or two bridges; bridges may not cross. Every island must get exactly its number and all islands must end up connected.
# Bridges are kept as a Dictionary: key = a * 64 + b (island indexes, a < b), value = 1 or 2.
# The generator (tools/gen_levels_batch_i.py) builds each level from a real bridge layout and stores it as `solution` ([a, b, count]).

static func required_params() -> Array:
    return ["cols", "rows", "islands", "par", "solution"]

static func key_of(a: int, b: int) -> int:
    return mini(a, b) * 64 + maxi(a, b)

# Two islands can be joined when they share a row or a column and no other island sits between them.
static func link_ok(islands: Array, a: int, b: int) -> bool:
    if a == b or a < 0 or b < 0 or a >= islands.size() or b >= islands.size():
        return false
    var ax: int = int(islands[a][0])
    var ay: int = int(islands[a][1])
    var bx: int = int(islands[b][0])
    var by: int = int(islands[b][1])
    if ax != bx and ay != by:
        return false
    for k in range(islands.size()):
        if k == a or k == b:
            continue
        var kx: int = int(islands[k][0])
        var ky: int = int(islands[k][1])
        if ax == bx and kx == ax and ky > mini(ay, by) and ky < maxi(ay, by):
            return false
        if ay == by and ky == ay and kx > mini(ax, bx) and kx < maxi(ax, bx):
            return false
    return true

# True when a bridge a-b would cross an existing bridge.
static func crosses(islands: Array, bridges: Dictionary, a: int, b: int) -> bool:
    var ax: int = int(islands[a][0])
    var ay: int = int(islands[a][1])
    var bx: int = int(islands[b][0])
    var by: int = int(islands[b][1])
    var horizontal: bool = ay == by
    for key in bridges.keys():
        if int(bridges[key]) <= 0:
            continue
        var c: int = (int(key) >> 6)
        var d: int = (int(key) & 63)
        var cx: int = int(islands[c][0])
        var cy: int = int(islands[c][1])
        var dx: int = int(islands[d][0])
        var dy: int = int(islands[d][1])
        var other_h: bool = cy == dy
        if other_h == horizontal:
            continue
        if horizontal:
            if cx > mini(ax, bx) and cx < maxi(ax, bx) and ay > mini(cy, dy) and ay < maxi(cy, dy):
                return true
        else:
            if ax > mini(cx, dx) and ax < maxi(cx, dx) and cy > mini(ay, by) and cy < maxi(ay, by):
                return true
    return false

# One tap on the pair: 0 -> 1 -> 2 -> 0 bridges. Returns the new count, or -1 when the pair cannot be joined.
static func cycle(islands: Array, bridges: Dictionary, a: int, b: int) -> int:
    if not link_ok(islands, a, b):
        return -1
    var key: int = key_of(a, b)
    var now: int = int(bridges.get(key, 0))
    if now == 0 and crosses(islands, bridges, a, b):
        return -1
    var nxt: int = (now + 1) % 3
    if nxt == 0:
        bridges.erase(key)
    else:
        bridges[key] = nxt
    return nxt

static func degree(bridges: Dictionary, i: int) -> int:
    var n := 0
    for key in bridges.keys():
        if (int(key) >> 6) == i or (int(key) & 63) == i:
            n += int(bridges[key])
    return n

static func connected(islands: Array, bridges: Dictionary) -> bool:
    if islands.is_empty():
        return false
    var seen: Dictionary = {0: true}
    var stack: Array = [0]
    while not stack.is_empty():
        var cur: int = int(stack.pop_back())
        for key in bridges.keys():
            var a: int = (int(key) >> 6)
            var b: int = (int(key) & 63)
            var nxt := -1
            if a == cur:
                nxt = b
            elif b == cur:
                nxt = a
            if nxt >= 0 and not seen.has(nxt):
                seen[nxt] = true
                stack.append(nxt)
    return seen.size() == islands.size()

static func is_solved(islands: Array, bridges: Dictionary) -> bool:
    for i in range(islands.size()):
        if degree(bridges, i) != int(islands[i][2]):
            return false
    return connected(islands, bridges)

static func total_bridges(islands: Array) -> int:
    var s := 0
    for i in islands:
        s += int(i[2])
    return s >> 1

static func replay(p: Dictionary) -> int:
    var islands: Array = p["islands"]
    var bridges: Dictionary = {}
    var units := 0
    for e in p["solution"]:
        var a: int = int(e[0])
        var b: int = int(e[1])
        var c: int = int(e[2])
        for k in range(c):
            if cycle(islands, bridges, a, b) < 0:
                return 0
            units += 1
    return units if is_solved(islands, bridges) else 0

static func validate_level(lv: Dictionary, n: int, tag: String, state: Dictionary, errors: Array[String]) -> void:
    var p: Dictionary = lv.get("params", {})
    var cols: int = int(p.get("cols", 0))
    var rows: int = int(p.get("rows", 0))
    var islands = p.get("islands", [])
    var sol = p.get("solution", [])
    var par: int = int(p.get("par", 0))
    if cols < 4 or cols > 9 or rows < 4 or rows > 9 or typeof(islands) != TYPE_ARRAY or typeof(sol) != TYPE_ARRAY or (islands as Array).size() < 3 or (islands as Array).size() > 16:
        errors.append(tag + ": a 4-9 square field with 3-16 islands")
        return
    var seen := {}
    var sum := 0
    for i in islands:
        if typeof(i) != TYPE_ARRAY or (i as Array).size() != 3 or int(i[0]) < 0 or int(i[0]) >= cols or int(i[1]) < 0 or int(i[1]) >= rows or int(i[2]) < 1 or int(i[2]) > 8:
            errors.append(tag + ": an island is [x, y, number] inside the field with a number 1-8")
            return
        var key: int = int(i[1]) * 16 + int(i[0])
        if seen.has(key):
            errors.append(tag + ": two islands share a square")
            return
        seen[key] = true
        sum += int(i[2])
    if (sum & 1) != 0:
        errors.append(tag + ": the island numbers must add up to an even number")
        return
    if par != (sum >> 1) or replay(p) != par:
        errors.append(tag + ": the stored bridges must solve the level with exactly par bridges")
    var stars: Dictionary = lv.get("stars", {})
    if int(stars.get("three_moves", -1)) != par or int(stars.get("two_moves", -1)) < par:
        errors.append(tag + ": three_moves must equal par and two_moves must not be lower")
    if (islands as Array).size() < int(state.get("nb_count", 3)):
        errors.append(tag + ": the number of islands must never fall")
    state["nb_count"] = (islands as Array).size()
