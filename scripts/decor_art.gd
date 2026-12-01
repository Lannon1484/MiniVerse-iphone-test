extends "res://scripts/drawn_look.gd"
# Phase 69: draws every banner decoration, at any size, with no picture files. Names, prices and unlocks are in economy.gd.
# Every decoration in Economy.BANNER_DECORATIONS needs a line in LIVING, a drawing function, and a line in _draw().
#
# A decoration goes on top of a banner of any kind, behind the avatar and nameplate. Like a banner, it's 100 units tall
# and "w" units long. It stays near the edges and in the corners, so the banner's picture can still be seen. Everything
# has a dark outline, so it stands out on both light and dark banners. Nothing goes outside the banner.
# Decorations that are true in LIVING move. Every premium one does. Lights always fade slowly and never flash.
const TALL := 100.0
const LIVING := {
    "none": false, "sparkles": false, "hearts": false,
    "garland": false, "crown": false, "shells": false, "candy": false, "cobweb": false, "icicles": false,
    "stars": false, "laurel": false, "master_flame": false, "master_gem": false, "achievement_star": false,
    # The hardest decoration to earn is the only earned one that moves.
    "achievement_crown": true,
    "diamonds": true, "dragon": true, "kitten": true, "lights": true, "butterflies": true, "blossom": true,
}
const GOLD := Color("#ffcf4a")

var w := 320.0


# can_move is false when Reduce Motion is on.
static func make(decoration_id: String, can_move: bool = false) -> Control:
    var decoration = new()
    decoration.id = decoration_id if LIVING.has(decoration_id) else "none"
    decoration.moving = can_move and bool(LIVING[decoration.id])
    decoration.mouse_filter = Control.MOUSE_FILTER_IGNORE
    decoration.clip_contents = true
    return decoration


func _draw() -> void:
    if size.x < 8.0 or size.y < 8.0:
        return
    _set_time()
    var unit := size.y / TALL
    w = size.x / unit
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * unit)
    match id:
        "sparkles": _sparkles()
        "hearts": _hearts()
        "garland": _garland()
        "crown": _royal_crown()
        "shells": _shells()
        "candy": _candy()
        "cobweb": _cobweb()
        "icicles": _icicles()
        "stars": _stars()
        "laurel": _laurel()
        "master_flame": _master_flame()
        "master_gem": _master_gem()
        "achievement_star": _achievement_star()
        "achievement_crown": _achievement_crown()
        "diamonds": _diamonds()
        "dragon": _dragon()
        "kitten": _kitten()
        "lights": _lights()
        "butterflies": _butterflies()
        "blossom": _blossom()
    draw_set_transform(Vector2.ZERO)


# ---- drawing tools ----
# The corners, starting at the top left and going clockwise. In each one, x and y go towards the middle of the banner.
func _corner(number: int) -> Transform2D:
    var right := number == 1 or number == 2
    var low := number >= 2
    return Transform2D(0.0, Vector2(-1 if right else 1, -1 if low else 1), 0.0, Vector2(w if right else 0.0, TALL if low else 0.0))


func _light(at: Vector2, r: float, color: Color) -> void:
    ThemeScene.glow(self, at, r, color)


func _cord(points: PackedVector2Array, color: Color, thick: float) -> void:
    draw_polyline(points, color.darkened(0.6), thick + 1.4, true)
    draw_polyline(points, color, thick, true)


# How many loops hang along the top.
func _loops() -> int:
    return maxi(roundi(w / 46.0), 3)


# A place on the loops. Each whole number is where two of them meet.
func _loop_spot(along: float, high: float, sag: float) -> Vector2:
    var part := fposmod(along, 1.0)
    return Vector2(along * w / _loops(), high + sag * 4.0 * part * (1.0 - part))


func _loop_line(high: float, sag: float) -> PackedVector2Array:
    var line := PackedVector2Array()
    for k in range(_loops() * 10 + 1):
        line.append(_loop_spot(k / 10.0, high, sag))
    return line


# A curled gold bracket with a gem.
func _bracket(place: Transform2D, gem: Color) -> void:
    _soft(place, [[1, 1], [18, 1], [36, 2.5], [28, 6], [13, 8], [8, 13], [6, 28], [2.5, 36], [1, 18]], GOLD, 1.2)
    draw_polyline(PackedVector2Array([place * Vector2(28, 3.2), place * Vector2(9, 3.6), place * Vector2(3.6, 9), place * Vector2(3.2, 28)]), Color("#fff3b8"), 1.0, true)
    for tip in [[37, 4], [4, 37]]:
        _ball(place * _point(tip), 3.2, GOLD)
    _jewel(place * Vector2(8, 8), 6.0, gem)


func _big_crown(place: Transform2D) -> void:
    _hard(place, [[-12, 8], [-15, -7], [-7, 0], [0, -12], [7, 0], [15, -7], [12, 8]], GOLD, 1.3)
    _hard(place, [[-12, 8], [-11.8, 4], [11.8, 4], [12, 8]], Color("#d9962a"), 0.9)
    for tip in [[-15, -8], [0, -13], [15, -8]]:
        _ball(place * _point(tip), 2.5, Color("#fff8d8"))
    _jewel(place * Vector2(0, -1), 3.6, Color("#ff5f8f"))
    for side in [-1.0, 1.0]:
        _jewel(place * Vector2(side * 8, 1.6), 2.5, Color("#4fd8ff"))


# A row of little balls along the top and bottom edges.
func _beads(step: float, r: float, color: Color) -> void:
    for k in range(int((w - 84.0) / step) + 1):
        for y in [3.6, 96.4]:
            _ball(Vector2(42.0 + k * step, y), r, color)


func _crystal(place: Transform2D, tall: float, color: Color) -> void:
    var half := tall * 0.18
    _hard(place, [[-half, 0], [-half, -tall * 0.68], [0, -tall], [half, -tall * 0.68], [half, 0]], color, 1.0)
    _hard(place, [[-half * 0.75, -0.5], [-half * 0.75, -tall * 0.66], [-half * 0.05, -tall * 0.88], [-half * 0.05, -0.5]], color.lightened(0.55), 0.0)


