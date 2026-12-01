extends Control
# Phase 66: draws the avatar frames at any size, with no picture files. Names, prices and unlocks are in economy.gd.
# Every frame in Economy.AVATAR_FRAMES needs a line in LIVING, a function named after its id, and a line in _draw().
#
# Everything is drawn on a 100 x 100 square, on top of the avatar. The avatar fills the middle, from about 12 to 88. Keep
# large decorations near the edges and corners, so they don't cover its face.
# "living" frames move. Every premium frame does. Movement depends only on the clock, so it carries on smoothly when a new
# page opens. Lights always fade slowly and never flash. Frames never take taps.
const Marks = preload("res://scripts/theme_marks.gd")
const ThemeScene = preload("res://scripts/theme_scene.gd")
const FRAME_TIME := 1.0 / 30.0
# Where everything is when nothing moves.
const STILL_TIME := 1.0
# How much bigger a frame is than its avatar.
const SCALE := 1.32
# The band goes around the avatar's edge. INSET is how far in its middle is, and WIDE is how thick it is.
const INSET := 8.25
const WIDE := 9.5
const CORNER := 13.0
const CORNERS := [0.125, 0.375, 0.625, 0.875]

const LIVING := {
    "classic": false,
    "bronze": false, "vine": false, "ocean": false, "candy": false, "gears": false, "frost": false,
    "arena": false, "moon": false, "royal": false, "laurel": false, "gem": false,
    # The hardest frame to earn (all 200 game achievements) is the only earned one that moves.
    "eternal": true,
    "dragon": true, "legend": true, "butterfly": true, "storm": true, "arcade": true, "koi": true, "orbit": true,
}

var id := "classic"
var moving := false
var since_drawn := 0.0
# The clock, for whatever is being drawn now.
var time := STILL_TIME
# Tests use this to draw a chosen moment. Below 0, the real clock is used.
var chosen_time := -1.0


# can_move is false in games and when Reduce Motion is on. Only "living" frames ever move.
static func make(frame_id: String, can_move: bool = false) -> Control:
    var frame = new()
    frame.id = frame_id if LIVING.has(frame_id) else "classic"
    frame.moving = can_move and bool(LIVING[frame.id])
    frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return frame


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
    draw_set_transform((size - Vector2(side, side)) * 0.5, 0.0, Vector2.ONE * side / 100.0)
    match id:
        "classic": _classic()
        "bronze": _bronze()
        "vine": _vine()
        "ocean": _ocean()
        "candy": _candy()
        "gears": _gears()
        "frost": _frost()
        "arena": _arena()
        "moon": _moon()
        "royal": _royal()
        "laurel": _laurel()
        "gem": _gem()
        "eternal": _eternal()
        "dragon": _dragon()
        "legend": _legend()
        "butterfly": _butterfly()
        "storm": _storm()
        "arcade": _arcade()
        "koi": _koi()
        "orbit": _orbit()
    draw_set_transform(Vector2.ZERO)


# ---- drawing tools ----
# A place on the band. t goes clockwise from 0 at the top middle to 1. In the result, x points along the band and y points
# to the middle of the frame.
func _spot(t: float, inset: float = INSET) -> Transform2D:
    var corner := maxf(CORNER + INSET - inset, 1.0)
    var straight := 100.0 - 2.0 * (inset + corner)
    var leg := straight + corner * PI / 2.0
    var along := fposmod(t * 4.0 * leg + straight * 0.5, 4.0 * leg)
    var quarter := mini(int(along / leg), 3)
    along -= quarter * leg
    var at := Vector2(inset + corner + along, inset)
    var turn := 0.0
    if along > straight:
        turn = (along - straight) / corner
        at = Vector2(100.0 - inset - corner, inset + corner) + Vector2.from_angle(turn - PI / 2.0) * corner
    var quarter_turn := quarter * PI / 2.0
    return Transform2D(turn + quarter_turn, Vector2(50, 50) + (at - Vector2(50, 50)).rotated(quarter_turn))


# A strip that follows the band. Each point is [t, how thick, color]. It's built from triangles, so it can't cross itself.
# slant pushes the outside edge forward. sway moves the middle of each point in or out.
func _strip(points: Array, slant: float = 0.0, sway: Array = []) -> void:
    var corners := PackedVector2Array()
    var colors := PackedColorArray()
    var order := PackedInt32Array()
    for k in range(points.size()):
        var half: float = points[k][1] * 0.5
        var middle: float = INSET + (float(sway[k]) if not sway.is_empty() else 0.0)
        corners.append(_spot(points[k][0] + slant, middle - half).origin if slant != 0.0 else _spot(points[k][0], middle) * Vector2(0, -half))
        corners.append(_spot(points[k][0] - slant, middle + half).origin if slant != 0.0 else _spot(points[k][0], middle) * Vector2(0, half))
        colors.append(points[k][2])
        colors.append(points[k][2])
        if k > 0:
            var n := k * 2
            order.append_array([n - 2, n - 1, n, n - 1, n + 1, n])
    RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), order, corners, colors)


func _edge(inset: float, color: Color, wide: float) -> void:
    var line := PackedVector2Array()
    for k in range(81):
        line.append(_spot(k / 80.0, inset).origin)
    draw_polyline(line, color, wide, true)


# The whole band, with dark edges and a highlight.
func _band(top: Color, bottom: Color, wide: float = WIDE, shine: float = 0.45) -> void:
    var points := []
    for k in range(81):
        points.append([k / 80.0, wide, top.lerp(bottom, _spot(k / 80.0).origin.y / 100.0)])
    _strip(points)
    _rims(bottom.darkened(0.55), wide)
    if shine > 0.0:
        _edge(INSET - wide * 0.22, Color(top.lightened(0.6), shine), wide * 0.14)


func _rims(color: Color, wide: float = WIDE) -> void:
    _edge(INSET - wide * 0.5, color, 1.3)
    _edge(INSET + wide * 0.5, color, 1.3)


# A filled shape with a darker outline, which also hides its jagged edges.
func _shape(points: PackedVector2Array, color: Color, line: float = 1.0) -> void:
    draw_colored_polygon(points, color)
    if line > 0.0:
        var rim := points.duplicate()
        rim.append(points[0])
        draw_polyline(rim, color.darkened(0.55), line, true)


# Straight edges.
func _hard(place: Transform2D, list: Array, color: Color, line: float = 1.0) -> void:
    var points := PackedVector2Array()
    for point in list:
        points.append(place * Vector2(point[0], point[1]))
    _shape(points, color, line)


