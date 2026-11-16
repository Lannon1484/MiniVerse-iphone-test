extends RefCounted
# Phase 55: Lane Defender rules. Raiders march along lanes towards your base on the left. Tap a free slot in a lane to build a
# turret there (it costs energy). A turret shoots the nearest raider in its lane; a raider that walks into a turret destroys it.
# Plain floats and a fixed 1/120 s step. tools/gen_levels_batch_g.py has a line-for-line port the generator uses to set the goals.
const W := 360.0
const H := 480.0
const LANE_TOP := 70.0
const LANE_H := 62.0
const SLOTS := [60.0, 112.0, 164.0]
const BASE_X := 14.0
const SPAWN_X := 376.0
const DT := 1.0 / 120.0
const FIRE_EVERY := 0.9
const FIRST_DELAY := 0.3
const ENERGY_MAX := 150.0
const CONTACT := 12.0

static func required_params() -> Array:
    return ["lanes", "enemies", "energy", "rate", "cost", "lives"]

static func lane_y(lane: int) -> float:
    return LANE_TOP + LANE_H * (float(lane) + 0.5)

static func total_value(enemies: Array) -> int:
    var n := 0
    for e in enemies:
        n += int((e as Dictionary)["v"])
    return n

static func new_state(p: Dictionary) -> Dictionary:
    var list: Array = []
    for e in p.get("enemies", []):
        var d: Dictionary = e
        list.append({"t": float(d["t"]), "lane": int(d["lane"]), "speed": float(d["speed"]), "hp": int(d["hp"]), "v": int(d["v"]), "alive": true, "x": SPAWN_X})
    return {"enemies": list, "turrets": [], "lanes": int(p.get("lanes", 3)), "energy": float(p.get("energy", 100.0)), "rate": float(p.get("rate", 20.0)),
        "cost": float(p.get("cost", 50.0)), "lives": int(p.get("lives", 3)), "clock": 0.0, "score": 0, "done": ""}

static func has_turret(s: Dictionary, lane: int, slot: int) -> bool:
    for t in s["turrets"]:
        if int(t["lane"]) == lane and int(t["slot"]) == slot:
            return true
    return false

# Builds a turret. Returns false when there is not enough energy, the slot is taken, or the lane does not exist.
static func place(s: Dictionary, lane: int, slot: int) -> bool:
    if str(s["done"]) != "" or lane < 0 or lane >= int(s["lanes"]) or slot < 0 or slot >= SLOTS.size():
        return false
    if float(s["energy"]) < float(s["cost"]) or has_turret(s, lane, slot):
        return false
    s["energy"] = float(s["energy"]) - float(s["cost"])
    s["turrets"].append({"lane": lane, "slot": slot, "cd": FIRST_DELAY})
    return true

static func step(s: Dictionary) -> void:
    if str(s["done"]) != "":
        return
    s["clock"] = float(s["clock"]) + DT
    s["energy"] = minf(ENERGY_MAX, float(s["energy"]) + float(s["rate"]) * DT)
    var clock: float = float(s["clock"])
    var any_alive := false
    for e in s["enemies"]:
        if not bool(e["alive"]):
            continue
        any_alive = true
        if clock < float(e["t"]):
            continue
        e["x"] = SPAWN_X - float(e["speed"]) * (clock - float(e["t"]))
        if float(e["x"]) <= BASE_X:
            e["alive"] = false
            s["lives"] = int(s["lives"]) - 1
            if int(s["lives"]) <= 0:
                s["done"] = "lost"
                return
            continue
        for i in range(s["turrets"].size() - 1, -1, -1):
            var t: Dictionary = s["turrets"][i]
            if int(t["lane"]) == int(e["lane"]) and absf(float(e["x"]) - float(SLOTS[int(t["slot"])])) <= CONTACT:
                s["turrets"].remove_at(i)
    for t in s["turrets"]:
        t["cd"] = float(t["cd"]) - DT
        if float(t["cd"]) > 0.0:
            continue
        var tx: float = float(SLOTS[int(t["slot"])])
        var target = null
        for e in s["enemies"]:
            if bool(e["alive"]) and clock >= float(e["t"]) and int(e["lane"]) == int(t["lane"]) and float(e["x"]) > tx and float(e["x"]) <= W:
                if target == null or float(e["x"]) < float(target["x"]):
                    target = e
        if target != null:
            target["hp"] = int(target["hp"]) - 1
            t["cd"] = FIRE_EVERY
            if int(target["hp"]) <= 0:
                target["alive"] = false
                s["score"] = int(s["score"]) + int(target["v"])
    if not any_alive:
        s["done"] = "cleared"

# The bot: when it can afford a turret, it builds in the lane whose nearest visible raider is closest to the base, on the lowest free slot.
static func bot_choice(s: Dictionary) -> Array:
    if float(s["energy"]) < float(s["cost"]):
        return []
    var clock: float = float(s["clock"])
    var best_lane := -1
    var best_x := 99999.0
    for lane in range(int(s["lanes"])):
        var free_slot := -1
        for slot in range(SLOTS.size()):
            if not has_turret(s, lane, slot):
                free_slot = slot
                break
        if free_slot < 0:
            continue
        var near := 99999.0
        for e in s["enemies"]:
            if bool(e["alive"]) and clock >= float(e["t"]) and int(e["lane"]) == lane and float(e["x"]) <= W and float(e["x"]) < near:
                near = float(e["x"])
        if near < best_x:
            best_x = near
            best_lane = lane
    if best_lane < 0 or best_x > 90000.0:
        return []
    for slot in range(SLOTS.size()):
        if not has_turret(s, best_lane, slot):
            return [best_lane, slot]
    return []

static func validate_level(lv: Dictionary, n: int, tag: String, state: Dictionary, errors: Array[String]) -> void:
    var p: Dictionary = lv.get("params", {})
    var list = p.get("enemies", [])
    var lanes: int = int(p.get("lanes", 0))
    var lives: int = int(p.get("lives", 0))
    var cost: float = float(p.get("cost", 0.0))
    var rate: float = float(p.get("rate", 0.0))
    var energy: float = float(p.get("energy", 0.0))
    if lanes < 3 or lanes > 5 or lives < 3 or lives > 5 or cost < 30.0 or cost > 100.0 or rate < 5.0 or rate > 60.0 or energy < 0.0 or energy > ENERGY_MAX:
        errors.append(tag + ": lanes 3-5, lives 3-5, cost 30-100, energy rate 5-60 and starting energy up to 150")
        return
    if typeof(list) != TYPE_ARRAY or (list as Array).size() < 6 or (list as Array).size() > 60:
        errors.append(tag + ": 6-60 raiders")
        return
    var last_t := -1.0
    for e in list:
        if typeof(e) != TYPE_DICTIONARY:
            errors.append(tag + ": a raider is not an object")
            return
        var t0: float = float(e.get("t", -1.0))
        var lane: int = int(e.get("lane", -1))
        var speed: float = float(e.get("speed", 0.0))
        var hp: int = int(e.get("hp", 0))
        var v: int = int(e.get("v", 0))
        if t0 < last_t or t0 < 0.0 or lane < 0 or lane >= lanes or speed < 8.0 or speed > 70.0 or hp < 1 or hp > 6 or v < 10 or v > 80:
            errors.append(tag + ": a raider has a start time (in order), lane, speed, hits or value out of range")
            return
        last_t = t0
    if (list as Array).size() < int(state.get("ld_count", 6)):
        errors.append(tag + ": the number of raiders must never fall")
    if lives > int(state.get("ld_lives", 9)):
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
    state["ld_count"] = (list as Array).size()
    state["ld_lives"] = lives
