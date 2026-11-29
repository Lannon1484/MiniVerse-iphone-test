extends Control
class_name NumberMerge
const TextSize = preload("res://scripts/text_size.gd")
# Number Merge, sliding version (Phase 25).
# Swipe (or use the arrow keys / the four buttons): every tile slides as far as it can in that direction, equal
# neighbours merge once per move, and a new 2 (sometimes a 4) appears after every move that changed the board.
# Score = the sum of the tiles you create. Reach the level's target score to clear it. The level fails when the board
# is full and nothing can merge (an UNDO can save you if you still have one).
# Level rules (target, spawn mix, starting tiles, undos) come from the merge level data file.
signal finished(game_id: String, score: int, extra: Dictionary)
const N := 4
const Difficulty = preload("res://scripts/difficulty.gd")
const LevelData = preload("res://scripts/level_data.gd")
const FantasyObjects = preload("res://scripts/fantasy_arcade_objects.gd")
const SWIPE_MIN_DISTANCE := 24.0

var difficulty_level: int = 1
var board: Array = []          # board[y][x], 0 = empty
var score := 0
var moves := 0
var running := true
var rng := RandomNumberGenerator.new()
var target_score := 20
var spawn_four := 0.10
var start_tiles := 2
var undos_left := 0
var undos_used := 0
var last_state: Dictionary = {}
var spawned_cell := Vector2i(-1, -1)
var merged_cells: Array[Vector2i] = []
var swipe_start := Vector2.ZERO
var swiping := false
var board_panel: PanelContainer
var grid: GridContainer
var score_label: Label
var moves_label: Label
var status: Label
var undo_button: Button

func start_game():
    rng.randomize()
    _new_board()

func _new_board():
    difficulty_level = Difficulty.level("merge")
    _load_rules()
    board.clear()
    for y in range(N):
        var row: Array = []
        for x in range(N):
            row.append(0)
        board.append(row)
    score = 0
    moves = 0
    running = true
    undos_used = 0
    last_state = {}
    spawned_cell = Vector2i(-1, -1)
    merged_cells.clear()
    for i in range(start_tiles):
        _spawn_tile()
    for c in get_children():
        c.queue_free()
    custom_minimum_size = Vector2(0, 820)
    var root := VBoxContainer.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_theme_constant_override("separation", 10)
    add_child(root)
    var title := Label.new()
    title.text = "NUMBER MERGE"
    title.visible = false    # the bar above the game already shows it
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", TextSize.px(25))
    title.add_theme_color_override("font_color", Color("#ffe19a"))
    root.add_child(title)
    var desc := Label.new()
    desc.text = "Level %d: swipe to slide the tiles. Equal numbers merge. Reach %d points." % [difficulty_level, target_score]
    desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    desc.add_theme_color_override("font_color", Color("#e2e8ff"))
    root.add_child(desc)
    var stats := HBoxContainer.new()
    root.add_child(stats)
    score_label = Label.new()
    moves_label = Label.new()
    for l in [score_label, moves_label]:
        l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        stats.add_child(l)
    score_label.add_theme_color_override("font_color", Color("#fcd34d"))
    moves_label.add_theme_color_override("font_color", Color("#67e8f9"))
    board_panel = PanelContainer.new()
    board_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
    board_panel.add_theme_stylebox_override("panel", _tile_style(Color("#32216e")))
    root.add_child(board_panel)
    grid = GridContainer.new()
    grid.columns = N
    grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
    grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    grid.add_theme_constant_override("h_separation", 8)
    grid.add_theme_constant_override("v_separation", 8)
    board_panel.add_child(grid)
    status = Label.new()
    status.text = "Swipe anywhere on the board."
    status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    status.add_theme_color_override("font_color", Color("#e2e8ff"))
    root.add_child(status)
    # Four plain buttons as an alternative to swiping (also handy with a mouse).
    var pad := HBoxContainer.new()
    root.add_child(pad)
    for entry in [["LEFT", Vector2i.LEFT], ["UP", Vector2i.UP], ["DOWN", Vector2i.DOWN], ["RIGHT", Vector2i.RIGHT]]:
        var direction_button := Button.new()
        direction_button.text = entry[0]
        direction_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        direction_button.custom_minimum_size.y = 46
        direction_button.focus_mode = Control.FOCUS_NONE
        FantasyObjects.style_button(direction_button, false)
        direction_button.pressed.connect(_slide.bind(entry[1]))
        pad.add_child(direction_button)
    var buttons := HBoxContainer.new()
    root.add_child(buttons)
    undo_button = Button.new()
    undo_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    undo_button.pressed.connect(_undo)
    buttons.add_child(undo_button)
    var reset := Button.new()
    reset.text = "NEW BOARD"
    reset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    reset.pressed.connect(_new_board)
    buttons.add_child(reset)
    var help := Button.new()
    help.text = "HOW TO PLAY"
    help.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    help.pressed.connect(func(): status.text = "Swipe to slide every tile. Two equal tiles that touch merge into one (once per move). A new tile appears after each move.")
    buttons.add_child(help)
    for action in [undo_button, reset, help]:
        action.custom_minimum_size.y = 52
        action.focus_mode = Control.FOCUS_NONE
        action.add_theme_color_override("font_color", Color.WHITE)
        action.add_theme_color_override("font_hover_color", Color.WHITE)
        action.add_theme_stylebox_override("normal", FantasyObjects.action_button(action == undo_button))
        action.add_theme_stylebox_override("hover", FantasyObjects.action_button(action == undo_button))
    _refresh()

