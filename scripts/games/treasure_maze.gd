extends "res://scripts/games/mini_base.gd"
# Phase 55: Treasure Maze. Tap beside the explorer to take a step. Pick up every treasure, then reach the exit in as few steps as you can.
const Rules = preload("res://scripts/games/treasure_maze_rules.gd")

var cols := 5
var rows := 5
var walls: Array = []
var exit_cell: Array = [4, 4]
var treasures: Array = []
var taken: Array = []
var px := 0
var py := 0
var par := 10
var history: Array = []
var undo_button: Button
var reset_button: Button
var pulses: Array = []

func start_game() -> void:
    game_id = "maze"
    _load_level()
    var p: Dictionary = params
    if not p.has("walls"):
        # No level data: an open 5x5 field, one treasure.
        var open: Array = []
        for i in range(25):
            var m := 0
            if i % 5 == 0:
                m |= 8
            if i % 5 == 4:
                m |= 2
            if i < 5:
                m |= 1
            if i >= 20:
                m |= 4
            open.append(m)
        p = {"cols": 5, "rows": 5, "walls": open, "start": [0, 0], "exit": [4, 4], "treasures": [[4, 0]], "par": 8}
    cols = int(p["cols"])
    rows = int(p["rows"])
    walls = p["walls"]
    exit_cell = [int(p["exit"][0]), int(p["exit"][1])]
    treasures = p["treasures"]
    par = int(p["par"])
    reset_board()
    _build_frame("TREASURE MAZE", "", 480.0)
    field.draw_cb = _draw_field
    field.input_cb = _on_input
    var bar := HBoxContainer.new()
    bar.add_theme_constant_override("separation", 8)
    root_box.add_child(bar)
    undo_button = Button.new()
    undo_button.text = "UNDO"
    undo_button.custom_minimum_size = Vector2(0, 48)
    undo_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    undo_button.pressed.connect(undo_step)
    bar.add_child(undo_button)
    reset_button = Button.new()
    reset_button.text = "RESTART MAZE"
    reset_button.custom_minimum_size = Vector2(0, 48)
    reset_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    reset_button.pressed.connect(reset_board)
    bar.add_child(reset_button)
    if is_instance_valid(hint_label):
        hint_label.text = "Level %d: tap beside the explorer to step that way. Collect all %d treasure%s, then reach the flag. %d steps is the best." % [difficulty_level, treasures.size(), "" if treasures.size() == 1 else "s", par]
    running = true

func reset_board() -> void:
    px = int(params["start"][0]) if params.has("start") else 0
    py = int(params["start"][1]) if params.has("start") else 0
    taken = []
    for i in range(treasures.size()):
        taken.append(false)
    history = []
    moves = 0

func treasures_left() -> int:
    var n := 0
    for t in taken:
        if not bool(t):
            n += 1
    return n

func _process(delta: float) -> void:
    for i in range(pulses.size() - 1, -1, -1):
        pulses[i]["life"] = float(pulses[i]["life"]) - delta
        if float(pulses[i]["life"]) <= 0.0:
            pulses.remove_at(i)
    _redraw()

func _view() -> Dictionary:
    var s: Vector2 = field.size if is_instance_valid(field) else Vector2.ZERO
    if s.x < 60.0 or s.y < 60.0:
        s = Vector2(520.0, 480.0)
    var cell: float = minf((s.x - 16.0) / float(cols), (s.y - 44.0) / float(rows))
    return {"cell": cell, "o": Vector2((s.x - cell * float(cols)) * 0.5, 8.0 + (s.y - 44.0 - cell * float(rows)) * 0.5)}

func _on_input(event: InputEvent) -> void:
    var pos: Vector2 = _tap_position(event)
    if pos.x < 0.0 or not running:
        return
    var v: Dictionary = _view()
    var cell: float = float(v["cell"])
    var o: Vector2 = v["o"]
    var centre: Vector2 = o + Vector2(float(px) + 0.5, float(py) + 0.5) * cell
    var d: Vector2 = pos - centre
    if d.length() < cell * 0.4:
        return
    if absf(d.x) > absf(d.y):
        step_dir("R" if d.x > 0.0 else "L")
    else:
        step_dir("D" if d.y > 0.0 else "U")

