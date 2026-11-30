extends Control
# Phase 65: draws the avatars at any size, with no picture files. Names, prices and unlocks are in economy.gd.
# Every avatar in Economy.SHOP_AVATARS needs a line in LOOKS and a function named after its id.
#
# Everything is drawn on a 100 x 100 square. An avatar has three moods: "calm", "happy" (a win) and "sad" (try again).
# "living" avatars move. Every premium avatar does. Movement depends only on the clock, so it carries on smoothly when a
# new page opens. Avatars never take taps.
const Marks = preload("res://scripts/theme_marks.gd")
const ThemeScene = preload("res://scripts/theme_scene.gd")
const FRAME_TIME := 1.0 / 30.0
# Where everything is when nothing moves. Eyes are open.
const STILL_TIME := 1.0
const MOODS := ["calm", "happy", "sad"]
const INK := Color("#261a3d")

# back: the background, from top to bottom. mark: the small shapes on it. flow: how they move on living avatars.
const LOOKS := {
    "star": {"back": ["#4a3aa8", "#231a66"], "mark": "sparkle", "tint": "#cfc4ff", "flow": "float", "living": false},

    "frog": {"back": ["#8fdcf0", "#2d86ad"], "mark": "blossom", "tint": "#ffe3f1", "flow": "float", "living": false},
    "fox": {"back": ["#ffd08a", "#b8563a"], "mark": "leaf", "tint": "#ffe9a6", "flow": "float", "living": false},
    "cat": {"back": ["#33428f", "#141b4d"], "mark": "star", "tint": "#fff0a8", "flow": "float", "living": false},
    "panda": {"back": ["#c5ee9c", "#4b9a5d"], "mark": "leaf", "tint": "#eaffc4", "flow": "float", "living": false},
    "owl": {"back": ["#e8b26b", "#7a3f4a"], "mark": "leaf", "tint": "#ffe1a0", "flow": "float", "living": false},
    "axolotl": {"back": ["#6fe3e0", "#1f6fa8"], "mark": "bubble", "tint": "#e0ffff", "flow": "float", "living": false},

    "slime": {"back": ["#5a4ac0", "#2a1f70"], "mark": "bubble", "tint": "#b8ffd9", "flow": "float", "living": false},
    "knight": {"back": ["#f0a052", "#8a2f3a"], "mark": "flame", "tint": "#ffd98a", "flow": "float", "living": false},
    "wizard": {"back": ["#3f5bc4", "#2a1b6b"], "mark": "star", "tint": "#ffe98a", "flow": "float", "living": false},
    "golem": {"back": ["#7a63d8", "#2b2266"], "mark": "gem", "tint": "#9ff5ff", "flow": "float", "living": false},
    "lion": {"back": ["#ffe28a", "#d0782a"], "mark": "crown", "tint": "#fff6cc", "flow": "float", "living": false},
    # The hardest avatar to earn (level 50) is the only earned one that moves.
    "phoenix": {"back": ["#5a1f6b", "#e2553a"], "mark": "flame", "tint": "#ffd25c", "flow": "rise", "living": true},

    "dragon": {"back": ["#2b2f8a", "#12143f"], "mark": "sparkle", "tint": "#ffd98a", "flow": "float", "living": true},
    "unicorn": {"back": ["#a9b8ff", "#e58ad0"], "mark": "sparkle", "tint": "#ffffff", "flow": "rise", "living": true},
    "astronaut": {"back": ["#120f3d", "#4a2a8f"], "mark": "sparkle", "tint": "#ffffff", "flow": "float", "living": true},
    "ninja": {"back": ["#c43f5c", "#4a1636"], "mark": "petal", "tint": "#ffc4da", "flow": "fall", "living": true},
    "ghost": {"back": ["#3b2a78", "#15103f"], "mark": "moon", "tint": "#d9c8ff", "flow": "float", "living": true},
    "pirate": {"back": ["#7fd8f2", "#1f7fb8"], "mark": "bubble", "tint": "#f0ffff", "flow": "rise", "living": true},
    "robot": {"back": ["#1f4f8a", "#0e1f4d"], "mark": "bolt", "tint": "#7df3ff", "flow": "rise", "living": true},
}

var id := "star"
var mood := "calm"
var moving := false
var since_drawn := 0.0
# The clock, for whatever is being drawn now.
var time := STILL_TIME
# How far the character has moved up or down.
var lift := 0.0
# Tests use this to draw a chosen moment. Below 0, the real clock is used.
var chosen_time := -1.0


# can_move is false in games and when Reduce Motion is on. Only "living" avatars ever move.
static func make(avatar_id: String, dimension: float, can_move: bool = false, avatar_mood: String = "calm") -> Control:
    var avatar = new()
    avatar.id = avatar_id if LOOKS.has(avatar_id) else "star"
    avatar.mood = avatar_mood if MOODS.has(avatar_mood) else "calm"
    avatar.moving = can_move and bool(LOOKS[avatar.id]["living"])
    avatar.custom_minimum_size = Vector2(dimension, dimension)
    avatar.mouse_filter = Control.MOUSE_FILTER_IGNORE
    avatar.clip_contents = true
    return avatar


func _ready() -> void:
    resized.connect(queue_redraw)
    set_process(moving)


func _process(delta: float) -> void:
    since_drawn += delta
    # Only what can be seen is redrawn.
    if since_drawn >= FRAME_TIME and is_visible_in_tree() and get_global_rect().intersects(get_viewport_rect()):
        since_drawn = 0.0
        queue_redraw()


func _draw() -> void:
    var side := minf(size.x, size.y)
    if side < 4.0:
        return
    time = Time.get_ticks_msec() / 1000.0 if moving else STILL_TIME
    if moving and chosen_time >= 0.0:
        time = chosen_time
    lift = 0.0
    var corner := (size - Vector2(side, side)) * 0.5
    draw_set_transform(corner, 0.0, Vector2.ONE * side / 100.0)
    _background()
    # A gentle bob. It only goes down, so the bottom of the character never shows.
    lift = (1.0 - cos(time * 2.2)) * 0.9 if moving else 0.0
    draw_set_transform(corner + Vector2(0, lift) * side / 100.0, 0.0, Vector2.ONE * side / 100.0)
    match id:
        "star": _star()
        "frog": _frog()
        "fox": _fox()
        "cat": _cat()
        "panda": _panda()
        "owl": _owl()
        "axolotl": _axolotl()
        "slime": _slime()
        "knight": _knight()
        "wizard": _wizard()
        "golem": _golem()
        "lion": _lion()
        "phoenix": _phoenix()
        "dragon": _dragon()
        "unicorn": _unicorn()
        "astronaut": _astronaut()
        "ninja": _ninja()
        "ghost": _ghost()
        "pirate": _pirate()
        "robot": _robot()
    draw_set_transform(Vector2.ZERO)


