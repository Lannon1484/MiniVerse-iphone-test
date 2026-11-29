extends Control
class_name ForgeMaster
const TextSize = preload("res://scripts/text_size.gd")

signal finished(game_id: String, score: int, extra: Dictionary)
signal gameplay_sound(kind: String)
const Difficulty = preload("res://scripts/difficulty.gd")
const LevelData = preload("res://scripts/level_data.gd")
const FantasyObjects = preload("res://scripts/fantasy_arcade_objects.gd")
const ITEMS := ["IRON SWORD", "KNIGHT'S SHIELD", "WAR AXE", "ARCANE STAFF"]
const GOLD := Color("#ffd15a")
const MUTED := Color("#c5b5e8")
var difficulty_level: int = 1
var strikes_required: int = 5
var strikes_done: int = 0
var score: int = 0
var perfect_hits: int = 0
var indicator: float = 0.0
var direction: float = 1.0
var speed: float = 75.0
var zone_width: float = 24.0
var running: bool = false
var meter: Control
var item_label: Label
var feedback_label: Label
var progress_label: Label
var score_label: Label
var quality_label: Label
var hammer_button: Button
var spark_label: Label
var visual: TextureRect
var item_name: String = ""
var combo: int = 0
var best_combo: int = 0
var total_accuracy: float = 0.0
var strike_ratings: Array[String] = []
# Optional skill challenges start after the beginner levels.
var challenge_bonus: int = 0
var challenge_hits: int = 0
var perfect_streak: int = 0
var challenge_label: Label
var combo_label: Label
var heat_bar: ProgressBar
var spark_tween: Tween
var button_tween: Tween
# Each item has a recognizable, deterministic forging rhythm.
# Target positions are percent of the timing meter (0..100).
const FORGE_PATTERNS := [
    [50.0],                         # Sword: learn the centered strike
    [44.0, 56.0, 50.0],             # Shield: alternate left and right
    [38.0, 62.0, 50.0, 62.0],       # Axe: wide swings
    [35.0, 50.0, 65.0, 50.0]        # Staff: three rune positions
]
var pattern_index: int = 0
var target_center: float = 50.0
# Per-level rules from data/levels/forge.json. Defaults reproduce the original game.
var base_target: float = 50.0
var pattern_targets: Array = []
var pattern_title: String = ""
var perfect_half: float = 5.0
var drift_amp: float = 0.0
var drift_period: float = 3.0
var drift_clock: float = 0.0
var pattern_label: Label
var target_label: Label
var target_history: Array[float] = []
# Cosmetic forge effects: independent of scoring, saves and target patterns.
var fx_layer: Control
var fx_elapsed: float = 0.0
var fx_impact: float = 0.0
var fx_perfect: bool = false
var fx_masterwork: bool = false
var fx_sparks: Array[Dictionary] = []
var fx_shake: float = 0.0
var fx_hammer_swing: float = 0.0
var fx_glow: float = 0.0