# Level rules come from the merge level data file; these defaults only apply if it is missing.
func _load_rules() -> void:
    target_score = 20
    spawn_four = 0.10
    start_tiles = 2
    undos_left = 3
    var cfg: Dictionary = LevelData.get_level("merge", difficulty_level)
    var p: Dictionary = cfg.get("params", {})
    if p.is_empty():
        return
    target_score = LevelData.goal_score("merge", difficulty_level)
    spawn_four = float(p.get("spawn_four", 0.10))
    start_tiles = clampi(int(p.get("start_tiles", 2)), 1, 6)
    undos_left = maxi(0, int(p.get("undos", 0)))

func _spawn_tile() -> Vector2i:
    var spots: Array[Vector2i] = []
    for y in range(N):
        for x in range(N):
            if board[y][x] == 0:
                spots.append(Vector2i(x, y))
    if spots.is_empty():
        return Vector2i(-1, -1)
    var p: Vector2i = spots[rng.randi_range(0, spots.size() - 1)]
    board[p.y][p.x] = 4 if rng.randf() < spawn_four else 2
    spawned_cell = p
    return p

# The cell at position `pos` (0 = the edge the tiles move toward) of line number `line` for a swipe direction.
func _cell(dir: Vector2i, line: int, pos: int) -> Vector2i:
    if dir == Vector2i.LEFT:
        return Vector2i(pos, line)
    if dir == Vector2i.RIGHT:
        return Vector2i(N - 1 - pos, line)
    if dir == Vector2i.UP:
        return Vector2i(line, pos)
    return Vector2i(line, N - 1 - pos)

# Slides one line toward index 0. Each tile can merge at most once. Returns the new values, the score gained and
# the indexes (in the new line) that are results of a merge.
func _slide_line(line: Array) -> Dictionary:
    var packed: Array = []
    for v in line:
        if int(v) > 0:
            packed.append(int(v))
    var out: Array = []
    var merged_at: Array = []
    var gain := 0
    var i := 0
    while i < packed.size():
        if i + 1 < packed.size() and packed[i] == packed[i + 1]:
            var value: int = int(packed[i]) * 2
            out.append(value)
            merged_at.append(out.size() - 1)
            gain += value
            i += 2
        else:
            out.append(packed[i])
            i += 1
    while out.size() < line.size():
        out.append(0)
    return {"values": out, "gain": gain, "merged": merged_at}

# Pure function: what would this board look like after a swipe? Does not touch the game state.
func _apply_slide(src: Array, dir: Vector2i) -> Dictionary:
    var result: Array = []
    for y in range(N):
        var row: Array = []
        for x in range(N):
            row.append(int(src[y][x]))
        result.append(row)
    var gain := 0
    var merged: Array[Vector2i] = []
    for line in range(N):
        var values: Array = []
        for pos in range(N):
            var c: Vector2i = _cell(dir, line, pos)
            values.append(int(src[c.y][c.x]))
        var slid: Dictionary = _slide_line(values)
        gain += int(slid["gain"])
        for pos in range(N):
            var c2: Vector2i = _cell(dir, line, pos)
            result[c2.y][c2.x] = int(slid["values"][pos])
        for pos in slid["merged"]:
            merged.append(_cell(dir, line, int(pos)))
    var changed := false
    for y in range(N):
        for x in range(N):
            if int(result[y][x]) != int(src[y][x]):
                changed = true
    return {"board": result, "gain": gain, "changed": changed, "merged": merged}

