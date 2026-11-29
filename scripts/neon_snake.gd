extends Control
const TextSize = preload("res://scripts/text_size.gd")
const FantasyObjects = preload("res://scripts/fantasy_arcade_objects.gd")
const GameplayPop = preload("res://scripts/gameplay_pop.gd")

signal finished(game_id: String, score: int, extra: Dictionary)

const GRID_SIZE := 15
const Difficulty = preload("res://scripts/difficulty.gd")
const LevelData = preload("res://scripts/level_data.gd")
var difficulty_level: int = 1
const SKY := Color("#1b1045")
const AQUA := Color("#7af7d3")
const GOLD := Color("#ffe28c")
const PINK := Color("#ff88d6")

var snake: Array[Vector2i] = []
# Where each segment was one move ago; the board slides from there to `snake` so the snake glides instead of jumping cell to cell.
var prev_snake: Array[Vector2i] = []
var direction: Vector2i = Vector2i.RIGHT
var next_direction: Vector2i = Vector2i.RIGHT
var food: Vector2i = Vector2i(9, 7)
var score: int = 0
var eaten: int = 0
var playing: bool = false
var accumulator: float = 0.0
var touch_start: Vector2 = Vector2.ZERO
var swipe_anchor: Vector2 = Vector2.ZERO
var touch_active: bool = false
var queued_turns: Array[Vector2i] = []
# Level data (Phase 28). goal = stars to eat to clear the level; the run goes on until a crash or three_eaten (perfect run).
# goal 0 means the level has no data and the original endless rules apply.
var stones: Array[Vector2i] = []
var goal: int = 0
var three_eaten: int = 0
var step_start: float = 0.30
var step_min: float = 0.115
var speed_gain: float = 0.0035
var goal_reached: bool = false
var rng := RandomNumberGenerator.new()
var score_label: Label
var hint_label: Label
var board: SnakeBoard

func start_game() -> void:
    rng.randomize()
    _build_ui()
    _restart()

func _build_ui() -> void:
    var root := VBoxContainer.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_theme_constant_override("separation", 5)
    add_child(root)
    var title := Label.new()
    title.text = "NEON SNAKE"
    title.visible = false    # the bar above the game already shows it
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", TextSize.px(23))
    title.add_theme_color_override("font_color", AQUA)
    root.add_child(title)
    score_label = Label.new()
    score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    score_label.add_theme_font_size_override("font_size", TextSize.px(20))
    score_label.add_theme_color_override("font_color", GOLD)
    root.add_child(score_label)
    board = SnakeBoard.new()
    # Allow the square arena to occupy the full available content width.
    # Extra height prevents it from shrinking when placed in a ScrollContainer.
    board.custom_minimum_size = Vector2(0, 540)
    board.size_flags_vertical = Control.SIZE_EXPAND_FILL
    board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    board.mouse_filter = Control.MOUSE_FILTER_STOP
    board.gui_input.connect(_board_input)
    root.add_child(board)
    hint_label = Label.new()
    hint_label.text = "Swipe to steer • Collect stars"
    hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hint_label.add_theme_color_override("font_color", Color("#d7e4ff"))
    root.add_child(hint_label)
    var controls := GridContainer.new()
    controls.columns = 3
    controls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    root.add_child(controls)
    # Familiar D-pad arrangement: up above left/down/right.
    _add_spacer(controls)
    _add_control(controls, Vector2i.UP)
    _add_spacer(controls)
    _add_control(controls, Vector2i.LEFT)
    _add_control(controls, Vector2i.DOWN)
    _add_control(controls, Vector2i.RIGHT)
    var restart := Button.new()
    FantasyObjects.style_button(restart, false)
    restart.text = "↻  NEW RUN"
    restart.custom_minimum_size.y = 46
    restart.pressed.connect(_restart)
    root.add_child(restart)

func _add_spacer(parent: GridContainer) -> void:
    var spacer := Control.new()
    spacer.custom_minimum_size = Vector2(0, 88)
    spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    parent.add_child(spacer)

