extends "res://scripts/drawn_look.gd"
# Phase 68: draws every profile banner, at any size, with no picture files. Names, prices and unlocks are in economy.gd.
# Every banner in Economy.PROFILE_BANNERS needs a line in LOOKS, a drawing function, and a line in _scene().
#
# A banner is 100 units tall. Its length in units ("w") depends on its shape, and is usually between 250 and 400.
# The avatar covers the first 90 units, and the nameplate covers the bottom of the rest. The main picture goes to the
# right of the avatar, from about 5 to 66 units down. A decoration can cover the top right corner.
#
# "living" banners move. Every premium one does. Lights always fade slowly and never flash. They have three layers, so
# only the middle one is drawn again as it moves. In a drawing function, _on() says which layer is being drawn.
const TALL := 100.0

# sky: its colors, from top to bottom. rim: the line around it.
const LOOKS := {
    "starlight": {"sky": ["#0e1a5a", "#2a47a8", "#7a8fe8"], "rim": "#b9c8ff", "living": false},
    "aurora": {"sky": ["#051a30", "#0c4454", "#2b8f86"], "rim": "#8ff5d8", "living": false},
    "royal": {"sky": ["#3b1470", "#6f35b5", "#3b1470"], "rim": "#ffd35c", "living": false},
    "ember": {"sky": ["#5d1f52", "#da5540", "#ffc061"], "rim": "#ffc27a", "living": false},

    "prism": {"sky": ["#1b0e45", "#40268c", "#1f1050"], "rim": "#d3b8ff", "living": false},
    "balloons": {"sky": ["#2f8fe0", "#86cff7", "#e6f7ff"], "rim": "#fff3b0", "living": false},
    "sunflower": {"sky": ["#4aaeed", "#a5def6", "#fff0b8"], "rim": "#ffd84a", "living": false},
    "cove": {"sky": ["#1783c0", "#74cfec", "#ffeab8"], "rim": "#ffe08a", "living": false},
    "railway": {"sky": ["#4a6fc0", "#a6bdec", "#ffd6ae"], "rim": "#ffcf8f", "living": false},
    "manor": {"sky": ["#190d3a", "#4b2880", "#c25f86"], "rim": "#ffa04a", "living": false},

    "explorer": {"sky": ["#12305f", "#3f7fa3", "#ffc98a"], "rim": "#9fe0b8", "living": false},
    "legend": {"sky": ["#2a1242", "#743a86", "#f0a0b8"], "rim": "#ffc0e8", "living": false},
    "bronze_master": {"sky": ["#4a2716", "#8f5734", "#4a2716"], "rim": "#f0a86a", "living": false},
    "diamond_master": {"sky": ["#0c2f63", "#1f84b8", "#0c2f63"], "rim": "#a8f0ff", "living": false},
    "champion": {"sky": ["#3b1a08", "#9c6420", "#5c3410"], "rim": "#ffd84a", "living": false},
    "achievement_hunter": {"sky": ["#2f6fb8", "#8cc8e8", "#e8f5c8"], "rim": "#ffcf5c", "living": false},
    "achievement_legend": {"sky": ["#3a1d0c", "#a86a2a", "#ffd98a"], "rim": "#ffe27a", "living": false},
    # The hardest banner to earn is the only earned one that moves.
    "sky_kingdom": {"sky": ["#3a6fe0", "#8fc4ff", "#ffe3f2"], "rim": "#ffe9a3", "living": true},

    "supporter": {"sky": ["#1d1147", "#6b2c78", "#f07f9c"], "rim": "#ffb5cf", "living": true},
    "dragon": {"sky": ["#1c0c30", "#43204f", "#8a4a2c"], "rim": "#ffc04a", "living": true},
    "whale": {"sky": ["#3fc4e0", "#1478b5", "#0a2c6b"], "rim": "#a6f3ff", "living": true},
    "rocket": {"sky": ["#0d0930", "#33206b", "#7d3f94"], "rim": "#b9a8ff", "living": true},
    "carnival": {"sky": ["#0f1547", "#3c2b82", "#b0558f"], "rim": "#ffe27a", "living": true},
    "racer": {"sky": ["#1b0b4a", "#8a1f8f", "#ff7a6b"], "rim": "#4fe8ff", "living": true},
}

var look: Dictionary = LOOKS["starlight"]
# "all", or one layer of a moving banner: "back", "live" or "front".
var part := "all"
var live: Control
var w := 320.0


# can_move is false when Reduce Motion is on. Only "living" banners ever move.
static func make(banner_id: String, tall: float, can_move: bool = false) -> Control:
    var banner = _layer(banner_id if LOOKS.has(banner_id) else "starlight")
    banner.custom_minimum_size = Vector2(0, tall)
    banner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    banner.clip_contents = true
    if can_move and bool(banner.look["living"]):
        banner.moving = true
        banner.part = "back"
        for name_of_layer in ["live", "front"]:
            var layer = _layer(banner.id)
            layer.part = name_of_layer
            layer.set_anchors_preset(Control.PRESET_FULL_RECT)
            banner.add_child(layer)
            if name_of_layer == "live":
                layer.moving = true
                banner.live = layer
    return banner


static func _layer(banner_id: String) -> Control:
    var layer = new()
    layer.id = banner_id
    layer.look = LOOKS[banner_id]
    layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return layer


func _ready() -> void:
    super()
    if part == "back":
        # Only its middle layer is drawn again.
        set_process(false)


func _refresh() -> void:
    if live != null:
        live.chosen_time = chosen_time
        live.queue_redraw()
    else:
        super()


func _on(layer: String) -> bool:
    return part == "all" or part == layer


func _draw() -> void:
    if size.x < 8.0 or size.y < 8.0:
        return
    _set_time()
    var unit := size.y / TALL
    w = size.x / unit
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * unit)
    if _on("back"):
        _sky()
    _scene()
    if _on("front"):
        _border()
    draw_set_transform(Vector2.ZERO)


func _scene() -> void:
    match id:
        "starlight": _starlight()
        "aurora": _aurora()
        "royal": _royal()
        "ember": _ember()
        "prism": _prism()
        "balloons": _balloons()
        "sunflower": _sunflower()
        "cove": _cove()
        "railway": _railway()
        "manor": _manor()
        "explorer": _explorer()
        "legend": _legend()
        "bronze_master": _bronze_master()
        "diamond_master": _diamond_master()
        "champion": _champion()
        "achievement_hunter": _achievement_hunter()
        "achievement_legend": _achievement_legend()
        "sky_kingdom": _sky_kingdom()
        "supporter": _supporter()
        "dragon": _dragon()
        "whale": _whale()
        "rocket": _rocket()
        "carnival": _carnival()
        "racer": _racer()


# ---- drawing tools ----
func _sky() -> void:
    var colors: Array = look["sky"]
    for k in range(2):
        var high := Color(str(colors[k]))
        var low := Color(str(colors[k + 1]))
        draw_polygon(PackedVector2Array([Vector2(0, k * 50), Vector2(w, k * 50), Vector2(w, k * 50 + 50), Vector2(0, k * 50 + 50)]), PackedColorArray([high, high, low, low]))


# A thick line around the banner, with a jewel in each corner.
func _border() -> void:
    var rim := Color(str(look["rim"]))
    draw_rect(Rect2(0, 0, w, TALL), rim.darkened(0.6), false, 5.0)
    draw_rect(Rect2(0.8, 0.8, w - 1.6, TALL - 1.6), rim, false, 1.6)
    for corner in [Vector2(3.4, 3.4), Vector2(w - 3.4, 3.4), Vector2(3.4, TALL - 3.4), Vector2(w - 3.4, TALL - 3.4)]:
        _hard(_at(corner.x, corner.y), [[0, -3.4], [3.4, 0], [0, 3.4], [-3.4, 0]], rim, 0.9)


func _light(at: Vector2, r: float, color: Color) -> void:
    ThemeScene.glow(self, at, r, color)


# Places from left to right that look random, but are always the same.
func _spread(k: int, shift: float = 0.0) -> float:
    return fposmod(k * 0.7548777 + shift * 0.01, 1.0) * w


# The same, from the top down. Together, they never line up.
func _down(k: int, down_to: float) -> float:
    return fposmod(k * 0.5698403 + 0.3, 1.0) * down_to


func _stars(count: int, down_to: float, color: Color = Color.WHITE) -> void:
    for k in range(count):
        draw_circle(Vector2(_spread(k), _down(k, down_to)), 0.4 + (k * 7 % 4) * 0.22, Color(color, 0.45 + (k * 5 % 4) * 0.16), true, -1.0, true)


# Rounded land that reaches the bottom.
func _hills(top: float, rise: float, color: Color, across: float, shift: float) -> void:
    var points := PackedVector2Array()
    var colors := PackedColorArray()
    for k in range(41):
        var x := w * k / 40.0
        points.append(Vector2(x, top - rise * (0.5 + 0.5 * sin(x / across + shift))))
        colors.append(color.lightened(0.12))
    var bottom := maxf(TALL, top) + 1.0
    points.append_array([Vector2(w, bottom), Vector2(0, bottom)])
    colors.append_array([color.darkened(0.3), color.darkened(0.3)])
    draw_polygon(points, colors)


# A mountain with a darker side and, if "snow" is above 0, a white top.
func _peak(x: float, base: float, tall: float, half: float, color: Color, snow: float = 0.0) -> void:
    var top := Vector2(x, base - tall)
    draw_colored_polygon(PackedVector2Array([top, Vector2(x + half, base), Vector2(x - half, base)]), color)
    draw_colored_polygon(PackedVector2Array([top, Vector2(x + half, base), Vector2(x + half * 0.15, base)]), color.darkened(0.22))
    if snow > 0.0:
        var side := half * snow
        var low := tall * snow
        draw_colored_polygon(PackedVector2Array([top, top + Vector2(side, low), top + Vector2(side * 0.5, low * 0.78), top + Vector2(side * 0.1, low * 1.1), top + Vector2(-side * 0.45, low * 0.8), top + Vector2(-side, low)]), Color("#f4fbff"))


func _pine(x: float, base: float, tall: float, color: Color) -> void:
    draw_rect(Rect2(x - tall * 0.05, base - tall * 0.2, tall * 0.1, tall * 0.2), color.darkened(0.5))
    for k in range(3):
        var low := base - tall * (0.14 + k * 0.25)
        var half := tall * (0.30 - k * 0.07)
        draw_colored_polygon(PackedVector2Array([Vector2(x - half, low), Vector2(x, low - tall * 0.40), Vector2(x + half, low)]), color.lightened(k * 0.08))


func _tree(x: float, base: float, tall: float, trunk: Color, leaves: Color) -> void:
    draw_rect(Rect2(x - tall * 0.05, base - tall * 0.5, tall * 0.1, tall * 0.5), trunk)
    for layer in [[leaves.darkened(0.3), 0.02], [leaves, 0.0]]:
        for ball in [[-0.2, 0.55, 0.2], [0.2, 0.54, 0.19], [0.0, 0.76, 0.25]]:
            draw_circle(Vector2(x + ball[0] * tall, base - ball[1] * tall + layer[1] * tall * 2.0), ball[2] * tall, layer[0], true, -1.0, true)


func _bird(x: float, y: float, grow: float, color: Color) -> void:
    draw_polyline(PackedVector2Array([Vector2(x - 5 * grow, y - 2 * grow), Vector2(x - 2 * grow, y - 2.6 * grow), Vector2(x, y), Vector2(x + 2 * grow, y - 2.6 * grow), Vector2(x + 5 * grow, y - 2 * grow)]), color, 1.1 * grow, true)


# Wedges of light that fade out, spread all the way around a point. "from" and "to" are angles.
func _rays(at: Vector2, count: int, reach: float, color: Color, turn: float = 0.0, from: float = 0.0, to: float = TAU) -> void:
    var step := (to - from) / count
    for k in range(count):
        var way := from + step * k + turn
        draw_polygon(PackedVector2Array([at, at + Vector2.from_angle(way) * reach, at + Vector2.from_angle(way + step * 0.5) * reach]), PackedColorArray([color, Color(color, 0.0), Color(color, 0.0)]))


# A row of fluffy clouds along the bottom.
func _cloud_floor(y: float, color: Color, shift: float, drift: float = 0.0) -> void:
    for layer in [[color.darkened(0.16), 0.0], [color, 3.0]]:
        for k in range(int(w / 17.0) + 3):
            var x := (k - 1) * 17.0 + shift + drift
            draw_circle(Vector2(x, y + layer[1] + 5.0 * sin(k * 1.9 + shift)), 12.0 + 3.5 * sin(k * 2.7 + shift), layer[0], true, -1.0, true)
    draw_rect(Rect2(0, y + 6.0, w, TALL), color)


func _puff(at: Vector2, grow: float, color: Color) -> void:
    _soft(_at(at.x, at.y, grow), [[-17, 5], [-18, 0], [-11, -4], [-6, -10], [3, -10], [8, -5], [16, -3], [19, 3], [14, 6]], color, 0.0)
    _soft(_at(at.x - 2.0 * grow, at.y - 2.0 * grow, grow * 0.6), [[-13, 4], [-12, -1], [-6, -7], [2, -7], [8, -3], [12, 2], [8, 4]], color.lightened(0.5), 0.0)