func _copy_board(src: Array) -> Array:
    var copy: Array = []
    for row in src:
        copy.append((row as Array).duplicate())
    return copy

# One player move. Returns true when the board changed.
func _slide(dir: Vector2i) -> bool:
    if not running:
        return false
    var outcome: Dictionary = _apply_slide(board, dir)
    if not bool(outcome["changed"]):
        status.text = "Nothing moved. Try another direction."
        return false
    last_state = {"board": _copy_board(board), "score": score, "moves": moves}
    board = outcome["board"]
    var gain: int = int(outcome["gain"])
    score += gain
    moves += 1
    merged_cells = outcome["merged"]
    _spawn_tile()
    if gain >= 64:
        status.text = "SUPER MERGE! +%d" % gain
    elif gain > 0:
        status.text = "NICE MERGE! +%d" % gain
    else:
        status.text = "Slide!"
    if gain > 0:
        _merge_sparkles()
        status.add_theme_color_override("font_color", Color("#fef08a"))
    else:
        status.add_theme_color_override("font_color", Color("#e2e8ff"))
    _refresh()
    _after_move_checks()
    return true

func _can_move() -> bool:
    for y in range(N):
        for x in range(N):
            if board[y][x] == 0:
                return true
            if x + 1 < N and board[y][x] == board[y][x + 1]:
                return true
            if y + 1 < N and board[y][x] == board[y + 1][x]:
                return true
    return false

func _best_tile() -> int:
    var best := 0
    for row in board:
        for v in row:
            best = maxi(best, int(v))
    return best

func _after_move_checks() -> void:
    if not running:
        return
    if score >= target_score:
        running = false
        status.text = "LEVEL %d COMPLETE! Target %d reached!" % [difficulty_level, target_score]
        finished.emit("merge", score, {"moves": moves, "undos_used": undos_used, "best_tile": _best_tile()})
        return
    if not _can_move():
        if undos_left > 0 and not last_state.is_empty():
            status.text = "No moves left! Press UNDO to take back your last move."
            status.add_theme_color_override("font_color", Color("#ff8eb8"))
            return
        running = false
        status.text = "No moves left! Final score: %d" % score
        finished.emit("merge", score, {"moves": moves, "undos_used": undos_used, "best_tile": _best_tile(), "reason": "board locked"})

# Takes back the last move (one step only). Using an undo costs the third star on levels that offer undos.
func _undo() -> void:
    if not running or undos_left <= 0 or last_state.is_empty():
        return
    board = _copy_board(last_state["board"])
    score = int(last_state["score"])
    moves = int(last_state["moves"])
    last_state = {}
    undos_left -= 1
    undos_used += 1
    spawned_cell = Vector2i(-1, -1)
    merged_cells.clear()
    status.text = "Move undone. %d undo%s left." % [undos_left, "" if undos_left == 1 else "s"]
    status.add_theme_color_override("font_color", Color("#e2e8ff"))
    _refresh()

func _unhandled_key_input(event: InputEvent) -> void:
    if not (event is InputEventKey) or not event.pressed or event.echo:
        return
    match event.keycode:
        KEY_LEFT, KEY_A:
            _slide(Vector2i.LEFT)
        KEY_RIGHT, KEY_D:
            _slide(Vector2i.RIGHT)
        KEY_UP, KEY_W:
            _slide(Vector2i.UP)
        KEY_DOWN, KEY_S:
            _slide(Vector2i.DOWN)

func _input(event: InputEvent) -> void:
    if not (event is InputEventMouseButton) or event.button_index != MOUSE_BUTTON_LEFT:
        return
    if event.pressed:
        swiping = is_instance_valid(board_panel) and board_panel.get_global_rect().has_point(event.position)
        swipe_start = event.position
    elif swiping:
        swiping = false
        _swipe(event.position - swipe_start)