# A smooth curve through the points.
func _soft(place: Transform2D, list: Array, color: Color, line: float = 1.0) -> void:
    var points := PackedVector2Array()
    var count := list.size()
    for k in range(count):
        var a := _point(list[(k + count - 1) % count])
        var b := _point(list[k])
        var c := _point(list[(k + 1) % count])
        var d := _point(list[(k + 2) % count])
        for step in range(5):
            points.append(place * b.cubic_interpolate(c, a, d, step / 5.0))
    _shape(points, color, line)


func _point(pair: Array) -> Vector2:
    return Vector2(pair[0], pair[1])


# An upright place. turn is in radians.
func _at(x: float, y: float, grow: float = 1.0, turn: float = 0.0) -> Transform2D:
    return Transform2D(turn, Vector2(grow, grow), 0.0, Vector2(x, y))


func _ball(at: Vector2, r: float, color: Color) -> void:
    draw_circle(at, r, color.darkened(0.55), true, -1.0, true)
    draw_circle(at, r - minf(0.8, r * 0.35), color, true, -1.0, true)
    draw_circle(at + Vector2(-0.3, -0.35) * r, r * 0.26, Color(color.lightened(0.75), 0.9), true, -1.0, true)


func _mark(kind: String, at: Vector2, r: float, color: Color, turn: float = 0.0) -> void:
    Marks.draw_mark(self, kind, at, r + 0.9, color.darkened(0.6), turn)
    Marks.draw_mark(self, kind, at, r, color, turn)


func _jewel(at: Vector2, r: float, color: Color, turn: float = 0.0) -> void:
    var place := _at(at.x, at.y, r, turn)
    _hard(place, [[0, -1], [0.75, -0.35], [0.75, 0.35], [0, 1], [-0.75, 0.35], [-0.75, -0.35]], color)
    _hard(place, [[0, -0.75], [0.5, -0.2], [0, 0.05], [-0.5, -0.2]], color.lightened(0.5), 0.0)


# From 0 to 1 and back, every "seconds" seconds. It never flashes.
func _pulse(seconds: float, shift: float = 0.0) -> float:
    return 0.5 - 0.5 * cos(TAU * (time / seconds + shift))


# ---- free ----
func _classic() -> void:
    _band(Color("#c6b3ff"), Color("#7d5cf0"))


# ---- for coins ----
func _bronze() -> void:
    _band(Color("#f0b27a"), Color("#9a5a30"))
    for t in CORNERS:
        var place := _spot(t)
        _soft(place, [[-11, -4.6], [0, -6], [11, -4.6], [8, 3], [0, 6.5], [-8, 3]], Color("#c8824a"))
        _ball(place * Vector2(-5.5, -0.8), 1.8, Color("#ffd9a8"))
        _ball(place * Vector2(5.5, -0.8), 1.8, Color("#ffd9a8"))
    for t in [0.25, 0.5, 0.75]:
        _ball(_spot(t).origin, 2.4, Color("#ffd9a8"))
    # A compass.
    var middle := Vector2(50, 11)
    _ball(middle, 10.6, Color("#b8733c"))
    draw_circle(middle, 8.0, Color("#5f3218"), true, -1.0, true)
    draw_circle(middle, 7.2, Color("#fff1d2"), true, -1.0, true)
    for k in range(4):
        var way := Vector2.from_angle(TAU * k / 4.0)
        draw_line(middle + way * 5.4, middle + way * 6.8, Color("#5f3218"), 0.9, true)
    _hard(_at(50, 11, 1.0, 0.6), [[0, -6], [1.8, 0], [-1.8, 0]], Color("#e5484d"), 0.5)
    _hard(_at(50, 11, 1.0, 0.6), [[0, 6], [1.8, 0], [-1.8, 0]], Color("#3f6fb0"), 0.5)


func _vine() -> void:
    _band(Color("#b98355"), Color("#6f4429"), WIDE, 0.3)
    var vine := PackedVector2Array()
    for k in range(121):
        vine.append(_spot(k / 120.0) * Vector2(0, sin(TAU * k / 10.0) * 3.2))
    draw_polyline(vine, Color("#1c4a26"), 3.6, true)
    draw_polyline(vine, Color("#56b34c"), 2.2, true)
    for k in range(24):
        var place := _spot((k + 0.5) / 24.0)
        var out := -1.0 if k % 2 == 0 else 1.0
        _mark("leaf", place * Vector2(0, out * 3.4), 4.4, Color("#8fdb5e") if k % 3 else Color("#5fc257"), place.get_rotation() + out * 0.7)
    for flower in [[12, 12, 8.5, "#ff8fc0"], [24, 7, 5.5, "#ffe08a"], [88, 88, 8.5, "#ff8fc0"], [76, 93, 5.5, "#b9a2ff"], [90, 13, 6.0, "#ffffff"], [10, 87, 6.0, "#ffb36b"]]:
        _flower(Vector2(flower[0], flower[1]), flower[2], Color(str(flower[3])))


func _flower(at: Vector2, r: float, color: Color, turn: float = 0.0) -> void:
    for pass_number in range(2):
        for k in range(5):
            draw_circle(at + Vector2.from_angle(turn - PI / 2.0 + TAU * k / 5.0) * r * 0.55, r * 0.42 + (0.8 if pass_number == 0 else 0.0), color.darkened(0.5) if pass_number == 0 else color, true, -1.0, true)
    draw_circle(at, r * 0.30, Color("#ffd24a") if color != Color("#ffe08a") else Color("#e8813a"), true, -1.0, true)


