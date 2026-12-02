extends "res://scripts/drawn_look.gd"
# Phase 71: draws every menu background, with no picture files. Names, prices and unlocks are in economy.gd. Every
# background in Economy.MENU_BACKGROUNDS needs a line in LIVING, a drawing function, and a line in _draw().
#
# A background goes over the theme's scene and the background's color, and behind the menus. Text sits on it in places,
# so it stays faint: nothing is brighter than about half strength. It never takes taps.
#
# Sizes are in units. A unit is a hundredth of the square root of the area, so a background looks the same on a phone
# screen and in a small box. "w" and "h" are the width and height in units.
# Backgrounds that are true in LIVING move. Every premium one does. Lights always fade slowly and never flash.
const LIVING := {
    "midnight": false, "nebula": false, "ocean": false, "forest": false, "sunset": false,
    "starfield": false, "galaxy": false, "candy": false, "neon": false, "petals": false, "runes": false,
    "ice": false, "gold": false, "constellations": false, "rings": false, "aurora": false,
    # The hardest background to earn is the only earned one that moves.
    "wormhole": true,
    "lava": true, "warp": true, "rain": true, "fireflies": true, "snow": true, "jellyfish": true,
}

var w := 75.0
var h := 133.0


# can_move is false when Reduce Motion is on.
static func make(background_id: String, can_move: bool = false) -> Control:
    var backdrop = new()
    backdrop.id = background_id if LIVING.has(background_id) else "midnight"
    backdrop.moving = can_move and bool(LIVING[backdrop.id])
    backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
    backdrop.clip_contents = true
    return backdrop


func _draw() -> void:
    if size.x < 8.0 or size.y < 8.0:
        return
    _set_time()
    var unit := sqrt(size.x * size.y) / 100.0
    w = size.x / unit
    h = size.y / unit
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * unit)
    match id:
        "nebula": _nebula()
        "ocean": _ocean()
        "forest": _forest()
        "sunset": _sunset()
        "starfield": _starfield()
        "galaxy": _galaxy()
        "candy": _candy()
        "neon": _neon()
        "petals": _petals()
        "runes": _runes()
        "ice": _ice()
        "gold": _gold()
        "constellations": _constellations()
        "rings": _rings()
        "aurora": _aurora()
        "wormhole": _wormhole()
        "lava": _lava()
        "warp": _warp()
        "rain": _rain()
        "fireflies": _fireflies()
        "snow": _snow()
        "jellyfish": _jellyfish()
    draw_set_transform(Vector2.ZERO)


# ---- drawing tools ----
# A number from 0 to 1 that looks random, but is always the same.
func _r(k: int, salt: float = 0.0) -> float:
    return fposmod(sin(k * 12.9898 + salt * 78.233) * 43758.5453, 1.0)


func _spot(k: int, salt: float = 0.0) -> Vector2:
    return Vector2(_r(k, salt) * w, _r(k, salt + 0.5) * h)


func _light(at: Vector2, r: float, color: Color) -> void:
    ThemeScene.glow(self, at, r, color)


func _dots(count: int, color: Color, biggest: float, salt: float = 0.0) -> void:
    for k in range(count):
        draw_circle(_spot(k, salt), 0.25 + _r(k, salt + 2.0) * biggest, Color(color, color.a * (0.4 + 0.6 * _r(k, salt + 3.0))), true, -1.0, true)


func _faint(color: Color, strength: float) -> Color:
    return Color(color, strength)


# ---- free ----
func _nebula() -> void:
    for cloud in [[0.15, 0.20, 34.0, "#b04fe0"], [0.85, 0.42, 40.0, "#5f6bff"], [0.30, 0.72, 36.0, "#ff6fb5"], [0.80, 0.90, 30.0, "#8f5fff"]]:
        _light(Vector2(w * cloud[0], h * cloud[1]), cloud[2], _faint(Color(str(cloud[3])), 0.30))
    _dots(50, Color(1, 1, 1, 0.55), 0.5)