# One step in direction "U", "D", "L" or "R". Returns false when a wall is in the way or the game is over.
func step_dir(ch: String) -> bool:
    if not running:
        return false
    var d: Vector2i = Rules.dir_of(ch)
    if not Rules.can_move(cols, rows, walls, px, py, d.x, d.y):
        gameplay_sound.emit("oops")
        return false
    history.append([px, py, taken.duplicate()])
    px += d.x
    py += d.y
    moves += 1
    var got := false
    for i in range(treasures.size()):
        if not bool(taken[i]) and int(treasures[i][0]) == px and int(treasures[i][1]) == py:
            taken[i] = true
            got = true
            pulses.append({"x": px, "y": py, "life": 0.4})
    gameplay_sound.emit("collect" if got else "connect")
    if treasures_left() == 0 and px == int(exit_cell[0]) and py == int(exit_cell[1]):
        _finish()
    return true

func undo_step() -> bool:
    if not running or history.is_empty():
        return false
    var h: Array = history.pop_back()
    px = int(h[0])
    py = int(h[1])
    taken = h[2]
    moves -= 1
    return true

func _finish() -> void:
    if not running:
        return
    running = false
    var points: int = maxi(25, 500 - maxi(0, moves - par) * 15)
    finished.emit("maze", points, {"won": true, "completed": true, "moves": moves, "par": par, "undos_used": 0})

func _draw_field(f: Control) -> void:
    var v: Dictionary = _view()
    var cell: float = float(v["cell"])
    var o: Vector2 = v["o"]
    f.draw_rect(Rect2(o, Vector2(cell * float(cols), cell * float(rows))), Color("#2a2147"))
    var ex: Vector2 = o + Vector2(float(exit_cell[0]), float(exit_cell[1])) * cell
    f.draw_rect(Rect2(ex + Vector2(2, 2), Vector2(cell - 4.0, cell - 4.0)), Color("#3f6b4a") if treasures_left() == 0 else Color("#3a3560"))
    f.draw_line(ex + Vector2(cell * 0.38, cell * 0.8), ex + Vector2(cell * 0.38, cell * 0.2), Color("#f4f0ff"), 3.0)
    f.draw_colored_polygon(PackedVector2Array([ex + Vector2(cell * 0.38, cell * 0.2), ex + Vector2(cell * 0.78, cell * 0.35), ex + Vector2(cell * 0.38, cell * 0.5)]), Color("#ff6b8a") if treasures_left() > 0 else Color("#7ee08a"))
    for i in range(treasures.size()):
        if bool(taken[i]):
            continue
        var c: Vector2 = o + (Vector2(float(treasures[i][0]), float(treasures[i][1])) + Vector2(0.5, 0.5)) * cell
        var r: float = cell * 0.26
        f.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]), Color("#ffd166"))
        f.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.5, -r * 0.1), c, c + Vector2(-r * 0.5, -r * 0.1)]), Color("#fff1b8"))
    for y in range(rows):
        for x in range(cols):
            var m: int = int(walls[y * cols + x])
            var a: Vector2 = o + Vector2(float(x), float(y)) * cell
            if (m & 1) != 0:
                f.draw_line(a, a + Vector2(cell, 0), Color("#c9b8ff"), 4.0)
            if (m & 2) != 0:
                f.draw_line(a + Vector2(cell, 0), a + Vector2(cell, cell), Color("#c9b8ff"), 4.0)
            if (m & 4) != 0:
                f.draw_line(a + Vector2(0, cell), a + Vector2(cell, cell), Color("#c9b8ff"), 4.0)
            if (m & 8) != 0:
                f.draw_line(a, a + Vector2(0, cell), Color("#c9b8ff"), 4.0)
    for pu in pulses:
        var life: float = float(pu["life"]) / 0.4
        f.draw_arc(o + (Vector2(float(pu["x"]), float(pu["y"])) + Vector2(0.5, 0.5)) * cell, (1.0 - life) * cell * 0.7 + 4.0, 0.0, TAU, 18, Color(1, 1, 0.7, life), 3.0)
    var pc: Vector2 = o + (Vector2(float(px), float(py)) + Vector2(0.5, 0.5)) * cell
    f.draw_circle(pc + Vector2(1.5, 2.5), cell * 0.3, Color(0, 0, 0, 0.3))
    f.draw_circle(pc, cell * 0.3, Color("#6ee7ff"))
    f.draw_circle(pc + Vector2(-cell * 0.08, -cell * 0.05), cell * 0.05, Color("#1a1040"))
    f.draw_circle(pc + Vector2(cell * 0.08, -cell * 0.05), cell * 0.05, Color("#1a1040"))
    _status(Vector2(f.size.x * 0.5, f.size.y - 10.0), "STEPS %d     TREASURE LEFT %d     BEST %d" % [moves, treasures_left(), par], 18, Color("#e8ecff"), 480.0)