func _ocean() -> void:
    _band(Color("#8ff6ff"), Color("#1573c4"))
    for pearl in [0.0, 0.035, -0.035]:
        _ball(_spot(pearl).origin, 4.0 if pearl == 0.0 else 2.8, Color("#fff4fb"))
    for bubble in [[8, 34, 2.6], [10, 26, 1.8], [92, 40, 3.0], [90, 30, 2.0], [93, 22, 1.5]]:
        draw_arc(Vector2(bubble[0], bubble[1]), bubble[2], 0.0, TAU, 16, Color("#f2ffff"), 1.0, true)
    # Waves across the bottom.
    for row in [[82.0, "#2fc4e6", 0.0], [87.0, "#1b8fd6", 5.0]]:
        # Its bottom corners are rounded, like the frame's.
        var wave := PackedVector2Array()
        for k in range(7):
            wave.append(Vector2(85, 85) + Vector2.from_angle(PI / 2.0 * k / 6.0) * 12.0)
        for k in range(7):
            wave.append(Vector2(15, 85) + Vector2.from_angle(PI / 2.0 + PI / 2.0 * k / 6.0) * 12.0)
        var foam := PackedVector2Array()
        for k in range(48):
            var x := 3.0 + 2.0 * k
            # High at the sides and low in the middle, so the avatar can be seen.
            var y: float = row[0] - absf(x - 50.0) * 0.17 + 8.0 - absf(sin((x + row[2]) * 0.16)) * 4.5
            # It starts above the rounded corners, so its edge never crosses itself.
            foam.append(Vector2(x, minf(y, 84.0) if x < 16.0 or x > 84.0 else y))
        wave.append_array(foam)
        _shape(wave, Color(str(row[1])), 0.8)
        draw_polyline(foam, Color("#e9ffff"), 1.5, true)
    _mark("shell", Vector2(50, 90), 8.0, Color("#ffc0a0"))
    _mark("star", Vector2(13, 86), 7.0, Color("#ff9a4a"), 0.3)
    _ball(Vector2(86, 88), 3.6, Color("#fff4fb"))


func _candy() -> void:
    var count := 28
    for k in range(count):
        var color := Color("#ff4f6d") if k % 2 == 0 else Color("#fff6f2")
        var points := []
        for step in range(4):
            points.append([(k + step / 3.0) / count, WIDE, color])
        _strip(points, 0.012)
    _rims(Color("#8a1c3e"))
    for sweet in [[12, 12, "#7fe3c8"], [88, 12, "#ffd24a"], [12, 88, "#b48cff"], [88, 88, "#6fc6ff"]]:
        var at := Vector2(sweet[0], sweet[1])
        _ball(at, 8.2, Color(str(sweet[2])))
        var swirl := PackedVector2Array()
        for k in range(22):
            swirl.append(at + Vector2.from_angle(k * 0.5) * k * 0.29)
        draw_polyline(swirl, Color("#ffffff"), 1.4, true)
    # A bow.
    for side in [-1.0, 1.0]:
        _soft(_at(50, 10), [[side * 2, 1], [side * 7, 12], [side * 13, 11], [side * 8, 4]], Color("#3fbf9d"))
        _soft(_at(50, 10), [[side * 1.5, 0], [side * 9, -8], [side * 17, -6], [side * 17, 5], [side * 9, 6]], Color("#5fe0bd"))
        draw_line(Vector2(50 + side * 5, 10), Vector2(50 + side * 11, 9), Color("#238a6d"), 1.0, true)
    _ball(Vector2(50, 10), 4.6, Color("#a2ffe2"))


func _gears() -> void:
    _band(Color("#c9a86a"), Color("#6b4a2c"), WIDE, 0.3)
    _edge(INSET, Color("#3d2a1c"), 1.4)
    for k in range(16):
        _ball(_spot((k + 0.5) / 16.0).origin, 1.5, Color("#ffe6ac"))
    _gear(Vector2(27, 10), 7.2, 8, Color("#9fb4bd"), 0.2)
    _gear(Vector2(13, 14), 11.5, 10, Color("#f0c463"), 0.0)
    _gear(Vector2(73, 90), 7.2, 8, Color("#d98850"), 0.2)
    _gear(Vector2(87, 86), 11.5, 10, Color("#9fb4bd"), 0.1)
    _gear(Vector2(89, 11), 8.5, 9, Color("#d98850"), 0.0)
    _gear(Vector2(11, 89), 8.5, 9, Color("#f0c463"), 0.3)


func _gear(at: Vector2, r: float, teeth: int, color: Color, turn: float) -> void:
    var points := PackedVector2Array()
    for k in range(teeth):
        for part in [[0.0, 0.76], [0.14, 1.0], [0.46, 1.0], [0.60, 0.76]]:
            points.append(at + Vector2.from_angle(turn + TAU * (k + part[0]) / teeth) * r * part[1])
    _shape(points, color)
    draw_arc(at, r * 0.52, 0.0, TAU, 24, color.lightened(0.45), r * 0.10, true)
    draw_circle(at, r * 0.28, Color("#3d2a1c"), true, -1.0, true)


func _frost() -> void:
    _band(Color("#f1fdff"), Color("#5fa8e8"))
    for spike in [[0.30, 6], [0.33, 9], [0.36, 13], [0.39, 13], [0.42, 9], [0.58, 9], [0.61, 13], [0.64, 13], [0.67, 9], [0.70, 6]]:
        var place := _spot(spike[0])
        _hard(place, [[-3.2, -3.5], [3.2, -3.5], [2.6, 2], [0.4, spike[1]], [-2.6, 2]], Color("#9fdcff"))
        _hard(place, [[-1.8, -2.5], [0.2, -2.5], [0.2, spike[1] * 0.6], [-1.6, 1.5]], Color("#effcff"), 0.0)
    # Icicles under a layer of snow.
    for icicle in [[16, 12], [23, 17], [30, 10], [38, 8], [62, 8], [70, 11], [77, 17], [84, 12]]:
        _hard(_at(icicle[0], 10), [[-2.6, 0], [2.6, 0], [0, icicle[1]]], Color("#c4efff"), 0.8)
    _soft(_at(0, 0), [[4, 14], [5, 6], [14, 2.5], [30, 4], [50, 2], [70, 4], [86, 2.5], [95, 6], [96, 14], [90, 17], [84, 12], [76, 15], [68, 11], [58, 13], [50, 11], [42, 13], [32, 11], [24, 15], [16, 12], [10, 17]], Color("#ffffff"), 0.9)
    _mark("snow", Vector2(50, 91), 7.5, Color("#ffffff"), 0.26)


# ---- earned ----
func _arena() -> void:
    _band(Color("#e4edf8"), Color("#66779a"))
    for k in range(12):
        _ball(_spot((k + 0.5) / 12.0).origin, 1.9, Color("#f7fbff"))
    for x in [14.0, 86.0]:
        _hard(_at(x, 3), [[-7, 0], [7, 0], [7, 22], [0, 17], [-7, 22]], Color("#e0434f"))
        _mark("star", Vector2(x, 11), 4.2, Color("#ffd75e"))
    for side in [-1.0, 1.0]:
        var sword := _at(50, 88, 1.0, side * 1.12)
        _hard(sword, [[-1.9, 9], [-1.9, -27], [0, -32], [1.9, -27], [1.9, 9]], Color("#eef5ff"), 0.9)
        _hard(sword, [[-5.5, 8], [5.5, 8], [5.5, 10.5], [-5.5, 10.5]], Color("#ffc94a"), 0.7)
    _soft(_at(50, 87), [[0, -11], [9, -9], [10, 0], [6, 8], [0, 11.5], [-6, 8], [-10, 0], [-9, -9]], Color("#ffc94a"))
    _soft(_at(50, 87, 0.74), [[0, -11], [9, -9], [10, 0], [6, 8], [0, 11.5], [-6, 8], [-10, 0], [-9, -9]], Color("#3f78d8"), 0.6)
    _mark("crown", Vector2(50, 87), 4.0, Color("#ffe89a"))


