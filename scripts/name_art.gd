extends "res://scripts/drawn_look.gd"
# Phase 67: draws the player's name on a nameplate, at any size, with no picture files. Names, prices and unlocks are in
# economy.gd. Every name style in Economy.NAME_STYLES needs a line in LOOKS, a function named after its id, and a line in
# _draw().
#
# A nameplate is 64 units tall and as long as the name needs, so "w" (its length) changes. The plate goes from 11 to 53.
# Decorations go at its ends or along its edges, and never over the name. If there isn't enough room, the name gets smaller.
# "living" nameplates move. Every premium one does. Lights always fade slowly and never flash.
const TALL := 64.0
const LETTERS := 30.0
const TOP := 11.0
const BOTTOM := 53.0
const MOST_INKS := 6
const INK := preload("res://scripts/name_ink.gdshader")
# How bold the letters can be. Each kind of letter uses memory at every size it's shown at, so there are only a few kinds.
const WEIGHTS := {"medium": 0.4, "bold": 0.7, "heavy": 1.1}
const SLANT := 0.16

# plate: its color, from top to bottom. rim: the line around it.
# inks: the colors of the letters, from top to bottom. With "across", they go from left to right instead and repeat.
# edge: the outline of the letters. start and end: how much room the decorations need.
# weight, slant: the shape of the letters. flow: how fast the colors move. wave: how far the letters rise and fall.
# shine: a bright line crosses the letters.
const LOOKS := {
    "classic": {"shape": "pill", "plate": ["#3d4d9c", "#222c69"], "rim": "#a3b5ff", "inks": ["#ffffff", "#dfe6ff"], "edge": "#141a45", "start": 28, "end": 28, "weight": "medium", "living": false},
    "sky": {"shape": "pill", "plate": ["#1f67b5", "#123f80"], "rim": "#bfe9ff", "inks": ["#ffffff", "#c9efff"], "edge": "#0a2a5c", "start": 58, "end": 46, "weight": "bold", "living": false},
    "rose": {"shape": "round", "plate": ["#a82a66", "#66143f"], "rim": "#ffc2da", "inks": ["#ffffff", "#ffd3e4"], "edge": "#480a2b", "start": 56, "end": 42, "weight": "bold", "living": false},

    "mint": {"shape": "pill", "plate": ["#17705a", "#0a4238"], "rim": "#a3f7c5", "inks": ["#f2fff8", "#a3f7c5"], "edge": "#063027", "start": 58, "end": 44, "weight": "bold", "living": false},
    "bubblegum": {"shape": "pill", "plate": ["#842a92", "#521b7c"], "rim": "#ff9de2", "inks": ["#fff3fc", "#ffbde9"], "edge": "#3d0f5c", "start": 60, "end": 46, "weight": "heavy", "living": false},
    "woodland": {"shape": "board", "plate": ["#80502b", "#4f2d16"], "rim": "#d9a05c", "inks": ["#fff6da", "#ffd98a"], "edge": "#2b160a", "start": 58, "end": 48, "weight": "bold", "living": false},
    "comic": {"shape": "slant", "plate": ["#b31836", "#800d31"], "rim": "#ffe14d", "inks": ["#fffbd0", "#ffe03b"], "edge": "#1c0714", "start": 64, "end": 46, "weight": "heavy", "slant": true, "living": false},
    "pixel": {"shape": "pixel", "plate": ["#1a4038", "#0d2226"], "rim": "#6fe36a", "inks": ["#e9ffb0", "#7cf07a"], "edge": "#04120f", "start": 58, "end": 46, "weight": "heavy", "living": false},
    "frozen": {"shape": "round", "plate": ["#23699f", "#123a70"], "rim": "#c4f3ff", "inks": ["#ffffff", "#b0eeff"], "edge": "#08254d", "start": 58, "end": 46, "weight": "bold", "living": false},

    "royal": {"shape": "tag", "plate": ["#5f2fae", "#34156c"], "rim": "#ffd35c", "inks": ["#fbf3ff", "#d5b5ff"], "edge": "#1f0a49", "start": 64, "end": 46, "weight": "bold", "living": false},
    "legend": {"shape": "slant", "plate": ["#8f3d18", "#531c10"], "rim": "#ffb35c", "inks": ["#fff3dc", "#ffca92"], "edge": "#2e0c06", "start": 66, "end": 48, "weight": "heavy", "slant": true, "living": false},
    "explorer": {"shape": "board", "plate": ["#f8e6b8", "#e2c182"], "rim": "#a8763a", "inks": ["#6b3413", "#3f1c0a"], "edge": "#fff6d8", "start": 66, "end": 42, "weight": "bold", "living": false},
    "medal": {"shape": "round", "plate": ["#22579c", "#122f66"], "rim": "#ffd75e", "inks": ["#ffffff", "#ffe9a3"], "edge": "#0a1f49", "start": 60, "end": 50, "weight": "bold", "living": false},
    "victory": {"shape": "board", "plate": ["#b5213f", "#780f30"], "rim": "#ffd75e", "inks": ["#fffbe6", "#ffdf6b"], "edge": "#45061b", "start": 70, "end": 56, "weight": "heavy", "living": false},
    # The hardest name style to earn (level 50) is the only earned one that moves.
    "celestial": {"shape": "pill", "plate": ["#23318a", "#2c1260"], "rim": "#ffe9a3", "inks": ["#ffffff", "#a9e2ff", "#d6c2ff", "#ffeeb0"], "across": true, "edge": "#100a3d", "start": 64, "end": 52, "weight": "heavy", "flow": 0.10, "living": true},

    "gold": {"shape": "tag", "plate": ["#5c3a0c", "#2c1804"], "rim": "#ffd84a", "inks": ["#fffbe0", "#ffe066", "#f5b02e"], "edge": "#1a0d02", "start": 64, "end": 48, "weight": "heavy", "shine": true, "living": true},
    "dragon": {"shape": "round", "plate": ["#4d2796", "#23104e"], "rim": "#ffc04a", "inks": ["#fff8d6", "#ffcb57"], "edge": "#14062f", "start": 88, "end": 64, "weight": "heavy", "shine": true, "living": true},
    "inferno": {"shape": "round", "plate": ["#611710", "#240606"], "rim": "#ff8a3c", "inks": ["#fffcc4", "#ffc53d", "#ff8c4a"], "edge": "#1f0303", "start": 62, "end": 48, "weight": "heavy", "slant": true, "wave": 0.7, "living": true},
    "rainbow": {"shape": "pill", "plate": ["#27255f", "#120f38"], "rim": "#ffffff", "inks": ["#ff9d9d", "#ffce85", "#fff59a", "#a0f5b0", "#9bdcff", "#dcb3ff"], "across": true, "edge": "#0a0826", "start": 72, "end": 58, "weight": "heavy", "flow": 0.16, "wave": 2.0, "living": true},
    "neon": {"shape": "round", "plate": ["#1d0f42", "#0b0524"], "rim": "#37e8ff", "inks": ["#fff0fc", "#ff9ae8"], "edge": "#8a1c78", "start": 60, "end": 54, "weight": "medium", "slant": true, "living": true},
    "garden": {"shape": "round", "plate": ["#17594a", "#0a2f38"], "rim": "#8fdb8a", "inks": ["#fbffe0", "#b8f59a"], "edge": "#052225", "start": 64, "end": 56, "weight": "bold", "living": true},
}