func _add_control(parent: GridContainer, heading: Vector2i) -> void:
    var b := Button.new()
    FantasyObjects.style_button(b, true)
    # Draw arrows as vector geometry rather than font glyphs. This avoids
    # missing-character squares and makes them clear on iPhone Safari.
    b.custom_minimum_size = Vector2(0, 88)
    b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    b.focus_mode = Control.FOCUS_NONE
    var normal := StyleBoxFlat.new()
    normal.bg_color = Color("#263b73")
    normal.border_color = Color("#67e8f9")
    normal.set_border_width_all(3)
    normal.set_corner_radius_all(19)
    b.add_theme_stylebox_override("normal", normal)
    var hover := normal.duplicate()
    hover.bg_color = Color("#345294")
    b.add_theme_stylebox_override("hover", hover)
    var pressed := normal.duplicate()
    pressed.bg_color = Color("#167c9b")
    b.add_theme_stylebox_override("pressed", pressed)
    b.pressed.connect(_steer.bind(heading))
    parent.add_child(b)
    var arrow := DirectionArrow.new()
    arrow.heading = heading
    arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
    arrow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    b.add_child(arrow)

class DirectionArrow extends Control:
    var heading: Vector2i = Vector2i.UP

    func _draw() -> void:
        var center: Vector2 = size * 0.5
        var axis: Vector2 = Vector2(heading)
        var side: Vector2 = Vector2(-axis.y, axis.x)
        var length: float = minf(size.x, size.y) * 0.30
        var width: float = length * 0.77
        var tip: Vector2 = center + axis * length
        var back: Vector2 = center - axis * length * 0.72
        var points := PackedVector2Array([
            tip,
            back + side * width,
            back - side * width
        ])
        draw_colored_polygon(points, Color("#f1fdff"))
        draw_circle(center - axis * length * 0.14, 3.5, Color("#a6faff"))

func _restart() -> void:
    difficulty_level = Difficulty.level("snake")
    _load_level()
    snake.clear()
    snake.append(Vector2i(6, 7))
    snake.append(Vector2i(5, 7))
    snake.append(Vector2i(4, 7))
    prev_snake = snake.duplicate()
    if board != null:
        board.t = 1.0
        board.old_food = Vector2i(-1, -1)
    direction = Vector2i.RIGHT
    next_direction = direction
    score = 0
    eaten = 0
    accumulator = 0.0
    queued_turns.clear()
    touch_active = false
    playing = true
    goal_reached = false
    _spawn_food()
    if goal > 0:
        hint_label.text = "LEVEL %d  |  Eat %d stars to clear it!" % [difficulty_level, goal]
    else:
        hint_label.text = "LEVEL %d  |  Swipe to turn and collect stars!" % difficulty_level
    _refresh()
    set_process(true)

# Reads this level's rules. Without level data the original speed curve is used and nothing else changes.
func _load_level() -> void:
    stones.clear()
    goal = 0
    three_eaten = 0
    var cfg: Dictionary = LevelData.get_level("snake", difficulty_level)
    var params: Dictionary = cfg.get("params", {})
    if params.has("goal"):
        goal = int(params["goal"])
        three_eaten = int(params.get("three_eaten", goal))
        step_start = float(params.get("step_start", 0.30))
        step_min = float(params.get("step_min", 0.115))
        speed_gain = float(params.get("speed_gain", 0.0035))
        for cell in params.get("stones", []):
            stones.append(Vector2i(int(cell[0]), int(cell[1])))
    else:
        step_start = maxf(0.155, 0.30 - float(difficulty_level - 1) * 0.016)
        step_min = 0.115
        speed_gain = 0.0035

func _step_time() -> float:
    return maxf(step_min, step_start - float(eaten) * speed_gain)

func _process(delta: float) -> void:
    if not playing:
        return
    accumulator += minf(delta, 0.1)
    if board != null:
        board.t = clampf(accumulator / maxf(0.001, _step_time()), 0.0, 1.0)
        board.queue_redraw()
    # Beginner levels leave more time to plan each turn. Speed grows
    # gradually with collected stars and the unlocked level.
    var step_time: float = _step_time()
    if accumulator >= step_time:
        accumulator -= step_time
        _step()

