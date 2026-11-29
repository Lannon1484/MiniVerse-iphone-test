extends Control
const TextSize = preload("res://scripts/text_size.gd")
const FantasyObjects = preload("res://scripts/fantasy_arcade_objects.gd")
const Difficulty = preload("res://scripts/difficulty.gd")
const LevelData = preload("res://scripts/level_data.gd")

signal finished(game_id: String, score: int, extra: Dictionary)

const ARENA := Color("#26134f")
const CYAN := Color("#55f0ed")
const PINK := Color("#ff668f")
const GOLD := Color("#ffdf8b")
const SLOT_X := [0.132, 0.2547, 0.3773, 0.5, 0.6227, 0.7453, 0.868]

# Level settings (from data/levels/dodge.json). Without level data these are the original rules.
var level := 1
var round_length := 35.0
var goal := 0
var spawn_start := 0.91
var spawn_min := 0.38
var spawn_decay := 0.010
var speed_start := 175.0
var speed_gain := 4.3
var aim_chance := 0.0
var aim_spread := 0.1
var drift_chance := 0.0
var drift_speed := 0.0
var wave_interval := 0.0
var wave_gap := 1
var wave_tight := 0.0
var wave_clock := 0.0
var goal_reached := false

var arena: Control
var hud: Label
var player_x: float = 0.5
var hazards: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()
var elapsed: float = 0.0
var spawn_clock: float = 0.0
var running: bool = false
var touch_down: bool = false
var score: int = 0
var dodge_glow: float = 0.0

func start_game() -> void:
    rng.randomize()
    var root := VBoxContainer.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_theme_constant_override("separation", 12)
    add_child(root)
    var title := Label.new()
    title.text = "NEON DODGE"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", TextSize.px(27))
    title.add_theme_color_override("font_color", CYAN)
    root.add_child(title)
    hud = Label.new()
    hud.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hud.add_theme_font_size_override("font_size", TextSize.px(22))
    hud.add_theme_color_override("font_color", GOLD)
    root.add_child(hud)
    arena = Control.new()
    arena.clip_contents = true
    arena.custom_minimum_size = Vector2(0, 460)
    arena.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    arena.size_flags_vertical = Control.SIZE_EXPAND_FILL
    arena.mouse_filter = Control.MOUSE_FILTER_STOP
    arena.draw.connect(_draw_arena)
    arena.gui_input.connect(_arena_input)
    root.add_child(arena)
    var tip := Label.new()
    tip.text = "DRAG TO MOVE  •  AVOID PINK BLOCKS"
    tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    tip.add_theme_font_size_override("font_size", TextSize.px(17))
    tip.add_theme_color_override("font_color", Color("#c9d9ff"))
    root.add_child(tip)
    var restart := Button.new()
    FantasyObjects.style_button(restart, false)
    restart.text = "RESTART RUN"
    restart.custom_minimum_size.y = 52
    restart.pressed.connect(_restart)
    root.add_child(restart)
    _restart()

func _load_level() -> void:
    goal = 0
    round_length = 35.0
    spawn_start = 0.91
    spawn_min = 0.38
    spawn_decay = 0.010
    speed_start = 175.0
    speed_gain = 4.3
    aim_chance = 0.0
    aim_spread = 0.1
    drift_chance = 0.0
    drift_speed = 0.0
    wave_interval = 0.0
    wave_gap = 1
    wave_tight = 0.0
    var cfg: Dictionary = LevelData.get_level("dodge", level)
    var params: Dictionary = cfg.get("params", {})
    if not params.has("round_length"):
        return
    goal = int(cfg.get("goal_score", 0))
    round_length = float(params["round_length"])
    spawn_start = float(params["spawn_start"])
    spawn_min = float(params["spawn_min"])
    spawn_decay = float(params["spawn_decay"])
    speed_start = float(params["speed_start"])
    speed_gain = float(params["speed_gain"])
    aim_chance = float(params["aim_chance"])
    aim_spread = float(params["aim_spread"])
    drift_chance = float(params["drift_chance"])
    drift_speed = float(params["drift_speed"])
    wave_interval = float(params["wave_interval"])
    wave_gap = int(params["wave_gap"])
    wave_tight = float(params.get("wave_tight", 0.0))

func _restart() -> void:
    level = Difficulty.level("dodge")
    _load_level()
    goal_reached = false
    wave_clock = wave_interval if wave_interval > 0.0 else 1.0e9
    player_x = 0.5
    elapsed = 0.0
    spawn_clock = 0.4
    hazards.clear()
    score = 0
    running = true
    touch_down = false
    _update_hud()
    if is_instance_valid(arena):
        arena.queue_redraw()

func _arena_input(event: InputEvent) -> void:
    if not running:
        return
    if event is InputEventScreenTouch:
        touch_down = event.pressed
        if event.pressed:
            _move_to(event.position.x)
            arena.accept_event()
    elif event is InputEventScreenDrag:
        _move_to(event.position.x)
        arena.accept_event()
    elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        touch_down = event.pressed
        if event.pressed:
            _move_to(event.position.x)
            arena.accept_event()
    elif event is InputEventMouseMotion and touch_down:
        _move_to(event.position.x)
        arena.accept_event()

func _move_to(x: float) -> void:
    player_x = clampf(x / maxf(arena.size.x, 1.0), 0.06, 0.94)
    arena.queue_redraw()

