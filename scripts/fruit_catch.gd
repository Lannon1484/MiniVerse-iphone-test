extends Control
const TextSize = preload("res://scripts/text_size.gd")

const FantasyObjects = preload("res://scripts/fantasy_arcade_objects.gd")
const Difficulty = preload("res://scripts/difficulty.gd")
const LevelData = preload("res://scripts/level_data.gd")

signal finished(game_id: String, score: int, extra: Dictionary)

const ROUND_SECONDS := 40.0
const SWAY_AMP := 0.07
const SWAY_W := 2.2
const GOLD := Color("#ffd23d")

# Level settings (from data/levels/fruit.json). Without level data these are the original rules.
var level := 1
var round_length := ROUND_SECONDS
var goal := 0
var three_score := 0
var spawn_start := 0.82
var spawn_min := 0.32
var spawn_decay := 0.008
var speed_start := 160.0
var speed_gain := 4.0
var bomb_start := 0.10
var bomb_max := 0.24
var bomb_ramp := 0.003
var catch_half := 0.115
var gold_chance := 0.0
var gold_value := 30
var sway_chance := 0.0
var goal_reached := false
const BG := Color("#211a45")
const FRUIT_COLORS := [Color("#ff55cc"), Color("#ffd15a"), Color("#42d77d"), Color("#ff963a")]
const BOMB_COLOR := Color("#35324c")

var arena: Control
var hud: Label
var rng := RandomNumberGenerator.new()
var objects: Array[Dictionary] = []
var player_x: float = 0.5
var elapsed: float = 0.0
var spawn_timer: float = 0.0
var score: int = 0
var fruit_caught: int = 0
var bombs_hit: int = 0
var running: bool = false
var pointer_down: bool = false
var catch_flash: float = 0.0
var catch_x: float = 0.5

func start_game() -> void:
    rng.randomize()
    var root := VBoxContainer.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_theme_constant_override("separation", 10)
    add_child(root)
    var title := Label.new()
    title.text = "FRUIT CATCH"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", TextSize.px(29))
    title.add_theme_color_override("font_color", Color("#ffcd79"))
    root.add_child(title)
    hud = Label.new()
    hud.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hud.add_theme_font_size_override("font_size", TextSize.px(20))
    hud.add_theme_color_override("font_color", Color("#f6f1e8"))
    root.add_child(hud)
    arena = Control.new()
    arena.clip_contents = true
    arena.custom_minimum_size = Vector2(0, 440)
    arena.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    arena.size_flags_vertical = Control.SIZE_EXPAND_FILL
    arena.mouse_filter = Control.MOUSE_FILTER_STOP
    arena.draw.connect(_draw_arena)
    arena.gui_input.connect(_arena_input)
    root.add_child(arena)
    var tip := Label.new()
    tip.text = "DRAG THE BASKET  •  CATCH FRUIT  •  AVOID BOMBS"
    tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    tip.add_theme_font_size_override("font_size", TextSize.px(17))
    root.add_child(tip)
    var restart := Button.new()
    restart.text = "RESTART ROUND"
    restart.custom_minimum_size.y = 52
    restart.add_theme_stylebox_override("normal", FantasyObjects.action_button(true))
    restart.add_theme_stylebox_override("hover", FantasyObjects.surface(Color("#3a86ee")))
    restart.add_theme_stylebox_override("pressed", FantasyObjects.surface(Color("#1955ad")))
    restart.add_theme_color_override("font_color", Color.WHITE)
    restart.pressed.connect(_restart)
    root.add_child(restart)
    _restart()

