extends "res://scripts/games/mini_base.gd"
# Phase 52: Crystal Swap. Swap neighbouring crystals until the colours read in order, row by row (shown above the board).
const Rules = preload("res://scripts/games/crystal_swap_rules.gd")
const PALETTE := [Color("#ff6b8a"), Color("#4fb8ff"), Color("#ffd166"), Color("#7ee08a")]

var cols := 3
var rows := 3
var colors := 3
var par := 0
var start_grid: Array = []
var grid_cells: Array = []
var solution: Array = []
var selected := -1
var reset_button: Button
var clock := 0.0

func start_game() -> void:
    game_id = "swap"
    _load_level()
    cols = int(params.get("cols", 3))
    rows = int(params.get("rows", 3))
    colors = clampi(int(params.get("colors", 3)), 2, PALETTE.size())
    solution = params.get("solution", []) if typeof(params.get("solution", [])) == TYPE_ARRAY else []
    start_grid = []
    var given = params.get("grid", [])
    if typeof(given) == TYPE_ARRAY and (given as Array).size() == cols * rows:
        for v in given:
            start_grid.append(int(v))
        par = int(params.get("par", solution.size()))
    else:
        # No level data: a 3x3 board that is one swap from sorted.
        cols = 3
        rows = 3
        colors = 3
        start_grid = [0, 0, 1, 0, 1, 1, 2, 2, 2]
        solution = [[2, 3]]
        par = 1
    grid_cells = start_grid.duplicate()
    _build_frame("CRYSTAL SWAP", "", 440.0)
    field.draw_cb = _draw_field
    field.input_cb = _on_input
    reset_button = Button.new()
    reset_button.text = "RESET"
    reset_button.custom_minimum_size = Vector2(0, 52)
    reset_button.pressed.connect(reset_board)
    root_box.add_child(reset_button)
    if is_instance_valid(hint_label):
        hint_label.text = "Level %d: tap a crystal, then a neighbour, to swap them. Sort the colours in the order shown on top, row by row. Par %d swaps." % [difficulty_level, par]
    running = true

func _process(delta: float) -> void:
    clock += delta
    _redraw()

func _layout() -> Dictionary:
    var s: Vector2 = field.size if is_instance_valid(field) else Vector2.ZERO
    if s.x < 60.0 or s.y < 60.0:
        s = Vector2(520.0, 440.0)
    var cell: float = minf(minf((s.x - 24.0) / float(cols), (s.y - 90.0) / float(rows)), 96.0)
    return {"cell": cell, "origin": Vector2((s.x - cell * float(cols)) * 0.5, 62.0 + (s.y - 80.0 - cell * float(rows)) * 0.5)}

func _on_input(event: InputEvent) -> void:
    var p: Vector2 = _tap_position(event)
    if p.x < 0.0:
        return
    var lay: Dictionary = _layout()
    var cell: float = lay["cell"]
    var o: Vector2 = lay["origin"]
    if p.x < o.x or p.y < o.y:
        return
    var x: int = floori((p.x - o.x) / cell)
    var y: int = floori((p.y - o.y) / cell)
    if x >= 0 and y >= 0 and x < cols and y < rows:
        select_cell(y * cols + x)

# Tap a crystal. Returns "selected", "deselected", "swap" or "" (ignored).
func select_cell(i: int) -> String:
    if not running or i < 0 or i >= cols * rows:
        return ""
    if selected < 0:
        selected = i
        return "selected"
    if selected == i:
        selected = -1
        return "deselected"
    if swap_cells(selected, i):
        selected = -1
        return "swap"
    selected = i
    return "selected"

# Swaps two neighbouring crystals of different colours. Returns true when a swap happened.
func swap_cells(a: int, b: int) -> bool:
    if not running or not Rules.swap(grid_cells, cols, a, b):
        return false
    moves += 1
    gameplay_sound.emit("connect")
    if Rules.is_solved(grid_cells):
        _finish()
    return true

func reset_board() -> void:
    if not running:
        return
    grid_cells = start_grid.duplicate()
    selected = -1
    moves = 0
    gameplay_sound.emit("oops")

func _finish() -> void:
    running = false
    var points: int = maxi(25, 500 - maxi(0, moves - par) * 15)
    finished.emit("swap", points, {"won": true, "completed": true, "moves": moves, "par": par, "undos_used": 0})

func _draw_field(f: Control) -> void:
    var lay: Dictionary = _layout()
    var cell: float = lay["cell"]
    var o: Vector2 = lay["origin"]
    # the goal order, small, on top
    var goal_row: Array = Rules.sorted_copy(start_grid)
    var mini_cell: float = minf(18.0, (f.size.x - 40.0) / float(goal_row.size()))
    var mini_x: float = (f.size.x - mini_cell * float(goal_row.size())) * 0.5
    for i in range(goal_row.size()):
        f.draw_rect(Rect2(mini_x + float(i) * mini_cell + 1.0, 16.0, mini_cell - 2.0, 22.0), PALETTE[int(goal_row[i]) % PALETTE.size()])
    for i in range(cols * rows):
        var x: int = i % cols
        var y: int = floori(float(i) / float(cols))
        var rect := Rect2(o + Vector2(float(x), float(y)) * cell, Vector2(cell, cell)).grow(-3.0)
        f.draw_rect(rect, Color(0.05, 0.03, 0.18, 0.55))
        var base: Color = PALETTE[int(grid_cells[i]) % PALETTE.size()]
        var c: Vector2 = rect.get_center()
        var r: float = cell * 0.36
        var pts := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.8, 0), c + Vector2(0, r), c + Vector2(-r * 0.8, 0)])
        f.draw_colored_polygon(pts, base)
        f.draw_circle(c + Vector2(-r * 0.15, -r * 0.25), r * 0.18, base.lightened(0.6))
        if i == selected:
            f.draw_rect(rect, Color("#fef08a"), false, 4.0)
    _status(Vector2(f.size.x * 0.5, f.size.y - 8.0), "SWAPS %d     PAR %d" % [moves, par], 20, Color("#e8ecff"), 400.0)
