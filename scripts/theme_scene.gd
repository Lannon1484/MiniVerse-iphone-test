extends Control
# Phase 64: draws a theme's scene at any size, behind the menus, at the top of Home and in the Shop. It uses no picture
# files, except in the original theme. It never takes taps.
#
# The still part is drawn once. Anything that moves is drawn by a child, at about 30 frames a second. Movement depends
# only on the clock, so it carries on smoothly when a new page opens.
const Looks = preload("res://scripts/theme_looks.gd")
const Marks = preload("res://scripts/theme_marks.gd")
const CLASSIC_WIDE = preload("res://assets/lobby/home_hero.png")
const CLASSIC_TALL = preload("res://assets/lobby/fantasy_menu_backdrop.png")
const FRAME_TIME := 1.0 / 30.0
# Where everything is when nothing moves.
const STILL_TIME := 9.0


# The part that moves.
class Motion extends Control:
    var scene: Control
    var moving := false
    var since_drawn := 0.0

    func _ready() -> void:
        mouse_filter = Control.MOUSE_FILTER_IGNORE
        set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        set_process(moving)

    func _process(delta: float) -> void:
        since_drawn += delta
        # Only what can be seen is redrawn.
        if since_drawn >= FRAME_TIME and is_visible_in_tree() and get_global_rect().intersects(get_viewport_rect()):
            since_drawn = 0.0
            queue_redraw()

    func _draw() -> void:
        scene.draw_motion(self, Time.get_ticks_msec() / 1000.0 if moving else STILL_TIME)


var id := "classic"
var look: Dictionary
var moving := false
var motion: Motion
var rng := RandomNumberGenerator.new()
# The size of one drawing unit, so shapes fit both tall and wide scenes.
var u := 1.0
var w := 0.0
var h := 0.0


# can_move is false in games and when Reduce Motion is on. Only "living" themes ever move.
static func make(theme_id: String, can_move: bool = false) -> Control:
    var scene = new()
    scene.id = theme_id if Looks.LOOKS.has(theme_id) else "classic"
    scene.look = Looks.find(scene.id)
    scene.moving = can_move and bool(scene.look["living"])
    scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
    scene.clip_contents = true
    return scene


func _ready() -> void:
    _measure()
    resized.connect(func():
        _measure()
        queue_redraw()
        if motion != null:
            motion.queue_redraw()
    )
    if id != "classic":
        motion = Motion.new()
        motion.scene = self
        motion.moving = moving
        add_child(motion)
        # Behind anything placed on the scene, such as the logo.
        move_child(motion, 0)


func _measure() -> void:
    w = size.x
    h = size.y
    u = minf(w / 400.0, h / 220.0)


func _draw() -> void:
    if w < 2.0 or h < 2.0:
        return
    rng.seed = hash(id)
    match id:
        "classic": _classic()
        "sunset": _sunset()
        "ocean": _ocean()
        "emerald": _emerald()
        "autumn": _autumn()
        "frost": _frost()
        "candy": _candy()
        "challenger": _challenger()
        "meadow": _meadow()
        "champion": _champion()
        "cavern": _cavern()
        "master": _master()
        "legend": _legend()
        "rose": _rose()
        "dragonfire": _dragonfire()
        "cosmic": _cosmic()
        "neon_city": _neon_city()
        "firefly": _firefly()
        "coral": _coral()
        "sakura": _sakura()


# ---- drawing tools ----
func _c(key: String) -> Color:
    return Color(str(look[key]))


func _sky() -> void:
    var sky: Array = look["sky"]
    var middle := h * 0.5
    var top := Color(str(sky[0]))
    var mid := Color(str(sky[1]))
    var low := Color(str(sky[2]))
    draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(w, 0), Vector2(w, middle), Vector2(0, middle)]), PackedColorArray([top, top, mid, mid]))
    draw_polygon(PackedVector2Array([Vector2(0, middle), Vector2(w, middle), Vector2(w, h), Vector2(0, h)]), PackedColorArray([mid, mid, low, low]))


# A soft light that fades out at the edge.
static func glow(canvas: CanvasItem, at: Vector2, radius: float, color: Color) -> void:
    var edge := Color(color, 0.0)
    for i in range(20):
        var a := at + Vector2.from_angle(TAU * i / 20.0) * radius
        var b := at + Vector2.from_angle(TAU * (i + 1) / 20.0) * radius
        canvas.draw_primitive(PackedVector2Array([at, a, b]), PackedColorArray([color, edge, edge]), PackedVector2Array())


func _stars(count: int, down_to: float = 0.6, color := Color.WHITE) -> void:
    for i in range(count):
        var at := Vector2(rng.randf() * w, rng.randf() * h * down_to)
        draw_circle(at, rng.randf_range(0.5, 1.4) * u, Color(color, rng.randf_range(0.35, 0.95)))


# A layer of land: rounded hills, or sharp mountains. "up" is how far it stands above the bottom.
func _land(up: float, rise: float, color: Color, waves: float, shift: float, sharp: bool = false) -> void:
    var points := PackedVector2Array()
    var colors := PackedColorArray()
    var steps := 48
    for i in range(steps + 1):
        var along := float(i) / steps
        var lift := 0.0
        if sharp:
            lift = 1.0 - absf(fposmod(along * waves + shift, 1.0) * 2.0 - 1.0)
            lift = lift * 0.75 + 0.25 * (1.0 - absf(fposmod(along * waves * 2.3 + shift * 3.0, 1.0) * 2.0 - 1.0))
        else:
            lift = 0.5 + 0.32 * sin(along * waves * TAU + shift) + 0.18 * sin(along * waves * 2.2 * TAU + shift * 2.0)
        points.append(Vector2(along * w, h - (up + rise * lift) * u))
        colors.append(color.lightened(0.10))
    points.append(Vector2(w, h + 1.0))
    points.append(Vector2(0, h + 1.0))
    colors.append(color.darkened(0.35))
    colors.append(color.darkened(0.35))
    draw_polygon(points, colors)


func _shape(points: Array, color: Color) -> void:
    draw_colored_polygon(PackedVector2Array(points), color)


# The color is mixed with the sky first, so the overlapping circles don't show.
func _cloud(at: Vector2, width: float, color: Color) -> void:
    var sky: Array = look["sky"]
    var down := clampf(at.y / h, 0.0, 1.0) * 2.0
    var behind := Color(str(sky[0])).lerp(Color(str(sky[1])), down) if down < 1.0 else Color(str(sky[1])).lerp(Color(str(sky[2])), down - 1.0)
    color = behind.lerp(Color(color, 1.0), color.a)
    for part in [[-0.36, 0.02, 0.17], [-0.14, -0.08, 0.24], [0.12, -0.05, 0.21], [0.35, 0.03, 0.15]]:
        draw_circle(at + Vector2(part[0], part[1]) * width, part[2] * width, color)


func _pine(x: float, base: float, height: float, color: Color) -> void:
    draw_rect(Rect2(x - height * 0.04, base - height * 0.2, height * 0.08, height * 0.2), color.darkened(0.4))
    for i in range(3):
        var bottom := base - height * (0.14 + i * 0.25)
        var half := height * (0.30 - i * 0.07)
        _shape([Vector2(x - half, bottom), Vector2(x + half, bottom), Vector2(x, bottom - height * 0.40)], color.lightened(i * 0.07))


func _round_tree(x: float, base: float, height: float, trunk: Color, leaves: Color) -> void:
    _shape([Vector2(x - height * 0.05, base), Vector2(x + height * 0.05, base), Vector2(x + height * 0.025, base - height * 0.6), Vector2(x - height * 0.025, base - height * 0.6)], trunk)
    for part in [[-0.18, 0.58, 0.18], [0.18, 0.56, 0.18], [0.0, 0.74, 0.24], [-0.02, 0.56, 0.2]]:
        draw_circle(Vector2(x + part[0] * height, base - part[1] * height), part[2] * height, leaves.lightened(0.12 if part[1] > 0.7 else 0.0))


