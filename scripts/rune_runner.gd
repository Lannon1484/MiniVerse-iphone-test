extends Control
const TextSize = preload("res://scripts/text_size.gd")
const FantasyObjects = preload("res://scripts/fantasy_arcade_objects.gd")
# Rune Runner: three-lane, mobile-friendly fantasy runner.
signal finished(game_id: String, score: int, extra: Dictionary)
signal gameplay_sound(kind: String)
const Difficulty = preload("res://scripts/difficulty.gd")
const LevelData = preload("res://scripts/level_data.gd")
const ROUND_TIME := 40.0
const GOLD := Color("#ffe39a")
const AQUA := Color("#76edee")
const PINK := Color("#ff77ae")
var rng := RandomNumberGenerator.new()
var arena: Control
var hud: Label
var left_button: Button
var right_button: Button
var player_lane: int = 1
var objects: Array[Dictionary] = []
var elapsed: float = 0.0
var spawn_timer: float = 0.0
var score: int = 0
var goal: int = 60
var level: int = 1
var running: bool = false
var swipe_origin: Vector2 = Vector2.ZERO
var touch_active: bool = false
var pulse: float = 0.0

# Level settings (from data/levels/runner.json). Without level data the original rules apply (data_mode = false).
var data_mode := false
var three_score := 0
var round_length := ROUND_TIME
var spawn_start := 1.05
var spawn_min := 0.49
var spawn_decay := 0.004
var speed_start := 0.31
var speed_gain := 0.003
var hazard_chance := 0.38
var wall_chance := 0.0
var gold_chance := 0.0
var gold_value := 30
var rune_points := 0
var last_free := 1
var goal_reached := false

func start_game() -> void:
    rng.randomize()
    level = Difficulty.level("runner")
    goal = 60 + mini(level - 1, 4) * 15 if level <= 5 else int(round(120.0 * (1.0 + 0.10 * float(level - 5))))
    _load_level()
    # Keep HUD and lane graphics below the top frame, even on short phones.
    var inset := MarginContainer.new()
    inset.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    # Keep HUD text safely inside the decorative game frame.
    inset.add_theme_constant_override("margin_top", 28)
    inset.add_theme_constant_override("margin_left", 12)
    inset.add_theme_constant_override("margin_right", 12)
    inset.add_theme_constant_override("margin_bottom", 12)
    add_child(inset)
    var root := VBoxContainer.new()
    root.add_theme_constant_override("separation", 8)
    inset.add_child(root)
    hud = Label.new()
    hud.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hud.add_theme_font_size_override("font_size", TextSize.px(18))
    hud.add_theme_color_override("font_color", GOLD)
    root.add_child(hud)
    var hint := Label.new()
    hint.text = "SWIPE OR TAP • DODGE CRYSTALS • GRAB RUNES"
    hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    hint.add_theme_font_size_override("font_size", TextSize.px(12))
    hint.add_theme_color_override("font_color", Color("#e5d7ff"))
    root.add_child(hint)
    arena = Control.new()
    arena.clip_contents = true
    arena.custom_minimum_size = Vector2(0, 290)
    arena.size_flags_vertical = Control.SIZE_EXPAND_FILL
    arena.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    arena.mouse_filter = Control.MOUSE_FILTER_STOP
    arena.draw.connect(_draw_arena)
    arena.gui_input.connect(_arena_input)
    root.add_child(arena)
    var controls := HBoxContainer.new()
    controls.add_theme_constant_override("separation", 12)
    root.add_child(controls)
    left_button = _arrow_button("◀  LEFT", controls)
    right_button = _arrow_button("RIGHT  ▶", controls)
    left_button.pressed.connect(_change_lane.bind(-1))
    right_button.pressed.connect(_change_lane.bind(1))
    _reset_run()

func _load_level() -> void:
    data_mode = false
    three_score = 0
    round_length = ROUND_TIME
    wall_chance = 0.0
    gold_chance = 0.0
    var cfg: Dictionary = LevelData.get_level("runner", level)
    var params: Dictionary = cfg.get("params", {})
    if not params.has("round_length"):
        return
    data_mode = true
    goal = int(cfg.get("goal_score", 0))
    three_score = int((cfg.get("stars", {}) as Dictionary).get("three_score", 0))
    round_length = float(params["round_length"])
    spawn_start = float(params["spawn_start"])
    spawn_min = float(params["spawn_min"])
    spawn_decay = float(params["spawn_decay"])
    speed_start = float(params["speed_start"])
    speed_gain = float(params["speed_gain"])
    hazard_chance = float(params["hazard_chance"])
    wall_chance = float(params["wall_chance"])
    gold_chance = float(params["gold_chance"])
    gold_value = int(params["gold_value"])

