extends Control
# Phase 49: shared scaffolding for the games in scripts/games/.
# A game sets game_id, calls _load_level() and _build_frame(), then draws on `field` and emits `finished`.
# The in-game HUD (main.gd) reads the public properties score, goal, moves and time_left from the game.
signal finished(game_id: String, score: int, extra: Dictionary)
signal gameplay_sound(kind: String)
const Difficulty = preload("res://scripts/difficulty.gd")
const LevelData = preload("res://scripts/level_data.gd")
const FieldScript = preload("res://scripts/games/mini_field.gd")
const GOLD_TEXT := Color("#ffe9a8")
const SOFT_TEXT := Color("#aeb8df")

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
    title_label.add_theme_font_size_override("font_size", 25)
    title_label.add_theme_color_override("font_color", GOLD_TEXT)
    root_box.add_child(title_label)
    hint_label = Label.new()
    hint_label.text = hint
    hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    hint_label.add_theme_font_size_override("font_size", 15)
    hint_label.add_theme_color_override("font_color", SOFT_TEXT)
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