func _ocean() -> void:
    for k in range(6):
        var x := w * (0.08 + 0.18 * k)
        draw_polygon(PackedVector2Array([Vector2(x - 3, 0), Vector2(x + 3, 0), Vector2(x + 14, h), Vector2(x - 6, h)]), PackedColorArray([Color(0.7, 1, 1, 0.14), Color(0.7, 1, 1, 0.14), Color(0.7, 1, 1, 0.0), Color(0.7, 1, 1, 0.0)]))
    for k in range(26):
        var at := _spot(k, 4.0)
        draw_arc(at, 0.6 + _r(k, 5.0) * 1.6, 0.0, TAU, 14, Color("#bff6ff", 0.40), 0.4, true)


func _forest() -> void:
    for side in [0.0, 1.0]:
        for k in range(5):
            var at := Vector2(w * side + (4.0 + k * 3.0) * (1.0 - 2.0 * side), h * (0.08 + k * 0.2) + _r(k, side) * 6.0)
            _mark("leaf", at, 3.0 + _r(k, side + 1.0) * 2.0, Color("#3f9e6b", 0.45), k + side * 2.0)
    for k in range(18):
        var at := _spot(k, 7.0)
        _light(at, 2.6, Color("#e9ff8a", 0.35))
        draw_circle(at, 0.4, Color("#fbffd0", 0.6), true, -1.0, true)


func _sunset() -> void:
    _light(Vector2(w * 0.5, h * 1.02), w * 0.7, Color("#ff9a6b", 0.40))
    _light(Vector2(w * 0.5, h * 0.96), 14.0, Color("#ffe08a", 0.45))
    for k in range(4):
        var y := h * (0.55 + k * 0.1)
        draw_line(Vector2(w * (0.1 + _r(k) * 0.2), y), Vector2(w * (0.6 + _r(k, 1.0) * 0.3), y), Color("#ff8fb0", 0.22), 1.6, true)
    for k in range(5):
        var at := Vector2(w * (0.2 + _r(k, 2.0) * 0.6), h * (0.25 + _r(k, 3.0) * 0.2))
        draw_polyline(PackedVector2Array([at + Vector2(-2, -0.8), at, at + Vector2(2, -0.8)]), Color(0.1, 0.05, 0.15, 0.45), 0.5, true)


# ---- for coins ----
func _starfield() -> void:
    _dots(110, Color(1, 1, 1, 0.6), 0.55)
    for k in range(10):
        var at := _spot(k, 9.0)
        _light(at, 3.0, Color("#cfe0ff", 0.35))
        Marks.draw_mark(self, "sparkle", at, 1.6 + _r(k, 10.0) * 1.2, Color(1, 1, 1, 0.65))


func _galaxy() -> void:
    _dots(60, Color(1, 1, 1, 0.5), 0.4)
    var middle := Vector2(w * 0.72, h * 0.32)
    _light(middle, 26.0, Color("#9f7bff", 0.32))
    _light(middle, 8.0, Color("#fff0d0", 0.45))
    for arm in range(2):
        for k in range(46):
            var d := k / 45.0
            var at := middle + Vector2.from_angle(PI * arm + d * 4.2).rotated(0.3) * Vector2(1.0, 0.55) * d * 26.0
            draw_circle(at + Vector2(_r(k, arm) - 0.5, _r(k, arm + 2.0) - 0.5) * 2.4, 0.3 + (1.0 - d) * 0.5, Color(["#cfe0ff", "#e6c8ff", "#ffd3e8"][k % 3], 0.55), true, -1.0, true)


