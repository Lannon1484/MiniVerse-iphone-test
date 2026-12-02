extends Node
# Phase 72: the slow gold glow around the player's card on Home. A looping tween would change the card on every frame,
# so the whole screen would be drawn 60 times a second. This changes it on every other one of the shared clock's
# frames (redraw_clock.gd), and only while the card can be seen. It glows from a little darker to a little lighter and back,
# every 4.4 seconds, with no flash.
const RedrawClock = preload("res://scripts/redraw_clock.gd")
const ROUND := 4.4

var style: StyleBoxFlat
var card: Control
var dark: Color
var light: Color


func _process(_delta: float) -> void:
    # 15 times a second is plenty for a slow glow.
    if style == null or not is_instance_valid(card) or not RedrawClock.due() or RedrawClock.beat() % 2 == 1:
        return
    if not card.is_visible_in_tree() or not card.get_global_rect().intersects(card.get_viewport_rect()):
        return
    var part: float = 0.5 - 0.5 * cos(TAU * fposmod(Time.get_ticks_msec() / 1000.0, ROUND) / ROUND)
    style.border_color = dark.lerp(light, part)
