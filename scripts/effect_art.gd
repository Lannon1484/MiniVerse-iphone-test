extends "res://scripts/drawn_look.gd"
# Phase 70: draws every victory effect, with no picture files. Names, prices and unlocks are in economy.gd. Every effect in
# Economy.SHOP_EFFECTS needs a line in KINDS, a drawing function, and a line in _draw().
#
# After a win, an effect plays once over the whole screen, then removes itself. In the Shop and previews, it plays again
# and again. It never takes taps.
#
# Sizes are in units. A unit is a hundredth of the square root of the area, so an effect looks the same on a phone screen
# and in a small box. "w" and "h" are the width and height in units. "t" is how many seconds the effect has played.
# Nothing ever flashes: bright things grow and fade smoothly.
const LENGTH := 3.4
# How long a sample waits before it plays again.
const REST := 0.8
const KINDS := ["classic", "starlight", "balloons", "leaves", "snow", "gems", "coins", "ocean", "poppers", "comets", "trophies",
    "rainbow", "supernova", "hearts", "fireworks", "dragon", "butterflies", "rockets", "unicorn", "cosmic"]
const PARTY := [Color("#ffd86e"), Color("#f987c5"), Color("#78e8ff"), Color("#a58bff"), Color("#8ff2b5"), Color("#ff8a5c")]

# A sample plays again and again. Otherwise it plays once and removes itself.
var again := false
var started := 0.0
var t := 0.0
var w := 75.0
var h := 133.0


# can_move is false when Reduce Motion is on. Then a sample shows one moment, and nothing is played after a win.
static func make(effect_id: String, sample: bool = false, can_move: bool = true) -> Control:
    var effect = new()
    effect.id = effect_id if KINDS.has(effect_id) else "classic"
    effect.again = sample
    effect.moving = can_move
    effect.mouse_filter = Control.MOUSE_FILTER_IGNORE
    effect.clip_contents = sample
    return effect


func _ready() -> void:
    super()
    started = Time.get_ticks_msec() / 1000.0


func _process(delta: float) -> void:
    if again:
        super(delta)
        return
    # After a win, it's drawn every frame, so it's as smooth as it can be.
    _refresh()
    if t >= LENGTH:
        queue_free()


func _refresh() -> void:
    t = _played()
    modulate.a = clampf((LENGTH - t) / 0.5, 0.0, 1.0)
    queue_redraw()


func _played() -> float:
    if chosen_time >= 0.0:
        return chosen_time
    if not moving:
        return 1.3
    var since := Time.get_ticks_msec() / 1000.0 - started
    return fposmod(since, LENGTH + REST) if again else since


func _draw() -> void:
    if size.x < 8.0 or size.y < 8.0:
        return
    t = _played()
    time = t
    var unit := sqrt(size.x * size.y) / 100.0
    w = size.x / unit
    h = size.y / unit
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * unit)
    match id:
        "classic": _classic()
        "starlight": _starlight()
        "balloons": _balloons()
        "leaves": _leaves()
        "snow": _snow()
        "gems": _gems()
        "coins": _coins()
        "ocean": _ocean()
        "poppers": _poppers()
        "comets": _comets()
        "trophies": _trophies()
        "rainbow": _rainbow()
        "supernova": _supernova()
        "hearts": _hearts()
        "fireworks": _fireworks()
        "dragon": _dragon()
        "butterflies": _butterflies()
        "rockets": _rockets()
        "unicorn": _unicorn()
        "cosmic": _cosmic()
    draw_set_transform(Vector2.ZERO)


# ---- drawing tools ----
# A number from 0 to 1 that looks random, but is always the same for the same piece.
func _r(k: int, salt: float = 0.0) -> float:
    return fposmod(sin(k * 12.9898 + salt * 78.233) * 43758.5453, 1.0)


func _light(at: Vector2, r: float, color: Color) -> void:
    ThemeScene.glow(self, at, r, color)


# A small card, seen from the side as it turns over.
func _piece(at: Vector2, turn: float, long: float, wide: float, color: Color) -> void:
    var a := Vector2.from_angle(turn) * long * 0.5
    var b := Vector2.from_angle(turn + PI / 2.0) * wide * 0.5
    draw_colored_polygon(PackedVector2Array([at - a - b, at + a - b, at + a + b, at - a + b]), color)


# Where something thrown is after "time" seconds. It falls with "pull".
func _thrown(from: Vector2, speed: Vector2, pull: float, after: float) -> Vector2:
    return from + speed * after + Vector2(0, 0.5 * pull * after * after)


func _star(at: Vector2, r: float, color: Color, turn: float = 0.0) -> void:
    _mark("star", at, r, color, turn)