# A sparkle with wide points, so it can be seen on busy banners.
func _twinkle(at: Vector2, r: float, color: Color) -> void:
    var points := PackedVector2Array()
    for k in range(8):
        points.append(at + Vector2.from_angle(PI * k / 4.0) * (r if k % 2 == 0 else r * 0.36))
    _shape(points, color, 1.2)


# ---- free ----
func _sparkles() -> void:
    for number in range(4):
        for spot in [[13, 13, 12.0], [29, 8, 5.5], [8, 29, 5.5], [25, 23, 3.6]]:
            _twinkle(_corner(number) * Vector2(spot[0], spot[1]), spot[2], Color("#ffe05a") if spot[2] > 5.0 else Color("#ffffff"))
    for k in range(int((w - 100.0) / 22.0) + 1):
        for y in [6.0, 94.0]:
            _twinkle(Vector2(50.0 + k * 22.0, y), 5.2 if k % 2 else 3.8, Color("#ffffff") if k % 2 else Color("#ffe05a"))


func _hearts() -> void:
    _cord(_loop_line(3.0, 5.0), Color("#ffb5d1"), 1.8)
    for k in range(1, _loops()):
        _mark("heart", _loop_spot(k, 6.0, 0.0), 5.6, Color("#ff6f9f") if k % 2 else Color("#ff9dc0"))
    for number in range(4):
        var lean := 0.3 if number in [0, 3] else -0.3
        for spot in [[14, 14, 11.5, "#ff4f86"], [31, 10, 6.5, "#ff9dc0"], [9, 31, 6.5, "#ff9dc0"], [26, 25, 4.0, "#ffd3e2"]]:
            _mark("heart", _corner(number) * Vector2(spot[0], spot[1]), spot[2], Color(str(spot[3])), -lean)
        draw_circle(_corner(number) * Vector2(14, 14) + Vector2(-4.2, -4.4), 2.0, Color(1, 1, 1, 0.75), true, -1.0, true)


# ---- for coins ----
func _garland() -> void:
    _cord(_loop_line(3.0, 10.0), Color("#4fa848"), 2.0)
    for k in range(_loops() * 5):
        var at := _loop_spot(k / 5.0 + 0.1, 3.0, 10.0)
        _mark("leaf", at + Vector2(0, 2.6 if k % 2 else -1.0), 5.0, Color("#6fc257") if k % 2 else Color("#93dd62"), 0.7 if k % 2 else -0.5)
    var colors := [Color("#ff8fbf"), Color("#ffffff"), Color("#ffb84a"), Color("#c9a0ff")]
    for k in range(1, _loops()):
        _flower(_loop_spot(k, 7.0, 0.0), 6.6, colors[k % 4])
        _flower(_loop_spot(k - 0.5, 4.0, 9.0), 4.6, colors[(k + 1) % 4])
    for number in range(4):
        var place := _corner(number)
        for leaf in [[27, 5], [5, 27], [21, 18], [35, 7], [7, 35]]:
            _mark("leaf", place * _point(leaf), 7.4, Color("#5cb852"), (place.basis_xform(_point(leaf) - Vector2(10, 10))).angle())
        _rose(place * Vector2(12, 12), 11.5, Color("#ff5f8f"))
        _flower(place * Vector2(27, 9), 5.6, colors[2])
        _flower(place * Vector2(9, 27), 5.6, colors[3])


func _royal_crown() -> void:
    _beads(11.0, 2.4, Color("#fff8e6"))
    for number in [0, 2, 3]:
        _bracket(_corner(number), Color("#ff5f8f"))
    # Red velvet behind the crown.
    _soft(_corner(1), [[-2, -2], [52, -2], [44, 8], [33, 26], [23, 36], [8, 43], [-2, 54]], Color("#b5213f"), 1.4)
    _cord(PackedVector2Array([_corner(1) * Vector2(50, 1), _corner(1) * Vector2(40, 14), _corner(1) * Vector2(29, 30), _corner(1) * Vector2(14, 39), _corner(1) * Vector2(1, 50)]), GOLD, 1.8)
    _big_crown(_at(w - 20.0, 20, 0.94, 0.22))


func _shells() -> void:
    var line := _loops() * 6
    for k in range(line + 1):
        _ball(_loop_spot(k / 6.0, 4.0, 6.0), 2.5 if k % 6 else 4.0, Color("#fff3e6") if k % 6 else Color("#ffd3e6"))
    for number in range(4):
        var place := _corner(number)
        var up := number >= 2
        _soft(place, [[-3, -3], [42, -3], [36, 4], [26, 9], [16, 13], [10, 24], [5, 36], [-3, 42]], Color("#ffe3a8"), 1.1)
        if number in [1, 3]:
            _mark("shell", place * Vector2(15, 16), 13.0, Color("#ff9dbd"))
            _starfish(place * Vector2(35, 8), 7.5, Color("#ffa04a"), 0.3)
        else:
            _starfish(place * Vector2(14, 15), 13.5, Color("#ff8a5c"), 0.2 if up else -0.2)
            _mark("shell", place * Vector2(34, 8), 6.5, Color("#b9a0ff"))
        _ball(place * Vector2(8, 34), 4.0, Color("#fff8f0"))


func _starfish(at: Vector2, r: float, color: Color, turn: float) -> void:
    var list: Array = []
    for k in range(10):
        var spot := Vector2.from_angle(PI * k / 5.0 - PI / 2.0) * (1.0 if k % 2 == 0 else 0.50)
        list.append([spot.x, spot.y])
    _soft(_at(at.x, at.y, r, turn), list, color, 1.1)
    for k in range(5):
        for far in [0.30, 0.56]:
            draw_circle(at + Vector2.from_angle(TAU * k / 5.0 - PI / 2.0 + turn) * r * far, r * 0.085, color.lightened(0.6), true, -1.0, true)


