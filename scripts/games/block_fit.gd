extends "res://scripts/games/mini_base.gd"
# Phase 53: Block Fit. Tap a piece in the tray, then tap the board to drop it. Tap a placed piece to pick it back up.
const Rules = preload("res://scripts/games/block_fit_rules.gd")
const PALETTE := [Color("#ff6b8a"), Color("#4fb8ff"), Color("#ffd166"), Color("#7ee08a"), Color("#b794ff"), Color("#ff9f5a")]
const TRAY_CELL_MIN := 20.0
const TRAY_CELL_MAX := 44.0
const TRAY_FOOTER := 40.0        # space kept free for the MOVES line under the tray

var cols := 3
var rows := 3
var blocked: Array = []
var pieces: Array = []
var grid: Array = []
var par := 3
var solution: Array = []
var selected := -1
var reset_button: Button

func start_game() -> void:
    game_id = "blocks"
    _load_level()
    cols = int(params.get("cols", 3))
    rows = int(params.get("rows", 3))
    blocked = params.get("blocked", []) if typeof(params.get("blocked", [])) == TYPE_ARRAY else []
    pieces = params.get("pieces", []) if typeof(params.get("pieces", [])) == TYPE_ARRAY else []
    solution = params.get("solution", []) if typeof(params.get("solution", [])) == TYPE_ARRAY else []
    par = int(params.get("par", pieces.size()))
    if pieces.is_empty():
        # No level data: a 3x3 board and three bars.
        cols = 3
        rows = 3
        blocked = []
        pieces = [{"cells": [[0, 0], [1, 0], [2, 0]], "color": 0}, {"cells": [[0, 0], [1, 0], [2, 0]], "color": 1}, {"cells": [[0, 0], [1, 0], [2, 0]], "color": 2}]
        solution = [[0, 0, 0], [1, 0, 1], [2, 0, 2]]
        par = 3
    grid = Rules.new_grid(cols, rows, blocked)
    _build_frame("BLOCK FIT", "", 500.0)
    field.draw_cb = _draw_field
    field.input_cb = _on_input
    reset_button = Button.new()
    reset_button.text = "RESET"
    reset_button.custom_minimum_size = Vector2(0, 52)
    reset_button.pressed.connect(reset_board)
    root_box.add_child(reset_button)
    if is_instance_valid(hint_label):
        hint_label.text = "Level %d: tap a piece, then tap the board to drop it. Fill every square. Par %d moves (one per piece)." % [difficulty_level, par]
    running = true

func _process(_delta: float) -> void:
    _redraw()

func piece_cells(i: int) -> Array:
    return (pieces[i] as Dictionary)["cells"]

func is_placed(i: int) -> bool:
    return grid.has(i)

func _size() -> Vector2:
    var s: Vector2 = field.size if is_instance_valid(field) else Vector2.ZERO
    return Vector2(520.0, 500.0) if s.x < 60.0 or s.y < 60.0 else s

func _layout() -> Dictionary:
    var s: Vector2 = _size()
    var cell: float = minf(minf((s.x - 24.0) / float(cols), (s.y * 0.58) / float(rows)), 72.0)
    var origin := Vector2((s.x - cell * float(cols)) * 0.5, 14.0)
    return {"cell": cell, "origin": origin, "tray_top": origin.y + cell * float(rows) + 22.0}

# Where each unplaced piece sits in the tray: {"piece": i, "rect": Rect2}.
func tray_slots() -> Array:
    return _pack_tray(tray_cell(), false)

# The biggest square size at which every piece fits under the board. Placed pieces are counted too,
# so the tray does not change size while the player is solving.
func tray_cell() -> float:
    var s: Vector2 = _size()
    var size := TRAY_CELL_MAX
    while size > TRAY_CELL_MIN:
        var fits := true
        for slot in _pack_tray(size, true):
            var corner: Vector2 = (slot["rect"] as Rect2).end
            if corner.x > s.x - 12.0 or corner.y > s.y - TRAY_FOOTER:
                fits = false
                break
        if fits:
            return size
        size -= 2.0
    return TRAY_CELL_MIN

func _pack_tray(tray_size: float, include_placed: bool) -> Array:
    var s: Vector2 = _size()
    var lay: Dictionary = _layout()
    var slots: Array = []
    var x := 12.0
    var y: float = lay["tray_top"]
    var row_h := 0.0
    for i in range(pieces.size()):
        if is_placed(i) and not include_placed:
            continue
        var cells: Array = piece_cells(i)
        var w := 0
        var h := 0
        for c in cells:
            w = maxi(w, int((c as Array)[0]) + 1)
            h = maxi(h, int((c as Array)[1]) + 1)
        var box := Vector2(float(w), float(h)) * tray_size
        if x + box.x > s.x - 12.0 and x > 12.0:
            x = 12.0
            y += row_h + 14.0
            row_h = 0.0
        slots.append({"piece": i, "rect": Rect2(Vector2(x, y), box)})
        x += box.x + 16.0
        row_h = maxf(row_h, box.y)
    return slots

