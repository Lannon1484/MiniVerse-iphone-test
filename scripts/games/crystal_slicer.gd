extends "res://scripts/games/mini_base.gd"
# Phase 50: Crystal Slicer. Crystals fly up in arcs. Swipe through them to slice them; never touch a bomb.
const Rules = preload("res://scripts/games/crystal_slicer_rules.gd")
const FALLBACK_AREA := Vector2(520.0, 560.0)
const COLORS := [Color("#ff79b2"), Color("#6ee7ff"), Color("#9bf08a"), Color("#c49bff")]

var round_seconds := 30.0
var spawn_gap := 1.6
var launch_speed := 700.0
var gravity := 800.0
var crystal_size := 104.0
var per_wave := 1
var bomb_chance := 0.0
var gold_chance := 0.0
var bomb_penalty := 0
var crystals: Array = []
var trail: Array = []
var effects: Array = []
var spawn_timer := 0.5
var sliced := 0
var bombs_hit := 0
var missed := 0
var swipe_count := 0
var swiping := false
var last_point := Vector2.ZERO
var clock := 0.0
var rng := RandomNumberGenerator.new()

func start_game() -> void:
    game_id = "slicer"
    _load_level()
    rng.randomize()
    round_seconds = float(params.get("round_seconds", round_seconds))
    spawn_gap = float(params.get("spawn_gap", spawn_gap))
    launch_speed = float(params.get("launch_speed", launch_speed))
    gravity = float(params.get("gravity", gravity))
    crystal_size = float(params.get("crystal_size", crystal_size))
    per_wave = int(params.get("per_wave", per_wave))
    bomb_chance = float(params.get("bomb_chance", bomb_chance))
    gold_chance = float(params.get("gold_chance", gold_chance))
    bomb_penalty = int(params.get("bomb_penalty", bomb_penalty))
    time_left = round_seconds
    var text: String = "Level %d: swipe through the crystals. Gold is worth triple; slicing several in one swipe earns a bonus." % difficulty_level
    if bomb_chance > 0.0:
        text += " Never touch a bomb!"
    _build_frame("CRYSTAL SLICER", text, 560.0)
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
    if spawn_timer <= 0.0 and time_left > Rules.flight_time(launch_speed, gravity) * 0.5:
        spawn_wave()
        spawn_timer = spawn_gap
    var area: Vector2 = _area()
    var i: int = crystals.size() - 1
    while i >= 0:
        var c: Dictionary = crystals[i]
        var v: Vector2 = c["vel"]
        v.y += gravity * delta
        c["vel"] = v
        c["pos"] = (c["pos"] as Vector2) + v * delta
        c["rot"] = float(c["rot"]) + float(c["spin"]) * delta
        if (c["pos"] as Vector2).y > area.y + crystal_size and v.y > 0.0:
            crystals.remove_at(i)
            if str(c["kind"]) != "bomb":
                missed += 1
        i -= 1
    if time_left <= 0.0:
        _finish()

func spawn_wave() -> void:
    var area: Vector2 = _area()
    for i in range(per_wave):
        var x: float = rng.randf_range(crystal_size, area.x - crystal_size)
        var kind: String = "crystal"
        if i > 0 and rng.randf() < bomb_chance:
            kind = "bomb"
        elif rng.randf() < gold_chance:
            kind = "gold"
        var vx: float = (area.x * 0.5 - x) * rng.randf_range(0.25, 0.6)
        crystals.append({"pos": Vector2(x, area.y + crystal_size * 0.5), "vel": Vector2(vx, -launch_speed * rng.randf_range(0.94, 1.06)),
            "kind": kind, "rot": rng.randf() * TAU, "spin": rng.randf_range(-3.0, 3.0), "color": rng.randi() % COLORS.size()})

func _on_input(event: InputEvent) -> void:
    var button := event as InputEventMouseButton
    if button != null and button.button_index == MOUSE_BUTTON_LEFT:
        if button.pressed:
            swiping = true
            last_point = button.position
            swipe_count = 0
            slice_segment(button.position, button.position)
        else:
            end_swipe()
        return
    var motion := event as InputEventMouseMotion
    if motion != null and swiping:
        slice_segment(last_point, motion.position)
        trail.append({"pos": motion.position, "age": 0.0})
        last_point = motion.position

# Slices everything the line from a to b touches. Returns how many crystals (not bombs) were sliced.
func slice_segment(a: Vector2, b: Vector2) -> int:
    if not running:
        return 0
    var count: int = 0
    var i: int = crystals.size() - 1
    while i >= 0:
        var c: Dictionary = crystals[i]
        if Rules.segment_hits(a, b, c["pos"], crystal_size * 0.5 + Rules.SLICE_PAD):
            crystals.remove_at(i)
            var at: Vector2 = c["pos"]
            if str(c["kind"]) == "bomb":
                score = maxi(0, score - bomb_penalty)
                bombs_hit += 1
                swipe_count = 0
                gameplay_sound.emit("oops")
                _effect(at, "-%d" % bomb_penalty, Color("#ff8eb8"))
            else:
                var gained: int = Rules.points(str(c["kind"]))
                score += gained
                sliced += 1
                swipe_count += 1
                count += 1
                gameplay_sound.emit("collect")
                _effect(at, "+%d" % gained, Color("#fef08a") if str(c["kind"]) == "gold" else Color("#e8ecff"))
        i -= 1
    return count