# ---- drawing tools ----
func _background() -> void:
    var look: Dictionary = LOOKS[id]
    var top := Color(str(look["back"][0]))
    var bottom := Color(str(look["back"][1]))
    var points := PackedVector2Array()
    var colors := PackedColorArray()
    for corner in [[88.0, 12.0, -PI / 2.0], [88.0, 88.0, 0.0], [12.0, 88.0, PI / 2.0], [12.0, 12.0, PI]]:
        for k in range(6):
            var point := Vector2(corner[0], corner[1]) + Vector2.from_angle(corner[2] + PI / 2.0 * k / 5.0) * 12.0
            points.append(point)
            colors.append(top.lerp(bottom, point.y / 100.0))
    draw_polygon(points, colors)
    ThemeScene.glow(self, Vector2(50, 46), 46.0, Color(top.lightened(0.5), 0.40))
    var tint := Color(str(look["tint"]))
    var flow: String = str(look["flow"])
    for k in range(9):
        var at := Vector2(10.0 + fposmod(k * 37.0, 82.0), 10.0 + fposmod(k * 23.0, 80.0))
        var strength := 0.55
        if flow == "float":
            strength = 0.40 + 0.28 * sin(time * 1.7 + k * 2.1)
        else:
            var travel := fposmod(at.y / 90.0 + time * 0.10 * (1.0 if flow == "fall" else -1.0) * (0.8 + 0.1 * (k % 4)), 1.0)
            at = Vector2(at.x + sin(time + k) * 2.0, 6.0 + travel * 88.0)
            strength = 0.70 * clampf(minf(travel, 1.0 - travel) * 6.0, 0.0, 1.0)
        var r := 2.4 + (k % 3) * 0.8
        if str(look["mark"]) == "bubble":
            draw_arc(at, r, 0.0, TAU, 14, Color(tint, strength), 0.9, true)
        else:
            Marks.draw_mark(self, str(look["mark"]), at, r, Color(tint, strength), k * 0.7)


# A filled shape with a darker outline, which also hides its jagged edges.
func _shape(points: PackedVector2Array, color: Color, line: float = 1.5) -> void:
    draw_colored_polygon(points, color)
    if line > 0.0:
        var edge := points.duplicate()
        edge.append(points[0])
        draw_polyline(edge, color.darkened(0.50), line, true)


# Straight edges.
func _hard(list: Array, color: Color, line: float = 1.5) -> void:
    var points := PackedVector2Array()
    for point in list:
        points.append(Vector2(point[0], point[1]))
    _shape(points, color, line)


# A smooth curve through the points.
func _soft(list: Array, color: Color, line: float = 1.5) -> void:
    var points := PackedVector2Array()
    var count := list.size()
    for k in range(count):
        var a := _point(list[(k + count - 1) % count])
        var b := _point(list[k])
        var c := _point(list[(k + 1) % count])
        var d := _point(list[(k + 2) % count])
        for step in range(6):
            points.append(b.cubic_interpolate(c, a, d, step / 6.0))
    _shape(points, color, line)


# A thick curved line. Unlike a shape, it can bend any way without crossing itself.
func _strand(list: Array, color: Color, wide: float) -> void:
    var points := PackedVector2Array()
    for k in range(list.size() - 1):
        var a := _point(list[maxi(k - 1, 0)])
        var b := _point(list[k])
        var c := _point(list[k + 1])
        var d := _point(list[mini(k + 2, list.size() - 1)])
        for step in range(8):
            points.append(b.cubic_interpolate(c, a, d, step / 8.0))
    points.append(_point(list[-1]))
    draw_polyline(points, color.darkened(0.45), wide + 2.0, true)
    draw_polyline(points, color, wide, true)
    draw_circle(points[-1], wide * 0.5, color, true, -1.0, true)


func _point(pair: Array) -> Vector2:
    return Vector2(pair[0], pair[1])


# The same shape on both sides. The first number is the distance from the middle.
func _both(list: Array, color: Color, line: float = 1.5, hard: bool = false) -> void:
    for side in [-1.0, 1.0]:
        var flipped: Array = []
        for point in list:
            flipped.append([50.0 + side * point[0], point[1]])
        if hard:
            _hard(flipped, color, line)
        else:
            _soft(flipped, color, line)


func _oval(x: float, y: float, rx: float, ry: float, color: Color, line: float = 1.5) -> void:
    var points := PackedVector2Array()
    for k in range(28):
        points.append(Vector2(x + cos(TAU * k / 28.0) * rx, y + sin(TAU * k / 28.0) * ry))
    _shape(points, color, line)


func _ovals(gap: float, y: float, rx: float, ry: float, color: Color, line: float = 1.5) -> void:
    _oval(50.0 - gap, y, rx, ry, color, line)
    _oval(50.0 + gap, y, rx, ry, color, line)


func _shine(x: float, y: float, rx: float, ry: float, strength: float = 0.30) -> void:
    _oval(x, y, rx, ry, Color(1, 1, 1, strength), 0.0)


func _blush(gap: float, y: float, color := Color("#ff6f91")) -> void:
    _ovals(gap, y, 4.2, 2.6, Color(color, 0.50), 0.0)


func _blinking() -> bool:
    return moving and fposmod(time, 3.4) < 0.14


func _eyes(y: float, gap: float, r: float, color := INK) -> void:
    for side in [-1.0, 1.0]:
        _eye(50.0 + side * gap, y, r, side, color)


func _eye(x: float, y: float, r: float, side: float, color := INK) -> void:
    var at := Vector2(x, y)
    if mood == "happy":
        draw_arc(at + Vector2(0, r * 0.45), r, PI * 1.08, PI * 1.92, 16, color, r * 0.46, true)
        return
    if _blinking():
        draw_arc(at - Vector2(0, r * 0.3), r * 0.9, 0.25, PI - 0.25, 14, color, r * 0.4, true)
        return
    _oval(x, y, r * 0.88, r * 1.10, color, 0.0)
    draw_circle(at + Vector2(-r * 0.28, -r * 0.42), r * 0.34, Color.WHITE, true, -1.0, true)
    draw_circle(at + Vector2(r * 0.30, r * 0.40), r * 0.17, Color(1, 1, 1, 0.8), true, -1.0, true)
    if mood == "sad":
        # Worried eyebrows, higher in the middle.
        draw_line(at + Vector2(-side * r * 1.0, -r * 2.1), at + Vector2(side * r * 1.0, -r * 1.5), color, r * 0.42, true)


func _mouth(y: float, wide: float, color := INK, x: float = 50.0) -> void:
    match mood:
        "happy":
            var points := PackedVector2Array()
            for k in range(13):
                points.append(Vector2(x - cos(PI * k / 12.0) * wide, y - 1.0 + sin(PI * k / 12.0) * wide * 1.15))
            draw_colored_polygon(points, Color("#7a1f3d"))
            var edge := points.duplicate()
            edge.append(points[0])
            _oval(x, y + wide * 0.66, wide * 0.48, wide * 0.30, Color("#ff8aa5"), 0.0)
            draw_polyline(edge, color, 1.5, true)
        "sad":
            draw_arc(Vector2(x, y + wide * 0.95), wide * 0.75, PI * 1.2, PI * 1.8, 12, color, 1.8, true)
        _:
            draw_arc(Vector2(x, y - wide * 0.45), wide, PI * 0.18, PI * 0.82, 14, color, 1.8, true)


# ---- free ----
func _star() -> void:
    var gold := Color("#ffd23f")
    var points: Array = []
    for k in range(10):
        var reach := 40.0 if k % 2 == 0 else 25.0
        var at := Vector2(50, 54) + Vector2.from_angle(-PI / 2.0 + TAU * k / 10.0) * reach
        points.append([at.x, at.y])
    ThemeScene.glow(self, Vector2(50, 54), 48.0, Color("#fff2a8", 0.55))
    _soft(points, gold, 1.8)
    _shine(43, 36, 4.0, 9.0, 0.45)
    _blush(17, 61, Color("#ff8a5c"))
    _eyes(53, 10.5, 5.0)
    _mouth(62, 6.0)