func _candy() -> void:
    var colors := [Color("#ffb0dc"), Color("#b0e8ff"), Color("#fff0a8"), Color("#c9b0ff")]
    for k in range(7):
        var at := Vector2(w * _r(k, 11.0), h * (0.08 + k * 0.14))
        for puff in [[-4, 0, 3.6], [0, -1.6, 4.4], [4, 0, 3.6], [0, 1.4, 3.2]]:
            draw_circle(at + Vector2(puff[0], puff[1]), puff[2], Color(colors[k % 4], 0.28), true, -1.0, true)
    for k in range(60):
        var at := _spot(k, 12.0)
        var way := Vector2.from_angle(_r(k, 13.0) * TAU) * 0.8
        draw_line(at - way, at + way, Color(colors[k % 4], 0.55), 0.5, true)


func _neon() -> void:
    var horizon := h * 0.68
    _light(Vector2(w * 0.5, horizon), w * 0.6, Color("#ff4fd8", 0.22))
    draw_line(Vector2(0, horizon), Vector2(w, horizon), Color("#ff7ae6", 0.45), 0.6, true)
    for k in range(-10, 11):
        draw_line(Vector2(w * 0.5 + k * 3.0, horizon), Vector2(w * 0.5 + k * 14.0, h + 2.0), Color("#4fe8ff", 0.22), 0.4, true)
    for k in range(8):
        var y := horizon + pow(k / 8.0, 2.0) * (h - horizon + 4.0)
        draw_line(Vector2(0, y), Vector2(w, y), Color("#4fe8ff", 0.22), 0.4, true)
    for k in range(int(w / 7.0) + 1):
        var tall := 4.0 + _r(k, 14.0) * 9.0
        draw_rect(Rect2(k * 7.0, horizon - tall, 6.0, tall), Color("#3a1670", 0.35))
    _dots(30, Color(1, 1, 1, 0.45), 0.35)


func _petals() -> void:
    for side in [0.0, 1.0]:
        var root := Vector2(w * side, h * (0.04 + side * 0.04))
        var branch := PackedVector2Array([root, root + Vector2((1.0 - 2.0 * side) * 10.0, 5.0), root + Vector2((1.0 - 2.0 * side) * 18.0, 6.0)])
        draw_polyline(branch, Color("#4a2a30", 0.5), 1.2, true)
        for k in range(5):
            _flower(branch[1].lerp(branch[2], k / 4.0) + Vector2(0, 1.8 if k % 2 else -1.5), 1.8, Color("#ffb5d3", 0.55), k)
    for k in range(40):
        Marks.draw_mark(self, "petal", _spot(k, 15.0), 0.9 + _r(k, 16.0) * 0.6, Color("#ffc0dc", 0.45), _r(k, 17.0) * TAU)


func _runes() -> void:
    for ring in [[0.25, 0.22, 12.0], [0.80, 0.55, 15.0], [0.30, 0.86, 10.0]]:
        var at := Vector2(w * ring[0], h * ring[1])
        var r: float = ring[2]
        _light(at, r * 1.4, Color("#5fd8ff", 0.16))
        draw_arc(at, r, 0.0, TAU, 48, Color("#7fe8ff", 0.40), 0.4, true)
        draw_arc(at, r * 0.78, 0.0, TAU, 40, Color("#7fe8ff", 0.30), 0.3, true)
        for k in range(8):
            var spot := at + Vector2.from_angle(TAU * k / 8.0) * r * 0.89
            var turn := TAU * k / 8.0
            draw_polyline(PackedVector2Array([spot + Vector2(-0.6, -0.9).rotated(turn), spot + Vector2(0.4, 0).rotated(turn), spot + Vector2(-0.6, 0.9).rotated(turn)]), Color("#bff4ff", 0.55), 0.3, true)
        Marks.draw_mark(self, "star", at, r * 0.35, Color("#7fe8ff", 0.25))


# ---- earned ----
func _ice() -> void:
    for corner: Vector2 in [Vector2(0, 0), Vector2(w, 0), Vector2(0, h), Vector2(w, h)]:
        for k in range(5):
            var way: Vector2 = (Vector2(w, h) * 0.5 - corner).normalized().rotated((_r(k, corner.x + corner.y) - 0.5) * 1.4)
            _mark("snow", corner + way * (4.0 + k * 3.2), 2.6 - k * 0.3, Color("#dff6ff", 0.45), k)
    _dots(40, Color("#e6f8ff", 0.5), 0.4)