# The letters, or the outline behind them.
class Letters extends Control:
    var plate
    var outline := false

    func _draw() -> void:
        if plate.text == "":
            return
        if outline:
            draw_string_outline(plate.font, plate.text_at, plate.text, HORIZONTAL_ALIGNMENT_LEFT, -1, plate.text_size, maxi(roundi(plate.text_size * 0.30), 3))
        else:
            draw_string(plate.font, plate.text_at, plate.text, HORIZONTAL_ALIGNMENT_LEFT, -1, plate.text_size)


var look: Dictionary = LOOKS["classic"]
var text := ""
var centered := false
var font: Font
# In pixels. These are set by _arrange().
var text_at := Vector2.ZERO
var text_size := 22
var text_wide := 0.0
var left := 0.0
# How many pixels a unit is, and how many units long the nameplate is.
var unit := 1.0
var w := 200.0
var layers: Array = []


# can_move is false when Reduce Motion is on. Only "living" nameplates ever move.
static func make(style_id: String, player_name: String, tall: float, can_move: bool = false, in_middle: bool = false) -> Control:
    var plate = new()
    plate.id = style_id if LOOKS.has(style_id) else "classic"
    plate.look = LOOKS[plate.id]
    plate.text = player_name
    plate.centered = in_middle
    plate.moving = can_move and bool(plate.look["living"])
    plate.custom_minimum_size = Vector2(tall * 3.0, tall)
    plate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
    plate._make_letters()
    return plate


func _make_letters() -> void:
    var made := FontVariation.new()
    made.base_font = ThemeDB.fallback_font
    made.variation_embolden = WEIGHTS[look["weight"]]
    if look.has("slant"):
        made.variation_transform = Transform2D(Vector2(1.0, SLANT), Vector2(0.0, 1.0), Vector2.ZERO)
    font = made
    for outline in [true, false]:
        var layer := Letters.new()
        layer.plate = self
        layer.outline = outline
        layer.set_anchors_preset(Control.PRESET_FULL_RECT)
        layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
        var paint := ShaderMaterial.new()
        paint.shader = INK
        var colors: Array = [look["edge"]] if outline else look["inks"]
        var list := PackedVector4Array()
        for k in range(MOST_INKS):
            var color := Color(str(colors[mini(k, colors.size() - 1)]))
            list.append(Vector4(color.r, color.g, color.b, 1.0))
        paint.set_shader_parameter("inks", list)
        paint.set_shader_parameter("ink_count", colors.size())
        paint.set_shader_parameter("across", not outline and bool(look.get("across", false)))
        layer.material = paint
        layers.append(layer)
        add_child(layer)


func _ready() -> void:
    super()
    resized.connect(_arrange)
    _arrange()


# Makes the nameplate as long as the name needs. If that's too long, the name gets smaller.
func _arrange() -> void:
    unit = size.y / TALL
    if unit <= 0.0:
        return
    var ends: float = (float(look["start"]) + float(look["end"])) * unit
    var room: float = size.x - ends
    text_size = maxi(roundi(LETTERS * unit), 8)
    text_wide = _measure()
    if text_wide > room:
        # Find the size by working it out, not by trying every size. Each one that's tried uses memory.
        text_size = maxi(floori(text_size * room / text_wide * 0.98), 8)
        text_wide = minf(_measure(), maxf(room, 0.0))
    w = (text_wide + ends) / unit
    left = maxf((size.x - w * unit) * 0.5, 0.0) if centered else 0.0
    var middle: float = (TOP + BOTTOM) * 0.5 * unit
    text_at = Vector2(left + float(look["start"]) * unit, middle + (font.get_ascent(text_size) - font.get_descent(text_size)) * 0.5)
    for layer in layers:
        layer.material.set_shader_parameter("high", text_at.y - text_size * 0.72)
        layer.material.set_shader_parameter("low", text_at.y)
        layer.material.set_shader_parameter("stretch", 260.0 * unit)
        layer.queue_redraw()
    _paint()
    queue_redraw()


func _measure() -> float:
    return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size).x


func _refresh() -> void:
    super()
    _paint()


# Moves the colors. Only the shader changes, so the letters aren't drawn again.
func _paint() -> void:
    _set_time()
    for layer in layers:
        var paint: ShaderMaterial = layer.material
        paint.set_shader_parameter("flow_by", fposmod(time * float(look.get("flow", 0.0)), 1.0))
        paint.set_shader_parameter("wave", float(look.get("wave", 0.0)) * unit)
        paint.set_shader_parameter("wave_by", fposmod(time * 2.4, TAU))
    if bool(look.get("shine", false)):
        # It crosses in about a second, then rests.
        var part := fposmod(time / 4.0, 1.0) * 3.5
        layers[1].material.set_shader_parameter("shine_at", text_at.x - 30.0 * unit + part * (text_wide + 60.0 * unit) if moving else -1000.0)


