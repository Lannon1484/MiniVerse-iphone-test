extends RefCounted
const TextSize = preload("res://scripts/text_size.gd")
## Shared Fantasy Arcade design tokens and styles. Does not alter game state.
const PURPLE := Color("#30216c")
const NAVY := Color("#17152f")
const PANEL := Color("#36265f")
const GOLD := Color("#ffd15a")
const BLUE := Color("#287bff")
const CYAN := Color("#43e9ff")
const WHITE := Color("#ffffff")

static func panel_style() -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = PANEL
    s.border_color = GOLD
    s.set_border_width_all(3)
    s.set_corner_radius_all(18)
    s.set_content_margin_all(16)
    s.shadow_color = Color(0.05, 0.02, 0.15, 0.55)
    s.shadow_size = 6
    s.border_width_bottom = 5
    s.border_blend = true
    return s

static func button_style(primary: bool = true) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = BLUE if primary else PURPLE
    s.border_color = GOLD
    s.set_border_width_all(3)
    s.set_corner_radius_all(15)
    s.set_content_margin_all(10)
    s.shadow_color = Color(0.05, 0.02, 0.15, 0.5)
    s.shadow_size = 5
    s.border_width_bottom = 5
    s.border_blend = true
    return s

static func apply_button(b: Button, primary: bool = true) -> void:
    b.add_theme_stylebox_override("normal", button_style(primary))
    var hover := button_style(primary)
    hover.bg_color = Color("#356fe0") if primary else Color("#6644aa")
    b.add_theme_stylebox_override("hover", hover)
    var pressed := button_style(primary)
    pressed.bg_color = Color("#174aa5") if primary else Color("#24134c")
    b.add_theme_stylebox_override("pressed", pressed)
    var disabled := button_style(primary)
    disabled.bg_color = Color("#393251")
    disabled.border_color = Color("#887b9c")
    b.add_theme_stylebox_override("disabled", disabled)
    b.add_theme_stylebox_override("focus", focus_style())
    b.add_theme_color_override("font_color", WHITE)
    b.add_theme_color_override("font_hover_color", WHITE)
    b.add_theme_color_override("font_pressed_color", WHITE)
    b.add_theme_color_override("font_disabled_color", Color("#c3bad1"))
    b.add_theme_color_override("font_focus_color", WHITE)
    b.add_theme_color_override("font_outline_color", Color("#21183e"))
    b.add_theme_constant_override("outline_size", 1)
    b.add_theme_font_size_override("font_size", TextSize.px(23))
    b.custom_minimum_size = Vector2(0, 64)

# Phase 6: reusable presentation for navigation, HUD counters and modal panels.
# These helpers are visual only: no signals, game state, or save data are changed.
static func hud_style() -> StyleBoxFlat:
    var s := panel_style()
    s.bg_color = Color("#241b4d")
    s.set_border_width_all(2)
    s.set_corner_radius_all(13)
    s.set_content_margin_all(9)
    return s

static func modal_style() -> StyleBoxFlat:
    var s := panel_style()
    s.bg_color = Color("#2b2058")
    s.set_border_width_all(4)
    s.set_corner_radius_all(22)
    s.shadow_size = 9
    return s

static func navigation_style(selected: bool) -> StyleBoxFlat:
    var s := button_style(selected)
    s.bg_color = Color("#51358c") if selected else Color("#2c2255")
    s.border_color = GOLD if selected else Color("#9277b6")
    s.set_border_width_all(2)
    s.border_width_bottom = 3
    s.shadow_size = 3
    return s

static func focus_style() -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = Color(0, 0, 0, 0)
    s.border_color = CYAN
    s.set_border_width_all(2)
    s.set_corner_radius_all(17)
    return s

static func apply_panel(p: PanelContainer, variant: String = "standard") -> void:
    var s: StyleBoxFlat = hud_style() if variant == "hud" else (modal_style() if variant == "modal" else panel_style())
    p.add_theme_stylebox_override("panel", s)