func _candy() -> void:
    # Icing drips from the top edge.
    var count := int(w / 13.0)
    var long := w / count
    for k in range(count):
        var drop := 10.0 + (k * 7 % 5) * 1.7
        _soft(_at(long * (k + 0.5), 0), [[-long * 0.56, -3], [long * 0.56, -3], [long * 0.40, drop * 0.55], [0, drop], [-long * 0.40, drop * 0.55]], Color("#ff8fcb"), 1.1)
    draw_rect(Rect2(0, 0, w, 5.5), Color("#ff8fcb"))
    draw_line(Vector2(0, 1.4), Vector2(w, 1.4), Color("#ffd3ec"), 1.4)
    var colors := [Color("#ffe14a"), Color("#6fe8ff"), Color("#ffffff"), Color("#9cf07a"), Color("#b48cff")]
    for k in range(int(w / 8.0)):
        var at := Vector2(5.0 + k * 8.0, 4.6 + k * 5 % 4)
        var way := Vector2.from_angle(k * 2.1) * 1.5
        draw_line(at - way, at + way, colors[k % 5], 1.5, true)
    for number in [2, 3]:
        var place := _corner(number)
        var pop: Vector2 = place * Vector2(15, 30)
        draw_line(place * Vector2(17, -2), pop, Color("#7a4a6b"), 4.0, true)
        draw_line(place * Vector2(17, -2), pop, Color("#fff6fb"), 2.4, true)
        _lollipop(pop, 12.5, Color("#ff5f8f") if number == 2 else Color("#4fc3ff"))
        _mark("candy", place * Vector2(37, 7), 7.5, Color("#ffb84a"), 0.3)
        _gumdrop(place * Vector2(5, 0), Color("#9cf07a"))
        _gumdrop(place * Vector2(27, 0), Color("#c98cff"))


func _lollipop(at: Vector2, r: float, color: Color) -> void:
    draw_circle(at, r + 1.1, color.darkened(0.55), true, -1.0, true)
    draw_circle(at, r, Color("#fff6fb"), true, -1.0, true)
    var swirl := PackedVector2Array()
    for k in range(44):
        swirl.append(at + Vector2.from_angle(k * 0.36) * r * (0.04 + k * 0.0205))
    draw_polyline(swirl, color, r * 0.24, true)
    draw_circle(at + Vector2(-0.4, -0.45) * r, r * 0.15, Color(1, 1, 1, 0.9), true, -1.0, true)


# "at" is the bottom of it.
func _gumdrop(at: Vector2, color: Color) -> void:
    _soft(_at(at.x, at.y), [[-6.5, 1], [-5.5, -7], [0, -11.5], [5.5, -7], [6.5, 1]], color, 1.0)
    draw_circle(at + Vector2(-2, -7), 1.3, Color(1, 1, 1, 0.85), true, -1.0, true)


func _cobweb() -> void:
    for pair in [[1, 52.0], [0, 44.0], [3, 36.0]]:
        var place := _corner(pair[0])
        var long: float = pair[1]
        for layer in [[2.6, Color("#2c1752")], [1.2, Color("#f3edff")]]:
            for k in range(5):
                draw_line(place * Vector2.ZERO, place * (Vector2.from_angle(PI / 8.0 * k) * long), layer[1], layer[0], true)
            for ring in [0.30, 0.52, 0.74, 0.93]:
                var line := PackedVector2Array()
                for k in range(4):
                    for step in range(6):
                        # Each thread bends towards the corner.
                        line.append(place * (Vector2.from_angle(PI / 8.0 * (k + step / 6.0)) * long * ring * (1.0 - 0.13 * sin(PI * step / 6.0))))
                line.append(place * (Vector2(0, 1) * long * ring))
                draw_polyline(line, layer[1], layer[0], true)
    var spider := Vector2(w - 28.0, 47)
    draw_line(Vector2(spider.x, 20), spider, Color("#2c1752"), 2.4, true)
    draw_line(Vector2(spider.x, 20), spider, Color("#f3edff"), 1.1, true)
    for side in [-1.0, 1.0]:
        for leg in [[-6, -9], [-1, -2], [4, 6], [8, 13]]:
            draw_polyline(PackedVector2Array([spider + Vector2(side * 4, leg[0] * 0.4), spider + Vector2(side * 11, leg[0] - 2.0), spider + Vector2(side * 14, leg[1])]), Color("#2c1752"), 1.8, true)
    _ball(spider, 9.0, Color("#8a5fe0"))
    for side in [-1.0, 1.0]:
        draw_circle(spider + Vector2(side * 3.2, -0.6), 2.9, Color.WHITE, true, -1.0, true)
        draw_circle(spider + Vector2(side * 2.8, 0.2), 1.5, Color("#1a0d33"), true, -1.0, true)
    draw_arc(spider + Vector2(0, 3.0), 2.4, 0.3, PI - 0.3, 8, Color("#1a0d33"), 1.1, true)
    for pumpkin in [[w - 17.0, 89.0, 1.15], [w - 40.0, 94.0, 0.62]]:
        _pumpkin(_at(pumpkin[0], pumpkin[1], pumpkin[2]))


func _pumpkin(place: Transform2D) -> void:
    _hard(place, [[-1.6, -8], [-0.6, -13], [2.6, -13], [1.6, -8]], Color("#4fa848"), 0.8)
    for side in [-1.0, 1.0]:
        _soft(place * Transform2D(0.0, Vector2(side, 1), 0.0, Vector2.ZERO), [[2, -8], [9, -7], [11, 0], [8, 7], [2, 8]], Color("#e8742a"), 1.0)
    _soft(place, [[0, -9], [5, -7], [6, 0], [4, 8], [-4, 8], [-6, 0], [-5, -7]], Color("#ff9f43"), 1.0)
    for side in [-1.0, 1.0]:
        _hard(place * Transform2D(0.0, Vector2(side, 1), 0.0, Vector2.ZERO), [[2, -1], [6, -1], [4.4, -5]], Color("#fff3a0"), 0.5)
    _hard(place, [[-6, 1.5], [-3, 2.8], [0, 1.8], [3, 2.8], [6, 1.5], [3, 5.6], [-3, 5.6]], Color("#fff3a0"), 0.5)


