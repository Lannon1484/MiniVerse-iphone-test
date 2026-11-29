extends Control
# Playfield for the balance version of Perfect Stack. All tower data is owned by perfect_stack.gd; this only draws it.
# Block dictionaries use ground-up coordinates: "y" is the height of the block's bottom above the ground.

var tower: Array = []
var moving: Dictionary = {}
var next_block: Dictionary = {}
var running: bool = true
var impact_time: float = 0.0
var impact_position: Vector2 = Vector2.ZERO      # ground-up coordinates
var impact_color: Color = Color("#fbbf24")
var scroll: float = 0.0
var wobble: float = 0.0                           # 0 = steady, 1 = about to tip
var wobble_clock: float = 0.0
var fall_indices: Array = []
var fall_dir: float = 1.0
var fall_time: float = 0.0
var ghost: Dictionary = {}                        # a block that missed the tower: {x, y, w, h, heavy, t}
var colors: Array[Color] = [Color("#ffd15a"), Color("#ff55cc"), Color("#287bff"), Color("#42d77d"), Color("#a25be4")]
const GAP := 14.0
const GROUND_PAD := 10.0

func reset_effects() -> void:
    impact_time = 0.0
    wobble = 0.0
    fall_indices = []
    fall_time = 0.0
    ghost = {}
    scroll = 0.0
    queue_redraw()

func set_wobble(amount: float) -> void:
    wobble = amount
    queue_redraw()

func start_topple(indices: Array, direction: float) -> void:
    fall_indices = indices
    fall_dir = direction
    fall_time = 0.0
    wobble = 0.0
    queue_redraw()

func start_miss(x: float, w: float, h: float, heavy: bool) -> void:
    ghost = {"x": x, "y": GAP + _top(), "w": w, "h": h, "heavy": heavy, "t": 0.0}
    queue_redraw()

func trigger_drop_effect(cx: float, cy: float, tint: Color = Color("#fbbf24")) -> void:
    impact_position = Vector2(cx, cy)
    impact_color = tint
    impact_time = 0.48
    queue_redraw()

func _top() -> float:
    var best := 0.0
    for b in tower:
        best = maxf(best, float(b["y"]) + float(b["h"]))
    return best

# The camera climbs with the tower so the moving block (one gap above the top) always stays on screen.
func target_scroll() -> float:
    var needed: float = _top() + GAP + float(moving.get("h", 30.0)) + GROUND_PAD + 12.0
    return maxf(0.0, needed - size.y * 0.72)

func _screen_y(bottom: float, h: float) -> float:
    return size.y - GROUND_PAD - (bottom + h) + scroll

func _process(delta: float) -> void:
    var goal_scroll: float = target_scroll()
    if absf(goal_scroll - scroll) > 0.1:
        scroll = lerpf(scroll, goal_scroll, minf(1.0, delta * 8.0))
        queue_redraw()
    elif scroll != goal_scroll:
        scroll = goal_scroll
        queue_redraw()
    if impact_time > 0.0:
        impact_time = maxf(0.0, impact_time - delta)
        queue_redraw()
    if wobble > 0.0:
        wobble_clock += delta
        wobble = maxf(0.0, wobble - delta * 0.08)
        queue_redraw()
    if not fall_indices.is_empty() and fall_time < 1.6:
        fall_time += delta
        queue_redraw()
    if not ghost.is_empty() and float(ghost["t"]) < 1.4:
        ghost["t"] = float(ghost["t"]) + delta
        queue_redraw()

