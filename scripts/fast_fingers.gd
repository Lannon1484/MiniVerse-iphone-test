extends Control
class_name FastFingers
const TextSize = preload("res://scripts/text_size.gd")
const ArcadeField = preload("res://scripts/arcade_field.gd")
const TARGET_PICTURE = preload("res://assets/lobby/fantasy_fast_target.png")
signal finished(game_id: String, score: int, extra: Dictionary)
signal gameplay_sound(kind: String)
const Difficulty = preload("res://scripts/difficulty.gd")
const LevelData = preload("res://scripts/level_data.gd")
var difficulty_level: int = 1
var time_left := 20.0
var score := 0
var combo := 0
var hits := 0
var misses := 0
# Level rules (res://data/levels/fast.json). Without that file the original formulas apply.
var round_seconds := 20.0
var base_target_size := 84.0
var lifetime := 0.0            # seconds a target stays before it vanishes (0 = never)
var decoy_chance := 0.0
var decoy_penalty := 0
var move_speed := 0.0          # pixels per second, 0 = stationary targets
var target_age := 0.0
var target_velocity := Vector2.ZERO
var decoy: Button
var running := false
var area: Control
var target: Button
var timer_label: Label
var score_label: Label
var combo_label: Label
var rng := RandomNumberGenerator.new()

func start_game():
    rng.randomize()
    difficulty_level = Difficulty.level("fast")
    _load_rules()
    time_left = round_seconds
    var root := VBoxContainer.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_theme_constant_override("separation", 12)
    add_child(root)
    var title := Label.new()
    title.text = "FAST FINGERS"
    title.add_theme_color_override("font_color", Color("#fda4af"))
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", TextSize.px(25))
    root.add_child(title)
    var desc := Label.new()
    desc.text = "Level %d: Hit the targets! %d seconds to score." % [difficulty_level, ceili(time_left)]
    if lifetime > 0.0:
        desc.text += " Targets vanish quickly!"
    if decoy_chance > 0.0:
        desc.text += " Never tap the red X."
    if move_speed > 0.0:
        desc.text += " Targets drift."
    desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    desc.add_theme_color_override("font_color", Color("#e2e8ff"))
    desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    root.add_child(desc)
    var stats := HBoxContainer.new()
    root.add_child(stats)
    timer_label = _stat("TIME %d" % ceili(time_left))
    score_label = _stat("SCORE 0")
    combo_label = _stat("COMBO 0")
    stats.add_child(timer_label); stats.add_child(score_label); stats.add_child(combo_label)
    area = ArcadeField.new()
    area.accent = Color("#ffb94f")
    area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    area.size_flags_vertical = Control.SIZE_EXPAND_FILL
    area.custom_minimum_size.y = 450
    area.clip_contents = true
    root.add_child(area)
    var hint := Label.new()
    hint.text = "Consecutive hits increase your combo."
    hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hint.add_theme_color_override("font_color", Color("#e2e8ff"))
    root.add_child(hint)
    running = true
    _spawn()

func _load_rules() -> void:
    var early_sizes := [124.0, 112.0, 101.0, 92.0, 84.0]
    var round_times := [27.0, 25.0, 24.0, 22.0, 21.0]
    round_seconds = round_times[difficulty_level - 1] if difficulty_level <= 5 else 20.0
    base_target_size = early_sizes[difficulty_level - 1] if difficulty_level <= 5 else maxf(68.0, 84.0 - float(difficulty_level - 5) * 1.5)
    lifetime = 0.0
    decoy_chance = 0.0
    decoy_penalty = 0
    move_speed = 0.0
    var p: Dictionary = LevelData.get_level("fast", difficulty_level).get("params", {})
    if p.is_empty():
        return
    round_seconds = float(p.get("round_seconds", round_seconds))
    base_target_size = float(p.get("target_size", base_target_size))
    lifetime = float(p.get("lifetime", 0.0))
    decoy_chance = float(p.get("decoy_chance", 0.0))
    decoy_penalty = int(p.get("decoy_penalty", 0))
    move_speed = float(p.get("move_speed", 0.0))

func _stat(t: String) -> Label:
    var l := Label.new()
    l.text = t
    l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    l.add_theme_font_size_override("font_size", TextSize.px(15))
    l.add_theme_color_override("font_color", Color("#e8ecff"))
    return l