func _crystal(x: float, base: float, height: float, color: Color, lean: float = 0.0) -> void:
    var half := height * 0.16
    var tip := Vector2(x + lean * height, base - height)
    var left := Vector2(x - half + lean * height * 0.7, base - height * 0.72)
    var right := Vector2(x + half + lean * height * 0.7, base - height * 0.72)
    var middle := Vector2(x + lean * height * 0.65, base - height * 0.62)
    _shape([Vector2(x - half, base), left, tip, middle, Vector2(x, base)], color.lightened(0.28))
    _shape([Vector2(x, base), middle, tip, right, Vector2(x + half, base)], color.darkened(0.18))


func _castle(x: float, base: float, size_up: float, wall: Color, roof: Color, lit: Color) -> void:
    for tower in [[-0.42, 0.62, 0.17], [0.42, 0.62, 0.17], [-0.2, 0.82, 0.18], [0.2, 0.78, 0.18], [0.0, 1.05, 0.22]]:
        var cx: float = x + tower[0] * size_up
        var top: float = base - tower[1] * size_up
        var half: float = tower[2] * size_up * 0.5
        draw_rect(Rect2(cx - half, top, half * 2.0, base - top), wall.darkened(0.12 if tower[0] != 0.0 else 0.0))
        _shape([Vector2(cx - half * 1.35, top), Vector2(cx + half * 1.35, top), Vector2(cx, top - half * 2.6)], roof)
        draw_rect(Rect2(cx - half * 0.25, top + half * 0.6, half * 0.5, half * 0.8), lit)
    draw_rect(Rect2(x - size_up * 0.5, base - size_up * 0.38, size_up, size_up * 0.38), wall)
    draw_circle(Vector2(x, base - size_up * 0.14), size_up * 0.09, lit)
    draw_rect(Rect2(x - size_up * 0.09, base - size_up * 0.14, size_up * 0.18, size_up * 0.14), lit)


func _mushroom(x: float, base: float, height: float, cap: Color) -> void:
    glow(self, Vector2(x, base - height * 0.7), height * 1.3, Color(cap, 0.35))
    draw_rect(Rect2(x - height * 0.11, base - height * 0.65, height * 0.22, height * 0.65), Color("#e9f0d2"))
    var points: Array = []
    for i in range(13):
        points.append(Vector2(x, base - height * 0.55) + Vector2(-cos(PI * i / 12.0) * 0.5, -sin(PI * i / 12.0) * 0.48) * height)
    _shape(points, cap)
    for spot in [[-0.22, 0.72], [0.05, 0.86], [0.26, 0.68]]:
        draw_circle(Vector2(x + spot[0] * height, base - spot[1] * height), height * 0.06, cap.lightened(0.6))


# ---- the scenes ----
func _classic() -> void:
    var picture: Texture2D = CLASSIC_TALL if h > w else CLASSIC_WIDE
    var source := picture.get_size()
    var zoom := maxf(w / source.x, h / source.y)
    var part := Vector2(w, h) / zoom
    draw_texture_rect_region(picture, Rect2(Vector2.ZERO, size), Rect2((source - part) * 0.5, part))


func _sunset() -> void:
    _sky()
    var sun := Vector2(w * 0.5, h - 108.0 * u)
    glow(self, sun, 150.0 * u, Color(_c("light"), 0.7))
    draw_circle(sun, 43.0 * u, _c("light"))
    for cloud in [[0.16, 0.20, 76.0], [0.82, 0.28, 92.0], [0.62, 0.10, 56.0]]:
        _cloud(Vector2(cloud[0] * w, cloud[1] * h), cloud[2] * u, Color("#ffcaa0", 0.42))
    for i in range(5):
        var bird := Vector2(w * (0.18 + i * 0.07), h * 0.36 - (i % 3) * 9.0 * u)
        draw_polyline(PackedVector2Array([bird + Vector2(-7, -4) * u, bird, bird + Vector2(7, -4) * u]), _c("near"), 1.8 * u)
    _land(68.0, 40.0, _c("far"), 1.4, 0.6)
    _land(38.0, 36.0, _c("mid"), 1.8, 2.5)
    _land(8.0, 34.0, _c("near"), 1.2, 4.4)
    for palm in [[0.09, 92.0, 0.18], [0.91, 110.0, -0.2]]:
        var foot := Vector2(palm[0] * w, h)
        var top: Vector2 = foot + Vector2(palm[2] * palm[1], -palm[1]) * u
        draw_line(foot, top, _c("near").darkened(0.3), 5.0 * u)
        for k in range(8):
            var way := Vector2.from_angle(PI + PI * k / 7.0)
            for n in range(6):
                var a: Vector2 = top + Vector2(way.x * n * 8.0, way.y * n * 5.0 + n * n * 0.95) * u
                var b: Vector2 = top + Vector2(way.x * (n + 1) * 8.0, way.y * (n + 1) * 5.0 + (n + 1) * (n + 1) * 0.95) * u
                draw_line(a, b, _c("near").darkened(0.3), (6.4 - n) * u)


func _ocean() -> void:
    _sky()
    var sun := Vector2(w * 0.74, h * 0.24)
    glow(self, sun, 90.0 * u, Color(_c("light"), 0.75))
    draw_circle(sun, 22.0 * u, _c("light"))
    for cloud in [[0.18, 0.18, 88.0], [0.50, 0.32, 60.0]]:
        _cloud(Vector2(cloud[0] * w, cloud[1] * h), cloud[2] * u, Color(1, 1, 1, 0.62))
    # A small island with a lighthouse.
    var island := Vector2(w * 0.23, h - 92.0 * u)
    _shape([island + Vector2(-46, 10) * u, island + Vector2(-26, -10) * u, island + Vector2(8, -15) * u, island + Vector2(48, 10) * u], Color("#3f8f6b"))
    _shape([island + Vector2(-9, -11) * u, island + Vector2(-5, -62) * u, island + Vector2(7, -62) * u, island + Vector2(11, -11) * u], Color("#fff4e6"))
    draw_rect(Rect2(island + Vector2(-7.0, -42.0) * u, Vector2(16.0, 11.0) * u), Color("#ef6f6c"))
    draw_rect(Rect2(island + Vector2(-4.0, -73.0) * u, Vector2(10.0, 11.0) * u), Color("#ffe27a"))
    _shape([island + Vector2(-8, -73) * u, island + Vector2(10, -73) * u, island + Vector2(1, -84) * u], Color("#ef6f6c"))
    for layer in [["far", 80.0, 10.0, 5.0], ["mid", 52.0, 14.0, 4.0], ["near", 20.0, 18.0, 3.0]]:
        _land(layer[1], layer[2], _c(layer[0]), layer[3], layer[1])
    # A sailing boat.
    var boat := Vector2(w * 0.62, h - 64.0 * u)
    _shape([boat + Vector2(-26, 0) * u, boat + Vector2(26, 0) * u, boat + Vector2(17, 13) * u, boat + Vector2(-17, 13) * u], Color("#8a4f3d"))
    _shape([boat + Vector2(-2, -3) * u, boat + Vector2(-2, -52) * u, boat + Vector2(-23, -3) * u], Color("#fff8ea"))
    _shape([boat + Vector2(2, -3) * u, boat + Vector2(2, -46) * u, boat + Vector2(20, -3) * u], Color("#ffd98a"))
    for i in range(22):
        var foam := Vector2(rng.randf() * w, h - rng.randf_range(4.0, 80.0) * u)
        draw_line(foam, foam + Vector2(rng.randf_range(8.0, 20.0) * u, 0), Color(1, 1, 1, 0.32), 1.6 * u)


