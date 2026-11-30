extends Control
# Phase 64: small shapes for themes. draw_mark() draws one on any control. divider() makes a line with a shape in the middle.
const KINDS := ["star", "sparkle", "sun", "wave", "gem", "leaf", "snow", "candy", "flame", "moon", "crown", "bolt", "heart", "planet", "mushroom", "shell", "blossom", "petal"]

var kind := "star"
var color := Color.WHITE


static func divider(mark: String, line_color: Color, height: float) -> Control:
    var line = new()
    line.kind = mark
    line.color = line_color
    line.custom_minimum_size = Vector2(0, height)
    line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    line.mouse_filter = Control.MOUSE_FILTER_IGNORE
    line.resized.connect(line.queue_redraw)
    return line


func _draw() -> void:
    var middle := size * 0.5
    var r := size.y * 0.40
    var reach := minf(size.x * 0.42, 210.0)
    for side in [-1.0, 1.0]:
        var from := middle + Vector2(side * r * 2.0, 0)
        var to := middle + Vector2(side * reach, 0)
        draw_polygon(PackedVector2Array([from + Vector2(0, -1.5), from + Vector2(0, 1.5), to]), PackedColorArray([color, color, Color(color, 0.0)]))
        draw_circle(from, 2.6, color)
    draw_mark(self, kind, middle, r, color)


