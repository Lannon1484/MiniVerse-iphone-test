extends "res://scripts/games/mini_base.gd"
# Phase 51: Meteor Mender. Meteors fall toward the ground. Tap each one to mend it; big ones take two taps.
const Rules = preload("res://scripts/games/meteor_mender_rules.gd")
const FALLBACK_AREA := Vector2(520.0, 560.0)
const GROUND := 36.0

var round_seconds := 30.0
var spawn_gap := 1.5
var fall_speed := 110.0
var meteor_size := 100.0
var lives := 5
var big_chance := 0.0
var meteors: Array = []
var effects: Array = []
var spawn_timer := 0.6
var mended := 0
var lost := 0
var clock := 0.0
var rng := RandomNumberGenerator.new()

func start_game() -> void:
    game_id = "mender"
    _load_level()
    rng.randomize()
    round_seconds = float(params.get("round_seconds", round_seconds))
    spawn_gap = float(params.get("spawn_gap", spawn_gap))
    fall_speed = float(params.get("fall_speed", fall_speed))
    meteor_size = float(params.get("meteor_size", meteor_size))
    lives = int(params.get("shields", lives))
    big_chance = float(params.get("big_chance", big_chance))
    time_left = round_seconds
    var text: String = "Level %d: tap each meteor to mend it before it hits the ground. Every miss costs a shield." % difficulty_level
    if big_chance > 0.0:
        text += " Big meteors take two taps."
    _build_frame("METEOR MENDER", text, 560.0)
    field.draw_cb = _draw_field
    field.input_cb = _on_input
    running = true

func _process(delta: float) -> void:
    clock += delta
    _age(delta)
    if running:
        step(delta)
    _redraw()

func _area() -> Vector2:
    var s: Vector2 = field.size if is_instance_valid(field) else Vector2.ZERO
    return FALLBACK_AREA if (s.x < 200.0 or s.y < 200.0) else s

func step(delta: float) -> void:
    if not running:
        return
    time_left -= delta
    spawn_timer -= delta
    if spawn_timer <= 0.0 and time_left > 1.0:
        spawn_meteor()
        spawn_timer = spawn_gap
    var area: Vector2 = _area()
    var i: int = meteors.size() - 1
    while i >= 0:
        var m: Dictionary = meteors[i]
        m["pos"] = (m["pos"] as Vector2) + Vector2(float(m["drift"]), fall_speed) * delta
        if (m["pos"] as Vector2).y >= area.y - GROUND:
            meteors.remove_at(i)
            lost += 1
            lives -= 1
            gameplay_sound.emit("oops")
            _effect(Vector2((m["pos"] as Vector2).x, area.y - GROUND - 10.0), "CRASH", Color("#ff8eb8"))
        i -= 1
    if lives <= 0 or time_left <= 0.0:
        _finish()

func spawn_meteor() -> void:
    var area: Vector2 = _area()
    var big: bool = rng.randf() < big_chance
    var size_now: float = meteor_size * (Rules.BIG_SCALE if big else 1.0)
    meteors.append({"pos": Vector2(rng.randf_range(size_now * 0.6, area.x - size_now * 0.6), -size_now * 0.5), "big": big, "hp": 2 if big else 1,
        "drift": rng.randf_range(-18.0, 18.0), "size": size_now})

func _on_input(event: InputEvent) -> void:
    var p: Vector2 = _tap_position(event)
    if p.x < 0.0:
        return
    tap_at(p)

# Taps a point. Returns "mend" (a meteor was destroyed), "crack" (a big one was hit once) or "" (nothing there).
func tap_at(p: Vector2) -> String:
    if not running:
        return ""
    var best: int = -1
    var best_y: float = -1.0e9
    for i in range(meteors.size()):
        var m: Dictionary = meteors[i]
        if Rules.hit(m["pos"], float(m["size"]) * 0.5 + Rules.TAP_PAD, p) and (m["pos"] as Vector2).y > best_y:
            best = i
            best_y = (m["pos"] as Vector2).y
    if best < 0:
        return ""
    var m2: Dictionary = meteors[best]
    m2["hp"] = int(m2["hp"]) - 1
    if int(m2["hp"]) > 0:
        gameplay_sound.emit("connect")
        return "crack"
    var gained: int = Rules.points(bool(m2["big"]))
    score += gained
    mended += 1
    _effect(m2["pos"], "+%d" % gained, Color("#fef08a"))
    meteors.remove_at(best)
    gameplay_sound.emit("collect")
    return "mend"

func _finish() -> void:
    if not running:
        return
    running = false
    time_left = maxf(time_left, 0.0)
    finished.emit("mender", score, {"completed": score >= goal, "goal": goal, "mended": mended, "lost": lost, "lives": lives})

func _effect(at: Vector2, text: String, color: Color) -> void:
    effects.append({"pos": at, "text": text, "color": color, "age": 0.0})

func _age(delta: float) -> void:
    var i: int = effects.size() - 1
    while i >= 0:
        effects[i]["age"] = float(effects[i]["age"]) + delta
        if float(effects[i]["age"]) > 0.7:
            effects.remove_at(i)
        i -= 1

func _draw_field(f: Control) -> void:
    var s: Vector2 = f.size
    f.draw_rect(Rect2(0.0, s.y - GROUND, s.x, GROUND), Color("#2a1f4a"))
    f.draw_rect(Rect2(0.0, s.y - GROUND, s.x, 4.0), Color("#8a6cff"))
    for m in meteors:
        var pos: Vector2 = m["pos"]
        var r: float = float(m["size"]) * 0.5
        f.draw_line(pos + Vector2(0.0, -r * 0.4), pos + Vector2(-float(m["drift"]) * 2.0, -r * 2.2), Color(1.0, 0.7, 0.3, 0.45), r * 0.6)
        var body: Color = Color("#7a4f3a") if bool(m["big"]) else Color("#a8744f")
        f.draw_circle(pos, r, body)
        f.draw_circle(pos + Vector2(-r * 0.3, -r * 0.25), r * 0.25, body.darkened(0.3))
        f.draw_circle(pos + Vector2(r * 0.3, r * 0.2), r * 0.18, body.darkened(0.3))
        if bool(m["big"]) and int(m["hp"]) == 1:
            f.draw_line(pos + Vector2(-r * 0.6, -r * 0.5), pos + Vector2(r * 0.5, r * 0.6), Color("#ffe58a"), 4.0)
    for e in effects:
        var t: float = float(e["age"]) / 0.7
        var col: Color = e["color"]
        col.a = 1.0 - t * t
        _text((e["pos"] as Vector2) + Vector2(0.0, -30.0 * t - 10.0), str(e["text"]), 24, col, 200.0)
    _status(Vector2(s.x * 0.5, s.y - 10.0), "SHIELDS %d" % maxi(lives, 0), 20, Color("#e8ecff"), 300.0)