func _emerald() -> void:
    _sky()
    glow(self, Vector2(w * 0.5, h - 118.0 * u), 160.0 * u, Color(_c("light"), 0.55))
    _land(86.0, 54.0, _c("far"), 2.2, 0.3, true)
    _castle(w * 0.5, h - 88.0 * u, 66.0 * u, Color("#f0e6ff"), Color("#9a5ce0"), Color("#ffd86b"))
    _land(48.0, 40.0, _c("mid"), 1.5, 1.2)
    for tree in [[0.10, 74.0], [0.25, 54.0], [0.77, 56.0], [0.92, 80.0]]:
        _round_tree(tree[0] * w, h - 38.0 * u, tree[1] * u, Color("#4a3358"), Color("#3fae73"))
    _land(6.0, 34.0, _c("near"), 1.3, 3.6)
    var gems := [Color("#b07aff"), Color("#46e39a"), Color("#ff9fdc")]
    var i := 0
    for gem in [[0.16, 46.0, -0.16], [0.21, 62.0, 0.04], [0.26, 38.0, 0.2], [0.72, 42.0, -0.18], [0.78, 66.0, -0.03], [0.84, 44.0, 0.18]]:
        _crystal(gem[0] * w, h - 6.0 * u, gem[1] * u, gems[i % 3], gem[2])
        i += 1


func _autumn() -> void:
    _sky()
    glow(self, Vector2(w * 0.3, h * 0.34), 120.0 * u, Color(_c("light"), 0.7))
    draw_circle(Vector2(w * 0.3, h * 0.34), 24.0 * u, _c("light"))
    _land(82.0, 46.0, _c("far"), 1.6, 0.8)
    _land(52.0, 34.0, _c("mid"), 1.3, 2.6)
    var leaves := [Color("#f08a3c"), Color("#e2563b"), Color("#f7c04a"), Color("#c9482f")]
    var i := 0
    for tree in [[0.05, 108.0], [0.20, 82.0], [0.35, 62.0], [0.66, 66.0], [0.80, 90.0], [0.95, 116.0]]:
        _round_tree(tree[0] * w, h - 22.0 * u, tree[1] * u, Color("#4a2620"), leaves[i % 4])
        i += 1
    _land(4.0, 28.0, _c("near"), 1.1, 4.0)
    # A winding path.
    _shape([Vector2(w * 0.44, h), Vector2(w * 0.60, h), Vector2(w * 0.53, h - 24.0 * u), Vector2(w * 0.515, h - 34.0 * u), Vector2(w * 0.50, h - 24.0 * u)], Color("#d99a5b"))
    for k in range(34):
        Marks.draw_mark(self, "leaf", Vector2(rng.randf() * w, h - rng.randf_range(2.0, 26.0) * u), 4.0 * u, leaves[k % 4], rng.randf() * TAU)


func _frost() -> void:
    _sky()
    _stars(70, 0.45)
    # Northern lights.
    for band in range(3):
        var tint: Color = [_c("light"), Color("#7fd0ff"), Color("#c59bff")][band]
        for i in range(36):
            var x0 := w * i / 36.0
            var x1 := w * (i + 1) / 36.0
            var y0 := h * (0.20 + band * 0.07) + sin(i * 0.32 + band * 1.7) * 14.0 * u
            var y1 := h * (0.20 + band * 0.07) + sin((i + 1) * 0.32 + band * 1.7) * 14.0 * u
            var tall := 44.0 * u
            draw_polygon(PackedVector2Array([Vector2(x0, y0 - tall), Vector2(x1, y1 - tall), Vector2(x1, y1), Vector2(x0, y0)]),
                PackedColorArray([Color(tint, 0.0), Color(tint, 0.0), Color(tint, 0.5), Color(tint, 0.5)]))
    _land(72.0, 84.0, _c("far"), 2.4, 0.2, true)
    _land(46.0, 62.0, _c("mid"), 3.1, 0.55, true)
    _land(8.0, 30.0, _c("near"), 1.2, 1.4)
    for tree in [[0.06, 92.0], [0.17, 68.0], [0.27, 48.0], [0.72, 52.0], [0.83, 78.0], [0.95, 100.0]]:
        _pine(tree[0] * w, h - 12.0 * u, tree[1] * u, Color("#3f7396"))
    # A cosy cabin.
    var door := Vector2(w * 0.5, h - 24.0 * u)
    glow(self, door + Vector2(0, -14) * u, 50.0 * u, Color("#ffd27a", 0.6))
    draw_rect(Rect2(door + Vector2(-25.0, -27.0) * u, Vector2(50.0, 30.0) * u), Color("#7c4a3a"))
    _shape([door + Vector2(-34, -25) * u, door + Vector2(34, -25) * u, door + Vector2(0, -54) * u], Color("#f4fbff"))
    draw_rect(Rect2(door + Vector2(-16.0, -19.0) * u, Vector2(11.0, 11.0) * u), Color("#ffe08a"))
    draw_rect(Rect2(door + Vector2(5.0, -19.0) * u, Vector2(11.0, 11.0) * u), Color("#ffe08a"))


func _candy() -> void:
    _sky()
    glow(self, Vector2(w * 0.5, h * 0.5), 150.0 * u, Color(_c("light"), 0.55))
    for cloud in [[0.15, 0.20, 100.0], [0.84, 0.16, 112.0], [0.55, 0.34, 70.0]]:
        _cloud(Vector2(cloud[0] * w, cloud[1] * h), cloud[2] * u, Color("#ffe6f5", 0.85))
    # A rainbow.
    var stripes := [Color("#ff7aa8"), Color("#ffb86b"), Color("#fff08a"), Color("#8af0b8"), Color("#7ac8ff")]
    for i in range(stripes.size()):
        draw_arc(Vector2(w * 0.5, h - 48.0 * u), (112.0 - i * 7.0) * u, PI, TAU, 48, stripes[i], 7.5 * u)
    _land(56.0, 36.0, _c("far"), 1.6, 0.7)
    _land(34.0, 30.0, _c("mid"), 1.3, 2.8)
    var i := 0
    for pop in [[0.08, 108.0, 22.0], [0.21, 76.0, 17.0], [0.34, 56.0, 12.0], [0.67, 58.0, 13.0], [0.80, 84.0, 19.0], [0.93, 112.0, 23.0]]:
        var top := Vector2(pop[0] * w, h - pop[1] * u)
        draw_line(Vector2(pop[0] * w, h), top, Color("#fff6ea"), 4.5 * u)
        draw_circle(top, pop[2] * u, stripes[i % 5])
        draw_arc(top, pop[2] * 0.66 * u, 0.0, TAU * 0.8, 24, Color.WHITE, 3.4 * u)
        draw_arc(top, pop[2] * 0.3 * u, PI, PI + TAU * 0.8, 16, Color.WHITE, 3.0 * u)
        i += 1
    _land(2.0, 26.0, _c("near"), 1.2, 4.2)
    for k in range(40):
        var at := Vector2(rng.randf() * w, h - rng.randf_range(2.0, 18.0) * u)
        draw_line(at, at + Vector2.from_angle(rng.randf() * TAU) * 6.0 * u, stripes[k % 5].lightened(0.3), 2.4 * u)


