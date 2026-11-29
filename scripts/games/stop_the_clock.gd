extends "res://scripts/games/mini_base.gd"
# Phase 49: Stop the Clock. The hand sweeps round the dial; tap to stop it inside the glowing arc.
# The gold centre of the arc is worth a perfect stop. A stop outside the arc is a strike.
const Rules = preload("res://scripts/games/stop_the_clock_rules.gd")
const COOLDOWN := 0.15

var stops_needed := 6
var stops_done := 0
var strikes_allowed := 3
var strikes_used := 0
var streak := 0
var speed := 110.0
var speed_gain := 0.0
var arc_width := 70.0
var perfect_half := 14.0
var arc_count := 1
var reverse_chance := 0.0
var arc_drift := 0.0
var hand := 0.0
var direction := 1.0
var centres: Array = []
var drift_dirs: Array = []
var flash_text := ""
var flash_color := Color.WHITE
var flash_time := 0.0
var cooldown := 0.0
var rng := RandomNumberGenerator.new()

func start_game() -> void:
    game_id = "clock"
    _load_level()
    rng.randomize()
    stops_needed = int(params.get("stops", stops_needed))
    speed = float(params.get("speed", speed))
    speed_gain = float(params.get("speed_gain", speed_gain))
    arc_width = float(params.get("arc_width", arc_width))
    perfect_half = float(params.get("perfect_half", perfect_half))
    arc_count = int(params.get("arcs", arc_count))
    strikes_allowed = int(params.get("strikes", strikes_allowed))
    reverse_chance = float(params.get("reverse_chance", reverse_chance))
    arc_drift = float(params.get("arc_drift", arc_drift))
    hand = rng.randf() * 360.0
    _build_frame("STOP THE CLOCK", "", 560.0)
    field.draw_cb = _draw_field
    field.input_cb = _on_input
    _place_arcs()
    _update_hint()
    running = true

func _update_hint() -> void:
    var line: String = "Level %d: tap to stop the hand inside the glowing arc.\nSTOPS %d / %d   •   STRIKES %d / %d" % [difficulty_level, stops_done, stops_needed, strikes_used, strikes_allowed]
    if is_instance_valid(hint_label):
        hint_label.text = line

func _process(delta: float) -> void:
    cooldown = maxf(0.0, cooldown - delta)
    flash_time = maxf(0.0, flash_time - delta)
    if running:
        step(delta)
    _redraw()

func step(delta: float) -> void:
    if not running:
        return
    hand = fposmod(hand + direction * speed * delta, 360.0)
    if arc_drift > 0.0:
        for i in range(centres.size()):
            centres[i] = fposmod(float(centres[i]) + float(drift_dirs[i]) * arc_drift * delta, 360.0)

# Places fresh arcs away from the hand (and from each other when there are two).
func _place_arcs() -> void:
    centres.clear()
    drift_dirs.clear()
    for k in range(arc_count):
        var c: float = 0.0
        for attempt in range(30):
            c = rng.randf() * 360.0
            var ok: bool = Rules.angle_distance(c, hand) >= 60.0
            for other in centres:
                if Rules.angle_distance(c, float(other)) < arc_width + 40.0:
                    ok = false
            if ok:
                break
        centres.append(c)
        drift_dirs.append(1.0 if rng.randf() < 0.5 else -1.0)

func _on_input(event: InputEvent) -> void:
    var p: Vector2 = _tap_position(event)
    if p.x >= 0.0:
        stop_hand()

# Stops the hand where it is. Returns "perfect", "good" or "miss" ("" when ignored).
func stop_hand() -> String:
    if not running or cooldown > 0.0:
        return ""
    cooldown = COOLDOWN
    var grade: String = Rules.judge(hand, centres, arc_width, perfect_half)
    if grade == "miss":
        strikes_used += 1
        streak = 0
        gameplay_sound.emit("oops")
        _flash("MISS", Color("#ff8eb8"))
        _update_hint()
        if strikes_used >= strikes_allowed:
            _finish()
        else:
            _place_arcs()
        return grade
    var gained: int = Rules.points(grade, streak)
    score += gained
    streak += 1
    stops_done += 1
    gameplay_sound.emit("collect")
    _flash(("PERFECT +%d" if grade == "perfect" else "GOOD +%d") % gained, Color("#fef08a") if grade == "perfect" else Color("#e8ecff"))
    _update_hint()
    if stops_done >= stops_needed:
        _finish()
        return grade
    speed += speed_gain
    if rng.randf() < reverse_chance:
        direction = -direction
    _place_arcs()
    return grade

func _flash(text: String, color: Color) -> void:
    flash_text = text
    flash_color = color
    flash_time = 0.9

func _finish() -> void:
    if not running:
        return
    running = false
    finished.emit("clock", score, {"completed": score >= goal, "goal": goal, "stops": stops_done, "strikes": strikes_used})

func _rad(deg: float) -> float:
    return deg_to_rad(deg - 90.0)

func _draw_field(f: Control) -> void:
    var size_now: Vector2 = f.size
    var centre: Vector2 = size_now * 0.5 + Vector2(0.0, -10.0)
    var radius: float = minf(size_now.x, size_now.y) * 0.40
    if radius < 20.0:
        radius = 160.0
    f.draw_circle(centre, radius + 14.0, Color("#c9962e"))
    f.draw_circle(centre, radius + 8.0, Color("#3a2a6a"))
    f.draw_circle(centre, radius, Color("#1a1245"))
    for i in range(12):
        var a: float = _rad(float(i) * 30.0)
        var d := Vector2(cos(a), sin(a))
        f.draw_line(centre + d * radius * 0.92, centre + d * radius * 0.99, Color(1, 1, 1, 0.55), 4.0 if i % 3 == 0 else 2.0)
    for c in centres:
        var cf: float = float(c)
        f.draw_arc(centre, radius * 0.80, _rad(cf - arc_width * 0.5), _rad(cf + arc_width * 0.5), 40, Color("#35d6ff"), radius * 0.16, true)
        f.draw_arc(centre, radius * 0.80, _rad(cf - perfect_half), _rad(cf + perfect_half), 24, Color("#ffd24a"), radius * 0.16, true)
    var ha: float = _rad(hand)
    var tip: Vector2 = centre + Vector2(cos(ha), sin(ha)) * radius * 0.88
    f.draw_line(centre, tip, Color("#ffffff"), 7.0, true)
    f.draw_circle(tip, 9.0, Color("#ff79b2"))
    f.draw_circle(centre, 13.0, Color("#ffd24a"))
    if flash_time > 0.0:
        var col: Color = flash_color
        col.a = clampf(flash_time / 0.4, 0.0, 1.0)
        _text(centre + Vector2(0.0, radius + 56.0), flash_text, 26, col, 320.0)
    if streak >= 2:
        _status(Vector2(size_now.x * 0.5, 28.0), "STREAK x%d" % streak, 22, Color("#fef08a"), 220.0)
