extends SceneTree
# Phase 21 save-safety checks: versioned save, backup, corruption recovery, legacy copy.
# Run through RUN_TESTS.bat so a sandboxed user-data directory is used.

const Main = preload("res://scripts/main.gd")

func _initialize() -> void:
    call_deferred("_run")

func _check(ok: bool, message: String) -> bool:
    if not ok:
        push_error("QA_FAIL " + message)
        print("QA_FAIL " + message)
        quit(2)
        return false
    print("QA_PASS " + message)
    return true

func _read_json(path: String):
    var f := FileAccess.open(path, FileAccess.READ)
    if f == null:
        return null
    var parsed = JSON.parse_string(f.get_as_text())
    f.close()
    return parsed

func _write_text(path: String, text: String) -> void:
    var f := FileAccess.open(path, FileAccess.WRITE)
    f.store_string(text)
    f.close()

func _run() -> void:
    var dir := OS.get_user_data_dir().replace("\\", "/").to_lower()
    print("QA_SANDBOX_DIR=" + dir)
    if not _check(dir.contains("phase_21_save_sandbox"), "isolated user-data directory verified; refusing to write elsewhere"):
        return
    var main_path := "user://miniverse_save.json"
    var bak_path := "user://miniverse_save.json.bak"
    var tmp_path := "user://miniverse_save.json.tmp"
    var pre_path := "user://miniverse_save.pre_v2.json"
    if not _check(not FileAccess.file_exists(main_path), "sandbox starts without a save file"):
        return

    var game = Main.new()
    game.coins = 120
    game._save()
    var first = _read_json(main_path)
    if not _check(typeof(first) == TYPE_DICTIONARY and int(first.get("save_version", 0)) == 2, "first save is written with save_version 2"):
        return
    if not _check(not FileAccess.file_exists(bak_path), "no backup exists after the very first save"):
        return

    game.coins = 300
    game._save()
    var second = _read_json(main_path)
    var backup = _read_json(bak_path)
    if not _check(typeof(second) == TYPE_DICTIONARY and int(second.get("coins", 0)) == 300, "second save holds the new coin total"):
        return
    if not _check(typeof(backup) == TYPE_DICTIONARY and int(backup.get("coins", 0)) == 120, "backup holds the previous save"):
        return
    if not _check(not FileAccess.file_exists(tmp_path), "no temporary file is left behind"):
        return

    _write_text(main_path, "{ this is not valid json")
    var recovered = Main.new()
    recovered._load_save()
    if not _check(recovered.coins == 120, "corrupt main save recovers from the backup"):
        return

    DirAccess.remove_absolute(ProjectSettings.globalize_path(bak_path))
    _write_text(main_path, JSON.stringify({"coins": 77, "xp": 0}))
    var legacy = Main.new()
    legacy._load_save()
    if not _check(legacy.coins == 77, "legacy save without save_version still loads"):
        return
    if not _check(FileAccess.file_exists(pre_path), "an untouched pre-v2 copy of a legacy save is kept"):
        return

    game.free()
    recovered.free()
    legacy.free()
    await process_frame
    await process_frame
    print("QA_RESULT=PASS save-safety checks")
    quit(0)