func _gold() -> void:
    var from := Vector2(w * 0.1, -4.0)
    for k in range(7):
        var way := Vector2.from_angle(PI * 0.22 + k * 0.12)
        draw_polygon(PackedVector2Array([from, from + way.rotated(-0.03) * h * 1.2, from + way.rotated(0.03) * h * 1.2]), PackedColorArray([Color("#ffe08a", 0.22), Color("#ffe08a", 0.0), Color("#ffe08a", 0.0)]))
    _light(from, 30.0, Color("#ffd86e", 0.35))
    _dots(36, Color("#ffe9a8", 0.55), 0.35, 18.0)


func _constellations() -> void:
    _dots(60, Color(1, 1, 1, 0.4), 0.35)
    var shapes := [[[0.15, 0.10], [0.26, 0.14], [0.34, 0.09], [0.42, 0.16], [0.36, 0.24]], [[0.62, 0.40], [0.72, 0.36], [0.84, 0.42], [0.78, 0.52], [0.66, 0.50]], [[0.18, 0.70], [0.28, 0.78], [0.22, 0.88], [0.36, 0.84]]]
    for shape in shapes:
        var points := PackedVector2Array()
        for spot in shape:
            points.append(Vector2(w * spot[0], h * spot[1]))
        draw_polyline(points, Color("#a8d0ff", 0.35), 0.35, true)
        for point in points:
            _light(point, 2.4, Color("#cfe0ff", 0.4))
            draw_circle(point, 0.6, Color(1, 1, 1, 0.75), true, -1.0, true)


func _rings() -> void:
    _dots(50, Color(1, 1, 1, 0.45), 0.35)
    var planet := Vector2(w * 0.95, h * 0.78)
    _light(planet, 34.0, Color("#ff9f5c", 0.18))
    draw_circle(planet, 20.0, Color("#d9733a", 0.42), true, -1.0, true)
    for band in [-10.0, -3.0, 6.0]:
        draw_line(planet + Vector2(-19, band), planet + Vector2(19, band), Color("#ffc98a", 0.20), 2.2, true)
    var ring := PackedVector2Array()
    for k in range(41):
        ring.append(planet + Vector2(cos(TAU * k / 40.0) * 34.0, sin(TAU * k / 40.0) * 7.0).rotated(-0.35))
    draw_polyline(ring, Color("#ffe3b0", 0.42), 1.4, true)
    for moon in [[0.18, 0.18, 3.0, "#cfd8ff"], [0.70, 0.12, 1.8, "#5fe0c8"]]:
        draw_circle(Vector2(w * moon[0], h * moon[1]), moon[2], Color(Color(str(moon[3])), 0.45), true, -1.0, true)


func _aurora() -> void:
    _dots(40, Color(1, 1, 1, 0.4), 0.35)
    for band in [[0.10, "#7dffb8", 0.0], [0.17, "#58e6ff", 2.0], [0.06, "#d18cff", 4.0]]:
        var color := Color(str(band[1]))
        for k in range(30):
            var x0 := w * k / 30.0
            var x1 := w * (k + 1) / 30.0
            var y0: float = h * band[0] + 5.0 * sin(x0 / 12.0 + band[2])
            var y1: float = h * band[0] + 5.0 * sin(x1 / 12.0 + band[2])
            draw_polygon(PackedVector2Array([Vector2(x0, y0), Vector2(x1, y1), Vector2(x1, y1 + 16.0), Vector2(x0, y0 + 16.0)]), PackedColorArray([Color(color, 0.0), Color(color, 0.0), Color(color, 0.30), Color(color, 0.30)]))
            draw_polygon(PackedVector2Array([Vector2(x0, y0 + 16.0), Vector2(x1, y1 + 16.0), Vector2(x1, y1 + 22.0), Vector2(x0, y0 + 22.0)]), PackedColorArray([Color(color, 0.30), Color(color, 0.30), Color(color, 0.0), Color(color, 0.0)]))


