extends "res://scripts/games/mini_base.gd"
# Phase 55: Lane Defender. Raiders march along the lanes towards your base on the left. Tap a free slot to build a turret there (costs energy).
const Rules = preload("res://scripts/games/lane_defender_rules.gd")

var st: Dictionary = {}
var lives := 3
var acc := 0.0
var pops: Array = []

func start_game() -> void:
    game_id = "lane"
    _load_level()
    var p: Dictionary = params
    if not p.has("enemies"):
        # No level data: six slow raiders in two lanes.
        var slow: Array = []
        for i in range(6):
            slow.append({"t": 2.0 + 3.0 * float(i), "lane": i % 2, "speed": 18.0, "hp": 1, "v": 10})
        p = {"lanes": 3, "enemies": slow, "energy": 100.0, "rate": 20.0, "cost": 50.0, "lives": 4}
        goal = 30
    st = Rules.new_state(p)
    lives = int(st["lives"])
    _build_frame("LANE DEFENDER", "", 540.0)
    field.draw_cb = _draw_field
    field.input_cb = _on_input
    if is_instance_valid(hint_label):
        hint_label.text = "Level %d: tap a round slot to build a turret (it costs energy). Turrets shoot along their lane; raiders crush them if they get close. Destroy %d points' worth." % [difficulty_level, goal]
    running = true

func _process(delta: float) -> void:
    if running:
        acc += minf(delta, 0.1)
        while acc >= Rules.DT and running:
            acc -= Rules.DT
            step_fixed()
    for i in range(pops.size() - 1, -1, -1):
        pops[i]["life"] = float(pops[i]["life"]) - delta
        if float(pops[i]["life"]) <= 0.0:
            pops.remove_at(i)
    _redraw()

func _view() -> Dictionary:
    var s: Vector2 = field.size if is_instance_valid(field) else Vector2.ZERO
    if s.x < 60.0 or s.y < 60.0:
        s = Vector2(520.0, 540.0)
    var h: float = _board_height()
    var k: float = minf(s.x / Rules.W, (s.y - 38.0) / h)
    return {"k": k, "o": Vector2((s.x - Rules.W * k) * 0.5, 4.0 + maxf(0.0, s.y - 38.0 - h * k) * 0.5)}

# Only the lanes in use, so there is no empty space below them.
func _board_height() -> float:
    return Rules.LANE_TOP + Rules.LANE_H * float(st["lanes"]) + 12.0

func _on_input(event: InputEvent) -> void:
    var pos: Vector2 = _tap_position(event)
    if pos.x < 0.0:
        return
    var v: Dictionary = _view()
    tap_at((pos - Vector2(v["o"])) / float(v["k"]))

# A tap in course units: builds a turret on the lane and slot nearest the tap. Returns true when one was built.
func tap_at(p: Vector2) -> bool:
    if not running:
        return false
    var lane: int = int(floor((p.y - Rules.LANE_TOP) / Rules.LANE_H))
    if lane < 0 or lane >= int(st["lanes"]):
        return false
    var slot := -1
    var best := 30.0
    for i in range(Rules.SLOTS.size()):
        var d: float = absf(p.x - float(Rules.SLOTS[i]))
        if d < best:
            best = d
            slot = i
    if slot < 0:
        return false
    var ok: bool = Rules.place(st, lane, slot)
    if ok:
        gameplay_sound.emit("connect")
        pops.append({"x": float(Rules.SLOTS[slot]), "y": Rules.lane_y(lane), "life": 0.3})
    else:
        gameplay_sound.emit("oops")
    return ok

func step_fixed() -> void:
    if not running:
        return
    var lives_before: int = int(st["lives"])
    var score_before: int = int(st["score"])
    var turrets_before: int = (st["turrets"] as Array).size()
    Rules.step(st)
    lives = int(st["lives"])
    score = int(st["score"])
    if lives < lives_before:
        gameplay_sound.emit("oops")
    elif score > score_before:
        gameplay_sound.emit("collect")
    elif (st["turrets"] as Array).size() < turrets_before:
        gameplay_sound.emit("oops")
    if str(st["done"]) != "":
        _finish()