static func draw_mark(canvas: CanvasItem, mark: String, at: Vector2, r: float, tint: Color, turn: float = 0.0) -> void:
    if r < 0.2:
        return
    match mark:
        "star": _fill(canvas, _spikes(at, r, r * 0.45, 5, turn), tint)
        "sparkle": _fill(canvas, _spikes(at, r, r * 0.22, 4, turn), tint)
        "sun":
            canvas.draw_circle(at, r * 0.5, tint)
            for k in range(8):
                var way := Vector2.from_angle(turn + TAU * k / 8.0)
                canvas.draw_line(at + way * r * 0.68, at + way * r, tint, maxf(1.0, r * 0.16))
        "wave":
            for row in [-0.35, 0.35]:
                var line := PackedVector2Array()
                for k in range(17):
                    line.append(at + Vector2(-1.2 + k * 0.15, row + sin(k * 0.8) * 0.26) * r)
                canvas.draw_polyline(line, tint, maxf(1.0, r * 0.2))
        "gem":
            _fill(canvas, _placed(at, r, turn, [[-0.55, -0.75], [0.55, -0.75], [0.95, -0.2], [0.0, 0.95], [-0.95, -0.2]]), tint)
            _fill(canvas, _placed(at, r, turn, [[-0.3, -0.55], [0.1, -0.55], [0.0, -0.2], [-0.5, -0.2]]), tint.lightened(0.5))
        "leaf":
            _fill(canvas, _placed(at, r, turn, [[-1.0, 0.0], [-0.45, -0.5], [0.3, -0.48], [1.0, 0.0], [0.3, 0.48], [-0.45, 0.5]]), tint)
            canvas.draw_line(at - Vector2.from_angle(turn) * r, at + Vector2.from_angle(turn) * r * 0.8, tint.darkened(0.3), maxf(0.8, r * 0.1))
        "snow":
            for k in range(3):
                var way := Vector2.from_angle(turn + PI * k / 3.0)
                canvas.draw_line(at - way * r, at + way * r, tint, maxf(0.8, r * 0.16))
            canvas.draw_circle(at, r * 0.24, tint)
        "candy":
            canvas.draw_circle(at, r * 0.55, tint)
            var side := Vector2.from_angle(turn)
            for way in [side, -side]:
                _fill(canvas, PackedVector2Array([at + way * r * 0.5, at + way * r * 1.1 + way.orthogonal() * r * 0.45, at + way * r * 1.1 - way.orthogonal() * r * 0.45]), tint)
            canvas.draw_arc(at, r * 0.28, 0.0, PI * 1.3, 10, tint.darkened(0.3), maxf(0.8, r * 0.14))
        "flame":
            _fill(canvas, _placed(at, r, turn, [[0.1, -1.0], [0.28, -0.45], [0.62, -0.62], [0.72, 0.2], [0.42, 0.85], [-0.42, 0.85], [-0.74, 0.2], [-0.44, -0.32], [-0.22, -0.12]]), tint)
            if tint.a > 0.99:
                _fill(canvas, _placed(at + Vector2(0, r * 0.36), r * 0.42, turn, [[0.0, -1.0], [0.6, 0.1], [0.4, 0.9], [-0.4, 0.9], [-0.6, 0.1]]), tint.lightened(0.5))
        "moon":
            var points := PackedVector2Array()
            for k in range(15):
                points.append(at + Vector2.from_angle(0.9 + (TAU - 1.8) * k / 14.0 + turn) * r)
            var inner := at + Vector2.from_angle(turn) * r * 0.45
            for k in range(1, 12):
                points.append(inner + Vector2.from_angle(TAU - 1.24 - (TAU - 2.48) * k / 12.0 + turn) * r * 0.80)
            _fill(canvas, points, tint)
        "crown": _fill(canvas, _placed(at, r, turn, [[-1.0, -0.55], [-0.5, -0.02], [0.0, -0.9], [0.5, -0.02], [1.0, -0.55], [0.8, 0.75], [-0.8, 0.75]]), tint)
        "bolt": _fill(canvas, _placed(at, r, turn, [[0.3, -1.0], [-0.65, 0.18], [-0.05, 0.18], [-0.3, 1.0], [0.65, -0.2], [0.05, -0.2]]), tint)
        "heart":
            var points := PackedVector2Array()
            for k in range(24):
                var t := TAU * k / 24.0
                points.append(at + Vector2(16.0 * pow(sin(t), 3.0), -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))).rotated(turn) * r / 16.0)
            _fill(canvas, points, tint)
        "planet":
            canvas.draw_circle(at, r * 0.6, tint)
            var ring := PackedVector2Array()
            for k in range(25):
                ring.append(at + Vector2(cos(TAU * k / 24.0) * 1.2, sin(TAU * k / 24.0) * 0.36).rotated(turn - 0.35) * r)
            canvas.draw_polyline(ring, tint.lightened(0.4), maxf(0.8, r * 0.14))
        "mushroom":
            canvas.draw_rect(Rect2(at + Vector2(-0.22, 0.0) * r, Vector2(0.44, 0.9) * r), tint.lightened(0.4))
            var cap := PackedVector2Array()
            for k in range(13):
                cap.append(at + Vector2(-cos(PI * k / 12.0) * 0.95, -sin(PI * k / 12.0) * 0.85 + 0.12) * r)
            _fill(canvas, cap, tint)
        "shell":
            var fan := PackedVector2Array([at + Vector2(0, 0.8) * r])
            for k in range(11):
                fan.append(at + Vector2(0, 0.35) * r + Vector2.from_angle(PI + PI * k / 10.0) * r * (1.0 if k % 2 == 0 else 0.88))
            _fill(canvas, fan, tint)
            for k in range(1, 5):
                canvas.draw_line(at + Vector2(0, 0.7) * r, at + Vector2(0, 0.35) * r + Vector2.from_angle(PI + PI * k / 5.0) * r * 0.8, tint.darkened(0.3), maxf(0.8, r * 0.1))
        "blossom":
            for k in range(5):
                canvas.draw_circle(at + Vector2.from_angle(turn - PI / 2.0 + TAU * k / 5.0) * r * 0.55, r * 0.42, tint)
            canvas.draw_circle(at, r * 0.28, Color(Color("#ffe27a"), tint.a))
        "petal": _fill(canvas, _placed(at, r, turn, [[-0.9, 0.0], [-0.35, -0.48], [0.45, -0.42], [0.8, -0.14], [0.62, 0.0], [0.8, 0.16], [0.45, 0.42], [-0.35, 0.46]]), tint)


static func _fill(canvas: CanvasItem, points: PackedVector2Array, tint: Color) -> void:
    canvas.draw_colored_polygon(points, tint)


static func _placed(at: Vector2, r: float, turn: float, shape: Array) -> PackedVector2Array:
    var points := PackedVector2Array()
    for point in shape:
        points.append(at + Vector2(point[0], point[1]).rotated(turn) * r)
    return points


static func _spikes(at: Vector2, outer: float, inner: float, count: int, turn: float) -> PackedVector2Array:
    var points := PackedVector2Array()
    for k in range(count * 2):
        points.append(at + Vector2.from_angle(turn - PI / 2.0 + PI * k / count) * (outer if k % 2 == 0 else inner))
    return points