func _draw() -> void:
    if size.y < 8.0:
        return
    _set_time()
    draw_set_transform(Vector2(left, 0), 0.0, Vector2.ONE * unit)
    match id:
        "classic": _classic()
        "sky": _sky()
        "rose": _rose_plate()
        "mint": _mint()
        "bubblegum": _bubblegum()
        "woodland": _woodland()
        "comic": _comic()
        "pixel": _pixel()
        "frozen": _frozen()
        "royal": _royal()
        "legend": _legend()
        "explorer": _explorer()
        "medal": _medal()
        "victory": _victory()
        "celestial": _celestial()
        "gold": _gold()
        "dragon": _dragon()
        "inferno": _inferno()
        "rainbow": _rainbow()
        "neon": _neon()
        "garden": _garden()
    draw_set_transform(Vector2.ZERO)


# ---- plates ----
# The edge of the plate. "by" makes it smaller.
func _outline(shape: String, by: float = 0.0) -> PackedVector2Array:
    var a := 8.0 + by
    var b := w - 8.0 - by
    var high := TOP + by
    var low := BOTTOM - by
    match shape:
        "tag":
            return PackedVector2Array([Vector2(a + 10, high), Vector2(b - 10, high), Vector2(b, 32), Vector2(b - 10, low), Vector2(a + 10, low), Vector2(a, 32)])
        "slant":
            return PackedVector2Array([Vector2(a + 10, high), Vector2(b, high), Vector2(b - 10, low), Vector2(a, low)])
        "pixel":
            return PackedVector2Array([Vector2(a + 8, high), Vector2(b - 8, high), Vector2(b - 8, high + 4), Vector2(b - 4, high + 4), Vector2(b - 4, high + 8), Vector2(b, high + 8),
                Vector2(b, low - 8), Vector2(b - 4, low - 8), Vector2(b - 4, low - 4), Vector2(b - 8, low - 4), Vector2(b - 8, low), Vector2(a + 8, low), Vector2(a + 8, low - 4),
                Vector2(a + 4, low - 4), Vector2(a + 4, low - 8), Vector2(a, low - 8), Vector2(a, high + 8), Vector2(a + 4, high + 8), Vector2(a + 4, high + 4), Vector2(a + 8, high + 4)])
    var r: float = {"pill": 20.0, "round": 12.0}.get(shape, 4.0) - by * 0.6
    r = clampf(r, 1.0, (low - high) * 0.5 - 0.5)
    var points := PackedVector2Array()
    for corner in [[b - r, high + r, -PI / 2.0], [b - r, low - r, 0.0], [a + r, low - r, PI / 2.0], [a + r, high + r, PI]]:
        for k in range(7):
            points.append(Vector2(corner[0], corner[1]) + Vector2.from_angle(corner[2] + PI / 2.0 * k / 6.0) * r)
    return points


func _plate() -> void:
    var shape: String = look["shape"]
    var top := Color(str(look["plate"][0]))
    var bottom := Color(str(look["plate"][1]))
    var points := _outline(shape)
    var colors := PackedColorArray()
    for point in points:
        colors.append(top.lerp(bottom, (point.y - TOP) / (BOTTOM - TOP)))
    draw_polygon(points, colors)
    _line(points, bottom.darkened(0.6), 3.4)
    _line(points, Color(str(look["rim"])), 1.9)


func _line(points: PackedVector2Array, color: Color, wide: float) -> void:
    var closed := points.duplicate()
    closed.append(points[0])
    draw_polyline(closed, color, wide, true)


# A thin second line inside the plate.
func _inner(color: Color, by: float = 4.0) -> void:
    _line(_outline(str(look["shape"]), by), color, 1.0)


# A round emblem at the start of the plate.
func _emblem(color: Color, rim: Color, r: float = 22.0) -> Vector2:
    var at := Vector2(28, 32)
    draw_circle(at, r + 1.6, color.darkened(0.6), true, -1.0, true)
    draw_circle(at, r, rim, true, -1.0, true)
    draw_circle(at, r - 2.6, color.darkened(0.25), true, -1.0, true)
    draw_circle(at + Vector2(0, -1.4), r - 4.4, color, true, -1.0, true)
    return at


func _crown(at: Vector2, grow: float, color: Color) -> void:
    _hard(_at(at.x, at.y, grow), [[-12, 8], [-14, -6], [-7, 0], [0, -10], [7, 0], [14, -6], [12, 8]], color)
    for tip in [[-14, -7], [0, -11], [14, -7]]:
        _ball(at + Vector2(tip[0], tip[1]) * grow, 2.2 * grow, Color("#fff8d8"))


# ---- free ----
func _classic() -> void:
    _plate()


func _sky() -> void:
    _plate()
    var at := _emblem(Color("#5cc2f5"), Color("#e6f8ff"))
    _mark("sun", at + Vector2(4, -5), 12.0, Color("#ffd84a"))
    _puff(Vector2(at.x - 3, at.y + 8), 0.8, Color("#ffffff"))
    _puff(Vector2(w - 24, 47), 1.0, Color("#eaf8ff"))


func _puff(at: Vector2, grow: float, color: Color) -> void:
    _soft(_at(at.x, at.y, grow), [[-15, 5], [-16, 0], [-10, -4], [-5, -9], [3, -9], [8, -4], [15, -2], [17, 3], [13, 6]], color)


func _rose_plate() -> void:
    _plate()
    _mark("heart", Vector2(28, 32), 19.0, Color("#ff6f9f"))
    _soft(_at(21, 25, 1.0, -0.6), [[-4, 0], [0, -2], [4, 0], [0, 2]], Color("#ffd3e2"), 0.0)
    _mark("heart", Vector2(w - 25, 26), 7.5, Color("#ff9dbf"), 0.2)
    _mark("heart", Vector2(w - 17, 41), 5.0, Color("#ffd3e2"), -0.2)


