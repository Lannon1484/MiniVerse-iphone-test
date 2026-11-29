extends "res://scripts/games/mini_base.gd"
# Phase 57: Color Blend. Tap a swatch, then a neighbour, to blend them into one. Finish with exactly the target row.
const Rules = preload("res://scripts/games/color_blend_rules.gd")
const COLORS := {1: "#ff4d5a", 2: "#ffd84a", 3: "#ff9a3d", 4: "#4a8dff", 5: "#a64dff", 6: "#4dd16a", 7: "#8a6a55"}
const TARGET_TOP := 96.0
const ROW_TOP := 290.0
const SWATCH_GAP := 4.0
const PAINT := {1: "#ff4d5a", 2: "#ffd84a", 4: "#4a8dff"}

var row: Array = []
var target: Array = []
var start_row: Array = []
var selected := -1
var par := 2
var history: Array = []
var undos := 0
var undo_button: Button
var reset_button: Button

func start_game() -> void:
    game_id = "blend"
    _load_level()
    var p: Dictionary = params
    if not p.has("row"):
        # No level data: red + yellow + blue make three swatches into two.
        p = {"row": [1, 2, 4, 4], "target": [3, 4], "par": 2}
    start_row = []
    for c in p["row"]:
        start_row.append(int(c))
    target = []
    for c in p["target"]:
        target.append(int(c))
    par = int(p["par"])
    reset_board()
    _build_frame("COLOR BLEND", "", 420.0)
    field.draw_cb = _draw_field
    field.input_cb = _on_input
    var bar := HBoxContainer.new()
    bar.add_theme_constant_override("separation", 8)
    root_box.add_child(bar)
    undo_button = Button.new()
    undo_button.text = "UNDO (+1 MOVE)"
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
        hint_label.text = "Level %d: tap a swatch, then a neighbour, to blend them (red + yellow = orange, yellow + blue = green, red + blue = purple). Match the target row in %d blends." % [difficulty_level, par]
    running = true

func reset_board() -> void:
    row = start_row.duplicate()
    selected = -1
    history = []
    moves = 0
    undos = 0

func _process(_delta: float) -> void:
    _redraw()

func _swatch_rect(i: int, count: int, top: float, f_width: float, small: bool) -> Rect2:
    var w: float = minf(76.0 if small else 112.0, (f_width - 32.0) / float(maxi(count, 1)) - SWATCH_GAP)
    var total: float = float(count) * (w + SWATCH_GAP) - SWATCH_GAP
    return Rect2((f_width - total) * 0.5 + float(i) * (w + SWATCH_GAP), top, w, w)

func _on_input(event: InputEvent) -> void:
    var pos: Vector2 = _tap_position(event)
    if pos.x < 0.0 or not running:
        return
    for i in range(row.size()):
        if _swatch_rect(i, row.size(), ROW_TOP, field.size.x, false).grow(3.0).has_point(pos):
            tap_swatch(i)
            return

# Tap on swatch i. Returns true when a blend happened.
func tap_swatch(i: int) -> bool:
    if not running or i < 0 or i >= row.size():
        return false
    if selected < 0:
        selected = i
        gameplay_sound.emit("connect")
        return false
    if selected == i:
        selected = -1
        return false
    if absi(selected - i) != 1:
        selected = i
        gameplay_sound.emit("oops")
        return false
    history.append(row.duplicate())
    Rules.blend(row, mini(selected, i))
    selected = -1
    moves += 1
    gameplay_sound.emit("collect")
    if Rules.matches(row, target):
        _finish()
    return true

func undo_step() -> bool:
    if not running or history.is_empty():
        return false
    row = history.pop_back()
    selected = -1
    moves += 1
    undos += 1
    return true

func _finish() -> void:
    if not running:
        return
    running = false
    var points: int = maxi(25, 500 - maxi(0, moves - par) * 40)
    finished.emit("blend", points, {"won": true, "completed": true, "moves": moves, "par": par, "undos_used": undos})

func _draw_swatch(f: Control, r: Rect2, mask: int, lit: bool) -> void:
    f.draw_rect(r, Color(str(COLORS[mask])))
    f.draw_rect(r, Color("#ffffff") if lit else Color(0, 0, 0, 0.4), false, 3.0 if lit else 2.0)
    for k in [1, 2, 4]:
        if (mask & int(k)) != 0:
            var idx: int = 0 if int(k) == 1 else (1 if int(k) == 2 else 2)
            var dot: float = r.size.x * 0.08
            f.draw_circle(r.position + Vector2(r.size.x * (0.25 + 0.25 * float(idx)), r.size.y - dot * 2.0), dot + 1.5, Color(1, 1, 1, 0.85))
            f.draw_circle(r.position + Vector2(r.size.x * (0.25 + 0.25 * float(idx)), r.size.y - dot * 2.0), dot, Color(str(PAINT[int(k)])).darkened(0.2))

func _draw_field(f: Control) -> void:
    _status(Vector2(f.size.x * 0.5, TARGET_TOP - 24.0), "TARGET", 22, Color("#ffe9a8"), 240.0)
    if not target.is_empty():
        _board_panel(_swatch_rect(0, target.size(), TARGET_TOP, f.size.x, true).merge(_swatch_rect(target.size() - 1, target.size(), TARGET_TOP, f.size.x, true)), 10.0)
    for i in range(target.size()):
        _draw_swatch(f, _swatch_rect(i, target.size(), TARGET_TOP, f.size.x, true), int(target[i]), false)
    _status(Vector2(f.size.x * 0.5, ROW_TOP - 24.0), "YOUR ROW", 22, Color("#ffe9a8"), 240.0)
    if not row.is_empty():
        _board_panel(_swatch_rect(0, row.size(), ROW_TOP, f.size.x, false).merge(_swatch_rect(row.size() - 1, row.size(), ROW_TOP, f.size.x, false)), 10.0)
    for i in range(row.size()):
        _draw_swatch(f, _swatch_rect(i, row.size(), ROW_TOP, f.size.x, false), int(row[i]), selected == i)
    _status(Vector2(f.size.x * 0.5, f.size.y - 10.0), "BLENDS %d     BEST %d" % [moves, par], 18, Color("#e8ecff"), 400.0)
