extends "res://scripts/games/mini_base.gd"
# Phase 50: Ice Glide. The penguin slides until a rock or the edge stops it. Slide onto the fish in as few moves as you can.
const Rules = preload("res://scripts/games/ice_glide_rules.gd")
const DIR_NAMES := ["UP", "RIGHT", "DOWN", "LEFT"]

var cols := 5
var rows := 5
var rocks: Array = []
var start_cell := 0
var goal_cell := 0
var par := 0
var solution: Array = []
var player := 0
var shown_pos := Vector2.ZERO
var shown_ready := false
var trail: Array = []
var buttons: Array = []
var reset_button: Button
var clock := 0.0

func start_game() -> void:
    game_id = "glide"
    _load_level()
    cols = int(params.get("cols", 5))
    rows = int(params.get("rows", 5))
    rocks = []
    for v in params.get("rocks", []):
        rocks.append(int(v))
    start_cell = int(params.get("start", 0))
    goal_cell = int(params.get("goal", cols * rows - 1))
    solution = []
    for v in params.get("solution", []):
        solution.append(int(v))
    par = int(params.get("par", solution.size()))
    if not params.has("cols"):
        # No level data: an open 3x3 board; two slides reach the goal.
        cols = 3
        rows = 3
        rocks = []
        start_cell = 0
        goal_cell = 8
        solution = [1, 2]
        par = 2
    player = start_cell
    _build_frame("ICE GLIDE", "", 460.0)
    field.draw_cb = _draw_field
    field.input_cb = _on_input
    var pad := HBoxContainer.new()
    pad.add_theme_constant_override("separation", 8)
    root_box.add_child(pad)
    for d in range(4):
        var b := Button.new()
        b.text = DIR_NAMES[d]
        b.custom_minimum_size = Vector2(0, 56)
        b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        b.pressed.connect(slide_dir.bind(d))
        pad.add_child(b)
        buttons.append(b)
    reset_button = Button.new()
    reset_button.text = "RESET"
    reset_button.custom_minimum_size = Vector2(0, 48)
    reset_button.pressed.connect(reset_board)
    root_box.add_child(reset_button)
    if is_instance_valid(hint_label):
        hint_label.text = "Level %d: you slide until something stops you. Reach the fish in %d slides (par). Tap beside the penguin or use the buttons." % [difficulty_level, par]
    running = true

func _process(delta: float) -> void:
    clock += delta
    var target: Vector2 = _cell_center(player)
    if not shown_ready:
        shown_pos = target
        shown_ready = true
    shown_pos = shown_pos.lerp(target, clampf(delta * 14.0, 0.0, 1.0))
    _redraw()

func _layout() -> Dictionary:
    var s: Vector2 = field.size if is_instance_valid(field) else Vector2.ZERO
    if s.x < 60.0 or s.y < 60.0:
        s = Vector2(520.0, 460.0)
    var cell: float = minf(minf((s.x - 24.0) / float(cols), (s.y - 40.0) / float(rows)), 76.0)
    return {"cell": cell, "origin": Vector2((s.x - cell * float(cols)) * 0.5, (s.y - 28.0 - cell * float(rows)) * 0.5 + 4.0)}

func _cell_center(i: int) -> Vector2:
    var lay: Dictionary = _layout()
    var cell: float = lay["cell"]
    var o: Vector2 = lay["origin"]
    return o + Vector2(float(i % cols) + 0.5, floorf(float(i) / float(cols)) + 0.5) * cell

# A tap picks the direction in which it lies furthest from the penguin.
func _on_input(event: InputEvent) -> void:
    var p: Vector2 = _tap_position(event)
    if p.x < 0.0:
        return
    var d: Vector2 = p - _cell_center(player)
    if d.length() < 8.0:
        return
    if absf(d.x) > absf(d.y):
        slide_dir(1 if d.x > 0.0 else 3)
    else:
        slide_dir(2 if d.y > 0.0 else 0)

# Slides the penguin. Returns true when the slide moved it.
func slide_dir(d: int) -> bool:
    if not running or d < 0 or d > 3:
        return false
    var r: Dictionary = Rules.slide(cols, rows, rocks, player, d, goal_cell)
    if not bool(r["moved"]):
        gameplay_sound.emit("oops")
        return false
    trail.append(player)
    player = int(r["end"])
    moves += 1
    gameplay_sound.emit("connect")
    if bool(r["goal"]):
        _finish()
    return true

func reset_board() -> void:
    if not running:
        return
    player = start_cell
    trail.clear()
    moves = 0
    gameplay_sound.emit("oops")

func _finish() -> void:
    running = false
    var points: int = maxi(25, 500 - maxi(0, moves - par) * 20)
    finished.emit("glide", points, {"won": true, "completed": true, "moves": moves, "par": par, "undos_used": 0})

func _draw_field(f: Control) -> void:
    var lay: Dictionary = _layout()
    var cell: float = lay["cell"]
    var o: Vector2 = lay["origin"]
    for i in range(cols * rows):
        var rect := Rect2(o + Vector2(float(i % cols), floorf(float(i) / float(cols))) * cell, Vector2(cell, cell)).grow(-1.5)
        f.draw_rect(rect, Color("#cdeeff") if (i % cols + floori(float(i) / float(cols))) % 2 == 0 else Color("#b8e2f8"))
        if rocks.has(i):
            f.draw_circle(rect.get_center() + Vector2(0, 3), cell * 0.36, Color("#3b4a63"))
            f.draw_circle(rect.get_center() + Vector2(-cell * 0.1, -cell * 0.08), cell * 0.28, Color("#6f819f"))
    for t in trail:
        f.draw_circle(_cell_center(int(t)), cell * 0.09, Color(0.3, 0.5, 0.8, 0.5))
    var g: Vector2 = _cell_center(goal_cell)
    f.draw_circle(g, cell * 0.3 + 2.0 * sin(clock * 4.0), Color("#ff9a3d"))
    f.draw_circle(g + Vector2(cell * 0.12, 0), cell * 0.08, Color("#fff4c2"))
    var pc: Vector2 = shown_pos if shown_ready else _cell_center(player)
    f.draw_circle(pc, cell * 0.34, Color("#1c2438"))
    f.draw_circle(pc + Vector2(0, cell * 0.08), cell * 0.22, Color("#f4f7ff"))
    f.draw_circle(pc + Vector2(-cell * 0.1, -cell * 0.1), cell * 0.06, Color.WHITE)
    f.draw_circle(pc + Vector2(cell * 0.1, -cell * 0.1), cell * 0.06, Color.WHITE)
    f.draw_circle(pc + Vector2(0, -cell * 0.02), cell * 0.05, Color("#ffb347"))
    _status(Vector2(f.size.x * 0.5, f.size.y - 8.0), "SLIDES %d     PAR %d" % [moves, par], 20, Color("#e8ecff"), 400.0)