func _process(delta):
    if is_instance_valid(area): area.queue_redraw()
    if not running: return
    time_left -= delta
    timer_label.text = "TIME %02d" % ceili(maxf(time_left,0))
    if time_left <= 0:
        running = false
        if is_instance_valid(target): target.hide()
        if is_instance_valid(decoy): decoy.hide()
        finished.emit("fast",score,{"combo":combo,"hits":hits,"misses":misses})
        return
    if is_instance_valid(target):
        target_age += delta
        if move_speed > 0.0:
            _move_target(delta)
        if lifetime > 0.0 and target_age >= lifetime:
            _target_expired()

func _move_target(delta: float) -> void:
    var limit := Vector2(maxf(0.0, area.size.x - base_target_size), maxf(0.0, area.size.y - base_target_size))
    var next := target.position + target_velocity * delta
    if next.x < 0.0 or next.x > limit.x:
        target_velocity.x = -target_velocity.x
        next.x = clampf(next.x, 0.0, limit.x)
    if next.y < 0.0 or next.y > limit.y:
        target_velocity.y = -target_velocity.y
        next.y = clampf(next.y, 0.0, limit.y)
    target.position = next

# A target that vanishes unhit counts as a miss and breaks the combo.
func _target_expired() -> void:
    gameplay_sound.emit("oops")
    combo = 0
    misses += 1
    combo_label.text = "COMBO x0"
    combo_label.add_theme_color_override("font_color", Color("#e8ecff"))
    _spawn()

func _spawn_decoy() -> void:
    decoy = Button.new()
    decoy.text = "X"
    decoy.custom_minimum_size = Vector2(base_target_size, base_target_size)
    decoy.add_theme_font_size_override("font_size", TextSize.px(32))
    decoy.add_theme_color_override("font_color", Color("#ffffff"))
    decoy.add_theme_stylebox_override("normal", _round(Color("#9b1c4b")))
    decoy.add_theme_stylebox_override("hover", _round(Color("#c2255f")))
    decoy.add_theme_stylebox_override("pressed", _round(Color("#6d1235")))
    area.add_child(decoy)
    var best := Vector2.ZERO
    for attempt in range(8):
        best = Vector2(rng.randf_range(0, maxf(0, area.size.x - base_target_size)), rng.randf_range(0, maxf(0, area.size.y - base_target_size)))
        if best.distance_to(target.position) >= base_target_size * 1.1:
            break
    decoy.position = best
    decoy.pressed.connect(_decoy_hit)

func _decoy_hit() -> void:
    if not running:
        return
    gameplay_sound.emit("oops")
    combo = 0
    misses += 1
    score = maxi(0, score - decoy_penalty)
    score_label.text = "SCORE %d" % score
    combo_label.text = "COMBO x0"
    combo_label.add_theme_color_override("font_color", Color("#e8ecff"))
    if is_instance_valid(decoy):
        var at: Vector2 = decoy.position + decoy.size * 0.5
        decoy.queue_free()
        _floating_text(at, "-%d" % decoy_penalty, Color("#ff8eb8"))
    decoy = null

func _floating_text(at: Vector2, text: String, color: Color) -> void:
    var popup := Label.new()
    popup.text = text
    popup.position = at - Vector2(22, 24)
    popup.add_theme_font_size_override("font_size", TextSize.px(22))
    popup.add_theme_color_override("font_color", color)
    popup.mouse_filter = Control.MOUSE_FILTER_IGNORE
    area.add_child(popup)
    var tween := create_tween()
    tween.set_parallel(true)
    tween.tween_property(popup, "position", popup.position - Vector2(0, 42), 0.48).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
    tween.tween_property(popup, "modulate:a", 0.0, 0.48)
    tween.chain().tween_callback(popup.queue_free)

func _spawn():
    if is_instance_valid(target): target.queue_free()
    if is_instance_valid(decoy): decoy.queue_free()
    decoy = null
    target_age = 0.0
    target = Button.new()
    target.text = ""
    target.icon = TARGET_PICTURE
    target.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
    target.expand_icon = true
    var target_size: float = base_target_size
    target.custom_minimum_size = Vector2(target_size, target_size)
    target.add_theme_font_size_override("font_size", TextSize.px(32))
    target.add_theme_color_override("font_color", Color("#17172b"))
    target.add_theme_stylebox_override("hover", _round(Color("#ffffff")))
    target.add_theme_stylebox_override("pressed", _round(Color("#e0e7ff")))
    target.add_theme_stylebox_override("normal",_round(Color("#33376b")))
    area.add_child(target)
    target.position = Vector2(rng.randf_range(0,maxf(0,area.size.x-target_size)),rng.randf_range(0,maxf(0,area.size.y-target_size)))
    target.pivot_offset = Vector2(target_size * 0.5, target_size * 0.5)
    target.scale = Vector2(0.55, 0.55)
    var appear := create_tween()
    appear.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    appear.tween_property(target, "scale", Vector2.ONE, 0.18)
    target.pressed.connect(_hit)
    if move_speed > 0.0:
        var angle: float = rng.randf() * TAU
        target_velocity = Vector2(cos(angle), sin(angle)) * move_speed
    if decoy_chance > 0.0 and rng.randf() < decoy_chance:
        _spawn_decoy()

