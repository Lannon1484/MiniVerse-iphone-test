extends Panel
## Decorative, input-transparent Fantasy Arcade frame for every minigame.
## The gameplay scene remains the parent; this does not intercept touches.
const FantasyTheme = preload("res://ui/fantasy_theme.gd")

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var frame := StyleBoxFlat.new()
    frame.bg_color = Color(0, 0, 0, 0)
    frame.border_color = FantasyTheme.GOLD.darkened(0.12)
    frame.set_border_width_all(3)
    frame.set_corner_radius_all(16)
    frame.draw_center = false
    add_theme_stylebox_override("panel", frame)