func _arrow_button(caption: String, parent: HBoxContainer) -> Button:
    var button := Button.new()
    FantasyObjects.style_button(button, true)
    button.text = caption
    button.custom_minimum_size.y = 58
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    button.add_theme_font_size_override("font_size", TextSize.px(20))
    var style := StyleBoxFlat.new()
    style.bg_color = Color("#6840a9")
    style.border_color = GOLD
    style.set_border_width_all(3)
    style.set_corner_radius_all(12)
    button.add_theme_stylebox_override("normal", style)
    var pressed_style := style.duplicate()
    pressed_style.bg_color = Color("#a167d2")
    button.add_theme_stylebox_override("pressed", pressed_style)
    parent.add_child(button)
    return button

func _reset_run() -> void:
    player_lane = 1
    objects.clear()
    elapsed = 0.0
    spawn_timer = 1.0
    score = 0
    rune_points = 0
    last_free = 1
    goal_reached = false
    pulse = 0.0
    running = true
    _update_hud()
    arena.queue_redraw()

func _change_lane(direction: int) -> void:
    if not running:
        return
    player_lane = clampi(player_lane + direction, 0, 2)
    arena.queue_redraw()

func _arena_input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed:
            swipe_origin = event.position
            touch_active = true
        elif touch_active:
            _handle_swipe(event.position)
            touch_active = false
        arena.accept_event()
    elif event is InputEventScreenDrag and touch_active:
        if absf(event.position.x - swipe_origin.x) > 48.0:
            _handle_swipe(event.position)
            swipe_origin = event.position
        arena.accept_event()
    elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        if event.pressed:
            swipe_origin = event.position
            touch_active = true
        elif touch_active:
            _handle_swipe(event.position)
            touch_active = false
        arena.accept_event()
    elif event is InputEventMouseMotion and touch_active and absf(event.position.x - swipe_origin.x) > 48.0:
        _handle_swipe(event.position)
        swipe_origin = event.position
        arena.accept_event()

func _handle_swipe(end_position: Vector2) -> void:
    var dx: float = end_position.x - swipe_origin.x
    if absf(dx) > 32.0:
        _change_lane(1 if dx > 0.0 else -1)

func _process(delta: float) -> void:
    if not running or not is_instance_valid(arena):
        return
    elapsed = minf(round_length, elapsed + delta)
    pulse += delta
    spawn_timer -= delta
    if spawn_timer <= 0.0:
        _spawn_object()
        if data_mode:
            spawn_timer = maxf(spawn_min, spawn_start - elapsed * spawn_decay)
        else:
            spawn_timer = maxf(0.49, 1.05 - float(level - 1) * 0.035 - elapsed * 0.004)
    var speed: float = 0.31 + float(level - 1) * 0.012 + elapsed * 0.003
    if data_mode:
        speed = speed_start + elapsed * speed_gain
    for i in range(objects.size() - 1, -1, -1):
        var item: Dictionary = objects[i]
        item["y"] = float(item["y"]) + speed * delta
        if float(item["y"]) >= 0.84 and not bool(item["hit"]):
            item["hit"] = true
            if int(item["lane"]) == player_lane:
                if str(item["type"]) == "hazard":
                    if data_mode:
                        score = rune_points + int(elapsed)
                    _end_run()
                    return
                var worth: int = int(item.get("value", 12))
                rune_points += worth
                score += worth
                gameplay_sound.emit("collect")
                objects.remove_at(i)
                continue
        if float(item["y"]) > 1.12:
            objects.remove_at(i)
        else:
            objects[i] = item
    # Time contributes a modest survival score without overwhelming
    # rune-collection skill.
    if data_mode:
        score = rune_points + int(elapsed)
        if score >= goal:
            goal_reached = true
    else:
        score = maxi(score, int(elapsed))
    _update_hud()
    arena.queue_redraw()
    if elapsed >= round_length:
        _end_run()

func _spawn_object() -> void:
    if data_mode and elapsed >= 3.0 and rng.randf() < wall_chance:
        _spawn_wall()
        return
    # Never block all lanes. A single obstacle always leaves two escape lanes.
    var lane: int = rng.randi_range(0, 2)
    # Guarantee the first two spawns are collectibles so players can
    # learn lane changes before hazards appear.
    var hazard_share: float = hazard_chance if data_mode else 0.38
    var kind: String = "rune" if elapsed < 3.0 or rng.randf() >= hazard_share else "hazard"
    objects.append({"lane":lane,"y":-0.07,"type":kind,"hit":false,"value":_rune_value()})

