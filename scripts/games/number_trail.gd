extends "res://scripts/games/mini_base.gd"
# Phase 52: Number Trail. Draw one path through every cell: start on 1, reach the numbers in order, end on the last one.
const Rules = preload("res://scripts/games/number_trail_rules.gd")

var cols := 4
var rows := 4
var numbers: Array = []
var par := 0
var path: Array = []
var dragging := false
var reset_button: Button
var clock := 0.0

func start_game() -> void:
    game_id = "trail"
    _load_level()
    cols = int(params.get("cols", 4))
    rows = int(params.get("rows", cols))
    numbers = []
    for v in params.get("numbers", []):
        numbers.append(int(v))
    if numbers.size() < 2:
        # No level data: a 4x4 board with a snake route.
        cols = 4
        rows = 4
        numbers = [0, 5, 15]
    par = cols * rows - 1
    _build_frame("NUMBER TRAIL", "", 460.0)
    field.draw_cb = _draw_field
    field.input_cb = _on_input
    reset_button = Button.new()
    reset_button.text = "RESET"
    reset_button.custom_minimum_size = Vector2(0, 52)
    reset_button.pressed.connect(reset_path)
    root_box.add_child(reset_button)
    if is_instance_valid(hint_label):
        hint_label.text = "Level %d: start on 1, draw through every cell and reach the numbers in order, ending on %d. Tap the last-but-one cell to step back." % [difficulty_level, numbers.size()]
    running = true

func _process(delta: float) -> void:
    clock += delta
    _redraw()

func _layout() -> Dictionary:
    var s: Vector2 = field.size if is_instance_valid(field) else Vector2.ZERO
    if s.x < 60.0 or s.y < 60.0:
        s = Vector2(520.0, 460.0)
    var cell: float = minf(minf((s.x - 24.0) / float(cols), (s.y - 56.0) / float(rows)), 84.0)
    return {"cell": cell, "origin": Vector2((s.x - cell * float(cols)) * 0.5, (s.y - 40.0 - cell * float(rows)) * 0.5 + 4.0)}

func _center(i: int, lay: Dictionary) -> Vector2:
    var cell: float = lay["cell"]
    var o: Vector2 = lay["origin"]
    return o + Vector2(float(i % cols) + 0.5, floorf(float(i) / float(cols)) + 0.5) * cell

func _cell_at(p: Vector2) -> int:
    var lay: Dictionary = _layout()
    var cell: float = lay["cell"]
    var o: Vector2 = lay["origin"]
    if p.x < o.x or p.y < o.y:
        return -1
    var x: int = floori((p.x - o.x) / cell)
    var y: int = floori((p.y - o.y) / cell)
    if x < 0 or y < 0 or x >= cols or y >= rows:
        return -1
    return y * cols + x

func _on_input(event: InputEvent) -> void:
    var button := event as InputEventMouseButton
    if button != null and button.button_index == MOUSE_BUTTON_LEFT:
        dragging = button.pressed
        if button.pressed:
            visit(_cell_at(button.position))
        return
    var motion := event as InputEventMouseMotion
    if motion != null and dragging:
        visit(_cell_at(motion.position))

# Extends the path onto `cell`, or steps back when `cell` is the previous cell. Returns true when the path changed.
func visit(cell: int) -> bool:
    if not running or cell < 0 or cell >= cols * rows:
        return false
    if path.is_empty():
        if cell != int(numbers[0]):
            return false
        path.append(cell)
        gameplay_sound.emit("connect")
        return true
    if path.size() >= 2 and cell == int(path[path.size() - 2]):
        path.pop_back()
        moves += 1
        gameplay_sound.emit("oops")
        return true
    if not Rules.can_extend(cols, path, numbers, cell):
        return false
    path.append(cell)
    moves += 1
    gameplay_sound.emit("connect")
    if Rules.is_complete(path, cols * rows, numbers):
        _finish()
    return true

func reset_path() -> void:
    if not running:
        return
    path.clear()
    moves = 0
    dragging = false
    gameplay_sound.emit("oops")

func _finish() -> void:
    running = false
    var points: int = maxi(25, 500 - maxi(0, moves - par) * 6)
    finished.emit("trail", points, {"won": true, "completed": true, "moves": moves, "par": par, "undos_used": 0})

func _draw_field(f: Control) -> void:
    var lay: Dictionary = _layout()
    var cell: float = lay["cell"]
    var o: Vector2 = lay["origin"]
    _board_panel(Rect2(o, Vector2(float(cols), float(rows)) * cell))
    for i in range(cols * rows):
        var rect := Rect2(o + Vector2(float(i % cols), floorf(float(i) / float(cols))) * cell, Vector2(cell, cell)).grow(-1.5)
        if path.has(i):
            f.draw_rect(rect, Color("#6a5ad6"))
        else:
            _open_cell(rect)
    for k in range(1, path.size()):
        f.draw_line(_center(int(path[k - 1]), lay), _center(int(path[k]), lay), Color("#6ee7ff"), cell * 0.28)
    if not path.is_empty():
        f.draw_circle(_center(int(path.back()), lay), cell * 0.2, Color("#fef08a"))
    var hit: int = Rules.numbers_hit(path, numbers)
    for k in range(numbers.size()):
        var c: Vector2 = _center(int(numbers[k]), lay)
        f.draw_circle(c, cell * 0.3, Color("#ffd166") if k < hit else Color("#d6409f"))
        _text(c + Vector2(0.0, cell * 0.12), str(k + 1), int(cell * 0.36), Color("#1a1040") if k < hit else Color.WHITE, cell)
    _status(Vector2(f.size.x * 0.5, f.size.y - 8.0), "STEPS %d     PAR %d     CELLS %d / %d" % [moves, par, path.size(), cols * rows], 18, Color("#e8ecff"), 480.0)
