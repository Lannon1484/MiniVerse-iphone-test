extends Control
const TextSize = preload("res://scripts/text_size.gd")
# Phase 49: shared scaffolding for the games in scripts/games/.
# A game sets game_id, calls _load_level() and _build_frame(), then draws on `field` and emits `finished`.
# The in-game HUD (main.gd) reads the public properties score, goal, moves and time_left from the game.
signal finished(game_id: String, score: int, extra: Dictionary)
signal gameplay_sound(kind: String)
const Difficulty = preload("res://scripts/difficulty.gd")
const LevelData = preload("res://scripts/level_data.gd")
const FieldScript = preload("res://scripts/games/mini_field.gd")
const GOLD_TEXT := Color("#ffe9a8")
const SOFT_TEXT := Color("#e2e8ff")
const PANEL := Color("#171238")
const PANEL_EDGE := Color("#8f7fe0")
const OPEN_CELL := Color("#3b3280")
const OPEN_EDGE := Color("#7d70cf")

var game_id := ""
var difficulty_level := 1
var level_cfg: Dictionary = {}
var params: Dictionary = {}
var running := false
var score := 0
var goal := 0
var moves := 0
var time_left := 0.0
var field: FieldScript
var title_label: Label
var hint_label: Label
var root_box: VBoxContainer

func _load_level() -> void:
    difficulty_level = Difficulty.level(game_id)
    level_cfg = LevelData.get_level(game_id, difficulty_level)
    params = level_cfg.get("params", {})
    goal = int(level_cfg.get("goal_score", 0))

func _build_frame(title: String, hint: String, field_height: float) -> void:
    root_box = VBoxContainer.new()
    root_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root_box.add_theme_constant_override("separation", 10)
    add_child(root_box)
    title_label = Label.new()
    title_label.text = title
    title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title_label.add_theme_font_size_override("font_size", TextSize.px(25))
    title_label.add_theme_color_override("font_color", GOLD_TEXT)
    # The bar above the game already shows the title, so this space goes to the bigger instructions.
    title_label.visible = false
    root_box.add_child(title_label)
    hint_label = Label.new()
    hint_label.text = hint
    hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    hint_label.add_theme_font_size_override("font_size", TextSize.px(15))
    hint_label.add_theme_color_override("font_color", SOFT_TEXT)
    # Keeps the text off the decorative frame.
    var hint_space := StyleBoxEmpty.new()
    hint_space.content_margin_left = 14.0
    hint_space.content_margin_right = 14.0
    hint_space.content_margin_top = 8.0
    hint_label.add_theme_stylebox_override("normal", hint_space)
    root_box.add_child(hint_label)
    field = FieldScript.new()
    field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    field.size_flags_vertical = Control.SIZE_EXPAND_FILL
    field.custom_minimum_size = Vector2(0, field_height)
    field.clip_contents = true
    root_box.add_child(field)

func _redraw() -> void:
    if is_instance_valid(field):
        field.queue_redraw()

# A tap or click on the field as a position, or Vector2(-1, -1) for any other event.
func _tap_position(event: InputEvent) -> Vector2:
    var click := event as InputEventMouseButton
    if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
        return click.position
    return Vector2(-1.0, -1.0)

func _text(at: Vector2, text: String, size: int, color: Color, width: float = 200.0) -> void:
    var font: Font = ThemeDB.fallback_font
    field.draw_string(font, at - Vector2(width * 0.5, 0.0), text, HORIZONTAL_ALIGNMENT_CENTER, width, size, color)

# A counter or message at the edge of the play area. It is always readable on a phone and always fits the width.
func _status(at: Vector2, text: String, size: int, color: Color, _width: float = 0.0) -> void:
    var fit: Array = _fit_status(text, size)
    _text(at, fit[0], fit[1], color, field.size.x - 16.0)

# The text and size that fit across the play area: [text, size].
func _fit_status(text: String, size: int) -> Array:
    var font: Font = ThemeDB.fallback_font
    var fitted: int = TextSize.px(size)
    var room: float = field.size.x - 16.0
    # Wide gaps between counters shrink before the letters do.
    while text.contains("   ") and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fitted).x > room:
        text = text.replace("   ", "  ")
    while fitted > 18 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fitted).x > room:
        fitted -= 1
    return [text, fitted]

# A solid panel behind a board, so the background picture does not show through it.
func _board_panel(rect: Rect2, margin: float = 4.0) -> void:
    field.draw_rect(rect.grow(margin), PANEL)
    field.draw_rect(rect.grow(margin), PANEL_EDGE, false, 2.0)

# An empty square that is easy to see on the panel.
func _open_cell(rect: Rect2) -> void:
    field.draw_rect(rect, OPEN_CELL)
    field.draw_rect(rect.grow(-1.0), OPEN_EDGE, false, 2.0)

# Text on its own dark label, for places where game pieces pass behind it.
func _badge(at: Vector2, text: String, size: int, color: Color) -> void:
    var text_size: Vector2 = ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size)
    var rect := Rect2(at.x - text_size.x * 0.5, at.y - float(size), text_size.x, float(size) * 1.25)
    field.draw_rect(rect.grow_individual(10.0, 4.0, 10.0, 4.0), Color(PANEL, 0.92))
    _text(at, text, size, color, text_size.x + 20.0)
