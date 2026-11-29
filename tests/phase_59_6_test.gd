extends SceneTree
# Phase 59.6: the NLan app icon and studio name are used everywhere.
# Every check runs, so one failure does not hide the others. Run through RUN_TESTS.bat (sandboxed user data).
const Main = preload("res://scripts/main.gd")
const STUDIO := "NLan Mobile Studios"
# Split in two so this file does not find itself.
const OLD_NAME := "nlan" + "dragon"
const OLD_ICON := "dragon_" + "emblem"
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

func _label_text(node: Node) -> String:
    var text := ""
    if node is Label:
        text += (node as Label).text + "|"
    for child in node.get_children():
        if not child.is_queued_for_deletion():
            text += _label_text(child)
    return text

func _run() -> void:
    var directory := OS.get_user_data_dir().replace("\\", "/").to_lower()
    if not directory.contains("phase_59_6_sandbox"):
        print("QA_FAIL not an isolated user-data directory; refusing to run")
        quit(2)
        return
    var main_scene := str(ProjectSettings.get_setting("application/run/main_scene"))
    _check(not main_scene.to_lower().contains(OLD_NAME) and ResourceLoader.exists(main_scene), "the game opens a splash with the new name: " + main_scene)

    var icon_path := str(ProjectSettings.get_setting("application/config/icon"))
    _check(icon_path == "res://assets/branding/nlan_icon.png", "the app icon is the NLan icon: " + icon_path)
    var icon: Image = (load(icon_path) as Texture2D).get_image()
    if icon.is_compressed():
        icon.decompress()
    _check(icon.get_size() == Vector2i(1024, 1024), "the app icon is 1024x1024, the size app stores ask for: %s" % icon.get_size())
    _check(icon.detect_alpha() == Image.ALPHA_NONE, "the app icon has no see-through areas")

    var main = Main.new()
    main.sound_enabled = false
    root.add_child(main)
    for i in range(6):
        await process_frame
    main.settings_section = "about"
    main.settings()
    for i in range(6):
        await process_frame
    var text := _label_text(main)
    _check(text.count(STUDIO) == 2, "Settings > About and Credits both say %s" % STUDIO)
    _check(not text.to_lower().contains(OLD_NAME), "Settings does not show the old studio name")

    var found: Array = []
    for folder in ["res://scripts", "res://scenes", "res://ui", "res://data", "res://tests"]:
        _collect(folder, found)
    _check(found.is_empty(), "no game file uses the old studio name or icon %s" % [found])
    main.queue_free()
    for i in range(6):
        await process_frame
    if failures > 0:
        print("QA_RESULT=FAIL %d checks failed" % failures)
        quit(2)
    else:
        print("QA_RESULT=PASS phase 59.6 checks")
        quit(0)

# Looks in file names and, outside an exported game, inside the files.
func _collect(path: String, found: Array) -> void:
    for folder in DirAccess.get_directories_at(path):
        _collect(path + "/" + folder, found)
    for file in DirAccess.get_files_at(path):
        var where := path + "/" + file
        var text := file.to_lower()
        if file.get_extension() in ["gd", "tscn", "json"]:
            text += FileAccess.get_file_as_string(where).to_lower()
        if text.contains(OLD_NAME) or text.contains(OLD_ICON):
            found.append(where)
