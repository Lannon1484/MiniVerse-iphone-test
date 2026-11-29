extends "res://scripts/games/mini_base.gd"
# Phase 53: Orbit Shot. Tap to fire a bolt straight out from the ship. Lead the targets circling on their rings.
const Rules = preload("res://scripts/games/orbit_shot_rules.gd")

var ship_spin := 1.0
var bolt_speed := 400.0
var shots_left := 10
var round_s := 40.0
var targets: Array = []
var bolts: Array = []
var clock := 0.0
var cooldown := 0.0
var acc := 0.0
var flashes: Array = []

func start_game() -> void:
    game_id = "orbit"
    _load_level()
    ship_spin = float(params.get("ship_spin", 1.0))
    bolt_speed = float(params.get("bolt_speed", 400.0))
    shots_left = int(params.get("shots", 10))
    round_s = float(params.get("round_s", 40.0))
    targets = []
    var given = params.get("targets", [])
    if typeof(given) == TYPE_ARRAY:
        for t in given:
            var d: Dictionary = t
            targets.append({"r": float(d["r"]), "a": float(d["a"]), "w": float(d["w"]), "h": float(d["h"]), "v": int(d["v"]), "alive": true})
    if targets.is_empty():
        # No level data: three slow targets.
        ship_spin = 1.0
        bolt_speed = 400.0
        shots_left = 8
        round_s = 40.0
        for i in range(3):
            targets.append({"r": 110.0 + 25.0 * float(i), "a": float(i) * 2.0, "w": -0.4, "h": 18.0, "v": 10, "alive": true})
        goal = 20
    time_left = round_s
    _build_frame("ORBIT SHOT", "", 540.0)
    field.draw_cb = _draw_field
    field.input_cb = _on_input
    if is_instance_valid(hint_label):
        hint_label.text = "Level %d: tap to fire straight out from the ship. Score %d points before the shots or the time run out." % [difficulty_level, goal]
    running = true

func targets_alive() -> int:
    var n := 0
    for t in targets:
        if bool(t["alive"]):
            n += 1
    return n

func _process(delta: float) -> void:
    if running:
        acc += minf(delta, 0.1)
        while acc >= Rules.DT and running:
            acc -= Rules.DT
            step_fixed()
    _redraw()

func _on_input(event: InputEvent) -> void:
    var p: Vector2 = _tap_position(event)
    if p.x < 0.0:
        return
    fire()

# Fires one bolt from the ship's current position. Returns false when out of shots or still cooling down.
func fire() -> bool:
    if not running or shots_left <= 0 or cooldown > 0.0:
        return false
    shots_left -= 1
    cooldown = Rules.COOLDOWN
    bolts.append({"a": Rules.ship_angle(ship_spin, clock), "r": Rules.SHIP_R})
    gameplay_sound.emit("connect")
    return true

# One fixed step (1/120 s): moves the clock, the bolts and the cooldown, and scores hits.
func step_fixed() -> void:
    if not running:
        return
    clock += Rules.DT
    time_left = maxf(0.0, round_s - clock)
    cooldown = maxf(0.0, cooldown - Rules.DT)
    for i in range(bolts.size() - 1, -1, -1):
        var b: Dictionary = bolts[i]
        var before: float = float(b["r"])
        var after: float = before + bolt_speed * Rules.DT
        b["r"] = after
        var hit := false
        for t in targets:
            if not bool(t["alive"]):
                continue
            var tr: float = float(t["r"])
            if before < tr and after >= tr:
                var d: float = Rules.wrap_angle(Rules.target_angle(t, clock) - float(b["a"]))
                if absf(d) * tr <= float(t["h"]):
                    t["alive"] = false
                    score += int(t["v"])
                    flashes.append({"a": float(t["a"]) + float(t["w"]) * clock, "r": tr, "life": 0.4})
                    gameplay_sound.emit("collect")
                    hit = true
                    break
        if hit or after > 230.0:
            bolts.remove_at(i)
    for i in range(flashes.size() - 1, -1, -1):
        flashes[i]["life"] = float(flashes[i]["life"]) - Rules.DT
        if float(flashes[i]["life"]) <= 0.0:
            flashes.remove_at(i)
    if targets_alive() == 0 or clock >= round_s or (shots_left <= 0 and bolts.is_empty()):
        _finish()

func _finish() -> void:
    if not running:
        return
    running = false
    finished.emit("orbit", score, {"completed": score >= goal, "goal": goal, "shots_left": shots_left})

func _draw_field(f: Control) -> void:
    var s: Vector2 = f.size
    var k: float = minf(s.x / Rules.W, (s.y - 34.0) / Rules.H)
    var o := Vector2((s.x - Rules.W * k) * 0.5, 4.0)
    var c: Vector2 = o + Vector2(Rules.CX, Rules.CY) * k
    var radii: Array = []
    for t in targets:
        if not radii.has(float(t["r"])):
            radii.append(float(t["r"]))
    for r in radii:
        f.draw_arc(c, float(r) * k, 0.0, TAU, 72, Color(1, 1, 1, 0.08), 2.0)
    f.draw_arc(c, Rules.SHIP_R * k, 0.0, TAU, 48, Color(0.5, 0.8, 1.0, 0.25), 2.0)
    f.draw_circle(c, 34.0 * k, Color("#6d4fd1"))
    f.draw_circle(c + Vector2(-8, -8) * k, 14.0 * k, Color("#9b80ff"))
    for t in targets:
        if not bool(t["alive"]):
            continue
        var a: float = Rules.target_angle(t, clock)
        var p: Vector2 = c + Vector2.from_angle(a) * float(t["r"]) * k
        var gold: bool = int(t["v"]) > 10
        f.draw_circle(p, float(t["h"]) * k, Color("#ffd166") if gold else Color("#ff6b8a"))
        f.draw_circle(p, float(t["h"]) * k * 0.5, Color("#fff3c4") if gold else Color("#ffc2cf"))
    for b in bolts:
        var d := Vector2.from_angle(float(b["a"]))
        f.draw_line(c + d * (float(b["r"]) - 12.0) * k, c + d * float(b["r"]) * k, Color("#7df9ff"), 4.0)
    for fl in flashes:
        var fp: Vector2 = c + Vector2.from_angle(float(fl["a"])) * float(fl["r"]) * k
        f.draw_arc(fp, (1.0 - float(fl["life"]) / 0.4) * 30.0 * k + 8.0, 0.0, TAU, 20, Color(1, 1, 0.6, float(fl["life"]) / 0.4), 3.0)
    var sa: float = Rules.ship_angle(ship_spin, clock)
    var sp: Vector2 = c + Vector2.from_angle(sa) * Rules.SHIP_R * k
    var fwd := Vector2.from_angle(sa)
    var side := Vector2(-fwd.y, fwd.x)
    f.draw_colored_polygon(PackedVector2Array([sp + fwd * 14.0 * k, sp - fwd * 8.0 * k + side * 9.0 * k, sp - fwd * 8.0 * k - side * 9.0 * k]), Color("#ffffff"))
    _status(Vector2(s.x * 0.5, s.y - 8.0), "SHOTS %d     TIME %d s" % [shots_left, int(ceil(time_left))], 20, Color("#e8ecff"), 420.0)