func end_swipe() -> void:
    swiping = false
    var bonus: int = Rules.swipe_bonus(swipe_count)
    if bonus > 0:
        score += bonus
        _effect(last_point, "SWIPE +%d" % bonus, Color("#67e8f9"))
    swipe_count = 0

func _finish() -> void:
    if not running:
        return
    running = false
    time_left = 0.0
    crystals.clear()
    finished.emit("slicer", score, {"completed": score >= goal, "goal": goal, "sliced": sliced, "bombs": bombs_hit, "missed": missed})

func _effect(at: Vector2, text: String, color: Color) -> void:
    effects.append({"pos": _free_spot(at), "text": text, "color": color, "age": 0.0})

# The nearest free place for a score message: upwards first, then downwards near the top edge.
func _free_spot(at: Vector2) -> Vector2:
    for step in range(16):
        for way in [-1.0, 1.0]:
            var spot := at + Vector2(0.0, 32.0 * float(step) * way)
            if spot.y < 50.0 and at.y >= 50.0:
                continue
            var free := true
            for e in effects:
                var gap: Vector2 = ((e["pos"] as Vector2) - spot).abs()
                if gap.x < 110.0 and gap.y < 28.0:
                    free = false
                    break
            if free:
                return spot
    return at

func _age(delta: float) -> void:
    var i: int = effects.size() - 1
    while i >= 0:
        effects[i]["age"] = float(effects[i]["age"]) + delta
        if float(effects[i]["age"]) > 0.7:
            effects.remove_at(i)
        i -= 1
    i = trail.size() - 1
    while i >= 0:
        trail[i]["age"] = float(trail[i]["age"]) + delta
        if float(trail[i]["age"]) > 0.25:
            trail.remove_at(i)
        i -= 1

func _draw_field(f: Control) -> void:
    var size_now: Vector2 = f.size
    f.draw_rect(Rect2(Vector2.ZERO, size_now), Color(0.04, 0.02, 0.14, 0.25))
    var r: float = crystal_size * 0.5
    for c in crystals:
        var pos: Vector2 = c["pos"]
        var rot: float = float(c["rot"])
        if str(c["kind"]) == "bomb":
            f.draw_circle(pos, r * 0.85, Color("#2a2438"))
            f.draw_circle(pos + Vector2(-r * 0.25, -r * 0.25), r * 0.2, Color(1, 1, 1, 0.25))
            f.draw_line(pos + Vector2(0, -r * 0.8), pos + Vector2(r * 0.3, -r * 1.15), Color("#c9962e"), 4.0)
            f.draw_circle(pos + Vector2(r * 0.3, -r * 1.15), 6.0 + 3.0 * sin(clock * 20.0), Color("#ff5b5b"))
            continue
        var base: Color = Color("#ffd24a") if str(c["kind"]) == "gold" else COLORS[int(c["color"])]
        var pts := PackedVector2Array()
        for corner in [Vector2(0, -r), Vector2(r * 0.7, 0), Vector2(0, r), Vector2(-r * 0.7, 0)]:
            pts.append(pos + (corner as Vector2).rotated(rot))
        f.draw_colored_polygon(pts, base)
        var closed := PackedVector2Array(pts)
        closed.append(pts[0])
        f.draw_polyline(closed, base.lightened(0.5), 3.0)
        f.draw_circle(pos, r * 0.18, base.lightened(0.6))
    for k in range(1, trail.size()):
        var a: float = 1.0 - float(trail[k]["age"]) / 0.25
        f.draw_line(trail[k - 1]["pos"], trail[k]["pos"], Color(1, 1, 1, clampf(a, 0.0, 1.0)), 6.0 * clampf(a, 0.2, 1.0))
    for e in effects:
        var t: float = float(e["age"]) / 0.7
        var col: Color = e["color"]
        col.a = 1.0 - t * t
        _text((e["pos"] as Vector2) + Vector2(0.0, -30.0 * t - 10.0), str(e["text"]), 24, col, 200.0)
    var frac: float = clampf(time_left / maxf(round_seconds, 0.1), 0.0, 1.0)
    f.draw_rect(Rect2(10.0, size_now.y - 14.0, size_now.x - 20.0, 6.0), Color(1, 1, 1, 0.12))
    f.draw_rect(Rect2(10.0, size_now.y - 14.0, (size_now.x - 20.0) * frac, 6.0), Color("#6ee7ff"))