func _process(delta: float) -> void:
    if not running or not is_instance_valid(arena):
        return
    elapsed += delta
    score = mini(int(round_length), int(elapsed))
    if goal > 0 and score >= goal:
        goal_reached = true
    spawn_clock -= delta
    wave_clock -= delta
    if wave_interval > 0.0 and wave_clock <= 0.0:
        _spawn_wave()
        wave_clock = wave_interval
        spawn_clock = maxf(spawn_clock, 0.8)
    elif spawn_clock <= 0.0 and not (wave_interval > 0.0 and wave_clock < 0.8):
        _spawn_hazard()
        spawn_clock = maxf(spawn_min, spawn_start - elapsed * spawn_decay)
    var arena_height: float = maxf(arena.size.y, 1.0)
    var speed: float = speed_start + elapsed * speed_gain
    for index in range(hazards.size() - 1, -1, -1):
        var hazard: Dictionary = hazards[index]
        hazard["y"] = float(hazard["y"]) + speed * delta / arena_height
        hazard["x"] = float(hazard["x"]) + float(hazard.get("vx", 0.0)) * delta
        hazards[index] = hazard
        if float(hazard["y"]) > 1.12 or float(hazard["x"]) < -0.2 or float(hazard["x"]) > 1.2:
            hazards.remove_at(index)
        elif absf(float(hazard["y"]) - 0.86) < 0.048 and absf(float(hazard["x"]) - player_x) < 0.072:
            _finish_run()
            return
    _update_hud()
    arena.queue_redraw()
    if elapsed >= round_length:
        _finish_run()

func _spawn_hazard() -> void:
    var x: float = rng.randf_range(0.09, 0.91)
    if aim_chance > 0.0 and rng.randf() < aim_chance:
        x = clampf(player_x + rng.randf_range(-aim_spread, aim_spread), 0.09, 0.91)
    var vx := 0.0
    if drift_chance > 0.0 and rng.randf() < drift_chance:
        vx = drift_speed if rng.randf() < 0.5 else -drift_speed
    hazards.append({"x":x,"y":-0.05,"vx":vx})

# A full row of 7 hazards with 1-3 neighbouring slots missing: the way through.
func _spawn_wave() -> void:
    var gap: int = wave_gap
    if wave_tight > 0.0 and rng.randf() < wave_tight:
        gap = 1
    gap = clampi(gap, 1, 5)
    var first: int = rng.randi_range(0, 7 - gap)
    for k in range(7):
        if k >= first and k < first + gap:
            continue
        hazards.append({"x":float(SLOT_X[k]),"y":-0.05,"vx":0.0})

func _update_hud() -> void:
    if is_instance_valid(hud):
        if goal > 0:
            hud.text = "SURVIVED  %02d s  |  GOAL %d  |  ROUND %d" % [score, goal, int(round_length)]
        else:
            hud.text = "SURVIVED  %02d / 35 SEC" % score

func _finish_run() -> void:
    if not running:
        return
    running = false
    finished.emit("dodge", score, {"survived_seconds":score, "goal":goal, "completed":goal <= 0 or score >= goal, "full":score >= int(round_length)})

func _draw_arena() -> void:
    var w: float = arena.size.x
    var h: float = arena.size.y
    arena.draw_rect(Rect2(Vector2.ZERO, Vector2(w,h)), ARENA, true)
    arena.draw_rect(Rect2(Vector2(3,3), Vector2(w-6,h-6)), Color("#ffd77e",0.86), false, 3.0)
    for i in range(1, 6):
        var gx: float = w * float(i) / 6.0
        arena.draw_line(Vector2(gx, 0), Vector2(gx,h), Color("#c18cff",0.19), 1.0)
    for i in range(1, 10):
        var gy: float = h * float(i) / 10.0
        arena.draw_line(Vector2(0,gy), Vector2(w,gy), Color("#c18cff",0.14), 1.0)
    for hazard in hazards:
        var center := Vector2(float(hazard["x"]) * w, float(hazard["y"]) * h)
        var radius: float = minf(w * 0.045, 18.0)
        arena.draw_rect(Rect2(center - Vector2(radius-3.0,radius-3.0), Vector2(radius * 2.0-6.0,radius * 2.0-6.0)), PINK, true)
        arena.draw_rect(Rect2(center - Vector2(radius,radius), Vector2(radius * 2.0,radius * 2.0)), Color("#ffe2a0"), false, 3.0)
        arena.draw_rect(Rect2(center - Vector2(radius * 0.58,radius * 0.58), Vector2(radius * 1.16,radius * 1.16)), Color("#ffb1c5"), false, 2.0)
    var player_pos := Vector2(player_x * w, h * 0.86)
    var pulse: float = 0.5 + 0.5 * sin(elapsed * 8.0)
    arena.draw_circle(player_pos, 27.0 + pulse * 5.0, Color("#6bf6ff", 0.10 + 0.12 * pulse))
    arena.draw_arc(player_pos, 24.0 + pulse * 3.0, 0.0, TAU, 36, Color("#ffde86", 0.40 + 0.32 * pulse), 2.0)
    arena.draw_circle(player_pos, 21.0, Color(0.25,0.95,0.9,0.17))
    arena.draw_circle(player_pos, 16.0, Color("#ffe49b"))
    arena.draw_circle(player_pos, 12.0, CYAN)
    arena.draw_circle(player_pos + Vector2(-3.0,-3.0), 5.0, Color.WHITE)
    arena.draw_arc(player_pos, 19.0, 0.0, TAU, 28, CYAN, 2.0)
