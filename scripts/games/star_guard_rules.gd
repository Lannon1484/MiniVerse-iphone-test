extends RefCounted
# Phase 54: Star Guard rules. Raiders fall towards your base; tap one to zap it. Friendly pods fall too, so do not zap those.
# Plain floats and a fixed 1/120 s step. tools/gen_levels_batch_f.py has a line-for-line port the level generator uses.
const W := 360.0
const H := 520.0
const BASE_Y := 468.0
const START_Y := -16.0
const TAP_R := 34.0
const VISIBLE_Y := 10.0
const DT := 1.0 / 120.0
const FRIEND_PENALTY := 15

static func required_params() -> Array:
    return ["enemies", "lives", "cool"]

static func total_value(enemies: Array) -> int:
    var n := 0
    for e in enemies:
        if int((e as Dictionary).get("f", 0)) == 0:
            n += int((e as Dictionary)["v"])
    return n

static func new_state(p: Dictionary) -> Dictionary:
    var list: Array = []
    for e in p.get("enemies", []):
        var d: Dictionary = e
        list.append({"t": float(d["t"]), "x": float(d["x"]), "speed": float(d["speed"]), "hp": int(d["hp"]), "v": int(d["v"]), "f": int(d.get("f", 0)), "alive": true, "y": START_Y})
    return {"enemies": list, "lives": int(p.get("lives", 3)), "cool": float(p.get("cool", 0.2)), "cooldown": 0.0, "clock": 0.0, "score": 0, "kills": 0, "done": ""}

static func can_tap(e: Dictionary, clock: float) -> bool:
    return bool(e["alive"]) and clock >= float(e["t"]) and float(e["y"]) >= VISIBLE_Y

# One fixed step. s["done"] becomes "cleared" (everything has landed or been zapped) or "lost" (no lives left).
static func step(s: Dictionary) -> void:
    if str(s["done"]) != "":
        return
    s["clock"] = float(s["clock"]) + DT
    s["cooldown"] = maxf(0.0, float(s["cooldown"]) - DT)
    var clock: float = float(s["clock"])
    var any_alive := false
    for e in s["enemies"]:
        if not bool(e["alive"]):
            continue
        any_alive = true
        if clock < float(e["t"]):
            continue
        e["y"] = START_Y + float(e["speed"]) * (clock - float(e["t"]))
        if float(e["y"]) >= BASE_Y:
            e["alive"] = false
            if int(e["f"]) == 0:
                s["lives"] = int(s["lives"]) - 1
                if int(s["lives"]) <= 0:
                    s["done"] = "lost"
                    return
    if not any_alive:
        s["done"] = "cleared"

# A tap at (x, y). Returns "" (still cooling down), "miss", "hit", "kill" or "friend".
static func tap(s: Dictionary, x: float, y: float) -> String:
    if str(s["done"]) != "" or float(s["cooldown"]) > 0.0:
        return ""
    s["cooldown"] = float(s["cool"])
    var clock: float = float(s["clock"])
    var best := -1
    var best_d := TAP_R * TAP_R
    var list: Array = s["enemies"]
    for i in range(list.size()):
        var e: Dictionary = list[i]
        if not can_tap(e, clock):
            continue
        var dx: float = x - float(e["x"])
        var dy: float = y - float(e["y"])
        var d2: float = dx * dx + dy * dy
        if d2 <= best_d:
            best_d = d2
            best = i
    if best < 0:
        return "miss"
    var hit: Dictionary = list[best]
    if int(hit["f"]) != 0:
        hit["alive"] = false
        s["score"] = maxi(0, int(s["score"]) - FRIEND_PENALTY)
        return "friend"
    hit["hp"] = int(hit["hp"]) - 1
    if int(hit["hp"]) <= 0:
        hit["alive"] = false
        s["score"] = int(s["score"]) + int(hit["v"])
        s["kills"] = int(s["kills"]) + 1
        return "kill"
    return "hit"

# The raider closest to the base that can be tapped now, as an index, or -1.
static func bot_pick(s: Dictionary) -> int:
    var clock: float = float(s["clock"])
    var pick := -1
    var low := -999.0
    var list: Array = s["enemies"]
    for i in range(list.size()):
        var e: Dictionary = list[i]
        if int(e["f"]) == 0 and can_tap(e, clock) and float(e["y"]) > low:
            low = float(e["y"])
            pick = i
    return pick

static func validate_level(lv: Dictionary, n: int, tag: String, state: Dictionary, errors: Array[String]) -> void:
    var p: Dictionary = lv.get("params", {})
    var list = p.get("enemies", [])
    var lives: int = int(p.get("lives", 0))
    var cool: float = float(p.get("cool", 0.0))
    if lives < 3 or lives > 5 or cool < 0.12 or cool > 0.3:
        errors.append(tag + ": lives must be 3-5 and the tap cooldown 0.12-0.30 s")
        return
    if typeof(list) != TYPE_ARRAY or (list as Array).size() < 6 or (list as Array).size() > 60:
        errors.append(tag + ": 6-60 falling objects")
        return
    var raiders := 0
    var friends := 0
    var max_speed := 0.0
    var last_t := -1.0
    for e in list:
        if typeof(e) != TYPE_DICTIONARY:
            errors.append(tag + ": a falling object is not an object")
            return
        var t0: float = float(e.get("t", -1.0))
        var x: float = float(e.get("x", -1.0))
        var speed: float = float(e.get("speed", 0.0))
        var hp: int = int(e.get("hp", 0))
        var v: int = int(e.get("v", 0))
        var f: int = int(e.get("f", 0))
        if t0 < last_t or t0 < 0.0 or x < 24.0 or x > W - 24.0 or speed < 30.0 or speed > 170.0 or hp < 1 or hp > 3 or (f != 0 and f != 1):
            errors.append(tag + ": a falling object has a start time (in order), position, speed or hits out of range")
            return
        if f == 0 and (v < 10 or v > 60):
            errors.append(tag + ": a raider is worth 10-60 points")
            return
        last_t = t0
        max_speed = maxf(max_speed, speed)
        if f == 0:
            raiders += 1
        else:
            friends += 1
    if raiders < 6 or friends * 3 > raiders:
        errors.append(tag + ": at least 6 raiders and no more than one friendly pod per three raiders")
    if raiders < int(state.get("sg_raiders", 6)):
        errors.append(tag + ": the number of raiders must never fall")
    if lives > int(state.get("sg_lives", 9)):
        errors.append(tag + ": lives must never rise")
    var best: int = total_value(list)
    var goal: int = int(lv.get("goal_score", 0))
    var stars: Dictionary = lv.get("stars", {})
    var two: int = int(stars.get("two_score", -1))
    var three: int = int(stars.get("three_score", -1))
    if goal <= 0 or goal > int(best * 0.85):
        errors.append(tag + ": goal_score must be positive and at most 85 percent of all raiders (%d)" % best)
    if two < goal or three <= two or three > best:
        errors.append(tag + ": need goal <= two_score < three_score <= every raider")
    state["sg_raiders"] = raiders
    state["sg_lives"] = lives