func _coin(at: Vector2, r: float, spin: float) -> void:
    var wide := absf(cos(spin))
    var face := PackedVector2Array()
    for k in range(18):
        face.append(at + Vector2(cos(TAU * k / 18.0) * r * maxf(wide, 0.12), sin(TAU * k / 18.0) * r))
    _shape(face, Color("#f5b52e"), 0.7)
    var inner := PackedVector2Array()
    for k in range(18):
        inner.append(at + Vector2(cos(TAU * k / 18.0) * r * 0.68 * maxf(wide, 0.12), sin(TAU * k / 18.0) * r * 0.68))
    draw_colored_polygon(inner, Color("#ffe27a") if cos(spin) > 0.0 else Color("#f0c04a"))
    if wide > 0.35:
        Marks.draw_mark(self, "star", at, r * 0.42 * wide, Color("#d98a1a"))


# ---- free and for coins ----
func _classic() -> void:
    for k in range(70):
        var after := t - _r(k, 1) * 0.9
        if after < 0.0:
            continue
        var at := Vector2(_r(k) * w + sin(after * 3.0 + k) * 4.0, -6.0 + after * (30.0 + _r(k, 2) * 30.0))
        var spin := after * (4.0 + _r(k, 3) * 4.0) + k
        var color: Color = PARTY[k % PARTY.size()]
        _piece(at, k * 0.7 + after, 3.0 * absf(cos(spin)) + 0.4, 1.8, color if cos(spin) > 0.0 else color.darkened(0.25))


func _starlight() -> void:
    for k in range(46):
        var after := t - _r(k, 1) * 1.2
        if after < 0.0:
            continue
        var at := Vector2(_r(k) * w + sin(after * 1.6 + k) * 3.0, -6.0 + after * (22.0 + _r(k, 2) * 18.0))
        var r := 1.6 + _r(k, 3) * 2.0
        var shine := 0.5 + 0.5 * sin(after * 5.0 + k)
        _light(at, r * 3.0, Color("#ffe58a", 0.35 * shine))
        _star(at, r * (0.85 + 0.15 * shine), [Color("#ffe58a"), Color("#fff4c4"), Color("#f9b84d")][k % 3], after * (1.0 + _r(k, 4)))
    for k in range(10):
        var pop := fposmod(t * 0.8 + _r(k, 5), 1.0)
        Marks.draw_mark(self, "sparkle", Vector2(_r(k, 6) * w, _r(k, 7) * h), 3.4 * sin(pop * PI), Color(1, 1, 1, sin(pop * PI)))


func _balloons() -> void:
    for k in range(15):
        var after := t - _r(k, 1) * 0.8
        if after < 0.0:
            continue
        var at := Vector2(_r(k) * w + sin(after * 1.5 + k) * 3.0, h + 12.0 - after * (32.0 + _r(k, 2) * 18.0))
        var grow := 0.75 + _r(k, 3) * 0.5
        var color: Color = PARTY[k % PARTY.size()]
        var string := PackedVector2Array()
        for step in range(8):
            string.append(at + Vector2(sin(after * 3.0 + step * 0.9) * 0.8, 6.0 * grow + step * 1.6))
        draw_polyline(string, Color("#fff6e0"), 0.5, true)
        _soft(_at(at.x, at.y, grow, sin(after * 1.5 + k) * 0.12), [[0, -7], [4.6, -5], [5.6, 0], [3.8, 4.4], [0, 6.4], [-3.8, 4.4], [-5.6, 0], [-4.6, -5]], color, 0.6)
        draw_circle(at + Vector2(-2.0, -3.0) * grow, 1.1 * grow, Color(1, 1, 1, 0.7), true, -1.0, true)


func _leaves() -> void:
    var colors := [Color("#e8633a"), Color("#f5a53a"), Color("#c9413a"), Color("#ffc94a"), Color("#a8c94a")]
    for k in range(40):
        var after := t - _r(k, 1) * 1.0
        if after < 0.0:
            continue
        var at := Vector2(_r(k) * w + sin(after * 2.0 + k) * 8.0, -6.0 + after * (20.0 + _r(k, 2) * 14.0))
        _mark("leaf", at, 2.6 + _r(k, 3) * 1.6, colors[k % 5], sin(after * 2.4 + k) * 1.4 + k)


func _snow() -> void:
    for k in range(64):
        var after := t - _r(k, 1) * 1.0
        if after < 0.0:
            continue
        var at := Vector2(_r(k) * w + sin(after * 1.3 + k) * 4.0, -4.0 + after * (14.0 + _r(k, 2) * 12.0))
        if k % 3 == 0:
            _mark("snow", at, 2.2 + _r(k, 3) * 1.4, Color("#ffffff"), after * 0.6)
        else:
            draw_circle(at, 0.7 + _r(k, 3) * 0.9, Color("#c9ecff").darkened(0.5), true, -1.0, true)
            draw_circle(at, 0.5 + _r(k, 3) * 0.9, Color.WHITE, true, -1.0, true)


