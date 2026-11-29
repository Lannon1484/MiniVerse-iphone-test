extends Control
## NLan Mobile Studios opening splash.
## The first frame matches the loading image (assets/branding/nlan_boot.png), so the emblem never jumps.
## If EMBLEM_RECT or BACKGROUND changes, change nlan_boot.png or boot_splash/bg_color in project.godot too.
signal intro_finished

@export var intro_duration: float = 4.4
@export var allow_skip: bool = true

const LOBBY_SCENE := "res://scenes/main.tscn"
const SAVE_PATH := "user://miniverse_save.json"
const EMBLEM := preload("res://assets/branding/nlan_emblem.png")
const BACKGROUND := Color("#160d36")
const OUTLINE := Color("#1d0a3f")
const CYAN := Color("#35d6ff")
const PINK := Color("#ff4fc3")
const STAR := Color("#fff1a8")
const STAGE := Vector2(720, 1280)
const EMBLEM_RECT := Rect2(140, 280, 440, 440)
const OUTRO_TIME := 0.5
const SPARKS := 14

# A bright band that crosses the emblem. It only lights the artwork, never the clear area around it.
const SHINE := "shader_type canvas_item;
uniform float sweep = -1.0;
void fragment() {
    float band = 1.0 - smoothstep(0.0, 0.13, abs(UV.x + UV.y * 0.4 - sweep));
    COLOR.rgb += band * 0.38 * vec3(1.0, 0.95, 0.78);
}"
# Pale gold at the top of the letters, deep gold at the bottom. The dark outline stays dark.
const GOLD_TEXT := "shader_type canvas_item;
uniform float top = 45.0;
uniform float bottom = 125.0;
varying float y;
void vertex() { y = VERTEX.y; }
void fragment() {
    float t = clamp((y - top) / (bottom - top), 0.0, 1.0);
    COLOR.rgb *= mix(vec3(1.0, 0.96, 0.62), vec3(0.98, 0.66, 0.12), t);
}"

var _finished := false
var _closing := false
var _reduce_motion := false
var _time := 0.0
var _burst := 0.0
var _stars: Array[Dictionary] = []
var _sequence: Tween
var _fade: ColorRect
var _sky: Control
var _stage: Control
var _glow: TextureRect
var _burst_layer: Control
var _emblem: TextureRect
var _wordmark: Label
var _subtitle: Label
var _gems: Control
var _skip: Button

func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_PASS
    _reduce_motion = _saved_reduce_motion()
    _build_scene()
    resized.connect(_fit_layout)
    _fit_layout()
    _animate()

func _process(delta: float) -> void:
    if _reduce_motion:
        return
    _time += delta
    _sky.queue_redraw()
    _burst_layer.queue_redraw()

# Only reads the setting. The main screen loads and repairs the save.
func _saved_reduce_motion() -> bool:
    if not FileAccess.file_exists(SAVE_PATH):
        return false
    var json := JSON.new()
    if json.parse(FileAccess.get_file_as_string(SAVE_PATH)) != OK or not json.data is Dictionary:
        return false
    var saved = json.data.get("reduce_motion", false)
    return saved is bool and saved