func _moon() -> void:
    _band(Color("#2a3a9a"), Color("#6a3fae"), WIDE, 0.25)
    _edge(INSET - WIDE * 0.5, Color("#e9d48a"), 1.1)
    _edge(INSET + WIDE * 0.5, Color("#e9d48a"), 1.1)
    for k in range(26):
        var at := _spot(k / 26.0) * Vector2(0, (k * 7 % 5 - 2) * 1.2)
        if k % 3 == 0:
            Marks.draw_mark(self, "sparkle", at, 3.6, Color("#fff6c8"))
        else:
            draw_circle(at, 0.9, Color("#ffffff"), true, -1.0, true)
    ThemeScene.glow(self, Vector2(84, 15), 20.0, Color("#ffeeb0", 0.5))
    _mark("moon", Vector2(84, 15), 11.5, Color("#ffe58a"), -0.5)
    _mark("star", Vector2(66, 8), 5.0, Color("#ffffff"), 0.2)
    _mark("star", Vector2(91, 35), 4.0, Color("#ffffff"), -0.2)
    _soft(_at(19, 88), [[-16, 7], [-17, 0], [-11, -4], [-6, -10], [3, -10], [8, -4], [16, -3], [19, 4], [15, 8]], Color("#dfe3ff"))
    _soft(_at(81, 92, 0.6), [[-16, 7], [-17, 0], [-11, -4], [-6, -10], [3, -10], [8, -4], [16, -3], [19, 4], [15, 8]], Color("#b9bff5"))


func _royal() -> void:
    _band(Color("#ffef9e"), Color("#d18a1c"))
    for k in range(20):
        _ball(_spot((k + 0.5) / 20.0).origin, 1.4, Color("#fff8d8"))
    for corner in [[0.125, "#e5486b"], [0.375, "#4f8bf0"], [0.625, "#e5486b"], [0.875, "#4f8bf0"]]:
        var place := _spot(corner[0])
        _soft(place, [[-13, -4], [-5, -5.5], [0, -6.5], [5, -5.5], [13, -4], [7, 2.5], [0, 9], [-7, 2.5]], Color("#f5bd3d"))
        _jewel(place.origin, 5.0, Color(str(corner[1])), place.get_rotation())
    _hard(_at(50, 10), [[-15, 8], [-18, -7], [-9, -0.5], [0, -9.5], [9, -0.5], [18, -7], [15, 8]], Color("#ffd24a"), 1.3)
    _hard(_at(50, 10), [[-14, 8], [-14.4, 4.6], [14.4, 4.6], [14, 8]], Color("#f0a52e"), 0.7)
    for tip in [[-18, -7], [0, -8], [18, -7]]:
        _ball(Vector2(50 + tip[0], 10 + tip[1]), 2.1, Color("#fff8d8"))
    _jewel(Vector2(50, 10.5), 4.2, Color("#e5486b"))
    _jewel(Vector2(41, 12), 2.5, Color("#5ad0a0"))
    _jewel(Vector2(59, 12), 2.5, Color("#5ad0a0"))


func _laurel() -> void:
    _band(Color("#3c8f63"), Color("#1c5147"), WIDE, 0.25)
    for side in [-1.0, 1.0]:
        for k in range(13):
            var place := _spot(0.5 + side * (0.055 + k * 0.0325))
            var grow := 1.12 - k * 0.025
            for out in [-1.0, 1.0]:
                # The leaves point up, away from the ribbon.
                var leaf := place * Transform2D(0.0, Vector2(side * grow, grow), 0.0, Vector2(0, out * 0.8))
                _hard(leaf, [[-2, 0], [2, out * 4.6], [6.5, out * 5.4], [8.5, out * 3.8], [4, out * 0.2]], Color("#ffd75e") if out < 0.0 else Color("#e8ad34"), 0.7)
    for side in [-1.0, 1.0]:
        _hard(_at(50, 90), [[side * 4, -3], [side * 19, -1], [side * 15, 3], [side * 19, 8], [side * 4, 6]], Color("#c42f4d"))
    _hard(_at(50, 90), [[-9, -5], [9, -5], [9, 6], [-9, 6]], Color("#f0506c"))
    _mark("star", Vector2(50, 90.5), 4.2, Color("#ffe89a"))
    _mark("star", Vector2(50, 10), 9.0, Color("#ffe36e"))


func _gem() -> void:
    _band(Color("#59618f"), Color("#23264f"), WIDE, 0.4)
    _edge(INSET - WIDE * 0.5, Color("#cfd8ff"), 1.0)
    _edge(INSET + WIDE * 0.5, Color("#cfd8ff"), 1.0)
    var colors := ["#ff5f8f", "#4fd8ff", "#ffc94a", "#6fe08a", "#b58cff"]
    for k in range(4):
        var place := _spot(k * 0.25)
        _jewel(place * Vector2(-6.5, 0), 3.2, Color(colors[(k + 3) % 5]), place.get_rotation())
        _jewel(place * Vector2(6.5, 0), 3.2, Color(colors[(k + 4) % 5]), place.get_rotation())
        _jewel(place.origin, 4.8, Color(colors[(k + 1) % 5]), place.get_rotation())
    for k in range(4):
        var place := _spot(CORNERS[k])
        _jewel(place * Vector2(-9, 0.5), 6.8, Color(colors[(k + 1) % 5]), place.get_rotation() - 0.6)
        _jewel(place * Vector2(9, 0.5), 6.8, Color(colors[(k + 2) % 5]), place.get_rotation() + 0.6)
        _jewel(place * Vector2(0, 1.5), 9.5, Color(colors[k]), place.get_rotation())