func _wormhole() -> void:
    _dots(40, Color(1, 1, 1, 0.4), 0.35)
    var middle := Vector2(w * 0.5, h * 0.45)
    _light(middle, 30.0, Color("#7a4fe0", 0.30))
    # Rings grow out of the middle and fade, so it seems to pull you in.
    for k in range(7):
        var grow := fposmod(time * 0.12 + k / 7.0, 1.0)
        var r := 2.0 + grow * 40.0
        var points := PackedVector2Array()
        for step in range(49):
            var turn := TAU * step / 48.0
            points.append(middle + Vector2(cos(turn) * r, sin(turn) * r * 0.62).rotated(time * 0.15 + k))
        draw_polyline(points, Color(Color("#a8d0ff").lerp(Color("#ff8fe0"), grow), 0.45 * sin(grow * PI)), 0.4 + grow * 0.8, true)
    for k in range(24):
        var turn := TAU * _r(k, 20.0) + time * (0.3 + _r(k, 21.0) * 0.3)
        var far := fposmod(_r(k, 22.0) + time * 0.06, 1.0) * 34.0
        draw_circle(middle + Vector2(cos(turn) * far, sin(turn) * far * 0.62), 0.3 + far * 0.012, Color(1, 1, 1, 0.55 * (far / 34.0)), true, -1.0, true)
    _light(middle, 5.0, Color("#fff0ff", 0.5))


# ---- premium ----
func _lava() -> void:
    _light(Vector2(w * 0.5, h + 4.0), w * 0.7, Color("#ff5a2a", 0.30 + 0.06 * _pulse(4.0)))
    for k in range(5):
        var at := Vector2(w * (0.1 + 0.2 * k), h - 2.0)
        var crack := PackedVector2Array([at, at + Vector2(2, -6), at + Vector2(-1, -11), at + Vector2(2.5, -16)])
        draw_polyline(crack, Color("#ff9a3a", 0.30 + 0.20 * _pulse(3.4, k * 0.2)), 0.8, true)
    for k in range(34):
        var rise := fposmod(time * (0.04 + 0.03 * _r(k, 23.0)) + _r(k, 24.0), 1.0)
        var at := Vector2(_r(k, 25.0) * w + sin(time * 0.8 + k) * 2.0, h + 2.0 - rise * h * 1.04)
        var seen := sin(rise * PI)
        _light(at, 2.2, Color("#ff9a3a", 0.45 * seen))
        draw_circle(at, 0.4, Color("#ffd28a", 0.75 * seen), true, -1.0, true)


func _warp() -> void:
    var middle := Vector2(w * 0.5, h * 0.42)
    _light(middle, 20.0, Color("#6a8cff", 0.18))
    # Stars rush out from the middle, faster as they get near the edge.
    for k in range(60):
        var way := Vector2.from_angle(TAU * _r(k, 26.0))
        var travel := fposmod(time * (0.22 + 0.12 * _r(k, 27.0)) + _r(k, 28.0), 1.0)
        var far := pow(travel, 2.2) * 80.0
        var long := 0.6 + far * 0.12
        var head := middle + way * (4.0 + far)
        var color := Color(["#ffffff", "#bcd0ff", "#ffd8f0"][k % 3], 0.55 * minf(travel * 3.0, 1.0))
        draw_line(head - way * long, head, color, 0.25 + travel * 0.5, true)


