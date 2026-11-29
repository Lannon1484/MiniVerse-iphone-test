extends RefCounted
## Shared, code-drawn Fantasy Arcade object surfaces. No texture imports needed.
const GOLD := Color("#ffd15a")
const NAVY := Color("#17152f")

static func tile(value: int, selected: bool = false) -> StyleBoxFlat:
    var colors := {
        0: Color("#29234f"), 2: Color("#287bff"), 4: Color("#42d77d"),
        8: Color("#ff963a"), 16: Color("#a25be4"), 32: Color("#43cce9"),
        64: Color("#ef66ad"), 128: Color("#f0b83e"), 256: Color("#6558d8"),
        512: Color("#36a9ba"), 1024: Color("#e87c4c")
    }
    var base: Color = colors.get(value, Color("#f6bd49"))
    if selected:
        base = base.lightened(0.28)
    return surface(base, selected)

static func surface(base: Color, selected: bool = false) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = base
    s.set_corner_radius_all(16)
    s.set_border_width_all(4 if selected else 3)
    s.border_color = Color("#fff0b4") if selected else GOLD
    s.set_content_margin_all(5)
    s.shadow_color = Color("#0a0827", 0.65)
    s.shadow_size = 7
    s.shadow_offset = Vector2(0, 4)
    return s

static func action_button(primary: bool = true) -> StyleBoxFlat:
    return surface(Color("#287bff") if primary else Color("#62409d"))


## Use one text colour in every state. Tapping a button focuses it, and Godot's focused text is white by default.
static func set_text_color(button: Button, color: Color) -> void:
    for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
        button.add_theme_color_override(state, color)


## Apply a consistent Fantasy Arcade skin without replacing button signals.
static func style_button(button: Button, primary: bool = true) -> void:
    var normal := action_button(primary)
    var hover := surface(Color("#3a86ee") if primary else Color("#8459c2"), true)
    var pressed := surface(Color("#194b9b") if primary else Color("#41296d"), true)
    button.add_theme_stylebox_override("normal", normal)
    button.add_theme_stylebox_override("hover", hover)
    button.add_theme_stylebox_override("pressed", pressed)
    button.add_theme_stylebox_override("focus", surface(Color("#30216c"), true))
    button.add_theme_color_override("font_color", Color("#ffffff"))
    button.add_theme_color_override("font_hover_color", Color("#ffffff"))
    button.add_theme_color_override("font_pressed_color", Color("#ffffff"))