func _eternal() -> void:
    var points := []
    for k in range(97):
        points.append([k / 96.0, WIDE, Color.from_hsv(fposmod(k / 96.0 - time * 0.07, 1.0), 0.58, 1.0)])
    _strip(points)
    _rims(Color("#fff3b8"))
    _edge(INSET - 2.2, Color(1, 1, 1, 0.5), 1.2)
    # Lights travel around the band.
    for k in range(3):
        var lead := time * 0.09 + k / 3.0
        var trail := []
        for step in range(13):
            trail.append([lead - 0.09 + 0.09 * step / 12.0, WIDE * 0.55 * step / 12.0, Color(1, 1, 1, 0.8 * step / 12.0)])
        _strip(trail)
        Marks.draw_mark(self, "sparkle", _spot(lead).origin, 6.5, Color("#ffffff"))
    for t in CORNERS:
        _jewel(_spot(t).origin, 5.4, Color("#f4fbff"), _spot(t).get_rotation())
    # A winged star.
    var flap := sin(time * 1.6) * 0.10
    for side in [-1.0, 1.0]:
        for feather in [[0.30, 18.0, "#b9c9ff"], [0.06, 23.0, "#dbe5ff"], [-0.18, 27.0, "#ffffff"]]:
            var wing := Transform2D(side * (feather[0] - flap), Vector2(side, 1), 0.0, Vector2(50 + side * 4, 12))
            _soft(wing, [[0, -2], [feather[1] * 0.6, -3.4], [feather[1], -1], [feather[1] * 0.6, 2.2], [0, 2]], Color(str(feather[2])), 0.8)
    ThemeScene.glow(self, Vector2(50, 11), 17.0, Color("#fff0a0", 0.30 + 0.35 * _pulse(3.0)))
    _mark("star", Vector2(50, 11), 10.5, Color("#ffd94a"))
    _mark("star", Vector2(50, 11), 4.4, Color("#fff8d0"))


# ---- premium ----
func _dragon() -> void:
    _band(Color("#5b4a86"), Color("#251b4a"), WIDE, 0.2)
    _edge(INSET - WIDE * 0.5, Color("#f2b84a"), 1.2)
    _edge(INSET + WIDE * 0.5, Color("#f2b84a"), 1.2)
    for k in range(9):
        var travel := fposmod(time * (0.13 + 0.02 * (k % 3)) + k * 0.37, 1.0)
        var x := (5.0 + (k % 3) * 4.0) if k % 2 == 0 else (95.0 - (k % 3) * 4.0)
        draw_circle(Vector2(x + sin(time * 1.4 + k) * 1.5, 95.0 - travel * 80.0), 1.3, Color(Color("#ffae42"), 0.95 * sin(travel * PI)), true, -1.0, true)
    # The body goes most of the way around, and gets thinner towards the tail.
    var body := []
    var outline := []
    var belly := []
    var sway := []
    var belly_sway := []
    for k in range(73):
        var part := k / 72.0
        var t := 0.035 + part * 0.83
        var thick := lerpf(11.5, 4.0, part)
        # The body stays far enough in for its spikes to fit.
        var wave := 1.6 + sin(part * 30.0 - time * 1.8) * 1.1 * minf(part * 6.0, 1.0)
        sway.append(wave)
        belly_sway.append(wave + thick * 0.28)
        outline.append([t, thick + 2.2, Color("#25114d")])
        body.append([t, thick, Color("#a66cff").lerp(Color("#6a3be0"), part)])
        belly.append([t, thick * 0.34, Color("#ffd27a")])
    for k in range(3, 68, 4):
        var part := k / 72.0
        var place: Transform2D = _spot(body[k][0], INSET + sway[k])
        var half: float = body[k][1] * 0.5
        _hard(place, [[-2.8, -half + 0.8], [-0.9, -half - lerpf(3.8, 2.8, part)], [2.8, -half + 0.8]], Color("#ffc04a"), 0.7)
    _strip(outline, 0.0, sway)
    _strip(body, 0.0, sway)
    _strip(belly, 0.0, belly_sway)
    for k in range(4, 70, 3):
        var place: Transform2D = _spot(body[k][0], INSET + sway[k])
        var r: float = body[k][1] * 0.24
        draw_arc(place * Vector2(0, -r * 0.5), r, place.get_rotation() - 1.2, place.get_rotation() + 1.2, 7, Color("#d9bcff", 0.75), 0.8, true)
    _hard(_spot(0.865, INSET + sway[72]), [[-1, -1.8], [1.5, -6.5], [12, 0], [1.5, 6.5], [-1, 1.8]], Color("#ffc04a"))
    # Claws hold the frame.
    for grip in [0.18, 0.43, 0.60]:
        var place := _spot(grip)
        for toe in [-3.4, 0.0, 3.4]:
            _soft(place, [[toe - 1.6, 1], [toe + 1.6, 1], [toe + 1.4, 6], [toe, 9.5], [toe - 1.4, 6]], Color("#8d55f0"), 0.7)
            _hard(place, [[toe - 0.9, 7.2], [toe + 0.9, 7.2], [toe, 11]], Color("#fff0c8"), 0.5)
    # It breathes out a little fire, then rests.
    var breath := clampf(sin(time * 1.1) * 2.0 - 0.6, 0.0, 1.0)
    if breath > 0.05:
        ThemeScene.glow(self, Vector2(21, 17), 15.0, Color(Color("#ff9a3a"), 0.6 * breath))
        for puff in range(4):
            var drift := fposmod(time * 0.9 + puff * 0.25, 1.0)
            draw_circle(Vector2(29.0 - drift * 19.0, 17.5 + sin(time * 5.0 + puff) * 1.2), (1.6 + drift * 4.0) * breath, Color(Color("#ffe27a").lerp(Color("#ff5a3a"), drift), (1.0 - drift) * 0.95), true, -1.0, true)
    var nod := _at(51, 14.5, 1.28, sin(time * 1.1) * 0.04)
    _soft(nod, [[4, -4], [13, -10.5], [22, -10], [15, -5], [9, 0]], Color("#ffd27a"), 0.9)
    _soft(nod, [[-17, 0], [-14, -4.5], [-6, -5], [-1, -8.5], [8, -8], [13, -1], [11, 6], [3, 8], [-7, 6.5], [-15, 5]], Color("#a66cff"), 1.2)
    _soft(nod, [[-16, 2.5], [-8, 3], [1, 4.5], [1, 7.6], [-7, 6.3], [-14, 5]], Color("#ffd27a"), 0.7)
    _soft(nod, [[8, -4], [19, -5], [25, 0], [17, 1], [12, 4]], Color("#7d46e6"), 0.9)
    draw_circle(nod * Vector2(-14.2, -1.6), 0.9, Color("#25114d"), true, -1.0, true)
    ThemeScene.glow(self, nod * Vector2(-0.5, -2.5), 8.0, Color("#ffe45c", 0.25 + 0.5 * _pulse(2.6)))
    _soft(nod, [[-4, -2.4], [0, -5.4], [4, -3.2], [0.5, -0.4]], Color("#ffe45c"), 0.8)
    _hard(nod, [[0.2, -4.9], [1.1, -2.8], [0.2, -0.8], [-0.7, -2.8]], Color("#25114d"), 0.0)


