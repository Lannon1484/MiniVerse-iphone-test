extends HBoxContainer
const TextSize = preload("res://scripts/text_size.gd")
## Read-only shared HUD for the first three Fantasy Arcade conversions.
## Phase 8 adds a consistent third LEVEL counter.
## Reads gameplay values but never changes scoring, saves, or input.
const FantasyTheme = preload("res://ui/fantasy_theme.gd")
const Difficulty = preload("res://scripts/difficulty.gd")
var tracked_game: Control
var game_key: String = ""
var primary_value: Label
var secondary_value: Label
var elapsed: float = 0.0

func setup(game: Control, id: String) -> void:
    tracked_game = game
    game_key = id
    add_theme_constant_override("separation", 8)
    size_flags_horizontal = Control.SIZE_EXPAND_FILL
    primary_value = _counter("SCORE" if id != "stack" else "HEIGHT", FantasyTheme.GOLD)
    secondary_value = _counter("MOVES" if id == "merge" else ("BLOCKS" if id == "stack" else "STRIKES"), FantasyTheme.CYAN)
    var level_value := _counter("LEVEL", FantasyTheme.WHITE)
    level_value.text = str(Difficulty.level(id))
    _update_values()

func _counter(title: String, accent: Color) -> Label:
    var panel := PanelContainer.new()
    panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    FantasyTheme.apply_panel(panel, "hud")
    add_child(panel)
    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", 2)
    panel.add_child(column)
    var heading := Label.new()
    heading.text = title
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    heading.add_theme_font_size_override("font_size", TextSize.px(13))
    heading.add_theme_color_override("font_color", Color("#c8bee8"))
    column.add_child(heading)
    var value := Label.new()
    value.text = "0"
    value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    value.add_theme_font_size_override("font_size", TextSize.px(22))
    value.add_theme_color_override("font_color", accent)
    column.add_child(value)
    return value

func _process(delta: float) -> void:
    elapsed += delta
    if elapsed >= 0.12:
        elapsed = 0.0
        _update_values()

func _update_values() -> void:
    if not is_instance_valid(tracked_game) or primary_value == null:
        return
    primary_value.text = str(int(tracked_game.get("score")))
    match game_key:
        "merge": secondary_value.text = str(int(tracked_game.get("moves")))
        "stack": secondary_value.text = str(int(tracked_game.get("score")))
        "forge": secondary_value.text = "%d / %d" % [int(tracked_game.get("strikes_done")), int(tracked_game.get("strikes_required"))]