# ---- coins ----
func _frog() -> void:
    var green := Color("#6fce5a")
    _soft([[26, 104], [30, 84], [50, 78], [70, 84], [74, 104]], green.darkened(0.08))
    _soft([[38, 104], [40, 90], [50, 86], [60, 90], [62, 104]], Color("#e8f7b0"), 0.0)
    _ovals(19, 34, 13, 13, green)
    _soft([[16, 58], [24, 40], [50, 35], [76, 40], [84, 58], [74, 78], [50, 84], [26, 78]], green)
    # Covers the outline between the head and the eyes.
    _ovals(18.5, 41, 10, 5, green, 0.0)
    _ovals(19, 33, 9, 9, Color.WHITE, 1.0)
    _eyes(33, 19, 5.6)
    _soft([[28, 66], [50, 60], [72, 66], [66, 76], [50, 80], [34, 76]], Color("#c8ee94"), 0.0)
    _shine(38, 48, 9, 3.4, 0.28)
    for spot in [[50, 43, 2.4], [58, 46, 1.8], [44, 41, 1.6]]:
        _oval(spot[0], spot[1], spot[2], spot[2], green.darkened(0.18), 0.0)
    _blush(26, 62)
    _ovals(3, 56, 0.9, 1.2, INK, 0.0)
    _mouth(64, 11.0)
    # A water lily.
    for k in range(5):
        var at := Vector2(50, 33) + Vector2.from_angle(PI + PI * k / 4.0) * 5.5
        _oval(at.x, at.y, 3.6, 4.4, Color("#ff9fc8"), 1.0)
    _oval(50, 33, 3.4, 2.8, Color("#ffe27a"), 1.0)


func _fox() -> void:
    var orange := Color("#f5843a")
    var cream := Color("#fff3de")
    _soft([[24, 104], [32, 82], [50, 76], [68, 82], [76, 104]], orange.darkened(0.10))
    _soft([[38, 104], [40, 86], [50, 90], [60, 86], [62, 104]], cream, 0.0)
    _both([[10, 40], [20, 10], [27, 8], [35, 24], [35, 50]], orange)
    _both([[18, 34], [24, 17], [30, 27], [30, 40]], Color("#5a2a3a"), 0.0)
    _soft([[50, 28], [72, 34], [84, 56], [70, 73], [50, 85], [30, 73], [16, 56], [28, 34]], orange)
    _both([[4, 62], [18, 58], [32, 57], [22, 71], [0, 83]], cream, 0.0)
    _oval(50, 72, 11, 11, cream, 0.0)
    _shine(41, 37, 8, 3.2)
    _blush(22, 65)
    _eyes(54, 14, 5.2)
    _soft([[44, 67], [50, 65], [56, 67], [50, 72]], INK, 0.0)
    _mouth(75, 5.0)
    # A green scarf.
    _soft([[24, 87], [38, 88], [50, 91], [62, 88], [76, 87], [74, 95], [50, 99], [26, 95]], Color("#2fa37a"))


func _cat() -> void:
    var fur := Color("#a78bfa")
    _soft([[26, 104], [32, 84], [50, 78], [68, 84], [74, 104]], fur.darkened(0.10))
    _both([[8, 38], [19, 9], [25, 9], [34, 28], [34, 48]], fur)
    _both([[17, 32], [22, 18], [29, 29], [29, 38]], Color("#ffb3d4"), 0.0)
    _soft([[50, 28], [70, 32], [83, 52], [76, 74], [50, 83], [24, 74], [17, 52], [30, 32]], fur)
    _shine(38, 38, 8, 3.0)
    Marks.draw_mark(self, "moon", Vector2(50, 38), 7.0, Color("#fff0a8"), -0.5)
    _oval(50, 68, 13, 9, fur.lightened(0.45), 0.0)
    _blush(23, 65)
    for side in [-1.0, 1.0]:
        for k in range(3):
            draw_line(Vector2(50 + side * 18, 66 + k * 3), Vector2(50 + side * 37, 61 + k * 6), Color(1, 1, 1, 0.85), 1.1, true)
    if mood == "happy":
        _eyes(54, 14.5, 5.6)
    else:
        if not _blinking():
            _ovals(14.5, 54, 7.2, 7.4, Color("#ffe66b"), 1.2)
        _eyes(54, 14.5, 5.0)
    _soft([[46, 62], [50, 61], [54, 62], [50, 66]], Color("#ff7aa8"), 0.0)
    _mouth(69, 5.0)
    _soft([[28, 84], [50, 89], [72, 84], [71, 90], [50, 95], [29, 90]], Color("#3f5bd0"))
    Marks.draw_mark(self, "star", Vector2(50, 95), 5.4, Color("#ffd84d"))


func _panda() -> void:
    var white := Color("#fbf8f2")
    var black := Color("#3a3550")
    _soft([[22, 104], [28, 84], [50, 78], [72, 84], [78, 104]], black)
    _soft([[38, 104], [40, 88], [60, 88], [62, 104]], white, 0.0)
    _ovals(26, 28, 12, 12, black)
    _ovals(26, 29, 5.5, 5.5, Color("#8a7fa8"), 0.0)
    _soft([[50, 24], [72, 30], [85, 54], [75, 76], [50, 84], [25, 76], [15, 54], [28, 30]], white)
    for side in [-1.0, 1.0]:
        _soft([[50 + side * 9, 50], [50 + side * 18, 43], [50 + side * 26, 52], [50 + side * 22, 64], [50 + side * 12, 62]], black, 0.0)
    if mood == "happy" or _blinking():
        _eyes(54, 17, 5.0, white)
    else:
        _ovals(17, 54, 5.8, 6.2, Color.WHITE, 0.0)
        _eyes(54, 17, 4.6)
        if mood == "sad":
            for side in [-1.0, 1.0]:
                draw_line(Vector2(50 + side * 11, 37), Vector2(50 + side * 22, 41), black, 2.2, true)
    _blush(30, 67)
    _soft([[45, 63], [50, 62], [55, 63], [50, 68]], black, 0.0)
    _mouth(71, 5.5)
    # Bamboo.
    draw_line(Vector2(84, 100), Vector2(82, 76), Color("#2f7a45"), 7.0, true)
    draw_line(Vector2(84, 100), Vector2(82, 76), Color("#7fd066"), 4.8, true)
    draw_line(Vector2(80, 88), Vector2(86, 88), Color("#2f7a45"), 1.4, true)
    _soft([[83, 80], [87, 69], [96, 65], [92, 76]], Color("#5cb84e"), 1.2)
    _soft([[81, 80], [74, 75], [70, 68], [79, 70]], Color("#7fd066"), 1.2)


