extends RefCounted
const TextSize = preload("res://scripts/text_size.gd")
## Shared Fantasy Arcade design tokens and styles. Does not alter game state.
## Phase 64: apply() changes these colors and shapes to match a theme. The values here are the Classic look.
const WHITE := Color("#ffffff")
static var PURPLE := Color("#30216c")
static var NAVY := Color("#17152f")
static var PANEL := Color("#36265f")
static var GOLD := Color("#ffd15a")
static var BLUE := Color("#287bff")
static var CYAN := Color("#43e9ff")
static var TITLE := Color("#ffe39c")
# Ordinary buttons. Clear means they are a mix of their own color and the theme's, as in Classic.
static var BUTTON := Color(0, 0, 0, 0)
# Cards with a reward to claim, cards that are claimed or locked, and buttons that are turned off.
static var READY := Color("#293260")
static var DONE := Color("#292145")
static var DIM := Color("#8b77b2")
static var OFF := Color("#2b2558")
static var OFF_LINE := Color("#5f558f")
static var HUD := Color("#241b4d")
static var MODAL := Color("#2b2058")
static var NAV_ON := Color("#51358c")
static var NAV_OFF := Color("#2c2255")
static var NAV_LINE := Color("#9277b6")
static var RADIUS := 18
# How solid the cards are. Below 1, a little of the scene shows through.
static var SOLID := 1.0
# How see-through cards can be with a menu background on. see_through() picks how solid they are for each theme and
# background, so text on them is always easy to read (phase_71_test.gd).
const SEE_THROUGH := 0.70
const CARD_TEXT := [Color("#e4eaff"), Color("#f5f7ff"), Color("#d4c8f2")]
static var applied := "classic"


static func apply(id: String, look: Dictionary) -> void:
    if id == applied:
        return
    applied = id
    if id == "classic":
        PURPLE = Color("#30216c")
        NAVY = Color("#17152f")
        PANEL = Color("#36265f")
        GOLD = Color("#ffd15a")
        BLUE = Color("#287bff")
        CYAN = Color("#43e9ff")
        TITLE = Color("#ffe39c")
        BUTTON = Color(0, 0, 0, 0)
        READY = Color("#293260")
        DONE = Color("#292145")
        DIM = Color("#8b77b2")
        OFF = Color("#2b2558")
        OFF_LINE = Color("#5f558f")
        HUD = Color("#241b4d")
        MODAL = Color("#2b2058")
        NAV_ON = Color("#51358c")
        NAV_OFF = Color("#2c2255")
        NAV_LINE = Color("#9277b6")
        RADIUS = 18
        SOLID = 1.0
        return
    PANEL = Color(str(look["panel"]))
    NAVY = Color(str(look["navy"]))
    GOLD = Color(str(look["trim"]))
    CYAN = Color(str(look["glow"]))
    BLUE = Color(str(look["primary"]))
    BUTTON = Color(str(look["button"]))
    TITLE = GOLD.lightened(0.25)
    PURPLE = PANEL.lerp(BUTTON, 0.5)
    READY = PANEL.lerp(CYAN, 0.10)
    DONE = PANEL.darkened(0.30)
    DIM = PANEL.lightened(0.40)
    OFF = PANEL.darkened(0.25)
    OFF_LINE = PANEL.lightened(0.20)
    HUD = PANEL.darkened(0.30)
    MODAL = PANEL.darkened(0.15)
    NAV_ON = BUTTON
    NAV_OFF = PANEL.darkened(0.25)
    NAV_LINE = PANEL.lerp(GOLD, 0.40)
    RADIUS = int(look["radius"])
    SOLID = 0.90


# The most see-through cards can be over a background, with text on them still easy to read (a contrast of 4.5). It
# imagines the worst case behind a card: the brightest part of the theme's scene, the background's color, then a bright
# part of its scenery. Call it after apply().
static func see_through(tint: Color) -> float:
    var behind := Color.WHITE.lerp(Color("#17103d") if applied == "classic" else NAVY, 0.35 if applied == "classic" else 0.76)
    behind = behind.lerp(Color(tint, 1.0), 0.75).lerp(Color.WHITE, 0.5)
    var solid := SEE_THROUGH
    while solid < 1.0:
        var easy := true
        for panel in [PANEL, READY, DONE]:
            for ink in CARD_TEXT:
                if contrast(ink, behind.lerp(panel, solid)) < 4.5:
                    easy = false
        if easy:
            return solid
        solid += 0.02
    return 1.0


static func contrast(a: Color, b: Color) -> float:
    var light: Array = []
    for color in [a, b]:
        var c: Color = color.srgb_to_linear()
        light.append(0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b + 0.05)
    return maxf(light[0], light[1]) / minf(light[0], light[1])


static func panel_style() -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = Color(PANEL, SOLID)
    s.border_color = GOLD
    s.set_border_width_all(3)
    s.set_corner_radius_all(RADIUS)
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
    s.set_corner_radius_all(maxi(RADIUS - 3, 0))
    s.set_content_margin_all(10)
    s.shadow_color = Color(0.05, 0.02, 0.15, 0.5)
    s.shadow_size = 5
    s.border_width_bottom = 5
    s.border_blend = true
    return s

static func apply_button(b: Button, primary: bool = true) -> void:
    b.add_theme_stylebox_override("normal", button_style(primary))
    var hover := button_style(primary)
    hover.bg_color = (Color("#356fe0") if primary else Color("#6644aa")) if applied == "classic" else hover.bg_color.lightened(0.08)
    b.add_theme_stylebox_override("hover", hover)
    var pressed := button_style(primary)
    pressed.bg_color = (Color("#174aa5") if primary else Color("#24134c")) if applied == "classic" else pressed.bg_color.darkened(0.2)
    b.add_theme_stylebox_override("pressed", pressed)
    var disabled := button_style(primary)
    disabled.bg_color = Color("#393251") if applied == "classic" else OFF
    disabled.border_color = Color("#887b9c") if applied == "classic" else OFF_LINE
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
    s.bg_color = HUD
    s.set_border_width_all(2)
    s.set_corner_radius_all(mini(maxi(RADIUS - 5, 0), 24))
    s.set_content_margin_all(9)
    return s

static func modal_style() -> StyleBoxFlat:
    var s := panel_style()
    s.bg_color = MODAL
    s.set_border_width_all(4)
    s.set_corner_radius_all(RADIUS + 4)
    s.shadow_size = 9
    return s

static func navigation_style(selected: bool) -> StyleBoxFlat:
    var s := button_style(selected)
    s.bg_color = NAV_ON if selected else NAV_OFF
    s.border_color = GOLD if selected else NAV_LINE
    s.set_border_width_all(2)
    s.border_width_bottom = 3
    s.shadow_size = 3
    return s

static func focus_style() -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = Color(0, 0, 0, 0)
    s.border_color = CYAN
    s.set_border_width_all(2)
    s.set_corner_radius_all(maxi(RADIUS - 1, 0))
    return s

static func apply_panel(p: PanelContainer, variant: String = "standard") -> void:
    var s: StyleBoxFlat = hud_style() if variant == "hud" else (modal_style() if variant == "modal" else panel_style())
    p.add_theme_stylebox_override("panel", s)