func _step() -> void:
    if not queued_turns.is_empty():
        next_direction = queued_turns.pop_front()
    direction = next_direction
    var head: Vector2i = snake[0] + direction
    if head.x < 0 or head.y < 0 or head.x >= GRID_SIZE or head.y >= GRID_SIZE or stones.has(head):
        _end_run()
        return
    var eating: bool = head == food
    var body_length: int = snake.size() if eating else snake.size() - 1
    for i in range(body_length):
        if head == snake[i]:
            _end_run()
            return
    prev_snake = snake.duplicate()
    board.t = 0.0
    board.old_food = food if eating else Vector2i(-1, -1)
    snake.insert(0, head)
    if eating:
        eaten += 1
        score += 10 + mini(eaten, 20)
        GameplayPop.celebrate(hint_label, "SNACK!  %d EATEN" % eaten, GOLD)
        if goal > 0 and eaten >= goal and not goal_reached:
            goal_reached = true
            GameplayPop.celebrate(hint_label, "LEVEL CLEARED!  Keep going for 3 stars", GOLD)
        if goal > 0 and eaten >= three_eaten:
            _refresh()
            _end_run()
            return
        if snake.size() >= GRID_SIZE * GRID_SIZE:
            _end_run()
            return
        _spawn_food()
    else:
        snake.pop_back()
    _refresh()

func _spawn_food() -> void:
    var open: Array[Vector2i] = []
    for y in range(GRID_SIZE):
        for x in range(GRID_SIZE):
            var candidate := Vector2i(x, y)
            if not snake.has(candidate) and not stones.has(candidate):
                open.append(candidate)
    if not open.is_empty():
        food = open[rng.randi_range(0, open.size() - 1)]

func _steer(heading: Vector2i) -> void:
    if not playing:
        return
    # Queue up to two turns, so quick gestures are not lost between ticks.
    var previous: Vector2i = queued_turns.back() if not queued_turns.is_empty() else next_direction
    if heading == previous or heading + previous == Vector2i.ZERO:
        return
    if queued_turns.size() < 2:
        queued_turns.append(heading)

func _board_input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed:
            touch_active = true
            swipe_anchor = event.position
        else:
            if touch_active:
                _consume_swipe(event.position)
            touch_active = false
    elif event is InputEventScreenDrag and touch_active:
        _consume_swipe(event.position)
    elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        if event.pressed:
            touch_active = true
            swipe_anchor = event.position
        else:
            if touch_active:
                _consume_swipe(event.position)
            touch_active = false
    elif event is InputEventMouseMotion and touch_active:
        _consume_swipe(event.position)

func _consume_swipe(position: Vector2) -> void:
    var vector: Vector2 = position - swipe_anchor
    if vector.length() < 16.0:
        return
    if absf(vector.x) > absf(vector.y):
        _steer(Vector2i.RIGHT if vector.x > 0.0 else Vector2i.LEFT)
    else:
        _steer(Vector2i.DOWN if vector.y > 0.0 else Vector2i.UP)
    swipe_anchor = position

func _unhandled_key_input(event: InputEvent) -> void:
    if not event is InputEventKey or not event.pressed:
        return
    match event.keycode:
        KEY_UP, KEY_W: _steer(Vector2i.UP)
        KEY_DOWN, KEY_S: _steer(Vector2i.DOWN)
        KEY_LEFT, KEY_A: _steer(Vector2i.LEFT)
        KEY_RIGHT, KEY_D: _steer(Vector2i.RIGHT)

func _refresh() -> void:
    if goal > 0:
        score_label.text = "SCORE  %d     STARS  %d / %d" % [score, eaten, goal]
    else:
        score_label.text = "SCORE  %d     STARS  %d" % [score, eaten]
    board.stones = stones
    board.snake = snake.duplicate()
    board.prev_snake = prev_snake
    board.food = food
    board.queue_redraw()

func _end_run() -> void:
    if not playing:
        return
    playing = false
    board.t = 1.0
    board.queue_redraw()
    hint_label.text = "Run complete! Tap NEW RUN to try again."
    finished.emit("snake", score, {"stars": eaten, "goal": goal, "completed": goal == 0 or eaten >= goal})

