extends "res://scripts/games/mini_base.gd"
# Phase 54: Bounce Bricks. Slide the paddle to keep the ball in play and break the wall of bricks.
const Rules = preload("res://scripts/games/bounce_bricks_rules.gd")
const ROW_COLORS := ["#ff6b8a", "#ffb54d", "#ffe066", "#7ee08a", "#6ee7ff", "#9b80ff", "#ff9ad5", "#8ad0ff", "#f4a261", "#cdb4db"]

var st: Dictionary = {}
var lives := 3
var round_s := 60.0
var acc := 0.0
var sparks: Array = []

func start_game() -> void:
    game_id = "bricks"
    _load_level()
    var p: Dictionary = params
    if not p.has("bricks"):
        # No level data: two easy rows.
        var plain: Array = []
        for r in range(2):
            for c in range(8):
                plain.append([c, r, 1, 10])
        p = {"cols": 8, "bricks": plain, "pw": 36.0, "speed": 280.0, "lives": 3, "round_s": 60.0}
        goal = 60
    st = Rules.new_state(p)
    lives = int(st["lives"])
    round_s = float(st["round_s"])
    time_left = round_s
    _build_frame("BOUNCE BRICKS", "", 540.0)
    field.draw_cb = _draw_field
    field.input_cb = _on_input
    if is_instance_valid(hint_label):
        hint_label.text = "Level %d: slide the paddle under the ball. Break bricks worth %d points before the time or your balls run out." % [difficulty_level, goal]
    running = true

func bricks_left() -> int:
    return (st["bricks"] as Array).size()

func _process(delta: float) -> void:
    if running:
        acc += minf(delta, 0.1)
        while acc >= Rules.DT and running:
            acc -= Rules.DT
            step_fixed()
    for i in range(sparks.size() - 1, -1, -1):
        sparks[i]["life"] = float(sparks[i]["life"]) - delta
        if float(sparks[i]["life"]) <= 0.0:
            sparks.remove_at(i)
    _redraw()

func _view() -> Dictionary:
    var s: Vector2 = field.size if is_instance_valid(field) else Vector2.ZERO
    if s.x < 60.0 or s.y < 60.0:
        s = Vector2(520.0, 540.0)
    var k: float = minf(s.x / Rules.W, (s.y - 34.0) / Rules.H)
    return {"k": k, "o": Vector2((s.x - Rules.W * k) * 0.5, 4.0)}

func _on_input(event: InputEvent) -> void:
    var v: Dictionary = _view()
    var k: float = float(v["k"])
    var o: Vector2 = v["o"]
    var click := event as InputEventMouseButton
    var motion := event as InputEventMouseMotion
    if click != null and click.button_index == MOUSE_BUTTON_LEFT and click.pressed:
        set_target((click.position.x - o.x) / k)
    elif motion != null:
        set_target((motion.position.x - o.x) / k)

# Where the paddle is heading, in course units.
func set_target(x: float) -> void:
    st["target"] = clampf(x, 0.0, Rules.W)

func step_fixed() -> void:
    if not running:
        return
    var before: int = int(st["score"])
    var hits_before: int = int(st["hits"])
    var lives_before: int = int(st["lives"])
    Rules.step(st)
    score = int(st["score"])
    lives = int(st["lives"])
    time_left = maxf(0.0, round_s - float(st["clock"]))
    if score > before:
        gameplay_sound.emit("collect")
        sparks.append({"x": float(st["x"]), "y": float(st["y"]), "life": 0.35})
    elif int(st["hits"]) > hits_before:
        gameplay_sound.emit("connect")
    if lives < lives_before:
        gameplay_sound.emit("oops")
    if str(st["done"]) != "":
        _finish()

func _finish() -> void:
    if not running:
        return
    running = false
    finished.emit("bricks", score, {"completed": score >= goal, "goal": goal, "lives_left": lives, "cleared": str(st["done"]) == "cleared"})

func _draw_field(f: Control) -> void:
    var v: Dictionary = _view()
    var k: float = float(v["k"])
    var o: Vector2 = v["o"]
    f.draw_rect(Rect2(o, Vector2(Rules.W, Rules.H) * k), Color("#1b2552"))
    f.draw_rect(Rect2(o, Vector2(Rules.W, Rules.H) * k), Color("#3a4a8f"), false, 3.0)
    var cols: int = int(st["cols"])
    for b in st["bricks"]:
        var r := Rect2(o + Vector2(Rules.brick_x(cols, int(b[0])), Rules.brick_y(int(b[1]))) * k, Vector2(Rules.BW - 2.0, Rules.BH - 2.0) * k)
        var hp: int = int(b[2])
        var col := Color(str(ROW_COLORS[int(b[1]) % ROW_COLORS.size()]))
        if hp >= 3:
            col = Color("#ffd166")
        elif hp == 2:
            col = Color("#c9d2f5")
        f.draw_rect(r, col)
        f.draw_rect(Rect2(r.position, Vector2(r.size.x, 4.0 * k)), Color(1, 1, 1, 0.35))
        f.draw_rect(r, Color(0, 0, 0, 0.35), false, 1.5)
    var pw: float = float(st["pw"])
    var pr := Rect2(o + Vector2(float(st["px"]) - pw, Rules.PADDLE_Y) * k, Vector2(pw * 2.0, Rules.PADDLE_H) * k)
    f.draw_rect(pr, Color("#6ee7ff"))
    f.draw_rect(Rect2(pr.position, Vector2(pr.size.x, 3.0 * k)), Color(1, 1, 1, 0.5))
    var bp: Vector2 = o + Vector2(float(st["x"]), float(st["y"])) * k
    f.draw_circle(bp, Rules.BALL_R * k + 3.0, Color(1, 1, 1, 0.2))
    f.draw_circle(bp, Rules.BALL_R * k, Color("#ffffff"))
    for sp in sparks:
        f.draw_arc(o + Vector2(float(sp["x"]), float(sp["y"])) * k, (1.0 - float(sp["life"]) / 0.35) * 22.0 * k + 5.0, 0.0, TAU, 16, Color(1, 1, 0.7, float(sp["life"]) / 0.35), 2.5)
    _status(Vector2(f.size.x * 0.5, f.size.y - 8.0), "BALLS %d     TIME %d s" % [lives, int(ceil(time_left))], 20, Color("#e8ecff"), 420.0)