func _build_scene() -> void:
    var background := ColorRect.new()
    background.color = BACKGROUND
    _fill(self, background)

    _sky = Control.new()
    _sky.modulate.a = 0.0
    _fill(self, _sky)
    _sky.draw.connect(_draw_stars)
    var gradient := Gradient.new()
    gradient.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
    gradient.colors = PackedColorArray([Color("#1b1150"), Color("#4a2297"), Color("#b23fb0")])
    var gradient_texture := GradientTexture2D.new()
    gradient_texture.gradient = gradient
    gradient_texture.fill_from = Vector2(0, 0)
    gradient_texture.fill_to = Vector2(0, 1)
    var night := TextureRect.new()
    night.texture = gradient_texture
    night.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    night.show_behind_parent = true
    _fill(_sky, night)
    _make_stars()

    # Everything else is placed on a 720x1280 stage that is scaled to fit, the same way as the loading image.
    _stage = Control.new()
    _stage.size = STAGE
    _stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(_stage)

    var glow_colors := Gradient.new()
    glow_colors.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
    glow_colors.colors = PackedColorArray([Color(1.0, 0.84, 0.45, 0.75), Color(0.85, 0.45, 1.0, 0.4), Color(0.7, 0.3, 1.0, 0.0)])
    var glow_texture := GradientTexture2D.new()
    glow_texture.gradient = glow_colors
    glow_texture.fill = GradientTexture2D.FILL_RADIAL
    glow_texture.fill_from = Vector2(0.5, 0.5)
    glow_texture.fill_to = Vector2(1.0, 0.5)
    glow_texture.width = 256
    glow_texture.height = 256
    _glow = TextureRect.new()
    _glow.texture = glow_texture
    _glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    _place(_glow, EMBLEM_RECT.grow(130))
    _glow.modulate.a = 0.0

    _burst_layer = Control.new()
    _place(_burst_layer, EMBLEM_RECT)
    _burst_layer.draw.connect(_draw_burst)

    _emblem = TextureRect.new()
    _emblem.texture = EMBLEM
    _emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    _emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    _emblem.material = _shader(SHINE)
    _place(_emblem, EMBLEM_RECT)

    _wordmark = _label("NLan", 112, 1.1, 2, 22, Rect2(0, 748, 720, 160))
    _wordmark.material = _shader(GOLD_TEXT)
    _subtitle = _label("MOBILE STUDIOS", 34, 0.5, 8, 12, Rect2(0, 902, 720, 56))

    _gems = Control.new()
    _place(_gems, Rect2(180, 972, 360, 40))
    _gems.draw.connect(_draw_gems)
    _gems.modulate.a = 0.0

    _fade = ColorRect.new()
    _fade.color = BACKGROUND
    _fade.modulate.a = 0.0
    _fill(self, _fade)

    _skip = Button.new()
    _skip.text = "SKIP ›"
    _skip.focus_mode = Control.FOCUS_NONE
    _skip.visible = allow_skip
    _skip.modulate.a = 0.0
    _skip.anchor_left = 1.0
    _skip.anchor_right = 1.0
    _skip.offset_left = -136
    _skip.offset_right = -18
    _skip.offset_top = 18
    _skip.offset_bottom = 74
    _skip.add_theme_font_size_override("font_size", 18)
    for state in ["normal", "hover", "pressed"]:
        var style := StyleBoxFlat.new()
        style.bg_color = Color("#2b1a66") if state == "normal" else Color("#40278f")
        style.border_color = Color("#e9b93c")
        style.set_border_width_all(2)
        style.set_corner_radius_all(14)
        _skip.add_theme_stylebox_override(state, style)
    for state in ["font_color", "font_hover_color", "font_pressed_color"]:
        _skip.add_theme_color_override(state, Color("#ffe9a8"))
    _skip.pressed.connect(_begin_exit)
    add_child(_skip)

func _fill(parent: Control, child: Control) -> void:
    child.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(child)
    child.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _place(child: Control, rect: Rect2) -> void:
    child.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _stage.add_child(child)
    child.position = rect.position
    child.size = rect.size
    child.pivot_offset = rect.size * 0.5

func _shader(code: String) -> ShaderMaterial:
    var shader := Shader.new()
    shader.code = code
    var shader_material := ShaderMaterial.new()
    shader_material.shader = shader
    return shader_material

func _label(text: String, font_size: int, weight: float, spacing: int, outline: int, rect: Rect2) -> Label:
    var font := FontVariation.new()
    font.base_font = ThemeDB.fallback_font
    font.variation_embolden = weight
    font.spacing_glyph = spacing
    var label := Label.new()
    label.text = text
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    label.add_theme_font_override("font", font)
    label.add_theme_font_size_override("font_size", font_size)
    label.add_theme_color_override("font_color", Color.WHITE)
    label.add_theme_color_override("font_outline_color", OUTLINE)
    label.add_theme_constant_override("outline_size", outline)
    _place(label, rect)
    label.modulate.a = 0.0
    return label

func _make_stars() -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 595
    for i in range(54):
        _stars.append({
            "at": Vector2(rng.randf(), rng.randf()),
            "size": rng.randf_range(7.0, 17.0) if i % 3 == 0 else rng.randf_range(1.2, 2.8),
            "sparkle": i % 3 == 0,
            "phase": rng.randf() * TAU,
            "speed": rng.randf_range(1.4, 3.2),
        })

func _star_shape(at: Vector2, radius: float) -> PackedVector2Array:
    var points := PackedVector2Array()
    for i in range(8):
        points.append(at + Vector2.UP.rotated(TAU * i / 8.0) * (radius if i % 2 == 0 else radius * 0.3))
    return points

# A filled shape with smooth edges.
func _draw_shape(canvas: Control, points: PackedVector2Array, color: Color) -> void:
    canvas.draw_colored_polygon(points, color)
    var edge := points.duplicate()
    edge.append(points[0])
    canvas.draw_polyline(edge, color, 1.5, true)

func _draw_stars() -> void:
    for star in _stars:
        var shine: float = 0.75 if _reduce_motion else 0.6 + 0.4 * sin(_time * float(star["speed"]) + float(star["phase"]))
        var at: Vector2 = star["at"] * _sky.size
        if star["sparkle"]:
            _draw_shape(_sky, _star_shape(at, float(star["size"]) * (0.75 + 0.25 * shine)), Color(STAR, shine))
        else:
            _sky.draw_circle(at, float(star["size"]), Color(1, 1, 1, shine * 0.85), true, -1.0, true)