func _gems() -> void:
    var colors := [Color("#ff4f7d"), Color("#4fd8ff"), Color("#5fe08a"), Color("#b48cff"), Color("#ffd84a")]
    var floor_at := h - 5.0
    for k in range(42):
        var after := t - _r(k, 1) * 1.1
        if after < 0.0:
            continue
        # It falls, then bounces twice, lower each time.
        var y := -8.0 - _r(k, 2) * 20.0
        var speed := 0.0
        var left := after
        var landed := -1.0
        for bounce in range(3):
            var time_to_floor := (-speed + sqrt(speed * speed + 2.0 * 140.0 * (floor_at - y))) / 140.0
            if left < time_to_floor:
                y += speed * left + 70.0 * left * left
                break
            left -= time_to_floor
            landed = left
            y = floor_at
            speed = -(speed + 140.0 * time_to_floor) * 0.42
        var at := Vector2(_r(k) * w, minf(y, floor_at))
        _jewel(at, 3.0 + _r(k, 3) * 1.6, colors[k % 5], sin(after * 3.0 + k) * 0.4)
        if landed >= 0.0 and landed < 0.35:
            Marks.draw_mark(self, "sparkle", at + Vector2(1.5, -2.0), 3.0 * sin(landed / 0.35 * PI), Color(1, 1, 1, sin(landed / 0.35 * PI)))


func _coins() -> void:
    for k in range(42):
        var after := t - _r(k, 1) * 1.4
        if after < 0.0:
            continue
        var at := _thrown(Vector2(w * 0.5, h + 4.0), Vector2((_r(k, 2) - 0.5) * 95.0, -(sqrt(h) * 9.0 + _r(k, 3) * 45.0)), 120.0, after)
        _coin(at, 3.0 + _r(k, 4) * 0.9, after * (7.0 + _r(k, 5) * 4.0) + k)


func _ocean() -> void:
    for k in range(42):
        var after := t - _r(k, 1) * 1.2
        if after < 0.0:
            continue
        var top := h * (0.05 + _r(k, 2) * 0.45)
        var rise := 18.0 + _r(k, 3) * 14.0
        var y := h + 4.0 - after * rise
        var at := Vector2(_r(k) * w + sin(after * 2.6 + k) * 2.0, maxf(y, top))
        var r := 1.4 + _r(k, 4) * 2.0
        if y > top:
            draw_circle(at, r, Color("#67e8f9", 0.30), true, -1.0, true)
            draw_arc(at, r, 0.0, TAU, 16, Color("#0e7490"), 0.9, true)
            draw_arc(at, r - 0.3, 0.0, TAU, 16, Color("#a5f3fc"), 0.5, true)
            draw_circle(at + Vector2(-0.4, -0.45) * r, r * 0.25, Color(1, 1, 1, 0.85), true, -1.0, true)
        else:
            # It pops.
            var gone := (top - y) / rise / 0.25
            if gone < 1.0:
                for spray in range(6):
                    var way := Vector2.from_angle(TAU * spray / 6.0 + k)
                    draw_line(at + way * r * (1.0 + gone), at + way * r * (1.5 + gone * 1.4), Color("#a5f3fc", 1.0 - gone), 0.6, true)


func _poppers() -> void:
    for side in [-1.0, 1.0]:
        var corner := Vector2(w * 0.5 + side * w * 0.5, h)
        var aim := Vector2(-side * 0.55, -1.0).normalized()
        var place := Transform2D(aim.angle() + PI / 2.0, corner + Vector2(-side * 6.0, -6.0))
        _hard(place, [[-4, 1], [4, 1], [0, -13]], Color("#7a4ae0"), 0.9)
        for stripe in [[-2.9, -2.0], [-1.6, -6.0]]:
            draw_line(place * Vector2(stripe[0], stripe[1]), place * Vector2(-stripe[0], stripe[1]), Color("#ffd84a"), 1.0, true)
        var mouth: Vector2 = place * Vector2(0, -12)
        for k in range(46):
            var after := t - 0.08 - _r(k, side) * 0.25
            if after < 0.0:
                continue
            var way := aim.rotated((_r(k, side + 2.0) - 0.5) * 0.9)
            var at := _thrown(mouth, way * (60.0 + _r(k, side + 3.0) * 70.0), 60.0, after)
            var spin := after * 8.0 + k
            var color: Color = PARTY[k % PARTY.size()]
            _piece(at, k + after * 3.0, 2.6 * absf(cos(spin)) + 0.4, 1.5, color if cos(spin) > 0.0 else color.darkened(0.25))
        # Curly streamers.
        for k in range(7):
            var after := t - 0.08 - _r(k, side + 4.0) * 0.15
            if after < 0.05:
                continue
            var way := aim.rotated((_r(k, side + 5.0) - 0.5) * 0.7)
            var speed := way * (75.0 + _r(k, side + 6.0) * 50.0)
            var ribbon := PackedVector2Array()
            for step in range(14):
                var back := maxf(after - step * 0.035, 0.0)
                ribbon.append(_thrown(mouth, speed, 70.0, back) + Vector2.from_angle(back * 14.0 + k) * 1.6)
            draw_polyline(ribbon, PARTY[(k + 2) % PARTY.size()], 1.1, true)