func _icicles() -> void:
    for k in range(int(w / 9.0) + 1):
        var long := 12.0 + (k * 7 % 5) * 2.6 + (7.0 if k * 9.0 > w - 40.0 else 0.0)
        _hard(_at(4.0 + k * 9.0, 4), [[-3.6, 0], [3.6, 0], [0, long]], Color("#a6e6ff"), 1.0)
        draw_line(Vector2(3.0 + k * 9.0, 5), Vector2(3.6 + k * 9.0, 2.0 + long * 0.7), Color(1, 1, 1, 0.85), 0.9, true)
    _snow_line(false)
    _snow_line(true)
    for number in [2, 3]:
        var place := _corner(number)
        _soft(place, [[-4, -4], [56, -4], [44, 5], [31, 9], [20, 18], [8, 24], [-4, 26]], Color("#ffffff"), 1.2)
        _soft(place, [[2, 3], [26, 3], [17, 10], [6, 14]], Color("#d3ecff"), 0.0)
    for flake in [[w - 18.0, 32.0, 11.0], [w - 36.0, 45.0, 6.5], [w - 11.0, 54.0, 6.0]]:
        _mark("snow", Vector2(flake[0], flake[1]), flake[2], Color("#ffffff"), 0.26)


# Bumpy snow along the top or bottom edge.
func _snow_line(low: bool) -> void:
    var points := PackedVector2Array()
    var steps := int(w / 5.0)
    for k in range(steps + 1):
        var x := w * k / steps
        var deep := 5.2 + 1.8 * sin(x / 6.5) + 1.0 * sin(x / 15.0)
        points.append(Vector2(x, TALL - deep * 0.7 if low else deep))
    var rim := points.duplicate()
    points.append_array([Vector2(w, TALL + 2.0 if low else -2.0), Vector2(0, TALL + 2.0 if low else -2.0)])
    draw_colored_polygon(points, Color("#ffffff"))
    draw_polyline(rim, Color("#5a86b5"), 1.2, true)


# ---- earned ----
func _stars() -> void:
    _cord(_loop_line(3.0, 7.0), Color("#e5486b"), 3.0)
    for k in range(1, _loops()):
        _mark("star", _loop_spot(k, 6.5, 0.0), 7.0, Color("#ffe05a"))
    for number in range(4):
        var place := _corner(number)
        # A red bow behind the stars.
        _hard(place, [[10, 10], [38, 2], [33, 9], [38, 16]], Color("#c42f55"), 1.0)
        _hard(place, [[10, 10], [2, 38], [9, 33], [16, 38]], Color("#c42f55"), 1.0)
        _mark("star", place * Vector2(15, 15), 14.0, Color("#ffcf3a"))
        _mark("star", place * Vector2(15, 15), 7.0, Color("#fff3a8"))
        for small in [[31, 24, 4.6], [24, 33, 4.6]]:
            _mark("star", place * Vector2(small[0], small[1]), small[2], Color("#ffe98a"), 0.3)


func _laurel() -> void:
    _beads(16.0, 1.9, GOLD)
    for number in range(4):
        var place := _corner(number)
        for branch in [false, true]:
            var stem := PackedVector2Array()
            for k in range(7):
                var spot := Vector2(8.0 + k * 8.0, 8.0 - k * 0.5)
                stem.append(place * (Vector2(spot.y, spot.x) if branch else spot))
            _cord(stem, Color("#b5741c"), 1.2)
            for k in range(1, 7 if not branch else 6):
                for side in [-1.0, 1.0]:
                    var spot := Vector2(8.0 + k * 7.6, 8.0 - k * 0.5 + side * 3.4)
                    var way := Vector2(1.0, side * 0.75)
                    if branch:
                        spot = Vector2(spot.y, spot.x)
                        way = Vector2(way.y, way.x)
                    _mark("leaf", place * spot, 5.6 - k * 0.25, Color("#ffd84a") if side > 0.0 else Color("#e8a52e"), place.basis_xform(way).angle())
        _ball(place * Vector2(9, 9), 7.6, Color("#ffe27a"))
        _jewel(place * Vector2(9, 9), 4.6, Color("#3fc98a"))


func _master_flame() -> void:
    var count := int(w / 11.0)
    for layer in [[1.0, "#c9281f"], [0.72, "#ff7a2b"], [0.42, "#ffe05a"]]:
        for k in range(count + 1):
            var x := w * k / count
            # Taller near the corners.
            var near := clampf(1.0 - minf(x, w - x) / 52.0, 0.0, 1.0)
            var tall: float = (11.0 + (k * 7 % 4) * 1.8 + near * 25.0) * layer[0]
            var wide: float = (8.6 + near * 1.5) * layer[0]
            var lean := sin(k * 2.2) * 2.0
            _soft(_at(x, 101), [[-wide, 1], [-wide * 0.75, -tall * 0.42], [lean, -tall], [wide * 0.75, -tall * 0.42], [wide, 1]], Color(str(layer[1])), 1.0 if layer[0] == 1.0 else 0.0)
    # Iron corners with a flame in each.
    _cord(_loop_line(3.0, 4.0), Color("#8a8fa8"), 1.8)
    for k in range(1, _loops()):
        _mark("flame", _loop_spot(k, 8.0, 0.0), 6.4, Color("#ff8a2b"))
    for number in [0, 1]:
        var place := _corner(number)
        _soft(place, [[-2, -2], [44, -2], [38, 4], [24, 8], [10, 12], [8, 24], [4, 38], [-2, 44]], Color("#5c5f78"), 1.3)
        _light(place * Vector2(17, 18), 24.0, Color("#ffb04a", 0.75))
        _ball(place * Vector2(17, 18), 13.5, Color("#3a2c4a"))
        _mark("flame", place * Vector2(17, 18), 11.5, Color("#ff7a2b"))