func _challenger() -> void:
    _sky()
    glow(self, Vector2(w * 0.5, h - 64.0 * u), 170.0 * u, Color(_c("light"), 0.6))
    _land(88.0, 60.0, _c("far"), 2.6, 0.4, true)
    # An arena with arches and banners.
    var floor_y := h - 34.0 * u
    draw_rect(Rect2(0, floor_y - 66.0 * u, w, 66.0 * u), _c("mid"))
    draw_rect(Rect2(0, floor_y - 72.0 * u, w, 8.0 * u), _c("mid").lightened(0.18))
    var arches := int(ceilf(w / (46.0 * u)))
    for k in range(arches):
        var x := (k + 0.5) * w / arches
        draw_circle(Vector2(x, floor_y - 34.0 * u), 13.0 * u, _c("light").darkened(0.25))
        draw_rect(Rect2(x - 13.0 * u, floor_y - 34.0 * u, 26.0 * u, 34.0 * u), _c("light").darkened(0.4))
    draw_rect(Rect2(0, floor_y, w, 40.0 * u), _c("near"))
    for x in [0.12, 0.88]:
        var post := Vector2(x * w, floor_y + 12.0 * u)
        draw_rect(Rect2(post + Vector2(-8.0, -92.0) * u, Vector2(16.0, 92.0) * u), Color("#6b3a2a"))
        _shape([post + Vector2(-22, -104) * u, post + Vector2(22, -104) * u, post + Vector2(11, -88) * u, post + Vector2(-11, -88) * u], Color("#a0603a"))
        glow(self, post + Vector2(0, -120) * u, 62.0 * u, Color("#ffb347", 0.8))
        Marks.draw_mark(self, "flame", post + Vector2(0, -122) * u, 23.0 * u, Color("#ff7a2a"))
        Marks.draw_mark(self, "flame", post + Vector2(0, -116) * u, 13.0 * u, Color("#ffe27a"))
    for x in [0.34, 0.66]:
        var hook := Vector2(x * w, floor_y - 88.0 * u)
        _shape([hook + Vector2(-11, 0) * u, hook + Vector2(11, 0) * u, hook + Vector2(11, 54) * u, hook + Vector2(0, 43) * u, hook + Vector2(-11, 54) * u], Color("#c9352a"))
        Marks.draw_mark(self, "star", hook + Vector2(0, 21) * u, 8.0 * u, Color("#ffd86b"))


func _meadow() -> void:
    _sky()
    _stars(90)
    var moon := Vector2(w * 0.76, h * 0.25)
    glow(self, moon, 95.0 * u, Color(_c("light"), 0.6))
    draw_circle(moon, 28.0 * u, _c("light"))
    for crater in [[-9, -7, 5], [8, 4, 7], [-5, 12, 4]]:
        draw_circle(moon + Vector2(crater[0], crater[1]) * u, crater[2] * u, _c("light").darkened(0.12))
    _land(72.0, 40.0, _c("far"), 1.5, 1.0)
    # A windmill.
    var mill := Vector2(w * 0.26, h - 76.0 * u)
    _shape([mill + Vector2(-17, 10) * u, mill + Vector2(-9, -52) * u, mill + Vector2(9, -52) * u, mill + Vector2(17, 10) * u], Color("#d8cfe8"))
    _shape([mill + Vector2(-13, -50) * u, mill + Vector2(13, -50) * u, mill + Vector2(0, -68) * u], Color("#8f4a6b"))
    draw_rect(Rect2(mill + Vector2(-4.0, -32.0) * u, Vector2(8.0, 10.0) * u), Color("#ffe08a"))
    for k in range(4):
        var arm := Vector2.from_angle(0.5 + TAU * k / 4.0)
        var hub: Vector2 = mill + Vector2(0, -50) * u
        _shape([hub, hub + arm * 46.0 * u, hub + arm * 46.0 * u + arm.orthogonal() * 10.0 * u, hub + arm * 12.0 * u + arm.orthogonal() * 10.0 * u], Color("#fff6e0", 0.9))
    _land(44.0, 34.0, _c("mid"), 1.2, 2.9)
    _land(6.0, 30.0, _c("near"), 1.4, 4.1)
    var petals := [Color("#ffd1e8"), Color("#fff0a8"), Color("#b8d4ff"), Color("#e0b8ff")]
    for k in range(38):
        var foot := Vector2(rng.randf() * w, h - rng.randf_range(0.0, 12.0) * u)
        var top := foot - Vector2(0, rng.randf_range(10.0, 26.0) * u)
        draw_line(foot, top, Color("#4f8f7a"), 1.6 * u)
        Marks.draw_mark(self, "blossom", top, 5.0 * u, petals[k % 4])


func _champion() -> void:
    _sky()
    var middle := Vector2(w * 0.5, h - 104.0 * u)
    for k in range(18):
        var angle := PI + PI * (k + 0.2) / 18.0
        var reach := maxf(w, h) * 1.2
        _shape([middle, middle + Vector2.from_angle(angle) * reach, middle + Vector2.from_angle(angle + PI / 36.0) * reach], Color(_c("light"), 0.20))
    glow(self, middle, 130.0 * u, Color(_c("light"), 0.85))
    _land(52.0, 42.0, _c("far"), 1.6, 0.4)
    # Temple columns.
    for x in [0.07, 0.21, 0.79, 0.93]:
        var tall: float = 138.0 if absf(x - 0.5) > 0.35 else 108.0
        var column := Rect2(x * w - 11.0 * u, h - tall * u, 22.0 * u, tall * u)
        draw_rect(column, Color("#dcd6f5"))
        draw_rect(Rect2(column.position, Vector2(6.0 * u, column.size.y)), Color("#ffffff"))
        draw_rect(Rect2(column.position + Vector2(-6.0, -8.0) * u, Vector2(34.0, 10.0) * u), Color("#c98f2c"))
    # Red banners between the columns.
    for x in [0.14, 0.86]:
        var hook := Vector2(x * w, h - 112.0 * u)
        _shape([hook + Vector2(-12, 0) * u, hook + Vector2(12, 0) * u, hook + Vector2(12, 60) * u, hook + Vector2(0, 48) * u, hook + Vector2(-12, 60) * u], Color("#d8324f"))
        Marks.draw_mark(self, "crown", hook + Vector2(0, 22) * u, 8.0 * u, Color("#ffd86b"))
    # Steps and a trophy.
    for k in range(3):
        var half := (112.0 - k * 26.0) * u
        draw_rect(Rect2(w * 0.5 - half, h - (14.0 + k * 13.0) * u, half * 2.0, 15.0 * u), _c("mid").lightened(0.1 + k * 0.14))
    var cup := Vector2(w * 0.5, h - 42.0 * u)
    draw_rect(Rect2(cup + Vector2(-20.0, -8.0) * u, Vector2(40.0, 10.0) * u), Color("#8a5a14"))
    draw_rect(Rect2(cup + Vector2(-4.0, -27.0) * u, Vector2(8.0, 20.0) * u), Color("#e0a02c"))
    for side in [-1.0, 1.0]:
        draw_arc(cup + Vector2(side * 25.0, -56.0) * u, 12.0 * u, 0.0, TAU, 20, Color("#ffc94d"), 4.5 * u)
    _shape([cup + Vector2(-29, -77) * u, cup + Vector2(29, -77) * u, cup + Vector2(23, -43) * u, cup + Vector2(9, -26) * u, cup + Vector2(-9, -26) * u, cup + Vector2(-23, -43) * u], Color("#ffd45c"))
    _shape([cup + Vector2(-23, -74) * u, cup + Vector2(-13, -74) * u, cup + Vector2(-9, -36) * u, cup + Vector2(-17, -45) * u], Color("#fff2b8"))
    Marks.draw_mark(self, "star", cup + Vector2(2, -54) * u, 11.0 * u, Color("#b8741a"))


func _cavern() -> void:
    _sky()
    glow(self, Vector2(w * 0.5, h * 0.55), 170.0 * u, Color("#6f5cf0", 0.6))
    for layer in [[_c("far"), 72.0, 9], [_c("mid"), 48.0, 12]]:
        for k in range(layer[2]):
            var x: float = w * (k + 0.5) / layer[2]
            var half: float = w * 0.62 / layer[2]
            _shape([Vector2(x - half, -1), Vector2(x + half, -1), Vector2(x, rng.randf_range(0.4, 1.0) * layer[1] * u)], layer[0])
    _land(56.0, 52.0, _c("far"), 3.4, 0.2, true)
    var gems := [Color("#7be8ff"), Color("#b58cff"), Color("#ff8ae0"), Color("#7dffc8")]
    var i := 0
    for gem in [[0.06, 96.0, 0.12], [0.13, 132.0, 0.02], [0.20, 80.0, 0.2], [0.33, 48.0, -0.08], [0.39, 64.0, 0.08], [0.62, 60.0, -0.06], [0.68, 44.0, 0.14], [0.80, 86.0, -0.2], [0.87, 138.0, -0.04], [0.94, 98.0, -0.12]]:
        var base := h - 10.0 * u
        glow(self, Vector2(gem[0] * w, base - gem[1] * 0.5 * u), gem[1] * 0.75 * u, Color(gems[i % 4], 0.35))
        _crystal(gem[0] * w, base, gem[1] * u, gems[i % 4], gem[2])
        i += 1
    _land(2.0, 24.0, _c("near"), 2.0, 1.0)
    # A glowing pool.
    draw_set_transform(Vector2(w * 0.5, h - 12.0 * u), 0.0, Vector2(1.0, 0.18))
    draw_circle(Vector2.ZERO, 58.0 * u, Color("#57e6ff"))
    draw_circle(Vector2.ZERO, 42.0 * u, Color("#c4fbff"))
    draw_set_transform(Vector2.ZERO)