func _owl() -> void:
    var brown := Color("#a8693f")
    _soft([[20, 104], [17, 62], [28, 32], [50, 26], [72, 32], [83, 62], [80, 104]], brown)
    _both([[12, 33], [24, 12], [31, 14], [31, 38]], brown)
    _both([[12, 34], [26, 34], [27, 46], [14, 44]], brown, 0.0)
    _soft([[32, 104], [32, 80], [50, 72], [68, 80], [68, 104]], Color("#f2d6a4"), 0.0)
    for row in range(2):
        for k in range(3 + row):
            draw_arc(Vector2(50 + (k - (2 + row) * 0.5) * 9, 86 + row * 8), 4.0, 0.2, PI - 0.2, 10, Color("#b8824f"), 1.6, true)
    _both([[24, 66], [34, 62], [33, 92], [26, 100]], brown.darkened(0.22))
    _ovals(14.5, 52, 16, 16, Color("#f7e3bd"))
    if mood != "happy" and not _blinking():
        _ovals(14.5, 52, 9.5, 9.5, Color("#ffb63d"), 1.2)
    _eyes(52, 14.5, 6.6)
    _hard([[45, 58], [55, 58], [50, 69 if mood != "happy" else 66]], Color("#ffa832"))
    if mood == "happy":
        _hard([[46.5, 67], [53.5, 67], [50, 72]], Color("#e07a28"), 1.2)
    _shine(38, 33, 7, 2.6, 0.20)
    # A monocle and bow tie.
    draw_arc(Vector2(64.5, 52), 14.0, 0.0, TAU, 32, Color("#ffd84d"), 2.2, true)
    draw_polyline(PackedVector2Array([Vector2(77, 58), Vector2(81, 70), Vector2(78, 84)]), Color("#ffd84d"), 1.2, true)
    _both([[1, 77], [12, 71], [13, 84]], Color("#c93f5f"), 1.4, true)
    _oval(50, 77.5, 3.4, 3.4, Color("#e8627f"), 1.2)


func _axolotl() -> void:
    var pink := Color("#ffb0c8")
    _soft([[28, 104], [33, 84], [50, 79], [67, 84], [72, 104]], pink.darkened(0.06))
    # Feathery gills.
    for side in [-1.0, 1.0]:
        for k in range(3):
            var from := Vector2(50 + side * 29, 44 + k * 10)
            var to := from + Vector2(side * 17, -13 + k * 11)
            draw_line(from, to, Color("#b83a72"), 6.4, true)
            draw_line(from, to, Color("#ff6fa5"), 4.0, true)
            for n in range(4):
                var at := from.lerp(to, 0.35 + n * 0.21)
                for way in [-1.0, 1.0]:
                    var across: Vector2 = (to - from).normalized().orthogonal() * way * 5.0
                    draw_line(at, at + across + Vector2(side * 2.0, 0), Color("#ff6fa5"), 1.8, true)
    _soft([[50, 30], [72, 36], [84, 56], [73, 75], [50, 82], [27, 75], [16, 56], [28, 36]], pink)
    _soft([[30, 68], [50, 62], [70, 68], [64, 76], [50, 79], [36, 76]], Color("#ffe1ea"), 0.0)
    _shine(38, 41, 9, 3.4, 0.40)
    for spot in [[60, 38, 2.0], [66, 42, 1.5], [55, 35, 1.4]]:
        _oval(spot[0], spot[1], spot[2], spot[2], Color("#f07fa5"), 0.0)
    _blush(24, 66)
    _eyes(56, 19, 5.2)
    _mouth(65, 9.0)


# ---- earned ----
func _slime() -> void:
    var green := Color("#3fe0a0")
    _soft([[12, 92], [20, 62], [32, 40], [50, 30], [68, 40], [80, 62], [88, 92], [70, 97], [50, 95], [30, 97]], green, 1.8)
    _soft([[24, 88], [30, 62], [42, 46], [56, 44], [50, 60], [38, 84]], Color(green.lightened(0.45), 0.55), 0.0)
    for bubble in [[70, 74, 4.4], [63, 86, 2.8], [77, 85, 2.4], [30, 84, 2.2]]:
        _oval(bubble[0], bubble[1], bubble[2], bubble[2], Color(1, 1, 1, 0.35), 0.0)
    _shine(38, 49, 4.4, 8.0, 0.60)
    _shine(34, 62, 2.2, 3.0, 0.60)
    # A sprout.
    draw_line(Vector2(50, 31), Vector2(51, 19), Color("#2b8a4f"), 2.6, true)
    _soft([[51, 20], [57, 11], [68, 10], [63, 19]], Color("#a8e85c"), 1.3)
    _soft([[51, 20], [46, 12], [36, 12], [41, 20]], Color("#7fd04a"), 1.3)
    _blush(22, 76)
    _eyes(67, 13.5, 6.0)
    _mouth(77, 7.0)


func _knight() -> void:
    var steel := Color("#c4cfe6")
    _soft([[16, 104], [22, 86], [50, 78], [78, 86], [84, 104]], steel.darkened(0.12))
    _oval(50, 93, 7, 7, Color("#ffd35c"))
    Marks.draw_mark(self, "star", Vector2(50, 93), 4.6, Color("#b8473a"))
    # Plume.
    _soft([[48, 25], [52, 10], [66, 4], [84, 10], [90, 28], [84, 46], [78, 34], [68, 24]], Color("#e8465a"))
    _soft([[56, 18], [68, 12], [80, 18], [82, 30], [72, 21]], Color("#ff8a94"), 0.0)
    _soft([[50, 20], [70, 26], [80, 46], [78, 74], [62, 85], [50, 88], [38, 85], [22, 74], [20, 46], [30, 26]], steel)
    _shine(36, 34, 5, 9, 0.55)
    # The face is in shadow, with bright eyes.
    _soft([[27, 48], [50, 44], [73, 48], [71, 62], [57, 64], [50, 70], [43, 64], [29, 62]], Color("#1f1a3d"), 1.8)
    _eyes(55, 12, 4.8, Color("#ffe27a"))
    _hard([[47.5, 22], [52.5, 22], [52, 45], [48, 45]], Color("#ffd35c"), 1.2)
    for side in [-1.0, 1.0]:
        for k in range(3):
            draw_line(Vector2(50 + side * 9, 73 + k * 4), Vector2(50 + side * 17, 71 + k * 4), Color("#56618a"), 1.8, true)
        _oval(50 + side * 28, 55, 3, 3, Color("#ffd35c"), 1.2)


func _wizard() -> void:
    var fur := Color("#b9c0dc")
    var robe := Color("#5b3fc4")
    _soft([[18, 104], [26, 86], [50, 79], [74, 86], [82, 104]], robe)
    _hard([[43, 84], [57, 84], [50, 100]], Color("#ffd84d"), 1.2)
    _ovals(27, 47, 15, 15, fur)
    _ovals(28, 47, 9, 9, Color("#ffb8cc"), 0.0)
    _soft([[50, 38], [69, 45], [75, 60], [64, 75], [50, 84], [36, 75], [25, 60], [31, 45]], fur)
    _soft([[38, 68], [50, 64], [62, 68], [58, 78], [50, 83], [42, 78]], Color("#f4f6ff"), 0.0)
    _blush(19, 68)
    for side in [-1.0, 1.0]:
        for k in range(2):
            draw_line(Vector2(50 + side * 10, 72 + k * 2), Vector2(50 + side * 28, 69 + k * 6), Color(1, 1, 1, 0.85), 1.1, true)
    _eyes(61, 11.5, 4.8)
    _oval(50, 69, 3.6, 2.8, Color("#e8557f"), 1.0)
    _mouth(75, 4.4)
    # Hat.
    _soft([[30, 46], [38, 24], [50, 5], [60, 2], [66, 10], [58, 12], [62, 26], [70, 46]], robe)
    _soft([[16, 48], [30, 41], [50, 39], [70, 41], [84, 48], [70, 53], [50, 51], [30, 53]], robe.lightened(0.12))
    _soft([[33, 41], [50, 37], [67, 41], [66, 45], [50, 42], [34, 45]], Color("#ffd84d"), 1.0)
    Marks.draw_mark(self, "star", Vector2(50, 26), 5.4, Color("#ffe98a"), 0.2)
    Marks.draw_mark(self, "sparkle", Vector2(65, 9), 5.4, Color("#fff6c4"))
    # Staff.
    draw_line(Vector2(87, 102), Vector2(85, 64), Color("#5a3420"), 4.6, true)
    draw_line(Vector2(87, 102), Vector2(85, 64), Color("#a0683f"), 2.8, true)
    ThemeScene.glow(self, Vector2(85, 59), 13.0, Color("#7df3ff", 0.75))
    Marks.draw_mark(self, "gem", Vector2(85, 59), 6.0, Color("#5fe0ff"))