func _master_gem() -> void:
    for k in range(_loops() * 7 + 1):
        _ball(_loop_spot(k / 7.0, 3.6, 6.0), 1.9, GOLD)
    var colors := [Color("#ff4f7d"), Color("#4fd8ff"), Color("#5fe08a"), Color("#b48cff")]
    for k in range(_loops()):
        var at := _loop_spot(k + 0.5, 3.6, 6.0)
        _jewel(at + Vector2(0, 6.4), 5.8, colors[k % 4])
    for number in range(4):
        var place := _corner(number)
        _bracket(place, colors[number])
        var at: Vector2 = place * Vector2(16, 16)
        draw_circle(at, 15.4, Color("#6b420c"), true, -1.0, true)
        draw_circle(at, 14.2, GOLD, true, -1.0, true)
        draw_circle(at, 11.4, Color("#7a4a10"), true, -1.0, true)
        var gem := _at(at.x, at.y, 10.5)
        var color: Color = colors[number]
        _hard(gem, [[-0.5, -0.9], [0.5, -0.9], [1, -0.3], [0, 1], [-1, -0.3]], color, 1.0)
        _hard(gem, [[-0.5, -0.9], [0.5, -0.9], [0.3, -0.3], [-0.3, -0.3]], color.lightened(0.65), 0.0)
        _hard(gem, [[-0.3, -0.3], [0.3, -0.3], [0, 0.95]], color.lightened(0.35), 0.0)
        Marks.draw_mark(self, "sparkle", at + Vector2(-6, -7), 5.0, Color.WHITE)


func _achievement_star() -> void:
    _cord(_loop_line(3.0, 6.0), Color("#3f7fe0"), 3.4)
    draw_polyline(_loop_line(3.0, 6.0), Color("#ffe27a"), 1.1, true)
    for k in range(1, _loops()):
        _ball(_loop_spot(k, 4.5, 0.0), 4.4, GOLD)
    for number in [0, 2, 3]:
        var place := _corner(number)
        _hard(place, [[-2, -2], [40, -2], [-2, 40]], Color("#3f7fe0"), 1.2)
        _hard(place, [[-2, 24], [24, -2], [31, -2], [-2, 31]], Color("#ffe27a"), 0.7)
        _mark("star", place * Vector2(10, 10), 8.5, Color("#ffe98a"))
    # A big medal hangs in the corner.
    var at := Vector2(w - 25.0, 37)
    for side in [-1.0, 1.0]:
        _hard(_at(at.x, 0), [[side * 17, -2], [side * 4, -2], [side * -6, 27], [side * 4, 30]], Color("#3f7fe0") if side < 0.0 else Color("#e5486b"), 1.1)
    var edge := PackedVector2Array()
    for k in range(32):
        edge.append(at + Vector2.from_angle(PI * k / 16.0) * (20.0 if k % 2 == 0 else 17.0))
    _shape(edge, Color("#f0a52e"), 1.4)
    _ball(at, 14.4, Color("#ffd84a"))
    _mark("star", at, 10.5, Color("#fff6cf"))


func _achievement_crown() -> void:
    for number in [0, 2, 3]:
        _bracket(_corner(number), Color("#b48cff"))
    _bracket(_corner(1), Color("#b48cff"))
    for k in range(int((w - 84.0) / 12.0) + 1):
        # A glow travels along the beads.
        var bright := pow(_pulse(4.0, -k * 0.06), 3.0)
        for y in [3.8, 96.2]:
            var at := Vector2(42.0 + k * 12.0, y)
            if bright > 0.1:
                _light(at, 8.0, Color("#fff0a0", 0.8 * bright))
            _ball(at, 2.5, GOLD.lerp(Color("#fffbe0"), bright))
    var at := Vector2(w - 25.0, 29)
    _light(at, 34.0, Color("#fff0a0", 0.60 + 0.25 * _pulse(4.0)))
    for k in range(12):
        var way := Vector2.from_angle(TAU * k / 12.0 + time * 0.20)
        draw_polygon(PackedVector2Array([at, at + way.rotated(-0.11) * 31.0, at + way.rotated(0.11) * 31.0]), PackedColorArray([Color("#fff6c0", 0.95), Color("#ffe27a", 0.0), Color("#ffe27a", 0.0)]))
    _big_crown(_at(at.x, at.y + sin(time * 1.2) * 0.9, 1.15, sin(time * 0.8) * 0.06))
    for k in range(4):
        var turn := time * 0.55 + TAU * k / 4.0
        _mark("star", at + Vector2(cos(turn) * 21.0, sin(turn) * 19.0), 3.4 + sin(turn) * 0.8, Color("#ffffff") if k % 2 else Color("#ffe98a"), turn)


# ---- premium ----
func _diamonds() -> void:
    var colors := [Color("#3fc8f5"), Color("#8f78f5"), Color("#f56fc4"), Color("#3fdcae")]
    for k in range(_loops()):
        # Small crystals hang along the top and sway.
        var top := Vector2((k + 0.5) * w / _loops(), 2)
        var place := _at(top.x, top.y, 1.0, PI + sin(time * 1.1 + k) * 0.10)
        _cord(PackedVector2Array([top, place * Vector2(0, -5)]), Color("#e6f7ff"), 1.0)
        _crystal(place * _at(0, -4), 13.0, colors[k % 4])
    for number in range(4):
        var place := _corner(number)
        _light(place * Vector2(14, 14), 40.0, Color(colors[number], 0.40 + 0.30 * _pulse(3.6, number * 0.25)))
        # They all grow out of the corner.
        for shard in [[0.14, 36.0, 1], [1.43, 36.0, 2], [0.45, 34.0, 3], [1.12, 34.0, 0], [0.785, 30.0, 1]]:
            var way: Vector2 = place.basis_xform(Vector2.from_angle(shard[0]))
            _crystal(Transform2D(way.angle() + PI / 2.0, place * Vector2(-2, -2)), shard[1], colors[(int(shard[2]) + number) % 4])
        for k in range(3):
            var glint := maxf(_pulse(3.4, k * 0.33 + number * 0.21) * 1.5 - 0.5, 0.0)
            Marks.draw_mark(self, "sparkle", place * Vector2([30, 17, 8][k], [8, 18, 31][k]), 8.5 * glint, Color(1, 1, 1, glint))