func start_game() -> void:
    difficulty_level = Difficulty.level("forge")
    var params: Dictionary = LevelData.get_level("forge", difficulty_level).get("params", {})
    strikes_required = int(params.get("strikes", 5 if difficulty_level <= 5 else (6 if difficulty_level <= 10 else (7 if difficulty_level <= 15 else 8))))
    speed = float(params.get("speed", 75.0 + float(difficulty_level - 1) * 5.0))
    zone_width = float(params.get("zone_width", maxf(10.0, 24.0 - float(difficulty_level - 1) * 0.7)))
    perfect_half = float(params.get("perfect_half", 5.0))
    pattern_index = clampi(int(params.get("item", int((difficulty_level - 1) / 5))), 0, ITEMS.size() - 1)
    pattern_targets = params.get("targets", FORGE_PATTERNS[pattern_index])
    if pattern_targets.is_empty():
        pattern_targets = FORGE_PATTERNS[pattern_index]
    pattern_title = str(params.get("pattern_name", ""))
    drift_amp = float(params.get("drift_amplitude", 0.0))
    drift_period = maxf(1.0, float(params.get("drift_period_seconds", 3.0)))
    drift_clock = 0.0
    item_name = ITEMS[pattern_index]
    base_target = float(pattern_targets[0])
    target_center = base_target
    target_history.clear()
    strikes_done = 0
    score = 0
    perfect_hits = 0
    combo = 0
    best_combo = 0
    total_accuracy = 0.0
    strike_ratings.clear()
    challenge_bonus = 0
    challenge_hits = 0
    perfect_streak = 0
    indicator = 0.0
    direction = 1.0
    running = true
    fx_elapsed = 0.0
    fx_impact = 0.0
    fx_perfect = false
    fx_masterwork = false
    fx_sparks.clear()
    fx_shake = 0.0
    fx_hammer_swing = 0.0
    fx_glow = 0.0
    # The shared backdrop repeats the sword and fire behind the text, so shade it to keep the controls readable.
    # The forge picture in the panel above is drawn on top of this and stays bright.
    var shade := ColorRect.new()
    shade.name = "ForgeShade"
    shade.color = Color("#150f2e", 0.93)
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(shade)
    var root := VBoxContainer.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    # Compact layout: the title and level are already shown by the banner above this screen, and the STRIKE button sits
    # right under the timing bar so it is always on screen (it used to be at the very bottom, under the tab bar).
    root.add_theme_constant_override("separation", 7)
    add_child(root)
    var scene := PanelContainer.new()
    scene.custom_minimum_size.y = 150
    scene.size_flags_vertical = Control.SIZE_EXPAND_FILL
    var panel_style := FantasyObjects.surface(Color("#211a45"))
    scene.add_theme_stylebox_override("panel", panel_style)
    root.add_child(scene)
    var stage := Control.new()
    stage.clip_contents = true
    scene.add_child(stage)
    visual = TextureRect.new()
    visual.texture = load("res://assets/lobby/gameplay_backdrop_forge.png")
    visual.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    visual.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    visual.stretch_mode = TextureRect.STRETCH_SCALE
    visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
    stage.add_child(visual)
    fx_layer = Control.new()
    fx_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
    fx_layer.draw.connect(_draw_forge_effects)
    stage.add_child(fx_layer)
    var overlay := VBoxContainer.new()
    overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    overlay.alignment = BoxContainer.ALIGNMENT_END
    overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
    stage.add_child(overlay)
    spark_label = _label("✦  ⚒  ✦", 48, GOLD)
    spark_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    overlay.add_child(spark_label)
    item_label = _label(item_name, 24, Color.WHITE)
    overlay.add_child(item_label)
    pattern_label = _label(_pattern_description(), 15, GOLD)
    root.add_child(pattern_label)
    target_label = _label(_target_description(), 14, MUTED)
    root.add_child(target_label)
    challenge_label = _label(_challenge_description(), 15, GOLD)
    root.add_child(challenge_label)
    meter = Control.new()
    meter.custom_minimum_size.y = 60
    meter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    meter.draw.connect(_draw_meter)
    meter.gui_input.connect(_meter_input)
    meter.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    root.add_child(meter)
    hammer_button = Button.new()
    hammer_button.text = "⚒  STRIKE!"
    hammer_button.custom_minimum_size.y = 78
    hammer_button.add_theme_font_size_override("font_size", TextSize.px(27))
    hammer_button.add_theme_color_override("font_color", Color.WHITE)
    hammer_button.add_theme_color_override("font_hover_color", Color.WHITE)
    hammer_button.add_theme_color_override("font_pressed_color", Color.WHITE)
    hammer_button.add_theme_stylebox_override("normal", FantasyObjects.action_button(true))
    hammer_button.add_theme_stylebox_override("hover", FantasyObjects.surface(Color("#4897ff")))
    hammer_button.add_theme_stylebox_override("pressed", FantasyObjects.surface(Color("#2259b5")))
    hammer_button.pressed.connect(_strike)
    root.add_child(hammer_button)
    feedback_label = _label("READY TO FORGE", 22, GOLD)
    root.add_child(feedback_label)
    var row1 := HBoxContainer.new()
    root.add_child(row1)
    progress_label = _label("STRIKE 0 / %d" % strikes_required, 16, Color.WHITE)
    progress_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    row1.add_child(progress_label)
    combo_label = _label("COMBO 0  •  BEST 0", 16, GOLD)
    combo_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    row1.add_child(combo_label)
    var row2 := HBoxContainer.new()
    root.add_child(row2)
    score_label = _label("QUALITY POINTS 0", 15, MUTED)
    score_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    row2.add_child(score_label)
    quality_label = _label("PERFECT HITS 0", 15, MUTED)
    quality_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    row2.add_child(quality_label)
    heat_bar = ProgressBar.new()
    heat_bar.custom_minimum_size.y = 12
    heat_bar.min_value = 0
    heat_bar.max_value = strikes_required
    heat_bar.value = 0
    heat_bar.show_percentage = false
    root.add_child(heat_bar)
    root.add_child(_label("Tap STRIKE or the timing bar • One thumb friendly", 13, MUTED))