# ---- for coins ----
func _mint() -> void:
    _plate()
    _inner(Color("#a3f7c5", 0.35))
    _emblem(Color("#0f5c4a"), Color("#c9ffe0"))
    draw_line(Vector2(28, 46), Vector2(28, 28), Color("#c9ffe0"), 2.0, true)
    for leaf in [[19.5, 35, 9.5, -2.55], [36.5, 35, 9.5, -0.60], [28, 22, 10.5, -1.57]]:
        _mark("leaf", Vector2(leaf[0], leaf[1]), leaf[2], Color("#7df0b0"), leaf[3])
    _mark("leaf", Vector2(w - 27, 25), 9.0, Color("#6fe8a4"), -0.6)
    _mark("leaf", Vector2(w - 19, 41), 7.0, Color("#b4ffd2"), 0.7)


func _bubblegum() -> void:
    _plate()
    draw_line(Vector2(22, 11), Vector2(w - 22, 11), Color("#ff9de2"), 4.0, true)
    # Gum drips down from the top edge.
    for k in range(int((w - 60) / 17.0)):
        var x := 40.0 + k * 17.0
        _soft(_at(x, 10), [[-5, 0], [5, 0], [3.4, 3 + k * 5 % 4], [0, 6 + k * 5 % 4], [-3.4, 3 + k * 5 % 4]], Color("#ff9de2"), 0.0)
    for bubble in [[26, 33, 20.0, "#ff7fd0"], [46, 49, 7.0, "#ffc4ec"], [w - 23, 25, 11.0, "#8fe3ff"], [w - 15, 46, 8.0, "#ffe27a"], [w - 34, 50, 5.0, "#ff9de2"]]:
        _ball(Vector2(bubble[0], bubble[1]), bubble[2], Color(str(bubble[3])))


func _woodland() -> void:
    _plate()
    for y in [25.0, 39.0]:
        draw_line(Vector2(10, y), Vector2(w - 10, y), Color("#371d0d"), 1.1, true)
    for k in range(int(w / 46.0)):
        draw_line(Vector2(30 + k * 46, 18 + k * 7 % 3), Vector2(52 + k * 46, 18 + k * 7 % 3), Color("#a8713f", 0.55), 1.0, true)
        draw_line(Vector2(18 + k * 46, 46), Vector2(34 + k * 46, 46), Color("#a8713f", 0.45), 1.0, true)
    # Mushrooms, moss and leaves.
    for shroom in [[33, 50, 0.72, "#ffb04a"], [22, 52, 1.15, "#ee4b4b"]]:
        var place := _at(shroom[0], shroom[1], shroom[2])
        _soft(place, [[-4.5, 0], [-3.5, -13], [3.5, -13], [4.5, 0]], Color("#fff0d2"))
        _soft(place, [[-15, -12], [-12, -23], [0, -31], [12, -23], [15, -12], [0, -9]], Color(str(shroom[3])))
        for dot in [[-6, -18], [4, -23], [8, -15]]:
            draw_circle(place * Vector2(dot[0], dot[1]), 2.1 * shroom[2], Color("#fff6e6"), true, -1.0, true)
    _soft(_at(27, 53), [[-19, 4], [-15, -1], [-7, -3], [0, 0], [8, -3], [16, -1], [20, 4]], Color("#6fc257"))
    for leaf in [[w - 32, 14, 9.0, 0.3, "#8fdb5e"], [w - 18, 17, 11.0, 0.9, "#5fc257"], [w - 14, 33, 9.0, 1.7, "#ffb04a"], [w - 24, 50, 8.0, 2.9, "#8fdb5e"]]:
        _mark("leaf", Vector2(leaf[0], leaf[1]), leaf[2], Color(str(leaf[4])), leaf[3])


func _comic() -> void:
    _plate()
    for k in range(int((w - 90) / 8.0)):
        for row in range(3):
            draw_circle(Vector2(70.0 + k * 8.0 - row * 2.0, 50.0 - row * 5.0), 1.5 - row * 0.4, Color("#ff6b6b", 0.55), true, -1.0, true)
    _burst(Vector2(29, 32), 31.0, 20.0, 11, Color("#ffe14d"))
    _burst(Vector2(29, 32), 21.0, 13.0, 11, Color("#ff8a2b"))
    _mark("bolt", Vector2(29, 32), 14.0, Color("#ffffff"), 0.1)
    _burst(Vector2(w - 21, 28), 15.0, 8.0, 8, Color("#4fd8ff"))
    _mark("star", Vector2(w - 21, 28), 5.0, Color("#ffffff"))


func _burst(at: Vector2, outer: float, inner: float, count: int, color: Color) -> void:
    var points := PackedVector2Array()
    for k in range(count * 2):
        points.append(at + Vector2.from_angle(PI * k / count + 0.2) * (outer * (0.88 + 0.12 * (k * 5 % 3) * 0.5) if k % 2 == 0 else inner))
    _shape(points, color, 1.8)


func _pixel() -> void:
    _plate()
    for k in range(int((w - 60) / 8.0)):
        draw_rect(Rect2(44 + k * 8, 46, 4, 4), Color("#6fe36a", 0.30))
        draw_rect(Rect2(48 + k * 8, 42, 4, 4), Color("#6fe36a", 0.14))
    _squares(Vector2(12, 17), 4.2, ["01100110", "12211221", "12222221", "12222221", "01222210", "00122100", "00011000"], [Color("#3f0a24"), Color("#ff4f7d")])
    draw_rect(Rect2(20.4, 25.4, 4.2, 4.2), Color("#ffd3e0"))
    _squares(Vector2(w - 38, 20), 3.4, ["00111100", "01222210", "12233221", "12233221", "12233221", "12233221", "01222210", "00111100"], [Color("#5c3205"), Color("#ffd24a"), Color("#fff3a8")])


# A picture made of squares. 0 is empty, and the other numbers are colors.
func _squares(corner: Vector2, side: float, rows: Array, colors: Array) -> void:
    for y in range(rows.size()):
        for x in range(str(rows[y]).length()):
            var number := int(str(rows[y])[x])
            if number > 0:
                draw_rect(Rect2(corner + Vector2(x, y) * side, Vector2(side, side) * 1.04), colors[number - 1])


