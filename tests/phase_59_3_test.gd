extends SceneTree
# Phase 59.3: winning after Retry or Restart unlocks the next level, and every Lantern Lift level can be cleared.
# Uses the real screens and buttons. Every check runs, so one failure does not hide the others.
# Run through RUN_TESTS.bat (sandboxed user data).
const Main = preload("res://scripts/main.gd")
const Difficulty = preload("res://scripts/difficulty.gd")
const LevelData = preload("res://scripts/level_data.gd")
const STEP := 1.0 / 60.0
var failures := 0

func _initialize() -> void:
    # 73.0: this test starts games that are for sale, so it owns every game.
    load("res://scripts/main.gd").every_game_owned = true
    create_timer(200.0).timeout.connect(_watchdog)
    call_deferred("_run")

func _watchdog() -> void:
    print("QA_FAIL watchdog: the test did not finish (look for SCRIPT ERROR above)")
    quit(3)

func _check(ok: bool, message: String) -> void:
    if ok:
        print("QA_PASS " + message)
    else:
        failures += 1
        print("QA_FAIL " + message)

func _frames(n: int) -> void:
    for i in range(n):
        await process_frame

func _press(main, button_name: String) -> void:
    var button = main.find_child(button_name, true, false)
    if button == null:
        _check(false, "the %s button is on screen" % button_name)
        return
    button.pressed.emit()
    await _frames(6)

# Ends the current round through the game's own signal, so the real results screen opens.
func _end_round(main, id: String, win: bool) -> void:
    main.game_root.running = false
    main.game_root.finished.emit(id, 100000 if win else 0, {"completed": win, "moves": 1})
    await _frames(6)

func _run() -> void:
    var directory := OS.get_user_data_dir().replace("\\", "/").to_lower()
    if not directory.contains("phase_59_3_sandbox"):
        print("QA_FAIL not an isolated user-data directory; refusing to run")
        quit(2)
        return
    _rules()
    var main = Main.new()
    main.sound_enabled = false
    root.add_child(main)
    main.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    await _frames(6)
    main.sound_enabled = false
    for game in main.GAMES:
        main.seen_tutorials[game.id] = true
    await _retry_flow(main, "fast")
    await _retry_flow(main, "lift")
    await _restart_flow(main)
    await _lantern_lift(main)
    main.queue_free()
    await _frames(6)
    if failures > 0:
        print("QA_RESULT=FAIL %d checks failed" % failures)
        quit(2)
    else:
        print("QA_RESULT=PASS phase 59.3 checks")
        quit(0)

func _rules() -> void:
    var id := "memory"
    Difficulty.reset_game(id)
    Difficulty.set_retry_level(id, 1)
    Difficulty.complete(id)
    _check(Difficulty.level(id) == 2, "winning a retry of the current level unlocks the next one")
    Difficulty.set_retry_level(id, 1)
    Difficulty.complete(id)
    _check(Difficulty.level(id) == 2, "replaying a cleared level does not advance progress")
    Difficulty.set_retry_level(id, 9)
    Difficulty.complete(id)
    _check(Difficulty.level(id) == 2, "a level that is not unlocked yet does not advance progress")
    Difficulty.reset_game(id)
    var top: int = LevelData.max_level(id)
    for level in range(1, top + 1):
        Difficulty.set_retry_level(id, level)
        Difficulty.complete(id)
    _check(Difficulty.level(id) == top, "retry wins reach the last level (%d)" % top)
    Difficulty.set_retry_level(id, top)
    Difficulty.complete(id)
    _check(Difficulty.level(id) == top and int(Difficulty.completed_map()[id]) == top - 1, "retry wins stop at the last level")
    Difficulty.reset_game(id)

func _retry_flow(main, id: String) -> void:
    Difficulty.reset_game(id)
    main.launch(id)
    await _frames(6)
    await _end_round(main, id, false)
    await _press(main, "RetryButton")
    await _end_round(main, id, false)
    await _press(main, "RetryButton")
    await _end_round(main, id, true)
    _check(Difficulty.level(id) == 2, "%s: lose, Retry, lose, Retry, win unlocks level 2" % id)
    await _press(main, "NextButton")
    _check(int(main.game_root.difficulty_level) == 2, "%s: Next Level then opens level 2" % id)
    await _end_round(main, id, true)
    _check(Difficulty.level(id) == 3, "%s: a first-try win unlocks level 3" % id)
    # Retry after a win replays a level that is already cleared.
    await _press(main, "RetryButton")
    _check(int(main.game_root.difficulty_level) == 2, "%s: Retry after a win replays level 2" % id)
    await _end_round(main, id, true)
    _check(Difficulty.level(id) == 3, "%s: winning that replay does not skip a level" % id)
    await _press(main, "NextButton")
    _check(int(main.game_root.difficulty_level) == 3, "%s: Next Level after that replay opens level 3" % id)
    main.home()
    await _frames(4)