# Small flags on a string between two points.
func _bunting(from: Vector2, to: Vector2, sag: float, colors: Array) -> void:
    var count: int = maxi(int(from.distance_to(to) / 12.0), 2)
    var line := PackedVector2Array()
    for k in range(count + 1):
        var t := float(k) / count
        line.append(from.lerp(to, t) + Vector2(0, sag * 4.0 * t * (1.0 - t)))
    for k in range(count):
        var a := line[k].lerp(line[k + 1], 0.12)
        var b := line[k].lerp(line[k + 1], 0.88)
        _shape(PackedVector2Array([a, b, (a + b) * 0.5 + Vector2(0, 10)]), Color(str(colors[k % colors.size()])), 0.7)
    draw_polyline(line, Color("#fff6e0"), 1.2, true)


func _crown(at: Vector2, grow: float, color: Color) -> void:
    _hard(_at(at.x, at.y, grow), [[-12, 8], [-14, -6], [-7, 0], [0, -10], [7, 0], [14, -6], [12, 8]], color, 1.2)
    _hard(_at(at.x, at.y, grow), [[-12, 8], [-11.8, 4.5], [11.8, 4.5], [12, 8]], color.darkened(0.2), 0.8)
    for tip in [[-14, -7], [0, -11], [14, -7]]:
        _ball(at + Vector2(tip[0], tip[1]) * grow, 2.2 * grow, Color("#fff8d8"))
    for gem in [[-7, 1.5, "#4fd8ff"], [0, -0.5, "#ff5f8f"], [7, 1.5, "#4fd8ff"]]:
        _jewel(at + Vector2(gem[0], gem[1]) * grow, 2.1 * grow, Color(str(gem[2])))


func _trophy(at: Vector2, grow: float) -> void:
    var place := _at(at.x, at.y, grow)
    for side in [-1.0, 1.0]:
        for ring in [[5.0, "#7a4208"], [2.8, "#ffc93a"]]:
            draw_arc(place * Vector2(side * 13, -12), 7.0 * grow, 0.0, TAU, 22, Color(str(ring[1])), ring[0] * grow, true)
    _hard(place, [[-11, 22], [-11, 17], [-3, 13], [-3, 4], [3, 4], [3, 13], [11, 17], [11, 22]], Color("#f0a52e"), 1.2)
    _soft(place, [[-15, -22], [0, -23.5], [15, -22], [13, -3], [4, 7], [-4, 7], [-13, -3]], Color("#ffd84a"), 1.3)
    _soft(place, [[-11.5, -19], [-8, -19.5], [-7, -4], [-10, -6]], Color("#fff3b0"), 0.0)
    _mark("star", place * Vector2(1, -10), 7.0 * grow, Color("#fffbe0"))


func _laurel(at: Vector2, r: float, color: Color) -> void:
    for side in [-1.0, 1.0]:
        for k in range(7):
            var turn: float = PI / 2.0 - side * (0.35 + k * 0.36)
            _mark("leaf", at + Vector2.from_angle(turn) * r, r * 0.23, color if k % 2 else color.lightened(0.25), turn - side * (PI / 2.0 + 0.4))


func _crystal(x: float, base: float, tall: float, color: Color, lean: float = 0.0) -> void:
    var half := tall * 0.17
    var place := Transform2D(lean, Vector2(x, base))
    _hard(place, [[-half, 0], [-half, -tall * 0.7], [0, -tall], [half, -tall * 0.7], [half, 0]], color, 0.8)
    _hard(place, [[-half * 0.8, -1], [-half * 0.8, -tall * 0.68], [-half * 0.1, -tall * 0.9], [-half * 0.1, -1]], color.lightened(0.4), 0.0)


# ---- free ----
func _starlight() -> void:
    _stars(60, 78.0)
    var moon := Vector2(w * 0.70, 32)
    _light(moon, 46.0, Color("#fff0b8", 0.5))
    _mark("moon", moon, 21.0, Color("#ffe9a0"), -0.5)
    for star in [[0.40, 20, 6.5], [0.49, 47, 4.2], [0.57, 16, 4.0], [0.84, 45, 6.0], [0.93, 25, 4.0], [0.33, 42, 3.6]]:
        var at := Vector2(w * star[0], star[1])
        _light(at, star[2] * 2.6, Color("#cfe0ff", 0.5))
        _mark("star", at, star[2], Color("#fff6c9"), star[0] * 3.0)
    for star in [[0.45, 33], [0.62, 55], [0.79, 13], [0.90, 60]]:
        Marks.draw_mark(self, "sparkle", Vector2(w * star[0], star[1]), 4.0, Color.WHITE)
    _cloud_floor(88.0, Color("#8ea2f0"), 4.0)
    _cloud_floor(98.0, Color("#c3d0ff"), 11.0)


func _aurora() -> void:
    _stars(50, 55.0)
    for band in [[12.0, 40.0, "#7dffb8", 0.65, 0.0], [20.0, 34.0, "#58e6ff", 0.50, 2.1], [8.0, 30.0, "#d18cff", 0.45, 4.0]]:
        var color := Color(str(band[2]))
        for k in range(40):
            var xs := [w * k / 40.0, w * (k + 1) / 40.0]
            var ys: Array = xs.map(func(x): return band[0] + 9.0 * sin(x / 34.0 + band[4]) + 4.0 * sin(x / 13.0 + band[4]))
            var bright := [0.55 + 0.45 * sin(xs[0] / 9.0 + band[4]), 0.55 + 0.45 * sin(xs[1] / 9.0 + band[4])]
            draw_polygon(PackedVector2Array([Vector2(xs[0], ys[0]), Vector2(xs[1], ys[1]), Vector2(xs[1], ys[1] + band[1]), Vector2(xs[0], ys[0] + band[1])]),
                PackedColorArray([Color(color, 0.0), Color(color, 0.0), Color(color, band[3] * bright[1]), Color(color, band[3] * bright[0])]))
            draw_polygon(PackedVector2Array([Vector2(xs[0], ys[0] + band[1]), Vector2(xs[1], ys[1] + band[1]), Vector2(xs[1], ys[1] + band[1] + 9.0), Vector2(xs[0], ys[0] + band[1] + 9.0)]),
                PackedColorArray([Color(color, band[3] * bright[0]), Color(color, band[3] * bright[1]), Color(color, 0.0), Color(color, 0.0)]))
    for peak in [[0.08, 34, 42], [0.36, 30, 40], [0.95, 34, 46], [0.54, 40, 44], [0.76, 47, 52]]:
        _peak(w * peak[0], 84, peak[1], peak[2], Color("#2b5f86"), 0.36)
    _hills(88.0, 8.0, Color("#d9f3ff"), 40.0, 1.0)
    for k in range(int(w / 15.0)):
        _pine(8.0 + k * 15.0, 92.0 + k * 7 % 5, 17.0 + k * 5 % 4 * 3.0, Color("#0f4a52"))
    _hills(99.0, 4.0, Color("#f2fbff"), 30.0, 3.0)


func _royal() -> void:
    _light(Vector2(w * 0.64, 44), 76.0, Color("#ffd98a", 0.55))
    _rays(Vector2(w * 0.64, 44), 16, 100.0, Color("#ffe9a8", 0.32))
    for k in range(5):
        for row in range(2):
            _mark("sparkle", Vector2(w * (0.40 + k * 0.12), 24.0 + row * 40.0 + (k % 2) * 6.0), 2.4, Color("#ffe9a8"))
    _crown(Vector2(w * 0.64, 43), 2.0, Color("#ffd84a"))
    # Curtains at both sides.
    for side in [[0.0, 1.0], [w, -1.0]]:
        var place := Transform2D(0.0, Vector2(side[1], 1), 0.0, Vector2(side[0], 0))
        for k in range(6):
            var x := k * 11.0
            _soft(place, [[x, -8], [x + 13, -8], [x * 0.55 + 12, 62], [x * 0.75 + 12, 104], [x * 0.75, 104], [x * 0.55, 62]], Color("#a42f6f").darkened(0.06 + (k % 2) * 0.18), 0.6)
        _hard(place, [[0, 60], [42, 60], [42, 66], [0, 66]], Color("#ffd35c"), 0.9)
        _ball(place * Vector2(40, 63), 4.6, Color("#ffe27a"))
        _hard(place, [[37.5, 67], [42.5, 67], [45, 80], [35, 80]], Color("#ffd35c"), 0.8)
    # The curtain along the top.
    var count: int = maxi(int(w / 40.0), 3)
    var long := w / count
    for k in range(count):
        var middle := long * (k + 0.5)
        _soft(_at(middle, 0), [[-long * 0.54, -8], [long * 0.54, -8], [long * 0.36, 9], [0, 15], [-long * 0.36, 9]], Color("#c23f80"), 0.9)
        draw_polyline(PackedVector2Array([Vector2(middle - long * 0.46, 3), Vector2(middle - long * 0.3, 10.5), Vector2(middle, 14.5), Vector2(middle + long * 0.3, 10.5), Vector2(middle + long * 0.46, 3)]), Color("#ffd35c"), 2.2, true)
    for k in range(1, count):
        _ball(Vector2(long * k, 5), 4.0, Color("#ffe27a"))


func _ember() -> void:
    var sun := Vector2(w * 0.66, 54)
    _light(sun, 74.0, Color("#fff0a0", 0.75))
    draw_circle(sun, 24.0, Color("#fff0a8"), true, -1.0, true)
    for band in [[0.20, 20, 46, "#ff9a6b"], [0.52, 12, 34, "#ffb070"], [0.86, 26, 52, "#ff8f7a"]]:
        _soft(_at(w * band[0], band[1]), [[-band[2], 1], [-band[2] * 0.4, -2.4], [band[2] * 0.5, -2], [band[2], 1], [0, 2.8]], Color(str(band[3]), 0.8), 0.0)
    for bird in [[0.46, 30, 1.0], [0.51, 25, 0.8], [0.43, 23, 0.7]]:
        _bird(w * bird[0], bird[1], bird[2], Color("#5d1f52"))
    _hills(76.0, 6.0, Color("#c9564a"), 60.0, 0.6)
    # Flat-topped rocks.
    for rock in [[0.12, 42, 24], [0.47, 25, 17], [0.90, 46, 27], [0.80, 24, 14]]:
        var place := _at(w * rock[0], 82)
        var tall: float = rock[1]
        var half: float = rock[2]
        _hard(place, [[-half, 0], [-half * 0.72, -tall * 0.62], [-half * 0.58, -tall], [half * 0.56, -tall], [half * 0.74, -tall * 0.55], [half, 0]], Color("#a83a4a"), 0.0)
        _hard(place, [[half * 0.1, 0], [half * 0.2, -tall], [half * 0.56, -tall], [half * 0.74, -tall * 0.55], [half, 0]], Color("#7c2850"), 0.0)
        for line in [0.35, 0.62]:
            draw_line(place * Vector2(-half * 0.78, -tall * line), place * Vector2(half * 0.70, -tall * line), Color("#e87a5c", 0.7), 1.6, true)
    _hills(88.0, 6.0, Color("#8a2f4f"), 44.0, 2.0)
    for cactus in [[0.385, 92, 1.0], [0.70, 90, 0.8], [0.97, 95, 1.0]]:
        var at := _at(w * cactus[0], cactus[1], cactus[2])
        for layer in [[9.4, "#1f3a35"], [7.0, "#3f8a5c"]]:
            for line in [[[0, 0], [0, -30]], [[0, -10], [-10, -12]], [[-10, -12], [-10, -21]], [[0, -15], [10, -17]], [[10, -17], [10, -26]]]:
                var a: Vector2 = at * _point(line[0])
                var b: Vector2 = at * _point(line[1])
                draw_line(a, b, Color(str(layer[1])), layer[0] * cactus[2] * (1.0 if line[0] == [0, 0] else 0.7), true)
                draw_circle(b, layer[0] * 0.5 * cactus[2] * (1.0 if line[0] == [0, 0] else 0.7), Color(str(layer[1])), true, -1.0, true)
        _flower(at * Vector2(0, -33), 3.6 * cactus[2], Color("#ff8fb8"))


# ---- for coins ----
func _prism() -> void:
    _stars(26, 100.0, Color("#d3b8ff"))
    var at := Vector2(w * 0.58, 37)
    # White light goes in, and a rainbow comes out.
    draw_polygon(PackedVector2Array([Vector2(0, 62), Vector2(0, 70), at + Vector2(-13, 6), at + Vector2(-13, 2)]), PackedColorArray([Color(1, 1, 1, 0.35), Color(1, 1, 1, 0.35), Color.WHITE, Color.WHITE]))
    var bands := ["#ff5f6d", "#ff9f43", "#ffe14a", "#5fe08a", "#4fc3ff", "#a77bff"]
    for k in range(6):
        draw_colored_polygon(PackedVector2Array([at + Vector2(11, -3.0 + k * 1.4), Vector2(w, 18.0 + k * 9.0), Vector2(w, 27.0 + k * 9.0), at + Vector2(11, -1.6 + k * 1.4)]), Color(str(bands[k])))
    _light(at, 52.0, Color("#e6d3ff", 0.55))
    _hard(_at(at.x, at.y), [[0, -33], [33, 25], [-33, 25]], Color("#8f6be8"), 1.6)
    _hard(_at(at.x, at.y), [[0, -29], [0, 6], [-28, 22.5]], Color("#d9c6ff"), 0.0)
    _hard(_at(at.x, at.y), [[0, -29], [28, 22.5], [0, 6]], Color("#a986f5"), 0.0)
    _hard(_at(at.x, at.y), [[-28, 22.5], [0, 6], [28, 22.5]], Color("#6a47c9"), 0.0)
    Marks.draw_mark(self, "sparkle", at + Vector2(-9, -8), 8.0, Color.WHITE)
    for gem in [[0.04, 30, -0.25, 0], [0.10, 22, 0.15, 4], [0.36, 17, -0.2, 3], [0.41, 25, 0.12, 5], [0.46, 14, 0.3, 2], [0.70, 20, -0.15, 1], [0.76, 27, 0.1, 4], [0.90, 22, -0.2, 5], [0.96, 31, 0.15, 0]]:
        _crystal(w * gem[0], 101, gem[1], Color(str(bands[gem[3]])).lerp(Color("#7a5ae0"), 0.45), gem[2])


