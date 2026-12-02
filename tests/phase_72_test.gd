extends SceneTree
# Phase 72: a cooler phone. The screen is only drawn again when something changed, and everything in the menus that
# moves is redrawn on the same frames, at most 30 times a second. The glow on Home no longer changes every frame.
# Every check runs, so one failure does not hide the others.
# Run through RUN_TESTS.bat (sandboxed user data).
const Main = preload("res://scripts/main.gd")
const RedrawClock = preload("res://scripts/redraw_clock.gd")
const GameplaySparkles = preload("res://scripts/gameplay_sparkles.gd")
# Enough for any page to finish opening.
const SETTLE := 14
var failures := 0
var main
# The frames on which the shared clock said "now", and every frame that was watched.
var due_frames := {}
var watched := {}


func _initialize() -> void:
    create_timer(120.0).timeout.connect(_watchdog)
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

# Waits about this long, noting the frames on which the clock said "now".
func _watch(seconds: float) -> void:
    var start := Time.get_ticks_msec()
    while Time.get_ticks_msec() - start < seconds * 1000.0:
        await process_frame
        watched[Engine.get_process_frames()] = true
        if RedrawClock.due():
            due_frames[Engine.get_process_frames()] = true

# Everything on the page that redraws itself while it's open.
func _moving_looks() -> Array:
    return main.find_children("*", "Control", true, false).filter(func(c): return c != main and not c.is_queued_for_deletion() and c.get_script() != null and c.is_processing())

func _premium() -> void:
    main.owned_backgrounds["warp"] = true
    main.equipped_background = "warp"
    main.owned_avatars["dragon"] = true
    main.equipped_avatar = "dragon"
    main.owned_name_styles["dragon"] = true
    main.equipped_name_style = "dragon"
    main.owned_banners["dragon"] = true
    main.equipped_banner = "dragon"
    main.owned_banner_decorations["dragon"] = true
    main.equipped_banner_decoration = "dragon"

func _run() -> void:
    var directory := OS.get_user_data_dir().replace("\\", "/").to_lower()
    if not directory.contains("phase_72_sandbox"):
        print("QA_FAIL not an isolated user-data directory; refusing to run")
        quit(2)
        return
    root.size = Vector2i(720, 1280)
    main = Main.new()
    main.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_child(main)
    await _frames(4)
    main.sound_enabled = false
    _calm_screen()
    await _clock()
    await _together()
    await _glow()
    await _reduce_motion()
    await _sparkles()
    print("QA_RESULT=%s failures=%d" % ["PASS" if failures == 0 else "FAIL", failures])
    quit(0 if failures == 0 else 1)

func _calm_screen() -> void:
    var code := FileAccess.get_file_as_string("res://scripts/main.gd")
    var start := code.find("func _ready():")
    _check(start >= 0 and code.find("RedrawClock.calm_screen()", start) - start < 60, "the game only draws the screen again when something changed, from the moment it starts")
    _check(not OS.low_processor_usage_mode, "the test runner, which draws nothing, is left as it was")

func _clock() -> void:
    await _frames(2)
    var first := RedrawClock.due()
    var again := RedrawClock.due()
    _check(first == again, "everything asking the clock during a frame gets the same answer")
    due_frames.clear()
    var start := Time.get_ticks_msec()
    await _watch(1.5)
    var per_second := due_frames.size() / ((Time.get_ticks_msec() - start) / 1000.0)
    _check(per_second >= 26.0 and per_second <= 31.5, "moving things are redrawn about 30 times a second, not every frame (%.1f)" % per_second)

func _together() -> void:
    _premium()
    main.reduce_motion = false
    main.home()
    await _frames(SETTLE)
    var looks := _moving_looks()
    var draws := {}
    for look in looks:
        draws[look] = []
        look.draw.connect(func(): draws[look].append(Engine.get_process_frames()))
    due_frames.clear()
    watched.clear()
    var start := Time.get_ticks_msec()
    await _watch(1.0)
    var seconds := (Time.get_ticks_msec() - start) / 1000.0
    var off_beat: Array = []
    var too_often: Array = []
    var total := 0
    for look in looks:
        # Only redraws during the frames that were watched.
        var frames: Array = draws[look].filter(func(f): return watched.has(f))
        total += frames.size()
        if frames.any(func(f): return not due_frames.has(f)):
            off_beat.append(look.name)
        if frames.size() > 31.0 * seconds + 1.0:
            too_often.append("%s %d" % [look.name, frames.size()])
    _check(looks.size() >= 4 and total > 0, "the premium avatar, banner, decoration, name style and background still move on Home (%d moving, %d redraws)" % [looks.size(), total])
    _check(off_beat.is_empty(), "everything that moves is redrawn on the same frames, so the screen isn't drawn on every frame: %s" % [off_beat])
    _check(too_often.is_empty(), "nothing in the menus is redrawn more than 30 times a second: %s" % [too_often])

