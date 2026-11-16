extends Control
# Phase 49: a plain drawing surface. The game that owns it supplies what to draw and what a tap does.
var draw_cb: Callable
var input_cb: Callable

func _draw() -> void:
    if draw_cb.is_valid():
        draw_cb.call(self)

func _gui_input(event: InputEvent) -> void:
    if input_cb.is_valid():
        input_cb.call(event)
