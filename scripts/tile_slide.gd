extends Control
const TextSize = preload("res://scripts/text_size.gd")

signal finished(game_id: String, score: int, extra: Dictionary)

const Difficulty = preload("res://scripts/difficulty.gd")
const FantasyObjects = preload("res://scripts/fantasy_arcade_objects.gd")
const FantasyTheme = preload("res://ui/fantasy_theme.gd")
const LevelData = preload("res://scripts/level_data.gd")
const TILE_COLORS := [Color("#a25be4"), Color("#43cce9"), Color("#ff55cc"), Color("#42d77d")]
var board: Array[int] = []
var cells: Array[Button] = []
var status: Label
var moves: int = 0
var cols: int = 3
var rows: int = 3
var level: int = 1
var par: int = 0                # fewest possible moves (0 = no level data)
var three_moves: int = 0
var two_moves: int = 0
var grid: GridContainer
var reshuffle: Button
var running: bool = false
var rng := RandomNumberGenerator.new()

func start_game() -> void:
    rng.randomize()
    var root := VBoxContainer.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_theme_constant_override("separation", 16)
    add_child(root)
    var title := Label.new()
    title.text = "TILE SLIDE"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", TextSize.px(29))
    title.add_theme_color_override("font_color", Color("#ffe1a0"))
    root.add_child(title)
    status = Label.new()
    status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    status.add_theme_font_size_override("font_size", TextSize.px(20))
    root.add_child(status)
    grid = GridContainer.new()
    grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    root.add_child(grid)
    var hint := Label.new()
    hint.text = "TAP A TILE BESIDE THE EMPTY SPACE"
    hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    hint.add_theme_font_size_override("font_size", TextSize.px(17))
    root.add_child(hint)
    reshuffle = Button.new()
    reshuffle.text = "NEW PUZZLE"
    reshuffle.custom_minimum_size.y = 54
    FantasyTheme.apply_button(reshuffle)
    reshuffle.pressed.connect(_new_puzzle)
    root.add_child(reshuffle)
    _new_puzzle()

func _build_grid() -> void:
    for cell in cells:
        cell.queue_free()
    cells.clear()
    grid.columns = cols
    for index in range(cols * rows):
        var cell := Button.new()
        cell.custom_minimum_size = Vector2(80, 130)
        cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        cell.add_theme_font_size_override("font_size", TextSize.px(31))
        var target: int = index
        cell.pressed.connect(func(): _tap(target))
        grid.add_child(cell)
        cells.append(cell)

# Level puzzle from data/levels/slide.json: a fixed board with a known best solution. Returns false when there is no data.
func _load_level() -> bool:
    level = Difficulty.level("slide")
    par = 0
    three_moves = 0
    two_moves = 0
    var cfg: Dictionary = LevelData.get_level("slide", level)
    var params: Dictionary = cfg.get("params", {})
    if not params.has("tiles"):
        cols = 3
        rows = 3
        return false
    cols = int(params["cols"])
    rows = int(params["rows"])
    par = int(params["par"])
    var stars: Dictionary = cfg.get("stars", {})
    three_moves = int(stars.get("three_moves", 0))
    two_moves = int(stars.get("two_moves", 0))
    board.clear()
    for value in params["tiles"]:
        board.append(int(value))
    return true

func _new_puzzle() -> void:
    var has_data: bool = _load_level()
    if cells.size() != cols * rows:
        _build_grid()
    if has_data:
        moves = 0
        running = true
        reshuffle.text = "RESTART PUZZLE"
        _refresh()
        return
    reshuffle.text = "NEW PUZZLE"
    board.clear()
    for value in range(1, cols * rows):
        board.append(value)
    board.append(0)
    var previous_empty: int = -1
    # Difficulty grows gradually while every puzzle remains solvable:
    # shuffle by legal moves starting from the solved configuration.
    var shuffle_moves: int = 20 + mini(24, maxi(0, Difficulty.level("slide") - 1) * 3)
    for turn in range(shuffle_moves):
        var empty: int = board.find(0)
        var choices: Array[int] = _neighbors(empty)
        if choices.size() > 1:
            choices.erase(previous_empty)
        var selected: int = choices[rng.randi_range(0, choices.size() - 1)]
        board[empty] = board[selected]
        board[selected] = 0
        previous_empty = empty
    # Avoid handing out a solved board after a random walk.
    if _solved():
        var empty: int = board.find(0)
        var neighbor: int = _neighbors(empty)[0]
        board[empty] = board[neighbor]
        board[neighbor] = 0
    moves = 0
    running = true
    _refresh()

func _neighbors(index: int) -> Array[int]:
    var result: Array[int] = []
    var x: int = index % cols
    var y: int = int(index / cols)
    if x > 0: result.append(index - 1)
    if x < cols - 1: result.append(index + 1)
    if y > 0: result.append(index - cols)
    if y < rows - 1: result.append(index + cols)
    return result

func _tap(index: int) -> void:
    if not running:
        return
    var empty: int = board.find(0)
    if not _neighbors(empty).has(index):
        return
    board[empty] = board[index]
    board[index] = 0
    moves += 1
    # Quick jewel-tile pulse on each valid slide, without delaying input.
    var moved_cell: Button = cells[empty]
    moved_cell.pivot_offset = moved_cell.size * 0.5
    var slide_tween := create_tween()
    slide_tween.tween_property(moved_cell, "scale", Vector2(1.06, 1.06), 0.10)
    slide_tween.tween_property(moved_cell, "scale", Vector2.ONE, 0.13)
    if _solved():
        running = false
        _refresh()
        var points: int = maxi(25, 500 - moves * 8)
        if par > 0:
            points = maxi(25, 500 - maxi(0, moves - par) * 8)    # a perfect solution scores 500
        finished.emit("slide", points, {"won": true, "completed": true, "moves": moves, "par": par})
    else:
        _refresh()

func _solved() -> bool:
    var n: int = cols * rows
    for index in range(n - 1):
        if board[index] != index + 1:
            return false
    return board[n - 1] == 0

func _refresh() -> void:
    status.text = ("PUZZLE SOLVED!  " if not running else "MOVES: ") + str(moves)
    if par > 0:
        status.text += "   |   BEST %d   |   3 STARS: %d OR FEWER" % [par, three_moves]
    for index in range(cells.size()):
        var cell: Button = cells[index]
        var value: int = board[index]
        cell.text = "" if value == 0 else str(value)
        cell.disabled = not running or value == 0
        cell.focus_mode = Control.FOCUS_NONE
        var bg: Color = Color("#253052") if value == 0 else TILE_COLORS[(value - 1) % TILE_COLORS.size()]
        var style: StyleBoxFlat = FantasyObjects.surface(bg) if value != 0 else FantasyObjects.surface(Color("#241b4d"))
        if value == 0:
            style.border_color = Color("#71529e")
            style.shadow_size = 2
        var hover: StyleBoxFlat = FantasyObjects.surface(bg.lightened(0.16)) if value != 0 else style
        cell.add_theme_stylebox_override("normal", style)
        cell.add_theme_stylebox_override("hover", hover)
        cell.add_theme_stylebox_override("pressed", style)
        cell.add_theme_stylebox_override("disabled", style)
        cell.add_theme_color_override("font_color", Color("#fff7dc"))
        cell.add_theme_color_override("font_disabled_color", Color.WHITE)
