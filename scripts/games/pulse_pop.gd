extends "res://scripts/games/mini_base.gd"
# Phase 49: Pulse Pop. A ring shrinks around each bubble; tap the bubble the moment the ring meets its edge.
# Grey bubbles with an X are decoys: leave them alone.
const Rules = preload("res://scripts/games/pulse_pop_rules.gd")
const PALETTE := [Color("#ff79b2"), Color("#6ee7ff"), Color("#ffd166"), Color("#9bf08a"), Color("#c49bff")]
const FALLBACK_AREA := Vector2(520.0, 560.0)

var combo := 0
var best_combo := 0
var pops := 0
var misses := 0
var round_seconds := 28.0
var shrink_time := 1.8
var good_window := 0.25
var perfect_window := 0.12
var max_active := 1
var spawn_gap := 1.4
var bubble_size := 108.0
var decoy_chance := 0.0
var decoy_penalty := 0
var drift_speed := 0.0
var bubbles: Array = []
var effects: Array = []
var spawn_timer := 0.0
var clock := 0.0
var rng := RandomNumberGenerator.new()

func start_game() -> void:
    game_id = "pulse"
    _load_level()
    rng.randomize()
    round_seconds = float(params.get("round_seconds", round_seconds))
    shrink_time = float(params.get("shrink_time", shrink_time))
    good_window = float(params.get("good_window", good_window))
    perfect_window = float(params.get("perfect_window", perfect_window))
    max_active = int(params.get("max_active", max_active))
    spawn_gap = float(params.get("spawn_gap", spawn_gap))
    bubble_size = float(params.get("bubble_size", bubble_size))
    decoy_chance = float(params.get("decoy_chance", decoy_chance))
    decoy_penalty = int(params.get("decoy_penalty", decoy_penalty))
    drift_speed = float(params.get("drift_speed", drift_speed))
    time_left = round_seconds
    _build_frame("PULSE POP", _hint_text(), 560.0)
    field.draw_cb = _draw_field
    field.input_cb = _on_input
    spawn_timer = Rules.FIRST_SPAWN
    running = true

func _hint_text() -> String:
    var text: String = "Level %d: tap each bubble as its ring meets the edge. A gold ring means perfect!" % difficulty_level
    if decoy_chance > 0.0:
        text += " Never tap the grey X bubbles."
    if drift_speed > 0.0:
        text += " The bubbles drift."
    return text

func _process(delta: float) -> void:
    clock += delta
    _age_effects(delta)
    if running:
        step(delta)
    _redraw()

# One slice of game time. Public so tests can drive the round without waiting for real time.
func step(delta: float) -> void:
    if not running:
        return
    time_left -= delta
    spawn_timer -= delta
    if spawn_timer <= 0.0 and bubbles.size() < max_active and time_left > shrink_time * 0.5:
        spawn_timer = spawn_gap if _spawn() else 0.15
    var i: int = bubbles.size() - 1
    while i >= 0:
        var b: Dictionary = bubbles[i]
        b["age"] = float(b["age"]) + delta
        if drift_speed > 0.0:
            _drift(b, delta)
        if Rules.expired(float(b["age"]), shrink_time, good_window):
            bubbles.remove_at(i)
            if not bool(b["decoy"]):
                _miss(b["pos"], "MISSED")
        i -= 1
    if time_left <= 0.0:
        _finish()

func _area() -> Vector2:
    var s: Vector2 = field.size if is_instance_valid(field) else Vector2.ZERO
    if s.x < bubble_size * 2.0 + 40.0 or s.y < bubble_size * 2.0 + 40.0:
        return FALLBACK_AREA
    return s

func _spawn() -> bool:
    var area: Vector2 = _area()
    var inset: float = bubble_size + 6.0
    for attempt in range(14):
        var p := Vector2(rng.randf_range(inset, area.x - inset), rng.randf_range(inset, area.y - inset))
        var clear := true
        for other in bubbles:
            if p.distance_to(other["pos"]) < bubble_size * 1.7:
                clear = false
                break
        if not clear:
            continue
        var angle: float = rng.randf() * TAU
        bubbles.append({"pos": p, "age": 0.0, "decoy": rng.randf() < decoy_chance, "vel": Vector2(cos(angle), sin(angle)) * drift_speed, "color": rng.randi() % PALETTE.size()})
        return true
    return false

func _drift(b: Dictionary, delta: float) -> void:
    var area: Vector2 = _area()
    var inset: float = bubble_size + 6.0
    var p: Vector2 = b["pos"]
    var v: Vector2 = b["vel"]
    p += v * delta
    if p.x < inset or p.x > area.x - inset:
        v.x = -v.x
        p.x = clampf(p.x, inset, area.x - inset)
    if p.y < inset or p.y > area.y - inset:
        v.y = -v.y
        p.y = clampf(p.y, inset, area.y - inset)
    b["pos"] = p
    b["vel"] = v

func _on_input(event: InputEvent) -> void:
    var p: Vector2 = _tap_position(event)
    if p.x >= 0.0:
        tap_at(p)