func _draw_burst() -> void:
    if _burst <= 0.0 or _burst >= 1.0:
        return
    var center: Vector2 = _burst_layer.size * 0.5
    for i in range(SPARKS):
        var direction := Vector2.RIGHT.rotated(TAU * i / SPARKS + 0.2)
        var at: Vector2 = center + direction * lerpf(190.0, 330.0 if i % 2 == 0 else 285.0, _burst)
        var radius: float = (20.0 if i % 2 == 0 else 13.0) * (1.0 - _burst * 0.6)
        var color: Color = [STAR, CYAN, PINK][i % 3]
        _draw_shape(_burst_layer, _star_shape(at, radius), Color(color, 1.0 - _burst))

# A gold line with the emblem's cyan and pink gems.
func _draw_gems() -> void:
    var middle: Vector2 = _gems.size * 0.5
    for side in [-1.0, 1.0]:
        var inner: Vector2 = middle + Vector2(side * 46.0, 0)
        var outer: Vector2 = middle + Vector2(side * 170.0, 0)
        # The line fades out at its outer end.
        var gold := Color("#f4c542")
        var clear := Color(gold, 0.0)
        var half := Vector2(0, 1.5)
        _gems.draw_polygon(PackedVector2Array([inner - half, outer - half, outer + half, inner + half]), PackedColorArray([gold, clear, clear, gold]))
        var gem: Vector2 = middle + Vector2(side * 20.0, 0)
        for layer in [[18.0, OUTLINE], [15.0, Color("#f4c542")], [10.0, CYAN if side < 0.0 else PINK]]:
            var r: float = layer[0]
            _draw_shape(_gems, PackedVector2Array([gem + Vector2(0, -r), gem + Vector2(r * 0.72, 0), gem + Vector2(0, r), gem + Vector2(-r * 0.72, 0)]), layer[1])
        _gems.draw_colored_polygon(PackedVector2Array([gem + Vector2(0, -10), gem, gem + Vector2(-7.2, 0)]), Color(1, 1, 1, 0.45))

func _fit_layout() -> void:
    if not is_instance_valid(_stage):
        return
    var fit: float = minf(size.x / STAGE.x, size.y / STAGE.y)
    _stage.scale = Vector2(fit, fit)
    _stage.position = (size - STAGE * fit) * 0.5

func _set_burst(value: float) -> void:
    _burst = value

func _set_shine(value: float) -> void:
    (_emblem.material as ShaderMaterial).set_shader_parameter("sweep", value)

# The emblem is already there -> sky and stars -> bounce and sparkles -> name -> gleam -> fade to the game.
func _animate() -> void:
    _sequence = create_tween().set_parallel(true)
    _sequence.tween_property(_sky, "modulate:a", 1.0, 0.8).set_trans(Tween.TRANS_SINE)
    _sequence.tween_property(_glow, "modulate:a", 1.0, 0.8).set_delay(0.2)
    _sequence.tween_property(_skip, "modulate:a", 1.0, 0.3).set_delay(0.2)
    _sequence.tween_property(_wordmark, "modulate:a", 1.0, 0.35).set_delay(0.8)
    _sequence.tween_property(_subtitle, "modulate:a", 1.0, 0.4).set_delay(1.2)
    _sequence.tween_property(_gems, "modulate:a", 1.0, 0.4).set_delay(1.45)
    if not _reduce_motion:
        _sequence.tween_property(_emblem, "scale", Vector2(1.09, 1.09), 0.22).set_delay(0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
        _sequence.tween_property(_emblem, "scale", Vector2.ONE, 0.5).set_delay(0.52).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
        _sequence.tween_method(_set_burst, 0.0, 1.0, 0.9).set_delay(0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
        _sequence.tween_property(_wordmark, "scale", Vector2.ONE, 0.5).from(Vector2(0.7, 0.7)).set_delay(0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
        _sequence.tween_property(_subtitle, "position:y", _subtitle.position.y, 0.45).from(_subtitle.position.y + 24.0).set_delay(1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
        _sequence.tween_property(_gems, "scale:x", 1.0, 0.5).from(0.3).set_delay(1.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
        _sequence.tween_method(_set_shine, -0.2, 1.6, 0.9).set_delay(1.9)
    _sequence.tween_callback(_begin_exit).set_delay(maxf(0.0, intro_duration - OUTRO_TIME))

func _unhandled_input(event: InputEvent) -> void:
    if not allow_skip or _closing:
        return
    if event is InputEventKey and event.pressed and not event.echo:
        _begin_exit()
    # Mobile players can use the visible SKIP button. Avoid swallowing
    # incidental screen taps during initial loading.

func _begin_exit() -> void:
    if _closing or _finished:
        return
    _closing = true
    _skip.disabled = true
    _skip.visible = false
    if is_instance_valid(_sequence) and _sequence.is_running():
        _sequence.kill()
    var outro := create_tween()
    outro.tween_property(_fade, "modulate:a", 1.0, OUTRO_TIME).set_trans(Tween.TRANS_SINE)
    outro.tween_callback(_finish)

func _finish() -> void:
    if _finished:
        return
    _finished = true
    intro_finished.emit()
    get_tree().change_scene_to_file(LOBBY_SCENE)