func _balloons() -> void:
    var sun := Vector2(w * 0.93, 10)
    _light(sun, 50.0, Color("#fff6c0", 0.9))
    for cloud in [[0.06, 26, 0.9], [0.43, 14, 0.8], [0.72, 60, 0.8], [0.90, 38, 1.0], [0.33, 56, 0.7]]:
        _puff(Vector2(w * cloud[0], cloud[1]), cloud[2], Color("#e3f3ff"))
    _hills(80.0, 9.0, Color("#6fc9a0"), 46.0, 0.0)
    _hills(88.0, 10.0, Color("#5fbf5c"), 34.0, 2.2)
    for k in range(int(w / 24.0)):
        _tree(10.0 + k * 24.0, 92.0 + k * 5 % 4, 11.0 + k * 7 % 4 * 1.6, Color("#6b4423"), Color("#2f9150") if k % 2 else Color("#48a855"))
    _hills(99.0, 5.0, Color("#8bd65e"), 25.0, 1.0)
    for balloon in [[0.20, 24, 0.55, "#ff9f43", "#fff0c2"], [0.40, 34, 0.72, "#4fc3ff", "#ffffff"], [0.80, 30, 0.80, "#a77bff", "#ffd3f2"], [0.61, 30, 1.08, "#ff5f6d", "#ffe14a"]]:
        _balloon(_at(w * balloon[0], balloon[1], balloon[2]), Color(str(balloon[3])), Color(str(balloon[4])))


func _balloon(place: Transform2D, color: Color, stripe: Color) -> void:
    var grow: float = place.get_scale().x
    for side in [-1.0, 1.0]:
        draw_line(place * Vector2(side * 6, 17), place * Vector2(side * 4, 26), Color("#5c3b1c"), 0.9 * grow, true)
    _soft(place, [[0, -22], [15, -17], [20, -2], [14, 11], [6, 19], [-6, 19], [-14, 11], [-20, -2], [-15, -17]], color, 1.4)
    _soft(place, [[0, -22], [5.6, -17], [7, -2], [5, 11], [2, 19], [-2, 19], [-5, 11], [-7, -2], [-5.6, -17]], stripe, 0.0)
    for side in [-1.0, 1.0]:
        _soft(place * Transform2D(0.0, Vector2(side, 1), 0.0, Vector2.ZERO), [[11, -16], [15.5, -14], [18.6, -2], [13, 9], [9, 14], [12.5, -2]], stripe, 0.0)
    _soft(place, [[-13, -12], [-9.5, -16], [-9, -13], [-12.5, -6], [-14.5, -5]], Color(1, 1, 1, 0.6), 0.0)
    _hard(place, [[-5, 26], [5, 26], [4, 34], [-4, 34]], Color("#b5773a"), 1.0)
    draw_line(place * Vector2(-4.6, 29), place * Vector2(4.6, 29), Color("#e8b06b"), 1.0 * grow, true)


func _sunflower() -> void:
    var sun := Vector2(w * 0.43, 24)
    _light(sun, 52.0, Color("#fff8c0", 0.9))
    _mark("sun", sun, 22.0, Color("#ffe14a"))
    for cloud in [[0.10, 20, 0.8], [0.60, 15, 0.8], [0.90, 34, 0.9]]:
        _puff(Vector2(w * cloud[0], cloud[1]), cloud[2], Color("#ffffff"))
    _hills(74.0, 9.0, Color("#9fd46b"), 50.0, 1.4)
    for k in range(6):
        _tree(w * (0.02 + k * 0.095), 72.0 - k % 2 * 2.0, 13.0 + k % 3 * 2.0, Color("#6b4423"), Color("#4a9e4f"))
    # A red barn with a tower for grain.
    var silo := _at(w * 0.80, 74)
    _hard(silo, [[-7, 0], [-7, -38], [7, -38], [7, 0]], Color("#c9d3de"), 1.0)
    _soft(silo, [[-8, -38], [-5, -46], [0, -48.5], [5, -46], [8, -38], [0, -37]], Color("#8fa3b8"), 1.0)
    for y in [-30, -20, -10]:
        draw_line(silo * Vector2(-7, y), silo * Vector2(7, y), Color("#8fa3b8"), 0.9, true)
    var barn := _at(w * 0.69, 75)
    _hard(barn, [[-22, 0], [-22, -22], [-15, -36], [0, -43], [15, -36], [22, -22], [22, 0]], Color("#d8413f"), 1.3)
    draw_polyline(PackedVector2Array([barn * Vector2(-24, -20), barn * Vector2(-16, -37), barn * Vector2(0, -44.5), barn * Vector2(16, -37), barn * Vector2(24, -20)]), Color("#6b2320"), 3.4, true)
    _hard(barn, [[-9, 0], [-9, -18], [9, -18], [9, 0]], Color("#fff0da"), 0.9)
    _hard(barn, [[-7, 0], [-7, -16], [7, -16], [7, 0]], Color("#a82c2c"), 0.0)
    for side in [-1, 1]:
        draw_line(barn * Vector2(-7 * side, 0), barn * Vector2(7 * side, -16), Color("#fff0da"), 1.5, true)
    _hard(barn, [[-4.5, -24], [-4.5, -32], [4.5, -32], [4.5, -24]], Color("#fff0da"), 0.9)
    draw_line(Vector2(0, 74), Vector2(w, 74), Color("#6fb552"), 3.0)
    _hills(82.0, 5.0, Color("#5faa48"), 30.0, 0.3)
    for row in range(2):
        for k in range(int(w / 21.0) + 2):
            var at := Vector2(k * 21.0 - 4.0 + row * 10.0, 80.0 + row * 11.0 + k * 5 % 4)
            draw_line(at, Vector2(at.x, 104), Color("#2f7a3a"), 2.0, true)
            _mark("leaf", at + Vector2(5, 13), 5.0, Color("#4fa848"), 0.5)
            _sunflower_head(at, 8.0 + row * 1.6)


func _sunflower_head(at: Vector2, r: float) -> void:
    Marks.draw_mark(self, "star", at, r + 0.9, Color("#8a5208"))
    for layer in [0.0, 0.42]:
        var points := PackedVector2Array()
        for k in range(22):
            points.append(at + Vector2.from_angle(PI * k / 11.0 + layer) * (r if k % 2 == 0 else r * 0.68))
        _shape(points, Color("#ffb92e") if layer == 0.0 else Color("#ffdf4a"), 0.6)
    draw_circle(at, r * 0.46, Color("#6b3a14"), true, -1.0, true)
    draw_circle(at, r * 0.28, Color("#8f5524"), true, -1.0, true)


func _cove() -> void:
    _light(Vector2(w * 0.5, 62), 70.0, Color("#fff6cf", 0.8))
    for cloud in [[0.10, 18, 0.9], [0.45, 12, 0.7], [0.90, 34, 0.7]]:
        _puff(Vector2(w * cloud[0], cloud[1]), cloud[2], Color("#ffffff"))
    for bird in [[0.36, 26, 0.9], [0.40, 32, 0.7]]:
        _bird(w * bird[0], bird[1], bird[2], Color("#2c5f7a"))
    draw_polygon(PackedVector2Array([Vector2(0, 62), Vector2(w, 62), Vector2(w, 100), Vector2(0, 100)]), PackedColorArray([Color("#4fd6d9"), Color("#4fd6d9"), Color("#1173a8"), Color("#1173a8")]))
    # A pirate ship.
    var ship := _at(w * 0.60, 62, 1.0)
    for mast in [[-15, -42, 11.0], [5, -54, 14.0], [22, -38, 9.0]]:
        draw_line(ship * Vector2(mast[0], -2), ship * Vector2(mast[0], mast[1]), Color("#5c3416"), 2.2, true)
        var half: float = mast[2]
        var high: float = mast[1] + 5.0
        _soft(ship, [[mast[0] - half, high], [mast[0] + half, high], [mast[0] + half + 3, high + 12], [mast[0] + half, high + 24], [mast[0] - half, high + 24], [mast[0] - half + 4, high + 12]], Color("#fff4dc"), 1.1)
        draw_line(ship * Vector2(mast[0] - half + 3, high + 8), ship * Vector2(mast[0] + half + 2, high + 8), Color("#e5544f"), 2.6, true)
        draw_line(ship * Vector2(mast[0] - half + 3, high + 16), ship * Vector2(mast[0] + half + 2, high + 16), Color("#e5544f"), 2.6, true)
        _hard(ship, [[mast[0], mast[1]], [mast[0] + 9, mast[1] + 2.5], [mast[0], mast[1] + 5]], Color("#23203a"), 0.5)
    draw_line(ship * Vector2(32, -8), ship * Vector2(47, -17), Color("#5c3416"), 2.0, true)
    _soft(ship, [[-34, -18], [-24, -15], [-20, -8], [20, -8], [37, -11], [30, 6], [0, 10], [-26, 7]], Color("#8f5426"), 1.3)
    draw_line(ship * Vector2(-25, -4), ship * Vector2(31, -5), Color("#ffd35c"), 1.8, true)
    for k in range(4):
        draw_circle(ship * Vector2(-15 + k * 11, 1), 2.0, Color("#3a1f0c"), true, -1.0, true)
    for row in range(5):
        for k in range(int(w / 26.0) + 1):
            var x := k * 26.0 + row * 11.0
            draw_line(Vector2(x, 68.0 + row * 7.0), Vector2(x + 9.0, 68.0 + row * 7.0), Color("#c9fbff", 0.65), 1.3, true)
    # An island with a treasure chest.
    _soft(_at(w * 0.90, 99), [[-58, 8], [-40, -8], [-12, -19], [18, -20], [60, -10], [70, 8]], Color("#ffdf9a"), 1.2)
    var palm := Vector2(w * 0.93, 80)
    var trunk := PackedVector2Array([palm, palm + Vector2(-2, -14), palm + Vector2(-7, -28), palm + Vector2(-13, -39)])
    draw_polyline(trunk, Color("#5c3416"), 5.0, true)
    draw_polyline(trunk, Color("#b5773a"), 3.2, true)
    for leaf in [-2.9, -2.2, -1.2, -0.4, 0.3, 2.7]:
        _mark("leaf", trunk[3] + Vector2.from_angle(leaf) * 11.0, 13.0, Color("#3fae5a") if int(leaf * 10) % 2 == 0 else Color("#62c95f"), leaf)
    _ball(trunk[3] + Vector2(-1, 3), 3.0, Color("#8f5426"))
    _chest(_at(w * 0.80, 82, 0.85))


func _chest(place: Transform2D) -> void:
    _soft(place, [[-15, -14], [-13, -25], [0, -29], [13, -25], [15, -14]], Color("#7a421a"), 1.2)
    for coin in [[-9, -11], [-3, -14], [4, -14], [10, -11], [0, -10]]:
        _ball(place * Vector2(coin[0], coin[1]), 4.4 * place.get_scale().x, Color("#ffd84a"))
    _jewel(place * Vector2(-5, -16), 3.6, Color("#ff5f8f"))
    _hard(place, [[-15, -10], [15, -10], [14, 4], [-14, 4]], Color("#a8602a"), 1.2)
    for x in [-10, 10]:
        draw_line(place * Vector2(x, -10), place * Vector2(x, 4), Color("#ffd35c"), 2.2, true)
    _hard(place, [[-3, -10], [3, -10], [3, -3], [-3, -3]], Color("#ffd35c"), 0.8)