func _legend() -> void:
    _band(Color("#ff9dbb"), Color("#a3214f"), WIDE, 0.35)
    _edge(INSET - WIDE * 0.5, Color("#ffd98a"), 1.2)
    _edge(INSET + WIDE * 0.5, Color("#ffd98a"), 1.2)
    var stem := PackedVector2Array()
    for k in range(121):
        stem.append(_spot(k / 120.0) * Vector2(0, sin(TAU * k / 15.0) * 2.6))
    draw_polyline(stem, Color("#123c28"), 3.4, true)
    draw_polyline(stem, Color("#3fa15c"), 2.0, true)
    for k in range(16):
        var place := _spot((k + 0.5) / 16.0)
        var out := -1.0 if k % 2 == 0 else 1.0
        _mark("leaf", place * Vector2(0, out * 3.0), 4.2, Color("#62cf74"), place.get_rotation() + out * 0.7 + sin(time * 1.3 + k) * 0.12)
    # Petals fall past the sides.
    for k in range(8):
        var travel := fposmod(time * (0.09 + 0.012 * (k % 3)) + k * 0.29, 1.0)
        var x := (8.0 + (k % 4) * 3.2) if k % 2 == 0 else (92.0 - (k % 4) * 3.2)
        Marks.draw_mark(self, "petal", Vector2(x + sin(time * 1.2 + k) * 3.0, 6.0 + travel * 86.0), 3.1, Color(Color("#ffd0de"), sin(travel * PI)), time * 0.9 + k)
    var open := sin(time * 1.2) * 0.03
    for rose in [[14, 14, 12.5, "#ff4f7d"], [29, 8, 7.0, "#ffa0bd"], [86, 86, 12.5, "#ff4f7d"], [71, 92, 7.0, "#ffa0bd"], [89, 12, 8.0, "#ff7a9c"], [11, 88, 8.0, "#ff7a9c"]]:
        _rose(Vector2(rose[0], rose[1]), rose[2] * (1.0 + open), Color(str(rose[3])))
    var glint: int = int(time * 0.5) % 2
    Marks.draw_mark(self, "sparkle", Vector2(18, 10) if glint == 0 else Vector2(90, 82), 5.5 * sin(fposmod(time * 0.5, 1.0) * PI), Color("#ffffff"))


func _rose(at: Vector2, r: float, color: Color) -> void:
    for layer in [[0.60, 0.40, 0.00, 5, 0.0], [0.40, 0.34, 0.16, 5, 0.6], [0.20, 0.26, -0.14, 3, 0.2]]:
        var shade: Color = color.lightened(layer[2]) if layer[2] >= 0.0 else color.darkened(-layer[2])
        for k in range(layer[3]):
            var middle: Vector2 = at + Vector2.from_angle(layer[4] + TAU * k / layer[3]) * r * layer[0]
            draw_circle(middle, r * layer[1], color.darkened(0.45), true, -1.0, true)
            draw_circle(middle, r * layer[1] - minf(0.8, r * 0.065), shade, true, -1.0, true)
    var swirl := PackedVector2Array()
    for k in range(16):
        swirl.append(at + Vector2.from_angle(k * 0.6) * k * r * 0.024)
    draw_polyline(swirl, color.darkened(0.45), r * 0.07, true)


func _butterfly() -> void:
    _band(Color("#c9f5d0"), Color("#5fc1a8"))
    for k in range(20):
        var t := (k + 0.5) / 20.0
        _mark("leaf", _spot(t) * Vector2(0, 2.0 if k % 2 else -2.0), 3.4, Color("#3fa878"), _spot(t).get_rotation() + (0.5 if k % 2 else -0.5))
    for k in range(10):
        _flower(_spot((k + 0.25) / 10.0).origin, 4.6, Color(["#ffffff", "#ffd1e6", "#ffe08a"][k % 3]), time * 0.15)
    for k in range(6):
        var travel := fposmod(time * 0.12 + k * 0.31, 1.0)
        Marks.draw_mark(self, "sparkle", _spot(k * 0.171 + time * 0.01) * Vector2(0, -4.0 + travel * 12.0), 3.0 * sin(travel * PI), Color("#ffffff"))
    for bug in [[15, 16, 1.18, -0.5, "#ff8fd0", "#ffd24a"], [86, 14, 0.85, 0.5, "#6fb8ff", "#d8f3ff"], [85, 85, 1.12, 0.4, "#a97bff", "#ffb3e6"], [13, 85, 0.82, -0.4, "#ffa54a", "#fff0a0"]]:
        var shift: float = bug[0] * 0.13 + bug[1] * 0.07
        _flutter(Vector2(bug[0] + sin(time * 0.9 + shift) * 1.8, bug[1] + sin(time * 1.3 + shift) * 1.8), bug[2], bug[3] + sin(time * 0.8 + shift) * 0.15, Color(str(bug[4])), Color(str(bug[5])), 0.62 + 0.38 * sin(time * 4.2 + shift * 5.0))


# spread is how open the wings are, from about 0.2 to 1.
func _flutter(at: Vector2, grow: float, turn: float, color: Color, spot: Color, spread: float) -> void:
    for side in [-1.0, 1.0]:
        var place := Transform2D(turn, at) * Transform2D(0.0, Vector2(side * grow * spread, grow), 0.0, Vector2.ZERO)
        _soft(place, [[0.5, 1], [6, 1.5], [9, 6], [6, 10], [2, 7]], color.lightened(0.22), 0.9)
        _soft(place, [[0.5, -1], [4, -8], [10, -11], [13, -6], [10, 1], [4, 2]], color, 1.0)
        draw_circle(place * Vector2(9, -6), 1.7 * grow * minf(spread + 0.2, 1.0), spot, true, -1.0, true)
        draw_circle(place * Vector2(5.6, 6), 1.2 * grow * minf(spread + 0.2, 1.0), spot, true, -1.0, true)
    var body := Transform2D(turn, Vector2(grow, grow), 0.0, at)
    for side in [-1.0, 1.0]:
        draw_line(body * Vector2(0, -6), body * Vector2(side * 3.2, -11), Color("#43265e"), 0.8, true)
    _soft(body, [[0, -7.5], [1.5, -4], [1.3, 4], [0, 8], [-1.3, 4], [-1.5, -4]], Color("#5c3a80"), 0.6)