func _label(value: String, font_size: int, tint: Color) -> Label:
    var label := Label.new()
    label.text = value
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    label.add_theme_font_size_override("font_size", TextSize.px(font_size))
    label.add_theme_color_override("font_color", tint)
    return label

func _process(delta: float) -> void:
    _update_forge_effects(delta)
    if not running:
        return
    indicator += direction * speed * delta
    if indicator >= 100.0:
        indicator = 100.0
        direction = -1.0
    elif indicator <= 0.0:
        indicator = 0.0
        direction = 1.0
    # Drifting targets (later levels): the gold zone sways around its base position.
    if drift_amp > 0.0:
        drift_clock += delta
        target_center = clampf(base_target + drift_amp * sin(drift_clock * TAU / drift_period), 6.0, 94.0)
    if is_instance_valid(meter):
        meter.queue_redraw()

func _draw_meter() -> void:
    var bounds := Rect2(Vector2(6, 16), Vector2(maxf(1.0, meter.size.x - 12.0), 42))
    meter.draw_rect(bounds, Color("#17152f"), true)
    var width := bounds.size.x
    meter.draw_rect(Rect2(bounds.position + Vector2(width * (target_center - zone_width * 0.5) / 100.0, 0), Vector2(width * zone_width / 100.0, bounds.size.y)), Color("#ffd15a"), true)
    meter.draw_rect(Rect2(bounds.position + Vector2(width * (target_center - perfect_half) / 100.0, 0), Vector2(width * perfect_half * 2.0 / 100.0, bounds.size.y)), Color("#ffe6a0"), true)
    meter.draw_line(Vector2(bounds.position.x + width * indicator / 100.0, 8), Vector2(bounds.position.x + width * indicator / 100.0, 66), Color("#f8faff"), 5.0)
    meter.draw_rect(bounds, Color("#ffd15a"), false, 2.0)

func _meter_input(event: InputEvent) -> void:
    if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        _strike()
    elif event is InputEventScreenTouch and event.pressed:
        _strike()