func _golem() -> void:
    var stone := Color("#8f95b8")
    var crystal := Color("#6fe8ff")
    _hard([[8, 104], [14, 84], [32, 78], [68, 78], [86, 84], [92, 104]], stone.darkened(0.15))
    for gem in [[25, 34, -0.55, 23], [37, 26, -0.22, 25], [66, 26, 0.25, 22], [77, 36, 0.6, 22]]:
        var way := Vector2.from_angle(-PI / 2.0 + gem[2])
        var foot := Vector2(gem[0], gem[1])
        var across := way.orthogonal() * 5.0
        var tip: Vector2 = foot + way * gem[3]
        _shape(PackedVector2Array([foot - across, foot + way * gem[3] * 0.65 - across, tip, foot + way * gem[3] * 0.65 + across, foot + across]), crystal)
        draw_line(foot, tip, Color(1, 1, 1, 0.6), 1.4, true)
    _hard([[26, 32], [44, 25], [68, 28], [83, 44], [84, 68], [70, 84], [34, 85], [17, 70], [16, 46]], stone, 1.8)
    _hard([[26, 32], [44, 25], [68, 28], [62, 38], [36, 40]], stone.lightened(0.22), 0.0)
    _hard([[84, 68], [70, 84], [34, 85], [40, 78], [66, 76]], stone.darkened(0.20), 0.0)
    draw_polyline(PackedVector2Array([Vector2(74, 36), Vector2(69, 43), Vector2(74, 49)]), stone.darkened(0.45), 1.6, true)
    draw_polyline(PackedVector2Array([Vector2(22, 60), Vector2(27, 66), Vector2(24, 73)]), stone.darkened(0.45), 1.6, true)
    # Moss.
    _soft([[17, 50], [24, 35], [36, 30], [38, 37], [28, 44], [22, 56]], Color("#6cc46b"), 1.2)
    _ovals(14, 56, 10, 8.5, Color("#2b2850"), 1.5)
    ThemeScene.glow(self, Vector2(36, 56), 13.0, Color(crystal, 0.6))
    ThemeScene.glow(self, Vector2(64, 56), 13.0, Color(crystal, 0.6))
    _eyes(56, 14, 4.8, Color("#b8f8ff"))
    _mouth(72, 7.0, Color("#2b2850"))
    Marks.draw_mark(self, "gem", Vector2(50, 95), 6.5, crystal)


func _lion() -> void:
    var fur := Color("#ffc65c")
    var mane := Color("#b85a24")
    _soft([[26, 104], [32, 86], [50, 80], [68, 86], [74, 104]], fur.darkened(0.08))
    for layer in [[44.0, 35.0, mane, 0.0], [37.0, 31.0, Color("#e07f32"), 0.5]]:
        var points: Array = []
        for k in range(28):
            var at: Vector2 = Vector2(50, 55) + Vector2.from_angle(TAU * (k + layer[3] * 2.0) / 28.0) * (layer[0] if k % 2 == 0 else layer[1])
            points.append([at.x, at.y])
        _soft(points, layer[2], 1.4)
    _ovals(22, 35, 7.5, 7.5, fur)
    _ovals(22, 36, 3.6, 3.6, Color("#e88a5c"), 0.0)
    _soft([[50, 31], [67, 36], [76, 55], [68, 74], [50, 81], [32, 74], [24, 55], [33, 36]], fur)
    _shine(41, 40, 7, 3, 0.35)
    _ovals(6.5, 69, 8, 7, Color("#fff1cf"), 0.0)
    _blush(20, 65)
    _eyes(54, 12.5, 5.2)
    _soft([[43, 62], [50, 60], [57, 62], [50, 69]], Color("#6b2b24"), 0.0)
    _mouth(73, 5.0)
    # Crown.
    _hard([[33, 31], [29, 11], [40, 20], [50, 6], [60, 20], [71, 11], [67, 31]], Color("#ffe04d"), 1.6)
    _hard([[33, 31], [32, 26], [68, 26], [67, 31]], Color("#f0a52c"), 0.0)
    for gem in [[50, 22, "#ff5c7a"], [38, 24, "#5cd6ff"], [62, 24, "#5cd6ff"]]:
        _oval(gem[0], gem[1], 2.6, 2.8, Color(str(gem[2])), 1.0)


func _phoenix() -> void:
    ThemeScene.glow(self, Vector2(50, 54), 50.0, Color("#ffb83d", 0.50 + 0.15 * sin(time * 3.0)))
    # Wings of fire.
    for side in [-1.0, 1.0]:
        for layer in [[0.0, "#d9302c"], [7.0, "#ff7a2c"], [14.0, "#ffc445"]]:
            var sway := sin(time * 2.6 + layer[0]) * 2.2
            var inset: float = layer[0]
            _soft([[50 + side * 14, 94], [50 + side * (40 - inset), 88], [50 + side * (46 - inset + sway), 56 + inset], [50 + side * (40 - inset), 34 + inset + sway], [50 + side * (33 - inset * 0.6), 56], [50 + side * 18, 66]], Color(str(layer[1])), 1.2)
    _soft([[30, 104], [34, 82], [50, 74], [66, 82], [70, 104]], Color("#f0592c"))
    _soft([[40, 104], [42, 88], [50, 84], [58, 88], [60, 104]], Color("#ffd35c"), 0.0)
    # A crest of flames.
    for plume in [[-15.0, 23.0, "#d9302c"], [15.0, 23.0, "#d9302c"], [-8.0, 14.0, "#ff7a2c"], [8.0, 14.0, "#ff7a2c"], [0.0, 6.0, "#ffd24d"]]:
        var sway := sin(time * 4.0 + plume[0]) * 3.0
        _soft([[50 + plume[0] * 0.5 - 6, 40], [50 + plume[0] - 6, plume[1] + 14], [50 + plume[0] * 1.3 + sway, plume[1]], [50 + plume[0] + 6, plume[1] + 14], [50 + plume[0] * 0.5 + 6, 40]], Color(str(plume[2])), 1.2)
    _soft([[50, 30], [67, 36], [75, 54], [67, 72], [50, 79], [33, 72], [25, 54], [33, 36]], Color("#f5642f"))
    _ovals(13, 54, 11, 12, Color("#ffd98a"), 0.0)
    _shine(41, 38, 6, 2.6, 0.35)
    _eyes(54, 13, 5.4)
    _hard([[43, 61], [57, 61], [50, 74 if mood != "happy" else 69]], Color("#ffcb3d"))
    if mood == "happy":
        _hard([[45.5, 70], [54.5, 70], [50, 77]], Color("#e08a1f"), 1.2)
    _blush(22, 67, Color("#ff3d5c"))