func _restart_flow(main) -> void:
    Difficulty.reset_game("lights")
    main.launch("lights")
    await _frames(6)
    await _press(main, "HudPause")
    await _press(main, "PauseRestart")
    await _end_round(main, "lights", true)
    _check(Difficulty.level("lights") == 2, "lights: Pause > Restart, then a win, unlocks level 2")
    await _press(main, "NextButton")
    _check(int(main.game_root.difficulty_level) == 2, "lights: Next Level then opens level 2")
    main.home()
    await _frames(4)

func _lantern_lift(main) -> void:
    # Every screen shape gets the same 720x1280 layout. Gate heights depend on it, so re-check the levels if it changes.
    _check(str(ProjectSettings.get_setting("display/window/stretch/aspect")) == "keep", "every screen uses the same layout shape")
    var off_centre: Array = []
    var blocked: Array = []
    var top: int = LevelData.max_level("lift")
    for level in range(1, top + 1):
        main.home()
        await _frames(2)
        main.game_id = "lift"
        Difficulty.set_retry_level("lift", level)
        main.launch("lift")
        await _frames(6)
        var game = main.game_root
        if absf(game.ly - game.field.size.y * 0.5) > 0.5:
            off_centre.append("L%d starts at %.0f of %.0f" % [level, game.ly, game.field.size.y])
        # Find winning taps, then play them through the game's own tap() and step().
        for tap in _find_taps(game):
            if not game.running:
                break
            if tap:
                game.tap()
            game.step(STEP)
        if game.score < game.goal:
            blocked.append(level)
        game.running = false
        Difficulty.clear_retry_level("lift")
    _check(off_centre.is_empty(), "Lantern Lift starts in the middle of the real play area %s" % [off_centre.slice(0, 2)])
    _check(blocked.is_empty(), "Lantern Lift: winning taps found and played on all %d levels, not cleared: %s" % [top, blocked])
    main.home()
    await _frames(4)

# Searches tap timings (up to 15 a second, never two within 0.2 s). Returns one entry per frame, or [] if no way through was found.
func _find_taps(game) -> Array:
    var h: float = game._height()
    var need: int = int(ceil(float(game.goal) / float(game.Rules.GATE_POINTS)))
    var states: Array = [[game.ly, 0.0, 0]]
    var trail: Array = []
    var dist := 0.0
    var passed := 0
    var frame := 0
    while passed < need:
        dist += game.scroll_speed * STEP
        var gate_x: float = game.LANTERN_X + game.FIRST_OFFSET + float(passed) * game.spacing - dist
        var inside: bool = absf(gate_x - game.LANTERN_X) < game.GATE_W * 0.5 + game.RADIUS
        var centre: float = float(game.centers[passed]) * h
        var seen := {}
        var next: Array = []
        var links := PackedInt32Array()
        for i in range(states.size()):
            var state: Array = states[i]
            var choices: Array = [false]
            if frame == 0:
                choices = [true]
            elif frame % 4 == 0 and int(state[2]) == 0:
                choices = [false, true]
            for tap in choices:
                var vy: float = (-game.lift_speed if tap else float(state[1])) + game.gravity * STEP
                var y: float = float(state[0]) + vy * STEP
                if y - game.RADIUS < 0.0 or y + game.RADIUS > h:
                    continue
                if inside and not game.Rules.in_gap(y, game.RADIUS, centre, game.gate_gap):
                    continue
                var wait: int = 11 if tap else maxi(0, int(state[2]) - 1)
                var key := Vector3i(int(y / 4.0), int(vy / 40.0), wait)
                if seen.has(key):
                    continue
                seen[key] = true
                next.append([y, vy, wait])
                links.append(i * 2 + (1 if tap else 0))
        if next.is_empty():
            return []
        trail.append(links)
        states = next
        frame += 1
        if gate_x + game.GATE_W * 0.5 < game.LANTERN_X - game.RADIUS:
            passed += 1
    var taps: Array = []
    var at := 0
    for f in range(trail.size() - 1, -1, -1):
        var link: int = trail[f][at]
        taps.append(link % 2 == 1)
        at = int(link / 2.0)
    taps.reverse()
    return taps