func _railway() -> void:
    _light(Vector2(w * 0.36, 60), 60.0, Color("#fff0c9", 0.8))
    for cloud in [[0.14, 16, 0.8], [0.88, 34, 0.7]]:
        _puff(Vector2(w * cloud[0], cloud[1]), cloud[2], Color("#eef4ff"))
    for peak in [[0.05, 50, 50], [0.40, 40, 46], [0.92, 56, 58], [0.62, 48, 60]]:
        _peak(w * peak[0], 84, peak[1], peak[2], Color("#7f8fcf"), 0.33)
    _hills(86.0, 12.0, Color("#d98a4a"), 42.0, 1.7)
    for k in range(int(w / 18.0)):
        _tree(6.0 + k * 18.0, 88.0 + k * 5 % 5, 15.0 + k * 7 % 4 * 2.0, Color("#5c3416"), Color(["#e8633a", "#f5a53a", "#c9413a", "#ffc94a"][k % 4]))
    # The bridge.
    var deck := 56.0
    var count: int = maxi(int(w / 36.0), 4)
    var long := w / count
    for k in range(count + 1):
        draw_rect(Rect2(long * k - 5.0, deck + 2.0, 10.0, 50.0), Color("#8c7a94"))
        draw_rect(Rect2(long * k + 1.0, deck + 2.0, 4.0, 50.0), Color("#6b5b78"))
    for k in range(count):
        var arch := PackedVector2Array([Vector2(long * k, deck), Vector2(long * (k + 1), deck), Vector2(long * (k + 1), deck + 22.0)])
        for step in range(13):
            arch.append(Vector2(long * (k + 0.5), deck + 22.0) + Vector2(cos(PI * step / 12.0) * (long * 0.5 - 5.0), -sin(PI * step / 12.0) * 16.0))
        arch.append(Vector2(long * k, deck + 22.0))
        draw_colored_polygon(arch, Color("#8c7a94"))
    draw_rect(Rect2(0, deck - 2.0, w, 5.0), Color("#b5a3bd"))
    draw_line(Vector2(0, deck - 2.0), Vector2(w, deck - 2.0), Color("#4a3a5c"), 1.4)
    # The train, going right.
    for k in range(3):
        var car := _at(w * 0.69 - 46.0 - k * 33.0, deck - 3.0)
        var color := Color(["#d8413f", "#3f8fd8", "#4fa848"][k])
        draw_line(car * Vector2(12, -4), car * Vector2(20, -4), Color("#23203a"), 2.0)
        _hard(car, [[-14, -3], [-14, -18], [14, -18], [14, -3]], color, 1.1)
        _hard(car, [[-16, -18], [-13, -21.5], [13, -21.5], [16, -18]], color.darkened(0.35), 0.9)
        for x in [-9, 0, 9]:
            draw_rect(Rect2(car * Vector2(x - 3, -15.5), Vector2(6, 6)), Color("#fff3b0"))
        for x in [-8, 8]:
            _ball(car * Vector2(x, -2), 3.2, Color("#4a3a5c"))
    var engine := _at(w * 0.69, deck - 3.0)
    for puff in [[16, -37, 5.0], [8, -43, 6.5], [-4, -47, 8.0], [-20, -49, 9.5]]:
        draw_circle(engine * Vector2(puff[0], puff[1]), puff[2], Color(1, 1, 1, 0.88), true, -1.0, true)
    _hard(engine, [[-27, -4], [-27, -27], [-9, -27], [-9, -4]], Color("#2f4f9c"), 1.2)
    _hard(engine, [[-30, -27], [-28, -31], [-8, -31], [-6, -27]], Color("#d8413f"), 1.0)
    draw_rect(Rect2(engine * Vector2(-23, -23), Vector2(10, 8)), Color("#fff3b0"))
    _soft(engine, [[-9, -20], [0, -20.5], [18, -20], [22, -12], [18, -4], [0, -4], [-9, -4]], Color("#3f6fc9"), 1.2)
    for x in [0, 9]:
        draw_line(engine * Vector2(x, -20), engine * Vector2(x, -5), Color("#ffd35c"), 2.0)
    _hard(engine, [[12, -20], [10, -33], [20, -33], [18, -20]], Color("#23305c"), 1.0)
    _ball(engine * Vector2(4, -22), 4.0, Color("#ffd35c"))
    _hard(engine, [[19, -5], [31, 1], [17, 1]], Color("#d8413f"), 1.0)
    _ball(engine * Vector2(23, -13), 2.8, Color("#fff3b0"))
    for wheel in [[-19, 5.6], [-5, 4.4], [6, 4.4], [16, 4.0]]:
        _ball(engine * Vector2(wheel[0], -wheel[1] + 2.0), wheel[1], Color("#d8413f"))


func _manor() -> void:
    _stars(34, 60.0)
    var moon := Vector2(w * 0.66, 34)
    _light(moon, 62.0, Color("#ffe9b0", 0.6))
    draw_circle(moon, 27.0, Color("#ffedb8"), true, -1.0, true)
    for spot in [[-12, -9, 4.0], [10, -14, 3.0], [14, 8, 4.6], [-15, 10, 3.0]]:
        draw_circle(moon + Vector2(spot[0], spot[1]), spot[2], Color("#f0d48f"), true, -1.0, true)
    for strip in [[0.22, 52, 70], [0.86, 47, 66]]:
        _soft(_at(w * strip[0], strip[1]), [[-strip[2], 1], [-strip[2] * 0.4, -3], [strip[2] * 0.5, -2.5], [strip[2], 1], [0, 3]], Color("#8a4f9c", 0.75), 0.0)
    _hills(80.0, 10.0, Color("#3a2066"), 48.0, 3.6)
    # The house.
    var dark := Color("#24133f")
    var house := _at(w * 0.66, 78)
    _hard(house, [[-25, 0], [-25, -28], [25, -28], [25, 0]], dark, 0.0)
    _hard(house, [[-29, -27], [-20, -42], [20, -42], [29, -27]], Color("#4b2880"), 0.9)
    for tower in [[-22, 50, 8.0], [20, 60, 9.0]]:
        var x: float = tower[0]
        var tall: float = tower[1]
        var half: float = tower[2]
        _hard(house, [[x - half, 0], [x - half, -tall + 12], [x + half, -tall + 12], [x + half, 0]], dark.lightened(0.06), 0.0)
        _hard(house, [[x - half - 3, -tall + 12], [x, -tall - 8], [x + half + 3, -tall + 12]], Color("#5c3399"), 0.9)
        draw_circle(house * Vector2(x, -tall + 21), 3.6, Color("#ffd35c"), true, -1.0, true)
    for window in [[-7, -20], [4, -20], [-22, -18], [20, -24]]:
        _light(house * Vector2(window[0] + 2, window[1] + 4), 9.0, Color("#ffb84a", 0.5))
        draw_rect(Rect2(house * Vector2(window[0] - 1, window[1]), Vector2(6, 8)), Color("#ffd35c"))
        draw_line(house * Vector2(window[0] + 2, window[1]), house * Vector2(window[0] + 2, window[1] + 8), dark, 0.9)
    _soft(house, [[-5, 0], [-5, -7], [0, -10], [5, -7], [5, 0]], Color("#ff9f43"), 0.8)
    for bat in [[0.45, 24, 1.3, 0.1], [0.53, 13, 0.9, -0.1], [0.87, 22, 1.1, -0.15], [0.39, 42, 0.8, 0.1]]:
        _bat(_at(w * bat[0], bat[1], bat[2], bat[3]))
    _hills(88.0, 6.0, Color("#2c1752"), 34.0, 1.2)
    for tree in [[0.385, 1.0], [0.93, -1.0]]:
        var foot := Vector2(w * tree[0], 88)
        for branch in [[[0, 4], [0, -24], 4.4], [[0, -20], [tree[1] * 9, -38], 2.6], [[0, -23], [tree[1] * -8, -40], 2.6], [[tree[1] * 5, -30], [tree[1] * 15, -33], 1.6], [[tree[1] * -5, -33], [tree[1] * -14, -35], 1.6]]:
            draw_line(foot + _point(branch[0]), foot + _point(branch[1]), Color("#1a0d33"), branch[2], true)
    for pumpkin in [[0.43, 93, 1.0], [0.82, 91, 1.25], [0.89, 96, 0.85], [0.06, 94, 1.1]]:
        _pumpkin(_at(w * pumpkin[0], pumpkin[1], pumpkin[2]))


func _bat(place: Transform2D) -> void:
    _hard(place, [[0, 3], [-3, 1], [-7, 3], [-10, 0], [-15, 1], [-11, -5], [-4, -3], [-2.4, -6], [-1, -3.6], [1, -3.6], [2.4, -6], [4, -3], [11, -5], [15, 1], [10, 0], [7, 3], [3, 1]], Color("#1a0d33"), 0.0)


func _pumpkin(place: Transform2D) -> void:
    _light(place * Vector2(0, 0), 17.0 * place.get_scale().x, Color("#ffb84a", 0.45))
    _hard(place, [[-1.6, -8], [-0.6, -13], [2.6, -13], [1.6, -8]], Color("#4fa848"), 0.7)
    for side in [-1.0, 1.0]:
        _soft(place * Transform2D(0.0, Vector2(side, 1), 0.0, Vector2.ZERO), [[2, -8], [9, -7], [11, 0], [8, 7], [2, 8]], Color("#e8742a"), 0.9)
    _soft(place, [[0, -9], [5, -7], [6, 0], [4, 8], [-4, 8], [-6, 0], [-5, -7]], Color("#ff9f43"), 0.9)
    for side in [-1.0, 1.0]:
        _hard(place * Transform2D(0.0, Vector2(side, 1), 0.0, Vector2.ZERO), [[2, -1], [6, -1], [4.4, -5]], Color("#fff3a0"), 0.5)
    _hard(place, [[-6, 1.5], [-3, 2.8], [0, 1.8], [3, 2.8], [6, 1.5], [3, 5.6], [-3, 5.6]], Color("#fff3a0"), 0.5)


# ---- earned ----
func _explorer() -> void:
    _stars(26, 34.0)
    _light(Vector2(w * 0.5, 70), 78.0, Color("#ffe0a0", 0.7))
    for peak in [[0.06, 46, 48], [0.92, 48, 52], [0.40, 42, 46], [0.63, 58, 60]]:
        _peak(w * peak[0], 80, peak[1], peak[2], Color("#4a78a0"), 0.35)
    _hills(80.0, 8.0, Color("#3f8f6b"), 44.0, 0.8)
    for k in range(int(w / 17.0)):
        if absf(6.0 + k * 17.0 - w * 0.60) > 34.0:
            _pine(6.0 + k * 17.0, 82.0 + k * 5 % 4, 22.0 + k * 7 % 4 * 4.0, Color("#1f6650"))
    _hills(88.0, 5.0, Color("#54ad68"), 40.0, 2.4)
    # A tent beside a campfire, with a flag.
    var tent := _at(w * 0.57, 84)
    draw_line(tent * Vector2(-2, -32), tent * Vector2(-2, -47), Color("#5c3416"), 1.6)
    _hard(tent, [[-2, -47], [13, -43], [-2, -39]], Color("#ffd84a"), 0.8)
    _hard(tent, [[-2, -34], [22, -30], [34, 0], [20, 0]], Color("#c9552f"), 1.2)
    _hard(tent, [[-2, -34], [20, 0], [-26, 0]], Color("#ff8a4a"), 1.2)
    _hard(tent, [[-2, -26], [7, 0], [-11, 0]], Color("#5c2416"), 0.8)
    _hard(tent, [[-2, -26], [-11, 0], [-15, 0]], Color("#ffc08a"), 0.7)
    var fire := Vector2(w * 0.57 + 52.0, 80)
    _light(fire, 34.0, Color("#ffb84a", 0.8))
    for turn in [-0.35, 0.35]:
        draw_line(fire + Vector2(-9, 5).rotated(turn * 0.4), fire + Vector2(9, 5).rotated(turn), Color("#5c3416"), 3.4, true)
    _mark("flame", fire + Vector2(0, -5), 11.0, Color("#ff8a2b"))


func _legend() -> void:
    _stars(22, 40.0)
    for k in range(int(w / 26.0) + 1):
        _tree(k * 26.0 + 4.0, 84.0, 44.0 + k * 7 % 4 * 5.0, Color("#3a1c52"), Color("#6b3a80"))
    var at := Vector2(w * 0.63, 60)
    # Light falls on a sword in a stone.
    for side in [-1.0, 1.0]:
        for beam in [[12.0, 46.0], [6.0, 26.0]]:
            draw_polygon(PackedVector2Array([Vector2(at.x, 0), Vector2(at.x + side * beam[0], 0), Vector2(at.x + side * beam[1], 88), Vector2(at.x, 88)]), PackedColorArray([Color("#fff3c9", 0.50), Color("#fff3c9", 0.0), Color("#fff3c9", 0.0), Color("#fff3c9", 0.22)]))
    _light(Vector2(at.x, 34), 46.0, Color("#fff0b8", 0.7))
    _hills(86.0, 6.0, Color("#5c9e6b"), 36.0, 1.0)
    _hard(_at(at.x, at.y), [[-3.6, 2], [-3.6, -32], [3.6, -32], [3.6, 2]], Color("#d3e6f5"), 1.1)
    _hard(_at(at.x, at.y), [[0, 2], [0, -32], [3.6, -32], [3.6, 2]], Color("#8fb0d0"), 0.0)
    _hard(_at(at.x, at.y), [[-2.2, -36], [-2.2, -46], [2.2, -46], [2.2, -36]], Color("#8a3f9c"), 0.9)
    _soft(_at(at.x, at.y - 34.0), [[-15, -3], [-8, -2.6], [0, -3.4], [8, -2.6], [15, -3], [14, 2], [0, 3], [-14, 2]], Color("#ffd35c"), 1.1)
    _ball(at + Vector2(0, -49), 4.4, Color("#ffd35c"))
    _jewel(at + Vector2(0, -34), 3.2, Color("#4fd8ff"))
    _hard(_at(at.x, at.y), [[-30, 30], [-26, 12], [-14, 3], [0, 0], [13, 4], [25, 11], [31, 30]], Color("#9a93b5"), 1.3)
    _hard(_at(at.x, at.y), [[-26, 12], [-14, 3], [0, 0], [-6, 11]], Color("#c9c3dc"), 0.0)
    _hard(_at(at.x, at.y), [[13, 4], [25, 11], [31, 30], [14, 30], [9, 14]], Color("#736b94"), 0.0)
    _soft(_at(at.x - 18.0, at.y + 13.0), [[-9, 2], [-5, -4], [2, -4], [9, 1], [2, 4]], Color("#6fc257"), 0.6)
    for flower in [[0.40, 88, "#ff9dcb"], [0.46, 93, "#ffffff"], [0.84, 88, "#ffe08a"], [0.90, 94, "#ff9dcb"], [0.95, 87, "#ffffff"], [0.05, 92, "#ff9dcb"], [0.25, 95, "#ffe08a"]]:
        _flower(Vector2(w * flower[0], flower[1]), 4.6, Color(str(flower[2])))
    for k in range(9):
        Marks.draw_mark(self, "sparkle", at + Vector2(-26.0 + fposmod(k * 23.0, 60.0), -50.0 + k * 6.0), 2.2 + k % 3, Color("#fff8d8", 0.95))


