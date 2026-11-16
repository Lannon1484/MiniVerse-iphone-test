extends "res://scripts/games/mini_base.gd"
# Phase 49: Lantern Lights. Tapping a lantern flips it and its neighbours. Put every lantern out in as few taps as you can.
const Rules = preload("res://scripts/games/lantern_lights_rules.gd")

var grid := 3
var mode := "plus"
var par := 0
var board: Array = []
var start_board: Array = []
var solution: Array = []
var press_counts: Dictionary = {}
var hints_used := 0
var hint_cell := -1
var hint_time := 0.0
var flashes: Dictionary = {}
var clock := 0.0
var hint_button: Button
var reset_button: Button

func start_game() -> void:
    game_id = "lights"
    _load_level()
    grid = int(params.get("size", 3))
    mode = str(params.get("mode", "plus"))
    var given = params.get("start", [])
    solution = []
    if typeof(params.get("solution", [])) == TYPE_ARRAY:
        for v in params.get("solution", []):
            solution.append(int(v))
    par = int(params.get("par", solution.size()))
    start_board = []
    if typeof(given) == TYPE_ARRAY and (given as Array).size() == grid * grid:
        for v in given:
            start_board.append(int(v))
    else:
        # No level data: build a tiny board that is solvable by one tap.
        grid = 3
        mode = "plus"
        for i in range(9):
            start_board.append(0)
        Rules.press(start_board, grid, mode, 4)
        solution = [4]
        par = 1
    board = start_board.duplicate()
    _build_frame("LANTERN LIGHTS", "", 520.0)
    field.draw_cb = _draw_field
    field.input_cb = _on_input
    var bar := HBoxContainer.new()
    bar.add_theme_constant_override("separation", 12)
    root_box.add_child(bar)
    hint_button = Button.new()
    hint_button.text = "HINT"
    hint_button.custom_minimum_size = Vector2(0, 56)
    hint_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    hint_button.pressed.connect(show_hint)
    bar.add_child(hint_button)
    reset_button = Button.new()
    reset_button.text = "RESET"
    reset_button.custom_minimum_size = Vector2(0, 56)
    reset_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    reset_button.pressed.connect(reset_board)
    bar.add_child(reset_button)
    _update_hint()
    running = true

func _update_hint() -> void:
    if is_instance_valid(hint_label):
        hint_label.text = "Level %d: %s\nPAR %d taps. A hint costs the third star." % [difficulty_level, str(Rules.MODE_TEXT.get(mode, "")), par]

func _process(delta: float) -> void:
    clock += delta
    hint_time = maxf(0.0, hint_time - delta)
    for k in flashes.keys():
        flashes[k] = float(flashes[k]) - delta
        if float(flashes[k]) <= 0.0:
            flashes.erase(k)
    _redraw()

func _layout() -> Dictionary:
    var s: Vector2 = field.size if is_instance_valid(field) else Vector2.ZERO
    if s.x < 60.0 or s.y < 60.0:
        s = Vector2(520.0, 520.0)
    var cell: float = minf(minf((s.x - 24.0) / float(grid), (s.y - 24.0) / float(grid)), 112.0)
    var origin := Vector2((s.x - cell * float(grid)) * 0.5, (s.y - cell * float(grid)) * 0.5)
    return {"cell": cell, "origin": origin}

func _cell_at(p: Vector2) -> int:
    var lay: Dictionary = _layout()
    var cell: float = lay["cell"]
    var o: Vector2 = lay["origin"]
    var x: int = floori((p.x - o.x) / cell)
    var y: int = floori((p.y - o.y) / cell)
    if p.x < o.x or p.y < o.y or x < 0 or y < 0 or x >= grid or y >= grid:
        return -1
    return y * grid + x

func _on_input(event: InputEvent) -> void:
    var p: Vector2 = _tap_position(event)
    if p.x < 0.0:
        return
    var idx: int = _cell_at(p)
    if idx >= 0:
        tap_cell(idx)

# Presses lantern `idx`. Returns true when this tap put the last light out.
func tap_cell(idx: int) -> bool:
    if not running or idx < 0 or idx >= grid * grid:
        return false
    Rules.press(board, grid, mode, idx)
    press_counts[idx] = int(press_counts.get(idx, 0)) + 1
    moves += 1
    hint_time = 0.0
    for a in Rules.affected(grid, mode, idx):
        flashes[int(a)] = 0.35
    gameplay_sound.emit("connect")
    if Rules.is_solved(board):
        _finish()
        return true
    return false

func show_hint() -> void:
    if not running:
        return
    var options: Array = Rules.hint_cells(solution, press_counts)
    if options.is_empty():
        return
    hint_cell = int(options[0])
    hint_time = 3.0
    hints_used += 1
    gameplay_sound.emit("collect")

func reset_board() -> void:
    if not running:
        return
    board = start_board.duplicate()
    press_counts.clear()
    moves = 0
    hint_time = 0.0
    gameplay_sound.emit("oops")

func _finish() -> void:
    running = false
    var points: int = maxi(25, 500 - maxi(0, moves - par) * 8)
    # "undos_used" is the key LevelData looks at for "no help" third stars; here it counts hints.
    finished.emit("lights", points, {"won": true, "completed": true, "moves": moves, "par": par, "undos_used": hints_used})

func _draw_field(f: Control) -> void:
    var lay: Dictionary = _layout()
    var cell: float = lay["cell"]
    var o: Vector2 = lay["origin"]
    f.draw_rect(Rect2(o - Vector2(10, 10), Vector2(cell * float(grid) + 20.0, cell * float(grid) + 20.0)), Color(0.05, 0.03, 0.16, 0.45))
    for i in range(grid * grid):
        var x: int = i % grid
        var y: int = floori(float(i) / float(grid))
        var c: Vector2 = o + Vector2((float(x) + 0.5) * cell, (float(y) + 0.5) * cell)
        var on: bool = int(board[i]) == 1
        var r: float = cell * 0.34
        if on:
            f.draw_circle(c, r * 1.55, Color(1.0, 0.8, 0.3, 0.16))
            f.draw_circle(c, r * 1.25, Color(1.0, 0.8, 0.3, 0.22))
            f.draw_circle(c, r, Color("#ffcf5a"))
            f.draw_circle(c, r * 0.62, Color("#fff3b0"))
        else:
            f.draw_circle(c, r, Color("#2a2060"))
            f.draw_circle(c, r * 0.8, Color("#1a1445"))
        f.draw_rect(Rect2(c + Vector2(-r * 0.35, -r * 1.12), Vector2(r * 0.7, r * 0.22)), Color("#c9962e"))
        f.draw_arc(c, r, 0.0, TAU, 32, Color("#6a5aa8") if not on else Color("#ffe9a8"), 3.0, true)
        if flashes.has(i):
            var a: float = clampf(float(flashes[i]) / 0.35, 0.0, 1.0)
            f.draw_arc(c, r * (1.7 - a * 0.5), 0.0, TAU, 32, Color(1, 1, 1, a), 4.0, true)
        if i == hint_cell and hint_time > 0.0:
            var pulse: float = 0.5 + 0.5 * sin(clock * 9.0)
            f.draw_arc(c, r * (1.45 + pulse * 0.15), 0.0, TAU, 32, Color("#6ee7ff"), 5.0, true)