func _round(c: Color) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = c
    s.corner_radius_top_left=40; s.corner_radius_top_right=40; s.corner_radius_bottom_left=40; s.corner_radius_bottom_right=40
    return s

func _hit():
    if not running: return
    gameplay_sound.emit("collect")
    var hit_position: Vector2 = target.position + target.size * 0.5
    _floating_score(hit_position, 10 + mini(combo, 10) * 2)
    _hit_sparkles(hit_position)
    combo += 1
    hits += 1
    score += 10 + mini(combo-1,10)*2
    score_label.text = "SCORE %d" % score
    combo_label.text = "COMBO x%d" % combo
    if combo >= 3:
        combo_label.add_theme_color_override("font_color", Color("#fef08a"))
        var combo_pulse := create_tween()
        combo_pulse.tween_property(combo_label, "scale", Vector2(1.16, 1.16), 0.09)
        combo_pulse.tween_property(combo_label, "scale", Vector2.ONE, 0.15)
    if combo % 5 == 0:
        _floating_combo(hit_position, combo)
    var pulse := create_tween()
    pulse.tween_property(score_label, "scale", Vector2(1.18, 1.18), 0.08)
    pulse.tween_property(score_label, "scale", Vector2.ONE, 0.14)
    _spawn()

# Small, touch-transparent gold and cyan sparks at each successful tap.
func _hit_sparkles(at: Vector2) -> void:
    for i in range(6):
        var spark := ColorRect.new()
        spark.color = Color("#ffe6a2") if i % 2 == 0 else Color("#8df5ff")
        spark.custom_minimum_size = Vector2(7, 7)
        spark.size = Vector2(7, 7)
        spark.position = at - Vector2(3.5, 3.5)
        spark.mouse_filter = Control.MOUSE_FILTER_IGNORE
        area.add_child(spark)
        var angle: float = TAU * float(i) / 6.0
        var destination: Vector2 = spark.position + Vector2(cos(angle), sin(angle)) * 38.0
        var t := create_tween().set_parallel(true)
        t.tween_property(spark, "position", destination, 0.36).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
        t.tween_property(spark, "modulate:a", 0.0, 0.36)
        t.chain().tween_callback(spark.queue_free)

func _floating_score(at: Vector2, points: int) -> void:
    var popup := Label.new()
    popup.text = "+%d" % points
    popup.position = at - Vector2(22, 24)
    popup.add_theme_font_size_override("font_size", TextSize.px(22))
    popup.add_theme_color_override("font_color", Color("#fef08a"))
    popup.add_theme_color_override("font_shadow_color", Color("#0e1024", 0.8))
    popup.add_theme_constant_override("shadow_offset_x", 2)
    popup.add_theme_constant_override("shadow_offset_y", 2)
    popup.mouse_filter = Control.MOUSE_FILTER_IGNORE
    area.add_child(popup)
    var tween := create_tween()
    tween.set_parallel(true)
    tween.tween_property(popup, "position", popup.position - Vector2(0, 42), 0.48).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
    tween.tween_property(popup, "modulate:a", 0.0, 0.48)
    tween.chain().tween_callback(popup.queue_free)

func _floating_combo(at: Vector2, streak: int) -> void:
    var popup := Label.new()
    popup.text = "COMBO x%d!" % streak
    popup.position = at + Vector2(-55, -65)
    popup.add_theme_font_size_override("font_size", TextSize.px(26))
    popup.add_theme_color_override("font_color", Color("#67e8f9"))
    popup.mouse_filter = Control.MOUSE_FILTER_IGNORE
    area.add_child(popup)
    var tween := create_tween().set_parallel(true)
    tween.tween_property(popup, "position", popup.position - Vector2(0, 45), 0.65)
    tween.tween_property(popup, "modulate:a", 0.0, 0.65)
    tween.chain().tween_callback(popup.queue_free)