# ---- premium ----
# The studio's colors: a purple dragon with golden horns. It puffs out a little fire every few seconds.
func _dragon() -> void:
    var purple := Color("#8f5cf0")
    var gold := Color("#ffc94d")
    var flap := sin(time * 3.0) * 4.0
    for side in [-1.0, 1.0]:
        var wing := Color("#7d50e0")
        _hard([[50 + side * 14, 88], [50 + side * 26, 56], [50 + side * 46, 30 + flap], [50 + side * 41, 48 + flap * 0.8], [50 + side * 47, 58 + flap * 0.6], [50 + side * 40, 68 + flap * 0.4], [50 + side * 45, 80 + flap * 0.3], [50 + side * 34, 82], [50 + side * 30, 94]], wing)
        for tip in [[46.0, 30.0 + flap, 2.4], [47.0, 58.0 + flap * 0.6, 1.5], [45.0, 80.0 + flap * 0.3, 1.5]]:
            draw_line(Vector2(50 + side * 22, 76), Vector2(50 + side * tip[0], tip[1]), Color("#4a2a9c"), tip[2], true)
    _soft([[28, 104], [32, 84], [50, 77], [68, 84], [72, 104]], purple.darkened(0.08))
    _soft([[38, 104], [40, 87], [50, 83], [60, 87], [62, 104]], Color("#ffe7b8"), 1.0)
    for k in range(2):
        draw_line(Vector2(40, 92 + k * 6), Vector2(60, 92 + k * 6), Color("#d9a868"), 1.4, true)
    # Horns, ear fins and forehead spikes.
    _both([[12, 36], [17, 20], [29, 8], [31, 11], [27, 24], [24, 40]], gold)
    _both([[24, 46], [34, 35], [33, 44], [35, 51], [27, 56]], Color("#c08cff"))
    for spike in [[50, 17, 5.0], [41, 23, 3.6], [59, 23, 3.6]]:
        _hard([[spike[0] - spike[2], 35], [spike[0], spike[1]], [spike[0] + spike[2], 35]], Color("#5f35b8"), 1.2)
    _soft([[50, 29], [68, 34], [78, 51], [71, 66], [64, 78], [50, 83], [36, 78], [29, 66], [22, 51], [32, 34]], purple)
    _soft([[32, 71], [40, 62], [50, 60], [60, 62], [68, 71], [61, 78], [50, 81], [39, 78]], Color("#c9a3ff"), 0.0)
    _shine(39, 39, 8, 3.2, 0.35)
    for scale_at in [[50, 40], [45, 45], [55, 45]]:
        Marks.draw_mark(self, "gem", Vector2(scale_at[0], scale_at[1]), 2.4, Color("#b98cff"))
    _ovals(5, 66, 1.4, 1.1, INK, 0.0)
    if mood != "happy" and not _blinking():
        _ovals(14.5, 53, 7.4, 7.8, Color("#8ff5ff"), 1.2)
    _eyes(53, 14.5, 5.4)
    _blush(23, 66)
    _mouth(72, 6.0)
    if mood != "happy":
        _both([[4.5, 73.5], [8, 72.5], [6.4, 77.5]], Color.WHITE, 0.8, true)
    var puff := fposmod(time, 4.2)
    if moving and puff < 1.5 and mood != "sad":
        var strength := sin(puff / 1.5 * PI)
        var reach := 20.0 * strength
        ThemeScene.glow(self, Vector2(50, 84), 12.0 + reach, Color("#ff9a3d", 0.6 * strength))
        for flame in [[1.0, "#ff5a2c"], [0.7, "#ffa53d"], [0.4, "#fff0a0"]]:
            var wide: float = 10.0 * flame[0] * strength + 0.6
            var tall: float = reach * flame[0] + 1.5
            _soft([[50, 75], [50 + wide, 77 + tall * 0.55], [50 + sin(time * 20.0) * 1.4, 77 + tall], [50 - wide, 77 + tall * 0.55]], Color(str(flame[1])), 0.0)


# Its rainbow mane ripples.
func _unicorn() -> void:
    var white := Color("#fffaff")
    var colors := ["#ff7aa8", "#ffb35c", "#ffe66b", "#7fe8a8", "#6fc8ff", "#b48cff"]
    for k in range(6):
        for side in [-1.0, 1.0]:
            var sway := sin(time * 2.2 + k * 0.8) * 2.4
            var out := 35.0 - k * 4.2
            _strand([[50 + side * 8, 28], [50 + side * (out - 9), 22 + k * 3], [50 + side * (out + sway), 46 + k * 2], [50 + side * (out - 2 - sway), 70], [50 + side * (out + 1 + sway), 88 + k]], Color(colors[k]), 6.6)
    _soft([[32, 104], [36, 82], [50, 76], [64, 82], [68, 104]], white.darkened(0.05))
    _both([[11, 34], [17, 14], [22, 14], [25, 38]], white)
    _both([[15, 31], [19, 19], [21, 33]], Color("#ffb8dc"), 0.0)
    _soft([[50, 29], [66, 34], [72, 50], [66, 66], [66, 78], [50, 87], [34, 78], [34, 66], [28, 50], [34, 34]], white)
    _soft([[35, 74], [42, 68], [50, 67], [58, 68], [65, 74], [60, 82], [50, 86], [40, 82]], Color("#ffd0e6"), 0.0)
    # Golden horn.
    ThemeScene.glow(self, Vector2(50, 17), 22.0, Color("#fff2a0", 0.55 + 0.25 * sin(time * 3.0)))
    _hard([[43.5, 34], [50, 2], [56.5, 34]], Color("#ffd84d"), 1.6)
    for k in range(3):
        draw_line(Vector2(45.5 + k * 1.1, 29 - k * 8), Vector2(55.2 - k * 1.5, 25 - k * 8), Color("#c98a1f"), 1.5, true)
    for k in range(3):
        _soft([[50, 30], [43 + k * 8, 33], [40 + k * 10, 43], [48 + k * 2, 38]], Color(colors[[0, 3, 5][k]]), 1.0)
    _ovals(5.5, 75, 1.5, 1.9, Color("#d9679a"), 0.0)
    _blush(17, 66)
    _eyes(57, 13, 5.6)
    if mood == "calm" and not _blinking():
        for side in [-1.0, 1.0]:
            draw_line(Vector2(50 + side * 17, 53), Vector2(50 + side * 21, 50), INK, 1.5, true)
    _mouth(80, 4.6)
    Marks.draw_mark(self, "sparkle", Vector2(50, 4), 5.0 + sin(time * 3.0) * 1.6, Color("#ffffff"))