# It climbs up the right side, with its tail along the bottom.
func _dragon() -> void:
    _beads(14.0, 2.0, GOLD)
    _bracket(_corner(0), Color("#b48cff"))
    _bracket(_corner(3), Color("#b48cff"))
    var sway := sin(time * 1.3)
    var line := PackedVector2Array()
    for k in range(13):
        line.append(Vector2(w - 96.0, 91.0 + sway * 1.6).bezier_interpolate(Vector2(w - 78.0, 99.0), Vector2(w - 54.0, 88.0), Vector2(w - 30.0, 92.0), k / 13.0))
    for k in range(9):
        line.append(Vector2(w - 30.0, 92.0).bezier_interpolate(Vector2(w - 16.0, 94.0), Vector2(w - 8.0, 88.0), Vector2(w - 9.0, 74.0), k / 9.0))
    for k in range(13):
        line.append(Vector2(w - 9.0, 74.0).bezier_interpolate(Vector2(w - 11.0, 58.0), Vector2(w - 2.0, 42.0), Vector2(w - 17.0, 25.0), k / 12.0))
    var last := line.size() - 1
    # The far wing, spikes, body, near wing, then the head.
    var flap := sin(time * 2.0) * 0.16
    _wing(_at(w - 13.0, 53, 0.80, -0.35 - flap), Color("#4a2590"))
    for k in range(6, last - 2, 3):
        var way := line[k + 1] - line[k]
        var out := way.orthogonal().normalized()
        _hard(Transform2D(out.angle() + PI / 2.0, line[k] - out * 2.0), [[-3, 0], [0, -9], [3, 0]], GOLD, 0.8)
    for layer in [[14.6, "#25114d"], [12.0, "#9457f5"], [4.2, "#ffd27a"]]:
        for k in range(last):
            var thick: float = layer[0] * minf(0.22 + k * 0.055, 1.0)
            draw_line(line[k], line[k + 1], Color(str(layer[1])), thick, true)
            draw_circle(line[k + 1], thick * 0.5, Color(str(layer[1])), true, -1.0, true)
    _hard(_at(line[0].x + 2.0, line[0].y, 0.72, -1.75 + sway * 0.1), [[-2, 4], [-10, -3], [0, -17], [10, -3], [2, 4]], GOLD, 1.2)
    _wing(_at(w - 14.0, 56, 1.0, flap), Color("#7440d8"))
    for claw in [[w - 15.0, 70.0], [w - 16.0, 41.0]]:
        for toe in [-3.0, 0.0, 3.0]:
            _ball(Vector2(claw[0] - absf(toe) * -0.4, claw[1] + toe), 2.1, Color("#ffe9b0"))
    var head := _at(w - 25.0, 21.0 + sin(time * 1.1) * 0.8, 1.12, 0.05 * sin(time * 0.9))
    var breath := clampf(sin(time * 0.9) * 2.0 - 0.5, 0.0, 1.0)
    if breath > 0.05:
        _light(head * Vector2(-23, 4), 17.0, Color("#ff9a3a", 0.6 * breath))
        for puff in range(5):
            var drift := fposmod(time * 0.8 + puff / 5.0, 1.0)
            draw_circle(head * Vector2(-17.0 - drift * 13.0, 4.0 + sin(time * 4.0 + puff * 2.0) * drift), (1.4 + drift * 3.4) * breath, Color(Color("#ffe27a").lerp(Color("#ff5a3a"), drift), (1.0 - drift) * 0.95), true, -1.0, true)
    _soft(head, [[4, -4], [11, -11], [18, -13], [14, -6], [9, 0]], Color("#ffd27a"), 1.0)
    _soft(head, [[-17, 0], [-14, -4.5], [-6, -5], [-1, -8.5], [8, -8], [13, -1], [11, 6], [3, 8], [-7, 6.5], [-15, 5]], Color("#a66cff"), 1.3)
    _soft(head, [[-16, 2.5], [-8, 3], [1, 4.5], [1, 7.6], [-7, 6.3], [-14, 5]], Color("#ffd27a"), 0.8)
    draw_circle(head * Vector2(-14.0, -1.6), 1.3, Color("#25114d"), true, -1.0, true)
    _soft(head, [[-4.4, -2.4], [0, -6], [4.4, -3.2], [0.5, 0.2]], Color("#ffe45c"), 0.9)
    _hard(head, [[0.2, -5.2], [1.3, -2.8], [0.2, -0.4], [-0.9, -2.8]], Color("#25114d"), 0.0)


func _wing(place: Transform2D, color: Color) -> void:
    _hard(place, [[4, 4], [2, -10], [-7, -24], [-11, -16], [-19, -18], [-19, -9], [-26, -5], [-14, 1]], color, 1.2)
    for bone in [[-7, -24], [-19, -18], [-26, -5]]:
        draw_line(place * Vector2(1, 1), place * _point(bone), color.lightened(0.45), 1.2, true)


