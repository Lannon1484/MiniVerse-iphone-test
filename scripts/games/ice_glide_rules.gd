extends RefCounted
# Phase 50: Ice Glide rules. Directions: 0 up, 1 right, 2 down, 3 left. The penguin slides until a rock or the edge stops it,
# or until it reaches the goal (the goal stops it too and wins the level).
const DX := [0, 1, 0, -1]
const DY := [-1, 0, 1, 0]

static func required_params() -> Array:
    return ["cols", "rows", "rocks", "start", "goal", "par", "solution"]

# {"end": cell, "goal": reached the goal, "moved": left its starting cell}
static func slide(cols: int, rows: int, rocks: Array, from: int, dir: int, goal: int) -> Dictionary:
    var x: int = from % cols
    var y: int = floori(float(from) / float(cols))
    var cur: int = from
    var reached: bool = false
    while true:
        var nx: int = x + int(DX[dir])
        var ny: int = y + int(DY[dir])
        if nx < 0 or ny < 0 or nx >= cols or ny >= rows or rocks.has(ny * cols + nx):
            break
        x = nx
        y = ny
        cur = y * cols + x
        if cur == goal:
            reached = true
            break
    return {"end": cur, "goal": reached, "moved": cur != from}

# Fewest slides from start to goal (breadth-first search), or -1 when the goal cannot be reached.
static func shortest(cols: int, rows: int, rocks: Array, start: int, goal: int) -> int:
    var dist: Dictionary = {start: 0}
    var queue: Array = [start]
    while not queue.is_empty():
        var cur: int = int(queue.pop_front())
        for d in range(4):
            var r: Dictionary = slide(cols, rows, rocks, cur, d, goal)
            if not bool(r["moved"]):
                continue
            var nxt: int = int(r["end"])
            if bool(r["goal"]):
                return int(dist[cur]) + 1
            if not dist.has(nxt):
                dist[nxt] = int(dist[cur]) + 1
                queue.append(nxt)
    return -1

static func validate_level(lv: Dictionary, n: int, tag: String, state: Dictionary, errors: Array[String]) -> void:
    var p: Dictionary = lv.get("params", {})
    var cols: int = int(p.get("cols", 0))
    var rows: int = int(p.get("rows", 0))
    var rocks_raw = p.get("rocks", [])
    var start: int = int(p.get("start", -1))
    var goal: int = int(p.get("goal", -1))
    var par: int = int(p.get("par", 0))
    var solution = p.get("solution", [])
    if cols < 5 or rows < 5 or cols > 10 or rows > 10 or cols * rows < int(state.get("ig_area", 25)):
        errors.append(tag + ": board must be 5x5 to 10x10 and never shrink")
        return
    var rocks: Array = []
    if typeof(rocks_raw) == TYPE_ARRAY:
        for r in rocks_raw:
            rocks.append(int(r))
    if start < 0 or goal < 0 or start >= cols * rows or goal >= cols * rows or start == goal or rocks.has(start) or rocks.has(goal):
        errors.append(tag + ": start and goal must be different free cells on the board")
        return
    for r in rocks:
        if r < 0 or r >= cols * rows:
            errors.append(tag + ": a rock is off the board")
            return
    if typeof(solution) != TYPE_ARRAY or (solution as Array).is_empty():
        errors.append(tag + ": solution missing")
        return
    var cur: int = start
    var won: bool = false
    for d in solution:
        var res: Dictionary = slide(cols, rows, rocks, cur, int(d), goal)
        if not bool(res["moved"]):
            errors.append(tag + ": the stored solution has a slide that goes nowhere")
            return
        cur = int(res["end"])
        won = bool(res["goal"])
    if not won:
        errors.append(tag + ": the stored solution does not reach the goal")
    if par != (solution as Array).size() or par != shortest(cols, rows, rocks, start, goal):
        errors.append(tag + ": par must equal the solution length and the true shortest route")
    var stars: Dictionary = lv.get("stars", {})
    var three: int = int(stars.get("three_moves", -1))
    var two: int = int(stars.get("two_moves", -1))
    if three < par or two < three:
        errors.append(tag + ": star thresholds must satisfy par <= three <= two")
    state["ig_area"] = cols * rows