func _strike() -> void:
    if not running:
        return
    var distance := absf(indicator - target_center)
    target_history.append(target_center)
    var points := 10
    var rating := "MISS"
    if distance <= perfect_half:
        points = 100
        rating = "✦ PERFECT! ✦"
        perfect_hits += 1
    elif distance <= zone_width * 0.5:
        points = 75
        rating = "GREAT!"
    elif distance <= zone_width * 0.5 + 10.0:
        points = 40
        rating = "GOOD!"
    # A special strike is announced before the player taps; no surprise penalties.
    var special := difficulty_level >= 6 and (strikes_done + 1) % 3 == 0
    var final_seal := difficulty_level >= 16 and strikes_done + 1 == strikes_required
    var bonus := 0
    if special and points >= 75:
        bonus += 25 if points == 100 else 10
        challenge_hits += 1
    perfect_streak = perfect_streak + 1 if points == 100 else 0
    if difficulty_level >= 11 and perfect_streak == 3:
        bonus += 50
        challenge_hits += 1
        perfect_streak = 0
    if final_seal and points == 100:
        bonus += 75
        challenge_hits += 1
    challenge_bonus += bonus
    score += points + bonus
    strikes_done += 1
    strike_ratings.append(rating)
    total_accuracy += 1.0 - minf(distance / 50.0, 1.0)
    if points >= 75:
        combo += 1
        best_combo = maxi(best_combo, combo)
    else:
        combo = 0
    feedback_label.text = rating + ("  +%d BONUS" % bonus if bonus > 0 else "")
    feedback_label.add_theme_color_override("font_color", GOLD if points >= 75 else MUTED)
    progress_label.text = "STRIKE %d / %d" % [strikes_done, strikes_required]
    score_label.text = "QUALITY POINTS %d" % score
    quality_label.text = "PERFECT HITS %d" % perfect_hits
    combo_label.text = "COMBO %d  •  BEST %d" % [combo, best_combo]
    heat_bar.value = strikes_done
    if strikes_done < strikes_required:
        _advance_pattern()
    if is_instance_valid(challenge_label):
        challenge_label.text = _challenge_description()
    _animate_strike(points)
    _trigger_forge_effects(points)
    spark_label.text = "✦ ✨ ⚒ ✨ ✦" if points >= 75 else "✦ ⚒ ✦"
    gameplay_sound.emit("collect" if points >= 75 else "tap")
    if strikes_done >= strikes_required:
        _finish_round()