func _frozen() -> void:
    for k in range(int((w - 40) / 11.0)):
        var x := 24.0 + k * 11.0
        var long := 4.0 + (k * 7 % 5) * 1.5
        _hard(_at(x, 52), [[-3.4, 0], [3.4, 0], [0, long]], Color("#bdeeff"), 0.8)
    _plate()
    for x in range(60, int(w) - 50, 46):
        draw_line(Vector2(x, 48), Vector2(x + 14, 16), Color(1, 1, 1, 0.10), 6.0)
    # Snow along the top edge.
    var snow := [[8, 17], [10, 9], [20, 6]]
    var steps: int = maxi(int((w - 40) / 22.0), 2)
    for k in range(1, steps):
        snow.append([20.0 + (w - 40.0) * k / steps, 8.0 if k % 2 else 6.0])
    snow.append_array([[w - 20, 6], [w - 10, 9], [w - 8, 17], [w - 14, 18]])
    for k in range(steps - 1, 0, -1):
        snow.append([20.0 + (w - 40.0) * k / steps, 13.0 if k % 2 else 15.5])
    snow.append([14, 18])
    _soft(_at(0, 0), snow, Color("#ffffff"), 0.9)
    _emblem(Color("#3f9be0"), Color("#eafaff"))
    _mark("snow", Vector2(28, 31), 13.0, Color("#ffffff"), 0.26)
    _hard(_at(w - 25, 37, 1.0, -0.25), [[-5, 14], [-5.5, -8], [0, -17], [5.5, -8], [5, 14]], Color("#8fdcff"))
    _hard(_at(w - 15, 40, 0.8, 0.35), [[-5, 12], [-5.5, -8], [0, -17], [5.5, -8], [5, 12]], Color("#d3f5ff"))


# ---- earned ----
func _royal() -> void:
    _plate()
    _inner(Color("#ffd35c", 0.45))
    var at := _emblem(Color("#8a4fe0"), Color("#ffd35c"), 23.0)
    _crown(at + Vector2(0, 2), 1.0, Color("#ffd84a"))
    _jewel(at + Vector2(0, 4), 3.6, Color("#ff5f8f"))
    _jewel(Vector2(w - 25, 32), 8.5, Color("#ff5f8f"))
    _jewel(Vector2(w - 39, 32), 4.0, Color("#ffe08a"))


func _legend() -> void:
    _plate()
    _inner(Color("#ffb35c", 0.45))
    # A shield with wings.
    for feather in [[-13, 15, 30, "#ffd9a0"], [-3, 17, 26, "#ffbf73"], [7, 18, 20, "#f09a4a"]]:
        _soft(_at(34, 31 + feather[0] * 0.3), [[0, feather[0] * 0.5], [feather[2] * 0.6, feather[0] - 3], [feather[2] + 2, feather[0] - 5], [feather[2] * 0.7, feather[0] + 4], [0, feather[0] * 0.5 + 6]], Color(str(feather[3])), 0.8)
    _soft(_at(26, 33), [[0, -25], [17, -20], [19, -2], [12, 14], [0, 24], [-12, 14], [-19, -2], [-17, -20]], Color("#ffc04a"), 1.4)
    _soft(_at(26, 33, 0.76), [[0, -25], [17, -20], [19, -2], [12, 14], [0, 24], [-12, 14], [-19, -2], [-17, -20]], Color("#b5341f"))
    _jewel(Vector2(26, 32), 11.0, Color("#5fd8ff"))
    _jewel(Vector2(w - 30, 32), 8.0, Color("#5fd8ff"))
    _jewel(Vector2(w - 43, 32), 3.6, Color("#ffd9a0"))


func _explorer() -> void:
    _plate()
    # Old map marks, and a dotted trail to the treasure.
    for k in range(int((w - 110) / 10.0)):
        draw_circle(Vector2(72 + k * 10, 48 + sin(k * 0.8) * 1.6), 1.2, Color("#b5432f", 0.75), true, -1.0, true)
    for side in [-1.0, 1.0]:
        draw_line(Vector2(w - 26, 47) + Vector2(-4, -4 * side), Vector2(w - 26, 47) + Vector2(4, 4 * side), Color("#c42f2f"), 2.4, true)
    # Rolled ends.
    for x in [9.0, w - 9.0]:
        _soft(_at(x, 32), [[-6, -25], [0, -28], [6, -25], [6, 25], [0, 28], [-6, 25]], Color("#d9ae68"))
        draw_line(Vector2(x - 1.5, 10), Vector2(x - 1.5, 54), Color("#fff0c4", 0.8), 1.8, true)
    var at := Vector2(37, 32)
    _ball(at, 20.0, Color("#b8733c"))
    draw_circle(at, 15.6, Color("#4a2611"), true, -1.0, true)
    draw_circle(at, 14.2, Color("#eaf6ff"), true, -1.0, true)
    for k in range(8):
        var way := Vector2.from_angle(TAU * k / 8.0)
        draw_line(at + way * (10.0 if k % 2 == 0 else 11.8), at + way * 13.2, Color("#4a2611"), 1.1, true)
    _hard(_at(at.x, at.y, 1.0, 0.7), [[0, -11.5], [3.2, 0], [-3.2, 0]], Color("#e5484d"), 0.7)
    _hard(_at(at.x, at.y, 1.0, 0.7), [[0, 11.5], [3.2, 0], [-3.2, 0]], Color("#3f6fb0"), 0.7)


func _medal() -> void:
    _plate()
    _inner(Color("#ffd75e", 0.40))
    _hard(_at(28, 4), [[-15, 0], [-2, 0], [7, 26], [-3, 30]], Color("#e5486b"))
    _hard(_at(28, 4), [[15, 0], [2, 0], [-7, 26], [3, 30]], Color("#4fa8ff"))
    _burst(Vector2(28, 39), 21.0, 17.5, 14, Color("#ffc93a"))
    _ball(Vector2(28, 39), 14.0, Color("#ffe27a"))
    _mark("star", Vector2(28, 39), 9.0, Color("#e8892e"))
    for star in [[w - 37, 37, 5.0], [w - 25, 27, 8.0], [w - 15, 43, 4.5]]:
        _mark("star", Vector2(star[0], star[1]), star[2], Color("#ffe27a"), 0.2)