func _master() -> void:
    _sky()
    _stars(80, 0.5)
    var horizon := h - 78.0 * u
    var sun := Vector2(w * 0.5, horizon - 26.0 * u)
    glow(self, sun, 130.0 * u, Color("#ff5fb0", 0.6))
    draw_circle(sun, 56.0 * u, _c("light"))
    for k in range(5):
        draw_rect(Rect2(sun.x - 60.0 * u, sun.y - 2.0 * u + k * 11.0 * u, 120.0 * u, (2.0 + k) * u), Color("#8a2478"))
    _land(78.0, 46.0, _c("far"), 3.3, 0.5, true)
    draw_rect(Rect2(0, horizon, w, h - horizon), _c("near"))
    var line := Color("#48e8ff")
    for k in range(-14, 15):
        draw_line(Vector2(w * 0.5 + k * 13.0 * u, horizon), Vector2(w * 0.5 + k * 74.0 * u, h), Color(line, 0.75), 1.4 * u)
    for k in range(7):
        var y := horizon + (h - horizon) * pow(k / 6.0, 1.8)
        draw_line(Vector2(0, y), Vector2(w, y), Color(line, 0.9), 1.6 * u)


func _legend() -> void:
    _sky()
    _stars(110, 0.7)
    glow(self, Vector2(w * 0.5, h * 0.5), 180.0 * u, Color("#ff9be8", 0.5))
    _land(52.0, 60.0, _c("far"), 2.3, 0.1, true)
    for isle in [[0.5, 72.0, 1.0], [0.14, 108.0, 0.5], [0.87, 120.0, 0.54]]:
        var top := Vector2(isle[0] * w, h - isle[1] * u)
        var s: float = isle[2] * u
        _shape([top + Vector2(-84, 0) * s, top + Vector2(84, 0) * s, top + Vector2(46, 28) * s, top + Vector2(9, 60) * s, top + Vector2(-32, 34) * s], _c("near").lightened(0.12))
        _shape([top + Vector2(-88, 0) * s, top + Vector2(-72, -9) * s, top + Vector2(72, -9) * s, top + Vector2(88, 0) * s, top + Vector2(70, 8) * s, top + Vector2(-70, 8) * s], Color("#8a5ae0"))
        _castle(top.x, top.y - 6.0 * s, 84.0 * s, Color("#ecdcff"), Color("#ff8fd0"), Color("#b6fff2"))
    for cloud in [[0.08, 18.0, 118.0], [0.36, 10.0, 142.0], [0.66, 14.0, 136.0], [0.94, 20.0, 120.0]]:
        _cloud(Vector2(cloud[0] * w, h - cloud[1] * u), cloud[2] * u, Color("#f6c8ff", 0.82))


func _rose() -> void:
    _sky()
    var moon := Vector2(w * 0.5, h * 0.36)
    glow(self, moon, 125.0 * u, Color(_c("light"), 0.7))
    draw_circle(moon, 35.0 * u, _c("light"))
    _land(58.0, 40.0, _c("far"), 1.5, 0.9)
    # A rose arch.
    var gate := Vector2(w * 0.5, h - 74.0 * u)
    draw_arc(gate, 60.0 * u, PI, TAU, 32, Color("#4a8f6b"), 9.0 * u)
    draw_line(gate + Vector2(-60, 0) * u, gate + Vector2(-60, 74) * u, Color("#4a8f6b"), 9.0 * u)
    draw_line(gate + Vector2(60, 0) * u, gate + Vector2(60, 74) * u, Color("#4a8f6b"), 9.0 * u)
    _land(24.0, 24.0, _c("mid"), 1.3, 2.4)
    var roses := [Color("#ff5c8d"), Color("#ff8fb3"), Color("#ffd0dc"), Color("#e63e74")]
    for k in range(13):
        _rose_flower(gate + Vector2.from_angle(PI + PI * k / 12.0) * 60.0 * u, (7.0 + (k % 3) * 2.0) * u, roses[k % 4])
    for k in range(3):
        _rose_flower(gate + Vector2(-60, 16 + k * 18) * u, 8.0 * u, roses[k])
        _rose_flower(gate + Vector2(60, 16 + k * 18) * u, 8.0 * u, roses[k + 1])
    for bush in [[0.03, 54.0], [0.16, 40.0], [0.27, 30.0], [0.73, 30.0], [0.84, 42.0], [0.97, 56.0]]:
        draw_circle(Vector2(bush[0] * w, h - 4.0 * u), bush[1] * u, Color("#2f6b55"))
        for k in range(7):
            var at: Vector2 = Vector2.from_angle(PI + PI * (k + 0.5) / 7.0) * bush[1] * u * rng.randf_range(0.35, 0.92)
            _rose_flower(Vector2(bush[0] * w, h - 4.0 * u) + at, rng.randf_range(6.0, 10.0) * u, roses[k % 4])


func _rose_flower(at: Vector2, radius: float, color: Color) -> void:
    draw_circle(at, radius, color.darkened(0.15))
    draw_circle(at, radius * 0.76, color)
    draw_arc(at, radius * 0.52, 0.4, 4.6, 12, color.darkened(0.3), radius * 0.16)
    draw_circle(at, radius * 0.26, color.lightened(0.35))


func _dragonfire() -> void:
    _sky()
    _stars(40, 0.35, Color("#ffcf9a"))
    var peak := Vector2(w * 0.5, h - 156.0 * u)
    glow(self, peak, 150.0 * u, Color("#ff6a2a", 0.85))
    _land(54.0, 72.0, _c("far"), 2.8, 0.3, true)
    _shape([Vector2(w * 0.5 - 178.0 * u, h), peak + Vector2(-27, 0) * u, peak + Vector2(-9, 7) * u, peak + Vector2(10, 5) * u, peak + Vector2(27, 0) * u, Vector2(w * 0.5 + 178.0 * u, h)], _c("mid"))
    # Lava.
    _shape([peak + Vector2(-25, 1) * u, peak + Vector2(-9, 7) * u, peak + Vector2(10, 5) * u, peak + Vector2(25, 1) * u, peak + Vector2(13, 13) * u, peak + Vector2(-12, 14) * u], Color("#ffd25a"))
    for flow in [[-8.0, -42.0, -32.0, -64.0], [2.0, 9.0, -5.0, 13.0], [10.0, 42.0, 50.0, 84.0]]:
        var path := PackedVector2Array()
        for k in range(4):
            path.append(peak + Vector2(flow[k], 9.0 + k * 34.0) * u)
        draw_polyline(path, Color("#e8401f"), 9.0 * u)
        draw_polyline(path, Color("#ffb83d"), 4.0 * u)
    _land(22.0, 40.0, _c("near"), 3.2, 0.6, true)
    draw_rect(Rect2(0, h - 12.0 * u, w, 12.0 * u), Color("#ff8a2a"))
    draw_rect(Rect2(0, h - 12.0 * u, w, 3.0 * u), Color("#ffe07a"))