func _on_input(event: InputEvent) -> void:
    var p: Vector2 = _tap_position(event)
    if p.x < 0.0 or not running:
        return
    var lay: Dictionary = _layout()
    var cell: float = lay["cell"]
    var o: Vector2 = lay["origin"]
    if p.x >= o.x and p.y >= o.y:
        var x: int = floori((p.x - o.x) / cell)
        var y: int = floori((p.y - o.y) / cell)
        if x >= 0 and y >= 0 and x < cols and y < rows:
            tap_cell(y * cols + x)
            return
    for slot in tray_slots():
        if (slot["rect"] as Rect2).grow(8.0).has_point(p):
            select_piece(int(slot["piece"]))
            return
    selected = -1

# Choose (or un-choose) a piece from the tray. Returns false when it is already on the board.
func select_piece(i: int) -> bool:
    if not running or i < 0 or i >= pieces.size() or is_placed(i):
        return false
    selected = -1 if selected == i else i
    return true

# Tap a board square. With a piece chosen this drops it; on a placed piece it picks that piece up. Returns "placed", "lifted" or "".
func tap_cell(index: int) -> String:
    if not running or index < 0 or index >= cols * rows:
        return ""
    var v: int = int(grid[index])
    if v >= 0:
        Rules.remove_piece(grid, v)
        selected = v
        moves += 1
        gameplay_sound.emit("pour")
        return "lifted"
    if selected < 0 or v != Rules.FREE:
        return ""
    var cells: Array = piece_cells(selected)
    var a: Array = Rules.anchor(cells)
    var ox: int = (index % cols) - int(a[0])
    var oy: int = floori(float(index) / float(cols)) - int(a[1])
    if not Rules.place(grid, cols, rows, cells, ox, oy, selected):
        gameplay_sound.emit("oops")
        return ""
    selected = -1
    moves += 1
    gameplay_sound.emit("connect")
    if Rules.is_complete(grid):
        _finish()
    return "placed"

func reset_board() -> void:
    if not running:
        return
    grid = Rules.new_grid(cols, rows, blocked)
    selected = -1
    moves = 0
    gameplay_sound.emit("oops")

func _finish() -> void:
    running = false
    var points: int = maxi(25, 500 - maxi(0, moves - par) * 20)
    finished.emit("blocks", points, {"won": true, "completed": true, "moves": moves, "par": par, "undos_used": 0})

func _draw_piece(f: Control, cells: Array, at: Vector2, cell: float, color: Color) -> void:
    for c in cells:
        var r := Rect2(at + Vector2(float((c as Array)[0]), float((c as Array)[1])) * cell, Vector2(cell, cell)).grow(-1.5)
        f.draw_rect(r, color)
        f.draw_rect(Rect2(r.position, Vector2(r.size.x, 4.0)), color.lightened(0.45))

func _draw_field(f: Control) -> void:
    var lay: Dictionary = _layout()
    var cell: float = lay["cell"]
    var o: Vector2 = lay["origin"]
    _board_panel(Rect2(o, Vector2(float(cols), float(rows)) * cell))
    for i in range(cols * rows):
        var x: int = i % cols
        var y: int = floori(float(i) / float(cols))
        var rect := Rect2(o + Vector2(float(x), float(y)) * cell, Vector2(cell, cell)).grow(-1.5)
        var v: int = int(grid[i])
        if v == Rules.BLOCKED:
            f.draw_rect(rect, Color("#0c0820"))
            f.draw_line(rect.position, rect.end, Color("#7a6ba8"), 3.0)
            f.draw_line(Vector2(rect.end.x, rect.position.y), Vector2(rect.position.x, rect.end.y), Color("#7a6ba8"), 3.0)
        elif v == Rules.FREE:
            _open_cell(rect)
        else:
            var color: Color = PALETTE[int((pieces[v] as Dictionary)["color"]) % PALETTE.size()]
            f.draw_rect(rect, color)
            f.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 5.0)), color.lightened(0.45))
    var tray_size: float = tray_cell()
    for slot in _pack_tray(tray_size, false):
        var i: int = int(slot["piece"])
        var rect: Rect2 = slot["rect"]
        if i == selected:
            f.draw_rect(rect.grow(7.0), Color("#fef08a"), false, 3.0)
        _draw_piece(f, piece_cells(i), rect.position, tray_size, PALETTE[int((pieces[i] as Dictionary)["color"]) % PALETTE.size()])
    _status(Vector2(f.size.x * 0.5, f.size.y - 8.0), "MOVES %d     PAR %d" % [moves, par], 20, Color("#e8ecff"), 400.0)
