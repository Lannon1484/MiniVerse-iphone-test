extends "res://scripts/games/mini_base.gd"
# Phase 57: Dice Quest. Roll the die one square at a time to the exit. A numbered square only lets the die in with that number on top.
const Rules = preload("res://scripts/games/dice_quest_rules.gd")

var cols := 4
var rows := 4
var walls: Array = []
var tiles: Array = []
var exit_cell: Array = [3, 3]
var px := 0
var py := 0
var die: Array = [1, 2, 3]
var par := 6
var history: Array = []
var undo_button: Button
var reset_button: Button

func start_game() -> void:
    game_id = "dice"
    _load_level()
    var p: Dictionary = params
    if not p.has("tiles"):
        # No level data: an empty 4x4 board.
        p = {"cols": 4, "rows": 4, "walls": [], "tiles": [], "start": [0, 0], "exit": [3, 3], "par": 6}
    cols = int(p["cols"])
    rows = int(p["rows"])
    walls = []
    for w in p["walls"]:
        walls.append(int(w))
    tiles = []
    for t in p["tiles"]:
        tiles.append([int(t[0]), int(t[1])])
    exit_cell = [int(p["exit"][0]), int(p["exit"][1])]
    par = int(p["par"])
    reset_board()
    _build_frame("DICE QUEST", "", 480.0)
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
    reset_button.text = "RESTART"
    reset_button.custom_minimum_size = Vector2(0, 48)
    reset_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    reset_button.pressed.connect(reset_board)
    bar.add_child(reset_button)
    if is_instance_valid(hint_label):
        hint_label.text = "Level %d: tap beside the die to roll it one square. A numbered square only lets the die in when that number is on top after the roll. Reach the flag in %d rolls." % [difficulty_level, par]
    running = true

func reset_board() -> void:
    var p: Dictionary = params
    if p.has("start"):
        px = int(p["start"][0])
        py = int(p["start"][1])
    else:
        px = 0
        py = 0
    die = Rules.start_die()
    history = []
    moves = 0

func _process(_delta: float) -> void:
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
    var centre: Vector2 = Vector2(v["o"]) + Vector2(float(px) + 0.5, float(py) + 0.5) * cell
    var d: Vector2 = pos - centre
    if d.length() < cell * 0.4:
        return
    if absf(d.x) > absf(d.y):
        roll("R" if d.x > 0.0 else "L")
    else:
        roll("D" if d.y > 0.0 else "U")

# Rolls the die in direction "U", "D", "L" or "R". Returns false when blocked or the game is over.
func roll(ch: String) -> bool:
    if not running:
        return false
    var r: Array = Rules.try_roll(cols, rows, walls, tiles, px, py, die, ch)
    if r.is_empty():
        gameplay_sound.emit("oops")
        return false
    history.append([px, py, die.duplicate()])
    px = int(r[0])
    py = int(r[1])
    die = [r[2], r[3], r[4]]
    moves += 1
    gameplay_sound.emit("connect")
    if px == int(exit_cell[0]) and py == int(exit_cell[1]):
        _finish()
    return true

func undo_step() -> bool:
    if not running or history.is_empty():
        return false
    var h: Array = history.pop_back()
    px = int(h[0])
    py = int(h[1])
    die = h[2]
    moves -= 1
    return true

func _finish() -> void:
    if not running:
        return
    running = false
    var points: int = maxi(25, 500 - maxi(0, moves - par) * 15)
    finished.emit("dice", points, {"won": true, "completed": true, "moves": moves, "par": par, "undos_used": 0})

func _draw_field(f: Control) -> void:
    var v: Dictionary = _view()
    var cell: float = float(v["cell"])
    var o: Vector2 = v["o"]
    for y in range(rows):
        for x in range(cols):
            var col := Color("#3b2f6a") if (x + y) % 2 == 0 else Color("#352a60")
            f.draw_rect(Rect2(o + Vector2(float(x), float(y)) * cell, Vector2(cell, cell)), col)
    for w in walls:
        var a: Vector2 = o + Vector2(float(int(w) % cols), float(int(floor(float(w) / float(cols))))) * cell
        f.draw_rect(Rect2(a + Vector2(2, 2), Vector2(cell - 4.0, cell - 4.0)), Color("#7b7f8c"))
        f.draw_rect(Rect2(a + Vector2(2, 2), Vector2(cell - 4.0, cell - 4.0)), Color("#454a5a"), false, 2.0)
    for t in tiles:
        var a2: Vector2 = o + Vector2(float(int(t[0]) % cols), float(int(floor(float(t[0]) / float(cols))))) * cell
        f.draw_rect(Rect2(a2 + Vector2(4, 4), Vector2(cell - 8.0, cell - 8.0)), Color("#ffd166"), false, 3.0)
        _text(a2 + Vector2(cell * 0.5, cell * 0.66), str(t[1]), int(clampf(cell * 0.5, 14.0, 32.0)), Color("#ffe9a8"), cell)
    var ex: Vector2 = o + Vector2(float(exit_cell[0]), float(exit_cell[1])) * cell
    f.draw_line(ex + Vector2(cell * 0.38, cell * 0.8), ex + Vector2(cell * 0.38, cell * 0.2), Color("#f4f0ff"), 3.0)
    f.draw_colored_polygon(PackedVector2Array([ex + Vector2(cell * 0.38, cell * 0.2), ex + Vector2(cell * 0.8, cell * 0.36), ex + Vector2(cell * 0.38, cell * 0.52)]), Color("#7ee08a"))
    var dc: Vector2 = o + Vector2(float(px), float(py)) * cell
    # The top face, with the north side above it (blue) and the east side to its right (green).
    var dr := Rect2(dc + Vector2(cell, cell) * 0.04, Vector2(cell, cell) * 0.92)
    var strip: float = dr.size.x * 0.33
    var face := Rect2(dr.position + Vector2(0.0, strip), Vector2(dr.size.x - strip, dr.size.y - strip))
    var north := Rect2(dr.position, Vector2(dr.size.x - strip, strip))
    var east := Rect2(Vector2(face.end.x, face.position.y), Vector2(strip, face.size.y))
    var side_font: int = int(clampf(strip * 0.92, 14.0, 34.0))
    for part in [[face, "#f6f1e4", "#b3203a", str(die[0]), int(clampf(face.size.y * 0.8, 18.0, 64.0))], [north, "#2459b8", "#ffffff", str(die[1]), side_font], [east, "#1c7a45", "#ffffff", str(die[2]), side_font]]:
        var r: Rect2 = part[0]
        f.draw_rect(r, Color(part[1]))
        f.draw_rect(r, Color("#2a1a4a"), false, 3.0)
        _text(r.get_center() + Vector2(0.0, float(part[4]) * 0.36), part[3], part[4], Color(part[2]), r.size.x)
    _status(Vector2(f.size.x * 0.5, f.size.y - 10.0), "ROLLS %d     BEST %d     RED = TOP   BLUE = NORTH   GREEN = EAST" % [moves, par], 17, Color("#e8ecff"), 640.0)
