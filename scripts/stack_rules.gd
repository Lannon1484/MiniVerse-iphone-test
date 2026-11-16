extends RefCounted
# Perfect Stack balance rules (pure functions, no nodes), mirrored by tools/gen_stack_levels.py.
#
# A tower is an Array of block dictionaries: {"x","y","w","h","m","parent","heavy","fixed"}.
# x is the left edge, y the height of the block's bottom above the ground, m its mass. Index 0 is the fixed table.
# A new block lands on the highest block its span overlaps by more than MIN_OVERLAP px (its parent).
# Block i is stable when the centre of mass of i plus everything resting on it lies between the edges of the overlap with its
# parent, widened by `grip` px on each side. If any block is unstable the tower falls.

const MIN_OVERLAP := 4.0
const TABLE_HEIGHT := 24.0

static func make_table(play_width: float, table_width: float) -> Dictionary:
    return {"x": (play_width - table_width) / 2.0, "y": 0.0, "w": table_width, "h": TABLE_HEIGHT, "m": 1.0e9, "parent": -1, "heavy": false, "fixed": true}

static func block_mass(w: float, h: float, heavy: bool) -> float:
    return w * h / 1000.0 * (2.0 if heavy else 1.0)

static func overlap(ax: float, aw: float, bx: float, bw: float) -> float:
    return minf(ax + aw, bx + bw) - maxf(ax, bx)

# Index of the block a block at [x, x+w] would land on, or -1 when it misses the whole tower.
static func find_parent(tower: Array, x: float, w: float) -> int:
    var best := -1
    var best_top := -1.0
    var best_ov := 0.0
    for i in range(tower.size()):
        var b: Dictionary = tower[i]
        var ov: float = overlap(x, w, float(b["x"]), float(b["w"]))
        if ov <= MIN_OVERLAP:
            continue
        var top: float = float(b["y"]) + float(b["h"])
        if top > best_top + 0.01 or (absf(top - best_top) <= 0.01 and ov > best_ov):
            best = i
            best_top = top
            best_ov = ov
    return best

# Adds the block to the tower and returns its index, or -1 when it misses (the tower is left unchanged).
static func place(tower: Array, x: float, w: float, h: float, mass: float, heavy: bool) -> int:
    var parent: int = find_parent(tower, x, w)
    if parent < 0:
        return -1
    var pb: Dictionary = tower[parent]
    tower.append({"x": x, "y": float(pb["y"]) + float(pb["h"]), "w": w, "h": h, "m": mass, "parent": parent, "heavy": heavy, "fixed": false})
    return tower.size() - 1

# Mass of block i plus everything that rests on it (directly or through other blocks), and the x of their centre of mass.
static func subtree(tower: Array, i: int) -> Dictionary:
    var inside := {i: true}
    var mass := 0.0
    var moment := 0.0
    for j in range(i, tower.size()):
        var b: Dictionary = tower[j]
        if j != i and not inside.has(int(b["parent"])):
            continue
        inside[j] = true
        mass += float(b["m"])
        moment += float(b["m"]) * (float(b["x"]) + float(b["w"]) * 0.5)
    return {"mass": mass, "com": moment / maxf(0.0001, mass)}

# Stability margin of one block in px: positive = the centre of mass is inside the support (plus grip), negative = it falls.
static func block_margin(tower: Array, i: int, grip: float) -> float:
    var b: Dictionary = tower[i]
    var pb: Dictionary = tower[int(b["parent"])]
    var a: float = maxf(float(b["x"]), float(pb["x"]))
    var e: float = minf(float(b["x"]) + float(b["w"]), float(pb["x"]) + float(pb["w"]))
    var com: float = float(subtree(tower, i)["com"])
    return minf(com - a, e - com) + grip

# Smallest margin over every block (the table never falls). 1.0e9 for a tower that is only the table.
static func tower_margin(tower: Array, grip: float) -> float:
    var best := 1.0e9
    for i in range(1, tower.size()):
        best = minf(best, block_margin(tower, i, grip))
    return best

# The lowest block that falls (its whole load goes with it), or -1 when the tower stands.
static func first_unstable(tower: Array, grip: float) -> int:
    for i in range(1, tower.size()):
        if block_margin(tower, i, grip) < 0.0:
            return i
    return -1

# Blocks that go down when block i falls: i and everything above it that rests on it.
static func falling_set(tower: Array, i: int) -> Array:
    var out: Array = [i]
    var inside := {i: true}
    for j in range(i + 1, tower.size()):
        if inside.has(int(tower[j]["parent"])):
            inside[j] = true
            out.append(j)
    return out

# Top of the highest block (px above the ground).
static func top_of(tower: Array) -> float:
    var best := 0.0
    for b in tower:
        best = maxf(best, float(b["y"]) + float(b["h"]))
    return best