func _animate_strike(points: int) -> void:
    # Tweens are owned by their controls, so exiting the minigame cleans them up.
    if is_instance_valid(spark_label) and spark_label.is_inside_tree():
        if spark_tween and spark_tween.is_valid():
            spark_tween.kill()
        spark_label.pivot_offset = spark_label.size * 0.5
        spark_label.scale = Vector2(1.28, 1.28) if points >= 75 else Vector2(1.1, 1.1)
        spark_label.modulate = Color("#fff0ad") if points >= 75 else Color("#c8bbd6")
        spark_tween = spark_label.create_tween()
        spark_tween.tween_property(spark_label, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    if is_instance_valid(hammer_button) and hammer_button.is_inside_tree():
        if button_tween and button_tween.is_valid():
            button_tween.kill()
        hammer_button.pivot_offset = hammer_button.size * 0.5
        hammer_button.scale = Vector2(0.96, 0.96)
        button_tween = hammer_button.create_tween()
        button_tween.tween_property(hammer_button, "scale", Vector2.ONE, 0.14)

func _finish_round() -> void:
    if not running:
        return
    running = false
    hammer_button.disabled = true
    # Quality grades reflect hammer accuracy, not optional challenge bonuses.
    var percentage := float(score - challenge_bonus) / float(strikes_required * 100)
    var grade := "MASTERWORK" if percentage >= 0.85 else ("FINE CRAFT" if percentage >= 0.65 else ("FORGED" if percentage >= 0.4 else "ROUGH FORGE"))
    feedback_label.text = grade
    if grade == "MASTERWORK":
        _trigger_masterwork_effects()
    finished.emit("forge", score, {
        "completed": true,
        "quality": grade,
        "challenge_bonus": challenge_bonus,
        "challenge_hits": challenge_hits,
        "perfect_hits": perfect_hits,
        "strikes": strikes_done,
        "best_combo": best_combo,
        "accuracy": roundf(total_accuracy / float(strikes_required) * 1000.0) / 10.0,
        "ratings": strike_ratings.duplicate(),
        "item": item_name,
        "pattern": _pattern_description(),
        "target_history": target_history.duplicate()
    })

func _pattern_description() -> String:
    if pattern_title != "":
        return "%s • %s" % [item_name, pattern_title]
    match pattern_index:
        0: return "SWORD • STEADY CENTER"
        1: return "SHIELD • GUARD RHYTHM"
        2: return "WAR AXE • WIDE SWINGS"
        _: return "ARCANE STAFF • RUNE SEQUENCE"

func _challenge_description() -> String:
    if difficulty_level < 6:
        return "APPRENTICE FORGE • PRACTICE YOUR TIMING"
    var next_strike := strikes_done + 1
    if difficulty_level >= 16 and next_strike == strikes_required:
        return "✦ MASTER SEAL • PERFECT FINAL STRIKE +75"
    if next_strike % 3 == 0:
        return "✦ EMBER STRIKE • GREAT +10 / PERFECT +25"
    if difficulty_level >= 11:
        return "✦ PRECISION CHAIN • 3 PERFECT STRIKES +50"
    return "EMBER STRIKE EVERY THIRD HIT • BONUS POINTS"

func _target_description() -> String:
    var position := "CENTER"
    if base_target < 46.0:
        position = "LEFT"
    elif base_target > 54.0:
        position = "RIGHT"
    if drift_amp > 0.0:
        position += " (MOVING)"
    return "NEXT STRIKE %d / %d • TARGET %s" % [strikes_done + 1, strikes_required, position]

func _advance_pattern() -> void:
    base_target = float(pattern_targets[strikes_done % pattern_targets.size()])
    target_center = base_target
    if is_instance_valid(target_label):
        target_label.text = _target_description()
    if is_instance_valid(meter):
        meter.queue_redraw()

# Phase 34.3 — drawn in a separate mouse-transparent layer. No imported
# textures, global tweens, or gameplay callbacks are required.
func _trigger_forge_effects(points: int) -> void:
    fx_impact = 1.0
    fx_hammer_swing = 1.0
    fx_perfect = points == 100
    fx_glow = minf(1.0, float(strikes_done) / float(maxi(1, strikes_required)))
    fx_shake = 1.0 if points == 100 else (0.55 if points >= 75 else 0.22)
    var count := 24 if points == 100 else (14 if points >= 75 else 7)
    _spawn_sparks(count, points == 100)
    if is_instance_valid(fx_layer):
        fx_layer.queue_redraw()

func _trigger_masterwork_effects() -> void:
    fx_masterwork = true
    fx_impact = 1.7
    fx_shake = 1.0
    _spawn_sparks(64, true)
    if is_instance_valid(fx_layer):
        fx_layer.queue_redraw()

func _spawn_sparks(count: int, golden: bool) -> void:
    for i in range(count):
        var angle := randf_range(-PI * 0.92, -PI * 0.08)
        var velocity := Vector2(cos(angle), sin(angle)) * randf_range(70.0, 230.0)
        fx_sparks.append({
            "offset": Vector2.ZERO,
            "velocity": velocity,
            "life": randf_range(0.35, 0.8),
            "max_life": 0.8,
            "gold": golden,
            "size": randf_range(2.0, 5.5)
        })
    if fx_sparks.size() > 110:
        fx_sparks = fx_sparks.slice(fx_sparks.size() - 110)

func _update_forge_effects(delta: float) -> void:
    fx_elapsed += delta
    if fx_impact <= 0.0 and fx_sparks.is_empty() and fx_shake <= 0.0 and fx_hammer_swing <= 0.0 and not running:
        return
    fx_impact = maxf(0.0, fx_impact - delta * 2.0)
    fx_shake = maxf(0.0, fx_shake - delta * 6.0)
    fx_hammer_swing = maxf(0.0, fx_hammer_swing - delta * 4.0)
    for i in range(fx_sparks.size() - 1, -1, -1):
        var particle: Dictionary = fx_sparks[i]
        particle["life"] = float(particle["life"]) - delta
        if float(particle["life"]) <= 0.0:
            fx_sparks.remove_at(i)
            continue
        particle["offset"] = Vector2(particle["offset"]) + Vector2(particle["velocity"]) * delta
        particle["velocity"] = Vector2(particle["velocity"]) + Vector2(0.0, 250.0) * delta
        fx_sparks[i] = particle
    if is_instance_valid(fx_layer):
        fx_layer.queue_redraw()

func _draw_forge_effects() -> void:
    var sz := fx_layer.size
    if sz.x < 10.0 or sz.y < 10.0:
        return
    var center := Vector2(sz.x * 0.5, sz.y * 0.54)
    var wobble := Vector2(sin(fx_elapsed * 61.0), cos(fx_elapsed * 49.0)) * fx_shake * 5.0
    center += wobble
    # Hot metal starts red, then cools toward silver as the item is forged.
    var heat := 1.0 - fx_glow
    var steel := Color("#bfcbe0").lerp(Color("#ff6c2e"), heat * 0.85)
    var halo := Color("#ff782e", 0.11 + heat * 0.18 + fx_impact * 0.12)
    fx_layer.draw_circle(center, minf(sz.x, sz.y) * 0.29, halo)
    # Anvil silhouette and polished working surface.
    var anvil_rect := Rect2(center + Vector2(-90, 46), Vector2(180, 24))
    fx_layer.draw_rect(anvil_rect, Color("#20243c"))
    fx_layer.draw_rect(Rect2(center + Vector2(-54, 70), Vector2(108, 31)), Color("#11172c"))
    fx_layer.draw_line(center + Vector2(-90, 47), center + Vector2(90, 47), Color("#c8a46b"), 5.0)
    # Distinct item silhouettes keep the four forging recipes recognizable.
    match pattern_index:
        0: # sword
            fx_layer.draw_line(center + Vector2(0, -72), center + Vector2(0, 28), steel, 16.0)
            fx_layer.draw_line(center + Vector2(-29, 23), center + Vector2(29, 23), Color("#f5ce72"), 9.0)
            fx_layer.draw_line(center + Vector2(0, 26), center + Vector2(0, 48), Color("#755033"), 10.0)
        1: # shield
            var shield := PackedVector2Array([center + Vector2(-48,-42), center + Vector2(48,-42), center + Vector2(43,19), center + Vector2(0,47), center + Vector2(-43,19)])
            fx_layer.draw_colored_polygon(shield, steel)
            fx_layer.draw_polyline(shield + PackedVector2Array([shield[0]]), Color("#f3ca71"), 6.0)
        2: # axe
            fx_layer.draw_line(center + Vector2(0,-67), center + Vector2(0,42), Color("#a67949"), 13.0)
            var blade := PackedVector2Array([center + Vector2(-8,-59), center + Vector2(-65,-50), center + Vector2(-72,-12), center + Vector2(-8,-19)])
            fx_layer.draw_colored_polygon(blade, steel)
        _: # staff
            fx_layer.draw_line(center + Vector2(0,-58), center + Vector2(0,45), Color("#bba079"), 12.0)
            var crystal := PackedVector2Array([center + Vector2(0,-86), center + Vector2(25,-57), center + Vector2(0,-24), center + Vector2(-25,-57)])
            fx_layer.draw_colored_polygon(crystal, Color("#8ee9ff").lerp(Color("#ff8b40"), heat * 0.55))
    # Hammer is drawn above the item; the arc dips toward the impact point.
    var swing := fx_hammer_swing
    var hammer_head := center + Vector2(72.0 - swing * 36.0, -65.0 + swing * 52.0)
    fx_layer.draw_line(hammer_head + Vector2(8, -10), hammer_head + Vector2(43, -56), Color("#9b693d"), 12.0)
    fx_layer.draw_line(hammer_head + Vector2(-20,-18), hammer_head + Vector2(28,6), Color("#c9d1e1"), 21.0)
    if fx_impact > 0.0:
        var opacity := minf(1.0, fx_impact)
        var color := Color("#fff2a3", opacity) if fx_perfect or fx_masterwork else Color("#ffb76e", opacity)
        fx_layer.draw_arc(center, 27.0 + (1.0 - minf(fx_impact,1.0)) * 70.0, 0, TAU, 32, color, 5.0)
        if fx_perfect or fx_masterwork:
            fx_layer.draw_circle(center, 13.0 * opacity, Color("#fff3b8", opacity * 0.8))
    for particle in fx_sparks:
        var fade := clampf(float(particle["life"]) / float(particle["max_life"]), 0.0, 1.0)
        var spark_color := Color("#ffe69b", fade) if bool(particle["gold"]) else Color("#ff8a42", fade)
        fx_layer.draw_circle(center + Vector2(particle["offset"]), float(particle["size"]) * fade, spark_color)
