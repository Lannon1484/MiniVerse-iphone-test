extends HBoxContainer
const TextSize = preload("res://scripts/text_size.gd")
## Phase 48: the shared live-stat row of the in-game HUD. Read-only: it only reads values from the game
## (score, goal, moves, time...) and never changes scoring, saves or input.
const FantasyTheme = preload("res://ui/fantasy_theme.gd")
const HudRules = preload("res://scripts/hud_rules.gd")
var tracked_game: Control
var defs: Array = []
var value_labels: Dictionary = {}
var elapsed: float = 0.0


func setup(game: Control, id: String) -> void:
    tracked_game = game
    name = "GameHudStats"
    add_theme_constant_override("separation", 8)
    size_flags_horizontal = Control.SIZE_EXPAND_FILL
    for def in HudRules.stat_defs(id):
        # Skip stats this game does not have.
        if game.get(str(def["prop"])) == null:
            continue
        defs.append(def)
        value_labels[str(def["label"])] = _pill(str(def["label"]), FantasyTheme.GOLD if str(def["label"]) == "SCORE" else FantasyTheme.CYAN)
    refresh()


func _pill(title: String, accent: Color) -> Label:
    var panel := PanelContainer.new()
    panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    FantasyTheme.apply_panel(panel, "hud")
    add_child(panel)
    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", 0)
    panel.add_child(column)
    var heading := Label.new()
    heading.text = title
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    heading.add_theme_font_size_override("font_size", TextSize.px(12))
    heading.add_theme_color_override("font_color", Color("#c8bee8"))
    column.add_child(heading)
    var value := Label.new()
    value.name = "Value_" + title
    value.text = "0"
    value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    value.add_theme_font_size_override("font_size", TextSize.px(21))
    value.add_theme_color_override("font_color", accent)
    column.add_child(value)
    return value


func _process(delta: float) -> void:
    elapsed += delta
    if elapsed >= 0.1:
        elapsed = 0.0
        refresh()


func refresh() -> void:
    if not is_instance_valid(tracked_game):
        return
    for def in defs:
        var label: Label = value_labels[str(def["label"])]
        var value = tracked_game.get(str(def["prop"]))
        var value2 = tracked_game.get(str(def["prop2"])) if def.has("prop2") else null
        if value == null:
            continue
        label.text = HudRules.value_text(str(def["kind"]), value, value2)