func _comets() -> void:
    for k in range(18):
        var after := t - _r(k, 1) * 2.2
        if after < 0.03 or after > 1.6:
            continue
        var from := Vector2(_r(k) * w * 1.2 - w * 0.1, -8.0 - _r(k, 2) * h * 0.3)
        var way := Vector2(0.55 if k % 2 else -0.55, 1.0).normalized()
        var head := from + way * after * (60.0 + _r(k, 3) * 40.0)
        var tail := head - way * minf(34.0, after * 70.0)
        var seen := minf(after * 6.0, 1.0)
        draw_polygon(PackedVector2Array([head + way.orthogonal() * 2.2, head - way.orthogonal() * 2.2, tail]), PackedColorArray([Color("#fff4c4", 0.9 * seen), Color("#fff4c4", 0.9 * seen), Color("#9fdcff", 0.0)]))
        _light(head, 10.0, Color("#fff0a0", 0.6 * seen))
        _star(head, 3.8, Color("#ffe58a"), after * 4.0)


func _trophies() -> void:
    for k in range(20):
        var after := t - _r(k, 1) * 1.1
        if after < 0.0:
            continue
        var at := Vector2(_r(k) * w + sin(after * 1.8 + k) * 3.0, -8.0 + after * (24.0 + _r(k, 2) * 14.0))
        var place := _at(at.x, at.y, 0.17 + _r(k, 3) * 0.06, sin(after * 2.0 + k) * 0.35)
        if k % 3 == 0:
            for side in [-1.0, 1.0]:
                _hard(place, [[side * 9, -26], [side * 2, -26], [side * -4, -6], [side * 4, -4]], Color("#3f7fe0") if side < 0.0 else Color("#e5486b"), 0.6)
            _ball(place * Vector2(0, 4), 2.4, Color("#ffd84a"))
            _star(place * Vector2(0, 4), 1.3, Color("#fff6cf"))
        else:
            for side in [-1.0, 1.0]:
                draw_arc(place * Vector2(side * 13, -12), 6.0 * place.get_scale().x, 0.0, TAU, 14, Color("#d9962a"), 0.9, true)
            _hard(place, [[-11, 22], [-11, 17], [-3, 13], [-3, 4], [3, 4], [3, 13], [11, 17], [11, 22]], Color("#f0a52e"), 0.6)
            _soft(place, [[-15, -22], [0, -23.5], [15, -22], [13, -3], [4, 7], [-4, 7], [-13, -3]], Color("#ffd84a"), 0.7)
    for k in range(12):
        var pop := fposmod(t * 0.9 + _r(k, 5), 1.0)
        Marks.draw_mark(self, "sparkle", Vector2(_r(k, 6) * w, _r(k, 7) * h), 3.0 * sin(pop * PI), Color("#fff6c0", sin(pop * PI)))


func _rainbow() -> void:
    var middle := Vector2(w * 0.5, h * 0.72)
    var r := w * 0.52
    var grow := clampf(t / 1.1, 0.0, 1.0)
    var reach := PI * (1.0 - pow(1.0 - grow, 2.0))
    var bands := ["#ff6b6b", "#ffb04a", "#ffe84a", "#6fe08a", "#5fb8ff", "#b48cff"]
    for k in range(6):
        if reach > 0.02:
            draw_arc(middle, r - k * 2.6, PI, PI + reach, 48, Color(bands[k]), 2.8, true)
    var lead := middle + Vector2.from_angle(PI + reach) * (r - 6.5)
    _light(lead, 10.0, Color("#fff6c0", 0.6 * (1.0 - grow * 0.6)))
    Marks.draw_mark(self, "sparkle", lead, 4.0, Color.WHITE)
    for side in [-1.0, 1.0]:
        if side < 0.0 or grow >= 1.0:
            var foot := middle + Vector2(side * (r - 6.5), 2.0)
            for puff in [[-5, 0, 4.6], [0, -2, 5.6], [5, 0, 4.6], [0, 2, 4.0]]:
                draw_circle(foot + Vector2(puff[0], puff[1]), puff[2] + 0.6, Color("#9fb8e0"), true, -1.0, true)
            for puff in [[-5, 0, 4.6], [0, -2, 5.6], [5, 0, 4.6], [0, 2, 4.0]]:
                draw_circle(foot + Vector2(puff[0], puff[1]), puff[2], Color.WHITE, true, -1.0, true)
    # Stars fall from the rainbow once it's there.
    for k in range(30):
        var after := t - 0.9 - _r(k, 1) * 1.2
        if after < 0.0:
            continue
        var along := PI + PI * _r(k)
        var from := middle + Vector2.from_angle(along) * (r - 6.5)
        _star(from + Vector2(sin(after * 2.0 + k) * 2.0, after * 26.0), 1.6 + _r(k, 2), Color(bands[k % 6]).lightened(0.3), after * 2.0)