func _bronze_master() -> void:
    _emblem_room(Color("#ffc08a"), ["#e8a05c", "#c9713a", "#fff0d8"])
    var at := Vector2(w * 0.64, 42)
    _laurel(at, 37.0, Color("#d9903f"))
    for side in [-1.0, 1.0]:
        var place := _at(at.x, at.y, 1.0, side * 0.85)
        _hard(place, [[-2, 34], [-2, -30], [0, -37], [2, -30], [2, 34]], Color("#f0d8c0"), 1.0)
        _hard(place, [[-7, 22], [7, 22], [7, 25.5], [-7, 25.5]], Color("#8a4a1c"), 0.8)
    _shield(at, 1.0, Color("#8a4a1c"), Color("#e8a05c"))
    _shield(at, 0.78, Color("#f5c48f"), Color("#b5692f"))
    _mark("star", at + Vector2(0, -1), 14.0, Color("#ffe0b8"))


func _shield(at: Vector2, grow: float, rim: Color, color: Color) -> void:
    var points := [[0, -29], [12, -25], [25, -24], [25, -2], [17, 17], [0, 30], [-17, 17], [-25, -2], [-25, -24], [-12, -25]]
    _hard(_at(at.x, at.y, grow * 1.07), points, rim, 1.2)
    _hard(_at(at.x, at.y, grow), points, color, 0.0)


# Light, flags and a floor, behind a prize.
func _emblem_room(light: Color, flags: Array) -> void:
    _light(Vector2(w * 0.64, 42), 84.0, Color(light, 0.65))
    _rays(Vector2(w * 0.64, 42), 18, 130.0, Color(light, 0.38))
    _bunting(Vector2(-4, 4), Vector2(w * 0.36, 4), 8.0, flags)
    _bunting(Vector2(w * 0.36, 4), Vector2(w + 4, 4), 3.0, flags)
    draw_polygon(PackedVector2Array([Vector2(0, 84), Vector2(w, 84), Vector2(w, 100), Vector2(0, 100)]), PackedColorArray([Color(light, 0.30), Color(light, 0.30), Color(light, 0.05), Color(light, 0.05)]))
    draw_line(Vector2(0, 84), Vector2(w, 84), Color(light, 0.6), 1.2)


func _diamond_master() -> void:
    var at := Vector2(w * 0.64, 38)
    _light(at, 90.0, Color("#b8f5ff", 0.75))
    _rays(at, 20, 190.0, Color("#d9fbff", 0.45))
    for gem in [[0.03, 34, -0.2], [0.10, 24, 0.15], [0.37, 26, -0.25], [0.42, 36, 0.05], [0.48, 20, 0.3], [0.80, 24, -0.3], [0.86, 38, 0.0], [0.92, 28, 0.25], [0.98, 34, -0.05]]:
        _crystal(w * gem[0], 101, gem[1], Color("#4fb8e8") if int(gem[1]) % 4 else Color("#7a9cf5"), gem[2])
    var place := _at(at.x, at.y, 1.0)
    _hard(place, [[-20, -27], [20, -27], [36, -10], [0, 32], [-36, -10]], Color("#5fd0f5"), 1.6)
    _hard(place, [[-20, -27], [-13, -10], [-36, -10]], Color("#a8efff"), 0.0)
    _hard(place, [[-20, -27], [0, -27], [-13, -10]], Color("#e6fcff"), 0.0)
    _hard(place, [[0, -27], [13, -10], [-13, -10]], Color("#8fe3fa"), 0.0)
    _hard(place, [[0, -27], [20, -27], [13, -10]], Color("#c9f7ff"), 0.0)
    _hard(place, [[20, -27], [36, -10], [13, -10]], Color("#4fb8e8"), 0.0)
    _hard(place, [[-36, -10], [-13, -10], [0, 32]], Color("#7adcf7"), 0.0)
    _hard(place, [[-13, -10], [13, -10], [0, 32]], Color("#b8f3ff"), 0.0)
    _hard(place, [[13, -10], [36, -10], [0, 32]], Color("#3a9bd9"), 0.0)
    for glint in [[-26, -22, 8.0], [24, 8, 6.0], [34, -27, 5.0], [-36, 16, 5.0], [58, -2, 4.0], [-60, -14, 4.0]]:
        Marks.draw_mark(self, "sparkle", at + Vector2(glint[0], glint[1]), glint[2], Color.WHITE)


func _champion() -> void:
    var at := Vector2(w * 0.64, 37)
    for beam in [[0.36, 0.0], [0.50, 0.3], [0.78, 0.7], [0.94, 1.0]]:
        draw_polygon(PackedVector2Array([Vector2(w * beam[0] - 3, 0), Vector2(w * beam[0] + 3, 0), at + Vector2(-24.0 + 56.0 * beam[1], 34), at + Vector2(-36.0 + 56.0 * beam[1], 34)]), PackedColorArray([Color("#fff6c9", 0.75), Color("#fff6c9", 0.75), Color("#fff6c9", 0.05), Color("#fff6c9", 0.05)]))
    _light(at, 70.0, Color("#ffe27a", 0.7))
    var colors := ["#ff5f6d", "#4fc3ff", "#ffe14a", "#6fe08a", "#d18cff"]
    for k in range(46):
        var spot := Vector2(_spread(k, 47.0), _down(k, 78.0))
        _hard(_at(spot.x, spot.y, 1.0, k * 1.3), [[-2.4, -1.1], [2.4, -1.1], [2.4, 1.1], [-2.4, 1.1]], Color(str(colors[k % 5])), 0.0)
    # Steps for first, second and third place.
    for step in [[-31, 14, "#c9d3e0", "2"], [31, 18, "#e0955c", "3"], [0, 6, "#ffd84a", "1"]]:
        var left: float = at.x + step[0] - 16.0
        var top: float = at.y + 20.0 + step[1]
        draw_rect(Rect2(left, top, 32, 60), Color(str(step[2])).darkened(0.16))
        draw_rect(Rect2(left, top, 32, 4.5), Color(str(step[2])).lightened(0.35))
        draw_rect(Rect2(left, top, 32, 60), Color("#3b1a08"), false, 1.2)
    _laurel(at, 33.0, Color("#f0b53a"))
    _trophy(at + Vector2(0, 2), 1.08)
    # The crowd.
    for row in range(2):
        for k in range(int(w / 13.0) + 2):
            var spot := Vector2(k * 13.0 - 3.0 + row * 6.0, 92.0 + row * 7.0 + k * 5 % 4)
            var shade := Color("#5c2f12") if row == 0 else Color("#331706")
            if (k + row) % 3 == 0:
                for side in [-1.0, 1.0]:
                    draw_line(spot + Vector2(side * 4, 4), spot + Vector2(side * 7, -8), shade, 2.6, true)
            draw_circle(spot, 4.6, shade, true, -1.0, true)
            draw_rect(Rect2(spot + Vector2(-6, 4), Vector2(12, 12)), shade)


func _achievement_hunter() -> void:
    for cloud in [[0.12, 24, 0.8], [0.44, 34, 0.7], [0.90, 34, 0.8]]:
        _puff(Vector2(w * cloud[0], cloud[1]), cloud[2], Color("#ffffff"))
    _hills(78.0, 10.0, Color("#7ac98a"), 48.0, 2.0)
    for k in range(int(w / 20.0) + 1):
        _tree(4.0 + k * 20.0, 80.0 + k % 2 * 3.0, 24.0 + k * 7 % 4 * 3.0, Color("#6b4423"), Color("#3f9e5c") if k % 2 else Color("#5cb85c"))
    _bunting(Vector2(-4, 3), Vector2(w * 0.5, 3), 7.0, ["#9c5fe0", "#ffd84a", "#4fc3ff"])
    _bunting(Vector2(w * 0.5, 3), Vector2(w + 4, 3), 7.0, ["#ffd84a", "#4fc3ff", "#9c5fe0"])
    _hills(88.0, 5.0, Color("#6fc257"), 38.0, 0.4)
    # Targets full of arrows.
    for target in [[0.43, 60, 0.50], [0.86, 60, 0.58], [0.64, 46, 1.0]]:
        var at := Vector2(w * target[0], target[1])
        var grow: float = target[2]
        for side in [-1.0, 1.0]:
            draw_line(at + Vector2(0, -20) * grow, at + Vector2(side * 24, 46) * grow, Color("#5c3416"), 5.0 * grow, true)
            draw_line(at + Vector2(0, -20) * grow, at + Vector2(side * 24, 46) * grow, Color("#b5773a"), 3.2 * grow, true)
        draw_circle(at, 32.0 * grow + 1.2, Color("#4a2a14"), true, -1.0, true)
        for ring in [[32, "#fff6e0"], [26, "#4fa8e8"], [19.5, "#fff6e0"], [13, "#ef4f5c"], [6, "#ffd84a"]]:
            draw_circle(at, ring[0] * grow, Color(str(ring[1])), true, -1.0, true)
    for arrow in [[0.64, 46, 1.0, 0.45, 0, 0], [0.64, 46, 1.0, 0.62, -9, 6], [0.64, 46, 1.0, 0.35, 8, -7], [0.43, 60, 0.6, 0.5, 1, 1], [0.86, 60, 0.6, 0.5, -3, 2]]:
        var tip := Vector2(w * arrow[0] + arrow[4], arrow[1] + arrow[5])
        var place := _at(tip.x, tip.y, arrow[2], -arrow[3])
        draw_line(place * Vector2(0, 0), place * Vector2(31, 0), Color("#4a2a14"), 2.4 * arrow[2], true)
        draw_line(place * Vector2(0, 0), place * Vector2(31, 0), Color("#f0c98a"), 1.2 * arrow[2], true)
        for side in [-1.0, 1.0]:
            _hard(place * Transform2D(0.0, Vector2(1, side), 0.0, Vector2.ZERO), [[23, 0.6], [27, 5.4], [35, 5.4], [32, 0.6]], Color("#9c5fe0"), 0.7)
    for flower in [[0.04, 94, "#ffe08a"], [0.30, 95, "#ffffff"], [0.52, 92, "#ffe08a"], [0.76, 94, "#ff9dcb"], [0.95, 92, "#ffffff"]]:
        _flower(Vector2(w * flower[0], flower[1]), 4.4, Color(str(flower[2])))


func _achievement_legend() -> void:
    var at := Vector2(w * 0.64, 34)
    _light(at, 92.0, Color("#fff6c0", 0.9))
    _rays(at, 22, 170.0, Color("#fffbe0", 0.45))
    # A hall of columns.
    for x in [0.03, 0.16, 0.36, 0.45, 0.83, 0.92, 1.0]:
        var place := _at(w * x, 0)
        _hard(place, [[-6, 12], [6, 12], [6, 84], [-6, 84]], Color("#f0c27a"), 1.0)
        _hard(place, [[1.5, 12], [6, 12], [6, 84], [1.5, 84]], Color("#c98f4a"), 0.0)
        draw_line(place * Vector2(-2.6, 14), place * Vector2(-2.6, 82), Color("#fff0c4"), 1.1)
        for y in [9, 80]:
            _hard(place, [[-9, y], [9, y], [9, y + 5], [-9, y + 5]], Color("#ffdf9a"), 0.9)
    _hard(_at(0, 0), [[-2, -2], [w + 2, -2], [w + 2, 9], [-2, 9]], Color("#d9a052"), 1.0)
    for k in range(int(w / 14.0) + 1):
        draw_circle(Vector2(k * 14.0 + 4.0, 4.4), 1.8, Color("#fff0c4"), true, -1.0, true)
    draw_polygon(PackedVector2Array([Vector2(0, 85), Vector2(w, 85), Vector2(w, 100), Vector2(0, 100)]), PackedColorArray([Color("#b5733a"), Color("#b5733a"), Color("#6b3a18"), Color("#6b3a18")]))
    for k in range(3):
        draw_rect(Rect2(at.x - 22.0 - k * 9.0, 72.0 + k * 5.0, 44.0 + k * 18.0, 30.0), Color(["#ffe9b0", "#f5c878", "#dba050"][k]))
        draw_rect(Rect2(at.x - 22.0 - k * 9.0, 72.0 + k * 5.0, 44.0 + k * 18.0, 30.0), Color("#7a4a1c"), false, 0.9)
    # Wings, then a shining star.
    for side in [-1.0, 1.0]:
        var place := Transform2D(0.0, Vector2(side, 1), 0.0, at)
        for feather in [[16, "#ffe9b0", 40], [8, "#fff3cf", 45], [0, "#ffffff", 47]]:
            var down: float = feather[0]
            var out: float = feather[2]
            _soft(place, [[10, down - 4], [out * 0.6, down - 15], [out, down - 24], [out * 0.85, down - 8], [out * 0.5, down + 3], [10, down + 6]], Color(str(feather[1])), 0.9)
    _mark("star", at, 27.0, Color("#ffc93a"))
    _mark("star", at, 17.0, Color("#fff0a0"))
    for glint in [[-34, 12, 5.0], [38, 16, 6.0], [0, -28, 4.0], [58, -10, 4.0], [-56, -6, 4.0]]:
        Marks.draw_mark(self, "sparkle", at + Vector2(glint[0], glint[1]), glint[2], Color.WHITE)