# A hamster whose helmet glints. A ringed planet drifts by.
func _astronaut() -> void:
    var drift := fposmod(time * 4.0 + 8.0, 124.0) - 12.0
    Marks.draw_mark(self, "planet", Vector2(drift, 14.0 - lift), 8.0, Color("#ff9f6b"), 0.2)
    var suit := Color("#eef2ff")
    _soft([[14, 104], [20, 88], [36, 82], [64, 82], [80, 88], [86, 104]], suit)
    _hard([[31, 92], [43, 92], [43, 102], [31, 102]], Color("#3f6fe0"), 1.2)
    Marks.draw_mark(self, "star", Vector2(37, 97), 3.8, Color("#ffe27a"))
    var lights := [Color("#ff5c7a"), Color("#ffd84d"), Color("#5ce68a")]
    for k in range(3):
        var on := not moving or int(time * 2.0) % 3 == k
        _oval(58 + k * 6, 96, 2.0, 2.0, lights[k] if on else lights[k].darkened(0.5), 0.8)
    _both([[33, 48], [43, 46], [44, 64], [33, 64]], Color("#ff7a4d"))
    _oval(50, 52, 37, 36, suit, 1.8)
    _oval(50, 53, 30, 28, Color("#26306b"), 1.6)
    var fur := Color("#f0a860")
    _ovals(15, 37, 6, 6, fur)
    _ovals(15, 37.5, 3, 3, Color("#ffc4d0"), 0.0)
    _soft([[50, 33], [64, 38], [73, 56], [66, 72], [50, 77], [34, 72], [27, 56], [36, 38]], fur)
    _soft([[50, 46], [56, 56], [68, 60], [62, 71], [50, 75], [38, 71], [32, 60], [44, 56]], Color("#fff4e0"), 0.0)
    _blush(17, 63)
    _eyes(54, 11.5, 4.8)
    _oval(50, 60, 2.6, 2.0, Color("#e8557f"), 0.8)
    _mouth(65, 4.4)
    draw_arc(Vector2(50, 53), 25.5, PI * 1.08, PI * 1.40, 16, Color(1, 1, 1, 0.75), 3.4, true)
    if moving:
        # A glint slides across the glass.
        var slide := fposmod(time, 3.6) / 0.9
        if slide < 1.0:
            var x := 30.0 + slide * 34.0
            var fade := Color(1, 1, 1, 0.55 * sin(slide * PI))
            draw_colored_polygon(PackedVector2Array([Vector2(x, 36), Vector2(x + 6, 36), Vector2(x - 2, 70), Vector2(x - 8, 70)]), fade)
    draw_line(Vector2(78, 25), Vector2(84, 10), Color("#8f9cc8"), 2.2, true)
    _oval(84, 9, 3.4, 3.4, Color("#ff5c7a") if not moving or fposmod(time, 1.2) < 0.6 else Color("#8a2f4a"), 1.2)


# A red panda. Its headband flutters, and its sword gleams.
func _ninja() -> void:
    var fur := Color("#d9633a")
    var cloth := Color("#2b2850")
    draw_line(Vector2(22, 100), Vector2(91, 17), Color("#171430"), 6.2, true)
    draw_line(Vector2(76, 35), Vector2(91, 17), Color("#e8c24d"), 3.6, true)
    _oval(76, 35, 5.6, 5.6, Color("#ffd84d"), 1.4)
    if moving and fposmod(time, 3.0) < 0.6:
        Marks.draw_mark(self, "sparkle", Vector2(90, 17), 8.0 * sin(fposmod(time, 3.0) / 0.6 * PI), Color.WHITE)
    # Headband tails.
    for k in range(2):
        var ribbon: Array = []
        for n in range(5):
            ribbon.append([23.0 - n * 5.2, 42.0 + k * 8 + n * 2.0 + sin(time * 5.0 - n * 0.9 + k) * 2.6])
        for n in range(4, -1, -1):
            ribbon.append([23.0 - n * 5.2, 48.0 + k * 8 + n * 2.6 + sin(time * 5.0 - n * 0.9 + k) * 2.6])
        _hard(ribbon, Color("#e8354d"), 1.2)
    _soft([[20, 104], [28, 86], [50, 79], [72, 86], [80, 104]], cloth)
    draw_line(Vector2(35, 84), Vector2(58, 103), Color("#6b63a8"), 2.6, true)
    draw_line(Vector2(65, 84), Vector2(42, 103), Color("#6b63a8"), 2.6, true)
    _both([[14, 34], [24, 14], [34, 18], [35, 40]], fur)
    _both([[20, 32], [26, 21], [31, 25], [30, 36]], Color("#fff3e0"), 0.0)
    _soft([[50, 28], [70, 33], [82, 54], [72, 74], [50, 83], [28, 74], [18, 54], [30, 33]], fur)
    for side in [-1.0, 1.0]:
        _soft([[50 + side * 8, 52], [50 + side * 18, 46], [50 + side * 28, 54], [50 + side * 25, 63], [50 + side * 12, 62]], Color("#fff3e0"), 0.0)
        draw_line(Vector2(50 + side * 18, 61), Vector2(50 + side * 23, 67), Color("#8a3324"), 4.0, true)
    _eyes(55, 15.5, 5.2)
    # Mask and headband.
    _soft([[21, 64], [36, 65], [50, 62], [64, 65], [79, 64], [71, 77], [50, 85], [29, 77]], cloth)
    if mood == "happy":
        draw_arc(Vector2(50, 69), 7.0, PI * 0.15, PI * 0.85, 12, Color("#8f86d0"), 1.8, true)
    elif mood == "sad":
        draw_arc(Vector2(50, 80), 6.0, PI * 1.2, PI * 1.8, 12, Color("#8f86d0"), 1.8, true)
    else:
        draw_line(Vector2(44, 72), Vector2(56, 72), Color("#6b63a8"), 1.6, true)
    _soft([[21, 41], [35, 34], [50, 32], [65, 34], [79, 41], [78, 49], [64, 43], [50, 41], [36, 43], [22, 49]], Color("#e8354d"))
    _soft([[40, 33], [50, 31], [60, 33], [60, 41], [50, 40], [40, 41]], Color("#dfe6f7"), 1.2)
    Marks.draw_mark(self, "petal", Vector2(50, 36.5), 3.4, Color("#e8354d"), 0.0)


# It floats, its edge ripples, and its lantern flickers.
func _ghost() -> void:
    var float_up := sin(time * 1.8) * 2.4
    var white := Color("#eef0ff")
    ThemeScene.glow(self, Vector2(48, 50 + float_up), 48.0, Color("#b7a8ff", 0.65))
    var points: Array = [[16, 76 + float_up], [17, 46 + float_up], [29, 22 + float_up], [48, 14 + float_up], [67, 22 + float_up], [79, 46 + float_up], [80, 76 + float_up]]
    for k in range(7):
        var x := 80.0 - k * 10.6
        points.append([x, (92.0 if k % 2 == 0 else 80.0) + float_up * 0.5 + sin(time * 3.0 + k * 1.3) * 2.0])
    _soft(points, white, 1.8)
    _soft([[24, 70 + float_up], [24, 48 + float_up], [34, 29 + float_up], [40, 32 + float_up], [33, 52 + float_up]], Color(1, 1, 1, 0.75), 0.0)
    _soft([[70, 34 + float_up], [76, 52 + float_up], [75, 78 + float_up], [67, 80 + float_up], [70, 56 + float_up]], Color("#c3c0f5", 0.8), 0.0)
    for side in [-1.0, 1.0]:
        _eye(48 + side * 12.5, 44 + float_up, 6.4, side)
        _oval(48 + side * 22, 55 + float_up, 4.4, 2.8, Color("#ff8ac4", 0.60), 0.0)
    _mouth(56 + float_up, 5.6, INK, 48.0)
    # Lantern.
    var flicker := 0.75 + 0.15 * sin(time * 9.0) + 0.10 * sin(time * 23.0)
    var hang := Vector2(84, 66 + float_up + sin(time * 2.0) * 1.0)
    ThemeScene.glow(self, hang + Vector2(0, 9), 24.0, Color("#ffc94d", flicker * 0.8))
    _soft([[70, 60 + float_up], [82, 57 + float_up], [88, 63 + float_up], [82, 69 + float_up], [71, 70 + float_up]], white, 1.4)
    draw_line(hang - Vector2(0, 4), hang + Vector2(0, 3), Color("#5a3f2a"), 1.8, true)
    _hard([[hang.x - 6, hang.y + 4], [hang.x + 6, hang.y + 4], [hang.x + 7.5, hang.y + 17], [hang.x - 7.5, hang.y + 17]], Color("#ffd76b"), 1.6)
    Marks.draw_mark(self, "flame", hang + Vector2(0, 11), 4.4, Color("#ff8a2c"))
    _hard([[hang.x - 8, hang.y + 5], [hang.x, hang.y], [hang.x + 8, hang.y + 5]], Color("#6b4a8a"), 1.2)
    if moving and mood != "sad":
        for k in range(3):
            var turn := time * 1.2 + k * TAU / 3.0
            Marks.draw_mark(self, "sparkle", Vector2(48 + cos(turn) * 40.0, 50 + sin(turn) * 12.0 + float_up), 2.6, Color("#fff6c4", 0.5 + 0.5 * sin(turn)))


