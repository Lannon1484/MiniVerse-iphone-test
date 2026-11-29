extends "res://scripts/games/mini_base.gd"
# Phase 52: Rune Squares. Fill every blank so each rune appears once in every row and column.
const FantasyObjects = preload("res://scripts/fantasy_arcade_objects.gd")
const Rules = preload("res://scripts/games/rune_squares_rules.gd")
const FOOTER := 34.0          # space for the counters below the board
const PALETTE := [Color("#ff6b8a"), Color("#4fb8ff"), Color("#ffd166"), Color("#7ee08a"), Color("#c49bff"), Color("#ff9a3d")]

var n_size := 4
var par := 0
var givens: Array = []
var grid_cells: Array = []
var solution: Array = []
var selected := -1
var hints_used := 0
var buttons: Array = []
var erase_button: Button
var hint_button: Button
var reset_button: Button
var clock := 0.0

func start_game() -> void:
    game_id = "runes"
    _load_level()
    n_size = clampi(int(params.get("size", 4)), 2, PALETTE.size())
    givens = []
    solution = []
    var g = params.get("grid", [])
    var s = params.get("solution", [])
    if typeof(g) == TYPE_ARRAY and typeof(s) == TYPE_ARRAY and (g as Array).size() == n_size * n_size and (s as Array).size() == n_size * n_size:
        for v in g:
            givens.append(int(v))
        for v in s:
            solution.append(int(v))
    else:
        # No level data: a 4x4 square with two blanks.
        n_size = 4
        solution = [1, 2, 3, 4, 3, 4, 1, 2, 2, 1, 4, 3, 4, 3, 2, 1]
        givens = solution.duplicate()
        givens[0] = 0
        givens[5] = 0
    par = 0
    for v in givens:
        if int(v) == 0:
            par += 1
    grid_cells = givens.duplicate()
    _build_frame("RUNE SQUARES", "", 400.0)
    field.draw_cb = _draw_field
    field.input_cb = _on_input
    var palette := HBoxContainer.new()
    palette.add_theme_constant_override("separation", 6)
    root_box.add_child(palette)
    for v in range(1, n_size + 1):
        var b := Button.new()
        b.text = str(v)
        b.custom_minimum_size = Vector2(0, 60)
        b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        b.add_theme_font_size_override("font_size", TextSize.px(26))
        var normal := StyleBoxFlat.new()
        normal.bg_color = PALETTE[v - 1]
        normal.set_corner_radius_all(12)
        b.add_theme_stylebox_override("normal", normal)
        var hover: StyleBoxFlat = normal.duplicate()
        hover.bg_color = (PALETTE[v - 1] as Color).lightened(0.2)
        b.add_theme_stylebox_override("hover", hover)
        b.add_theme_stylebox_override("pressed", hover)
        FantasyObjects.set_text_color(b, Color("#1a1040"))
        b.pressed.connect(place_rune.bind(v))
        palette.add_child(b)
        buttons.append(b)
    var bar := HBoxContainer.new()
    bar.add_theme_constant_override("separation", 8)
    root_box.add_child(bar)
    erase_button = Button.new()
    erase_button.text = "ERASE"
    erase_button.custom_minimum_size = Vector2(0, 48)
    erase_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    erase_button.pressed.connect(erase_selected)
    bar.add_child(erase_button)
    hint_button = Button.new()
    hint_button.text = "HINT"
    hint_button.custom_minimum_size = Vector2(0, 48)
    hint_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    hint_button.pressed.connect(show_hint)
    bar.add_child(hint_button)
    reset_button = Button.new()
    reset_button.text = "RESET"
    reset_button.custom_minimum_size = Vector2(0, 48)
    reset_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    reset_button.pressed.connect(reset_board)
    bar.add_child(reset_button)
    if is_instance_valid(hint_label):
        hint_label.text = "Level %d: tap a blank, then a rune. Every rune 1-%d appears once per row and column. %d blanks. A hint costs the third star." % [difficulty_level, n_size, par]
    running = true

