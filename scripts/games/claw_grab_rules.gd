extends RefCounted
# Phase 56: Claw Grab rules. The claw slides along the rail; tap to drop it. It stops where it was and grabs the nearest prize under it.
# Prizes can slide too, so timing matters. Plain floats, fixed 1/120 s steps, no trigonometry; closed-form positions (a bouncing triangle wave).
# tools/gen_levels_batch_h.py has a line-for-line port the generator uses to find the best drops (stored as `plan`, delays in steps).
const L0 := 20.0
const SPAN := 320.0
const DT := 1.0 / 120.0
const RES := 72
const CYCLE := 192
const MAX_DELAY := 1400

static func required_params() -> Array:
    return ["prizes", "claw_speed", "gw", "drops", "plan", "best"]

static func tri(u: float) -> float:
    var ph: float = fmod(u, 2.0 * SPAN)
    if ph > SPAN:
        ph = 2.0 * SPAN - ph
    return L0 + ph

static func claw_x(speed: float, clock: float) -> float:
    return tri(speed * clock)

static func prize_x(pz: Dictionary, clock: float) -> float:
    return tri(float(pz["x"]) - L0 + float(pz["speed"]) * clock)

static func new_state(p: Dictionary) -> Dictionary:
    var list: Array = []
    for e in p.get("prizes", []):
        var d: Dictionary = e
        list.append({"x": float(d["x"]), "speed": float(d["speed"]), "v": int(d["v"]), "alive": true})
    return {"prizes": list, "cspeed": float(p.get("claw_speed", 80.0)), "gw": float(p.get("gw", 22.0)), "drops_left": int(p.get("drops", 5)),
        "k": 0, "clock": 0.0, "score": 0, "drop_k": -1, "drop_x": 0.0, "last": "", "held": 0, "done": ""}

static func alive_count(s: Dictionary) -> int:
    var n := 0
    for pz in s["prizes"]:
        if bool(pz["alive"]):
            n += 1
    return n

static func can_drop(s: Dictionary) -> bool:
    return str(s["done"]) == "" and int(s["drop_k"]) < 0 and int(s["drops_left"]) > 0

static func drop(s: Dictionary) -> bool:
    if not can_drop(s):
        return false
    s["drop_k"] = int(s["k"])
    s["drop_x"] = claw_x(float(s["cspeed"]), float(s["clock"]))
    s["drops_left"] = int(s["drops_left"]) - 1
    s["last"] = ""
    s["held"] = 0
    return true

static func resolve(s: Dictionary) -> void:
    var best := -1
    var best_d := 1000000.0
    var clock: float = float(s["clock"])
    for i in range(s["prizes"].size()):
        var pz: Dictionary = s["prizes"][i]
        if not bool(pz["alive"]):
            continue
        var d: float = absf(prize_x(pz, clock) - float(s["drop_x"]))
        if d <= float(s["gw"]) and d < best_d:
            best_d = d
            best = i
    if best >= 0:
        var got: Dictionary = s["prizes"][best]
        got["alive"] = false
        s["score"] = int(s["score"]) + int(got["v"])
        s["held"] = int(got["v"])
        s["last"] = "grab"
    else:
        s["last"] = "miss"

static func step(s: Dictionary) -> void:
    if str(s["done"]) != "":
        return
    s["k"] = int(s["k"]) + 1
    s["clock"] = float(s["clock"]) + DT
    var dk: int = int(s["drop_k"])
    if dk >= 0:
        if int(s["k"]) == dk + RES:
            resolve(s)
        if int(s["k"]) >= dk + CYCLE:
            s["drop_k"] = -1
            if int(s["drops_left"]) <= 0 or alive_count(s) == 0:
                s["done"] = "finished"

# Plays a stored plan (delays in steps before each drop) and returns the final score.
static func run_plan(p: Dictionary, plan: Array) -> int:
    var s: Dictionary = new_state(p)
    for d in plan:
        for i in range(int(d)):
            step(s)
        if not drop(s):
            break
        while int(s["drop_k"]) >= 0:
            step(s)
    return int(s["score"])

static func validate_level(lv: Dictionary, n: int, tag: String, state: Dictionary, errors: Array[String]) -> void:
    var p: Dictionary = lv.get("params", {})
    var prizes = p.get("prizes", [])
    var plan = p.get("plan", [])
    var drops: int = int(p.get("drops", 0))
    var cs: float = float(p.get("claw_speed", 0.0))
    var gw: float = float(p.get("gw", 0.0))
    if typeof(prizes) != TYPE_ARRAY or typeof(plan) != TYPE_ARRAY or (prizes as Array).size() < 4 or (prizes as Array).size() > 14:
        errors.append(tag + ": 4-14 prizes")
        return
    if drops < 4 or drops > 10 or (plan as Array).size() != drops or cs < 40.0 or cs > 200.0 or gw < 10.0 or gw > 40.0:
        errors.append(tag + ": 4-10 drops with one planned delay each, claw speed 40-200, grab width 10-40")
        return
    for e in prizes:
        if typeof(e) != TYPE_DICTIONARY or float(e.get("x", -1.0)) < L0 or float(e.get("x", -1.0)) > L0 + SPAN or float(e.get("speed", -1.0)) < 0.0 or float(e.get("speed", -1.0)) > 150.0 or int(e.get("v", 0)) < 5 or int(e.get("v", 0)) > 60:
            errors.append(tag + ": a prize needs x 20-340, speed 0-150 and value 5-60")
            return
    for d in plan:
        if int(d) < 0 or int(d) > MAX_DELAY:
            errors.append(tag + ": a planned delay is out of range")
            return
    var total: int = run_plan(p, plan)
    if total != int(p.get("best", -1)):
        errors.append(tag + ": the planned drops score %d, not the stored best" % total)
    var goal: int = int(lv.get("goal_score", 0))
    var stars: Dictionary = lv.get("stars", {})
    var two: int = int(stars.get("two_score", -1))
    var three: int = int(stars.get("three_score", -1))
    if goal <= 0 or goal > int(total * 0.85):
        errors.append(tag + ": goal_score must be positive and at most 85 percent of the planned drops (%d)" % total)
    if two < goal or three <= two or three > total:
        errors.append(tag + ": need goal <= two_score < three_score <= the planned total")
    if gw > float(state.get("cg_gw", 99.0)):
        errors.append(tag + ": the grab width must never grow")
    if cs < float(state.get("cg_speed", 0.0)):
        errors.append(tag + ": the claw must never get slower")
    state["cg_gw"] = gw
    state["cg_speed"] = cs
