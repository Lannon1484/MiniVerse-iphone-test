extends SceneTree
# Phase 59.5: the NLan Mobile Studios splash, its loading image, Skip, Reduce Motion and the move to the game.
# Every check runs, so one failure does not hide the others. Run through RUN_TESTS.bat (sandboxed user data).
const INTRO := "res://scenes/NLanIntro.tscn"
const LOBBY := "res://scenes/main.tscn"
const SAVE := "user://miniverse_save.json"
var failures := 0

func _initialize() -> void:
    create_timer(60.0).timeout.connect(_watchdog)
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

func _write_save(text: String) -> void:
    var file := FileAccess.open(SAVE, FileAccess.WRITE)
    file.store_string(text)
    file.close()

func _open_intro():
    change_scene_to_file(INTRO)
    await process_frame
    await process_frame
    return current_scene

# Seconds until the game's main screen is open, or -1 if it does not open in time.
func _wait_for_lobby(limit: float) -> float:
    var start := Time.get_ticks_msec()
    while (Time.get_ticks_msec() - start) / 1000.0 < limit:
        if current_scene != null and current_scene.scene_file_path == LOBBY:
            return (Time.get_ticks_msec() - start) / 1000.0
        await process_frame
    return -1.0

func _run() -> void:
    var directory := OS.get_user_data_dir().replace("\\", "/").to_lower()
    if not directory.contains("phase_59_5_sandbox"):
        print("QA_FAIL not an isolated user-data directory; refusing to run")
        quit(2)
        return
    if FileAccess.file_exists(SAVE):
        DirAccess.remove_absolute(SAVE)
    _check(str(ProjectSettings.get_setting("application/run/main_scene")) == INTRO, "the game opens with the splash")

    var intro = await _open_intro()
    _check(intro._wordmark.text == "NLan" and intro._subtitle.text == "MOBILE STUDIOS", "the studio name is NLan Mobile Studios")
    _check(not intro._reduce_motion, "motion is on for a new player")
    _check(intro._emblem.modulate.a == 1.0 and intro._fade.modulate.a == 0.0 and intro._wordmark.modulate.a < 0.1, "the splash starts with only the emblem, like the loading image")
    var boot_color: Color = ProjectSettings.get_setting("application/boot_splash/bg_color")
    _check(boot_color.is_equal_approx(intro.BACKGROUND), "the loading image and the splash have the same background colour")
    _check_position(intro)
    var waited: float = await _wait_for_lobby(10.0)
    _check(waited > 3.0 and waited < 7.0, "the splash opens the game by itself (%.1f s)" % waited)

    intro = await _open_intro()
    intro._skip.pressed.emit()
    intro._skip.pressed.emit()
    waited = await _wait_for_lobby(5.0)
    _check(waited >= 0.0 and waited < 2.0, "Skip opens the game quickly (%.1f s)" % waited)
    change_scene_to_file(INTRO)
    await process_frame
    await process_frame

    _write_save('{"reduce_motion":true}')
    intro = await _open_intro()
    for i in range(30):
        await process_frame
    _check(intro._reduce_motion and intro._time == 0.0 and intro._emblem.scale == Vector2.ONE and intro._burst == 0.0, "Reduce Motion keeps the splash still")
    for text in ["{broken", "[]", '{"reduce_motion":"yes"}']:
        _write_save(text)
        intro = await _open_intro()
        _check(not intro._reduce_motion and FileAccess.get_file_as_string(SAVE) == text, "the splash opens and leaves an unusual save alone: " + text)
    DirAccess.remove_absolute(SAVE)
    current_scene.queue_free()
    for i in range(6):
        await process_frame
    if failures > 0:
        print("QA_RESULT=FAIL %d checks failed" % failures)
        quit(2)
    else:
        print("QA_RESULT=PASS phase 59.5 checks")
        quit(0)

# Compares where the artwork is in the loading image with where the splash draws it, on the 720x1280 layout.
func _check_position(intro) -> void:
    var path := str(ProjectSettings.get_setting("application/boot_splash/image"))
    var boot: Image = (load(path) as Texture2D).get_image()
    var emblem: Image = intro.EMBLEM.get_image()
    for image in [boot, emblem]:
        if image.is_compressed():
            image.decompress()
    var boot_scale: float = intro.STAGE.x / boot.get_width()
    _check(is_equal_approx(boot_scale, intro.STAGE.y / boot.get_height()), "the loading image has the same shape as the game")
    var boot_art := Rect2(boot.get_used_rect())
    boot_art = Rect2(boot_art.position * boot_scale, boot_art.size * boot_scale)
    var emblem_scale: float = intro.EMBLEM_RECT.size.x / emblem.get_width()
    var art := Rect2(emblem.get_used_rect())
    art = Rect2(intro.EMBLEM_RECT.position + art.position * emblem_scale, art.size * emblem_scale)
    var gap: float = maxf((boot_art.position - art.position).length(), (boot_art.end - art.end).length())
    _check(gap < 3.0, "the emblem does not jump after loading (%.1f px difference)" % gap)
