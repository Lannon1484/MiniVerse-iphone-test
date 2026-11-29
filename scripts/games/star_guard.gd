extends "res://scripts/games/mini_base.gd"
# Phase 54: Star Guard. Raiders fall towards your base. Tap a raider to zap it (tough ones take more taps). Leave the friendly pods alone.
const Rules = preload("res://scripts/games/star_guard_rules.gd")

var st: Dictionary = {}
var lives := 3
var acc := 0.0
var zaps: Array = []
var last_tap := ""

func start_game() -> void:
    game_id = "guard"
    _load_level()
    var p: Dictionary = params
    if not p.has("enemies"):
        # No level data: six slow raiders.
        var slow: Array = []
        for i in range(6):
            slow.append({"t": 1.0 + 1.6 * float(i), "x": 60.0 + 48.0 * float(i), "speed": 45.0, "hp": 1, "v": 10, "f": 0})
        p = {"enemies": slow, "lives": 4, "cool": 0.28}
        goal = 30
    st = Rules.new_state(p)
    lives = int(st["lives"])
    _build_frame("STAR GUARD", "", 540.0)
    field.draw_cb = _draw_field
    field.input_cb = _on_input
    if is_instance_valid(hint_label):
        hint_label.text = "Level %d: tap the raiders to zap them before they reach your base. Zap %d points' worth. Do not tap the green pods." % [difficulty_level, goal]
    running = true

func raiders_left() -> int:
    var n := 0
    for e in st["enemies"]:
        if bool(e["alive"]) and int(e["f"]) == 0:
            n += 1
    return n

func _process(delta: float) -> void:
    if running:
        acc += minf(delta, 0.1)
        while acc >= Rules.DT and running:
            acc -= Rules.DT
            step_fixed()
    for i in range(zaps.size() - 1, -1, -1):
        zaps[i]["life"] = float(zaps[i]["life"]) - delta
        if float(zaps[i]["life"]) <= 0.0:
            zaps.remove_at(i)
    _redraw()

func _view() -> Dictionary:
    var s: Vector2 = field.size if is_instance_valid(field) else Vector2.ZERO
    if s.x < 60.0 or s.y < 60.0:
        s = Vector2(520.0, 540.0)
    var k: float = minf(s.x / Rules.W, (s.y - 34.0) / Rules.H)
    return {"k": k, "o": Vector2((s.x - Rules.W * k) * 0.5, 4.0)}

func _on_input(event: InputEvent) -> void:
    var pos: Vector2 = _tap_position(event)
    if pos.x < 0.0:
        return
    var v: Dictionary = _view()
    tap_at((pos - Vector2(v["o"])) / float(v["k"]))

# A tap in course units. Returns "", "miss", "hit", "kill" or "friend".
func tap_at(p: Vector2) -> String:
    if not running:
        return ""
    var result: String = Rules.tap(st, p.x, p.y)
    last_tap = result
    if result != "":
        zaps.append({"x": p.x, "y": p.y, "life": 0.25, "kind": result})
    score = int(st["score"])
    match result:
        "kill":
            gameplay_sound.emit("collect")
        "hit":
            gameplay_sound.emit("connect")
        "friend", "miss":
            gameplay_sound.emit("oops")
    return result

func step_fixed() -> void:
    if not running:
        return
    var lives_before: int = int(st["lives"])
    Rules.step(st)
    lives = int(st["lives"])
    score = int(st["score"])
    if lives < lives_before:
        gameplay_sound.emit("oops")
    if str(st["done"]) != "":
        _finish()

func _finish() -> void:
    if not running:
        return
    running = false
    finished.emit("guard", score, {"completed": score >= goal, "goal": goal, "lives_left": lives, "cleared": str(st["done"]) == "cleared"})

func _draw_field(f: Control) -> void:
    var v: Dictionary = _view()
    var k: float = float(v["k"])
    var o: Vector2 = v["o"]
    f.draw_rect(Rect2(o, Vector2(Rules.W, Rules.H) * k), Color("#0f1636"))
    for i in range(14):
        var sx: float = fposmod(float(i) * 97.0 + 23.0, Rules.W)
        var sy: float = fposmod(float(i) * 61.0 + 11.0, Rules.BASE_Y)
        f.draw_circle(o + Vector2(sx, sy) * k, 1.4 * k + 0.4, Color(1, 1, 1, 0.5))
    f.draw_rect(Rect2(o + Vector2(0, Rules.BASE_Y) * k, Vector2(Rules.W, Rules.H - Rules.BASE_Y) * k), Color("#2b5f8f"))
    f.draw_line(o + Vector2(0, Rules.BASE_Y) * k, o + Vector2(Rules.W, Rules.BASE_Y) * k, Color("#6ee7ff"), 3.0)
    var clock: float = float(st["clock"])
    for e in st["enemies"]:
        if not bool(e["alive"]) or clock < float(e["t"]):
            continue
        var c: Vector2 = o + Vector2(float(e["x"]), float(e["y"])) * k
        var r: float = 16.0 * k
        if int(e["f"]) == 1:
            f.draw_circle(c, r, Color("#7ee08a"))
            f.draw_circle(c, r * 0.55, Color("#e9ffe9"))
            f.draw_line(c + Vector2(-r * 0.3, 0), c + Vector2(r * 0.3, 0), Color("#2f8f4a"), 3.0)
            f.draw_line(c + Vector2(0, -r * 0.3), c + Vector2(0, r * 0.3), Color("#2f8f4a"), 3.0)
        else:
            var hp: int = int(e["hp"])
            var body := Color("#ff6b8a") if hp == 1 else (Color("#ffb54d") if hp == 2 else Color("#9b80ff"))
            f.draw_colored_polygon(PackedVector2Array([c + Vector2(0, r), c + Vector2(-r, -r * 0.7), c + Vector2(0, -r * 0.3), c + Vector2(r, -r * 0.7)]), body)
            f.draw_circle(c + Vector2(0, -r * 0.1), r * 0.28, Color("#fff4cf"))
            for h in range(hp):
                f.draw_circle(c + Vector2((float(h) - float(hp - 1) * 0.5) * 7.0 * k, r + 7.0 * k), 2.6 * k + 0.4, Color("#ffe9a8"))
    for z in zaps:
        var life: float = float(z["life"]) / 0.25
        var col := Color(1, 1, 0.7, life)
        if str(z["kind"]) == "miss":
            col = Color(0.7, 0.8, 1.0, life * 0.6)
        elif str(z["kind"]) == "friend":
            col = Color(1, 0.4, 0.4, life)
        f.draw_arc(o + Vector2(float(z["x"]), float(z["y"])) * k, (1.0 - life) * 26.0 * k + 6.0, 0.0, TAU, 18, col, 3.0)
    var armed: bool = float(st["cooldown"]) <= 0.0
    _status(Vector2(f.size.x * 0.5, f.size.y - 8.0), "BASE %d     %s" % [lives, "READY" if armed else "..."], 20, Color("#e8ecff"), 420.0)
