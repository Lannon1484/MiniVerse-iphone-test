extends Control
# Phase 67: what the drawn looks share: a clock, and tools for drawing shapes. Frames (frame_art.gd) and nameplates
# (name_art.gd) use it.
# Movement depends only on the clock, so it carries on smoothly when a new page opens. They never take taps.
const Marks = preload("res://scripts/theme_marks.gd")
const ThemeScene = preload("res://scripts/theme_scene.gd")
const FRAME_TIME := 1.0 / 30.0
# Where everything is when nothing moves.
const STILL_TIME := 1.0

var id := "classic"
var moving := false
var since_drawn := 0.0
# The clock, for whatever is being drawn now.
var time := STILL_TIME
# Tests use this to draw a chosen moment. Below 0, the real clock is used.
var chosen_time := -1.0


func _ready() -> void:
    resized.connect(queue_redraw)
    set_process(moving)


func _process(delta: float) -> void:
    since_drawn += delta
    # Only what can be seen is redrawn.
    if since_drawn >= FRAME_TIME and is_visible_in_tree() and get_global_rect().intersects(get_viewport_rect()):
        since_drawn = 0.0
        _refresh()


func _refresh() -> void:
    queue_redraw()


func _set_time() -> void:
    time = Time.get_ticks_msec() / 1000.0 if moving else STILL_TIME
    if moving and chosen_time >= 0.0:
        time = chosen_time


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


func _flower(at: Vector2, r: float, color: Color, turn: float = 0.0) -> void:
    for pass_number in range(2):
        for k in range(5):
            draw_circle(at + Vector2.from_angle(turn - PI / 2.0 + TAU * k / 5.0) * r * 0.55, r * 0.42 + (0.8 if pass_number == 0 else 0.0), color.darkened(0.5) if pass_number == 0 else color, true, -1.0, true)
    draw_circle(at, r * 0.30, Color("#ffd24a") if color != Color("#ffe08a") else Color("#e8813a"), true, -1.0, true)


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


func _cloud(parts: Array, color: Color, drift: float) -> void:
    for part in parts:
        draw_circle(Vector2(part[0] + drift, part[1]), part[2] + 1.0, color.darkened(0.6), true, -1.0, true)
    for part in parts:
        draw_circle(Vector2(part[0] + drift, part[1]), part[2], color, true, -1.0, true)
    for part in parts:
        draw_circle(Vector2(part[0] + drift - part[2] * 0.25, part[1] - part[2] * 0.3), part[2] * 0.5, Color(color.lightened(0.6), 0.55), true, -1.0, true)