func _storm() -> void:
    _band(Color("#7f95c9"), Color("#20295c"), WIDE, 0.25)
    for k in range(14):
        var travel := fposmod(time * (0.55 + 0.06 * (k % 3)) + k * 0.41, 1.0)
        var x := (5.0 + (k % 4) * 2.6) if k % 2 == 0 else (95.0 - (k % 4) * 2.6)
        var at := Vector2(x - travel * 1.5, 18.0 + travel * 72.0)
        draw_line(at, at + Vector2(-0.7, 4.5), Color(Color("#b9e6ff"), 0.9 * sin(travel * PI)), 1.1, true)
    # The bolts glow and fade slowly, one after the other.
    for bolt in [[10.0, 45.0, 0.0, 12.0], [90.0, 53.0, 0.5, 12.0], [50.0, 90.0, 0.25, 9.0]]:
        var light := _pulse(3.6, bolt[2])
        var at := Vector2(bolt[0], bolt[1])
        ThemeScene.glow(self, at, bolt[3] * 1.7, Color(Color("#8fe9ff"), 0.15 + 0.6 * light))
        _mark("bolt", at, bolt[3], Color("#ffc93a").lerp(Color("#fffbd0"), light), 0.12)
    for puddle in [[12, 92, 5.0], [88, 92, 5.0]]:
        for ring in range(2):
            var travel := fposmod(time * 0.5 + ring * 0.5, 1.0)
            draw_arc(Vector2(puddle[0], puddle[1]), 0.5 + travel * puddle[2], 0.0, TAU, 18, Color(Color("#d2f4ff"), 1.0 - travel), 0.9, true)
    var drift := sin(time * 0.7) * 1.4
    _cloud([[10, 20, 6.5], [90, 20, 6.5], [22, 14, 7.0], [78, 14, 7.0]], Color("#5d6ba8"), -drift)
    _cloud([[13, 12, 9.0], [25, 9, 7.0], [36, 9, 6.0], [50, 8, 6.5], [64, 9, 6.0], [75, 9, 7.0], [87, 12, 9.0]], Color("#c3cff2"), drift)


func _cloud(parts: Array, color: Color, drift: float) -> void:
    for part in parts:
        draw_circle(Vector2(part[0] + drift, part[1]), part[2] + 1.0, color.darkened(0.6), true, -1.0, true)
    for part in parts:
        draw_circle(Vector2(part[0] + drift, part[1]), part[2], color, true, -1.0, true)
    for part in parts:
        draw_circle(Vector2(part[0] + drift - part[2] * 0.25, part[1] - part[2] * 0.3), part[2] * 0.5, Color(color.lightened(0.6), 0.55), true, -1.0, true)


func _arcade() -> void:
    _band(Color("#3a1f7a"), Color("#170b3f"), WIDE + 1.0, 0.0)
    var glow := 0.65 + 0.35 * _pulse(3.2)
    for line in [[INSET - 4.6, "#ff4fc8"], [INSET + 4.6, "#37e8ff"]]:
        _edge(line[0], Color(Color(str(line[1])), 0.35 * glow), 3.4)
        _edge(line[0], Color(str(line[1])).lightened(0.25 * glow), 1.5)
    # The lit bulbs move around the frame.
    for k in range(28):
        var light := _pulse(2.4, -k / 4.0)
        var color := Color(["#ffd94a", "#ff6fae", "#5ff0ff", "#8dff7a"][k % 4])
        var at := _spot((k + 0.5) / 28.0).origin
        if light > 0.3:
            ThemeScene.glow(self, at, 6.0, Color(color, 0.65 * light))
        _ball(at, 2.3, color.darkened(0.35 * (1.0 - light)).lightened(0.45 * light))
    _pad(Vector2(50, 90), glow)
    # A lit sign.
    _soft(_at(50, 10), [[-21, -6], [0, -8.5], [21, -6], [22, 0], [21, 6], [0, 8], [-21, 6], [-22, 0]], Color("#2b1266"), 1.0)
    var sign := PackedVector2Array()
    for k in range(41):
        sign.append(Vector2(50, 10) + Vector2(cos(TAU * k / 40.0) * 20.0, sin(TAU * k / 40.0) * 6.2))
    draw_polyline(sign, Color(Color("#ff4fc8"), 0.4 * glow), 3.0, true)
    draw_polyline(sign, Color("#ff9ce2"), 1.2, true)
    for k in range(3):
        var light := _pulse(2.4, -k / 3.0)
        Marks.draw_mark(self, "star", Vector2(38 + k * 12, 10), 4.6 + light * 0.8, Color("#b8862a").lerp(Color("#fff6a8"), light))


func _pad(at: Vector2, glow: float) -> void:
    _soft(_at(at.x, at.y), [[-14, -5], [-5, -6], [5, -6], [14, -5], [17, 4], [13, 8], [6, 4], [-6, 4], [-13, 8], [-17, 4]], Color("#7ce9ff"))
    _hard(_at(at.x - 9, at.y - 0.5), [[-1, -3], [1, -3], [1, -1], [3, -1], [3, 1], [1, 1], [1, 3], [-1, 3], [-1, 1], [-3, 1], [-3, -1], [-1, -1]], Color("#2b1266"), 0.0)
    draw_circle(at + Vector2(7.5, 0.8), 1.7, Color("#ff4f9a").lightened(0.3 * glow), true, -1.0, true)
    draw_circle(at + Vector2(11, -2), 1.7, Color("#ffd94a").lightened(0.3 * glow), true, -1.0, true)


