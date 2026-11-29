extends Control
const FantasyTheme = preload("res://ui/fantasy_theme.gd")

func _ready() -> void:
    preload("res://scripts/symbol_font.gd").install()
    var background := TextureRect.new()
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    background.texture = load("res://assets/lobby/fantasy_menu_backdrop.png")
    background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    background.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(background)

    var veil := ColorRect.new()
    veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    veil.color = Color(0.06, 0.04, 0.17, 0.52)
    veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(veil)

    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(center)
    var panel := PanelContainer.new()
    panel.custom_minimum_size = Vector2(500, 0)
    panel.add_theme_stylebox_override("panel", FantasyTheme.panel_style())
    center.add_child(panel)
    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", 18)
    panel.add_child(column)
    var heading := Label.new()
    heading.text = "MiniVerse"
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    heading.add_theme_color_override("font_color", FantasyTheme.GOLD)
    heading.add_theme_font_size_override("font_size", 48)
    column.add_child(heading)
    var subheading := Label.new()
    subheading.text = "FANTASY ARCADE • UI PREVIEW"
    subheading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    subheading.add_theme_color_override("font_color", FantasyTheme.CYAN)
    subheading.add_theme_font_size_override("font_size", 19)
    column.add_child(subheading)
    var ornament := TextureRect.new()
    ornament.texture = load("res://assets/fantasy_arcade/royal_crystal_header.png")
    ornament.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    ornament.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    ornament.custom_minimum_size = Vector2(0, 50)
    ornament.mouse_filter = Control.MOUSE_FILTER_IGNORE
    column.add_child(ornament)
    var sample_hud := PanelContainer.new()
    FantasyTheme.apply_panel(sample_hud, "hud")
    column.add_child(sample_hud)
    var hud_label := Label.new()
    hud_label.text = "★ SCORE  2,450     ◆ LEVEL  08"
    hud_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hud_label.add_theme_color_override("font_color", FantasyTheme.GOLD)
    hud_label.add_theme_font_size_override("font_size", 19)
    sample_hud.add_child(hud_label)
    for caption in ["PLAY GAMES", "EARN REWARDS", "SHOP"]:
        var b := Button.new()
        b.text = caption
        FantasyTheme.apply_button(b, caption == "PLAY GAMES")
        column.add_child(b)
    var disabled_button := Button.new()
    disabled_button.text = "COMING SOON"
    FantasyTheme.apply_button(disabled_button, false)
    disabled_button.disabled = true
    column.add_child(disabled_button)
    var note := Label.new()
    note.text = "Preview only — no save data or games changed"
    note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    note.add_theme_font_size_override("font_size", 15)
    column.add_child(note)