func _victory() -> void:
    # Ribbon tails behind the plate.
    for side in [[0.0, 1.0], [w, -1.0]]:
        _hard(Transform2D(0.0, Vector2(side[1], 1), 0.0, Vector2(side[0], 0)), [[1, 20], [26, 20], [26, 61], [1, 61], [10, 40.5]], Color("#8a1234"))
    _plate()
    for y in [16.5, 47.5]:
        draw_line(Vector2(12, y), Vector2(w - 12, y), Color("#ffd75e", 0.8), 1.2, true)
    for side in [-1.0, 1.0]:
        for k in range(5):
            var turn: float = PI / 2.0 - side * (0.50 + k * 0.48)
            _mark("leaf", Vector2(36, 33) + Vector2.from_angle(turn) * 22.0, 6.2, Color("#ffd75e") if k % 2 else Color("#f0b53a"), turn - side * (PI / 2.0 + 0.35))
    # A trophy.
    for side in [-1.0, 1.0]:
        draw_arc(Vector2(36 + side * 10, 25), 5.2, 0.0, TAU, 18, Color("#7a4208"), 3.8, true)
        draw_arc(Vector2(36 + side * 10, 25), 5.2, 0.0, TAU, 18, Color("#ffc93a"), 2.2, true)
    _hard(_at(36, 33), [[-8, 14], [-8, 10], [-2.4, 8], [-2.4, 2], [2.4, 2], [2.4, 8], [8, 10], [8, 14]], Color("#f0a52e"))
    _soft(_at(36, 26), [[-11, -12], [0, -13], [11, -12], [9, 2], [3, 9], [-3, 9], [-9, 2]], Color("#ffd84a"))
    _mark("star", Vector2(36, 24), 5.6, Color("#fffbe0"))
    _mark("star", Vector2(w - 36, 32), 9.5, Color("#ffd75e"))


func _celestial() -> void:
    _plate()
    _inner(Color("#ffe9a3", 0.30))
    for k in range(int(w / 13.0)):
        var at := Vector2(18.0 + fposmod(k * 61.7, w - 36.0), 16.0 + fposmod(k * 17.3, 32.0))
        Marks.draw_mark(self, "sparkle", at, 1.6 + 2.2 * _pulse(3.2 + k % 3, k * 0.37), Color(1, 1, 1, 0.30 + 0.45 * _pulse(3.2 + k % 3, k * 0.37)))
    ThemeScene.glow(self, Vector2(30, 32), 34.0, Color("#ffeeb0", 0.45 + 0.2 * _pulse(4.0)))
    _mark("moon", Vector2(30, 32), 21.0, Color("#ffe58a"), -0.5)
    _mark("star", Vector2(37, 28), 7.0 + _pulse(3.0) * 0.8, Color("#ffffff"), sin(time * 0.8) * 0.2)
    # A shooting star crosses the bottom of the plate.
    var travel := fposmod(time / 5.0, 1.0) * 1.8
    if travel < 1.0:
        var head := Vector2(64.0 + travel * (w - 118.0), 49.0)
        var tail := head - Vector2(minf(30.0, head.x - 62.0), 0)
        draw_polygon(PackedVector2Array([head + Vector2(0, -1.5), head + Vector2(0, 1.5), tail]), PackedColorArray([Color("#ffffff", 0.9 * sin(travel * PI)), Color("#ffffff", 0.9 * sin(travel * PI)), Color("#9fdcff", 0.0)]))
    var planet := Vector2(w - 27, 31 + sin(time * 1.1) * 1.2)
    _ball(planet, 11.5, Color("#b48cff"))
    var ring := PackedVector2Array()
    for k in range(15):
        ring.append(planet + Vector2(cos(PI * k / 14.0) * 19.0, sin(PI * k / 14.0) * 5.4).rotated(-0.3))
    draw_polyline(ring, Color("#3c1c78"), 3.8, true)
    draw_polyline(ring, Color("#ffe9a3"), 2.2, true)


# ---- premium ----
func _gold() -> void:
    _plate()
    _inner(Color("#ffd84a", 0.65))
    for k in range(int((w - 120) / 14.0)):
        for y in [TOP, BOTTOM]:
            _ball(Vector2(70 + k * 14, y), 2.4, Color("#ffe98a"))
    # Rays turn slowly behind the star.
    for k in range(10):
        var way := Vector2.from_angle(TAU * k / 10.0 + time * 0.25)
        draw_polygon(PackedVector2Array([Vector2(29, 32), Vector2(29, 32) + way.rotated(-0.11) * 30.0, Vector2(29, 32) + way.rotated(0.11) * 30.0]), PackedColorArray([Color("#fff0a0", 0.9), Color("#ffd84a", 0.0), Color("#ffd84a", 0.0)]))
    _emblem(Color("#a86a12"), Color("#ffe27a"), 22.0)
    _mark("star", Vector2(29, 32), 17.0 + _pulse(3.0), Color("#ffd84a"))
    _mark("star", Vector2(29, 32), 7.0, Color("#fffbe0"))
    _jewel(Vector2(w - 26, 32), 9.5, Color("#ff4f6d"))
    _jewel(Vector2(w - 41, 32), 4.4, Color("#ffe98a"))
    for k in range(4):
        var glint := _pulse(3.4, k * 0.25)
        Marks.draw_mark(self, "sparkle", Vector2(20.0 + (w - 40.0) * [0.02, 0.42, 0.74, 0.99][k], [12, 10, 54, 15][k]), 7.0 * glint, Color("#ffffff", glint))


