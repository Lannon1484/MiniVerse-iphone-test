extends SceneTree
# Phase 59.4: every symbol in the game can be drawn without system fonts (web builds cannot use them).
# Every check runs, so one failure does not hide the others. Run through RUN_TESTS.bat (sandboxed user data).
const Main = preload("res://scripts/main.gd")
# Listed here too, so the check also works on an exported game, where the script text cannot be read.
const SYMBOLS := "↑↻▶◀◆★☆☾♕♛♡♥⚒✓✦✧✨✪✹✿❖"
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

func _run() -> void:
    var directory := OS.get_user_data_dir().replace("\\", "/").to_lower()
    if not directory.contains("phase_59_4_sandbox"):
        print("QA_FAIL not an isolated user-data directory; refusing to run")
        quit(2)
        return
    var main = Main.new()
    main.sound_enabled = false
    root.add_child(main)
    for i in range(6):
        await process_frame
    var label := Label.new()
    var button := Button.new()
    main.add_child(label)
    main.add_child(button)
    _check_font(label.get_theme_font("font"), "labels")
    _check_font(button.get_theme_font("font"), "buttons")
    _check_font(ThemeDB.fallback_font, "text drawn by the games")
    var font: Font = ThemeDB.fallback_font
    _check(_glyph(font, "★") != _glyph(font, "☆"), "filled and empty stars are different")
    _check(_glyph(font, "♥") != _glyph(font, "♡"), "filled and empty hearts are different")
    var text := {}
    for folder in ["res://scripts", "res://ui", "res://scenes", "res://data"]:
        _collect(folder, text)
    var missing: Array = []
    for code in text:
        if not font.has_char(code):
            missing.append("U+%04X in %s" % [code, text[code]])
    _check(missing.is_empty(), "every character in the game's code and data can be drawn %s" % [missing])
    main.queue_free()
    for i in range(6):
        await process_frame
    if failures > 0:
        print("QA_RESULT=FAIL %d checks failed" % failures)
        quit(2)
    else:
        print("QA_RESULT=PASS phase 59.4 checks")
        quit(0)

func _check_font(font: Font, where: String) -> void:
    var missing: Array = []
    for i in range(SYMBOLS.length()):
        if _glyph(font, SYMBOLS[i])[1] == 0:
            missing.append(SYMBOLS[i])
    _check(missing.is_empty(), "%s: all %d symbols are drawn without system fonts, missing: %s" % [where, SYMBOLS.length(), missing])

# Lays out one character the way a Label does, with system fonts turned off as on the web.
# Returns [font, glyph]; glyph 0 is the "missing character" box.
func _glyph(font: Font, character: String) -> Array:
    var server := TextServerManager.get_primary_interface()
    var rids: Array[RID] = font.get_rids()
    var allowed: Array = []
    for rid in rids:
        allowed.append(server.font_is_allow_system_fallback(rid))
        server.font_set_allow_system_fallback(rid, false)
    var shaped: RID = server.create_shaped_text()
    server.shaped_text_add_string(shaped, character, rids, 32)
    server.shaped_text_shape(shaped)
    var result: Array = [RID(), 0]
    var glyphs: Array = server.shaped_text_get_glyphs(shaped)
    if glyphs.size() == 1 and (glyphs[0]["font_rid"] as RID).is_valid():
        result = [glyphs[0]["font_rid"], int(glyphs[0]["index"])]
    server.free_rid(shaped)
    for i in range(rids.size()):
        server.font_set_allow_system_fallback(rids[i], allowed[i])
    return result

func _collect(path: String, found: Dictionary) -> void:
    for folder in DirAccess.get_directories_at(path):
        _collect(path + "/" + folder, found)
    for file in DirAccess.get_files_at(path):
        if not file.get_extension() in ["gd", "tscn", "json"]:
            continue
        for line in FileAccess.get_file_as_string(path + "/" + file).split("\n"):
            if line.strip_edges().begins_with("#"):
                continue
            for i in range(line.length()):
                var code: int = line.unicode_at(i)
                # U+200D and U+FE0F are invisible joiners.
                if code > 127 and code != 0x200D and code != 0xFE0F and not found.has(code):
                    found[code] = file