class SnakeBoard extends Control:
    var snake: Array[Vector2i] = []
    var food: Vector2i = Vector2i(9, 7)
    var stones: Array[Vector2i] = []
    var prev_snake: Array[Vector2i] = []
    var t: float = 1.0                          # 0 = segments at prev_snake, 1 = at snake
    var old_food: Vector2i = Vector2i(-1, -1)   # the star just eaten, shown until the head reaches it

    func _star_points(center: Vector2, cell: float, scale: float) -> PackedVector2Array:
        var pts := PackedVector2Array()
        for i in range(10):
            var angle: float = -PI / 2.0 + float(i) * PI / 5.0
            var radius: float = cell * (0.48 if i % 2 == 0 else 0.22) * scale
            pts.append(center + Vector2(cos(angle), sin(angle)) * radius)
        return pts

    func _draw() -> void:
        var side: float = minf(size.x, size.y) - 8.0
        if side < 20.0:
            return
        var cell: float = side / 15.0
        var origin: Vector2 = (size - Vector2(side, side)) * 0.5
        draw_rect(Rect2(origin, Vector2(side, side)), Color("#251451"), true)
        draw_rect(Rect2(origin, Vector2(side, side)), Color("#ffe19b"), false, 4.0)
        for i in range(1, 15):
            var offset: float = float(i) * cell
            draw_line(origin + Vector2(offset, 0), origin + Vector2(offset, side), Color("#536a9a", 0.24), 1.0)
            draw_line(origin + Vector2(0, offset), origin + Vector2(side, offset), Color("#536a9a", 0.24), 1.0)
        for rock in stones:
            var rect := Rect2(origin + Vector2(rock) * cell + Vector2.ONE * cell * 0.06, Vector2.ONE * cell * 0.88)
            draw_rect(rect, Color("#59507d"), true)
            draw_rect(rect, Color("#b9aee6"), false, 2.0)
            draw_line(rect.position + rect.size * Vector2(0.2, 0.3), rect.position + rect.size * Vector2(0.5, 0.2), Color("#d9d2f5", 0.7), 2.0)
        var center: Vector2 = origin + (Vector2(food) + Vector2(0.5, 0.5)) * cell
        var star_points := PackedVector2Array()
        for i in range(10):
            var angle: float = -PI / 2.0 + float(i) * PI / 5.0
            var radius: float = cell * (0.48 if i % 2 == 0 else 0.22)
            star_points.append(center + Vector2(cos(angle), sin(angle)) * radius)
        var pulse: float = 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.007)
        draw_circle(center, cell * (0.45 + 0.14 * pulse), Color("#ffd369", 0.15 + 0.18 * pulse))
        draw_colored_polygon(star_points, Color("#ffda68"))
        if old_food.x >= 0 and t < 1.0:
            var shrink: float = 1.0 - smoothstep(0.55, 1.0, t)
            # A star this small cannot be seen, and is too small to draw.
            if shrink > 0.05:
                draw_colored_polygon(_star_points(origin + (Vector2(old_food) + Vector2(0.5, 0.5)) * cell, cell, shrink), Color("#ffda68", shrink))
        # Each segment glides from where it was to where it is now.
        var points: Array[Vector2] = []
        for i in range(snake.size()):
            var from_cell: Vector2i = prev_snake[mini(i, prev_snake.size() - 1)] if not prev_snake.is_empty() else snake[i]
            var blend: Vector2 = Vector2(from_cell).lerp(Vector2(snake[i]), t)
            points.append(origin + blend * cell + Vector2.ONE * cell * 0.5)
        var body_color := Color("#52e5c7")
        for i in range(points.size() - 1):
            draw_line(points[i], points[i + 1], Color("#08152e", 0.7), cell * 0.78 + 2.0, true)
        for i in range(points.size() - 1):
            draw_line(points[i], points[i + 1], body_color, cell * 0.72, true)
        for i in range(snake.size() - 1, -1, -1):
            var pos: Vector2 = points[i]
            var radius: float = cell * (0.45 if i == 0 else 0.39)
            draw_circle(pos + Vector2(0, cell * 0.07), radius, Color("#08152e", 0.7))
            draw_circle(pos, radius, Color("#9affcb") if i == 0 else body_color)
            draw_arc(pos, radius, 0.0, TAU, 24, Color("#fff1a8", 0.9), 2.5)
            if i == 0:
                draw_circle(pos + Vector2(-cell * 0.14, -cell * 0.10), cell * 0.075, Color("#122c4e"))
                draw_circle(pos + Vector2(cell * 0.14, -cell * 0.10), cell * 0.075, Color("#122c4e"))