func _kitten() -> void:
    # Paw prints along the top, and a ball of yarn that swings.
    for k in range(int((w - 60.0) / 24.0)):
        _paw(_at(20.0 + k * 24.0, 8.5 if k % 2 else 6.5, 0.72, 0.35 if k % 2 else -0.15))
    var hang := Vector2(w - 21.0, 1)
    var swing := sin(time * 1.5) * 0.22
    var yarn := hang + Vector2(sin(swing), cos(swing)) * 33.0
    _cord(PackedVector2Array([hang, yarn]), Color("#ff6f9f"), 1.2)
    draw_circle(yarn, 11.2, Color("#8a2350"), true, -1.0, true)
    draw_circle(yarn, 10.0, Color("#ff6f9f"), true, -1.0, true)
    for k in range(3):
        for flip in [-1.0, 1.0]:
            draw_arc(yarn + Vector2.from_angle(swing * 2.0 + flip) * (3.0 + k * 3.0), 7.0, swing + flip * 1.0 + 2.2, swing + flip * 1.0 + 4.0, 10, Color("#ffc0d8"), 1.1, true)
    # It sits in the corner and watches the yarn.
    var body := _at(w - 21.0, 98)
    var fur := Color("#ffb05c")
    var wag := sin(time * 1.9) * 4.0
    var tail := PackedVector2Array()
    for k in range(13):
        tail.append((body * Vector2(-9, -4)).bezier_interpolate(body * Vector2(-24, 0), body * Vector2(-31 + wag, -10), body * Vector2(-25 + wag, -23), k / 12.0))
    for layer in [[7.4, "#7a3f14"], [5.2, "#ffb05c"]]:
        draw_polyline(tail, Color(str(layer[1])), layer[0], true)
        draw_circle(tail[12], layer[0] * 0.5, Color(str(layer[1])), true, -1.0, true)
    _soft(body, [[-13, 2], [-12, -11], [-6, -19], [6, -19], [12, -11], [13, 2]], fur, 1.3)
    _soft(body, [[-6, 1], [-6, -9], [0, -14], [6, -9], [6, 1]], Color("#fff3df"), 0.0)
    for side in [-1.0, 1.0]:
        _soft(body, [[side * 2, 1], [side * 2, -4], [side * 6, -6], [side * 9, -3], [side * 9, 1]] if side > 0.0 else [[-9, 1], [-9, -3], [-6, -6], [-2, -4], [-2, 1]], Color("#fff3df"), 1.0)
    var look_at := sin(time * 1.5 - 0.3)
    var head := body * _at(0, -26, 1.0, look_at * 0.06)
    for side in [-1.0, 1.0]:
        var flip := head * Transform2D(0.0, Vector2(side, 1), 0.0, Vector2.ZERO)
        _hard(flip, [[3, -8], [12, -18], [14, -3]], fur, 1.2)
        _hard(flip, [[6.4, -8.6], [11, -14], [12, -6]], Color("#ff9dbd"), 0.0)
    _soft(head, [[-14, 0], [-12, -8], [-4, -11.5], [4, -11.5], [12, -8], [14, 0], [10, 8], [0, 10.5], [-10, 8]], fur, 1.3)
    for stripe in [[0, -10.5, 0, -6], [-3.6, -10.2, -3, -7], [3.6, -10.2, 3, -7]]:
        draw_line(head * Vector2(stripe[0], stripe[1]), head * Vector2(stripe[2], stripe[3]), Color("#d9752a"), 1.7, true)
    _soft(head, [[-7, 3], [-3, 1.4], [0, 2.4], [3, 1.4], [7, 3], [4, 8], [-4, 8]], Color("#fff3df"), 0.0)
    # It blinks slowly now and then.
    var open := 1.0 - 0.9 * clampf(1.0 - absf(fposmod(time, 4.6) - 3.6) / 0.20, 0.0, 1.0)
    for side in [-1.0, 1.0]:
        var eye := head * Transform2D(0.0, Vector2(1, open), 0.0, Vector2(side * 6, -1.5))
        _soft(eye, [[-3.2, 0], [0, -3.8], [3.2, 0], [0, 3.8]], Color("#2c1a3f"), 0.0)
        if open > 0.6:
            draw_circle(eye * Vector2(0.8 + look_at * 0.7, -1.6), 1.2, Color.WHITE, true, -1.0, true)
        for hair in [-1.0, 1.6]:
            draw_line(head * Vector2(side * 8, 4.0 + hair * 0.4), head * Vector2(side * 16.5, 3.0 + hair * 1.6), Color("#7a3f14"), 0.8, true)
    _hard(head, [[-1.8, 2.2], [1.8, 2.2], [0, 4.2]], Color("#ff6f8f"), 0.6)
    for side in [-1.0, 1.0]:
        draw_arc(head * Vector2(side * 1.7, 4.6), 1.7, 0.1, PI - 0.1, 7, Color("#7a3f14"), 0.9, true)
    for number in [0, 3]:
        _mark("heart", _corner(number) * Vector2(12, 12), 8.5, Color("#ff8fb0"))
        _paw(Transform2D(0.4, Vector2(0.9, 0.9), 0.0, _corner(number) * Vector2(29, 10)))


func _paw(place: Transform2D) -> void:
    for layer in [[1.0, "#6b3a20"], [0.0, "#ffdcb0"]]:
        for toe in [[-5.4, -1.4, 2.0], [-2.0, -5.0, 2.2], [2.0, -5.0, 2.2], [5.4, -1.4, 2.0], [0, 1.8, 3.9]]:
            draw_circle(place * Vector2(toe[0], toe[1]), (toe[2] + layer[0]) * place.get_scale().x, Color(str(layer[1])), true, -1.0, true)