func _sky_kingdom() -> void:
    var island := Vector2(w * 0.64, 57.0)
    if _on("back"):
        _light(Vector2(w * 0.40, 12), 60.0, Color("#fffbe0", 0.9))
        var bands := ["#ff8f9c", "#ffc27a", "#fff08a", "#98e8a8", "#8fd0ff", "#c9a8ff"]
        for k in range(6):
            draw_arc(Vector2(w * 0.64, 92), 86.0 - k * 3.2, PI, TAU, 48, Color(str(bands[k]), 0.7), 3.4, true)
    if _on("live"):
        for k in range(4):
            var long := w + 80.0
            _puff(Vector2(fposmod(k * long * 0.27 + time * (2.4 + k * 0.5), long) - 40.0, [20.0, 46.0, 12.0, 62.0][k]), [0.8, 1.0, 0.6, 0.9][k], Color("#f2f8ff"))
        for k in range(3):
            var flap := sin(time * 4.0 + k * 1.4)
            var at := Vector2(fposmod(time * 7.0 + k * 13.0, w + 60.0) - 30.0, 24.0 + absf(k - 1.0) * 5.0 + sin(time + k) * 2.0)
            draw_polyline(PackedVector2Array([at + Vector2(-5, -2.0 - flap * 2.0), at, at + Vector2(5, -2.0 - flap * 2.0)]), Color("#3a4f9c"), 1.2, true)
        # Everything on the island rises and falls together.
        _castle_island(_at(island.x, island.y + sin(time * 0.9) * 1.6, 0.92))
        _small_island(_at(w * 0.40, 46.0 + sin(time * 0.8 + 2.0) * 2.0, 0.8), Color("#ff9dcb"))
        _small_island(_at(w * 0.90, 50.0 + sin(time * 0.7 + 4.0) * 2.2, 0.9), Color("#ffd84a"))
        _cloud_floor(92.0, Color("#e0eeff"), 6.0, sin(time * 0.25) * 8.0)
    if _on("front"):
        _cloud_floor(101.0, Color("#ffffff"), 0.0)


func _castle_island(place: Transform2D) -> void:
    _soft(place, [[-40, 2], [40, 2], [28, 14], [14, 22], [4, 36], [-8, 24], [-26, 15]], Color("#9a7a9c"), 1.2)
    # A waterfall. Its light lines fall.
    var top: Vector2 = place * Vector2(19, 4)
    draw_polygon(PackedVector2Array([top, top + Vector2(9, 0), top + Vector2(11, 44), top + Vector2(-2, 44)]), PackedColorArray([Color("#c9f3ff"), Color("#c9f3ff"), Color("#c9f3ff", 0.1), Color("#c9f3ff", 0.1)]))
    for k in range(6):
        var fall := fposmod(time * 0.6 + k * 0.37, 1.0)
        var x := 1.5 + k % 3 * 2.8
        draw_line(top + Vector2(x, fall * 34.0), top + Vector2(x, fall * 34.0 + 7.0), Color(1, 1, 1, 0.9 * (1.0 - fall)), 1.3, true)
    _soft(place, [[-43, 2], [-30, -3], [0, -5], [30, -3], [43, 2], [30, 7], [0, 8], [-30, 7]], Color("#7ad65c"), 1.0)
    for tower in [[-20, 24, 6.0, "#ff8fb8"], [20, 26, 6.0, "#ff8fb8"], [-9, 34, 6.5, "#a77bff"], [10, 32, 6.0, "#a77bff"]]:
        _tower(place, tower[0], tower[1], tower[2], Color(str(tower[3])))
    _hard(place, [[-24, -1], [-24, -15], [-20, -15], [-20, -12], [-15, -12], [-15, -15], [15, -15], [15, -12], [20, -12], [20, -15], [24, -15], [24, -1]], Color("#fff3e6"), 1.0)
    _tower(place, 0, 40, 7.5, Color("#5f9cf5"))
    _soft(place, [[-4, 0], [-4, -8], [0, -11.5], [4, -8], [4, 0]], Color("#8a5a3c"), 0.9)
    for x in [-34, 33]:
        var foot: Vector2 = place * Vector2(x, 1)
        _tree(foot.x, foot.y, 13.0, Color("#7a4a2a"), Color("#4fb868"))


func _tower(place: Transform2D, x: float, tall: float, half: float, roof: Color) -> void:
    _hard(place, [[x - half, -1], [x - half, -tall], [x + half, -tall], [x + half, -1]], Color("#fffaf0"), 1.0)
    _hard(place, [[x + half * 0.3, -1], [x + half * 0.3, -tall], [x + half, -tall], [x + half, -1]], Color("#dcd3f0"), 0.0)
    _hard(place, [[x - half - 2, -tall], [x, -tall - 15], [x + half + 2, -tall]], roof, 1.0)
    draw_circle(place * Vector2(x, -tall + 6), 1.9, Color("#5f6bb8"), true, -1.0, true)


func _small_island(place: Transform2D, color: Color) -> void:
    _soft(place, [[-18, 1], [18, 1], [9, 10], [1, 18], [-8, 11]], Color("#9a7a9c"), 1.0)
    _soft(place, [[-20, 1], [-10, -3], [10, -3], [20, 1], [10, 5], [-10, 5]], Color("#7ad65c"), 0.9)
    var foot: Vector2 = place * Vector2(-4, 0)
    _tree(foot.x, foot.y, 17.0, Color("#7a4a2a"), Color("#ff9dcb") if color == Color("#ff9dcb") else Color("#5cc273"))
    _flower(place * Vector2(10, 0), 3.2, color)


# ---- premium ----
func _supporter() -> void:
    if _on("back"):
        _stars(40, 50.0)
        _light(Vector2(w * 0.64, 70), 86.0, Color("#ffd0a8", 0.65))
        for peak in [[0.10, 26, 60], [0.42, 22, 56], [0.94, 30, 64], [0.70, 18, 60]]:
            _peak(w * peak[0], 70, peak[1], peak[2], Color("#6b3580"))
        draw_polygon(PackedVector2Array([Vector2(0, 70), Vector2(w, 70), Vector2(w, 100), Vector2(0, 100)]), PackedColorArray([Color("#e0789c"), Color("#e0789c"), Color("#3a1d66"), Color("#3a1d66")]))
    if _on("live"):
        for k in range(int(w / 15.0)):
            var bright := _pulse(3.6, k * 0.31)
            var at := Vector2(_spread(k, 43.0), 74.0 + fposmod(k * 7.3, 22.0))
            draw_line(at - Vector2(6, 0), at + Vector2(6, 0), Color("#ffe3b0", 0.2 + 0.5 * bright), 1.3, true)
        # Heart lanterns rise into the night. The three big ones stay in view.
        for k in range(12):
            var rise := fposmod(time * (0.035 + 0.006 * (k % 3)) + k * 0.083, 1.0)
            var small := 4.0 + k % 4
            _heart_lantern(Vector2(_spread(k, 71.0) + sin(time * 0.7 + k) * 4.0, 78.0 - rise * 88.0), small, Color(["#ff8fb0", "#ffb86b", "#ff7a8a"][k % 3]), sin(rise * PI))
        for big in [[0.46, 38, 11.0, "#ffa85c", 0.0], [0.82, 42, 12.0, "#ff8fc0", 2.0], [0.64, 33, 19.0, "#ff6b8f", 4.0]]:
            _heart_lantern(Vector2(w * big[0] + sin(time * 0.6 + big[4]) * 2.0, big[1] + sin(time * 0.9 + big[4]) * 2.4), big[2], Color(str(big[3])), 1.0)
    if _on("front"):
        for side in [[0.0, 1.0], [w, -1.0]]:
            var place := Transform2D(0.0, Vector2(side[1], 1), 0.0, Vector2(side[0], 0))
            for reed in [[6, 62], [12, 52], [18, 66], [25, 74], [32, 70]]:
                draw_line(place * Vector2(reed[0], 102), place * Vector2(reed[0] + 5, reed[1] + 6), Color("#24104a"), 1.5, true)
                draw_line(place * Vector2(reed[0] + 4.4, reed[1] + 12), place * Vector2(reed[0] + 5.4, reed[1]), Color("#3a1d66"), 3.2, true)


func _heart_lantern(at: Vector2, r: float, color: Color, seen: float) -> void:
    if seen < 0.02:
        return
    _light(at, r * 2.3, Color(color.lightened(0.3), 0.60 * seen))
    Marks.draw_mark(self, "heart", at, r + 0.9, Color(color.darkened(0.5), seen))
    Marks.draw_mark(self, "heart", at, r, Color(color, seen))
    Marks.draw_mark(self, "heart", at + Vector2(0, r * 0.15), r * 0.55, Color(Color("#fff0a8"), (0.65 + 0.3 * _pulse(3.0, r * 0.1)) * seen))
    draw_line(at + Vector2(0, r * 1.05), at + Vector2(0, r * 1.5), Color("#ffd35c", seen), 1.0, true)
    draw_circle(at + Vector2(0, r * 1.6), r * 0.13 + 0.4, Color("#ffe9a8", seen), true, -1.0, true)


func _dragon() -> void:
    var at := Vector2(w * 0.66, 58)
    if _on("back"):
        _light(Vector2(at.x, 66), 104.0, Color("#ffb84a", 0.65))
        # The cave.
        for k in range(int(w / 20.0) + 2):
            var long := 12.0 + k * 11 % 5 * 4.0
            _hard(_at(k * 20.0 - 6.0, -2), [[-12, 0], [12, 0], [5, long * 0.5], [0, long], [-4, long * 0.6]], Color("#2c1540"), 0.0)
        for gem in [[0.35, 26, -0.15, "#a66cff"], [0.39, 18, 0.2, "#4fd8ff"], [0.95, 34, 0.1, "#a66cff"], [0.985, 24, -0.2, "#ff6bb5"], [0.03, 30, 0.1, "#4fd8ff"], [0.09, 20, 0.3, "#a66cff"]]:
            _light(Vector2(w * gem[0], 74), 26.0, Color(Color(str(gem[3])), 0.4))
            _crystal(w * gem[0], 88, gem[1], Color(str(gem[3])), gem[2])
        _gold_pile(86.0, 14.0, Color("#b5741c"))
    if _on("live"):
        var breathe := sin(time * 1.4)
        var flap := sin(time * 1.1) * 0.07
        # The far wing, tail, body, near wing, then the head.
        for wing in [[_at(at.x + 12.0, at.y - 12.0, 0.92, 0.22 - flap), Color("#4a2590")], [_at(at.x + 4.0, at.y - 8.0, 1.0, flap), Color("#7440d8")]]:
            var place: Transform2D = wing[0]
            if wing[1] == Color("#7440d8"):
                _dragon_body(at, breathe)
            _hard(place, [[-5, 6], [0, -20], [12, -42], [19, -31], [32, -36], [35, -24], [48, -24], [45, -13], [54, -6], [36, 0], [16, 8]], wing[1], 1.3)
            for bone in [[12, -42], [32, -36], [48, -24], [54, -6]]:
                draw_line(place * Vector2(0, 2), place * Vector2(bone[0], bone[1]), Color("#c79bff") if wing[1] == Color("#7440d8") else Color("#7440d8"), 1.5, true)
        _dragon_head(_at(at.x - 35.0, at.y - 24.0 + breathe * 0.8, 1.55, 0.03 * sin(time * 0.9)))
        for k in range(14):
            var glint := maxf(_pulse(4.2, k * 0.271) * 1.6 - 0.6, 0.0)
            Marks.draw_mark(self, "sparkle", Vector2(_spread(k, 53.0), 74.0 + fposmod(k * 5.7, 10.0)), 5.0 * glint, Color("#fffbe0", glint))
    if _on("front"):
        _gold_pile(98.0, 9.0, Color("#e8a52e"))


func _gold_pile(y: float, rise: float, color: Color) -> void:
    _hills(y, rise, color, 34.0, y)
    for k in range(int(w / 7.0)):
        var x := 3.0 + k * 7.0
        var top: float = y - rise * (0.5 + 0.5 * sin(x / 34.0 + y))
        var spot := Vector2(x, top + 2.0 + k * 11 % 7)
        _soft(_at(spot.x, spot.y, 1.0, sin(k * 2.0) * 0.4), [[-4.4, 0], [0, -2.5], [4.4, 0], [0, 2.5]], Color("#ffd84a") if k % 3 else Color("#fff0a0"), 0.7)
    for k in range(int(w / 46.0)):
        var x := 22.0 + k * 46.0
        _jewel(Vector2(x, y - rise * (0.5 + 0.5 * sin(x / 34.0 + y)) + 3.0), 4.2, Color(["#ff4f7d", "#4fd8ff", "#6fe08a"][k % 3]))