func _cosmic() -> void:
    _sky()
    for cloud in [[0.2, 0.62, "#ff5fc8"], [0.78, 0.30, "#5f8bff"], [0.52, 0.86, "#9b5cff"], [0.06, 0.12, "#5f6bff"]]:
        glow(self, Vector2(cloud[0] * w, cloud[1] * h), 150.0 * u, Color(str(cloud[2]), 0.42))
    _stars(170, 1.0)
    # A planet with rings.
    var planet := Vector2(w * 0.72, h * 0.42)
    var radius := 42.0 * u
    glow(self, planet, radius * 2.1, Color(_c("far"), 0.5))
    _ring(planet, radius, PI, TAU)
    draw_circle(planet, radius, _c("far"))
    for stripe in [[-0.5, 0.16, 0.18], [0.02, 0.2, -0.2], [0.5, 0.14, 0.12]]:
        var half := sqrt(1.0 - pow(absf(stripe[0]) + stripe[1] * 0.5, 2.0)) * radius
        draw_rect(Rect2(planet.x - half, planet.y + (stripe[0] - stripe[1] * 0.5) * radius, half * 2.0, stripe[1] * radius), _c("far").lightened(stripe[2]) if stripe[2] > 0.0 else _c("far").darkened(-stripe[2]))
    _ring(planet, radius, 0.0, PI)
    # A blue world and its moon.
    var world := Vector2(w * 0.17, h - 46.0 * u)
    glow(self, world, 108.0 * u, Color(_c("mid"), 0.45))
    draw_circle(world, 62.0 * u, _c("mid"))
    for land in [[-20, -24, 18], [16, 4, 22], [-26, 24, 14], [28, -27, 10]]:
        draw_circle(world + Vector2(land[0], land[1]) * u, land[2] * u, Color("#7fe0a0"))
    var moon := world + Vector2(104, -46) * u
    draw_circle(moon, 14.0 * u, Color("#d8d4e8"))
    draw_circle(moon + Vector2(4, -3) * u, 3.5 * u, Color("#a8a2c4"))
    draw_circle(moon + Vector2(-4, 4) * u, 2.5 * u, Color("#a8a2c4"))


# Half of the planet's ring, so the planet can sit inside it.
func _ring(at: Vector2, radius: float, from: float, to: float) -> void:
    draw_set_transform(at, -0.32, Vector2(1.0, 0.3))
    draw_arc(Vector2.ZERO, radius * 1.75, from, to, 40, Color("#ffd9a8", 0.95), radius * 0.2)
    draw_arc(Vector2.ZERO, radius * 1.46, from, to, 40, Color("#d49ad8", 0.85), radius * 0.16)
    draw_set_transform(Vector2.ZERO)


func _neon_city() -> void:
    _sky()
    glow(self, Vector2(w * 0.5, h - 96.0 * u), 190.0 * u, Color("#ff4fb0", 0.55))
    var moon := Vector2(w * 0.8, h * 0.2)
    glow(self, moon, 70.0 * u, Color("#ffb8f0", 0.6))
    draw_circle(moon, 21.0 * u, Color("#ffe6fa"))
    var lights := [Color("#6dfaf0"), Color("#ff7ad0"), Color("#ffe27a"), Color("#a98bff")]
    for layer in [["far", 150.0, 34.0], ["mid", 116.0, 44.0], ["near", 78.0, 54.0]]:
        var x := -rng.randf() * 20.0 * u
        while x < w:
            var wide: float = layer[2] * rng.randf_range(0.7, 1.1) * u
            var tall: float = layer[1] * rng.randf_range(0.55, 1.0) * u
            var tower := Rect2(x, h - tall, wide, tall)
            draw_rect(tower, _c(layer[0]))
            var neon: Color = lights[rng.randi() % 4]
            draw_rect(Rect2(tower.position, Vector2(wide, 2.2 * u)), neon)
            if rng.randf() < 0.3:
                draw_line(tower.position + Vector2(wide * 0.5, 0), tower.position + Vector2(wide * 0.5, -17.0 * u), neon, 1.6 * u)
            var step := 9.0 * u
            var row := tower.position.y + 9.0 * u
            while row < h - 8.0 * u:
                var column := x + 5.0 * u
                while column < x + wide - 6.0 * u:
                    if rng.randf() < 0.40:
                        draw_rect(Rect2(column, row, 3.6 * u, 4.4 * u), Color(lights[rng.randi() % 4], 0.85))
                    column += step
                row += step * 1.15
            x += wide + 2.0 * u


func _firefly() -> void:
    _sky()
    glow(self, Vector2(w * 0.5, h * 0.52), 170.0 * u, Color("#c8f59a", 0.55))
    for layer in [["far", 9, 13.0], ["mid", 6, 20.0]]:
        for k in range(layer[1]):
            var x: float = w * (k + rng.randf_range(0.2, 0.8)) / layer[1]
            var thick: float = layer[2] * u
            _shape([Vector2(x - thick * 0.45, -1), Vector2(x + thick * 0.45, -1), Vector2(x + thick * 0.55, h - 30.0 * u), Vector2(x + thick * 1.2, h), Vector2(x - thick * 1.2, h), Vector2(x - thick * 0.55, h - 30.0 * u)], _c(layer[0]))
        _land(34.0 if layer[0] == "far" else 16.0, 26.0, _c(layer[0]), 1.6, layer[2])
    # Leaves along the top.
    for k in range(17):
        draw_circle(Vector2(w * k / 16.0, -5.0 * u), rng.randf_range(20.0, 40.0) * u, _c("near").lightened(0.05 * (k % 3)))
    _land(2.0, 24.0, _c("near"), 1.3, 3.9)
    for cap in [[0.08, 50.0, "#ff9c7a"], [0.16, 30.0, "#ffd27a"], [0.35, 24.0, "#8ff5d0"], [0.64, 28.0, "#ffb3e0"], [0.83, 36.0, "#8fd8ff"], [0.92, 58.0, "#c79bff"]]:
        _mushroom(cap[0] * w, h - 8.0 * u, cap[1] * u, Color(str(cap[2])))
    for k in range(50):
        var foot := Vector2(rng.randf() * w, h)
        draw_line(foot, foot + Vector2(rng.randf_range(-6.0, 6.0), -rng.randf_range(10.0, 26.0)) * u, Color("#1c5f52"), 2.0 * u)


func _coral() -> void:
    _sky()
    # Sunlight from above.
    for k in range(6):
        var x := w * (0.06 + k * 0.17)
        draw_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x + 24.0 * u, 0), Vector2(x - 24.0 * u, h * 0.8), Vector2(x - 84.0 * u, h * 0.8)]),
            PackedColorArray([Color(_c("light"), 0.40), Color(_c("light"), 0.40), Color(_c("light"), 0.0), Color(_c("light"), 0.0)]))
    _land(72.0, 48.0, _c("far"), 1.7, 0.5)
    _castle(w * 0.5, h - 66.0 * u, 72.0 * u, Color("#5aa7d4"), Color("#f58f9c"), Color("#fff0a8"))
    _land(36.0, 36.0, _c("mid"), 1.3, 2.7)
    var corals := [Color("#ff7a8a"), Color("#ffb05c"), Color("#c98bff"), Color("#ff9ed4")]
    var i := 0
    for spot in [[0.05, 94.0], [0.15, 66.0], [0.26, 46.0], [0.74, 48.0], [0.85, 72.0], [0.95, 100.0]]:
        _coral_branch(Vector2(spot[0] * w, h - 4.0 * u), -PI / 2.0, spot[1] * 0.42 * u, 8.0 * u * spot[1] / 80.0, corals[i % 4], 3)
        i += 1
    _land(0.0, 22.0, Color("#e8c98a"), 1.2, 4.3)
    Marks.draw_mark(self, "star", Vector2(w * 0.36, h - 7.0 * u), 9.0 * u, Color("#ff8a5c"), 0.3)
    Marks.draw_mark(self, "shell", Vector2(w * 0.63, h - 8.0 * u), 9.0 * u, Color("#fff0f4"))