func _lights() -> void:
    var colors := [Color("#ff5f6d"), Color("#ffc13a"), Color("#5fe87a"), Color("#4fc8ff"), Color("#d18cff")]
    _cord(_loop_line(2.0, 11.0), Color("#3f6b4a"), 1.6)
    # Down the right side too.
    var side_line := PackedVector2Array()
    for k in range(31):
        side_line.append(Vector2(w - 2.0 - 9.0 * absf(sin(k * PI / 10.0)), 2.0 + k * 96.0 / 30.0))
    _cord(side_line, Color("#3f6b4a"), 1.6)
    var spots: Array = []
    for k in range(_loops() * 4 - 1):
        var along := k / 4.0 + 0.25
        spots.append([_loop_spot(along, 2.0, 11.0), (fposmod(along, 1.0) - 0.5) * 0.5])
    for k in range(2, 30, 3):
        if k % 10 != 0:
            spots.append([side_line[k], 0.75])
    for k in range(spots.size()):
        var at: Vector2 = spots[k][0]
        var turn: float = spots[k][1]
        var color: Color = colors[k % 5]
        # The colors take turns.
        var bright := _pulse(4.5, -(k % 5) / 5.0)
        var place := _at(at.x, at.y, 1.0, turn + sin(time * 1.2 + k) * 0.06)
        _light(place * Vector2(0, 7), 10.0 + 5.0 * bright, Color(color, 0.25 + 0.60 * bright))
        _soft(place, [[-2.4, 3], [2.4, 3], [4.3, 7], [2.6, 11.5], [0, 13.4], [-2.6, 11.5], [-4.3, 7]], color.darkened(0.22).lerp(color.lightened(0.45), bright), 1.0)
        _hard(place, [[-2.4, -0.6], [2.4, -0.6], [2.4, 3.4], [-2.4, 3.4]], Color("#4a7a58"), 0.8)
        draw_circle(place * Vector2(-1.4, 6.4), 1.0, Color(1, 1, 1, 0.5 + 0.5 * bright), true, -1.0, true)
    for number in [0, 3]:
        _mark("star", _corner(number) * Vector2(13, 13), 10.5, Color("#ffe05a").lerp(Color("#fff8c9"), _pulse(4.5)))


func _butterflies() -> void:
    for number in range(4):
        var place := _corner(number)
        for leaf in [[29, 5], [5, 29], [19, 17], [38, 6], [6, 38]]:
            _mark("leaf", place * _point(leaf), 8.0, Color("#4fb868"), place.basis_xform(_point(leaf) - Vector2(9, 9)).angle() + sin(time * 1.1 + leaf[0]) * 0.07)
        for bloom in [[11, 11, 10.5, "#c98cff"], [27, 9, 6.6, "#ffb0dc"], [9, 27, 6.6, "#8fd8ff"]]:
            _flower(place * Vector2(bloom[0], bloom[1]), bloom[2], Color(str(bloom[3])), sin(time * 0.9 + number) * 0.08)
    for k in range(int((w - 110.0) / 26.0) + 1):
        _flower(Vector2(56.0 + k * 26.0, 5.0), 4.2, Color(["#ffffff", "#ffb0dc", "#ffe08a"][k % 3]))
    for one in [[w - 27.0, 31.0, 1.25, "#ff8a3c", "#fff0c0", 0.0], [w * 0.42, 15.0, 0.80, "#4fb8ff", "#e6f8ff", 2.0], [w - 14.0, 59.0, 0.90, "#ff6fb5", "#ffe3f2", 3.4], [w * 0.60, 13.0, 0.66, "#ffd23a", "#fff8d0", 5.0], [104.0, 44.0, 0.74, "#a77bff", "#f0e3ff", 1.2]]:
        var at := Vector2(one[0] + sin(time * 0.8 + one[5]) * 4.0, one[1] + sin(time * 1.5 + one[5]) * 2.4)
        _flutter(at, one[2], sin(time * 0.8 + one[5] + 1.5) * 0.30, Color(str(one[3])), Color(str(one[4])), 0.64 + 0.34 * sin(time * 4.0 + one[5]))


func _blossom() -> void:
    var sway := sin(time * 0.8) * 0.8
    # A branch comes in from the right, and a small one from the left.
    var main_branch := PackedVector2Array()
    var small_branch := PackedVector2Array()
    for k in range(15):
        var t := k / 14.0
        main_branch.append(Vector2(w + 3.0, 47.0).bezier_interpolate(Vector2(w - 18.0, 16.0), Vector2(w - 70.0, 13.0), Vector2(w - 150.0, 5.0 + sway), t))
        small_branch.append(Vector2(-3.0, 70.0).bezier_interpolate(Vector2(8.0, 92.0), Vector2(30.0, 93.0), Vector2(72.0, 95.0 - sway * 0.5), t))
    var twig := PackedVector2Array([main_branch[4], main_branch[4] + Vector2(-12, 11), main_branch[4] + Vector2(-19, 17 + sway)])
    for layer in [[1.8, "#2c1420"], [0.0, "#8a5138"]]:
        for branch in [main_branch, small_branch]:
            for k in range(14):
                draw_line(branch[k], branch[k + 1], Color(str(layer[1])), 5.4 - k * 0.28 + layer[0], true)
        draw_polyline(twig, Color(str(layer[1])), 2.0 + layer[0], true)
    var pinks := [Color("#ffb5d3"), Color("#ffd9e8"), Color("#ff8fbc")]
    var blooms: Array = []
    for k in range(1, 15):
        blooms.append([main_branch[k] + Vector2(0, 5.0 if k % 2 else -2.0), 6.8 - k * 0.14])
        if k % 2 == 0:
            blooms.append([small_branch[k] + Vector2(0, -3.5), 5.6])
    blooms.append_array([[twig[1], 5.6], [twig[2], 6.2], [main_branch[2] + Vector2(-9, 4), 7.6], [main_branch[3] + Vector2(6, 11), 6.6], [small_branch[3] + Vector2(3, -6), 6.6]])
    for k in range(blooms.size()):
        _flower(blooms[k][0] + Vector2(0, sin(time * 1.1 + k) * 0.5), blooms[k][1], pinks[k % 3], sin(time * 0.9 + k * 1.7) * 0.12 + k)
    # Petals drift down. They fade in and out.
    for k in range(13):
        var fall := fposmod(time * (0.075 + 0.015 * (k % 3)) + k * 0.277, 1.0)
        var start := 96.0 + fposmod(k * 0.7548777, 1.0) * (w - 92.0)
        var at := Vector2(start - fall * 22.0 + sin(time * 1.3 + k * 2.0) * 5.0, 8.0 + fall * 88.0)
        var seen := clampf(sin(fall * PI) * 1.8, 0.0, 1.0)
        Marks.draw_mark(self, "petal", at, 4.3, Color(Color("#a8456f"), seen), time * 0.9 + k)
        Marks.draw_mark(self, "petal", at, 3.5, Color(pinks[k % 3], seen), time * 0.9 + k)