func _dragon() -> void:
    _plate()
    _inner(Color("#ffc04a", 0.35))
    for k in range(int((w - 130) / 12.0)):
        for row in range(2):
            draw_arc(Vector2(92 + k * 12 + row * 6, 15 + row * 5), 5.0, 0.1, PI - 0.1, 8, Color("#a97bff", 0.40), 1.1, true)
    # The tail curls around the end of the plate.
    var sway := sin(time * 1.5) * 1.6
    var tail := PackedVector2Array()
    for k in range(25):
        tail.append(Vector2(w - 66.0, 57).bezier_interpolate(Vector2(w - 30.0, 60), Vector2(w + 8.0, 52), Vector2(w - 20.0, 25.0 + sway), k / 24.0))
    for layer in [[11.0, "#25114d"], [8.4, "#a66cff"], [2.6, "#ffd27a"]]:
        for k in range(24):
            # Both ends are thin.
            var thick: float = layer[0] * minf(0.25 + k * 0.16, 1.0) * (1.0 - k * 0.022)
            draw_line(tail[k], tail[k + 1], Color(str(layer[1])), thick, true)
            draw_circle(tail[k + 1], thick * 0.5, Color(str(layer[1])), true, -1.0, true)
    _hard(_at(w - 20.0, 24.0 + sway, 1.0, -0.5 + sway * 0.04), [[-2, 3], [-10, -3], [0, -17], [10, -3], [2, 3]], Color("#ffc04a"))
    # Wings, then the head.
    var flap := sin(time * 2.2) * 0.14
    var wing := _at(66, 29, 1.0, flap)
    _hard(wing, [[-8, 4], [-3, -14], [8, -28], [10, -17], [20, -21], [18, -10], [24, -7], [12, 4]], Color("#7d46e6"))
    for bone in [[8, -28], [20, -21], [24, -7]]:
        draw_line(wing * Vector2(-4, 2), wing * Vector2(bone[0], bone[1]), Color("#3c1c78"), 1.6, true)
    _soft(_at(60, 36), [[-14, -10], [0, -13], [14, -8], [24, 4], [18, 15], [0, 18], [-14, 13]], Color("#8b4df0"), 1.3)
    _soft(_at(60, 42), [[-12, -3], [2, -1], [14, 3], [12, 9], [0, 11], [-11, 8]], Color("#ffd27a"), 0.8)
    var breath := clampf(sin(time * 1.1) * 2.0 - 0.6, 0.0, 1.0)
    if breath > 0.05:
        ThemeScene.glow(self, Vector2(6, 36), 17.0, Color("#ff9a3a", 0.6 * breath))
        for puff in range(4):
            var drift := fposmod(time * 0.9 + puff * 0.25, 1.0)
            draw_circle(Vector2(13.0 - drift * 12.0, 37.0 + sin(time * 5.0 + puff) * 1.4), (1.6 + drift * 3.4) * breath, Color(Color("#ffe27a").lerp(Color("#ff5a3a"), drift), (1.0 - drift) * 0.95), true, -1.0, true)
    var nod := _at(34, 30, 1.45, sin(time * 1.1) * 0.05)
    _soft(nod, [[4, -4], [13, -12], [22, -13], [16, -6], [9, 0]], Color("#ffd27a"), 0.9)
    _soft(nod, [[-17, 0], [-14, -4.5], [-6, -5], [-1, -8.5], [8, -8], [13, -1], [11, 6], [3, 8], [-7, 6.5], [-15, 5]], Color("#a66cff"), 1.2)
    _soft(nod, [[-16, 2.5], [-8, 3], [1, 4.5], [1, 7.6], [-7, 6.3], [-14, 5]], Color("#ffd27a"), 0.7)
    _soft(nod, [[8, -4], [19, -5], [25, 0], [17, 1], [12, 4]], Color("#7d46e6"), 0.9)
    draw_circle(nod * Vector2(-14.2, -1.6), 1.3, Color("#25114d"), true, -1.0, true)
    ThemeScene.glow(self, nod * Vector2(-0.5, -2.5), 11.0, Color("#ffe45c", 0.25 + 0.5 * _pulse(2.6)))
    _soft(nod, [[-4, -2.4], [0, -5.4], [4, -3.2], [0.5, -0.4]], Color("#ffe45c"), 0.8)
    _hard(nod, [[0.2, -4.9], [1.1, -2.8], [0.2, -0.8], [-0.7, -2.8]], Color("#25114d"), 0.0)


func _inferno() -> void:
    # Flames rise from behind the top edge.
    var count: int = maxi(int((w - 24) / 13.0), 4)
    for layer in [[1.0, "#e0342a"], [0.70, "#ff8a2b"], [0.40, "#ffe05a"]]:
        for k in range(count):
            var x := 18.0 + (w - 36.0) * k / (count - 1)
            var tall: float = (14.0 + 3.0 * sin(time * 3.1 + k * 1.9) + 1.5 * sin(time * 4.7 + k * 0.8)) * layer[0]
            var lean := sin(time * 2.3 + k * 1.3) * 2.2
            _soft(_at(x, 17), [[-9.0 * layer[0], 0], [-6.0 * layer[0], -tall * 0.45], [lean, -tall], [6.0 * layer[0], -tall * 0.45], [9.0 * layer[0], 0], [0, 2]], Color(str(layer[1])), 0.0)
    _plate()
    for k in range(int((w - 60) / 24.0)):
        var travel := fposmod(time * (0.24 + 0.05 * (k % 3)) + k * 0.37, 1.0)
        draw_circle(Vector2(50.0 + k * 24.0 + sin(time * 1.7 + k) * 3.0, 51.0 - travel * 46.0), 1.4, Color("#ffc04a", 0.8 * sin(travel * PI)), true, -1.0, true)
    ThemeScene.glow(self, Vector2(28, 32), 34.0, Color("#ff8a2b", 0.45 + 0.25 * _pulse(2.8)))
    for layer in [[1.0, "#e0342a"], [0.72, "#ff8a2b"], [0.42, "#ffe05a"]]:
        var grow: float = layer[0] * (1.0 + 0.04 * sin(time * 3.0))
        var lick := sin(time * 2.6 + layer[0] * 3.0) * 2.0
        _soft(_at(28, 36.0 + (1.0 - layer[0]) * 14.0, grow), [[lick, -32], [7, -18], [13, -20 + lick], [19, -2], [14, 15], [0, 21], [-14, 15], [-19, -2], [-12, -14 - lick], [-6, -12]], Color(str(layer[1])), 1.2 if layer[0] == 1.0 else 0.0)
    _mark("flame", Vector2(w - 24, 32), 11.0 + sin(time * 2.9) * 0.7, Color("#ff9a3a"))


