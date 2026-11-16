extends RefCounted
# Phase 52: Number Trail rules. Draw one unbroken path through every cell of the board. The path starts on number 1,
# visits the numbers in order and ends on the last number.

static func required_params() -> Array:
    return ["cols", "rows", "numbers", "path", "par"]

static func adjacent(cols: int, a: int, b: int) -> bool:
    if a < 0 or b < 0 or a == b:
        return false
    return (absi(a - b) == 1 and floori(float(a) / float(cols)) == floori(float(b) / float(cols))) or absi(a - b) == cols

# How many numbers the path has reached.
static func numbers_hit(path: Array, numbers: Array) -> int:
    var hit: int = 0
    for c in path:
        if hit < numbers.size() and int(c) == int(numbers[hit]):
            hit += 1
    return hit

# True when the path may be extended onto `cell`.
static func can_extend(cols: int, path: Array, numbers: Array, cell: int) -> bool:
    if path.is_empty():
        return cell == int(numbers[0])
    if path.has(cell) or not adjacent(cols, int(path.back()), cell):
        return false
    var idx: int = numbers.find(cell)
    if idx >= 0 and idx != numbers_hit(path, numbers):
        return false
    return true

static func is_complete(path: Array, total: int, numbers: Array) -> bool:
    return path.size() == total and int(path.back()) == int(numbers.back()) and numbers_hit(path, numbers) == numbers.size()

static func validate_level(lv: Dictionary, n: int, tag: String, state: Dictionary, errors: Array[String]) -> void:
    var p: Dictionary = lv.get("params", {})
    var cols: int = int(p.get("cols", 0))
    var rows: int = int(p.get("rows", 0))
    var numbers_raw = p.get("numbers", [])
    var path_raw = p.get("path", [])
    var par: int = int(p.get("par", 0))
    if cols < 4 or cols > 8 or rows != cols or cols < int(state.get("nt_size", 4)):
        errors.append(tag + ": board must be square, 4x4 to 8x8, and never shrink")
        return
    var total: int = cols * rows
    if typeof(path_raw) != TYPE_ARRAY or (path_raw as Array).size() != total or typeof(numbers_raw) != TYPE_ARRAY:
        errors.append(tag + ": the stored path must visit every cell once")
        return
    var path: Array = []
    for c in path_raw:
        var cell: int = int(c)
        if cell < 0 or cell >= total or path.has(cell):
            errors.append(tag + ": the stored path leaves the board or repeats a cell")
            return
        if not path.is_empty() and not adjacent(cols, int(path.back()), cell):
            errors.append(tag + ": the stored path jumps between cells that are not neighbours")
            return
        path.append(cell)
    var numbers: Array = []
    for c in numbers_raw:
        numbers.append(int(c))
    if numbers.size() < 3 or numbers.size() > 12 or numbers.size() < int(state.get("nt_numbers", 3)):
        errors.append(tag + ": 3-12 numbers, never fewer than the level before")
        return
    var last_index: int = -1
    for c in numbers:
        var at: int = path.find(c)
        if at <= last_index:
            errors.append(tag + ": the numbers must appear along the stored path in order")
            return
        last_index = at
    if int(numbers[0]) != int(path[0]) or int(numbers.back()) != int(path.back()):
        errors.append(tag + ": the path must start on number 1 and end on the last number")
    if par != total - 1:
        errors.append(tag + ": par must be one less than the number of cells")
    var stars: Dictionary = lv.get("stars", {})
    var three: int = int(stars.get("three_moves", -1))
    var two: int = int(stars.get("two_moves", -1))
    if three < par or two < three:
        errors.append(tag + ": star thresholds must satisfy par <= three <= two")
    state["nt_size"] = cols
    state["nt_numbers"] = numbers.size()