func _rain() -> void:
    for k in range(70):
        var fall := fposmod(time * (0.6 + 0.3 * _r(k, 29.0)) + _r(k, 30.0), 1.0)
        var at := Vector2(_r(k, 31.0) * (w + 10.0) - fall * 8.0, -4.0 + fall * (h + 8.0))
        var color := Color(["#4fe8ff", "#ff7ae6", "#bcd0ff"][k % 3], 0.40)
        draw_line(at, at + Vector2(-0.8, 4.0), color, 0.3, true)
    for k in range(6):
        var grow := fposmod(time * 0.5 + _r(k, 32.0), 1.0)
        var at := Vector2(_r(k, 33.0) * w, h - 3.0 - _r(k, 34.0) * 5.0)
        var ripple := PackedVector2Array()
        for step in range(25):
            ripple.append(at + Vector2(cos(TAU * step / 24.0) * grow * 4.0, sin(TAU * step / 24.0) * grow * 1.2))
        draw_polyline(ripple, Color("#4fe8ff", 0.35 * (1.0 - grow)), 0.3, true)


func _fireflies() -> void:
    for k in range(30):
        var at := _spot(k, 35.0) + Vector2(sin(time * (0.3 + _r(k, 36.0) * 0.3) + k) * 6.0, cos(time * (0.25 + _r(k, 37.0) * 0.3) + k * 2.0) * 5.0)
        var glow := _pulse(3.0 + _r(k, 38.0) * 3.0, _r(k, 39.0))
        _light(at, 3.6, Color("#e9ff8a", 0.45 * glow))
        draw_circle(at, 0.45, Color("#fbffd0", 0.25 + 0.5 * glow), true, -1.0, true)


func _snow() -> void:
    for k in range(70):
        var fall := fposmod(time * (0.05 + 0.04 * _r(k, 40.0)) + _r(k, 41.0), 1.0)
        var at := Vector2(_r(k, 42.0) * w + sin(time * 0.6 + k) * 2.5, -2.0 + fall * (h + 4.0))
        if k % 6 == 0:
            _mark("snow", at, 1.3, Color(1, 1, 1, 0.55), time * 0.3 + k)
        else:
            draw_circle(at, 0.3 + _r(k, 43.0) * 0.5, Color(1, 1, 1, 0.55), true, -1.0, true)


func _jellyfish() -> void:
    _ocean_light()
    for k in range(7):
        var rise := fposmod(time * (0.018 + 0.01 * _r(k, 44.0)) + _r(k, 45.0), 1.0)
        var at := Vector2(_r(k, 46.0) * w + sin(time * 0.4 + k) * 4.0, h + 10.0 - rise * (h + 20.0))
        var grow := 0.7 + _r(k, 47.0) * 0.6
        var color := Color(["#ffa8e0", "#a8d8ff", "#d3b0ff"][k % 3])
        var squeeze := 1.0 + 0.10 * sin(time * 1.6 + k)
        _light(at, 9.0 * grow, Color(color, 0.22))
        for line in range(4):
            var trail := PackedVector2Array()
            for step in range(7):
                trail.append(at + Vector2(-3.0 + line * 2.0 + sin(time * 1.4 + step * 0.7 + line + k) * step * 0.25, 1.0 + step * 1.8) * grow)
            draw_polyline(trail, Color(color, 0.35), 0.3, true)
        var bell := PackedVector2Array()
        for step in range(13):
            bell.append(at + Vector2(cos(PI + PI * step / 12.0) * 4.0 * squeeze, sin(PI + PI * step / 12.0) * 3.6 / squeeze) * grow)
        bell.append(at + Vector2(2.0, 0.6) * grow)
        bell.append(at + Vector2(-2.0, 0.6) * grow)
        draw_colored_polygon(bell, Color(color, 0.40))


func _ocean_light() -> void:
    for k in range(4):
        var x := w * (0.15 + 0.25 * k)
        draw_polygon(PackedVector2Array([Vector2(x - 3, 0), Vector2(x + 3, 0), Vector2(x + 12, h), Vector2(x - 6, h)]), PackedColorArray([Color(0.6, 0.9, 1, 0.10), Color(0.6, 0.9, 1, 0.10), Color(0.6, 0.9, 1, 0.0), Color(0.6, 0.9, 1, 0.0)]))