# A parrot captain. The sea rolls past, and its feathers and earring sway.
func _pirate() -> void:
    for layer in [[72.0, "#3fa8dc", 1.0], [80.0, "#1f7fc0", -1.4]]:
        var sea := PackedVector2Array()
        for k in range(17):
            sea.append(Vector2(2.0 + k * 6.0, layer[0] - lift + sin(k * 0.9 + time * layer[2]) * 2.4))
        sea.append(Vector2(98, 90))
        sea.append(Vector2(90, 98))
        sea.append(Vector2(10, 98))
        sea.append(Vector2(2, 90))
        draw_colored_polygon(sea, Color(str(layer[1])))
    var red := Color("#f04a4a")
    for side in [-1.0, 1.0]:
        for feather in [[0.0, "#3f7fe0"], [4.0, "#ffd24d"]]:
            var sway := sin(time * 2.4 + feather[0]) * 2.0
            _soft([[50 + side * 16, 84], [50 + side * (34 - feather[0]), 70 + feather[0] + sway], [50 + side * (39 - feather[0]), 88 + sway], [50 + side * (31 - feather[0]), 102]], Color(str(feather[1])), 1.3)
    _soft([[28, 104], [32, 82], [50, 74], [68, 82], [72, 104]], Color("#2f4a9c"))
    _hard([[41, 83], [59, 83], [55, 104], [45, 104]], Color("#fff6e4"), 1.2)
    for k in range(2):
        _oval(50, 90 + k * 8, 1.6, 1.6, Color("#ffc94d"), 0.8)
    _soft([[50, 28], [69, 35], [78, 54], [68, 74], [50, 80], [32, 74], [22, 54], [31, 35]], red)
    _ovals(14, 55, 12, 12.5, Color("#fff4e8"), 0.0)
    _eye(36, 55, 5.4, -1.0)
    # Eyepatch.
    draw_line(Vector2(27, 43), Vector2(77, 62), Color("#2a2340"), 2.4, true)
    _soft([[54, 48], [64, 46], [74, 50], [72, 60], [64, 64], [56, 60]], Color("#2a2340"), 0.0)
    _shine(61, 51, 3.4, 1.4, 0.30)
    _soft([[42, 60], [50, 56], [58, 60], [56, 70], [51, 77 if mood != "happy" else 73], [45, 70]], Color("#ffb53d"))
    draw_line(Vector2(47, 62), Vector2(47, 63), INK, 1.6, true)
    if mood == "happy":
        _soft([[45, 73], [55, 73], [50, 80]], Color("#d9802a"), 1.2)
    elif mood == "sad":
        draw_line(Vector2(28, 43), Vector2(38, 40), Color("#7a1f2a"), 2.0, true)
    var swing := sin(time * 2.8) * 1.4
    draw_arc(Vector2(23 + swing, 67), 3.6, 0.0, TAU, 16, Color("#ffd84d"), 1.8, true)
    # Hat.
    _soft([[10, 40], [18, 20], [32, 24], [50, 6], [68, 24], [82, 20], [90, 40], [70, 35], [50, 33], [30, 35]], Color("#2a2340"))
    draw_polyline(PackedVector2Array([Vector2(11, 39), Vector2(30, 34.5), Vector2(50, 32.5), Vector2(70, 34.5), Vector2(89, 39)]), Color("#ffd24d"), 2.6, true)
    Marks.draw_mark(self, "star", Vector2(50, 22), 7.0, Color("#ffd24d"))
    var tip := sin(time * 2.0) * 3.0
    _soft([[70, 26], [76, 10], [88 + tip, 4], [88 + tip * 0.5, 14], [78, 26]], Color("#5ce0a0"), 1.2)


# Its antenna flashes, its chest light pulses, and a line scans its screen.
func _robot() -> void:
    var metal := Color("#8fe4f5")
    var pulse := 0.5 + 0.5 * sin(time * 3.2)
    draw_line(Vector2(50, 24), Vector2(50, 12), Color("#4a7f9c"), 3.2, true)
    ThemeScene.glow(self, Vector2(50, 10), 8.0 + pulse * 9.0, Color("#ffe04d", 0.8))
    _oval(50, 10, 5.0, 5.0, Color("#ffd23f").lightened(pulse * 0.4))
    _soft([[22, 104], [26, 88], [50, 82], [74, 88], [78, 104]], metal.darkened(0.18))
    ThemeScene.glow(self, Vector2(50, 95), 9.0 + pulse * 5.0, Color("#ff7ad0", 0.75))
    Marks.draw_mark(self, "heart", Vector2(50, 95), 4.6 + pulse * 1.0, Color("#ff5cae"))
    _both([[31, 46], [41, 43], [43, 54], [41, 66], [31, 64]], Color("#ff9a4d"))
    _soft([[20, 34], [32, 24], [50, 22], [68, 24], [80, 34], [82, 55], [79, 74], [68, 83], [50, 85], [32, 83], [21, 74], [18, 55]], metal, 1.8)
    _shine(34, 30, 9, 2.6, 0.60)
    for bolt in [[26, 34], [74, 34], [27, 77], [73, 77]]:
        _oval(bolt[0], bolt[1], 1.7, 1.7, Color("#4a8fa8"), 0.0)
    _soft([[26, 42], [36, 36], [64, 36], [74, 42], [75, 56], [72, 70], [62, 75], [38, 75], [28, 70], [25, 56]], Color("#10204d"), 1.8)
    if moving:
        var scan := 39.0 + fposmod(time * 14.0, 33.0)
        draw_line(Vector2(29, scan), Vector2(71, scan), Color("#5ff0ff", 0.30), 1.8, true)
    for k in range(5):
        draw_line(Vector2(30, 42 + k * 7), Vector2(70, 42 + k * 7), Color("#5ff0ff", 0.07), 1.0)
    var light := Color("#6ff5ff")
    ThemeScene.glow(self, Vector2(38, 53), 12.0, Color(light, 0.40))
    ThemeScene.glow(self, Vector2(62, 53), 12.0, Color(light, 0.40))
    _eyes(53, 12, 6.0, light)
    _mouth(64, 7.0, light)
    draw_line(Vector2(73, 95), Vector2(83, 91), Color("#4a7f9c"), 4.0, true)
    draw_line(Vector2(83, 91), Vector2(90, 78 + sin(time * 3.0) * 2.0), Color("#4a7f9c"), 4.0, true)
    _oval(83, 91, 2.6, 2.6, Color("#ff9a4d"), 1.0)
    _oval(90, 75 + sin(time * 3.0) * 2.0, 5.4, 5.4, metal)