func _supernova() -> void:
    var middle := Vector2(w * 0.5, h * 0.42)
    var grow := clampf(t / 0.7, 0.0, 1.0)
    _light(middle, 10.0 + 30.0 * grow, Color("#c9a8ff", 0.55))
    _light(middle, 6.0 + 14.0 * grow, Color("#fff6d0", 0.75))
    for k in range(18):
        var way := Vector2.from_angle(TAU * k / 18.0 + t * 0.6)
        var long := (26.0 + 10.0 * sin(t * 3.0 + k)) * grow
        # A shape with almost no size can't be drawn.
        if long < 1.0:
            break
        draw_polygon(PackedVector2Array([middle, middle + way.rotated(-0.05) * long, middle + way.rotated(0.05) * long]), PackedColorArray([Color("#fff6d0", 0.85), Color("#a8e0ff", 0.0), Color("#a8e0ff", 0.0)]))
    for ring in [0.15, 0.75, 1.35]:
        var after: float = t - ring
        if after > 0.0 and after < 1.2:
            draw_arc(middle, after * 55.0, 0.0, TAU, 64, Color("#a8e0ff", 0.7 * (1.0 - after / 1.2)), 2.2 * (1.0 - after / 1.2) + 0.4, true)
    var colors := [Color("#ffe58a"), Color("#a8e0ff"), Color("#d6b4ff"), Color("#ffffff"), Color("#ff9fd0")]
    for k in range(64):
        var after := t - 0.1 - _r(k, 1) * 0.3
        if after < 0.0:
            continue
        var way := Vector2.from_angle(TAU * _r(k) )
        var far := (40.0 + _r(k, 2) * 50.0) * (1.0 - exp(-after * 1.6))
        var at := middle + way * far
        var shine := 0.6 + 0.4 * sin(after * 6.0 + k)
        if k % 3 == 0:
            _star(at, (1.6 + _r(k, 3) * 1.4) * shine, colors[k % 5], after * 2.0)
        else:
            draw_circle(at, 0.7 + _r(k, 3) * 0.6, Color(colors[k % 5], shine), true, -1.0, true)
    _star(middle, 6.0 * grow, Color("#fff6d0"), t * 0.5)


# ---- premium ----
func _hearts() -> void:
    var middle := Vector2(w * 0.5, h * 0.48)
    var pinks := [Color("#fb7185"), Color("#fda4af"), Color("#ff4f86"), Color("#ffc0d8")]
    for k in range(34):
        var after := t - _r(k, 1) * 0.6
        if after < 0.0:
            continue
        var way := Vector2.from_angle(TAU * _r(k))
        var at := middle + way * (36.0 * (1.0 - exp(-after * 2.2)) * (0.5 + _r(k, 2))) + Vector2(sin(after * 2.0 + k) * 2.0, -after * 14.0)
        var beat := 1.0 + 0.12 * sin(after * 8.0 + k)
        var r := (2.2 + _r(k, 3) * 2.4) * beat
        if k % 4 == 0:
            _light(at, r * 2.6, Color(pinks[k % 4], 0.4))
        _mark("heart", at, r, pinks[k % 4], sin(after * 2.0 + k) * 0.25)
        draw_circle(at + Vector2(-0.35, -0.4) * r, r * 0.18, Color(1, 1, 1, 0.75), true, -1.0, true)
    var heart := 1.0 + 0.08 * sin(t * 6.0)
    var seen := clampf(t / 0.3, 0.0, 1.0)
    _light(middle, 26.0, Color("#ff8fb0", 0.45 * seen))
    _mark("heart", middle, 9.0 * heart * seen, Color("#ff4f86"))


func _fireworks() -> void:
    var colors := [Color("#ff5f8f"), Color("#ffd84a"), Color("#5fe0ff"), Color("#9cf07a"), Color("#c98cff")]
    for k in range(7):
        var start := k * 0.30 + _r(k, 1) * 0.12
        var launch := Vector2(w * (0.18 + 0.64 * _r(k, 2)), h + 4.0)
        var burst := Vector2(launch.x + (_r(k, 3) - 0.5) * 10.0, h * (0.16 + _r(k, 4) * 0.30))
        var climb := 0.55
        var after := t - start
        if after < 0.0:
            continue
        var color: Color = colors[k % 5]
        if after < climb:
            var p := after / climb
            var at := launch.lerp(burst, 1.0 - pow(1.0 - p, 2.0))
            draw_line(at, at + Vector2(0, 9), Color("#ffe9b0", 0.7), 1.2, true)
            _light(at, 4.5, Color("#fff0c0", 0.8))
            continue
        var open := after - climb
        if open > 1.6:
            continue
        var fade := 1.0 - open / 1.6
        _light(burst, 26.0 * (1.0 - exp(-open * 4.0)), Color(color, 0.32 * fade))
        for spark in range(40):
            var way := Vector2.from_angle(TAU * spark / 40.0 + k)
            # Some are faster, so each burst is full, not a ring.
            var speed := 30.0 + 42.0 * _r(spark, k)
            var far := speed * (1.0 - exp(-open * 2.4)) / 2.4
            var at := burst + way * far + Vector2(0, 9.0 * open * open)
            var back := burst + way * far * 0.80 + Vector2(0, 9.0 * open * open * 0.9)
            draw_line(back, at, Color(color.lightened(0.25), fade), 1.5, true)
            draw_circle(at, 0.9, Color(color.lightened(0.6), fade), true, -1.0, true)


