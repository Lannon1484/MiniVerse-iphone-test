extends RefCounted
# Phase 57: Pair Pyramid rules. Cards (ranks 1-13) sit in a pyramid: row r has r + 1 cards and card (r, c) is covered by (r+1, c) and (r+1, c+1).
# Remove a free card (nothing covering it) that is a 13, or two free cards whose ranks add up to 13. Clear the pyramid.
# The generator (tools/gen_levels_batch_i.py) builds each deck backwards from a real removal order and stores it as `solution`
# (a list of [i] or [i, j]); validate_level() replays it inside Godot.

static func required_params() -> Array:
    return ["rows", "cards", "par", "solution"]

static func card_count(rows: int) -> int:
    return (rows * (rows + 1)) >> 1

static func row_of(i: int) -> int:
    var r := 0
    var base := 0
    while i >= base + r + 1:
        base += r + 1
        r += 1
    return r

static func col_of(i: int) -> int:
    var r: int = row_of(i)
    return i - ((r * (r + 1)) >> 1)

static func index_of(r: int, c: int) -> int:
    return ((r * (r + 1)) >> 1) + c

static func is_free(rows: int, removed: Array, i: int) -> bool:
    if i < 0 or i >= removed.size() or bool(removed[i]):
        return false
    var r: int = row_of(i)
    var c: int = col_of(i)
    if r + 1 >= rows:
        return true
    return bool(removed[index_of(r + 1, c)]) and bool(removed[index_of(r + 1, c + 1)])

# Tries to remove card i alone (a 13) or cards i and j (ranks sum to 13). Returns true and marks them removed.
static func take(rows: int, cards: Array, removed: Array, i: int, j: int) -> bool:
    if not is_free(rows, removed, i):
        return false
    if j < 0:
        if int(cards[i]) != 13:
            return false
        removed[i] = true
        return true
    if j == i or not is_free(rows, removed, j) or int(cards[i]) + int(cards[j]) != 13:
        return false
    removed[i] = true
    removed[j] = true
    return true

static func all_removed(removed: Array) -> bool:
    for r in removed:
        if not bool(r):
            return false
    return true

# True when at least one legal removal is left.
static func has_move(rows: int, cards: Array, removed: Array) -> bool:
    var free: Array = []
    for i in range(cards.size()):
        if is_free(rows, removed, i):
            free.append(i)
    for a in range(free.size()):
        if int(cards[free[a]]) == 13:
            return true
        for b in range(a + 1, free.size()):
            if int(cards[free[a]]) + int(cards[free[b]]) == 13:
                return true
    return false

static func replay(p: Dictionary) -> int:
    var rows: int = int(p["rows"])
    var cards: Array = []
    for c in p["cards"]:
        cards.append(int(c))
    var removed: Array = []
    for i in range(cards.size()):
        removed.append(false)
    var steps := 0
    for st in p["solution"]:
        var i: int = int(st[0])
        var j: int = int(st[1]) if (st as Array).size() > 1 else -1
        if not take(rows, cards, removed, i, j):
            return 0
        steps += 1
    return steps if all_removed(removed) else 0

static func validate_level(lv: Dictionary, n: int, tag: String, state: Dictionary, errors: Array[String]) -> void:
    var p: Dictionary = lv.get("params", {})
    var rows: int = int(p.get("rows", 0))
    var cards = p.get("cards", [])
    var sol = p.get("solution", [])
    var par: int = int(p.get("par", 0))
    if rows < 3 or rows > 7 or typeof(cards) != TYPE_ARRAY or typeof(sol) != TYPE_ARRAY or (cards as Array).size() != card_count(rows):
        errors.append(tag + ": 3-7 rows and one rank per card")
        return
    for c in cards:
        if int(c) < 1 or int(c) > 13:
            errors.append(tag + ": ranks are 1-13")
            return
    if par < 2 or (sol as Array).size() != par or replay(p) != par:
        errors.append(tag + ": the stored removals must clear the pyramid in exactly par removals")
    var stars: Dictionary = lv.get("stars", {})
    if int(stars.get("three_moves", -1)) != par or int(stars.get("two_moves", -1)) < par:
        errors.append(tag + ": three_moves must equal par and two_moves must not be lower")
    if rows < int(state.get("pp_rows", 3)):
        errors.append(tag + ": the pyramid must never get smaller")
    state["pp_rows"] = rows