func _swipe(delta: Vector2) -> void:
    if delta.length() < SWIPE_MIN_DISTANCE:
        return
    if absf(delta.x) > absf(delta.y):
        _slide(Vector2i.RIGHT if delta.x > 0.0 else Vector2i.LEFT)
    else:
        _slide(Vector2i.DOWN if delta.y > 0.0 else Vector2i.UP)

func _refresh():
    if not is_instance_valid(grid):
        return
    for c in grid.get_children():
        c.queue_free()
    for y in range(N):
        for x in range(N):
            var v: int = board[y][x]
            var b := Button.new()
            b.text = "" if v == 0 else str(v)
            b.custom_minimum_size = Vector2(50, 70)
            b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
            b.size_flags_vertical = Control.SIZE_EXPAND_FILL
            b.add_theme_font_size_override("font_size", TextSize.px(34 if v < 1000 else 26))
            b.add_theme_color_override("font_color", Color("#ffffff"))
            b.add_theme_color_override("font_hover_color", Color("#ffffff"))
            b.add_theme_color_override("font_disabled_color", Color("#ffffff"))
            var tile_style := FantasyObjects.tile(v, false)
            b.add_theme_stylebox_override("normal", tile_style)
            b.add_theme_stylebox_override("hover", tile_style)
            b.add_theme_stylebox_override("pressed", tile_style)
            b.add_theme_color_override("font_shadow_color", Color("#17152f", 0.65))
            b.add_theme_constant_override("shadow_offset_x", 1)
            b.add_theme_constant_override("shadow_offset_y", 2)
            # Tiles are just pictures here: swipes and taps go to the board, not to the tile.
            b.mouse_filter = Control.MOUSE_FILTER_IGNORE
            b.focus_mode = Control.FOCUS_NONE
            grid.add_child(b)
            var cell := Vector2i(x, y)
            if v != 0 and (cell == spawned_cell or merged_cells.has(cell)):
                b.pivot_offset = Vector2(35, 35)
                b.scale = Vector2(0.6, 0.6) if cell == spawned_cell else Vector2(1.18, 1.18)
                var tile_tween := create_tween()
                tile_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
                tile_tween.tween_property(b, "scale", Vector2.ONE, 0.16)
    score_label.text = "SCORE %d / %d" % [score, target_score]
    moves_label.text = "MOVES %d" % moves
    if is_instance_valid(undo_button):
        undo_button.text = "UNDO (%d)" % undos_left
        undo_button.disabled = undos_left <= 0 or last_state.is_empty() or not running

func _tile_style(c: Color) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = c
    s.corner_radius_top_left = 20
    s.corner_radius_top_right = 20
    s.corner_radius_bottom_left = 20
    s.corner_radius_bottom_right = 20
    s.content_margin_left = 5
    s.content_margin_right = 5
    s.content_margin_top = 5
    s.content_margin_bottom = 5
    s.border_width_left = 5
    s.border_width_right = 5
    s.border_width_top = 5
    s.border_width_bottom = 5
    s.border_color = Color("#ffda74")
    s.shadow_color = Color("#5724c2", 0.85)
    s.shadow_size = 10
    s.shadow_offset = Vector2(0, 5)
    return s

# A brief gold-and-aqua burst around the score when tiles combine.
func _merge_sparkles() -> void:
    if not is_instance_valid(score_label):
        return
    var parent: Control = score_label.get_parent() as Control
    if parent == null:
        return
    var center: Vector2 = score_label.position + score_label.size * 0.5
    for i in range(5):
        var sparkle := ColorRect.new()
        sparkle.color = Color("#ffe09a") if i % 2 == 0 else Color("#86f5e7")
        sparkle.size = Vector2(6, 6)
        sparkle.mouse_filter = Control.MOUSE_FILTER_IGNORE
        sparkle.position = center
        parent.add_child(sparkle)
        var a: float = TAU * float(i) / 5.0
        var end: Vector2 = center + Vector2(cos(a), sin(a)) * 28.0
        var tw := create_tween().set_parallel(true)
        tw.tween_property(sparkle, "position", end, 0.32)
        tw.tween_property(sparkle, "modulate:a", 0.0, 0.32)
        tw.chain().tween_callback(sparkle.queue_free)