# It flies across, breathing fire. Coins fall behind it.
func _dragon() -> void:
    var p := clampf(t / 3.0, 0.0, 1.0)
    var at := Vector2(-34.0 + p * (w + 68.0), h * 0.30 + sin(t * 2.0) * 4.0)
    var place := _at(at.x, at.y, 0.46, sin(t * 2.0 + 1.0) * 0.06)
    for k in range(22):
        var after := t - k * 0.11
        if after < 0.2:
            continue
        var from_p := clampf((k * 0.11) / 3.0, 0.0, 1.0)
        var drop := Vector2(-34.0 + from_p * (w + 68.0) - 14.0, h * 0.30 + sin(k * 0.22) * 4.0 + 6.0)
        var fall := after - k * 0.0
        var spot := drop + Vector2(sin(fall * 2.0 + k) * 2.0, (after - 0.2) * (after - 0.2) * 40.0)
        if spot.y < h + 6.0:
            _coin(spot, 1.8, after * 7.0 + k)
    var flap := sin(t * 7.0)
    # The far wing, tail, body, near wing, then the head.
    _hard(place * _at(-4, -6, 1.0, -0.2 - flap * 0.25), [[-4, 2], [-2, -12], [6, -26], [10, -16], [18, -20], [18, -9], [24, -4], [8, 2]], Color("#4a2590"), 1.0)
    var tail := PackedVector2Array()
    for k in range(13):
        tail.append(place * Vector2(-14.0 - k * 2.6, 3.0 + sin(t * 4.0 - k * 0.5) * k * 0.35))
    for layer in [[5.6, "#25114d"], [4.2, "#8b4df0"]]:
        for k in range(12):
            draw_line(tail[k], tail[k + 1], Color(str(layer[1])), float(layer[0]) * (1.0 - k * 0.06), true)
    _hard(Transform2D((tail[12] - tail[11]).angle(), tail[12]), [[-1, -3], [5, 0], [-1, 3]], Color("#ffc04a"), 0.7)
    _soft(place, [[-16, -3], [-6, -7], [8, -6], [16, -2], [12, 5], [-4, 7], [-15, 4]], Color("#8b4df0"), 1.1)
    _soft(place, [[-12, 3], [0, 4], [12, 3], [6, 6.5], [-6, 6.5]], Color("#ffd27a"), 0.6)
    _hard(place * _at(0, -5, 1.0, -flap * 0.35), [[-4, 2], [-2, -12], [6, -26], [10, -16], [18, -20], [18, -9], [24, -4], [8, 2]], Color("#7440d8"), 1.0)
    var head := place * _at(20, -4, 1.0, 0.0)
    _soft(head, [[-3, -3], [4, -6], [10, -4], [13, 0], [9, 3], [0, 4], [-4, 2]], Color("#a66cff"), 1.0)
    _soft(head, [[0, -5], [-4, -10], [-1, -6]], Color("#ffd27a"), 0.6)
    draw_circle(head * Vector2(6, -2), 0.9, Color("#25114d"), true, -1.0, true)
    var breath := clampf(sin(t * 2.4) * 2.0 - 0.4, 0.0, 1.0)
    if breath > 0.05:
        var mouth: Vector2 = head * Vector2(13, 1)
        _light(mouth + Vector2(8, 0), 12.0, Color("#ff9a3a", 0.5 * breath))
        for puff in range(7):
            var drift := fposmod(t * 1.6 + puff / 7.0, 1.0)
            draw_circle(mouth + Vector2(drift * 18.0, sin(t * 6.0 + puff * 2.0) * drift * 2.0), (0.8 + drift * 2.8) * breath, Color(Color("#ffe27a").lerp(Color("#ff5a3a"), drift), (1.0 - drift) * 0.95), true, -1.0, true)