# A tap at `p`. Returns "perfect", "good", "early", "decoy" or "" when it hit nothing (taps on empty space cost nothing).
func tap_at(p: Vector2) -> String:
    if not running:
        return ""
    var best: int = -1
    var best_err: float = 99.0
    for i in range(bubbles.size()):
        var b: Dictionary = bubbles[i]
        if p.distance_to(b["pos"]) <= bubble_size * 0.5 * 1.3:
            var err: float = absf(Rules.ring_ratio(float(b["age"]), shrink_time) - 1.0)
            if err < best_err:
                best = i
                best_err = err
    if best < 0:
        return ""
    var hit: Dictionary = bubbles[best]
    bubbles.remove_at(best)
    var at: Vector2 = hit["pos"]
    if bool(hit["decoy"]):
        score = maxi(0, score - decoy_penalty)
        combo = 0
        misses += 1
        gameplay_sound.emit("oops")
        _effect(at, "-%d" % decoy_penalty, Color("#ff8eb8"), "text")
        return "decoy"
    var grade: String = Rules.judge(Rules.ring_ratio(float(hit["age"]), shrink_time), perfect_window, good_window)
    if grade == "perfect" or grade == "good":
        var gained: int = Rules.points(grade, combo)
        score += gained
        combo += 1
        best_combo = maxi(best_combo, combo)
        pops += 1
        gameplay_sound.emit("collect")
        _effect(at, "+%d" % gained, Color("#fef08a") if grade == "perfect" else Color("#e8ecff"), "text")
        _effect(at, "", Color("#ffe6a2") if grade == "perfect" else Color("#8df5ff"), "ring")
    else:
        _miss(at, "TOO SOON")
    return grade

func _miss(at: Vector2, text: String) -> void:
    combo = 0
    misses += 1
    gameplay_sound.emit("oops")
    _effect(at, text, Color("#ff8eb8"), "text")

func _finish() -> void:
    if not running:
        return
    running = false
    time_left = 0.0
    bubbles.clear()
    finished.emit("pulse", score, {"completed": score >= goal, "goal": goal, "pops": pops, "misses": misses, "best_combo": best_combo})

func _effect(at: Vector2, text: String, color: Color, kind: String) -> void:
    effects.append({"pos": at, "text": text, "color": color, "kind": kind, "age": 0.0})

func _age_effects(delta: float) -> void:
    var i: int = effects.size() - 1
    while i >= 0:
        effects[i]["age"] = float(effects[i]["age"]) + delta
        if float(effects[i]["age"]) > 0.7:
            effects.remove_at(i)
        i -= 1

func _draw_field(f: Control) -> void:
    var size_now: Vector2 = f.size
    f.draw_rect(Rect2(Vector2.ZERO, size_now), Color(0.04, 0.02, 0.14, 0.30))
    var radius: float = bubble_size * 0.5
    for b in bubbles:
        var pos: Vector2 = b["pos"]
        var age: float = float(b["age"])
        var decoy: bool = bool(b["decoy"])
        var ratio: float = Rules.ring_ratio(age, shrink_time)
        var scale_in: float = clampf(age / 0.15, 0.0, 1.0)
        var r: float = radius * scale_in
        var base: Color = Color("#7a8099") if decoy else PALETTE[int(b["color"])]
        f.draw_circle(pos, r, base.darkened(0.3))
        f.draw_circle(pos, r * 0.88, base)
        f.draw_circle(pos + Vector2(-r * 0.3, -r * 0.32), r * 0.2, Color(1, 1, 1, 0.55))
        if decoy:
            var d: float = r * 0.38
            f.draw_line(pos + Vector2(-d, -d), pos + Vector2(d, d), Color("#5a1030"), 6.0)
            f.draw_line(pos + Vector2(-d, d), pos + Vector2(d, -d), Color("#5a1030"), 6.0)
        var off: float = absf(ratio - 1.0)
        var ring_color: Color = Color("#ffd24a") if off <= perfect_window else (Color("#ffffff") if off <= good_window else Color(0.55, 0.9, 1.0, 0.75))
        if decoy:
            ring_color = Color(1.0, 0.5, 0.6, 0.6)
        f.draw_arc(pos, radius * maxf(ratio, 0.4), 0.0, TAU, 56, ring_color, 5.0, true)
    for e in effects:
        var t: float = float(e["age"]) / 0.7
        if str(e["kind"]) == "ring":
            var c: Color = e["color"]
            c.a = 1.0 - t
            f.draw_arc(e["pos"], radius * (1.0 + t * 0.9), 0.0, TAU, 40, c, 4.0, true)
        else:
            var c2: Color = e["color"]
            c2.a = 1.0 - t * t
            _text(e["pos"] + Vector2(0.0, -radius - 18.0 * t * 2.0), str(e["text"]), 24, c2, 160.0)
    if combo >= 2:
        _status(Vector2(size_now.x * 0.5, 30.0), "COMBO x%d" % combo, 22, Color("#fef08a"), 220.0)
    var frac: float = clampf(time_left / maxf(round_seconds, 0.1), 0.0, 1.0)
    f.draw_rect(Rect2(10.0, size_now.y - 14.0, size_now.x - 20.0, 6.0), Color(1, 1, 1, 0.12))
    f.draw_rect(Rect2(10.0, size_now.y - 14.0, (size_now.x - 20.0) * frac, 6.0), Color("#6ee7ff"))