func _coral_branch(from: Vector2, angle: float, length: float, thick: float, color: Color, left: int) -> void:
    var to := from + Vector2.from_angle(angle) * length
    draw_line(from, to, color, thick)
    draw_circle(to, thick * 0.5, color)
    if left == 0:
        draw_circle(to, thick * 0.9, color.lightened(0.3))
        return
    for turn in [-0.5, 0.1, 0.6]:
        _coral_branch(to, angle + turn, length * 0.66, thick * 0.74, color.lightened(0.05), left - 1)


func _sakura() -> void:
    _sky()
    _stars(40, 0.35)
    var moon := Vector2(w * 0.34, h * 0.36)
    glow(self, moon, 135.0 * u, Color(_c("light"), 0.65))
    draw_circle(moon, 45.0 * u, _c("light"))
    _land(52.0, 92.0, _c("far"), 1.0, 0.12, true)
    _land(44.0, 32.0, _c("mid"), 1.5, 2.2)
    # A pagoda.
    var foot := Vector2(w * 0.62, h - 54.0 * u)
    for k in range(4):
        var half := (30.0 - k * 5.0) * u
        var y := foot.y - k * 23.0 * u
        draw_rect(Rect2(foot.x - half * 0.72, y - 17.0 * u, half * 1.44, 19.0 * u), Color("#a83e56"))
        draw_rect(Rect2(foot.x - half * 0.3, y - 12.0 * u, half * 0.6, 9.0 * u), Color("#ffe08a"))
        _shape([Vector2(foot.x - half * 1.5, y - 14.0 * u), Vector2(foot.x - half * 0.8, y - 25.0 * u), Vector2(foot.x + half * 0.8, y - 25.0 * u), Vector2(foot.x + half * 1.5, y - 14.0 * u)], _c("near"))
    draw_line(foot + Vector2(0, -92) * u, foot + Vector2(0, -114) * u, Color("#ffd98f"), 2.4 * u)
    _land(6.0, 32.0, _c("near"), 1.2, 4.6)
    # Branches full of blossom.
    for branch in [[Vector2(w + 4.0, h * 0.10), Vector2(w * 0.84, h * 0.21), Vector2(w * 0.70, h * 0.17), Vector2(w * 0.60, h * 0.25)], [Vector2(-4.0, h * 0.05), Vector2(w * 0.10, h * 0.13), Vector2(w * 0.21, h * 0.10)], [Vector2(w + 4.0, h * 0.40), Vector2(w * 0.93, h * 0.37), Vector2(w * 0.87, h * 0.43)]]:
        draw_polyline(PackedVector2Array(branch), Color("#3c2038"), 5.0 * u)
        for k in range(branch.size() - 1):
            for n in range(9):
                var at: Vector2 = branch[k].lerp(branch[k + 1], rng.randf()) + Vector2(rng.randf_range(-13.0, 13.0), rng.randf_range(-13.0, 13.0)) * u
                Marks.draw_mark(self, "blossom", at, rng.randf_range(5.0, 9.0) * u, [Color("#ffc4da"), Color("#ff9fc4"), Color("#ffe6f0")][n % 3], rng.randf())
    for x in [0.10, 0.90]:
        var lamp := Vector2(x * w, h - 34.0 * u)
        glow(self, lamp, 46.0 * u, Color("#ffc46b", 0.75))
        draw_rect(Rect2(lamp + Vector2(-9.0, -12.0) * u, Vector2(18.0, 24.0) * u), Color("#ffb84d"))
        draw_rect(Rect2(lamp + Vector2(-11.0, -15.0) * u, Vector2(22.0, 4.0) * u), Color("#5a2438"))
        draw_rect(Rect2(lamp + Vector2(-11.0, 11.0) * u, Vector2(22.0, 4.0) * u), Color("#5a2438"))


# ---- what moves ----
# Everything depends only on the time.
func draw_motion(canvas: CanvasItem, time: float) -> void:
    if w < 2.0 or h < 2.0:
        return
    match id:
        "dragonfire": _dragon(canvas, time)
        "cosmic": _comets(canvas, time)
        "neon_city": _traffic(canvas, time)
        "coral": _fish(canvas, time)
        "legend": _beams(canvas, time)
    _bits(canvas, time)


func _bits(canvas: CanvasItem, time: float) -> void:
    var kind: String = str(look["bits"])
    if kind == "":
        return
    var flow: String = str(look["flow"])
    var color := _c("bit_color")
    var count := 34 if kind == "rain" else 24
    var dice := RandomNumberGenerator.new()
    dice.seed = hash(id + "bits")
    for i in range(count):
        var across := dice.randf()
        var start := dice.randf()
        var pace := dice.randf_range(0.7, 1.4)
        var big := dice.randf_range(0.6, 1.2)
        var phase := dice.randf() * TAU
        var at := Vector2(across * w, start * h)
        var strength := 0.85
        match flow:
            "rise", "fall":
                var travel := fposmod(start + time * pace * (0.55 if kind == "rain" else 0.045), 1.0)
                at.y = (travel if flow == "fall" else 1.0 - travel) * (h + 30.0 * u) - 15.0 * u
                if kind != "rain":
                    at.x += sin(time * pace * 0.9 + phase) * 12.0 * u
                    # Fade in and out at the ends, so nothing pops in.
                    strength *= clampf(minf(travel, 1.0 - travel) * 8.0, 0.0, 1.0)
            _:
                at += Vector2(sin(time * 0.35 * pace + phase), cos(time * 0.28 * pace + phase)) * (16.0 if kind == "firefly" else 2.0) * u
                strength = 0.30 + 0.65 * (0.5 + 0.5 * sin(time * 1.5 * pace + phase))
        var tint := Color(color, strength)
        match kind:
            "rain":
                canvas.draw_line(at, at + Vector2(-2.0, 13.0) * u, Color(color, 0.42), 1.2 * u)
            "firefly", "ember":
                var radius := (2.1 if kind == "firefly" else 1.8) * big * u
                glow(canvas, at, radius * 5.0, Color(color, strength * 0.55))
                canvas.draw_circle(at, radius, tint)
            "bubble":
                canvas.draw_arc(at, 5.0 * big * u, 0.0, TAU, 16, tint, 1.3 * u)
                canvas.draw_circle(at + Vector2(-1.6, -1.8) * big * u, 1.1 * big * u, tint)
            "star":
                Marks.draw_mark(canvas, "sparkle", at, 4.8 * big * u, tint)
            _:
                var turn := sin(time * 0.8 * pace + phase) * 0.6 if kind == "heart" else phase + time * 0.5 * pace
                Marks.draw_mark(canvas, kind, at, 5.0 * big * u, tint, turn)


