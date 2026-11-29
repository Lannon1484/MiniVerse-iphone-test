extends "res://scripts/games/mini_base.gd"
# Phase 56: Claw Grab. The claw slides along the rail. Tap (or press DROP) to drop it where it is; it grabs the nearest prize under it.
const Rules = preload("res://scripts/games/claw_grab_rules.gd")
const W := 360.0
const H := 440.0
const RAIL_Y := 34.0
const FLOOR_Y := 352.0
const VALUE_W := 27.0         # size of a value label, in the same units as W and H
const VALUE_H := 15.0
const VALUE_ROWS := 5

var st: Dictionary = {}
var drops_left := 6
var acc := 0.0
var drop_button: Button
var flashes: Array = []
var value_rows: Dictionary = {}

func start_game() -> void:
    game_id = "claw"
    _load_level()
    var p: Dictionary = params
    if not p.has("prizes"):
        # No level data: four still prizes and a slow claw.
        var still: Array = []
        for i in range(4):
            still.append({"x": 70.0 + 70.0 * float(i), "speed": 0.0, "v": 10})
        p = {"prizes": still, "claw_speed": 70.0, "gw": 26.0, "drops": 5}
        goal = 20
    st = Rules.new_state(p)
    drops_left = int(st["drops_left"])
    _build_frame("CLAW GRAB", "", 440.0)
    field.draw_cb = _draw_field
    field.input_cb = _on_input
    drop_button = Button.new()
    drop_button.text = "DROP!"
    drop_button.custom_minimum_size = Vector2(0, 56)
    drop_button.pressed.connect(tap_drop)
    root_box.add_child(drop_button)
    if is_instance_valid(hint_label):
        hint_label.text = "Level %d: tap (or press DROP) to drop the claw where it is. It grabs the nearest prize under it. Win prizes worth %d with %d drops." % [difficulty_level, goal, drops_left]
    running = true

func _process(delta: float) -> void:
    if running:
        acc += minf(delta, 0.1)
        while acc >= Rules.DT and running:
            acc -= Rules.DT
            step_fixed()
    for i in range(flashes.size() - 1, -1, -1):
        flashes[i]["life"] = float(flashes[i]["life"]) - delta
        if float(flashes[i]["life"]) <= 0.0:
            flashes.remove_at(i)
    _redraw()

func _view() -> Dictionary:
    var s: Vector2 = field.size if is_instance_valid(field) else Vector2.ZERO
    if s.x < 60.0 or s.y < 60.0:
        s = Vector2(520.0, 440.0)
    var k: float = minf(s.x / W, (s.y - 30.0) / H)
    return {"k": k, "o": Vector2((s.x - W * k) * 0.5, 4.0)}

func _on_input(event: InputEvent) -> void:
    if _tap_position(event).x >= 0.0:
        tap_drop()

# Drops the claw. Returns false when it is busy or there are no drops left.
func tap_drop() -> bool:
    if not running:
        return false
    var ok: bool = Rules.drop(st)
    if ok:
        drops_left = int(st["drops_left"])
        gameplay_sound.emit("connect")
    return ok

func step_fixed() -> void:
    if not running:
        return
    var score_before: int = int(st["score"])
    var last_before: String = str(st["last"])
    Rules.step(st)
    score = int(st["score"])
    if str(st["last"]) != last_before:
        if score > score_before:
            gameplay_sound.emit("collect")
            flashes.append({"x": float(st["drop_x"]), "life": 0.4})
        else:
            gameplay_sound.emit("oops")
    if str(st["done"]) != "":
        _finish()

func _finish() -> void:
    if not running:
        return
    running = false
    finished.emit("claw", score, {"completed": score >= goal, "goal": goal, "drops_left": drops_left})

func _claw_pos() -> Vector2:
    var dk: int = int(st["drop_k"])
    if dk < 0:
        return Vector2(Rules.claw_x(float(st["cspeed"]), float(st["clock"])), RAIL_Y)
    var since: int = int(st["k"]) - dk
    var depth := 1.0
    if since < Rules.RES:
        depth = float(since) / float(Rules.RES)
    elif since < Rules.RES + Rules.RES:
        depth = 1.0 - float(since - Rules.RES) / float(Rules.RES)
    else:
        depth = 0.0
    return Vector2(float(st["drop_x"]), RAIL_Y + (FLOOR_Y - 40.0 - RAIL_Y) * depth)

# Values sit in rows below the prizes, so they can be read when prizes overlap. A value stays in its row until that
# row is taken, and may move sideways to find room when a crowd fills every row.
# Returns {"x": prize x, "at": label centre, "value": v}.
func _value_spots() -> Array:
    var spots: Array = []
    var prizes: Array = st["prizes"]
    for i in range(prizes.size()):
        if not bool(prizes[i]["alive"]):
            continue
        var x: float = Rules.prize_x(prizes[i], float(st["clock"]))
        var at: Vector2 = _free_value_spot(spots, x, int(value_rows.get(i, i % VALUE_ROWS)))
        value_rows[i] = roundi((at.y - FLOOR_Y - 10.0) / VALUE_H)
        spots.append({"x": x, "at": at, "value": int(prizes[i]["v"])})
    return spots

