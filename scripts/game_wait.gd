extends RefCounted
# Phase 59.2: a delay that stops while the game is paused or its tutorial is open.
# Pause works by disabling the game node. SceneTree timers ignore that, but a Timer child of the game does not.
# If the game is freed, its Timer goes with it and the waiting code never resumes.

static func seconds(game: Node, duration: float) -> void:
    var timer := Timer.new()
    timer.one_shot = true
    game.add_child(timer)
    timer.start(maxf(duration, 0.01))
    await timer.timeout
    timer.queue_free()