# A dragon flies across every 24 seconds, flapping its wings.
func _dragon(canvas: CanvasItem, time: float) -> void:
    var along := fposmod(time / 24.0, 1.0)
    var s := 1.25 * u
    var at := Vector2(lerpf(w + 120.0 * s, -120.0 * s, along), h * (0.26 if h > w else 0.50) + sin(time * 0.9) * 7.0 * u)
    var flap := sin(time * 3.6 + 1.2)
    # Never completely flat, which couldn't be drawn.
    var lift := (0.18 if flap >= 0.0 else -0.18) + flap * 0.82
    var dark := Color("#5e0f22")
    var skin := Color("#b8283a")
    var gold := Color("#ffb84d")
    glow(canvas, at, 92.0 * s, Color("#ffa04d", 0.42))
    _dragon_wing(canvas, at + Vector2(9, -5) * s, lift * 0.86, s, dark, dark.lightened(0.12))
    # A body that tapers from the chest to the tail.
    var spine := PackedVector2Array()
    var thick: Array = [5.0, 5.5, 6.0, 7.5, 9.5, 11.0, 10.5, 9.0, 7.5, 6.0, 5.0, 4.0, 3.2, 2.5, 1.8]
    for k in range(thick.size()):
        var neck := maxf(0.0, 4.0 - k) * -4.2
        spine.append(at + Vector2(-38.0 + k * 7.6, neck + sin(time * 2.0 + k * 0.5) * (0.6 + k * 0.28)) * s)
    for k in range(spine.size() - 1):
        canvas.draw_line(spine[k], spine[k + 1], skin, thick[k] * s)
        canvas.draw_circle(spine[k], thick[k] * 0.5 * s, skin)
    for k in range(2, spine.size() - 2):
        var top: Vector2 = spine[k] - Vector2(0, thick[k] * 0.42) * s
        canvas.draw_colored_polygon(PackedVector2Array([top + Vector2(-3, 1) * s, top + Vector2(3, 1) * s, top + Vector2(4, -4) * s]), gold)
    for k in range(3, 9):
        canvas.draw_circle(spine[k] + Vector2(0, thick[k] * 0.22) * s, thick[k] * 0.24 * s, gold.darkened(0.05))
    var tail := spine[spine.size() - 1]
    canvas.draw_colored_polygon(PackedVector2Array([tail + Vector2(-2, 0) * s, tail + Vector2(6, -8) * s, tail + Vector2(17, 0) * s, tail + Vector2(6, 8) * s]), gold)
    # Legs, tucked in.
    for x in [-6.0, 14.0]:
        canvas.draw_line(at + Vector2(x, 4) * s, at + Vector2(x + 8.0, 12) * s, skin, 4.0 * s)
        canvas.draw_line(at + Vector2(x + 8.0, 12) * s, at + Vector2(x + 15.0, 11) * s, dark, 3.0 * s)
    # Head, horns and eye.
    var head := spine[0]
    for horn in [[2.0, dark], [5.0, gold]]:
        canvas.draw_colored_polygon(PackedVector2Array([head + Vector2(horn[0] - 5.0, -5) * s, head + Vector2(horn[0] + 13.0, -15) * s, head + Vector2(horn[0] + 1.0, -2) * s]), horn[1])
    canvas.draw_colored_polygon(PackedVector2Array([head + Vector2(6, -6) * s, head + Vector2(-4, -8) * s, head + Vector2(-20, -2) * s, head + Vector2(-21, 2) * s, head + Vector2(-7, 2) * s, head + Vector2(-17, 6) * s, head + Vector2(-3, 7) * s, head + Vector2(6, 4) * s]), skin)
    canvas.draw_circle(head + Vector2(-5, -3) * s, 1.8 * s, Color("#fff2a8"))
    _dragon_wing(canvas, at + Vector2(0, -4) * s, lift, s, skin.darkened(0.12), gold)


func _dragon_wing(canvas: CanvasItem, root_at: Vector2, lift: float, s: float, fill: Color, bone: Color) -> void:
    var shape := [[0.0, 0.0], [-7.0, 32.0], [9.0, 64.0], [17.0, 43.0], [38.0, 54.0], [36.0, 31.0], [57.0, 29.0], [38.0, 11.0], [25.0, 0.0]]
    var points := PackedVector2Array()
    for point in shape:
        points.append(root_at + Vector2(point[0], -point[1] * lift) * s)
    canvas.draw_colored_polygon(points, fill)
    canvas.draw_polyline(PackedVector2Array([points[0], points[1], points[2]]), bone, 2.6 * s)
    for tip in [4, 6]:
        canvas.draw_line(points[1], points[tip], bone, 1.6 * s)

# Two shooting stars on different timings.
func _comets(canvas: CanvasItem, time: float) -> void:
    for comet in [[7.0, 0.0, 0.10, 0.10], [11.0, 4.0, 0.45, 0.04]]:
        var travel: float = fposmod(time + comet[1], comet[0]) / 1.6
        if travel > 1.0:
            continue
        var at := Vector2(comet[2] * w + travel * 190.0 * u, comet[3] * h + travel * 92.0 * u)
        var fade := sin(travel * PI)
        for k in range(8):
            var part := at - Vector2(7.0, 3.4) * k * u
            canvas.draw_line(part, part - Vector2(7.0, 3.4) * u, Color(1, 1, 1, fade * (1.0 - k / 8.0)), (2.6 - k * 0.25) * u)
        Marks.draw_mark(canvas, "sparkle", at, 8.0 * u, Color(1, 1, 1, fade))


# Flying cars in two lanes.
func _traffic(canvas: CanvasItem, time: float) -> void:
    for k in range(8):
        var way := 1.0 if k % 2 == 0 else -1.0
        var along := fposmod(k * 0.29 + time * (0.05 + 0.008 * (k % 3)) * way, 1.0)
        var at := Vector2(along * (w + 60.0 * u) - 30.0 * u, h - (96.0 if way > 0.0 else 124.0) * u + sin(time * 1.3 + k) * 2.0 * u)
        var color := Color("#6dfaf0") if way > 0.0 else Color("#ff7ad0")
        for n in range(5):
            canvas.draw_line(at - Vector2(way * (6.0 + n * 5.0), 0) * u, at - Vector2(way * (11.0 + n * 5.0), 0) * u, Color(color, 0.6 - n * 0.11), 2.0 * u)
        canvas.draw_rect(Rect2(at + Vector2(-7.0, -3.0) * u, Vector2(14.0, 5.0) * u), Color("#f4ecff"))
        canvas.draw_rect(Rect2(at + Vector2(-3.5, -5.5) * u, Vector2(7.0, 3.0) * u), color)


func _fish(canvas: CanvasItem, time: float) -> void:
    var colors := [Color("#ffb347"), Color("#ff7aa8"), Color("#ffe66b"), Color("#b79bff"), Color("#7df6c8")]
    for k in range(7):
        var way := 1.0 if k % 2 == 0 else -1.0
        var along := fposmod(k * 0.23 + time * (0.022 + 0.006 * (k % 4)) * way, 1.0)
        var s := (0.8 + 0.16 * (k % 4)) * u
        var at := Vector2(along * (w + 70.0 * u) - 35.0 * u, h * (0.16 + 0.085 * k) + sin(time * 1.1 + k * 1.9) * 7.0 * u)
        var color: Color = colors[k % 5]
        var wag := sin(time * 7.0 + k) * 4.0
        canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(-way * 10.0, 0) * s, at + Vector2(-way * 22.0, -8.0 + wag) * s, at + Vector2(-way * 19.0, wag * 0.5) * s, at + Vector2(-way * 22.0, 8.0 + wag) * s]), color.darkened(0.15))
        var body := PackedVector2Array()
        for n in range(16):
            body.append(at + Vector2(cos(TAU * n / 16.0) * 14.0, sin(TAU * n / 16.0) * 8.0) * s)
        canvas.draw_colored_polygon(body, color)
        canvas.draw_line(at + Vector2(way * 1.0, -7.0) * s, at + Vector2(way * 1.0, 7.0) * s, Color(1, 1, 1, 0.8), 2.4 * s)
        canvas.draw_circle(at + Vector2(way * 8.0, -2.0) * s, 2.2 * s, Color.WHITE)
        canvas.draw_circle(at + Vector2(way * 8.6, -2.0) * s, 1.2 * s, Color("#14213f"))


# Slow beams of light in the sky.
func _beams(canvas: CanvasItem, time: float) -> void:
    var colors := [Color("#9dfff0"), Color("#ff9be8"), Color("#ffe9a6")]
    for k in range(6):
        var x := w * (k + 0.5) / 6.0 + sin(time * 0.35 + k * 1.4) * 22.0 * u
        var strength := 0.10 + 0.10 * sin(time * 0.6 + k * 1.1)
        var tint := Color(colors[k % 3], strength)
        var clear := Color(colors[k % 3], 0.0)
        canvas.draw_polygon(PackedVector2Array([Vector2(x - 26.0 * u, 0), Vector2(x + 26.0 * u, 0), Vector2(x + 52.0 * u, h * 0.6), Vector2(x, h * 0.6)]), PackedColorArray([tint, tint, clear, clear]))