func _dragon_body(at: Vector2, breathe: float) -> void:
    # The tail curls around to the right.
    var tail := PackedVector2Array()
    var sway := sin(time * 1.2) * 2.4
    for k in range(25):
        tail.append((at + Vector2(22, 14)).bezier_interpolate(at + Vector2(60, 30), at + Vector2(92, 22 + sway), at + Vector2(74, -8 + sway), k / 24.0))
    for layer in [[16.5, "#25114d"], [13.6, "#8b4df0"], [4.0, "#c79bff"]]:
        for k in range(24):
            var thick: float = layer[0] * (1.0 - k * 0.032)
            draw_line(tail[k], tail[k + 1], Color(str(layer[1])), thick, true)
            draw_circle(tail[k + 1], thick * 0.5, Color(str(layer[1])), true, -1.0, true)
    _hard(_at(tail[24].x, tail[24].y, 1.0, -0.7 + sway * 0.04), [[-2, 4], [-10, -3], [0, -17], [10, -3], [2, 4]], Color("#ffc04a"), 1.0)
    var body := _at(at.x, at.y + 4.0) * Transform2D(0.0, Vector2(1.0, 1.0 + breathe * 0.025), 0.0, Vector2.ZERO)
    for spike in [[-12, -15, -0.2], [-2, -18, 0.0], [9, -18, 0.2], [20, -14, 0.45]]:
        _hard(body * _at(spike[0], spike[1], 1.0, spike[2]), [[-5, 5], [0, -8], [5, 5]], Color("#ffc04a"), 0.8)
    _soft(body, [[-30, -10], [-14, -18], [6, -19], [26, -12], [35, 6], [26, 20], [-6, 23], [-28, 16]], Color("#8b4df0"), 1.5)
    _soft(body, [[-29, -2], [-19, -6], [-10, 4], [-4, 22], [-24, 18]], Color("#ffd27a"), 0.8)
    for k in range(3):
        draw_line(body * Vector2(-27.0 + k * 1.6, 1.0 + k * 6.0), body * Vector2(-13.0 + k * 3.4, 0.0 + k * 6.0), Color("#c98f3a"), 1.1, true)
    for scale_at in [[6, -8], [14, -4], [4, 1], [20, 5], [12, 10]]:
        draw_arc(body * Vector2(scale_at[0], scale_at[1]), 4.0, 0.2, PI - 0.2, 8, Color("#c79bff"), 1.2, true)
    _soft(body, [[14, 6], [28, 5], [35, 15], [28, 24], [10, 24], [8, 14]], Color("#7a3fe0"), 1.2)
    # The neck.
    _soft(_at(at.x, at.y), [[-36, -26], [-27, -33], [-17, -24], [-11, -8], [-18, 8], [-30, 4], [-33, -10]], Color("#8b4df0"), 1.4)
    _soft(_at(at.x, at.y), [[-35, -20], [-30, -20], [-25, -8], [-22, 6], [-30, 3], [-32, -10]], Color("#ffd27a"), 0.7)


func _dragon_head(head: Transform2D) -> void:
    # It breathes out a little fire.
    var breath := clampf(sin(time * 0.9) * 2.0 - 0.5, 0.0, 1.0)
    if breath > 0.05:
        _light(head * Vector2(-24, 4), 25.0, Color("#ff9a3a", 0.6 * breath))
        for puff in range(6):
            var drift := fposmod(time * 0.8 + puff / 6.0, 1.0)
            draw_circle(head * Vector2(-17.0 - drift * 17.0, 4.0 + sin(time * 4.0 + puff * 2.0) * 1.6 * drift), (2.0 + drift * 5.5) * breath, Color(Color("#ffe27a").lerp(Color("#ff5a3a"), drift), (1.0 - drift) * 0.9), true, -1.0, true)
    _soft(head, [[4, -4], [13, -12], [22, -13], [16, -6], [9, 0]], Color("#ffd27a"), 0.9)
    _soft(head, [[-17, 0], [-14, -4.5], [-6, -5], [-1, -8.5], [8, -8], [13, -1], [11, 6], [3, 8], [-7, 6.5], [-15, 5]], Color("#a66cff"), 1.2)
    _soft(head, [[-16, 2.5], [-8, 3], [1, 4.5], [1, 7.6], [-7, 6.3], [-14, 5]], Color("#ffd27a"), 0.7)
    _soft(head, [[8, -4], [19, -5], [25, 0], [17, 1], [12, 4]], Color("#7d46e6"), 0.9)
    draw_circle(head * Vector2(-14.2, -1.6), 1.6, Color("#25114d"), true, -1.0, true)
    _light(head * Vector2(-0.5, -2.5), 14.0, Color("#ffe45c", 0.25 + 0.4 * _pulse(2.8)))
    _soft(head, [[-4, -2.4], [0, -5.4], [4, -3.2], [0.5, -0.4]], Color("#ffe45c"), 0.8)
    _hard(head, [[0.2, -4.9], [1.1, -2.8], [0.2, -0.8], [-0.7, -2.8]], Color("#25114d"), 0.0)


func _whale() -> void:
    if _on("back"):
        for beam in [[0.36, 16, 0.30], [0.52, 10, 0.24], [0.70, 20, 0.30], [0.90, 12, 0.22], [0.14, 14, 0.24]]:
            var x: float = w * beam[0]
            var wide: float = beam[1]
            draw_polygon(PackedVector2Array([Vector2(x - wide * 0.5, 0), Vector2(x + wide * 0.5, 0), Vector2(x - 12.0 + wide, 100), Vector2(x - 40.0, 100)]), PackedColorArray([Color("#e6ffff", beam[2] * 1.6), Color("#e6ffff", beam[2] * 1.6), Color("#e6ffff", 0.0), Color("#e6ffff", 0.0)]))
        _hills(94.0, 12.0, Color("#1b5c9c"), 36.0, 1.0)
    if _on("live"):
        # Little fish swim the other way.
        for k in range(8):
            var at := Vector2(w + 30.0 - fposmod(time * (9.0 + k % 2 * 3.0) + k * 17.0, w + 60.0), 13.0 + fposmod(k * 23.0, 60.0) + sin(time * 1.4 + k) * 2.0)
            _soft(_at(at.x, at.y, 0.75), [[-7, 0], [-2, -3.4], [4, -1.6], [9, -4], [8, 0], [9, 4], [4, 1.6], [-2, 3.4]], Color(["#ffd84a", "#ff9f6b", "#8ff3d8"][k % 3]), 0.7)
        _whale_body(_at(w * 0.63 + sin(time * 0.35) * 5.0, 38.0 + sin(time * 0.8) * 2.2, 1.0, sin(time * 0.8 + 1.0) * 0.025))
        for jelly in [[0.385, 46, 0.8, "#ffa8e0", 0.0], [0.93, 48, 1.0, "#d3b0ff", 2.2]]:
            _jellyfish(Vector2(w * jelly[0], jelly[1] + sin(time * 0.9 + jelly[4]) * 4.0), jelly[2], Color(str(jelly[3])), jelly[4])
        for k in range(16):
            var rise := fposmod(time * (0.08 + 0.02 * (k % 3)) + k * 0.231, 1.0)
            var at := Vector2(_spread(k, 67.0) + sin(time * 1.2 + k) * 2.0, 100.0 - rise * 104.0)
            draw_arc(at, 1.4 + k % 3, 0.0, TAU, 14, Color("#e6ffff", 0.75), 0.8, true)
    if _on("front"):
        _hills(102.0, 9.0, Color("#0f3f80"), 28.0, 4.0)
        for coral in [[0.05, "#ff7a9c", 1.0], [0.34, "#ffb04a", 0.8], [0.50, "#c98cff", 0.7], [0.78, "#ff7a9c", 0.85], [0.95, "#ffb04a", 1.1]]:
            var foot := Vector2(w * coral[0], 101)
            for branch in [[-0.6, 20], [-0.22, 27], [0.15, 24], [0.55, 18]]:
                var tip: Vector2 = foot + Vector2.from_angle(branch[0] - PI / 2.0) * branch[1] * coral[2]
                draw_line(foot, tip, Color(str(coral[1])).darkened(0.5), 5.4 * coral[2], true)
                draw_circle(tip, 3.7 * coral[2], Color(str(coral[1])).darkened(0.5), true, -1.0, true)
                draw_line(foot, tip, Color(str(coral[1])), 3.8 * coral[2], true)
                draw_circle(tip, 2.9 * coral[2], Color(str(coral[1])), true, -1.0, true)


# It swims to the left.
func _whale_body(place: Transform2D) -> void:
    var wag := sin(time * 1.3)
    # The tail rises and falls, so the end of the body follows it.
    var lift := wag * 4.0
    var fluke := place * _at(52, -4.5 + lift, 1.0, wag * 0.12)
    _soft(fluke, [[-3, 1], [5, -7], [14, -15], [23, -18], [19, -8], [12, 1], [4, 4]], Color("#3a5fc0"), 1.2)
    _soft(fluke, [[-3, -1], [6, -3], [16, 0], [24, 7], [14, 8], [5, 5]], Color("#4f7de0"), 1.2)
    _soft(place, [[-52, 4], [-47, -12], [-27, -22], [0, -22], [26, -14], [52, -8 + lift], [55, -1 + lift], [28, 7], [2, 18], [-26, 20], [-46, 14]], Color("#4f7de0"), 1.5)
    _soft(place, [[-51, 5], [-30, 8], [0, 7], [22, 5], [2, 17], [-26, 19], [-45, 13.5]], Color("#e6f3ff"), 0.8)
    for k in range(5):
        draw_line(place * Vector2(-44.0 + k * 3.0, 9.4 + k * 1.6), place * Vector2(2.0 - k * 4.0, 10.0 + k * 1.7), Color("#9cc0ec"), 0.9, true)
    _soft(place, [[-34, -15], [-18, -19], [0, -18], [-14, -15]], Color("#8fb0f5"), 0.0)
    var fin := place * _at(-14, 10, 1.0, 0.18 * sin(time * 1.1))
    _soft(fin, [[-6, -2], [5, -3], [17, 9], [23, 22], [10, 16], [-2, 8]], Color("#3a5fc0"), 1.1)
    for spot in [[10, -13], [17, -10], [5, -9], [24, -9]]:
        draw_circle(place * Vector2(spot[0], spot[1]), 1.6, Color("#a8c9ff"), true, -1.0, true)
    draw_circle(place * Vector2(-35, 0.5), 3.3, Color("#142454"), true, -1.0, true)
    draw_circle(place * Vector2(-36, -0.6), 1.2, Color.WHITE, true, -1.0, true)
    draw_polyline(PackedVector2Array([place * Vector2(-50, 6), place * Vector2(-42, 8.5), place * Vector2(-34, 7)]), Color("#1f3a80"), 1.3, true)


func _jellyfish(at: Vector2, grow: float, color: Color, shift: float) -> void:
    _light(at, 24.0 * grow, Color(color, 0.35 + 0.2 * _pulse(3.4, shift)))
    for k in range(4):
        var line := PackedVector2Array()
        for step in range(8):
            line.append(at + Vector2(-7.5 + k * 5.0 + sin(time * 2.0 + step * 0.8 + k + shift) * step * 0.35, 1.0 + step * 2.8) * grow)
        draw_polyline(line, Color(color.lightened(0.2), 0.9), 1.3 * grow, true)
    var squeeze := 1.0 + 0.08 * sin(time * 1.8 + shift)
    _soft(_at(at.x, at.y, grow) * Transform2D(0.0, Vector2(squeeze, 2.0 - squeeze), 0.0, Vector2.ZERO), [[-11, 1], [-9, -9], [0, -14], [9, -9], [11, 1], [5, 3], [0, 1.4], [-5, 3]], color, 1.0)
    draw_circle(at + Vector2(-4, -7) * grow, 1.8 * grow, Color(1, 1, 1, 0.85), true, -1.0, true)


func _rocket() -> void:
    if _on("back"):
        _light(Vector2(w * 0.45, 30), 76.0, Color("#ff7ac0", 0.30))
        _light(Vector2(w * 0.86, 60), 70.0, Color("#5fa8ff", 0.35))
        _stars(60, 90.0)
        var planet := Vector2(w * 0.88, 40)
        _light(planet, 34.0, Color("#ffc08a", 0.5))
        draw_circle(planet, 18.0, Color("#7a3416"), true, -1.0, true)
        draw_circle(planet, 17.0, Color("#ff9f5c"), true, -1.0, true)
        for band in [[-7, 14.5, "#ffc98a"], [1, 16.5, "#e8773a"], [8, 14.0, "#ffc98a"]]:
            draw_line(planet + Vector2(-band[1], band[0]), planet + Vector2(band[1], band[0]), Color(str(band[2])), 3.0, true)
        var ring := PackedVector2Array()
        for k in range(21):
            ring.append(planet + Vector2(cos(PI * k / 20.0) * 30.0, sin(PI * k / 20.0) * 8.0).rotated(-0.3))
        draw_polyline(ring, Color("#5c2c80"), 5.0, true)
        draw_polyline(ring, Color("#ffe3b0"), 3.0, true)
        _ball(Vector2(w * 0.39, 18), 8.0, Color("#5fe0c8"))
    if _on("live"):
        # Stars rush past.
        for k in range(18):
            var x := w + 24.0 - fposmod(time * (26.0 + k % 4 * 10.0) + k * 29.0, w + 48.0)
            var y := 6.0 + fposmod(k * 17.9, 74.0)
            draw_polygon(PackedVector2Array([Vector2(x, y - 0.7), Vector2(x, y + 0.7), Vector2(x + 13.0 + k % 4 * 3.0, y)]), PackedColorArray([Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.9), Color("#b9d3ff", 0.0)]))
        for rock in [[0, 12.0, 4.6, 20.0], [1, 70.0, 5.6, 14.0], [2, 34.0, 3.4, 17.0]]:
            var x: float = w + 20.0 - fposmod(time * rock[3] + rock[0] * 140.0, w + 40.0)
            _hard(_at(x, rock[1], rock[2] / 5.0, time * 0.5 + rock[0]), [[-5, -2], [-2, -5], [3, -4.4], [5, 0], [3.4, 4], [-2, 5], [-5.4, 2]], Color("#a893b8"), 1.0)
            draw_circle(Vector2(x, rock[1]), rock[2] * 0.25, Color("#6b5880"), true, -1.0, true)
        _rocket_ship(_at(w * 0.63, 39.0 + sin(time * 1.2) * 2.4, 1.15, -0.22 + sin(time * 0.9) * 0.03))
    if _on("front"):
        _soft(_at(w * 0.5, 112), [[-w * 0.62, 6], [-w * 0.35, -21], [0, -28], [w * 0.35, -21], [w * 0.62, 6], [0, 30]], Color("#c9b8e0"), 1.2)
        for crater in [[0.10, 94, 9.0], [0.36, 92, 7.0], [0.52, 95, 11.0], [0.74, 92, 8.0], [0.92, 97, 8.0]]:
            var place := _at(w * crater[0], crater[1], crater[2] / 10.0)
            _soft(place, [[-10, 0], [0, -3.4], [10, 0], [0, 3.4]], Color("#8f7ab0"), 0.9)