func _load_level() -> void:
    goal = 0
    three_score = 0
    round_length = ROUND_SECONDS
    spawn_start = 0.82
    spawn_min = 0.32
    spawn_decay = 0.008
    speed_start = 160.0
    speed_gain = 4.0
    bomb_start = 0.10
    bomb_max = 0.24
    bomb_ramp = 0.003
    catch_half = 0.115
    gold_chance = 0.0
    gold_value = 30
    sway_chance = 0.0
    var cfg: Dictionary = LevelData.get_level("fruit", level)
    var params: Dictionary = cfg.get("params", {})
    if not params.has("round_length"):
        return
    goal = int(cfg.get("goal_score", 0))
    three_score = int((cfg.get("stars", {}) as Dictionary).get("three_score", 0))
    round_length = float(params["round_length"])
    spawn_start = float(params["spawn_start"])
    spawn_min = float(params["spawn_min"])
    spawn_decay = float(params["spawn_decay"])
    speed_start = float(params["speed_start"])
    speed_gain = float(params["speed_gain"])
    bomb_start = float(params["bomb_start"])
    bomb_max = float(params["bomb_max"])
    bomb_ramp = float(params["bomb_ramp"])
    catch_half = float(params["catch_half"])
    gold_chance = float(params["gold_chance"])
    gold_value = int(params["gold_value"])
    sway_chance = float(params["sway_chance"])

func _restart() -> void:
    level = Difficulty.level("fruit")
    _load_level()
    goal_reached = false
    objects.clear()
    player_x = 0.5
    elapsed = 0.0
    spawn_timer = 0.5
    score = 0
    fruit_caught = 0
    bombs_hit = 0
    running = true
    pointer_down = false
    catch_flash = 0.0
    _update_hud()
    if is_instance_valid(arena):
        arena.queue_redraw()

func _arena_input(event: InputEvent) -> void:
    if not running:
        return
    if event is InputEventScreenTouch:
        pointer_down = event.pressed
        if event.pressed:
            _move_basket(event.position.x)
            arena.accept_event()
    elif event is InputEventScreenDrag:
        _move_basket(event.position.x)
        arena.accept_event()
    elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        pointer_down = event.pressed
        if event.pressed:
            _move_basket(event.position.x)
            arena.accept_event()
    elif event is InputEventMouseMotion and pointer_down:
        _move_basket(event.position.x)
        arena.accept_event()

func _move_basket(x: float) -> void:
    player_x = clampf(x / maxf(arena.size.x, 1.0), 0.09, 0.91)
    arena.queue_redraw()

func _process(delta: float) -> void:
    if not running or not is_instance_valid(arena):
        return
    elapsed += delta
    catch_flash = maxf(0.0, catch_flash - delta)
    spawn_timer -= delta
    if spawn_timer <= 0.0:
        _spawn_object()
        spawn_timer = maxf(spawn_min, spawn_start - elapsed * spawn_decay)
    var speed: float = speed_start + elapsed * speed_gain
    var arena_height: float = maxf(arena.size.y, 1.0)
    for i in range(objects.size() - 1, -1, -1):
        var item: Dictionary = objects[i]
        item["y"] = float(item["y"]) + speed * delta / arena_height
        if bool(item.get("sway", false)):
            item["x"] = float(item["base"]) + SWAY_AMP * sin(float(item["phase"]) + elapsed * SWAY_W)
        objects[i] = item
        if float(item["y"]) >= 0.86 and float(item["y"]) <= 0.97 and absf(float(item["x"]) - player_x) < catch_half:
            if bool(item["bomb"]):
                bombs_hit += 1
                objects.remove_at(i)
                _finish()
                return
            score += gold_value if bool(item.get("gold", false)) else 10
            if goal > 0 and score >= goal:
                goal_reached = true
            fruit_caught += 1
            catch_flash = 0.36
            catch_x = float(item["x"])
            objects.remove_at(i)
        elif float(item["y"]) > 1.08:
            objects.remove_at(i)
    _update_hud()
    arena.queue_redraw()
    if elapsed >= round_length:
        _finish()

func _spawn_object() -> void:
    var bomb_chance: float = minf(bomb_max, bomb_start + elapsed * bomb_ramp)
    var x: float = rng.randf_range(0.10, 0.90)
    var is_bomb: bool = rng.randf() < bomb_chance
    var is_gold: bool = (not is_bomb) and gold_chance > 0.0 and rng.randf() < gold_chance
    var sways: bool = sway_chance > 0.0 and rng.randf() < sway_chance
    objects.append({
        "x": x,
        "base": x,
        "y": -0.05,
        "bomb": is_bomb,
        "gold": is_gold,
        "sway": sways,
        "phase": rng.randf_range(0.0, TAU),
        "color": rng.randi_range(0, FRUIT_COLORS.size() - 1)
    })