func _draw_block(rect: Rect2, base: Color, heavy: bool, glow: bool) -> void:
    var fill: Color = Color("#4b4570") if heavy else base
    if glow:
        draw_rect(rect.grow(3.0), Color(fill.r, fill.g, fill.b, 0.12), true)
    draw_rect(rect, fill, true)
    draw_rect(Rect2(rect.position + Vector2(3, 5), Vector2(maxf(0.0, rect.size.x - 6.0), minf(6.0, rect.size.y * 0.3))), Color("#ffffff", 0.32 if heavy else 0.4), true)
    draw_rect(Rect2(rect.position, Vector2(rect.size.x, 4.0)), Color("#ffffff", 0.45 if heavy else 0.58), true)
    draw_rect(rect, Color("#c9b26b") if heavy else Color("#ffdf8a"), false, 3.0)
    if heavy:
        # Heavy stone: rivets and a darker base so it reads as a weight at a glance.
        draw_rect(Rect2(rect.position + Vector2(0, rect.size.y - 6.0), Vector2(rect.size.x, 6.0)), Color("#2b2646", 0.7), true)
        draw_circle(rect.position + Vector2(9, rect.size.y * 0.5), 3.0, Color("#e5d9a3"))
        draw_circle(rect.position + Vector2(rect.size.x - 9, rect.size.y * 0.5), 3.0, Color("#e5d9a3"))
    else:
        draw_rect(Rect2(rect.position + Vector2(maxf(0.0, rect.size.x - 12.0), 5), Vector2(7, maxf(0.0, rect.size.y - 10.0))), Color("#2c176a", 0.25), true)

