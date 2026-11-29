extends Control
const TextSize = preload("res://scripts/text_size.gd")
# Phase 52.2: the HOW TO PLAY card. A short paged card: picture, a page title, a few words, page dots, BACK / NEXT / SKIP.
# It owns no game state. The app listens to `finished` and decides what to do (unfreeze the game, remember it was seen).
const Rules = preload("res://scripts/tutorial_rules.gd")

signal finished(completed: bool)   # completed = the player reached the end; false = skipped or closed with the back key

const GOLD := Color("#ffcf67")
const CYAN := Color("#43e9ff")
const TEXT := Color("#f5f7ff")
const MUTED := Color("#d4c8f2")
const CARD := Color("#2a1d52")
const ART_BG := Color("#36265f")

var game_id := ""
var game_name := ""
var page := 0
var page_total := 1
var closed := false
var reduce_motion := false

var _pages: Array = []
var _title_label: Label
var _text_label: Label
var _dots: HBoxContainer
var _back_button: Button
var _next_button: Button
var _skip_button: Button
var _make_button: Callable = Callable()

# opts: id, name, art (Texture2D, optional), reduce_motion, card_style (StyleBox, optional), make_button (Callable(text, callback) -> Button, optional)
func setup(opts: Dictionary) -> void:
    game_id = str(opts.get("id", ""))
    game_name = str(opts.get("name", game_id))
    reduce_motion = bool(opts.get("reduce_motion", false))
    if opts.get("make_button") is Callable:
        _make_button = opts["make_button"]
    _pages = Rules.pages(game_id)
    page_total = _pages.size()
    page = 0
    name = "TutorialPanel"
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    _build(opts)
    _show_page(0)

func _build(opts: Dictionary) -> void:
    var shade := ColorRect.new()
    shade.color = Color(0.02, 0.04, 0.13, 0.88)
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    shade.mouse_filter = Control.MOUSE_FILTER_STOP
    add_child(shade)
    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    center.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(center)
    var panel := PanelContainer.new()
    panel.custom_minimum_size = Vector2(620, 0)
    var style: StyleBox = opts.get("card_style") as StyleBox
    panel.add_theme_stylebox_override("panel", style if style != null else _default_style())
    center.add_child(panel)
    var margins := MarginContainer.new()
    for side in ["left", "right", "top", "bottom"]:
        margins.add_theme_constant_override("margin_" + side, 28)
    panel.add_child(margins)
    var body := VBoxContainer.new()
    body.add_theme_constant_override("separation", 18)
    margins.add_child(body)
    body.add_child(_label("HOW TO PLAY", 30, CYAN))
    body.add_child(_label(game_name, 38, TEXT))
    body.add_child(_picture(opts.get("art") as Texture2D))
    _title_label = _label("", 30, GOLD)
    body.add_child(_title_label)
    _text_label = _label("", 30, TEXT)
    _text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _text_label.custom_minimum_size = Vector2(560, 180)
    _text_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    body.add_child(_text_label)
    _dots = HBoxContainer.new()
    _dots.name = "TutorialDots"
    _dots.alignment = BoxContainer.ALIGNMENT_CENTER
    _dots.add_theme_constant_override("separation", 8)
    body.add_child(_dots)
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 10)
    body.add_child(row)
    _back_button = _button("BACK", back)
    _back_button.name = "TutorialBack"
    row.add_child(_back_button)
    _next_button = _button("NEXT", next)
    _next_button.name = "TutorialNext"
    _next_button.size_flags_stretch_ratio = 2.0
    row.add_child(_next_button)
    _skip_button = _button("SKIP", skip)
    _skip_button.name = "TutorialSkip"
    _skip_button.custom_minimum_size.y = 64
    body.add_child(_skip_button)

func _default_style() -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = CARD
    s.set_corner_radius_all(18)
    s.set_border_width_all(2)
    s.border_color = GOLD
    return s

func _label(text: String, size_px: int, color: Color) -> Label:
    var l := Label.new()
    l.text = text
    l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    l.add_theme_font_size_override("font_size", TextSize.px(size_px))
    l.add_theme_color_override("font_color", color)
    l.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return l

func _picture(texture: Texture2D) -> Control:
    var frame := PanelContainer.new()
    frame.custom_minimum_size = Vector2(560, 150)
    var s := StyleBoxFlat.new()
    s.bg_color = ART_BG
    s.set_corner_radius_all(14)
    frame.add_theme_stylebox_override("panel", s)
    frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
    if texture != null:
        var rect := TextureRect.new()
        rect.name = "TutorialArt"
        rect.texture = texture
        rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        rect.custom_minimum_size = Vector2(560, 150)
        rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
        frame.add_child(rect)
    return frame

func _button(text: String, callback: Callable) -> Button:
    if _make_button.is_valid():
        var made: Variant = _make_button.call(text, callback)
        if made is Button:
            (made as Button).size_flags_horizontal = Control.SIZE_EXPAND_FILL
            return made
    var b := Button.new()
    b.text = text
    b.custom_minimum_size.y = 56
    b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    b.add_theme_font_size_override("font_size", TextSize.px(20))
    b.pressed.connect(callback)
    return b

func _show_page(index: int) -> void:
    page = Rules.clamp_page(index, page_total)
    var data: Dictionary = _pages[page]
    _title_label.text = str(data["title"])
    _text_label.text = str(data["text"])
    var look: Dictionary = Rules.labels(page, page_total)
    _next_button.text = str(look["next"])
    _back_button.visible = bool(look["show_back"])
    _skip_button.visible = bool(look["show_skip"])
    for child in _dots.get_children():
        _dots.remove_child(child)
        child.queue_free()
    for i in range(page_total):
        var dot := ColorRect.new()
        dot.custom_minimum_size = Vector2(16, 16)
        dot.color = GOLD if i == page else Color(MUTED, 0.35)
        dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
        _dots.add_child(dot)
    _dots.visible = page_total > 1
    if not reduce_motion and is_inside_tree():
        # The tween belongs to the label, so it ends with the card and can never outlive it.
        _text_label.modulate.a = 0.0
        var fade := _text_label.create_tween()
        fade.tween_property(_text_label, "modulate:a", 1.0, 0.18)
    else:
        _text_label.modulate.a = 1.0

func next() -> void:
    if closed:
        return
    if Rules.is_last(page, page_total):
        _close(true)
    else:
        _show_page(page + 1)

func back() -> void:
    if closed:
        return
    _show_page(page - 1)

func skip() -> void:
    _close(false)

func _close(completed: bool) -> void:
    if closed:
        return
    closed = true
    finished.emit(completed)

func _unhandled_key_input(event: InputEvent) -> void:
    var key := event as InputEventKey
    if closed or key == null or not key.pressed or key.echo:
        return
    if key.is_action("ui_cancel"):
        get_viewport().set_input_as_handled()
        skip()
