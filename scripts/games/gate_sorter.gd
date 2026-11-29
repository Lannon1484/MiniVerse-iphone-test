extends "res://scripts/games/mini_base.gd"
# Phase 51: Gate Sorter. Items ride down a belt. Tap the bin that matches the oldest item's colour before it reaches the end.
const Rules = preload("res://scripts/games/gate_sorter_rules.gd")
const COLORS := [Color("#ff6b8a"), Color("#4fb8ff"), Color("#ffd166"), Color("#7ee08a")]

var items_total := 12
var color_count := 2
var sequence: Array = []
var item_time := 3.0
var spawn_gap := 2.0
var lives := 5
var belt: Array = []
var spawned := 0
var spawn_timer := 0.4
var streak := 0
var best_streak := 0
var correct := 0
var wrong := 0
var late := 0
var buttons: Array = []
var flash := 0.0
var flash_good := true
var clock := 0.0

func start_game() -> void:
    game_id = "sorter"
    _load_level()
    items_total = int(params.get("items", items_total))
    color_count = clampi(int(params.get("colors", color_count)), 2, COLORS.size())
    item_time = float(params.get("item_time", item_time))
    spawn_gap = float(params.get("spawn_gap", spawn_gap))
    lives = int(params.get("strikes", lives))
    sequence = []
    for v in params.get("sequence", []):
        sequence.append(int(v))
    if sequence.size() != items_total:
        # No level data: alternate two colours.
        items_total = 12
        color_count = 2
        sequence = []
        for i in range(12):
            sequence.append(i % 2)
    _build_frame("GATE SORTER", "Level %d: tap the bin that matches the item at the front of the belt. A wrong bin or a late item costs a strike." % difficulty_level, 480.0)
    field.draw_cb = _draw_field
    var bar := HBoxContainer.new()
    bar.add_theme_constant_override("separation", 8)
    root_box.add_child(bar)
    for c in range(color_count):
        var b := Button.new()
        b.custom_minimum_size = Vector2(0, 72)
        b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        var normal := StyleBoxFlat.new()
        normal.bg_color = COLORS[c]
        normal.set_corner_radius_all(16)
        b.add_theme_stylebox_override("normal", normal)
        var hover: StyleBoxFlat = normal.duplicate()
        hover.bg_color = (COLORS[c] as Color).lightened(0.2)
        b.add_theme_stylebox_override("hover", hover)
        b.add_theme_stylebox_override("pressed", hover)
        b.pressed.connect(sort_to.bind(c))
        bar.add_child(b)
        buttons.append(b)
    running = true

func _process(delta: float) -> void:
    clock += delta
    flash = maxf(0.0, flash - delta)
    if running:
        step(delta)
    _redraw()

func step(delta: float) -> void:
    if not running:
        return
    spawn_timer -= delta
    if spawned < items_total and spawn_timer <= 0.0:
        spawn_item()
        spawn_timer = spawn_gap
    for it in belt:
        it["age"] = float(it["age"]) + delta
    if not belt.is_empty() and float(belt[0]["age"]) >= item_time:
        belt.remove_at(0)
        late += 1
        _strike()
    _check_end()

func spawn_item() -> void:
    if spawned >= items_total:
        return
    belt.append({"color": int(sequence[spawned]), "age": 0.0})
    spawned += 1

# The player taps bin c. Returns "ok", "wrong" or "" (nothing on the belt).
func sort_to(c: int) -> String:
    if not running or belt.is_empty() or c < 0 or c >= color_count:
        return ""
    var front: Dictionary = belt[0]
    belt.remove_at(0)
    var result: String
    if int(front["color"]) == c:
        score += Rules.points(streak)
        streak += 1
        best_streak = maxi(best_streak, streak)
        correct += 1
        flash = 0.25
        flash_good = true
        gameplay_sound.emit("collect")
        result = "ok"
    else:
        wrong += 1
        _strike()
        result = "wrong"
    _check_end()
    return result

func _strike() -> void:
    lives -= 1
    streak = 0
    flash = 0.3
    flash_good = false
    gameplay_sound.emit("oops")

func _check_end() -> void:
    if not running:
        return
    if lives <= 0 or (spawned >= items_total and belt.is_empty()):
        _finish()

func _finish() -> void:
    if not running:
        return
    running = false
    finished.emit("sorter", score, {"completed": score >= goal, "goal": goal, "sorted": correct, "wrong": wrong, "late": late, "best_streak": best_streak})

func _draw_field(f: Control) -> void:
    var s: Vector2 = f.size
    var belt_x: float = s.x * 0.5
    var belt_w: float = minf(240.0, s.x - 40.0)
    var belt_left: float = belt_x - belt_w * 0.5
    f.draw_rect(Rect2(belt_left, 0.0, belt_w, s.y - 24.0), Color("#2a2347"))
    var slat := 20.0
    while slat < s.y - 70.0:
        f.draw_rect(Rect2(belt_left, slat, belt_w, 3.0), Color("#3d3466"))
        slat += 34.0
    for rail_x in [belt_left - 12.0, belt_left + belt_w]:
        f.draw_rect(Rect2(rail_x, 0.0, 12.0, s.y - 24.0), Color("#8f7fe0"))
    f.draw_rect(Rect2(belt_left, s.y - 60.0, belt_w, 5.0), Color("#fef08a"))
    var top: float = 30.0
    var bottom: float = s.y - 80.0
    for i in range(belt.size() - 1, -1, -1):
        var it: Dictionary = belt[i]
        var t: float = clampf(float(it["age"]) / maxf(item_time, 0.1), 0.0, 1.0)
        var pos := Vector2(belt_x, lerpf(top, bottom, t))
        f.draw_circle(pos, 28.0, COLORS[int(it["color"]) % COLORS.size()])
        f.draw_arc(pos, 28.0, 0.0, TAU, 24, Color(1, 1, 1, 0.8 if i == 0 else 0.25), 4.0 if i == 0 else 2.0)
    if flash > 0.0:
        var tint: Color = Color(0.4, 1.0, 0.5, flash) if flash_good else Color(1.0, 0.3, 0.4, flash)
        f.draw_rect(Rect2(Vector2.ZERO, s), Color(tint.r, tint.g, tint.b, flash * 0.4))
    _status(Vector2(s.x * 0.5, s.y - 4.0), "STRIKES LEFT %d     STREAK %d" % [maxi(lives, 0), streak], 18, Color("#e8ecff"), 420.0)