func _finish() -> void:
    if not running:
        return
    running = false
    finished.emit("lane", score, {"completed": score >= goal, "goal": goal, "lives_left": lives, "cleared": str(st["done"]) == "cleared"})

func _draw_field(f: Control) -> void:
    var v: Dictionary = _view()
    var k: float = float(v["k"])
    var o: Vector2 = v["o"]
    f.draw_rect(Rect2(o, Vector2(Rules.W, _board_height()) * k), Color("#24344f"))
    var lanes: int = int(st["lanes"])
    for l in range(lanes):
        var top: float = Rules.LANE_TOP + Rules.LANE_H * float(l)
        f.draw_rect(Rect2(o + Vector2(0, top + 2.0) * k, Vector2(Rules.W, Rules.LANE_H - 4.0) * k), Color("#33476b") if l % 2 == 0 else Color("#2e405f"))
        for sx in Rules.SLOTS:
            f.draw_circle(o + Vector2(float(sx), Rules.lane_y(l)) * k, 15.0 * k, Color(1, 1, 1, 0.12))
    f.draw_rect(Rect2(o + Vector2(0, Rules.LANE_TOP) * k, Vector2(Rules.BASE_X, Rules.LANE_H * float(lanes)) * k), Color("#6ee7ff"))
    for t in st["turrets"]:
        var c: Vector2 = o + Vector2(float(Rules.SLOTS[int(t["slot"])]), Rules.lane_y(int(t["lane"]))) * k
        f.draw_circle(c, 14.0 * k, Color("#9b80ff"))
        f.draw_circle(c, 8.0 * k, Color("#e5dcff"))
        f.draw_rect(Rect2(c + Vector2(4.0, -3.0) * k, Vector2(14.0, 6.0) * k), Color("#e5dcff"))
    var clock: float = float(st["clock"])
    for e in st["enemies"]:
        if not bool(e["alive"]) or clock < float(e["t"]) or float(e["x"]) > Rules.W + 10.0:
            continue
        var ec: Vector2 = o + Vector2(float(e["x"]), Rules.lane_y(int(e["lane"]))) * k
        var hp: int = int(e["hp"])
        var body := Color("#ff6b8a") if int(e["v"]) <= 10 else (Color("#ffb54d") if int(e["v"]) <= 20 else Color("#c06bff"))
        f.draw_circle(ec, 13.0 * k, body)
        f.draw_circle(ec + Vector2(-4.0, -2.0) * k, 2.6 * k + 0.3, Color("#fff4cf"))
        f.draw_circle(ec + Vector2(4.0, -2.0) * k, 2.6 * k + 0.3, Color("#fff4cf"))
        for h in range(hp):
            f.draw_rect(Rect2(ec + Vector2(-12.0 + float(h) * 6.0, 16.0) * k, Vector2(5.0, 3.0) * k), Color("#ffe9a8"))
    for pp in pops:
        var life: float = float(pp["life"]) / 0.3
        f.draw_arc(o + Vector2(float(pp["x"]), float(pp["y"])) * k, (1.0 - life) * 20.0 * k + 8.0, 0.0, TAU, 16, Color(1, 1, 0.7, life), 3.0)
    var cost: float = float(st["cost"])
    var energy: float = float(st["energy"])
    var bar_w: float = 200.0
    f.draw_rect(Rect2(o + Vector2(20, 22) * k, Vector2(bar_w, 14.0) * k), Color(0, 0, 0, 0.4))
    f.draw_rect(Rect2(o + Vector2(20, 22) * k, Vector2(bar_w * minf(1.0, energy / Rules.ENERGY_MAX), 14.0) * k), Color("#7ee08a") if energy >= cost else Color("#ffb54d"))
    f.draw_line(o + Vector2(20.0 + bar_w * cost / Rules.ENERGY_MAX, 18) * k, o + Vector2(20.0 + bar_w * cost / Rules.ENERGY_MAX, 40) * k, Color("#ffffff"), 2.0)
    _status(Vector2(f.size.x * 0.5, f.size.y - 8.0), "BASE %d     ENERGY %d" % [lives, int(energy)], 20, Color("#e8ecff"), 420.0)
