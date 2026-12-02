extends RefCounted
# Phase 72: one clock for everything in the menus that moves, so the phone stays cool.
#
# The game only draws the screen again when something on it has changed (see main.gd, `OS.low_processor_usage_mode`).
# Moving things are redrawn at most 30 times a second, and all on the same frames. If each kept its own timer, they
# would take turns, and the screen would be drawn on almost every frame.
const PER_SECOND := 30

static var _frame := -1
static var _beat := -1
static var _due := false


# True on the frames when moving things should be redrawn. Every caller gets the same answer during a frame.
static func due() -> bool:
    var frame := Engine.get_process_frames()
    if frame != _frame:
        _frame = frame
        var beat: int = Time.get_ticks_msec() * PER_SECOND / 1000
        _due = beat != _beat
        _beat = beat
    return _due


# Which 30th of a second it is. Slow things, such as the glow on Home, can skip every other one.
static func beat() -> int:
    return _beat


# The screen is only drawn again when something on it has changed, which saves battery and keeps phones cool.
# Not in the test runner, which draws nothing.
static func calm_screen() -> void:
    if DisplayServer.get_name() != "headless":
        OS.low_processor_usage_mode = true