func _update_hud() -> void:
    if is_instance_valid(hud):
        if goal > 0:
            hud.text = "SCORE %d / %d    FRUIT %d    TIME %ds" % [score, goal, fruit_caught, maxi(0, int(ceil(round_length - elapsed)))]
        else:
            hud.text = "SCORE %d    FRUIT %d    TIME %ds" % [score, fruit_caught, maxi(0, int(ceil(ROUND_SECONDS - elapsed)))]

func _draw_arena() -> void:
    var w: float = arena.size.x
    var h: float = arena.size.y
    arena.draw_rect(Rect2(Vector2.ZERO, Vector2(w, h)), BG)
    arena.draw_rect(Rect2(Vector2(3,3), Vector2(w-6,h-6)), Color("#ffdc87",0.84), false, 3.0)
    for i in range(1, 6):
        var gx: float = w * float(i) / 6.0
        arena.draw_line(Vector2(gx, 0), Vector2(gx, h), Color("#ab7fd2",0.20), 1.0)
    for item in objects:
        var pos := Vector2(float(item["x"]) * w, float(item["y"]) * h)
        if bool(item["bomb"]):
            arena.draw_circle(pos, 22.0, Color("#ffb3d7",0.30))
            arena.draw_circle(pos, 19.0, BOMB_COLOR)
            arena.draw_arc(pos, 19.0, 0.0, TAU, 28, Color("#ffdc87"), 2.5)
            arena.draw_circle(pos + Vector2(-6, -5), 4.0, Color("#aaa8c4"))
            arena.draw_line(pos + Vector2(4, -16), pos + Vector2(11, -27), Color("#ffcd79"), 3.0)
        else:
            arena.draw_circle(pos, 21.0, Color("#ffe6a8"))
            arena.draw_circle(pos, 18.0, GOLD if bool(item.get("gold", false)) else FRUIT_COLORS[int(item["color"])])
            arena.draw_circle(pos + Vector2(-5, -6), 5.0, Color(1, 1, 1, 0.28))
            arena.draw_line(pos + Vector2(1, -18), pos + Vector2(5, -26), Color("#8ce9a0"), 4.0)
    if catch_flash > 0.0:
        var flash: float = catch_flash / 0.36
        var sparkle_center := Vector2(catch_x * w, h * 0.88)
        arena.draw_circle(sparkle_center, 32.0 * (1.0 - flash) + 9.0, Color("#ffe28c", 0.32 * flash))
        arena.draw_arc(sparkle_center, 30.0 * (1.0 - flash) + 12.0, 0.0, TAU, 32, Color("#fff4b9", flash), 3.0)
    var center := Vector2(player_x * w, h * 0.9)
    var k: float = clampf(catch_half / 0.115, 0.55, 1.2)       # the basket shrinks with the catch zone
    arena.draw_rect(Rect2(center + Vector2(-39, -7) * Vector2(k, 1.0), Vector2(78.0 * k, 28)), Color("#9651ae"))
    arena.draw_line(center + Vector2(-36.0 * k, 14), center + Vector2(36.0 * k, 14), Color("#ffe6aa"), 3.0)
    arena.draw_rect(Rect2(center + Vector2(-43.0 * k, -11), Vector2(86.0 * k, 10)), Color("#ffcd79"))
    arena.draw_arc(center + Vector2(0, -9), 38.0 * k, PI, TAU, 24, Color("#ffe1a0"), 3.0)

func _finish() -> void:
    if not running:
        return
    running = false
    finished.emit("fruit", score, {"fruit_caught": fruit_caught, "bombs_hit": bombs_hit, "goal": goal, "completed": (score >= goal) if goal > 0 else bombs_hit == 0})