func _free_value_spot(spots: Array, x: float, first_row: int) -> Vector2:
    var home: float = clampf(x, VALUE_W * 0.5 + 2.0, W - VALUE_W * 0.5 - 2.0)
    for shift in [0.0, 14.0, -14.0, 28.0, -28.0, 42.0, -42.0]:
        for step in range(VALUE_ROWS):
            var at := Vector2(home + shift, FLOOR_Y + 10.0 + VALUE_H * float((first_row + step) % VALUE_ROWS))
            if at.x < VALUE_W * 0.5 or at.x > W - VALUE_W * 0.5:
                continue
            var free := true
            for other in spots:
                var gap: Vector2 = ((other["at"] as Vector2) - at).abs()
                if gap.x < VALUE_W and gap.y < VALUE_H - 0.01:
                    free = false
                    break
            if free:
                return at
    return Vector2(home, FLOOR_Y + 10.0)

func _prize_color(value: int) -> Color:
    return Color("#ff6b8a") if value <= 10 else (Color("#ffb54d") if value <= 20 else (Color("#7ee08a") if value <= 30 else Color("#9b80ff")))

func _draw_field(f: Control) -> void:
    var v: Dictionary = _view()
    var k: float = float(v["k"])
    var o: Vector2 = v["o"]
    f.draw_rect(Rect2(o, Vector2(W, H) * k), Color("#2a1a4a"))
    f.draw_rect(Rect2(o, Vector2(W, H) * k), Color("#ff9ad5"), false, 4.0)
    f.draw_rect(Rect2(o + Vector2(0, RAIL_Y - 8.0) * k, Vector2(W, 8.0) * k), Color("#c9b8ff"))
    f.draw_rect(Rect2(o + Vector2(0, FLOOR_Y) * k, Vector2(W, H - FLOOR_Y) * k), Color("#5a3a7a"))
    var clock: float = float(st["clock"])
    for pz in st["prizes"]:
        if not bool(pz["alive"]):
            continue
        var c: Vector2 = o + Vector2(Rules.prize_x(pz, clock), FLOOR_Y - 18.0) * k
        f.draw_circle(c, 18.0 * k, _prize_color(int(pz["v"])))
        f.draw_arc(c, 18.0 * k, 0.0, TAU, 28, Color("#2a1030"), 2.0)
        f.draw_circle(c + Vector2(-5, -5) * k, 5.0 * k, Color(1, 1, 1, 0.5))
    var spots: Array = _value_spots()
    for spot in spots:
        f.draw_line(o + Vector2(float(spot["x"]), FLOOR_Y) * k, o + (spot["at"] as Vector2) * k, Color(1, 1, 1, 0.45), 2.0)
    for spot in spots:
        var label := Rect2(o + ((spot["at"] as Vector2) - Vector2(VALUE_W, VALUE_H) * 0.5) * k, Vector2(VALUE_W, VALUE_H) * k).grow(-1.0)
        f.draw_rect(label, _prize_color(int(spot["value"])))
        _text(label.get_center() + Vector2(0.0, 4.6 * k), str(int(spot["value"])), int(clampf(13.0 * k, 11.0, 22.0)), Color("#2a1030"), VALUE_W * k)
    var cp: Vector2 = _claw_pos()
    var cs: Vector2 = o + cp * k
    var gw: float = float(st["gw"]) * k
    f.draw_line(o + Vector2(cp.x, RAIL_Y - 4.0) * k, cs, Color("#e8ecff"), 3.0)
    var open: float = 1.0 if int(st["drop_k"]) < 0 or int(st["k"]) - int(st["drop_k"]) < Rules.RES else 0.45
    f.draw_line(cs, cs + Vector2(-gw * open, 26.0 * k), Color("#ffd166"), 6.0)
    f.draw_line(cs, cs + Vector2(gw * open, 26.0 * k), Color("#ffd166"), 6.0)
    f.draw_circle(cs, 8.0 * k, Color("#ffd166"))
    if int(st["held"]) > 0 and int(st["drop_k"]) >= 0 and int(st["k"]) - int(st["drop_k"]) >= Rules.RES:
        f.draw_circle(cs + Vector2(0, 30.0 * k), 16.0 * k, Color("#ffe9a8"))
    for fl in flashes:
        var life: float = float(fl["life"]) / 0.4
        f.draw_arc(o + Vector2(float(fl["x"]), FLOOR_Y - 18.0) * k, (1.0 - life) * 30.0 * k + 8.0, 0.0, TAU, 18, Color(1, 1, 0.7, life), 3.0)
    _status(Vector2(f.size.x * 0.5, f.size.y - 8.0), "DROPS %d     SCORE %d / %d" % [drops_left, score, goal], 20, Color("#e8ecff"), 420.0)