func _draw() -> void:
    var w: float = size.x
    var h: float = size.y
    if w <= 1.0 or h <= 1.0:
        return
    # Whimsical illustrated sky and floating islands.
    draw_rect(Rect2(Vector2.ZERO, size), Color("#3c3fae"), true)
    draw_rect(Rect2(Vector2(0, h * 0.54), Vector2(w, h * 0.46)), Color("#9770d7"), true)
    # Twinkling magic particles: deterministic positions, no per-frame randomness.
    for star_index in range(22):
        var sx: float = fposmod(19.0 + float(star_index) * 79.0, w)
        var sy: float = fposmod(27.0 + float(star_index * 37), h * 0.66)
        draw_circle(Vector2(sx, sy), 1.5 + float(star_index % 3), Color("#fff3c2", 0.72))
    draw_circle(Vector2(w * 0.78, h * 0.16), 35.0, Color("#ffe5a3"))
    for i in range(6):
        var cx: float = fposmod(28.0 + float(i) * 143.0, w)
        var cy: float = h * (0.17 + float(i % 3) * 0.21)
        draw_circle(Vector2(cx, cy), 17.0, Color("#ffffff", 0.65))
        draw_circle(Vector2(cx + 18.0, cy + 5.0), 14.0, Color("#ffffff", 0.65))
    for i in range(3):
        var ix: float = fposmod(34.0 + float(i) * 197.0, w)
        var iy: float = h * (0.70 + float(i % 2) * 0.13)
        draw_colored_polygon(PackedVector2Array([Vector2(ix - 55, iy), Vector2(ix + 55, iy), Vector2(ix + 22, iy + 35), Vector2(ix - 15, iy + 35)]), Color("#655a9c", 0.75))
        draw_rect(Rect2(Vector2(ix - 55, iy - 9), Vector2(110, 13)), Color("#91e6ad", 0.9), true)
    # Tower. Blocks lean and sway as the balance margin shrinks (wobble), and the falling set tumbles after a collapse.
    for i in range(tower.size()):
        var b: Dictionary = tower[i]
        var rect := Rect2(Vector2(float(b["x"]), _screen_y(float(b["y"]), float(b["h"]))), Vector2(float(b["w"]), float(b["h"])))
        if bool(b.get("fixed", false)):
            draw_rect(Rect2(rect.position + Vector2(-8, 0), Vector2(rect.size.x + 16, rect.size.y)), Color("#5a4a86"), true)
            draw_rect(Rect2(rect.position + Vector2(-8, 0), Vector2(rect.size.x + 16, 6)), Color("#91e6ad"), true)
            draw_rect(Rect2(rect.position + Vector2(-8, 0), Vector2(rect.size.x + 16, rect.size.y)), Color("#ffdf8a"), false, 3.0)
            continue
        var shift := Vector2.ZERO
        var angle := 0.0
        if fall_indices.has(i):
            var t: float = minf(fall_time, 1.6)
            shift = Vector2(fall_dir * t * 90.0, t * t * 260.0)
            angle = fall_dir * minf(t * 1.3, 1.5)
        elif wobble > 0.01:
            shift.x = sin(wobble_clock * 11.0 + float(i) * 0.7) * wobble * 3.5 * minf(1.0, float(i) / 6.0)
        var centre: Vector2 = rect.position + rect.size * 0.5
        draw_set_transform(centre + shift, angle, Vector2.ONE)
        _draw_block(Rect2(-rect.size * 0.5, rect.size), colors[i % colors.size()], bool(b.get("heavy", false)), true)
        draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
    if running and not moving.is_empty() and float(moving.get("w", 0.0)) > 0.0:
        var mh: float = float(moving["h"])
        var mrect := Rect2(Vector2(float(moving["x"]), _screen_y(_top() + GAP, mh)), Vector2(float(moving["w"]), mh))
        draw_rect(mrect.grow(5.0), Color("#67e8f9", 0.13), true)
        _draw_block(mrect, colors[tower.size() % colors.size()], bool(moving.get("heavy", false)), false)
        draw_rect(mrect.grow(2.0), Color("#fff0b4", 0.35), false, 3.0)
        # Drop guide: a faint line from the block down to the tower top.
        draw_line(Vector2(mrect.position.x + mrect.size.x * 0.5, mrect.end.y), Vector2(mrect.position.x + mrect.size.x * 0.5, mrect.end.y + GAP), Color("#ffffff", 0.35), 2.0)
    if not ghost.is_empty():
        var gt: float = float(ghost["t"])
        var grect := Rect2(Vector2(float(ghost["x"]), _screen_y(float(ghost["y"]), float(ghost["h"])) + gt * gt * 700.0), Vector2(float(ghost["w"]), float(ghost["h"])))
        _draw_block(grect, Color("#ff7d7d"), bool(ghost["heavy"]), false)
    # NEXT block preview, top-left, scaled to fit.
    if running and not next_block.is_empty():
        var nw: float = float(next_block["w"])
        var nh: float = float(next_block["h"])
        var k: float = minf(1.0, minf(78.0 / nw, 38.0 / nh))
        var box := Rect2(Vector2(8, 8), Vector2(100, 84))
        draw_rect(box, Color("#17152f", 0.62), true)
        draw_rect(box, Color("#ffdf8a", 0.8), false, 2.0)
        draw_string(ThemeDB.fallback_font, Vector2(16, 33), "NEXT", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("#ffe19a"))
        var nrect := Rect2(Vector2(16.0 + (78.0 - nw * k) * 0.5, 46.0 + (38.0 - nh * k) * 0.5), Vector2(nw * k, nh * k))
        draw_rect(nrect, Color("#4b4570") if bool(next_block["heavy"]) else Color("#ffd15a"), true)
        draw_rect(nrect, Color("#ffdf8a"), false, 2.0)
    if impact_time > 0.0:
        var progress: float = 1.0 - impact_time / 0.30
        var centre_pt := Vector2(impact_position.x, size.y - GROUND_PAD - impact_position.y + scroll)
        var ring_radius: float = 10.0 + progress * 48.0
        var alpha: float = (1.0 - progress) * 0.85
        draw_arc(centre_pt, ring_radius, 0.0, TAU, 36, Color(impact_color.r, impact_color.g, impact_color.b, alpha), 3.0, true)
        draw_circle(centre_pt, 4.0 + (1.0 - progress) * 5.0, Color(impact_color.r, impact_color.g, impact_color.b, alpha))
        for i in range(6):
            var angle: float = float(i) * TAU / 6.0
            var travel: float = 14.0 + progress * 28.0
            draw_circle(centre_pt + Vector2(cos(angle), sin(angle)) * travel, 2.0 * (1.0 - progress), Color(impact_color.r, impact_color.g, impact_color.b, alpha))