func _butterflies() -> void:
    var colors := [[Color("#ff8a3c"), Color("#fff0c0")], [Color("#4fb8ff"), Color("#e6f8ff")], [Color("#ff6fb5"), Color("#ffe3f2")], [Color("#ffd23a"), Color("#fff8d0")], [Color("#a77bff"), Color("#f0e3ff")]]
    for k in range(16):
        var after := t - _r(k, 1) * 0.9
        if after < 0.0:
            continue
        var from := Vector2(_r(k) * w, h + 6.0)
        var at := from + Vector2(sin(after * 1.4 + k) * 10.0 + (_r(k, 2) - 0.5) * after * 16.0, -after * (26.0 + _r(k, 3) * 14.0))
        var pair: Array = colors[k % 5]
        _flutter(at, 0.52 + _r(k, 4) * 0.22, sin(after * 1.4 + k) * 0.35, pair[0], pair[1], 0.62 + 0.36 * sin(after * 14.0 + k))
    for k in range(10):
        var pop := fposmod(t * 0.7 + _r(k, 5), 1.0)
        Marks.draw_mark(self, "sparkle", Vector2(_r(k, 6) * w, _r(k, 7) * h), 2.4 * sin(pop * PI), Color("#fff8d0", sin(pop * PI)))


func _rockets() -> void:
    for k in range(24):
        var shine := 0.5 + 0.5 * sin(t * 3.0 + k)
        draw_circle(Vector2(_r(k, 9) * w, _r(k, 8) * h * 0.7), 0.4 + 0.5 * shine, Color(1, 1, 1, 0.3 + 0.5 * shine), true, -1.0, true)
    var colors := [Color("#e5484d"), Color("#4f8fe8"), Color("#3fb86a")]
    for k in range(3):
        var after := t - k * 0.45
        if after < 0.0:
            continue
        var base := Vector2(w * (0.25 + 0.25 * k), h + 10.0)
        var climb := 18.0 * after + 0.5 * 70.0 * after * after
        var at := base - Vector2(sin(after * 1.6 + k) * 3.0, climb)
        # Smoke stays where the rocket was.
        for puff in range(12):
            var back := after - puff * 0.09
            if back < 0.0:
                break
            var spot := base - Vector2(sin(back * 1.6 + k) * 3.0, 18.0 * back + 35.0 * back * back) + Vector2(0, 9)
            var age := puff * 0.09
            draw_circle(spot + Vector2(sin(puff * 2.0 + k) * age * 6.0, 0), 1.4 + age * 6.0, Color(0.92, 0.9, 1.0, maxf(0.5 - age * 0.45, 0.0)), true, -1.0, true)
        var place := _at(at.x, at.y, 0.55, -PI / 2.0 + sin(after * 1.6 + k) * 0.08)
        var flare := 1.0 + 0.15 * sin(t * 18.0 + k)
        for layer in [[14.0, 4.0, "#ff5a3a"], [9.0, 2.8, "#ffa53a"], [5.0, 1.6, "#fff3a0"]]:
            var long: float = layer[0] * flare
            _soft(place, [[-12, -layer[1]], [-12 - long * 0.5, -layer[1] * 0.7], [-12 - long, 0], [-12 - long * 0.5, layer[1] * 0.7], [-12, layer[1]]], Color(str(layer[2])), 0.0)
        for side in [-1.0, 1.0]:
            _soft(place * Transform2D(0.0, Vector2(1, side), 0.0, Vector2.ZERO), [[0, 4], [-6, 5], [-13, 4], [-16, 11], [-9, 11], [-3, 8]], colors[k], 1.0)
        _soft(place, [[19, 0], [12, -5], [2, -7], [-8, -6], [-12, -4], [-12, 4], [-8, 6], [2, 7], [12, 5]], Color("#f5f3ff"), 1.1)
        _soft(place, [[19, 0], [15, -3], [11, -5], [12, 0], [11, 5], [15, 3]], colors[k], 0.8)
        _ball(place * Vector2(4, 0), 3.0, Color("#5fc8ff"))