func _koi() -> void:
    _band(Color("#5fe0d8"), Color("#14669a"), WIDE + 1.0, 0.0)
    for k in range(12):
        var travel := fposmod(time * 0.22 + k * 0.37, 1.0)
        var place := _spot(k * 0.0833)
        draw_arc(place.origin, 1.0 + travel * 3.4, 0.0, TAU, 16, Color(Color("#e6ffff"), 0.65 * (1.0 - travel)), 0.7, true)
    for k in range(3):
        _fish(time * 0.045 + k / 3.0, k)
    for pad in [[13, 13, 10.0, 0.6], [88, 87, 10.5, 3.6], [88, 12, 6.5, 2.2], [11, 88, 6.5, 5.2]]:
        var at := Vector2(pad[0], pad[1] + sin(time * 1.1 + pad[0]) * 0.6)
        var leaf := PackedVector2Array([at])
        for k in range(19):
            leaf.append(at + Vector2.from_angle(pad[3] + 0.3 + (TAU - 0.6) * k / 18.0) * pad[2])
        _shape(leaf, Color("#4fb860"))
        for k in range(5):
            draw_line(at, at + Vector2.from_angle(pad[3] + 0.9 + k * 1.12) * pad[2] * 0.75, Color("#9be88a"), 0.7, true)
    _lotus(Vector2(14, 12 + sin(time * 1.1 + 13) * 0.6), 1.0)
    _lotus(Vector2(87, 86 + sin(time * 1.1 + 88) * 0.6), 1.0)


func _lotus(at: Vector2, grow: float) -> void:
    for petal in [[-1.15, "#ff8fc4"], [1.15, "#ff8fc4"], [-0.6, "#ffb3d9"], [0.6, "#ffb3d9"], [0.0, "#ffe0f0"]]:
        _soft(_at(at.x, at.y + 3.0, grow, petal[0]), [[0, 0.5], [2.6, -4], [0, -10], [-2.6, -4]], Color(str(petal[1])), 0.7)
    draw_circle(at + Vector2(0, 1.6) * grow, 1.7 * grow, Color("#ffd94a"), true, -1.0, true)


# A fish whose body bends to follow the frame. "lead" is where its nose is.
func _fish(lead: float, number: int) -> void:
    var skin := Color(["#ff7a3a", "#ffffff", "#ffc93a"][number])
    var patch := Color(["#ffffff", "#f0443a", "#ff7a3a"][number])
    var length := 0.082
    var outline := []
    var body := []
    var sway := []
    for k in range(17):
        var part := k / 16.0
        var thick := 8.0 * pow(sin(PI * (part * 0.93 + 0.004)), 0.55) * lerpf(1.0, 0.75, part)
        var t := lead - part * length
        sway.append(sin(time * 3.4 + number * 2.0 - part * 3.5) * 1.3 * part)
        outline.append([t, thick + 1.8, Color("#5a2030")])
        body.append([t, thick, patch if (part > 0.30 and part < 0.48) or (part > 0.66 and part < 0.82) else skin])
    var tail := _spot(lead - length, INSET + sway[16])
    var wag := sin(time * 3.4 + number * 2.0 - 4.2) * 2.0
    _soft(tail, [[1, 0], [-4, -4.6 + wag], [-10, -5.2 + wag], [-7, wag], [-10, 5.2 + wag], [-4, 4.6 + wag]], patch if number == 1 else skin.lightened(0.25), 0.8)
    var shoulder := _spot(lead - length * 0.38, INSET + sway[6])
    for side in [-1.0, 1.0]:
        _soft(shoulder, [[1.5, side * 2.6], [-1, side * 6.0], [-4.5, side * 6.6], [-2.5, side * 2.8]], skin.lightened(0.3), 0.6)
    _strip(outline, 0.0, sway)
    _strip(body, 0.0, sway)
    var head := _spot(lead - length * 0.12, INSET)
    for side in [-1.0, 1.0]:
        draw_circle(head * Vector2(0, side * 1.9), 0.75, Color("#2a1030"), true, -1.0, true)


func _orbit() -> void:
    _band(Color("#5a35b8"), Color("#1e2f86"), WIDE + 1.0, 0.0)
    _edge(INSET - 5.0, Color("#b9a8ff"), 1.4)
    _edge(INSET + 5.0, Color("#b9a8ff"), 1.4)
    for k in range(30):
        var light := 0.35 + 0.65 * _pulse(3.0 + k % 3, k * 0.23)
        draw_circle(_spot(k / 30.0) * Vector2(0, (k * 3 % 5 - 2) * 1.7), 0.8, Color(1, 1, 1, light), true, -1.0, true)
    _edge(INSET, Color("#ffd98a", 0.65), 0.7)
    # A comet, then three planets.
    var lead := time * 0.05 + 0.04
    var tail := []
    for step in range(17):
        tail.append([lead - 0.15 + 0.15 * step / 16.0, 6.0 * step / 16.0, Color(Color("#7de3ff").lerp(Color("#ffffff"), step / 16.0), 0.95 * step / 16.0)])
    _strip(tail)
    ThemeScene.glow(self, _spot(lead).origin, 9.0, Color("#c8f6ff", 0.8))
    draw_circle(_spot(lead).origin, 3.4, Color("#ffffff"), true, -1.0, true)
    var speed := time * 0.028
    var ringed := _spot(speed + 0.14, 10.0).origin
    var ring_back := PackedVector2Array()
    var ring_front := PackedVector2Array()
    for k in range(15):
        ring_back.append(ringed + Vector2(cos(PI + PI * k / 14.0) * 10.4, sin(PI + PI * k / 14.0) * 3.2).rotated(-0.7))
        ring_front.append(ringed + Vector2(cos(PI * k / 14.0) * 10.4, sin(PI * k / 14.0) * 3.2).rotated(-0.7))
    draw_polyline(ring_back, Color("#fff0b8"), 1.6, true)
    _ball(ringed, 6.8, Color("#ffa552"))
    draw_polyline(ring_front, Color("#6e3c1c"), 2.8, true)
    draw_polyline(ring_front, Color("#fff0b8"), 1.6, true)
    var blue := _spot(speed + 0.47, 9.5).origin
    _ball(blue, 7.4, Color("#4fa8ff"))
    draw_circle(blue + Vector2(1.6, 1.4), 2.4, Color("#6fe08a"), true, -1.0, true)
    draw_circle(blue + Vector2(-2.4, 1.8), 1.5, Color("#6fe08a"), true, -1.0, true)
    _ball(blue + Vector2.from_angle(time * 0.9) * 8.4, 1.9, Color("#e6e8f5"))
    var pink := _spot(speed + 0.76).origin
    _ball(pink, 6.4, Color("#ff7ac0"))
    draw_circle(pink + Vector2(1.6, 1.2), 1.3, Color("#c23f8a"), true, -1.0, true)
    draw_circle(pink + Vector2(-1.4, 2.4), 0.9, Color("#c23f8a"), true, -1.0, true)
