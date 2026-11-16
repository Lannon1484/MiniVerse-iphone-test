extends RefCounted
# Color Sort pour rules (pure functions), mirrored by tools/sort_solver.py.
# A tube is an Array of colour ids from bottom to top, capacity 4.
const CAPACITY := 4

# Legal when the source has liquid, the target has room, and the target is empty or has the same top colour.
static func can_pour(tubes: Array, from_index: int, to_index: int) -> bool:
    if from_index == to_index:
        return false
    var from: Array = tubes[from_index]
    var to: Array = tubes[to_index]
    if from.is_empty() or to.size() >= CAPACITY:
        return false
    return to.is_empty() or int(to.back()) == int(from.back())

# Moves the whole run of the top colour (as many units as fit). Returns the colour moved. Changes `tubes` in place.
static func pour(tubes: Array, from_index: int, to_index: int) -> int:
    var from: Array = tubes[from_index]
    var to: Array = tubes[to_index]
    var color_id: int = int(from.back())
    while not from.is_empty() and int(from.back()) == color_id and to.size() < CAPACITY:
        to.append(from.pop_back())
    return color_id

static func is_solved(tubes: Array) -> bool:
    for tube in tubes:
        if tube.is_empty():
            continue
        if tube.size() != CAPACITY:
            return false
        for color_id in tube:
            if int(color_id) != int(tube[0]):
                return false
    return true

# Deep copy of a layout (Array of Arrays) so the level data is never changed by playing.
static func copy_tubes(tubes: Array) -> Array:
    var out: Array = []
    for tube in tubes:
        var row: Array = []
        for v in tube:
            row.append(int(v))
        out.append(row)
    return out

# Plays a list of [from, to] pours on a copy of the layout. Returns the number of pours if every one was legal and the end state is solved, otherwise -1.
static func replay(layout: Array, solution: Array) -> int:
    var tubes: Array = copy_tubes(layout)
    for step in solution:
        var a: int = int(step[0])
        var b: int = int(step[1])
        if a < 0 or b < 0 or a >= tubes.size() or b >= tubes.size() or not can_pour(tubes, a, b):
            return -1
        pour(tubes, a, b)
    return solution.size() if is_solved(tubes) else -1