func _rainbow() -> void:
    _plate()
    _inner(Color(1, 1, 1, 0.22))
    var bands := ["#ff6b6b", "#ffb04a", "#ffe84a", "#6fe08a", "#5fb8ff", "#b48cff"]
    for k in range(6):
        draw_arc(Vector2(35, 45), 30.0 - k * 3.4, PI, TAU, 26, Color(bands[k]), 3.7, true)
    var bob := sin(time * 1.3) * 1.0
    _puff(Vector2(15, 48 + bob), 0.72, Color("#ffffff"))
    _puff(Vector2(54, 48 - bob), 0.72, Color("#ffffff"))
    for k in range(int((w - 110) / 30.0) + 1):
        var glint := _pulse(3.0, k * 0.29)
        Marks.draw_mark(self, "sparkle", Vector2(76.0 + k * 30.0, 16.0 if k % 2 == 0 else 48.5), 4.6 * glint, Color(Color(bands[k % 6]).lightened(0.4), glint))
    var trail := Vector2(w - 25, 29 + sin(time * 1.6) * 1.6)
    for k in range(5):
        draw_line(trail + Vector2(-2, -6.0 + k * 3.0), trail + Vector2(-24, -5.0 + k * 3.0 + sin(time * 2.0 + k) * 0.8), Color(bands[k], 0.9), 3.0, true)
    _mark("star", trail, 14.0, Color("#ffe84a"), sin(time * 1.6) * 0.15)


func _neon() -> void:
    _plate()
    for row in range(4):
        var y := 15.0 + row * 10.0
        draw_line(Vector2(13, y + 5), Vector2(w - 13, y + 5), Color("#5a3ca8", 0.35), 1.0)
        for k in range(int((w - 40) / 22.0)):
            var x := 24.0 + k * 22.0 + (11.0 if row % 2 else 0.0)
            draw_line(Vector2(x, y - 4), Vector2(x, y + 4), Color("#5a3ca8", 0.35), 1.0)
    var light := 0.6 + 0.4 * _pulse(3.2)
    var rim := _outline("round")
    _line(rim, Color("#37e8ff", 0.16 * light), 9.0)
    _line(rim, Color("#37e8ff", 0.30 * light), 5.0)
    _line(rim, Color("#c9fbff"), 1.6)
    # Light behind the letters.
    var from := float(look["start"])
    for k in range(int((w - 110) / 16.0) + 1):
        ThemeScene.glow(self, Vector2(from + 6.0 + k * 16.0, 32), 22.0, Color("#ff4fc8", 0.15 * light))
    var bolt := PackedVector2Array([Vector2(33, 13), Vector2(20, 34), Vector2(30, 34), Vector2(24, 51), Vector2(40, 28), Vector2(30, 28)])
    ThemeScene.glow(self, Vector2(30, 32), 28.0, Color("#ffe45c", 0.35 * light))
    _line(bolt, Color("#ffd84a", 0.35 * light), 6.0)
    _line(bolt, Color("#fff3a0"), 2.2)
    # Arrows light up in turn.
    for k in range(3):
        var lit := _pulse(2.4, -k / 3.0)
        var at := Vector2(w - 46.0 + k * 11.0, 32)
        var arrow := PackedVector2Array([at + Vector2(7, -9), at + Vector2(0, 0), at + Vector2(7, 9)])
        draw_polyline(arrow, Color("#6fff9a", 0.35 * lit), 5.5, true)
        draw_polyline(arrow, Color("#2f8a5c").lerp(Color("#d6ffe2"), lit), 2.2, true)


func _garden() -> void:
    _plate()
    var count: int = maxi(int((w - 70) / 15.0), 2)
    for edge in [TOP, BOTTOM]:
        var vine := PackedVector2Array()
        for k in range(int(w / 4.0) - 5):
            vine.append(Vector2(12.0 + k * 4.0, edge + sin(k * 0.8) * 1.8))
        draw_polyline(vine, Color("#123c28"), 3.2, true)
        draw_polyline(vine, Color("#56b34c"), 1.9, true)
        for k in range(count):
            var x := 58.0 + (w - 108.0) * k / maxi(count - 1, 1)
            var turn: float = (0.6 if k % 2 else -0.6) + sin(time * 1.3 + k) * 0.12
            _mark("leaf", Vector2(x, edge + (2.0 if k % 2 else -2.0)), 4.4, Color("#8fdb5e") if k % 3 else Color("#5fc257"), turn)
            if k % 3 == 1:
                _flower(Vector2(x + 7.0, edge), 4.6, Color(["#ff9dcb", "#ffffff", "#c9a8ff"][k % 4 % 3]))
    # A glowing mushroom.
    ThemeScene.glow(self, Vector2(29, 26), 36.0, Color("#7df3ff", 0.25 + 0.25 * _pulse(3.6)))
    var place := _at(29, 55, 1.45)
    _soft(place, [[-5, 0], [-3.5, -13], [3.5, -13], [5, 0]], Color("#eafff6"))
    _soft(place, [[-15, -12], [-12, -23], [0, -31], [12, -23], [15, -12], [0, -9]], Color("#4fc9d8").lerp(Color("#8ff3ff"), _pulse(3.6)))
    for dot in [[-6, -18], [3, -24], [8, -16]]:
        draw_circle(place * Vector2(dot[0], dot[1]), 2.9, Color("#f2ffff"), true, -1.0, true)
    # Fireflies.
    for k in range(int(w / 40.0)):
        var at := Vector2(58.0 + fposmod(k * 53.0, w - 110.0) + sin(time * 0.8 + k * 2.0) * 7.0, (17.0 if k % 2 else 48.0) + sin(time * 1.1 + k) * 2.4)
        var light := _pulse(2.8, k * 0.31)
        ThemeScene.glow(self, at, 7.0, Color("#f5ff8a", 0.75 * light))
        draw_circle(at, 1.2, Color("#fbffd0", 0.35 + 0.65 * light), true, -1.0, true)
    _flutter(Vector2(w - 27, 31 + sin(time * 1.3) * 2.0), 1.35, 0.35 + sin(time * 0.8) * 0.15, Color("#ff8fd0"), Color("#ffe27a"), 0.62 + 0.38 * sin(time * 4.2))