func _process(delta: float) -> void:
    clock += delta
    _redraw()

func _layout() -> Dictionary:
    var s: Vector2 = field.size if is_instance_valid(field) else Vector2.ZERO
    if s.x < 60.0 or s.y < 60.0:
        s = Vector2(520.0, 400.0)
    var cell: float = minf(minf((s.x - 24.0) / float(n_size), (s.y - 14.0 - FOOTER) / float(n_size)), 96.0)
    return {"cell": cell, "origin": Vector2((s.x - cell * float(n_size)) * 0.5, (s.y - FOOTER - cell * float(n_size)) * 0.5)}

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
    if x >= 0 and y >= 0 and x < n_size and y < n_size:
        select_cell(y * n_size + x)

# Selects a blank (or a rune you placed). Given runes cannot be changed. Returns true when the cell was selected.
func select_cell(i: int) -> bool:
    if not running or i < 0 or i >= n_size * n_size or int(givens[i]) != 0:
        return false
    selected = i
    return true

# Puts rune v in the selected cell. Returns true when a rune was placed.
func place_rune(v: int) -> bool:
    if not running or selected < 0 or v < 1 or v > n_size or int(grid_cells[selected]) == v:
        return false
    grid_cells[selected] = v
    moves += 1
    gameplay_sound.emit("connect")
    _check_done()
    return true

func erase_selected() -> bool:
    if not running or selected < 0 or int(grid_cells[selected]) == 0:
        return false
    grid_cells[selected] = 0
    gameplay_sound.emit("oops")
    return true

# Fills the first blank or wrong cell with its right rune. Costs the third star.
func show_hint() -> bool:
    if not running:
        return false
    var cell: int = Rules.hint_cell(grid_cells, solution, givens)
    if cell < 0:
        return false
    grid_cells[cell] = solution[cell]
    hints_used += 1
    selected = -1
    gameplay_sound.emit("collect")
    _check_done()
    return true

func reset_board() -> void:
    if not running:
        return
    grid_cells = givens.duplicate()
    selected = -1
    moves = 0
    gameplay_sound.emit("oops")

func _check_done() -> void:
    if Rules.is_solved(grid_cells, n_size):
        running = false
        var points: int = maxi(25, 500 - maxi(0, moves - par) * 8)
        # "undos_used" is the key LevelData looks at for "no help" third stars; here it counts hints.
        finished.emit("runes", points, {"won": true, "completed": true, "moves": moves, "par": par, "undos_used": hints_used})

func _draw_field(f: Control) -> void:
    var lay: Dictionary = _layout()
    var cell: float = lay["cell"]
    var o: Vector2 = lay["origin"]
    var bad: Array = Rules.conflicts(grid_cells, n_size)
    _board_panel(Rect2(o, Vector2(cell, cell) * float(n_size)))
    for i in range(n_size * n_size):
        var x: int = i % n_size
        var y: int = floori(float(i) / float(n_size))
        var rect := Rect2(o + Vector2(float(x), float(y)) * cell, Vector2(cell, cell)).grow(-2.5)
        var v: int = int(grid_cells[i])
        var given: bool = int(givens[i]) != 0
        if v > 0:
            f.draw_rect(rect, (PALETTE[(v - 1) % PALETTE.size()] as Color).darkened(0.25 if given else 0.0))
        else:
            _open_cell(rect)
        if bad.has(i):
            f.draw_rect(rect, Color("#ff3b5c"), false, 4.0)
        if i == selected:
            f.draw_rect(rect, Color("#fef08a"), false, 4.0)
        if v > 0:
            _text(rect.get_center() + Vector2(0.0, cell * 0.14), str(v), int(cell * 0.5), Color("#fff6e0") if given else Color("#1a1040"), cell)
    _status(Vector2(f.size.x * 0.5, f.size.y - 6.0), "FILLS %d     BLANKS %d" % [moves, par], 18, Color("#e8ecff"), 400.0)