func _rune_value() -> int:
    if data_mode and gold_chance > 0.0 and rng.randf() < gold_chance:
        return gold_value
    return 12

# A wall: crystals in two lanes. The free lane is at most one lane away from the previous wall's free lane, and holds a rune 70% of the time.
func _spawn_wall() -> void:
    var choices: Array[int] = []
    for lane in range(3):
        if absi(lane - last_free) <= 1:
            choices.append(lane)
    var free: int = choices[rng.randi_range(0, choices.size() - 1)]
    for lane in range(3):
        if lane != free:
            objects.append({"lane":lane,"y":-0.07,"type":"hazard","hit":false,"value":0})
    if rng.randf() < 0.7:
        objects.append({"lane":free,"y":-0.07,"type":"rune","hit":false,"value":_rune_value()})
    last_free = free

func _update_hud() -> void:
    if is_instance_valid(hud):
        hud.text = "SCORE %d / %d   •   TIME %02d / %d" % [score, goal, int(elapsed), int(round_length)]

func _end_run() -> void:
    if not running:
        return
    running = false
    finished.emit("runner", score, {"goal": goal, "completed": score >= goal, "runes": rune_points})

func _draw_arena() -> void:
    var w: float = arena.size.x
    var h: float = arena.size.y
    var left: float = w * 0.08
    var span: float = w * 0.84
    arena.draw_rect(Rect2(Vector2.ZERO, Vector2(w, h)), Color("#291650"), true)
    arena.draw_rect(Rect2(Vector2(3, 3), Vector2(w - 6, h - 6)), GOLD, false, 3.0)
    for lane in range(3):
        var lane_x: float = left + span * (float(lane) + 0.5) / 3.0
        var half_width: float = span / 6.0
        arena.draw_rect(Rect2(Vector2(lane_x - half_width + 4.0, 10), Vector2(half_width * 2.0 - 8.0, h - 20.0)), Color("#6b3bb0", 0.26), true)
        arena.draw_line(Vector2(lane_x, 0), Vector2(lane_x, h), Color("#bd83ff", 0.20), 2.0)
        for step in range(9):
            var yy: float = fposmod(float(step) * 75.0 + elapsed * 110.0, h)
            arena.draw_line(Vector2(lane_x - half_width + 9.0, yy), Vector2(lane_x + half_width - 9.0, yy), Color("#ffd988", 0.28), 2.0)
    for item in objects:
        var x: float = left + span * (float(int(item["lane"])) + 0.5) / 3.0
        var y: float = float(item["y"]) * h
        var r: float = minf(span / 11.0, 23.0)
        if str(item["type"]) == "rune":
            arena.draw_circle(Vector2(x, y), r + 5.0, Color("#ff77ae", 0.20))
            arena.draw_colored_polygon(PackedVector2Array([Vector2(x,y-r),Vector2(x+r*0.70,y),Vector2(x,y+r),Vector2(x-r*0.70,y)]), Color("#ffd23d") if int(item.get("value", 12)) > 12 else PINK)
            arena.draw_circle(Vector2(x, y), 5.0, GOLD)
        else:
            arena.draw_colored_polygon(PackedVector2Array([Vector2(x,y-r),Vector2(x+r,y+r),Vector2(x-r,y+r)]), AQUA)
            arena.draw_line(Vector2(x, y-r), Vector2(x+r,y+r), GOLD, 3.0)
            arena.draw_line(Vector2(x+r,y+r), Vector2(x-r,y+r), GOLD, 3.0)
    var hero_x: float = left + span * (float(player_lane) + 0.5) / 3.0
    var hero_y: float = h * 0.84
    var glow: float = 3.0 + 2.0 * sin(pulse * 6.0)
    arena.draw_circle(Vector2(hero_x, hero_y), 22.0 + glow, Color("#65efff", 0.18))
    arena.draw_circle(Vector2(hero_x, hero_y), 19.0, GOLD)
    arena.draw_circle(Vector2(hero_x, hero_y), 15.0, Color("#aa68f1"))
    arena.draw_colored_polygon(PackedVector2Array([Vector2(hero_x,hero_y-13),Vector2(hero_x+10,hero_y+8),Vector2(hero_x-10,hero_y+8)]), Color("#f4e5ff"))