func _glow() -> void:
    main.banner_animation_enabled = true
    main.reduce_motion = false
    main.home()
    await _frames(SETTLE)
    var glow: Node = main.content.find_child("BannerGlow", true, false)
    var looping: Array = get_processed_tweens().filter(func(t): return t.is_valid() and t.is_running())
    _check(glow != null and looping.is_empty(), "the glow around your card on Home is still there, without a tween changing it every frame (%d tweens)" % looping.size())
    if glow == null:
        return
    var colors := {}
    var changes: Array = []
    var last: Color = glow.style.border_color
    due_frames.clear()
    watched.clear()
    var start := Time.get_ticks_msec()
    while Time.get_ticks_msec() - start < 1500:
        await process_frame
        watched[Engine.get_process_frames()] = true
        if RedrawClock.due():
            due_frames[Engine.get_process_frames()] = true
        var now: Color = glow.style.border_color
        if now != last:
            # The glow changed it during the frame before this one.
            changes.append(Engine.get_process_frames() - 1)
            colors[now.to_html()] = now
            last = now
    var inside: bool = colors.values().all(func(c): return c.r >= minf(glow.dark.r, glow.light.r) - 0.01 and c.r <= maxf(glow.dark.r, glow.light.r) + 0.01)
    _check(colors.size() >= 5 and inside, "it still glows slowly between a little darker and a little lighter gold (%d shades)" % colors.size())
    changes = changes.filter(func(f): return watched.has(f))
    _check(changes.all(func(f): return due_frames.has(f)) and changes.size() <= 16 * 1.5 + 1, "it changes on the clock's frames, about 15 times a second (%d in 1.5 seconds)" % changes.size())
    # When the card can't be seen, it stops.
    glow.card.visible = false
    await _frames(4)
    var hidden: Color = glow.style.border_color
    await _watch(0.5)
    _check(glow.style.border_color == hidden, "the glow stops while your card can't be seen")
    glow.card.visible = true
    main.banner_animation_enabled = false
    main.home()
    await _frames(SETTLE)
    _check(main.content.find_child("BannerGlow", true, false) == null, "Animated Banner in Settings still turns the glow off")
    main.banner_animation_enabled = true

func _reduce_motion() -> void:
    _premium()
    main.reduce_motion = true
    var still: Array = []
    for page in ["home", "profile", "settings", "shop"]:
        match page:
            "home": main.home()
            "profile": main.player_profile()
            "settings": main.settings()
            "shop": main._open_shop_category("backgrounds")
        await _frames(SETTLE)
        var moving := _moving_looks()
        if not moving.is_empty() or main.content.find_child("BannerGlow", true, false) != null:
            still.append("%s: %s" % [page, moving.map(func(c): return c.name)])
    _check(still.is_empty(), "with Reduce Motion on, nothing in the menus redraws itself, so the screen isn't drawn again at all: %s" % [still])
    main.reduce_motion = false

func _sparkles() -> void:
    var game := Control.new()
    root.add_child(game)
    var sparkles: Control = GameplaySparkles.new()
    sparkles.tracked_game = game
    sparkles.size = Vector2(400, 400)
    root.add_child(sparkles)
    await _frames(2)
    var seen: Array = []
    sparkles.draw.connect(func(): seen.append(sparkles.particles.size()))
    sparkles._burst()
    var start := Time.get_ticks_msec()
    while not sparkles.particles.is_empty() and Time.get_ticks_msec() - start < 3000:
        await process_frame
    await _frames(3)
    _check(seen.size() >= 2 and seen[0] > 0 and seen[-1] == 0, "sparkles in games are cleared once the last one fades, so none is left on screen (%s)" % [seen.slice(-3)])
    sparkles.queue_free()
    game.queue_free()
    await _frames(2)