func _unicorn() -> void:
    var p := clampf(t / 3.0, 0.0, 1.0)
    var ground := h * 0.34
    var x := -30.0 + p * (w + 60.0)
    var hop := absf(sin(t * 9.0)) * 3.0
    var bands := ["#ff6b6b", "#ffb04a", "#ffe84a", "#6fe08a", "#5fb8ff", "#b48cff"]
    # A rainbow trail behind it.
    for k in range(6):
        var line := PackedVector2Array()
        for step in range(30):
            var back := t - step * 0.04
            if back < 0.0:
                break
            var bp := clampf(back / 3.0, 0.0, 1.0)
            line.append(Vector2(-30.0 + bp * (w + 60.0) - 12.0, ground - 10.0 - absf(sin(back * 9.0)) * 3.0 + k * 1.5 + sin(back * 4.0) * 1.0))
        if line.size() > 1:
            draw_polyline(line, Color(bands[k], 0.9), 1.6, true)
    for k in range(18):
        var after := t - k * 0.16
        if after < 0.0:
            continue
        var bp := clampf((k * 0.16) / 3.0, 0.0, 1.0)
        var spot := Vector2(-30.0 + bp * (w + 60.0) - 12.0, ground - 6.0 + after * 12.0)
        var seen := clampf(1.0 - after / 1.4, 0.0, 1.0)
        _star(spot, 1.6 * seen + 0.01, Color(bands[k % 6]).lightened(0.35), after * 3.0)
    var body := _at(x, ground - hop, 0.8)
    var stride := sin(t * 9.0)
    # Legs, body, then head.
    for leg in [[-7, 1.0], [-4, -1.0], [6, -1.0], [9, 1.0]]:
        var swing: float = stride * 0.5 * leg[1]
        var hip: Vector2 = body * Vector2(leg[0], 3)
        var hoof := hip + Vector2.from_angle(PI / 2.0 + swing) * 8.0
        draw_line(hip, hoof, Color("#c9b8e8"), 2.6, true)
        draw_line(hip, hoof, Color("#ffffff"), 1.8, true)
        draw_circle(hoof, 1.2, Color("#ffd27a"), true, -1.0, true)
    for k in range(6):
        draw_line(body * Vector2(-11, -1 + k * 0.8), body * Vector2(-18 - k * 0.6, 2 + k * 1.6 + stride * 1.5), Color(bands[k]), 1.4, true)
    _soft(body, [[-12, -2], [-6, -6], [6, -6], [12, -3], [12, 4], [4, 6], [-6, 6], [-12, 3]], Color("#ffffff"), 1.0)
    var head := body * _at(13, -7, 1.0, -0.3 + stride * 0.05)
    _soft(head, [[-4, 4], [-3, -3], [2, -6], [8, -4], [10, 0], [6, 2], [1, 6]], Color("#ffffff"), 1.0)
    _hard(head, [[1.5, -5.6], [5, -15], [4, -5.2]], Color("#ffd84a"), 0.7)
    _hard(head, [[-0.5, -5], [0.5, -9], [2, -5.6]], Color("#ffd3e8"), 0.6)
    draw_circle(head * Vector2(4.5, -2), 0.9, Color("#3a2c5a"), true, -1.0, true)
    for k in range(6):
        draw_line(head * Vector2(-2.6 + k * 0.4, -5 + k * 1.6), head * Vector2(-8 - k * 0.5, -2 + k * 1.8 + stride), Color(bands[k]), 1.3, true)


func _cosmic() -> void:
    var middle := Vector2(w * 0.5, h * 0.44)
    var grow := 1.0 - pow(1.0 - clampf(t / 0.9, 0.0, 1.0), 2.0)
    _light(middle, 44.0 * grow, Color("#6a3fd0", 0.45))
    _light(middle, 18.0 * grow, Color("#c9e0ff", 0.65))
    var colors := [Color("#a8e0ff"), Color("#d6b4ff"), Color("#ffb0e6"), Color("#ffe58a")]
    for arm in range(3):
        for k in range(32):
            var d := k / 31.0
            var turn := TAU * arm / 3.0 + d * 3.2 + t * 1.3
            var at := middle + Vector2.from_angle(turn) * d * 38.0 * grow + Vector2(_r(k, arm) - 0.5, _r(k, arm + 3.0) - 0.5) * 3.0
            var shine := 0.6 + 0.4 * sin(t * 5.0 + k + arm)
            if k % 5 == 0:
                _star(at, (1.2 + d * 1.2) * shine, colors[(k + arm) % 4], turn)
            else:
                draw_circle(at, 0.5 + d * 0.6, Color(colors[(k + arm) % 4], 0.85 * shine), true, -1.0, true)
    # Planets circle the middle.
    for k in range(3):
        var turn := t * (0.9 - k * 0.2) + TAU * k / 3.0
        var at := middle + Vector2(cos(turn) * (20.0 + k * 9.0), sin(turn) * (8.0 + k * 3.5)) * grow
        _ball(at, 2.6 + k * 0.6, [Color("#ff9f5c"), Color("#5fe0c8"), Color("#b48cff")][k])
        if k == 2:
            var ring := PackedVector2Array()
            for step in range(15):
                ring.append(at + Vector2(cos(PI * step / 14.0) * 6.6, sin(PI * step / 14.0) * 1.8).rotated(-0.3))
            draw_polyline(ring, Color("#ffe3b0"), 0.8, true)
    # Stars stream out of the portal.
    for k in range(30):
        var after := t - 0.3 - _r(k, 1) * 1.6
        if after < 0.0:
            continue
        var way := Vector2.from_angle(TAU * _r(k) + after * 0.8)
        var at := middle + way * after * (24.0 + _r(k, 2) * 20.0)
        _star(at, 1.0 + after * 0.8, colors[k % 4], after * 3.0)
    _mark("sparkle", middle, 5.0 * grow + 0.01, Color("#ffffff"), t * 0.6)