# It flies to the right.
func _rocket_ship(place: Transform2D) -> void:
    var flare := 1.0 + 0.12 * sin(time * 7.0) + 0.08 * sin(time * 4.3)
    _light(place * Vector2(-36, 0), 25.0, Color("#ffb04a", 0.65))
    for k in range(6):
        var drift := fposmod(time * 0.9 + k / 6.0, 1.0)
        draw_circle(place * Vector2(-40.0 - drift * 34.0, sin(k * 2.3) * 5.0 * drift), 2.0 + drift * 5.0, Color("#e6dcff", 0.55 * (1.0 - drift)), true, -1.0, true)
    for layer in [[30.0, 8.0, "#ff5a3a"], [21.0, 5.8, "#ffa53a"], [12.0, 3.6, "#fff3a0"]]:
        var long: float = layer[0] * flare
        _soft(place, [[-24, -layer[1]], [-24 - long * 0.45, -layer[1] * 0.8], [-24 - long, 0], [-24 - long * 0.45, layer[1] * 0.8], [-24, layer[1]]], Color(str(layer[2])), 0.0)
    for side in [-1.0, 1.0]:
        _soft(place * Transform2D(0.0, Vector2(1, side), 0.0, Vector2.ZERO), [[0, 9], [-12, 10], [-25, 8], [-33, 21], [-20, 22], [-7, 17]], Color("#e5484d"), 1.2)
    _hard(place, [[-28, -7], [-21, -8], [-21, 8], [-28, 7]], Color("#6b6b8f"), 1.0)
    _soft(place, [[38, 0], [24, -10], [4, -14], [-16, -11.5], [-23, -8], [-23, 8], [-16, 11.5], [4, 14], [24, 10]], Color("#f5f3ff"), 1.4)
    _soft(place, [[-20, 6], [4, 8], [28, 4], [24, 9.5], [4, 13.2], [-16, 10.8]], Color("#c9c0e6"), 0.0)
    _soft(place, [[38, 0], [31, -5.8], [23, -9.8], [25, 0], [23, 9.8], [31, 5.8]], Color("#e5484d"), 1.0)
    draw_line(place * Vector2(-13, -11.6), place * Vector2(-13, 11.6), Color("#e5484d"), 3.4, true)
    _ball(place * Vector2(9, -1), 7.6, Color("#ffd35c"))
    _ball(place * Vector2(9, -1), 5.4, Color("#5fc8ff"))
    _ball(place * Vector2(-4, -1), 3.4, Color("#5fc8ff"))


func _carnival() -> void:
    var hub := Vector2(w * 0.64, 45)
    var bulbs := ["#ff5f8f", "#ffe14a", "#5fe0ff", "#8ff07a", "#d18cff", "#ffa04a"]
    if _on("back"):
        _stars(40, 60.0)
        _light(hub, 78.0, Color("#ff9fd0", 0.5))
        _hills(82.0, 6.0, Color("#2c2166"), 46.0, 1.0)
        for side in [-1.0, 1.0]:
            draw_line(hub, hub + Vector2(side * 22, 46), Color("#1b1447"), 6.0, true)
            draw_line(hub, hub + Vector2(side * 22, 46), Color("#8f7ae0"), 3.6, true)
    if _on("live"):
        var turn := time * 0.22
        for k in range(12):
            draw_line(hub, hub + Vector2.from_angle(turn + TAU * k / 12.0) * 34.0, Color("#b9a8ff"), 1.2, true)
        for ring in [[35.0, 4.4, "#1b1447"], [35.0, 2.6, "#e0d3ff"], [22.0, 1.4, "#e0d3ff"]]:
            draw_arc(hub, ring[0], 0.0, TAU, 60, Color(str(ring[2])), ring[1], true)
        for k in range(24):
            var glow := _pulse(2.8, k / 6.0)
            var spot := hub + Vector2.from_angle(turn + TAU * (k + 0.5) / 24.0) * 35.0
            draw_circle(spot, 1.0 + glow * 0.8, Color(str(bulbs[k % 6])).lightened(0.2 + 0.4 * glow), true, -1.0, true)
        # The seats always hang straight down.
        for k in range(8):
            var pin := hub + Vector2.from_angle(turn + TAU * k / 8.0) * 35.0
            var seat := _at(pin.x, pin.y, 1.0, sin(time * 1.6 + k) * 0.10)
            _hard(seat, [[-5.6, 5], [5.6, 5], [4.4, 11], [-4.4, 11]], Color(str(bulbs[k % 6])), 0.9)
            _soft(seat, [[-6.4, 3], [-3, -1.4], [3, -1.4], [6.4, 3]], Color(str(bulbs[(k + 2) % 6])), 0.9)
        _mark("star", hub, 8.0, Color("#ffe14a"), -turn)
    if _on("front"):
        for k in range(int(w / 30.0) + 2):
            var x := k * 30.0 - 8.0
            if absf(x - hub.x) > 26.0:
                _tent(_at(x, 88, 0.8 + k % 3 * 0.14), Color(["#e5486b", "#4f8fe8", "#8a5fe0", "#f09a3a"][k % 4]))
        _hills(95.0, 4.0, Color("#3a7a5c"), 30.0, 0.0)
    if _on("live"):
        # Strings of lights, which take turns.
        for k in range(int(w / 9.0) + 1):
            var t := fposmod(k * 9.0, 72.0) / 72.0
            var spot := Vector2(k * 9.0, 3.0 + 22.0 * t * (1.0 - t) * 1.5)
            var glow := _pulse(3.0, k / 3.0)
            _light(spot, 6.0, Color(Color(str(bulbs[k % 6])), 0.55 * glow))
            draw_circle(spot, 1.8, Color(str(bulbs[k % 6])).lightened(0.35 * glow), true, -1.0, true)


func _tent(place: Transform2D, color: Color) -> void:
    for k in range(6):
        var left := -18.0 + k * 6.0
        _hard(place, [[left, 2], [left, -14], [left + 6, -14], [left + 6, 2]], color if k % 2 == 0 else Color("#fff6e6"), 0.0)
        _hard(place, [[left * 1.15, -13], [0, -32], [(left + 6.0) * 1.15, -13]], color if k % 2 == 0 else Color("#fff6e6"), 0.0)
    draw_polyline(PackedVector2Array([place * Vector2(-20.7, -13), place * Vector2(0, -32), place * Vector2(20.7, -13)]), color.darkened(0.55), 1.2, true)
    _hard(place, [[-4, 2], [0, -12], [4, 2]], Color("#2c1a4a"), 0.6)
    draw_line(place * Vector2(0, -32), place * Vector2(0, -40), Color("#fff6e6"), 1.0)
    _hard(place, [[0, -40], [8, -37.5], [0, -35]], Color("#ffe14a"), 0.6)


func _racer() -> void:
    var horizon := 58.0
    var middle := w * 0.64
    if _on("back"):
        _stars(36, 34.0)
        var sun := Vector2(middle, 46)
        _light(sun, 76.0, Color("#ff9fc0", 0.65))
        var colors := [Color("#fff08a"), Color("#ff5fa8")]
        # A striped sun.
        for k in range(30):
            var y := -28.0 + k * 56.0 / 30.0
            if k < 12 or k % 4 != 0:
                var half := sqrt(maxf(28.0 * 28.0 - y * y, 0.0))
                draw_rect(Rect2(sun.x - half, sun.y + y, half * 2.0, 56.0 / 30.0 + 0.1), colors[0].lerp(colors[1], k / 29.0))
        for k in range(int(w / 11.0) + 1):
            var x := k * 11.0
            if absf(x + 5.0 - middle) > 40.0:
                var tall := 10.0 + k * 13 % 7 * 3.4
                draw_rect(Rect2(x, horizon - tall, 10.0, tall), Color("#2a1066"))
                draw_rect(Rect2(x, horizon - tall, 10.0, tall), Color("#b04fe0"), false, 0.8)
                for n in range(int(tall / 5.0)):
                    draw_rect(Rect2(x + 2.2 + (n * 5 + k) % 2 * 3.4, horizon - tall + 2.0 + n * 5.0, 2.2, 2.2), Color("#4fe8ff") if (n + k) % 3 else Color("#ffe45c"))
        draw_polygon(PackedVector2Array([Vector2(0, horizon), Vector2(w, horizon), Vector2(w, 100), Vector2(0, 100)]), PackedColorArray([Color("#5c1a8a"), Color("#5c1a8a"), Color("#16083d"), Color("#16083d")]))
        for k in range(-14, 15):
            draw_line(Vector2(middle + k * 7.0, horizon), Vector2(middle + k * 46.0, 101), Color("#ff5fd8", 0.65), 1.0, true)
    if _on("live"):
        # The lines on the ground come closer.
        for k in range(9):
            var near := pow((k + fposmod(time * 0.7, 1.0)) / 9.0, 2.2)
            draw_line(Vector2(0, horizon + near * 44.0), Vector2(w, horizon + near * 44.0), Color("#ff5fd8", 0.25 + 0.55 * near), 0.7 + near, true)
        draw_colored_polygon(PackedVector2Array([Vector2(middle - 5, horizon), Vector2(middle + 5, horizon), Vector2(middle + 62, 101), Vector2(middle - 62, 101)]), Color("#1a0d3f"))
        for side in [-1.0, 1.0]:
            draw_line(Vector2(middle + side * 5.0, horizon), Vector2(middle + side * 62.0, 101), Color("#4fe8ff"), 1.8, true)
        for k in range(5):
            var near := pow((k + fposmod(time * 0.9, 1.0)) / 5.0, 2.2)
            var far := pow((k + fposmod(time * 0.9, 1.0) + 0.45) / 5.0, 2.2)
            draw_colored_polygon(PackedVector2Array([Vector2(middle - 0.3 - near * 2.2, horizon + near * 44.0), Vector2(middle + 0.3 + near * 2.2, horizon + near * 44.0), Vector2(middle + 0.3 + far * 2.2, horizon + far * 44.0), Vector2(middle - 0.3 - far * 2.2, horizon + far * 44.0)]), Color("#ffe45c"))
        _race_car(_at(middle + sin(time * 0.7) * 5.0, 59.0 + sin(time * 5.0) * 0.4, 1.0, sin(time * 0.7) * 0.03))
        for k in range(8):
            var glint := _pulse(3.4, k * 0.3)
            Marks.draw_mark(self, "sparkle", Vector2(_spread(k, 59.0), 6.0 + fposmod(k * 11.0, 26.0)), 3.2 * glint, Color("#ffffff", glint))
    if _on("front"):
        for palm in [[0.37, -1.0, 1.0], [0.91, 1.0, 1.0]]:
            var foot := Vector2(w * palm[0], 84)
            var trunk := PackedVector2Array([foot, foot + Vector2(palm[1] * 1.0, -20), foot + Vector2(palm[1] * 4.0, -46)])
            draw_polyline(trunk, Color("#4fe8ff", 0.8), 4.0, true)
            draw_polyline(trunk, Color("#1a0d3f"), 2.6, true)
            for leaf in [-2.9, -2.2, -1.57, -0.9, -0.2, 0.35, 2.8]:
                _mark("leaf", trunk[2] + Vector2.from_angle(leaf) * 9.0, 10.5, Color("#1fa8a0"), leaf)


# Seen from behind.
func _race_car(place: Transform2D) -> void:
    _light(place * Vector2(0, 17), 40.0, Color("#ff4f9c", 0.55 + 0.15 * _pulse(2.6)))
    for side in [-1.0, 1.0]:
        _hard(place * Transform2D(0.0, Vector2(side, 1), 0.0, Vector2.ZERO), [[15, 4], [26, 4], [26, 17], [15, 17]], Color("#140a2e"), 0.9)
    _soft(place, [[-19, -5], [-13, -17], [0, -19], [13, -17], [19, -5], [0, -3]], Color("#2fb8e8"), 1.2)
    _soft(place, [[-14, -6], [-10, -14.5], [0, -16], [10, -14.5], [14, -6], [0, -5]], Color("#1a1447"), 0.8)
    _soft(place, [[-9, -8], [-6, -13.5], [-2, -14.5], [-5, -7.6]], Color("#8fe8ff"), 0.0)
    _soft(place, [[-27, -3], [-18, -7], [0, -7.6], [18, -7], [27, -3], [28, 8], [24, 13], [0, 14], [-24, 13], [-28, 8]], Color("#3fd0ff"), 1.4)
    for side in [-1.0, 1.0]:
        draw_line(place * Vector2(side * 17, -8), place * Vector2(side * 17, -14), Color("#140a2e"), 2.2, true)
    _hard(place, [[-27, -18], [27, -18], [25, -13.5], [-25, -13.5]], Color("#ff5fa8"), 1.1)
    _hard(place, [[-23, 0], [23, 0], [22, 5.6], [-22, 5.6]], Color("#140a2e"), 0.7)
    var bright := _pulse(2.6)
    for side in [-1.0, 1.0]:
        _light(place * Vector2(side * 16, 2.8), 12.0, Color("#ff4f6d", 0.5 + 0.3 * bright))
        _hard(place * Transform2D(0.0, Vector2(side, 1), 0.0, Vector2.ZERO), [[9, 1.2], [21.5, 1.2], [20.5, 4.4], [9, 4.4]], Color("#ff4f6d").lightened(0.15 + 0.2 * bright), 0.0)
        _ball(place * Vector2(side * 9, 10.4), 2.6, Color("#ffd35c"))
